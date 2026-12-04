USE bk_db_ass2;
GO

CREATE OR ALTER FUNCTION [dbo].[fn_CalculateStudentGPA]
(
    @Student_ID SMALLINT,
    @Semester VARCHAR(10)
)
RETURNS DECIMAL(4, 2)
AS
BEGIN
    IF @Student_ID IS NULL OR NOT EXISTS (SELECT 1 FROM [dbo].[Student] WHERE ID = @Student_ID)
    BEGIN
        RETURN CAST(-1.00 AS DECIMAL(4, 2));
    END;

    IF @Semester IS NOT NULL AND (DATALENGTH(@Semester) <> 3 OR @Semester NOT LIKE '[0-9][0-9][1-3]')
    BEGIN
        RETURN CAST(-1.00 AS DECIMAL(4, 2));
    END;

    DECLARE @CourseScore    DECIMAL(4, 2);
    DECLARE @CourseCredits  TINYINT;
    DECLARE @WeightedSum    DECIMAL(12, 4) = 0.0000;
    DECLARE @TotalCredits   INT = 0;

    -- Declare LOCAL FAST_FORWARD cursor:
    DECLARE course_cursor CURSOR LOCAL FAST_FORWARD FOR
        SELECT MAX(e.Final_Score) AS Course_Score, c.Number_Of_Credits 
        FROM [dbo].[Enrolls] AS e JOIN [dbo].[Course] AS c ON e.Course_Code = c.Code
        WHERE e.Student_ID = @Student_ID AND e.Final_Score IS NOT NULL
            AND (@Semester IS NULL OR e.Semester = @Semester)
        GROUP BY e.Course_Code, c.Number_Of_Credits;

    OPEN course_cursor;
    FETCH NEXT FROM course_cursor INTO @CourseScore, @CourseCredits;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        IF @CourseScore IS NOT NULL AND @CourseCredits > 0
        BEGIN
            SET @WeightedSum += @CourseScore * @CourseCredits;
            SET @TotalCredits += @CourseCredits;
        END;

        FETCH NEXT FROM course_cursor INTO @CourseScore, @CourseCredits;
    END;    

    CLOSE course_cursor;
    DEALLOCATE course_cursor;

    IF @TotalCredits = 0
    BEGIN
        RETURN CAST(0.00 AS DECIMAL(4, 2));
    END;

    RETURN CAST(ROUND(@WeightedSum / @TotalCredits, 2) AS DECIMAL(4, 2));
END;
GO