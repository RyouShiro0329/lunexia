class_name Coach
## 第一次玩的操作提示。依當下狀況一次教一件事，做到就消失，教過的記在設定裡不再出現。

const TIPS := {      # 名稱 -> [文字, 要圈起來的按鍵]
	"move": ["左邊搖桿移動，拖曳畫面轉鏡頭", ["stick"]],
	"attack": ["點一下輕擊；按住蓄力，放開砍出重擊", ["attack"]],
	"guard": ["血條變橘色就是要出手：格擋，或翻滾閃開", ["block", "roll"]],
	"eye": ["開魔眼，看得見敵人下一步會到哪裡", ["eye"]],
	"art": ["招式點一下就放，打中之後可以直接接下一招", ["s1"]],
	"ult": ["核心技能集滿了，按這裡放（次元斬要按住蓄力）", ["core"]],
	"swap": ["收在身上的那一把，按這裡換到手上", ["swap"]],
	"point": ["熟練度升級有技能點了，打開右上角選單的技能頁學新招", []],
	"jump": ["跳躍能越過圍欄與倒木，空中按攻擊是下劈", ["jump"]],
	"order": ["指揮同伴：跟緊、進攻、守住這裡", ["order"]],
}
var text := ""
var marks: Array = []
var _now := ""
var _t := 0.0
var _rest := 1.5
var _from := Vector2.ZERO
var _n := 0
var _last := ""

func reset() -> void:
	_now = ""
	text = ""
	marks = []
	_rest = 1.5

func _done(id: String) -> bool:
	return id in Game.settings.get("hints", [])

func step(dt: float, p: Hero) -> void:
	if _now == "":
		_rest -= dt
		if _rest > 0.0 or not p.alive():
			return
		_now = _pick(p)
		if _now != "":
			text = TIPS[_now][0]
			marks = TIPS[_now][1]
			_t = 0.0
			_n = 0
			_from = p.pos
	else:
		_t += dt
		if p.state == "atk" and _last != "atk":
			_n += 1
		if (_met(p) and _t > 1.6) or _t > 14.0:
			var l: Array = Game.settings.get("hints", []).duplicate()
			l.append(_now)
			Game.set_setting("hints", l)
			reset()
	_last = p.state

func _pick(p: Hero) -> String:
	if not _done("move"):
		return "move"
	var near := 99.0
	var warn := false
	for e in p.world.enemies:
		if e.alive() and not e.state in ["roam", "sleep"]:
			var d: float = e.pos.distance_to(p.pos)
			near = minf(near, d)
			warn = warn or (d < 7.0 and e.warning())
	if near < 9.0:
		if not _done("attack"):
			return "attack"
		if not _done("guard"):
			return "guard" if warn else ""
		if not _done("art"):
			return "art"
		if not _done("swap") and p.profile.growth.second != "" and p.no_swap() == "":
			return "swap"
		if not _done("ult") and p.core_id() != "" and p.blocked(p.core_id()) == "":
			return "ult"
		if not _done("eye") and p.can_eye() and p.mp > 40.0:
			return "eye"
	elif near > 20.0 and not _done("point") and p.profile.growth.left() > 0:
		return "point"
	elif near > 20.0 and not _done("jump") and p.state == "run" and p.world.time > 20.0:
		return "jump"
	elif near > 20.0 and not _done("order") and not p.world.buddies.is_empty() and not Village.inside(p.pos):
		return "order"
	return ""

func _met(p: Hero) -> bool:
	match _now:
		"move": return p.pos.distance_to(_from) > 3.0
		"order": return p.world.buddies.is_empty() or p.world.buddies[0].order != "follow"
		"attack": return _n >= 2
		"guard":
			if p.state in ["block", "roll"]:
				_n = 99
			return _n >= 99 and _t > 2.5
		"art":
			if p.art != "":
				_n = 99
			return _n >= 99
		"ult": return p.ult < p.core_cost()
		"swap": return p.swap_cd > 0.0 or p.profile.growth.second == ""
		"point": return p.profile.growth.left() <= 0
		"eye":
			if p.eye_on:
				_n = 99
			return _n >= 99
		"jump":
			if p.state == "air":
				_n = 99
			return _n >= 99
	return true
