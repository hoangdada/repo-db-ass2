const lookups = `
  SELECT
    s.ID AS id,
    CONCAT_WS(N' ', p.Last_Name, NULLIF(LTRIM(RTRIM(p.Middle_Name)), N''), p.First_Name) AS fullName,
    s.Academic_Year AS academicYear,
    s.Total_Credits AS totalCredits
  FROM dbo.Student AS s
  JOIN dbo.Person AS p ON p.ID = s.ID
  ORDER BY s.ID;

  SELECT RTRIM(Code) AS code, Title AS title, Number_Of_Credits AS credits, Department_ID AS departmentId
  FROM dbo.Course
  ORDER BY Code;

  SELECT DISTINCT Semester AS semester FROM dbo.Session ORDER BY semester DESC;

  SELECT ID AS id, Name AS name FROM dbo.Department ORDER BY Name, ID;

  WITH AssignmentCourses AS (
    SELECT DISTINCT Resource_ID, Course_Code, Semester
    FROM dbo.Includes
  )
  SELECT
    a.ID AS id,
    r.Title AS title,
    a.Deadline AS deadline,
    a.Number_Of_Review_Require AS reviewRequire,
    COALESCE(c.courseCodes, N'') AS courseCodes
  FROM dbo.Assignment AS a
  JOIN dbo.Resource AS r ON r.ID = a.ID
  OUTER APPLY (
    SELECT STRING_AGG(CONVERT(NVARCHAR(MAX), CONCAT(RTRIM(i.Course_Code), ' (', i.Semester, ')')), ', ')
      WITHIN GROUP (ORDER BY i.Course_Code, i.Semester) AS courseCodes
    FROM AssignmentCourses AS i
    WHERE i.Resource_ID = a.ID
  ) AS c
  ORDER BY a.ID;
`;

const studentSummary = `
  SELECT
    s.Total_Credits,
    dbo.fn_CalculateStudentGPA(s.ID, NULL) AS cumulativeGpa,
    dbo.fn_CalculateStudentGPA(s.ID, @Semester) AS semesterGpa,
    dbo.fn_EvaluateCourseProgress(s.ID, @Course_Code, @Semester) AS courseProgress
  FROM dbo.Student AS s
  WHERE s.ID = @Student_ID;
`;

module.exports = { lookups, studentSummary };
