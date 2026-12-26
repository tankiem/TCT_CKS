# Cài đặt nhanh riêng lẻ từng plugin (PowerShell & CMD — Tự cài ngầm & Tự mở)

Tài liệu này được sinh tự động từ [`catalog.json`](catalog.json). Dùng khi khách hàng chỉ cần cài nhanh **1–2 plugin** mà không cần tải cả `TTCA.exe`.

- **PowerShell (`install.ps1` v1.1.0)**: Tự đọc trực tiếp `catalog.json` online (kèm link dự phòng `fallback_urls`), tự giải nén `.zip`/`.rar`, **tự cài ngầm (silent)** (Inno Setup, NSIS, MSI, Advanced Installer, Java, Firefox, Omaha/Cốc Cốc/sfive) và **tự động mở chương trình sau khi cài**. (Thêm `-NoLaunch` nếu muốn tắt tự mở.)
- **CMD (`install.cmd` v1.1.0)**: Chạy thuần trên Command Prompt, **không cần PowerShell** (hỗ trợ cả Windows 7 qua `certutil` + `cscript`), **tự cài ngầm (silent)** và **tự động mở chương trình sau khi cài**. (Thêm `nolaunch` trước mã slug nếu muốn tắt tự mở.)
- **Gói portable** (`hq-lsdl`, `ky-xml-offline`, `vina-gen`, `viettel-gen`, `viettel-hopdong`, `vnpt-v8`): Tự giải nén, lưu cố định vào `%LOCALAPPDATA%\TTCA_Apps\<slug>` rồi mở ngay.

---

## Cài nhanh nhiều plugin cùng lúc (Combo hay dùng)

### PowerShell (Run as Administrator)
```powershell
# Xem toàn bộ danh sách mã plugin
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -List

# Combo Thuế cơ bản (eSigner + HTKK + iTaxViewer)
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App esigner,htkk,itaxviewer

# Combo Thuế + Dịch vụ công (eSigner + CT Signing Hub)
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App esigner,ctsigninghub

# Combo VNPT (Plugin Hóa đơn + Token V8)
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App vnpt-hoadon,vnpt-v8

# Combo Viettel (Token V6 + Sinvoice)
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App viettel-v6,viettel-sinvoice
```

### Command Prompt / CMD (Run as Administrator — KHÔNG CẦN PowerShell)
```cmd
:: Windows 10 / 11 (có sẵn curl)
curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" esigner htkk && del "%TEMP%\ttca_i.cmd"

:: Windows 7 / máy không có curl & không có PowerShell (dùng certutil)
certutil -urlcache -split -f https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" esigner htkk && del "%TEMP%\ttca_i.cmd"
```

---

## Danh sách lệnh copy-paste cho từng plugin

### THUẾ ĐIỆN TỬ

| # | Mã (`slug`) | Phần mềm | Lệnh PowerShell (1 dòng) | Lệnh CMD (không cần PowerShell) |
| :-: | :--- | :--- | :--- | :--- |
| 1 | `hq-lsdl` | HQ LSDL | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App hq-lsdl` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" hq-lsdl && del "%TEMP%\ttca_i.cmd"` |
| 2 | `esigner` | eSigner 1.1.0 | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App esigner` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" esigner && del "%TEMP%\ttca_i.cmd"` |
| 3 | `ki-pdf-dvc` | kí pdf dvc | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App ki-pdf-dvc` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" ki-pdf-dvc && del "%TEMP%\ttca_i.cmd"` |
| 4 | `ctsigninghub` | CT Signing Hub | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App ctsigninghub` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" ctsigninghub && del "%TEMP%\ttca_i.cmd"` |
| 5 | `java-haiquan` | JAVA HẢI QUAN | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App java-haiquan` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" java-haiquan && del "%TEMP%\ttca_i.cmd"` |
| 6 | `ky-xml-offline` | Ký file XML Offline | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App ky-xml-offline` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" ky-xml-offline && del "%TEMP%\ttca_i.cmd"` |
| 7 | `htkk` | HTKK | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App htkk` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" htkk && del "%TEMP%\ttca_i.cmd"` |
| 8 | `itaxviewer` | ITAXVIEWER | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App itaxviewer` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" itaxviewer && del "%TEMP%\ttca_i.cmd"` |

### VINA-CA SMART SIGN

| # | Mã (`slug`) | Phần mềm | Lệnh PowerShell (1 dòng) | Lệnh CMD (không cần PowerShell) |
| :-: | :--- | :--- | :--- | :--- |
| 9 | `vina-v3` | Token manager Vina-CA V3 | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App vina-v3` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" vina-v3 && del "%TEMP%\ttca_i.cmd"` |
| 10 | `vina-v5` | Token manager Vina-CA V5 | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App vina-v5` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" vina-v5 && del "%TEMP%\ttca_i.cmd"` |
| 11 | `vina-v6` | Token manager Vina-CA V6 | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App vina-v6` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" vina-v6 && del "%TEMP%\ttca_i.cmd"` |
| 12 | `vina-smartvas` | Tool ký hoá đơn VINA (SMARTVAS) | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App vina-smartvas` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" vina-smartvas && del "%TEMP%\ttca_i.cmd"` |
| 13 | `vina-gen` | TOOL GEN | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App vina-gen` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" vina-gen && del "%TEMP%\ttca_i.cmd"` |

### FAST-CA

| # | Mã (`slug`) | Phần mềm | Lệnh PowerShell (1 dòng) | Lệnh CMD (không cần PowerShell) |
| :-: | :--- | :--- | :--- | :--- |
| 14 | `fast-token` | FAST TOKEN V1 | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App fast-token` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" fast-token && del "%TEMP%\ttca_i.cmd"` |
| 15 | `cybersign` | CYBER SIGN (KÍ HOÁ ĐƠN + BHXH) | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App cybersign` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" cybersign && del "%TEMP%\ttca_i.cmd"` |

### EASY-CA

| # | Mã (`slug`) | Phần mềm | Lệnh PowerShell (1 dòng) | Lệnh CMD (không cần PowerShell) |
| :-: | :--- | :--- | :--- | :--- |
| 16 | `easy-token` | Token manager | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App easy-token` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" easy-token && del "%TEMP%\ttca_i.cmd"` |
| 17 | `easy-token-update` | Token manager (Update) | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App easy-token-update` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" easy-token-update && del "%TEMP%\ttca_i.cmd"` |
| 18 | `easy-hoadon` | Tool ký hoá đơn EASY | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App easy-hoadon` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" easy-hoadon && del "%TEMP%\ttca_i.cmd"` |

### VIETTEL-CA

| # | Mã (`slug`) | Phần mềm | Lệnh PowerShell (1 dòng) | Lệnh CMD (không cần PowerShell) |
| :-: | :--- | :--- | :--- | :--- |
| 19 | `viettel-v6` | Token manager Viettel-CA V6 | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App viettel-v6` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" viettel-v6 && del "%TEMP%\ttca_i.cmd"` |
| 20 | `viettel-v5` | Token manager Viettel-CA V5 | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App viettel-v5` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" viettel-v5 && del "%TEMP%\ttca_i.cmd"` |
| 21 | `viettel-bhxh` | Tool ký BHXH VIETTEL | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App viettel-bhxh` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" viettel-bhxh && del "%TEMP%\ttca_i.cmd"` |
| 22 | `viettel-sinvoice` | Tool ký hoá đơn (Sinvoice) | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App viettel-sinvoice` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" viettel-sinvoice && del "%TEMP%\ttca_i.cmd"` |
| 23 | `viettel-gen` | Tool gen viettel | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App viettel-gen` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" viettel-gen && del "%TEMP%\ttca_i.cmd"` |
| 24 | `viettel-hopdong` | Tool kí hợp đồng điện tử viettel | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App viettel-hopdong` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" viettel-hopdong && del "%TEMP%\ttca_i.cmd"` |

### NC-CA

| # | Mã (`slug`) | Phần mềm | Lệnh PowerShell (1 dòng) | Lệnh CMD (không cần PowerShell) |
| :-: | :--- | :--- | :--- | :--- |
| 25 | `ncca-token` | Token manager | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App ncca-token` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" ncca-token && del "%TEMP%\ttca_i.cmd"` |

### FPT-CA

| # | Mã (`slug`) | Phần mềm | Lệnh PowerShell (1 dòng) | Lệnh CMD (không cần PowerShell) |
| :-: | :--- | :--- | :--- | :--- |
| 26 | `fpt-v3` | Token manager V3 | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App fpt-v3` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" fpt-v3 && del "%TEMP%\ttca_i.cmd"` |
| 27 | `fpt-v4` | Token manager V4 | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App fpt-v4` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" fpt-v4 && del "%TEMP%\ttca_i.cmd"` |
| 28 | `fpt-giahan` | Tool gia hạn FPT | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App fpt-giahan` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" fpt-giahan && del "%TEMP%\ttca_i.cmd"` |

### VIN-CA

| # | Mã (`slug`) | Phần mềm | Lệnh PowerShell (1 dòng) | Lệnh CMD (không cần PowerShell) |
| :-: | :--- | :--- | :--- | :--- |
| 29 | `vinca-token` | Token manager | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App vinca-token` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" vinca-token && del "%TEMP%\ttca_i.cmd"` |
| 30 | `vinca-gen` | Tool Gen VINCA | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App vinca-gen` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" vinca-gen && del "%TEMP%\ttca_i.cmd"` |

### PHẦN MỀM HỖ TRỢ

| # | Mã (`slug`) | Phần mềm | Lệnh PowerShell (1 dòng) | Lệnh CMD (không cần PowerShell) |
| :-: | :--- | :--- | :--- | :--- |
| 31 | `ultraviewer` | UltraViewer 6.6.124 | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App ultraviewer` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" ultraviewer && del "%TEMP%\ttca_i.cmd"` |
| 32 | `foxit` | Foxit Reader | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App foxit` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" foxit && del "%TEMP%\ttca_i.cmd"` |
| 33 | `java-7u3` | Java Plug-in 7u3 | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App java-7u3` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" java-7u3 && del "%TEMP%\ttca_i.cmd"` |
| 34 | `java-7u79` | Java Plug-in 7u79 | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App java-7u79` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" java-7u79 && del "%TEMP%\ttca_i.cmd"` |
| 35 | `java-8u121` | Java Plug-in 8u121 | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App java-8u121` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" java-8u121 && del "%TEMP%\ttca_i.cmd"` |
| 36 | `java-8u251` | Java Plug-in 8u251 | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App java-8u251` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" java-8u251 && del "%TEMP%\ttca_i.cmd"` |
| 37 | `firefox-47` | Firefox 47 | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App firefox-47` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" firefox-47 && del "%TEMP%\ttca_i.cmd"` |
| 38 | `firefox-49` | Firefox 49 | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App firefox-49` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" firefox-49 && del "%TEMP%\ttca_i.cmd"` |
| 39 | `coccoc-80` | Cốc Cốc 80 | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App coccoc-80` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" coccoc-80 && del "%TEMP%\ttca_i.cmd"` |
| 40 | `sfive` | Trình duyệt sfive (hải quan 24/7) | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App sfive` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" sfive && del "%TEMP%\ttca_i.cmd"` |
| 41 | `pdf-neac` | PM KÍ PDF NEAC | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App pdf-neac` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" pdf-neac && del "%TEMP%\ttca_i.cmd"` |
| 42 | `khobac` | Tool ký kho bạc nhà nước 2.0 | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App khobac` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" khobac && del "%TEMP%\ttca_i.cmd"` |

### VNPT-CA

| # | Mã (`slug`) | Phần mềm | Lệnh PowerShell (1 dòng) | Lệnh CMD (không cần PowerShell) |
| :-: | :--- | :--- | :--- | :--- |
| 43 | `vnpt-cams` | PLUGIN GIA HẠN + CẤP MỚI | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App vnpt-cams` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" vnpt-cams && del "%TEMP%\ttca_i.cmd"` |
| 44 | `vnpt-hoadon` | PLUGIN HOÁ ĐƠN + KÍ HỢP ĐỒNG + DVC | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App vnpt-hoadon` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" vnpt-hoadon && del "%TEMP%\ttca_i.cmd"` |
| 45 | `vnpt-v8` | TOKEN ADMIN V8 | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App vnpt-v8` | `curl -fsSL https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.cmd -o "%TEMP%\ttca_i.cmd" && call "%TEMP%\ttca_i.cmd" vnpt-v8 && del "%TEMP%\ttca_i.cmd"` |
