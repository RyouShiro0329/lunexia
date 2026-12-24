#!/bin/bash
# 遊戲內更新從頭到尾跑一次：舊版資料包當成已安裝的 App，從本機的小伺服器下載新版，重開後確認真的換成新版。
# 新版在暫存副本裡做，不動工作目錄的程式。用法：tools/update_test.sh（約一分鐘）
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
W=$(mktemp -d)
export XDG_DATA_HOME="$W/data"      # 存檔放暫存區，不碰真正的存檔
U="$XDG_DATA_HOME/godot/app_userdata/露涅希亞 Lunexia/update"
PORT="${PORT:-8765}"
FAIL=0
trap 'kill $SRV $SLOW 2>/dev/null; rm -rf "$W"' EXIT

ok() { if eval "$2"; then echo "通過　$1"; else echo "失敗　$1"; echo "$OUT" | tail -15; FAIL=1; fi; }
# 複製專案，寫上版本，並讓標題畫面印出目前跑的是哪一版
copy() {
	mkdir -p "$W/$1/out" && tar -c --exclude=./.git --exclude=./export --exclude=./tools/art . | tar -x -C "$W/$1"
	printf '{"code":%s,"name":"v%s"}' "$2" "$3" > "$W/$1/apk_version.json"
	sed -i "s/^const VERSION := .*/const VERSION := \"$3\"/" "$W/$1/src/core/game.gd"
	sed -i 's/^\tupdate_page.check()/\tprint("［測試］執行 ", Game.VERSION, " 內建 ", Boot.builtin_code)\n&/' "$W/$1/src/core/main.gd"
}
# 新舊兩版同時打包。Godot 打包時會寫 /tmp/tmpproject.binary，檔名固定、位置改不掉，所以匯入並行、打包輪流（flock），不然會互相蓋掉
build() { "$GODOT" --headless --path "$W/$1" --import >/dev/null 2>&1; GODOT="$GODOT" flock "$W/pack.lock" "$W/$1/tools/build_update.sh" "$W/$1/out" >/dev/null || { cat "$W/$1/out/export-pack.log"; exit 1; }; }
run() { OUT=$(cd "$W" && timeout 90 "$GODOT" --headless --main-pack "$W/app.pck" --quit-after "$1" -- "${@:2}" 2>&1); }
get() { run 600 --updateurl=http://127.0.0.1:$PORT/ --autoupdate; }
clean() { ! grep -qE "SCRIPT ERROR|Parse Error" <<< "$OUT"; }

copy old 90001 9.0.1; build old & OLD=$!
copy new 90002 9.0.2
# 新版多一個新類別，連自動載入的 Game 也用到它
printf 'class_name UpdateProbe\nstatic func hello() -> String:\n\treturn "新類別可以用"\n' > "$W/new/src/core/update_probe.gd"
sed -i 's/^func _ready() -> void:/&\n\tprint("［測試］", UpdateProbe.hello())/' "$W/new/src/core/game.gd"
build new
wait $OLD || exit 1
cp "$W/old/out/game.pck" "$W/app.pck"
mkdir -p "$W/www/latest/download" "$W/www/download/v9.0.2"      # 網址和 GitHub 的發行頁一樣
PACK="$W/www/download/v9.0.2/game.pck"; INFO="$W/www/latest/download/update.json"
(cd "$W/www" && exec python3 -m http.server $PORT --bind 127.0.0.1 >/dev/null 2>&1) & SRV=$!
sleep 1
serve() { cp "$W/new/out/game.pck" "$PACK"; cp "$W/new/out/update.json" "$INFO"; }

run 600
ok "進遊戲前把模型、貼圖、著色器全部讀好" 'grep -qE "［載入］讀好 [0-9]{3} 個檔案，讀不到 \[\]" <<< "$OUT" && clean'
ok "沒有更新時執行內建版本" 'grep -q "執行 9.0.1" <<< "$OUT" && clean'
get
ok "伺服器沒有東西時照常開啟" 'grep -q "執行 9.0.1" <<< "$OUT" && [ ! -e "$U/next.json" ] && clean'
serve; printf x >> "$PACK"; get
ok "大小不對就不採用" 'grep -q "檔案大小不對" <<< "$OUT" && [ -z "$(ls "$U")" ]'
serve; printf X | dd of="$PACK" bs=1 seek=5000 conv=notrunc 2>/dev/null; get
ok "內容不對就不採用" 'grep -q "檔案內容不對" <<< "$OUT" && [ -z "$(ls "$U")" ]'
serve; rm "$PACK"; get
ok "下載不到就不採用" 'grep -q "下載中斷" <<< "$OUT" && [ -z "$(ls "$U")" ]'
# 訊號不好：說明檔拿得到，資料包給了一半就不再送
python3 - "$W/www" $((PORT + 1)) <<'PY' & SLOW=$!
import http.server, sys, time
class H(http.server.SimpleHTTPRequestHandler):
	def __init__(self, *a): super().__init__(*a, directory=sys.argv[1])
	def log_message(self, *a): pass
	def do_GET(self):
		if "game.pck" not in self.path:
			return super().do_GET()
		d = open(sys.argv[1] + self.path, "rb").read()
		self.send_response(200); self.send_header("Content-Length", str(len(d))); self.end_headers()
		self.wfile.write(d[:len(d) // 2]); self.wfile.flush(); time.sleep(300)
http.server.ThreadingHTTPServer(("127.0.0.1", int(sys.argv[2])), H).serve_forever()
PY
sleep 1
serve; run 1500 --updateurl=http://127.0.0.1:$((PORT + 1))/ --autoupdate --updatestall=2
ok "下載到一半卡住，會停下來讓玩家重試" 'grep -q "失敗：下載中斷" <<< "$OUT" && [ -z "$(ls "$U")" ] && clean'
serve; sed -i 's/"shell": [0-9]*/"shell": 99/' "$INFO"; get
ok "App 本體換代時不下載資料包" '! grep -q "下載完成" <<< "$OUT" && [ ! -e "$U/next.json" ] && clean'
serve; get
ok "下載新版" 'grep -q "下載完成" <<< "$OUT" && [ -f "$U/next.json" ] && clean'
run 60
ok "重開後是新版，新類別與 Game 都換了" 'grep -q "執行 9.0.2 內建 90001" <<< "$OUT" && grep -q "新類別可以用" <<< "$OUT" && clean'
ok "確認開機成功" '[ -f "$U/game.pck" ] && [ ! -e "$U/boot_pending" ]'
get
ok "已經是最新版就不再下載" 'grep -q "執行 9.0.2" <<< "$OUT" && ! grep -q "下載完成" <<< "$OUT"'
printf 1 > "$U/boot_pending"; run 60
ok "上次開機失敗一次，再試一次" 'grep -q "執行 9.0.2" <<< "$OUT"'
printf 2 > "$U/boot_pending"; run 60
ok "連續兩次開機失敗就退回內建版本" 'grep -q "執行 9.0.1" <<< "$OUT" && [ ! -e "$U/game.pck" ] && clean'
serve; get; head -c "$(stat -c %s "$U/next.pck")" /dev/zero > "$U/next.pck"; run 60
ok "更新包壞掉就退回內建版本" 'grep -q "執行 9.0.1" <<< "$OUT" && [ ! -e "$U/game.pck" ]'
get; mv "$U/next.pck" "$U/game.pck"; run 60
ok "換檔換到一半斷電，下次接著完成" 'grep -q "執行 9.0.2" <<< "$OUT" && clean'
cp "$W/new/out/game.pck" "$W/app.pck"; run 60
ok "裝了更新的 APK 之後丟掉舊更新包" 'grep -q "執行 9.0.2 內建 90002" <<< "$OUT" && [ ! -e "$U/game.pck" ] && clean'
[ $FAIL = 0 ] && echo "遊戲內更新　全部通過" || echo "遊戲內更新　有項目失敗"
exit $FAIL
