extends Node
## 音效與音樂（自動載入，名稱 Sfx）。這裡只負責發號施令，真正出聲的有兩種，函式名稱相同：
## 網頁版是瀏覽器端的 audio.js（原始檔在 tools/web）；Android 版是 NativeAudio，播放事先算好的檔案。
## 無畫面測試時沒有聲音，只記錄播過哪些，方便檢查。

const CROWD := 3                 ## 同一種聲音在 CROWD_MS 毫秒內最多響幾個。一招打出十幾道時，全部一起響只會又大又糊
const CROWD_MS := 60
const TAIL := 1.65               ## 碎開聲衰減的快慢：從碎開那一刻就平滑變小，大約 1.4 秒聽不見，沒有突然收掉的轉折

var _out = null
var _last := {}                  ## 名稱 -> 剛剛響過的 [[毫秒, 音量]…]
var _ear := Vector3.ZERO
var _right := Vector3.RIGHT
var log := {}                    ## 名稱 -> 播放次數（測試用）
var _mood := ""
var more := false                ## 試玩另外帶來的聲音有沒有在（assets/haunt/sfx.json，沒有放進倉庫）
var trace := false               ## 測試用：把每個指令印出來，錄影時可以照著重現聲音

func _t(a: Array) -> void:
	if trace:
		print("聲 ", Engine.get_frames_drawn(), " ", JSON.stringify(a))

func _ready() -> void:
	Game.tuned.connect(func(k): if k.begins_with("vol_"): refresh())
	if OS.has_feature("web"):
		_out = JavaScriptBridge.get_interface("LunAudio")
	elif DisplayServer.get_name() != "headless":
		_out = NativeAudio.new()
		add_child(_out)

## 加進另外一包聲音。網頁版由 build_web.sh 併進 sfx.js，這裡只記得有
func add(dir: String) -> void:
	more = FileAccess.file_exists(dir + "/sfx.json")
	if more and _out is NativeAudio:
		_out.add(JSON.parse_string(FileAccess.get_file_as_string(dir + "/sfx.json")).bank, dir + "/sfx.bin")

## 每格更新耳朵的位置與右方向
func ear(p: Vector3, right: Vector3) -> void:
	_ear = p
	_right = right

func play(name: String, pitch: float = 1.0, db: float = 0.0, pan: float = 0.0) -> void:
	log[name] = log.get(name, 0) + 1
	var p := pitch if name.begins_with("iai") else pitch * randf_range(0.95, 1.05)      # 次元斬要對準畫面，不能變速。要在下面那一行之前抽：有沒有被擋掉看的是真實時間，抽在後面的話，同一段測試每次抽亂數的次數會不一樣
	if _crowded(name, db_to_linear(db), Time.get_ticks_msec()):
		return
	_t(["play", name, p, db_to_linear(db), pan, 1.0 if Game.in_cave else 0.0])
	if _out != null and not Game.settings.mute:
		_out.play(name, p, db_to_linear(db), pan, 1.0 if Game.in_cave else 0.0)
	if name == "iai_break":
		stop(name, TAIL)

## 同一瞬間已經響夠多個了。明顯比前面的都大聲就照響，免得遠的先響、眼前的反而沒聲音
func _crowded(name: String, vol: float, now: int) -> bool:
	var l: Array = _last.get(name, []).filter(func(q): return now - q[0] < CROWD_MS)
	_last[name] = l
	if l.size() >= CROWD and vol < l.map(func(q): return q[1]).max() * 1.4:
		return true
	l.append([now, vol])
	return false

## 中途收掉一個聲音，sec 秒內淡出
func stop(name: String, sec := 0.05) -> void:
	_t(["stop", name, sec])
	if _out != null:
		_out.stop(name, sec)

## 在世界中的某一點發聲：越遠越小聲，左右會偏
func at(name: String, p: Vector3, pitch: float = 1.0, db: float = 0.0, wide: float = 0.85) -> void:
	var d := p - _ear
	var l := d.length()
	if l > 45.0:
		return
	var g := 1.0 / (1.0 + pow(l / 9.0, 2.0) * 2.2)
	if g < 0.02:
		return
	play(name, pitch, db + linear_to_db(g), clampf(d.dot(_right) / maxf(l, 3.0), -wide, wide))

## 配樂與環境音：title、forest、cave、battle、boss、win
func mood(m: String) -> void:
	if m == _mood:
		return
	_mood = m
	log["mood:" + m] = log.get("mood:" + m, 0) + 1
	_t(["mood", m])
	if _out != null:
		_out.mood(m)

## 水聲與火聲的大小（0~1），由主程式依距離更新
func near(water: float, fire: float) -> void:
	_t(["near", water, fire])
	if _out != null:
		_out.near(water, fire)

## 壓低配樂與環境音，讓大招的聲音突出。1 是正常
func duck(v: float) -> void:
	_t(["duck", v])
	if _out != null:
		_out.duck(v)

func refresh() -> void:
	if _out != null:
		var v := ["vol_all", "vol_music", "vol_sfx", "vol_amb"].map(func(k): return pow(Game.ratio(k), 2.0))      # 耳朵對音量的感覺不是直線，平方之後拉到一半才像一半
		_out.volume(0.0 if Game.settings.mute else v[0], v[1], v[2], v[3])
