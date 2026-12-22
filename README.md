# 露涅希亞 Lunexia

參與開發的 AI 請先讀 `AGENTS.md`。

像素風第三人稱動作遊戲，用 Godot 4.4 製作。3D 模型即時渲染成像素畫，畫風沿用 Abendrot 的定案規格。

世界觀依照小說《露涅希亞》的正典。目前是試玩版：北大陸氏族聯盟的針葉林獵場、六頭污染野豬、六種武器加盾、背包、能力點與技能。

## 怎麼開

- 用 Godot 4.4.1 開啟這個資料夾（手機可用 Godot 官方的 Android 編輯器），按執行。
- 匯出手機瀏覽器版：`tools/build_web.sh`，結果在 `export/web/`。
- 檢查腳本能否編譯：`tools/check.sh`。
- 自動對戰測試：`godot --headless --fixed-fps 30 -- --dev=fight=sword`（可換 dao、dagger、bow、crossbow、musket）。

## 自動流程（GitHub Actions）

- **檢查**：每次推送都會檢查腳本能否編譯，並用每種武器各跑一場自動對戰。
- **打包 APK**：目前要手動執行（Actions → 打包 APK → Run workflow），打包好的 Android 版放到 Releases 的 `apk-latest`。第一次使用前要先在倉庫的 Settings → Secrets and variables → Actions 建一個 `ANDROID_KEY_PASSWORD`（自己取的長密碼，至少 12 個字元），再到 Actions 手動執行一次「產生 APK 簽章金鑰」。
- 倉庫是私人的，APK 要登入 GitHub 才下載得到。

## 資料夾

| 資料夾 | 內容 |
|---|---|
| `assets/models/` | 模型（由腳本產生），分成 `player/` 玩家、`boar/` 野豬、`weapons/` 武器與彈藥、`scenery/` 樹石草木 |
| `assets/fonts/` | 像素字型 Fusion Pixel 12px 與授權檔（SIL OFL 1.1） |
| `shaders/` | 畫風著色器：物件、編號通道、地面、草、粒子、後製描邊 |
| `scenes/` | 進入場景 |
| `src/core/` | 進入點、全域狀態與存檔、音效、玩家輸入 |
| `src/data/` | 資料表：武器、物品、技能與能力、玩家進度 |
| `src/render/` | 像素畫布、模型庫與模型路徑表、關節人偶、跟隨鏡頭 |
| `src/world/` | 遊戲世界（規則推進）、森林關卡 |
| `src/actors/` | 玩家角色、玩家姿勢、敵人介面、野豬 |
| `src/combat/` | 投射物、粒子特效 |
| `src/ui/` | 介面外觀、觸控按鍵、戰鬥資訊、選單 |
| `tools/` | Blender 建模腳本、模型匯入、建置與檢查腳本 |
| `tests/` | 自動對戰與截圖劇本 |
| `docs/` | 開發規則、現況與交接、架構、世界觀對照 |

## 常見的修改

- 加武器或調數值：`src/data/weapons.gd`。
- 加技能、調升級曲線：`src/data/skills.gd`。
- 加物品、調補給量：`src/data/items.gd`。
- 改模型：改 `tools/blender/models.py`，執行它，再執行 `godot --headless -s tools/import_models.gd`。新模型要先在 `src/render/model_paths.gd` 登記放哪個資料夾。
- 加敵人：繼承 `src/actors/enemy.gd`，在 `GameWorld.reset()` 生成。
