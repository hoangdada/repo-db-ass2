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
└── reset_db.bat
```

### Vai trò 7 tệp SQL tại thư mục gốc

Các script chạy tuần tự từ `01` đến `07` để dựng cơ sở dữ liệu `bk_db_ass2` từ đầu.

| Thứ tự | Tệp SQL | Giai đoạn | Nguyên tắc thay đổi | Bối cảnh và vai trò hiện tại |
| --- | --- | --- | --- | --- |
| 01 | `01_create_table_1.1.sql` | Phần 1.1 | Tiến không lùi | Tạo cơ sở dữ liệu `bk_db_ass2` cùng toàn bộ 19 bảng vật lý, khóa chính, khóa ngoại và ràng buộc `CHECK` / `UNIQUE` chính thức. |
| 02 | `02_seed_data_1.2.sql` | Phần 1.2 | Tiến không lùi | Nạp 268 dòng dữ liệu mẫu đồng nhất cho cả 19 bảng theo kịch bản 10 sinh viên (`SV1` đến `SV10`) phục vụ kiểm thử thủ tục, trigger và hàm. |
| 03 | `03_alter_student_total_credits.sql` | Tiền đề 2.2 | Tiến không lùi | Migration bổ sung cột dẫn xuất `Student.Total_Credits` cùng `CK_Student_TotalCredits` và tính sẵn tổng tín chỉ ban đầu cho 10 sinh viên. Tách thành tệp `03` thay vì sửa thẳng vào `01` để giữ nguyên tắc không sửa ngược lược đồ gốc. |
| 04 | `04_procedures_2.1.sql` | Phần 2.1 | Ghi đè tại chỗ | Gộp trọn 4 stored procedure quản lý bài nộp (`sp_DeleteSubmission`, `sp_InsertSubmission`, `sp_UpdateSubmission`, `sp_GradeSubmission`) với đầy đủ kiểm tra nghiệp vụ và xử lý giao dịch. |
| 05 | `05_triggers_2.2.sql` | Phần 2.2 | Ghi đè tại chỗ | Gộp trọn 6 trigger của Mục 2.2 gồm chặn chu trình tiên quyết (`trg_IsPrerequisiteTo_NoCycle`), chặn vi phạm tiên quyết (`trg_Enrolls_CheckPrerequisite`), Domino Tầng 1 (`trg_Attempt_UpdateEnrollFinalScore`, `trg_Submission_UpdateEnrollFinalScore`) và Domino Tầng 2 (`trg_Enrolls_UpdateStudentTotalCredits`, `trg_Course_UpdateStudentTotalCredits`). |
| 06 | `06_procedures_2.3.sql` | Phần 2.3 | Ghi đè tại chỗ | Tìm kiếm, lọc, sắp xếp bài nộp và thống kê theo bài tập, môn học, học kỳ. |
| 07 | `07_functions_2.4.sql` | Phần 2.4 | Ghi đè tại chỗ | Tính GPA tích lũy, GPA học kỳ và tiến độ môn học. |

`Submission` lưu bài tập và sinh viên. Khi bài tập dùng chung, `sp_SearchSubmissions` hiển thị một lớp học phần phù hợp với bộ lọc, ưu tiên kỳ mới nhất rồi đến mã môn. `sp_ReportAssignmentSubmissionStats` tính bài nộp vào từng nhóm môn và kỳ mà sinh viên đã đăng ký lớp có bài tập đó. Một bài nộp có thể xuất hiện trong số liệu của nhiều nhóm.

### Thư mục hỗ trợ và thư mục staging

* `reset_db.bat` và `scripts/reset_db.ps1` xóa sạch và khởi tạo lại `bk_db_ass2` trên Windows theo thứ tự `01` đến `07`. Dùng `-Database` để chọn tên CSDL thử nghiệm riêng và `-ExtraScript` để chạy kèm tệp nháp. Tập lệnh bỏ qua tệp trống và in số bảng, số dòng, procedure, trigger và function.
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

3. Khi phát triển tệp nháp trong `staging_2.3/` hoặc `staging_2.4/`, dùng `-ExtraScript` để nạp tệp đó sau các script gốc vào CSDL thử nghiệm.

```powershell
   .\reset_db.bat -Database bk_db_ass2_test -ExtraScript "staging_2.3\sp_SearchSubmissions_Khoi.sql"
```

4. Kiểm tra kết quả gồm `19` bảng, `268` dòng, `6` procedure, `6` trigger và `2` function.
5. Mở SQL Server Management Studio (SSMS) và bấm **Refresh** trên `bk_db_ass2` để xem cấu trúc và dữ liệu mới.

### Cách 2. Chạy thủ công trong SSMS

Dùng cách này khi bạn muốn chạy trực tiếp từng tệp lệnh trong SQL Server Management Studio.

1. Mở SSMS và kết nối tới máy chủ SQL Server cục bộ.
2. Mở tệp `01_create_table_1.1.sql` và nhấn **Execute (F5)** để tạo cơ sở dữ liệu `bk_db_ass2` và 19 bảng.
3. Mở và chạy lần lượt các tệp SQL từ `02_seed_data_1.2.sql` đến `07_functions_2.4.sql` theo thứ tự số.

## Cấu hình môi trường

Phần này đang được để trống và sẽ cập nhật danh sách các biến môi trường cần thiết ở giai đoạn code web application.

## Quy trình cài đặt ứng dụng

Phần này đang được để trống và sẽ bổ sung hướng dẫn cài đặt chi tiết máy chủ Node.js và giao diện React sau khi hoàn thiện mã nguồn.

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
