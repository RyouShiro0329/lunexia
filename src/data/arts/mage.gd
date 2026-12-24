extends RefCounted
## 魔劍士：刀、單手劍、雙手劍共用的前四格。刀是風、單手劍是火、雙手劍是月，招式一樣，屬性與附帶效果不同。
## 寫成 {"dao": …, "sword": …, "greatsword": …} 的值由 Arts._fold 各自挑。

const EL := {"dao": "wind", "sword": "fire", "greatsword": "moon"}
const BURN := {"sword": 3.0}
const D1 := {"anim": "l1", "dur": 0.24, "a0": 0.06, "a1": 0.16, "dmg": 14, "reach": 2.3, "arc": 1.4, "lunge": 5.0, "glow": EL, "gloom": 0.4, "inv": [0.0, 0.3],
	"ev": [[0.08, "wave", {"dmg": 24, "size": 1.5, "v": 17.0, "life": 0.55, "roll": 0.7, "el": EL, "burn": BURN}]]}
const D2 := {"anim": "l2", "dur": 0.24, "a0": 0.06, "a1": 0.16, "dmg": 14, "reach": 2.3, "arc": 1.4, "lunge": 5.0, "glow": EL, "gloom": 0.4, "inv": [0.0, 0.3],
	"ev": [[0.08, "wave", {"dmg": 24, "size": 1.5, "v": 17.0, "life": 0.55, "roll": -0.7, "el": EL, "burn": BURN}]]}

const NODES := [
	["m-flow", "聚魔", "p", "劍氣傷害 +{0}%，魔力恢復快 {1}%。", [["dmg", "wave", 2], ["mp", "", 4]]],
	["m-edge", "附刃", "a", "把魔力附在刃上八秒：每一刀多帶魔法傷害，連段最後一刀放出劍氣。"],
	["m-half", "弦月", "a", "橫斬放出一道大月牙，貫穿整排敵人。"],
	["m-dance", "月牙亂舞", "c", "連斬四刀，每一刀都甩出月牙，最後迴身放出最大的一道。"],
]
const ARTS := {
	"m-edge": {"cd": 14.0, "mp": 18, "tag": {"dao": "wave wind", "sword": "wave fire", "greatsword": "wave moon"}, "t3": "延長到十二秒", "seq": [
		{"pose": "cast", "dur": 0.55, "cancel": 0.44, "ev": [[0.0, "sfx", ["eye", 1.2]], [0.36, "buff", {"k": {"dao": "gust", "sword": "flame", "greatsword": "edge"}, "T": 8.0, "x3": {"T": 12.0}}], [0.36, "shock", {"r": 1.6, "el": EL}], [0.36, "gleam"]]}]},
	"m-half": {"cd": 4.0, "mp": 12, "tag": {"dao": "wave wind", "sword": "wave fire", "greatsword": "wave moon"}, "t3": "月牙會飛回來，再割一次", "seq": [
		{"anim": "l2", "dur": 0.5, "a0": 0.16, "a1": 0.28, "dmg": 20, "reach": 2.2, "arc": 1.2, "lunge": 2.0, "glow": EL, "ev": [
			[0.2, "wave", {"dmg": 46, "size": 1.7, "v": 15.0, "life": 0.7, "roll": 0.12, "el": EL, "burn": BURN, "x3": {"back": true},
				"xx": {"dao": {"size": 1.3, "dmg": 30}, "sword": {"boom": {"r": 2.0, "dmg": 22, "el": "fire", "burn": 3.0}, "pop": true}, "greatsword": {"size": 2.2, "roll": 0.72}}}],
			[0.3, "wave", {"dmg": 28, "size": 1.8, "v": 15.0, "life": 0.7, "roll": 0.0, "el": "wind", "x3": {"back": true}}, "x:dao"],
			[0.42, "wave", {"dmg": 32, "size": 2.4, "v": 15.0, "life": 0.75, "roll": -0.1, "el": "wind", "x3": {"back": true}}, "x:dao"],
			[0.2, "wave", {"dmg": 46, "size": 2.2, "v": 15.0, "life": 0.7, "roll": -0.72, "el": "moon", "x3": {"back": true}}, "x:greatsword"]]}]},
	"m-dance": {"mp": 20, "tag": {"dao": "wave wind", "sword": "wave fire", "greatsword": "wave moon"}, "t3": "最後的大月牙會飛回來再割一次", "seq": [
		{"pose": "cast", "aim": "foe", "dur": 0.4, "gloom": 0.4, "inv": [0.0, 0.5], "ev": [[0.0, "sfx", ["iai_charge", 1.3, -6.0]], [0.3, "gleam"]]}, D1, D2, D1, D2,
		{"anim": "l3", "dur": 0.85, "a0": 0.22, "a1": 0.38, "dmg": 40, "reach": 2.8, "arc": 3.2, "lunge": 4.0, "heavy": true, "glow": EL, "gloom": 0.4, "inv": [0.0, 0.6], "ev": [
			[0.28, "wave", {"dmg": 90, "size": 3.0, "v": 14.0, "life": 0.85, "roll": 0.08, "heavy": true, "stun": 2.0, "el": EL, "burn": BURN, "x3": {"back": true}}], [0.28, "sfx", ["iai_go", 0.9, -4.0]], [0.28, "shake", {"k": 0.7}]]}]},
}
