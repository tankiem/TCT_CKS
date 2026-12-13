# TCT_CKS — Bộ công cụ cài đặt phần mềm Chữ ký số & Thuế (`TTCA.exe`)

Kho lưu trữ cấu hình danh mục phần mềm ([`catalog.json`](catalog.json)) và bản phát hành **`TTCA.exe`** — công cụ hỗ trợ kỹ thuật viên tải & cài đặt nhanh phần mềm Chữ ký số, Thuế điện tử, Hải quan, BHXH, Kho bạc và phần mềm hỗ trợ.

## Tải & sử dụng nhanh `TTCA.exe`

- **Tải trực tiếp bản mới nhất**: [TTCA.exe (Latest Release)](https://github.com/tankiem/TCT_CKS/releases/latest/download/TTCA.exe)
- **Chạy nhanh qua PowerShell (Run as Administrator)** khi hỗ trợ từ xa:

```powershell
$p = "$env:TEMP\TTCA.exe"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Invoke-WebRequest -Uri "https://github.com/tankiem/TCT_CKS/releases/latest/download/TTCA.exe" -OutFile $p -UseBasicParsing
Start-Process $p
```

- **Chạy nhanh qua Command Prompt (CMD)**:

```cmd
curl -L --fail "https://github.com/tankiem/TCT_CKS/releases/latest/download/TTCA.exe" -o "%TEMP%\TTCA.exe" && start "" "%TEMP%\TTCA.exe"
```

---

## Cấu trúc repository

```text
.
├── catalog.json                         # Danh mục phần mềm chính cho TTCA.exe
├── scripts/
│   ├── sync_catalog.py                  # Đồng bộ link từ https://chukysoca.com/phan-mem/ vào catalog.json
│   ├── sync_overrides.json              # Ghim URL chính chủ / cấu hình cài riêng khi đồng bộ
│   └── validate_catalog.py              # Kiểm tra cú pháp JSON, cảnh báo sai phiên bản & kiểm tra link chết
├── .github/workflows/
│   ├── validate-catalog.yml             # Tự động kiểm tra catalog.json khi push/PR và hàng tuần
│   └── sync-catalog.yml                 # Bấm nút trên GitHub Actions để tự đồng bộ & commit catalog.json
└── legacy/                              # Các script .cmd / .ps1 cũ (lưu trữ tham khảo)
```

---

## Quản lý & cập nhật `catalog.json`

### 1. Đồng bộ tự động từ website (1 nút bấm trên GitHub)
1. Vào tab **Actions** -> chọn workflow **Sync catalog.json from Website**.
2. Bấm **Run workflow** (có thể bật `dry_run` để xem trước thay đổi trước khi commit).
3. Workflow sẽ tự lấy danh sách mới nhất từ `https://chukysoca.com/phan-mem/`, giữ nguyên toàn bộ metadata cài ngầm (`installer`, `silent_args`, `timeout_seconds`, `detect_name`) và các link ghim trong [`scripts/sync_overrides.json`](scripts/sync_overrides.json).

### 2. Chạy thủ công trên máy cá nhân (Python 3)

```bash
# Xem trước thay đổi từ website (không ghi đè file)
python3 scripts/sync_catalog.py

# Đồng bộ và ghi vào catalog.json
python3 scripts/sync_catalog.py --write

# Kiểm tra cú pháp JSON và logic
python3 scripts/validate_catalog.py catalog.json

# Kiểm tra toàn bộ link tải thực tế (phát hiện link 404 / lỗi server)
python3 scripts/validate_catalog.py catalog.json --check-links --workers 4
```

### 3. Giữ nguyên link chính chủ khi đồng bộ
Nếu một phần mềm cần trỏ thẳng về link nhà cung cấp thay vì link trên website (ví dụ `VNPT-CA -> PLUGIN HOÁ ĐƠN + KÍ HỢP ĐỒNG + DVC` trỏ thẳng `smartca.vnpt.vn`), thêm mục đó vào [`scripts/sync_overrides.json`](scripts/sync_overrides.json).

---

## Thư mục `legacy/`

Các script `.cmd` / `.ps1` rời trước đây (`menu_cmd.bat`, `tool_ttca.ps1`, `FPT_install.cmd`, `esigner.cmd`, ...) đã được chuyển vào thư mục [`legacy/`](legacy/) để lưu trữ. Khuyến nghị sử dụng **`TTCA.exe`** thay cho các script cũ này.
