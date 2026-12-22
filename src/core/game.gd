extends Node
## 全域狀態（自動載入，名稱 Game）：版本、設定、玩家進度存檔。
## 戰鬥中的東西不放這裡，放在 GameWorld，這樣之後一個房間一個世界。

const VERSION := "0.4.0"
const MAX_PLAYERS := 4
const SAVE_PATH := "user://save.json"

signal settings_changed

var profiles: Array = []          ## PlayerProfile；第 0 個是本機玩家
var settings := {"px": 230, "mute": false, "landscape": true, "layout": {}}      ## layout：按鍵名 -> [x 比例, y 比例, 大小倍率]

func _ready() -> void:
	profiles.append(PlayerProfile.new())
	load_all()
	profiles[0].changed.connect(save_all)

func local_profile() -> PlayerProfile:
	return profiles[0]

func set_setting(k: String, v) -> void:
	settings[k] = v
	save_all()
	settings_changed.emit()

func save_all() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"version": VERSION, "settings": settings, "profile": profiles[0].to_dict()}))
	f.close()

func load_all() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(d) != TYPE_DICTIONARY:
		return
	for k in settings:
		if d.get("settings", {}).has(k):
			settings[k] = d.settings[k]
	if d.has("profile"):
		profiles[0].from_dict(d.profile)

func reset_progress() -> void:
	var p := PlayerProfile.new()
	profiles[0].from_dict(p.to_dict())
	profiles[0].bag = p.bag
	profiles[0].changed.emit()
