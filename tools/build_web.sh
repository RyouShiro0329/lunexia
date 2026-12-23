#!/bin/bash
# 匯出手機瀏覽器版到 export/web/。用法：tools/build_web.sh
set -e
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
OUT=export/web
python3 tools/charset.py >/dev/null || true
rm -rf "$OUT" && mkdir -p "$OUT/raw"
"$GODOT" --headless --import >/dev/null 2>&1 || true
"$GODOT" --headless --export-release Web "$OUT/raw/index.html" 2>&1 | grep -E "ERROR|error" | grep -v "cleanup" || true
gzip -9 -c "$OUT/raw/index.wasm" > "$OUT/index.wasm.bin"
gzip -9 -c "$OUT/raw/index.pck" > "$OUT/index.pck.bin"
cp "$OUT/raw/index.js" "$OUT/index.js"
cp tools/web/*.js "$OUT/"
mkdir -p "$OUT/sfx" && cp tools/web/sfx/*.mp3 "$OUT/sfx/"
for f in "$OUT"/raw/index.audio*.js; do cp "$f" "$OUT/"; done
TOTAL=$(( $(stat -c %s "$OUT/raw/index.wasm") + $(stat -c %s "$OUT/raw/index.pck") ))
sed "s/__TOTAL__/$TOTAL/" tools/web_shell.html > "$OUT/index.html"
rm -rf "$OUT/raw"
ls -la "$OUT"
