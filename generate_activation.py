#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Tool tạo mã kích hoạt  —  CHỈ DÀNH CHO NHÀ PHÁT TRIỂN
Chạy: python3 generate_activation.py
"""

import hashlib, hmac

_LIC_SECRET = "TSH_2024_f3a7b9c2d1e5_QuangND"

def gen_code(machine_id: str) -> str:
    mid = machine_id.strip().upper()
    return hmac.new(_LIC_SECRET.encode(), mid.encode(), hashlib.sha256).hexdigest()[:12].upper()

if __name__ == "__main__":
    print("=" * 48)
    print("   Tool Tạo Mã Kích Hoạt  —  Nhà Phát Triển")
    print("=" * 48)
    mid = input("\nNhập Machine ID của khách hàng: ").strip().upper()
    if len(mid) != 16 or not all(c in "0123456789ABCDEF" for c in mid):
        print("⚠  Machine ID không hợp lệ (cần đúng 16 ký tự HEX).")
    else:
        code = gen_code(mid)
        print(f"\n✅ Mã kích hoạt: {code}")
        print(f"   (Gửi mã này cho khách, họ nhập vào dialog kích hoạt)")
    input("\nNhấn Enter để đóng...")
