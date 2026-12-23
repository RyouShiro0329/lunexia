#!/bin/bash
# 產生遊戲內更新用的 game.pck（資料包）與 update.json（說明檔）。先寫好 apk_version.json 再執行。用法：tools/build_update.sh <輸出資料夾>
set -e
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
OUT="$1"
rm -f "$OUT/game.pck"
"$GODOT" --headless --export-pack Android "$OUT/game.pck" > "$OUT/export-pack.log" 2>&1 || true
[ -s "$OUT/game.pck" ] || { tail -20 "$OUT/export-pack.log"; echo "::error::沒有產生更新用的資料包"; exit 1; }
SHELL_N=$(sed -n 's/^const SHELL := \([0-9]*\).*/\1/p' src/core/boot.gd)
[ -n "$SHELL_N" ] || { echo "::error::讀不到 boot.gd 的 SHELL"; exit 1; }
python3 - "$OUT" "$SHELL_N" <<'PY'
import hashlib, json, sys
out, shell = sys.argv[1], int(sys.argv[2])
data = open(out + "/game.pck", "rb").read()
info = json.load(open("apk_version.json", encoding="utf-8"))
info.update(shell=shell, pack={"size": len(data), "sha256": hashlib.sha256(data).hexdigest()})
json.dump(info, open(out + "/update.json", "w", encoding="utf-8"))
print(info)
PY
