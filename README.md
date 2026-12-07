# Lenovo ISG QA — Davy AI 訓練簡報

## 目錄結構

| 路徑 | 說明 |
|---|---|
| `index.html`, `presentation-standalone.html` | GitHub Pages 發佈用的單檔簡報（圖片已內嵌） |
| `modules/*-standalone.html` | 深度參考手冊 01–03（單檔版） |
| `COMPLETE_SETUP_GUIDE.md` | 完整安裝設定指南 |
| `Start-LAN-Server.ps1`, `啟動內網簡報網址.bat`, `README_跨電腦使用說明.txt` | 在內網分享簡報的工具 |
| `source/training/` | 可編輯原始檔：`presentation.html`、`modules/`、Prompt 文件、`archive/`、`tools/` |
| `source/training/assets/`, `assets/` | 實錄 Demo 影片（`demo-ado.mp4` Slide 04、`demo-azcli.mp4` Slide 08）；根目錄 `assets/` 由建置腳本複製 |
| `source/training/demo-data/` | Demo 用虛構測試 Log、標準答案 `ANSWER_KEY.md`、Davy 實際輸出 |
| `source/assets/`, `source/docs/` | 原始檔引用的截圖素材 |

## 重新產生單檔簡報

編輯 `source/training/presentation.html` 後，在 repo 根目錄執行：

```powershell
python source/training/tools/Build-Standalone.py
```

會更新根目錄的 `index.html`、`presentation-standalone.html` 與 `assets/` 影片。

## 重新剪輯 Demo 影片

原始錄影（`source/training/tools/raw/*.mkv`）未納入版本控制。需要 ffmpeg（`winget install Gyan.FFmpeg`）：

```powershell
powershell -ExecutionPolicy Bypass -File source/training/tools/Edit-DavyDemo.ps1
```
