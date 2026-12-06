USE bk_db_ass2;
GO

/* ============================================================================
   PART 1: TESTS FOR dbo.fn_CalculateStudentGPA
   ============================================================================ */

PRINT '=== TEST 1a: Invalid Inputs (All expected: -1.00) ===';
SELECT
    [dbo].[fn_CalculateStudentGPA](NULL, NULL)      AS Null_Student,
    [dbo].[fn_CalculateStudentGPA](999, NULL)       AS NonExistent_Student,
    [dbo].[fn_CalculateStudentGPA](1, NULL)         AS Teacher_ID,
    [dbo].[fn_CalculateStudentGPA](7, '')           AS Empty_Sem,
    [dbo].[fn_CalculateStudentGPA](7, '   ')        AS Spaces_Sem,
    [dbo].[fn_CalculateStudentGPA](7, '241 ')       AS TrailingSpace_Sem,
    [dbo].[fn_CalculateStudentGPA](7, '244')        AS InvalidTerm_Sem,
    [dbo].[fn_CalculateStudentGPA](7, '20241')      AS TooLong_Sem,
    [dbo].[fn_CalculateStudentGPA](7, 'abc')        AS Alpha_Sem;

PRINT '=== TEST 1b: Multi-Row SELECT for All 10 Students (LOCAL Cursor Safety) ===';
SELECT
    s.ID AS Student_ID,
    CONCAT_WS(N' ', p.Last_Name, p.Middle_Name, p.First_Name) AS Student_Name,
    [dbo].[fn_CalculateStudentGPA](s.ID, NULL)  AS Cumulative_GPA,
    [dbo].[fn_CalculateStudentGPA](s.ID, '261') AS Sem_261_GPA
FROM [dbo].[Student] AS s
INNER JOIN [dbo].[Person] AS p ON p.ID = s.ID
ORDER BY s.ID;

PRINT '=== TEST 1c: Retake Logic for SV5 (ID=11) ===';
-- Expected: Sem_241 = 3.79, Sem_242 = 7.50, Sem_251 = 6.97, Cumulative = 6.41
SELECT
    [dbo].[fn_CalculateStudentGPA](11, '241') AS Sem_241,
    [dbo].[fn_CalculateStudentGPA](11, '242') AS Sem_242,
    [dbo].[fn_CalculateStudentGPA](11, '251') AS Sem_251,
    [dbo].[fn_CalculateStudentGPA](11, NULL)  AS Cumulative_With_Retake;

PRINT '=== TEST 1d: Zero-Division Protection (All expected: 0.00) ===';
SELECT
    [dbo].[fn_CalculateStudentGPA](16, NULL)  AS SV10_No_Enrollments,
    [dbo].[fn_CalculateStudentGPA](9, '252')  AS SV3_All_Null_Sem,
    [dbo].[fn_CalculateStudentGPA](7, '243')  AS SV1_Empty_Sem;

PRINT '=== TEST 1e: Actual 0.00 Score vs NULL (Rolled Back) ===';
BEGIN TRANSACTION;
    UPDATE [dbo].[Enrolls]
    SET Final_Score = 0.00
    WHERE Student_ID = 14 AND Course_Code = 'CH1003' AND Semester = '261';

    -- Expected: Cumulative = 4.29 (0.00 included in denominator), Sem_261 = 0.00
    SELECT
        [dbo].[fn_CalculateStudentGPA](14, NULL)  AS SV8_Cum_With_Zero,
        [dbo].[fn_CalculateStudentGPA](14, '261') AS SV8_261_With_Zero;
ROLLBACK TRANSACTION;

PRINT '=== TEST 1f: Domino 2.2 Integration (Rolled Back) ===';
BEGIN TRANSACTION;
    UPDATE [dbo].[Submission]
    SET Final_Score = 9.50
    WHERE ID = 6;

    -- Expected: Cumulative = 8.41, Sem_261 = 9.00
    SELECT
        [dbo].[fn_CalculateStudentGPA](13, NULL)  AS SV7_Cum_After_Grade,
        [dbo].[fn_CalculateStudentGPA](13, '261') AS SV7_261_After_Grade;
ROLLBACK TRANSACTION;


/* ============================================================================
   PART 2: TESTS FOR dbo.fn_EvaluateCourseProgress
   ============================================================================ */

PRINT '=== TEST 2a: Invalid Inputs (All expected: -1.00) ===';
SELECT
    [dbo].[fn_EvaluateCourseProgress](NULL, 'CO2013', '261') AS Null_Student,
    [dbo].[fn_EvaluateCourseProgress](7, NULL, '261')        AS Null_Course,
    [dbo].[fn_EvaluateCourseProgress](7, 'CO2013', NULL)     AS Null_Sem,
    [dbo].[fn_EvaluateCourseProgress](1, 'CO2013', '261')    AS Teacher_ID,
    [dbo].[fn_EvaluateCourseProgress](999, 'CO2013', '261')  AS NonExistent_Student,
    [dbo].[fn_EvaluateCourseProgress](7, 'XX9999', '261')    AS NonExistent_Course,
    [dbo].[fn_EvaluateCourseProgress](14, 'CO2013', '261')   AS Unenrolled_Student;

PRINT '=== TEST 2b: Completion Spectrum, Class Isolation & Peer Review ===';
-- Expected: Full=100.00, Half=50.00, Mixed_CC06=33.33, Isolated_CC01=25.00,
--           Missing_Reviews=0.00, FileMaterial_Only=0.00
SELECT
    [dbo].[fn_EvaluateCourseProgress](7,  'CO2017', '252') AS Full_100,
    [dbo].[fn_EvaluateCourseProgress](7,  'CO3093', '261') AS Half_50,
    [dbo].[fn_EvaluateCourseProgress](8,  'CO2013', '261') AS Mixed_CC06_33_33,
    [dbo].[fn_EvaluateCourseProgress](13, 'CO2013', '261') AS Isolated_CC01_25,
    [dbo].[fn_EvaluateCourseProgress](9,  'CO2013', '261') AS Missing_Reviews_0,
    [dbo].[fn_EvaluateCourseProgress](14, 'CH1003', '261') AS FileMaterial_Only_0;

PRINT '=== TEST 2c: Quiz Boundary Check (>= vs >) for SV1 (CO2013/261) ===';
-- Expected: 33.33 if deployed with >= (07_functions_2.4.sql), or 16.67 if > (staging)
SELECT
    [dbo].[fn_EvaluateCourseProgress](7, 'CO2013', '261') AS SV1_Boundary_Check;

PRINT '=== TEST 2d: Multi-Row SELECT for All 8 Students in CO2013/261 ===';
SELECT
    e.Student_ID,
    CONCAT_WS(N' ', p.Last_Name, p.Middle_Name, p.First_Name) AS Student_Name,
    e.Number_Order,
    [dbo].[fn_EvaluateCourseProgress](e.Student_ID, e.Course_Code, e.Semester) AS Progress_Pct
FROM [dbo].[Enrolls] AS e
INNER JOIN [dbo].[Person] AS p ON p.ID = e.Student_ID
WHERE e.Course_Code = 'CO2013'
  AND e.Semester = '261'
ORDER BY Progress_Pct DESC, e.Student_ID ASC;

PRINT '=== ROLLBACK VERIFICATION ===';
-- Both should be NULL (baseline state)
SELECT
    (SELECT Final_Score FROM [dbo].[Enrolls] WHERE Student_ID = 14 AND Course_Code = 'CH1003' AND Semester = '261') AS SV8_CH1003_Score,
    (SELECT Final_Score FROM [dbo].[Submission] WHERE ID = 6) AS Sub6_Score;
GO