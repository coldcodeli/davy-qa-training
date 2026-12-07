<#
.SYNOPSIS
  Lenovo PA x Davy AI — 一鍵實機錄影＋智慧快轉剪輯工具（含 P06 實機截圖）
.DESCRIPTION
  1. 自動偵測本機 ffmpeg（優先使用已快取的 imageio-ffmpeg）
  2. 以 DPI-Aware 模式將 Davy Desktop 排在左側錄影區、本控制視窗排在右側（絕不遮擋入鏡）
  3. 引導拍攝 P06「Settings 綠燈」實機截圖 -> assets\screenshots\desktop-level2-real.png
  4. 引導錄製 P04 雙步驟 ADO 實機 Demo（Prompt 自動複製到剪貼簿）
  5. 錄完自動將兩段 AI 思考等待區間快轉（約 5x），輸出約 25-35 秒 MP4 -> training\assets\demo-ado.mp4
#>

param(
    [switch]$ReEditOnly
)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

# ================= PATHS =================
$ToolsDir   = Split-Path -Parent $MyInvocation.MyCommand.Path
$TrainDir   = Split-Path -Parent $ToolsDir
$RootDir    = Split-Path -Parent $TrainDir
$AssetsDir  = Join-Path $TrainDir "assets"
$RawDir     = Join-Path $ToolsDir "raw"
$ShotDir    = Join-Path $RootDir "assets\screenshots"

New-Item -ItemType Directory -Force -Path $AssetsDir | Out-Null
New-Item -ItemType Directory -Force -Path $RawDir | Out-Null
New-Item -ItemType Directory -Force -Path $ShotDir | Out-Null

$RawVideoPath  = Join-Path $RawDir "raw-demo-ado.mkv"
$MetaJsonPath  = Join-Path $RawDir "raw-demo-meta.json"
$OutMp4Path    = Join-Path $AssetsDir "demo-ado.mp4"
$OutPosterPath = Join-Path $AssetsDir "demo-ado-poster.jpg"
$OutP06Shot    = Join-Path $ShotDir "desktop-level2-real.png"

$Prompt1 = "幫我用 ado 查 Dev 專案 Test Plan 3305431、Suite 3390201 底下的所有 Test Cases，整理成表格。"
$Prompt2 = "請用 PowerShell 搭配 az account get-access-token（resource 499b84ac-1321-427f-aa17-267ca6975798）查詢 azurecsi/Dev Test Plan 3305431、Suite 3390201 的 Test Points 最新結果，並找出同 Plan 狀態為 NeedsInvestigation 的最新 5 筆 Test Runs。"

# ================= WIN32 DPI-AWARE HELPERS =================
Add-Type -Language CSharp @"
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;

public static class DavyWin32 {
    [StructLayout(LayoutKind.Sequential)]
    public struct RECT { public int Left, Top, Right, Bottom; }

    public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);

    [DllImport("user32.dll")] public static extern bool SetProcessDpiAwarenessContext(IntPtr dpiContext);
    [DllImport("user32.dll")] public static extern int GetSystemMetrics(int nIndex);
    [DllImport("user32.dll")] public static extern bool EnumWindows(EnumWindowsProc lpEnumFunc, IntPtr lParam);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern int GetWindowTextLength(IntPtr hWnd);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetWindowText(IntPtr hWnd, StringBuilder lpString, int nMaxCount);
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint lpdwProcessId);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT lpRect);
    [DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr hWnd, int X, int Y, int nWidth, int nHeight, bool bRepaint);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();

    public static void EnablePerMonitorDpi() {
        try { SetProcessDpiAwarenessContext(new IntPtr(-4)); } catch { }
    }

    public static IntPtr FindDavyWindow(int[] davyPids) {
        HashSet<uint> pidSet = new HashSet<uint>();
        foreach (int p in davyPids) pidSet.Add((uint)p);
        IntPtr best = IntPtr.Zero;
        int bestArea = 0;

        EnumWindows((hWnd, lParam) => {
            if (!IsWindowVisible(hWnd)) return true;
            uint pid;
            GetWindowThreadProcessId(hWnd, out pid);
            int len = GetWindowTextLength(hWnd);
            StringBuilder sb = new StringBuilder(len + 1);
            if (len > 0) GetWindowText(hWnd, sb, sb.Capacity);
            string title = sb.ToString();

            bool match = pidSet.Contains(pid) || title.IndexOf("Davy", StringComparison.OrdinalIgnoreCase) >= 0;
            if (!match) return true;
            if (title.IndexOf("Recorder", StringComparison.OrdinalIgnoreCase) >= 0) return true;
            if (title.IndexOf("PowerShell", StringComparison.OrdinalIgnoreCase) >= 0) return true;

            RECT r;
            if (GetWindowRect(hWnd, out r)) {
                int w = r.Right - r.Left;
                int h = r.Bottom - r.Top;
                int area = w * h;
                if (w >= 400 && h >= 300 && area > bestArea) {
                    bestArea = area;
                    best = hWnd;
                }
            }
            return true;
        }, IntPtr.Zero);

        return best;
    }
}
"@

[DavyWin32]::EnablePerMonitorDpi()
$ScreenW = [DavyWin32]::GetSystemMetrics(0)
$ScreenH = [DavyWin32]::GetSystemMetrics(1)

function Find-FFmpeg {
    $cmd = Get-Command ffmpeg -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $uvCache = Join-Path $env:LOCALAPPDATA "uv\cache"
    if (Test-Path $uvCache) {
        $hit = Get-ChildItem $uvCache -Recurse -Filter "ffmpeg*.exe" -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($hit) { return $hit.FullName }
    }
    throw "找不到 ffmpeg！請先執行 'winget install Gyan.FFmpeg' 或透過 uv 下載 imageio-ffmpeg 後再重試。"
}

function Invoke-FFmpeg([string]$FfmpegExe, [string[]]$ArgsList) {
    $prev = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        $output = & $FfmpegExe @ArgsList 2>&1
        $code = $LASTEXITCODE
        return @{ ExitCode = $code; Output = ($output | Out-String) }
    } finally {
        $ErrorActionPreference = $prev
    }
}

function Get-VideoDuration([string]$FfmpegExe, [string]$VideoPath) {
    $res = Invoke-FFmpeg $FfmpegExe @("-i", $VideoPath)
    if ($res.Output -match "Duration:\s*(\d{2}):(\d{2}):(\d{2}\.\d+)") {
        return ([int]$Matches[1] * 3600) + ([int]$Matches[2] * 60) + [double]$Matches[3]
    }
    return 0.0
}

function Invoke-SmartEdit([string]$FfmpegExe, [string]$InVideo, [double]$S1Start, [double]$S1End, [double]$S2Start, [double]$S2End, [double]$TotalDur) {
    Write-Host ""
    Write-Host "==========================================================" -ForegroundColor Cyan
    Write-Host "  🎬 正在智慧快轉剪輯並壓縮成高畫質 MP4..." -ForegroundColor Cyan
    Write-Host "==========================================================" -ForegroundColor Cyan

    # Clamp timestamps safely inside [0, TotalDur]
    $s1a = [Math]::Max(0.5, [Math]::Min($S1Start, $TotalDur - 2))
    $s1b = [Math]::Max($s1a + 0.5, [Math]::Min($S1End, $TotalDur - 1.5))
    $s2a = [Math]::Max($s1b + 0.5, [Math]::Min($S2Start, $TotalDur - 1))
    $s2b = [Math]::Max($s2a + 0.5, [Math]::Min($S2End, $TotalDur - 0.5))

    $wait1 = $s1b - $s1a
    $wait2 = $s2b - $s2a
    $normalTime = $s1a + ($s2a - $s1b) + ($TotalDur - $s2b)
    $totalWait  = $wait1 + $wait2

    # Choose dynamic fast-forward speed (4x to 8x) targeting ~28-35s total length
    $targetWaitBudget = [Math]::Max(6.0, 30.0 - $normalTime)
    $speed = 5.0
    if ($totalWait -gt 4.0) {
        $speed = [Math]::Round([Math]::Max(3.0, [Math]::Min(8.0, $totalWait / $targetWaitBudget)), 1)
    }
    $ptsFactor = (1.0 / $speed).ToString("0.0000", [System.Globalization.CultureInfo]::InvariantCulture)
    $speedLabel = "${speed}x"

    $f_s1a = $s1a.ToString("0.00", [System.Globalization.CultureInfo]::InvariantCulture)
    $f_s1b = $s1b.ToString("0.00", [System.Globalization.CultureInfo]::InvariantCulture)
    $f_s2a = $s2a.ToString("0.00", [System.Globalization.CultureInfo]::InvariantCulture)
    $f_s2b = $s2b.ToString("0.00", [System.Globalization.CultureInfo]::InvariantCulture)
    $f_end = $TotalDur.ToString("0.00", [System.Globalization.CultureInfo]::InvariantCulture)

    Write-Host ("  原始總長: {0:0.1}s | AI 等待段: {1:0.1}s + {2:0.1}s -> 自動快轉 {3}" -f $TotalDur, $wait1, $wait2, $speedLabel) -ForegroundColor Gray

    $fontEsc = "C\:/Windows/Fonts/segoeuib.ttf"
    $hasFont = Test-Path "C:\Windows\Fonts\segoeuib.ttf"

    $overlayExpr = ""
    if ($hasFont) {
        $overlayExpr = ",drawbox=x=iw-250:y=14:w=236:h=36:color=0xE2231A@0.88:t=fill,drawtext=fontfile='$fontEsc':text='FAST-FORWARD $speedLabel >>':fontcolor=white:fontsize=18:x=iw-234:y=23"
    }

    $fcWithBadge = "[0:v]trim=0:${f_s1a},setpts=PTS-STARTPTS[v0];" +
                   "[0:v]trim=${f_s1a}:${f_s1b},setpts=(PTS-STARTPTS)*${ptsFactor}${overlayExpr}[v1];" +
                   "[0:v]trim=${f_s1b}:${f_s2a},setpts=PTS-STARTPTS[v2];" +
                   "[0:v]trim=${f_s2a}:${f_s2b},setpts=(PTS-STARTPTS)*${ptsFactor}${overlayExpr}[v3];" +
                   "[0:v]trim=${f_s2b}:${f_end},setpts=PTS-STARTPTS[v4];" +
                   "[v0][v1][v2][v3][v4]concat=n=5:v=1:a=0,scale=1280:-2:flags=lanczos,fps=24[vout]"

    $fcPlain = "[0:v]trim=0:${f_s1a},setpts=PTS-STARTPTS[v0];" +
               "[0:v]trim=${f_s1a}:${f_s1b},setpts=(PTS-STARTPTS)*${ptsFactor}[v1];" +
               "[0:v]trim=${f_s1b}:${f_s2a},setpts=PTS-STARTPTS[v2];" +
               "[0:v]trim=${f_s2a}:${f_s2b},setpts=(PTS-STARTPTS)*${ptsFactor}[v3];" +
               "[0:v]trim=${f_s2b}:${f_end},setpts=PTS-STARTPTS[v4];" +
               "[v0][v1][v2][v3][v4]concat=n=5:v=1:a=0,scale=1280:-2:flags=lanczos,fps=24[vout]"

    $commonArgs = @("-y", "-i", $InVideo, "-filter_complex", $fcWithBadge, "-map", "[vout]", "-c:v", "libx264", "-preset", "medium", "-crf", "24", "-pix_fmt", "yuv420p", "-movflags", "+faststart", $OutMp4Path)
    $r1 = Invoke-FFmpeg $FfmpegExe $commonArgs
    if ($r1.ExitCode -ne 0) {
        Write-Host "  (drawtext 濾鏡略過，改用純淨快轉剪輯...)" -ForegroundColor Yellow
        $fallbackArgs = @("-y", "-i", $InVideo, "-filter_complex", $fcPlain, "-map", "[vout]", "-c:v", "libx264", "-preset", "medium", "-crf", "24", "-pix_fmt", "yuv420p", "-movflags", "+faststart", $OutMp4Path)
        $r2 = Invoke-FFmpeg $FfmpegExe $fallbackArgs
        if ($r2.ExitCode -ne 0) {
            Write-Host $r2.Output -ForegroundColor DarkGray
            throw "ffmpeg 剪輯失敗 (ExitCode=$($r2.ExitCode))"
        }
    }

    # Extract crisp poster thumbnail near the end (showing completed results)
    $finalDur = Get-VideoDuration $FfmpegExe $OutMp4Path
    $posterAt = [Math]::Max(1.0, $finalDur - 1.5).ToString("0.00", [System.Globalization.CultureInfo]::InvariantCulture)
    $null = Invoke-FFmpeg $FfmpegExe @("-y", "-ss", $posterAt, "-i", $OutMp4Path, "-frames:v", "1", "-q:v", "3", $OutPosterPath)

    $sizeKB = [Math]::Round((Get-Item $OutMp4Path).Length / 1KB, 1)
    Write-Host ""
    Write-Host "  ✅ 剪輯完成！" -ForegroundColor Green
    Write-Host ("  輸出影片: {0} ({1:0.1}s, {2} KB)" -f $OutMp4Path, $finalDur, $sizeKB) -ForegroundColor Green
    Write-Host "  封面預覽: $OutPosterPath" -ForegroundColor Green
}

# ================= MAIN =================
Clear-Host
Write-Host "==========================================================" -ForegroundColor Red
Write-Host "  Lenovo PA × Davy AI｜一鍵實機 Demo 錄影與快轉剪輯工具" -ForegroundColor White
Write-Host "==========================================================" -ForegroundColor Red
Write-Host "  實體螢幕解析度: ${ScreenW} x ${ScreenH}" -ForegroundColor Gray

$Ffmpeg = Find-FFmpeg
Write-Host "  使用 ffmpeg: $Ffmpeg" -ForegroundColor Gray

# Optional Re-Edit Only mode
if ($ReEditOnly -and (Test-Path $RawVideoPath) -and (Test-Path $MetaJsonPath)) {
    $m = Get-Content $MetaJsonPath -Raw | ConvertFrom-Json
    $dur = Get-VideoDuration $Ffmpeg $RawVideoPath
    Invoke-SmartEdit $Ffmpeg $RawVideoPath $m.s1Start $m.s1End $m.s2Start $m.s2End $dur
    exit 0
}

# 1. Ensure Davy Desktop is running and visible
$davyExe = Join-Path $env:LOCALAPPDATA "Programs\Davy Desktop\davy-desktop.exe"
$davyProcs = @(Get-Process | Where-Object { $_.ProcessName -match "davy-desktop" })
if ($davyProcs.Count -eq 0) {
    Write-Host ""
    Write-Host "  正在啟動 Davy Desktop..." -ForegroundColor Yellow
    if (-not (Test-Path $davyExe)) { throw "找不到 Davy Desktop: $davyExe" }
    Start-Process $davyExe
    Start-Sleep -Seconds 5
}

$davyHwnd = [IntPtr]::Zero
for ($try = 0; $try -lt 10; $try++) {
    $pids = @(Get-Process | Where-Object { $_.ProcessName -match "davy" } | Select-Object -ExpandProperty Id)
    $davyHwnd = [DavyWin32]::FindDavyWindow($pids)
    if ($davyHwnd -ne [IntPtr]::Zero) { break }
    if ($try -eq 2 -and (Test-Path $davyExe)) { Start-Process $davyExe }
    Start-Sleep -Seconds 1
}
if ($davyHwnd -eq [IntPtr]::Zero) {
    throw "找不到可見的 Davy Desktop 視窗！請手動先點開 Davy Desktop 視窗後再重新雙擊本腳本。"
}

# 2. Arrange Davy Desktop on Left (Recording Zone) and Console on Right (Control Zone)
[DavyWin32]::ShowWindow($davyHwnd, 9) | Out-Null # SW_RESTORE
$recX = 24
$recY = 24
if ($ScreenW -ge 1600) {
    $recW = 1328
    $recH = [Math]::Min(864, $ScreenH - 120)
    $recH = $recH - ($recH % 2)
    $ctrlX = $recX + $recW + 18
    $ctrlW = [Math]::Max(460, $ScreenW - $ctrlX - 18)
    $ctrlH = $recH
} else {
    $recW = [Math]::Floor(($ScreenW - 40) / 2) * 2
    $recH = [Math]::Floor(($ScreenH - 100) / 2) * 2
    $ctrlX = $ScreenW - 460
    $ctrlW = 440
    $ctrlH = 600
}

[DavyWin32]::MoveWindow($davyHwnd, $recX, $recY, $recW, $recH, $true) | Out-Null
$consoleHwnd = [DavyWin32]::GetConsoleWindow()
if ($consoleHwnd -ne [IntPtr]::Zero -and $ScreenW -ge 1600) {
    [DavyWin32]::ShowWindow($consoleHwnd, 9) | Out-Null
    [DavyWin32]::MoveWindow($consoleHwnd, $ctrlX, $recY, $ctrlW, $ctrlH, $true) | Out-Null
}

# Re-read actual Davy window rect after move
$rect = New-Object DavyWin32+RECT
[DavyWin32]::GetWindowRect($davyHwnd, [ref]$rect) | Out-Null
$capX = [Math]::Max(0, $rect.Left)
$capY = [Math]::Max(0, $rect.Top)
$capW = ($rect.Right - $rect.Left) - (($rect.Right - $rect.Left) % 2)
$capH = ($rect.Bottom - $rect.Top) - (($rect.Bottom - $rect.Top) % 2)

Write-Host ""
Write-Host "  ✅ 已排好版面！錄影只會擷取左側 Davy Desktop (${capW}x${capH})，本控制視窗不會入鏡。" -ForegroundColor Green

# ================= PHASE 1: P06 REAL SETTINGS SCREENSHOT =================
Write-Host ""
Write-Host "----------------------------------------------------------" -ForegroundColor Yellow
Write-Host "  【階段 1 / 2】拍攝 P06 實機 Settings 綠燈截圖（5 秒完成）" -ForegroundColor Yellow
Write-Host "----------------------------------------------------------" -ForegroundColor Yellow
Write-Host "  1. 請在左側 Davy Desktop 點左下角「設定 (Settings)」->「外部來源 (External sources)」"
Write-Host "  2. 讓畫面顯示 Jira / Confluence 已連線、MCP 清單有 ado（可確認介面已切繁體中文）"
Write-Host ""
$ansP06 = Read-Host "  擺好畫面後按 [Enter] 立刻拍照（若要略過請輸入 s 後按 Enter）"
if ($ansP06 -ne "s" -and $ansP06 -ne "S") {
    Start-Sleep -Milliseconds 300
    $shotRes = Invoke-FFmpeg $Ffmpeg @("-y", "-f", "gdigrab", "-framerate", "5", "-offset_x", "$capX", "-offset_y", "$capY", "-video_size", "${capW}x${capH}", "-i", "desktop", "-frames:v", "1", $OutP06Shot)
    if ($shotRes.ExitCode -eq 0 -and (Test-Path $OutP06Shot)) {
        Write-Host "  ✅ P06 實機截圖已儲存: $OutP06Shot" -ForegroundColor Green
    } else {
        Write-Host "  ⚠️ 截圖失敗，可稍後重拍（不影響接下來錄影）。" -ForegroundColor Red
    }
}

# ================= PHASE 2: LIVE DEMO RECORDING =================
Write-Host ""
Write-Host "----------------------------------------------------------" -ForegroundColor Cyan
Write-Host "  【階段 2 / 2】錄製 P04 雙步驟 ADO 實機 Demo 影片" -ForegroundColor Cyan
Write-Host "----------------------------------------------------------" -ForegroundColor Cyan
Write-Host "  開錄前請在左側 Davy Desktop 確認 4 件事（約 5 秒）："
Write-Host "   ① 點左上角收合側邊欄按鈕（避免其他對話標題入鏡）並開一則「新對話」"
Write-Host "   ② 工作區在「Code」、底部模型選「laguna-s-2.1」"
Write-Host "   ③ 底部 Shell 保護模式選「Sandboxed」（讓 Step 2 可執行 Azure CLI）"
Write-Host "   ④ 滑鼠移到左側對話框預備"
Write-Host ""

Set-Clipboard -Value $Prompt1
Write-Host "  📋 Step 1 中文需求已自動複製到剪貼簿！" -ForegroundColor Green
Read-Host "  全部就緒後，請按 [Enter] 開始錄影！"

# Start ffmpeg gdigrab recording into MKV (crash-safe)
$ffPsi = New-Object System.Diagnostics.ProcessStartInfo
$ffPsi.FileName = $Ffmpeg
$ffPsi.Arguments = "-y -f gdigrab -framerate 15 -draw_mouse 1 -offset_x $capX -offset_y $capY -video_size ${capW}x${capH} -i desktop -c:v libx264 -preset ultrafast -crf 20 -pix_fmt yuv420p `"$RawVideoPath`""
$ffPsi.RedirectStandardInput = $true
$ffPsi.RedirectStandardError = $true
$ffPsi.UseShellExecute = $false
$ffPsi.CreateNoWindow = $true

$recProc = [System.Diagnostics.Process]::Start($ffPsi)
$sw = [System.Diagnostics.Stopwatch]::StartNew()
# Drain stderr asynchronously so ffmpeg never blocks
$null = $recProc.StandardError.ReadToEndAsync()

try {
    Write-Host ""
    Write-Host "  🔴 錄影中！請操作【Step 1】：" -ForegroundColor Red
    Write-Host "     -> 在左邊 Davy 對話框按 Ctrl+V 貼上並按 Enter 送出！" -ForegroundColor White
    Read-Host "     -> 送出看到 AI 開始思考後，立刻點回右邊按 [Enter]（標記快轉起點）"
    $tS1Start = $sw.Elapsed.TotalSeconds
    Write-Host ("     ⏱ 已標記 Step 1 等待起點: {0:0.1}s" -f $tS1Start) -ForegroundColor Gray

    Write-Host ""
    Write-Host "  ⏳ AI 執行 Step 1 中（這段之後會自動 5x 快轉）..." -ForegroundColor Yellow
    Read-Host "     -> 等左邊 Test Cases 表格完整顯示後，立刻按 [Enter]（結束快轉並複製 Step 2）"
    $tS1End = $sw.Elapsed.TotalSeconds
    Write-Host ("     ⏱ 已標記 Step 1 完成點: {0:0.1}s" -f $tS1End) -ForegroundColor Gray

    # Auto copy Step 2 prompt
    Set-Clipboard -Value $Prompt2
    Write-Host ""
    Write-Host "  📋 Step 2 完整範本已自動複製到剪貼簿！" -ForegroundColor Green
    Write-Host "  🔴 請操作【Step 2】：" -ForegroundColor Red
    Write-Host "     -> 讓畫面停 2 秒看清楚表格，再點左邊對話框按 Ctrl+V 送出！" -ForegroundColor White
    Write-Host "     -> （若跳出 Shell 權限確認卡，請點 Allow 放行）" -ForegroundColor White
    Read-Host "     -> 送出開始跑後，點回右邊按 [Enter]（標記第 2 段快轉起點）"
    $tS2Start = $sw.Elapsed.TotalSeconds
    Write-Host ("     ⏱ 已標記 Step 2 等待起點: {0:0.1}s" -f $tS2Start) -ForegroundColor Gray

    Write-Host ""
    Write-Host "  ⏳ AI 執行 Step 2 中（這段之後會自動 5x 快轉）..." -ForegroundColor Yellow
    Read-Host "     -> 等左邊 Run #6699143 / #6699421 結果出現後，立刻按 [Enter]（結束快轉、恢復 1x 原速展示）"
    $tS2End = $sw.Elapsed.TotalSeconds
    Write-Host ("     ⏱ 已標記 Step 2 完成點: {0:0.1}s" -f $tS2End) -ForegroundColor Gray

    Write-Host ""
    Write-Host "  ✅ 已切回 1x 原速！請在左邊停頓或輕捲展示最終結果約 3 秒，" -ForegroundColor Green
    Read-Host "     -> 展示完成後，按 [Enter] 停止錄影並開始自動剪輯！"
    Write-Host "  ⏹ 正在收尾存檔..." -ForegroundColor Cyan
    Start-Sleep -Milliseconds 600
}
finally {
    if ($recProc -and -not $recProc.HasExited) {
        try {
            $recProc.StandardInput.WriteLine("q")
            $recProc.StandardInput.Flush()
        } catch { }
        if (-not $recProc.WaitForExit(6000)) {
            $recProc.Kill()
        }
    }
    $sw.Stop()
}

if (-not (Test-Path $RawVideoPath)) {
    throw "未產生原始錄影檔: $RawVideoPath"
}

$totalDur = Get-VideoDuration $Ffmpeg $RawVideoPath
if ($totalDur -le 1.0) { $totalDur = $sw.Elapsed.TotalSeconds }

@{
    recordedAt = (Get-Date).ToString("o")
    totalDur   = [Math]::Round($totalDur, 2)
    s1Start    = [Math]::Round($tS1Start, 2)
    s1End      = [Math]::Round($tS1End, 2)
    s2Start    = [Math]::Round($tS2Start, 2)
    s2End      = [Math]::Round($tS2End, 2)
    captureBox = "${capX},${capY},${capW}x${capH}"
} | ConvertTo-Json | Set-Content -Path $MetaJsonPath -Encoding UTF8

# ================= PHASE 3: SMART FAST-FORWARD EDIT =================
Invoke-SmartEdit $Ffmpeg $RawVideoPath $tS1Start $tS1End $tS2Start $tS2End $totalDur

Write-Host ""
Write-Host "==========================================================" -ForegroundColor Green
Write-Host "  🎉 全部完成！請回到 Antigravity 對話告訴我「錄好了」" -ForegroundColor White
Write-Host "  我會立刻檢查影片與截圖，並自動內嵌進本機簡報與 dist 單檔！" -ForegroundColor White
Write-Host "==========================================================" -ForegroundColor Green
