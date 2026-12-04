USE bk_db_ass2;
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_SearchSubmissions]
    @Course_Code    CHAR(6)         = NULL,
    @Semester       VARCHAR(10)     = NULL,
    @Assignment_ID  SMALLINT        = NULL,
    @Student_ID     SMALLINT        = NULL,
    @Keyword        NVARCHAR(250)   = NULL,
    @Submit_Status  VARCHAR(10)     = NULL,
    @Grade_Status   VARCHAR(10)     = NULL,
    @Sort_By        VARCHAR(20)     = 'SUBMIT_DESC'
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        S.ID AS Submission_ID,
        S.Assignment_ID,
        S.Student_ID,
        CONCAT_WS(N' ', P.Last_Name, NULLIF(LTRIM(RTRIM(P.Middle_Name)), N''), P.First_Name) AS Student_Name,
        I.Course_Code,
        I.Semester,
        I.Number_Order,
        R.Title AS Assignment_Title,
        S.Title AS Submission_Title,
        S.Submit_Time,
        A.Deadline,
        CASE
            WHEN S.Submit_Time <= A.Deadline THEN N'Đúng hạn'
            ELSE N'Trễ hạn'
        END AS Submit_Status,
        ISNULL(F.File_Count, 0) AS File_Count,
        ISNULL(DR.Done_Reviews, 0) AS Done_Reviews,
        A.Number_Of_Review_Require,
        ISNULL(RR.Received_Reviews, 0) AS Received_Reviews,
        S.Final_Score
    FROM dbo.Submission AS S
    INNER JOIN dbo.Student AS ST
        ON S.Student_ID = ST.ID
    INNER JOIN dbo.Person AS P
        ON ST.ID = P.ID
    INNER JOIN dbo.Assignment AS A
        ON S.Assignment_ID = A.ID
    INNER JOIN dbo.Resource AS R
        ON A.ID = R.ID
    CROSS APPLY (
        SELECT TOP (1)
            INC.Course_Code,
            INC.Semester,
            INC.Number_Order
        FROM dbo.Includes AS INC
        INNER JOIN dbo.Enrolls AS E
            ON E.Course_Code = INC.Course_Code
           AND E.Semester = INC.Semester
           AND E.Education_Program = INC.Education_Program
           AND E.Number_Order = INC.Number_Order
        WHERE INC.Resource_ID = S.Assignment_ID
          AND E.Student_ID = S.Student_ID
          AND (@Course_Code IS NULL OR INC.Course_Code = @Course_Code)
          AND (@Semester IS NULL OR INC.Semester = @Semester)
        ORDER BY INC.Semester DESC, INC.Course_Code, INC.Education_Program, INC.Number_Order
    ) AS I
    LEFT JOIN (
        SELECT
            Submission_ID,
            Assignment_ID,
            Student_ID,
            COUNT(*) AS File_Count
        FROM dbo.Submission_file_url
        GROUP BY Submission_ID, Assignment_ID, Student_ID
    ) AS F
        ON S.ID = F.Submission_ID
       AND S.Assignment_ID = F.Assignment_ID
       AND S.Student_ID = F.Student_ID
    LEFT JOIN (
        SELECT
            Student_ID_Review,
            Assignment_ID,
            COUNT(*) AS Done_Reviews
        FROM dbo.Peer_review
        GROUP BY Student_ID_Review, Assignment_ID
    ) AS DR
        ON S.Student_ID = DR.Student_ID_Review
       AND S.Assignment_ID = DR.Assignment_ID
    LEFT JOIN (
        SELECT
            Submission_ID,
            Assignment_ID,
            Student_ID_Submit,
            COUNT(*) AS Received_Reviews
        FROM dbo.Peer_review
        GROUP BY Submission_ID, Assignment_ID, Student_ID_Submit
    ) AS RR
        ON S.ID = RR.Submission_ID
       AND S.Assignment_ID = RR.Assignment_ID
       AND S.Student_ID = RR.Student_ID_Submit
    WHERE (@Assignment_ID IS NULL OR S.Assignment_ID = @Assignment_ID)
      AND (@Student_ID IS NULL OR S.Student_ID = @Student_ID)
      AND (
          @Keyword IS NULL
          OR LTRIM(RTRIM(@Keyword)) = N''
          OR S.Title LIKE N'%' + LTRIM(RTRIM(@Keyword)) + N'%'
          OR CONCAT_WS(N' ', P.Last_Name, NULLIF(LTRIM(RTRIM(P.Middle_Name)), N''), P.First_Name)
             LIKE N'%' + LTRIM(RTRIM(@Keyword)) + N'%'
      )
      AND (
          @Submit_Status IS NULL
          OR (@Submit_Status = 'ON_TIME' AND S.Submit_Time <= A.Deadline)
          OR (@Submit_Status = 'LATE'    AND S.Submit_Time >  A.Deadline)
      )
      AND (
          @Grade_Status IS NULL
          OR (@Grade_Status = 'GRADED'   AND S.Final_Score IS NOT NULL)
          OR (@Grade_Status = 'UNGRADED' AND S.Final_Score IS NULL)
      )
    ORDER BY
        CASE WHEN @Sort_By = 'SUBMIT_DESC' THEN S.Submit_Time END DESC,
        CASE WHEN @Sort_By = 'SUBMIT_ASC'  THEN S.Submit_Time END ASC,
        CASE WHEN @Sort_By = 'SCORE_DESC'  THEN S.Final_Score END DESC,
        CASE WHEN @Sort_By = 'SCORE_ASC'   THEN S.Final_Score END ASC,
        CASE WHEN @Sort_By = 'TITLE_ASC'   THEN S.Title END ASC,
        CASE WHEN @Sort_By = 'TITLE_DESC'  THEN S.Title END DESC,
        S.ID ASC;

END;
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

    WITH DistinctAssignmentCourse AS (
        SELECT DISTINCT
            i.Resource_ID,
            i.Course_Code,
            i.Semester
        FROM [dbo].[Includes] AS i
    ),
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
        AND (
            inc.Course_Code IS NULL
            OR EXISTS (
                SELECT 1
                FROM dbo.Includes AS session_assignment
                INNER JOIN dbo.Enrolls AS e
                    ON e.Course_Code = session_assignment.Course_Code
                   AND e.Semester = session_assignment.Semester
                   AND e.Education_Program = session_assignment.Education_Program
                   AND e.Number_Order = session_assignment.Number_Order
                WHERE session_assignment.Resource_ID = a.ID
                  AND session_assignment.Course_Code = inc.Course_Code
                  AND session_assignment.Semester = inc.Semester
                  AND e.Student_ID = sub.Student_ID
            )
        )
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
