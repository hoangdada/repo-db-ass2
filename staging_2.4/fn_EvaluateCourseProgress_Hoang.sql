USE bk_db_ass2;
GO

CREATE OR ALTER FUNCTION [dbo].[fn_EvaluateCourseProgress] (
    @Student_ID   SMALLINT,
    @Course_Code  CHAR(6),
    @Semester     VARCHAR(10)
)
RETURNS DECIMAL(5, 2)
AS
BEGIN
    IF @Student_ID IS NULL OR @Course_Code IS NULL OR @Semester IS NULL
        RETURN -1.00;

    DECLARE @Education_Program VARCHAR(10);
    DECLARE @Number_Order VARCHAR(10);

    SELECT
        @Education_Program = e.Education_Program,
        @Number_Order = e.Number_Order
    FROM [dbo].[Enrolls] AS e
    WHERE e.Student_ID = @Student_ID
        AND e.Course_Code = @Course_Code
        AND e.Semester = @Semester;

    IF @Number_Order IS NULL
        RETURN -1.00;

    DECLARE @Total_Items INT = 0;
    DECLARE @Completed_Items INT = 0;
    DECLARE @Resource_ID SMALLINT;
    DECLARE @Item_Type CHAR(1);
    DECLARE @Grade_To_Pass DECIMAL(4, 2);
    DECLARE @Review_Require INT;
    DECLARE @Max_Score DECIMAL(4, 2);

    DECLARE cur_items CURSOR LOCAL FAST_FORWARD FOR
        SELECT
            i.Resource_ID,
            CASE WHEN q.ID IS NOT NULL THEN 'Q' ELSE 'A' END,
            q.Grade_To_Pass,
            a.Number_Of_Review_Require
        FROM [dbo].[Includes] AS i
        LEFT JOIN [dbo].[Quiz] AS q
            ON q.ID = i.Resource_ID
        LEFT JOIN [dbo].[Assignment] AS a
            ON a.ID = i.Resource_ID
        WHERE i.Course_Code = @Course_Code
            AND i.Semester = @Semester
            AND i.Education_Program = @Education_Program
            AND i.Number_Order = @Number_Order
            AND (q.ID IS NOT NULL OR a.ID IS NOT NULL);

    OPEN cur_items;
    FETCH NEXT FROM cur_items
        INTO @Resource_ID, @Item_Type, @Grade_To_Pass, @Review_Require;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @Total_Items += 1;

        IF @Item_Type = 'Q'
        BEGIN
            SELECT @Max_Score = MAX(att.Score)
            FROM [dbo].[Attempt] AS att
            WHERE att.Student_ID = @Student_ID
                AND att.Quiz_ID = @Resource_ID
                AND att.Score IS NOT NULL;

            IF @Max_Score > @Grade_To_Pass
                SET @Completed_Items += 1;
        END
        ELSE
        BEGIN
            IF EXISTS (
                SELECT 1
                FROM [dbo].[Submission] AS sub
                WHERE sub.Assignment_ID = @Resource_ID
                    AND sub.Student_ID = @Student_ID
            )
            AND (
                SELECT COUNT(*)
                FROM [dbo].[Peer_review] AS pr
                WHERE pr.Student_ID_Review = @Student_ID
                    AND pr.Assignment_ID = @Resource_ID
            ) >= @Review_Require
            BEGIN
                SET @Completed_Items += 1;
            END;
        END;

        FETCH NEXT FROM cur_items
            INTO @Resource_ID, @Item_Type, @Grade_To_Pass, @Review_Require;
    END;

    CLOSE cur_items;
    DEALLOCATE cur_items;

    IF @Total_Items = 0
        RETURN 0.00;

    RETURN CAST(ROUND(100.0 * @Completed_Items / @Total_Items, 2) AS DECIMAL(5, 2));
END;
GO
