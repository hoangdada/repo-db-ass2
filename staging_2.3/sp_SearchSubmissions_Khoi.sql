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
    INNER JOIN dbo.Enrolls AS E
        ON E.Student_ID = S.Student_ID
    INNER JOIN dbo.Includes AS I
        ON I.Resource_ID = S.Assignment_ID
       AND I.Course_Code = E.Course_Code
       AND I.Semester = E.Semester
       AND I.Education_Program = E.Education_Program
       AND I.Number_Order = E.Number_Order
    INNER JOIN dbo.Course AS C
        ON I.Course_Code = C.Code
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
    WHERE (@Course_Code IS NULL OR I.Course_Code = @Course_Code)
      AND (@Semester IS NULL OR I.Semester = @Semester)
      AND (@Assignment_ID IS NULL OR S.Assignment_ID = @Assignment_ID)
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