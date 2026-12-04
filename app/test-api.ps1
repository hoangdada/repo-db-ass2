param(
    [string]$Server = $env:DB_SERVER
)

$ErrorActionPreference = 'Stop'

function Assert-Result([bool]$Condition, [string]$Message) {
    if (-not $Condition) { throw $Message }
}

function Invoke-Api([string]$Method, [string]$Path, [hashtable]$Body) {
    $request = @{
        Uri = "$baseUrl/api$Path"
        Method = $Method
        TimeoutSec = 10
    }
    if ($null -ne $Body) {
        $request.ContentType = 'application/json; charset=utf-8'
        $request.Body = [System.Text.Encoding]::UTF8.GetBytes(($Body | ConvertTo-Json -Compress))
    }
    Invoke-RestMethod @request
}

function Assert-ApiError([int]$Status, [string]$Method, [string]$Path, [hashtable]$Body, [string]$MessagePart) {
    try {
        $null = Invoke-Api $Method $Path $Body
    }
    catch {
        if (-not $_.Exception.Response) { throw }
        $response = $_.ErrorDetails.Message
        if (-not $response -and $_.Exception.Response -is [System.Net.HttpWebResponse]) {
            $reader = [System.IO.StreamReader]::new($_.Exception.Response.GetResponseStream())
            try { $response = $reader.ReadToEnd() } finally { $reader.Dispose() }
        }
        $result = $response | ConvertFrom-Json
        Assert-Result ([int]$_.Exception.Response.StatusCode -eq $Status) "$Method $Path returned the wrong status."
        Assert-Result ($result.error -like "*$MessagePart*" -and $result.error -notmatch '^\[') "$Method $Path returned the wrong error: $($result.error)"
        return
    }
    throw "$Method $Path should have returned HTTP $Status."
}

$testDatabase = 'bk_db_ass2_api_' + [guid]::NewGuid().ToString('N').Substring(0, 12)
$previousEnvironment = @{
    DB_NAME = $env:DB_NAME
    DB_SERVER = $env:DB_SERVER
    PORT = $env:PORT
    NO_PAUSE = $env:NO_PAUSE
}
$env:DB_NAME = $testDatabase
$env:PORT = '0'
$env:NO_PAUSE = '1'

$stdout = [System.IO.Path]::GetTempFileName()
$stderr = [System.IO.Path]::GetTempFileName()
$process = $null

try {
    $reset = Join-Path $PSScriptRoot '..\reset_db.bat'
    if (-not $Server) { $Server = 'localhost' }
    $env:DB_SERVER = $Server
    & $reset -Server $Server -Database $testDatabase
    if ($LASTEXITCODE -ne 0) { throw 'The test database could not be initialized.' }

    $node = (Get-Command node -CommandType Application | Select-Object -First 1).Source
    $process = Start-Process -FilePath $node -ArgumentList 'server.js' -WorkingDirectory $PSScriptRoot -PassThru `
        -WindowStyle Hidden -RedirectStandardOutput $stdout -RedirectStandardError $stderr

    $timer = [System.Diagnostics.Stopwatch]::StartNew()
    do {
        $baseUrl = Get-Content -LiteralPath $stdout | Where-Object { $_ -match '^http://127\.0\.0\.1:\d+$' } | Select-Object -First 1
        if ($baseUrl -or $process.HasExited) { break }
        Start-Sleep -Milliseconds 100
    } while ($timer.Elapsed.TotalSeconds -lt 20)
    if (-not $baseUrl) { throw "The API did not start. $(Get-Content -LiteralPath $stderr -Raw)" }

    $lookup = (Invoke-Api GET '/lookups').data
    $assignment = @($lookup.assignments | Where-Object id -eq 7)
    Assert-Result ($lookup.students.Count -eq 10 -and $assignment.Count -eq 1) 'Lookups returned missing or duplicate rows.'
    Assert-Result ($assignment[0].courseCodes -eq 'CO2013 (261)' -and '261' -in $lookup.semesters) 'Assignment lookup did not include its course and semester.'

    $rows = (Invoke-Api GET '/submissions?courseCode=CO2013&semester=261&assignmentId=7&sortBy=SUBMIT_ASC').data
    Assert-Result ($rows.Count -eq 5 -and $rows[0].Submission_ID -eq 4 -and $rows[-1].Submission_ID -eq 5) 'Submission filters or ascending sort failed.'
    Assert-Result ($rows[0].File_Count -eq 2 -and $rows[0].File_Urls.Count -eq 2 -and $rows[-1].File_Urls.Count -eq 0) 'Seeded attachments did not match their submissions.'
    $rows = (Invoke-Api GET '/submissions?keyword=3NF&studentId=8&gradeStatus=UNGRADED').data
    Assert-Result ($rows.Count -eq 1 -and $rows[0].Submission_ID -eq 2) 'Keyword and student filtering failed.'
    Assert-ApiError 400 GET '/submissions?sortBy=invalid' $null 'sortBy'
    Assert-ApiError 400 GET '/submissions?studentId=8&studentId=9' $null 'studentId'

    Assert-ApiError 400 POST '/submissions' @{ assignmentId = 7; studentId = 15; title = '' } 'Title'
    Assert-ApiError 400 POST '/submissions' @{ assignmentId = 7; studentId = 15; title = 'Smoke'; fileUrl = 'abc.pdf' } 'http://'
    Assert-ApiError 400 POST '/submissions' @{ assignmentId = 7; studentId = 16; title = 'Smoke' } 'ID = 16'
    Assert-ApiError 400 POST '/submissions' @{ assignmentId = 7; studentId = 15; title = 'Smoke'; submitTime = '2026-02-30T14:25' } 'submitTime'
    $submission = (Invoke-Api POST '/submissions' @{
        assignmentId = 7
        studentId = 15
        title = 'API smoke submission'
        submitTime = '2026-10-17T14:25'
        fileUrl = 'https://example.com/assignment.pdf'
    }).data
    $originalId = $submission.Submission_ID
    $original = (Invoke-Api GET '/submissions?assignmentId=7&studentId=15').data[0]
    Assert-Result ($original.Submission_ID -eq $originalId -and $original.File_Urls[0] -eq 'https://example.com/assignment.pdf') 'The single-URL request is no longer compatible.'

    $firstUrl = 'https://example.com/a.pdf?part=1&download=1'
    $secondUrl = 'http://example.com/b.pdf'
    Assert-ApiError 400 POST '/submissions' @{ assignmentId = 7; studentId = 15; title = 'Bad resubmission'; fileUrls = @($firstUrl, 'invalid') } 'http://'
    Assert-ApiError 400 POST '/submissions' @{ assignmentId = 7; studentId = 15; title = 'Duplicate'; fileUrls = @($firstUrl, " $firstUrl ") } 'unique'
    Assert-ApiError 400 POST '/submissions' @{ assignmentId = 7; studentId = 15; title = 'Bad format'; fileUrls = $firstUrl } 'array'
    Assert-ApiError 400 POST '/submissions' @{ assignmentId = 7; studentId = 15; title = 'Ambiguous'; fileUrl = $firstUrl; fileUrls = @($secondUrl) } 'either File_Url or File_Urls'
    $original = (Invoke-Api GET '/submissions?assignmentId=7&studentId=15').data[0]
    Assert-Result ($original.Submission_ID -eq $originalId -and $original.File_Urls.Count -eq 1) 'A rejected resubmission altered the original submission.'

    $submission = (Invoke-Api POST '/submissions' @{
        assignmentId = 7
        studentId = 15
        title = 'API smoke resubmission'
        submitTime = '2026-10-17T14:25'
        fileUrls = @($firstUrl, $secondUrl)
    }).data
    $submissionId = $submission.Submission_ID
    $rows = (Invoke-Api GET '/submissions?assignmentId=7&studentId=15&submitStatus=ON_TIME').data
    $submitTime = $rows[0].Submit_Time
    if ($submitTime -is [datetime]) { $submitTime = $submitTime.ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ss') }
    Assert-Result ($submissionId -ne $originalId -and $rows.Count -eq 1 -and $rows[0].Submission_ID -eq $submissionId -and $submitTime -like '2026-10-17T14:25:00*') 'Resubmission did not replace the original or retain its specified time.'
    Assert-Result ($rows[0].File_Count -eq 2 -and $rows[0].File_Urls.Count -eq 2 -and $firstUrl -cin $rows[0].File_Urls -and $secondUrl -cin $rows[0].File_Urls) 'Resubmission did not save exactly the two supplied URLs.'

    Assert-ApiError 400 PUT '/submissions/4' @{ assignmentId = 7; studentId = 10; newTitle = 'Cannot change' } 'graded Submission'
    Assert-ApiError 400 POST '/submissions' @{ assignmentId = 7; studentId = 10; title = 'Blocked resubmission'; fileUrls = @($firstUrl, $secondUrl) } 'Final_Score already exists'
    $updated = Invoke-Api PUT "/submissions/$submissionId" @{ assignmentId = 7; studentId = 15; newTitle = 'API smoke updated' }
    $row = (Invoke-Api GET '/submissions?assignmentId=7&studentId=15').data[0]
    Assert-Result ($updated.info -match '^Submit (early|late) by ' -and $row.Submission_Title -eq 'API smoke updated' -and $row.File_Urls.Count -eq 2) 'Update did not persist the title, preserve attachments, and return SQL PRINT.'

    Assert-ApiError 400 DELETE '/submissions/2?assignmentId=7&studentId=8' $null 'peer review data'
    $null = Invoke-Api DELETE "/submissions/${submissionId}?assignmentId=7&studentId=15"
    $rows = (Invoke-Api GET '/submissions?assignmentId=7&studentId=15').data
    Assert-Result ($rows.Count -eq 0) 'Deleted submission still appears in the list.'

    $report = (Invoke-Api GET '/reports/assignment-stats?courseCode=CO2013&semester=261&minSubmissions=1&minLateCount=1').data
    Assert-Result ($report.Count -eq 1 -and $report[0].Assignment_ID -eq 7 -and $report[0].Late_Count -eq 1) 'Report did not apply WHERE and HAVING filters.'
    $report = (Invoke-Api GET '/reports/assignment-stats?courseCode=CO2013&semester=261').data
    $lab = $report | Where-Object Assignment_ID -eq 10
    Assert-Result ($lab.Total_Reviews_Given -eq 0 -and $lab.Total_Reviews -eq 2 -and $lab.Expected_Reviews -eq 4) 'Report did not distinguish reviews given and received against the required total.'
    Assert-ApiError 400 GET '/reports/assignment-stats?minSubmissions=-1' $null 'minSubmissions'
    Assert-ApiError 404 GET '/students/32767/summary' $null 'Student not found.'

    $before = (Invoke-Api GET '/students/8/summary').data
    Assert-Result ($before.Total_Credits -eq 17 -and $before.cumulativeGpa -eq 8.06 -and $before.courseProgress -ge 0) 'Seeded summary did not match expected values.'
    Assert-ApiError 400 POST '/submissions/3/grade' @{ assignmentId = 7; studentId = 9; finalScore = 8.75 } '1/2 required peer reviews'
    Assert-ApiError 400 POST '/submissions/2/grade' @{ assignmentId = 7; studentId = 8; finalScore = 12 } 'between 0.00 and 10.00'
    $graded = Invoke-Api POST '/submissions/2/grade' @{ assignmentId = 7; studentId = 8; finalScore = 8.75 }
    $after = (Invoke-Api GET '/students/8/summary?courseCode=CO2013&semester=261').data
    $row = (Invoke-Api GET '/submissions?studentId=8&assignmentId=7&gradeStatus=GRADED').data[0]
    Assert-Result ($graded.info -match '^Grading successful' -and $row.Final_Score -eq 8.75) 'Grade did not persist or return SQL PRINT.'
    Assert-Result ($after.Total_Credits -eq 21 -and $after.cumulativeGpa -eq 8.18 -and $after.semesterGpa -eq 8.67) 'Grading did not recalculate credits and GPA.'

    Write-Output "PASS: all 8 API endpoints on $testDatabase."
}
finally {
    if ($process -and -not $process.HasExited) {
        $process.Kill()
        $process.WaitForExit()
    }
    Remove-Item -LiteralPath $stdout, $stderr
    foreach ($entry in $previousEnvironment.GetEnumerator()) {
        [System.Environment]::SetEnvironmentVariable($entry.Key, $entry.Value, 'Process')
    }
}
