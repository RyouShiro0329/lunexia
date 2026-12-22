extends Node
## 音效（自動載入，名稱 Sfx）。全部在啟動時用程式合成，不需要音檔。

const RATE := 22050
var _streams := {}
var _players: Array = []
var _next := 0

func _ready() -> void:
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	# 名稱: [長度, 雜訊起始頻率, 雜訊結束頻率, 雜訊音量, 音調起始, 音調結束, 音調音量, 波形(0 正弦 1 方波 2 鋸齒)]
	var defs := {
		"swing": [0.2, 900.0, 3200.0, 0.5, 0.0, 0.0, 0.0, 0], "cut": [0.16, 2600.0, 500.0, 0.7, 150.0, 60.0, 0.5, 0],
		"thud": [0.3, 500.0, 80.0, 0.9, 90.0, 40.0, 0.8, 0], "squeal": [0.4, 1800.0, 900.0, 0.2, 620.0, 340.0, 0.35, 2],
		"grunt": [0.25, 400.0, 200.0, 0.3, 130.0, 80.0, 0.5, 2], "step": [0.1, 300.0, 90.0, 0.25, 0.0, 0.0, 0.0, 0],
		"hurt": [0.25, 900.0, 160.0, 0.7, 200.0, 90.0, 0.5, 1], "roll": [0.3, 500.0, 150.0, 0.35, 0.0, 0.0, 0.0, 0],
		"heal": [0.3, 0.0, 0.0, 0.0, 520.0, 780.0, 0.35, 0], "crash": [0.6, 1200.0, 70.0, 1.0, 70.0, 30.0, 0.8, 0],
		"paw": [0.12, 300.0, 80.0, 0.5, 0.0, 0.0, 0.0, 0], "block": [0.18, 1500.0, 300.0, 0.7, 240.0, 120.0, 0.4, 1],
		"parry": [0.3, 5000.0, 2500.0, 0.5, 1400.0, 1900.0, 0.4, 0], "bow": [0.22, 1200.0, 300.0, 0.4, 180.0, 90.0, 0.4, 0],
		"xbow": [0.16, 2200.0, 400.0, 0.6, 300.0, 100.0, 0.5, 1], "gun": [0.7, 3000.0, 60.0, 1.0, 110.0, 30.0, 0.9, 0],
		"reload": [0.12, 2500.0, 1800.0, 0.3, 900.0, 700.0, 0.2, 1], "level": [0.6, 0.0, 0.0, 0.0, 523.0, 784.0, 0.4, 0],
		"ui": [0.06, 0.0, 0.0, 0.0, 700.0, 700.0, 0.25, 1],
	}
	for k in defs:
		_streams[k] = _make(defs[k])

func _make(d: Array) -> AudioStreamWAV:
	var n := int(d[0] * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var lp := 0.0
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(d)
	for i in n:
		var u := float(i) / n
		var env := pow(1.0 - u, 1.6)
		var s := 0.0
		if d[3] > 0.0:
			var fc: float = d[1] * pow(d[2] / d[1], u)
			var a := clampf(TAU * fc / RATE, 0.0, 1.0)
			lp += (rng.randf_range(-1.0, 1.0) - lp) * a
			s += lp * d[3]
		if d[6] > 0.0:
			phase += (d[4] * pow(d[5] / d[4], u)) / RATE
			var w := sin(phase * TAU)
			if d[7] == 1:
				w = signf(w) * 0.6
			elif d[7] == 2:
				w = (fmod(phase, 1.0) * 2.0 - 1.0) * 0.7
			s += w * d[6]
		data.encode_s16(i * 2, int(clampf(s * env, -1.0, 1.0) * 30000.0))
	var st := AudioStreamWAV.new()
	st.format = AudioStreamWAV.FORMAT_16_BITS
	st.mix_rate = RATE
	st.data = data
	return st

func play(name: String, pitch: float = 1.0, db: float = 0.0) -> void:
	if Game.settings.mute or not _streams.has(name):
		return
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[name]
	p.pitch_scale = pitch * randf_range(0.94, 1.06)
	p.volume_db = db - 6.0
	p.play()
