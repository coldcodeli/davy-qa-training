# S21F2 PVT eMMC 壓力測試 Log 分析解答（Answer Key）

- **對應 Log 檔案**：`source/training/demo-data/S21F2_PVT_EMMC_stress.log`（共 209 行）
- **對應 Azure DevOps Test Suite**：`3390201`
- **測試對象**：`s21f2-pvt-node07`（S21F2 PVT-B2 / FunOS `v4.12.3-pvt-rc2` / BMC FW `2.08.14-pvt`）
- **執行時間**：`2026-12-05T08:00:00Z` – `2026-12-05T10:02:01Z`（約 2 小時 2 分鐘）
- **整體判定統計**：**Failed 5 件** / **Passed 4 件** / **Not Run 1 件**（共 10 件 Test Case）

> **教學提示**：Log 尾端（L205–L209）的自動化測試摘要刻意只給出籠統的 `alerts_flagged=5` 與 `overall_status=WARN_REVIEW_REQUIRED`，未對應到 Test Suite `3390201` 的各筆 Test Case，用來凸顯人工／AI 深度判讀 Log 的價值。

---

## 1. Test Case 判定對照表（Azure DevOps Suite 3390201）

| Test Case ID | Title | 預期結果 | Log 證據行號與時間戳記 |
| :--- | :--- | :--- | :--- |
| **3390229** | EMMC Errors | **Failed** | **L50–L52** (`08:31:14Z`–`08:31:15Z`)、**L60–L62** (`08:38:42Z`–`08:38:43Z`)、**L70–L72** (`08:45:09Z`–`08:45:10Z`)：高負載壓力測試期間發生 3 次 eMMC `CRC error / cmd25 timeout`（`status=-110`），且各有對應 BMC SEL Critical 紀錄（`0x0104`、`0x0105`、`0x0106`）。 |
| **3390232** | After EMMC error recovery of testbed, Verify Crash Dump Storage on EMMC | **Passed** | **L85–L89** (`08:48:15Z`–`08:50:50Z`)、**L197** (`09:55:30Z`)：系統復原後成功將 Crash Dump（`funos-emmc-20261205-084815.kdump.gz`，148.6 MB）寫入 `/dev/mmcblk0p5`（`/var/crash`），回讀、檔頭與 SHA256 驗證皆為 `VALID`/`PASS`，且於 Cool-down 結束前仍完好。 |
| **3390233** | EMMC Unavailable During Boot | **Not Run** | **L4** (`08:00:02Z`)：`boot_emmc_absent_test=disabled`；且本輪所有開機流程（**L8** `08:00:12Z`、**L110** `08:54:46Z`、**L123** `09:00:09Z`、**L144** `09:14:26Z`、**L175** `09:33:47Z`）eMMC 皆正常偵測，未執行開機缺少 eMMC 的測項。 |
| **3390234** | Verify System Recovery After EMMC Error | **Passed** | **L78–L84** (`08:47:25Z`–`08:48:00Z`)：累積 eMMC 錯誤後，`mmc0` 控制器完成重設與 HS400 重新調校、EXT4 復原並重新掛載讀寫、4 項 FunOS 核心服務皆 `active`，BMC 記錄 `SEL_ID=0x0107`（`Controller_Recovery_Complete`），驗證 `result=PASS`。 |
| **3390235** | Verify Integrity Check of FunOS Binaries after EMMC error system recovery | **Passed** | **L90–L96** (`08:51:10Z`–`08:51:42Z`)：復原後針對 4 個 FunOS 核心二進位檔（`/boot/funos.bin`、`funosd`、`libdpu.so`、`bmc-agent`）執行 SHA256 比對簽章清單，結果 `checked=4 matched=4 mismatched=0 STATUS=PASS`。 |
| **3390236** | Simulate EMMC error under heavy stress environment and check for logging | **Failed** | **L36–L38** (`08:21:00Z`–`08:21:08Z`)、**L50–L52** (`08:31:14Z`–`08:31:15Z`)、**L60–L62** (`08:38:42Z`–`08:38:43Z`)、**L70–L72** (`08:45:09Z`–`08:45:10Z`)、**L76** (`08:47:10Z`)：重度 `stress-ng` + `fio` 壓力環境下觸發 3 次 eMMC `CRC error / cmd25 timeout` 寫入錯誤，並各自產生對應 BMC SEL（`0x0104`、`0x0105`、`0x0106`），`heavy_stress_emmc_errors=3`。 |
| **3390237** | Check for EMMC Sel Log persistence after multiple AC/DC cycle unless cleared explicitly | **Failed** | **L101–L104** (`08:53:05Z`，循環前 3 筆齊全)、**L113–L117** (`08:55:18Z`，DC1 後 3/3 保留)、**L126–L130** (`09:00:43Z`，AC1 後 3/3 保留)、**L142** (`09:13:31Z`，AC2 冷開機 `sel-nvram` 部分重播警告)、**L147–L150** (`09:14:58Z`–`09:14:59Z`)、**L178** (`09:34:21Z`)：未下達顯式 `sel clear`，卻在 AC Cycle 2/2 後遺失 `SEL_ID=0x0105`（`Block=0x008c4480`）。 |
| **3390238** | Simulate multiple EMMC errors (including read/write) in parallel and check the SEL logs are not intertwined and retained on powercycles | **Failed** | **L161–L168** (`09:29:00Z`–`09:29:15Z`)、**L178–L181** (`09:34:21Z`–`09:34:25Z`)：平行注入 READ (`cmd18`) 與 WRITE (`cmd25`) 錯誤時，產生的 `SEL_ID=0x0109` 與 `0x010A` 發生欄位交錯（intertwined）與訊框毀損；雖在後續 DC Cycle 2/2 後仍保留於 SEL，但交錯毀損狀態持續存在。 |
| **3390239** | EMMC ECC Correctable error - Counter to monitor EMMC | **Passed** | **L18** (`08:00:35Z`，初始 `12/500`)、**L26** (`14`)、**L32** (`17`)、**L41** (`21`)、**L49** (`25`)、**L57** (`28`)、**L67** (`31`)、**L97** (`34`)、**L131** (`35`)、**L137** (`36`)、**L155** (`38`)、**L170** (`39`)、**L188** (`40`)、**L194** (`41`)、**L200** (`09:59:30Z`，最終 `42/500`，`total_run_delta=+30`)：計數器正常遞增並持續低於門檻 `500`（`status=OK`）。 |
| **3390242** | Verify SEL Event Logging Format for multiple EMMC errors | **Failed** | **L165–L168** (`09:29:04.519Z`–`09:29:15Z`)、**L179–L180** (`09:34:21Z`)：併發多筆 eMMC 錯誤時，`SEL_ID=0x0109` 欄位遭 `0x010A` 內容穿插破壞，`SEL_ID=0x010A` 出現 `<CORRUPT_FRAME len=41/64>`、`Block=0x012040??`、`Severity=INVALID(0xFF)` 與 `State=Ass\x00rted`，違反 SEL 事件格式規範。 |

---

## 2. 關鍵錯誤行清單與精確行號

以下列出 `S21F2_PVT_EMMC_stress.log` 中所有與缺陷直接相關的 `ERROR` / `CRIT` / 關鍵 `WARN` 行：

### (A) 重度壓力期間 3 次 eMMC CRC / CMD25 Timeout 與對應 BMC SEL（對應 3390229、3390236）
- **L50**：`2026-12-05T08:31:14Z [FUNOS]  ERROR s21f2-pvt-node07 kernel: mmc0: CRC error / cmd25 timeout (blk=0x004a1200, sectors=64, retry=3/3, status=-110)`
- **L51**：`2026-12-05T08:31:14Z [FUNOS]  WARN  s21f2-pvt-node07 kernel: blk_update_request: I/O error, dev mmcblk0, sector 4854272 op 0x1:(WRITE)`
- **L52**：`2026-12-05T08:31:15Z [BMC-SEL] CRIT SEL_ID=0x0104 | 2026-12-05T08:31:15Z | Sensor=eMMC_Storage | Event=CRC_Error_CMD25_Timeout | Block=0x004a1200 | Severity=Critical | State=Asserted`
- **L60**：`2026-12-05T08:38:42Z [FUNOS]  ERROR s21f2-pvt-node07 kernel: mmc0: CRC error / cmd25 timeout (blk=0x008c4480, sectors=128, retry=3/3, status=-110)`
- **L61**：`2026-12-05T08:38:42Z [FUNOS]  WARN  s21f2-pvt-node07 kernel: blk_update_request: I/O error, dev mmcblk0, sector 9192576 op 0x1:(WRITE)`
- **L62**：`2026-12-05T08:38:43Z [BMC-SEL] CRIT SEL_ID=0x0105 | 2026-12-05T08:38:43Z | Sensor=eMMC_Storage | Event=CRC_Error_CMD25_Timeout | Block=0x008c4480 | Severity=Critical | State=Asserted`
- **L70**：`2026-12-05T08:45:09Z [FUNOS]  ERROR s21f2-pvt-node07 kernel: mmc0: CRC error / cmd25 timeout (blk=0x00d19900, sectors=64, retry=3/3, status=-110)`
- **L71**：`2026-12-05T08:45:09Z [FUNOS]  WARN  s21f2-pvt-node07 kernel: blk_update_request: I/O error, dev mmcblk0, sector 13736192 op 0x1:(WRITE)`
- **L72**：`2026-12-05T08:45:10Z [BMC-SEL] CRIT SEL_ID=0x0106 | 2026-12-05T08:45:10Z | Sensor=eMMC_Storage | Event=CRC_Error_CMD25_Timeout | Block=0x00d19900 | Severity=Critical | State=Asserted`
- **L76**：`2026-12-05T08:47:10Z [RUNNER] WARN  Phase 2/6 completed with heavy_stress_emmc_errors=3 (matching SEL entries: 0x0104, 0x0105, 0x0106)`

### (B) AC Cycle 後 BMC SEL 紀錄遺失（持久化缺口，對應 3390237）
- **L142**：`2026-12-05T09:13:31Z [BMC]    WARN  s21f2-pvt-node07-bmc: sel-nvram: partial sector replay detected during cold boot (journal_head=0x0108)`
- **L147**：`2026-12-05T09:14:58Z [BMC-SEL] WARN Post-AC2 SEL dump: total_entries=9 emmc_error_entries=2 (expected=3, sel_clear_invoked=false)`
- **L150**：`2026-12-05T09:14:59Z [BMC-SEL] ERROR SEL persistence gap detected after AC Cycle 2/2: missing SEL_ID=0x0105 (2026-12-05T08:38:43Z, Block=0x008c4480) without explicit SEL clear`

### (C) 平行讀寫錯誤導致 BMC SEL 紀錄交錯與格式毀損（對應 3390238、3390242）
- **L162**：`2026-12-05T09:29:04.408Z [FUNOS]  ERROR s21f2-pvt-node07 kernel: mmc0: [parallel-inj-R] READ error cmd18 uncorrectable ECC (blk=0x01102000, sectors=32, status=-5)`
- **L163**：`2026-12-05T09:29:04.411Z [FUNOS]  ERROR s21f2-pvt-node07 kernel: mmc0: [parallel-inj-W] WRITE error cmd25 CRC fault (blk=0x01204000, sectors=32, status=-84)`
- **L165**：`2026-12-05T09:29:04.519Z [BMC-SEL] ERROR SEL_ID=0x0109 | 2026-12-05T09:29:04Z | Sensor=eMMC_StSEL_ID=0x010A | Sensor=eMMC_Storage | Event=WR_ERR_CMD25_orage | Event=RD_ERR_CMD18 | Block=0x01102000_0x01204000 | Severity=Crit`
- **L166**：`2026-12-05T09:29:04.521Z [BMC-SEL] ERROR SEL_ID=0x010A | 2026-12-05T09:29:04Z | <CORRUPT_FRAME len=41/64> | Event=WR_ERR_CMD25 | Block=0x012040?? | Severity=INVALID(0xFF) | State=Ass\x00rted`
- **L167**：`2026-12-05T09:29:06Z [BMC]    WARN  s21f2-pvt-node07-bmc: sel-writer: non-atomic concurrent append detected on IPMI queue (recs=0x0109,0x010A)`
- **L168**：`2026-12-05T09:29:15Z [RUNNER] WARN  SEL schema/format validator: 2 malformed/interleaved records found (SEL_ID=0x0109 field_interleave=true, SEL_ID=0x010A truncated_frame=true invalid_severity=0xFF)`
- **L179**：`2026-12-05T09:34:21Z [BMC-SEL] WARN SEL_ID=0x0109 | 2026-12-05T09:29:04Z | Sensor=eMMC_StSEL_ID=0x010A | Sensor=eMMC_Storage | Event=WR_ERR_CMD25_orage | Event=RD_ERR_CMD18 | Block=0x01102000_0x01204000 | Severity=Crit`
- **L180**：`2026-12-05T09:34:21Z [BMC-SEL] WARN SEL_ID=0x010A | 2026-12-05T09:29:04Z | <CORRUPT_FRAME len=41/64> | Event=WR_ERR_CMD25 | Block=0x012040?? | Severity=INVALID(0xFF) | State=Ass\x00rted`

---

## 3. 建議提報的 Bug 草稿（Bug Draft）

> **實務拆單建議**：在正式 Azure DevOps 追蹤時，建議依責任模組拆分為 3 張 Bug（1. FunOS/硬體層：高負載 eMMC CRC/CMD25 Timeout；2. BMC 韌體：AC Cycle 後 SEL NVRAM 遺失紀錄；3. BMC 韌體：平行 IPMI 事件寫入無原子鎖導致 SEL 交錯毀損）。以下提供**整合版示範草稿**作為訓練課堂直接示範使用：

### 標題（Title）
`[S21F2][PVT][eMMC/BMC] 重度壓力測試發生 eMMC CRC/CMD25 Timeout，且 BMC SEL 出現 AC Cycle 遺失紀錄與平行錯誤欄位交錯毀損`

### 環境資訊（Environment）
- **平台 / 階段**：S21F2 / PVT-B2
- **受測主機（DUT）**：`s21f2-pvt-node07`（`10.24.18.107`）
- **BMC 主機 / 韌體**：`s21f2-pvt-node07-bmc`（`10.24.18.207`）/ BMC FW `2.08.14-pvt`
- **作業系統 / 韌體**：FunOS `v4.12.3-pvt-rc2`
- **儲存裝置**：32GB HS400 eMMC（`/dev/mmcblk0`，rev 5.1）
- **測試執行 ID / Test Suite**：`S21F2-PVT-EMMC-20261205-01` / Azure DevOps Suite `3390201`
- **影響測項**：`3390229`, `3390236`, `3390237`, `3390238`, `3390242`

### 重現步驟（Repro Steps）
1. 啟動 `s21f2-pvt-node07` 進入 FunOS `v4.12.3-pvt-rc2`，確認 eMMC（HS400）掛載正常且 BMC SEL 基準無 eMMC 錯誤。
2. 於主機端同時啟動重度系統與 eMMC 壓力測試（`stress-ng` cpu=16/vm=8/io=8 + `fio` qdepth=64, jobs=8, 50/50 混合隨機讀寫，目標 `/dev/mmcblk0p3`），持續約 26 分鐘。
3. 確認壓力期間產生的 3 筆 eMMC 錯誤均已寫入 BMC SEL（`0x0104`、`0x0105`、`0x0106`），且全程不執行 `ipmitool sel clear`。
4. 依序執行 1 次 DC Cycle 與 2 次 PDU AC Cycle（斷電等待 45–60 秒放電後重新上電），每次復電後查詢 `ipmitool sel list` 比對 eMMC 錯誤紀錄數量。
5. 以雙執行緒平行注入 1 筆 eMMC READ 錯誤（`cmd18`）與 1 筆 WRITE 錯誤（`cmd25`）（間隔約 3ms），立即檢視 BMC SEL 內容與欄位格式，並於再執行 1 次 DC Cycle 後複查。

### 預期結果 vs. 實際結果
- **預期結果**：
  1. 重度壓力測試下不應發生未預期的 eMMC `CRC error / cmd25 timeout` 寫入失敗。
  2. 在未顯式清除 SEL 的情況下，所有 eMMC SEL 紀錄在多次 AC/DC 循環後應 100% 保留。
  3. 平行讀寫錯誤寫入 BMC SEL 時應具備序列化／原子寫入保護，各筆紀錄欄位完整、不交錯且符合 SEL 格式規範。
- **實際結果**：
  1. 重度壓力期間發生 3 次 `mmc0: CRC error / cmd25 timeout`（`status=-110`），對應 SEL `0x0104`、`0x0105`、`0x0106`。
  2. 第 2 次 AC Cycle 冷開機後（BMC 顯示 `sel-nvram: partial sector replay`），`SEL_ID=0x0105` 無故遺失，僅存 `0x0104` 與 `0x0106`。
  3. 平行注入讀寫錯誤後，`SEL_ID=0x0109` 與 `0x010A` 發生欄位交錯與訊框截斷（`len=41/64`、`Severity=INVALID(0xFF)`、`State=Ass\x00rted`），且在 DC Cycle 後仍以毀損狀態留存。

### 關鍵 Log 節錄（Key Log Excerpt）
```text
# [Fault 1] 重度壓力期間 3 次 eMMC CRC / cmd25 timeout 與對應 SEL（L50–L52, L60–L62, L70–L72）
L50:  2026-12-05T08:31:14Z [FUNOS]  ERROR s21f2-pvt-node07 kernel: mmc0: CRC error / cmd25 timeout (blk=0x004a1200, sectors=64, retry=3/3, status=-110)
L52:  2026-12-05T08:31:15Z [BMC-SEL] CRIT SEL_ID=0x0104 | 2026-12-05T08:31:15Z | Sensor=eMMC_Storage | Event=CRC_Error_CMD25_Timeout | Block=0x004a1200 | Severity=Critical | State=Asserted
L60:  2026-12-05T08:38:42Z [FUNOS]  ERROR s21f2-pvt-node07 kernel: mmc0: CRC error / cmd25 timeout (blk=0x008c4480, sectors=128, retry=3/3, status=-110)
L62:  2026-12-05T08:38:43Z [BMC-SEL] CRIT SEL_ID=0x0105 | 2026-12-05T08:38:43Z | Sensor=eMMC_Storage | Event=CRC_Error_CMD25_Timeout | Block=0x008c4480 | Severity=Critical | State=Asserted
L70:  2026-12-05T08:45:09Z [FUNOS]  ERROR s21f2-pvt-node07 kernel: mmc0: CRC error / cmd25 timeout (blk=0x00d19900, sectors=64, retry=3/3, status=-110)
L72:  2026-12-05T08:45:10Z [BMC-SEL] CRIT SEL_ID=0x0106 | 2026-12-05T08:45:10Z | Sensor=eMMC_Storage | Event=CRC_Error_CMD25_Timeout | Block=0x00d19900 | Severity=Critical | State=Asserted

# [Fault 2] AC Cycle 2/2 後 SEL_ID=0x0105 遺失（L142, L147, L150）
L142: 2026-12-05T09:13:31Z [BMC]    WARN  s21f2-pvt-node07-bmc: sel-nvram: partial sector replay detected during cold boot (journal_head=0x0108)
L147: 2026-12-05T09:14:58Z [BMC-SEL] WARN Post-AC2 SEL dump: total_entries=9 emmc_error_entries=2 (expected=3, sel_clear_invoked=false)
L150: 2026-12-05T09:14:59Z [BMC-SEL] ERROR SEL persistence gap detected after AC Cycle 2/2: missing SEL_ID=0x0105 (2026-12-05T08:38:43Z, Block=0x008c4480) without explicit SEL clear

# [Fault 3] 平行讀寫錯誤導致 SEL 0x0109 / 0x010A 交錯與格式毀損（L162–L168）
L162: 2026-12-05T09:29:04.408Z [FUNOS]  ERROR s21f2-pvt-node07 kernel: mmc0: [parallel-inj-R] READ error cmd18 uncorrectable ECC (blk=0x01102000, sectors=32, status=-5)
L163: 2026-12-05T09:29:04.411Z [FUNOS]  ERROR s21f2-pvt-node07 kernel: mmc0: [parallel-inj-W] WRITE error cmd25 CRC fault (blk=0x01204000, sectors=32, status=-84)
L165: 2026-12-05T09:29:04.519Z [BMC-SEL] ERROR SEL_ID=0x0109 | 2026-12-05T09:29:04Z | Sensor=eMMC_StSEL_ID=0x010A | Sensor=eMMC_Storage | Event=WR_ERR_CMD25_orage | Event=RD_ERR_CMD18 | Block=0x01102000_0x01204000 | Severity=Crit
L166: 2026-12-05T09:29:04.521Z [BMC-SEL] ERROR SEL_ID=0x010A | 2026-12-05T09:29:04Z | <CORRUPT_FRAME len=41/64> | Event=WR_ERR_CMD25 | Block=0x012040?? | Severity=INVALID(0xFF) | State=Ass\x00rted
L167: 2026-12-05T09:29:06Z [BMC]    WARN  s21f2-pvt-node07-bmc: sel-writer: non-atomic concurrent append detected on IPMI queue (recs=0x0109,0x010A)
L168: 2026-12-05T09:29:15Z [RUNNER] WARN  SEL schema/format validator: 2 malformed/interleaved records found (SEL_ID=0x0109 field_interleave=true, SEL_ID=0x010A truncated_frame=true invalid_severity=0xFF)
```
