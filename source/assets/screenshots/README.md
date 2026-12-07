# Davy Desktop / CLI 官方與實測截圖素材目錄

> 本資料夾集中存放內部 Training（HTML / PPT）所需的關鍵圖片參考，後續各層實測新增的實機截圖也統一放於此處並於本表登記。

---

## 一、Davy Desktop 核心介面（Layer 1 必放）

| 檔名 | 畫面說明 | 建議使用章節 |
| :--- | :--- | :--- |
| `davy-mark-light.png` / `davy-mark-dark.png` | Davy 官方品牌識別 Logo（亮/暗版） | 封面頁、頁首與品牌標誌 |
| `desktop-tour.webp` | 首次啟動 Quick Tour：標出側邊欄 `Code \| Docs` 雙工作區切換鈕 | 快速上手：3 分鐘認識介面 |
| `desktop-docs-home.webp` | **Docs 模式首頁**：四大常用入口（寫報告、寫文件、做簡報、分析試算表）與 `Template: Lenovo` | Layer 1：QA 最常用的 Docs 模式 |
| `desktop-docs-deck.webp` | **Docs Canvas 實戰（簡報）**：左邊對話、右邊即時預覽 Lenovo 紅黑風格 PPT（含簡報備忘稿與全螢幕播放） | Layer 1：一鍵產出 Lenovo 風格測試報告 |
| `desktop-docs-memo.webp` | **Docs Canvas 實戰（Word）**：紅標題、重點摘要框與表格排版 | Layer 1：測試計畫 / 異常說明書 |
| `desktop-docs-sheet.webp` | **Docs Canvas 實戰（Excel）**：公式列 `=SUM(...)`、紅色表頭與匯總列，可直接在 Canvas 編修儲存 | Layer 1：測試數據統計與案例表 |
| `desktop-code-home.webp` | **Code 模式首頁**：專案資料夾對話列表、下方顯示 `Agent Main`、`Model`、`Thinking`、`Shell Sandboxed` | Layer 1：自動化腳本與程式輔助 |
| `desktop-code-fix.webp` | **Code 模式修 Bug**：顯示程式碼 Diff、自動跑完測試（OK）與勾選完成的計畫清單 | 基礎原理：Agent 迴圈（Plan → Act → Verify） |
| `desktop-code-explain.webp` | **Child Agents 與工作面板（`Ctrl+J`）**：顯示子代理執行進度與結果彙整 | 基礎原理：多代理人協作 |

---

## 二、安全、權限與外部設定介面（原理科普 & Layer 1～3 教學必放）

| 檔名 | 畫面說明 | 建議使用章節 |
| :--- | :--- | :--- |
| `desktop-code-shell.webp` | **Shell 晶片選單**：`Disabled` / `Sandboxed` / `Full system` 三段隔離模式 | 基礎原理：企業資安與沙盒機制 |
| `desktop-code-ask.webp` | **權限確認卡**：`git push` 等高風險操作跳出 `Deny / Deny with feedback / Allow` 並顯示盾牌圖示 | 基礎原理：安全紅線與人工審核 |
| `desktop-settings-sources.webp` | **Settings → External sources**：一次看懂 Jira、Confluence、MCP Servers、Web Search 設定介面 | Layer 1 & Layer 2：串接公司系統與 MCP |
| `desktop-settings-skills.webp` | **Settings → Skills**：技能開關、`New skill` 與 `Import folder…` 一鍵匯入按鈕 | Layer 3：匯入 QA 專屬 Skills 包 |
| `desktop-settings-models.webp` | **Settings → Models**：預設模型、Default Mode（Docs/Code）、Lenovo 模板切換 | 基礎原理：模型選擇與個人化 |
| `desktop-settings-shell.webp` | **Settings → Shell & permissions**：Allowed programs 白名單與 YOLO 模式開關 | 基礎原理：進階權限控管 |
| `desktop-settings-general.webp` | **Settings → General**：深淺主題、繁體中文介面與回覆語言設定 | 快速上手：切換繁體中文介面 |
| `desktop-settings-account.webp` | **Settings → Account**：加密憑證保險箱說明（預設免填金鑰即可使用） | 基礎原理：免認證上手與憑證安全 |
| `desktop-settings-usage.webp` | **Settings → Usage**：7 天內對話數、Token 用量與各模型分佈統計 | 管理者 / 個人用量觀察 |
| `desktop-feedback.webp` | **內建 Feedback 面板**：免離開軟體直接回報 Bug 或建議給 Davy 團隊 | 排錯與回饋管道 |
| `desktop-bulletin.webp` | **系統公告橫幅**：閘道維護或重大版本更新通知 | 日常使用須知 |

---

## 三、CLI / TUI 進階參考（給 Power User / Level 2-3 同仁）

| 檔名 | 畫面說明 | 建議使用章節 |
| :--- | :--- | :--- |
| `tui-sources.webp` | CLI `/sources` 外部來源總覽 | 進階 CLI 附錄 |
| `tui-sandbox.webp` | CLI `/sandbox` 沙盒與允許程式清單 | 進階 CLI 附錄 |
| `tui-skills.webp` | CLI `/skills` 技能清單與開關 | 進階 CLI 附錄 |
| `tui-usage.webp` | CLI `/usage` Token 用量統計 | 進階 CLI 附錄 |
