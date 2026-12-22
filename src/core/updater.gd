class_name Updater
extends Node
## 檢查與下載更新。做法參考《往日餘暉》的 apk_updater.gd。
## 更新方式（kind）：pack 是在遊戲裡下載資料包，重新啟動後由 boot.gd 掛上；apk 是 App 本體換代，要重新安裝。
## 只有打包出來的 Android 版會連線檢查，離線或查不到就當作沒有更新。
## 測試參數：--updateurl=<網址>（在電腦上也檢查）、--updatelocal=<目前第幾版>、--autoupdate（有新版直接下載）。

signal available(version: String, kind: String)
signal progress(done: int, total: int)
signal finished(error: String)      ## 空字串代表成功

## 更新檔所在的公開倉庫。打包流程也讀這一行，要換地方只改這裡。
const REPO := "RyouShiro0329/lunexia-releases"
const BASE_URL := "https://github.com/" + REPO + "/releases/download/apk-latest/"
const APK_URL := BASE_URL + "lunexia.apk"
const DIR := "user://update"

var busy := false
var _info := {}
var _down: HTTPRequest

static func arg(key: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.get_slice("=", 1)
	return ""

static func base_url() -> String:
	return arg("updateurl") if arg("updateurl") != "" else BASE_URL

## 目前執行的是第幾版。掛上更新包之後，讀到的是更新包裡的版本
static func local_code() -> int:
	if arg("updatelocal") != "":
		return int(arg("updatelocal"))
	return int(Boot.read_json(Boot.VERSION_FILE).get("code", 0))

## 開到標題畫面了：刪掉記號，下次開機才會繼續用這個更新包
static func confirm_boot() -> void:
	if FileAccess.file_exists(DIR + "/boot_pending"):
		DirAccess.remove_absolute(DIR + "/boot_pending")

func check() -> void:
	if (not OS.has_feature("android") and arg("updateurl") == "") or local_code() <= 0:
		return
	var d := await _fetch_info()
	if int(d.get("code", 0)) <= local_code():
		return
	_info = d
	available.emit(_label(d), _kind(d))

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

func restart() -> void:
	OS.set_restart_on_exit(true)
	get_tree().quit()

func _process(_dt: float) -> void:
	if _down != null:
		progress.emit(_down.get_downloaded_bytes(), int(_info.pack.size))

## 版本號相同但重新打包過時，補上第幾版才分得出來
static func _label(d: Dictionary) -> String:
	var v := str(d.get("name", ""))
	return "%s（第 %d 版）" % [v, int(d.get("code", 0))] if v == "v" + Game.VERSION else v

static func _kind(d: Dictionary) -> String:
	var p: Variant = d.get("pack")
	var ok := typeof(p) == TYPE_DICTIONARY and int(p.get("size", 0)) > 0 and str(p.get("sha256", "")).length() == 64
	return "pack" if ok and int(d.get("shell", 0)) == Boot.SHELL else "apk"

func _fetch_info() -> Dictionary:
	var r := HTTPRequest.new()
	r.timeout = 10.0
	add_child(r)
	var res := []
	if r.request("%supdate.json?t=%d" % [base_url(), int(Time.get_unix_time_from_system())]) == OK:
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
	_down.use_threads = true
	_down.download_file = part
	_down.download_chunk_size = 262144
	add_child(_down)
	if _down.request(base_url() + "game.pck") != OK:
		return "連不上下載點"
	var res: Array = await _down.request_completed
	if res[0] != HTTPRequest.RESULT_SUCCESS or res[1] != 200:
		return "下載中斷"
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
