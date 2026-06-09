#!/bin/bash
cd "$(dirname "$0")"
echo "============================================"
echo "  Tool Tổng Hợp Thí Sinh Sát Hạch  v3.0"
echo "============================================"
PYTHON=""
for cmd in python3 python3.12 python3.11 python3.10 python3.9 python; do
    if command -v "$cmd" &>/dev/null; then
        VER=$("$cmd" -c "import sys; print(sys.version_info.major)" 2>/dev/null)
        if [ "$VER" = "3" ]; then PYTHON="$cmd"; break; fi
    fi
done
if [ -z "$PYTHON" ]; then
    echo "❌ Không tìm thấy Python 3! Tải tại: https://www.python.org/downloads/"
    read -p "Nhấn Enter để đóng..."; exit 1
fi
echo "✔ $($PYTHON --version)"
for lib in xlrd openpyxl; do
    if ! "$PYTHON" -c "import $lib" &>/dev/null; then
        echo "⬇ Cài $lib..."; "$PYTHON" -m pip install $lib --quiet
    else echo "✔ $lib ok"; fi
done
echo ""; echo "🚀 Khởi động..."
"$PYTHON" - <<'PYEOF'
#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Tool Tổng Hợp Thí Sinh Sát Hạch Lái Xe  v3.0
Mac & Windows  |  pip install xlrd openpyxl

Copyright (c) 2024-2026 QuangND (quangnd512@gmail.com)
Mọi quyền được bảo lưu. Phần mềm này thuộc quyền sở hữu của tác giả.
Nghiêm cấm sao chép, phân phối hoặc sử dụng thương mại khi chưa được phép.
"""

import os, re, sys, threading, subprocess, unicodedata
import json, hashlib, hmac, platform
import tkinter as tk
from tkinter import ttk, filedialog, messagebox

# ── Bảo mật / License ────────────────────────────────────────────────────────
_LIC_SECRET = "TSH_2024_f3a7b9c2d1e5_QuangND"
_LIC_MAX    = 3000
_LIC_FILE   = os.path.join(
    os.environ.get("APPDATA", os.path.expanduser("~"))
    if platform.system() == "Windows" else os.path.expanduser("~"),
    ".tsh_lic"
)

def _machine_id():
    """ID phần cứng duy nhất của máy (16 ký tự HEX)."""
    parts = [str(__import__("uuid").getnode()), platform.node(), platform.machine()]
    try:
        if platform.system() == "Darwin":
            r = subprocess.run(["system_profiler", "SPHardwareDataType"],
                               capture_output=True, text=True, timeout=5)
            for line in r.stdout.splitlines():
                if "Hardware UUID" in line:
                    parts.append(line.split(":", 1)[1].strip()); break
        elif platform.system() == "Windows":
            r = subprocess.run(["wmic", "csproduct", "get", "UUID"],
                               capture_output=True, text=True, timeout=5)
            rows = [x.strip() for x in r.stdout.splitlines() if x.strip()]
            if len(rows) > 1: parts.append(rows[1])
    except Exception:
        pass
    return hashlib.sha256("|".join(parts).encode()).hexdigest()[:16].upper()

def _lic_checksum(mid, runs):
    return hashlib.sha256(f"{mid}|{runs}|{_LIC_SECRET}".encode()).hexdigest()[:16]

def _gen_activation_code(mid):
    return hmac.new(_LIC_SECRET.encode(), mid.encode(), hashlib.sha256).hexdigest()[:12].upper()

class LicenseError(Exception):
    def __init__(self, reason, mid):
        self.reason = reason; self.mid = mid

def _read_lic():
    try:
        with open(_LIC_FILE) as f: d = json.load(f)
        if _lic_checksum(d["mid"], d["runs"]) != d["chk"]: return None
        return d
    except Exception: return None

def _write_lic(mid, runs):
    with open(_LIC_FILE, "w") as f:
        json.dump({"mid": mid, "runs": runs, "chk": _lic_checksum(mid, runs)}, f)

def _check_and_tick():
    """Kiểm tra license và trừ 1 lượt. Raises LicenseError nếu không hợp lệ."""
    mid = _machine_id()
    d   = _read_lic()
    if d is None:        raise LicenseError("not_activated", mid)
    if d["mid"] != mid:  raise LicenseError("wrong_machine",  mid)
    if d["runs"] <= 0:   raise LicenseError("expired",        mid)
    _write_lic(mid, d["runs"] - 1)
    return d["runs"] - 1

def _activate(mid, code):
    if code.strip().upper() != _gen_activation_code(mid): return False
    _write_lic(mid, _LIC_MAX)
    return True

def _show_activation_dialog(root):
    mid = _machine_id()
    dlg = tk.Toplevel(root)
    dlg.title("Kích hoạt phần mềm")
    dlg.geometry("480x330")
    dlg.resizable(False, False)
    dlg.grab_set(); dlg.focus_set()

    tk.Label(dlg, text="KÍCH HOẠT PHẦN MỀM",
             font=("Helvetica", 13, "bold"), fg="#1E3A5F").pack(pady=(22, 6))
    tk.Label(dlg, text="Mã máy tính của bạn:",
             font=("Helvetica", 10)).pack()

    frm = tk.Frame(dlg); frm.pack(pady=5)
    mid_var = tk.StringVar(value=mid)
    tk.Entry(frm, textvariable=mid_var, state="readonly", width=19,
             font=("Courier", 14, "bold"), justify="center",
             readonlybackground="#E8F0FE").pack(side=tk.LEFT, padx=4)
    def _copy():
        dlg.clipboard_clear(); dlg.clipboard_append(mid)
        messagebox.showinfo("Đã copy", "Đã copy mã máy!", parent=dlg)
    tk.Button(frm, text="📋 Copy", command=_copy, font=("Helvetica", 9)).pack(side=tk.LEFT)

    tk.Label(dlg, text="Gửi mã trên cho nhà phát triển để nhận mã kích hoạt.",
             font=("Helvetica", 9), fg="#555").pack(pady=(4, 14))

    tk.Label(dlg, text="Nhập mã kích hoạt (12 ký tự):",
             font=("Helvetica", 10)).pack()
    code_var = tk.StringVar()
    tk.Entry(dlg, textvariable=code_var, width=16,
             font=("Courier", 14, "bold"), justify="center").pack(pady=5)

    result = [False]
    def _do():
        if _activate(mid, code_var.get()):
            result[0] = True
            messagebox.showinfo("Thành công",
                f"✅ Kích hoạt thành công!\n\nCòn {_LIC_MAX:,} lượt sử dụng.", parent=dlg)
            dlg.destroy()
        else:
            messagebox.showerror("Sai mã", "Mã kích hoạt không đúng. Kiểm tra lại!", parent=dlg)

    tk.Button(dlg, text="  Kích hoạt  ", command=_do,
              font=("Helvetica", 11, "bold"), bg="#1A56DB", fg="white",
              relief="flat", padx=10, pady=6).pack(pady=12)

    root.wait_window(dlg)
    return result[0]

# ── Kiểm tra / cài thư viện ─────────────────────────────────────────────────
def ensure_libs():
    import importlib.util
    missing = [lib for lib in ("xlrd", "openpyxl")
               if importlib.util.find_spec(lib) is None]
    if not missing:
        return
    if messagebox.askyesno("Thiếu thư viện",
                           f"Cần cài: {', '.join(missing)}\nTự động cài?"):
        subprocess.check_call([sys.executable, "-m", "pip", "install"] + missing)
        messagebox.showinfo("Xong", "Đã cài. Vui lòng khởi động lại.")
    sys.exit(0)

# ── Tiện ích ─────────────────────────────────────────────────────────────────
def read_xls(path):
    import xlrd
    wb = xlrd.open_workbook(path)
    ws = wb.sheet_by_index(0)
    out = []
    for r in range(ws.nrows):
        row = []
        for c in range(ws.ncols):
            cell = ws.cell(r, c)
            if cell.ctype == xlrd.XL_CELL_DATE:
                import datetime
                row.append(xlrd.xldate_as_datetime(cell.value, wb.datemode).strftime("%d/%m/%Y"))
            elif cell.ctype == xlrd.XL_CELL_NUMBER:
                v = cell.value
                row.append(str(int(v)) if v == int(v) else str(v))
            else:
                row.append(str(cell.value).strip())
        out.append(row)
    return (out[0], out[1:]) if out else ([], [])

def read_xlsx(path):
    import openpyxl
    wb = openpyxl.load_workbook(path, read_only=True, data_only=True)
    ws = wb.active
    rows = [[str(v).strip() if v is not None else "" for v in row]
            for row in ws.iter_rows(values_only=True)]
    wb.close()
    return (rows[0], rows[1:]) if rows else ([], [])

def read_file(path):
    return read_xlsx(path) if path.lower().endswith(".xlsx") else read_xls(path)

def classify(kq):
    """
    Đạt  : kq == "Đạt sát hạch"
    Vắng : (a) có () và TẤT CẢ phần trong () bắt đầu bằng "Vắng"
           (b) không có () và chuỗi bắt đầu bằng "Vắng"
    Trượt: còn lại (kể cả "Rớt sát hạch" không có ngoặc)
    """
    kq = str(kq).strip()
    if kq == "Đạt sát hạch":
        return "Đạt"
    m = re.search(r'\((.+?)\)', kq)
    if not m:
        return "Trượt"   # không có ngoặc → Trượt (vd: "Rớt sát hạch")
    parts = [p.strip() for p in m.group(1).split(',') if p.strip()]
    if parts and all(p.startswith("Vắng") for p in parts):
        return "Vắng"
    return "Trượt"

def is_pending(kq):
    """Trả về True nếu kết quả chưa cập nhật (bắt đầu bằng 'Đang cập nhật')."""
    return str(kq).strip().lower().startswith("đang cập nhật")

def make_abbrev(name):
    """Viết tắt chữ cái đầu mỗi từ (ASCII safe); trống → 'qh'"""
    if not name or not name.strip():
        return "qh"
    _special = {'đ':'d','Đ':'d','ơ':'o','Ơ':'o','ư':'u','Ư':'u',
                'ă':'a','Ă':'a','â':'a','Â':'a','ê':'e','Ê':'e',
                'ô':'o','Ô':'o','ơ':'o','ư':'u'}
    words = re.split(r'[\s\-–]+', name.strip())
    letters = []
    for w in words:
        if w:
            c = w[0]
            nfkd = unicodedata.normalize("NFKD", c)
            ascii_c = "".join(ch for ch in nfkd if not unicodedata.combining(ch))
            if not ascii_c or not ascii_c.isascii():
                ascii_c = _special.get(c, "x")
            letters.append(ascii_c.lower())
    return "".join(letters) or "qh"

def col_idx(header, *names):
    for name in names:
        for i, h in enumerate(header):
            if name.lower() in h.lower():
                return i
    return None

def pct(x, total, dec=3):
    return round(x / total * 100, dec) if total else 0.0

# ── Hang priority ─────────────────────────────────────────────────────────────
HANG_ORDER = ["A1m", "A1", "A2", "B", "B.01", "B1", "B2",
              "C", "C1", "Cm", "D", "D2", "Dm", "E", "F"]

def sort_hangs(hangs):
    def key(h):
        try: return HANG_ORDER.index(h)
        except ValueError: return len(HANG_ORDER)
    return sorted(hangs, key=key)

# ── Lớp dữ liệu Tong.xls ─────────────────────────────────────────────────────
class TongData:
    """Quản lý file Tong.xls (hoặc folder nhiều file Tong): tách file theo trường, tạo school_map"""
    TC = {"ho_ten": 9, "ngay_sinh": 11, "co_so": 6, "ma_ky": 1}

    def __init__(self):
        self.header = []
        self.rows   = []
        self.school_map: dict = {}   # (ho_ten, ngay_sinh) → school_name
        self.schools: list   = []    # sorted unique schools
        self.abbrev_map: dict = {}   # school_name → abbreviation
        self.school_rows: dict = {}  # school_name → [rows]

    # ── Điểm vào chính: tự nhận file hoặc folder ─────────────────────────────
    def load_path(self, path, on_progress=None):
        """Nhận đường dẫn đến 1 file HOẶC 1 folder chứa nhiều file Tong."""
        if os.path.isfile(path):
            return self.load(path, on_progress)
        elif os.path.isdir(path):
            return self.load_folder(path, on_progress)
        else:
            raise ValueError(f"Đường dẫn không hợp lệ: {path}")

    def load_folder(self, folder, on_progress=None):
        """Gộp tất cả file .xls/.xlsx trong folder rồi xử lý như 1 file Tong."""
        exts = (".xls", ".xlsx")
        files = sorted(f for f in os.listdir(folder)
                       if f.lower().endswith(exts)
                       and not f.lower().startswith("~"))  # bỏ file tạm Office
        if not files:
            raise ValueError("Không tìm thấy file .xls/.xlsx nào trong folder!")

        merged_rows = []
        shared_header = None
        for i, fname in enumerate(files):
            if on_progress:
                on_progress(f"Đọc {fname} ({i+1}/{len(files)})...")
            try:
                h, rows = read_file(os.path.join(folder, fname))
                if shared_header is None:
                    shared_header = h
                merged_rows.extend(rows)
            except Exception as e:
                if on_progress:
                    on_progress(f"⚠ Bỏ qua {fname}: {e}")

        if on_progress:
            on_progress(f"Gộp {len(files)} file → {len(merged_rows):,} bản ghi. Đang xử lý...")
        return self._process(shared_header or [], merged_rows, on_progress)

    def load(self, path, on_progress=None):
        """Load 1 file Tong.xls / Tong.xlsx."""
        label = os.path.basename(path)
        if on_progress: on_progress(f"Đọc {label}...")
        h, rows = read_file(path)
        return self._process(h, rows, on_progress)

    # ── Xử lý chung sau khi có header + rows ─────────────────────────────────
    def _process(self, h, rows, on_progress=None):
        self.header = h

        # Tự phát hiện cột
        c_ht  = col_idx(h, "Họ và tên", "Ho va ten") or self.TC["ho_ten"]
        c_ns  = col_idx(h, "Ngày sinh", "Ngay sinh") or self.TC["ngay_sinh"]
        c_cs  = col_idx(h, "Cơ sở đào tạo", "co so dao tao") or self.TC["co_so"]
        c_mky = col_idx(h, "Mã kỳ", "Ma ky") or self.TC["ma_ky"]

        # Build school_map: giữ school từ kỳ mới nhất
        best_ky: dict = {}   # (ht, ns) → (ma_ky, school)
        school_set = set()
        grouped: dict = {}   # school → [row]

        for row in rows:
            if len(row) <= max(c_ht, c_ns, c_cs):
                continue
            ht     = row[c_ht].strip().upper()
            ns     = row[c_ns].strip()
            cs     = row[c_cs].strip()
            ma_ky  = row[c_mky].strip() if len(row) > c_mky else ""
            key    = (ht, ns)

            school_set.add(cs)
            grouped.setdefault(cs, []).append(row)

            if key not in best_ky:
                best_ky[key] = (ma_ky, cs)
            else:
                prev_ky = best_ky[key][0]
                try:
                    if int(ma_ky) > int(prev_ky):
                        best_ky[key] = (ma_ky, cs)
                except ValueError:
                    if ma_ky > prev_ky:
                        best_ky[key] = (ma_ky, cs)

        self.rows        = rows
        self.school_map  = {k: v[1] for k, v in best_ky.items()}
        self.schools     = sorted(school_set)
        self.school_rows = grouped

        # Build abbreviation map (đảm bảo unique)
        seen_abbrevs: dict = {}
        self.abbrev_map = {}
        for school in self.schools:
            ab = make_abbrev(school)
            if ab in seen_abbrevs:
                seen_abbrevs[ab] += 1
                ab = f"{ab}{seen_abbrevs[ab]}"
            else:
                seen_abbrevs[ab] = 0
            self.abbrev_map[school] = ab

        if on_progress:
            on_progress(f"Đã nạp: {len(rows):,} bản ghi, {len(self.schools)} cơ sở đào tạo")
        return len(rows)

    def split_to_files(self, out_dir, on_progress=None):
        from openpyxl import Workbook
        created = []
        for school, rows in self.school_rows.items():
            ab   = self.abbrev_map.get(school, make_abbrev(school))
            path = os.path.join(out_dir, f"{ab}.xlsx")
            wb = Workbook(); ws = wb.active
            ws.title = ab[:31]
            ws.append(self.header)
            for row in rows:
                ws.append(row)
            wb.save(path)
            created.append((school, ab, len(rows), path))
            if on_progress:
                on_progress(f"Tách: {ab}.xlsx ({len(rows):,} bản ghi)")
        return created

# ── Lớp dữ liệu ThongKe ──────────────────────────────────────────────────────
class ExamData:
    C = {"ma_ky": 1, "ho_ten": 3, "ngay_sinh": 5, "hang": 9, "ket_qua": 19}

    def __init__(self):
        self.header      = []
        self.all_records = []
        self.deduped     = []

    def load_path(self, path, on_progress=None):
        """Nhận đường dẫn đến 1 file .xls HOẶC 1 folder chứa nhiều file ThongKe."""
        if os.path.isfile(path):
            return self.load_folder(os.path.dirname(path), on_progress,
                                    single_file=os.path.basename(path))
        elif os.path.isdir(path):
            return self.load_folder(path, on_progress)
        else:
            raise ValueError(f"Đường dẫn không hợp lệ: {path}")

    def load_folder(self, folder, on_progress=None, single_file=None):
        if single_file:
            # Chỉ đọc 1 file được chỉ định
            files = [single_file] if single_file.lower().endswith(".xls") and \
                    not single_file.lower().endswith(".xlsx") else []
            if not files:
                raise ValueError(f"File '{single_file}' không phải định dạng .xls!")
        else:
            files = sorted(f for f in os.listdir(folder)
                           if f.lower().endswith(".xls") and not f.lower().endswith(".xlsx"))

        self.all_records = []
        self.header      = []
        for i, fname in enumerate(files):
            if on_progress: on_progress(f"Đọc {fname} ({i+1}/{len(files)})")
            try:
                h, rows = read_xls(os.path.join(folder, fname))
                if h and not self.header:
                    self.header = h
                    for attr, *names in [
                        ("ma_ky",  "Mã kỳ",      "Ma ky"),
                        ("ho_ten", "Họ và tên",   "Ho va ten"),
                        ("ngay_sinh","Ngày sinh", "Ngay sinh"),
                        ("hang",   "Hạng GPLX",   "Hang GPLX"),
                        ("ket_qua","Kết quả sát", "Ket qua sat"),
                    ]:
                        c = col_idx(h, *names)
                        if c is not None: self.C[attr] = c
                self.all_records.extend(rows)
            except Exception as e:
                if on_progress: on_progress(f"⚠ Lỗi {fname}: {e}")
        return len(self.all_records)

    def dedup(self, on_progress=None):
        if on_progress: on_progress("Dedup...")
        C = self.C
        best = {}
        for row in self.all_records:
            if len(row) <= max(C["ma_ky"], C["ho_ten"], C["ngay_sinh"]):
                continue
            ma   = row[C["ma_ky"]].strip()
            ht   = row[C["ho_ten"]].strip().upper()
            ns   = row[C["ngay_sinh"]].strip()
            key  = (ht, ns)
            if key not in best:
                best[key] = (ma, row)
            else:
                prev = best[key][0]
                try:
                    if int(ma) > int(prev): best[key] = (ma, row)
                except ValueError:
                    if ma > prev: best[key] = (ma, row)
        self.deduped = [row for _, row in best.values()]
        return len(self.deduped)

    def search(self, kw):
        kw = kw.strip().upper()
        ht = self.C["ho_ten"]
        return [r for r in self.all_records
                if len(r) > ht and kw in r[ht].strip().upper()]

# ── Tính thống kê ─────────────────────────────────────────────────────────────
def compute_summary(deduped, school_map, schools, C):
    """
    Returns (stats, pending_list)
    stats: {school_name: {"total","dat","truot","vang","hang":{...}}}  + "__TOTAL__"
    pending_list: [(ma_ky, ho_ten, ngay_sinh, hang, kq)] cho các bản ghi "Đang cập nhật"
    """
    all_keys = schools + ["__TOTAL__"]
    stats = {k: {"total":0,"dat":0,"truot":0,"vang":0,"pending":0,"hang":{}} for k in all_keys}
    pending_list = []

    for row in deduped:
        ht  = row[C["ho_ten"]].strip().upper()  if len(row)>C["ho_ten"]  else ""
        ns  = row[C["ngay_sinh"]].strip()        if len(row)>C["ngay_sinh"] else ""
        key = (ht, ns)

        school = school_map.get(key)
        if school is None or school not in stats:
            continue

        kq   = row[C["ket_qua"]].strip() if len(row)>C["ket_qua"] else ""
        hang = row[C["hang"]].strip()     if len(row)>C["hang"]    else ""
        mky  = row[C["ma_ky"]].strip()    if len(row)>C["ma_ky"]   else ""

        # Ghi nhận bản ghi chưa cập nhật
        if is_pending(kq):
            ho_ten_disp = row[C["ho_ten"]].strip() if len(row)>C["ho_ten"] else ""
            pending_list.append((mky, ho_ten_disp, ns, hang, kq))

        cat = classify(kq)

        for s in [school, "__TOTAL__"]:
            st = stats[s]
            st["total"] += 1
            if is_pending(kq):         st["pending"] += 1
            elif cat=="Đạt":           st["dat"]     += 1
            elif cat=="Trượt":         st["truot"]   += 1
            else:                      st["vang"]    += 1
            if hang not in st["hang"]:
                st["hang"][hang] = {"total":0,"dat":0,"truot":0,"vang":0,"pending":0}
            hst = st["hang"][hang]
            hst["total"] += 1
            if is_pending(kq):         hst["pending"] += 1
            elif cat=="Đạt":           hst["dat"]     += 1
            elif cat=="Trượt":         hst["truot"]   += 1
            else:                      hst["vang"]    += 1

    return stats, pending_list

# ── App ───────────────────────────────────────────────────────────────────────
class App(tk.Tk):
    ACCENT = "#1A56DB"
    BG     = "#F0F4F8"

    def __init__(self):
        super().__init__()
        self.title("Tool Tổng Hợp Thí Sinh Sát Hạch Lái Xe  v3.0")
        self.geometry("1250x850")
        self.minsize(1000, 700)
        self.configure(bg=self.BG)
        self.tong         = TongData()
        self.exam         = ExamData()
        self.stats        = {}
        self.schools      = []
        self.all_hangs    = []
        self.pending_list = []
        self._build()

    # ─── UI ───────────────────────────────────────────────────────────────────
    def _build(self):
        style = ttk.Style(self)
        try: style.theme_use("clam")
        except: pass
        style.configure("TFrame",      background=self.BG)
        style.configure("TLabel",      background=self.BG, font=("Helvetica",10))
        style.configure("Title.TLabel",background=self.BG,
                        font=("Helvetica",15,"bold"), foreground="#1E3A5F")
        style.configure("TButton",     font=("Helvetica",10), padding=6)
        style.configure("Accent.TButton", font=("Helvetica",10,"bold"),
                        foreground="white", background=self.ACCENT, padding=8)
        style.map("Accent.TButton", background=[("active","#1348B0")])
        style.configure("Treeview",         font=("Helvetica",9), rowheight=22)
        style.configure("Treeview.Heading", font=("Helvetica",9,"bold"))

        root = ttk.Frame(self, padding=12)
        root.pack(fill=tk.BOTH, expand=True)

        ttk.Label(root, text="TOOL TỔNG HỢP THÍ SINH SÁT HẠCH LÁI XE",
                  style="Title.TLabel").pack(pady=(0,8))

        nb = ttk.Notebook(root)
        nb.pack(fill=tk.BOTH, expand=True)

        t1 = ttk.Frame(nb, padding=10)
        nb.add(t1, text="  📊  Tổng Hợp  ")
        self._build_summary_tab(t1)

        t2 = ttk.Frame(nb, padding=10)
        nb.add(t2, text="  🔍  Tìm Kiếm  ")
        self._build_search_tab(t2)

    # ─── Tab 1: Tổng Hợp ──────────────────────────────────────────────────────
    def _build_summary_tab(self, parent):
        # Input panel
        inp = ttk.LabelFrame(parent, text=" Đầu vào ", padding=10)
        inp.pack(fill=tk.X, pady=(0,6))

        self.sv_folder = self._path_row_tong(inp, "File/Folder ThongKe:",
                                              self._pick_thongke_file, self._pick_folder)
        self.sv_tong   = self._path_row_tong(inp, "File/Folder Tong:",
                                              self._pick_tong_file, self._pick_tong_folder)
        self.sv_out    = self._path_row(inp, "Folder xuất kết quả:", self._pick_out)

        btn_row = ttk.Frame(inp)
        btn_row.pack(fill=tk.X, pady=(8,2))
        self.btn_process = ttk.Button(btn_row, text="▶  XỬ LÝ & TỔNG HỢP",
                                      style="Accent.TButton", command=self._run)
        self.btn_process.pack(side=tk.LEFT, padx=(0,6))
        self.btn_export = ttk.Button(btn_row, text="💾  Xuất Excel",
                                     command=self._export_summary, state=tk.DISABLED)
        self.btn_export.pack(side=tk.LEFT)

        self.sv_status = tk.StringVar(value="Chờ xử lý...")
        ttk.Label(inp, textvariable=self.sv_status, foreground="#555").pack(anchor=tk.W, pady=2)
        self.prog = ttk.Progressbar(inp, mode="indeterminate")

        # Legend label
        self.sv_legend = tk.StringVar(value="")
        ttk.Label(inp, textvariable=self.sv_legend,
                  foreground="#1A56DB", font=("Helvetica",9,"italic"),
                  wraplength=1100, justify=tk.LEFT).pack(anchor=tk.W)

        # Summary table
        tbl_frame = ttk.Frame(parent)
        tbl_frame.pack(fill=tk.BOTH, expand=True)
        self._build_summary_table(tbl_frame)

    def _build_summary_table(self, parent):
        self.sum_tree = ttk.Treeview(parent, show="headings")
        vsb = ttk.Scrollbar(parent, orient="vertical",   command=self.sum_tree.yview)
        hsb = ttk.Scrollbar(parent, orient="horizontal",  command=self.sum_tree.xview)
        self.sum_tree.configure(yscrollcommand=vsb.set, xscrollcommand=hsb.set)
        self.sum_tree.grid(row=0, column=0, sticky="nsew")
        vsb.grid(row=0, column=1, sticky="ns")
        hsb.grid(row=1, column=0, sticky="ew")
        parent.rowconfigure(0, weight=1)
        parent.columnconfigure(0, weight=1)

        self.sum_tree.tag_configure("header", background="#1A56DB",
                                    foreground="white", font=("Helvetica",9,"bold"))
        self.sum_tree.tag_configure("sub",    background="#E8F0FE")
        self.sum_tree.tag_configure("pct",    background="#FFF3E0",
                                    foreground="#555", font=("Helvetica",9,"italic"))
        self.sum_tree.tag_configure("total_row", font=("Helvetica",9,"bold"))

    def _refresh_summary_table(self):
        tree = self.sum_tree
        for item in tree.get_children():
            tree.delete(item)

        abbrevs   = [self.tong.abbrev_map.get(s, make_abbrev(s)) for s in self.schools]
        col_keys  = self.schools + ["__TOTAL__"]
        col_heads = ["Chỉ số"] + abbrevs + ["TỔNG"]

        tree["columns"] = col_heads
        tree.column("Chỉ số", width=240, minwidth=180, anchor=tk.W)
        for ab in abbrevs:
            tree.column(ab, width=110, minwidth=70, anchor=tk.CENTER)
        tree.column("TỔNG", width=110, minwidth=70, anchor=tk.CENTER)
        for h in col_heads:
            tree.heading(h, text=h)

        def get(school_key, *path):
            d = self.stats.get(school_key, {})
            for p in path:
                d = d.get(p, {}) if isinstance(d, dict) else {}
            return d if not path or isinstance(d, int) else 0

        def val_row(label, *path, tag=""):
            vals = [label]
            for sk in col_keys:
                v = get(sk, *path)
                vals.append(f"{v:,}" if isinstance(v, int) else str(v))
            tree.insert("", tk.END, values=vals, tags=(tag,) if tag else ())

        def pct_row(label, num_path, den_path, tag="pct"):
            vals = [label]
            for sk in col_keys:
                n = get(sk, *num_path)
                d = get(sk, *den_path) or 1
                vals.append(f"{pct(n,d)}%")
            tree.insert("", tk.END, values=vals, tags=(tag,))

        def section(title):
            empty = [""] * (len(col_keys) + 1)
            empty[0] = f"▌ {title}"
            tree.insert("", tk.END, values=empty, tags=("header",))

        # ── Tổng quan ──
        section("TỔNG QUAN")
        val_row("Tổng thí sinh dự thi",   "total",   tag="total_row")
        val_row("Tổng đạt",               "dat")
        val_row("Tổng trượt",             "truot")
        val_row("Tổng vắng",              "vang")
        val_row("Tổng đang cập nhật",     "pending")
        pct_row("Tỷ lệ đạt (%)",          ("dat",),     ("total",))
        pct_row("Tỷ lệ trượt (%)",        ("truot",),   ("total",))
        pct_row("Tỷ lệ vắng (%)",         ("vang",),    ("total",))
        pct_row("Tỷ lệ đang cập nhật (%)",("pending",), ("total",))

        # ── Per hạng ──
        for hang in self.all_hangs:
            section(f"HẠNG {hang}")
            val_row(f"  Tổng",              "hang", hang, "total",   tag="total_row")
            val_row(f"  Đạt",               "hang", hang, "dat")
            val_row(f"  Trượt",             "hang", hang, "truot")
            val_row(f"  Vắng",              "hang", hang, "vang")
            val_row(f"  Đang cập nhật",     "hang", hang, "pending")
            pct_row(f"  Tỷ lệ đạt (%)",
                    ("hang", hang, "dat"),     ("hang", hang, "total"))
            pct_row(f"  Tỷ lệ trượt (%)",
                    ("hang", hang, "truot"),   ("hang", hang, "total"))
            pct_row(f"  Tỷ lệ vắng (%)",
                    ("hang", hang, "vang"),    ("hang", hang, "total"))
            pct_row(f"  Tỷ lệ đang cập nhật (%)",
                    ("hang", hang, "pending"), ("hang", hang, "total"))

    def _export_summary(self):
        out = self.sv_out.get().strip()
        if not out or not os.path.isdir(out):
            out = filedialog.askdirectory()
            if not out: return
        try:
            self._do_export_summary(out)
            messagebox.showinfo("Xong", f"Đã xuất tong_hop.xlsx vào:\n{out}")
        except Exception as e:
            messagebox.showerror("Lỗi", str(e))

    def _do_export_summary(self, out_dir):
        from openpyxl import Workbook
        from openpyxl.styles import Font, PatternFill, Alignment

        wb = Workbook(); ws = wb.active; ws.title = "Tổng hợp"

        abbrevs  = [self.tong.abbrev_map.get(s, make_abbrev(s)) for s in self.schools]
        col_keys = self.schools + ["__TOTAL__"]
        header   = ["Chỉ số"] + [self.schools[i] for i in range(len(self.schools))] + ["TỔNG CỘNG"]

        # Header row with full school names
        ws.append(header)
        for cell in ws[1]:
            cell.font = Font(bold=True, color="FFFFFF")
            cell.fill = PatternFill("solid", fgColor="1A56DB")
            cell.alignment = Alignment(wrap_text=True, horizontal="center")
        ws.row_dimensions[1].height = 40

        def get(sk, *path):
            d = self.stats.get(sk, {})
            for p in path: d = d.get(p, {}) if isinstance(d, dict) else {}
            return d if isinstance(d, (int, float)) else 0

        def write_row(label, *path, is_pct=False, is_section=False, is_bold=False):
            row = [label]
            for sk in col_keys:
                if is_pct:
                    n_path, d_path = path
                    n = get(sk, *n_path); d = get(sk, *d_path) or 1
                    row.append(f"{pct(n,d)}%")
                else:
                    v = get(sk, *path)
                    row.append(v)
            ws.append(row)
            r = ws.max_row
            if is_section:
                for cell in ws[r]:
                    cell.font = Font(bold=True, color="FFFFFF")
                    cell.fill = PatternFill("solid", fgColor="2563EB")
            elif is_bold:
                for cell in ws[r]:
                    cell.font = Font(bold=True)
            elif is_pct:
                for cell in ws[r]:
                    cell.font = Font(color="555555", italic=True)

        write_row("▌ TỔNG QUAN", is_section=True)
        write_row("Tổng thí sinh dự thi",   "total",   is_bold=True)
        write_row("Tổng đạt",               "dat")
        write_row("Tổng trượt",             "truot")
        write_row("Tổng vắng",              "vang")
        write_row("Tổng đang cập nhật",     "pending")
        write_row("Tỷ lệ đạt (%)",          ("dat",),     ("total",), is_pct=True)
        write_row("Tỷ lệ trượt (%)",        ("truot",),   ("total",), is_pct=True)
        write_row("Tỷ lệ vắng (%)",         ("vang",),    ("total",), is_pct=True)
        write_row("Tỷ lệ đang cập nhật (%)",("pending",), ("total",), is_pct=True)

        for hang in self.all_hangs:
            write_row(f"▌ HẠNG {hang}", is_section=True)
            write_row(f"  Tổng",             "hang", hang, "total",   is_bold=True)
            write_row(f"  Đạt",              "hang", hang, "dat")
            write_row(f"  Trượt",            "hang", hang, "truot")
            write_row(f"  Vắng",             "hang", hang, "vang")
            write_row(f"  Đang cập nhật",    "hang", hang, "pending")
            write_row(f"  Tỷ lệ đạt (%)",
                      ("hang",hang,"dat"),     ("hang",hang,"total"), is_pct=True)
            write_row(f"  Tỷ lệ trượt (%)",
                      ("hang",hang,"truot"),   ("hang",hang,"total"), is_pct=True)
            write_row(f"  Tỷ lệ vắng (%)",
                      ("hang",hang,"vang"),    ("hang",hang,"total"), is_pct=True)
            write_row(f"  Tỷ lệ đang cập nhật (%)",
                      ("hang",hang,"pending"), ("hang",hang,"total"), is_pct=True)

        # Legend sheet
        ws_leg = wb.create_sheet("Chú thích")
        ws_leg.append(["Viết tắt", "Tên đầy đủ"])
        for cell in ws_leg[1]:
            cell.font = Font(bold=True)
        for school in self.schools:
            ws_leg.append([self.tong.abbrev_map.get(school, "?"), school])
        ws_leg.column_dimensions["A"].width = 20
        ws_leg.column_dimensions["B"].width = 60

        # Auto column width
        for col_cells in ws.columns:
            max_len = max((len(str(c.value or "")) for c in col_cells), default=10)
            ws.column_dimensions[col_cells[0].column_letter].width = min(max_len + 2, 40)

        path = os.path.join(out_dir, "tong_hop.xlsx")
        wb.save(path)
        return path

    # ─── Tab 2: Tìm Kiếm ──────────────────────────────────────────────────────
    def _build_search_tab(self, parent):
        bar = ttk.Frame(parent)
        bar.pack(fill=tk.X, pady=(0,6))
        ttk.Label(bar, text="Họ và tên:").pack(side=tk.LEFT)
        self.sv_search = tk.StringVar()
        e = ttk.Entry(bar, textvariable=self.sv_search, width=44)
        e.pack(side=tk.LEFT, padx=6)
        e.bind("<Return>", lambda _: self._do_search())
        ttk.Button(bar, text="Tìm kiếm", style="Accent.TButton",
                   command=self._do_search).pack(side=tk.LEFT)
        self.sv_srch_count = tk.StringVar()
        ttk.Label(bar, textvariable=self.sv_srch_count,
                  foreground="green").pack(side=tk.LEFT, padx=10)

        cols    = ["Mã kỳ SH","Số báo danh","Họ và tên","Số CM/CCCD",
                   "Ngày sinh","Giới tính","Hạng GPLX","Nội dung SH","Kết quả sát hạch"]
        col_idx_list = [1,2,3,4,5,6,9,10,19]
        self._srch_idx = col_idx_list

        frm = ttk.Frame(parent)
        frm.pack(fill=tk.BOTH, expand=True)
        self.srch_tree = ttk.Treeview(frm, columns=cols, show="headings")
        for col, w in zip(cols, [110,100,200,130,90,70,80,150,400]):
            self.srch_tree.heading(col, text=col)
            self.srch_tree.column(col, width=w, minwidth=50)
        vsb = ttk.Scrollbar(frm, orient="vertical",  command=self.srch_tree.yview)
        hsb = ttk.Scrollbar(frm, orient="horizontal", command=self.srch_tree.xview)
        self.srch_tree.configure(yscrollcommand=vsb.set, xscrollcommand=hsb.set)
        self.srch_tree.grid(row=0, column=0, sticky="nsew")
        vsb.grid(row=0, column=1, sticky="ns")
        hsb.grid(row=1, column=0, sticky="ew")
        frm.rowconfigure(0, weight=1); frm.columnconfigure(0, weight=1)
        self.srch_tree.tag_configure("dat",   background="#E8F5E9")
        self.srch_tree.tag_configure("truot", background="#FFEBEE")
        self.srch_tree.tag_configure("vang",  background="#FFF8E1")

    def _do_search(self):
        if not self.exam.all_records:
            messagebox.showwarning("Chưa xử lý", "Vui lòng XỬ LÝ & TỔNG HỢP trước!")
            return
        kw = self.sv_search.get().strip()
        if not kw: return
        results = self.exam.search(kw)
        for item in self.srch_tree.get_children():
            self.srch_tree.delete(item)
        C = self.exam.C
        for row in results:
            vals = [row[k] if k < len(row) else "" for k in self._srch_idx]
            kq   = row[C["ket_qua"]] if len(row) > C["ket_qua"] else ""
            cat  = classify(kq)
            tag  = "dat" if cat=="Đạt" else ("truot" if cat=="Trượt" else "vang")
            self.srch_tree.insert("", tk.END, values=vals, tags=(tag,))
        self.sv_srch_count.set(
            f"Tìm thấy {len(results)} bản ghi (tất cả kỳ thi, chưa lọc trùng)")

    # ─── Xử lý tổng hợp chính ─────────────────────────────────────────────────
    def _run(self):
        folder = self.sv_folder.get().strip()
        tong   = self.sv_tong.get().strip()
        if not folder or (not os.path.isfile(folder) and not os.path.isdir(folder)):
            messagebox.showerror("Lỗi", "Chọn file hoặc folder ThongKe hợp lệ!"); return
        if not tong or (not os.path.isfile(tong) and not os.path.isdir(tong)):
            messagebox.showerror("Lỗi", "Chọn file hoặc folder Tong hợp lệ!"); return

        self.btn_process.configure(state=tk.DISABLED)
        self.btn_export.configure(state=tk.DISABLED)
        self.prog.pack(fill=tk.X, pady=2); self.prog.start(10)

        def worker():
            try:
                # 1. Load Tong (file hoặc folder)
                self.tong.load_path(tong, self._set_status)

                # 2. Load ThongKe (file hoặc folder)
                n = self.exam.load_path(folder, self._set_status)
                self._set_status(f"Đọc xong {n:,} bản ghi. Dedup...")

                # 3. Dedup
                nd = self.exam.dedup(self._set_status)
                self._set_status(f"Dedup: {nd:,} thí sinh. Tính thống kê...")

                # 4. Compute summary
                self.schools   = self.tong.schools
                self.stats, self.pending_list = compute_summary(
                    self.exam.deduped,
                    self.tong.school_map,
                    self.schools,
                    self.exam.C
                )
                # Collect all hangs
                hang_set = set()
                for sk in self.stats.values():
                    hang_set.update(sk.get("hang", {}).keys())
                self.all_hangs = sort_hangs([h for h in hang_set if h])

                self.after(0, self._on_done)
            except Exception as e:
                import traceback; traceback.print_exc()
                self.after(0, lambda: messagebox.showerror("Lỗi", str(e)))
                self.after(0, self._re_enable)

        threading.Thread(target=worker, daemon=True).start()

    def _on_done(self):
        self._re_enable()
        self.btn_export.configure(state=tk.NORMAL)
        self._refresh_summary_table()

        # Build legend
        legend_parts = [f"{ab}={s}" for s, ab in self.tong.abbrev_map.items()]
        self.sv_legend.set("Chú thích:  " + "  |  ".join(legend_parts))

        tot = self.stats.get("__TOTAL__", {})
        pending_note = f"  |  ⚠ {len(self.pending_list)} bản ghi chưa cập nhật" if self.pending_list else ""
        self._set_status(
            f"✅ Xong!  {tot.get('total',0):,} thí sinh  |  "
            f"Đạt {tot.get('dat',0):,}  Trượt {tot.get('truot',0):,}  "
            f"Vắng {tot.get('vang',0):,}  |  {len(self.schools)} cơ sở đào tạo"
            f"{pending_note}"
        )

        # Thông báo bản ghi "Đang cập nhật"
        if self.pending_list:
            lines = ["⚠ Phát hiện bản ghi KẾT QUẢ CHƯA CẬP NHẬT:\n"]
            lines.append(f"{'Mã kỳ SH':<15} {'Họ và tên':<30} {'Ngày sinh':<12} {'Hạng':<6}  Kết quả")
            lines.append("-" * 90)
            for mky, ht, ns, hang, kq in self.pending_list:
                lines.append(f"{mky:<15} {ht:<30} {ns:<12} {hang:<6}  {kq}")
            lines.append(f"\nVui lòng cập nhật kết quả cho {len(self.pending_list)} thí sinh trên rồi chạy lại.")
            messagebox.showwarning("Có bản ghi chưa cập nhật", "\n".join(lines))

        messagebox.showinfo(
            "Hoàn thành",
            f"✅ Tổng hợp xong!\n\n"
            f"Tổng thí sinh : {tot.get('total',0):,}\n"
            f"Đạt           : {tot.get('dat',0):,}  ({pct(tot.get('dat',0),tot.get('total',1))}%)\n"
            f"Trượt         : {tot.get('truot',0):,}  ({pct(tot.get('truot',0),tot.get('total',1))}%)\n"
            f"Vắng          : {tot.get('vang',0):,}  ({pct(tot.get('vang',0),tot.get('total',1))}%)\n\n"
            f"Số cơ sở đào tạo : {len(self.schools)}\n"
            f"Số hạng GPLX     : {len(self.all_hangs)}"
        )

    def _re_enable(self):
        self.btn_process.configure(state=tk.NORMAL)
        self.prog.stop(); self.prog.pack_forget()

    # ─── Helper ───────────────────────────────────────────────────────────────
    def _path_row(self, parent, label, cmd):
        row = ttk.Frame(parent); row.pack(fill=tk.X, pady=3)
        ttk.Label(row, text=label, width=28).pack(side=tk.LEFT)
        var = tk.StringVar()
        ttk.Entry(row, textvariable=var, width=60).pack(side=tk.LEFT, padx=4)
        ttk.Button(row, text="Chọn…", command=cmd, width=8).pack(side=tk.LEFT)
        return var

    def _path_row_tong(self, parent, label, cmd_file, cmd_folder):
        """Hàng nhập liệu Tong với 2 nút: chọn File hoặc chọn Folder."""
        row = ttk.Frame(parent); row.pack(fill=tk.X, pady=3)
        ttk.Label(row, text=label, width=28).pack(side=tk.LEFT)
        var = tk.StringVar()
        ttk.Entry(row, textvariable=var, width=60).pack(side=tk.LEFT, padx=4)
        ttk.Button(row, text="📄 File",   command=cmd_file,   width=9).pack(side=tk.LEFT, padx=(0,2))
        ttk.Button(row, text="📁 Folder", command=cmd_folder, width=9).pack(side=tk.LEFT)
        return var

    def _set_status(self, msg):
        self.sv_status.set(msg); self.update_idletasks()

    def _pick_thongke_file(self):
        p = filedialog.askopenfilename(title="Chọn file ThongKe (.xls)",
            filetypes=[("Excel XLS","*.xls"),("All","*.*")])
        if p: self.sv_folder.set(p)

    def _pick_folder(self):
        p = filedialog.askdirectory(title="Chọn folder ThongKe")
        if p: self.sv_folder.set(p)

    def _set_tong_path(self, p, base_dir=None):
        if not p: return
        self.sv_tong.set(p)
        ref = base_dir or (os.path.dirname(p) if os.path.isfile(p) else p)
        if not self.sv_out.get(): self.sv_out.set(ref)

    def _pick_tong_file(self):
        p = filedialog.askopenfilename(title="Chọn file Tong.xls",
            filetypes=[("Excel","*.xls *.xlsx"),("All","*.*")])
        self._set_tong_path(p)

    def _pick_tong_folder(self):
        p = filedialog.askdirectory(title="Chọn folder chứa các file Tong")
        self._set_tong_path(p, base_dir=p)

    def _pick_out(self):
        p = filedialog.askdirectory(title="Chọn folder xuất")
        if p: self.sv_out.set(p)


# ── Entry point ───────────────────────────────────────────────────────────────
if __name__ == "__main__":
    root = tk.Tk(); root.withdraw()
    ensure_libs()

    # ── Kiểm tra bản quyền ──
    try:
        runs_left = _check_and_tick()
    except LicenseError as e:
        if e.reason == "not_activated":
            ok = _show_activation_dialog(root)
            if not ok:
                root.destroy(); sys.exit(0)
            # Lần kích hoạt không tính lượt — 3000 lượt bắt đầu từ lần chạy tiếp theo
        elif e.reason == "wrong_machine":
            messagebox.showerror("Bản quyền",
                "⛔ Phần mềm đã được kích hoạt trên máy khác.\n"
                "Vui lòng liên hệ nhà phát triển để được hỗ trợ.",
                master=root)
            root.destroy(); sys.exit(1)
        elif e.reason == "expired":
            messagebox.showerror("Hết lượt",
                "⛔ Đã hết 3.000 lượt sử dụng.\n"
                "Vui lòng liên hệ nhà phát triển để gia hạn.",
                master=root)
            root.destroy(); sys.exit(1)

    root.destroy()
    App().mainloop()

PYEOF
