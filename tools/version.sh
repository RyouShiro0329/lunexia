#!/bin/bash
# 版本只有一個來源：src/core/game.gd 的 VERSION。印出「v0.10.0 1000」（顯示用的版本、比大小用的編號）。用法：tools/version.sh
# 編號＝第一位 ×10000 ＋ 第二位 ×100 ＋ 第三位，Android 靠它判斷能不能覆蓋安裝。
set -e
V=$(sed -n 's/^const VERSION := "\([0-9]*\.[0-9]*\.[0-9]*\)"$/\1/p' "$(dirname "$0")/../src/core/game.gd")
[ -n "$V" ] || { echo "::error::game.gd 的 VERSION 要是三位數字，例如 0.10.0" >&2; exit 1; }
IFS=. read -r A B C <<< "$V"
[ "$B" -lt 100 ] && [ "$C" -lt 100 ] || { echo "::error::版本的第二、三位不能超過 99" >&2; exit 1; }
echo "v$V $((10#$A * 10000 + 10#$B * 100 + 10#$C))"
