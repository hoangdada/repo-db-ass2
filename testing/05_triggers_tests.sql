USE bk_db_ass2;
GO

SET NOCOUNT ON;

PRINT N'==================================================';
PRINT N'1. TEST trg_IsPrerequisiteTo_NoCycle';
PRINT N'==================================================';

-- 1a. Expected fail: Indirect 5-node cycle (CO3001 -> CO1005)
BEGIN TRANSACTION;
BEGIN TRY
    PRINT N'[Test 1a] Expected fail - Indirect 5-node cycle...';
    INSERT INTO dbo.Is_Prerequisite_To (Pre_Course_Code, Post_Course_Code)
    VALUES ('CO3001', 'CO1005');
END TRY
BEGIN CATCH
    PRINT N'Caught expected error: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;

-- 1b. Expected fail: Multi-row batch cycle
BEGIN TRANSACTION;
BEGIN TRY
    PRINT N'[Test 1b] Expected fail - Multi-row batch cycle...';
    INSERT INTO dbo.Is_Prerequisite_To (Pre_Course_Code, Post_Course_Code)
    VALUES ('CO2017', 'CO3093'), ('CO3093', 'CO2017');
END TRY
BEGIN CATCH
    PRINT N'Caught expected error: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;

-- 1c. Valid: Diamond graph (CO2003 -> CO2013 -> CO3001 and CO2003 -> CO3061 -> CO3001)
BEGIN TRANSACTION;
BEGIN TRY
    PRINT N'[Test 1c] Valid - Diamond graph...';
    INSERT INTO dbo.Is_Prerequisite_To (Pre_Course_Code, Post_Course_Code)
    VALUES ('CO3061', 'CO3001');
    SELECT * FROM dbo.Is_Prerequisite_To WHERE Pre_Course_Code = 'CO3061';
END TRY
BEGIN CATCH
    PRINT N'Unexpected error in Test 1c: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;


PRINT N'==================================================';
PRINT N'2. TEST trg_Enrolls_CheckPrerequisite';
PRINT N'==================================================';

-- 2a. Valid: Student 7 passed CO2003 (251, 9.00) -> enrolls in CO2013 (252)
BEGIN TRANSACTION;
BEGIN TRY
    PRINT N'[Test 2a] Valid - Prerequisite passed in earlier semester...';
    INSERT INTO dbo.Enrolls (Student_ID, Course_Code, Semester, Education_Program, Number_Order, Final_Score)
    VALUES (7, 'CO2013', '252', 'CLC', 'CC01', NULL);
    SELECT Student_ID, Course_Code, Semester, Final_Score
    FROM dbo.Enrolls WHERE Student_ID = 7 AND Course_Code = 'CO2013' AND Semester = '252';
END TRY
BEGIN CATCH
    PRINT N'Unexpected error in Test 2a: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;

-- 2b. Expected fail: Student 14 missing CO1027 -> cannot enroll in CO2003
BEGIN TRANSACTION;
BEGIN TRY
    PRINT N'[Test 2b] Expected fail - Missing prerequisite CO1027...';
    INSERT INTO dbo.Enrolls (Student_ID, Course_Code, Semester, Education_Program, Number_Order, Final_Score)
    VALUES (14, 'CO2003', '252', 'CLC', 'CC01', NULL);
END TRY
BEGIN CATCH
    PRINT N'Caught expected error: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;

-- 2c. Expected fail: Lowering Student 7's CO1027 (242) to 3.50 invalidates CO2003 (251)
BEGIN TRANSACTION;
BEGIN TRY
    PRINT N'[Test 2c] Expected fail - Lowering passed prerequisite score...';
    UPDATE dbo.Enrolls
    SET Final_Score = 3.50
    WHERE Student_ID = 7 AND Course_Code = 'CO1027' AND Semester = '242';
END TRY
BEGIN CATCH
    PRINT N'Caught expected error: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;


PRINT N'==================================================';
PRINT N'3. TEST trg_Attempt_UpdateEnrollFinalScore';
PRINT N'==================================================';

-- 3a & 3b. Weighted formula (1/3 Quiz + 2/3 Assignment) + Lower attempt keeps MAX(Score)
-- Student 10 in CO2013 (261, CC06) has Submission 4 (Ass 7) = 8.75
BEGIN TRANSACTION;
BEGIN TRY
    PRINT N'[Test 3a] Insert Quiz 1 score 7.00 -> Expected Final_Score = 8.17 ((7.00 + 8.75*2)/3)...';
    INSERT INTO dbo.Attempt (Student_ID, Quiz_ID, Start_Time, Score, Duration)
    VALUES (10, 1, '2026-09-21T10:00:00', 7.00, 900);

    SELECT Student_ID, Course_Code, Semester, Final_Score AS Score_After_First_Attempt
    FROM dbo.Enrolls WHERE Student_ID = 10 AND Course_Code = 'CO2013' AND Semester = '261';

    PRINT N'[Test 3b] Insert lower Quiz 1 score 4.00 -> Expected Final_Score unchanged (8.17)...';
    INSERT INTO dbo.Attempt (Student_ID, Quiz_ID, Start_Time, Score, Duration)
    VALUES (10, 1, '2026-09-22T10:00:00', 4.00, 900);

    SELECT Student_ID, Course_Code, Semester, Final_Score AS Score_After_Lower_Attempt
    FROM dbo.Enrolls WHERE Student_ID = 10 AND Course_Code = 'CO2013' AND Semester = '261';
END TRY
BEGIN CATCH
    PRINT N'Unexpected error in Test 3a/3b: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;

-- 3c. Delete highest attempt -> recalculates to next highest (Student 8, Quiz 2: 3.50, 8.50, 6.00)
BEGIN TRANSACTION;
BEGIN TRY
    PRINT N'[Test 3c] Delete highest Quiz 2 attempt (8.50) -> Expected Final_Score = 6.00...';
    DELETE FROM dbo.Attempt
    WHERE Student_ID = 8 AND Quiz_ID = 2 AND Start_Time = '2026-10-12T14:30:00';

    SELECT Student_ID, Course_Code, Semester, Final_Score
    FROM dbo.Enrolls WHERE Student_ID = 8 AND Course_Code = 'CO2013' AND Semester = '261';
END TRY
BEGIN CATCH
    PRINT N'Unexpected error in Test 3c: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;


PRINT N'==================================================';
PRINT N'4. TEST trg_Submission_UpdateEnrollFinalScore';
PRINT N'==================================================';

-- 4a & 4c. Grade Submission via sp_GradeSubmission (Domino Tier 1 -> Tier 2) then clear to NULL
-- Student 8 in CO2013 (261, CC06): Quiz 2 max = 8.50, Sub 2 (Ass 7) graded to 9.25
-- Expected Final_Score = (8.50 + 9.25*2)/3 = 9.00; Total_Credits: 17 -> 21
BEGIN TRANSACTION;
BEGIN TRY
    PRINT N'[Test 4a] Grade Sub 2 to 9.25 -> Expected Final_Score = 9.00, Total_Credits = 21...';
    EXEC dbo.sp_GradeSubmission
        @Submission_ID = 2,
        @Assignment_ID = 7,
        @Student_ID    = 8,
        @Final_Score   = 9.25;

    SELECT e.Student_ID, e.Course_Code, e.Final_Score, s.Total_Credits
    FROM dbo.Enrolls AS e
    JOIN dbo.Student AS s ON s.ID = e.Student_ID
    WHERE e.Student_ID = 8 AND e.Course_Code = 'CO2013' AND e.Semester = '261';

    PRINT N'[Test 4c] Clear Sub 2 Final_Score to NULL -> Expected fallback to Quiz_Avg = 8.50...';
    UPDATE dbo.Submission
    SET Final_Score = NULL
    WHERE ID = 2 AND Assignment_ID = 7 AND Student_ID = 8;

    SELECT Student_ID, Course_Code, Final_Score AS Score_After_Clear
    FROM dbo.Enrolls WHERE Student_ID = 8 AND Course_Code = 'CO2013' AND Semester = '261';
END TRY
BEGIN CATCH
    PRINT N'Unexpected error in Test 4a/4c: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;

-- 4b. Non-score update (Title only) -> trigger exits early, Enrolls.Final_Score stays NULL
BEGIN TRANSACTION;
BEGIN TRY
    PRINT N'[Test 4b] Update Title only -> Expected Enrolls.Final_Score remains NULL...';
    UPDATE dbo.Submission
    SET Title = N'Title Update Only'
    WHERE ID = 2 AND Assignment_ID = 7 AND Student_ID = 8;

    SELECT Student_ID, Course_Code, Final_Score
    FROM dbo.Enrolls WHERE Student_ID = 8 AND Course_Code = 'CO2013' AND Semester = '261';
END TRY
BEGIN CATCH
    PRINT N'Unexpected error in Test 4b: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;


PRINT N'==================================================';
PRINT N'5. TEST trg_Enrolls_UpdateStudentTotalCredits';
PRINT N'==================================================';

-- 5a. Multi-row UPDATE & 4.00 boundary
BEGIN TRANSACTION;
BEGIN TRY
    PRINT N'[Test 5a] Multi-row UPDATE -> Expected Student 9 = 17, Student 11 = 14 (4.00 boundary)...';
    UPDATE dbo.Enrolls
    SET Final_Score = CASE
        WHEN Student_ID = 9  AND Course_Code = 'CO2017' AND Semester = '252' THEN 7.50
        WHEN Student_ID = 11 AND Course_Code = 'CO2013' AND Semester = '261' THEN 4.00
    END
    WHERE (Student_ID = 9  AND Course_Code = 'CO2017' AND Semester = '252')
       OR (Student_ID = 11 AND Course_Code = 'CO2013' AND Semester = '261');

    SELECT ID, Total_Credits FROM dbo.Student WHERE ID IN (9, 11) ORDER BY ID;
END TRY
BEGIN CATCH
    PRINT N'Unexpected error in Test 5a: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;

-- 5b. Course retake & delete: no duplicate credits
BEGIN TRANSACTION;
BEGIN TRY
    PRINT N'[Test 5b] Retake CO2013 (261) & delete -> Expected Student 10 stays 18 both times...';
    UPDATE dbo.Enrolls
    SET Final_Score = 9.00
    WHERE Student_ID = 10 AND Course_Code = 'CO2013' AND Semester = '261';

    SELECT ID, Total_Credits AS Credits_After_Retake_Pass FROM dbo.Student WHERE ID = 10;

    DELETE FROM dbo.Enrolls
    WHERE Student_ID = 10 AND Course_Code = 'CO2013' AND Semester = '261';

    SELECT ID, Total_Credits AS Credits_After_Retake_Delete FROM dbo.Student WHERE ID = 10;
END TRY
BEGIN CATCH
    PRINT N'Unexpected error in Test 5b: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;

-- 5c. INSERT passing course & DELETE all passed courses
BEGIN TRANSACTION;
BEGIN TRY
    PRINT N'[Test 5c] Student 16 inserts CH1003 (8.00) then deletes -> Expected 0 -> 3 -> 0...';
    INSERT INTO dbo.Enrolls (Student_ID, Course_Code, Semester, Education_Program, Number_Order, Final_Score)
    VALUES (16, 'CH1003', '261', 'KSTN', 'TN01', 8.00);

    SELECT ID, Total_Credits AS Credits_After_Insert FROM dbo.Student WHERE ID = 16;

    DELETE FROM dbo.Enrolls
    WHERE Student_ID = 16 AND Course_Code = 'CH1003' AND Semester = '261';

    SELECT ID, Total_Credits AS Credits_After_Delete FROM dbo.Student WHERE ID = 16;
END TRY
BEGIN CATCH
    PRINT N'Unexpected error in Test 5c: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;


PRINT N'==================================================';
PRINT N'6. TEST trg_Course_UpdateStudentTotalCredits';
PRINT N'==================================================';

-- 6a. Update CO2003 credits from 4 to 5 (TC-04)
BEGIN TRANSACTION;
BEGIN TRY
    PRINT N'[Test 6a] Update CO2003 credits 4 -> 5 (+1 for passed students; 14 & 16 unchanged)...';
    UPDATE dbo.Course
    SET Number_Of_Credits = 5
    WHERE Code = 'CO2003';

    SELECT ID, Total_Credits FROM dbo.Student ORDER BY ID;
END TRY
BEGIN CATCH
    PRINT N'Unexpected error in Test 6a: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;

-- 6b. Update non-credit column (Title) -> early exit, Total_Credits unchanged
BEGIN TRANSACTION;
BEGIN TRY
    PRINT N'[Test 6b] Update CO2003 Title only -> Expected Total_Credits unchanged...';
    UPDATE dbo.Course
    SET Title = N'DSA Updated Title'
    WHERE Code = 'CO2003';

    SELECT ID, Total_Credits FROM dbo.Student WHERE ID IN (7, 14, 16) ORDER BY ID;
END TRY
BEGIN CATCH
    PRINT N'Unexpected error in Test 6b: ' + ERROR_MESSAGE();
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;


PRINT N'==================================================';
PRINT N'FINAL BASELINE VERIFICATION';
PRINT N'==================================================';
SELECT ID, Total_Credits FROM dbo.Student ORDER BY ID;
SELECT
    (SELECT COUNT(*) FROM dbo.Is_Prerequisite_To) AS Prereq_Count,
    (SELECT COUNT(*) FROM dbo.Enrolls)            AS Enrolls_Count,
    (SELECT COUNT(*) FROM dbo.Attempt)            AS Attempt_Count,
    (SELECT COUNT(*) FROM dbo.Submission)         AS Submission_Count;
GO