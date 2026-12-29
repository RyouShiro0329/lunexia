class_name NativeAudio
extends Node
## 沒有瀏覽器時（Android 版）的聲音。函式名稱與 tools/web/audio.js 的 LunAudio 相同，Sfx 不用管現在是哪一種。
## 聲音檔 assets/audio/bank.* 由 tools/sfx/render_bank.js 從同一套瀏覽器音效算出來，不手改。

const VOICES := 22
const FEET := 5                  ## 腳步最多同時響幾個（和 audio.js 一樣）：太多隻一起跑會占滿位置，招式和命中的聲音就播不出來
const PANS := [-0.8, -0.4, 0.0, 0.4, 0.8]      ## 播放器沒有左右參數，改用五條固定左右位置的匯流排

var _bank := {}                  ## 名稱 -> {level, parts: [AudioStream]}
var _pool: Array = []
var _live := {}                  ## 名稱 -> 最近播它的播放器，stop() 用
var _fade := {}                  ## 播放器 -> 正在淡出的 Tween
var _turn := {}                  ## 同一種聲音輪流用不同的錄音
var _song: AudioStreamPlayer
var _song_name := ""
var _zone := ""
var _loops := {}                 ## 環境音名稱 -> 播放器
var _near := [0.0, 0.0]
var _duck := 1.0
var _music := 1.0                ## 設定裡的配樂、環境音音量
var _amb := 1.0

func _init() -> void:
	name = "NativeAudio"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_make_buses()
	add(JSON.parse_string(FileAccess.get_file_as_string("res://assets/audio/bank.json")), "res://assets/audio/bank.bin")
	for i in VOICES:
		_pool.append(_player("Master"))
	for k in ["forest", "cave", "water", "fire"]:
		var p := _player("Amb")
		p.stream = _bank["amb_" + k].parts[0]
		p.volume_linear = 0.0
		_loops[k] = p

## 讀進一包聲音：idx 是名稱對到每段的位置與音量
func add(idx: Dictionary, path: String) -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	for k in idx:
		var parts: Array = []
		for p in idx[k].parts:
			f.seek(int(p[0]))
			var s := AudioStreamOggVorbis.load_from_buffer(f.get_buffer(int(p[1])))
			s.loop = k.begins_with("song_") or k.begins_with("amb_")
			parts.append(s)
		_bank[k] = {"level": float(idx[k].level), "parts": parts}

func _player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p

## 總輸出壓一次避免爆音（參數同網頁版）；Room 是礦坑的殘響
func _make_buses() -> void:
	if AudioServer.get_bus_index("Room") >= 0:
		return
	var c := AudioEffectCompressor.new()
	c.threshold = -14.0
	c.ratio = 5.0
	c.attack_us = 4000.0
	c.release_ms = 180.0
	c.gain = 6.7      # 瀏覽器的壓縮器會自動補回音量，這裡照補
	AudioServer.add_bus_effect(0, c)
	var r := AudioEffectReverb.new()
	r.room_size = 0.75
	r.damping = 0.45
	r.wet = 0.28
	r.dry = 1.0
	r.hipass = 0.1
	_bus("Music", "Master")
	_bus("Amb", "Master")
	_bus("Dry", "Master")
	_bus("Room", "Master", r)
	for to in ["Dry", "Room"]:
		for i in PANS.size():
			var e := AudioEffectPanner.new()
			e.pan = PANS[i]
			_bus("%s%d" % [to, i], to, e if PANS[i] != 0.0 else null)

func _bus(n: String, to: String, fx: AudioEffect = null) -> void:
	var i := AudioServer.bus_count
	AudioServer.add_bus(i)
	AudioServer.set_bus_name(i, n)
	AudioServer.set_bus_send(i, to)
	if fx != null:
		AudioServer.add_bus_effect(i, fx)

func has(n: String) -> bool:
	return _bank.has(n)

func play(n: String, pitch: float, vol: float, pan: float, cave: float) -> void:
	var b: Dictionary = _bank.get(n, _bank["step_dirt"])
	var foot := n.begins_with("step")
	var free: AudioStreamPlayer = null
	var feet := 0
	for p in _pool:
		if not p.playing:
			free = p
		elif p.get_meta("foot", false):
			feet += 1
	if foot and (vol < 0.05 or feet >= FEET):
		return
	var v: float = clampf(vol, 0.0, 2.0) * b.level
	if free == null:      # 位置滿了：換掉最小聲的，新的更小聲就不播
		free = _pool.reduce(func(a, p): return p if p.volume_linear < a.volume_linear else a)
		if free.volume_linear >= v:
			return
	if _fade.has(free):      # 上一個聲音可能播完了還在淡出，不停掉的話新的會跟著變小聲
		_fade[free].kill()
		_fade.erase(free)
	free.set_meta("foot", foot)
	var i: int = randi() % b.parts.size()
	if b.parts.size() > 1 and i == _turn.get(n, -1):
		i = (i + 1) % b.parts.size()
	_turn[n] = i
	free.stream = b.parts[i]
	free.pitch_scale = clampf(pitch, 0.3, 3.0)
	free.volume_linear = v
	free.bus = "%s%d" % ["Room" if cave > 0.5 else "Dry", clampi(roundi((pan + 0.8) / 0.4), 0, PANS.size() - 1)]
	free.play()
	_live[n] = free

func stop(n: String, sec: float) -> void:
	var p: AudioStreamPlayer = _live.get(n)
	_live.erase(n)
	if p == null or not p.playing or p.stream not in _bank.get(n, {}).get("parts", []):
		return
	var s: AudioStream = p.stream
	var t := create_tween()      # 音量每秒掉一樣多分貝，和網頁版 audio.js 的 stop 同一條曲線，收尾才不會突然斷掉
	_fade[p] = t
	t.tween_property(p, "volume_db", p.volume_db - 52.0, maxf(sec * 2.0, 0.01))
	t.tween_callback(func():
		if p.stream == s:
			p.stop())

func mood(m: String) -> void:
	var hot := m == "battle" or m == "boss"
	_zone = "cave" if m in ["cave", "boss"] or (m == "battle" and _zone == "cave") else "forest"
	if m == _song_name:
		return
	_song_name = m
	if _song != null:
		var old := _song
		var t := old.create_tween()
		t.tween_property(old, "volume_linear", 0.0, 0.5 if hot else 2.5)
		t.tween_callback(old.queue_free)
	_song = _player("Music")
	_song.stream = _bank.get("song_" + m, _bank["song_forest"]).parts[0]
	_song.volume_linear = 0.0
	_song.play()
	_song.create_tween().tween_property(_song, "volume_linear", 1.0, 0.1 if hot else 2.0)

func near(water: float, fire: float) -> void:
	_near = [water, fire]

func duck(v: float) -> void:
	_duck = v

## 設定裡的音量：全部、配樂、音效、環境音
func volume(v: float, music: float, sfx: float, amb: float) -> void:
	AudioServer.set_bus_mute(0, v <= 0.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.0001)))
	for n in ["Dry", "Room"]:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(n), linear_to_db(maxf(sfx, 0.0001)))
	_music = music
	_amb = amb

func _process(dt: float) -> void:
	var q := 1.0 - exp(-dt / (0.03 if _duck < 0.05 else (0.15 if _duck < 1.0 else 0.5)))
	_bus_to("Music", _duck * _music, q)
	_bus_to("Amb", maxf(_duck, 0.05) * _amb, q)
	for e in [["forest", 1.0 if _zone == "forest" else 0.0, 1.0], ["cave", 1.0 if _zone == "cave" else 0.0, 1.0], ["water", _near[0], 0.4], ["fire", _near[1], 0.3]]:
		var p: AudioStreamPlayer = _loops[e[0]]
		var v := lerpf(p.volume_linear, e[1], 1.0 - exp(-dt / e[2]))
		p.volume_linear = v
		if (v > 0.003) != p.playing:      # 聽不到的就停掉，省電
			if v > 0.003:
				p.play(randf() * 5.0)
			else:
				p.stop()

func _bus_to(n: String, v: float, q: float) -> void:
	var i := AudioServer.get_bus_index(n)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(lerpf(db_to_linear(AudioServer.get_bus_volume_db(i)), v, q), 0.0001)))
