@echo off
setlocal EnableExtensions DisableDelayedExpansion

REM =====================================================================
REM  TTCA Quick Installer (Pure CMD - KHONG CAN POWERSHELL)
REM  Auto-generated from catalog.json (tankiem/TCT_CKS)
REM  Cach dung:
REM    install.cmd list                     - Xem danh sach ma plugin
REM    install.cmd esigner                  - Cai 1 plugin
REM    install.cmd esigner htkk vnpt-hoadon - Cai nhieu plugin
REM    install.cmd                          - Mo menu nhap ma nhanh
REM =====================================================================

set "WORKROOT=%TEMP%\TTCA_CMD_Install"
set "OK_COUNT=0"
set "FAIL_COUNT=0"

if /I "%~1"=="list" goto :show_list_and_exit
if /I "%~1"=="-list" goto :show_list_and_exit
if /I "%~1"=="--list" goto :show_list_and_exit
if /I "%~1"=="/?" goto :show_help
if /I "%~1"=="-h" goto :show_help
if /I "%~1"=="--help" goto :show_help

REM Kiem tra quyen Admin (canh bao nhung khong chan)
net session >nul 2>&1
if errorlevel 1 (
  echo [CANH BAO] Ban dang chay CMD khong co quyen Administrator.
  echo            Mot so bo cai co the hien UAC hoac that bai.
  echo.
)

if "%~1"=="" goto :interactive_prompt

:arg_loop
if "%~1"=="" goto :summary
call :process_token "%~1"
shift
goto :arg_loop

:interactive_prompt
call :print_list
set "USER_INPUT="
set /p "USER_INPUT=Nhap ma slug hoac so thu tu can cai (cach nhau boi dau cach, vd: esigner htkk): "
if not defined USER_INPUT exit /b 0
for %%T in (%USER_INPUT%) do call :process_token "%%~T"
goto :summary

:show_help
echo Cach dung:
echo   install.cmd list                     - Xem danh sach tat ca plugin
echo   install.cmd esigner                  - Cai 1 plugin
echo   install.cmd esigner htkk vnpt-hoadon - Cai nhieu plugin
echo   install.cmd 2 7                      - Cai theo so thu tu
exit /b 0

:show_list_and_exit
call :print_list
exit /b 0

:summary
echo.
echo =====================================================
echo   HOAN TAT ^| Thanh cong: %OK_COUNT% ^| Loi: %FAIL_COUNT%
echo =====================================================
if not "%FAIL_COUNT%"=="0" exit /b 1
exit /b 0

REM ==================== PROCESS ONE PLUGIN ====================
:process_token
set "REQ=%~1"
set "ITEM_SLUG="
set "ITEM_NAME="
set "ITEM_URL1="
set "ITEM_URL2="
set "ITEM_URL3="
set "ITEM_INST="
set "ITEM_ARGS="
set "ITEM_DETECT="
call :lookup_item "%REQ%"
if not defined ITEM_SLUG (
  echo [LOI] Khong tim thay ma plugin: %REQ% ^(chay: install.cmd list^)
  set /a FAIL_COUNT+=1
  exit /b 1
)

echo.
echo =====================================================
echo   %ITEM_NAME%  [%ITEM_SLUG%]
echo =====================================================

if defined ITEM_DETECT (
  call :check_installed "%ITEM_DETECT%"
  if not errorlevel 1 (
    echo [BO QUA] Phan mem da duoc cai san tren may.
    set /a OK_COUNT+=1
    exit /b 0
  )
)

set "PKG_DIR=%WORKROOT%\%ITEM_SLUG%"
set "DL_DIR=%PKG_DIR%\dl"
set "EX_DIR=%PKG_DIR%\ex"
if exist "%PKG_DIR%" rmdir /s /q "%PKG_DIR%" >nul 2>&1
mkdir "%DL_DIR%" >nul 2>&1
mkdir "%EX_DIR%" >nul 2>&1

set "DOWNLOADED_FILE="
if defined ITEM_URL1 call :try_download "%ITEM_URL1%" "%DL_DIR%" "Link chinh"
if not defined DOWNLOADED_FILE if defined ITEM_URL2 call :try_download "%ITEM_URL2%" "%DL_DIR%" "Du phong 1"
if not defined DOWNLOADED_FILE if defined ITEM_URL3 call :try_download "%ITEM_URL3%" "%DL_DIR%" "Du phong 2"

if not defined DOWNLOADED_FILE (
  echo [LOI] Khong tai duoc %ITEM_NAME% tu tat ca link.
  rmdir /s /q "%PKG_DIR%" >nul 2>&1
  set /a FAIL_COUNT+=1
  exit /b 1
)

set "INST_PATH="
for %%F in ("%DOWNLOADED_FILE%") do set "DL_EXT=%%~xF"
if /I "%DL_EXT%"==".exe" set "INST_PATH=%DOWNLOADED_FILE%"
if /I "%DL_EXT%"==".msi" set "INST_PATH=%DOWNLOADED_FILE%"

if not defined INST_PATH (
  echo [Giai nen] Dang giai nen %DL_EXT% ...
  call :extract_file "%DOWNLOADED_FILE%" "%EX_DIR%" "%DL_EXT%"
  if errorlevel 1 (
    echo [LOI] Giai nen that bai. Hay cai 7-Zip hoac WinRAR.
    rmdir /s /q "%PKG_DIR%" >nul 2>&1
    set /a FAIL_COUNT+=1
    exit /b 1
  )
  call :find_installer "%EX_DIR%" "%ITEM_INST%"
)

if not defined INST_PATH (
  echo [LOI] Khong tim thay file .exe/.msi sau khi giai nen.
  rmdir /s /q "%PKG_DIR%" >nul 2>&1
  set /a FAIL_COUNT+=1
  exit /b 1
)

for %%F in ("%INST_PATH%") do (
  set "INST_EXT=%%~xF"
  set "INST_NAME=%%~nxF"
)
echo [Cai dat] Dang chay: %INST_NAME%
set "RC=1"
if /I "%INST_EXT%"==".msi" goto :run_msi_inst
if defined ITEM_ARGS goto :run_exe_args
start "" /wait "%INST_PATH%"
set "RC=%errorlevel%"
goto :after_inst

:run_exe_args
start "" /wait "%INST_PATH%" %ITEM_ARGS%
set "RC=%errorlevel%"
goto :after_inst

:run_msi_inst
if defined ITEM_ARGS goto :run_msi_args
msiexec /i "%INST_PATH%" /qn /norestart
set "RC=%errorlevel%"
goto :after_inst

:run_msi_args
msiexec /i "%INST_PATH%" %ITEM_ARGS%
set "RC=%errorlevel%"

:after_inst
rmdir /s /q "%PKG_DIR%" >nul 2>&1
if "%RC%"=="0" goto :inst_ok
if "%RC%"=="3010" goto :inst_ok
if "%RC%"=="1641" goto :inst_ok
if "%RC%"=="1602" (
  echo [DA HUY] Nguoi dung huy cai dat ^(rc=1602^).
  set /a FAIL_COUNT+=1
  exit /b 1
)
if "%RC%"=="1223" (
  echo [DA HUY] Nguoi dung huy cai dat ^(rc=1223^).
  set /a FAIL_COUNT+=1
  exit /b 1
)
echo [LOI] Bo cai tra ve ma loi %RC%.
set /a FAIL_COUNT+=1
exit /b 1

:inst_ok
echo [THANH CONG] Da cai xong %ITEM_NAME% ^(rc=%RC%^).
set /a OK_COUNT+=1
exit /b 0

REM ==================== DOWNLOAD (NO POWERSHELL) ====================
:try_download
set "CUR_URL=%~1"
set "CUR_DIR=%~2"
set "CUR_LBL=%~3"
set "FEXT=.bin"
for /f "tokens=1 delims=?" %%Q in ("%CUR_URL%") do for %%U in ("%%Q") do set "FEXT=%%~xU"
if not defined FEXT set "FEXT=.bin"
set "FNAME=%ITEM_SLUG%%FEXT%"
set "TARGET=%CUR_DIR%\%FNAME%"
del /f /q "%TARGET%" >nul 2>&1
echo [Tai] %CUR_LBL%: %CUR_URL%

where curl.exe >nul 2>&1
if not errorlevel 1 (
  curl.exe -fsSL --retry 2 --retry-delay 2 --connect-timeout 15 -A "Mozilla/5.0 TTCA-CMD/1.0" -o "%TARGET%" "%CUR_URL%"
  if not errorlevel 1 goto :verify_download
  del /f /q "%TARGET%" >nul 2>&1
)

where certutil.exe >nul 2>&1
if not errorlevel 1 (
  certutil.exe -urlcache -f "%CUR_URL%" delete >nul 2>&1
  certutil.exe -urlcache -split -f "%CUR_URL%" "%TARGET%" >nul 2>&1
  if not errorlevel 1 goto :verify_download
  del /f /q "%TARGET%" >nul 2>&1
)
echo [!] Tai that bai tu %CUR_LBL%.
exit /b 1

:verify_download
if not exist "%TARGET%" exit /b 1
set "FSIZE=0"
for %%A in ("%TARGET%") do set "FSIZE=%%~zA"
if %FSIZE% LSS 1024 (
  echo [!] File tai ve qua nho ^(%FSIZE% bytes^), bo qua.
  del /f /q "%TARGET%" >nul 2>&1
  exit /b 1
)
if %FSIZE% LSS 100000 (
  findstr /i /c:"<html" /c:"<!doctype html" "%TARGET%" >nul 2>&1
  if not errorlevel 1 (
    echo [!] Server tra ve trang HTML thay vi file cai dat.
    del /f /q "%TARGET%" >nul 2>&1
    exit /b 1
  )
)
set "DOWNLOADED_FILE=%TARGET%"
echo [OK] Tai xong: %FNAME% ^(%FSIZE% bytes^)
exit /b 0

REM ==================== EXTRACT (NO POWERSHELL) ====================
:extract_file
set "ARC=%~1"
set "DST=%~2"
set "EXT=%~3"

if /I "%EXT%"==".zip" (
  where tar.exe >nul 2>&1
  if not errorlevel 1 (
    tar.exe -xf "%ARC%" -C "%DST%" >nul 2>&1
    if not errorlevel 1 exit /b 0
  )
)

set "EX_TOOL="
where 7z.exe >nul 2>&1 && set "EX_TOOL=7z.exe"
if not defined EX_TOOL if exist "%ProgramFiles%\7-Zip\7z.exe" set "EX_TOOL=%ProgramFiles%\7-Zip\7z.exe"
if not defined EX_TOOL if exist "%ProgramFiles(x86)%\7-Zip\7z.exe" set "EX_TOOL=%ProgramFiles(x86)%\7-Zip\7z.exe"
if defined EX_TOOL (
  "%EX_TOOL%" x -y "-o%DST%" "%ARC%" >nul 2>&1
  if not errorlevel 1 exit /b 0
)

set "RAR_TOOL="
if exist "%ProgramFiles%\WinRAR\UnRAR.exe" set "RAR_TOOL=%ProgramFiles%\WinRAR\UnRAR.exe"
if not defined RAR_TOOL if exist "%ProgramFiles(x86)%\WinRAR\UnRAR.exe" set "RAR_TOOL=%ProgramFiles(x86)%\WinRAR\UnRAR.exe"
if not defined RAR_TOOL if exist "%ProgramFiles%\WinRAR\WinRAR.exe" set "RAR_TOOL=%ProgramFiles%\WinRAR\WinRAR.exe"
if not defined RAR_TOOL if exist "%ProgramFiles(x86)%\WinRAR\WinRAR.exe" set "RAR_TOOL=%ProgramFiles(x86)%\WinRAR\WinRAR.exe"
if defined RAR_TOOL (
  "%RAR_TOOL%" x -y -o+ "%ARC%" "%DST%\" >nul 2>&1
  if not errorlevel 1 exit /b 0
)

if /I "%EXT%"==".rar" (
  where tar.exe >nul 2>&1
  if not errorlevel 1 (
    tar.exe -xf "%ARC%" -C "%DST%" >nul 2>&1
    if not errorlevel 1 exit /b 0
  )
  exit /b 1
)

REM Fallback giai nen ZIP bang VBScript co san tren Windows 7/8/10/11 (khong can PowerShell)
set "VBS=%TEMP%\ttca_unzip.vbs"
(echo Set sh = CreateObject^("Shell.Application"^)
 echo Set z = sh.NameSpace^(WScript.Arguments^(0^)^)
 echo Set d = sh.NameSpace^(WScript.Arguments^(1^)^)
 echo If z Is Nothing Or d Is Nothing Then WScript.Quit 1
 echo total = z.Items.Count
 echo d.CopyHere z.Items, 20
 echo elapsed = 0
 echo Do While d.Items.Count ^< total And elapsed ^< 120000
 echo   WScript.Sleep 300
 echo   elapsed = elapsed + 300
 echo Loop) > "%VBS%"
cscript //nologo "%VBS%" "%ARC%" "%DST%" >nul 2>&1
set "VBS_RC=%errorlevel%"
del /f /q "%VBS%" >nul 2>&1
exit /b %VBS_RC%

REM ==================== FIND INSTALLER ====================
:find_installer
set "SEARCH_DIR=%~1"
set "HINT=%~2"
if defined HINT (
  for /r "%SEARCH_DIR%" %%I in ("*%HINT%*") do (
    if /I "%%~xI"==".exe" set "INST_PATH=%%~fI" & exit /b 0
    if /I "%%~xI"==".msi" set "INST_PATH=%%~fI" & exit /b 0
  )
)
for /r "%SEARCH_DIR%" %%I in (*.msi) do (
  echo %%~nI | findstr /i "uninstall remove" >nul || (set "INST_PATH=%%~fI" & exit /b 0)
)
for /r "%SEARCH_DIR%" %%I in (*setup*.exe *install*.exe) do (
  echo %%~nI | findstr /i "uninstall remove" >nul || (set "INST_PATH=%%~fI" & exit /b 0)
)
for /r "%SEARCH_DIR%" %%I in (*.exe) do (
  echo %%~nI | findstr /i "uninstall remove" >nul || (set "INST_PATH=%%~fI" & exit /b 0)
)
exit /b 1

REM ==================== DETECT INSTALLED ====================
:check_installed
set "NEEDLE=%~1"
for %%K in (
  "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall"
  "HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall"
  "HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall"
) do (
  reg query %%K /s /v DisplayName 2>nul | findstr /i "%NEEDLE%" >nul && exit /b 0
)
if /I "%NEEDLE%"=="CTSigningHub" (
  reg query "HKLM\SOFTWARE\CTSigningHub" >nul 2>&1 && exit /b 0
  reg query "HKCU\SOFTWARE\CTSigningHub" >nul 2>&1 && exit /b 0
)
exit /b 1

REM ==================== CATALOG LIST ====================
:print_list
echo.
echo === THUE DIEN TU ===
echo    1. hq-lsdl              - HQ LSDL
echo    2. esigner              - eSigner 1.1.0
echo    3. ki-pdf-dvc           - ki pdf dvc
echo    4. ctsigninghub         - CT Signing Hub
echo    5. java-haiquan         - JAVA HAI QUAN
echo    6. ky-xml-offline       - Ky file XML Offline
echo    7. htkk                 - HTKK 5.7.6
echo    8. itaxviewer           - ITAXVIEWER
echo.
echo === VINA-CA SMART SIGN ===
echo    9. vina-v3              - Token manager Vina-CA V3
echo   10. vina-v5              - Token manager Vina-CA V5
echo   11. vina-v6              - Token manager Vina-CA V6
echo   12. vina-smartvas        - Tool ky hoa don VINA (SMARTVAS)
echo   13. vina-gen             - TOOL GEN
echo.
echo === FAST-CA ===
echo   14. fast-token           - FAST TOKEN V1
echo   15. cybersign            - CYBER SIGN (KI HOA DON + BHXH)
echo.
echo === EASY-CA ===
echo   16. easy-token           - Token manager
echo   17. easy-token-update    - Token manager (Update)
echo   18. easy-hoadon          - Tool ky hoa don EASY
echo.
echo === VIETTEL-CA ===
echo   19. viettel-v6           - Token manager Viettel-CA V6
echo   20. viettel-v5           - Token manager Viettel-CA V5
echo   21. viettel-bhxh         - Tool ky BHXH VIETTEL
echo   22. viettel-sinvoice     - Tool ky hoa don (Sinvoice)
echo   23. viettel-gen          - Tool gen viettel
echo   24. viettel-hopdong      - Tool ki hop dong dien tu viettel
echo.
echo === NC-CA ===
echo   25. ncca-token           - Token manager
echo.
echo === FPT-CA ===
echo   26. fpt-v3               - Token manager V3
echo   27. fpt-v4               - Token manager V4
echo   28. fpt-giahan           - Tool gia han FPT
echo.
echo === VIN-CA ===
echo   29. vinca-token          - Token manager
echo   30. vinca-gen            - Tool Gen VINCA
echo.
echo === PHAN MEM HO TRO ===
echo   31. ultraviewer          - UltraViewer 6.6.124
echo   32. foxit                - Foxit Reader
echo   33. java-7u3             - Java Plug-in 7u3
echo   34. java-7u79            - Java Plug-in 7u79
echo   35. java-8u121           - Java Plug-in 8u121
echo   36. java-8u251           - Java Plug-in 8u251
echo   37. firefox-47           - Firefox 47
echo   38. firefox-49           - Firefox 49
echo   39. coccoc-80            - Coc Coc 80
echo   40. sfive                - Trinh duyet sfive (hai quan 24/7)
echo   41. pdf-neac             - PM KI PDF NEAC
echo   42. khobac               - Tool ky kho bac nha nuoc 2.0
echo.
echo === VNPT-CA ===
echo   43. vnpt-cams            - PLUGIN GIA HAN + CAP MOI
echo   44. vnpt-hoadon          - PLUGIN HOA DON + KI HOP DONG + DVC
echo   45. vnpt-v8              - TOKEN ADMIN V8
echo.
exit /b 0

REM ==================== CATALOG LOOKUP ====================
:lookup_item
set "K=%~1"
if /I "%K%"=="hq-lsdl" goto :item_1
if "%K%"=="1" goto :item_1
if /I "%K%"=="esigner" goto :item_2
if "%K%"=="2" goto :item_2
if /I "%K%"=="ki-pdf-dvc" goto :item_3
if "%K%"=="3" goto :item_3
if /I "%K%"=="ctsigninghub" goto :item_4
if "%K%"=="4" goto :item_4
if /I "%K%"=="java-haiquan" goto :item_5
if "%K%"=="5" goto :item_5
if /I "%K%"=="ky-xml-offline" goto :item_6
if "%K%"=="6" goto :item_6
if /I "%K%"=="htkk" goto :item_7
if "%K%"=="7" goto :item_7
if /I "%K%"=="itaxviewer" goto :item_8
if "%K%"=="8" goto :item_8
if /I "%K%"=="vina-v3" goto :item_9
if "%K%"=="9" goto :item_9
if /I "%K%"=="vina-v5" goto :item_10
if "%K%"=="10" goto :item_10
if /I "%K%"=="vina-v6" goto :item_11
if "%K%"=="11" goto :item_11
if /I "%K%"=="vina-smartvas" goto :item_12
if "%K%"=="12" goto :item_12
if /I "%K%"=="vina-gen" goto :item_13
if "%K%"=="13" goto :item_13
if /I "%K%"=="fast-token" goto :item_14
if "%K%"=="14" goto :item_14
if /I "%K%"=="cybersign" goto :item_15
if "%K%"=="15" goto :item_15
if /I "%K%"=="easy-token" goto :item_16
if "%K%"=="16" goto :item_16
if /I "%K%"=="easy-token-update" goto :item_17
if "%K%"=="17" goto :item_17
if /I "%K%"=="easy-hoadon" goto :item_18
if "%K%"=="18" goto :item_18
if /I "%K%"=="viettel-v6" goto :item_19
if "%K%"=="19" goto :item_19
if /I "%K%"=="viettel-v5" goto :item_20
if "%K%"=="20" goto :item_20
if /I "%K%"=="viettel-bhxh" goto :item_21
if "%K%"=="21" goto :item_21
if /I "%K%"=="viettel-sinvoice" goto :item_22
if "%K%"=="22" goto :item_22
if /I "%K%"=="viettel-gen" goto :item_23
if "%K%"=="23" goto :item_23
if /I "%K%"=="viettel-hopdong" goto :item_24
if "%K%"=="24" goto :item_24
if /I "%K%"=="ncca-token" goto :item_25
if "%K%"=="25" goto :item_25
if /I "%K%"=="fpt-v3" goto :item_26
if "%K%"=="26" goto :item_26
if /I "%K%"=="fpt-v4" goto :item_27
if "%K%"=="27" goto :item_27
if /I "%K%"=="fpt-giahan" goto :item_28
if "%K%"=="28" goto :item_28
if /I "%K%"=="vinca-token" goto :item_29
if "%K%"=="29" goto :item_29
if /I "%K%"=="vinca-gen" goto :item_30
if "%K%"=="30" goto :item_30
if /I "%K%"=="ultraviewer" goto :item_31
if "%K%"=="31" goto :item_31
if /I "%K%"=="foxit" goto :item_32
if "%K%"=="32" goto :item_32
if /I "%K%"=="java-7u3" goto :item_33
if "%K%"=="33" goto :item_33
if /I "%K%"=="java-7u79" goto :item_34
if "%K%"=="34" goto :item_34
if /I "%K%"=="java-8u121" goto :item_35
if "%K%"=="35" goto :item_35
if /I "%K%"=="java-8u251" goto :item_36
if "%K%"=="36" goto :item_36
if /I "%K%"=="firefox-47" goto :item_37
if "%K%"=="37" goto :item_37
if /I "%K%"=="firefox-49" goto :item_38
if "%K%"=="38" goto :item_38
if /I "%K%"=="coccoc-80" goto :item_39
if "%K%"=="39" goto :item_39
if /I "%K%"=="sfive" goto :item_40
if "%K%"=="40" goto :item_40
if /I "%K%"=="pdf-neac" goto :item_41
if "%K%"=="41" goto :item_41
if /I "%K%"=="khobac" goto :item_42
if "%K%"=="42" goto :item_42
if /I "%K%"=="vnpt-cams" goto :item_43
if "%K%"=="43" goto :item_43
if /I "%K%"=="vnpt-hoadon" goto :item_44
if "%K%"=="44" goto :item_44
if /I "%K%"=="vnpt-v8" goto :item_45
if "%K%"=="45" goto :item_45
exit /b 1

:item_1
set "ITEM_SLUG=hq-lsdl"
set "ITEM_NAME=HQ LSDL"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/eSign_v20261028.zip"
exit /b 0

:item_2
set "ITEM_SLUG=esigner"
set "ITEM_NAME=eSigner 1.1.0"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/eSigner_1.1.0_setup-1-1.zip"
exit /b 0

:item_3
set "ITEM_SLUG=ki-pdf-dvc"
set "ITEM_NAME=ki pdf dvc"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/Signing-agent-20261030-1123.zip"
exit /b 0

:item_4
set "ITEM_SLUG=ctsigninghub"
set "ITEM_NAME=CT Signing Hub"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/CTSigningHub_signed_1.2-1.rar"
set "ITEM_INST=CTSigningHub.exe"
set "ITEM_ARGS=/qn"
set "ITEM_DETECT=CTSigningHub"
exit /b 0

:item_5
set "ITEM_SLUG=java-haiquan"
set "ITEM_NAME=JAVA HAI QUAN"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/jre-7u3-windows-i586-1.zip"
set "ITEM_INST=jre-7u3-windows-i586.exe"
set "ITEM_ARGS=/s"
exit /b 0

:item_6
set "ITEM_SLUG=ky-xml-offline"
set "ITEM_NAME=Ky file XML Offline"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/KyOfflineXML.zip"
exit /b 0

:item_7
set "ITEM_SLUG=htkk"
set "ITEM_NAME=HTKK 5.7.6"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/HTKK_v5.7.6_signed.rar"
exit /b 0

:item_8
set "ITEM_SLUG=itaxviewer"
set "ITEM_NAME=ITAXVIEWER"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/iTaxViewer2.8.2.zip"
exit /b 0

:item_9
set "ITEM_SLUG=vina-v3"
set "ITEM_NAME=Token manager Vina-CA V3"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/vinaca3.1-1.rar"
exit /b 0

:item_10
set "ITEM_SLUG=vina-v5"
set "ITEM_NAME=Token manager Vina-CA V5"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/vinacav5.rar"
exit /b 0

:item_11
set "ITEM_SLUG=vina-v6"
set "ITEM_NAME=Token manager Vina-CA V6"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/setuptokenv6.rar"
exit /b 0

:item_12
set "ITEM_SLUG=vina-smartvas"
set "ITEM_NAME=Tool ky hoa don VINA (SMARTVAS)"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/SmartVas3.0Setup.rar"
exit /b 0

:item_13
set "ITEM_SLUG=vina-gen"
set "ITEM_NAME=TOOL GEN"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/gen-vina.rar"
exit /b 0

:item_14
set "ITEM_SLUG=fast-token"
set "ITEM_NAME=FAST TOKEN V1"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/Setup-FAST.exe_.zip"
exit /b 0

:item_15
set "ITEM_SLUG=cybersign"
set "ITEM_NAME=CYBER SIGN (KI HOA DON + BHXH)"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/CyberSignClient.zip"
set "ITEM_INST=CyberSignClient.exe"
set "ITEM_ARGS=/q"
exit /b 0

:item_16
set "ITEM_SLUG=easy-token"
set "ITEM_NAME=Token manager"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/easyca_csp11_v1_installer.rar"
exit /b 0

:item_17
set "ITEM_SLUG=easy-token-update"
set "ITEM_NAME=Token manager (Update)"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/easyca_csp11_v1_mgr_update-moi-nhat.zip"
exit /b 0

:item_18
set "ITEM_SLUG=easy-hoadon"
set "ITEM_NAME=Tool ky hoa don EASY"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/EasyInvoiceSigningTool10022023.zip"
exit /b 0

:item_19
set "ITEM_SLUG=viettel-v6"
set "ITEM_NAME=Token manager Viettel-CA V6"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/Token-Viettel-V6.zip"
exit /b 0

:item_20
set "ITEM_SLUG=viettel-v5"
set "ITEM_NAME=Token manager Viettel-CA V5"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/viettel-ca_v5_mgr_update_20231031.zip"
exit /b 0

:item_21
set "ITEM_SLUG=viettel-bhxh"
set "ITEM_NAME=Tool ky BHXH VIETTEL"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/vBHXHSigningToolSocket_Setup_30.zip"
exit /b 0

:item_22
set "ITEM_SLUG=viettel-sinvoice"
set "ITEM_NAME=Tool ky hoa don (Sinvoice)"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/Viettel_tool_ki_so_v1.0.5.rar"
set "ITEM_INST=Viettel_tool_ki_so_v1.0.5.exe"
set "ITEM_ARGS=/q"
exit /b 0

:item_23
set "ITEM_SLUG=viettel-gen"
set "ITEM_NAME=Tool gen viettel"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/vt-gen.zip"
exit /b 0

:item_24
set "ITEM_SLUG=viettel-hopdong"
set "ITEM_NAME=Tool ki hop dong dien tu viettel"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/Tool-ki-hop-dong-VIETTEL.rar"
exit /b 0

:item_25
set "ITEM_SLUG=ncca-token"
set "ITEM_NAME=Token manager"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/ncca_csp11_v1.rar"
exit /b 0

:item_26
set "ITEM_SLUG=fpt-v3"
set "ITEM_NAME=Token manager V3"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/FPT_Installer_3.rar"
exit /b 0

:item_27
set "ITEM_SLUG=fpt-v4"
set "ITEM_NAME=Token manager V4"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/FPT-V4.rar"
exit /b 0

:item_28
set "ITEM_SLUG=fpt-giahan"
set "ITEM_NAME=Tool gia han FPT"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/FPT_Installer_encrypt169.rar"
exit /b 0

:item_29
set "ITEM_SLUG=vinca-token"
set "ITEM_NAME=Token manager"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/VIN-CA-Token-Manager-v1.zip"
exit /b 0

:item_30
set "ITEM_SLUG=vinca-gen"
set "ITEM_NAME=Tool Gen VINCA"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/VIN-CA-Token-Manager-v1-1.zip"
exit /b 0

:item_31
set "ITEM_SLUG=ultraviewer"
set "ITEM_NAME=UltraViewer 6.6.124"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/UltraViewer_setup_6.6.124_vi.rar"
exit /b 0

:item_32
set "ITEM_SLUG=foxit"
set "ITEM_NAME=Foxit Reader"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/foxitreader901-enu-setup-1.rar"
exit /b 0

:item_33
set "ITEM_SLUG=java-7u3"
set "ITEM_NAME=Java Plug-in 7u3"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/jre-7u3-windows-i586-1.zip"
set "ITEM_ARGS=/s"
exit /b 0

:item_34
set "ITEM_SLUG=java-7u79"
set "ITEM_NAME=Java Plug-in 7u79"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/08/jdk-7u79-windows-i586.rar"
set "ITEM_ARGS=/s"
exit /b 0

:item_35
set "ITEM_SLUG=java-8u121"
set "ITEM_NAME=Java Plug-in 8u121"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/jre-8u121-windows-i586-1.rar"
set "ITEM_ARGS=/s"
exit /b 0

:item_36
set "ITEM_SLUG=java-8u251"
set "ITEM_NAME=Java Plug-in 8u251"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/jre-8u121-windows-i586.rar"
set "ITEM_ARGS=/s"
exit /b 0

:item_37
set "ITEM_SLUG=firefox-47"
set "ITEM_NAME=Firefox 47"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/08/Firefox-Setup-47.0.rar"
exit /b 0

:item_38
set "ITEM_SLUG=firefox-49"
set "ITEM_NAME=Firefox 49"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/08/firefox_4902_32bit.rar"
exit /b 0

:item_39
set "ITEM_SLUG=coccoc-80"
set "ITEM_NAME=Coc Coc 80"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/standalone_coccoc_vi_machine-version-80.rar"
exit /b 0

:item_40
set "ITEM_SLUG=sfive"
set "ITEM_NAME=Trinh duyet sfive (hai quan 24/7)"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/sfive-browser.rar"
exit /b 0

:item_41
set "ITEM_SLUG=pdf-neac"
set "ITEM_NAME=PM KI PDF NEAC"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/NEAC_Signed_Soft_v1.6.rar"
exit /b 0

:item_42
set "ITEM_SLUG=khobac"
set "ITEM_NAME=Tool ky kho bac nha nuoc 2.0"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/SignatureAppXp_Setup_2.0.rar"
exit /b 0

:item_43
set "ITEM_SLUG=vnpt-cams"
set "ITEM_NAME=PLUGIN GIA HAN + CAP MOI"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/VNPT_CAMS_Plugin_Setup.rar"
exit /b 0

:item_44
set "ITEM_SLUG=vnpt-hoadon"
set "ITEM_NAME=PLUGIN HOA DON + KI HOP DONG + DVC"
set "ITEM_URL1=https://smartca.vnpt.vn/download/VNPT-CA%%20Plugin_Office_Setup.exe"
exit /b 0

:item_45
set "ITEM_SLUG=vnpt-v8"
set "ITEM_NAME=TOKEN ADMIN V8"
set "ITEM_URL1=https://chukysoca.com/wp-content/uploads/2026/07/vnpt-ca_mgr_ADMIN_v8.rar"
exit /b 0

