# 露涅希亞（Lunexia）：給所有 AI 的入口

手機可玩的第三人稱動作冒險，用 Godot 4.4.1 製作。目前是新畫風版（高解析場景、像素貼圖、方塊角色）；舊畫風 0.3.1 留在 `main` 的歷史裡。

**硬規則（細節見 `docs/RULES.md`）**
1. 遊戲文字、文件、回報一律用台灣繁體中文與台灣用語。
2. 世界觀以小說正典為準，對照表在 `docs/WORLD.md`。正典沒寫或有衝突的，交給主人決定。
3. `assets/models/`、`assets/tex/`、`assets/data/` 底下的檔案是產生出來的，不手改。要改就改 `tools/art/` 的腳本再重新匯入（步驟在 `README.md`）。
4. 不自己合併 PR，主人說可以合併才合併。
5. 不為了讓檢查通過而刪測試或放寬檢查。
6. 改完遊戲，回報之前先照 `.claude/skills/verify/SKILL.md` 驗證。另外三套流程也在 `.claude/skills/`：寫任何文字照 `writing-style`；從準備開 PR、合併到確認發布照 `ship`；PR 開好後派人審查照 `review-pr`。

開工前依序讀（只讀需要的部分）：
1. `docs/RULES.md`：開發規則、檔案放哪裡、怎麼測試
2. `docs/HANDOFF.md`：目前版本、待主人決定、待辦、已知問題
3. `docs/ARCHITECTURE.md`：程式分層
4. `docs/WORLD.md`：世界觀對照（改劇情、敵人、武器、技能時讀）
5. `docs/UI_STYLE.md`：介面風格，比照《零號病例》與《往日餘暉》（做或改介面時讀）

規則有衝突時，以主人（了白）在對話裡最新的明確指示為準，並在回報裡寫出衝突。
