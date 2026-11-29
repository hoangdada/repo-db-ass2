# Section 2.2.2 (Tier 2): Trigger to Automatically Update `Student.Total_Credits`

## 1. Role in the Two-Tier Domino Data Flow

In the Domino effect architecture of Section 2.2.2, `Student.Total_Credits` acts as **Tier 2** (the final target tier):

1. **Tier 1 (`trg_Domino_EnrollFinalScore_Hoang`):** Listens to score changes from `Attempt` (Quiz) and `Submission` (Assignment) to compute and `UPDATE` the `Enrolls.Final_Score` column.
2. **Tier 2 (`trg_Enrolls_UpdateStudentTotalCredits` & `trg_Course_UpdateStudentTotalCredits`):**
   - Listens to all data modifications on `Enrolls` (including nested `UPDATE` statements triggered from Tier 1 as well as direct `INSERT`, `UPDATE`, and `DELETE` operations) and credit changes on `Course`.
   - Core business rules:
     - Passing condition: **`Enrolls.Final_Score > 4.00`** (a score equal to `4.00` or `NULL` does not count as passing).
     - No duplicate credit counting: If a student retakes or improves a course with the same course code (`Course_Code`) across multiple semesters and has multiple records with `Final_Score > 4.00`, that course's credits are counted **only once** (`DISTINCT e.Student_ID, e.Course_Code`).
     - If all of a student's passed courses are deleted or have their scores lowered to `<= 4.00` or `NULL`, `Student.Total_Credits` automatically resets to `0`.

---

## 2. Detailed DML Analysis & Implementation Techniques

### 2.1. DML Impact Analysis Table

| Trigger | Table & DML Event | Business Scenario | Handling Logic |
| :--- | :--- | :--- | :--- |
| `trg_Enrolls_UpdateStudentTotalCredits` | `Enrolls` — `AFTER INSERT` | A student enrolls in a new course (`Final_Score = NULL`) or a final course grade is inserted directly (`Final_Score > 4.00` or `<= 4.00`). | Collects the set of `Student_ID` values from `inserted` and recalculates the total credits of distinct passed courses (`> 4.00`). Updates `Student.Total_Credits` if the new value differs from the current one. |
| `trg_Enrolls_UpdateStudentTotalCredits` | `Enrolls` — `AFTER UPDATE` | - Tier 1 Domino updates `Enrolls.Final_Score` from Quiz/Assignment scores.<br>- An instructor changes a score from failing (`<= 4.00`) to passing (`> 4.00`), or vice versa from passing to failing/`NULL`.<br>- A grade is updated for a course already passed in another semester (grade improvement/retake). | Checks `UPDATE(Final_Score)` (along with `Student_ID` and `Course_Code`) for early exit if only unrelated columns are modified. Collects `Student_ID` from both `inserted` and `deleted`, and recalculates accurately based on the latest state in `Enrolls`. |
| `trg_Enrolls_UpdateStudentTotalCredits` | `Enrolls` — `AFTER DELETE` | A passed enrollment record of a student is deleted (or one of multiple passed records for a retaken course is removed). | Collects `Student_ID` from `deleted` and checks the remaining records in `Enrolls`. If another passed record (`> 4.00`) for the same `Course_Code` still exists, the credits remain unchanged; otherwise, that course's credits are deducted. |
| `trg_Course_UpdateStudentTotalCredits` | `Course` — `AFTER UPDATE` | Academic affairs modifies `Course.Number_Of_Credits` for one or more courses. | Checks `UPDATE(Number_Of_Credits)` and filters courses where `inserted.Number_Of_Credits <> deleted.Number_Of_Credits`. Finds all students who have passed those courses (`Final_Score > 4.00`) and recalculates their `Total_Credits`. |

### 2.2. Ensuring T-SQL Technical Safety

1. **Set-Based Processing (Multi-Row Safe):**
   - All logic operates on the `inserted` and `deleted` virtual tables via CTEs (`AffectedStudents`, `StudentCreditTotals`), strictly avoiding single-row scalar variable assignments such as `SELECT @var = ... FROM inserted`. This guarantees 100% accuracy when `INSERT`, `UPDATE`, or `DELETE` statements affect multiple students or courses simultaneously.
2. **Early Exit & Reduced I/O Overhead:**
   - Uses `SET NOCOUNT ON;` and checks `IF @@ROWCOUNT = 0 RETURN;` at the start of each trigger.
   - Uses `IF NOT UPDATE(Number_Of_Credits) RETURN;` on `Course` and checks modified columns on `Enrolls` to skip metadata-only updates (such as modifying `Course.Title` or `Course.Syllabus`).
   - The predicate `WHERE ISNULL(s.Total_Credits, -1) <> t.New_Total_Credits` prevents redundant writes to `dbo.Student` when the total credits value remains unchanged.
3. **Nested Trigger Compatibility & Infinite Loop Prevention:**
   - By default, the `nested triggers` server configuration option in MS SQL Server is enabled (`1`). When Hoang's Tier 1 trigger executes `UPDATE dbo.Enrolls SET Final_Score = ...`, SQL Server automatically fires `trg_Enrolls_UpdateStudentTotalCredits` at nesting level 2.
   - Both Tier 2 triggers only execute `UPDATE dbo.Student` and never write back to `Enrolls`, `Course`, `Attempt`, or `Submission`, ensuring that no recursive loop can ever occur.

---

## 3. Illustrative Test Cases

> **Note before running tests:** Reset the baseline dataset using `.\reset_db.bat` (which sequentially executes `01_create_table.sql`, `02_seed_data_1.2.sql`, `03_alter_student_total_credits.sql`, and `04_procedures_2.1.sql`), then run `staging_2.2/trg_Student_UpdateTotalCredits_Khoi.sql` to install both triggers.

### Baseline Data Checkpoint

```sql
USE bk_db_ass2;
GO

-- Verify baseline Total_Credits after running 03_alter_student_total_credits.sql
-- Expected: ID 7->25, 8->17, 9->14, 10->18, 11->14, 12->18, 13->14, 14->4, 15->14, 16->0
SELECT ID, Academic_Year, Total_Credits
FROM dbo.Student
ORDER BY ID;
GO
```

### TC-01 (Positive — Multi-Row `UPDATE` on `Enrolls`): Passing a New Course & Boundary Score `= 4.00`

- **Objective:** Verify multi-row handling on `Enrolls` while testing the strict passing boundary `Final_Score > 4.00`:
  - `Student_ID = 9` (`SV3`, currently `14` credits): updates `CO2017` (3 credits) from `NULL` to `7.50` $\rightarrow$ increases to **`17`**.
  - `Student_ID = 11` (`SV5`, currently `14` credits): keeps `MT1003` (4 credits) at `4.00` and updates `CO2013` (4 credits) to the exact boundary `4.00` $\rightarrow$ neither exceeds `4.00`, so `Total_Credits` remains **`14`**.

```sql
UPDATE dbo.Enrolls
SET Final_Score = CASE
    WHEN Student_ID = 9  AND Course_Code = 'CO2017' AND Semester = '252' THEN 7.50
    WHEN Student_ID = 11 AND Course_Code = 'CO2013' AND Semester = '261' THEN 4.00
END
WHERE (Student_ID = 9  AND Course_Code = 'CO2017' AND Semester = '252')
   OR (Student_ID = 11 AND Course_Code = 'CO2013' AND Semester = '261');

-- Expected: Student 9 = 17, Student 11 = 14
SELECT ID, Total_Credits FROM dbo.Student WHERE ID IN (9, 11);
GO
```

### TC-02 (Negative / Duplicate Course Code Boundary — `UPDATE` & `DELETE` on `Enrolls`): Course Retake / Grade Improvement

- **Objective:** Verify the rule that **each course code is counted at most once**:
  - `Student_ID = 10` (`SV4`, currently `18` credits) already passed `CO2013` (4 credits) in semester `252` (`8.25`), and now receives `9.00` for `CO2013` in semester `261` $\rightarrow$ no duplicate credits are added; `Total_Credits` stays **`18`**.
  - Next, delete the semester `261` enrollment record of `CO2013` for `Student_ID = 10` $\rightarrow$ because the passing record in semester `252` still exists, `Total_Credits` remains **`18`**.

```sql
-- Step 1: Assign a grade in semester 261 for CO2013, which Student 10 already passed in semester 252
UPDATE dbo.Enrolls
SET Final_Score = 9.00
WHERE Student_ID = 10 AND Course_Code = 'CO2013' AND Semester = '261';

-- Expected: Student 10 remains 18 (not incremented to 22)
SELECT ID, Total_Credits FROM dbo.Student WHERE ID = 10;

-- Step 2: Delete the newly graded semester 261 enrollment record
DELETE FROM dbo.Enrolls
WHERE Student_ID = 10 AND Course_Code = 'CO2013' AND Semester = '261';

-- Expected: Student 10 still retains 18 credits thanks to the semester 252 record
SELECT ID, Total_Credits FROM dbo.Student WHERE ID = 10;
GO
```

### TC-03 (Positive — `INSERT` and `DELETE` on `Enrolls`): Adding a New Passing Record & Removing All Passed Courses

- **Objective:**
  - `Student_ID = 14` (`SV8`, currently `4` credits from `CO1007`) passes `CH1003` (3 credits) $\rightarrow$ increases to **`7`**.
  - `Student_ID = 16` (`SV10`, currently `0` credits) has a passing enrollment for `CH1003` (`8.00`) inserted directly $\rightarrow$ increases to **`3`**, and when that row is deleted $\rightarrow$ drops back to **`0`**.

```sql
-- Update CH1003 to a passing grade for Student 14 and insert a new passing CH1003 row for Student 16
UPDATE dbo.Enrolls
SET Final_Score = 8.50
WHERE Student_ID = 14 AND Course_Code = 'CH1003' AND Semester = '261';

INSERT INTO dbo.Enrolls (Student_ID, Course_Code, Semester, Education_Program, Number_Order, Final_Score)
VALUES (16, 'CH1003', '261', 'KSTN', 'TN01', 8.00);

-- Expected: Student 14 = 7, Student 16 = 3
SELECT ID, Total_Credits FROM dbo.Student WHERE ID IN (14, 16);

-- Delete Student 16's enrollment row -> Expected: Student 16 returns to 0
DELETE FROM dbo.Enrolls
WHERE Student_ID = 16 AND Course_Code = 'CH1003' AND Semester = '261';

SELECT ID, Total_Credits FROM dbo.Student WHERE ID = 16;
GO
```

### TC-04 (Positive — `UPDATE` on `Course`): Modifying Course Credit Hours

- **Objective:** Test `trg_Course_UpdateStudentTotalCredits` when `Course.Number_Of_Credits` for `CO2003` is updated from `4` to `5` credits.
- **Expected Result:** All students who have already passed `CO2003` (`ID` in `7, 8, 9, 10, 11, 12, 13, 15`) automatically gain **`+1`** credit; students who have not taken or passed `CO2003` (`ID = 14, 16`) remain unaffected.

```sql
UPDATE dbo.Course
SET Number_Of_Credits = 5
WHERE Code = 'CO2003';

-- Expected: ID 7->26, 8->18, 9->18 (if TC-01 was run), 10->19, 11->15, 12->19, 13->15, 14->7, 15->15, 16->0
SELECT ID, Total_Credits
FROM dbo.Student
ORDER BY ID;
GO
```

### TC-05 (Nested Trigger Integration — Tier 1 $\rightarrow$ Tier 2 Domino)

- **Objective:** When deployed together with `trg_Domino_EnrollFinalScore_Hoang.sql`, invoke `dbo.sp_GradeSubmission` or insert an `Attempt` score that pushes a course's `Enrolls.Final_Score` above `4.00`.
- **Expected Result:** The Tier 1 trigger updates `Enrolls.Final_Score`, which immediately triggers `trg_Enrolls_UpdateStudentTotalCredits` at Tier 2 in a nested execution to add the corresponding course credits to `Student.Total_Credits` within the same transaction.

---

### Post-Test Cleanup

Run `.\reset_db.bat` in the root directory to restore `bk_db_ass2` to its clean seed state before proceeding to the next step.