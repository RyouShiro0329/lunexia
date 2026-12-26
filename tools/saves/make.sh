#!/bin/bash
# 用某一個舊版的遊戲真的存一次檔，放進 tools/saves/，給「舊版存檔」那項測試讀。
# 用法：tools/saves/make.sh <提交或分支> […]。例：tools/saves/make.sh 031bc95
# 什麼時候要跑：存檔多了或改了欄位（測試會提醒）。跑的是改完並提交之後的那一版。舊的存檔檔案不要刪，玩家手機裡什麼版本都可能有。
set -e
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
for C in "$@"; do
  T=$(mktemp -d)
  git worktree add -q --detach "$T/game" "$C"
  cp tools/saves/maker.gd "$T/game/tools/dev_driver.gd"
  (cd "$T/game" && "$GODOT" --headless --import) >/dev/null 2>&1 || true
  for K in early late; do
    OUT=$(cd "$T/game" && XDG_DATA_HOME="$T/$K" timeout 120 "$GODOT" --headless --fixed-fps 30 -- --dev=$K 2>&1 || true)
    V=$(sed -n 's/^存好了 \(v.*\)$/\1/p' <<< "$OUT")
    F=$(find "$T/$K" -name save.json | head -1)
    if [ -z "$V" ] || [ -z "$F" ] || grep -q "SCRIPT ERROR\|Parse Error" <<< "$OUT"; then
      echo "$C 的 $K 沒存成："; grep -A2 "ERROR\|Error" <<< "$OUT" | head -20
    else
      python3 -c 'import json, sys; d = json.load(open(sys.argv[1])); d["at"] = 0; json.dump(d, open(sys.argv[2], "w"), ensure_ascii=False, indent=1, sort_keys=True); print(file=open(sys.argv[2], "a"))' "$F" "tools/saves/$V-$K.json"
      echo "tools/saves/$V-$K.json"
    fi
  done
  git worktree remove --force "$T/game"; rm -rf "$T"
done
