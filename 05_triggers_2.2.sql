USE bk_db_ass2;
GO

CREATE OR ALTER TRIGGER [dbo].[trg_IsPrerequisiteTo_NoCycle]
ON [dbo].[Is_Prerequisite_To]
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM INSERTED)
        RETURN;

    DECLARE @HasCycle BIT = 0;

    WITH PrereqPath AS (
        SELECT
            i.Pre_Course_Code AS Start_Course,
            i.Post_Course_Code AS Current_Course,
            CAST(',' + i.Pre_Course_Code + ',' + i.Post_Course_Code + ',' AS VARCHAR(MAX)) AS Path,
            CASE
                WHEN i.Pre_Course_Code = i.Post_Course_Code THEN 1
                ELSE 0
            END AS Is_Cycle
        FROM INSERTED AS i

        UNION ALL

        SELECT
            p.Start_Course,
            t.Post_Course_Code AS Current_Course,
            p.Path + t.Post_Course_Code + ',',
            CASE
                WHEN CHARINDEX(',' + t.Post_Course_Code + ',', p.Path) > 0 THEN 1
                ELSE 0
            END AS Is_Cycle
        FROM PrereqPath AS p
        INNER JOIN [dbo].[Is_Prerequisite_To] AS t
            ON p.Current_Course = t.Pre_Course_Code
        WHERE p.Is_Cycle = 0
    )
    SELECT TOP (1) @HasCycle = 1
    FROM PrereqPath
    WHERE Is_Cycle = 1;

    IF @HasCycle = 1
    BEGIN
        ROLLBACK TRANSACTION;
        RAISERROR(N'Error: Circular prerequisite dependency detected.', 16, 1);
    END;
END;
GO

CREATE OR ALTER TRIGGER [dbo].[trg_Enrolls_CheckPrerequisite]
ON [dbo].[Enrolls]
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM INSERTED)
        AND NOT EXISTS (SELECT 1 FROM DELETED)
    BEGIN
        RETURN;
    END;

    IF EXISTS (SELECT 1 FROM INSERTED)
    BEGIN
        DECLARE @ErrStudentID  INT;
        DECLARE @ErrPostCourse NVARCHAR(10);
        DECLARE @ErrSemester   NVARCHAR(10);
        DECLARE @ErrPreCourse  NVARCHAR(10);

        SELECT TOP (1)
            @ErrStudentID  = CAST(i.Student_ID AS INT),
            @ErrPostCourse = CAST(i.Course_Code AS NVARCHAR(10)),
            @ErrSemester   = CAST(i.Semester AS NVARCHAR(10)),
            @ErrPreCourse  = CAST(p.Pre_Course_Code AS NVARCHAR(10))
        FROM INSERTED AS i
        INNER JOIN [dbo].[Is_Prerequisite_To] AS p
            ON p.Post_Course_Code = i.Course_Code
        WHERE NOT EXISTS (
            SELECT 1
            FROM [dbo].[Enrolls] AS e_pre
            WHERE e_pre.Student_ID = i.Student_ID
                AND e_pre.Course_Code = p.Pre_Course_Code
                AND e_pre.Semester < i.Semester
                AND e_pre.Final_Score > 4.00
        );

        IF @ErrStudentID IS NOT NULL
        BEGIN
            RAISERROR(
                N'Student (ID = %d) cannot enroll in or update course %s (semester %s) because prerequisite course %s was not passed with a score above 4.00 in an earlier semester.',
                16, 1,
                @ErrStudentID, @ErrPostCourse, @ErrSemester, @ErrPreCourse
            );
            IF @@TRANCOUNT > 0
                ROLLBACK TRANSACTION;
            RETURN;
        END;
    END;

    IF EXISTS (SELECT 1 FROM DELETED WHERE Final_Score > 4.00)
    BEGIN
        DECLARE @BreakStudentID    INT;
        DECLARE @BreakPreCourse    NVARCHAR(10);
        DECLARE @BreakPreSemester  NVARCHAR(10);
        DECLARE @BreakPostCourse   NVARCHAR(10);
        DECLARE @BreakPostSemester NVARCHAR(10);

        SELECT TOP (1)
            @BreakStudentID    = CAST(d.Student_ID AS INT),
            @BreakPreCourse    = CAST(d.Course_Code AS NVARCHAR(10)),
            @BreakPreSemester  = CAST(d.Semester AS NVARCHAR(10)),
            @BreakPostCourse   = CAST(e_post.Course_Code AS NVARCHAR(10)),
            @BreakPostSemester = CAST(e_post.Semester AS NVARCHAR(10))
        FROM DELETED AS d
        INNER JOIN [dbo].[Is_Prerequisite_To] AS p
            ON p.Pre_Course_Code = d.Course_Code
        INNER JOIN [dbo].[Enrolls] AS e_post
            ON e_post.Student_ID = d.Student_ID
            AND e_post.Course_Code = p.Post_Course_Code
            AND e_post.Semester > d.Semester
        WHERE d.Final_Score > 4.00
            AND NOT EXISTS (
                SELECT 1
                FROM [dbo].[Enrolls] AS e_pre
                WHERE e_pre.Student_ID = e_post.Student_ID
                    AND e_pre.Course_Code = d.Course_Code
                    AND e_pre.Semester < e_post.Semester
                    AND e_pre.Final_Score > 4.00
            );

        IF @BreakStudentID IS NOT NULL
        BEGIN
            RAISERROR(
                N'Cannot delete or modify the passed enrollment for course %s (semester %s) for student (ID = %d), because this would invalidate the prerequisite for course %s (semester %s).',
                16, 1,
                @BreakPreCourse, @BreakPreSemester, @BreakStudentID, @BreakPostCourse, @BreakPostSemester
            );
            IF @@TRANCOUNT > 0
                ROLLBACK TRANSACTION;
            RETURN;
        END;
    END;
END;
GO

CREATE OR ALTER TRIGGER [dbo].[trg_Attempt_UpdateEnrollFinalScore]
ON [dbo].[Attempt]
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    IF @@ROWCOUNT = 0
        RETURN;

    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM INSERTED)
        AND EXISTS (SELECT 1 FROM DELETED)
        AND NOT (UPDATE(Score) OR UPDATE(Student_ID) OR UPDATE(Quiz_ID))
    BEGIN
        RETURN;
    END;

    UPDATE e
    SET e.Final_Score = calc.New_Final_Score
    FROM [dbo].[Enrolls] AS e
    OUTER APPLY (
        SELECT AVG(CAST(q.Max_Score AS DECIMAL(10, 4))) AS Quiz_Avg
        FROM (
            SELECT MAX(att.Score) AS Max_Score
            FROM [dbo].[Includes] AS i
            INNER JOIN [dbo].[Attempt] AS att
                ON att.Quiz_ID = i.Resource_ID
                AND att.Student_ID = e.Student_ID
            WHERE i.Course_Code = e.Course_Code
                AND i.Semester = e.Semester
                AND i.Education_Program = e.Education_Program
                AND i.Number_Order = e.Number_Order
                AND att.Score IS NOT NULL
            GROUP BY att.Quiz_ID
        ) AS q
    ) AS qa
    OUTER APPLY (
        SELECT AVG(CAST(sub.Final_Score AS DECIMAL(10, 4))) AS Assign_Avg
        FROM [dbo].[Includes] AS i
        INNER JOIN [dbo].[Submission] AS sub
            ON sub.Assignment_ID = i.Resource_ID
            AND sub.Student_ID = e.Student_ID
        WHERE i.Course_Code = e.Course_Code
            AND i.Semester = e.Semester
            AND i.Education_Program = e.Education_Program
            AND i.Number_Order = e.Number_Order
            AND sub.Final_Score IS NOT NULL
    ) AS aa
    CROSS APPLY (
        SELECT CAST(
            ROUND(
                CASE
                    WHEN qa.Quiz_Avg IS NOT NULL AND aa.Assign_Avg IS NOT NULL
                        THEN (qa.Quiz_Avg + aa.Assign_Avg * 2.0) / 3.0
                    ELSE COALESCE(qa.Quiz_Avg, aa.Assign_Avg)
                END,
                2
            ) AS DECIMAL(4, 2)
        ) AS New_Final_Score
    ) AS calc
    WHERE EXISTS (
        SELECT 1
        FROM (
            SELECT Student_ID, Quiz_ID
            FROM INSERTED
            WHERE Score IS NOT NULL
            UNION ALL
            SELECT Student_ID, Quiz_ID
            FROM DELETED
            WHERE Score IS NOT NULL
        ) AS chg
        INNER JOIN [dbo].[Includes] AS i
            ON i.Resource_ID = chg.Quiz_ID
        WHERE chg.Student_ID = e.Student_ID
            AND i.Course_Code = e.Course_Code
            AND i.Semester = e.Semester
            AND i.Education_Program = e.Education_Program
            AND i.Number_Order = e.Number_Order
    )
    AND (
        e.Final_Score <> calc.New_Final_Score
        OR (e.Final_Score IS NULL AND calc.New_Final_Score IS NOT NULL)
        OR (e.Final_Score IS NOT NULL AND calc.New_Final_Score IS NULL)
    );
END;
GO

CREATE OR ALTER TRIGGER [dbo].[trg_Submission_UpdateEnrollFinalScore]
ON [dbo].[Submission]
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    IF @@ROWCOUNT = 0
        RETURN;

    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM INSERTED)
        AND EXISTS (SELECT 1 FROM DELETED)
        AND NOT (UPDATE(Final_Score) OR UPDATE(Student_ID) OR UPDATE(Assignment_ID))
    BEGIN
        RETURN;
    END;

    UPDATE e
    SET e.Final_Score = calc.New_Final_Score
    FROM [dbo].[Enrolls] AS e
    OUTER APPLY (
        SELECT AVG(CAST(q.Max_Score AS DECIMAL(10, 4))) AS Quiz_Avg
        FROM (
            SELECT MAX(att.Score) AS Max_Score
            FROM [dbo].[Includes] AS i
            INNER JOIN [dbo].[Attempt] AS att
                ON att.Quiz_ID = i.Resource_ID
                AND att.Student_ID = e.Student_ID
            WHERE i.Course_Code = e.Course_Code
                AND i.Semester = e.Semester
                AND i.Education_Program = e.Education_Program
                AND i.Number_Order = e.Number_Order
                AND att.Score IS NOT NULL
            GROUP BY att.Quiz_ID
        ) AS q
    ) AS qa
    OUTER APPLY (
        SELECT AVG(CAST(sub.Final_Score AS DECIMAL(10, 4))) AS Assign_Avg
        FROM [dbo].[Includes] AS i
        INNER JOIN [dbo].[Submission] AS sub
            ON sub.Assignment_ID = i.Resource_ID
            AND sub.Student_ID = e.Student_ID
        WHERE i.Course_Code = e.Course_Code
            AND i.Semester = e.Semester
            AND i.Education_Program = e.Education_Program
            AND i.Number_Order = e.Number_Order
            AND sub.Final_Score IS NOT NULL
    ) AS aa
    CROSS APPLY (
        SELECT CAST(
            ROUND(
                CASE
                    WHEN qa.Quiz_Avg IS NOT NULL AND aa.Assign_Avg IS NOT NULL
                        THEN (qa.Quiz_Avg + aa.Assign_Avg * 2.0) / 3.0
                    ELSE COALESCE(qa.Quiz_Avg, aa.Assign_Avg)
                END,
                2
            ) AS DECIMAL(4, 2)
        ) AS New_Final_Score
    ) AS calc
    WHERE EXISTS (
        SELECT 1
        FROM (
            SELECT Student_ID, Assignment_ID
            FROM INSERTED
            WHERE Final_Score IS NOT NULL
            UNION ALL
            SELECT Student_ID, Assignment_ID
            FROM DELETED
            WHERE Final_Score IS NOT NULL
        ) AS chg
        INNER JOIN [dbo].[Includes] AS i
            ON i.Resource_ID = chg.Assignment_ID
        WHERE chg.Student_ID = e.Student_ID
            AND i.Course_Code = e.Course_Code
            AND i.Semester = e.Semester
            AND i.Education_Program = e.Education_Program
            AND i.Number_Order = e.Number_Order
    )
    AND (
        e.Final_Score <> calc.New_Final_Score
        OR (e.Final_Score IS NULL AND calc.New_Final_Score IS NOT NULL)
        OR (e.Final_Score IS NOT NULL AND calc.New_Final_Score IS NULL)
    );
END;
GO

CREATE OR ALTER TRIGGER [dbo].[trg_Enrolls_UpdateStudentTotalCredits]
ON [dbo].[Enrolls]
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    IF @@ROWCOUNT = 0
        RETURN;

    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM INSERTED)
        AND EXISTS (SELECT 1 FROM DELETED)
        AND NOT UPDATE(Final_Score)
        AND NOT UPDATE(Student_ID)
        AND NOT UPDATE(Course_Code)
    BEGIN
        RETURN;
    END;

    WITH AffectedStudents AS (
        SELECT Student_ID
        FROM INSERTED
        UNION
        SELECT Student_ID
        FROM DELETED
    ),
    StudentCreditTotals AS (
        SELECT
            a.Student_ID,
            ISNULL(SUM(c.Number_Of_Credits), 0) AS New_Total_Credits
        FROM AffectedStudents AS a
        LEFT JOIN (
            SELECT DISTINCT
                e.Student_ID,
                e.Course_Code
            FROM [dbo].[Enrolls] AS e
            WHERE e.Final_Score > 4.00
                AND e.Student_ID IN (SELECT Student_ID FROM AffectedStudents)
        ) AS passed
            ON a.Student_ID = passed.Student_ID
        LEFT JOIN [dbo].[Course] AS c
            ON passed.Course_Code = c.Code
        GROUP BY a.Student_ID
    )
    UPDATE s
    SET s.Total_Credits = t.New_Total_Credits
    FROM [dbo].[Student] AS s
    INNER JOIN StudentCreditTotals AS t
        ON s.ID = t.Student_ID
    WHERE ISNULL(s.Total_Credits, -1) <> t.New_Total_Credits;
END;
GO

CREATE OR ALTER TRIGGER [dbo].[trg_Course_UpdateStudentTotalCredits]
ON [dbo].[Course]
AFTER UPDATE
AS
BEGIN
    IF @@ROWCOUNT = 0
        RETURN;

    SET NOCOUNT ON;

    IF NOT UPDATE(Number_Of_Credits)
        RETURN;

    WITH ChangedCourses AS (
        SELECT i.Code
        FROM INSERTED AS i
        INNER JOIN DELETED AS d
            ON i.Code = d.Code
        WHERE i.Number_Of_Credits <> d.Number_Of_Credits
    ),
    AffectedStudents AS (
        SELECT DISTINCT e.Student_ID
        FROM [dbo].[Enrolls] AS e
        INNER JOIN ChangedCourses AS cc
            ON e.Course_Code = cc.Code
        WHERE e.Final_Score > 4.00
    ),
    StudentCreditTotals AS (
        SELECT
            a.Student_ID,
            ISNULL(SUM(c.Number_Of_Credits), 0) AS New_Total_Credits
        FROM AffectedStudents AS a
        LEFT JOIN (
            SELECT DISTINCT
                e.Student_ID,
                e.Course_Code
            FROM [dbo].[Enrolls] AS e
            WHERE e.Final_Score > 4.00
                AND e.Student_ID IN (SELECT Student_ID FROM AffectedStudents)
        ) AS passed
            ON a.Student_ID = passed.Student_ID
        LEFT JOIN [dbo].[Course] AS c
            ON passed.Course_Code = c.Code
        GROUP BY a.Student_ID
    )
    UPDATE s
    SET s.Total_Credits = t.New_Total_Credits
    FROM [dbo].[Student] AS s
    INNER JOIN StudentCreditTotals AS t
        ON s.ID = t.Student_ID
    WHERE ISNULL(s.Total_Credits, -1) <> t.New_Total_Credits;
END;
GO
