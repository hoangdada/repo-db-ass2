USE bk_db_ass2;
GO

SET NOCOUNT ON;

PRINT N'==================================================';
PRINT N'1. TEST sp_SearchSubmissions';
PRINT N'==================================================';

-- 1a. Default call (Instructor view: all submissions, sorted by Submit_Time DESC)
-- Expected: Exactly 9 rows (no duplicates for shared assignments Ass 7 & Ass 8)
PRINT N'[Test 1a] Default call (all submissions, no duplicates)...';
EXEC dbo.sp_SearchSubmissions;

-- 1b. Student view + 0-file / 0-review edge case (Student_ID = 12, Submission ID = 5)
-- Expected: 1 row with Submit_Status = N''Trễ hạn'', File_Count = 0, Done_Reviews = 2, Received_Reviews = 0
PRINT N'[Test 1b] Student 12 (0 files, 0 received reviews, late)...';
EXEC dbo.sp_SearchSubmissions
    @Student_ID = 12;

-- 1c. Exact deadline boundary check (Submit_Time <= Deadline)
-- Expected: 8 rows, including Student 13 (ID = 6, submitted right at Deadline) as N''Đúng hạn''
PRINT N'[Test 1c] ON_TIME filter (includes exact deadline boundary for Student 13)...';
EXEC dbo.sp_SearchSubmissions
    @Submit_Status = 'ON_TIME';

-- 1d. Combined WHERE filters + static CASE sorting
-- Expected: 8 ungraded submissions in CO2013 (261), sorted by Submission_Title ASC
PRINT N'[Test 1d] Filter CO2013 / 261 / UNGRADED, sort by TITLE_ASC...';
EXEC dbo.sp_SearchSubmissions
    @Course_Code  = 'CO2013',
    @Semester     = '261',
    @Grade_Status = 'UNGRADED',
    @Sort_By      = 'TITLE_ASC';

-- 1e. Vietnamese keyword search (matches Student_Name or Submission_Title) + SCORE_DESC
-- Expected: 1 row (Student 9 - Nguyễn Quốc Việt)
PRINT N'[Test 1e] Vietnamese keyword search (Nguyễn) + SCORE_DESC...';
EXEC dbo.sp_SearchSubmissions
    @Keyword = N'Nguyễn',
    @Sort_By = 'SCORE_DESC';


PRINT N'==================================================';
PRINT N'2. TEST sp_ReportAssignmentSubmissionStats';
PRINT N'==================================================';

-- 2a. Default overview (all assignments)
-- Expected: 6 rows; Ass 7 & Ass 8 not double-counted; Ass 11 & Ass 12 have 0 submissions, 0.00% late, N''Chưa có''
PRINT N'[Test 2a] Default overview (all 6 assignments, 0-submission & shared-assignment safe)...';
EXEC dbo.sp_ReportAssignmentSubmissionStats;

-- 2b. WHERE filter by Department, Course, and Semester
-- Expected: 4 rows (Ass 7, 10, 8, 9 in CO2013 / 261)
PRINT N'[Test 2b] WHERE filter (Dept 1, CO2013, Semester 261)...';
EXEC dbo.sp_ReportAssignmentSubmissionStats
    @Department_ID = 1,
    @Course_Code   = 'CO2013',
    @Semester      = '261';

-- 2c. HAVING filter for assignments with submissions and at least 1 late submission
-- Expected: 1 row (Ass 7: Submission_Count = 5, Late_Count = 1, Late_Rate_Pct = 20.00)
PRINT N'[Test 2c] HAVING filter (Min_Submissions = 1, Min_Late_Count = 1)...';
EXEC dbo.sp_ReportAssignmentSubmissionStats
    @Min_Submissions = 1,
    @Min_Late_Count  = 1;

-- 2d. HAVING filter by @Min_Avg_Score (excludes ungraded assignments with Avg_Score IS NULL)
-- Expected: 1 row (Ass 7: Avg_Score = 8.75)
PRINT N'[Test 2d] HAVING filter (Min_Avg_Score = 5.00, excludes NULL Avg_Score)...';
EXEC dbo.sp_ReportAssignmentSubmissionStats
    @Min_Avg_Score = 5.00;

-- 2e. Live integration with sp_GradeSubmission (rollback-safe)
-- Expected: Ass 7 updates from Graded_Count=1, Avg=8.75, Max=8.75 -> Graded_Count=2, Avg=9.13, Max=9.50
BEGIN TRANSACTION;
BEGIN TRY
    PRINT N'[Test 2e] Live stats update before & after sp_GradeSubmission (rolled back)...';

    PRINT N'--- BEFORE grading Submission 2 ---';
    EXEC dbo.sp_ReportAssignmentSubmissionStats
        @Course_Code = 'CO2013',
        @Semester    = '261';

    EXEC dbo.sp_GradeSubmission
        @Submission_ID = 2,
        @Assignment_ID = 7,
        @Student_ID    = 8,
        @Final_Score   = 9.50;

    PRINT N'--- AFTER grading Submission 2 (9.50) ---';
    EXEC dbo.sp_ReportAssignmentSubmissionStats
        @Course_Code = 'CO2013',
        @Semester    = '261';
END TRY
BEGIN CATCH
    PRINT N'Unexpected error in Test 2e: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;


PRINT N'==================================================';
PRINT N'FINAL BASELINE VERIFICATION';
PRINT N'==================================================';
-- Expected: Submission 2 Final_Score = NULL, Student 8 Total_Credits = 17
SELECT ID, Assignment_ID, Student_ID, Final_Score FROM dbo.Submission WHERE ID = 2;
SELECT ID, Total_Credits FROM dbo.Student WHERE ID = 8;
GO