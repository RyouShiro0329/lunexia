class_name Weapons
## 武器資料表。要加新武器只要在這裡加一筆，再在 tools/art/weapons.py 做模型、src/anim/swings.gd 排動作。
## 近戰招式欄位：anim 動作、dur 全長、a0~a1 判定時間、dmg 傷害、st 耗耐力、reach 距離、arc 半角（弧度）、lunge 前衝速度
## land 是真的砸到的時間（沒寫就是 a0）：戰錘從頭頂落下來要一段路，傷害、停頓、聲音要等錘頭到了才算
## left 是左右對調（左拳、左手劍），cast 是揮出去的同時射出的東西（法杖、魔導具）
## heavy 是蓄力段數表，由短到長排列：hold 是按住幾秒到達這一段，name 是這一段的招式名。
## 每把武器的段數與效果都不同，放開時出目前蓄到的那一段。


const DEFS := {
	"sword": {
		"name": "長劍", "type": "melee", "model": "sword", "hand": "r",
		"trait": "均衡。重擊只有一段，蓄力最快，能打斷敵人的動作。",
		"light": [
			{"anim": "l1", "dur": 0.5, "a0": 0.17, "a1": 0.31, "dmg": 22, "st": 14, "reach": 2.0, "arc": 1.15, "lunge": 2.6},
			{"anim": "l2", "dur": 0.52, "a0": 0.15, "a1": 0.29, "dmg": 24, "st": 14, "reach": 2.0, "arc": 1.15, "lunge": 2.4},
		],
		"heavy": [
			{"hold": 0.28, "name": "劈砍", "anim": "hv", "dur": 0.98, "a0": 0.44, "a1": 0.6, "dmg": 52, "st": 28, "reach": 2.25, "arc": 0.6, "lunge": 3.2, "heavy": true},
		],
		"block": 0.9, "parry": 0.2, "riposte": 0.0, "back": 1.25,
	},
	"greatsword": {
		"name": "雙手大劍", "type": "melee", "model": "greatsword", "hand": "r", "two_hand": true,
		"trait": "雙手持用，不能配盾。出手慢、耗耐力多，但打得遠。重擊可蓄三段：劈砍、重劈、崩擊；崩擊會掃到四周並震暈敵人。",
		"light": [
			{"anim": "l1", "dur": 0.72, "a0": 0.28, "a1": 0.45, "dmg": 34, "st": 20, "reach": 2.6, "arc": 1.3, "lunge": 2.2},
			{"anim": "l2", "dur": 0.74, "a0": 0.27, "a1": 0.44, "dmg": 36, "st": 20, "reach": 2.6, "arc": 1.3, "lunge": 2.2},
		],
		"heavy": [
			{"hold": 0.35, "name": "劈砍", "anim": "hv", "dur": 1.0, "a0": 0.42, "a1": 0.6, "dmg": 60, "st": 30, "reach": 2.7, "arc": 0.7, "lunge": 3.0, "heavy": true},
			{"hold": 1.0, "name": "重劈", "anim": "hv", "dur": 1.05, "a0": 0.42, "a1": 0.6, "dmg": 96, "st": 40, "reach": 2.8, "arc": 0.8, "lunge": 3.8, "heavy": true},
			{"hold": 1.8, "name": "崩擊", "anim": "hv", "dur": 1.2, "a0": 0.42, "a1": 0.62, "dmg": 140, "st": 52, "reach": 3.0, "arc": 1.9, "lunge": 4.2, "heavy": true, "stun": 1.8, "quake": true},
		],
		"block": 0.8, "parry": 0.16, "riposte": 0.0, "back": 1.25, "charge_speed": 1.1,
	},
	"hammer": {
		"name": "戰錘", "type": "melee", "model": "hammer", "hand": "r", "two_hand": true,
		"trait": "雙手持用，不能配盾。每一下都是砸，對付頭骨、結晶這種硬的最痛。舉起來最慢，落空就露出破綻。重擊可蓄三段：重砸、碎骨、撼地；撼地會掃到四周並震暈敵人。",
		"light": [
			{"anim": "maul", "dur": 0.98, "a0": 0.40, "a1": 0.60, "land": 0.52, "ease": 1.4, "dmg": 42, "st": 21, "reach": 2.4, "arc": 1.1, "lunge": 2.4, "blunt": true},
			{"anim": "maulback", "dur": 1.0, "a0": 0.40, "a1": 0.60, "land": 0.52, "ease": 1.4, "dmg": 44, "st": 21, "reach": 2.4, "arc": 1.1, "lunge": 2.2, "blunt": true},
			{"anim": "pound", "dur": 1.25, "a0": 0.50, "a1": 0.70, "land": 0.64, "ease": 1.5, "dmg": 62, "st": 26, "reach": 2.5, "arc": 0.8, "lunge": 2.6, "blunt": true},
		],
		"heavy": [
			{"hold": 0.4, "name": "重砸", "anim": "pound", "dur": 1.15, "a0": 0.40, "a1": 0.58, "land": 0.52, "ease": 1.5, "dmg": 68, "st": 32, "reach": 2.5, "arc": 0.7, "lunge": 3.0, "heavy": true, "blunt": true},
			{"hold": 1.1, "name": "碎骨", "anim": "pound", "dur": 1.2, "a0": 0.40, "a1": 0.58, "land": 0.52, "ease": 1.5, "dmg": 108, "st": 42, "reach": 2.6, "arc": 0.8, "lunge": 3.6, "heavy": true, "blunt": true, "stun": 1.2},
			{"hold": 2.0, "name": "撼地", "anim": "pound", "dur": 1.35, "a0": 0.40, "a1": 0.60, "land": 0.54, "ease": 1.5, "dmg": 156, "st": 54, "reach": 2.9, "arc": 1.9, "lunge": 4.0, "heavy": true, "blunt": true, "stun": 2.2, "quake": true},
		],
		"block": 0.85, "parry": 0.14, "riposte": 0.0, "back": 1.25, "charge_speed": 0.9,
	},
	"dagger": {
		"name": "短劍", "type": "melee", "model": "dagger", "hand": "r",
		"trait": "出手快、耗耐力少。從背後命中傷害加倍。重擊是一段突刺，衝得遠。",
		"light": [
			{"anim": "l1", "dur": 0.32, "a0": 0.09, "a1": 0.19, "dmg": 12, "st": 7, "reach": 1.5, "arc": 1.0, "lunge": 2.0},
			{"anim": "l2", "dur": 0.32, "a0": 0.09, "a1": 0.19, "dmg": 12, "st": 7, "reach": 1.5, "arc": 1.0, "lunge": 2.0},
			{"anim": "l3", "dur": 0.46, "a0": 0.13, "a1": 0.26, "dmg": 17, "st": 9, "reach": 1.6, "arc": 2.2, "lunge": 2.4},
		],
		"heavy": [
			{"hold": 0.22, "name": "突刺", "anim": "stab", "dur": 0.6, "a0": 0.26, "a1": 0.38, "dmg": 34, "st": 16, "reach": 1.9, "arc": 0.45, "lunge": 4.5, "heavy": true},
		],
		"block": 1.2, "parry": 0.2, "riposte": 0.0, "back": 2.0,
	},
	"dao": {
		"name": "打刀", "type": "melee", "model": "dao", "hand": "r",
		"trait": "輕擊三段：袈裟斬、逆袈裟、迴身斬。格擋判定較寬，抓準時機會自動反擊，傷害 2.6 倍。重擊可蓄兩段：橫掃、踏步橫斬（往前衝一大步）。",
		"light": [
			{"anim": "l1", "dur": 0.48, "a0": 0.16, "a1": 0.27, "dmg": 19, "st": 11, "reach": 2.0, "arc": 1.2, "lunge": 3.4},
			{"anim": "l2", "dur": 0.48, "a0": 0.15, "a1": 0.26, "dmg": 19, "st": 11, "reach": 2.0, "arc": 1.2, "lunge": 3.2},
			{"anim": "l3", "dur": 0.66, "a0": 0.22, "a1": 0.38, "dmg": 27, "st": 15, "reach": 2.2, "arc": 2.4, "lunge": 3.0},
		],
		"heavy": [
			{"hold": 0.28, "name": "橫掃", "anim": "sweep", "dur": 0.85, "a0": 0.34, "a1": 0.48, "dmg": 40, "st": 24, "reach": 2.3, "arc": 1.8, "lunge": 2.6, "heavy": true},
			{"hold": 0.9, "name": "踏步橫斬", "anim": "dash", "dur": 0.95, "a0": 0.30, "a1": 0.44, "dmg": 64, "st": 34, "reach": 2.4, "arc": 1.8, "lunge": 13.0, "heavy": true},
		],
		"block": 0.9, "parry": 0.27, "riposte": 2.6, "back": 1.25,
	},
	"bow": {
		"name": "短弓", "type": "bow", "model": "bow", "hand": "l", "two_hand": true, "ammo": "arrow", "proj": "arrow",
		"trait": "按住拉弓，放開射出，拉越滿越痛。拉弓時走得慢。正面射中顱骨會打折。",
		"draw": 0.9, "dmg": [16, 46], "speed": [24.0, 42.0], "st": 9, "gravity": 6.0, "skull": 0.6,
	},
	"spear": {
		"name": "長槍", "type": "melee", "model": "spear", "hand": "r", "two_hand": true,
		"trait": "雙手持用。刺得比劍遠，但打不寬。輕擊兩刺一掃，重擊是踏步長刺。",
		"light": [
			{"anim": "stab", "dur": 0.46, "a0": 0.16, "a1": 0.27, "dmg": 20, "st": 11, "reach": 3.1, "arc": 0.42, "lunge": 2.6},
			{"anim": "stab", "dur": 0.44, "a0": 0.14, "a1": 0.25, "dmg": 20, "st": 11, "reach": 3.1, "arc": 0.42, "lunge": 2.6},
			{"anim": "sweep", "dur": 0.74, "a0": 0.27, "a1": 0.42, "dmg": 29, "st": 16, "reach": 3.0, "arc": 1.9, "lunge": 1.6},
		],
		"heavy": [
			{"hold": 0.35, "name": "長刺", "anim": "stab", "dur": 0.85, "a0": 0.34, "a1": 0.48, "dmg": 62, "st": 28, "reach": 3.6, "arc": 0.4, "lunge": 7.0, "heavy": true},
		],
		"block": 0.9, "parry": 0.18, "riposte": 0.0, "back": 1.25, "charge_speed": 1.4,
	},
	"fist": {
		"name": "拳套", "type": "melee", "model": "fist", "hand": "both", "two_hand": true,
		"trait": "最快也最近。左右直拳、勾拳接迴旋踢；重擊可蓄兩段：正拳、崩拳。完美格擋會自動回一拳。",
		"light": [
			{"anim": "cross", "left": true, "dur": 0.29, "a0": 0.08, "a1": 0.16, "dmg": 11, "st": 6, "reach": 1.55, "arc": 0.8, "lunge": 3.0, "blunt": true},
			{"anim": "cross", "dur": 0.31, "a0": 0.09, "a1": 0.17, "dmg": 12, "st": 6, "reach": 1.55, "arc": 0.8, "lunge": 3.0, "blunt": true},
			{"anim": "hook", "left": true, "dur": 0.36, "a0": 0.11, "a1": 0.21, "dmg": 14, "st": 7, "reach": 1.5, "arc": 1.2, "lunge": 2.4, "blunt": true},
			{"anim": "round", "dur": 0.62, "a0": 0.2, "a1": 0.34, "dmg": 25, "st": 12, "reach": 1.9, "arc": 1.7, "lunge": 2.4, "blunt": true},
		],
		"heavy": [
			{"hold": 0.28, "name": "正拳", "anim": "straight", "dur": 0.78, "a0": 0.3, "a1": 0.42, "dmg": 44, "st": 20, "reach": 1.9, "arc": 0.6, "lunge": 7.0, "heavy": true, "blunt": true},
			{"hold": 0.9, "name": "崩拳", "anim": "straight", "dur": 0.95, "a0": 0.3, "a1": 0.44, "dmg": 72, "st": 30, "reach": 2.0, "arc": 0.6, "lunge": 12.0, "heavy": true, "blunt": true, "stun": 1.2},
		],
		"block": 1.0, "parry": 0.24, "riposte": 2.4, "rip": "cross", "back": 1.25, "charge_speed": 2.2,
	},
	"staff": {
		"name": "法杖", "type": "melee", "model": "staff", "hand": "r", "magic": true,
		"trait": "輕擊射出魔力彈，近距離杖頭也打得到人。按住蓄力，放開射出會炸開的大彈。威力跟著魔力走。",
		"light": [
			{"anim": "point", "dur": 0.46, "a0": 0.15, "a1": 0.24, "dmg": 6, "st": 5, "reach": 1.7, "arc": 0.7, "lunge": 0.8, "blunt": true, "cast": {"proj": "orb", "el": "moon", "dmg": 17, "speed": 26.0, "home": 3.0}},
			{"anim": "l2", "dur": 0.5, "a0": 0.15, "a1": 0.27, "dmg": 6, "st": 5, "reach": 1.7, "arc": 1.0, "lunge": 0.8, "blunt": true, "cast": {"proj": "orb", "el": "moon", "dmg": 17, "speed": 26.0, "home": 3.0}},
			{"anim": "point", "dur": 0.6, "a0": 0.22, "a1": 0.32, "dmg": 8, "st": 8, "reach": 1.7, "arc": 0.7, "lunge": 0.8, "blunt": true, "cast": {"proj": "orb", "el": "moon", "dmg": 14, "speed": 26.0, "home": 3.0, "n": 3, "fan": 0.22}},
		],
		"heavy": [
			{"hold": 0.55, "name": "蓄力彈", "anim": "point", "dur": 0.7, "a0": 0.2, "a1": 0.3, "dmg": 10, "st": 16, "reach": 1.7, "arc": 0.7, "lunge": 0.0, "heavy": true, "blunt": true,
				"cast": {"proj": "orb", "el": "moon", "dmg": 26, "speed": 22.0, "size": 1.8, "heavy": true, "boom": {"r": 2.4, "dmg": 34, "el": "moon"}}},
		],
		"block": 1.05, "parry": 0.18, "riposte": 0.0, "back": 1.25, "charge_speed": 1.8,
	},
	"relic": {
		"name": "魔導具", "type": "melee", "model": "relic", "hand": "r", "magic": true,
		"trait": "浮在身邊，兩手空著。輕擊用手一指，魔導具就射出魔力彈，打中會幫魔石回充一點。按住蓄力，放開射出貫穿一直線的大彈。威力跟著魔力走。",
		"light": [
			{"anim": "point", "dur": 0.40, "a0": 0.12, "a1": 0.2, "dmg": 4, "st": 4, "reach": 1.4, "arc": 0.7, "lunge": 0.6, "blunt": true, "cast": {"proj": "orb", "el": "moon", "dmg": 14, "speed": 28.0, "home": 3.5, "y": 1.3}},
			{"anim": "l2", "dur": 0.42, "a0": 0.12, "a1": 0.22, "dmg": 4, "st": 4, "reach": 1.4, "arc": 1.0, "lunge": 0.6, "blunt": true, "cast": {"proj": "orb", "el": "moon", "dmg": 14, "speed": 28.0, "home": 3.5, "y": 1.3}},
			{"anim": "point", "dur": 0.54, "a0": 0.18, "a1": 0.28, "dmg": 6, "st": 6, "reach": 1.4, "arc": 0.7, "lunge": 0.6, "blunt": true, "cast": {"proj": "orb", "el": "moon", "dmg": 17, "speed": 28.0, "home": 3.5, "n": 2, "fan": 0.16, "y": 1.3}},
		],
		"heavy": [
			{"hold": 0.5, "name": "貫光", "anim": "point", "dur": 0.62, "a0": 0.18, "a1": 0.28, "dmg": 8, "st": 14, "reach": 1.4, "arc": 0.7, "lunge": 0.0, "heavy": true, "blunt": true,
				"cast": {"proj": "orb", "el": "moon", "dmg": 52, "speed": 34.0, "size": 1.7, "heavy": true, "pierce": 5, "y": 1.3}},
		],
		"block": 1.15, "parry": 0.18, "riposte": 0.0, "back": 1.25, "charge_speed": 2.6,
	},
}

## 空中按攻擊：往下斬，落地有小範圍震波
const PLUNGE := {"anim": "plunge", "dur": 0.62, "a0": 0.12, "a1": 0.30, "dmg": 46, "st": 20, "reach": 2.1, "arc": 3.2, "lunge": 0.0, "heavy": true}
## 完美格擋後的自動反擊
const RIPOSTE := {"anim": "l2", "dur": 0.5, "a0": 0.1, "a1": 0.24, "dmg": 20, "st": 0, "reach": 2.5, "arc": 1.5, "lunge": 3.0, "auto": true}
const BASH := {"anim": "bash", "dur": 0.52, "a0": 0.1, "a1": 0.24, "dmg": 10, "st": 0, "reach": 1.9, "arc": 1.3, "lunge": 2.6, "auto": true, "stun": 2.6, "blunt": true}
const SHIELD := {"name": "盾", "block": 0.45, "trait": "格擋更省耐力，能擋住衝鋒。在正確時機格擋會用盾緣鈍擊，讓敵人暈眩。"}

static func get_def(id: String) -> Dictionary:
	return DEFS.get(id, DEFS["sword"])

static func is_melee(id: String) -> bool:
	return get_def(id).type == "melee"

## 這把武器按住 hold 秒時蓄到第幾段（0 表示還沒到第一段，放開是輕擊）
static func heavy_stage(w: Dictionary, hold: float) -> int:
	var n := 0
	for a in w.get("heavy", []):
		if hold >= a.hold:
			n += 1
	return n

static func heavy_attack(w: Dictionary, stage: int) -> Dictionary:
	var l: Array = w.heavy
	return l[clampi(stage - 1, 0, l.size() - 1)]

## 目前這一段蓄到多滿（0~1），給介面畫圈用
static func heavy_progress(w: Dictionary, hold: float) -> float:
	var l: Array = w.get("heavy", [])
	var n := heavy_stage(w, hold)
	if n >= l.size():
		return 1.0
	var from: float = 0.0 if n == 0 else l[n - 1].hold
	return clampf((hold - from) / (l[n].hold - from), 0.0, 1.0)
