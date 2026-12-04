# Phân tích Hàm `fn_EvaluateCourseProgress`

| Thuộc tính | Giá trị |
| --- | --- |
| Issue | `#49` (Mục 2.4, Hàm 1) |
| Phụ trách | Lương Thế Hoàng (`2.4/course-progress-hoang`) |
| Chữ ký | `[dbo].[fn_EvaluateCourseProgress](@Student_ID SMALLINT, @Course_Code CHAR(6), @Semester VARCHAR(10)) RETURNS DECIMAL(5, 2)` |
| Tệp SQL | `staging_2.4/fn_EvaluateCourseProgress_Hoang.sql` |

## 1. Quy tắc kiểm tra đầu vào và tính toán

1. **Kiểm tra đầu vào (trả `-1.00` khi sai)** Chặn tham số `NULL` ngay đầu hàm, sau đó truy vấn `Enrolls` để lấy đúng lớp học phần `(@Education_Program, @Number_Order)` sinh viên đã đăng ký. Do khóa ngoại `FK_Enrolls_Student` và `FK_Enrolls_Session` bảo chứng, kiểm tra một bước trên `Enrolls` tự động chặn luôn mã giảng viên, mã sinh viên/môn không tồn tại và trường hợp sinh viên chưa đăng ký môn trong học kỳ đó.
2. **Duyệt đầu mục đánh giá bằng `CURSOR LOCAL FAST_FORWARD`** Mở một con trỏ duy nhất trên `Includes` nối `LEFT JOIN Quiz` và `LEFT JOIN Assignment` của đúng lớp đã đăng ký (bỏ qua `File_material`), rồi lặp `WHILE @@FETCH_STATUS = 0` để đếm `@Total_Items` và `@Completed_Items`.
   - **Với Quiz (`Item_Type = 'Q'`)** Tính `MAX(Attempt.Score)` trên các lượt `Score IS NOT NULL`; tính hoàn thành khi `MAX(Score) > Quiz.Grade_To_Pass` (so sánh nghiêm ngặt `>`).
   - **Với Assignment (`Item_Type = 'A'`)** Tính hoàn thành khi sinh viên đã có bản ghi trong `Submission` và số lượt đi chấm chéo trong `Peer_review` (`Student_ID_Review = @Student_ID`) đạt `>= Assignment.Number_Of_Review_Require`.
3. **Đóng con trỏ và trả phần trăm** Luôn gọi `CLOSE` và `DEALLOCATE` trước khi tính kết quả. Nếu lớp không có Quiz hay Assignment (`@Total_Items = 0`) thì trả `0.00`, ngược lại trả `CAST(ROUND(100.0 * @Completed_Items / @Total_Items, 2) AS DECIMAL(5, 2))`.

## 2. Kết quả kiểm chứng trên SQL Server 2025

| Mã | Kịch bản kiểm thử | Lời gọi | Kết quả đo được | Trạng thái |
| --- | --- | --- | :---: | :---: |
| `T01` | Hoàn thành toàn phần (`SV1`, `CO2017/252`) | `fn_EvaluateCourseProgress(7, 'CO2017', '252')` | `100.00` (`2/2`) | Đạt |
| `T02` | Đang học đạt 1 nửa (`SV1`, `CO3093/261`) | `fn_EvaluateCourseProgress(7, 'CO3093', '261')` | `50.00` (`1/2`) | Đạt |
| `T03` | Đủ cả Quiz lẫn Assignment (`SV2`, `CO2013/261` lớp `CC06`) | `fn_EvaluateCourseProgress(8, 'CO2013', '261')` | `33.33` (`2/6`) | Đạt |
| `T04` | Cô lập lớp dùng chung đề (`SV7`, `CO2013/261` lớp `CC01`) | `fn_EvaluateCourseProgress(13, 'CO2013', '261')` | `25.00` (`1/4`) | Đạt |
| `T05` | Mốc biên `5.00 = Grade_To_Pass` chưa qua Quiz (`SV1`, `CO2013/261`) | `fn_EvaluateCourseProgress(7, 'CO2013', '261')` | `16.67` (`1/6`) | Đạt |
| `T06` | Nộp bài nhưng thiếu lượt `Peer_review` (`SV3`, `CO2013/261`) | `fn_EvaluateCourseProgress(9, 'CO2013', '261')` | `0.00` (`0/6`) | Đạt |
| `T07` | Lớp chỉ có tài liệu đọc `File_material` (`SV8`, `CH1003/261`) | `fn_EvaluateCourseProgress(14, 'CH1003', '261')` | `0.00` (`0/0`) | Đạt |
| `T08` | Tham số `NULL` | `fn_EvaluateCourseProgress(NULL, 'CO2013', '261')` | `-1.00` | Đạt |
| `T09` | Mã giảng viên không phải sinh viên (`Teacher ID = 1`) | `fn_EvaluateCourseProgress(1, 'CO2013', '261')` | `-1.00` | Đạt |
| `T10` | Sinh viên hoặc môn không tồn tại (`999`, `'XX9999'`) | `fn_EvaluateCourseProgress(999, 'CO2013', '261')` | `-1.00` | Đạt |
| `T11` | Sinh viên chưa đăng ký môn trong học kỳ (`SV8`, `CO2013/261`) | `fn_EvaluateCourseProgress(14, 'CO2013', '261')` | `-1.00` | Đạt |
| `T12` | Gọi đa dòng trong `SELECT` cho toàn bộ 8 SV của `CO2013/261` | `SELECT ..., dbo.fn_EvaluateCourseProgress(...) FROM Enrolls` | Đủ 8 dòng, không đụng tên con trỏ | Đạt |

## 3. Lệnh `SELECT` demo thuyết trình

```sql
USE bk_db_ass2;
GO

SELECT
    e.Student_ID,
    CONCAT_WS(N' ', p.Last_Name, p.Middle_Name, p.First_Name) AS Student_Name,
    e.Number_Order,
    [dbo].[fn_EvaluateCourseProgress](e.Student_ID, e.Course_Code, e.Semester) AS Progress_Pct
FROM [dbo].[Enrolls] AS e
INNER JOIN [dbo].[Person] AS p
    ON p.ID = e.Student_ID
WHERE e.Course_Code = 'CO2013'
    AND e.Semester = '261'
ORDER BY Progress_Pct DESC, e.Student_ID ASC;

SELECT
    [dbo].[fn_EvaluateCourseProgress](7, 'CO2017', '252') AS Full_Complete,
    [dbo].[fn_EvaluateCourseProgress](7, 'CO3093', '261') AS Half_Complete,
    [dbo].[fn_EvaluateCourseProgress](14, 'CH1003', '261') AS No_Assessment_Class,
    [dbo].[fn_EvaluateCourseProgress](14, 'CO2013', '261') AS Unenrolled_Error,
    [dbo].[fn_EvaluateCourseProgress](1, 'CO2013', '261') AS Teacher_ID_Error;
```
