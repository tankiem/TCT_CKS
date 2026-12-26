<#
.SYNOPSIS
    Cài đặt nhanh riêng lẻ 1 hoặc nhiều plugin từ catalog.json của tankiem/TCT_CKS.
    Tự động cài ngầm (silent) và tự động mở chương trình sau khi cài xong.
.EXAMPLE
    # Cài 1 phần mềm (tự silent + tự mở sau khi cài):
    .\install.ps1 -App esigner
    # Cài nhiều phần mềm cùng lúc:
    .\install.ps1 -App esigner, htkk, vnpt-hoadon
    # Không tự mở chương trình sau khi cài:
    .\install.ps1 -App esigner -NoLaunch
    # Xem danh sách mã phần mềm:
    .\install.ps1 -List
    # Chạy 1 dòng từ PowerShell (Admin):
    & ([scriptblock]::Create((irm https://raw.githubusercontent.com/tankiem/TCT_CKS/main/install.ps1))) -App esigner,htkk
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [string[]]$App,
    [switch]$List,
    [switch]$Force,
    [switch]$NoClean,
    [switch]$NoLaunch
)

$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$ScriptVersion = "1.1.0"
$CatalogUrls = @(
    "https://raw.githubusercontent.com/tankiem/TCT_CKS/main/catalog.json",
    "https://cdn.jsdelivr.net/gh/tankiem/TCT_CKS@main/catalog.json"
)
$WorkRoot = Join-Path $env:TEMP "TTCA_QuickInstall"
$AppsRoot = Join-Path $env:LOCALAPPDATA "TTCA_Apps"
$SuccessCodes = @(0, 3010, 1641)
$CancelCodes = @(1602, 1223)
$NonRetryHttpCodes = @(400, 401, 403, 404, 410, 451)
$ExcludeLaunchPattern = "uninstall|unins0|remove|readme|huong.?dan|manual|guide|help|website|gioi.?thieu|changelog|license|update|updater|vcredist|dotnetfx|helper\.exe|setup\.exe|install"

function Remove-Diacritics {
    param([string]$Text)
    if ([string]::IsNullOrWhiteSpace($Text)) { return "" }
    $norm = $Text.Normalize([System.Text.NormalizationForm]::FormD)
    $sb = New-Object System.Text.StringBuilder
    foreach ($ch in $norm.ToCharArray()) {
        $cat = [System.Globalization.CharUnicodeInfo]::GetUnicodeCategory($ch)
        if ($cat -ne [System.Globalization.UnicodeCategory]::NonSpacingMark) {
            [void]$sb.Append($ch)
        }
    }
    return $sb.ToString().ToLowerInvariant().Replace("đ", "d")
}

function ConvertTo-Slug {
    param([string]$Text)
    $clean = Remove-Diacritics $Text
    $clean = [regex]::Replace($clean, "[^a-z0-9]+", "-")
    return $clean.Trim("-")
}

function Get-PackageSlug {
    param(
        [string]$Category,
        [string]$Name,
        [hashtable]$UsedSlugs
    )
    $catNorm = Remove-Diacritics $Category
    $nameNorm = Remove-Diacritics $Name

    $candidate = $null
    if ($nameNorm -match "^esigner\b") { $candidate = "esigner" }
    elseif ($nameNorm -match "^htkk\b") { $candidate = "htkk" }
    elseif ($nameNorm -match "^itaxviewer\b") { $candidate = "itaxviewer" }
    elseif ($nameNorm -match "^ct\s*signing\s*hub") { $candidate = "ctsigninghub" }
    elseif ($nameNorm -match "^java\s*hai\s*quan") { $candidate = "java-haiquan" }
    elseif ($nameNorm -match "^ky\s*file\s*xml\s*offline") { $candidate = "ky-xml-offline" }
    elseif ($nameNorm -match "^hq\s*lsdl") { $candidate = "hq-lsdl" }
    elseif ($nameNorm -match "^ki\s*pdf\s*dvc") { $candidate = "ki-pdf-dvc" }
    elseif ($nameNorm -match "^ultraviewer\b") { $candidate = "ultraviewer" }
    elseif ($nameNorm -match "^foxit\b") { $candidate = "foxit" }
    elseif ($nameNorm -match "java\s*plug-?in\s*(\d+u\d+)") { $candidate = "java-" + $Matches[1] }
    elseif ($nameNorm -match "^firefox\s*(\d+)") { $candidate = "firefox-" + $Matches[1] }
    elseif ($nameNorm -match "^coc\s*coc\s*(\d+)") { $candidate = "coccoc-" + $Matches[1] }
    elseif ($nameNorm -match "sfive") { $candidate = "sfive" }
    elseif ($nameNorm -match "neac") { $candidate = "pdf-neac" }
    elseif ($nameNorm -match "kho\s*bac") { $candidate = "khobac" }
    elseif ($nameNorm -match "cyber\s*sign") { $candidate = "cybersign" }
    elseif ($nameNorm -match "fast\s*token") { $candidate = "fast-token" }
    elseif ($catNorm -match "vina-ca") {
        if ($nameNorm -match "v(\d+)") { $candidate = "vina-v" + $Matches[1] }
        elseif ($nameNorm -match "smartvas|hoa\s*don") { $candidate = "vina-smartvas" }
        elseif ($nameNorm -match "gen") { $candidate = "vina-gen" }
    }
    elseif ($catNorm -match "easy-ca") {
        if ($nameNorm -match "update") { $candidate = "easy-token-update" }
        elseif ($nameNorm -match "token") { $candidate = "easy-token" }
        elseif ($nameNorm -match "hoa\s*don") { $candidate = "easy-hoadon" }
    }
    elseif ($catNorm -match "viettel-ca") {
        if ($nameNorm -match "v(\d+)") { $candidate = "viettel-v" + $Matches[1] }
        elseif ($nameNorm -match "bhxh") { $candidate = "viettel-bhxh" }
        elseif ($nameNorm -match "sinvoice|hoa\s*don") { $candidate = "viettel-sinvoice" }
        elseif ($nameNorm -match "gen") { $candidate = "viettel-gen" }
        elseif ($nameNorm -match "hop\s*dong") { $candidate = "viettel-hopdong" }
    }
    elseif ($catNorm -match "nc-ca") {
        if ($nameNorm -match "token") { $candidate = "ncca-token" }
    }
    elseif ($catNorm -match "fpt-ca") {
        if ($nameNorm -match "v(\d+)") { $candidate = "fpt-v" + $Matches[1] }
        elseif ($nameNorm -match "gia\s*han") { $candidate = "fpt-giahan" }
    }
    elseif ($catNorm -match "vin-ca") {
        if ($nameNorm -match "gen") { $candidate = "vinca-gen" }
        elseif ($nameNorm -match "token") { $candidate = "vinca-token" }
    }
    elseif ($catNorm -match "vnpt-ca") {
        if ($nameNorm -match "gia\s*han|cap\s*moi") { $candidate = "vnpt-cams" }
        elseif ($nameNorm -match "hoa\s*don|hop\s*dong|dvc") { $candidate = "vnpt-hoadon" }
        elseif ($nameNorm -match "v(\d+)|token") { $candidate = "vnpt-v8" }
    }

    if (-not $candidate) {
        $catPrefix = (ConvertTo-Slug $Category).Split("-")[0]
        $nameSlug = ConvertTo-Slug $Name
        if ($nameSlug -match [regex]::Escape($catPrefix)) {
            $candidate = $nameSlug
        } else {
            $candidate = "$catPrefix-$nameSlug"
        }
    }

    $final = $candidate
    $n = 2
    while ($UsedSlugs.ContainsKey($final)) {
        $final = "$candidate-$n"
        $n++
    }
    $UsedSlugs[$final] = $true
    return $final
}

function Test-IsAdmin {
    $principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Get-CatalogItems {
    $rawJson = $null
    $usedSource = $null

    foreach ($url in $CatalogUrls) {
        try {
            $prevProgress = $ProgressPreference
            $ProgressPreference = "SilentlyContinue"
            try {
                $resp = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 15 -Headers @{
                    "User-Agent"    = "Mozilla/5.0 TTCA-PS/$ScriptVersion"
                    "Cache-Control" = "no-cache"
                }
            } finally {
                $ProgressPreference = $prevProgress
            }
            $rawJson = $resp.Content
            $usedSource = $url
            break
        } catch {
            Write-Warning "Khong tai duoc catalog tu $url : $($_.Exception.Message)"
        }
    }

    if (-not $rawJson) {
        throw "Khong the tai catalog.json tu GitHub hoac CDN."
    }

    $data = $rawJson | ConvertFrom-Json
    $items = New-Object System.Collections.Generic.List[object]
    $usedSlugs = @{}
    $idx = 1

    foreach ($group in $data) {
        foreach ($item in $group.items) {
            $urls = New-Object System.Collections.Generic.List[string]
            if ($item.url) { [void]$urls.Add($item.url.Trim()) }
            if ($item.fallback_urls) {
                foreach ($fb in $item.fallback_urls) {
                    if ($fb -and -not $urls.Contains($fb.Trim())) { [void]$urls.Add($fb.Trim()) }
                }
            }
            if ($item.backup_url -and -not $urls.Contains($item.backup_url.Trim())) {
                [void]$urls.Add($item.backup_url.Trim())
            }

            $launchPaths = @()
            if ($item.launch_paths) {
                $launchPaths = @($item.launch_paths | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
            }

            $slug = Get-PackageSlug -Category $group.category -Name $item.name -UsedSlugs $usedSlugs
            [void]$items.Add([PSCustomObject]@{
                Index          = $idx
                Slug           = $slug
                Category       = $group.category
                Name           = $item.name
                Urls           = $urls.ToArray()
                Sha256         = $item.sha256
                Installer      = $item.installer
                SilentArgs     = $item.silent_args
                TimeoutSeconds = if ($item.timeout_seconds) { [int]$item.timeout_seconds } else { 900 }
                DetectName     = $item.detect_name
                Portable       = [bool]$item.portable
                NoLaunch       = [bool]$item.no_launch
                LaunchHint     = $item.launch_hint
                LaunchPaths    = $launchPaths
            })
            $idx++
        }
    }

    Write-Host "[Catalog] Nguon: $usedSource ($($items.Count) phan mem)" -ForegroundColor DarkGray
    return $items
}

function Show-CatalogList {
    param($Items)
    $currentCat = ""
    foreach ($it in $Items) {
        if ($it.Category -ne $currentCat) {
            $currentCat = $it.Category
            Write-Host ""
            Write-Host "=== $currentCat ===" -ForegroundColor Cyan
        }
        $fbTag = if ($it.Urls.Count -gt 1) { " [+$($it.Urls.Count - 1) du phong]" } else { "" }
        $pTag = if ($it.Portable) { " [portable]" } else { "" }
        Write-Host ("  {0,2}. {1,-20} | {2}{3}{4}" -f $it.Index, $it.Slug, $it.Name, $pTag, $fbTag)
    }
    Write-Host ""
}

function Test-PackageInstalled {
    param([string]$DetectName)
    if ([string]::IsNullOrWhiteSpace($DetectName)) { return $false }
    $needle = $DetectName.ToLowerInvariant()
    $roots = @(
        "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*"
    )
    foreach ($r in $roots) {
        try {
            $found = Get-ItemProperty -Path $r -ErrorAction SilentlyContinue |
                Where-Object { $_.DisplayName -and $_.DisplayName.ToLowerInvariant().Contains($needle) } |
                Select-Object -First 1
            if ($found) { return $true }
        } catch {}
    }
    if ($needle -eq "ctsigninghub") {
        if ((Test-Path "HKLM:\SOFTWARE\CTSigningHub") -or (Test-Path "HKCU:\SOFTWARE\CTSigningHub")) {
            return $true
        }
    }
    return $false
}

function Test-LooksLikeHtml {
    param([string]$Path)
    try {
        $fs = [System.IO.File]::OpenRead($Path)
        try {
            $buf = New-Object byte[] 256
            $read = $fs.Read($buf, 0, $buf.Length)
            $head = [System.Text.Encoding]::ASCII.GetString($buf, 0, $read).TrimStart().ToLowerInvariant()
            return ($head.StartsWith("<!doctype html") -or $head.StartsWith("<html"))
        } finally {
            $fs.Close()
        }
    } catch {
        return $false
    }
}

function Test-ValidZip {
    param([string]$Path)
    try {
        Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction SilentlyContinue
        $zip = [System.IO.Compression.ZipFile]::OpenRead($Path)
        $zip.Dispose()
        return $true
    } catch {
        return $false
    }
}

function Invoke-DownloadWithFallback {
    param(
        $Pkg,
        [string]$DestDir
    )
    New-Item -ItemType Directory -Path $DestDir -Force | Out-Null
    $errors = New-Object System.Collections.Generic.List[string]

    for ($uIdx = 0; $uIdx -lt $Pkg.Urls.Count; $uIdx++) {
        $url = $Pkg.Urls[$uIdx]
        $isFallback = ($uIdx -gt 0)
        if ($isFallback) {
            Write-Host "  [!] Link chinh loi, dang thu link du phong #$uIdx ..." -ForegroundColor Yellow
        }

        $uri = [System.Uri]$url
        $fileName = [System.Uri]::UnescapeDataString([System.IO.Path]::GetFileName($uri.AbsolutePath))
        if ([string]::IsNullOrWhiteSpace($fileName)) { $fileName = "$($Pkg.Slug).bin" }
        $fileName = [regex]::Replace($fileName, '[<>:"/\\|?*]', '_')
        $targetPath = Join-Path $DestDir $fileName
        $partPath = "$targetPath.part"

        $maxAttempts = 2
        for ($attempt = 1; $attempt -le $maxAttempts; $attempt++) {
            Remove-Item -Path $partPath -Force -ErrorAction SilentlyContinue
            try {
                $label = if ($isFallback) { "Du phong #$uIdx" } else { "Link chinh" }
                Write-Host "  [Tai] $label (lan $attempt): $url"
                $prevProgress = $ProgressPreference
                $ProgressPreference = "SilentlyContinue"
                try {
                    $resp = Invoke-WebRequest -Uri $url -OutFile $partPath -PassThru -UseBasicParsing -TimeoutSec 120 -Headers @{
                        "User-Agent" = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) TTCA-PS/$ScriptVersion"
                    }
                } finally {
                    $ProgressPreference = $prevProgress
                }

                $ctype = ""
                if ($resp.Headers["Content-Type"]) { $ctype = "$($resp.Headers['Content-Type'])".ToLowerInvariant() }
                if ($ctype.Contains("text/html") -or (Test-LooksLikeHtml $partPath)) {
                    throw "Server tra ve trang HTML (soft-404 hoac bi chan)"
                }

                $itemInfo = Get-Item $partPath
                if ($itemInfo.Length -le 0) {
                    throw "File tai ve rong (0 bytes)"
                }

                $claimedLen = 0L
                if ($resp.Headers["Content-Length"] -and [long]::TryParse("$($resp.Headers['Content-Length'])", [ref]$claimedLen)) {
                    if ($claimedLen -gt 0 -and $itemInfo.Length -ne $claimedLen) {
                        throw "Tai thieu du lieu ($($itemInfo.Length)/$claimedLen bytes)"
                    }
                }

                if ($targetPath.ToLowerInvariant().EndsWith(".zip") -and -not (Test-ValidZip $partPath)) {
                    throw "File ZIP tai ve bi hong"
                }

                if ($Pkg.Sha256) {
                    $actualHash = (Get-FileHash -Path $partPath -Algorithm SHA256).Hash.ToLowerInvariant()
                    if ($actualHash -ne $Pkg.Sha256.ToLowerInvariant()) {
                        throw "SHA256 khong khop"
                    }
                }

                Move-Item -Path $partPath -Destination $targetPath -Force
                Write-Host ("  [OK] Da tai xong: {0} ({1:N2} MB)" -f $fileName, ($itemInfo.Length / 1MB)) -ForegroundColor Green
                return $targetPath
            } catch {
                Remove-Item -Path $partPath -Force -ErrorAction SilentlyContinue
                $msg = $_.Exception.Message
                $statusCode = $null
                if ($_.Exception.Response -and $_.Exception.Response.StatusCode) {
                    $statusCode = [int]$_.Exception.Response.StatusCode
                    $msg = "HTTP $statusCode"
                }
                Write-Warning "  Loi tai ($url): $msg"

                $nonRetry = ($statusCode -and ($NonRetryHttpCodes -contains $statusCode)) -or
                            ($msg -match "HTML|SHA256|ZIP")
                if ($nonRetry -or $attempt -ge $maxAttempts) {
                    [void]$errors.Add("[#$($uIdx + 1)] $msg")
                    break
                }
                Start-Sleep -Seconds (2 * $attempt)
            }
        }
    }

    throw "Tai that bai ($($errors -join ' | '))"
}

function Find-Extractor {
    param([string]$Kind)
    if ($Kind -eq "7z") {
        $paths = @(
            "$env:ProgramFiles\7-Zip\7z.exe",
            "${env:ProgramFiles(x86)}\7-Zip\7z.exe"
        )
        foreach ($p in $paths) { if (Test-Path $p) { return $p } }
        $cmd = Get-Command 7z -ErrorAction SilentlyContinue
        if ($cmd) { return $cmd.Source }
    } elseif ($Kind -eq "winrar") {
        $paths = @(
            "$env:ProgramFiles\WinRAR\UnRAR.exe",
            "${env:ProgramFiles(x86)}\WinRAR\UnRAR.exe",
            "$env:ProgramFiles\WinRAR\WinRAR.exe",
            "${env:ProgramFiles(x86)}\WinRAR\WinRAR.exe"
        )
        foreach ($p in $paths) { if (Test-Path $p) { return $p } }
        $cmd = Get-Command unrar -ErrorAction SilentlyContinue
        if ($cmd) { return $cmd.Source }
    } elseif ($Kind -eq "tar") {
        $cmd = Get-Command tar -ErrorAction SilentlyContinue
        if ($cmd) { return $cmd.Source }
    }
    return $null
}

function Expand-PackageArchive {
    param(
        [string]$ArchivePath,
        [string]$ExtractDir
    )
    $ext = [System.IO.Path]::GetExtension($ArchivePath).ToLowerInvariant()
    if ($ext -ne ".zip" -and $ext -ne ".rar") {
        return (Split-Path $ArchivePath -Parent)
    }

    if (Test-Path $ExtractDir) { Remove-Item $ExtractDir -Recurse -Force }
    New-Item -ItemType Directory -Path $ExtractDir -Force | Out-Null

    if ($ext -eq ".zip") {
        try {
            Expand-Archive -Path $ArchivePath -DestinationPath $ExtractDir -Force
            return $ExtractDir
        } catch {
            Write-Warning "Expand-Archive loi, thu cong cu giai nen khac..."
        }
    }

    $seven = Find-Extractor "7z"
    if ($seven) {
        $p = Start-Process -FilePath $seven -ArgumentList @("x", $ArchivePath, "-o$ExtractDir", "-y") -Wait -PassThru -WindowStyle Hidden
        if ($p.ExitCode -eq 0) { return $ExtractDir }
    }

    $winrar = Find-Extractor "winrar"
    if ($winrar) {
        $p = Start-Process -FilePath $winrar -ArgumentList @("x", "-y", "-o+", $ArchivePath, "$ExtractDir\") -Wait -PassThru -WindowStyle Hidden
        if ($p.ExitCode -eq 0) { return $ExtractDir }
    }

    $tar = Find-Extractor "tar"
    if ($tar) {
        $p = Start-Process -FilePath $tar -ArgumentList @("-xf", $ArchivePath, "-C", $ExtractDir) -Wait -PassThru -WindowStyle Hidden
        if ($p.ExitCode -eq 0) { return $ExtractDir }
    }

    throw "Khong giai nen duoc file $ext. Hay cai 7-Zip hoac WinRAR."
}

function Get-InstallerScore {
    param([System.IO.FileInfo]$File)
    $n = $File.Name.ToLowerInvariant()
    $s = 0
    if ($File.Extension.ToLowerInvariant() -eq ".msi") { $s += 100 }
    if ($n.Contains("setup")) { $s += 70 }
    if ($n.Contains("install")) { $s += 60 }
    if ($n.Contains("installer")) { $s += 50 }
    if ($n.Contains("signed")) { $s += 20 }
    if ($n.Contains("update")) { $s += 10 }
    if ($n.Contains("uninstall") -or $n.Contains("remove")) { $s -= 200 }
    return $s
}

function Find-PackageInstaller {
    param(
        [string]$RootDir,
        [string]$HintName,
        [bool]$AllowJar = $false
    )
    $exts = if ($AllowJar) { @(".exe", ".msi", ".jar") } else { @(".exe", ".msi") }
    $candidates = Get-ChildItem -Path $RootDir -Recurse -File |
        Where-Object { $exts -contains $_.Extension.ToLowerInvariant() }
    if (-not $candidates) {
        throw "Khong tim thay file .exe/.msi sau khi giai nen."
    }

    if (-not [string]::IsNullOrWhiteSpace($HintName)) {
        $key = $HintName.ToLowerInvariant()
        $exact = $candidates | Where-Object { $_.Name.ToLowerInvariant() -eq $key }
        if ($exact) { return ($exact | Select-Object -First 1) }

        $matched = $candidates | Where-Object {
            $_.Name.ToLowerInvariant().Contains($key) -or $_.FullName.ToLowerInvariant().Contains($key)
        }
        if ($matched) {
            return ($matched | Sort-Object { Get-InstallerScore $_ } -Descending | Select-Object -First 1)
        }
    }

    return ($candidates | Sort-Object { Get-InstallerScore $_ } -Descending | Select-Object -First 1)
}

function Get-InstallerKind {
    param([string]$InstallerPath)
    if ($InstallerPath.ToLowerInvariant().EndsWith(".msi")) { return "msi" }
    try {
        $fs = [System.IO.File]::OpenRead($InstallerPath)
        try {
            $headLen = [Math]::Min($fs.Length, 8 * 1024 * 1024)
            $headBuf = New-Object byte[] $headLen
            $readHead = $fs.Read($headBuf, 0, $headLen)
            $text = [System.Text.Encoding]::ASCII.GetString($headBuf, 0, $readHead).ToLowerInvariant()
            if ($fs.Length -gt $headLen) {
                $tailLen = [int][Math]::Min($fs.Length - $headLen, 2 * 1024 * 1024)
                [void]$fs.Seek(-$tailLen, [System.IO.SeekOrigin]::End)
                $tailBuf = New-Object byte[] $tailLen
                $readTail = $fs.Read($tailBuf, 0, $tailLen)
                $text = $text + "`n" + [System.Text.Encoding]::ASCII.GetString($tailBuf, 0, $readTail).ToLowerInvariant()
            }

            if ($text.Contains("inno setup")) { return "inno" }
            if ($text.Contains("advanced installer") -or $text.Contains("caphyon") -or $text.Contains("lzmaextractor.dll")) { return "advinst" }
            if ($text.Contains("wixburn")) { return "wix" }
            if ($text.Contains("nullsoft")) { return "nsis" }
            if ($text.Contains("oracle corporation") -and ($text.Contains("jinstall.exe") -or $text.Contains("wrapper_jre") -or $text.Contains("jdk.exe"))) { return "java" }
            if ($text.Contains("coccocupdatesetup") -or $text.Contains("googleupdatesetup")) { return "omaha" }
            if ($text.Contains("7zs.sfx") -and ($text.Contains("firefox") -or $text.Contains("mozilla"))) { return "mozilla" }
            if ($text.Contains("installshield")) { return "installshield" }
        } finally {
            $fs.Close()
        }
    } catch {}
    return "unknown"
}

function Get-ShortcutDirs {
    $dirs = @(
        "$env:PUBLIC\Desktop",
        [Environment]::GetFolderPath("Desktop"),
        "$env:ProgramData\Microsoft\Windows\Start Menu\Programs",
        "$env:APPDATA\Microsoft\Windows\Start Menu\Programs"
    )
    return ($dirs | Where-Object { $_ -and (Test-Path $_) } | Select-Object -Unique)
}

function Get-ShortcutSnapshot {
    $snap = @{}
    foreach ($d in (Get-ShortcutDirs)) {
        try {
            Get-ChildItem -Path $d -Filter "*.lnk" -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object {
                $snap[$_.FullName] = $_.LastWriteTimeUtc.Ticks
            }
        } catch {}
    }
    return $snap
}

function Get-UninstallSnapshot {
    $snap = @{}
    $roots = @(
        "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*"
    )
    foreach ($r in $roots) {
        try {
            Get-ItemProperty -Path $r -ErrorAction SilentlyContinue | ForEach-Object {
                $key = $_.PSPath
                if ($key) {
                    $snap[$key] = "$($_.DisplayName)|$($_.InstallLocation)|$($_.DisplayIcon)"
                }
            }
        } catch {}
    }
    return $snap
}

function Find-JavaExe {
    $cmd = Get-Command javaw.exe -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $roots = @("${env:ProgramFiles(x86)}\Java", "$env:ProgramFiles\Java")
    foreach ($r in $roots) {
        if (Test-Path $r) {
            $found = Get-ChildItem -Path $r -Filter "javaw.exe" -Recurse -File -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($found) { return $found.FullName }
        }
    }
    return $null
}

function Start-DetachedTarget {
    param([string]$TargetPath)
    if ([string]::IsNullOrWhiteSpace($TargetPath) -or -not (Test-Path $TargetPath)) {
        return $false
    }
    try {
        $ext = [System.IO.Path]::GetExtension($TargetPath).ToLowerInvariant()
        $workDir = Split-Path $TargetPath -Parent
        if ($ext -eq ".jar") {
            $javaw = Find-JavaExe
            if ($javaw) {
                Start-Process -FilePath $javaw -ArgumentList @("-jar", "`"$TargetPath`"") -WorkingDirectory $workDir | Out-Null
                Write-Host "  [Mo app] Da khoi chay: $(Split-Path $TargetPath -Leaf)" -ForegroundColor Green
                return $true
            }
            Start-Process -FilePath "explorer.exe" -ArgumentList "`"$workDir`"" | Out-Null
            Write-Host "  [Mo thu muc] May chua co Java, da mo thu muc: $workDir" -ForegroundColor Yellow
            return $true
        }
        if ($ext -eq ".lnk") {
            Start-Process -FilePath $TargetPath | Out-Null
        } else {
            Start-Process -FilePath $TargetPath -WorkingDirectory $workDir | Out-Null
        }
        Write-Host "  [Mo app] Da khoi chay: $(Split-Path $TargetPath -Leaf)" -ForegroundColor Green
        return $true
    } catch {
        Write-Warning "  Khong the tu mo '$TargetPath': $($_.Exception.Message)"
        return $false
    }
}

function Get-ShortcutScore {
    param(
        [string]$LnkPath,
        [string[]]$Keywords,
        $Shell
    )
    $base = [System.IO.Path]::GetFileNameWithoutExtension($LnkPath).ToLowerInvariant()
    if ($base -match $ExcludeLaunchPattern) { return -1000 }
    if ($LnkPath.ToLowerInvariant() -match "\\startup\\|\\administrative tools\\") { return -500 }

    $target = ""
    if ($Shell) {
        try {
            $sc = $Shell.CreateShortcut($LnkPath)
            $target = "$($sc.TargetPath)"
        } catch {}
    }
    if ($target) {
        $tLeaf = (Split-Path $target -Leaf).ToLowerInvariant()
        if ($tLeaf -match $ExcludeLaunchPattern) { return -1000 }
        if ($target.ToLowerInvariant().EndsWith(".url") -or $target.ToLowerInvariant().EndsWith(".chm") -or $target.ToLowerInvariant().EndsWith(".pdf") -or $target.ToLowerInvariant().EndsWith(".txt")) {
            return -1000
        }
    }

    $score = 0
    if ($LnkPath.ToLowerInvariant() -match "\\desktop\\") { $score += 50 }
    if ($target -and (Test-Path $target) -and $target.ToLowerInvariant().EndsWith(".exe")) { $score += 30 }

    $normBase = Remove-Diacritics $base
    foreach ($kw in $Keywords) {
        if (-not [string]::IsNullOrWhiteSpace($kw)) {
            $kNorm = Remove-Diacritics $kw
            if ($kNorm.Length -ge 2 -and $normBase.Contains($kNorm)) {
                $score += 40
            }
        }
    }
    return $score
}

function Find-MainExeInDir {
    param(
        [string]$Dir,
        [string[]]$Keywords
    )
    if ([string]::IsNullOrWhiteSpace($Dir) -or -not (Test-Path $Dir)) { return $null }
    $exes = Get-ChildItem -Path $Dir -Filter "*.exe" -File -ErrorAction SilentlyContinue |
        Where-Object { $_.Name.ToLowerInvariant() -notmatch $ExcludeLaunchPattern }
    if (-not $exes) {
        $exes = Get-ChildItem -Path $Dir -Filter "*.exe" -Recurse -File -ErrorAction SilentlyContinue |
            Where-Object { $_.Name.ToLowerInvariant() -notmatch $ExcludeLaunchPattern } |
            Select-Object -First 20
    }
    if (-not $exes) { return $null }

    $best = $null
    $bestScore = -1
    foreach ($f in $exes) {
        $s = 10
        $nNorm = Remove-Diacritics ([System.IO.Path]::GetFileNameWithoutExtension($f.Name))
        foreach ($kw in $Keywords) {
            if (-not [string]::IsNullOrWhiteSpace($kw)) {
                $kNorm = Remove-Diacritics $kw
                if ($kNorm.Length -ge 2 -and $nNorm.Contains($kNorm)) { $s += 50 }
            }
        }
        if ($s -gt $bestScore) {
            $bestScore = $s
            $best = $f.FullName
        }
    }
    return $best
}

function Invoke-AutoLaunch {
    param(
        $Pkg,
        [hashtable]$BeforeLinks,
        [hashtable]$BeforeReg
    )
    if ($NoLaunch -or $Pkg.NoLaunch) {
        if ($Pkg.NoLaunch) {
            Write-Host "  [Thong tin] Goi thu vien/runtime nen khong can mo giao dien." -ForegroundColor DarkGray
        }
        return
    }

    # Tier 1: Explicit launch paths from catalog.json
    if ($Pkg.LaunchPaths -and $Pkg.LaunchPaths.Count -gt 0) {
        foreach ($rawPath in $Pkg.LaunchPaths) {
            $expanded = [Environment]::ExpandEnvironmentVariables($rawPath)
            if (Test-Path $expanded) {
                if (Start-DetachedTarget $expanded) { return }
            }
        }
    }

    $keywords = @($Pkg.LaunchHint, $Pkg.DetectName, $Pkg.Slug, $Pkg.Name) | Where-Object { -not [string]::IsNullOrWhiteSpace($_) }
    $shell = $null
    try { $shell = New-Object -ComObject WScript.Shell } catch {}

    # Tier 2: Newly created or modified Desktop / Start Menu shortcuts
    if ($BeforeLinks) {
        $afterLinks = Get-ShortcutSnapshot
        $changed = @()
        foreach ($path in $afterLinks.Keys) {
            if (-not $BeforeLinks.ContainsKey($path) -or $BeforeLinks[$path] -ne $afterLinks[$path]) {
                $changed += $path
            }
        }
        if ($changed.Count -gt 0) {
            $ranked = $changed | ForEach-Object {
                [PSCustomObject]@{ Path = $_; Score = (Get-ShortcutScore -LnkPath $_ -Keywords $keywords -Shell $shell) }
            } | Where-Object { $_.Score -ge 0 } | Sort-Object Score -Descending
            foreach ($cand in $ranked) {
                if (Start-DetachedTarget $cand.Path) { return }
            }
        }
    }

    # Tier 3: Newly added/updated Registry Uninstall entries (DisplayIcon / InstallLocation)
    if ($BeforeReg) {
        $afterReg = Get-UninstallSnapshot
        foreach ($key in $afterReg.Keys) {
            if ($BeforeReg.ContainsKey($key) -and $BeforeReg[$key] -eq $afterReg[$key]) { continue }
            $parts = $afterReg[$key] -split "\|", 3
            $dispName = $parts[0]
            $instLoc = ($parts[1] -replace '"', '').Trim()
            $dispIcon = ($parts[2] -replace '"', '').Trim()
            if ($dispIcon -match ",\s*-?\d+$") {
                $dispIcon = ($dispIcon -replace ",\s*-?\d+$", "").Trim()
            }
            if ($dispIcon -and $dispIcon.ToLowerInvariant().EndsWith(".exe") -and (Test-Path $dispIcon)) {
                if ((Split-Path $dispIcon -Leaf).ToLowerInvariant() -notmatch $ExcludeLaunchPattern) {
                    if (Start-DetachedTarget $dispIcon) { return }
                }
            }
            if ($instLoc -and (Test-Path $instLoc)) {
                $exe = Find-MainExeInDir -Dir $instLoc -Keywords @($Pkg.LaunchHint, $dispName, $Pkg.Slug)
                if ($exe -and (Start-DetachedTarget $exe)) { return }
            }
        }
    }

    # Tier 4: Search existing shortcuts matching LaunchHint / DetectName
    $matchHints = @($Pkg.LaunchHint, $Pkg.DetectName) | Where-Object { -not [string]::IsNullOrWhiteSpace($_) }
    if ($matchHints.Count -gt 0) {
        $allLnks = (Get-ShortcutSnapshot).Keys
        $matched = @()
        foreach ($lnk in $allLnks) {
            $bNorm = Remove-Diacritics ([System.IO.Path]::GetFileNameWithoutExtension($lnk))
            foreach ($h in $matchHints) {
                $hNorm = Remove-Diacritics $h
                if ($hNorm.Length -ge 2 -and $bNorm.Contains($hNorm)) {
                    $sc = Get-ShortcutScore -LnkPath $lnk -Keywords $matchHints -Shell $shell
                    if ($sc -ge 0) {
                        $matched += [PSCustomObject]@{ Path = $lnk; Score = $sc }
                    }
                    break
                }
            }
        }
        if ($matched.Count -gt 0) {
            $top = $matched | Sort-Object Score -Descending | Select-Object -First 1
            if (Start-DetachedTarget $top.Path) { return }
        }
    }

    Write-Host "  [Luu y] Da cai xong nhung chua tu dong tim duoc file mo ung dung (co the la plugin chay nen)." -ForegroundColor Yellow
}

function Install-SinglePackage {
    param($Pkg)
    Write-Host ""
    Write-Host "=====================================================" -ForegroundColor Cyan
    Write-Host "  $($Pkg.Name)  [$($Pkg.Slug)]" -ForegroundColor Cyan
    Write-Host "=====================================================" -ForegroundColor Cyan

    if (-not $Force -and (Test-PackageInstalled $Pkg.DetectName)) {
        Write-Host "  [BO QUA] Phan mem da duoc cai san tren may." -ForegroundColor Green
        Invoke-AutoLaunch -Pkg $Pkg -BeforeLinks $null -BeforeReg $null
        return $true
    }

    $pkgDir = Join-Path $WorkRoot $Pkg.Slug
    $dlDir = Join-Path $pkgDir "dl"
    $exDir = Join-Path $pkgDir "ex"

    try {
        $downloaded = Invoke-DownloadWithFallback -Pkg $Pkg -DestDir $dlDir

        $ext = [System.IO.Path]::GetExtension($downloaded).ToLowerInvariant()
        if ($ext -eq ".zip" -or $ext -eq ".rar") {
            Write-Host "  [Giai nen] Dang giai nen $ext ..."
            $extracted = Expand-PackageArchive -ArchivePath $downloaded -ExtractDir $exDir
            $installerFile = Find-PackageInstaller -RootDir $extracted -HintName $Pkg.Installer -AllowJar $Pkg.Portable
            $installerPath = $installerFile.FullName
        } else {
            $installerPath = $downloaded
        }

        # Portable package: copy to persistent %LOCALAPPDATA%\TTCA_Apps\<slug> and launch directly
        if ($Pkg.Portable) {
            $srcDir = Split-Path $installerPath -Parent
            $targetFileName = Split-Path $installerPath -Leaf
            $destAppDir = Join-Path $AppsRoot $Pkg.Slug
            New-Item -ItemType Directory -Path $destAppDir -Force | Out-Null
            try {
                Copy-Item -Path (Join-Path $srcDir "*") -Destination $destAppDir -Recurse -Force
            } catch {
                Write-Warning "  Mot so file dang duoc su dung, giu nguyen ban hien co: $($_.Exception.Message)"
            }
            $persistedTarget = Join-Path $destAppDir $targetFileName
            Write-Host "  [THANH CONG] Da luu ban portable tai: $destAppDir" -ForegroundColor Green
            if (-not $NoLaunch -and -not $Pkg.NoLaunch) {
                [void](Start-DetachedTarget $persistedTarget)
            }
            return $true
        }

        $isMsi = $installerPath.ToLowerInvariant().EndsWith(".msi")
        $mode = "interactive"
        $argList = @()

        if ($null -ne $Pkg.SilentArgs -and $Pkg.SilentArgs.Count -gt 0) {
            $mode = "explicit"
            $argList = @($Pkg.SilentArgs)
        } else {
            $kind = Get-InstallerKind $installerPath
            switch ($kind) {
                "msi"           { $mode = "inferred"; $argList = @("/qn", "/norestart") }
                "inno"          { $mode = "inferred"; $argList = @("/VERYSILENT", "/SUPPRESSMSGBOXES", "/NORESTART", "/SP-") }
                "advinst"       { $mode = "inferred"; $argList = @("/exenoui", "/qn", "/norestart") }
                "nsis"          { $mode = "inferred"; $argList = @("/S") }
                "wix"           { $mode = "inferred"; $argList = @("/quiet", "/norestart") }
                "java"          { $mode = "inferred"; $argList = @("/s") }
                "mozilla"       { $mode = "inferred"; $argList = @("-ms") }
                "omaha"         { $mode = "inferred"; $argList = @("/silent", "/install") }
                "installshield" { $mode = "inferred"; $argList = @("/s", '/v"/qn /norestart"') }
                default         { $mode = "interactive"; $argList = @() }
            }
        }

        $beforeLinks = Get-ShortcutSnapshot
        $beforeReg = Get-UninstallSnapshot

        Write-Host "  [Cai dat] File: $(Split-Path $installerPath -Leaf) (mode=$mode, args=$($argList -join ' '))"
        if ($isMsi) {
            $msiArgs = @("/i", "`"$installerPath`"") + $argList
            $proc = Start-Process -FilePath "msiexec.exe" -ArgumentList $msiArgs -WorkingDirectory (Split-Path $installerPath -Parent) -Wait -PassThru
        } elseif ($argList.Count -gt 0) {
            $proc = Start-Process -FilePath $installerPath -ArgumentList $argList -WorkingDirectory (Split-Path $installerPath -Parent) -Wait -PassThru
        } else {
            $proc = Start-Process -FilePath $installerPath -WorkingDirectory (Split-Path $installerPath -Parent) -Wait -PassThru
        }

        $rc = $proc.ExitCode
        if ($SuccessCodes -contains $rc) {
            Write-Host "  [THANH CONG] Da cai xong $($Pkg.Name) (rc=$rc)" -ForegroundColor Green
            Start-Sleep -Milliseconds 1200
            Invoke-AutoLaunch -Pkg $Pkg -BeforeLinks $beforeLinks -BeforeReg $beforeReg
            return $true
        }
        if ($CancelCodes -contains $rc) {
            Write-Warning "  [DA HUY] Nguoi dung huy cai dat (rc=$rc)"
            return $false
        }

        if ($argList.Count -gt 0) {
            Write-Warning "  Cai ngam tra ve ma loi $rc -> dang mo bo cai thu cong..."
            if ($isMsi) {
                $proc2 = Start-Process -FilePath "msiexec.exe" -ArgumentList @("/i", "`"$installerPath`"") -Wait -PassThru
            } else {
                $proc2 = Start-Process -FilePath $installerPath -WorkingDirectory (Split-Path $installerPath -Parent) -Wait -PassThru
            }
            if ($SuccessCodes -contains $proc2.ExitCode) {
                Write-Host "  [THANH CONG] Hoan tat cai dat $($Pkg.Name)." -ForegroundColor Green
                Start-Sleep -Milliseconds 1200
                Invoke-AutoLaunch -Pkg $Pkg -BeforeLinks $beforeLinks -BeforeReg $beforeReg
                return $true
            }
            throw "Bo cai tra ve ma loi $($proc2.ExitCode)"
        }

        throw "Bo cai tra ve ma loi $rc"
    } catch {
        Write-Host "  [LOI] $($Pkg.Name): $($_.Exception.Message)" -ForegroundColor Red
        return $false
    } finally {
        if (-not $NoClean -and (Test-Path $pkgDir)) {
            Remove-Item -Path $pkgDir -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

function Resolve-RequestedPackages {
    param(
        [string[]]$Queries,
        $AllItems
    )
    $selected = New-Object System.Collections.Generic.List[object]
    $seen = @{}

    $tokens = New-Object System.Collections.Generic.List[string]
    foreach ($q in $Queries) {
        if ([string]::IsNullOrWhiteSpace($q)) { continue }
        foreach ($part in ($q -split ",")) {
            $t = $part.Trim()
            if ($t) { [void]$tokens.Add($t) }
        }
    }

    foreach ($token in $tokens) {
        $matched = $null
        if ($token -match "^\d+$") {
            $num = [int]$token
            $matched = $AllItems | Where-Object { $_.Index -eq $num } | Select-Object -First 1
        }
        if (-not $matched) {
            $slugKey = $token.ToLowerInvariant()
            $matched = $AllItems | Where-Object { $_.Slug -eq $slugKey } | Select-Object -First 1
        }
        if (-not $matched) {
            $norm = Remove-Diacritics $token
            $partial = @($AllItems | Where-Object {
                (Remove-Diacritics $_.Name).Contains($norm) -or $_.Slug.Contains($norm)
            })
            if ($partial.Count -eq 1) {
                $matched = $partial[0]
            } elseif ($partial.Count -gt 1) {
                Write-Warning "Tu khoa '$token' khop $($partial.Count) phan mem: $(($partial | ForEach-Object { $_.Slug }) -join ', '). Hay nhap chinh xac ma slug."
                continue
            }
        }

        if ($matched) {
            if (-not $seen.ContainsKey($matched.Slug)) {
                $seen[$matched.Slug] = $true
                [void]$selected.Add($matched)
            }
        } else {
            Write-Warning "Khong tim thay phan mem khop voi: '$token' (chay -List de xem danh sach ma)."
        }
    }

    return $selected
}

# ================= MAIN =================
$allItems = Get-CatalogItems

if ($List) {
    Show-CatalogList $allItems
    exit 0
}

if (-not (Test-IsAdmin)) {
    if ($PSCommandPath -and (Test-Path $PSCommandPath)) {
        Write-Host "Dang xin quyen Administrator (UAC)..." -ForegroundColor Yellow
        $reArgs = @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", "`"$PSCommandPath`"")
        if ($App) { $reArgs += @("-App", (($App -join ","))) }
        if ($Force) { $reArgs += "-Force" }
        if ($NoClean) { $reArgs += "-NoClean" }
        if ($NoLaunch) { $reArgs += "-NoLaunch" }
        Start-Process -FilePath "powershell.exe" -ArgumentList $reArgs -Verb RunAs
        exit 0
    } else {
        Write-Warning "Ban dang chay khong co quyen Administrator. Mot so bo cai se hien UAC hoac that bai; khuyen nghi mo PowerShell (Run as Administrator)."
    }
}

if (-not $App -or $App.Count -eq 0) {
    Show-CatalogList $allItems
    $inputStr = Read-Host "Nhap ma slug hoac so thu tu can cai (vd: esigner,htkk hoac 2,7)"
    if ([string]::IsNullOrWhiteSpace($inputStr)) { exit 0 }
    $App = @($inputStr)
}

$targets = Resolve-RequestedPackages -Queries $App -AllItems $allItems
if ($targets.Count -eq 0) {
    Write-Host "Khong co phan mem hop le nao duoc chon." -ForegroundColor Red
    exit 1
}

$okCount = 0
$failCount = 0
foreach ($pkg in $targets) {
    if (Install-SinglePackage -Pkg $pkg) {
        $okCount++
    } else {
        $failCount++
    }
}

Write-Host ""
Write-Host "=====================================================" -ForegroundColor Cyan
Write-Host "  HOAN TAT | Thanh cong: $okCount | Loi/Huy: $failCount" -ForegroundColor Cyan
Write-Host "=====================================================" -ForegroundColor Cyan

if ($failCount -gt 0) { exit 1 }
exit 0
