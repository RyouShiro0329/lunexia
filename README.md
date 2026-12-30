# 露涅希亞 Lunexia

第三人稱動作冒險，用 Godot 4.4 製作，在手機瀏覽器裡就能玩。場景有厚塗寫實與像素寫實兩種畫風，設定裡隨時能換。玩家可以選了白、狐人、狼人或米諾陶斯，角色正一族一族換成照設定圖做的立體模型。

世界觀參考小說《露涅希亞》的正典。版本寫在 `src/core/game.gd`。目前的試玩內容：十種武器、二十三個職業、三次轉職；北大陸氏族聯盟的針葉林獵場與一座廢礦坑，從討伐污染野豬開始，攀上藤蔓岩壁，深入礦坑，擊敗晶背巨熊後回守望屋回報。可以單人（麥琪同行，也能請她留在村裡）或最多四人連線，有些委託會有 NPC 加入。

## 怎麼開

- 用 Godot 4.4.1 開啟這個資料夾（手機可用 Godot 官方的 Android 編輯器），按執行。
- 模型、貼圖、礦坑資料已經附在 `assets/`。要重新產生時：在 `tools/art` 依序執行 `chars.py`、`beasts.py`、`weapons.py`、`textures.py`、`textures_land.py`、`scenery.py`、`cave.py`（需要 Python、numpy、scipy、scikit-image、Pillow、opencv 與 gcc），再執行 `godot --headless -s tools/art/import_art.gd`。厚塗寫實的貼圖另外在 `tools/art/oil/`，步驟在 `docs/ARCHITECTURE.md`〈畫風〉。
- 匯出手機瀏覽器版：`tools/build_web.sh`，結果在 `export/web/`。
- 匯出招式試玩版（試作）：`tools/build_web.sh trial`，結果在 `export/trial/`。
- 匯出測試頁：`SLOT=lunexia-v11 tools/build_web.sh`，紀錄和平常玩的版本分開（名稱可以換），結果在 `export/web/`。
- 改了 `tools/web/` 的聲音後，重算 Android 版的聲音檔：`node tools/sfx/render_bank.js`（需要 playwright 與 ffmpeg）。

## 發布

合併到 `main` 後自動發布網站與 APK，版本規則見 `docs/RULES.md` 第五節。以下設定只做一次，全部可以用手機完成：

1. 在 GitHub 建立公開倉庫 `lunexia-play`，勾選「Add a README file」。原始碼留在這個私人倉庫，那邊只放成品。
2. 建立權杖（Settings → Developer settings → Fine-grained tokens）：只選 `lunexia-play`，權限只開 Contents：Read and write。權杖會到期，到期後要重做這一步和下一步。
3. 在這個倉庫的 Settings → Secrets and variables → Actions 新增 `RELEASE_TOKEN`，貼上權杖。不要貼到對話或檔案裡。
4. 到 Actions 手動執行一次「發布網站與 APK」。
5. 在 `lunexia-play` 的 Settings → Pages 選 `main` 分支、根目錄。網址是 `https://ryoushiro0329.github.io/lunexia-play/`。

`ANDROID_KEY_PASSWORD` 與 `android-key` 分支是 APK 的簽章金鑰，已經建好，不可刪除。

## 測試

| 指令 | 用途 |
|---|---|
| `tools/verify.py` | 改完之後跑這個：建置、用瀏覽器進遊戲、跑完下面大部分項目，總表在 `export/verify/result.md` |
| `tools/verify.py --visual` | 畫面比對：改之前和現在各拍一組固定畫面，列出哪幾張變了，差異圖在 `export/verify/visual/diff/`（單張比對用 `tools/visual_diff.gd`）；同時列出哪幾張要畫的東西變多 |
| `tools/balance.py dao` | 平衡比對：每條路線自動打巨熊 12 場，列出改之前和現在每秒傷害、損血差多少 |
| `tools/text_rules.py` | 檢查有沒有簡體字與大陸用語 |
| `tools/check_deployed.sh` | 發布後核對：網站、Android 更新檔、APK 是不是真的換成這一版（只讀） |
| `tools/check.sh` | 檢查腳本能否編譯 |
| `godot --headless --fixed-fps 30 -- --dev=play=dao` | 自動把主線從頭跑到尾，回報死亡次數與時間 |
| `godot --headless --fixed-fps 30 -- --dev=loop` | 逐條檢查遠征循環的規則 |
| `godot --headless --fixed-fps 30 -- --dev=crew` | 逐條檢查同伴、指令與委託 NPC |
| `godot --headless --fixed-fps 30 -- --dev=saves` | 七個版本真的存出來的檔（`tools/saves/`）讀進來，進度有沒有少 |
| `godot --headless --fixed-fps 30 -- --dev=tap` | 兩隻手一起按：左手推著搖桿，右手每一顆鍵都按得到 |
| `godot --headless --fixed-fps 30 -- --dev=soak` | 同一輪重複玩六次，節點、物件、記憶體有沒有一直漲 |
| `godot --headless --fixed-fps 30 -- --dev=pages` | 每一頁在 17 種手機、摺疊機、平板尺寸都放得下、按得到；另外檢查升級訊息、重置確認、回標題 |
| `godot --headless --fixed-fps 30 -- --dev=climb` | 爬上森林與礦坑的藤蔓牆，檢查爬得上去、鏡頭沒有被牆擋住 |
| `godot --headless --fixed-fps 30 -- --dev=trip=boar` | 自動接委託、買補給、打獵、剝取、交付，回報賺多少（可換 wolf） |
| `godot --headless --fixed-fps 30 -- --dev=fight=sword` | 森林自動對戰（可換 dao、greatsword、hammer、spear、dagger、bow、fist、staff） |
| `godot --headless --fixed-fps 30 res://src/trial/trial.tscn -- --trial=moves` | 十種武器的每一招自動放一遍，看傷害與次數（`rules` 規則、`cases` 以前出過的毛病、`cut` 放到一半被打、`pages` 各種畫面大小、`fields` 每個場地亂按、`bear` 二十三個職業打巨熊；後面加 `:dao` 只測一種武器） |
| `RES=480x222 tools/run_local.sh 900 --fixed-fps 30 res://src/trial/trial.tscn -- --trial=flash:rift` | 閃光安全：這一招有沒有大片畫面一秒閃超過 3 下（可換武器名稱，或 `1/4` 分四份） |
| `godot --headless --fixed-fps 30 res://tools/net_test.tscn` | 兩個世界互連，檢查連線規則 |
| `godot --headless -- --dev=sound` | 檢查 Android 版的聲音 |
| `tools/update_test.sh` | 實際打包兩個版本，檢查遊戲內更新 |
| `tools/run_local.sh 200 -- --dev=tour`（或 cave、anim、foes、hud、party、perf） | 截圖、動作連拍、繪製量統計 |

同時跑好幾個測試時，每個要設不同的 `XDG_DATA_HOME`，否則會互相覆寫存檔而誤報失敗。

## 資料夾

| 資料夾 | 內容 |
|---|---|
| `assets/` | 由腳本產生的模型、貼圖、礦坑資料，以及明體字型 |
| `shaders/` | 角色、外框、場景、地面、礦坑、水、火、天空、特效、調色 |
| `src/core/` | 進入點、全域狀態與存檔、音效介面、玩家輸入 |
| `src/data/` | 資料表：武器、物品、屬性、同伴、玩家進度、武器熟練度（`growth.gd`） |
| `src/data/arts/` | 十種武器的技能樹、職業與招式，一種武器一個檔 |
| `src/anim/` | 動作系統：反向運動學、腳步、揮砍、四足步態、布料 |
| `src/actors/` | 玩家角色、同伴電腦、敵人（野豬、狼、蝙蝠、巨熊） |
| `src/combat/` | 投射物、粒子、刀光、地面危險區、魔眼殘影、招式事件與特效（`art_events.gd`、`art_fx.gd`）、異常狀態 |
| `src/world/` | 世界規則、兩張戶外地圖（`isle.gd`、`forest.gd`，共用 `land.gd`）、礦坑、委託流程、驛站與營地 |
| `src/net/` | 多人連線 |
| `src/trial/` | 招式試玩版，正式版不打包 |
| `src/render/` | 3D 畫面與自動畫質、模型庫、角色合併網格、跟隨鏡頭 |
| `src/world/village.gd` | 村莊佈置、村民、補給處位置 |
| `src/ui/` | 介面外觀、畫筆（`ui_paint.gd`）、圖示、觸控按鍵、戰鬥資訊、操作提示（`coach.gd`）、選單 |
| `tools/art/` | 產生所有美術的腳本 |
| `tools/map/` | 產生月霞的地形與擺設（`tsukika.py`）、地圖頁的羊皮紙底圖（`chart.py`） |
| `tools/sfx/` | 刀劍音效的混音腳本與錄音來源（CC0） |
| `tools/web/` | 瀏覽器端：聲音（`audio.js`、`sfx.js`、`sfx/`）、連線（`net.js`）、繪圖加速（`gl.js`）、影格率上限（`pace.js`） |
| `docs/` | 架構說明、世界觀對照、招式總表（`SKILLS.md`）、文字檢查清單（`WRITING_STYLE.md`） |
| `.claude/skills/` | 給 AI 用的技能：驗證、文字檢查、獨立審查、開 PR 到確認發布 |

## 常見的修改

- 加武器或調數值：`src/data/weapons.gd`；揮砍動作在 `src/anim/swings.gd`。
- 加招式、改職業：`src/data/arts/`，改完跑 `godot --headless -s tools/skills_doc.gd` 更新 `docs/SKILLS.md`。熟練度門檻：`src/data/arts.gd` 的 `GATE`；熟練度曲線：`src/data/growth.gd` 的 `need()`。
- 屬性與角色升級曲線：`src/data/skills.gd`。物品、價格、重量、剝取：`src/data/items.gd`。委託與報酬：`src/data/contracts.gd`。
- 改模型：改 `tools/art` 裡的腳本並執行，再執行 `godot --headless -s tools/art/import_art.gd`。改到樹或枝葉、樹皮的貼圖時，再跑一次 `tools/art/bake_far.gd` 重拍遠景的樹（用法在檔案開頭）。
- 改月霞的地形、地名、村民、擺設：`tools/map/tsukika.py`，步驟在 `docs/ARCHITECTURE.md`〈改地圖要重跑的東西〉。船與驛車去哪裡：`src/data/voyages.gd`。
- 改礦坑地形與擺設：`tools/art/cave.py`（地形公式在 `cave.c`），光影會一起重新烘焙。
- 加敵人：繼承 `src/actors/enemy.gd`，在 `GameWorld.make_enemy()` 與 `spawn_all()` 登記，並在 `src/net/net_room.gd` 的 `KINDS`、`EST` 補上種類與狀態名稱。
- 加同伴、改同伴的台詞：`src/data/companions.gd`。誰在哪件委託加入：`src/data/contracts.gd` 的 `with`。什麼時候說話在 `src/world/quest.gd` 的 `_chat()`。
- 改配樂：`tools/web/audio.js` 的 `SONG`，音符用 MIDI 編號、時間用十六分音符。
