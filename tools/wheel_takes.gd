class_name WheelTakes
## 試作：月輪的兩種新做法（一 三段重掃、二 插劍引月），錄影時用環境變數 WHEEL=1、2 換上去。主人挑完就刪掉。

## 第一種：掄三下，一下比一下重。劍尖每次都砸進土裡，再硬拔出來；最後掄滿一圈，順著那股勁從頭頂砸下去
const A := [
	{"pose": "charge", "of": "haul", "still": 0.10, "aim": "foe", "track": true, "dur": 0.46, "armor": true, "gloom": 0.24, "glow": "moon", "cam": [1.0, 0.10, 0.6, -2.0, 7.0], "tick": [0.05, "gather", {"n": 2, "el": "moon"}], "ev": [
		[0.0, "sfx", ["iai_charge", 0.8, -5.0]], [0.10, "try", {"k": "plow", "T": 0.42}], [0.12, "dust", {"n": 4}]]},
	{"anim": "haul", "keep": 2.95, "dur": 0.52, "a0": 0.10, "a1": 0.31, "ease": 2.0, "heavy": true, "armor": true, "glow": "moon", "gloom": 0.10, "cam": [1.2, 0.16, 1.0, 5.0, 14.0, 0.0, -3.0, 9.0], "ev": [
		[0.0, "try", {"k": "plow", "T": 0.5}], [0.12, "sfx", ["swing", 0.45, 5.0]], [0.14, "gust", {"k": 1.0, "n": 5}], [0.20, "try", {"k": "tug", "r": 4.6, "f": 2.0, "m": 1.0, "side": 0.5}],
		[0.10, "reap", {"dmg": 60, "r": 3.6, "w": 1.62, "pre": 0.65, "T": 0.21, "ease": 2.0, "roll": 0.10, "hang": 0.24, "heavy": true, "el": "moon"}],
		[0.33, "try", {"k": "bite", "w": 1.2, "n": 3}], [0.37, "flash", {"hold": 0.09}]]},
	{"anim": "haulback", "aim": "keep", "keep": 2.95, "dur": 0.66, "a0": 0.22, "a1": 0.42, "ease": 2.0, "heavy": true, "armor": true, "glow": "moon", "gloom": 0.10, "cam": [1.2, 0.16, 1.0, 5.0, 14.0, 0.0, 3.0, 9.0], "ev": [
		[0.04, "shake", {"k": 0.18}], [0.12, "shake", {"k": 0.25}], [0.18, "try", {"k": "plow", "T": 0.5}], [0.20, "try", {"k": "bite", "w": 0.7}], [0.24, "sfx", ["swing", 0.42, 5.0]], [0.26, "gust", {"k": 1.0, "n": 5}], [0.32, "try", {"k": "tug", "r": 4.6, "f": 1.7, "m": 1.0, "side": -0.5}],
		[0.22, "reap", {"dmg": 70, "r": 3.6, "w": 1.62, "pre": 0.65, "T": 0.20, "ease": 2.0, "turn": -1.0, "roll": -0.10, "hang": 0.24, "heavy": true, "el": "moon"}],
		[0.44, "try", {"k": "bite", "w": 1.4, "n": 4}], [0.48, "flash", {"hold": 0.09}]]},
	{"anim": "haul", "aim": "keep", "spin": 1, "keep": 2.95, "dur": 0.44, "a0": 0.18, "a1": 0.40, "ease": 1.6, "heavy": true, "armor": true, "glow": "moon", "gloom": 0.18, "cam": [1.3, 0.22, 1.8, 6.0, 14.0, 0.0, -2.0, 9.0], "ev": [
		[0.04, "shake", {"k": 0.2}], [0.16, "try", {"k": "bite", "w": 0.7}], [0.16, "try", {"k": "plow", "T": 0.3}], [0.18, "sfx", ["swing", 0.38, 5.0]], [0.20, "gust", {"k": 1.4, "n": 8}],
		[0.18, "reap", {"dmg": 70, "r": 3.9, "w": 1.62, "pre": 0.5, "T": 0.21, "ease": 1.6, "full": true, "hang": 0.24, "heavy": true, "el": "moon"}]]},
	{"anim": "heave", "aim": "keep", "keep": 2.90, "dur": 1.30, "a0": 0.32, "a1": 0.42, "ease": 1.7, "heavy": true, "armor": true, "cancel": 0.86, "glow": "moon", "gloom": 0.22, "cam": [1.4, 0.24, 2.2, 8.0, 12.0, 0.0, 0.0, 10.0], "ev": [
		[0.0, "sfx", ["iai_charge", 1.1, -5.0]], [0.30, "sfx", ["swing", 0.36, 6.0]],
		[0.44, "try", {"k": "crater", "f": 1.15, "s": -0.95, "w": 2.6, "n": 9, "ring": 1.15}], [0.44, "try", {"k": "boom", "r": 4.0, "blaze": 2.4, "dmg": 150, "heavy": true, "knock": 8.0, "el": "moon"}], [0.44, "flash", {"k": 0.2, "rush": 0.5}], [0.50, "flash", {"hold": 0.13}]]}]

## 第二種：把整把劍砸進地裡，月光圈一圈一圈把敵人拖過來，再硬拔出來往上掀
const C := [
	{"pose": "stake", "go": 0.50, "kneel": true, "aim": "foe", "dur": 1.62, "armor": true, "gloom": 0.40, "glow": "moon", "cam": [1.1, 0.20, 1.5, 3.0, 6.0, 0.35, 0.0, 5.0], "tick": [0.06, "gather", {"n": 1, "el": "moon"}], "ev": [
		[0.0, "sfx", ["iai_charge", 0.8, -4.0]], [0.0, "try", {"k": "plow", "T": 0.3}], [0.48, "sfx", ["swing", 0.40, 5.0]],
		[0.58, "try", {"k": "crater", "f": 0.30, "s": -0.42, "w": 2.2, "n": 8, "ring": 1.0, "r": 3.0, "dmg": 45, "heavy": true, "el": "moon"}], [0.58, "gust", {"k": 1.4, "n": 8}],
		[0.58, "try", {"k": "moon", "T": 1.20, "wait": 0.25, "n": 2, "r": 4.8, "dmg": 60, "el": "moon", "blaze": 2.4, "last": {"dmg": 160, "heavy": true, "knock": 8.0, "el": "moon"}}], [0.58, "flash", {"k": 0.14}], [0.64, "flash", {"hold": 0.13}]]},
	{"anim": "wrest", "grip": 2.6, "aim": "keep", "keep": 2.95, "dur": 1.36, "a0": 0.38, "a1": 0.54, "ease": 1.5, "heavy": true, "armor": true, "cancel": 1.02, "glow": "moon", "gloom": 0.24, "cam": [1.5, 0.12, 2.2, 8.0, 14.0, 0.0, 0.0, 10.0], "ev": [
		[0.04, "shake", {"k": 0.2}], [0.06, "try", {"k": "crater", "f": 0.30, "s": -0.42, "w": 0.6, "n": 0}], [0.22, "shake", {"k": 0.32}], [0.22, "try", {"k": "crater", "f": 0.30, "s": -0.42, "w": 1.0, "n": 0}], [0.34, "sfx", ["swing", 0.40, 6.0]],
		[0.41, "try", {"k": "crater", "f": 0.55, "s": -0.35, "w": 2.4, "n": 0}], [0.41, "flash", {"k": 0.2, "rush": 0.5}], [0.50, "flash", {"hold": 0.12}],
		[1.02, "try", {"k": "bite", "w": 1.1, "n": 3}]]}]

static func put(n: int) -> void:
	Arts.W.greatsword.arts["g-wheel"] = Arts.art("greatsword", "g-wheel").merged({"seq": [A, C][n - 1]}, true)
