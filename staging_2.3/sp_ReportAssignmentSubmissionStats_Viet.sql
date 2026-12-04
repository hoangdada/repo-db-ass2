USE bk_db_ass2;
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_ReportAssignmentSubmissionStats]
    @Department_ID   SMALLINT      = NULL,
    @Course_Code     CHAR(6)       = NULL,
    @Semester        VARCHAR(10)   = NULL,
    @Min_Submissions INT           = 0,
    @Min_Late_Count  INT           = 0,
    @Min_Avg_Score   DECIMAL(4, 2) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    -- CTE 1: Khử trùng lặp theo (Resource_ID, Course_Code, Semester)
    -- Tránh nhân bản bài nộp & tên SV khi 1 Assignment dùng chung cho nhiều Session (VD: Ass 7, Ass 8)
    WITH DistinctAssignmentCourse AS (
        SELECT DISTINCT
            i.Resource_ID,
            i.Course_Code,
            i.Semester
        FROM [dbo].[Includes] AS i
    ),
    -- CTE 2: Gom tổng số lượt Peer_review theo từng bài nộp trước khi JOIN
    -- Tránh nhân bản dòng Submission khi 1 bài nộp được nhiều bạn đánh giá chéo
    ReviewPerSubmission AS (
        SELECT
            pr.Submission_ID,
            pr.Assignment_ID,
            pr.Student_ID_Submit,
            COUNT(*) AS Review_Count
        FROM [dbo].[Peer_review] AS pr
        GROUP BY
            pr.Submission_ID,
            pr.Assignment_ID,
            pr.Student_ID_Submit
    )
    SELECT
        a.ID AS Assignment_ID,
        r.Title AS Assignment_Title,
        inc.Course_Code,
        inc.Semester,
        a.Deadline,
        COUNT(sub.ID) AS Submission_Count,
        SUM(
            CASE
                WHEN sub.ID IS NOT NULL AND sub.Submit_Time > a.Deadline THEN 1
                ELSE 0
            END
        ) AS Late_Count,
        CAST(
            CASE
                WHEN COUNT(sub.ID) = 0 THEN 0.00
                ELSE ROUND(
                    SUM(
                        CASE
                            WHEN sub.ID IS NOT NULL AND sub.Submit_Time > a.Deadline THEN 1.0
                            ELSE 0.0
                        END
                    ) * 100.0 / COUNT(sub.ID),
                    2
                )
            END
            AS DECIMAL(5, 2)
        ) AS Late_Rate_Pct,
        COUNT(sub.Final_Score) AS Graded_Count,
        CAST(
            ROUND(AVG(CAST(sub.Final_Score AS DECIMAL(10, 4))), 2)
            AS DECIMAL(4, 2)
        ) AS Avg_Score,
        MIN(sub.Final_Score) AS Min_Score,
        MAX(sub.Final_Score) AS Max_Score,
        SUM(ISNULL(pr.Review_Count, 0)) AS Total_Reviews,
        ISNULL(
            STRING_AGG(
                CAST(
                    CASE
                        WHEN p.ID IS NULL THEN NULL
                        ELSE CONCAT_WS(
                            N' ',
                            p.Last_Name,
                            NULLIF(LTRIM(RTRIM(p.Middle_Name)), N''),
                            p.First_Name
                        )
                    END
                    AS NVARCHAR(MAX)
                ),
                N', '
            ) WITHIN GROUP (ORDER BY p.First_Name ASC, p.Last_Name ASC, p.ID ASC),
            N'Chưa có'
        ) AS Submitted_Students
    FROM [dbo].[Assignment] AS a
    INNER JOIN [dbo].[Resource] AS r
        ON r.ID = a.ID
    LEFT JOIN DistinctAssignmentCourse AS inc
        ON inc.Resource_ID = a.ID
    LEFT JOIN [dbo].[Course] AS c
        ON c.Code = inc.Course_Code
    LEFT JOIN [dbo].[Department] AS d
        ON d.ID = c.Department_ID
    LEFT JOIN [dbo].[Submission] AS sub
        ON sub.Assignment_ID = a.ID
    LEFT JOIN [dbo].[Student] AS st
        ON st.ID = sub.Student_ID
    LEFT JOIN [dbo].[Person] AS p
        ON p.ID = st.ID
    LEFT JOIN ReviewPerSubmission AS pr
        ON pr.Submission_ID = sub.ID
        AND pr.Assignment_ID = sub.Assignment_ID
        AND pr.Student_ID_Submit = sub.Student_ID
    WHERE (@Department_ID IS NULL OR d.ID = @Department_ID)
      AND (@Course_Code   IS NULL OR inc.Course_Code = @Course_Code)
      AND (@Semester      IS NULL OR inc.Semester = @Semester)
    GROUP BY
        a.ID,
        r.Title,
        inc.Course_Code,
        inc.Semester,
        a.Deadline
    HAVING COUNT(sub.ID) >= ISNULL(@Min_Submissions, 0)
       AND SUM(
               CASE
                   WHEN sub.ID IS NOT NULL AND sub.Submit_Time > a.Deadline THEN 1
                   ELSE 0
               END
           ) >= ISNULL(@Min_Late_Count, 0)
       AND (
               @Min_Avg_Score IS NULL
               OR AVG(CAST(sub.Final_Score AS DECIMAL(10, 4))) >= @Min_Avg_Score
           )
    ORDER BY
        Submission_Count DESC,
        Late_Count DESC,
        Assignment_ID ASC;
END;
GO