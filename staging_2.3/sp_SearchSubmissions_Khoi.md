# Section 2.3 (Procedure 1): `sp_SearchSubmissions`

- **Author:** Hoang Lam Dang Khoi (`2452575`)
- **Git Branch:** `2.3/search-submissions-khoi`
- **Deliverables:**
  - `staging_2.3/sp_SearchSubmissions_Khoi.sql`
  - `staging_2.3/sp_SearchSubmissions_Khoi.md`

---

## 1. Business Purpose & System Role

- The stored procedure `[dbo].[sp_SearchSubmissions]` provides a submission list at the granularity of **`1 row = 1 Submission`**, directly serving **Screen 3.2 (Submission List)** in the Web Application:
  - **Student Perspective:** Passes their own `@Student_ID` to look up submitted assignments, check on-time vs. late status, verify attached file counts and completed peer reviews against requirements, and retrieve the composite primary key `(Submission_ID, Assignment_ID, Student_ID)` to invoke Update/Delete procedures from Section 2.1.
  - **Instructor Perspective:** Leaves `@Student_ID = NULL` to view all submissions across the class, quickly filters by course, semester, assignment, title/student name keyword, or ungraded status, and sorts submissions to grade them directly.
- **Handling Key Edge Cases:**
  - Joins `Enrolls` with `Includes` on all 4 session key columns (`Course_Code`, `Semester`, `Education_Program`, `Number_Order`) to match the exact class section each student enrolled in, preventing duplicate rows for assignments shared across multiple sections (`Ass 7`, `Ass 8` between `CC01` and `CC06`).
  - Uses `LEFT JOIN` with grouped subqueries on `Submission_file_url` and `Peer_review` to preserve submissions that have `0` attached files or `0` peer reviews (`SV6`).
  - Defines `Submit_Time <= Deadline` as **`Đúng hạn` (`ON_TIME`)**, ensuring boundary submissions submitted at the exact deadline timestamp (`SV7`) are properly classified as on time.

---

## 2. Parameters & Output Columns

### 2.1. Input Parameters

| Parameter | Data Type | Default | Description & Usage |
| :--- | :--- | :--- | :--- |
| `@Course_Code` | `CHAR(6)` | `NULL` | Filters by course code (e.g., `'CO2013'`). Ignored when `NULL`. |
| `@Semester` | `VARCHAR(10)` | `NULL` | Filters by semester (e.g., `'261'`). Ignored when `NULL`. |
| `@Assignment_ID` | `SMALLINT` | `NULL` | Filters by a specific assignment ID (e.g., `7`). Ignored when `NULL`. |
| `@Student_ID` | `SMALLINT` | `NULL` | Students pass their own `ID` to view personal submissions; instructors leave `NULL` to view all submissions in the class. |
| `@Keyword` | `NVARCHAR(250)` | `NULL` | Performs a trimmed partial match (`LIKE`) against either the **submission title** (`Submission.Title`) or the **student's full Vietnamese name**. |
| `@Submit_Status` | `VARCHAR(10)` | `NULL` | Filters by submission timeliness: `'ON_TIME'` (`Submit_Time <= Deadline`) or `'LATE'` (`Submit_Time > Deadline`). |
| `@Grade_Status` | `VARCHAR(10)` | `NULL` | Filters by grading state: `'GRADED'` (`Final_Score IS NOT NULL`) or `'UNGRADED'` (`Final_Score IS NULL`). |
| `@Sort_By` | `VARCHAR(20)` | `'SUBMIT_DESC'` | Static multi-branch `CASE` sorting without Dynamic SQL:<br>- `'SUBMIT_DESC'` / `'SUBMIT_ASC'`: Sort by `Submit_Time` descending / ascending.<br>- `'SCORE_DESC'` / `'SCORE_ASC'`: Sort by `Final_Score` descending / ascending.<br>- `'TITLE_ASC'` / `'TITLE_DESC'`: Sort by `Submission.Title` ascending / descending. |

### 2.2. Output Columns

| Column Alias | Source / Calculation | Description |
| :--- | :--- | :--- |
| `Submission_ID`, `Assignment_ID`, `Student_ID` | `Submission` | Composite primary key passed directly to Section 2.1 CRUD/grading procedures. |
| `Student_Name` | `Person` (`Last_Name`, `Middle_Name`, `First_Name`) | Student's full name formatted in standard Vietnamese order. |
| `Course_Code`, `Semester`, `Number_Order` | `Includes` / `Enrolls` | Exact course code, semester, and class section enrolled by the student. |
| `Assignment_Title` | `Resource.Title` | Title of the assignment. |
| `Submission_Title` | `Submission.Title` | Title of the student's submission. |
| `Submit_Time`, `Deadline` | `Submission`, `Assignment` | Submission timestamp and assignment deadline timestamp. |
| `Submit_Status` | `CASE WHEN Submit_Time <= Deadline` | Returns `N'Đúng hạn'` (On time) or `N'Trễ hạn'` (Late). |
| `File_Count` | `COUNT` on `Submission_file_url` | Number of attached file URLs (`0` if none). |
| `Done_Reviews` | `COUNT` on `Peer_review` (as reviewer) | Number of peer reviews this student has completed for this assignment. |
| `Number_Of_Review_Require` | `Assignment` | Minimum peer reviews required before the student is eligible for grading. |
| `Received_Reviews` | `COUNT` on `Peer_review` (as submitter) | Number of peer reviews received on this submission. |
| `Final_Score` | `Submission.Final_Score` | Final grade assigned by the instructor (`NULL` if not yet graded). |

---

## 3. Presentation Demo Queries (`EXEC` Test Cases)

> **Prerequisite:** Run `.\reset_db.bat` to initialize the clean baseline database (`01` through `04`), then execute `staging_2.3/sp_SearchSubmissions_Khoi.sql` to create `[dbo].[sp_SearchSubmissions]`.

```sql
USE bk_db_ass2;
GO

-- Case 1: Default call (Instructor viewing all submissions, sorted by newest Submit_Time)
-- Expected: Returns exactly 9 rows (no duplicate rows for shared assignments Ass 7 & Ass 8).
EXEC dbo.sp_SearchSubmissions;
GO

-- Case 2: Student perspective + 0-file / 0-review edge case (SV6, Student_ID = 12)
-- Expected: Preserves SV6's submission with File_Count = 0, Done_Reviews = 2, Received_Reviews = 0.
EXEC dbo.sp_SearchSubmissions
    @Student_ID = 12;
GO

-- Case 3: Exact deadline boundary check (Submit_Time <= Deadline)
-- Expected: Includes SV7 (Student_ID = 13, submitted right at Deadline) with Submit_Status = N'Đúng hạn'.
EXEC dbo.sp_SearchSubmissions
    @Submit_Status = 'ON_TIME';
GO

-- Case 4: Instructor filtering ungraded submissions in a specific course & sorting by title
-- Expected: Filters Course_Code = 'CO2013', Semester = '261', Grade_Status = 'UNGRADED', sorted by Title ASC.
EXEC dbo.sp_SearchSubmissions
    @Course_Code  = 'CO2013',
    @Semester     = '261',
    @Grade_Status = 'UNGRADED',
    @Sort_By      = 'TITLE_ASC';
GO

-- Case 5: Vietnamese keyword search (matches either Student_Name or Submission_Title) & sort by score
EXEC dbo.sp_SearchSubmissions
    @Keyword = N'Nguyễn',
    @Sort_By = 'SCORE_DESC';
GO
```