# 架構

## 分層

1. **資料**（`src/data/`）：純資料表，不含邏輯。武器、物品、技能都在這裡加。
2. **規則**（`src/world/game_world.gd`、`src/actors/`、`src/combat/`）：`GameWorld.step(dt)` 推進一格，裡面依序推進玩家、敵人、投射物、特效。規則不讀鍵盤或觸控，也不碰介面。
3. **輸入**（`src/core/player_input.gd`、`src/ui/touch_controls.gd`）：每名玩家一個 `PlayerInput`，只記「按住了什麼」和短暫的按鍵緩衝。
4. **顯示**（`src/render/`、`src/ui/`、`shaders/`）：只讀規則層的狀態來畫。

## 遊戲內更新

1. 打包時除了 APK，還產生 `game.pck`（整份遊戲資料）與 `update.json`（版本、大小、檢查碼），由 `tools/build_update.sh` 負責。
2. `src/core/updater.gd` 在標題畫面比對版本。按「更新」後下載，大小與檢查碼都對才留下。
3. `src/core/boot.gd` 在下次開機時掛上 `game.pck`。它是第一個自動載入，掛載寫在 `_init()`，所以連 `Game`、`Sfx` 都會是新版。
4. 更新包有問題，或連續兩次沒開到標題畫面，就丟掉它並退回 APK 內建的版本。存檔在別的檔案，不受影響。

## 為四人連線預留的設計

- 玩家是陣列 `GameWorld.players`，上限 `Game.MAX_PLAYERS`（4）。沒有「唯一的玩家」這種全域變數。
- 每名玩家有自己的 `PlayerInput`（操作）與 `PlayerProfile`（等級、技能、背包）。角色 `PlayerActor` 只讀這兩個物件。
- 敵人用 `GameWorld.nearest_player()` 選目標，經驗與掉落每人各一份。
- 鏡頭與介面綁定「本機玩家」，由 `main.gd` 指定。
- 地圖用固定種子產生，所有人看到的森林相同。

之後接連線的做法：主機執行 `GameWorld.step()`，其他玩家每格把自己的 `PlayerInput` 送給主機，主機把角色與敵人的狀態送回。規則層不用改，只要多一個把 `PlayerInput` 與狀態收發的網路層。目前還沒有做網路層，也沒有測過多名玩家同場。

## 畫風

做法與定案值見 abendrot-pixel-style 規格。Godot 版的對應：

- `PixelView` 用兩個低解析度畫布共用同一個世界：一個畫顏色（圖層 1），一個畫物件與零件編號（圖層 2）。每個模型在兩個圖層各放一份。
- 光影分階寫在 `shaders/common.gdshaderinc` 的 `ramp()`，由各材質的 `light()` 呼叫，所以陰影來自 Godot 的方向光。
- `shaders/post.gdshader` 貼在鏡頭前，讀顏色、深度與編號畫出外輪廓、零件線、敵人紅框、霧，再把顏色分階。
- 著色器裡的顏色運算都在定案的色彩數值上做，輸出前才轉成 Godot 要的線性值。

## 戰鬥規則摘要

- 攻擊鍵：按住不到 0.28 秒放開是輕擊，按住超過是重擊。弓是按住拉、放開射；弩與火槍是點一下射擊或裝填。
- 格擋：按住時正面受擊會扣耐力代替生命。按下後短時間內受擊是完美格擋：有盾會盾擊讓敵人暈眩，拿刀會自動反擊，其他武器讓敵人失衡。
- 野豬：正面顱骨減傷，側後方加傷，暈眩或失衡時加傷。衝鋒撞到樹或岩石會暈眩。
