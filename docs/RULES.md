# 《露涅希亞》開發規則

2026-12-23 建立，格式參考《往日餘暉》的 `docs/RULES.md`，只收適用本作的部分。

## 一、開工
1. 從最新的 `main` 開分支，改完開 PR。
2. 主人只是提問或討論時，只回答，不改檔案。
3. 只改這次要求的東西，不順便重構或改名。
4. 新系統、改核心規則（傷害、成長、存檔）、刪內容，先提方案給主人選。

## 二、固定條件
- 主人只有安卓手機：介面以手機操作為主，不要請主人開電腦軟體。模型與貼圖由 `tools/art/` 的 Python 腳本產生。
- 畫風是「像素寫實」（主人 2026-12-25 定案）：高解析場景、像素貼圖、約三頭身的方塊角色，靠藍紫色遠霧、秋色樹林與陰影撐出氣氛，不要太卡通，也不用照片材質。做法寫在 `docs/ARCHITECTURE.md`。
- 介面風格比照《零號病例》與《往日餘暉》，之後新增的也一樣（主人 2026-12-24）。規格與檢查方式在 `docs/UI_STYLE.md`，做或改任何介面之前先讀。
- 世界觀的限制寫在 `docs/WORLD.md` 的〈不可違反〉。

## 三、檔案放哪裡
| 要加的東西 | 位置 |
|---|---|
| 武器、物品、屬性、熟練度的數值 | `src/data/` |
| 技能樹、職業、招式 | `src/data/arts/`，一種武器一個檔；改完跑 `godot --headless -s tools/skills_doc.gd` 更新 `docs/SKILLS.md` |
| 招式試玩版 | `src/trial/`（正式版不打包） |
| 角色、同伴、敵人的行為 | `src/actors/` |
| 動作 | `src/anim/` |
| 投射物、特效 | `src/combat/` |
| 地圖、村莊、委託、遊戲規則推進 | `src/world/` |
| 連線 | `src/net/` |
| 畫面、鏡頭、模型載入 | `src/render/` |
| 介面、觸控 | `src/ui/` |
| 進入點、全域狀態、音效、輸入 | `src/core/` |
| 模型、貼圖、礦坑資料 | 改 `tools/art/` 的腳本，成品輸出到 `assets/` |
| 字型 | `assets/fonts/`，附上授權檔。加了新的字要重跑 `tools/art/serif_font.py` 與 `tools/charset.py` |
| 介面圖示 | 主人 2026-12-25 定案 B+C：武器、物品採暗色寫實手繪；技能、被動與操作圖示採高對比手繪特效。任何技能圖示不得出現人物、人形、剪影；用武器、符文、元素、空護具等傳達招式。美術原圖與格位表在 `tools/art/bc_icons/`，執行 `tools/art/pics.sh` 重建。戰鬥按鍵仍維持圓形金屬框。新增圖示時保留既有 ID，不可用線條圖示取代已完成的美術。 |
| 自動測試與截圖劇本 | `tools/dev_driver.gd`、`tools/*_test.gd` |
| 瀏覽器端的聲音、連線、繪圖加速 | `tools/web/` |
| 建置、混音腳本 | `tools/` |

- 檔名用小寫加底線。現有模型名稱裡的大寫（如 `armUL`）是程式用的零件代號，照舊。
- `.uid` 和 `.import` 檔要跟著原檔一起搬、一起提交。
- 測試用的截圖和暫存檔不放進倉庫。

## 四、測試
改完先跑 `tools/verify.py`：建置網頁版、用瀏覽器實際進遊戲、跑完 `check.yml` 的每一項，約 4 分鐘。怎麼選截圖、怎麼回報寫在 `.claude/skills/verify/SKILL.md`。以下是各項單獨執行的方式。

1. `tools/check.sh`：腳本能否編譯。
2. 自動對戰：`godot --headless --fixed-fps 30 -- --dev=fight=dao`，另有 sword、greatsword、spear、dagger、bow、fist、staff。
3. 招式與職業：`godot --headless --fixed-fps 30 res://src/trial/trial.tscn -- --trial=moves`（每一招放一遍）、`--trial=grit`（硬直三級：每一招、每種敵人的打斷與抵抗）與 `--trial=rules`（熟練度、點數、轉職、副手的規則）。改到打斷、場地或平衡時另外跑 `cut`、`fields`、`bear`。
4. 完整流程：`godot --headless --fixed-fps 30 -- --dev=play=dao`（委託從頭跑到尾）、`--dev=loop`（遠征規則逐條檢查）、`--dev=trip=boar`（自動跑一趟遠征，可換 wolf）、`--dev=resume`（存檔接續）與 `godot --headless --fixed-fps 30 res://tools/net_test.tscn`（連線規則）。
5. 改到畫面時用 `tools/run_local.sh` 截圖並親眼看過。
6. 動到更新或聲音：`tools/update_test.sh`（下載、換版、壞檔、斷電、退回）、`godot --headless -- --dev=sound`（Android 版用到的聲音都有檔案、播得出來）。
7. 沒跑的寫「未測試」和原因。手機實機一律寫「待主人實機驗收」。
8. 測試的結果要每次都一樣。兩支測試程式（`tools/trial_driver.gd`、`tools/dev_driver.gd`）開場就固定亂數種子，結束時印「亂數檢查碼」，同一份程式跑兩次檢查碼要相同。
   - 測試裡不要呼叫 `randomize()`。會抽亂數的招（箭雨、隨機落點的刀痕）要把靶子釘住、把擺設排到結果不靠運氣；真的避不開，就在出手前才 `seed()`。
   - 遊戲程式不要讓「要不要抽亂數」取決於真實時間（例如 `Time.get_ticks_msec()`）：無畫面測試跑得比真實時間快，抽的次數會跟著電腦快慢變。
   - 新增或改了測試，用 `SEED=101`、`SEED=202` 這樣換兩三組種子各跑一次，都要過；只有預設種子會過，就是靠運氣。
9. 推上 GitHub 之前，先在這裡把 `tools/verify.py` 跑到全部通過、問題排除（主人 2026-12-26：「測試先在雲端這跑穩排除問題再提交到github」）。不要推上去才靠 GitHub 的檢查找問題。

推送後 GitHub Actions 的「檢查」會自動跑第 1、2、3、4、6 項。

## 五、版本與發布
- 版本一律是 v 加三位數，例如 v0.10.0。只在 `src/core/game.gd` 的 `VERSION` 改，那裡寫數字、不加 v。
- 遊戲內容有改就更新版本：小修改加第三位，新功能加第二位。沒加版本的 PR 檢查不會過，因為版本沒變就不會發布。
- 合併到 `main` 後，GitHub Actions 的「發布網站與 APK」自動執行：網站、APK、遊戲內更新用同一份程式、同一個版本，一次換新。成品放在公開倉庫 `lunexia-play`，不要手動改那裡的檔案。
- 手機裝過一次 APK 之後，打開遊戲時有新版就會跳出大視窗，按「更新」就在遊戲裡下載，好了自己重開。只有以下改動換不掉，必須把 `src/core/boot.gd` 的 `SHELL` 加一，遊戲會改為請玩家重新下載 APK：
  - Godot 版本。
  - `export_presets.cfg` 的 Android 設定（權限、圖示、套件名稱）。
  - `project.godot` 裡開機就要用的設定，或 `boot.gd` 本身。
- 簽章金鑰放在 `android-key` 分支（已加密），不可刪除。換了金鑰，手機上的舊版就不能覆蓋安裝。

## 六、紀錄
- `docs/HANDOFF.md` 只寫現況，固定四段，每次改寫，不往後加。
- 架構寫進 `docs/ARCHITECTURE.md`，世界觀寫進 `docs/WORLD.md`。
- 回報時稱呼「主人」，先講結果，再列實際通過的測試、未測試的項目和待決定的事。
