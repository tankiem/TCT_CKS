# TCT_CKS — Bộ công cụ cài đặt phần mềm Chữ ký số & Thuế (`TTCA.exe`)

Kho phân phối **`TTCA.exe`**, danh mục phần mềm ([`catalog.json`](catalog.json)) và bộ lệnh **cài đặt nhanh riêng lẻ từng plugin** hỗ trợ cả **PowerShell** lẫn **CMD thuần (không cần PowerShell)**.

---

## Cách 1: Cài nhanh 1–2 plugin riêng lẻ *(Nhẹ, không cần tải `TTCA.exe`)*

Xem đầy đủ bảng lệnh copy-paste cho cả 45 phần mềm tại 👉 **[`QUICK_INSTALL.md`](QUICK_INSTALL.md)**

### PowerShell (Run as Administrator)
```powershell
# Xem danh sách mã plugin
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -List

# Cài 1 hoặc nhiều plugin (vd: eSigner + HTKK)
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App esigner,htkk
```

### Command Prompt / CMD (Run as Administrator — **không cần PowerShell**)
```cmd
:: Windows 10 / 11 (dùng curl có sẵn)
curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" esigner htkk && del "%TEMP%\ttca_i.cmd"

:: Windows 7 / máy không có curl & không có PowerShell (dùng certutil có sẵn)
certutil -urlcache -split -f https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" esigner htkk && del "%TEMP%\ttca_i.cmd"
```

---

## Cách 2: Dùng ứng dụng giao diện `TTCA.exe`

- **Tải trực tiếp bản mới nhất**: [TTCA.exe (Latest Release)](https://github.com/tankiem/TCT_CKS/releases/latest/download/TTCA.exe)
- **Chạy nhanh qua PowerShell (Run as Administrator)**:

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

## Các file trong repository

- [`catalog.json`](catalog.json): Danh mục phần mềm chính (hỗ trợ link chính và link dự phòng `fallback_urls`).
- [`install.ps1`](install.ps1): Script PowerShell cài nhanh 1 hoặc nhiều plugin, tự đọc `catalog.json` online.
- [`install.cmd`](install.cmd): Script CMD thuần (**không cần PowerShell**, hỗ trợ Windows 7/10/11).
- [`QUICK_INSTALL.md`](QUICK_INSTALL.md): Bảng tổng hợp lệnh 1 dòng copy-paste cho từng plugin và các combo phổ biến.
