#!/bin/bash
# 檢查所有腳本能不能通過編譯，招式的姿勢與事件有沒有取到重複的名字（後面的會被前面的蓋掉，引擎不會說），瀏覽器版的影格率上限準不準。用法：tools/check.sh
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
command -v "$GODOT" >/dev/null || { echo "找不到 Godot，沒有檢查（tools/verify.py 會自動下載）"; exit 1; }
OUT=$(timeout 120 "$GODOT" --headless --quit 2>&1 | grep -E -A1 "SCRIPT ERROR|Parse Error|Compile Error" | grep -vE "^--$")
if [ -n "$OUT" ]; then echo "$OUT" | head -40; exit 1; fi
DUP=$(awk 'FNR == 1 || /^(static )?func / { split("", seen) }
	/^\t\t"[a-z_0-9]+"(, "[a-z_0-9]+")*:/ { s = $0; sub(/:[^"]*$/, "", s); sub(/:.*/, "", s); n = split(s, k, /"/)
		for (i = 2; i <= n; i += 2) { if (k[i] in seen) print FILENAME ":" FNR " 的 " k[i] " 和第 " seen[k[i]] " 行撞名"; seen[k[i]] = FNR } }' src/anim/art_poses.gd src/combat/art_events.gd)
if [ -n "$DUP" ]; then echo "$DUP"; exit 1; fi
if command -v node >/dev/null; then node tools/pace_test.js || exit 1; fi
echo "腳本檢查通過"
