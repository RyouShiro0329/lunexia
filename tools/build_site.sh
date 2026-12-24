#!/bin/bash
# 公開網站用的網頁版：先跑過 tools/build_web.sh，這裡再加上版本。用法：tools/build_site.sh <輸出資料夾>
# 檔名後面加上 ?v=編號，換版就是新網址，瀏覽器不會拿到快取裡的舊檔；網頁每次打開會比對 version.json，有新版就自己換上（見 web_shell.html）。
set -e
cd "$(dirname "$0")/.."
OUT="$1"; rm -rf "$OUT"; mkdir -p "$OUT"
read -r VER CODE < <(tools/version.sh)
cp -r export/web/. "$OUT/"
sed -i -E "s/const BUILD = 0;/const BUILD = $CODE;/; s/<script src=\"([a-z]+\.js)\">/<script src=\"\1?v=$CODE\">/" "$OUT/index.html"
grep -q "const BUILD = $CODE;" "$OUT/index.html" && grep -q "index.js?v=$CODE" "$OUT/index.html" || { echo "::error::版本沒有寫進網頁"; exit 1; }
printf '{"code":%s,"name":"%s"}\n' "$CODE" "$VER" > "$OUT/version.json"
touch "$OUT/.nojekyll"
cat > "$OUT/README.md" <<MD
# 露涅希亞 Lunexia：成品

這個倉庫只放建置好的成品，由自動流程覆蓋，請不要在這裡改檔案。目前是 $VER。

- 網站：https://ryoushiro0329.github.io/lunexia-play/
- Android 版：到右側的 Releases 下載 \`lunexia.apk\`。裝好之後，打開遊戲時有新版會跳出視窗，按「更新」就好。
MD
echo "網站 $VER（編號 $CODE）"
