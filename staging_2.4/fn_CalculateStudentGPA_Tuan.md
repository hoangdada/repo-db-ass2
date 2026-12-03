# Mục 2.4: Hàm tính GPA học kỳ và tích lũy (`fn_CalculateStudentGPA`)

- **Nhánh:** `2.4/student-gpa-tuan`
- **Files bàn giao:** `staging_2.4/fn_CalculateStudentGPA_Tuan.sql`, `staging_2.4/fn_CalculateStudentGPA_Tuan.md`
- **Đối tượng CSDL:** `[dbo].[fn_CalculateStudentGPA](@Student_ID SMALLINT, @Semester VARCHAR(10)) RETURNS DECIMAL(4, 2)`

---

## 1. Thiết kế & Logic xử lý

1. **Kiểm tra đầu vào (`IF` / `EXISTS` trước khi mở Cursor):**
   - Kiểm tra `@Student_ID IS NULL` hoặc không tồn tại trong `dbo.Student` (tự động loại bỏ ID không hợp lệ và ID của `Teacher`) $\rightarrow$ trả về `-1.00`.
   - Khi `@Semester IS NOT NULL`, kiểm tra `DATALENGTH(@Semester) <> 3 OR @Semester NOT LIKE '[0-9][0-9][1-3]'` để chặn chuỗi rỗng, khoảng trắng đầu/cuối (như `'241 '`) hoặc sai quy ước học kỳ $\rightarrow$ trả về `-1.00`.
2. **Truy vấn & duyệt điểm (`CURSOR LOCAL FAST_FORWARD`):**
   - Truy vấn kết hợp `Enrolls` và `Course`, lọc `Final_Score IS NOT NULL` và điều kiện `(@Semester IS NULL OR e.Semester = @Semester)`.
   - Gom nhóm theo `Course_Code, Number_Of_Credits` và lấy `MAX(e.Final_Score)` để chỉ tính một lần theo điểm cao nhất khi sinh viên học lại ở nhiều học kỳ (`@Semester IS NULL`).
   - Sử dụng `CURSOR LOCAL FAST_FORWARD` cùng vòng lặp `WHILE @@FETCH_STATUS = 0` và `IF` để cộng dồn tử số (`Final_Score * Number_Of_Credits`) và mẫu số (`Number_Of_Credits`), sau đó `CLOSE` và `DEALLOCATE` trước mọi nhánh `RETURN`.
3. **Điểm biên đã xử lý:**
   - **Học lại cải thiện điểm (SV5 - `CO1005`):** Lấy `7.50` thay vì `3.50` khi tính GPA tích lũy (`6.41`), nhưng vẫn tính đúng điểm riêng từng kỳ (`3.79` ở kỳ `241`, `7.50` ở kỳ `242`).
   - **Chưa có điểm / Tránh chia cho 0:** Môn đang học (`Final_Score IS NULL`) được bỏ qua; sinh viên chưa có môn nào có điểm (SV10 hoặc kỳ `261`) trả về `0.00`. Điểm `0.00` thực tế vẫn được cộng tín chỉ vào mẫu số.
   - **An toàn truy vấn tập hợp & Domino 2.2:** Từ khóa `LOCAL` cho phép gọi hàm đồng thời cho cả 10 sinh viên trong một câu `SELECT` mà không xung đột tên cursor, đồng thời phản ánh ngay điểm mới từ trigger Domino 2.2.

---

## 2. Nhật ký kiểm thử (Test Results Log)

| Nhóm kiểm thử | Ca kiểm thử (Test Case) | Kết quả thực tế | Kỳ vọng | Trạng thái |
| :--- | :--- | :---: | :---: | :---: |
| **1. Đầu vào không hợp lệ** | `@Student_ID = NULL` | `-1.00` | `-1.00` | PASS |
| | `@Student_ID = 999` (không tồn tại) | `-1.00` | `-1.00` | PASS |
| | `@Student_ID = 1` (ID giảng viên) | `-1.00` | `-1.00` | PASS |
| | `@Semester = ''` / `'   '` | `-1.00` | `-1.00` | PASS |
| | `@Semester = '241 '` (dư khoảng trắng, fix `DATALENGTH`) | `-1.00` | `-1.00` | PASS |
| | `@Semester = '244'` / `'20241'` / `'abc'` | `-1.00` | `-1.00` | PASS |
| **2. Multi-row `SELECT`** | SV1 (`ID=7`) – Tích lũy / Kỳ `261` | `8.50` / `0.00` | `8.50` / `0.00` | PASS |
| | SV2 (`ID=8`) – Tích lũy / Kỳ `261` | `8.06` / `0.00` | `8.06` / `0.00` | PASS |
| | SV3 (`ID=9`) – Tích lũy / Kỳ `261` | `7.36` / `0.00` | `7.36` / `0.00` | PASS |
| | SV4 (`ID=10`) – Tích lũy / Kỳ `261` | `8.55` / `0.00` | `8.55` / `0.00` | PASS |
| | SV5 (`ID=11`) – Tích lũy / Kỳ `261` | `6.41` / `0.00` | `6.41` / `0.00` | PASS |
| | SV6 (`ID=12`) – Tích lũy / Kỳ `261` | `5.74` / `0.00` | `5.74` / `0.00` | PASS |
| | SV7 (`ID=13`) – Tích lũy / Kỳ `261` | `8.24` / `0.00` | `8.24` / `0.00` | PASS |
| | SV8 (`ID=14`) – Tích lũy / Kỳ `261` | `7.50` / `0.00` | `7.50` / `0.00` | PASS |
| | SV9 (`ID=15`) – Tích lũy / Kỳ `261` | `7.76` / `0.00` | `7.76` / `0.00` | PASS |
| | SV10 (`ID=16`) – Tích lũy / Kỳ `261` | `0.00` / `0.00` | `0.00` / `0.00` | PASS |
| **3. Học lại (SV5)** | Kỳ `241` (`CO1005=3.50`, `MT1003=4.00`) | `3.79` | `3.79` | PASS |
| | Kỳ `242` (`CO1005` học lại `=7.50`) | `7.50` | `7.50` | PASS |
| | Kỳ `251` (`CO1027=7.20`, `CO1007=6.80`) | `6.97` | `6.97` | PASS |
| | Tích lũy (`MAX(CO1005)=7.50`, 18 tín chỉ) | `6.41` | `6.41` | PASS |
| **4. Không chia cho 0** | SV10 (`ID=16`) chưa đăng ký môn nào | `0.00` | `0.00` | PASS |
| | SV3 (`ID=9`) kỳ `252` toàn `NULL` / SV1 kỳ `243` trống | `0.00` | `0.00` | PASS |
| **5. Điểm `0.00` vs `NULL`** | SV8 (`ID=14`) cập nhật `CH1003 = 0.00` (từ `7.50`) | `4.29` (kỳ `261`: `0.00`) | `4.29` (`0.00`) | PASS |
| **6. Chuỗi Domino 2.2** | SV7 (`ID=13`) chấm `Submission 6 = 9.50` $\rightarrow$ `CO2013 = 9.00` | Tích lũy `8.41` / Kỳ `261`: `9.00` | `8.41` / `9.00` | PASS |