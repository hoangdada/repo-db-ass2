# MÔ TẢ TRIGGER: `trg_Enrolls_CheckPrerequisite` (Mục 2.2.1)

1. Mục tiêu nghiệp vụ & Lý do dùng Trigger

Theo đặc tả các ràng buộc ngữ nghĩa (Assignment 1, Mục 1.3):

1. **Prerequisite courses:** Để đăng ký một môn học (`Post_Course_Code`), sinh viên bắt buộc phải hoàn thành toàn bộ các môn tiên quyết (`Pre_Course_Code`) trong bảng `Is_Prerequisite_To`.
2. **Passing condition:** Môn tiên quyết chỉ được tính là đã đạt khi `Final_Score > 4.00` (trên 40% thang điểm 10) ở một học kỳ **trước đó** (`e_pre.Semester < i.Semester`).

Do ràng buộc này cần đối chiếu dữ liệu giữa nhiều dòng trong `Enrolls` và JOIN sang bảng `Is_Prerequisite_To`, ràng buộc `CHECK` trong `CREATE TABLE` không thể thực hiện được nên bắt buộc triển khai bằng **Trigger**.

---

## 2. Phân tích cơ chế xử lý theo từng DML

Trigger sử dụng mô hình **`AFTER`** (chạy sau khi các ràng buộc `PK`, `FK`, `UQ`, `CHECK` đã hợp lệ, lúc này bảng `Enrolls` đã phản ánh trạng thái dữ liệu mới) và xử lý theo tập hợp (**Set-based** trên `inserted` & `deleted`) nên hỗ trợ an toàn cho các thao tác đa dòng:

### 2.1. Đối với `INSERT` (Chiều đăng ký mới)

- **Bảng ảo tham gia:** `inserted` chứa các dòng mới đăng ký; `deleted` rỗng.
- **Logic kiểm tra:** Với mỗi dòng `i` trong `inserted`, tìm tất cả môn tiên quyết `p.Pre_Course_Code` của `i.Course_Code`. Nếu tồn tại bất kỳ môn tiên quyết nào mà sinh viên `i.Student_ID` **không có** bản ghi thỏa `e_pre.Semester < i.Semester` và `e_pre.Final_Score > 4.00` trong `Enrolls` $\rightarrow$ Phát sinh thông báo lỗi cho biết sinh viên, môn đăng ký, học kỳ và môn tiên quyết còn thiếu; trigger gọi `ROLLBACK TRANSACTION`.
- **Hỗ trợ đa dòng:** Nếu `INSERT` một batch gồm nhiều dòng (kể cả vừa chèn môn tiên quyết đạt `> 4.00` ở kỳ `251` vừa chèn môn sau ở kỳ `252` trong cùng 1 câu lệnh), `Enrolls` đã chứa cả 2 nên kiểm tra chính xác; ngược lại nếu trong batch có ít nhất 1 dòng thiếu tiên quyết thì toàn bộ batch bị `ROLLBACK` nguyên tử.

### 2.2. Đối với `DELETE` (Chiều bảo vệ tính toàn vẹn lịch sử)

- **Bảng ảo tham gia:** `deleted` chứa các dòng bị xóa; `inserted` rỗng.
- **Logic kiểm tra:** Chỉ xét các dòng bị xóa có `d.Final_Score > 4.00` (vì xóa dòng rớt `<= 4.00` hoặc `NULL` không làm mất điều kiện đậu). Với mỗi dòng đậu bị xóa, kiểm tra xem trong `Enrolls` hiện tại còn tồn tại môn sau `e_post` nào của sinh viên đó (`e_post.Semester > d.Semester`) đang phụ thuộc vào `d.Course_Code` mà **không còn bản ghi đậu nào khác** (ở học kỳ nhỏ hơn) thay thế hay không. Nếu bị hụt điều kiện $\rightarrow$ Phát sinh thông báo lỗi cho biết môn bị xóa/hạ điểm và môn sau bị ảnh hưởng; trigger gọi `ROLLBACK TRANSACTION`.
- **Trường hợp đặc biệt được hỗ trợ:**
  - Nếu sinh viên từng đậu môn tiên quyết ở **2 học kỳ khác nhau** (VD: kỳ `241` được `5.00`, học cải thiện kỳ `251` được `8.50`) và xóa bản ghi `251`: vì bản ghi `241` vẫn còn trong `Enrolls` nên thao tác xóa vẫn **hợp lệ**.
  - Nếu xóa cùng lúc trong 1 câu lệnh `DELETE` cả bản ghi môn tiên quyết lẫn bản ghi môn sau: do môn sau không còn trong `Enrolls` nữa nên thao tác xóa cả chuỗi vẫn **hợp lệ**.

### 2.3. Đối với `UPDATE` (Kết hợp cả 2 chiều)

- **Bảng ảo tham gia:** Cả `inserted` (giá trị mới) và `deleted` (giá trị cũ).
- **Chiều 1 (kiểm tra `inserted`):** Chặn nếu cập nhật `Course_Code`, `Student_ID`, hoặc đẩy `Semester` của môn sau về nhỏ hơn/bằng môn tiên quyết.
- **Chiều 2 (kiểm tra `deleted`):** Chặn nếu hạ `Final_Score` của một dòng đã đậu (từ `> 4.00` xuống `<= 4.00` hoặc `NULL`), hoặc tăng `Semester` của dòng đậu lên lớn hơn/bằng học kỳ của môn sau đã đăng ký.
- Nếu cập nhật điểm từ `8.50` lên `9.00` (vẫn `> 4.00`), cả 2 chiều đều thỏa mãn $\rightarrow$ **Cho phép cập nhật**.

---

## 3. Danh sách thông báo lỗi (`RAISERROR`)

Cả hai thông báo được phát sinh với `Severity = 16`, `State = 1`. Khi điều kiện lỗi xảy ra, trigger hoàn tác giao dịch bằng `ROLLBACK TRANSACTION`.

1. **Đăng ký/cập nhật môn khi chưa đạt môn tiên quyết**
   - Thông báo mẫu: `Student (ID = %d) cannot enroll in or update course %s (semester %s) because prerequisite course %s was not passed with a score above 4.00 in an earlier semester.`
   - Nguyên nhân: Sinh viên chưa có bản ghi đạt môn tiên quyết (`Final_Score > 4.00`) ở một học kỳ nhỏ hơn học kỳ của môn đang đăng ký/cập nhật. Các placeholder `%d`, `%s` được thay bằng ID sinh viên, mã môn, học kỳ và mã môn tiên quyết tương ứng.

2. **Xóa/hạ điểm/sửa thông tin làm mất điều kiện tiên quyết**
   - Thông báo mẫu: `Cannot delete or modify the passed enrollment for course %s (semester %s) for student (ID = %d), because this would invalidate the prerequisite for course %s (semester %s).`
   - Nguyên nhân: Thao tác xóa hoặc cập nhật làm mất bản ghi đạt môn tiên quyết duy nhất ở học kỳ trước, trong khi sinh viên đã đăng ký môn phụ thuộc ở học kỳ sau. Các placeholder `%s`, `%d` được thay bằng mã môn/học kỳ bị ảnh hưởng và ID sinh viên.

---

## 4. Các ca test minh họa (Test Cases)

_(Các ca dưới đây dùng trực tiếp dữ liệu trong `02_seed_data_1.2.sql`. Các quan hệ liên quan là `CO1005 -> CO1027`, `CO1027 -> CO2003`, `CO1007 -> CO2003`, `CO2003 -> CO2013`, `CO2003 -> CO3061` và `CO2013 -> CO3001`. Chạy từng ca độc lập; các ca thành công được bọc trong transaction và rollback để giữ nguyên dữ liệu seed.)_

### Ca 1: `INSERT` hợp lệ (Đủ môn tiên quyết)

- **Kịch bản:** Sinh viên `7` đã đậu `CO2003` ở kỳ `251` với điểm `9.00` và đăng ký `CO2013` ở kỳ `252`.
- **Kết quả mong đợi:** `INSERT` thành công vì môn tiên quyết đã đạt ở học kỳ trước.

```sql
BEGIN TRANSACTION;

INSERT INTO [dbo].[Enrolls] (Student_ID, Course_Code, Semester, Education_Program, Number_Order, Final_Score)
VALUES (7, 'CO2013', '252', 'CLC', 'CC01', NULL);

-- INSERT thành công; hoàn tác để giữ nguyên dữ liệu nền cho lần chạy sau.
ROLLBACK TRANSACTION;
```

### Ca 2: `INSERT` thất bại (Rớt môn tiên quyết hoặc chưa học)

- **Kịch bản:** Sinh viên `14` đã đạt `CO1007` nhưng chưa học/đạt `CO1027`, vẫn đăng ký `CO2003` ở kỳ `252`.
- **Kết quả mong đợi:** Bị từ chối vì thiếu môn tiên quyết `CO1027`; thao tác bị rollback.

```sql
INSERT INTO [dbo].[Enrolls] (Student_ID, Course_Code, Semester, Education_Program, Number_Order, Final_Score)
VALUES (14, 'CO2003', '252', 'CLC', 'CC01', NULL);
```

### Ca 3: `INSERT` thất bại (Đăng ký môn tiên quyết cùng học kỳ)

- **Kịch bản:** Sinh viên `14` đăng ký `CO1005` và môn tiên quyết `CO1027` trong cùng kỳ `242`; điểm `CO1005` là `8.00`.
- **Kết quả mong đợi:** Bị từ chối vì `CO1005` phải được hoàn thành ở học kỳ trước `CO1027`; toàn bộ câu lệnh bị rollback.

```sql
INSERT INTO [dbo].[Enrolls] (Student_ID, Course_Code, Semester, Education_Program, Number_Order, Final_Score)
VALUES
    (14, 'CO1005', '242', 'CLC', 'CC02', 8.00),
    (14, 'CO1027', '242', 'CLC', 'CC01', NULL);
```

### Ca 4: `INSERT` đa dòng thất bại (Kiểm tra xử lý set-based)

- **Kịch bản:** Chèn `CO3061` cho sinh viên `9` (đã đạt `CO2003` kỳ `251`) cùng lúc với `CO2003` cho sinh viên `14` (chưa đạt `CO1027`).
- **Kết quả mong đợi:** Trigger phát hiện dòng không hợp lệ của sinh viên `14` và rollback toàn bộ câu lệnh; dòng `CO3061` của sinh viên `9` cũng không được chèn.

```sql
INSERT INTO [dbo].[Enrolls] (Student_ID, Course_Code, Semester, Education_Program, Number_Order, Final_Score)
VALUES
    (9, 'CO3061', '261', 'CLC', 'CC01', NULL),
    (14, 'CO2003', '252', 'CLC', 'CC01', NULL);
```

### Ca 5: `UPDATE` thất bại (Hạ điểm môn đã đạt xuống mức không đạt)

- **Kịch bản:** Hạ điểm `CO1027` kỳ `242` của sinh viên `7` từ `8.80` xuống `3.50`. Sinh viên đã đạt `CO2003` kỳ `251`, là môn phụ thuộc vào `CO1027`.
- **Kết quả mong đợi:** Bị từ chối; điểm vẫn giữ nguyên giá trị cũ.

```sql
UPDATE [dbo].[Enrolls]
SET Final_Score = 3.50
WHERE Student_ID = 7
  AND Course_Code = 'CO1027'
  AND Semester = '242';
```

### Ca 6: `DELETE` thất bại và `DELETE` hợp lệ

- **Ca 6a - thất bại:** Xóa `CO1027` kỳ `242` của sinh viên `7` trong khi vẫn còn `CO2003` kỳ `251`. Trigger từ chối vì sẽ làm mất điều kiện tiên quyết.

```sql
DELETE FROM [dbo].[Enrolls]
WHERE Student_ID = 7 AND Course_Code = 'CO1027' AND Semester = '242';
```

- **Ca 6b - hợp lệ:** Xóa đồng thời `CO2003` kỳ `251` và môn phụ thuộc `CO2013` kỳ `261` của sinh viên `7`. Sinh viên không còn môn sau nào trong seed phụ thuộc vào `CO2003`, nên thao tác xóa cả hai dòng được chấp nhận.

```sql
BEGIN TRANSACTION;

DELETE FROM [dbo].[Enrolls]
WHERE Student_ID = 7
  AND ((Course_Code = 'CO2003' AND Semester = '251')
    OR (Course_Code = 'CO2013' AND Semester = '261'));

-- DELETE thành công; hoàn tác để giữ nguyên dữ liệu seed.
ROLLBACK TRANSACTION;
```
