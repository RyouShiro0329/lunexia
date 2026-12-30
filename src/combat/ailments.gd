class_name Ailments
## 敵人身上的異常狀態：緩慢、定身、浮空、燃燒、流血、破甲、標記，以及被抓在手上。
## 法杖的：濕透（結冰、導引的前提）、麻痺（動作慢兩成半）、結冰（整隻停住）、水牢（關在水球裡，thin 是關著也照樣打得痛）。
## 連線時只有房主的這一份會影響敵人，其他人把效果跟著傷害一起送過去。

const NAT := {"boar": 2.7, "wolf": 2.2, "bat": 2.0}      ## 各種敵人原本暈幾秒，拿來換算招式指定的秒數
const NAMES := {"slow": ["緩慢", "d"], "root": ["定身", "g"], "burn": ["燃燒", "y"], "bleed": ["流血", "r"], "crack": ["破甲", "y"], "mark": ["標記", "y"], "blind": ["看不見", "y"], "wet": ["濕透", "d"], "shock": ["麻痺", "y"], "ice": ["結冰", "d"], "jail": ["水牢", "d"], "deep": ["重印", "y"],
	"bind": ["", ""], "press": ["", ""], "maim": ["釘爪", "y"], "taunt": ["叫陣", "r"], "rile": ["激怒", "r"]}
const STOP := ["root", "ice", "jail"]      ## 頭目不吃的
const GRAV := 17.0
const DOT := 0.5                 ## 燃燒與流血幾秒扣一次
const HOT := 5.0                 ## 焚身：連續燒幾秒算到頂
const LEG := 8.0                 ## 掃腿：幾秒內中第二次才會倒
const REST := [6.0, 20.0]        ## 倒過一次之後幾秒內不會再倒：小型、頭目
const DAZE := 20.0               ## 怒擊：同一隻幾秒內只暈得到一次

var world
var of := {}                     ## 敵人 -> {slow, root, burn, bleed, crack, mark 剩幾秒；lift 高度、lv 上升速度；dot 每秒扣多少、by 誰放的、tick；held}

func _init(w) -> void:
	world = w

func clear() -> void:
	of.clear()

func has(e, k: String) -> bool:
	return of.has(e) and of[e].get(k, 0.0) > 0.0

## 動不了的：定身、結冰、關在水牢裡
func stuck(e) -> bool:
	return STOP.any(func(k): return has(e, k))

## 被誰的叫陣引住了，沒有就是 null
func lure(e):
	if not has(e, "taunt"):
		return null
	var q = of[e].get("lure")
	return q if is_instance_valid(q) and q.alive() and not q.hidden() else null

func lifted(e) -> bool:
	return has(e, "lift")

func held(e) -> bool:
	return of.has(e) and of[e].has("held")

func _get(e) -> Dictionary:
	if not of.has(e):
		of[e] = {"lift": 0.0, "lv": 0.0, "dot": 0.0, "tick": DOT, "by": null}
	return of[e]

## h 裡有哪些效果就加上去，d 是打過去的方向，was 是挨打之前牠在做什麼
func afflict(e, h: Dictionary, d: Vector2, by = null, was: String = "") -> void:
	if not e.alive():
		return
	var s := _get(e)
	if e.ghost:      # 別人房間裡的敵人：只記時間，讓自己的被動知道牠中了什麼
		for k in NAMES:
			s[k] = maxf(s.get(k, 0.0), h.get(k, 0.0))
		if h.get("burn", 0.0) > 0.0:
			s.by = by
		if h.has("dry"):
			s.wet = 0.0
		if h.has("unshock"):
			s.shock = 0.0
		return
	if h.has("dry"):
		s.wet = 0.0
	if h.has("unshock"):
		s.shock = 0.0
	if h.get("jail", 0.0) > 0.0:
		s.thin = h.get("thin", 0.0) > 0.0
	_fell(e, s, h, was)      # 先看有沒有破甲，這一下自己帶的破甲不算
	var stun: float = h.get("stun", 0.0)
	if stun > 0.0 and e.state == "stun" and NAT.has(e.kind):
		e.t = NAT[e.kind] - stun
	for k in NAMES:
		var v: float = h.get(k, 0.0)
		if v <= 0.0 or k in STOP and e.boss:
			continue
		if k in ["blind", "maim"] and e.boss:
			v *= 0.5
		if k == "taunt":
			s.lure = by
		if k == "press" and not _pin(e, s):
			continue
		if s.get(k, 0.0) <= 0.0 and v > 0.9 and NAMES[k][0] != "":
			world.say(e.at() + Vector3(0, e.height + 0.8, 0), NAMES[k][0], NAMES[k][1])
		s[k] = maxf(s.get(k, 0.0), v)
		if k == "crack":
			s.cracked = s.get("cracked", 0) + 1
			if h.has("solo"):      # 深裂：同時只留最新的一隻
				for x in of:
					if x != e and of[x].get("solo") == by:
						of[x].crack = 0.0
				s.solo = by
		if k in ["burn", "bleed"]:
			s.dot = maxf(s.dot, h.get("dot", 9.0))
			s.by = by
	if h.get("daze", 0.0) > 0.0:
		_daze(e, s, h.daze)
	if h.get("knock", 0.0) != 0.0:
		e.push += d * h.knock * (0.25 if e.boss else 1.0)
	if s.lift > 0.0 and h.get("slam", 0.0) > 0.0:      # 在半空中被往下砸
		s.lv = -h.slam
	elif s.lift > 0.0:      # 在半空中再被打到會多浮一下，可以接著追打
		s.lv = maxf(s.lv, 3.4)
	elif h.get("lift", 0.0) > 0.0 and not e.boss:
		if e.flying:
			e.set_state("stun")
		else:
			s.lift = 0.02
			s.lv = h.lift
			s.dizzy = h.get("dizzy", 1.1)
			s.toss = by
			world.say(e.at() + Vector3(0, e.height + 0.8, 0), "浮空", "y")

## 壓槍：壓在地上起不來，躺著的時間先停住，放開才繼續算。站著的先壓倒；頭目站著時只壓得住武器，失衡倒下才壓得住人
func _pin(e, s: Dictionary) -> bool:
	if s.get("press", 0.0) > 0.0:
		return true
	if e.boss and not e.stun_state():
		s.bind = maxf(s.get("bind", 0.0), 0.4)
		return false
	if not e.stun_state():
		e.set_state("stun")
		e.t = NAT.get(e.kind, 2.0) - 0.6
	s.pinned = e.t
	return true

## 怒擊：暈得最久，但是同一隻二十秒內只有一次。頭目不會暈，算一次失衡
func _daze(e, s: Dictionary, secs: float) -> void:
	if world.time - s.get("daze_t", -99.0) < DAZE:
		world.say(e.at() + Vector3(0, e.height + 0.8, 0), "站穩了", "d")
		return
	s.daze_t = world.time
	if e.boss:
		e.stagger()
		return
	e.set_state("stun")
	e.t = NAT.get(e.kind, 2.0) - secs
	world.say(e.at() + Vector3(0, e.height + 0.8, 0), "暈眩", "y")

## 會不會倒地：fell 直接倒；leg 掃腿，八秒內中第二次才倒；trip 正在往前衝的一次就倒；pry 掀甲，只對破甲中的有用，頭目還要先被破甲 pryboss 次
func _fell(e, s: Dictionary, h: Dictionary, was: String) -> void:
	var secs: float = h.get("fell", 0.0)
	if not e.boss:      # 鉤腿：小型的一鉤就倒，頭目要靠掃腿累積
		secs = maxf(secs, h.get("floor", 0.0))
	if h.get("leg", 0.0) > 0.0:
		s.legs = 1 + (s.get("legs", 0) if world.time - s.get("leg_t", -99.0) < LEG else 0)
		s.leg_t = world.time
		if s.legs >= 2:
			secs = maxf(secs, h.leg)
	if h.get("trip", 0.0) > 0.0 and was in ["charge", "leap", "dive"]:
		secs = maxf(secs, h.trip)
	if h.get("pry", 0.0) > 0.0 and s.get("crack", 0.0) > 0.0 and (not e.boss or h.get("pryboss", 0.0) > 0.0 and s.get("cracked", 0) >= h.pryboss):
		secs = maxf(secs, h.pry)
		s.cracked = 0
	if secs <= 0.0 or e.flying or world.time - s.get("fell_t", -99.0) < REST[int(e.boss)]:
		return
	s.fell_t = world.time
	s.legs = 0
	e.topple(secs)

## 抓在手上：f 是前方多遠、up 是多高
func hold(e, by, f: float, up: float) -> void:
	if not e.alive():
		return
	var s := _get(e)
	s.held = {"by": by, "f": f, "up": up}
	s.lift = 0.0
	if e.state != "stun":
		e.set_state("stun")

## 從離地 h 公尺的地方飛出去，v 是往上的速度
func loft(e, h: float, v: float) -> void:
	var s := _get(e)
	s.lift = maxf(h, 0.05)
	s.lv = v

func release(e) -> void:
	if held(e):
		of[e].erase("held")
		of[e].erase("held_y")
		e.hover = 0.0
		if e.alive():
			e.t = NAT.get(e.kind, 2.0) - 1.4

## 敵人行動之前：浮空和被抓的不能動
func pre() -> void:
	world.fxs.grapples.pre()
	for e in of.keys():
		if not world.enemies.has(e) or not e.alive():
			of.erase(e)
			if is_instance_valid(e) and not e.flying:
				e.hover = 0.0
			continue
		of[e].pos = e.pos
		if of[e].get("press", 0.0) > 0.0 and of[e].has("pinned") and e.stun_state():      # 別人房間裡的敵人只記時間，沒有 pinned
			e.t = of[e].pinned
		if of[e].get("jail", 0.0) > 0.0:
			if e.state != "stun":
				e.set_state("stun")
			e.t = 0.12
		elif of[e].lift > 0.0 or of[e].has("held"):
			e.hover = 0.0
			if e.state != "stun":
				e.set_state("stun")
			e.t = 0.12

func step(dt: float) -> void:
	for e in of.keys():
		var s: Dictionary = of[e]
		if not s.has("pos") or not e.alive():
			continue
		if e.ghost:
			for k in NAMES:
				s[k] = s.get(k, 0.0) - dt
			if s.get("burn", 0.0) > 0.0 or s.get("bleed", 0.0) > 0.0:      # 扣血是房主的事，這裡只跟著記最後一下是燒還是流血，自己剝皮時要用
				s.tick -= dt
				if s.tick <= 0.0:
					s.tick += DOT
					e.end_way = "burn" if s.get("burn", 0.0) > 0.0 else "cut"
			_bake(e, s, dt)
			continue
		if s.has("held"):
			var by = s.held.by
			if not by.alive() or by.get("held") != e:
				release(e)
			else:
				e.pos = world.walk(e.pos, by.pos + by.dir * s.held.f, by.y, 0.2)[0]
				e.y = by.y
				s.held_y = lerpf(s.get("held_y", 0.0), s.held.up, 1.0 - exp(-14.0 * dt))      # 敵人自己每一格會把高度歸零，要另外記
				e.hover = s.held_y
				e.root().position = e.at()
				continue
		if s.lift > 0.0:
			s.lv -= GRAV * dt
			s.lift += s.lv * dt
			e.hover = maxf(0.0, s.lift)
			e.root().position.y = e.y + e.hover
			if s.lift <= 0.0:
				s.lift = 0.0
				e.hover = 0.0
				e.t = NAT.get(e.kind, 2.0) - s.get("dizzy", 1.1)      # 摔下來還要躺幾秒
				s.erase("dizzy")
				world.fx.dust(e.pos.x, e.pos.y, 8, 0.5)
				Sfx.at("thud", e.at())
				if s.get("toss") != null and s.toss.has_method("fell"):
					s.toss.fell(e)
				s.toss = null
		if s.get("jail", 0.0) > 0.0:
			s.jail -= dt
			s.lift = 0.0
			e.pos = s.pos
			e.hover = lerpf(e.hover, 0.4 + 0.08 * sin(world.time * 3.0), 1.0 - exp(-9.0 * dt))
			e.root().position = e.at()
		elif s.has("thin"):      # 水球破了，掉回地上
			s.erase("thin")
			if not e.flying:
				e.hover = 0.0
			if e.state == "stun":
				e.t = NAT.get(e.kind, 2.0) - 0.6
		if s.get("bind", 0.0) > 0.0 or s.get("press", 0.0) > 0.0:      # 武器被壓住，拖到哪裡就在哪裡
			e.pos = s.pos
		if s.get("ice", 0.0) > 0.0:
			s.ice -= dt
			e.pos = s.pos
			_puff(e, dt * 8.0, Color(0.8, 0.95, 1.0), -0.3)
		elif s.get("root", 0.0) > 0.0:
			s.root -= dt
			e.pos = s.pos
			_puff(e, dt * 10.0, Color(0.5, 0.95, 0.45), 0.9)
		elif s.get("slow", 0.0) > 0.0:
			s.slow -= dt
			e.pos = s.pos.lerp(e.pos, 0.45)
			if e.state != "stun":
				e.t -= dt * 0.45
			_puff(e, dt * 8.0, Color(0.55, 0.7, 1.0), -0.4)
		if s.get("shock", 0.0) > 0.0:      # 動作一頓一頓的
			e.pos = s.pos.lerp(e.pos, 0.75)
			if e.state != "stun":
				e.t -= dt * 0.25
			if randf() < dt * 9.0:
				var c: Vector3 = e.at() + Vector3(randf_range(-1, 1) * e.radius, randf() * e.height, randf_range(-1, 1) * e.radius)
				world.fxs.bolt(c, c + Vector3(randf_range(-0.5, 0.5), randf_range(-0.4, 0.4), randf_range(-0.5, 0.5)))
		if s.get("wet", 0.0) > 0.0:
			_puff(e, dt * 12.0, Color(0.45, 0.75, 1.0), -1.6)
		if s.get("rile", 0.0) > 0.0 and e.state != "stun":      # 氣昏了頭，動作快兩成半
			e.t += dt * 0.25
			e.cd -= dt * 0.25
			_puff(e, dt * 7.0, Color(1.0, 0.35, 0.25), 1.2)
		for k in ["crack", "mark", "blind", "wet", "shock", "deep", "bind", "press", "maim", "taunt", "rile"]:
			if s.get(k, 0.0) > 0.0:
				s[k] -= dt
		if s.get("blind", 0.0) > 0.0:
			_puff(e, dt * 7.0, Color(0.78, 0.68, 0.48), -0.6)
		if s.get("crack", 0.0) > 0.0:
			_puff(e, dt * 5.0, Color(1.0, 0.75, 0.4), -0.8)
		var hot: bool = s.get("burn", 0.0) > 0.0
		var cut: bool = s.get("bleed", 0.0) > 0.0
		if hot or cut:
			s.tick -= dt
			if hot:
				s.burn -= dt
				_puff(e, dt * 26.0, Color(1.0, randf_range(0.4, 0.8), 0.2), 1.8)
			if cut:
				s.bleed -= dt
				if randf() < dt * 7.0:
					world.fx.blood(e.at() + Vector3(0, e.height * 0.5, 0), 1, Vector2.ZERO)
			if s.tick <= 0.0:
				s.tick += DOT
				e.drain(maxi(1, roundi(s.dot * DOT * (2.0 if hot and cut else 1.0))), s.by, "y" if hot else "r")
		else:
			s.dot = 0.0
		_bake(e, s, dt)
	world.fxs.grapples.post(dt)

## 連續燒了幾秒。學了焚身的，燒滿五秒甲也軟了；別人房間裡的敵人由放火的那一邊自己算
func _bake(e, s: Dictionary, dt: float) -> void:
	if s.get("burn", 0.0) <= 0.0:
		s.heat = 0.0
		s.baked = false
		return
	s.heat = s.get("heat", 0.0) + dt
	if s.heat < HOT or s.get("baked", false) or s.by == null or s.by.remote or s.by.perk("heatcrack") <= 0.0:
		return
	s.baked = true
	s.by.hurt(e, {"dmg": 1.0, "crack": 6.0, "soft": true, "el": "fire"}, Vector2.ZERO, s.by.moonlight(["fire"]), true)

func _puff(e, chance: float, col: Color, up: float) -> void:
	if randf() < chance:
		world.fx.add(e.at() + Vector3(randf_range(-0.5, 0.5) * e.radius * 1.6, randf() * e.height, randf_range(-0.5, 0.5) * e.radius * 1.6), Vector3(0, up, 0), randf_range(0.06, 0.12), 0.5, col, 0.0, 0.4)
