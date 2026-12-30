#!/bin/bash
# 匯出手機瀏覽器版到 export/web/。用法：tools/build_web.sh
# 招式試玩版（試作）到 export/trial/：tools/build_web.sh trial
# 月霞地圖試玩版（試作）到 export/isle/：tools/build_web.sh isle
# 測試頁，紀錄和平常玩的分開：SLOT=lunexia-v11 tools/build_web.sh
set -e
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
OUT=export/web
PRESET=Web
PAGE=(-e "s/'lunexia-hd'/'${SLOT:-lunexia-hd}'/")
if [ "$1" = trial ]; then
  OUT=export/trial
  PRESET="Web Trial"
  # 存檔和正式版分開，頁面標明是試玩版
  PAGE=(-e "s/'lunexia-hd'/'lunexia-trial'/" -e "s#<title>露涅希亞 Lunexia</title>#<title>露涅希亞 招式試玩版</title>#" -e 's#^<meta name="claude:search".*#<meta name="claude:search" content="露涅希亞的招式試玩版（試作）。方塊像素畫風的手機動作遊戲，九種武器、每個職業兩條路線，在技能樹裡挑四招加一顆核心技能，對稻草野豬、狼群、蝙蝠和巨熊試打。">#' -e 's#<small>L U N E X I A</small>#<small>招式試玩版（試作）</small>#')
fi
# 就是正式版，只有存檔分開、頁面標明是試玩版。換一批要從頭玩的東西時，把存檔名字的數字加一
if [ "$1" = isle ]; then
  OUT=export/isle
  PAGE=(-e "s/'lunexia-hd'/'${SLOT:-lunexia-isle24}'/" -e "s#<title>露涅希亞 Lunexia</title>#<title>露涅希亞 月霞地圖試玩版</title>#" -e 's#^<meta name="claude:search".*#<meta name="claude:search" content="露涅希亞的月霞地圖試玩版（試作）。一公里見方的島，從穗月村走到漁港，途中有大瀑布、月霞城與鳥居參道；可以搭驛站、合成紮營組、接委託，也能搭船去獵場村。">#' -e 's#<small>L U N E X I A</small>#<small>月霞地圖試玩版（試作）</small>#')
fi
python3 tools/charset.py >/dev/null || true
rm -rf "$OUT" && mkdir -p "$OUT/raw"
"$GODOT" --headless --import >/dev/null 2>&1 || true
"$GODOT" --headless --export-release "$PRESET" "$OUT/raw/index.html" 2>&1 | grep -E "ERROR|error" | grep -v "cleanup" || true
gzip -9 -c "$OUT/raw/index.wasm" > "$OUT/index.wasm.bin"
gzip -9 -c "$OUT/raw/index.pck" > "$OUT/index.pck.bin"
cp "$OUT/raw/index.js" "$OUT/index.js"
cp tools/web/*.js "$OUT/"
mkdir -p "$OUT/sfx" && cp tools/web/sfx/*.mp3 "$OUT/sfx/"
for f in "$OUT"/raw/index.audio*.js; do cp "$f" "$OUT/"; done
TOTAL=$(( $(stat -c %s "$OUT/raw/index.wasm") + $(stat -c %s "$OUT/raw/index.pck") ))
sed -e "s/__TOTAL__/$TOTAL/" "${PAGE[@]}" tools/web_shell.html > "$OUT/index.html"
rm -rf "$OUT/raw"
ls -la "$OUT"
