USE bk_db_ass2;
GO

CREATE OR ALTER TRIGGER dbo.trg_Enrolls_UpdateStudentTotalCredits
ON dbo.Enrolls
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    IF @@ROWCOUNT = 0
        RETURN;

    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM inserted)
       AND EXISTS (SELECT 1 FROM deleted)
       AND NOT UPDATE(Final_Score)
       AND NOT UPDATE(Student_ID)
       AND NOT UPDATE(Course_Code)
       RETURN;

    WITH 
    AffectedStudents AS (
        SELECT Student_ID FROM inserted
        UNION
        SELECT Student_ID FROM deleted
    ),
    StudentCreditTotals AS (
        SELECT
            a.Student_ID,
            ISNULL(SUM(c.Number_Of_Credits), 0) AS New_Total_Credits -- Sum the total credits of passed courses
        FROM AffectedStudents AS a
        LEFT JOIN (
            -- Filter out courses that each affected student has passed
            SELECT DISTINCT
                e.Student_ID,
                e.Course_Code
            FROM dbo.Enrolls AS e
            WHERE e.Final_Score > 4.00
              AND e.Student_ID IN (SELECT Student_ID FROM AffectedStudents)
        ) AS passed
            ON a.Student_ID = passed.Student_ID
        LEFT JOIN dbo.Course AS c
            ON passed.Course_Code = c.Code
        GROUP BY a.Student_ID
    )
    UPDATE s
    SET s.Total_Credits = t.New_Total_Credits
    FROM dbo.Student AS s
    INNER JOIN StudentCreditTotals AS t
        ON s.ID = t.Student_ID
    WHERE ISNULL(s.Total_Credits, -1) <> t.New_Total_Credits;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_Course_UpdateStudentTotalCredits
ON dbo.Course
AFTER UPDATE
AS
BEGIN
    IF @@ROWCOUNT = 0
        RETURN;

    SET NOCOUNT ON;

    IF NOT UPDATE(Number_Of_Credits)
        RETURN;

    WITH
    ChangedCourses AS (
        SELECT i.Code
        FROM inserted AS i
        INNER JOIN deleted AS d
            ON i.Code = d.Code
        WHERE i.Number_Of_Credits <> d.Number_Of_Credits
    ),
    -- Copy from trigger above
    AffectedStudents AS (
        SELECT DISTINCT e.Student_ID
        FROM dbo.Enrolls AS e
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
            FROM dbo.Enrolls AS e
            WHERE e.Final_Score > 4.00
              AND e.Student_ID IN (SELECT Student_ID FROM AffectedStudents)
        ) AS passed
            ON a.Student_ID = passed.Student_ID
        LEFT JOIN dbo.Course AS c
            ON passed.Course_Code = c.Code
        GROUP BY a.Student_ID
    )
    UPDATE s
    SET s.Total_Credits = t.New_Total_Credits
    FROM dbo.Student AS s
    INNER JOIN StudentCreditTotals AS t
        ON s.ID = t.Student_ID
    WHERE ISNULL(s.Total_Credits, -1) <> t.New_Total_Credits;
END;
GO