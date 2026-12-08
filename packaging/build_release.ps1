[CmdletBinding()]
param(
    [ValidateSet("all", "windows", "macos")]
    [string]$Target = "all",
    [string]$Version = "1.0.0",
    [string]$GodotExe = "",
    [string]$TemplatesZip = "",
    [switch]$SkipImport,
    [switch]$SkipTemplatesDownload,
    [switch]$InstallInnoSetup,
    [switch]$CheckOnly
)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$DistRoot = Join-Path $ProjectRoot "dist"
$WinStage = Join-Path $DistRoot "windows\SoloKing-Windows-x64"
$MacOutDir = Join-Path $DistRoot "macos"
$TemplateVer = "4.7.2.stable"
$TemplateTag = "4.7.2-stable"
$TemplateUrl = "https://github.com/godotengine/godot-builds/releases/download/$TemplateTag/Godot_v$TemplateTag`_export_templates.tpz"

function Find-GodotConsole {
    param([string]$ExplicitPath)
    if ($ExplicitPath -and (Test-Path $ExplicitPath)) { return (Resolve-Path $ExplicitPath).Path }
    if ($env:GODOT_BIN -and (Test-Path $env:GODOT_BIN)) { return (Resolve-Path $env:GODOT_BIN).Path }

    foreach ($cmdName in @("Godot_v4.7.2-stable_win64_console.exe", "Godot_v4.7.2-stable_win64.exe", "godot")) {
        $cmd = Get-Command $cmdName -ErrorAction SilentlyContinue
        if ($cmd -and $cmd.Source) { return $cmd.Source }
    }

    $wingetConsole = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages" -Filter "Godot_v4.7.2*console.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($wingetConsole) { return $wingetConsole.FullName }

    $appsWin = "$env:LOCALAPPDATA\Microsoft\WindowsApps\Godot_v4.7.2-stable_win64.exe"
    if (Test-Path $appsWin) { return $appsWin }

    throw "未找到 Godot 4.7.2 可执行文件。请安装 Godot 4.7.2 或通过 -GodotExe / GODOT_BIN 指定路径。"
}

function Find-InnoSetup {
    $cmd = Get-Command "ISCC.exe" -ErrorAction SilentlyContinue
    if ($cmd -and $cmd.Source) { return $cmd.Source }
    $candidates = @(
        "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe",
        "$env:ProgramFiles\Inno Setup 6\ISCC.exe",
        "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe"
    )
    foreach ($p in $candidates) {
        if ($p -and (Test-Path $p)) { return $p }
    }
    return ""
}

function Ensure-ExportTemplates {
    param([bool]$NeedWin, [bool]$NeedMac)
    $tplDir = Join-Path $env:APPDATA "Godot\export_templates\$TemplateVer"
    $localTplDir = Join-Path $ProjectRoot "export_templates\$TemplateVer"
    New-Item -ItemType Directory -Force -Path $tplDir | Out-Null

    if (Test-Path $localTplDir) {
        Get-ChildItem $localTplDir -File | ForEach-Object {
            $dst = Join-Path $tplDir $_.Name
            if (-not (Test-Path $dst)) { Copy-Item $_.FullName $dst -Force }
        }
    }

    $required = New-Object System.Collections.Generic.List[string]
    if ($NeedWin) {
        $required.Add("windows_release_x86_64.exe")
        $required.Add("windows_debug_x86_64.exe")
    }
    if ($NeedMac) {
        $required.Add("macos.zip")
    }

    $missing = @($required | Where-Object { -not (Test-Path (Join-Path $tplDir $_)) })
    if ($missing.Count -eq 0) {
        Write-Host "[OK] 导出模板就绪: $tplDir" -ForegroundColor Green
        return
    }

    if ($SkipTemplatesDownload) {
        throw "缺少 Godot $TemplateVer 导出模板 ($($missing -join ', '))。预期路径: $tplDir"
    }

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $tpzFile = $TemplatesZip
    $cleanupTpz = $false
    if (-not $tpzFile -or -not (Test-Path $tpzFile)) {
        $tpzFile = Join-Path $env:TEMP "Godot_v$TemplateTag`_export_templates.tpz"
        Write-Host "[INFO] 正在下载 Godot $TemplateVer 官方导出模板 (.tpz)..." -ForegroundColor Cyan
        Write-Host "       $TemplateUrl"
        try {
            $ProgressPreference = 'SilentlyContinue'
            Invoke-WebRequest -Uri $TemplateUrl -OutFile $tpzFile -UseBasicParsing
            $cleanupTpz = $true
        } catch {
            throw "自动下载导出模板失败: $_`n可手动在浏览器下载 $TemplateUrl 后通过 -TemplatesZip 参数传入。"
        }
    }

    Write-Host "[INFO] 正在解压所需模板到: $tplDir" -ForegroundColor Cyan
    $zip = [System.IO.Compression.ZipFile]::OpenRead($tpzFile)
    try {
        foreach ($entry in $zip.Entries) {
            if ($entry.FullName -match '^templates/(.+)$' -and $entry.Name) {
                $name = $Matches[1]
                if ($required.Contains($name) -or $name -eq "version.txt") {
                    $outPath = Join-Path $tplDir $name
                    $stream = $entry.Open()
                    $fs = [System.IO.File]::Create($outPath)
                    try { $stream.CopyTo($fs) } finally { $fs.Dispose(); $stream.Dispose() }
                }
            }
        }
    } finally {
        $zip.Dispose()
        if ($cleanupTpz -and (Test-Path $tpzFile)) { Remove-Item $tpzFile -Force -ErrorAction SilentlyContinue }
    }

    $stillMissing = @($required | Where-Object { -not (Test-Path (Join-Path $tplDir $_)) })
    if ($stillMissing.Count -gt 0) {
        throw "导出模板解压后仍缺少: $($stillMissing -join ', ')"
    }
    Write-Host "[OK] 导出模板安装完成。" -ForegroundColor Green
}

$needWin = ($Target -eq "all" -or $Target -eq "windows")
$needMac = ($Target -eq "all" -or $Target -eq "macos")

$godot = Find-GodotConsole -ExplicitPath $GodotExe
Write-Host "========================================" -ForegroundColor Yellow
Write-Host "  王者三国 SoloKing 一键跨平台打包脚本" -ForegroundColor Yellow
Write-Host "  Target=$Target  Version=$Version"
Write-Host "  Godot =$godot"
Write-Host "========================================" -ForegroundColor Yellow

if ($CheckOnly) {
    $isccPath = Find-InnoSetup
    $innoLabel = if ($isccPath) { $isccPath } else { "未安装(将导出绿色单文件EXE+ZIP)" }
    Write-Host "[CHECK] Godot OK | InnoSetup=$innoLabel"
    exit 0
}

Ensure-ExportTemplates -NeedWin $needWin -NeedMac $needMac

if (-not $SkipImport) {
    Write-Host "`n[STEP 1] 预导入项目资源 (--headless --import)..." -ForegroundColor Cyan
    & $godot --headless --path $ProjectRoot --import --quit
    if ($LASTEXITCODE -ne 0) { throw "Godot 资源导入失败 (Exit=$LASTEXITCODE)" }
}

if ($needWin) {
    Write-Host "`n[STEP 2] 导出 Windows x64 安装包..." -ForegroundColor Cyan
    New-Item -ItemType Directory -Force -Path $WinStage | Out-Null
    $winExe = Join-Path $WinStage "SoloKing.exe"
    & $godot --headless --path $ProjectRoot --export-release "Windows Desktop" $winExe
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $winExe)) {
        throw "Windows 导出失败 (Exit=$LASTEXITCODE)"
    }

    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    $winReadme = @"
王者三国 SoloKing (Windows x64) v$Version
========================================
1. 直接双击 SoloKing.exe 即可开始游戏（单文件免安装，完整内嵌资源与 3D 模型）。
2. 如替换高精度模型，可在 %APPDATA%\Godot\app_userdata\王者三国 SoloKing\models\ 下放入 .glb/.gltf。
   - heroes/   英雄模型 (liubei.glb / guanyu.glb / ...)
   - minions/  小兵模型 (melee.glb / ranged.glb / siege.glb / super.glb)
   - monsters/ 野怪模型 (blue_buff.glb / red_buff.glb / wolf.glb / boss_tyrant.glb ...)
   - plants/   植物模型 (pine.glb / bush.glb / lotus.glb / reed.glb / river_rock.glb)
   - map/      河道模型 (river.glb)
"@
    [System.IO.File]::WriteAllText((Join-Path $WinStage "使用说明.txt"), $winReadme, $utf8NoBom)

    $winShortcutBat = @'
@echo off
chcp 65001 >nul
powershell -NoProfile -Command "$ws=New-Object -ComObject WScript.Shell; $s=$ws.CreateShortcut([Environment]::GetFolderPath('Desktop') + '\王者三国 SoloKing.lnk'); $s.TargetPath='%~dp0SoloKing.exe'; $s.WorkingDirectory='%~dp0'; $s.Save()"
echo 已在桌面创建快捷方式！
pause
'@
    [System.IO.File]::WriteAllText((Join-Path $WinStage "创建桌面快捷方式.bat"), ($winShortcutBat -replace "\r?\n", "`r`n"), $utf8NoBom)

    $winZip = Join-Path $DistRoot "windows\SoloKing-Windows-x64-v$Version.zip"
    if (Test-Path $winZip) { Remove-Item $winZip -Force }
    Compress-Archive -Path (Join-Path $WinStage "*") -DestinationPath $winZip -CompressionLevel Optimal
    Write-Host "[OK] Windows 单文件绿色版: $winExe" -ForegroundColor Green
    Write-Host "[OK] Windows 便携压缩包:   $winZip" -ForegroundColor Green

    $iscc = Find-InnoSetup
    if (-not $iscc -and $InstallInnoSetup) {
        Write-Host "[INFO] 正在通过 winget 安装 Inno Setup 6..." -ForegroundColor Cyan
        winget install -e --id JRSoftware.InnoSetup --accept-package-agreements --accept-source-agreements
        $iscc = Find-InnoSetup
    }
    if ($iscc) {
        Write-Host "[INFO] 正在用 Inno Setup 生成向导安装程序 Setup.exe..." -ForegroundColor Cyan
        & $iscc "/DMyAppVersion=$Version" (Join-Path $PSScriptRoot "soloking_setup.iss")
        if ($LASTEXITCODE -ne 0) { throw "Inno Setup 打包失败 (Exit=$LASTEXITCODE)" }
        $setupExe = Join-Path $DistRoot "windows\SoloKing-Setup-x64.exe"
        Write-Host "[OK] Windows 安装向导程序: $setupExe" -ForegroundColor Green
    } else {
        Write-Host "[TIP] 未检测到 Inno Setup 6，已生成免安装单文件 SoloKing.exe 与便携包 ZIP。" -ForegroundColor DarkYellow
        Write-Host "      如需传统安装向导 Setup.exe，可追加参数 -InstallInnoSetup 或先安装 JRSoftware.InnoSetup。" -ForegroundColor DarkYellow
    }
}

if ($needMac) {
    Write-Host "`n[STEP 3] 导出 macOS Universal 安装包 (.app in .zip)..." -ForegroundColor Cyan
    New-Item -ItemType Directory -Force -Path $MacOutDir | Out-Null
    $macZip = Join-Path $MacOutDir "SoloKing-macOS-Universal-v$Version.zip"
    if (Test-Path $macZip) { Remove-Item $macZip -Force }
    & $godot --headless --path $ProjectRoot --export-release "macOS" $macZip
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $macZip)) {
        throw "macOS 导出失败 (Exit=$LASTEXITCODE)"
    }

    Copy-Item (Join-Path $PSScriptRoot "macOS_制作DMG与启动修复.command") (Join-Path $MacOutDir "macOS_制作DMG与启动修复.command") -Force
    $utf8NoBomMac = New-Object System.Text.UTF8Encoding($false)
    $macReadme = @"
王者三国 SoloKing (macOS Universal: Apple Silicon M系 + Intel) v$Version
========================================================================
1. 将 SoloKing-macOS-Universal-v$Version.zip 传到 Mac 上双击解压，即可得到应用本体（已由 Godot 内置 ad-hoc 签名）。
2. 如希望生成标准的带 /Applications 拖拽快捷方式的 .dmg 磁盘映像安装包，
   或首次下载遇到 Gatekeeper 提示，请把同目录的【macOS_制作DMG与启动修复.command】与压缩包一起放到 Mac 后双击执行即可自动解除隔离并生成 .dmg！
"@
    [System.IO.File]::WriteAllText((Join-Path $MacOutDir "macOS安装说明.txt"), $macReadme, $utf8NoBomMac)

    Write-Host "[OK] macOS Universal 包: $macZip" -ForegroundColor Green
}

Write-Host "`n================ 打包完成 ================" -ForegroundColor Green
Get-ChildItem $DistRoot -Recurse -File | Where-Object { $_.Extension -in @(".exe", ".zip", ".dmg") } | ForEach-Object {
    $mb = [Math]::Round($_.Length / 1MB, 2)
    Write-Host ("  - {0} ({1} MB)" -f $_.FullName, $mb)
}
