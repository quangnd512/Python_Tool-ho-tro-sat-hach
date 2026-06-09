# Tool Tổng Hợp Thí Sinh Sát Hạch Lái Xe — v3.0

**Tác giả:** QuangND (quangnd512@gmail.com)  
**Copyright:** © 2024–2026 QuangND. Mọi quyền bảo lưu.

---

## Mô tả dự án

Công cụ desktop Python (tkinter) chạy trên macOS và Windows. Đọc file kết quả thi sát hạch lái xe (.xls/.xlsx), phân loại thí sinh, thống kê theo cơ sở đào tạo và hạng GPLX, xuất báo cáo Excel.

---

## Cấu trúc file

```
ThongKe/
├── tool_sat_hach.py          # Source code chính (~990 dòng)
├── Chay_Tool_Mac.command     # Launcher macOS — nhúng toàn bộ Python bằng heredoc
├── generate_activation.py    # Tạo mã kích hoạt — CHỈ DÀNH CHO NHÀ PHÁT TRIỂN
├── build_mac.sh              # PyInstaller → .app (macOS)
├── build_windows.bat         # PyInstaller → .exe (Windows)
├── huongdan_sudung.docx      # Hướng dẫn sử dụng (admin + user)
├── ke_hoach_phat_trien.docx  # Roadmap phát triển 2026–2028
└── CLAUDE.md                 # File này
```

---

## Giao diện — 2 Tab chính

### Tab 1: Tổng Hợp Kết Quả
- Chọn folder chứa nhiều file Tong hoặc chọn file đơn lẻ (.xls/.xlsx)
- Đọc dữ liệu, phân loại từng thí sinh, xuất báo cáo .xlsx

### Tab 2: Lọc Tong.xls
- Lọc danh sách thí sinh theo kết quả, hạng GPLX, cơ sở đào tạo

> **Lưu ý:** Tab "Tách File Tong" đã bị xoá ở v3.0. Không có tab này nữa.

---

## Logic phân loại kết quả (`classify()`)

```python
def classify(kq):
    kq = str(kq).strip()
    if kq == "Đạt sát hạch":
        return "Đạt"
    m = re.search(r'\((.+?)\)', kq)
    if not m:
        return "Trượt"   # "Rớt sát hạch" không có ngoặc → Trượt
    parts = [p.strip() for p in m.group(1).split(',') if p.strip()]
    if parts and all(p.startswith("Vắng") for p in parts):
        return "Vắng"
    return "Trượt"

def is_pending(kq):
    return str(kq).strip().lower().startswith("đang cập nhật")
```

### Các case đã xác nhận:
| Giá trị trong file | Kết quả |
|---|---|
| `Đạt sát hạch` | Đạt |
| `Rớt sát hạch (Vắng LT)` | Vắng |
| `Rớt sát hạch (Vắng LT, Vắng H)` | Vắng |
| `Rớt sát hạch (Vắng MP)` | Vắng |
| `Rớt sát hạch (Vắng MP, Vắng H)` | Vắng |
| `Rớt sát hạch (Rớt LT)` | Trượt |
| `Rớt sát hạch (Vắng LT, Đạt H)` | Trượt — vì không phải TẤT CẢ là Vắng |
| `Rớt sát hạch` (không có ngoặc) | Trượt |
| `Đang cập nhật (...)` | pending — thống kê riêng, hiển thị cảnh báo |

> Không có case `Vắng sát hạch` trong dữ liệu thực tế.

---

## Hệ thống License

```python
_LIC_SECRET = "TSH_2024_f3a7b9c2d1e5_QuangND"
_LIC_MAX    = 3000
_LIC_FILE   = ~/.tsh_lic  # Mac/Linux
              %APPDATA%\.tsh_lic  # Windows
```

### Cơ chế:
- **Machine ID:** SHA256(MAC + hostname + machine + Hardware UUID)[:16].upper()
- **Activation code:** HMAC-SHA256(secret, machine_id)[:12].upper()
- **License file:** JSON `{"mid": ..., "runs": ..., "chk": ...}` với checksum tamper-detection
- Kích hoạt lần đầu **không** tính vào 3000 lượt
- 1 lần mở phần mềm = 1 lượt

### Luồng kích hoạt:
1. Người dùng mở → thấy dialog → copy Machine ID → gửi cho QuangND
2. QuangND chạy `generate_activation.py` → nhận mã 12 ký tự → gửi lại
3. Người dùng nhập mã → kích hoạt thành công → 3000 lượt bắt đầu từ lần mở kế tiếp

### Lỗi license:
- `not_activated` → hiện dialog kích hoạt
- `wrong_machine` → báo lỗi, thoát (phần mềm đã kích hoạt máy khác)
- `expired` → báo hết lượt, thoát

---

## Thư viện phụ thuộc

- `xlrd` — đọc file .xls (Excel 97-2003)
- `openpyxl` — xuất file .xlsx
- `tkinter` — GUI (built-in Python)
- `pyodbc` — **chưa dùng, dự kiến GĐ1 để kết nối SQL Server**

Tự động cài khi khởi động nếu thiếu (có hỏi người dùng).

---

## Roadmap phát triển (tóm tắt)

| Giai đoạn | Thời gian | Nội dung |
|---|---|---|
| GĐ1 | Q3–Q4 2026 | Kết nối SQL Server — lấy dữ liệu tự động thay vì nhập file thủ công |
| GĐ2 | Q1 2027 | Tích hợp số GPLX khi thí sinh thi đạt, đối chiếu cấp phép |
| GĐ3 | Q2–Q3 2027 | Báo cáo nâng cao, biểu đồ, xuất PDF |
| GĐ4 | 2028+ | Nền tảng web đa người dùng, dashboard realtime |

Chi tiết xem `ke_hoach_phat_trien.docx`.

---

## Lịch sử phát triển (các mốc chính)

- **v1.0** — Gộp 41 file .xls, loại trùng lặp, tách file theo hạng GPLX
- **v2.0** — GUI tkinter, Tab Tổng Hợp + Tab Lọc Tong.xls
- **v2.5** — Hỗ trợ nhập folder nhiều file Tong, tách Tong.xls
- **v3.0** — Sửa logic classify(), thêm thống kê "Đang cập nhật", thêm hệ thống license 3000 lượt, tạo build scripts Mac/Windows, thêm copyright

---

## Ghi chú kỹ thuật quan trọng

- `Chay_Tool_Mac.command` chứa **toàn bộ Python nhúng** bằng bash heredoc `<<'PYEOF'` — code phải được giữ đồng bộ với `tool_sat_hach.py`
- Khi sửa logic trong `tool_sat_hach.py`, **phải sửa cùng chỗ** trong `Chay_Tool_Mac.command`
- Không dùng `\n` trong docx-js — dùng Paragraph riêng
- `hmac.new(...)` là cú pháp đúng trong Python (không phải `hmac.HMAC(...)`)
