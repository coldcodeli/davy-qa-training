# 委派任務指令｜產出 Module 02：ADO MCP + Azure CLI 實戰模組（`02-ado-and-cli.html`）

> **使用方式**：開新對話並切換為 **Hydrogen Extra High**，直接複製以下分隔線內的完整指令貼上送出。產出後會建立 `training/modules/02-ado-and-cli.html`，並自動與你的 `01-foundations.html` 串連導覽！

---

```text
請幫我建立 Lenovo ISG QA / 驗證測試團隊內部 Training 的第二個獨立 HTML 模組，目標檔案路徑：
C:\Users\lhuang36\.gemini\antigravity\scratch\davy-training\training\modules\02-ado-and-cli.html

【請先讀取以下專案檔案作為唯一事實來源與視覺風格基準】：
1. 視覺與互動規範基準（請沿用其完全一致的 CSS 變數、Lenovo #E2231A 主題色、亮/暗模式切換、側邊導覽列、一鍵複製按鈕與圖片 Lightbox 元件）：
   C:\Users\lhuang36\.gemini\antigravity\scratch\davy-training\training\modules\01-foundations.html
2. Layer 2-A ADO 實戰報告：
   C:\Users\lhuang36\.gemini\antigravity\scratch\davy-training\docs\layer2-ado-guide.md
3. Layer 2-A 安裝與撈 Log 指令集：
   C:\Users\lhuang36\.gemini\antigravity\scratch\davy-training\configs\layer2-ado-commands.md
4. Backup 外掛評估指南（Memory MCP / DuckDB MCP）：
   C:\Users\lhuang36\.gemini\antigravity\scratch\davy-training\docs\layer2-backup-memory-duckdb.md
5. 專案進度總表：
   C:\Users\lhuang36\.gemini\antigravity\scratch\davy-training\PROJECT_STATUS.md

【設計與串連要求】：
- 視覺設計、字體、側邊欄與暗黑模式開關必須與 `01-foundations.html` 完全統一，維持離線單檔（純內嵌 CSS + Vanilla JS，無外部 CDN）。
- 頁面頂部與底部加入「上一章：Module 01 基礎原理科普（`./01-foundations.html`）」導覽連結，以及「下一章預告（Layer 2-B 瀏覽器／桌面自動化 & Layer 3 QA 專屬 Skills）」。
- **同時請幫我微調 `01-foundations.html` 頁尾的下一章預告卡片**，讓它能直接點擊跳轉到 `./02-ado-and-cli.html`！
- 圖片引用使用相對路徑 `../../assets/screenshots/`（如 `desktop-settings-sources.webp`、`desktop-code-shell.webp`、`tui-sources.webp`）。

【`02-ado-and-cli.html` 必須包含的 6 個核心章節】：
1. **Hero 封面與核心理念（Zero-PAT 雙劍合璧）**：
   - 為什麼 QA 團隊要串接 Microsoft ADO？解決「手動點開數十個 Test Run 找 Log、跨 Jira/ADO 核對異常」的痛點。
   - **Zero-PAT 單一登入架構圖（inline SVG）**：一次 `az login` → 共用 Entra ID Token → 同時驅動 **ADO MCP（免開 Shell 查結構/Bug 附件/Build Log）** 與 **Azure CLI（補位抓 Manual Test Point 與 Test Run 附件 Log）**。
2. **80 / 20 黃金分工表：ADO MCP vs Azure CLI 各自負責什麼？**：
   - 清楚對照 8 項 QA 撈 Log / 查資訊任務，並用視覺化標籤標出「用 ADO MCP」與「用 Azure CLI 補位」的邊界，附上記憶口訣。
3. **3 步驟開箱安裝與指令區（每段皆附一鍵複製按鈕）**：
   - Step 1：前置環境檢查與 `az login --tenant ...`（含 `azure-devops` extension）。
   - Step 2：一行指令 `davy mcp add ado ...`（提供 **標準全功能版 44 工具**，並特別設立醒目 **「防誤觸瘦身版（Backup / 團隊推廣推薦）」** Tab 切換：` -d core work-items test-plans pipelines search wiki`，清楚說明「拿掉 Repos/AdvSec 避免誤寫程式碼庫」的重要性！）。
   - Step 3：驗證 `davy mcp list`（展示 Davy 自動 `defer: auto` 將 19,273 tokens 壓到 8,639 tokens 的實測數據）並在 Davy Desktop `Settings → External sources` 確認亮燈（附截圖 `desktop-settings-sources.webp`）。
4. **QA 實戰工作流：從 Test Plan 到撈 Log（含可複製 Prompt 與 PowerShell 腳本）**：
   - 展示真實實測情境（以 `azurecsi/Dev` 的 `S21F2-DV/PV Test Plan (3305431)` → `EMMC Suite (3390201)` 結構為示範案例，強調直接指定 `planId` 與 `suiteId` 最快最準）。
   - **4 張「直接貼進 Davy Desktop 就能用」的 QA Prompt 模板卡片**（查 Suite Test Cases、抓 Bug 附件並分析 Log、撈失敗 Pipeline Build Log、結合 Azure CLI 追查 `NeedsInvestigation` 異常 Run），每張附一鍵複製。
   - **Azure CLI PowerShell 撈 Log 三段式腳本（折疊/Tab 切換）**：① 查 Suite 所有 Test Points 最新 Outcome & `lastTestRunId`、② 篩選 `NeedsInvestigation` 異常 Runs、③ 批次下載 Result / Run 附件 Log 到本機資料夾（標註固定 Resource ID `499b84ac-1321-427f-aa17-267ca6975798`）。
5. **實測踩坑避雷與企業資安亮點**：
   - 避雷 ①：`list_plans` 預設只回 100 筆 → 務必直接提供 `planId` / `suiteId`。
   - 避雷 ②：Windows PowerShell 呼叫 `az rest` 遇到網址 `&` 被 `cmd.exe` 截斷 → 改用 `Invoke-RestMethod` + `az account get-access-token` 徹底避開。
   - 避雷 ③：Shell 權限觀念（單用 ADO MCP 維持 `Disabled` 即可；呼叫 `az` 腳本需切 `Sandboxed` 並授權，附截圖 `desktop-code-shell.webp`）。
   - 資安亮點：Davy 自動用 `<untrusted source="mcp:ado">` 包裹外部回傳資料，防止工單或 Log 內含 Prompt Injection！
6. **延伸擴充（Backup 評估區）：Memory MCP 與 DuckDB MCP**：
   - 精簡卡片呈現兩個目前列為 Backup、未來按需加掛的外掛：
     - **Memory MCP（高優先 Backup）**：跨對話記住專案 Plan/Suite ID 與 Known Issues，解決開新對話失憶痛點。
     - **DuckDB MCP（Backup）**：免開 Shell 即可對大型測試 CSV 下 SQL，根治 Module 01 抓到的 AI 心算翻車問題。

完成後請驗證所有圖片相對路徑、HTML/JS 語法，以及 `01-foundations.html` ↔ `02-ado-and-cli.html` 的雙向超連結都能正常運作。
```
