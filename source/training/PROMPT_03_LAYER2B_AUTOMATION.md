# 委派任務指令｜產出 Module 03：瀏覽器、聯網與桌面自動化實戰模組（`03-browser-web-computer-use.html`）

> **使用方式**：開新對話並切換為 **Hydrogen Extra High**，直接複製以下分隔線內的完整指令貼上送出。產出後會建立 `training/modules/03-browser-web-computer-use.html`，並與 `02-ado-and-cli.html` 自動雙向串連！

---

```text
請幫我建立 Lenovo ISG QA / 驗證測試團隊內部 Training 的第三個獨立 HTML 模組，目標檔案路徑：
C:\Users\lhuang36\.gemini\antigravity\scratch\davy-training\training\modules\03-browser-web-computer-use.html

【請先讀取以下專案檔案作為唯一事實來源與視覺風格基準】：
1. 視覺風格與元件基準（沿用一致的 CSS 變數、Lenovo #E2231A 主題色、亮/暗主題切換、側邊欄、一鍵複製與 Lightbox）：
   C:\Users\lhuang36\.gemini\antigravity\scratch\davy-training\training\modules\01-foundations.html
   （若 `02-ado-and-cli.html` 已存在也請一併讀取確認導覽結構）
2. Layer 2-B 完整實測報告：
   C:\Users\lhuang36\.gemini\antigravity\scratch\davy-training\docs\layer2b-automation-report.md
3. Layer 2-B 安裝與硬化指令集：
   C:\Users\lhuang36\.gemini\antigravity\scratch\davy-training\configs\layer2b-commands.md
4. 專案進度總表：
   C:\Users\lhuang36\.gemini\antigravity\scratch\davy-training\PROJECT_STATUS.md

【設計與串連要求】：
- 離線單檔（純內嵌 CSS + Vanilla JS），與 Module 01 / 02 風格 100% 統一。
- 頂部與底部加入上一章連結（`./02-ado-and-cli.html`）與下一章預告（`Module 04：Layer 3 QA 專屬 Skills 大腦打包與一鍵匯入`）。
- 若 `02-ado-and-cli.html` 已存在，請順手啟用其頁尾「下一章」連結指向 `./03-browser-web-computer-use.html`。
- 圖片引用使用相對路徑：官方截圖在 `../../assets/screenshots/`（如 `desktop-settings-sources.webp`、`desktop-code-ask.webp`），本次 Playwright 無頭實機截圖在 `../../docs/layer2-demo/playwright_davy_desktop.png`！

【`03-browser-web-computer-use.html` 必須包含的 6 個核心章節】：
1. **Hero 封面與「三種自動化武器」選型矩陣**：
   - 一眼看懂 QA 什麼時候用 **Playwright MCP（網頁/BMC Web UI）**、什麼時候用 **Fetch MCP（公開技術規格書）**、什麼時候才開 **Windows-MCP（無 API 傳統桌面測試工具）**，並標示各自的 Token 成本（Davy `defer: auto` 實測數字）與安全等級（Level 2 vs Level 3 進階選配）。
2. **2B-1｜Browser Use：Playwright MCP 實戰與公司筆電避雷**：
   - 說明為什麼在 Davy 原生 Edge 無頭啟動受限後，改掛微軟官方 `@playwright/mcp`（25 工具、3,081 deferred tokens）。
   - 重點拆解實測踩過的 **Chrome 系統層路徑＋Windows 8.3 短路徑（`C:\PROGRA~1\...`）避開 `npx` 空白字元斷裂**，附上一鍵複製 PowerShell 安裝指令（含 `--headless` vs 可視視窗切換說明）。
   - 展示我們實機用 Playwright 拍回來的截圖（`../../docs/layer2-demo/playwright_davy_desktop.png`，支援點擊 Lightbox 放大）與 3 個 QA 應用場景（BMC Web UI 狀態檢查、自動化填表截圖、產出 E2E 腳本）。
3. **2B-2｜聯網與文件精讀：為什麼棄用爬蟲搜尋、改採 Fetch + 正規 API？**：
   - 真實呈現我們實測 `duckduckgo-mcp-server` 在公司共用 IP 觸發反機器人偵測的經驗，強調企業合規原則（絕不繞過反爬蟲）。
   - 介紹超輕量官方 **`mcp-server-fetch`**（僅 1 工具、120 deferred tokens，33 秒精準解析 `kernel.org` Linux PCIe AER 規格文件），附一鍵安裝指令。
   - 列出正規關鍵字聯網搜尋建議：公司內部 **SearXNG**（Davy 原生欄位）或官方免費額度 API（Tavily / Brave Search）。
4. **2B-3｜Computer Use：Windows-MCP 安全硬化與安全紅線**：
   - 用精美的 inline SVG 展示 **「硬化前後對比」**：預設 20 工具內含 `PowerShell / Registry / FileSystem / Process`（高風險、會繞過 Davy 沙盒） → 加上 `--exclude-tools PowerShell,Registry,FileSystem,Process` 降為 **16 個純 GUI 工具**，且平時設為 **`--disabled`（預設關閉）**，要用時才在 Davy Desktop `Settings → External sources` 一鍵打開！
   - 清楚標註兩大 Windows 實務限制（來自本次實測）：① 必須在**前景已解鎖的桌面（Davy Desktop）**執行（背景無頭行程看不到視窗）；② 受 Windows **UIPI** 保護，無法點擊以系統管理員身分執行的視窗或 UAC 彈窗。
5. **硬體 / 韌體 QA 筆電專屬踩坑排錯室（超實用！）**：
   - **雷區 ① Intel System Debugger Python 衝突（`0xC0000142`）**：完美解法 `uv tool install --python 3.12 <pkg>`（自動拉取 20MB 乾淨隔離 Python、免 Admin、獨立 `.exe` 啟動飛快）。
   - **雷區 ② PowerShell 5.1 編輯 `davy.json` 寫入 UTF-8 BOM**：一律用 `davy mcp add` 管理，勿直接 `Set-Content -Encoding UTF8`。
6. **Backup 專區：Office 365（Outlook / Teams / SharePoint / OneDrive）**：
   - 說明目前因 IT 尚未提供 Entra ID 註冊資訊，暫列 Backup；同步給 QA 同仁一個零等待的短期務實解法——直接把 OneDrive / SharePoint 同步成 Windows 本機資料夾，在 Davy Desktop 用 `Open folder…` 就能立刻讀取分析！

完成後請檢查 HTML/JS 語法與所有相對圖片路徑是否正確。
```
