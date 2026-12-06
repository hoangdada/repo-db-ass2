# Section 2.1 Stored Procedures — Test Documentation

## Test Strategy & Isolation
All test cases are executed against the initial seed state of `bk_db_ass2` (`9` rows in `Submission`, `10` rows in `Submission_file_url`).
* **Transaction Isolation:** Each test case runs inside its own `BEGIN TRANSACTION ... ROLLBACK TRANSACTION` block so test cases do not affect each other and no permanent changes are left behind.
* **Identity Restoration:** Because SQL Server does not roll back `IDENTITY` increments, `DBCC CHECKIDENT ('dbo.Submission', RESEED, 9)` is run at the end of the suite to restore the identity counter.

---

## 1. `sp_InsertSubmission`

| Test ID | Scenario / Logic Tested | Key Inputs | Expected Behavior | Result |
| :--- | :--- | :--- | :--- | :--- |
| **1a** | **Valid initial insert with JSON attachments** | `Assignment_ID = 8`, `Student_ID = 11`, JSON array with 2 URLs | Inserts new submission (`ID = 10`, `Final_Score = NULL`), parses JSON into 2 rows in `Submission_file_url`. | **Passed** |
| **1b** | **Valid resubmission** | `Assignment_ID = 8`, `Student_ID = 7`, single `File_Url` | Deletes Student 7's existing ungraded submission (`ID = 1`) via `sp_DeleteSubmission`, then inserts the new submission (`ID = 11`). | **Passed** |
| **1c** | **Enrollment validation** | `Assignment_ID = 8`, `Student_ID = 14` (not enrolled in CO2013) | Rejects insert because the student is not enrolled in any class containing Assignment 8. | **Passed** (Error caught) |

---

## 2. `sp_UpdateSubmission`

| Test ID | Scenario / Logic Tested | Key Inputs | Expected Behavior | Result |
| :--- | :--- | :--- | :--- | :--- |
| **2a** | **Valid title update** | `Submission_ID = 7`, `Assignment_ID = 9`, `Student_ID = 7` (ungraded) | Updates `Title` and refreshes `Submit_Time` to current timestamp; prints late/early duration relative to deadline. | **Passed** |
| **2b** | **Graded submission lock** | `Submission_ID = 4`, `Assignment_ID = 7`, `Student_ID = 10` (`Final_Score = 8.75`) | Rejects update because graded submissions cannot be modified. | **Passed** (Error caught) |

---

## 3. `sp_GradeSubmission`

| Test ID | Scenario / Logic Tested | Key Inputs | Expected Behavior | Result |
| :--- | :--- | :--- | :--- | :--- |
| **3a** | **Valid grading** | `Submission_ID = 2`, `Assignment_ID = 7`, `Student_ID = 8`, `Final_Score = 9.25` | Deadline has passed and Student 8 completed `2/2` required peer reviews. Updates `Final_Score` to `9.25`. | **Passed** |
| **3b** | **Peer review requirement check** | `Submission_ID = 6`, `Assignment_ID = 7`, `Student_ID = 13` (`1/2` reviews done) | Rejects grading because the student has not met `Number_Of_Review_Require`. | **Passed** (Error caught) |
| **3c** | **Deadline check** | `Submission_ID = 1`, `Assignment_ID = 8`, `Student_ID = 7` (deadline `2026-12-25`) | Rejects grading because the assignment deadline has not yet passed. | **Passed** (Error caught) |

---

## 4. `sp_DeleteSubmission`

| Test ID | Scenario / Logic Tested | Key Inputs | Expected Behavior | Result |
| :--- | :--- | :--- | :--- | :--- |
| **4a** | **Valid deletion & cascade** | `ID = 7`, `Assignment_ID = 9`, `Student_ID = 7` (ungraded, no peer reviews) | Deletes submission and cascades deletion to associated rows in `Submission_file_url` (`0` remaining in both tables). | **Passed** |
| **4b** | **Graded submission protection** | `ID = 4`, `Assignment_ID = 7`, `Student_ID = 10` (`Final_Score = 8.75`) | Rejects deletion because `Final_Score` already exists. | **Passed** (Error caught) |
| **4c** | **Peer review protection** | `ID = 2`, `Assignment_ID = 7`, `Student_ID = 8` (has peer reviews) | Rejects deletion because other students have already submitted peer reviews for it. | **Passed** (Error caught) |

---

## Post-Test State Verification
After all rollbacks and identity reseeding completed, the database was verified to match the initial seed state:
* **`dbo.Submission`:** `9` rows (`MAX(ID) = 9`, identity reseeded from `11` back to `9`)
* **`dbo.Submission_file_url`:** `10` rows