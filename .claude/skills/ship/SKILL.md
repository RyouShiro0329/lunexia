---
name: ship
description: Use when 露涅希亞（lunexia）的修改做完準備開 PR、主人說可以合併或部署上去、PR 剛合併要確認發布、或要向主人回報「更新好了」的時候。
---

# 開 PR、合併、確認發布、回報

規則的正本是 `AGENTS.md` 與 `docs/RULES.md`；這裡只排順序。兩邊寫的不一樣時照倉庫的規則做，並在回報裡提一句。

## 一、開 PR 之前

1. 照 `verify` 技能驗證到全部通過。先在雲端跑穩，再推上 GitHub（`docs/RULES.md` 四之 9）。畫面有關的修改加 `--visual`。
2. 遊戲內容有改（`src`、`assets`、`shaders`、`scenes`、`tools/web`、`tools/web_shell.html`、`project.godot`、`export_presets.cfg`，正本是 `.github/workflows/check.yml` 的「版本號」那一步）才加版本：只改 `src/core/game.gd` 的 `VERSION`。只改文件、工具、測試不加，也不會發布新版。
3. `docs/HANDOFF.md` 改寫成現況，不往後加。新增或改了文字，照 `writing-style` 技能檢查。
4. 推上分支、開 PR。PR 說明先寫結果，再寫實際跑過的驗證、未測試的項目、待主人決定的事。
5. 照 `review-pr` 技能派獨立審查員。

## 二、合併

主人在對話裡說可以合併（或「部署上去」）才合併；這句話只管它說的那個 PR。合併前確認兩件事：

- GitHub 的「檢查」在 PR 最新的那個提交上是通過的。
- 有加版本的 PR：`main` 現在的版本還比它小。別的 PR 先用掉同一個版本的話，合併後不會發布，核對也會因為線上已經是那個版本而誤報通過。先把 `main` 併進來、版本再加一。

## 三、合併之後

版本沒變的 PR 不會發布，回報寫「這次沒有新版」，不用核對。版本有加的，GitHub 的「發布網站與 APK」會自動執行，約兩三分鐘，照順序做：

1. 換到合併後的 `main`。留在舊分支上，讀到的是舊的程式：
   ```
   git fetch origin main && git checkout --detach origin/main && tools/version.sh
   ```
2. 看那次執行的結果（還在跑就等，不要連續一直查）：
   ```
   gh api "repos/RyouShiro0329/lunexia/actions/workflows/release.yml/runs?head_sha=$(git rev-parse origin/main)" \
     --jq '.workflow_runs[] | [.id, .status, .conclusion] | @tsv'
   ```
3. 自己核對一次，**版本要寫出來**，寫這次要發的那一版：
   ```
   tools/check_deployed.sh v0.22.1 540 20
   ```
   改過打包或更新流程時加 `--pack`，會把約 40 MB 的資料包抓下來核對大小與 SHA-256。

| 結束碼 | 意思 | 接著做 |
|---|---|---|
| 0 | 網站、Android 更新檔、APK 都是這一版 | 部署完成，可以回報 |
| 1 | 時間到了還沒對上，訊息會寫網站與更新檔各是哪一版 | 看第 2 步那次執行哪一步失敗，照實回報，不說更新好了。只有「讀不到」、那次執行卻成功，是這個環境連不到其中一邊，照結束碼 3 處理 |
| 2 | 指令寫錯，或讀不到倉庫裡的設定 | 照印出來的用法改 |
| 3 | 這個環境連不到網站 | 改看那次執行的紀錄，見下面 |

看紀錄確認時，三樣都要有才算：「執行：yes」、「網站：yes」、「發布核對通過：這一版」。回報寫明「看 GitHub 紀錄確認，沒有自己連上去看」。

```
gh api repos/RyouShiro0329/lunexia/actions/runs/<執行編號>/jobs --jq '.jobs[0].id'
gh api repos/RyouShiro0329/lunexia/actions/jobs/<工作編號>/logs | grep -E "執行：|發布核對"
```

## 四、招式試玩版

改到招式、特效、手感、按法時，部署確認之後要另外更新招式試玩版：它不會跟著正式遊戲更新，主人靠它才知道變得怎樣。其他修改不用。

1. 在合併後的 `main` 上執行 `tools/build_web.sh trial`，成品在 `export/trial/`。
2. 更新同一個 Artifact：主人名下標題是「露涅希亞 招式試玩版」的那一頁（不是「・九種武器」、「音效」、「畫風」那幾頁）。不要另開新頁，主人的試玩紀錄跟著頁面走。
3. 同一天有好幾個 PR 各自發布時，由最後合併的那一個更新，免得互相蓋掉。

## 五、回報「更新好了」

主人說的「更新好」是指部署完成，而且每次更新好都要通知。所以第三節確認過才能說。內容依序是：

1. 結果與版本，例如「v0.22.1 更新好了」。
2. 網站連結；手機 App 打開會跳更新視窗。這次要重新下載 APK（`SHELL` 有加）就要明講。
3. 招式試玩版的連結。該更新卻沒更新，就寫沒有和原因。
4. 要主人在手機上特別試的地方。手機實機一律寫「待主人實機驗收」。

跑過的測試、審查結果照 `docs/RULES.md` 六，各用一行帶過。
