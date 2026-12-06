USE bk_db_ass2;
GO

SET NOCOUNT ON;

-- Capture initial IDENTITY value so we can restore it after rollbacks
DECLARE @InitialMaxID INT = ISNULL((SELECT MAX(ID) FROM dbo.Submission), 0);

PRINT N'========================================';
PRINT N'1. TEST sp_InsertSubmission';
PRINT N'========================================';

-- 1a. Valid insert (Student 11 is enrolled in CO2013 CC06, no submission yet for Assignment 8)
BEGIN TRANSACTION;
BEGIN TRY
    PRINT N'[Test 1a] Valid insert with JSON File_Urls...';
    EXEC dbo.sp_InsertSubmission
        @Assignment_ID = 8,
        @Student_ID    = 11,
        @Title         = N'Assignment 2 - Student 11 Initial Submission',
        @File_Urls     = N'["https://lms.hcmut.edu.vn/file1.sql", "https://lms.hcmut.edu.vn/report.pdf"]';

    SELECT * FROM dbo.Submission WHERE Assignment_ID = 8 AND Student_ID = 11;
    SELECT * FROM dbo.Submission_file_url WHERE Assignment_ID = 8 AND Student_ID = 11;
END TRY
BEGIN CATCH
    PRINT N'Unexpected error in Test 1a: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;

-- 1b. Valid resubmit (Student 7 replaces ungraded Submission ID = 1 for Assignment 8)
BEGIN TRANSACTION;
BEGIN TRY
    PRINT N'[Test 1b] Valid resubmit (replaces existing ungraded submission)...';
    EXEC dbo.sp_InsertSubmission
        @Assignment_ID = 8,
        @Student_ID    = 7,
        @Title         = N'Assignment 2 - Student 7 Resubmission',
        @File_Url      = 'https://lms.hcmut.edu.vn/resubmit_v2.sql';
END TRY
BEGIN CATCH
    PRINT N'Unexpected error in Test 1b: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;

-- 1c. Invalid insert: Student 14 is not enrolled in CO2013 (Assignment 8)
BEGIN TRANSACTION;
BEGIN TRY
    PRINT N'[Test 1c] Expected fail - Student not enrolled...';
    EXEC dbo.sp_InsertSubmission
        @Assignment_ID = 8,
        @Student_ID    = 14,
        @Title         = N'Unauthorized Submission';
END TRY
BEGIN CATCH
    PRINT N'Caught expected error: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;


PRINT N'========================================';
PRINT N'2. TEST sp_UpdateSubmission';
PRINT N'========================================';

-- 2a. Valid update (Submission ID = 7, Assignment 9, Student 7, ungraded)
BEGIN TRANSACTION;
BEGIN TRY
    PRINT N'[Test 2a] Valid title update...';
    EXEC dbo.sp_UpdateSubmission
        @Submission_ID = 7,
        @Assignment_ID = 9,
        @Student_ID    = 7,
        @New_title     = N'Lab 1 - Updated ERD Diagram';

    SELECT ID, Title, Submit_Time FROM dbo.Submission WHERE ID = 7;
END TRY
BEGIN CATCH
    PRINT N'Unexpected error in Test 2a: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;

-- 2b. Invalid update: Already graded (Submission ID = 4, Assignment 7, Student 10, Final_Score = 8.75)
BEGIN TRANSACTION;
BEGIN TRY
    PRINT N'[Test 2b] Expected fail - Graded submission...';
    EXEC dbo.sp_UpdateSubmission
        @Submission_ID = 4,
        @Assignment_ID = 7,
        @Student_ID    = 10,
        @New_title     = N'Should Not Update';
END TRY
BEGIN CATCH
    PRINT N'Caught expected error: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;


PRINT N'========================================';
PRINT N'3. TEST sp_GradeSubmission';
PRINT N'========================================';

-- 3a. Valid grade (Submission ID = 2, Assignment 7, Student 8: deadline passed, 2/2 reviews done)
BEGIN TRANSACTION;
BEGIN TRY
    PRINT N'[Test 3a] Valid grading...';
    EXEC dbo.sp_GradeSubmission
        @Submission_ID = 2,
        @Assignment_ID = 7,
        @Student_ID    = 8,
        @Final_Score   = 9.25;

    SELECT ID, Assignment_ID, Student_ID, Final_Score FROM dbo.Submission WHERE ID = 2;
END TRY
BEGIN CATCH
    PRINT N'Unexpected error in Test 3a: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;

-- 3b. Invalid grade: Insufficient peer reviews (Submission ID = 6, Assignment 7, Student 13 has 1/2 reviews)
BEGIN TRANSACTION;
BEGIN TRY
    PRINT N'[Test 3b] Expected fail - Insufficient peer reviews...';
    EXEC dbo.sp_GradeSubmission
        @Submission_ID = 6,
        @Assignment_ID = 7,
        @Student_ID    = 13,
        @Final_Score   = 8.00;
END TRY
BEGIN CATCH
    PRINT N'Caught expected error: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;

-- 3c. Invalid grade: Deadline not yet passed (Submission ID = 1, Assignment 8, Deadline 2026-12-25)
BEGIN TRANSACTION;
BEGIN TRY
    PRINT N'[Test 3c] Expected fail - Deadline not passed...';
    EXEC dbo.sp_GradeSubmission
        @Submission_ID = 1,
        @Assignment_ID = 8,
        @Student_ID    = 7,
        @Final_Score   = 9.00;
END TRY
BEGIN CATCH
    PRINT N'Caught expected error: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;


PRINT N'========================================';
PRINT N'4. TEST sp_DeleteSubmission';
PRINT N'========================================';

-- 4a. Valid delete (Submission ID = 7, Assignment 9, Student 7: ungraded, no peer reviews)
BEGIN TRANSACTION;
BEGIN TRY
    PRINT N'[Test 4a] Valid delete (cascades to Submission_file_url)...';
    EXEC dbo.sp_DeleteSubmission
        @ID            = 7,
        @Assignment_ID = 9,
        @Student_ID    = 7;

    SELECT COUNT(*) AS Remaining_Submission_7 FROM dbo.Submission WHERE ID = 7;
    SELECT COUNT(*) AS Remaining_Files_7 FROM dbo.Submission_file_url WHERE Submission_ID = 7;
END TRY
BEGIN CATCH
    PRINT N'Unexpected error in Test 4a: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;

-- 4b. Invalid delete: Already graded (Submission ID = 4)
BEGIN TRANSACTION;
BEGIN TRY
    PRINT N'[Test 4b] Expected fail - Graded submission...';
    EXEC dbo.sp_DeleteSubmission
        @ID            = 4,
        @Assignment_ID = 7,
        @Student_ID    = 10;
END TRY
BEGIN CATCH
    PRINT N'Caught expected error: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;

-- 4c. Invalid delete: Has peer reviews (Submission ID = 2)
BEGIN TRANSACTION;
BEGIN TRY
    PRINT N'[Test 4c] Expected fail - Has peer reviews...';
    EXEC dbo.sp_DeleteSubmission
        @ID            = 2,
        @Assignment_ID = 7,
        @Student_ID    = 8;
END TRY
BEGIN CATCH
    PRINT N'Caught expected error: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;


-- Restore IDENTITY seed back to initial value (9)
DBCC CHECKIDENT ('dbo.Submission', RESEED, @InitialMaxID);

-- Verify initial seed state is intact
SELECT COUNT(*) AS Submission_Count, MAX(ID) AS Max_Submission_ID FROM dbo.Submission;
SELECT COUNT(*) AS File_Url_Count FROM dbo.Submission_file_url;
GO