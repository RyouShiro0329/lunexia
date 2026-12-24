class_name WheelTakes
## 試作：月輪的三種新做法（一 三段重掃、二 一圈收刀、三 插劍引月），錄影時用環境變數 WHEEL=1～3 換上去。主人挑完就刪掉。

const CHARGE := {"pose": "charge", "of": "crest", "still": 0.06, "aim": "foe", "track": true, "dur": 0.36, "armor": true, "gloom": 0.26, "glow": "moon", "cam": [1.0, 0.08, 0.5, -2.0, 7.0], "tick": [0.04, "gather", {"n": 2, "el": "moon"}], "ev": [
	[0.0, "sfx", ["iai_charge", 1.2, -5.0]], [0.08, "dust", {"n": 5}], [0.24, "dust", {"n": 4}]]}

const A := [
	CHARGE,
	{"anim": "crest", "keep": 2.75, "dur": 0.50, "a0": 0.07, "a1": 0.18, "heavy": true, "armor": true, "glow": "moon", "gloom": 0.10, "cam": [1.3, 0.16, 1.2, 6.0, 16.0, 0.0, -3.0, 12.0], "ev": [
		[0.0, "sfx", ["swing", 0.60, 4.0]], [0.05, "sfx", ["iai_go", 0.85, 0.0]], [0.07, "gust", {"k": 1.0, "n": 5}], [0.10, "try", {"k": "tug", "r": 4.8, "f": 2.0, "m": 1.3}],
		[0.07, "reap", {"dmg": 55, "r": 3.9, "w": 1.66, "pre": 1.6, "T": 0.12, "roll": 0.20, "hang": 0.26, "hold": 0.08, "heavy": true, "el": "moon"}], [0.16, "shake", {"k": 0.6}], [0.16, "sfx", ["crash", 0.7, -2.0]], [0.16, "dust", {"n": 8, "f": 1.0}]]},
	{"anim": "crestback", "aim": "keep", "keep": 2.75, "dur": 0.56, "a0": 0.10, "a1": 0.21, "heavy": true, "armor": true, "glow": "moon", "gloom": 0.10, "cam": [1.3, 0.16, 1.2, 6.0, 16.0, 0.0, 3.0, 12.0], "ev": [
		[0.03, "sfx", ["swing", 0.66, 4.0]], [0.08, "sfx", ["iai_go", 0.95, 0.0]], [0.10, "gust", {"k": 1.0, "n": 5}], [0.13, "try", {"k": "tug", "r": 4.8, "f": 1.7, "m": 1.3}],
		[0.10, "reap", {"dmg": 55, "r": 3.9, "w": 1.66, "pre": 1.6, "T": 0.12, "turn": -1.0, "roll": -0.20, "hang": 0.26, "hold": 0.08, "heavy": true, "el": "moon"}], [0.19, "shake", {"k": 0.6}], [0.19, "sfx", ["crash", 0.7, -2.0]], [0.19, "dust", {"n": 8, "f": 1.0}]]},
	{"pose": "charge", "of": "crest", "still": 0.08, "aim": "keep", "dur": 0.40, "armor": true, "gloom": 0.34, "glow": "moon", "cam": [1.0, 0.08, 0.2, -4.0, 8.0], "tick": [0.03, "gather", {"n": 3, "el": "moon"}], "ev": [
		[0.0, "sfx", ["iai_charge", 1.0, -3.0]], [0.10, "dust", {"n": 7}], [0.10, "shake", {"k": 0.3}], [0.30, "gleam"]]},
	{"anim": "crest", "aim": "keep", "keep": 2.80, "spin": 1, "dur": 1.15, "a0": 0.05, "a1": 0.20, "heavy": true, "armor": true, "cancel": 0.62, "glow": "moon", "gloom": 0.10, "cam": [1.35, 0.26, 2.6, 9.0, 18.0, 0.0, -3.0, 13.0], "ev": [
		[0.0, "sfx", ["swing", 0.52, 4.0]], [0.04, "sfx", ["iai_go", 0.75, 2.0]], [0.05, "gust", {"k": 1.5, "n": 8}],
		[0.05, "reap", {"dmg": 130, "r": 4.0, "w": 1.66, "pre": 1.0, "T": 0.15, "full": true, "hold": 0.10, "heavy": true, "knock": 9.0, "el": "moon", "wall": {"T": 0.02, "run": 0.14, "stay": 0.28, "tall": 1.9, "dmg": 25, "heavy": true, "knock": 5.0, "el": "moon"}}],
		[0.14, "flash", {"k": 0.14, "rush": 0.6}], [0.18, "shake", {"k": 0.9}], [0.18, "sfx", ["crash", 0.55, 0.0]], [0.18, "dust", {"n": 16}]]}]

const B := [
	{"pose": "charge", "of": "crest", "still": 0.10, "aim": "foe", "track": true, "dur": 0.42, "armor": true, "gloom": 0.34, "glow": "moon", "cam": [1.0, 0.08, 0.3, -4.0, 7.0], "tick": [0.03, "gather", {"n": 3, "el": "moon"}], "ev": [
		[0.0, "sfx", ["iai_charge", 1.2, -4.0]], [0.08, "dust", {"n": 5}], [0.24, "dust", {"n": 5}], [0.32, "gleam"]]},
	{"anim": "crest", "keep": 2.98, "spin": 1, "dur": 1.26, "a0": 0.03, "a1": 0.13, "heavy": true, "armor": true, "glow": "moon", "gloom": 0.42, "cam": [1.15, 0.20, 1.2, 4.0, 16.0, 0.0, -2.0, 3.0], "ev": [
		[0.0, "sfx", ["swing", 0.62, 4.0]], [0.02, "sfx", ["iai_go", 1.0, 2.0]], [0.03, "gust", {"k": 1.3, "n": 6}],
		[0.03, "reap", {"dmg": 60, "r": 3.9, "w": 1.66, "pre": 0.6, "T": 0.10, "full": true, "hang": 0.22, "hold": 0.07, "heavy": true, "el": "moon"}], [0.08, "flash", {"k": 0.12, "rush": 0.5}], [0.12, "shake", {"k": 0.6}],
		[0.16, "try", {"k": "still", "T": 1.06, "n": 7, "r": 3.6, "dmg": 22, "el": "moon", "last": {"dmg": 110, "heavy": true, "knock": 10.0, "el": "moon"}}]]},
	{"anim": "crestback", "aim": "keep", "keep": 2.75, "dur": 0.86, "a0": 0.03, "a1": 0.10, "heavy": true, "armor": true, "cancel": 0.46, "glow": "moon", "gloom": 0.12, "cam": [1.4, 0.24, 2.6, 9.0, 18.0, 0.0, 2.5, 12.0], "ev": [
		[0.0, "sfx", ["swing", 0.9, 0.0]]]}]

const C := [
	{"pose": "stake", "go": 0.30, "kneel": true, "aim": "foe", "dur": 1.72, "armor": true, "gloom": 0.40, "glow": "moon", "cam": [1.1, 0.20, 1.5, 3.0, 6.0, 0.35, 0.0, 3.0], "tick": [0.06, "gather", {"n": 1, "el": "moon"}], "ev": [
		[0.0, "sfx", ["iai_charge", 1.1, -4.0]], [0.28, "sfx", ["swing", 0.6, 2.0]], [0.36, "sfx", ["crash", 0.6, 0.0]], [0.36, "shake", {"k": 0.9}], [0.36, "dust", {"n": 12, "f": 0.8}], [0.36, "flash", {"k": 0.10}],
		[0.36, "gust", {"k": 1.2, "n": 8}],
		[0.35, "try", {"k": "moon", "T": 1.24, "wait": 0.21, "n": 3, "r": 4.8, "dmg": 48, "el": "moon", "last": {"dmg": 130, "heavy": true, "knock": 8.0, "el": "moon"}}]]},
	{"anim": "rake", "aim": "keep", "keep": 2.80, "dur": 1.05, "a0": 0.03, "a1": 0.13, "heavy": true, "armor": true, "cancel": 0.60, "glow": "moon", "gloom": 0.12, "cam": [1.7, 0.10, 2.4, 9.0, 18.0, 0.0, 0.0, 12.0], "ev": [
		[0.0, "sfx", ["swing", 0.55, 4.0]], [0.04, "sfx", ["iai_go", 0.8, 2.0]], [0.08, "sweep", {"r": 3.2, "roll": 1.35}], [0.10, "shake", {"k": 0.9}]]}]

static func put(n: int) -> void:
	Arts.W.greatsword.arts["g-wheel"] = Arts.art("greatsword", "g-wheel").merged({"seq": [A, B, C][n - 1]}, true)
