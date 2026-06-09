# Luồng Chạy & Cách Xử Lý — Tool Tổng Hợp Thí Sinh Sát Hạch Lái Xe v3.0

---

## 1. Tổng Quan

Tool nhận 2 đầu vào:

| Đầu vào | Mô tả |
|---|---|
| **Folder ThongKe** | Chứa các file `.xls` kết quả sát hạch, mỗi file là 1 kỳ thi |
| **File/Folder Tong** | 1 file `Tong.xls` đăng ký, hoặc 1 folder chứa nhiều file dạng Tong |

Đầu ra gồm: bảng tổng hợp theo cơ sở đào tạo, tìm kiếm thí sinh, tách file theo trường, xuất Excel.

---

## 2. Luồng Chạy Chính — Tab "Tổng Hợp"

```
[Folder ThongKe] ──┐
                   ├──► BƯỚC 1: Nạp Tong  ──► BƯỚC 2: Nạp ThongKe ──► BƯỚC 3: Dedup
[File/Folder Tong]─┘
                                                                              │
                                                    BƯỚC 4: Ghép trường ◄────┘
                                                              │
                                                    BƯỚC 5: Tính thống kê
                                                              │
                                                    BƯỚC 6: Hiển thị bảng
```

### BƯỚC 1 — Nạp dữ liệu Tong

**Nếu chọn 1 file:** đọc trực tiếp file đó.

**Nếu chọn 1 folder:** quét tất cả file `.xls`/`.xlsx` trong folder → đọc từng file → gộp toàn bộ dòng dữ liệu vào 1 bảng chung (dùng header của file đầu tiên).

Sau khi có bảng gộp, xử lý:

- Phát hiện tự động các cột theo tên header: `Họ và tên`, `Ngày sinh`, `Cơ sở đào tạo`, `Mã kỳ SH`
- Fallback về index mặc định nếu không tìm thấy tên cột
- Với mỗi thí sinh (key = `Họ tên HOA + Ngày sinh`): chỉ giữ lại bản ghi có **Mã kỳ SH lớn nhất** → xác định trường học chính xác nhất
- Tạo `school_map`: `(Họ tên, Ngày sinh) → Tên cơ sở đào tạo`
- Tạo `abbrev_map`: `Tên trường → Tên viết tắt` (xem quy tắc viết tắt ở mục 5)

### BƯỚC 2 — Nạp dữ liệu ThongKe

- Quét folder ThongKe, lấy tất cả file `.xls` (bỏ qua `.xlsx` để tránh đọc file kết quả cũ)
- Đọc từng file, nối vào danh sách `all_records`
- Phát hiện tự động cột: `Mã kỳ SH`, `Họ tên`, `Ngày sinh`, `Hạng GPLX`, `Kết quả sát hạch`

### BƯỚC 3 — Loại Trùng (Dedup)

Với mỗi cặp `(Họ tên HOA, Ngày sinh)`:
- Nếu thí sinh xuất hiện ở nhiều kỳ → **chỉ giữ bản ghi có Mã kỳ SH lớn nhất**
- Kết quả: `deduped` — danh sách thí sinh không trùng, mỗi người 1 bản ghi mới nhất

### BƯỚC 4 — Ghép Trường

Với mỗi bản ghi trong `deduped`:
- Tạo key `(Họ tên HOA, Ngày sinh)`
- Tra cứu trong `school_map` → lấy tên trường
- **Nếu không tìm thấy trong Tong** → bản ghi bị bỏ qua (không đếm vào tổng)
- **Nếu Cơ sở đào tạo trống** → xếp vào nhóm `qh`

### BƯỚC 5 — Tính Thống Kê

Với mỗi bản ghi đã ghép trường, phân loại kết quả thi:

| Điều kiện | Phân loại |
|---|---|
| `Kết quả = "Đạt sát hạch"` | **Đạt** |
| Trong ngoặc `()` có chữ **"Rớt"** | **Trượt** |
| Còn lại (chỉ có "Vắng" trong `()`) | **Vắng** |

Tổng hợp cho từng trường và toàn bộ (`TỔNG`):
- Tổng thí sinh / Tổng đạt / Tổng trượt / Tổng vắng
- Tỷ lệ % = số lượng ÷ tổng thí sinh × 100 (làm tròn 3 chữ số thập phân)
- Tách riêng theo từng **Hạng GPLX** (A1m, B, B.01, C1, v.v.)

### BƯỚC 6 — Hiển Thị & Xuất

- Bảng tổng hợp hiển thị trên giao diện với các cột = tên viết tắt trường + TỔNG
- Nút **Xuất Excel** → ghi file `tong_hop.xlsx` gồm:
  - Sheet `Tổng hợp`: header = tên đầy đủ của trường
  - Sheet `Chú thích`: bảng viết tắt ↔ tên đầy đủ

---

## 3. Luồng Tìm Kiếm — Tab "Tìm Kiếm"

```
[Nhập từ khóa Họ tên] ──► Tìm trong all_records (toàn bộ, CHƯA dedup)
                                      │
                         Hiển thị tất cả lần thi của thí sinh
                         (màu xanh = Đạt, đỏ = Trượt, vàng = Vắng)
```

- Tìm kiếm trên **toàn bộ bản ghi gốc** (không lọc trùng) → thấy được lịch sử thi nhiều kỳ
- So sánh **không phân biệt HOA/thường**
- Cần chạy **Xử Lý & Tổng Hợp** trước thì tab này mới có dữ liệu

---

## 4. Luồng Tách File Tong — Tab "Tách File Tong"

```
[File/Folder Tong] ──► Nạp & gộp dữ liệu ──► Nhóm theo Cơ sở đào tạo
                                                          │
                              Mỗi trường → 1 file .xlsx riêng
                              Tên file = tên viết tắt (vd: ttcktktcnhb.xlsx)
                              Cột Cơ sở trống → qh.xlsx
```

- Độc lập với Tab Tổng Hợp, không cần chạy trước
- Kết quả hiển thị danh sách file đã tạo kèm số bản ghi

---

## 5. Các Quy Tắc Xử Lý Quan Trọng

### Quy tắc viết tắt tên trường

1. Tách tên trường theo khoảng trắng và dấu `-`, `–`
2. Lấy chữ cái đầu của mỗi từ
3. Chuyển sang ASCII (xử lý ký tự đặc biệt tiếng Việt: `đ→d`, `ô→o`, `ư→u`, v.v.)
4. Viết thường toàn bộ
5. Nếu tên trống → `qh`
6. Nếu 2 trường có cùng viết tắt → thêm số đằng sau (vd: `abc`, `abc2`)

**Ví dụ:**
| Tên trường | Viết tắt |
|---|---|
| Trường Trung Cấp Kinh tế - Kỹ thuật Công nghiệp Hòa Bình | `ttcktktcnhb` |
| Trung tâm đào tạo sát hạch lái xe Chi nhánh Hòa Bình | `ttdtshlxcnhb` |
| Trường Cao đẳng nghề Sông Đà | `tcdnsd` |
| *(trống)* | `qh` |

### Quy tắc Dedup

- Key = `Họ tên (viết HOA) + Ngày sinh`
- Khi trùng: giữ bản ghi có **Mã kỳ SH lớn hơn** (so sánh số nguyên, fallback so sánh chuỗi)
- Áp dụng riêng cho ThongKe và riêng cho Tong

### Quy tắc ghép trường

- Thí sinh có trong ThongKe nhưng **không có trong Tong** → **bị loại** khỏi bảng tổng hợp
- Thí sinh đăng ký ở nhiều trường (nhiều kỳ) → lấy trường của **kỳ mới nhất trong Tong**

---

## 6. Cấu Trúc File Dữ Liệu

### File ThongKe (kết quả thi)

| Cột | Nội dung |
|---|---|
| 1 | Mã kỳ SH |
| 2 | Số báo danh |
| 3 | Họ và tên |
| 4 | Số CM/CCCD |
| 5 | Ngày sinh |
| 6 | Giới tính |
| 9 | Hạng GPLX |
| 10 | Nội dung sát hạch |
| 19 | **Kết quả sát hạch** ← dùng để phân loại |

### File Tong (đăng ký)

| Cột | Nội dung |
|---|---|
| 1 | Mã kỳ SH |
| 6 | **Cơ sở đào tạo** ← dùng để ghép trường |
| 9 | Họ và tên |
| 11 | Ngày sinh |

---

## 7. Sơ Đồ Dữ Liệu

```
Tong.xls / Folder Tong
        │
        ▼
   school_map                ThongKe folder
(Họ tên+NS → Trường)              │
        │                         ▼
        │                   all_records (toàn bộ)
        │                         │
        │                    deduped (1 bản/người)
        │                         │
        └──────────── ghép ───────┘
                          │
                    stats per school
                          │
              ┌───────────┼───────────┐
          Bảng UI     Xuất Excel   Tab Tìm kiếm
                                  (dùng all_records)
```
