$ErrorActionPreference = 'Stop'

function Install-Package([string]$Id) {
    $winget = Get-Command winget.exe -ErrorAction SilentlyContinue
    if (-not $winget) { throw 'Windows Package Manager (winget) is required to install missing components. Install or update Microsoft App Installer and run this launcher again.' }
    Write-Host "Installing $Id..."
    & $winget.Source install --id $Id --exact --source winget --accept-package-agreements --accept-source-agreements
    if ($LASTEXITCODE -ne 0) { throw "Could not install $Id (winget exit code $LASTEXITCODE)." }
}

function Test-Node {
    if (-not (Get-Command node.exe -ErrorAction SilentlyContinue)) { return $false }
    if (-not (Get-Command npm.cmd -ErrorAction SilentlyContinue)) { return $false }
    & node.exe -e "process.exit(Number(process.versions.node.split('.')[0]) >= 22 ? 0 : 1)"
    return $LASTEXITCODE -eq 0
}

function Test-OdbcDriver([string]$Name) {
    $platform = if ([Environment]::Is64BitProcess) { '64-bit' } else { '32-bit' }
    return [bool](Get-OdbcDriver -Name $Name -Platform $platform -ErrorAction SilentlyContinue)
}

$repo = Split-Path -Parent $PSScriptRoot
Push-Location (Join-Path $repo 'app')
try {
    if (-not (Test-Node)) {
        Install-Package 'OpenJS.NodeJS.LTS'
        $installedPath = [Environment]::GetEnvironmentVariable('Path', 'Machine')
        $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
        $env:Path = "$installedPath;$userPath;$env:Path"
        if (-not (Test-Node)) { throw 'Node.js 22+ and npm were not found after installation.' }
    }

    & cmd.exe /d /c 'npm.cmd ls --all --silent >nul 2>&1'
    if ($LASTEXITCODE -ne 0) {
        & npm.cmd ci --no-audit --no-fund
        if ($LASTEXITCODE -ne 0) { throw 'Could not install app dependencies.' }
    }

    $settings = & node.exe -e "require('dotenv').config({quiet:true}); const {DB_SERVER,DB_NAME,DB_DRIVER}=process.env; console.log(JSON.stringify({DB_SERVER,DB_NAME,DB_DRIVER}));"
    if ($LASTEXITCODE -ne 0) { throw 'Could not load the app settings.' }
    $config = $settings | ConvertFrom-Json
    $driver = $config.DB_DRIVER
    if (-not $driver) {
        $driver = if (Test-OdbcDriver 'ODBC Driver 17 for SQL Server') {
            'ODBC Driver 17 for SQL Server'
        } else {
            'ODBC Driver 18 for SQL Server'
        }
    }
    if (-not (Test-OdbcDriver $driver)) {
        if ($driver -notmatch '^ODBC Driver (17|18) for SQL Server$') { throw "The configured ODBC driver '$driver' is unavailable." }
        Install-Package "Microsoft.msodbcsql.$($Matches[1])"
        if (-not (Test-OdbcDriver $driver)) { throw "ODBC driver '$driver' was not found after installation." }
    }
    $env:DB_DRIVER = $driver

    $env:DB_NAME = if ($config.DB_NAME) { $config.DB_NAME } else { 'bk_db_ass2' }
    $env:DB_SERVER = & (Join-Path $PSScriptRoot 'reset_db.ps1') -InitializeOnly -Server $config.DB_SERVER -Database $env:DB_NAME
    & npm.cmd start
    exit $LASTEXITCODE
}
catch {
    [Console]::Error.WriteLine($_.Exception.Message)
    exit 1
}
finally {
    Pop-Location
}
