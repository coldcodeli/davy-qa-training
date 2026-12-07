<#
.SYNOPSIS
  Edit raw Davy demo recordings (tools/raw/*.mkv) into training/assets/*.mp4.
  Each clip is cut into: prompt (1x) -> AI/tool wait (fast-forward) -> result (1.25x),
  with a red caption box; optional yellow "warn" banner on top for human-review notes.
  Run from repo root:  powershell -ExecutionPolicy Bypass -File source/training/tools/Edit-DavyDemo.ps1
#>
$ErrorActionPreference = "Stop"
$ff = (Get-Command ffmpeg -ErrorAction SilentlyContinue).Source
if (-not $ff) {
    $ff = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages" -Recurse -Filter ffmpeg.exe -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty FullName
}
if (-not $ff) { throw "ffmpeg not found (winget install Gyan.FFmpeg)" }

$Tools  = Split-Path -Parent $MyInvocation.MyCommand.Path
$Train  = Split-Path -Parent $Tools
$Raw    = Join-Path $Tools "raw"
$Assets = Join-Path $Train "assets"
New-Item -ItemType Directory -Force $Assets | Out-Null
$utf8 = New-Object Text.UTF8Encoding $false

function Render-Clip([string[]]$Inputs, [object[]]$Cuts, [string]$OutName, [double]$PosterAt, [double]$HoldLast = 0) {
    # drawtext paths are relative to $Raw to avoid escaping Windows drive letters
    Copy-Item "$env:WINDIR\Fonts\msjhbd.ttc" (Join-Path $Raw "label-font.ttc") -Force
    Push-Location $Raw
    try {
        $parts = @(); $labels = @()
        for ($i = 0; $i -lt $Cuts.Count; $i++) {
            $c = $Cuts[$i]
            [IO.File]::WriteAllText((Join-Path $Raw "label$i.txt"), $c.t, $utf8)
            $chain = "[$($c.in):v]trim=start=$($c.s):end=$($c.e),setpts=(PTS-STARTPTS)/$($c.v),crop=1920:1128:0:0,scale=1440:-2,fps=15," +
                     "drawtext=fontfile=label-font.ttc:textfile=label$i.txt:fontsize=26:fontcolor=white:box=1:boxcolor=0xE2231A@0.92:boxborderw=12:x=w-tw-28:y=h-th-28"
            if ($c.warn) {
                [IO.File]::WriteAllText((Join-Path $Raw "label$i-warn.txt"), $c.warn, $utf8)
                $chain += ",drawtext=fontfile=label-font.ttc:textfile=label$i-warn.txt:fontsize=24:line_spacing=8:fontcolor=black:box=1:boxcolor=0xFFD23F@0.96:boxborderw=14:x=(w-tw)/2:y=74"
            }
            if ($HoldLast -gt 0 -and $i -eq $Cuts.Count - 1) { $chain += ",tpad=stop_mode=clone:stop_duration=$HoldLast" }
            $parts += "$chain[p$i]"
            $labels += "[p$i]"
        }
        $filter = ($parts -join ";") + ";" + ($labels -join "") + "concat=n=$($Cuts.Count):v=1:a=0[out]"
        [IO.File]::WriteAllText((Join-Path $Raw "filter.txt"), $filter, $utf8)
        $inArgs = @(); foreach ($f in $Inputs) { $inArgs += @("-i", (Join-Path $Raw $f)) }
        $out = Join-Path $Assets "$OutName.mp4"
        & $ff -hide_banner -loglevel error @inArgs -/filter_complex filter.txt -map "[out]" `
            -c:v libx264 -preset slow -crf 27 -pix_fmt yuv420p -movflags +faststart -an -y $out
        & $ff -hide_banner -loglevel error -ss $PosterAt -i $out -frames:v 1 -q:v 3 -y (Join-Path $Assets "$OutName-poster.jpg")
        Get-Item $out | Select-Object Name, Length
    } finally {
        Pop-Location
        Remove-Item (Join-Path $Raw "label*"), (Join-Path $Raw "filter.txt") -ErrorAction SilentlyContinue
    }
}

# Slide 04: local log -> ADO (read-only). in = input index, s/e = seconds in raw, v = speed
Render-Clip @("seg1-log.mkv", "seg2-ado.mkv") @(
    @{ in = 0; s = 11.2; e = 14.0; v = 1;    t = "步驟 1｜丟入本機 Log，請 Davy 分析" },
    @{ in = 0; s = 14.0; e = 32.0; v = 4;    t = "快轉 4x｜Davy 讀檔、比對 Error 與時間戳" },
    @{ in = 0; s = 32.0; e = 59.6; v = 1.25; t = "步驟 1 結果｜Error / Fail 片段、ADO 留言摘要、Bug 草稿" },
    @{ in = 1; s = 10.8; e = 15.0; v = 1;    t = "步驟 2｜用 ado MCP 對應 Test Suite（只讀取）" },
    @{ in = 1; s = 15.0; e = 61.0; v = 6;    t = "快轉 6x｜ado MCP 查詢 Test Plan 3305431 / Suite 3390201" },
    @{ in = 1; s = 61.0; e = 88.2; v = 1.25; t = "步驟 2 結果｜10 個 Test Case 建議狀態、留言、附件與 Bug（未寫入 ADO）" }
) "demo-ado" 40

# Slide 08: Azure CLI + REST GET for manual Test Points (Davy misreads lastResult.id -> human review note)
Render-Clip @("seg3-azcli.mkv") @(
    @{ in = 0; s = 1.0;   e = 6.5;   v = 1;    t = "MCP 查不到手動 Test Point 結果 → 改用 PowerShell + Azure CLI（只讀 GET）" },
    @{ in = 0; s = 18.0;  e = 322.0; v = 16;   t = "快轉 16x｜Davy 取 Token、呼叫 ADO REST API、自行修正查詢方式（約 5 分鐘）" },
    @{ in = 0; s = 322.0; e = 352.5; v = 1.25; t = "結果｜10 個 Test Point 與測試設定 32277 S21F2 PVT";
       warn = "【人工複核】AI 判讀有誤！lastResult.id = 100000 只是該 Run 第一筆結果的 ID，`n同一份資料的 outcome = Passed、state = Completed → 10 個 Test Point 實際皆為 Passed" }
) "demo-azcli" 45 4