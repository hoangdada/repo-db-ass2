# Phân tích Trigger `trg_IsPrerequisiteTo_NoCycle`

## 1. Phạm vi & Quy tắc nghiệp vụ (Scope & Business Rules)

Để kế hoạch học tập hợp lệ và sinh viên có thể hoàn thành chương trình đào tạo, đồ thị tiên quyết bắt buộc phải là một **Đồ thị có hướng không chu trình (DAG - Directed Acyclic Graph)**. Cụ thể, hệ thống phải ngăn chặn tuyệt đối:

1. **Tự tiên quyết (Self-loop):** Một môn học không thể là môn tiên quyết của chính nó ($A \to A$).
2. **Vòng lặp trực tiếp (Direct cycle):** Hai môn học làm tiên quyết chéo lẫn nhau ($A \to B \to A$).
3. **Vòng lặp gián tiếp (Indirect cycle):** Chuỗi tiên quyết khép kín qua nhiều môn học trung gian ($A \to B \to \dots \to C \to A$).

Ngược lại, hệ thống **phải cho phép** các cấu trúc phân nhánh và hội tụ hợp lệ như **đồ thị hình thoi (Diamond Graph)** (ví dụ: $A \to B \to D$ và $A \to C \to D$), vì đây không phải là chu trình.

---

## 2. Phân tích các thao tác DML (DML Operations Analysis)

| Thao tác DML | Có thể tạo chu trình? | Trigger xử lý? | Giải thích chi tiết |
| :--- | :---: | :---: | :--- |
| **`INSERT`** | **Có** | **Có** | Thêm một hoặc nhiều cạnh mới có thể nối hai đỉnh đã có đường đi ngược lại, tạo vòng lặp trực tiếp, gián tiếp, hoặc tạo chu trình khép kín. |
| **`UPDATE`** | **Có** | **Có** | Cập nhật `Pre_Course_Code` hoặc `Post_Course_Code` tương đương với việc xóa cạnh cũ và thêm cạnh mới, cạnh mới này có thể làm khép kín một chu trình. |
| **`DELETE`** | **Không** | **Không** | Xóa cạnh ra khỏi một đồ thị không chu trình (DAG) luôn cho ra một đồ thị con cũng không có chu trình. |

## 3. Cơ chế hoạt động của Recursive CTE & Mã nguồn

### Cơ chế duyệt đồ thị bằng chuỗi `Path`
* **Nhánh neo (Anchor Member):** Bắt đầu từ các cạnh vừa được thêm/sửa trong bảng ảo `INSERTED`. Khởi tạo chuỗi đường đi `Path` dưới dạng `,Pre_Course_Code,Post_Course_Code,` và cờ `Is_Cycle`.
* **Nhánh đệ quy (Recursive Member):** Từ `Current_Course` của đợt duyệt trước, nối tiếp với `Is_Prerequisite_To.Pre_Course_Code` để đi sang `Post_Course_Code` tiếp theo.
* **Phát hiện chu trình & Chặn đệ quy vô hạn:** Sử dụng `CHARINDEX(',' + t.Post_Course_Code + ',', p.Path) > 0` để kiểm tra xem môn học kế tiếp đã xuất hiện trên **chính nhánh đường đi hiện tại** hay chưa.
  * Nếu có, gán `Is_Cycle = 1`. Điều kiện `WHERE p.Is_Cycle = 0` ở nhánh đệ quy đảm bảo nhánh đó dừng ngay ở đợt kế tiếp, tránh lỗi vượt giới hạn `MAXRECURSION`.
  * Vì mỗi nhánh duy trì một chuỗi `Path` độc lập, đồ thị hình thoi (Diamond Graph) đi qua cùng một đỉnh đích trên hai nhánh khác nhau sẽ không bị báo lỗi giả.

## 4. Kiểm thử minh họa (Illustrative Test Cases)

### Dữ liệu nền từ `02_seed_data_1.2.sql`
Trước khi chạy kiểm thử, bảng `Is_Prerequisite_To` có sẵn 7 cạnh hợp lệ:
* **Chuỗi KHMT:** $\text{CO1005} \to \text{CO1027} \to \text{CO2003} \to \text{CO2013} \to \text{CO3001}$
* **Nhánh phụ KHMT:** $\text{CO1007} \to \text{CO2003}$ và $\text{CO2003} \to \text{CO3061}$
* **Chuỗi Toán:** $\text{MT1003} \to \text{MT1005}$
* **Các môn chưa có cạnh tiên quyết:** `CO2017`, `CO3093`, `CH1003`

### Bảng tổng hợp kết quả kiểm thử
| Mã Test | Kịch bản kiểm thử | Thao tác DML & Dữ liệu | Kết quả kỳ vọng | Kết quả thực tế | Trạng thái |
| :---: | :--- | :--- | :--- | :--- | :---: |
| **TEST 1** | Vòng lặp trực tiếp 2 đỉnh | `INSERT ('MT1005', 'MT1003')` | Bị chặn bởi Trigger | `Error: Circular prerequisite dependency detected.` | **PASS** |
| **TEST 2** | Vòng lặp gián tiếp 5 đỉnh | `INSERT ('CO3001', 'CO1005')` | Bị chặn bởi Trigger | `Error: Circular prerequisite dependency detected.` | **PASS** |
| **TEST 3** | Môn tự tiên quyết (Self-loop) | `INSERT ('CH1003', 'CH1003')` | Bị chặn bởi `CHECK` constraint | Xung đột `CK_IsPrerequisiteTo_NoSelfLoop` | **PASS** |
| **TEST 4** | Vòng lặp trong batch nhiều dòng | `INSERT ('CO2017', 'CO3093'), ('CO3093', 'CO2017')` | Bị chặn bởi Trigger (rollback toàn bộ batch) | `Error: Circular prerequisite dependency detected.` | **PASS** |
| **TEST 5** | Đồ thị hình thoi hợp lệ (Diamond) | `INSERT ('CO3061', 'CO3001')` (tạo 2 nhánh từ `CO2003` hội tụ tại `CO3001`) | Cho phép chèn thành công | Chèn thành công (sau đó dọn dẹp dữ liệu test) | **PASS** |
| **TEST 6** | `UPDATE` tạo vòng lặp gián tiếp | Thêm `('CO3001', 'CO3093')`, sau đó `UPDATE` đích thành `'CO2003'` | Bị chặn bởi Trigger (rollback lệnh `UPDATE`) | `Error: Circular prerequisite dependency detected.` | **PASS** |