extends RefCounted
## 試作中的招式：拍片時加 TRY=1 才會換上，遊戲裡不會用到。主人挑定之後搬進 src/data/arts/，這裡清空。
const ART := {
	"m-ring": [
		{"pose": "couch", "from": 0.0, "to": 1.0, "T": 0.30, "aim": "foe", "dur": 0.40, "coil": true, "glow": "moon", "gloom": 0.22, "cam": [0.85, -0.05, 0.0, 0.0, 9.0, 0.5, 0.0, 5.0, 1.0], "ev": [
			[0.0, "sfx", ["iai_charge", 0.9, -6.0]], [0.04, "gather", {"n": 6, "el": "moon"}], [0.14, "gather", {"n": 6, "el": "moon"}], [0.30, "gleam"]]},
		{"pose": "couch", "from": 1.0, "to": 2.0, "T": 0.10, "aim": "keep", "run": true, "through": true, "dur": 0.46, "armor": true, "inv": [0.0, 0.40], "glow": "moon", "gloom": 0.22, "cam": [0.85, -0.05, 0.6, 7.0, 9.0, 0.7, 0.0, 5.0, 1.0], "ev": [
			[0.0, "sfx", ["iai_go", 0.6, 2.0]], [0.0, "sfx", ["stomp", 0.7, 2.0]], [0.0, "gust", {"k": 1.0}], [0.10, "flash", {"k": 0.0, "rush": 0.25}],
			[0.0, "dash", {"d": 8.5, "T": 0.44, "ease": 1.5, "plain": true}],
			[0.0, "lunge", {"k": "run", "T": 0.44, "reach": 1.75, "w": 1.1, "dmg": 40, "heavy": true, "el": "moon"}]]},
		{"anim": "drive", "aim": "keep", "dur": 1.02, "a0": 0.10, "a1": 0.19, "ease": 1.6, "keep": 2.3, "cancel": 0.62, "heavy": true, "plain": true, "armor": true, "lunge": 7.0, "glow": "moon", "gloom": 0.22, "cam": [0.85, -0.05, 0.2, 2.0, 12.0, 0.9, 2.0, 5.0, 1.0], "ev": [
			[0.06, "sfx", ["swing", 0.45, 5.0]], [0.17, "lunge", {"k": "thrust", "r": 5.0, "w": 0.9, "dmg": 150, "heavy": true, "knock": 13.0, "stun": 1.4, "el": "moon"}],
			[0.17, "flash", {"k": 0.12, "rush": 0.4}], [0.22, "flash", {"hold": 0.13}]]}],
}
