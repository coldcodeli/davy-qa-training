# Davy Desktop + 全套 QA 工具｜零基礎從頭安裝完全指南（Single Master Setup Guide）

> **適用對象**：剛聽完內部 Training、回到座位要在 **公司 Windows 11 筆電（免 Admin 權限）** 上從零裝好 **Davy Desktop + Davy CLI + Jira + Confluence + ADO MCP + Azure CLI + Playwright + Fetch +（選配）Windows-MCP** 的 QA / 驗證測試同仁。  
> **預估耗時**：10～15 分鐘（可依下方 **分級路線** 挑選：只想先用 Level 1 只要完成 Stage 1～2，約 3 分鐘即可開工！）  
> **實測驗證基準**：2026-12-01（Lenovo 內網環境，Davy Desktop `0.1.0+202611242050`、Node `v24+`、Azure CLI `2.93+`、`uv 0.11+`）

---

## 分級導入速查：你需要做到哪一關？

| 等級 | 你會獲得的能力 | 只需完成 | 預估時間 |
| :--- | :--- | :--- | :---: |
| **Level 1（全員必備）** | Davy Desktop + 繁中介面 + 原生 Jira（唯讀）+ Confluence Cloud（讀寫+diff）+ Docs 模式 Lenovo 紅黑簡報/報表 | **Stage 1 → Stage 2** | 3 分鐘 |
| **Level 2（主力 QA 推薦）** | Level 1 + **ADO MCP**（Zero-PAT 查 Test Plan/Bug/Build Log）+ **Azure CLI**（撈手動 Test Run 附件）+ **Playwright MCP**（BMC Web UI/截圖）+ **Fetch MCP**（讀技術文件） | **Stage 0 → Stage 5** | 12 分鐘 |
| **Level 3（進階選配）** | Level 2 + 安全硬化版 **Windows-MCP**（預設關閉、需操控無 API 傳統桌面測試軟體時再開啟） | Stage 4 額外多跑 2 行 | +2 分鐘 |

---

## Stage 0｜Windows 前置環境檢查與安裝（Level 2 / 3 必做）

### 0-1. 開啟 PowerShell 與網路確認
1. **確認已連上 Lenovo 公司內網或企業 VPN**（`davy.labs.lenovo.com` 與 `jira1.labs.lenovo.com` 皆為內網位址，未連 VPN 會無法下載或連線）。
2. 按 **`Win + X`** → 選擇 **「終端機（Terminal）」** 或 **「Windows PowerShell」**（**不需要**「以系統管理員身分執行」）。
3. 若首次在公司筆電執行腳本遭 PowerShell 權限阻擋（例如無法執行 `npx.ps1` 或安裝腳本），先執行以下一行放行目前使用者的遠端簽章腳本：

```powershell
Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned -Force
```

### 0-2. 一鍵檢查本機缺少哪些前置工具
直接貼上執行，看看哪些顯示 `❌ 尚未安裝`：

```powershell
Write-Host "=== 前置環境快速健檢 ===" -ForegroundColor Cyan
if (Get-Command node -ErrorAction SilentlyContinue) { Write-Host "✅ Node.js: $(node -v)" -ForegroundColor Green } else { Write-Host "❌ Node.js 尚未安裝（需 20+）" -ForegroundColor Red }
if (Get-Command az -ErrorAction SilentlyContinue)   { Write-Host "✅ Azure CLI: $((az version | ConvertFrom-Json).'azure-cli')" -ForegroundColor Green } else { Write-Host "❌ Azure CLI 尚未安裝" -ForegroundColor Red }
if (Get-Command uv -ErrorAction SilentlyContinue)   { Write-Host "✅ uv: $(uv --version)" -ForegroundColor Green } else { Write-Host "❌ uv 尚未安裝" -ForegroundColor Red }
$chromeCheck = @(
  "C:\Program Files\Google\Chrome\Application\chrome.exe",
  "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe",
  "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe"
) | Where-Object { Test-Path $_ } | Select-Object -First 1
if ($chromeCheck) { Write-Host "✅ Chrome: $chromeCheck" -ForegroundColor Green } else { Write-Host "❌ Google Chrome 尚未安裝" -ForegroundColor Red }
```

### 0-3. 缺哪個就裝哪個（免手動找網頁）

```powershell
# 1. 安裝 Node.js 20+ LTS（供 ADO MCP 與 Playwright MCP 使用）
winget install -e --id OpenJS.NodeJS.LTS

# 2. 安裝 Azure CLI（供 Zero-PAT 企業帳號登入與撈取手動 Test Run 附件 Log）
winget install -e --id Microsoft.AzureCLI

# 3. 安裝 uv（Python 獨立工具管理器，免 Admin，自動避開 Intel System Debugger Python 衝突）
irm https://astral.sh/uv/install.ps1 | iex

# （確保 %USERPROFILE%\.local\bin 加入 PATH，讓後續 mcp-server-fetch / windows-mcp 可被 Davy 找到）
uv tool update-shell

# 4. （若缺少）安裝 Google Chrome（供 Playwright MCP 復用，省去額外下載 300MB 瀏覽器）
winget install -e --id Google.Chrome
```

> ⚠️ **必做動作**：裝完任何一項上述工具後，請**關閉目前的 PowerShell 視窗並重新開一個新的 PowerShell**，新的 `PATH` 環境變數才會生效！  
> 💡 **小提醒**：若公司政策限制 `winget`，也可改至官網下載使用者安裝包（Node.js: `https://nodejs.org/`、Azure CLI: `https://aka.ms/installazurecliwindows`）。

---

## Stage 1｜安裝 Davy Desktop 與 Davy Code CLI（免 Admin）

> **架構說明**：**Davy Desktop**（日常 GUI 操作入口）與 **Davy Code CLI**（命令列掛載複雜 MCP 與快速診斷工具）共用同一份全域設定 `%APPDATA%\davy\davy.json`、加密憑證保險箱 `%LOCALAPPDATA%\davy\vault.json` 與對話資料庫 `%LOCALAPPDATA%\davy\davy.db`。  
> 註：以下官方安裝腳本使用內網 `http://davy.labs.lenovo.com/...` 端點（開發先行版說明頁為 `https://davy.labs.lenovo.com/code/desktop`），全程免系統管理員權限，也不需要另外申請 API Key。

### 1-1. 安裝 Davy Desktop（所有 QA 同仁必裝）
```powershell
# 互動安裝（安裝於 %LOCALAPPDATA%\Programs\Davy Desktop 並建立開始功能表捷徑）
irm http://davy.labs.lenovo.com/code/desktop/install.ps1 | iex

# 若要靜默略過確認提示（適合寫進批次腳本）：
# $env:DAVY_YES=1; irm http://davy.labs.lenovo.com/code/desktop/install.ps1 | iex
```
- **日後更新方式**：開發先行版無內建自動更新按鈕，直接重跑同一行指令覆蓋升級即可（所有歷史對話、設定與保險箱憑證都會完整保留）。

### 1-2. 安裝 Davy Code CLI（Level 2 / 3 必裝，供 `davy mcp add` 使用）
```powershell
# 安裝 Davy Code CLI
irm http://davy.labs.lenovo.com/code/install-davy-code.ps1 | iex
```
> ⚠️ **裝完請重開一個新的 PowerShell 視窗**，再執行以下指令驗證 CLI 已就緒：

```powershell
davy --version
```
（應顯示類似 `davycode 0.1.0+...`；若出現「無法辨識 `davy`」，代表還沒重開 PowerShell 或 `%USERPROFILE%\.local\bin` 尚未載入。）

### 1-3. 首次開啟 Davy Desktop 建議個人化設定（30 秒）
開啟 **Davy Desktop**，點擊左下角 **Settings**：
1. **General → Window Language**：切換為 **`繁體中文`**（亦可調整 `Appearance` 深/淺主題）。
2. **Models**：確認預設模型（推薦日常深度分析與報表選 `davy/mistral-large-4`，追求 5 倍速快速查資料可切 `davy/laguna-s-2.1`，超長 Log＋多截圖選 `davy/nemotron-3.5-super-vl`），並確認 `Docs template` 為 **`Lenovo`**。
3. 記住左上角 **`<> Code | Docs`** 雙工作區差別：
   - 要產出 **Word / PPT / Excel** 檔案 → 務必切到 **`Docs`** 模式！
   - 要分析大型 Log、寫腳本、跑子代理 → 切到 **`Code`** 模式（Code 模式僅內建 HTML 報告 `create_report`）。

---

## Stage 2｜串接原生 Jira 與 Confluence Cloud（不需外掛！）

> **重要釐清**：
> - **Jira**（企業內部 Data Center 站台）同時支援 **Desktop GUI** 與 **CLI (`davy jira login`)** 兩種設定方式，只需 **Personal Access Token（PAT）**。
> - **Confluence Cloud** 目前**沒有 `davy confluence` CLI 指令**，**必須透過 Davy Desktop GUI 設定**，且因為是 Atlassian Cloud，**除了 API Token 外還必須填入你的 Atlassian 登入 Email**！

### 2-1. 串接公司 Jira（唯讀）— 推薦在 Davy Desktop GUI 設定
1. 在 **Davy Desktop** 點左下角 **Settings → External sources**。
2. 找到 **Jira** 區塊，依下表填寫：

| 欄位 | 填寫內容 |
| :--- | :--- |
| **Name** | `default` |
| **Jira URL** | `https://jira1.labs.lenovo.com` |
| **Personal access token** | 點擊右側 **`Create a token ↗`** 按鈕 → 瀏覽器會自動開啟公司 Jira 的 Personal Access Tokens 頁面 → 點 **Create token** 命名（如 `davy-desktop`）並複製產生的 Token → 貼回此欄位 |

3. 點擊 **`Connect`**，顯示已連線即完成（Token 會以 AES-256-GCM 加密鎖在本機 `%LOCALAPPDATA%\davy\vault.json`，AI 模型永遠看不到你的 Token）。
4. **CLI 驗證（或替代登入方式）**：
```powershell
# 檢查 Jira 連線狀態（正常應回傳你的帳號名稱與 5 個內建工具）
davy jira status

# （選用）若偏好純 CLI 登入 Jira：
# davy jira login --instance default --url https://jira1.labs.lenovo.com
```

### 2-2. 串接公司 Confluence Cloud（讀寫 + 寫入前顯示 Diff 確認）— 必用 Desktop GUI
1. 仍在 **Davy Desktop → Settings → External sources**，往下捲動至 **Confluence** 區塊，依下表填寫：

| 欄位 | 填寫內容 | 注意事項 |
| :--- | :--- | :--- |
| **Name** | `default` | 預設第一筆即為主要站台 |
| **Confluence URL** | `https://lenovo-pa-fw.atlassian.net/wiki` | ⚠️ **務必包含結尾的 `/wiki`**（Atlassian Cloud 規定） |
| **Atlassian account email (Cloud only)** | 你的公司 Atlassian Email（例如 `yourname@lenovo.com`） | ⚠️ **Cloud 必填！**漏填會驗證失敗 |
| **Personal access token, or Cloud API token** | 點擊右側 **`Create a token ↗`** → 進入 Atlassian Account Security 的 API Tokens 頁面 → 點 **Create API token**（命名如 `davy-desktop`）→ 複製並貼回此欄位 | 與 Jira PAT 是不同把 Token，切勿混用 |

2. 點擊 **`Connect`**，顯示已連線即完成！
3. **驗證**：回到 Davy Desktop 對話框，輸入一句唯讀測試：  
   > 「幫我用 Confluence 搜尋 `Davy` 空間裡最新的 3 篇頁面標題。」

---

## Stage 3｜Zero-PAT 登入 Azure 並掛載 Microsoft ADO MCP

> 透過公司帳號執行一次 `az login` 完成 SSO，即可同時驅動 **ADO MCP**（80% 日常查詢／Bug 附件／Build Log）與 **Azure CLI**（20% 手動 Test Point 與 Test Run 附件下載），全程 **Zero-PAT**、不用手動申請與定期更新 PAT！

### 3-1. 登入 Microsoft Tenant（`azurecsi` 所屬租戶）
```powershell
# 登入 azurecsi.visualstudio.com 所在的 Microsoft Entra Tenant
# 加上 --allow-no-subscriptions，避免沒有 Azure 付費訂閱的純 ADO QA 帳號登入報錯！
az login --tenant 72f988bf-86f1-41af-91ab-2d7cd011db47 --allow-no-subscriptions

# 確認目前登入身分正確
az account show --query "{user:user.name, tenantId:tenantId, sub:name}" -o table

# 驗證 ADO Access Token 可正常取得（只印出過期時間，絕不印出 Token 本體！）
az account get-access-token --resource "499b84ac-1321-427f-aa17-267ca6975798" --query expiresOn -o tsv

# （選用）安裝 azure-devops CLI 擴充套件
az extension add --name azure-devops
```
> 💡 **為什麼 Tenant ID 是 `72f988bf-86f1-41af-91ab-2d7cd011db47`？**  
> 這是 `azurecsi.visualstudio.com` 所在的 Microsoft Entra ID 租戶（與 Lenovo 本身租戶不同），指定它才能正確取得存取 `azurecsi/Dev` 專案的授權。

### 3-2. 掛載 ADO MCP 至 Davy（擇一執行即可）

#### ✅ 選項 A｜QA 防誤觸瘦身版（團隊推廣推薦）
只載入 QA 必用的 6 個模組（`core`、`work-items`、`test-plans`、`pipelines`、`search`、`wiki`），**刻意拿掉 `Repos` 與 `AdvSec`**，既省 Token 又避免誤觸 Git 程式碼庫：

```powershell
davy mcp add ado --global --force --command "npx -y @azure-devops/mcp azurecsi -a azcli -t 72f988bf-86f1-41af-91ab-2d7cd011db47 -d core work-items test-plans pipelines search wiki"
```

#### 🧰 選項 B｜標準全功能版（44 工具全開）
若進階 QA 同時需要查 Git Repos PR / Commit，改執行這行（Davy 仍會自動啟用 `defer: auto` 將 Token 從 19,273 壓縮至 8,639）：

```powershell
davy mcp add ado --global --force --command "npx -y @azure-devops/mcp azurecsi -a azcli -t 72f988bf-86f1-41af-91ab-2d7cd011db47"
```

> 📝 **版本工具數提示**：安裝「選項 A 瘦身版」時，`davy mcp list` 顯示的 `ado` 工具數會少於「選項 B 標準版（44 工具）」，兩者皆屬正常，看到 `✓ ado connected` 即代表成功！

---

## Stage 4｜掛載 Playwright、Fetch 與（選配）安全硬化版 Windows-MCP

### 4-1. Playwright MCP（BMC Web UI 自動化與全頁截圖）
以下腳本會**自動偵測公司筆電上的 Chrome 安裝位置**（涵蓋 `Program Files`、`Program Files (x86)` 與 `%LOCALAPPDATA%`）並轉成無空白的 **Windows 8.3 短路徑**，直接復用本機 Chrome（免額外下載 300MB 瀏覽器，也徹底避開 `npx.cmd` 空白字元斷裂雷區）：

```powershell
# 1. 自動尋找本機 Google Chrome 並轉成 Windows 8.3 短路徑
$chromeCandidates = @(
  "C:\Program Files\Google\Chrome\Application\chrome.exe",
  "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe",
  "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe"
)
$chromePath = $chromeCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $chromePath) {
  throw "找不到 Google Chrome，請先執行 'winget install -e --id Google.Chrome' 後重跑本步驟。"
}
$fso = New-Object -ComObject Scripting.FileSystemObject
$chromeShort = $fso.GetFile($chromePath).ShortPath
Write-Host "已取得 Chrome 8.3 短路徑：$chromeShort" -ForegroundColor Green

# 2. 掛載 Playwright MCP（無頭模式 --headless；若需親眼看畫面或手動登入公司 SSO，移除最後的 --headless 即可）
davy mcp add playwright --global --force --command "npx -y @playwright/mcp@latest --executable-path $chromeShort --headless"
```

> 💡 **實戰 Prompt 小技巧**：在公司 Windows 筆電上，Davy 內建的 Edge `browser` 工具容易因企業 Edge Profile 限制而失敗（exit code 1）。請 AI 抓網頁或開 BMC Web UI 時，**建議在 Prompt 中明確指定「用 Playwright MCP 開啟...」**，避免模型優先呼叫內建 Edge 工具！

### 4-2. 官方 Fetch MCP（精讀公開技術文件轉 Markdown，僅 120 Tokens）
採用 `uv tool install --python 3.12`，獨立隔離執行環境，徹底避開硬體/韌體筆電常見的 **Intel System Debugger Python DLL 衝突（`0xC0000142`）**：

```powershell
# 1. 透過 uv 安裝獨立 Python 3.12 執行檔（免 Admin，約 1～2 秒完成）
uv tool install --python 3.12 --force mcp-server-fetch

# 2. 掛載至 Davy 全域設定（僅 1 個工具、延遲載入 120 tokens、免 API Key）
davy mcp add fetch --global --force --command "mcp-server-fetch"
```
> 🚫 **合規提醒**：請勿安裝免費爬蟲式搜尋（如 `duckduckgo-mcp-server`），公司共用對外 IP 會遭反機器人機制封鎖。若需關鍵字聯網搜尋，請改用公司內部 **SearXNG**（填入 `Settings → External sources → Web search`）或合法免費額度 API（Tavily / Brave Search MCP）。

### 4-3. （Level 3 進階選配）Windows-MCP 安全硬化版（預設關閉）
只有在需要操控**沒有 API 的傳統 Windows 桌面測試軟體／燒錄工具**時才需要安裝。**務必加上 `--exclude-tools PowerShell,Registry,FileSystem,Process` 與 `--disabled`**，拔除會繞過 Davy OS Sandbox 的 4 個高危系統工具，且平時保持停用：

```powershell
# 1. 安裝獨立隔離版 windows-mcp
uv tool install --python 3.12 --force windows-mcp

# 2. 以「安全硬化（僅保留 16 個純 GUI 工具）+ 預設停用」掛載至 Davy
davy mcp add windows-mcp --global --force --disabled --command "windows-mcp serve --exclude-tools PowerShell,Registry,FileSystem,Process"
```
- **何時開啟**：需要操控傳統桌面工具 GUI 時，在已解鎖的前景 **Davy Desktop** 中前往 **Settings → External sources → MCP servers** 將 `windows-mcp` 切為 **`On`**，用完立即切回 **`Off`**（或重啟 Davy Desktop 也會自動恢復預設 `Off`）。

---

## Stage 5｜重啟 Davy Desktop、全套驗收與新手排錯 Top 6

### 5-1. ⚠️ 必做：完整關閉並重啟 Davy Desktop！
> **重要架構事實（已實測驗證）**：雖然 CLI 的 `davy mcp add` 會直接寫入共用設定檔 `%APPDATA%\davy\davy.json`，但**已經開著的 Davy Desktop 不會熱重載新掛上的 MCP！**  
> 跑完 Stage 3～4 後，請**完整關閉 Davy Desktop 視窗（確認工作列未殘留）再重新啟動**，新裝的 `ado`、`playwright`、`fetch`、`windows-mcp` 才會真正載入並出現在 **Settings → External sources → MCP servers** 中。

### 5-2. 一鍵終端機健康檢查
```powershell
# 1. 檢查全部 MCP 連線狀態
davy mcp list

# 2. 檢查原生 Jira 狀態
davy jira status
```
**預期正常輸出**：
- `✓ ado connected`（標準版 44 工具；瘦身版工具數較精簡，只要 `connected` 即正常）
- `✓ playwright connected`（25 工具）
- `✓ fetch connected`（1 工具）
- `○ windows-mcp disabled`（若有裝 Level 3；16 個安全硬化純 GUI 工具待命）
- `davy jira status` 顯示 `https://jira1.labs.lenovo.com` 驗證成功

### 5-3. 日常安全使用提醒：Shell 模式與「重啟會重置」的項目
- **Shell 三段模式（對話框下方 `Shell` 晶片）**：
  - 平常只用 Jira / Confluence / ADO MCP / Playwright / Fetch → 維持最安全的 **`Disabled`** 即可！
  - 需要請 Davy 跑 Python 算數據或跑 `az` PowerShell 腳本撈手動 Test Run 附件 → 切到 **`Sandboxed`**。
  - **禁止隨意開啟 YOLO 模式**或長期停留在 `Full system`。
- **兩個「重啟 Davy Desktop 後會自動恢復預設」的保護機制**：
  1. **Settings → Shell & permissions → Allowed programs / YOLO mode**：介面明示 *「last until Davy restarts」*，重開 Davy 後需重新核准（遇到確認卡點一次 `Allow` 即可）。
  2. **Settings → External sources → MCP servers 的 `On / Off` 臨時切換**：介面明示 *「Turning one off lasts until Davy restarts」*，重開後會回到 `davy.json` 的 `enabled` 預設值（這也保證了 `windows-mcp` 就算忘記關，重開後依然自動回到安全關閉狀態）。

### 5-4. 新手排錯 Top 6 速查表

| 常見報錯 / 現象 | 根因 | 一行解法 |
| :--- | :--- | :--- |
| **`davy` / `node` / `az` / `uv` / `mcp-server-fetch` 無法辨識為指令** | 剛裝完新工具，`PATH` 還沒載入目前終端機 | **關閉並重開 PowerShell**；若仍找不到 `mcp-server-fetch`，執行 `uv tool update-shell` 後再重開 PowerShell |
| **`az login` 報錯 `No subscriptions found`** | QA 帳號只有 ADO 權限，沒有 Azure 付費訂閱 | 加上參數重登：`az login --tenant 72f988bf-86f1-41af-91ab-2d7cd011db47 --allow-no-subscriptions` |
| **ADO MCP 或 `az` 腳本突然驗證失敗 / 401** | Entra ID Token 過期（約 1 小時自動續期，休眠久了可能失效） | 重跑一次 `az login --tenant 72f988bf-86f1-41af-91ab-2d7cd011db47 --allow-no-subscriptions` |
| **`davy mcp list` 都顯示 `connected`，但 Davy Desktop 裡看不到** | Davy Desktop 在執行 `davy mcp add` 之前就已經開著 | **完整關閉 Davy Desktop 再重新開啟**，檢查 `Settings → External sources → MCP servers` |
| **執行 Python MCP 閃退並報錯 `0xC0000142` (`STATUS_DLL_INIT_FAILED`)** | 硬體/韌體筆電的 Intel System Debugger 內建 Python 衝突 | 改用獨立隔離版安裝：`uv tool install --python 3.12 --force <package>`（絕不用 `uvx` 抓系統 Python） |
| **改完 `davy.json` 後 Davy 無法啟動 / JSON 解析失敗** | Windows PowerShell 5.1 的 `Set-Content -Encoding UTF8` 會偷塞 **UTF-8 BOM** | 永遠用官方 `davy mcp add ... --global --force` 管理，勿用 PowerShell 5.1 手動覆寫 `davy.json` |
| **`davy upgrade` 報錯 `file changed on disk before the exec gate`** | 端點防毒掃描或舊版自更新 SHA-256 校驗衝突 | 直接重跑官方安裝指令覆蓋升級：`irm http://davy.labs.lenovo.com/code/install-davy-code.ps1 | iex` |
| **下載 `install.ps1` 或連 Jira 超時 / 無法解析主機** | 未連上公司內網或企業 VPN | 連上公司內網 / VPN 後重試 |

---

## 附錄：關鍵設定與資料檔路徑（Windows）

| 檔案 / 目錄 | 路徑 | 說明 |
| :--- | :--- | :--- |
| 全域設定檔 | `%APPDATA%\davy\davy.json` | Jira / Confluence URL、MCP 清單、預設模型（**不含密碼/Token**，不可含 UTF-8 BOM） |
| Desktop 介面設定 | `%APPDATA%\davy\desktop.json` | 視窗版面、主題、語言、上次使用的資料夾 |
| 加密憑證保險箱 | `%LOCALAPPDATA%\davy\vault.json` | AES-256-GCM 加密儲存 API Key、Jira/Confluence Token（**⚠️ 絕對不可分享給他人！**） |
| 個人 Skills 資料夾 | `%APPDATA%\davy\skills\` | 存放匯入或自製的 QA Skills（`SKILL.md`） |
| 對話資料庫 | `%LOCALAPPDATA%\davy\davy.db` | SQLite 儲存 Desktop 與 CLI 共用的所有歷史對話 |
| 除錯紀錄檔 | `%LOCALAPPDATA%\davy\log\` | 若遇到異常回報 Feedback 或排查問題可查看最新 `.log` 與 `davy-desktop.log` |

> 📚 **延伸閱讀（深度原理解說與進階腳本）**：
> - `training/presentation.html` — 現場簡報主檔（含互動式 Take-Home Setup Cheat Sheet）
> - `training/modules/01-foundations.html` — Module 01：AI 基礎原理、資安沙盒與三大模型實測
> - `training/modules/02-ado-and-cli.html` — Module 02：ADO MCP + Azure CLI 雙劍合璧與三段式撈 Log 腳本
> - `training/modules/03-browser-web-computer-use.html` — Module 03：Playwright、Fetch 與 Windows-MCP 安全硬化實戰
