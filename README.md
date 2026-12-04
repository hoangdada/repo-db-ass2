# Database System Learning Management System

Dự án xây dựng hệ thống quản lý học tập trực tuyến lấy cảm hứng từ nền tảng BKeL của trường Đại học Bách Khoa, kết hợp cơ chế chấm điểm chéo của Coursera. Hệ thống tập trung giải quyết bài toán quản lý dữ liệu đào tạo, tài nguyên học tập, tự động hóa quy trình đánh giá và ràng buộc tiến độ học tập của sinh viên.

## Tài liệu tham khảo

Báo cáo thiết kế cơ sở dữ liệu Assignment 1 ([Bản xem trước trên Google Drive](https://drive.google.com/file/d/1D2y3Way7Zo8E7oUq76t2z18sshrrlU8R/view))

## Quy tắc làm việc nhóm

* Tuyệt đối không đẩy mã nguồn trực tiếp lên nhánh main.
* Mọi tính năng hoặc bản vá lỗi phải được thực hiện trên nhánh độc lập và tạo Pull Request.
* Bắt buộc thực hiện đánh giá chéo. Một Pull Request muốn được gộp phải có ít nhất một sự chấp thuận từ thành viên khác nhóm nghiệp vụ.
* Chủ nhân của Pull Request tự chịu trách nhiệm giải quyết các xung đột mã nguồn.
* Các tệp lệnh cấu trúc bảng và dữ liệu mẫu tuân thủ nguyên tắc tiến không lùi. Các tệp lệnh chứa logic thủ tục, hàm, trigger áp dụng nguyên tắc ghi đè tại chỗ.

## Cấu trúc thư mục

Kho lưu trữ hiện có các tệp và thư mục sau.

```text
/
├── app/
│   ├── public/
│   ├── server.js
│   └── test-api.ps1
├── scripts/
│   └── reset_db.ps1
├── staging_1.1/
├── staging_2.1/
├── staging_2.2/
│   └── README.md
├── staging_2.3/
│   └── README.md
├── staging_2.4/
│   └── README.md
├── 01_create_table_1.1.sql
├── 02_seed_data_1.2.sql
├── 03_alter_student_total_credits.sql
├── 04_procedures_2.1.sql
├── 05_triggers_2.2.sql
├── 06_procedures_2.3.sql
├── 07_functions_2.4.sql
├── README.md
├── reset_db.bat
└── run_app.bat
```

### Vai trò 7 tệp SQL tại thư mục gốc

Chạy các tệp SQL từ `01` đến `07` theo thứ tự số để khởi tạo cơ sở dữ liệu `bk_db_ass2`.

| Thứ tự | Tệp SQL | Giai đoạn | Nguyên tắc thay đổi | Bối cảnh và vai trò hiện tại |
| --- | --- | --- | --- | --- |
| 01 | `01_create_table_1.1.sql` | Phần 1.1 | Tiến không lùi | Tạo cơ sở dữ liệu `bk_db_ass2` cùng toàn bộ 19 bảng vật lý, khóa chính, khóa ngoại và ràng buộc `CHECK` / `UNIQUE` chính thức. |
| 02 | `02_seed_data_1.2.sql` | Phần 1.2 | Tiến không lùi | Nạp 268 dòng dữ liệu mẫu đồng nhất cho cả 19 bảng theo kịch bản 10 sinh viên (`SV1` đến `SV10`) phục vụ kiểm thử thủ tục, trigger và hàm. |
| 03 | `03_alter_student_total_credits.sql` | Tiền đề 2.2 | Tiến không lùi | Migration bổ sung cột dẫn xuất `Student.Total_Credits` cùng `CK_Student_TotalCredits` và tính sẵn tổng tín chỉ ban đầu cho 10 sinh viên. Tách thành tệp `03` thay vì sửa thẳng vào `01` để giữ nguyên tắc không sửa ngược lược đồ gốc. |
| 04 | `04_procedures_2.1.sql` | Phần 2.1 | Ghi đè tại chỗ | Gộp trọn 4 stored procedure quản lý bài nộp (`sp_DeleteSubmission`, `sp_InsertSubmission`, `sp_UpdateSubmission`, `sp_GradeSubmission`) với đầy đủ kiểm tra nghiệp vụ và xử lý giao dịch. |
| 05 | `05_triggers_2.2.sql` | Phần 2.2 | Ghi đè tại chỗ | Gộp trọn 6 trigger của Mục 2.2 gồm chặn chu trình tiên quyết (`trg_IsPrerequisiteTo_NoCycle`), chặn vi phạm tiên quyết (`trg_Enrolls_CheckPrerequisite`), Domino Tầng 1 (`trg_Attempt_UpdateEnrollFinalScore`, `trg_Submission_UpdateEnrollFinalScore`) và Domino Tầng 2 (`trg_Enrolls_UpdateStudentTotalCredits`, `trg_Course_UpdateStudentTotalCredits`). |
| 06 | `06_procedures_2.3.sql` | Phần 2.3 | Ghi đè tại chỗ | Tạo `sp_SearchSubmissions` để lọc và sắp xếp bài nộp, cùng `sp_ReportAssignmentSubmissionStats` để thống kê bài nộp theo bài tập. |
| 07 | `07_functions_2.4.sql` | Phần 2.4 | Ghi đè tại chỗ | Tạo `fn_CalculateStudentGPA` để tính GPA và `fn_EvaluateCourseProgress` để tính tiến độ môn học. |

### Thư mục hỗ trợ và thư mục staging

* `reset_db.bat` gọi `scripts/reset_db.ps1` để dựng lại cơ sở dữ liệu trên Windows. Tập lệnh chạy các tệp SQL từ `01` đến `07`, bỏ qua tệp trống và in số bảng, dòng dữ liệu, procedure, trigger và function.
* `staging_1.1/`, `staging_2.1/`, `staging_2.2/`, `staging_2.3/` và `staging_2.4/` chứa mã nguồn nháp độc lập cùng tài liệu phân công cho từng giai đoạn để làm việc song song không xung đột. Xem chi tiết từng giai đoạn tại [`staging_2.2/README.md`](staging_2.2/README.md), [`staging_2.3/README.md`](staging_2.3/README.md) và [`staging_2.4/README.md`](staging_2.4/README.md).

## Quy trình khởi tạo và reset cơ sở dữ liệu

Bạn có thể dựng mới hoặc làm sạch `bk_db_ass2` bằng một trong hai cách dưới đây.

### Cách 1. Chạy tự động bằng reset_db.bat (khuyên dùng)

Tập lệnh `reset_db.bat` tự phát hiện instance SQL Server cục bộ (`localhost` hoặc `.\SQLEXPRESS`), xóa sạch cơ sở dữ liệu đích kể cả khi bảng hoặc dữ liệu đang lỗi, rồi chạy tuần tự mọi tệp `01_*.sql`, `02_*.sql`, ... ở thư mục gốc theo đúng thứ tự số (tự động gắn `[SKIP]` cho tệp trống).

1. Nhấp đúp tệp `reset_db.bat` ở thư mục gốc của kho lưu trữ. Nếu chạy từ PowerShell hoặc Command Prompt, thực thi lệnh sau.

```powershell
.\reset_db.bat
```

2. Nếu máy dùng SQL Server Express hoặc một named instance riêng, truyền tên instance qua tham số `-Server`.

```powershell
.\reset_db.bat -Server ".\SQLEXPRESS"
```

3. Dùng `-Database` để dựng cơ sở dữ liệu kiểm thử riêng. Khi cần thử một tệp trong `staging_2.3/` hoặc `staging_2.4/`, dùng thêm `-ExtraScript` để chạy tệp đó sau bộ SQL chính.

```powershell
.\reset_db.bat -Database bk_db_ass2_test -ExtraScript "staging_2.3\sp_SearchSubmissions_Khoi.sql"
```

4. Kiểm tra kết quả của bộ SQL chính khi chạy riêng. Kết quả mẫu gồm 19 bảng, 268 dòng, 6 procedure, 6 trigger và 2 function.
5. Mở SQL Server Management Studio (SSMS) và bấm **Refresh** trên `bk_db_ass2` để xem cấu trúc và dữ liệu mới.

### Cách 2. Chạy thủ công trong SSMS

Dùng cách này khi bạn muốn chạy trực tiếp từng tệp lệnh trong SQL Server Management Studio.

1. Mở SSMS và kết nối tới máy chủ SQL Server cục bộ.
2. Mở tệp `01_create_table_1.1.sql` và nhấn **Execute (F5)** để tạo cơ sở dữ liệu `bk_db_ass2` và 19 bảng.
3. Mở và chạy lần lượt `02_seed_data_1.2.sql`, `03_alter_student_total_credits.sql`, `04_procedures_2.1.sql` và `05_triggers_2.2.sql` theo đúng thứ tự tăng dần.
4. Chạy `06_procedures_2.3.sql`, sau đó chạy `07_functions_2.4.sql`.

## Cấu hình môi trường

Ứng dụng chạy trên Windows với Node.js 22 trở lên, npm, SQL Server cục bộ và Microsoft ODBC Driver 17 hoặc 18 for SQL Server. Tài khoản Windows chạy ứng dụng cần quyền truy cập cơ sở dữ liệu. Ứng dụng dùng Windows Authentication qua `mssql/msnodesqlv8`.

Nếu cần đổi cấu hình mặc định, chép `app/.env.example` thành `app/.env` rồi chỉnh các biến cần thiết.

| Biến | Giá trị mặc định | Ý nghĩa |
| --- | --- | --- |
| `PORT` | `3000` | Cổng HTTP trên `127.0.0.1`. |
| `DB_SERVER` | `localhost` | Tên instance SQL Server. Với SQL Server Express, có thể dùng `.\SQLEXPRESS`. |
| `DB_NAME` | `bk_db_ass2` | Cơ sở dữ liệu đích. |
| `DB_DRIVER` | `ODBC Driver 17 for SQL Server` | Tên driver đã cài. Đặt `ODBC Driver 18 for SQL Server` nếu máy dùng bản 18. |

## Quy trình cài đặt ứng dụng

1. Bấm đúp `run_app.bat` ở thư mục gốc. Nếu thiếu Node.js 22 trở lên hoặc ODBC Driver 17/18, launcher dùng WinGet để cài. Lần đầu cần Internet và có thể cần xác nhận quyền cài đặt Windows.
2. Khi terminal in địa chỉ, mở [BK-LMS](http://127.0.0.1:3000) trên trình duyệt. Nếu đã đổi `PORT`, dùng địa chỉ trong terminal. Giữ cửa sổ terminal mở trong khi dùng ứng dụng.

Khi chưa cấu hình `DB_SERVER`, launcher thử `localhost`, `.\SQLEXPRESS`, rồi các instance SQL Server đã đăng ký trên máy. Nó nạp script `01`–`07` vào database mới và dùng lại database đã tồn tại. SQL Server cần đang chạy và tài khoản Windows cần quyền tạo database cho lần đầu.

Launcher báo cần cập nhật nếu cơ sở dữ liệu còn dùng thủ tục bài nộp hoặc thống kê cũ. Với `bk_db_ass2`, chạy lại `04_procedures_2.1.sql` và `06_procedures_2.3.sql` ở thư mục gốc trong SSMS, rồi mở lại ứng dụng. Hai script cập nhật thủ tục bằng `CREATE OR ALTER` và có thể chạy trên dữ liệu hiện có. Chỉ nạp các bản `staging_2.1` và `staging_2.3` vào cơ sở dữ liệu thử nghiệm bản nháp.

### Demo Phase 3

1. **3.1 và 3.2, danh sách và thao tác bài nộp.** Trong **Submissions**, chọn **Student** và sinh viên `#15`. Dùng **Add submission** cho bài tập `#7` và nhập tiêu đề `Phase 3 demo`. Thử URL `abc.pdf` để thấy lỗi từ `sp_InsertSubmission`. Sau đó nhập `https://example.com/phase3.pdf` và `https://example.com/notes.pdf`, mỗi URL một dòng. Gửi bài để thấy hai liên kết trong cột **Attachment URLs** ngay sau tiêu đề bài nộp. Tìm bài theo tiêu đề, đổi **Sort by**, rồi dùng **Edit** và **Delete** ngay trên dòng. Chọn sinh viên `#10` và thử sửa bài nộp `#4` để thấy lỗi khi bài đã được chấm.
2. **3.3, thống kê.** Chuyển sang **Instructor** và mở **Statistics**. Chọn môn `CO2013`, kỳ `261`, đặt **Minimum submissions** và **Minimum late submissions** bằng `1`, rồi bấm **View results**. Các lựa chọn môn và kỳ đi vào `WHERE`. Hai ngưỡng số bài đi vào `HAVING` trong `sp_ReportAssignmentSubmissionStats`.
3. **Chấm điểm và tóm tắt.** Trong **Instructor**, chấm `8.75` cho bài nộp `#2`. Quay về **Student** và chọn sinh viên `#8`. Trên dữ liệu mẫu mới, tín chỉ đổi từ `17` lên `21` và GPA tích lũy từ `8.06` lên `8.18`.

### Kiểm thử API

Chạy lệnh sau từ thư mục gốc. Tập lệnh tự tạo một cơ sở dữ liệu kiểm thử riêng, khởi động API trên cổng tạm và kiểm tra cả tám endpoint. Nếu dùng instance khác `localhost`, thêm `-Server ".\SQLEXPRESS"` hoặc tên instance của bạn.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\app\test-api.ps1
```

## Điểm nhấn kỹ thuật

* Thiết lập cơ sở dữ liệu vật lý với đầy đủ khóa chính, khóa ngoại, ràng buộc dữ liệu và dữ liệu mẫu sát thực tế.
* Xây dựng hệ thống Stored Procedure xử lý các thao tác thêm, sửa, xóa với cơ chế xác thực dữ liệu chặt chẽ và thông báo lỗi tường minh bằng RAISERROR.
* Triển khai Trigger để tự động chặn các vi phạm nghiệp vụ và tính toán các thuộc tính dẫn xuất theo hiệu ứng dây chuyền.
* Tối ưu hóa các Stored Procedure truy vấn và báo cáo, ứng dụng linh hoạt các kỹ thuật gom nhóm, hàm thống kê và liên kết nhiều bảng.
* Lập trình Function tính toán phức tạp sử dụng con trỏ và các cấu trúc điều khiển luồng.
* Xây dựng giao diện ứng dụng kết nối trực tiếp với cơ sở dữ liệu, hỗ trợ tìm kiếm, sắp xếp và bắt lỗi logic từ tầng dữ liệu đẩy lên.

## Thông tin dự án

**Lớp** CC06.Group 7 (Học kỳ 261)
**Giảng viên hướng dẫn**

* Dương Huỳnh Anh Đức (lab session)
* Trương Tuấn Anh (theory session)

**Danh sách thành viên**

| Họ và tên | Mã số sinh viên | Vai trò chính |
| --- | --- | --- |
| Lương Thế Hoàng | 2453471 | Lead, DDL tổng, Seed data, Insert Submission (2.1), Domino Tầng 1 (2.2), Course Progress Function (2.4) |
| Hoàng Lâm Đăng Khôi | 2452575 | Update Submission (2.1), Domino Tầng 2 `Total_Credits` (2.2), Search Submissions Procedure (2.3) |
| Nguyễn Quốc Việt | 2453415 | Grade Submission (2.1), Check Prerequisite `Enrolls` (2.2), Assignment Stats Procedure (2.3) |
| Văn Lộc Tuấn | 2453372 | Delete Submission (2.1), No-Cycle Prerequisite `Is_Prerequisite_To` (2.2), Student GPA Function (2.4) |
