# Section 2.3 Stored Procedures — Test Documentation

## Test Strategy & Isolation

All 10 test cases in `06_procedures_tests.sql` are executed against the clean baseline of `bk_db_ass2` (`9` rows in `Submission`, `6` rows in `Assignment`).

* **Read-Only Queries:** Both `sp_SearchSubmissions` and `sp_ReportAssignmentSubmissionStats` are strictly read-only (`SELECT` only), so Tests `1a`–`2d` are direct `EXEC` calls that do not modify any data.
* **Rollback-Safe Integration:** Test `2e` temporarily grades a submission via `sp_GradeSubmission` inside a `BEGIN TRANSACTION ... ROLLBACK TRANSACTION` block to verify live report recalculation without altering the baseline seed data.

## 1. `sp_SearchSubmissions`

| Test ID | Scenario / Logic Tested | Key Inputs | Expected Behavior | Result |
| :--- | :--- | :--- | :--- | :--- |
| **1a** | **Default instructor view (no duplicates)** | *(all defaults)* | Returns all `9` submissions sorted by `Submit_Time DESC` with valid JSON `File_Urls` and no duplicate rows for shared assignments (`Ass 7`, `Ass 8`). | **Passed** |
| **1b** | **Student view & 0-file / 0-review edge case** | `@Student_ID = 12` | Returns `1` row (`Submission_ID = 5`, `Late`) preserving `File_Count = 0`, `File_Urls = []`, `Done_Reviews = 2`, and `Received_Reviews = 0`. | **Passed** |
| **1c** | **Exact deadline boundary (`<= Deadline`)** | `@Submit_Status = 'ON_TIME'` | Returns `8` rows, including Student `13` (`Submission_ID = 6`, submitted at exact deadline `2026-10-18 23:59:00`) classified as `On Time`. | **Passed** |
| **1d** | **Combined `WHERE` filters & static sorting** | `@Course_Code = 'CO2013'`, `@Semester = '261'`, `@Grade_Status = 'UNGRADED'`, `@Sort_By = 'TITLE_ASC'` | Returns `8` ungraded submissions for `CO2013` (`261`), ordered alphabetically by `Submission_Title ASC`. | **Passed** |
| **1e** | **Vietnamese keyword search & score sort** | `@Keyword = N'Nguyễn'`, `@Sort_By = 'SCORE_DESC'` | Matches Student `9` (`Nguyễn Quốc Việt`) on `Student_Name` and returns `1` row. | **Passed** |

## 2. `sp_ReportAssignmentSubmissionStats`

| Test ID | Scenario / Logic Tested | Key Inputs | Expected Behavior | Result |
| :--- | :--- | :--- | :--- | :--- |
| **2a** | **Default overview (0-submission & shared-section safe)** | *(all defaults)* | Returns all `6` assignments without double-counting shared sections; `Ass 11` and `Ass 12` show `Submission_Count = 0`, `Late_Rate_Pct = 0.00`, and `Submitted_Students = None`. | **Passed** |
| **2b** | **`WHERE` scope filtering** | `@Department_ID = 1`, `@Course_Code = 'CO2013'`, `@Semester = '261'` | Filters down to the `4` assignments belonging to `CO2013` in semester `261` (`Ass 7, 10, 8, 9`). | **Passed** |
| **2c** | **`HAVING` count filtering** | `@Min_Submissions = 1`, `@Min_Late_Count = 1` | Isolates `Ass 7` (`Submission_Count = 5`, `Late_Count = 1`, `Late_Rate_Pct = 20.00`). | **Passed** |
| **2d** | **`HAVING` score threshold (`NULL` exclusion)** | `@Min_Avg_Score = 5.00` | Returns only `Ass 7` (`Avg_Score = 8.75`), automatically excluding ungraded assignments (`Avg_Score IS NULL`). | **Passed** |
| **2e** | **Live update after `sp_GradeSubmission`** | Grade `Submission_ID = 2` (`Ass 7`, Student `8`) to `9.50` inside rollback transaction | `Ass 7` updates live from `Graded_Count = 1, Avg = 8.75, Max = 8.75` to `Graded_Count = 2, Avg = 9.13, Max = 9.50`, then rolls back cleanly. | **Passed** |