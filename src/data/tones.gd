class_name Tones
## 武器與屬性的聲音對照。揮武器、放元素、打中敵人這些共用的動作在這裡查；某一招自己特別的聲音寫在 src/data/arts/ 的 sfx 事件。
## 名稱都是 tools/web/sfx.js 裡的錄音，怎麼混的見 tools/sfx/mix_arts.py。

const SWING := {      ## 揮一下。沒寫的（刀、弓、魔導具）用原本的揮刀聲
	"sword": "swing_sword", "greatsword": "swing_great", "hammer": "swing_great", "spear": "swing_pole", "staff": "swing_pole", "dagger": "swing_fast", "fist": "swing_fist",
}
const ACT := {        ## 動作 -> [名稱, 音高, 分貝]，名稱空著就用武器自己的揮動聲。沒寫的動作照武器原本的
	"stab": ["thrust", 1.0, -3.0], "poke": ["thrust", 1.15, -4.0], "half": ["thrust", 0.8, -1.0],
	"bash": ["swing_great", 1.35, -3.0], "edge": ["swing_great", 1.25, -2.0], "scoop": ["swing_great", 1.15, -2.0], "butt": ["swing_pole", 1.1, -1.0],
	"fkick": ["swing_fist", 0.9, 0.0], "skick": ["swing_fist", 0.85, 0.0], "round": ["swing_fist", 0.75, 2.0], "axe": ["swing_fist", 0.7, 2.0], "ground": ["swing_fist", 0.75, 1.0], "hammer": ["swing_fist", 0.7, 2.0],
	"stomp": ["swing_fist", 0.8, 0.0], "knee": ["swing_fist", 1.1, 0.0], "elbow": ["swing_fist", 1.15, 0.0], "palm": ["swing_fist", 0.95, 0.0], "upper": ["swing_fist", 0.9, 0.0],
	"up": ["", 1.1, 0.0], "l2": ["", 1.05, 0.0], "l3": ["", 0.92, 0.0], "sweep": ["", 0.88, 1.0], "hv": ["", 0.85, 1.0], "plunge": ["", 0.85, 1.0], "haul": ["", 0.8, 2.0], "haulback": ["", 0.85, 2.0], "heave": ["", 0.8, 2.0], "hoist": ["", 0.95, 1.0], "maul": ["", 0.8, 1.0], "maulback": ["", 0.84, 1.0], "pound": ["", 0.74, 2.0],
}
const KEEN := ["dao"]      ## 這些武器的招式要聽得到刀鋒：刀聲照原本的在前面，屬性的聲音退到後面當一層。風聲低沉，單獨放會只剩敵人被砍中的聲音
const PIERCE := ["stab", "poke", "half", "plunge"]      ## 這些動作是刺進去，不是砍
const SHIELD := ["bash", "edge", "scoop"]              ## 拿盾打的
const EL := {         ## 屬性 -> 詠唱、射出去、炸開、打在身上。打在身上沒寫的照武器算
	"fire": {"cast": "fire_cast", "shot": "fire_shot", "burst": "fire_burst", "hit": "fire_shot"},
	"bolt": {"cast": "bolt_cast", "shot": "zap", "burst": "thunder", "hit": "zap"},
	"water": {"cast": "water_cast", "shot": "water_shot", "burst": "water_burst", "hit": "water_shot"},
	"ice": {"cast": "ice_form", "shot": "ice_form", "burst": "ice_break", "hit": "ice_break"},
	"wind": {"cast": "gust", "shot": "wind_cut", "burst": "burst_wind"},
	"earth": {"cast": "earth_cast", "shot": "rock_rise", "burst": "rock_fall", "hit": "thud"},
	"dark": {"cast": "dark_cast", "shot": "dark", "burst": "burst_dark", "hit": "dark"},
	"gold": {"cast": "gold_cast", "shot": "rune", "burst": "burst_gold", "hit": "rune"},
	"moon": {"cast": "moon_cast", "shot": "moon_cut", "burst": "burst_moon"},
	"steel": {"shot": "throw", "burst": "burst_steel"},
}
const SHOT := {       ## 射出去的東西 -> [名稱, 音高, 分貝]
	"arrow": ["bow", 1.0, 0.0], "fireball": ["fire_shot", 1.0, -2.0], "water": ["water_shot", 1.0, -1.0], "rock": ["rock_rise", 1.2, -4.0], "orb": ["rune", 1.5, -4.0],
	"dagger": ["throw", 1.0, -3.0], "flask": ["throw", 0.75, -2.0], "h_saya": ["throw", 0.65, -2.0], "shield": ["spin", 1.1, -2.0],
}

## 揮這一下：[名稱, 音高, 分貝]。刺、踢、頂盾各有各的，其他看拿什麼武器
static func swing(by, a: Dictionary = {}) -> Array:
	var s: Array = ACT.get(a.get("anim", ""), ["", 1.0, 0.0])
	var n: String = s[0] if s[0] != "" else SWING.get(by.weapon_id(), "swing")
	return [n, s[1] * ({"dagger": 1.25, "spear": 0.88, "greatsword": 0.95, "hammer": 0.9}.get(by.weapon_id(), 1.05) if n == "thrust" else 1.0) * (0.92 if a.get("heavy", false) else 1.0), s[2]]

## 這個人的招式是不是刀鋒在前
static func keen(by) -> bool:
	return by is PlayerActor and by.weapon_id() in KEEN

## 屬性 el 做 what 這件事的聲音，沒有就用 other
static func of(el: String, what: String, other: String = "") -> String:
	return EL.get(el, {}).get(what, other)

## 招式的屬性。金色只有魔導具才是咒印，其他武器只是拿金色當光的顏色
static func el(by, h: Dictionary) -> String:
	var e: String = h.get("el", "")
	return "" if e == "gold" and by.weapon_id() != "relic" else e

## 打中敵人：[名稱, 分貝]。箭是釘進去的悶響，不是刀聲；射擊多半在遠處，命中聲加大一點才聽得到
static func hit(info: Dictionary) -> Array:
	if info.get("proj", "") == "arrow":
		return ["arrow_hit", 6.0]
	var heavy: bool = info.get("heavy", false)
	var src = info.get("src")
	var w: String = src.weapon_id() if src is PlayerActor else ""
	var far: String = of(el(src, info), "hit") if info.get("ranged", false) and w != "" else ""
	if far != "":
		return [far, -3.0 if heavy else -6.0]
	var act: String = src.atk.get("anim", "") if w != "" and not info.get("ranged", false) else ""
	if act in SHIELD or info.get("proj", "") == "shield":
		return ["shield_hit", 0.0 if heavy else -3.0]
	if info.get("blunt", false):
		return [("punch_heavy" if heavy else "punch") if w == "fist" else "thud", 0.0]
	if act in PIERCE or info.get("proj", "") == "dagger" or w == "spear" and act == "":
		return ["stab_hit", 2.0 if heavy else 0.0]
	return ["cut2" if heavy else "cut", 0.0]
