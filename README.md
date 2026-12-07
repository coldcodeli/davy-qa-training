# Lenovo ISG QA — Davy AI 訓練簡報

## 目錄結構

| 路徑 | 說明 |
|---|---|
| `index.html`, `presentation-standalone.html` | GitHub Pages 發佈用的單檔簡報（圖片已內嵌） |
| `modules/*-standalone.html` | 深度參考手冊 01–03（單檔版） |
| `COMPLETE_SETUP_GUIDE.md` | 完整安裝設定指南 |
| `Start-LAN-Server.ps1`, `啟動內網簡報網址.bat`, `README_跨電腦使用說明.txt` | 在內網分享簡報的工具 |
| `source/training/` | 可編輯原始檔：`presentation.html`、`modules/`、Prompt 文件、`archive/`、`tools/` |
| `source/assets/`, `source/docs/` | 原始檔引用的截圖素材 |

## 重新產生單檔簡報

編輯 `source/training/presentation.html` 後，在 repo 根目錄執行：

```powershell
python source/training/tools/Build-Standalone.py
```

會更新根目錄的 `index.html` 與 `presentation-standalone.html`。

> 原始錄影檔 `source/training/tools/raw/*.mkv`（約 73MB）未納入版本控制。
