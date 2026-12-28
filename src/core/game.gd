extends Node
## 全域狀態（自動載入，名稱 Game）：版本、設定、玩家進度存檔。
## 戰鬥中的東西不放這裡，放在 GameWorld，這樣之後一個房間一個世界。

const VERSION := "0.25.0"
const MAX_PLAYERS := 4

signal settings_changed
signal tuned(key: String)         ## 滑桿類的設定變了，不用重排版面

var profiles: Array = []          ## PlayerProfile；第 0 個是本機玩家
var quest_save := {}              ## 單人委託進行到哪裡，空的表示沒有可接續的
var first_run := true             ## 這台裝置還沒有存檔
var in_cave := false              ## 音效要不要加洞穴回音
## look：場景的畫風，見 SceneLook；hero：用哪個角色（Heroes）；picked：選過角色了；hints：教過的操作提示；assist：戰鬥時鏡頭轉向敵人；buzz：手機震動；px：畫面行數，0＝自動；cap：每秒最多畫幾次，0＝不限；layout：按鍵名 -> [x 比例, y 比例, 大小倍率]；keys：動作 -> 改過的鍵盤按鍵
const DEFAULTS := {"look": "oil", "px": 0, "cap": 60, "mute": false, "landscape": true, "buddy": true, "hero": "ryohaku", "picked": false, "fps": true, "calm": false, "assist": true, "buzz": true, "hints": [], "pack": {}, "layout": {}, "keys": {}, "flip_y": false,
	"vol_all": 100, "vol_music": 100, "vol_sfx": 100, "vol_amb": 100, "cam_speed": 100, "cam_dist": 100, "shake": 100, "key_alpha": 100}
const RANGES := {"vol_all": [0, 100], "vol_music": [0, 100], "vol_sfx": [0, 100], "vol_amb": [0, 100], "cam_speed": [40, 250], "cam_dist": [70, 160], "shake": [0, 100], "key_alpha": [30, 100]}      ## 百分比類的設定可以調的範圍
const KEEP := ["hero", "picked", "buddy", "hints", "pack", "layout", "keys"]      ## 「改回預設」不動的：不是偏好，或另外有自己的重設
var settings := DEFAULTS.duplicate(true)

var _js: JavaScriptObject = null
var _path := "user://save.json"

## 舊的 App 收到遊戲內更新時，project.godot 還是舊的，沒有登記後來才加的著色器共用變數；要在著色器編譯之前補上
func _init() -> void:
	if not ProjectSettings.has_setting("shader_globals/haze"):
		RenderingServer.global_shader_parameter_add("haze", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4(5.0, 0.0168, 1.30, 0.94))
	if not ProjectSettings.has_setting("shader_globals/oil"):
		RenderingServer.global_shader_parameter_add("oil", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.0)

func _ready() -> void:
	if OS.has_feature("web"):
		_js = JavaScriptBridge.get_interface("LunSave")
		if _js != null and str(_js.slot()) != "lunexia-hd":      # 試玩頁和測試頁各用各的紀錄，不蓋到平常玩的
			_path = "user://%s.json" % str(_js.slot())
	profiles.append(PlayerProfile.hero())
	load_all()
	profiles[0].changed.connect(save_soon)
	settings_changed.connect(_pace)
	_pace()

## 影格率上限：高更新率的手機不設限會一直全力畫，容易發燙。瀏覽器版由 tools/web/pace.js 控制
func _pace() -> void:
	if OS.has_feature("web"):
		var js := JavaScriptBridge.get_interface("LunPace")
		if js != null:
			js.cap(int(settings.cap))
	else:
		Engine.max_fps = int(settings.cap)

func local_profile() -> PlayerProfile:
	return profiles[0]

func set_setting(k: String, v) -> void:
	settings[k] = v
	save_all()
	settings_changed.emit()

## 百分比類的設定，回傳倍率（100% 是 1.0）
func ratio(k: String) -> float:
	return clampf(float(settings[k]), RANGES[k][0], RANGES[k][1]) / 100.0

## 滑桿拖動時一直呼叫：馬上生效，停手才存檔
func tune(k: String, v: int) -> void:
	settings[k] = clampi(v, RANGES[k][0], RANGES[k][1])
	save_soon()
	tuned.emit(k)

func reset_settings() -> void:
	for k in DEFAULTS:
		if not k in KEEP:
			settings[k] = DEFAULTS[k]
	save_all()
	for k in RANGES:
		tuned.emit(k)
	settings_changed.emit()

## 手機震動 ms 毫秒（瀏覽器或系統不支援就沒反應）
func buzz(ms: int) -> void:
	if settings.get("buzz", true):
		Input.vibrate_handheld(ms)

var _dirty := 0.0                 ## 還有多久要存檔，0 是沒有要存

## 換武器、撿東西這類會連續發生的變動：最後一次變動後 0.6 秒才真的存，狂按也只存一次
func save_soon() -> void:
	_dirty = 0.6

## 走路時一直在變的東西（地圖的迷霧）：已經排好要存就不往後延，最多每 8 秒存一次
func save_later() -> void:
	if _dirty <= 0.0:
		_dirty = 8.0

func _process(dt: float) -> void:
	if _dirty > 0.0:
		_dirty -= dt
		if _dirty <= 0.0:
			save_all()

func _notification(what: int) -> void:
	if _dirty > 0.0 and what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED]:
		save_all()

func save_all() -> void:
	_dirty = 0.0
	var s := JSON.stringify({"version": VERSION, "at": Time.get_unix_time_from_system(), "settings": settings, "profile": profiles[0].to_dict(), "quest": quest_save})
	if _js != null:
		_js.put(s)
	var f := FileAccess.open(_path + ".new", FileAccess.WRITE)      # 先寫在旁邊再換過去：寫到一半被系統關掉，原本那份還在
	if f != null:
		var whole := f.store_string(s)
		f.close()
		if whole:
			DirAccess.rename_absolute(_path + ".new", _path)

## 讀檔。瀏覽器裡有兩份（引擎的檔案與立即寫入的那份），用比較新的
func load_all() -> void:
	var d := {}
	var src: Array = [FileAccess.get_file_as_string(_path) if FileAccess.file_exists(_path) else ""]
	if _js != null:
		src.append(str(_js.take()))
	for s in src:
		var x = JSON.parse_string(s) if s.begins_with("{") else null
		if typeof(x) == TYPE_DICTIONARY and (d.is_empty() or float(x.get("at", 0.0)) >= float(d.get("at", 0.0))):
			d = x
	if d.is_empty():
		return
	first_run = false
	var kept := Saved.map(d, "settings")
	for k in settings:
		if kept.has(k) and (typeof(kept[k]) == typeof(settings[k]) or kept[k] is float and settings[k] is int):
			settings[k] = kept[k]
	if kept.get("nomusic") == true:      # 0.13 以前只有音樂開關
		settings.vol_music = 0
	if d.get("profile") is Dictionary:
		profiles[0].from_dict(d.profile)
		if profiles[0].old:      # 0.10 以前沒有招式鍵，自訂的位置會壓到新按鍵：重新用預設的排法
			settings.layout = {}
	quest_save = Saved.map(d, "quest")

func reset_progress() -> void:
	quest_save = {}
	var fresh := PlayerProfile.hero().to_dict()
	profiles[0].bag.clear()
	profiles[0].growth.data.clear()
	profiles[0].from_dict(fresh)
	profiles[0].changed.emit()
