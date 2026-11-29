# Bức tranh tổng quát mục 2.4 (Functions với Cursor)

Tài liệu này tóm gọn bối cảnh, hai nhu cầu thực tế của sinh viên và lý do chọn 2 hàm cho Mục 2.4 để nhóm nắm mạch chung trước khi triển khai song song với Mục 2.3 và gộp vào `07_functions_2.4.sql`.

## 1. Bức tranh tổng quát

Trong khi Mục 2.1 và 2.3 xoay quanh thao tác và thống kê bài nộp (`Submission`), còn Mục 2.2 tự động bảo vệ tiên quyết và cập nhật điểm/tín chỉ ở tầng cơ sở dữ liệu, thì Mục 2.4 bổ sung mảnh ghép còn lại là **góc nhìn theo dõi tiến độ và kết quả học tập của chính sinh viên**.

Đề bài yêu cầu xây dựng **2 Function** có tham số đầu vào, kiểm tra tính hợp lệ của dữ liệu đầu vào, đọc dữ liệu bằng câu truy vấn, dùng **`CURSOR`** kết hợp **`IF` / `LOOP`** để tính toán và trả kết quả. Hai hàm được chọn nối thẳng vào luồng demo từ 2.1 qua 2.2 thành một vòng khép kín.

```mermaid
flowchart LR
    f1["Hàm 1 fn_EvaluateCourseProgress (Đang học môn xong bao nhiêu %)"] --> sp21["Chấm bài 2.1 sp_GradeSubmission (SV2 đạt 8.75 bài Ass 7)"]
    sp21 --> trg22["Domino 2.2 tự chạy ngầm (CO2013 ra 8.67 và Total_Credits 17 lên 21)"]
    trg22 --> f2["Hàm 2 fn_CalculateStudentGPA (GPA kỳ 261 lên 8.67 và tích lũy 8.06 lên 8.18)"]
```

## 2. Hai nhu cầu thực tế của người học và lý do chọn 2 hàm

### Hàm 1. `fn_EvaluateCourseProgress` (Đo tỷ lệ hoàn thành một môn học `%`)

- **Người dùng cần gì (What)** Khi mở một môn đang học trên BKeL hay Coursera, sinh viên muốn biết ngay mình đã hoàn thành được bao nhiêu phần trăm khối lượng đánh giá của môn đó. Theo quy tắc Assignment 1, mỗi bài **Quiz** chỉ tính hoàn thành khi điểm cao nhất lớn hơn hẳn điểm qua bài (`MAX(Score) > Grade_To_Pass`), còn mỗi bài **Assignment** đòi hỏi sinh viên vừa đã nộp bài vừa đi chấm chéo đủ số lượt yêu cầu (`Peer_review >= Number_Of_Review_Require`). Hàm nhận mã sinh viên, mã môn và học kỳ rồi trả về tỷ lệ phần trăm từ `0.00` đến `100.00` (hoặc `-1.00` nếu tham số không hợp lệ hay sinh viên chưa đăng ký lớp đó).
- **Vì sao chọn (Why)** Một lớp học phần trong `Includes` gồm nhiều bài `Quiz` và `Assignment` khác loại nhau, nên mở `CURSOR` duyệt từng đầu mục rồi dùng `IF` rẽ nhánh kiểm tra điều kiện tương ứng là cực kỳ tự nhiên. Bài toán này cũng khai thác đúng phần luật `Grade_To_Pass` chưa bị trùng với 2.1, 2.2 hay 2.3 và cho kết quả phân hóa rõ ngay trên `CO2013` kỳ `261` (`SV1 = 16.67%` do Quiz 1 đúng mốc `5.00 = 5.00`, `SV2 = 33.33%`, `SV3 = 0.00%`, `SV7 = 25.00%`).

### Hàm 2. `fn_CalculateStudentGPA` (Tính GPA học kỳ hoặc GPA tích lũy)

- **Người dùng cần gì (What)** Sinh viên muốn xem nhanh điểm trung bình của riêng một học kỳ (truyền `@Semester`) hoặc điểm trung bình tích lũy từ đầu khóa (để `@Semester = NULL`). GPA thực tế phải nhân theo trọng số tín chỉ từng môn (`Number_Of_Credits`), bỏ qua các môn đang học chưa có điểm (`Final_Score IS NULL`), và khi tính tích lũy toàn khóa nếu có học lại cải thiện điểm (như `SV5` rớt `CO1005` `3.50` rồi học lại đậu `7.50`) thì chỉ lấy điểm cao nhất một lần cho môn đó. Hàm trả `-1.00` nếu mã sinh viên không hợp lệ và trả `0.00` nếu sinh viên chưa có môn nào có điểm (`SV10`).
- **Vì sao chọn (Why)** Duyệt bảng điểm có trọng số tín chỉ bằng `CURSOR` + `IF` vừa sát nghiệp vụ MyBK vừa khép kín luồng demo toàn hệ thống. Trước khi chấm bài, `SV2` có GPA tích lũy `8.06` (`17` tín chỉ) và GPA kỳ `261` là `0.00`; chỉ cần chấm thử `Ass 7 = 8.75` bằng `sp_GradeSubmission`, Domino 2.2 đẩy `CO2013` lên `8.67` và gọi lại hàm sẽ thấy ngay GPA kỳ `261` lên `8.67` và GPA tích lũy tăng lên `8.18`.

## 3. Phân công và hợp đồng 2 hàm

| Hạng mục | Hàm 1 (Hoàng) | Hàm 2 (Tuấn) |
| --- | --- | --- |
| Tên hàm và tham số | `[dbo].[fn_EvaluateCourseProgress](@Student_ID, @Course_Code, @Semester)` | `[dbo].[fn_CalculateStudentGPA](@Student_ID, @Semester)` |
| Kiểu trả về | `DECIMAL(5, 2)` (`0.00` đến `100.00`, lỗi `-1.00`) | `DECIMAL(4, 2)` (`0.00` đến `10.00`, lỗi `-1.00`) |
| Nhánh đề xuất | `2.4/course-progress-hoang` | `2.4/student-gpa-tuan` |
| Cặp tệp bàn giao | `staging_2.4/fn_EvaluateCourseProgress_Hoang.sql` và `.md` | `staging_2.4/fn_CalculateStudentGPA_Tuan.sql` và `.md` |
| Bảng liên quan | `Student`, `Enrolls`, `Includes`, `Quiz`, `Attempt`, `Assignment`, `Submission`, `Peer_review` | `Student`, `Enrolls`, `Course` |

## 4. Lưu ý kỹ thuật SQL Server và quy trình bàn giao

- **Kiểm tra đầu vào trong Function** SQL Server không cho phép gọi `RAISERROR` hay `THROW` trong Function, nên kiểm tra bằng `IF` + `EXISTS` và trả quy ước `-1.00` khi đầu vào sai (ID không tồn tại, là `Teacher`, `NULL`, chưa đăng ký môn).
- **Khai báo con trỏ an toàn** luôn dùng `DECLARE ... CURSOR LOCAL FAST_FORWARD FOR ...` và gọi `CLOSE` cùng `DEALLOCATE` trước mọi nhánh `RETURN` để gọi được hàm trong câu lệnh `SELECT` trên nhiều sinh viên cùng lúc mà không đụng tên con trỏ.
- **Quy trình gọn 3 bước** chạy `.\reset_db.bat` để có nền sạch `01` đến `04`, tách nhánh riêng chỉ sửa đúng cặp `.sql` và `.md` của mình trong `staging_2.4/` (kèm các câu `SELECT` demo thuyết trình), rồi mở PR để nhóm `2.3` đánh giá chéo trước khi gộp vào `07_functions_2.4.sql` (`reset_db.bat` sẽ tự báo `Functions (2)`).
