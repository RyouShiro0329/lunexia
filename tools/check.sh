#!/bin/bash
# 檢查所有腳本能不能通過編譯。用法：tools/check.sh
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
OUT=$(timeout 120 "$GODOT" --headless --quit 2>&1 | grep -E -A1 "SCRIPT ERROR|Parse Error|Compile Error" | grep -vE "^--$")
if [ -n "$OUT" ]; then echo "$OUT" | head -40; exit 1; fi
echo "腳本檢查通過"
