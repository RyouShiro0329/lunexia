#!/bin/bash
# 匯出手機瀏覽器版到 export/web/。用法：tools/build_web.sh
# 招式試玩版（試作）到 export/trial/：tools/build_web.sh trial
# 月霞地圖試玩版（試作）到 export/isle/：tools/build_web.sh isle
# 斜俯視試玩（試作）到 export/top/：tools/build_web.sh top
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
# 斜俯視試玩：月霞的一小塊，鏡頭可以和背後鏡頭互換（src/top）
if [ "$1" = top ]; then
  OUT=export/top
  PRESET="Web Top"
  PAGE=(-e "s/'lunexia-hd'/'${SLOT:-lunexia-top1}'/" -e "s#<title>露涅希亞 Lunexia</title>#<title>露涅希亞 斜俯視試玩</title>#" -e 's#^<meta name="claude:search".*#<meta name="claude:search" content="露涅希亞的斜俯視試玩（試作）。月霞的山中小社與穗月村，同一塊地圖、同一批獸人與武器，狼人與米諾陶斯換上新做的毛髮、皮甲與鐵甲；可以在斜俯視和背後鏡頭之間切換，有霧夜、黃昏、白天三種光線。能打狼、野豬、沼屍、骨狼、殘兵、提燈人、爬行者和首領吞軌者；格擋很耗耐力，地上的金線擋得住、紅線只能躲。">#' -e 's#<small>L U N E X I A</small>#<small>斜俯視試玩（試作）</small>#')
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
if [ "$1" = top ] && [ -f assets/haunt/web/hits.mp3 ]; then      # 斜俯視試玩另外帶的打擊聲，沒有放進倉庫
  cp assets/haunt/web/hits.mp3 "$OUT/sfx/hits.mp3"
  echo "window.LunSfx.hits = $(python3 -c 'import json; print(json.dumps(json.load(open("assets/haunt/sfx.json"))["web"]))');" >> "$OUT/sfx.js"
fi
if [ "$1" = top ] && ls assets/drawn/*.webp >/dev/null 2>&1; then      # 主角的新造型不塞進資料包，頁面另外下載再放進遊戲的檔案系統
  mkdir -p "$OUT/drawn" && cp assets/drawn/*.webp assets/drawn/*.bin "$OUT/drawn/"
  MORE=$(cd "$OUT" && ls drawn/* | sed "s/.*/'&'/" | paste -sd,)
  PAGE+=(-e "s#^engine.startGame(#Promise.all([$MORE].map((f) => engine.preloadFile(f, '/' + f))).then(() => engine.startGame(#" -e "s#+ '%'; } })\$#+ '%'; } }))#")
fi
if [ "$1" = top ]; then      # 引擎預設先畫在另一張和螢幕一樣大的圖，再整張複製過去，瀏覽器還要多留一份。一次畫完才交出去的遊戲用不到
  sed -i 's/if(contextAttributes.explicitSwapControl&&!contextAttributes.renderViaOffscreenBackBuffer){/if(false){/' "$OUT/index.js"
  grep -q 'if(false){contextAttributes.renderViaOffscreenBackBuffer=true}' "$OUT/index.js" || { echo "引擎的 index.js 變了，少複製一次畫面的修改沒套上"; exit 1; }
fi
for f in "$OUT"/raw/index.audio*.js; do cp "$f" "$OUT/"; done
[ -d "$OUT/drawn" ] && EXTRA=$(du -cb "$OUT"/drawn/* | tail -1 | cut -f1)
TOTAL=$(( ${EXTRA:-0} + $(stat -c %s "$OUT/raw/index.wasm") + $(stat -c %s "$OUT/raw/index.pck") ))
sed -e "s/__TOTAL__/$TOTAL/" "${PAGE[@]}" tools/web_shell.html > "$OUT/index.html"
rm -rf "$OUT/raw"
ls -la "$OUT"
