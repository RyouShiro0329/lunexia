class_name Updater
extends Node
## 檢查與下載更新。做法參考《往日餘暉》的 apk_updater.gd。
## 更新方式（kind）：pack 是在遊戲裡下載資料包，重新啟動後由 boot.gd 掛上；apk 是 App 本體換代，要重新安裝。
## 只有打包出來的 Android 版會連線檢查，離線或查不到就當作沒有更新。
## 版本號就是畫面上的 v 加三位數；比大小用由它換算的編號（tools/version.sh）。
## 測試參數：--updateurl=<網址>（在電腦上也檢查）、--updatelocal=<目前編號>、--autoupdate（有新版直接下載，不重開）、--updatestall=<幾秒沒有新資料算斷線>。

signal checked                       ## 查完了，不管有沒有新版
signal available(version: String, kind: String, bytes: int)
signal progress(done: int, total: int)
signal finished(error: String)      ## 空字串代表成功

## 放成品的公開倉庫。發布流程也讀這一行，要換地方只改這裡。
const REPO := "RyouShiro0329/lunexia-play"
const BASE_URL := "https://github.com/" + REPO + "/releases/"
const APK_URL := BASE_URL + "latest/download/lunexia.apk"
const DIR := "user://update"
const STALL := 20.0      ## 下載時連續幾秒沒有新資料就當作斷線。沒有這個，訊號不好時會永遠停在同一個進度
const AGAIN := 60.0      ## 回到標題會再查一次，但至少隔這麼多秒

var busy := false
var _info := {}
var _down: HTTPRequest
var _got := 0                    ## 上一格下載到多少
var _idle := 0.0                 ## 幾秒沒有新資料了
var _last := -INF                ## 上次檢查的時間
var _checking := false

static func arg(key: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.get_slice("=", 1)
	return ""

static func base_url() -> String:
	return arg("updateurl") if arg("updateurl") != "" else BASE_URL

## 目前執行的版本編號。掛上更新包之後，讀到的是更新包裡的版本
static func local_code() -> int:
	if arg("updatelocal") != "":
		return int(arg("updatelocal"))
	return int(Boot.read_json(Boot.VERSION_FILE).get("code", 0))

## 開到標題畫面了：刪掉記號，下次開機才會繼續用這個更新包
static func confirm_boot() -> void:
	if FileAccess.file_exists(DIR + "/boot_pending"):
		DirAccess.remove_absolute(DIR + "/boot_pending")

func check() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if _checking or busy or now - _last < AGAIN:
		return
	_last = now
	if (OS.has_feature("android") or arg("updateurl") != "") and local_code() > 0:
		_checking = true
		var d := await _fetch_info()
		_checking = false
		if int(d.get("code", 0)) > local_code() and not busy:
			_info = d
			var kind := _kind(d)
			available.emit(str(d.get("name", "")), kind, int(d.pack.size) if kind == "pack" else 0)
	checked.emit()

func download() -> void:
	if busy:
		return
	busy = true
	var err := await _download()
	busy = false
	if _down != null:
		_down.queue_free()
		_down = null
	if err != "":
		_remove("next.pck.part")
	print("［更新］", "下載完成" if err == "" else "失敗：" + err)
	finished.emit(err)

## 關掉再自己打開，換上剛下載的版本。Godot 的說明寫手機上沒有作用，但在 Android 11 模擬器實測有效
func restart() -> void:
	Game.save_all()
	OS.set_restart_on_exit(true)
	get_tree().quit()

func _process(dt: float) -> void:
	if _down == null:
		return
	var n := _down.get_downloaded_bytes()
	_idle = _idle + minf(dt, 0.5) if n == _got else 0.0
	_got = n
	progress.emit(n, int(_info.pack.size))
	if _idle > (float(arg("updatestall")) if arg("updatestall") != "" else STALL):
		_idle = 0.0
		_down.cancel_request()
		_down.request_completed.emit(HTTPRequest.RESULT_TIMEOUT, 0, PackedStringArray(), PackedByteArray())

static func _kind(d: Dictionary) -> String:
	var p: Variant = d.get("pack")
	var ok := typeof(p) == TYPE_DICTIONARY and int(p.get("size", 0)) > 0 and str(p.get("sha256", "")).length() == 64
	return "pack" if ok and int(d.get("shell", 0)) == Boot.SHELL else "apk"

func _fetch_info() -> Dictionary:
	var r := HTTPRequest.new()
	r.timeout = 10.0
	add_child(r)
	var res := []
	if r.request("%slatest/download/update.json?t=%d" % [base_url(), int(Time.get_unix_time_from_system())]) == OK:
		res = await r.request_completed
	r.queue_free()
	if res.is_empty() or res[0] != HTTPRequest.RESULT_SUCCESS or res[1] != 200:
		return {}
	var d: Variant = JSON.parse_string(res[3].get_string_from_utf8())
	return d if typeof(d) == TYPE_DICTIONARY else {}

## 回傳失敗原因，成功回傳空字串
func _download() -> String:
	# 重新讀一次說明檔：提示出現之後可能又發了新版，拿舊的檢查碼去比一定不合
	var d := await _fetch_info()
	if int(d.get("code", 0)) <= local_code():
		return "連不上下載點"
	if _kind(d) != "pack":
		return "這一版要重新安裝 App"
	_info = d
	DirAccess.make_dir_recursive_absolute(DIR)
	var part := DIR + "/next.pck.part"
	_remove("next.pck.part")
	_down = HTTPRequest.new()
	_down.use_threads = false      # 設成 true 的話，斷線時要取消會等不到它停，整個畫面卡死
	_got = 0
	_idle = 0.0
	_down.download_file = part
	_down.download_chunk_size = 262144
	add_child(_down)
	# 用說明檔寫的那一版的網址，下載途中又發新版也不會拿到別版的檔案
	if _down.request("%sdownload/%s/game.pck" % [base_url(), d.name]) != OK:
		return "連不上下載點"
	var res: Array = await _down.request_completed
	if res[0] != HTTPRequest.RESULT_SUCCESS or res[1] != 200:
		return "下載中斷，請檢查網路"
	var f := FileAccess.open(part, FileAccess.READ)
	var size := f.get_length() if f != null else -1
	f = null
	if size != int(d.pack.size):
		return "檔案大小不對"
	if FileAccess.get_sha256(part) != str(d.pack.sha256).to_lower():
		return "檔案內容不對"
	# 說明檔最後才寫：boot.gd 看到它才會換上更新包，中途斷電就當作沒下載過
	_remove("next.json")
	if DirAccess.rename_absolute(part, DIR + "/next.pck") != OK:
		return "存不進去，空間可能不夠"
	var m := FileAccess.open(DIR + "/next.json", FileAccess.WRITE)
	if m == null:
		return "存不進去，空間可能不夠"
	m.store_string(JSON.stringify({"code": int(d.code), "shell": int(d.shell), "size": size}))
	m.close()
	return ""

static func _remove(f: String) -> void:
	if FileAccess.file_exists(DIR.path_join(f)):
		DirAccess.remove_absolute(DIR.path_join(f))
