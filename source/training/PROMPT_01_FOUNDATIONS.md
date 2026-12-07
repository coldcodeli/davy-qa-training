# 委派任務指令｜產出 Davy AI 內部 Training 基礎原理科普模組（`01-foundations.html`）

> **使用方式**：開一個新對話，將模型切換為 **Hydrogen Extra High**（或你偏好的頂規前端/撰寫模型），直接複製以下分隔線內的完整指令貼上送出即可。產出完成後會直接寫入專案的 `training/modules/01-foundations.html`。

---

```text
請幫我建立 Lenovo ISG QA / 驗證測試團隊內部 Training 的第一個獨立 HTML 模組，目標檔案路徑：
C:\Users\lhuang36\.gemini\antigravity\scratch\davy-training\training\modules\01-foundations.html

【請先讀取以下專案資料作為唯一事實來源（Single Source of Truth），不要自行編造規格或數據】：
1. C:\Users\lhuang36\.gemini\antigravity\scratch\davy-training\PROJECT_STATUS.md
2. C:\Users\lhuang36\.gemini\antigravity\scratch\davy-training\docs\layer1-model-benchmark.md
3. C:\Users\lhuang36\.gemini\antigravity\scratch\davy-training\docs\layer1-native-report.md
4. C:\Users\lhuang36\.gemini\antigravity\scratch\davy-training\configs\layer1-commands.md
5. C:\Users\lhuang36\.gemini\antigravity\scratch\davy-training\assets\screenshots\README.md

【設計定位與風格要求】：
- 受眾：Lenovo QA / 驗證測試工程師（熟悉 BIOS/BMC/軟硬體測試與異常追蹤，但不一定熟悉 AI 底層原理）。
- 語言：道地繁體中文（台灣科技業 QA 常用術語，如「測試案例」「異常追蹤」「根因」「沙盒」「幻覺」）。
- 視覺風格：採用 **Lenovo 品牌質感**（主強調色 `#E2231A` Lenovo 紅、深灰/炭黑與淺灰中性層次、清晰無襯線字體 + 程式碼等寬字體），支援**亮/暗模式切換**、**左側/頂部章節導覽列**、**一鍵複製指令按鈕**、以及**圖片點擊放大燈箱（Lightbox）**。
- 離線可用 + 模組化：單一自包含 HTML（內嵌 CSS 與 Vanilla JS，不依賴外部 CDN 字型或 JS 套件），方便未來被外層 `training/index.html` 連結或嵌入，且圖片使用相對路徑 `../../assets/screenshots/<檔名>` 引用我們已下載的官方截圖。

【必須包含的 7 個核心內容區塊】：
1. **Hero 封面與快速上手**：
   - 為什麼選 **Davy Desktop** 當 QA 團隊統一入口（GUI 易上手、免 Admin、開發先行版免帳號認證、Docs/Code 雙模式）。
   - 內嵌官方圖 `davy-mark-dark.png` / `desktop-tour.webp` 與一行 PowerShell 安裝指令（含一鍵複製按鈕）。
2. **原理 ①｜企業級 AI 資安與沙盒機制**：
   - 外部公開 AI vs Lenovo 內網 DavyAPI Gateway（資料不外流）。
   - **AES-256-GCM 加密憑證保險箱**流程圖（用精美的 inline SVG 繪製：`模型發起請求 → Davy 開保險箱代打 API → 回傳結果給模型，Token 永不進對話`）。
   - **OS Sandbox 三段模式**（Disabled / Sandboxed / Full system）與權限確認卡，放上我們 Layer 1 的**真實護盤案例**（AI 企圖執行 `taskkill /IM msedge.exe /F` 被 Sandbox 攔截）+ 截圖 `desktop-code-shell.webp`、`desktop-code-ask.webp`、`desktop-settings-account.webp`。
3. **原理 ②｜公司提供的模型介紹與 QA 選型指南**：
   - 用白話解釋 4 大指標：**Context Window（記憶容量）**、**Reasoning/Thinking（深度思考）**、**Vision/Multimodal（看圖能力）**、**Embedding/Reranker（檢索模型）**。
   - 放入我們 Layer 1 實測完成的 **三大主力模型對照表與耗時視覺化長條圖**（`davy/mistral-large-4` 38.34s、`davy/nemotron-3.5-super-vl` 30.83s / 512K、`davy/laguna-s-2.1` 7.72s），搭配互動式「QA 情境選模型小幫手」（點選情境如「看超長 Log+截圖」「寫週報簡報」「快速問答/寫腳本」即時高亮推薦模型）+ 截圖 `desktop-settings-models.webp`。
4. **原理 ③｜從 ChatBot 到 Agent（代理人）的運作原理**：
   - 用清晰 SVG 圖解對比「傳統一問一答 ChatBot」vs「Agent 自主迴圈：`Plan 規劃 → Act 呼叫工具 → Observe 觀察結果 → Verify 驗證修正`」。
   - 介紹 Davy 雙模式（`Docs` vs `Code` — 特別標註 Word/PPT/Excel 工具僅在 Docs 模式開放）、子代理分工（`@explorer`、`@oracle`、`@fixer`）與 `Worklists` 批次處理 + 截圖 `desktop-docs-home.webp`、`desktop-docs-deck.webp`、`desktop-code-fix.webp`、`desktop-code-explain.webp`。
5. **原理 ④｜MCP 與 Skills 是什麼？（外掛生態白話解說）**：
   - 生活化比喻圖解：**模型＝大腦**、**MCP＝USB-C 萬用轉接頭（幫大腦裝上 ADO / 資料庫 / 瀏覽器等手腳）**、**Skills＝部門 SOP 說明書（教大腦照 QA 團隊規範執行）**。
   - 說明 Davy 的省 Token 設計：**MCP 延遲載入（`defer: auto`）** 與 **Skills 按需觸發** + 截圖 `desktop-settings-sources.webp`、`desktop-settings-skills.webp`。
6. **原理 ⑤｜Browser Use 與 Computer Use 原理（AI 怎麼操控網頁與桌面？）**：
   - 用對比表＋SVG 示意圖講解兩種核心技術路線：
     - **結構樹定位（DOM / Accessibility Tree / Windows UIA）**：快、精準、不吃純視覺座標、省 Token。
     - **純視覺截圖座標（Vision Clicking）**：適合無 UI 樹的客製化畫面或遠端影像，但較慢且受解析度影響。
   - 說明企業環境的實務限制與安全紅線（如鎖屏/UAC 無法操控、必須保留高風險動作人工確認）。
7. **原理 ⑥｜Memory、RAG 原理與 QA 必看常見迷思 Q&A**：
   - 白話說明 Context 滿了會自動壓縮（`/compact`）、長期記憶（Memory Graph）與本機知識庫 RAG（切塊 → Embedding → 檢索 → Rerank，並預告 Lenovo DavyAPI 內建免費提供 `llama-embed-nemotron-8b` 與 `bge-reranker-v2-m3`）。
   - **QA 血淚迷思 Q&A（折疊互動卡片）**：
     - Q1：為什麼不能讓 AI 直接「心算」測試數據？（放入我們 Layer 1 現場抓到的真實鐵證：`mistral-large-4` 把 `487/505 (96.44%)` 心算成 `497/505 (98.42%)` → 結論：算數交給工具/腳本，排版才交給 LLM！）
     - Q2：為什麼同樣的問題問兩次答案略有不同？（Temperature 與 Thinking 機制）
     - Q3：什麼時候該開新對話、什麼時候用 `/compact`？
     - Q4：為什麼在 Code 模式叫它寫 PPT 會說做不到？（必須切到 Docs 模式）
     - Q5：`davy upgrade` 失敗或 Desktop 怎麼更新？

【頁尾與擴充預留】：
- 頁尾預留「下一章預告」卡片區（Layer 1 實戰 / Layer 2 ADO & MCP 外掛 / Layer 3 QA 專屬 Skills），方便後續模組完成後直接加上連結。
- 完成後請檢查 HTML 語法與所有相對圖片路徑是否正確存在於 `C:\Users\lhuang36\.gemini\antigravity\scratch\davy-training\assets\screenshots\`。
```
