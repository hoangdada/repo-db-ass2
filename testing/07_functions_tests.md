# Section 2.4 Functions — Test Documentation

## Test Strategy & Isolation

Scalar functions in SQL Server are strictly read-only, so most tests are direct `SELECT` calls against the clean baseline of `bk_db_ass2`.

* **Transaction Isolation:** Only Tests **1e** and **1f** temporarily modify data (`Enrolls` and `Submission`) to verify live recalculation and Domino 2.2 integration. Both are wrapped in `BEGIN TRANSACTION ... ROLLBACK TRANSACTION`.

## 1. `dbo.fn_CalculateStudentGPA`

| Test ID | Scenario / Logic Tested | Key Inputs | Expected Behavior | Result |
| :---: | :--- | :--- | :--- | :---: |
| **1a** | **Invalid inputs** | `NULL`, `999`, Teacher ID `1`, `''`, `'   '`, `'241 '`, `'244'`, `'20241'`, `'abc'` | Rejects invalid student IDs and malformed semester strings; returns `-1.00` for all 9 cases. | **Passed** |
| **1b** | **Multi-row `SELECT` (`LOCAL` cursor)** | All 10 students (`ID 7–16`) for cumulative (`NULL`) and `'261'` | Runs cleanly without cursor name collisions; cumulative GPAs range from `8.55` (Student 10) down to `0.00` (Student 16), and `'261'` returns `0.00` for all. | **Passed** |
| **1c** | **Course retake logic** | Student `11` (`'241'`, `'242'`, `'251'`, `NULL`) | Uses `MAX(Final_Score)` per course for cumulative GPA (`6.41`) while preserving per-semester GPAs (`3.79`, `7.50`, `6.97`). | **Passed** |
| **1d** | **Zero-division protection** | Student `16` (no enrollments), Student `9` (`'252'`), Student `7` (`'243'`) | Returns `0.00` when `@TotalCredits = 0`. | **Passed** |
| **1e** | **Actual `0.00` score vs `NULL`** | Update Student `14`'s `CH1003` (`'261'`) to `0.00` (rolled back) | Includes `0.00` in the credit denominator, lowering cumulative GPA from `7.50` to `4.29` (`'261'` = `0.00`). | **Passed** |
| **1f** | **Domino 2.2 integration** | Update `Submission` `ID = 6` (Student `13`) to `9.50` (rolled back) | Trigger cascade updates `Enrolls.Final_Score`, shifting Student `13`'s GPA to `8.41` cumulative and `9.00` for `'261'`. | **Passed** |

## 2. `dbo.fn_EvaluateCourseProgress`

| Test ID | Scenario / Logic Tested | Key Inputs | Expected Behavior | Result |
| :---: | :--- | :--- | :--- | :---: |
| **2a** | **Invalid inputs** | `NULL` params, Teacher ID `1`, `999`, `'XX9999'`, unenrolled Student `14` | Rejects missing/invalid parameters and unenrolled pairs; returns `-1.00` for all 7 cases. | **Passed** |
| **2b** | **Completion spectrum & isolation** | Students `7`, `8`, `9`, `13`, `14` across `CO2017`, `CO3093`, `CO2013`, `CH1003` | Verifies full (`100.00`), half (`50.00`), mixed (`33.33`), `CC01` class isolation (`25.00`), missing peer reviews (`0.00`), and `File_material`-only class (`0.00`). | **Passed** |
| **2c** | **Quiz pass boundary (`>=`)** | Student `7`, `CO2013/261` (`MAX(Score) = 5.00 = Grade_To_Pass`) | Returns `33.33` (`2/6`), confirming the deployed function uses `>=` (`07_functions_2.4.sql`). | **Passed** |
| **2d** | **Multi-row `SELECT` (`LOCAL` cursor)** | All 8 students in `CO2013/261` | Returns all 8 rows cleanly (`33.33` down to `0.00`) with no cursor collision. | **Passed** |