<#
.SYNOPSIS
  Lenovo ISG QA - Davy AI 內網唯讀簡報伺服器（免 Admin、免額外安裝）
.EXAMPLE
  .\Start-LAN-Server.ps1
  .\Start-LAN-Server.ps1 -Port 8080 -NoBrowser
#>
param(
  [int]$Port = 8080,
  [switch]$NoBrowser
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$rootDir = [System.IO.Path]::GetFullPath($PSScriptRoot)
$defaultFile = "presentation-standalone.html"

if (-not (Test-Path (Join-Path $rootDir $defaultFile))) {
  Write-Host "[錯誤] 找不到 $defaultFile，請確認腳本位於解壓後的簡報包根目錄。" -ForegroundColor Red
  exit 1
}

# 1. Pick first free port in $Port..($Port+10)
function Find-FreePort([int]$startPort, [int]$maxTries = 11) {
  for ($p = $startPort; $p -lt ($startPort + $maxTries); $p++) {
    $probe = $null
    try {
      $probe = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Any, $p)
      $probe.Start()
      $probe.Stop()
      return $p
    } catch {
      if ($probe) { try { $probe.Stop() } catch {} }
    }
  }
  throw "找不到可用連接埠（$startPort～$($startPort + $maxTries - 1) 皆被佔用）。"
}

# 2. Detect active corporate LAN / Wi-Fi IPv4 (fast .NET NetworkInterface, < 0.4s)
function Get-LanIPv4List {
  $virtualRegex = 'vEthernet|WSL|Hyper-V|Docker|VirtualBox|VMware|Loopback|Bluetooth|Teredo|isatap|ZeroTier|Tailscale'
  $preferred = @()
  $fallback = @()

  [System.Net.NetworkInformation.NetworkInterface]::GetAllNetworkInterfaces() |
    Where-Object { $_.OperationalStatus -eq 'Up' -and $_.NetworkInterfaceType -ne 'Loopback' } |
    ForEach-Object {
      $ni = $_
      $meta = "$($ni.Name) $($ni.Description)"
      $ni.GetIPProperties().UnicastAddresses |
        Where-Object { $_.Address.AddressFamily -eq [System.Net.Sockets.AddressFamily]::InterNetwork } |
        ForEach-Object {
          $addr = $_.Address.IPAddressToString
          if ($addr -notlike '127.*' -and $addr -notlike '169.254.*') {
            $entry = [PSCustomObject]@{ IP = $addr; Name = $ni.Name }
            if ($meta -match $virtualRegex) {
              $fallback += $entry
            } else {
              $preferred += $entry
            }
          }
        }
    }

  if ($preferred.Count -gt 0) { return $preferred }
  if ($fallback.Count -gt 0) { return $fallback }
  return @([PSCustomObject]@{ IP = '127.0.0.1'; Name = 'Localhost' })
}

$selectedPort = Find-FreePort -startPort $Port -maxTries 11
$lanList = Get-LanIPv4List
$primaryIp = $lanList[0].IP
$hasNode = $null -ne (Get-Command node -ErrorAction SilentlyContinue)
$engineName = if ($hasNode) { "Node.js HTTP (免額外安裝)" } else { "PowerShell .NET TcpListener (純內建)" }

Write-Host ""
Write-Host "========================================================================" -ForegroundColor Red
Write-Host "  Lenovo ISG QA × Davy AI 實戰導入｜會議室內網簡報伺服器已啟動" -ForegroundColor White
Write-Host "========================================================================" -ForegroundColor Red
Write-Host ("  服務引擎   : {0}" -f $engineName) -ForegroundColor DarkGray
Write-Host ("  唯讀根目錄 : {0}" -f $rootDir) -ForegroundColor DarkGray
Write-Host ""
Write-Host ("  ▶ 本機網址（主講人用）      : http://localhost:{0}/" -f $selectedPort) -ForegroundColor Green
foreach ($item in $lanList) {
  Write-Host ("  ▶ 會議室內網網址（同仁用）  : http://{0}:{1}/   ({2})" -f $item.IP, $selectedPort, $item.Name) -ForegroundColor Cyan
}
Write-Host ("  ▶ 深度參考手冊 01           : http://{0}:{1}/modules/01-foundations-standalone.html" -f $primaryIp, $selectedPort) -ForegroundColor Yellow
Write-Host ""
Write-Host "  [安全提醒] 僅唯讀提供本資料夾檔案；關閉此視窗或按 Ctrl+C 即立即停止伺服器。" -ForegroundColor Gray
Write-Host "  [防火牆提示] 若 Windows 防火牆首次詢問，請勾選「網域/私人網路」並允許存取。" -ForegroundColor DarkGray
Write-Host "========================================================================" -ForegroundColor Red
Write-Host ""

if (-not $NoBrowser) {
  try {
    Start-Process ("http://localhost:{0}/" -f $selectedPort)
  } catch {}
}

if ($hasNode) {
  $nodeCode = @'
const http = require('http');
const fs = require('fs');
const path = require('path');

const rootDir = path.resolve(process.env.LAN_ROOT);
const port = parseInt(process.env.LAN_PORT, 10);
const defaultFile = 'presentation-standalone.html';

const mimeMap = {
  '.html': 'text/html; charset=utf-8',
  '.htm':  'text/html; charset=utf-8',
  '.md':   'text/markdown; charset=utf-8',
  '.txt':  'text/plain; charset=utf-8',
  '.css':  'text/css; charset=utf-8',
  '.js':   'application/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.png':  'image/png',
  '.webp': 'image/webp',
  '.jpg':  'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.svg':  'image/svg+xml',
  '.ico':  'image/x-icon'
};

const server = http.createServer((req, res) => {
  if (req.method !== 'GET' && req.method !== 'HEAD') {
    res.writeHead(405, { 'Content-Type': 'text/plain; charset=utf-8' });
    res.end('Method Not Allowed');
    return;
  }
  let urlPath = '/';
  try {
    urlPath = decodeURIComponent((req.url || '/').split('?')[0]);
  } catch (e) {
    res.writeHead(400, { 'Content-Type': 'text/plain; charset=utf-8' });
    res.end('Bad Request');
    return;
  }
  if (urlPath === '/' || urlPath === '') urlPath = '/' + defaultFile;

  const relPath = urlPath.replace(/^\/+/, '');
  const fullPath = path.resolve(rootDir, relPath);
  const rootPrefix = rootDir.endsWith(path.sep) ? rootDir : rootDir + path.sep;
  if (fullPath !== rootDir && !fullPath.toLowerCase().startsWith(rootPrefix.toLowerCase())) {
    res.writeHead(403, { 'Content-Type': 'text/plain; charset=utf-8' });
    res.end('Forbidden');
    return;
  }

  fs.stat(fullPath, (err, st) => {
    if (err || !st.isFile()) {
      res.writeHead(404, { 'Content-Type': 'text/plain; charset=utf-8' });
      res.end('404 Not Found');
      return;
    }
    const ext = path.extname(fullPath).toLowerCase();
    const mime = mimeMap[ext] || 'application/octet-stream';
    res.writeHead(200, {
      'Content-Type': mime,
      'Content-Length': st.size,
      'Cache-Control': 'no-cache'
    });
    if (req.method === 'HEAD') {
      res.end();
      return;
    }
    fs.createReadStream(fullPath).pipe(res);
  });
});

server.listen(port, '0.0.0.0', () => {
  console.log(`[READY] Listening on 0.0.0.0:${port}`);
});
'@
  $env:LAN_ROOT = $rootDir
  $env:LAN_PORT = "$selectedPort"
  & node -e $nodeCode
} else {
  # Pure PowerShell .NET TcpListener fallback (works without Node/Python and without Admin)
  $mimeMap = @{
    '.html' = 'text/html; charset=utf-8'
    '.htm'  = 'text/html; charset=utf-8'
    '.md'   = 'text/markdown; charset=utf-8'
    '.txt'  = 'text/plain; charset=utf-8'
    '.css'  = 'text/css; charset=utf-8'
    '.js'   = 'application/javascript; charset=utf-8'
    '.json' = 'application/json; charset=utf-8'
    '.png'  = 'image/png'
    '.webp' = 'image/webp'
    '.jpg'  = 'image/jpeg'
    '.jpeg' = 'image/jpeg'
    '.svg'  = 'image/svg+xml'
    '.ico'  = 'image/x-icon'
  }
  $listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Any, $selectedPort)
  $listener.Start()
  Write-Host ("[READY] Listening on 0.0.0.0:{0}" -f $selectedPort)
  $rootPrefix = if ($rootDir.EndsWith('\')) { $rootDir } else { $rootDir + '\' }

  try {
    while ($true) {
      if (-not $listener.Pending()) {
        Start-Sleep -Milliseconds 40
        continue
      }
      $client = $listener.AcceptTcpClient()
      try {
        $client.ReceiveTimeout = 3000
        $stream = $client.GetStream()
        $reader = New-Object System.IO.StreamReader($stream, [System.Text.Encoding]::ASCII, $false, 1024, $true)
        $reqLine = $reader.ReadLine()
        while ($true) {
          $hdr = $reader.ReadLine()
          if ([string]::IsNullOrEmpty($hdr)) { break }
        }
        if (-not $reqLine) { continue }
        $parts = $reqLine.Split(' ')
        $method = $parts[0]
        $rawUrl = if ($parts.Length -ge 2) { $parts[1] } else { '/' }
        $pathOnly = [System.Uri]::UnescapeDataString(($rawUrl -split '\?')[0])
        if ($pathOnly -eq '/' -or $pathOnly -eq '') { $pathOnly = '/' + $defaultFile }
        $rel = $pathOnly.TrimStart('/').Replace('/', '\')
        $fullPath = [System.IO.Path]::GetFullPath((Join-Path $rootDir $rel))

        if ($method -ne 'GET' -and $method -ne 'HEAD') {
          $body = [System.Text.Encoding]::UTF8.GetBytes('Method Not Allowed')
          $hdrText = "HTTP/1.1 405 Method Not Allowed`r`nContent-Type: text/plain; charset=utf-8`r`nContent-Length: $($body.Length)`r`nConnection: close`r`n`r`n"
          $hdrBytes = [System.Text.Encoding]::ASCII.GetBytes($hdrText)
          $stream.Write($hdrBytes, 0, $hdrBytes.Length)
          $stream.Write($body, 0, $body.Length)
        } elseif (-not $fullPath.StartsWith($rootPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
          $body = [System.Text.Encoding]::UTF8.GetBytes('Forbidden')
          $hdrText = "HTTP/1.1 403 Forbidden`r`nContent-Type: text/plain; charset=utf-8`r`nContent-Length: $($body.Length)`r`nConnection: close`r`n`r`n"
          $hdrBytes = [System.Text.Encoding]::ASCII.GetBytes($hdrText)
          $stream.Write($hdrBytes, 0, $hdrBytes.Length)
          $stream.Write($body, 0, $body.Length)
        } elseif (-not (Test-Path $fullPath -PathType Leaf)) {
          $body = [System.Text.Encoding]::UTF8.GetBytes('404 Not Found')
          $hdrText = "HTTP/1.1 404 Not Found`r`nContent-Type: text/plain; charset=utf-8`r`nContent-Length: $($body.Length)`r`nConnection: close`r`n`r`n"
          $hdrBytes = [System.Text.Encoding]::ASCII.GetBytes($hdrText)
          $stream.Write($hdrBytes, 0, $hdrBytes.Length)
          $stream.Write($body, 0, $body.Length)
        } else {
          $ext = [System.IO.Path]::GetExtension($fullPath).ToLowerInvariant()
          $mime = if ($mimeMap.ContainsKey($ext)) { $mimeMap[$ext] } else { 'application/octet-stream' }
          $bytes = [System.IO.File]::ReadAllBytes($fullPath)
          $hdrText = "HTTP/1.1 200 OK`r`nContent-Type: $mime`r`nContent-Length: $($bytes.Length)`r`nCache-Control: no-cache`r`nConnection: close`r`n`r`n"
          $hdrBytes = [System.Text.Encoding]::ASCII.GetBytes($hdrText)
          $stream.Write($hdrBytes, 0, $hdrBytes.Length)
          if ($method -eq 'GET') {
            $stream.Write($bytes, 0, $bytes.Length)
          }
        }
        $stream.Flush()
      } catch {} finally {
        $client.Close()
      }
    }
  } finally {
    $listener.Stop()
  }
}
