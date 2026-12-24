extends RefCounted
## 月環的三種試作，只給拍片用（RING=a|b|c）。主人挑定以後寫進 src/data/arts/greatsword.gd，這個檔刪掉。
const ART := {
	"a": [      # 圍石
		{"pose": "charge", "of": "scribe", "still": 0.06, "aim": "foe", "dur": 0.30, "armor": true, "gloom": 0.24, "glow": "moon", "cam": [0.7, 0.30, 1.4, 0.0, 7.0], "ev": [[0.0, "sfx", ["iai_charge", 0.8, -5.0]], [0.08, "rubble", {"k": "plow", "T": 0.24}]]},
		{"anim": "scribe", "aim": "keep", "spin": 1, "keep": 2.95, "dur": 0.60, "a0": 0.10, "a1": 0.52, "ease": 1.5, "heavy": true, "armor": true, "glow": "moon", "gloom": 0.26, "cam": [0.6, 0.40, 2.2, 2.0, 9.0], "ev": [
			[0.0, "rubble", {"k": "plow", "T": 0.58}], [0.02, "rubble", {"k": "trace", "T": 0.52, "stay": 1.3}], [0.14, "sfx", ["swing", 0.42, 5.0]], [0.16, "gust", {"k": 1.0, "n": 6}],
			[0.10, "reap", {"dmg": 60, "r": 2.1, "w": 1.62, "pre": 0.4, "T": 0.42, "ease": 1.5, "full": true, "hang": 0.06, "near": true, "heavy": true, "el": "moon"}]]},
		{"pose": "bury", "from": -0.4, "to": 0.0, "T": 0.20, "dur": 0.24, "aim": "keep", "armor": true, "gloom": 0.30, "glow": "moon", "cam": [0.9, 0.44, 2.6, 2.0, 9.0], "ev": [[0.10, "sfx", ["swing", 0.6, 1.0]]]},
		{"pose": "bury", "from": 0.0, "to": 1.0, "T": 0.11, "dur": 1.26, "aim": "keep", "armor": true, "gloom": 0.34, "glow": "moon", "cam": [0.7, 0.52, 4.0, 4.0, 12.0], "ev": [
			[0.10, "rubble", {"k": "bite", "w": 1.6}], [0.10, "rubble", {"k": "petal", "n": 9, "a": 1.75, "b": 4.15, "hold": 0.60, "dmg": 50, "heavy": true, "el": "moon", "drop": {"dmg": 220, "heavy": true, "stun": 1.6, "el": "moon"}}], [0.14, "flash", {"hold": 0.07}]]},
		{"pose": "bury", "from": 3.0, "to": 4.0, "T": 0.45, "dur": 0.55, "aim": "keep", "cancel": 0.40, "gloom": 0.0, "ev": [[0.12, "sfx", ["swing", 0.6, 0.0]]]}],
	"b": [      # 拖月
		{"pose": "charge", "of": "scribe", "still": 0.02, "aim": "foe", "dur": 0.16, "gloom": 0.18, "glow": "moon", "cam": [0.9, 0.22, 1.4, 0.0, 7.0], "ev": [[0.0, "sfx", ["iai_charge", 0.8, -5.0]]]},
		{"pose": "tow", "dur": 3.2, "aim": "keep", "walk": 4.6, "release": true, "gloom": 0.22, "glow": "moon", "cam": [0.8, 0.40, 3.0, 0.0, 6.0], "tick": [0.16, "sfx", ["thud", 0.9, -14.0]], "ev": [
			[0.0, "rubble", {"k": "plow", "T": 3.3}], [0.0, "rubble", {"k": "trace", "T": 3.5, "stay": 1.0}]]},
		{"anim": "haul", "aim": "keep", "keep": 2.95, "dur": 1.10, "a0": 0.16, "a1": 0.38, "ease": 2.0, "heavy": true, "armor": true, "cancel": 0.90, "glow": "moon", "gloom": 0.24, "cam": [1.0, 0.36, 3.0, 5.0, 14.0, 0.0, -3.0, 9.0], "ev": [
			[0.18, "sfx", ["swing", 0.42, 5.0]], [0.20, "gust", {"k": 1.2, "n": 6}],
			[0.16, "reap", {"dmg": 90, "r": 3.4, "w": 1.62, "pre": 0.65, "T": 0.22, "ease": 2.0, "roll": 0.10, "hang": 0.24, "near": true, "heavy": true, "el": "moon"}],
			[0.40, "rubble", {"k": "bite", "w": 1.5, "n": 4}],
			[0.42, "rubble", {"k": "burst", "v": 26.0, "w": 1.0, "dmg": 110, "heavy": true, "el": "moon", "ring": {"blaze": 3.6, "high": 3.0, "dmg": 180, "heavy": true, "lift": 6.0, "el": "moon"}}], [0.44, "flash", {"hold": 0.08}]]}],
	"c": [      # 收環
		{"pose": "bury", "from": -0.4, "to": 0.0, "T": 0.24, "dur": 0.26, "aim": "foe", "armor": true, "gloom": 0.26, "glow": "moon", "cam": [1.0, 0.30, 2.0, 0.0, 8.0], "ev": [[0.0, "sfx", ["iai_charge", 0.8, -5.0]]]},
		{"pose": "bury", "from": 0.0, "to": 1.0, "T": 0.11, "dur": 0.80, "aim": "keep", "armor": true, "gloom": 0.36, "glow": "moon", "cam": [0.7, 0.46, 3.2, 4.0, 12.0], "ev": [
			[0.10, "rubble", {"k": "bite", "w": 1.6}], [0.10, "rubble", {"k": "noose", "r": 6.4, "to": 1.5, "wait": 0.40, "T": 0.20, "dmg": 60, "heavy": true, "el": "moon"}], [0.12, "sfx", ["eye", 0.7, 0.0]], [0.50, "sfx", ["swing", 0.34, 5.0]], [0.50, "gust", {"k": 1.4, "n": 6}]]},
		{"pose": "bury", "from": 1.2, "to": 2.0, "T": 0.14, "dur": 0.20, "aim": "keep", "armor": true, "gloom": 0.36, "glow": "moon", "cam": [0.6, 0.36, 1.6, 0.0, 12.0], "ev": [[0.06, "shake", {"k": 0.3}]]},
		{"anim": "repel", "aim": "keep", "keep": 2.95, "dur": 1.10, "a0": 0.24, "a1": 0.44, "ease": 1.8, "heavy": true, "armor": true, "cancel": 0.86, "glow": "moon", "gloom": 0.22, "cam": [1.4, 0.34, 3.0, 8.0, 12.0], "ev": [
			[0.10, "shake", {"k": 0.35}], [0.18, "shake", {"k": 0.5}], [0.26, "sfx", ["swing", 0.36, 6.0]],
			[0.34, "rubble", {"k": "crater", "w": 3.6, "n": 12, "ring": 2.1}],
			[0.34, "rubble", {"k": "boom", "earth": true, "r": 3.4, "high": 3.0, "dmg": 140, "heavy": true, "lift": 7.0, "knock": 3.0, "el": "moon"}],
			[0.36, "rubble", {"k": "boom", "r": 2.5, "blaze": 3.4, "high": 3.0, "dmg": 100, "heavy": true, "el": "moon"}], [0.40, "flash", {"hold": 0.12, "rush": 0.5}]]}],
}
