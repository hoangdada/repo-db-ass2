USE bk_db_ass2;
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
