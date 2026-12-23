class_name Weapons
## 武器資料表。要加新武器只要在這裡加一筆，再在 tools/art/weapons.py 做模型、src/anim/swings.gd 排動作。
## 近戰招式欄位：anim 動作、dur 全長、a0~a1 判定時間、dmg 傷害、st 耗耐力、reach 距離、arc 半角（弧度）、lunge 前衝速度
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
		"name": "短弓", "type": "bow", "model": "bow", "hand": "l", "ammo": "arrow", "proj": "arrow",
		"trait": "按住拉弓，放開射出，拉越滿越痛。拉弓時走得慢。正面射中顱骨會打折。",
		"draw": 0.9, "dmg": [16, 46], "speed": [24.0, 42.0], "st": 9, "gravity": 6.0, "skull": 0.6,
	},
	"crossbow": {
		"name": "輕弩", "type": "gun", "model": "crossbow", "hand": "r", "ammo": "bolt", "proj": "bolt",
		"trait": "點一下就射，傷害高，但每發要重新上弦。",
		"reload": 1.9, "dmg": 58, "speed": 52.0, "gravity": 3.0, "skull": 0.6, "st": 6,
	},
	"musket": {
		"name": "魔石步槍", "type": "gun", "model": "musket", "hand": "r", "ammo": "bullet", "proj": "bullet",
		"trait": "矮人造的單發步槍，以魔石彈擊發。威力最大，能打穿顱骨並貫穿一個目標，槍聲會驚嚇附近的野獸。裝填很久。",
		"reload": 4.2, "dmg": 88, "speed": 140.0, "gravity": 0.0, "skull": 1.0, "pierce": 1, "smoke": true, "scare": 10.0, "st": 10,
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
