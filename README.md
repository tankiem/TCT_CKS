# TCT_CKS — Bộ công cụ cài đặt phần mềm Chữ ký số & Thuế (`TTCA.exe`)

Kho phân phối bản phát hành **`TTCA.exe`** và danh mục phần mềm ([`catalog.json`](catalog.json)) hỗ trợ tải & cài đặt nhanh phần mềm Chữ ký số, Thuế điện tử, Hải quan, BHXH, Kho bạc và phần mềm hỗ trợ.

## Tải & sử dụng nhanh `TTCA.exe`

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

## Cấu trúc repository

- [`catalog.json`](catalog.json): Danh mục phần mềm (hỗ trợ link chính và link dự phòng `fallback_urls`) được `TTCA.exe` tự động tải khi mở ứng dụng.
- **Releases**: Nơi phát hành file [`TTCA.exe`](https://github.com/tankiem/TCT_CKS/releases/latest/download/TTCA.exe).
