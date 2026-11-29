CREATE OR ALTER TRIGGER trg_IsPrerequisiteTo_NoCycle
ON Is_Prerequisite_To
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM INSERTED)
        RETURN;
    
    DECLARE @HasCycle BIT = 0;

    -- Recursive to detect cycles
    WITH PrereqPath AS (
        -- Anchor: start from newly inserted/updated edges
        SELECT
            i.Pre_Course_Code AS Start_Course,
            i.Post_Course_Code AS Current_Course,
            CAST(',' + i.Pre_Course_Code + ',' + i.Post_Course_Code + ',' AS VARCHAR(MAX)) AS Path,
            CASE
                WHEN i.Pre_Course_Code = i.Post_Course_Code THEN 1
                ELSE 0
            END AS Is_Cycle
        FROM INSERTED i

        UNION ALL

        -- Recursive: follow outgoing edges from Current_Course
        SELECT 
            p.Start_Course,
            t.Post_Course_Code AS Current_Course,
            p.Path + t.Post_Course_Code + ',',
            CASE
                WHEN CHARINDEX(',' + t.Post_Course_Code + ',', p.Path) > 0 THEN 1
                ELSE 0
            END AS Is_Cycle
        FROM PrereqPath p JOIN Is_Prerequisite_To t ON p.Current_Course = t.Pre_Course_Code
        WHERE p.Is_Cycle = 0
    )
    SELECT TOP (1) @HasCycle = 1
    FROM PrereqPath
    WHERE Is_Cycle = 1

    IF @HasCycle = 1
    BEGIN
        ROLLBACK TRANSACTION;
        RAISERROR(N'Error: Circular prerequisite dependency detected.', 16, 1);  
    END;
END;
GO