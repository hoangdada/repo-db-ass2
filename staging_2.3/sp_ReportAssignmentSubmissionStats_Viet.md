# MÔ TẢ THỦ TỤC BÁO CÁO: `sp_ReportAssignmentSubmissionStats` (Mục 2.3)

- **Phụ trách:** Nguyễn Quốc Việt
- **Màn hình phục vụ:** Màn hình tổng quan bài tập (3.3) — chuyển tiếp sang chi tiết bài nộp (3.2)
- **Tệp SQL:** `staging_2.3/sp_ReportAssignmentSubmissionStats_Viet.sql`

---

## 1. Ý nghĩa các tham số đầu vào (`WHERE` & `HAVING`)

### 1.1. Nhóm tham số lọc trước khi gom nhóm (`WHERE` — mặc định `NULL`)

Cho phép giảng viên lọc báo cáo theo phạm vi quản lý; nếu truyền `NULL` (hoặc bỏ qua) thì bỏ qua tiêu chí lọc tương ứng:

- `@Department_ID SMALLINT = NULL`: Lọc các bài tập thuộc những môn học do Khoa có `ID` này quản lý (`Department.ID`).
- `@Course_Code CHAR(6) = NULL`: Lọc theo mã môn học cụ thể (VD: `'CO2014'`).
- `@Semester VARCHAR(10) = NULL`: Lọc theo học kỳ cụ thể (VD: `'261'`).

### 1.2. Nhóm tham số lọc sau khi tổng hợp (`HAVING`)

Cho phép giảng viên tìm nhanh các bài tập nổi bật theo chỉ số thống kê:

- `@Min_Submissions INT = 0`: Lọc các bài tập có tối thiểu `N` bài nộp (`Submission_Count >= @Min_Submissions`). Mặc định `0` để hiển thị cả những bài tập chưa có sinh viên nào nộp.
- `@Min_Late_Count INT = 0`: Lọc các bài tập có tối thiểu `N` bài nộp trễ hạn (`Late_Count >= @Min_Late_Count`).
- `@Min_Avg_Score DECIMAL(4, 2) = NULL`: Lọc các bài tập có điểm trung bình đạt từ ngưỡng này trở lên (`Avg_Score >= @Min_Avg_Score`).
  - Khi `@Min_Avg_Score IS NULL`: Các bài tập chưa chấm điểm (`Avg_Score = NULL`, kể cả bài có 0 lượt nộp) **vẫn được hiển thị** trên bảng tổng quan.
  - Khi truyền một ngưỡng điểm (VD: `5.00`): Biểu thức `NULL >= 5.00` trả về `UNKNOWN`, do đó các bài tập chưa có điểm (`Avg_Score = NULL`) **tự động bị lọc ra**.

---

## 2. Xử lý các điểm biên kỹ thuật (Edge Cases)

1. **Tránh đếm gấp đôi bài nộp & lặp tên trong `STRING_AGG` (bài tập dùng chung nhiều lớp như Ass 7, Ass 8):**
   - Trong `Includes`, một `Assignment` dùng chung cho nhiều lớp (`CC01`, `CC06`...) có cùng `(Resource_ID, Course_Code, Semester)`. Thủ tục dùng CTE `DistinctAssignmentCourse` (`SELECT DISTINCT Resource_ID, Course_Code, Semester`) trước khi `JOIN` để mỗi cặp `(Assignment, Course, Semester)` chỉ xuất hiện đúng 1 lần.
2. **Tránh nhân bản dòng `Submission` do có nhiều lượt `Peer_review`:**
   - Nếu `LEFT JOIN` trực tiếp `Peer_review`, mỗi bài nộp có $k$ lượt đánh giá sẽ bị nhân thành $k$ dòng, làm sai lệch `Submission_Count`, `Late_Count`, `AVG(Final_Score)` và lặp tên trong `STRING_AGG`. Thủ tục dùng CTE `ReviewPerSubmission` để đếm trước số lượt review theo từng bài nộp rồi mới `LEFT JOIN`.
3. **Xử lý bài tập 0 người nộp (Ass 11, Ass 12) & chống lỗi chia cho 0:**
   - Dùng `LEFT JOIN` từ `Assignment` sang `Submission`, kết hợp `COUNT(sub.ID)` (không dùng `COUNT(*)`) để trả về `0`.
   - `Late_Rate_Pct` dùng `CASE WHEN COUNT(sub.ID) = 0 THEN 0.00 ELSE ... END` để tránh lỗi chia cho 0 (`Divide by zero`).
   - `Submitted_Students`: Với bài 0 người nộp, `p.ID IS NULL` trả về `NULL` cho `STRING_AGG`, sau đó bọc `ISNULL(..., N'Chưa có')`. Khi có người nộp, dùng `CONCAT_WS` kết hợp `NULLIF` trên `Middle_Name` để ghép đúng họ tên tiếng Việt (không bị `NULL` cả họ tên nếu `Middle_Name` bị trống).

---

## 3. Các lệnh `EXEC` demo thuyết trình

### Demo 1: Xem toàn bộ bảng thống kê tổng quan (mặc định)

Hiển thị đầy đủ tất cả bài tập (bao gồm cả Ass 7, Ass 8 dùng chung nhiều lớp không bị lặp dòng, và Ass 11, Ass 12 có `Submission_Count = 0`, `Late_Rate_Pct = 0.00`, `Submitted_Students = N'Chưa có'`).

```sql
EXEC [dbo].[sp_ReportAssignmentSubmissionStats];
```

### Demo 2: Lọc theo Khoa, Môn học và Học kỳ (`WHERE`)

Thống kê riêng các bài tập của môn `CO2014` trong học kỳ `261` (thuộc Khoa `ID = 1`):

```sql
EXEC [dbo].[sp_ReportAssignmentSubmissionStats]
    @Department_ID = 1,
    @Course_Code   = 'CO2014',
    @Semester      = '261';
```

### Demo 3: Lọc các bài tập đã có bài nộp và có sinh viên nộp trễ (`HAVING`)

Tìm nhanh các bài tập có ít nhất 1 bài nộp và có ít nhất 1 bài trễ hạn để giảng viên bấm xem chi tiết:

```sql
EXEC [dbo].[sp_ReportAssignmentSubmissionStats]
    @Min_Submissions = 1,
    @Min_Late_Count  = 1;
```

### Demo 4: Lọc theo ngưỡng điểm trung bình (`@Min_Avg_Score`)

Chứng minh các bài tập chưa có bài nào được chấm (`Avg_Score IS NULL`) bị lọc ra khỏi kết quả khi truyền ngưỡng điểm `>= 5.00`:

```sql
EXEC [dbo].[sp_ReportAssignmentSubmissionStats]
    @Min_Avg_Score = 5.00;
```

### Demo 5: Kịch bản giao tác chứng minh thống kê tự động cập nhật sau khi chấm điểm (`sp_GradeSubmission`)

Sử dụng `BEGIN TRAN ... ROLLBACK TRAN` để gọi `sp_GradeSubmission` chấm điểm cho một bài nộp chưa có điểm (sau deadline và đã đủ lượt peer-review), đối chiếu kết quả thống kê trước và sau khi chấm mà không làm thay đổi dữ liệu mẫu gốc:

> (Lưu ý: Chọn `@Submission_ID`, `@Assignment_ID`, `@Student_ID` tương ứng một bài nộp có `Final_Score IS NULL` trong dữ liệu mẫu đã qua `Deadline` và đủ lượt `Peer_review`, VD trong bảng test thực tế của nhóm).

```sql
BEGIN TRAN;

    -- 1. Thống kê TRƯỚC khi chấm điểm (ghi nhận Graded_Count, Avg_Score, Min_Score, Max_Score ban đầu)
    EXEC [dbo].[sp_ReportAssignmentSubmissionStats]
        @Course_Code = 'CO2014',
        @Semester    = '261';

    -- 2. Giảng viên chấm điểm cho 1 bài nộp đủ điều kiện (thay ID phù hợp từ 02_seed_data_1.2.sql)
    EXEC [dbo].[sp_GradeSubmission]
        @Submission_ID = 1,
        @Assignment_ID = 7,
        @Student_ID    = 6,
        @Final_Score   = 9.50;

    -- 3. Thống kê SAU khi chấm điểm (Graded_Count tăng thêm 1; Avg_Score, Min_Score, Max_Score tự cập nhật)
    EXEC [dbo].[sp_ReportAssignmentSubmissionStats]
        @Course_Code = 'CO2014',
        @Semester    = '261';

ROLLBACK TRAN;
```
