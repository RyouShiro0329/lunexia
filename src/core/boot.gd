extends Node
## 開機的第一步（自動載入，排在 Game 前面）：有下載好的更新包就先掛到 res:// 上，之後載入的程式、場景、資料就都是新版。
## 更新包由 updater.gd 下載成 user://update/next.pck，下次開機在這裡換成 game.pck。做法參考《往日餘暉》的 boot.gd。
##
## 掛載寫在 _init()，不能搬到 _ready()：引擎會先建立完所有自動載入才呼叫 _ready()，那時 Game 已經是舊版了。
## 這支程式永遠是 APK 裡的舊版，所以不使用遊戲裡的任何類別。規則改了就把 SHELL 加一。
##
## 更新包有任何一點不對就丟掉，改用 APK 內建的內容，避免遊戲開不起來。

const SHELL := 1                 ## App 本體是第幾代。什麼時候要加一見 docs/RULES.md〈五、版本與發布〉
const MAX_FAILED_BOOTS := 2      ## 連續幾次沒開到標題畫面就放棄這個更新包
const DIR := "user://update"
const VERSION_FILE := "res://apk_version.json"      ## 打包時才產生，開發環境沒有這個檔

var builtin_code := 0            ## APK 內建版本的編號（v0.10.0 是 1000），0 代表不是打包出來的版本
var mounted := false             ## 這次開機有沒有用更新包

func _init() -> void:
	builtin_code = int(read_json(VERSION_FILE).get("code", 0))
	promote(DIR)
	if builtin_code <= 0 or not FileAccess.file_exists(DIR + "/game.pck"):
		return
	var why := problem(DIR, builtin_code)
	if why == "" and not _mark_pending(DIR):
		return      # 記不下開機次數就無法自動復原，這次先用內建的
	if why == "":
		mounted = ProjectSettings.load_resource_pack(DIR + "/game.pck", true)
		if not mounted:
			why = "掛不上去"
	if why != "":
		print("［更新］丟掉更新包：", why)
		discard(DIR)

static func read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if typeof(d) == TYPE_DICTIONARY else {}

## 換上剛下載好的更新包。不在下載完就換，因為引擎隨時會回頭讀正在用的 game.pck。
## 換到一半斷電也沒關係：next.json 最後才搬，下次開機會接著做完
static func promote(dir: String) -> void:
	if not FileAccess.file_exists(dir.path_join("next.json")):
		return
	for f in ["meta.json", "boot_pending"]:
		if FileAccess.file_exists(dir.path_join(f)):
			DirAccess.remove_absolute(dir.path_join(f))
	if FileAccess.file_exists(dir.path_join("next.pck")):
		DirAccess.rename_absolute(dir.path_join("next.pck"), dir.path_join("game.pck"))
	DirAccess.rename_absolute(dir.path_join("next.json"), dir.path_join("meta.json"))

static func discard(dir: String) -> void:
	for f in ["meta.json", "game.pck", "boot_pending"]:
		if FileAccess.file_exists(dir.path_join(f)):
			DirAccess.remove_absolute(dir.path_join(f))

static func failed_boots(dir: String) -> int:
	var p := dir.path_join("boot_pending")
	return int(FileAccess.get_file_as_string(p)) if FileAccess.file_exists(p) else 0

static func _mark_pending(dir: String) -> bool:
	var n := failed_boots(dir) + 1      # 先讀再開檔，開成寫入會清空內容
	var f := FileAccess.open(dir.path_join("boot_pending"), FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(str(n))
	f.close()
	return true

## 更新包有問題就回傳原因，沒問題回傳空字串
static func problem(dir: String, builtin: int) -> String:
	var meta := read_json(dir.path_join("meta.json"))
	if meta.is_empty():
		return "沒有說明檔"
	var f := FileAccess.open(dir.path_join("game.pck"), FileAccess.READ)
	var size := f.get_length() if f != null else -1
	if size <= 0 or int(meta.get("size", 0)) != size:
		return "大小不對"
	if int(meta.get("shell", 0)) != SHELL:
		return "不是給這一代 App 本體用的"
	if int(meta.get("code", 0)) <= builtin:
		return "沒有比 APK 內建的新"
	if failed_boots(dir) >= MAX_FAILED_BOOTS:
		return "連續 %d 次沒有開到標題畫面" % MAX_FAILED_BOOTS
	return ""
