# Section 2.2 Triggers — Test Documentation

## Test Strategy & Isolation

All 17 test cases in `05_triggers_tests.sql` are executed against the clean baseline of `bk_db_ass2` (`Is_Prerequisite_To = 7`, `Enrolls = 55`, `Attempt = 12`, `Submission = 9`).

* **Transaction Isolation:** Every test runs inside its own `BEGIN TRANSACTION ... ROLLBACK TRANSACTION` block so test cases remain independent and leave no permanent changes.
* **No Identity Drift:** None of the trigger tests insert into `IDENTITY` tables, so no `DBCC CHECKIDENT` reseed is required.

## 1. `trg_IsPrerequisiteTo_NoCycle` (`Is_Prerequisite_To`)

| Test ID | Scenario / Logic Tested | Key Action | Expected Behavior | Result |
| :--- | :--- | :--- | :--- | :--- |
| **1a** | **Indirect 5-node cycle** | `INSERT ('CO3001', 'CO1005')` | Blocks insert and rolls back transaction (`Circular prerequisite dependency detected`). | **Passed** |
| **1b** | **Multi-row batch cycle** | `INSERT ('CO2017', 'CO3093'), ('CO3093', 'CO2017')` | Detects cycle within the batch and rolls back all rows. | **Passed** |
| **1c** | **Valid diamond graph** | `INSERT ('CO3061', 'CO3001')` | Allows convergent DAG paths (`CO2003 -> CO2013/CO3061 -> CO3001`). | **Passed** |

## 2. `trg_Enrolls_CheckPrerequisite` (`Enrolls`)

| Test ID | Scenario / Logic Tested | Key Action | Expected Behavior | Result |
| :--- | :--- | :--- | :--- | :--- |
| **2a** | **Valid prerequisite** | Student `7` (passed `CO2003` in `251`) enrolls in `CO2013` (`252`) | Allows enrollment because prerequisite was passed (`> 4.00`) in an earlier semester. | **Passed** |
| **2b** | **Missing prerequisite** | Student `14` (missing `CO1027`) enrolls in `CO2003` (`252`) | Rejects enrollment and rolls back. | **Passed** |
| **2c** | **Backward integrity break** | Lower Student `7`'s `CO1027` (`242`) score to `3.50` | Rejects update because Student `7` already has dependent `CO2003` (`251`). | **Passed** |

## 3. `trg_Attempt_UpdateEnrollFinalScore` (`Attempt` — Domino Tier 1)

| Test ID | Scenario / Logic Tested | Key Action | Expected Behavior | Result |
| :--- | :--- | :--- | :--- | :--- |
| **3a** | **Weighted formula (`1/3 Quiz + 2/3 Assign`)** | Student `10` inserts Quiz 1 score `7.00` (Sub 4 = `8.75`) | Updates `Enrolls.Final_Score` to `8.17` (`(7.00 + 8.75 * 2) / 3`). | **Passed** |
| **3b** | **`MAX(Score)` per quiz** | Student `10` inserts lower Quiz 1 score `4.00` | `Enrolls.Final_Score` remains `8.17`. | **Passed** |
| **3c** | **Delete highest attempt** | Delete Student `8`'s `8.50` Quiz 2 attempt | Recalculates `Enrolls.Final_Score` down to next highest attempt (`6.00`). | **Passed** |

## 4. `trg_Submission_UpdateEnrollFinalScore` (`Submission` — Domino Tier 1)

| Test ID | Scenario / Logic Tested | Key Action | Expected Behavior | Result |
| :--- | :--- | :--- | :--- | :--- |
| **4a** | **Grading + Domino Tier 1 $\to$ Tier 2** | Grade Student `8`'s Sub 2 to `9.25` via `sp_GradeSubmission` (Quiz 2 max = `8.50`) | Updates `Enrolls.Final_Score` to `9.00` and cascades to `Student.Total_Credits` (`17 -> 21`). | **Passed** |
| **4b** | **Non-score update early exit** | Update only `Submission.Title` for Student `8` | Trigger exits early; `Enrolls.Final_Score` remains `NULL`. | **Passed** |
| **4c** | **Clear grade fallback** | Set Student `8`'s Sub 2 `Final_Score = NULL` | Falls back to `Quiz_Avg` (`8.50`). | **Passed** |

## 5. `trg_Enrolls_UpdateStudentTotalCredits` (`Enrolls` — Domino Tier 2)

| Test ID | Scenario / Logic Tested | Key Action | Expected Behavior | Result |
| :--- | :--- | :--- | :--- | :--- |
| **5a** | **Multi-row update & `4.00` boundary** | Student `9` `CO2017` $\to$ `7.50`; Student `11` `CO2013` $\to$ `4.00` | Student `9` increases `14 -> 17`; Student `11` stays `14` (`4.00` is not passing). | **Passed** |
| **5b** | **Retake & delete deduplication** | Student `10` passes `CO2013` (`261`) with `9.00`, then deletes it | `Total_Credits` stays `18` both times (no double-counting; `252` pass still counts). | **Passed** |
| **5c** | **Insert & delete only passed course** | Student `16` inserts `CH1003` (`8.00`), then deletes it | `Total_Credits` transitions `0 -> 3 -> 0`. | **Passed** |

## 6. `trg_Course_UpdateStudentTotalCredits` (`Course` — Domino Tier 2)

| Test ID | Scenario / Logic Tested | Key Action | Expected Behavior | Result |
| :--- | :--- | :--- | :--- | :--- |
| **6a** | **Credit hours change** | Update `CO2003` `Number_Of_Credits` from `4` to `5` | Adds `+1` credit for all passed students (`7–13, 15`); `14` and `16` remain unchanged. | **Passed** |
| **6b** | **Non-credit update early exit** | Update only `Course.Title` for `CO2003` | Trigger exits early; `Student.Total_Credits` remains unchanged. | **Passed** |