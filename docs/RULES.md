# 《露涅希亞》開發規則

2026-12-23 建立，格式參考《往日餘暉》的 `docs/RULES.md`，只收適用本作的部分。

## 一、開工
1. 從最新的 `main` 開分支，改完開 PR。
2. 主人只是提問或討論時，只回答，不改檔案。
3. 只改這次要求的東西，不順便重構或改名。
4. 新系統、改核心規則（傷害、成長、存檔）、刪內容，先提方案給主人選。

## 二、固定條件
- 主人只有安卓手機：介面以手機操作為主，不要請主人開電腦軟體。建模用 Blender 的 Python 腳本。
- 畫風照 Abendrot 定案規格，Godot 版的對應寫在 `docs/ARCHITECTURE.md`。
- 世界觀的限制寫在 `docs/WORLD.md` 的〈不可違反〉。

## 三、檔案放哪裡
| 要加的東西 | 位置 |
|---|---|
| 武器、物品、技能的數值 | `src/data/` |
| 角色、敵人的行為 | `src/actors/` |
| 投射物、特效 | `src/combat/` |
| 地圖、關卡、遊戲規則推進 | `src/world/` |
| 畫面、鏡頭、模型載入 | `src/render/` |
| 介面、觸控 | `src/ui/` |
| 進入點、全域狀態、音效、輸入 | `src/core/` |
| 模型 | `assets/models/<分類>/`，並在 `src/render/model_paths.gd` 登記 |
| 字型 | `assets/fonts/`，附上授權檔 |
| 自動測試與截圖劇本 | `tests/` |
| 建模、匯入、建置腳本 | `tools/` |

- 新種類的敵人在 `assets/models/` 開自己的資料夾，比照 `boar/`。
- 檔名用小寫加底線。現有模型名稱裡的大寫（如 `armUL`）是程式用的零件代號，照舊。
- `.uid` 和 `.import` 檔要跟著原檔一起搬、一起提交。
- 測試用的截圖和暫存檔不放進倉庫。

## 四、測試
1. `tools/check.sh`：腳本能否編譯。
2. 自動對戰：`godot --headless --fixed-fps 30 -- --dev=fight=sword`，另有 greatsword、dao、dagger、bow、crossbow、musket。
3. 改到畫面時用 `tools/run_local.sh` 截圖並親眼看過。
4. 改到更新、開機或打包時跑 `tests/update_test.sh`。
5. 沒跑的寫「未測試」和原因。手機實機一律寫「待主人實機驗收」。

推送後 GitHub Actions 的「檢查」會自動跑第 1、2、4 項。

## 五、版本號與更新
- 顯示的版本一律是 v 加三位數，例如 v0.3.1。只在 `src/core/game.gd` 的 `VERSION` 改，那裡寫數字、不加 v。
- 遊戲內容有改就更新版本：小修改加第三位，新功能加第二位。
- 打包編號由 GitHub Actions 自動加一，只用來判斷能不能覆蓋安裝，寫在 Releases 的標題（第幾版）。
- 平常的更新由遊戲自己下載資料包，不用重新安裝。下列改動資料包換不到，要把 `src/core/boot.gd` 的 `SHELL` 加一，並先告訴主人那次要重新安裝 APK：
  - 換 Godot 版本。
  - 改 `export_presets.cfg` 的 Android 設定（權限、圖示、外掛）。
  - 改 `project.godot`（自動載入、著色器全域變數、視窗、算繪）。
  - 改 `boot.gd` 本身。

## 六、紀錄
- `docs/HANDOFF.md` 只寫現況，固定四段，每次改寫，不往後加。
- 架構寫進 `docs/ARCHITECTURE.md`，世界觀寫進 `docs/WORLD.md`。
- 回報時稱呼「主人」，先講結果，再列實際通過的測試、未測試的項目和待決定的事。
