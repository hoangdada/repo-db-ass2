# Phân tích Trigger Domino Tầng 1 (`trg_Domino_EnrollFinalScore`)

| Thuộc tính | Giá trị |
| --- | --- |
| Issue | `#40` (Mục 2.2.2 Tầng 1) |
| Phụ trách | Lương Thế Hoàng (`2.2/domino-enroll-score-hoang`) |
| Tệp SQL | `staging_2.2/trg_Domino_EnrollFinalScore_Hoang.sql` |
| Đối tượng tạo ra | `[dbo].[trg_Attempt_UpdateEnrollFinalScore]` và `[dbo].[trg_Submission_UpdateEnrollFinalScore]` |

## 1. Phạm vi, công thức và quy tắc Domino

Hai trigger này tự động đồng bộ cột `Enrolls.Final_Score` mỗi khi dữ liệu điểm thành phần trên `Attempt` (Quiz) hoặc `Submission` (Assignment) phát sinh, thay đổi hoặc bị xóa, tạo thành mắt xích Tầng 1 kích hoạt nối tiếp sang Tầng 2 (`Student.Total_Credits`).

- **Tuân thủ quy tắc Domino** bằng cách tự tính lại bước trung gian `MAX(Attempt.Score)` cho từng `Quiz_ID` ngay từ dữ liệu gốc của `Attempt` (bỏ qua lượt thi đang làm có `Score IS NULL`), tuyệt đối không giả sử điểm tổng kết của từng Quiz đã được lưu sẵn.
- **Công thức trọng số 1/3 Quiz và 2/3 Assignment** phản ánh mức độ ưu tiên bài tập lớn cao hơn trắc nghiệm, tính trên từng cặp `(Student_ID, Session)` thuộc lớp học phần sinh viên đang theo học.
  1. **Có cả điểm Quiz và Assignment** tính theo `ROUND((Quiz_Avg + Assign_Avg * 2.0) / 3.0, 2)` (chia trực tiếp một lần cho `3.0` để tránh sai số làm tròn của `0.333333 + 0.666667`).
  2. **Mới có điểm một nhóm** tự quy 100% về nhóm đã có điểm (`COALESCE(Quiz_Avg, Assign_Avg)`), hỗ trợ trọn vẹn các lớp chỉ có Quiz (`CO2017`, `CO2003`), lớp chỉ có Assignment (`CO3001`) và trạng thái chấm điểm giữa kỳ.
  3. **Chưa có thành phần nào được chấm** trả về `NULL` cho `Enrolls.Final_Score`.

```mermaid
flowchart LR
    att["Attempt (MAX theo từng Quiz_ID)"] --> calc["Tầng 1 (1/3 Quiz_Avg + 2/3 Assign_Avg)"]
    sub["Submission (Final_Score đã chấm)"] --> calc
    calc --> enf["Enrolls.Final_Score"]
    enf -->|"Nested trigger khi giá trị đổi"| stc["Tầng 2 (Student.Total_Credits)"]
```

## 2. Phân tích thao tác DML và tương tác với mục 2.1

### Tác động theo từng sự kiện DML

| Bảng | DML | Điều kiện xử lý | Hành vi của Trigger |
| --- | --- | --- | --- |
| `Attempt` | `INSERT` | Có ít nhất một dòng `Score IS NOT NULL` | Tính lại `MAX` từng Quiz và cập nhật `Enrolls.Final_Score`; bỏ qua lượt `Score IS NULL` |
| `Attempt` | `UPDATE` | Sửa `Score`, `Student_ID` hoặc `Quiz_ID` | Thoát sớm nếu chỉ sửa `Duration` hoặc `Start_Time`; khi sửa điểm thì tính lại trên khóa cũ lẫn khóa mới |
| `Attempt` | `DELETE` | Xóa lượt thi có `Score IS NOT NULL` | Hạ `MAX` về lượt cao kế tiếp hoặc trả `Enrolls.Final_Score` về `NULL` nếu hết đầu điểm |
| `Submission` | `INSERT` | Có ít nhất một dòng `Final_Score IS NOT NULL` | Tính lại `Assign_Avg` và cập nhật `Enrolls.Final_Score`; bài mới nộp (`Final_Score = NULL`) được bỏ qua |
| `Submission` | `UPDATE` | Sửa `Final_Score`, `Student_ID` hoặc `Assignment_ID` | Thoát sớm nếu chỉ sửa `Title` hoặc `Submit_Time`; chấm điểm hoặc hoàn tác điểm về `NULL` sẽ kích hoạt cập nhật |
| `Submission` | `DELETE` | Xóa bài nộp đã có `Final_Score IS NOT NULL` | Loại điểm bài vừa xóa khỏi `Assign_Avg` và cập nhật lại `Enrolls.Final_Score` |

### Tương tác với 4 thủ tục trong `04_procedures_2.1.sql`

| Thủ tục mục 2.1 | Thao tác lên `Submission` | Phản ứng của `trg_Submission_UpdateEnrollFinalScore` |
| --- | --- | --- |
| `sp_InsertSubmission` | Chèn bài mới với `Final_Score = NULL` | Bỏ qua an toàn, `0` lần ghi sang `Enrolls` |
| `sp_UpdateSubmission` | Chỉ cập nhật `Title` và `Submit_Time` | Thoát sớm nhờ guard `UPDATE(Final_Score)`, `0` lần ghi sang `Enrolls` |
| `sp_DeleteSubmission` | Chỉ xóa bài nộp có `Final_Score IS NULL` | Bỏ qua an toàn, `0` lần ghi sang `Enrolls` |
| `sp_GradeSubmission` | Gán điểm số thực cho `Final_Score` | Cập nhật `Enrolls.Final_Score` theo công thức `1/3 + 2/3` và đẩy nối tiếp sang Domino Tầng 2 (`NestLevel = 2`) |

## 3. Các quyết định thiết kế T-SQL cốt lõi

1. **Chốt thoát sớm ở biên Trigger** đặt `IF @@ROWCOUNT = 0 RETURN;` trước `SET NOCOUNT ON;` (vì `SET` có thể làm sai lệch `@@ROWCOUNT`), đồng thời chỉ áp dụng kiểm tra `UPDATE(...)` khi cả `INSERTED` lẫn `DELETED` đều có dòng để không bỏ sót lệnh `DELETE`.
2. **Xử lý tập hợp qua `OUTER APPLY`, `CROSS APPLY` và `WHERE EXISTS`** giúp gói gọn mỗi trigger trong một lệnh `UPDATE`, nối thẳng `Includes.Resource_ID` sang `Attempt.Quiz_ID` và `Submission.Assignment_ID` (bỏ hai phép join dư sang `Quiz` và `Assignment` vì khóa ngoại đã bảo chứng), đồng thời lọc `NOT NULL` trước khi gọi `MAX`/`AVG` để không phát sinh cảnh báo `ANSI_WARNINGS`.
3. **Cô lập đúng lớp học phần qua 5 cột khóa `Enrolls`** khi ghép `Includes` theo đủ `(Student_ID, Course_Code, Semester, Education_Program, Number_Order)`, bảo đảm tài nguyên dùng chung nhiều lớp (như `Quiz 1` và `Assignment 7` giữa `CC01` và `CC06`) không ghi nhầm chéo lớp.
4. **Chặn kích hoạt lồng dư thừa sang Tầng 2** bằng điều kiện so sánh giá trị cũ khác giá trị mới (hỗ trợ cả chuyển đổi `NULL` hai chiều), giúp lượt thi lại thấp hơn `MAX` giữ `0` dòng cập nhật trên `Enrolls` và không làm trigger Tầng 2 chạy vô ích.