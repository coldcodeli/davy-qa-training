# S21F2 PVT eMMC 壓力測試 Log 分析 — ADO 測試留言摘要與 Bug 草稿

來源檔：`S21F2_PVT_EMMC_stress.log` (共 209 行)
執行區間：2026-12-05T08:00:00Z ~ 2026-12-05T10:02:00Z (02h02m00s)
run_id：`S21F2-PVT-EMMC-20261205-01` | suite_ref：`3390201`
DUT：`s21f2-pvt-node07` (10.24.18.107) | BMC：`s21f2-pvt-node07-bmc` (10.24.18.207) | PDU：`pdu-rack04-a` outlet 7 (10.24.18.250)
FunOS：`v4.12.3-pvt-rc2` (S21F2 PVT-B2) | BMC fw：`2.08.14-pvt`
eMMC：`mmc0` HS400 32GB rev 5.1 (`/dev/mmcblk0`)
設定：`duration_target=2h stress_profile=heavy_mixed_rw ac_cycles=2 dc_cycles=2 parallel_fault_inj=enabled`
整體狀態：`overall_status=WARN_REVIEW_REQUIRED`，`alerts_flagged=5`

---

## 一、ADO 測試留言摘要（可直接複製貼上）

### 執行結果概覽
- 階段：6/6 已執行完成；電源循環 4 次 (AC=2, DC=2)
- 整體狀態：`WARN_REVIEW_REQUIRED` (alerts_flagged=5)
- 備註：自動 Runner 未將子事件對應至 Azure DevOps Test Suite 3390201，需人工檢視 Log

### Error / Fail 關鍵片段（依時間排序）

| # | 發生時間 (UTC) | 元件 | 片段內容 |
|---|---|---|---|
| 1 | 2026-12-05T08:31:14Z | [FUNOS] kernel | `ERROR mmc0: CRC error / cmd25 timeout (blk=0x004a1200, sectors=64, retry=3/3, status=-110)` |
| 1b | 2026-12-05T08:31:14Z | [FUNOS] kernel | `WARN blk_update_request: I/O error, dev mmcblk0, sector 4854272 op 0x1:(WRITE)` |
| 1c | 2026-12-05T08:31:15Z | [BMC-SEL] | `CRIT SEL_ID=0x0104 | ... | Sensor=eMMC_Storage | Event=CRC_Error_CMD25_Timeout | Block=0x004a1200 | Severity=Critical | State=Asserted` |
| 2 | 2026-12-05T08:38:42Z | [FUNOS] kernel | `ERROR mmc0: CRC error / cmd25 timeout (blk=0x008c4480, sectors=128, retry=3/3, status=-110)` |
| 2b | 2026-12-05T08:38:42Z | [FUNOS] kernel | `WARN blk_update_request: I/O error, dev mmcblk0, sector 9192576 op 0x1:(WRITE)` |
| 2c | 2026-12-05T08:38:43Z | [BMC-SEL] | `CRIT SEL_ID=0x0105 | ... | Sensor=eMMC_Storage | Event=CRC_Error_CMD25_Timeout | Block=0x008c4480 | Severity=Critical | State=Asserted` |
| 3 | 2026-12-05T08:45:09Z | [FUNOS] kernel | `ERROR mmc0: CRC error / cmd25 timeout (blk=0x00d19900, sectors=64, retry=3/3, status=-110)` |
| 3b | 2026-12-05T08:45:09Z | [FUNOS] kernel | `WARN blk_update_request: I/O error, dev mmcblk0, sector 13736192 op 0x1:(WRITE)` |
| 3c | 2026-12-05T08:45:10Z | [BMC-SEL] | `CRIT SEL_ID=0x0106 | ... | Sensor=eMMC_Storage | Event=CRC_Error_CMD25_Timeout | Block=0x00d19900 | Severity=Critical | State=Asserted` |
| 4 | 2026-12-05T09:14:59Z | [BMC-SEL] | `ERROR SEL persistence gap detected after AC Cycle 2/2: missing SEL_ID=0x0105 (2026-12-05T08:38:43Z, Block=0x008c4480) without explicit SEL clear` |
| 5 | 2026-12-05T09:29:04.408Z | [FUNOS] kernel | `ERROR mmc0: [parallel-inj-R] READ error cmd18 uncorrectable ECC (blk=0x01102000, sectors=32, status=-5)` |
| 6 | 2026-12-05T09:29:04.411Z | [FUNOS] kernel | `ERROR mmc0: [parallel-inj-W] WRITE error cmd25 CRC fault (blk=0x01204000, sectors=32, status=-84)` |
| 7 | 2026-12-05T09:29:04.519Z | [BMC-SEL] | `ERROR SEL_ID=0x0109 ... (field_interleave=true, interleaved/malformed frame)` |
| 8 | 2026-12-05T09:29:04.521Z | [BMC-SEL] | `ERROR SEL_ID=0x010A | <CORRUPT_FRAME len=41/64> | Event=WR_ERR_CMD25 | Block=0x012040?? | Severity=INVALID(0xFF) | State=Ass\x00rted` |

### WARN 參考片段（非 Error 級，但與故障相關）
- `2026-12-05T08:47:10Z [RUNNER] WARN Phase 2/6 completed with heavy_stress_emmc_errors=3 (matching SEL entries: 0x0104, 0x0105, 0x0106)`
- `2026-12-05T09:13:31Z [BMC] WARN sel-nvram: partial sector replay detected during cold boot (journal_head=0x0108)`
- `2026-12-05T09:14:58Z [BMC-SEL] WARN Post-AC2 SEL dump: total_entries=9 emmc_error_entries=2 (expected=3, sel_clear_invoked=false)` → 第 2 次 AC 斷電後僅保留 2/3 筆 eMMC 錯誤記錄，SEL_ID=0x0105 遺失
- `2026-12-05T09:29:06Z [BMC] WARN sel-writer: non-atomic concurrent append detected on IPMI queue (recs=0x0109,0x010A)`
- `2026-12-05T09:29:15Z [RUNNER] WARN SEL schema/format validator: 2 malformed/interleaved records found (SEL_ID=0x0109 field_interleave=true, SEL_ID=0x010A truncated_frame=true invalid_severity=0xFF)`

### 失敗彙整
1. **Phase 2 (heavy stress)**：eMMC 發生 3 次 `CRC error / cmd25 timeout` (重試 3/3 耗盡)，對應寫入 I/O 錯誤，fio 累計 `write_errors=3`，BMC SEL 產生 3 筆 Critical 記錄 (0x0104/0x0105/0x0106)。
2. **Phase 4 (AC Cycle 2/2)**：斷電後 BMC SEL 記錄未完整保留，`SEL_ID=0x0105` 遺失，未觸發明確 SEL 清除 (`sel_clear_invoked=false`)，僅保留 2/3 筆 eMMC 錯誤記錄。
3. **Phase 5 (parallel fault injection)**：並行讀/寫錯誤注入時產生 2 筆 kernel 錯誤 (READ cmd18 ECC、WRITE cmd25 CRC)，且對應的 2 筆 BMC SEL 記錄 (0x0109/0x010A) 格式損壞 (field interleave / CORRUPT_FRAME len=41/64 / invalid_severity=0xFF)，BMC 偵測到 `non-atomic concurrent append`。

---

## 二、Bug 描述草稿

### 標題
[S21F2 PVT] eMMC 壓力測試期間發生多次 CRC/Timeout 寫入錯誤，且 AC 斷電後 BMC SEL 記錄遺失與 SEL 格式損壞 (run_id=S21F2-PVT-EMMC-20261205-01)

### 環境
- DUT：`s21f2-pvt-node07` (10.24.18.107)，FunOS `v4.12.3-pvt-rc2` (S21F2 PVT-B2)
- BMC：`s21f2-pvt-node07-bmc` (10.24.18.207)，fw `2.08.14-pvt`
- PDU：`pdu-rack04-a` (10.24.18.250) outlet 7
- 儲存：`mmc0` HS400 eMMC 32GB rev 5.1 (`/dev/mmcblk0`，分區 p3=root/var)
- 測試執行：`run_id=S21F2-PVT-EMMC-20261205-01`，`suite_ref=3390201`
- 執行時間：2026-12-05 08:00:00Z ~ 10:02:00Z (02h02m)
- 設定：`duration_target=2h`、`stress_profile=heavy_mixed_rw`、`ac_cycles=2`、`dc_cycles=2`、`parallel_fault_inj=enabled`

### 發現情況 (What)
在 eMMC 壓力與斷電循環驗證中，觀察到以下異常：
1. Phase 2 heavy stress 期間，eMMC 連續發生 3 次 `mmc0: CRC error / cmd25 timeout` (重試 3/3 耗盡，status=-110)，對應 `blk_update_request` 寫入 I/O 錯誤，fio 累計 `write_errors=3`；BMC SEL 產生 3 筆 Critical 記錄 (SEL_ID=0x0104/0x0105/0x0106)。
2. Phase 4 第 2 次 AC 斷電循環後，BMC SEL 記錄未完整保留：`SEL_ID=0x0105` (2026-12-05T08:38:43Z, Block=0x008c4480) 遺失，未觸發明確 SEL 清除 (`sel_clear_invoked=false`)，僅保留 2/3 筆 eMMC 錯誤記錄。
3. Phase 5 並行錯誤注入時，READ (cmd18) 與 WRITE (cmd25) 各產生 1 筆 kernel 錯誤；對應的 2 筆 BMC SEL 記錄 (SEL_ID=0x0109/0x010A) 格式損壞 (field interleave、`<CORRUPT_FRAME len=41/64>`、`invalid_severity=0xFF`)，BMC 偵測到 `non-atomic concurrent append`。

整體測試狀態為 `WARN_REVIEW_REQUIRED` (`alerts_flagged=5`)。

### 關鍵 Log 摘錄
```
2026-12-05T08:31:14Z [FUNOS]  ERROR s21f2-pvt-node07 kernel: mmc0: CRC error / cmd25 timeout (blk=0x004a1200, sectors=64, retry=3/3, status=-110)
2026-12-05T08:31:14Z [FUNOS]  WARN  s21f2-pvt-node07 kernel: blk_update_request: I/O error, dev mmcblk0, sector 4854272 op 0x1:(WRITE)
2026-12-05T08:31:15Z [BMC-SEL] CRIT SEL_ID=0x0104 | 2026-12-05T08:31:15Z | Sensor=eMMC_Storage | Event=CRC_Error_CMD25_Timeout | Block=0x004a1200 | Severity=Critical | State=Asserted

2026-12-05T08:38:42Z [FUNOS]  ERROR s21f2-pvt-node07 kernel: mmc0: CRC error / cmd25 timeout (blk=0x008c4480, sectors=128, retry=3/3, status=-110)
2026-12-05T08:38:42Z [FUNOS]  WARN  s21f2-pvt-node07 kernel: blk_update_request: I/O error, dev mmcblk0, sector 9192576 op 0x1:(WRITE)
2026-12-05T08:38:43Z [BMC-SEL] CRIT SEL_ID=0x0105 | 2026-12-05T08:38:43Z | Sensor=eMMC_Storage | Event=CRC_Error_CMD25_Timeout | Block=0x008c4480 | Severity=Critical | State=Asserted

2026-12-05T08:45:09Z [FUNOS]  ERROR s21f2-pvt-node07 kernel: mmc0: CRC error / cmd25 timeout (blk=0x00d19900, sectors=64, retry=3/3, status=-110)
2026-12-05T08:45:09Z [FUNOS]  WARN  s21f2-pvt-node07 kernel: blk_update_request: I/O error, dev mmcblk0, sector 13736192 op 0x1:(WRITE)
2026-12-05T08:45:10Z [BMC-SEL] CRIT SEL_ID=0x0106 | 2026-12-05T08:45:10Z | Sensor=eMMC_Storage | Event=CRC_Error_CMD25_Timeout | Block=0x00d19900 | Severity=Critical | State=Asserted

2026-12-05T09:14:58Z [BMC-SEL] WARN Post-AC2 SEL dump: total_entries=9 emmc_error_entries=2 (expected=3, sel_clear_invoked=false)
2026-12-05T09:14:59Z [BMC-SEL] ERROR SEL persistence gap detected after AC Cycle 2/2: missing SEL_ID=0x0105 (2026-12-05T08:38:43Z, Block=0x008c4480) without explicit SEL clear

2026-12-05T09:29:04.408Z [FUNOS]  ERROR s21f2-pvt-node07 kernel: mmc0: [parallel-inj-R] READ error cmd18 uncorrectable ECC (blk=0x01102000, sectors=32, status=-5)
2026-12-05T09:29:04.411Z [FUNOS]  ERROR s21f2-pvt-node07 kernel: mmc0: [parallel-inj-W] WRITE error cmd25 CRC fault (blk=0x01204000, sectors=32, status=-84)
2026-12-05T09:29:04.519Z [BMC-SEL] ERROR SEL_ID=0x0109 | 2026-12-05T09:29:04Z | ... field_interleave ... (interleaved/malformed frame)
2026-12-05T09:29:04.521Z [BMC-SEL] ERROR SEL_ID=0x010A | 2026-12-05T09:29:04Z | <CORRUPT_FRAME len=41/64> | Event=WR_ERR_CMD25 | Block=0x012040?? | Severity=INVALID(0xFF) | State=Ass\x00rted
2026-12-05T09:29:06Z [BMC]    WARN  s21f2-pvt-node07-bmc: sel-writer: non-atomic concurrent append detected on IPMI queue (recs=0x0109,0x010A)
2026-12-05T09:29:15Z [RUNNER] WARN  SEL schema/format validator: 2 malformed/interleaved records found (SEL_ID=0x0109 field_interleave=true, SEL_ID=0x010A truncated_frame=true invalid_severity=0xFF)
```

### 建議後續動作
1. 確認 eMMC 控制器/韌體在 HS400 高負載寫入下的 CRC/命令 25 超時根本原因 (retry=3/3 耗盡)。
2. 修復 BMC SEL 在 AC 斷電後的記錄保留機制，避免 SEL_ID=0x0105 類記錄在無明確清除操作下遺失。
3. 修復並行 IPMI SEL 寫入的非原子 append 與 SEL 格式驗證 (field interleave / CORRUPT_FRAME / invalid_severity=0xFF)。
4. 重新執行 S21F2 PVT eMMC 壓力套件 (suite 3390201) 並驗證 SEL 完整性。

---

分析依據：完整讀取 `C:\QA-Demo\S21F2_PVT_EMMC_stress.log` (209 行)，所有時間戳與訊息皆直接摘錄自原始 Log。