#!/bin/bash
# 發布後核對：網站和 Android 的更新檔是不是真的換成這一版了。只讀，不寫任何東西。
# 做法取自《零號病例・即時版》的 tools/check-deployed.sh 與《零號病例》的「發布後檢查正式站」。
# 主人說的「更新好」是指部署完成，所以合併之後要等這支通過，才能回報更新好了。
#
# 用法：tools/check_deployed.sh [版本] [最多等幾秒] [每幾秒試一次] [--pack]
#   版本沒寫就用 src/core/game.gd 現在的版本（合併後在 main 上跑）。例：tools/check_deployed.sh v0.22.0 600 20
#   --pack：另外把更新用的資料包整個抓下來（約 40 MB），核對大小與 SHA-256。
# 核對：1. 網站的 version.json　2. 發行版「最新一版」的 update.json（手機就是讀這個）　3. APK 下載得到
# GitHub Pages 換版要一兩分鐘，所以沒對上會重試到時間用完。
# 都對：結束碼 0。時間用完還沒對上：結束碼 1，並印出最後看到的版本。這個環境連不到網站：結束碼 3。
cd "$(dirname "$0")/.."
PACK=no; A=()
for x in "$@"; do [ "$x" = --pack ] && PACK=yes || A+=("$x"); done
read -r NOW NOWCODE < <(tools/version.sh) || exit 2
VER="${A[0]:-$NOW}"; MAX="${A[1]:-600}"; EVERY="${A[2]:-20}"
if ! [[ "$MAX" =~ ^[0-9]+$ && "$EVERY" =~ ^[1-9][0-9]*$ && "$VER" =~ ^v([0-9]+)\.([0-9]+)\.([0-9]+)$ ]]; then      # 版本放最後比，下一行要用它拆出來的三段
  echo "用法：tools/check_deployed.sh [版本，例如 v0.22.0] [最多等幾秒] [每幾秒試一次] [--pack]"; exit 2
fi
CODE=$((10#${BASH_REMATCH[1]} * 10000 + 10#${BASH_REMATCH[2]} * 100 + 10#${BASH_REMATCH[3]}))
REPO=$(sed -n 's/^const REPO := "\(.*\)"/\1/p' src/core/updater.gd)
[ -n "$REPO" ] || { echo "讀不到 src/core/updater.gd 的 REPO"; exit 2; }
SITE="https://$(echo "${REPO%%/*}" | tr 'A-Z' 'a-z').github.io/${REPO##*/}"
REL="https://github.com/$REPO/releases/latest/download"
code() { python3 -c 'import json,sys
try: print(int(json.load(sys.stdin).get("code", 0)))
except Exception: print(0)'; }
START=$(date +%s); N=0
while :; do
  N=$((N + 1))
  WEB=$(curl -fsSL --max-time 20 "$SITE/version.json?check=$CODE-$N-$RANDOM" 2>/dev/null); E=$?      # 每次換一個參數，避開快取
  case $E in 5|6|7|56|97)      # 連線就被擋（不是網站回報沒有這個檔）：等也沒用
    echo "發布核對沒做：這個環境連不到 $SITE（curl 結束碼 $E）。改看 GitHub 上「發布網站與 APK」那次執行的紀錄，回報寫明是看紀錄確認的"; exit 3;;
  esac
  UPD=$(curl -fsSL --max-time 30 "$REL/update.json" 2>/dev/null)
  W=$(echo "$WEB" | code); U=$(echo "$UPD" | code)
  [ "$W" = "$CODE" ] && [ "$U" = "$CODE" ] && break
  if [ $(( $(date +%s) - START + EVERY )) -gt "$MAX" ]; then
    echo "發布核對沒過：等了 $(( $(date +%s) - START )) 秒、試了 $N 次。要的是 $VER（編號 $CODE），網站是編號 ${W/#0/讀不到}，Android 更新檔是編號 ${U/#0/讀不到}"
    exit 1
  fi
  sleep "$EVERY"
done
echo "網站：$VER（$SITE/）"
echo "Android 更新檔：$VER，$UPD"
R=0
APK=$(curl -fsSIL --max-time 60 "$REL/lunexia.apk" 2>/dev/null | tr -d '\r' | awk 'tolower($1) == "content-length:" { n = $2 } END { print n + 0 }')
if [ "$APK" -gt 1000000 ]; then echo "APK：下載得到，$((APK / 1048576)) MB"; else echo "發布核對沒過：APK 下載不到（$REL/lunexia.apk）"; R=1; fi
if [ "$VER" = "$NOW" ]; then      # 手邊就是這一版的原始碼時，順便對 App 本體的代數
  WANT=$(sed -n 's/^const SHELL := \([0-9]*\).*/\1/p' src/core/boot.gd)
  GOT=$(echo "$UPD" | python3 -c 'import json,sys; print(json.load(sys.stdin).get("shell", ""))')
  [ "$WANT" = "$GOT" ] || { echo "發布核對沒過：更新檔寫的 App 本體是第 $GOT 代，原始碼（src/core/boot.gd 的 SHELL）是第 $WANT 代"; R=1; }
fi
if [ "$PACK" = yes ]; then
  T=$(mktemp); trap 'rm -f "$T"' EXIT
  curl -fsSL --max-time 600 -o "$T" "$REL/game.pck" || { echo "發布核對沒過：資料包下載不到"; exit 1; }
  echo "$UPD" | python3 -c 'import hashlib, json, sys
p, d = json.load(sys.stdin)["pack"], open(sys.argv[1], "rb").read()
ok = len(d) == p["size"] and hashlib.sha256(d).hexdigest() == p["sha256"]
print("資料包：大小與 SHA-256 都對" if ok else "發布核對沒過：資料包和更新檔寫的不一樣（%d 位元組，%s）" % (len(d), hashlib.sha256(d).hexdigest()))
sys.exit(0 if ok else 1)' "$T" || R=1
fi
[ $R = 0 ] && echo "發布核對通過：$VER（第 $N 次，$(( $(date +%s) - START )) 秒）"
exit $R
