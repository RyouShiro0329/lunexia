#!/bin/bash
# 打包 Android 版：lunexia.apk，以及遊戲內更新用的 game.pck 與 update.json。用法：tools/build_apk.sh <輸出資料夾>
# 簽章金鑰由 GODOT_ANDROID_KEYSTORE_RELEASE_PATH、_USER、_PASSWORD 指定；需要 Android SDK 與 Java（見 docs/RULES.md）。
set -e
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
OUT="$1"; mkdir -p "$OUT"
read -r VER CODE < <(tools/version.sh)
cp export_presets.cfg "$OUT/presets.bak"
trap 'mv -f "$OUT/presets.bak" export_presets.cfg; rm -f apk_version.json' EXIT      # 版本只在打包時寫進去，不留在倉庫
printf '{"code":%s,"name":"%s"}\n' "$CODE" "$VER" > apk_version.json
sed -i "s/^version\/code=.*/version\/code=$CODE/; s/^version\/name=.*/version\/name=\"$VER\"/" export_presets.cfg
"$GODOT" --headless --import >/dev/null 2>&1 || true
rm -f "$OUT/lunexia.apk"
"$GODOT" --headless --export-release Android "$OUT/lunexia.apk" > "$OUT/export.log" 2>&1 || true
[ -s "$OUT/lunexia.apk" ] || { grep -vE "^$|Storing" "$OUT/export.log" | tail -30; echo "::error::沒有產生 APK"; exit 1; }
tools/build_update.sh "$OUT"
echo "打包完成 $VER（編號 $CODE）　APK $(stat -c %s "$OUT/lunexia.apk") 位元組　資料包 $(stat -c %s "$OUT/game.pck") 位元組"
