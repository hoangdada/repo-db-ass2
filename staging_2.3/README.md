# Bức tranh tổng quát mục 2.3 (Query Stored Procedures)

Tài liệu này tóm gọn bối cảnh, các quyết định đã chốt và vai trò của 2 Stored Procedure truy vấn trong Mục 2.3 để cả nhóm hiểu rõ mình đang giải bài toán gì trước khi tách nhánh triển khai và gộp vào `06_procedures_2.3.sql`.

## 1. Bức tranh tổng quát

Mục 2.3 yêu cầu xây dựng **2 Stored Procedure thuần truy vấn dữ liệu (`SELECT`)** có tham số đầu vào gắn với `WHERE` hoặc `HAVING`. Điểm chấm tập trung vào tư duy nối nhiều bảng (`JOIN >= 2`), lọc dữ liệu, gom nhóm thống kê (`GROUP BY`, `HAVING`, `COUNT`, `SUM`, `AVG`, `MIN`, `MAX`, `STRING_AGG`) và sắp xếp (`ORDER BY`), không kiểm tra phần bắt lỗi `RAISERROR` như Mục 2.1.

Cả hai thủ tục đều bám trực tiếp vào bảng trung tâm **`Submission`** của Mục 2.1 nhưng đảm nhận hai tầng hoàn toàn khác nhau, nối thẳng lên hai màn hình của Phần 3 (Web Application).

```mermaid
flowchart LR
    db["bk_db_ass2 (Submission và các bảng liên quan)"] --> p1["Thủ tục 1 sp_SearchSubmissions (1 dòng = 1 bài nộp)"]
    db --> p2["Thủ tục 2 sp_ReportAssignmentSubmissionStats (1 dòng = 1 bài tập)"]
    p1 --> ui32["Màn hình 3.2 Danh sách Bài nộp (Student và Teacher)"]
    ui32 -->|"Bấm Thêm, Sửa, Xóa, Chấm"| sp21["4 thủ tục Mục 2.1 (04_procedures_2.1.sql)"]
    p2 --> ui33["Màn hình 3.3 Thống kê Bài tập (Teacher)"]
    ui33 -->|"Chọn bài tập để xem chi tiết"| ui32
```

## 2. Các quyết định đã chốt và lý do

1. **Xuất phát từ nhu cầu thực tế của sinh viên và giảng viên trên hệ thống**
   - Trong app, **sinh viên** không chỉ nộp bài xong là hết mà thường xuyên cần mở lại danh sách bài nộp của mình để tìm nhanh một bài tập, xem mình nộp đúng hạn hay trễ, đã đính kèm đủ tệp chưa, đã hoàn thành đủ lượt chấm chéo để được nhận điểm chưa, rồi bấm sửa hoặc xóa khi cần. Trong khi đó **giảng viên** lại có hai nhu cầu tách biệt rõ ràng. Khi vào điểm, giảng viên muốn lọc danh sách bài nộp theo môn, bài tập hay trạng thái chưa chấm để xử lý từng bài. Khi theo dõi tiến độ cả lớp, giảng viên cần nhìn tổng quan theo từng bài tập xem đã có bao nhiêu bạn nộp, những ai đã nộp, bao nhiêu bài trễ hạn, mặt bằng điểm số ra sao và mức độ tham gia chấm chéo thế nào.
   - Không thể nhồi cả hai nhu cầu này vào chung một câu truy vấn vì một bên cần giữ nguyên từng bài nộp riêng lẻ để thao tác trực tiếp, còn bên kia cần gom số liệu lại theo từng bài tập để nhìn bức tranh lớn. Vì vậy nhóm tách thành hai thủ tục tương ứng với hai màn hình quen thuộc trên ứng dụng thực tế (`3.2` để quản lý từng bài nộp và `3.3` để theo dõi thống kê theo bài tập).
2. **Chọn cặp `sp_SearchSubmissions` và `sp_ReportAssignmentSubmissionStats`**
   - Cả hai đều xoay quanh bảng `Submission` nhưng tách bạch hai góc nhìn (vận hành từng bài nộp và thống kê tổng hợp theo từng `Assignment`), loại bỏ nguy cơ bị trừ điểm vì trùng lặp logic giữa hai thủ tục.
   - Dữ liệu mẫu `02_seed_data_1.2.sql` hiện đã có sẵn `9` bài nộp trải trên `6` bài tập (`Ass 7..12` với `0` đến `5` bài nộp mỗi bài), đủ để lọc `WHERE` và `HAVING` cho kết quả khác biệt ngay khi thuyết trình mà không cần sửa dữ liệu gốc.
   - Giữ sạch ranh giới với Mục 2.4 (các hàm `CURSOR` tập trung vào tính toán theo từng sinh viên).
3. **Dùng `@Student_ID` tùy chọn và thêm `@Sort_By` ở Thủ tục 1**
   - Cho phép cả **Student** (truyền `@Student_ID` để xem và Thêm/Sửa/Xóa bài của mình) lẫn **Teacher** (để `@Student_ID = NULL` để xem cả lớp và bấm `sp_GradeSubmission`) dùng chung một màn hình **3.2**.
   - Tham số `@Sort_By` mở rộng nhẹ ngoài phạm vi câu chữ 2.3 nhưng đáp ứng trực tiếp yêu cầu Sorting trên giao diện **3.2**, giúp Phần 3 gọi thẳng thủ tục mà không phải quay lại sửa 2.3.
4. **Hiển thị danh sách sinh viên đã nộp bằng `STRING_AGG` ở Thủ tục 2 (và bỏ cột `Late_Students`)**
   - Giữ đúng cấu trúc `1 dòng = 1 Assignment` nhưng giảng viên vẫn nhìn thấy ngay ai đã nộp bài trên từng dòng báo cáo, đồng thời giữ bảng đầu ra gọn cột vì đã có `Late_Count` và `Late_Rate_Pct`.
5. **Chia 2 thành viên làm song song Mục 2.3 cùng lúc 2 thành viên làm Mục 2.4**
   - Tổng khối lượng `2.3 + 2.4` gồm đúng `4` đối tượng SQL độc lập cho `4` thành viên (`0` xung đột file, rút ngắn gần một nửa thời gian cho Phần 3 Web App).
   - Bắt buộc đánh giá chéo giữa hai nhóm (`2.3` review `2.4` và ngược lại) để mọi thành viên đều nắm chắc toàn bộ thủ tục và hàm khi bảo vệ.

## 3. Vai trò và hợp đồng của 2 Stored Procedure

| Hạng mục | Thủ tục 1 (`sp_SearchSubmissions`) | Thủ tục 2 (`sp_ReportAssignmentSubmissionStats`) |
| --- | --- | --- |
| Yêu cầu 2.3 | `JOIN >= 2`, `WHERE`, `ORDER BY` | `JOIN >= 2`, `WHERE`, `Aggregate`, `GROUP BY`, `HAVING`, `ORDER BY` |
| Độ phân giải | `1 dòng = 1 Submission` | `1 dòng = 1 Assignment` |
| Nhóm bảng liên quan | `Submission`, `Student`, `Person`, `Assignment`, `Resource`, `Includes`, `Enrolls`, `Course`, `Submission_file_url`, `Peer_review` | `Assignment`, `Resource`, `Includes`, `Course`, `Department`, `Submission`, `Student`, `Person`, `Peer_review` |
| Tham số `WHERE` | `@Course_Code`, `@Semester`, `@Assignment_ID`, `@Student_ID`, `@Keyword`, `@Submit_Status`, `@Grade_Status` (mặc định `NULL`) | `@Department_ID`, `@Course_Code`, `@Semester` (mặc định `NULL`) |
| Tham số `HAVING` / `ORDER BY` | `@Sort_By` (mặc định `'SUBMIT_DESC'`, không dùng Dynamic SQL) | `@Min_Submissions = 0`, `@Min_Late_Count = 0`, `@Min_Avg_Score = NULL` |
| Vai trò trên Web App | Nguồn dữ liệu chính cho màn hình **3.2** (kèm khóa tổ hợp để gọi 4 thủ tục 2.1) | Nguồn dữ liệu chính cho màn hình **3.3** (dashboard theo dõi tiến độ của giảng viên) |

### Trọng tâm nghiệp vụ và ca biên cần lưu ý

- **Thủ tục 1 (`sp_SearchSubmissions`)**
  - Bắt buộc trả về khóa tổ hợp `(Submission_ID, Assignment_ID, Student_ID)` cùng họ tên tiếng Việt (`Last_Name`, `Middle_Name`, `First_Name`), lớp học phần, tiêu đề bài tập và bài nộp, thời gian nộp, hạn nộp, trạng thái (`Đúng hạn` / `Trễ hạn`), `File_Count`, `Done_Reviews`, `Number_Of_Review_Require`, `Received_Reviews` và `Final_Score`.
  - Phải khớp đúng lớp học phần sinh viên đăng ký để không nhân đôi dòng ở bài tập dùng chung nhiều lớp (`Ass 7`, `Ass 8` giữa `CC01` và `CC06`), giữ đủ bài nộp có `0` file hoặc `0` review (`SV6`), và tính mốc `Submit_Time <= Deadline` là đúng hạn (`SV7`).
- **Thủ tục 2 (`sp_ReportAssignmentSubmissionStats`)**
  - Trả về thông tin bài tập (`Assignment_ID`, `Assignment_Title`, `Course_Code`, `Semester`, `Deadline`), các chỉ số tổng hợp (`Submission_Count`, `Late_Count`, `Late_Rate_Pct`, `Graded_Count`, `Avg_Score`, `Min_Score`, `Max_Score`, `Total_Reviews`) và danh sách `Submitted_Students` gom bằng `STRING_AGG` (hiển thị `Chưa có` nếu trống), sắp xếp theo `Submission_Count DESC, Late_Count DESC, Assignment_ID ASC`.
  - Phải tránh đếm đôi bài nộp và tránh lặp tên sinh viên khi bài tập gắn nhiều lớp (`Ass 7`, `Ass 8`) hoặc có nhiều `Peer_review`, chống lỗi chia cho `0` ở bài chưa ai nộp (`Ass 11`, `Ass 12`), và giữ đúng các bài có `Avg_Score = NULL` khi `@Min_Avg_Score IS NULL`.

## 4. Phạm vi cần tránh và quy trình bàn giao

### Ngoài phạm vi (Out-of-scope)

- Không viết khối `IF ... RAISERROR` kiểm tra tham số đầu vào.
- Không làm phân trang (`OFFSET/FETCH`), không dùng Dynamic SQL (`sp_executesql`).
- Không thêm cột `Late_Students` ở Thủ tục 2 và không chỉnh sửa dữ liệu mẫu `02_seed_data_1.2.sql`.

### Quy trình làm việc

1. Chạy `.\reset_db.bat` ở thư mục gốc để dựng nền sạch `01` đến `04` trên SQL Server cục bộ.
2. Tách nhánh riêng từ `main`, chỉ tạo đúng cặp tệp của mình trong `staging_2.3/` (`sp_<TenThuTuc>_<TenThanhVien>.sql` dùng `CREATE OR ALTER PROCEDURE` và tệp `.md` ghi ngắn gọn ý nghĩa tham số cùng các lệnh `EXEC` demo thuyết trình).
3. Mở Pull Request nhắm vào `main` và nhờ thành viên nhóm `2.4` đánh giá chéo kèm chạy thử lệnh demo; sau khi cả 2 PR vào `main`, gộp thành tệp gốc `06_procedures_2.3.sql` để `reset_db.bat` tự động nạp đủ `Procedures (6)`.
