USE bk_db_ass2;
GO

CREATE OR ALTER TRIGGER [dbo].[trg_Enrolls_CheckPrerequisite]
ON [dbo].[Enrolls]
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- Bỏ qua nếu lệnh DML không tác động dòng nào
    IF NOT EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted)
    BEGIN
        RETURN;
    END;

    --(INSERT / UPDATE)
    
    IF EXISTS (SELECT 1 FROM inserted)
    BEGIN
        DECLARE @ErrStudentID  INT;
        DECLARE @ErrPostCourse NVARCHAR(10);
        DECLARE @ErrSemester   NVARCHAR(10);
        DECLARE @ErrPreCourse  NVARCHAR(10);

        SELECT TOP 1
            @ErrStudentID  = CAST(i.Student_ID AS INT),
            @ErrPostCourse = CAST(i.Course_Code AS NVARCHAR(10)),
            @ErrSemester   = CAST(i.Semester AS NVARCHAR(10)),
            @ErrPreCourse  = CAST(p.Pre_Course_Code AS NVARCHAR(10))
        FROM inserted AS i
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
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
            RETURN;
        END;
    END;

    --(DELETE / UPDATE)
    IF EXISTS (SELECT 1 FROM deleted WHERE Final_Score > 4.00)
    BEGIN
        DECLARE @BreakStudentID    INT;
        DECLARE @BreakPreCourse    NVARCHAR(10);
        DECLARE @BreakPreSemester  NVARCHAR(10);
        DECLARE @BreakPostCourse   NVARCHAR(10);
        DECLARE @BreakPostSemester NVARCHAR(10);

        SELECT TOP 1
            @BreakStudentID    = CAST(d.Student_ID AS INT),
            @BreakPreCourse    = CAST(d.Course_Code AS NVARCHAR(10)),
            @BreakPreSemester  = CAST(d.Semester AS NVARCHAR(10)),
            @BreakPostCourse   = CAST(e_post.Course_Code AS NVARCHAR(10)),
            @BreakPostSemester = CAST(e_post.Semester AS NVARCHAR(10))
        FROM deleted AS d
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
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
            RETURN;
        END;
    END;
END;
GO