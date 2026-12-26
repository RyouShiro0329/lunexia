class_name Bows
extends RefCounted
## 弓的招式留在場上的東西，與箭打中那一刻才算得出來的加成。
##   quills 插在敵人身上的箭：補箭靠它
##   caught 被夾住、網住的敵人 {fresh 還沒挨到第一箭（被動 trapsure）, jaw 夾子多大, net 是不是網, big 大型的正在掙扎}
##   spent  用掉的捕獸夾：狩獵時刻把它們重新裝好
##   pegs、cords 引線：打下去的樁、拉好的線 {uses 能用幾次, range 線旁幾公尺內的夾子一起炸, blaze 火索：整條線炸開的命中欄位, noose 活結：拖到線中間再定住幾秒}
##   sears  貫日覺醒：箭飛過的路線，gap 秒燙一次
##   camps  凝神站定的地方：離開就散
##   later  晚一點才補上的狀態（先拖過來，再釘住）
## 弱點：破甲、站不穩（暈眩、露出破綻）的敵人，或是從背後打中的。
## 別人放的只畫出來，傷害由他自己算。

const STAY := 12.0               ## 箭插在身上幾秒
const MOST := 12                 ## 一隻身上最多插幾支
const FULL := 160                ## 整個場上最多畫幾支插著的箭
const KEEP := 40.0               ## 用掉的夾子，幾秒內還裝得回去
const TUG := 0.5                 ## 大型敵人掙扎一下幾秒，三下就掙脫
const JAW := 0.7                 ## 平常的捕獸夾半徑幾公尺
const CORDS := 2                 ## 一個人同時最多拉幾條線
const GAZES := ["focus", "focus2", "stroll", "stroll2", "onebreath"]
const HOT := [Color(1.0, 0.42, 0.12), Color(1.0, 0.94, 0.80)]
const ROPE := Color(0.95, 0.86, 0.62)

var fx: ArtFx
var quills: Array = []
var caught: Array = []
var spent: Array = []
var pegs: Array = []
var cords: Array = []
var sears: Array = []
var camps: Array = []
var later: Array = []

func _init(f: ArtFx) -> void:
	fx = f

func clear() -> void:
	for l in [quills, caught, spent, pegs, cords, sears, camps, later]:
		l.clear()

func step(dt: float) -> void:
	for q in [[quills, _quill], [caught, _caught], [spent, _spent], [pegs, _peg], [cords, _cord], [sears, _sear], [camps, _camp], [later, _later]]:
		for i in range(q[0].size() - 1, -1, -1):
			var o: Dictionary = q[0][i]
			o.t += dt
			if not q[1].call(o, dt):
				q[0].remove_at(i)

# ---------- 箭打中的那一刻 ----------
## 打在弱點上嗎。d 是箭飛的方向
func weak(e, d: Vector2) -> bool:
	return e.stun_state() or fx.world.ails.has(e, "crack") or d.dot(e.facing()) > 0.2

## 箭打中 e 之前：回傳這一下真正的命中欄位。nth 是這支箭先前已經穿過幾隻
func prick(by, c: Dictionary, h: Dictionary, e, d: Vector2, nth: int = 0) -> Dictionary:
	var q := h.duplicate()
	var k: float = 1.0 + h.get("swell", 0.0) * nth
	if h.has("brow") and -d.dot(e.facing()) >= h.brow:      # 正面對著臉，才射得到眼睛
		q.merge(h.eyeshot, true)
		if h.brow > -1.0:
			fx.world.say(e.at() + Vector3(0, e.height + 0.8, 0), "射中眼睛", "y")
	if h.has("nigh"):
		k *= _nigh(by, c, e, h.nigh, q)
	if h.has("wedge"):
		k *= _wedge(by, c, e, h, q)
	if h.has("net") and c.tags.has("trap"):
		q.root = _tie(e, h.get("root", 0.0))
	if h.has("reelin"):
		var pull: float = 0.0 if e.boss else clampf(by.pos.distance_to(e.pos) - e.radius - 1.2, 0.0, h.reelin.d)
		q.knock = -pull * _tow(e) - (2.0 if pull > 0.0 else 0.0)      # 多 2 抵掉箭本身的衝力
		if pull > 0.0:
			q.erase("slow")      # 變慢會讓牠拖不動，等拖到了再補
		later.append({"by": by, "c": c, "e": e, "h": {"dmg": 0.0, "root": h.reelin.root, "slow": h.get("slow", 0.0)}, "t": -0.6})
	if by.remote:
		return q
	if h.get("dmg", 0.0) > 0.0 and not c.get("echo", false):
		if weak(e, d):
			_soft_spot(by, c, h, q)
		if by.pos.distance_to(e.pos) - e.radius > 15.0 and by.perk("yardst") > 0.0 and not c.get("yarded", false):
			c.yarded = true
			by.st = minf(by.profile.max_st(), by.st + by.perk("yardst"))
		k *= _first(by, c, e, q)
	q.dmg = h.get("dmg", 0.0) * k
	return q

## 打中弱點
func _soft_spot(by, c: Dictionary, h: Dictionary, q: Dictionary) -> void:
	if h.get("vital", false):
		q.sure = true
	if h.has("brisk") and not c.get("brisked", false) and by.cds.has(c.get("id", "")):
		c.brisked = true
		by.cds[c.id][0] = maxf(0.0, by.cds[c.id][0] - h.brisk)
	if by.perk("weakdraw") > 0.0:
		by.buffs.quick = 5.0
	if by.perk("weakst") > 0.0 and not c.get("weakened", false):      # 每次出手只算一次
		c.weakened = true
		by.st = minf(by.profile.max_st(), by.st + by.perk("weakst"))

## 近射：愈近愈痛
func _nigh(by, c: Dictionary, e, n: Dictionary, q: Dictionary) -> float:
	var u: float = 1.0 - clampf((by.pos.distance_to(e.pos) - e.radius - n.from) / (n.to - n.from), 0.0, 1.0)
	if u <= 0.0:
		return 1.0
	if n.has("knock"):
		q.knock = n.knock * (0.5 + 0.5 * u)
	if n.has("stun") and u >= 1.0:
		q.stun = n.stun
	if not by.remote:
		if n.get("rebuke", false) and by.acting(e):
			q.sure = true
		if n.has("gain") and not c.get("gained", false):
			c.gained = true
			by.st = minf(by.profile.max_st(), by.st + n.gain)
	return lerpf(1.0, n.k, u)

## 補箭：把插著的箭打得更深。回傳多痛幾倍
func _wedge(by, c: Dictionary, e, h: Dictionary, q: Dictionary) -> float:
	var w: Dictionary = h.wedge
	var l: Array = quills.filter(func(o): return o.by == by and o.e == e)
	var n := mini(l.size(), int(w.most))
	if n == 0:
		return 1.0
	for o in l:
		fx.glint(o.p, 0.7, ArtFx.EL.gold[1])
	if not w.get("keep", false):
		quills = quills.filter(func(o): return not l.has(o))
	if w.has("bleed"):
		q.bleed = w.bleed
	Sfx.at("arrow_hit", e.at(), 0.7)
	if w.has("burst"):      # 裂開的箭桿飛向四周
		var mid: Vector3 = e.at() + Vector3(0, e.height * 0.5, 0)
		fx.spray(mid, 6 + 3 * n, 5.0, ArtFx.EL.steel)
		fx.world.fx.shock(Forest.ground(e.pos.x, e.pos.y), w.burst, ArtFx.vec(ArtFx.EL.steel[0]))
		for e2 in fx.world.enemies:
			if e2 != e and e2.alive() and absf(e2.y - e.y) < 3.0 and e2.pos.distance_to(e.pos) < w.burst + e2.radius:
				by.hurt(e2, {"dmg": h.dmg * w.more * n, "el": "steel"}, _way(e2.pos - e.pos), c, true)
	return 1.0 + w.more * n

## 困獸：被困住的敵人挨到的第一箭
func _first(by, c: Dictionary, e, q: Dictionary) -> float:
	var new := false
	for o in caught:
		if o.by == by and o.e == e and o.fresh:
			o.fresh = false
			new = true
	if not new or randf() * 100.0 >= by.perk("trapsure"):
		return 1.0
	q.sure = true
	var base: float = 1.5 + by.perks("critd", c.tags) / 100.0
	return (base + by.perk("trapcrit") / 100.0) / base

## 要把 e 拖動一公尺，推力要多大：推力每秒剩 e^-8，走的距離是八分之一；緩慢中的只走得動四成五
func _tow(e) -> float:
	return 8.0 / (0.45 if fx.world.ails.has(e, "slow") else 1.0)

func _way(v: Vector2) -> Vector2:
	return v.normalized() if v.length() > 0.05 else Vector2.DOWN

# ---------- 插著的箭 ----------
## 箭留在 e 身上。會炸開的、綁著網的不留
func lodge(by, e, p: Vector3, d: Vector3, h: Dictionary) -> void:
	if not e.alive() or h.has("boom") or h.has("net") and h.get("blunt", false):
		return
	var own: Array = quills.filter(func(o): return o.by == by and o.e == e)
	if own.size() >= MOST:
		quills.erase(own[0])
	elif quills.size() >= FULL:
		quills.remove_at(0)
	var off: Vector3 = p - e.at()
	var flat := Vector2(off.x, off.z).limit_length(e.radius * 0.75)
	off = Vector3(flat.x, clampf(off.y, e.height * 0.2, e.height * 0.95), flat.y)
	quills.append({"by": by, "e": e, "t": 0.0, "T": STAY + _longer(by), "off": off, "d": d.normalized(), "a": e.facing().angle(), "p": p})

func _longer(by) -> float:
	return 8.0 if not by.remote and Arts.tier(by.profile.growth.level("b-refit")) >= 2 else 0.0

## e 身上插著幾支 by 的箭
func stuck(by, e) -> int:
	return quills.reduce(func(n, o): return n + int(o.by == by and o.e == e), 0)

func _quill(o: Dictionary, _dt: float) -> bool:
	if o.t > o.T or not o.e.alive() or not fx.world.players.has(o.by):
		return false
	var turn := Basis(Vector3.UP, o.a - o.e.facing().angle())      # 跟著牠轉身
	var d: Vector3 = turn * o.d
	o.p = o.e.at() + turn * o.off
	fx.put("arrow", Transform3D(Basis.looking_at(-d, Vector3.UP if absf(d.y) < 0.98 else Vector3.RIGHT), o.p - d * 0.28))      # 模型的尖端朝 +z，留一截箭桿在外面
	return true

# ---------- 被困住的 ----------
## 困得住幾秒：大型的（頭目另外算）掙扎三下就掙脫
func _tie(e, secs: float) -> float:
	return minf(secs, TUG * 3.0) if e.radius >= Hero.BIG and not e.boss else secs

func _hold(by, c: Dictionary, e, secs: float, more: Dictionary) -> void:
	if e.alive():
		caught.append({"by": by, "c": c, "e": e, "t": 0.0, "T": secs, "fresh": true, "big": more.get("net", false) and e.radius >= Hero.BIG and not e.boss}.merged(more, true))

func _caught(o: Dictionary, _dt: float) -> bool:
	var e = o.e
	if o.t > o.T or not e.alive():
		return false
	var g := Forest.ground(e.pos.x, e.pos.y)
	if o.has("jaw"):
		if not e.boss:
			_jaw(g, o.jaw, 1.0)
		return true
	var tug: float = absf(sin(o.t * PI / TUG)) if o.big else 0.0
	if o.big and int(o.t / TUG) > o.get("tugs", 0):
		o.tugs = int(o.t / TUG)
		fx.world.fx.dust(e.pos.x, e.pos.y, 5, 0.4)
		Sfx.at("tick", g, 0.6)
		if o.tugs >= 3:
			fx.world.say(e.at() + Vector3(0, e.height + 0.8, 0), "掙脫", "d")
			return false
	var r: float = e.radius * (1.25 + 0.25 * tug)
	var top: Vector3 = e.at() + Vector3(0, e.height + 0.1 + 0.2 * tug, 0)
	var ring := PackedVector3Array()
	for k in 10:
		var a := k * TAU / 10.0
		var q := g + Vector3(cos(a), 0, sin(a)) * r + Vector3(0, 0.05, 0)
		var m := top.lerp(q, 0.55) + Vector3(cos(a), 0.3, sin(a)) * r * 0.35
		ring.append(m)
		fx.gm.line(q, m, 0.018, ROPE, 0.9)
		fx.gm.line(m, top, 0.018, ROPE, 0.9)
	for k in 10:
		fx.gm.line(ring[k], ring[(k + 1) % 10], 0.018, ROPE, 0.9)
	return true

## 網子張開：罩住 p 四周。hit 是網本身先打中的那一隻，牠已經中過箭了；all 是罩到的都吃到傷害（撒網）
func unfurl(by, c: Dictionary, p: Vector2, h: Dictionary, hit = null, all: bool = false) -> void:
	var trap: bool = c.tags.has("trap")
	fx.field(by, c, p, {"r": h.net, "T": 0.7, "el": "steel", "web": true})
	Sfx.at("rope", Forest.ground(p.x, p.y), 0.8, 0.0)
	fx.world.fx.dust(p.x, p.y, 8, 0.5)
	var g := Forest.height(p.x, p.y)
	for e in fx.world.enemies:
		if not e.alive() or absf(e.y - g) > 3.0 or e.pos.distance_to(p) > h.net + e.radius:
			continue
		if e != hit:
			var q := {"dmg": h.dmg if all else 0.0, "blunt": true}
			for k in ["slow", "bleed", "crack"]:
				if h.has(k):
					q[k] = h[k]
			q.root = _tie(e, h.get("root", 0.0)) if trap else h.get("root", 0.0)
			by.hurt(e, q, _way(e.pos - p), c, true, not all)
		if trap:
			_hold(by, c, e, h.get("slow", 4.0) if e.boss else h.get("root", 4.0), {"net": true})

# ---------- 捕獸夾 ----------
## 一圈鐵齒：k 是 0 張開、1 合起來
func _jaw(g: Vector3, s: float, k: float) -> void:
	for i in 8:
		var a := i * TAU / 8.0 + 0.2
		var d := Vector3(cos(a), 0, sin(a))
		var q: Vector3 = g + d * 0.42 * s * (1.0 - 0.35 * k) + Vector3(0, 0.05, 0)
		var a2 := a + TAU / 8.0
		fx.gm.spindle(q, q + (d * lerpf(0.10, -0.16, k) + Vector3(0, 0.30, 0)) * s, 0.05 * s, Color(0.72, 0.74, 0.76), 1.0)
		fx.gm.flat(q, g + Vector3(cos(a2), 0, sin(a2)) * 0.42 * s * (1.0 - 0.35 * k) + Vector3(0, 0.05, 0), 0.035 * s, Color(0.42, 0.40, 0.38), 1.0)

## 一個夾子這一格的樣子。回傳 true 是用掉了
func jaw(o: Dictionary, g: Vector3) -> bool:
	var h: Dictionary = o.h
	if o.has("lit"):      # 被火引到了
		if o.t < o.lit:
			return false
		_use(o)
		fx.boom(o.by, o.c, g, {"r": 2.2 * maxf(1.0, 0.75 * h.r / JAW), "dmg": h.dmg * 1.3 * o.rig, "rigged": o.rig, "stun": 1.0, "knock": 3.0, "heavy": true, "burn": 2.0, "el": "fire"})
		return true
	_jaw(g, h.r / JAW, 0.0)
	var on = null
	for e in fx.world.enemies:      # 一個夾子只夾一隻：最近的那隻
		if e.alive() and not e.flying and absf(e.y - g.y) < 1.5 and e.pos.distance_to(o.p) < e.radius + h.r and (on == null or e.pos.distance_to(o.p) - e.radius < on.pos.distance_to(o.p) - on.radius):
			on = e
	if on == null:
		return false
	Sfx.at("trap", g, 1.1, 3.0)
	fx.spray(g + Vector3(0, 0.3, 0), 8, 3.0, ArtFx.EL.steel)
	_use(o)
	o.by.hurt(on, h, _way(on.pos - o.p), o.c, true)
	fx.knives.tripped(o.by, on, o)
	_hold(o.by, o.c, on, h.get("root", 3.0), {"jaw": h.r / JAW})
	fx.world.say(on.at() + Vector3(0, on.height + 0.8, 0), "夾住", "y")
	return true

func _use(o: Dictionary) -> void:
	var own: Array = spent.filter(func(q): return q.by == o.by)
	if own.size() >= 6:
		spent.erase(own[0])
	spent.append({"by": o.by, "c": o.c, "p": o.p, "d": o.d, "h": o.h, "t": 0.0})

func _spent(o: Dictionary, _dt: float) -> bool:
	return o.t < KEEP and fx.world.players.has(o.by)

## 火碰到自己的夾子：過一下就跟著炸，一個引一個。k 是威力乘多少
func blast(by, p: Vector2, r: float, k: float = 1.0) -> void:
	for o in fx._l.trap:
		if o.p.distance_to(p) < r + 0.5:
			_light(by, o, 0.12, k)

func _light(by, o: Dictionary, wait: float, k: float) -> void:
	if o.by == by and o.h.get("what", "rope") == "jaw" and not o.has("lit"):
		o.lit = o.t + wait
		o.rig = k

## 狩獵時刻：用掉的夾子重新裝好。覺醒（big）連還沒被踩到的一起變大
func rearm(by, big: float = 1.0, k: float = 1.0) -> int:
	var out: Array = fx._l.trap.filter(func(o): return o.by == by and o.h.get("what", "rope") == "jaw")
	for o in out:
		o.h = _grown(o.h, big, k)
	var own: Array = spent.filter(func(o): return o.by == by)
	spent = spent.filter(func(o): return o.by != by)
	own.reverse()      # 最近用掉的先裝
	var n := 0
	for o in own:
		if out.size() + n < int(o.h.get("cap", 4)):
			n += 1
			fx.trap(by, o.c, o.p, o.d, _grown(o.h, big, k))
			fx.world.fx.dust(o.p.x, o.p.y, 6, 0.4)
			Sfx.at("trap", Forest.ground(o.p.x, o.p.y), 0.8, -5.0)
	return n

func _grown(h: Dictionary, big: float, k: float) -> Dictionary:
	return h if big <= 1.0 or h.get("grown", false) else h.merged({"r": h.r * big, "dmg": h.dmg * k, "grown": true}, true)

# ---------- 引線 ----------
func peg(by, o: Dictionary) -> void:
	pegs = pegs.filter(func(q): return q.by != by)
	pegs.append({"by": by, "p": by.pos, "T": o.T, "len": o.len, "t": 0.0})

## 從樁拉到現在站的地方。沒有樁就是 false
func string(by, c: Dictionary, h: Dictionary) -> bool:
	var i := pegs.find_custom(func(q): return q.by == by)
	if i < 0:
		return false
	var q: Dictionary = pegs[i]
	pegs.remove_at(i)
	var own: Array = cords.filter(func(o): return o.by == by)
	if own.size() >= CORDS:
		cords.erase(own[0])
	cords.append({"by": by, "c": c, "h": h, "a": q.p, "b": q.p + (by.pos - q.p).limit_length(q.len), "t": 0.0, "used": 0, "got": {}})
	return true

func _peg(o: Dictionary, _dt: float) -> bool:
	if o.t > o.T or not fx.world.players.has(o.by):
		return false
	var v: Vector2 = o.by.pos - o.p
	_line(o.p, o.p + v.limit_length(o.len), ROPE if v.length() <= o.len else Color(0.9, 0.35, 0.25), 0.6)      # 變紅是超過長度，線只拉得到這裡
	return true

func _line(a: Vector2, b: Vector2, col: Color, k: float) -> void:
	for p in [a, b]:
		var g := Forest.ground(p.x, p.y)
		fx.gm.line(g, g + Vector3(0, 0.45, 0), 0.05, Color(0.62, 0.46, 0.28), 1.0)
	var n := maxi(1, ceili(a.distance_to(b) / 1.5))
	var was := Forest.ground(a.x, a.y) + Vector3(0, 0.32, 0)
	for i in n:      # 跟著地面起伏
		var p := a.lerp(b, (i + 1.0) / n)
		var now := Forest.ground(p.x, p.y) + Vector3(0, 0.32, 0)
		fx.gm.line(was, now, 0.022, col, k)
		was = now

func _cord(o: Dictionary, _dt: float) -> bool:
	if o.t > o.h.T or not fx.world.players.has(o.by):
		return false
	_line(o.a, o.b, HOT[0] if o.h.has("blaze") else ROPE, 1.0)
	for e in fx.world.enemies:
		if not e.alive() or e.flying or o.t < o.got.get(e, -9.0) + 2.0:
			continue
		var q := Geometry2D.get_closest_point_to_segment(e.pos, o.a, o.b)
		if q.distance_to(e.pos) < e.radius + 0.2 and absf(e.y - Forest.height(q.x, q.y)) < 1.5:
			o.got[e] = o.t
			_trip(o, e, q)
			o.used += 1
			if o.used >= int(o.h.uses):
				return false
	return true

## 敵人碰到線
func _trip(o: Dictionary, e, q: Vector2) -> void:
	var h: Dictionary = o.h
	Sfx.at("xbow_lock", Forest.ground(q.x, q.y), 1.2)
	fx.world.say(e.at() + Vector3(0, e.height + 0.8, 0), "絆到", "y")
	o.by.hurt(e, h, _way(e.pos - q), o.c, false)
	fx.knives.tripped(o.by, e, {"c": o.c})
	if h.range > 0.0:
		for w in fx._l.trap:      # 線旁的夾子從碰到的地方往兩頭炸
			if Geometry2D.get_closest_point_to_segment(w.p, o.a, o.b).distance_to(w.p) < h.range:
				_light(o.by, w, 0.10 + 0.04 * w.p.distance_to(q), 1.0)
	if h.has("blaze"):
		_blaze(o)
	if h.has("noose"):      # 活結：拖到線的正中間，再定住
		var v: Vector2 = (o.a + o.b) / 2.0 - e.pos
		if not e.boss:
			o.by.hurt(e, {"dmg": 0.0, "knock": v.length() * _tow(e)}, _way(v), o.c, false, true)
		later.append({"by": o.by, "c": o.c, "e": e, "h": {"dmg": 0.0, "root": h.noose, "slow": h.noose}, "t": -0.6})
		_hold(o.by, o.c, e, h.noose + 0.6, {"net": true, "big": false})

## 火索：沿著整條線炸開
func _blaze(o: Dictionary) -> void:
	var z: Dictionary = o.h.blaze
	var n := maxi(1, ceili(o.a.distance_to(o.b) / 1.8))
	for i in n + 1:
		var p: Vector2 = o.a.lerp(o.b, float(i) / n)
		fx.world.fx.flare.explode(Forest.ground(p.x, p.y), z.r * 0.8)
		fx.knives.kindle(p, z.r)
	Sfx.at("fire_burst", Forest.ground(o.b.x, o.b.y), 0.9, -2.0)
	o.by.quake(0.5)
	for e in fx.world.enemies:
		var q := Geometry2D.get_closest_point_to_segment(e.pos, o.a, o.b)
		if e.alive() and q.distance_to(e.pos) < z.r + e.radius and absf(e.y - Forest.height(q.x, q.y)) < 3.0:
			o.by.hurt(e, z, _way(e.pos - q), o.c, true)
	if not o.by.remote and o.by.alive() and Geometry2D.get_closest_point_to_segment(o.by.pos, o.a, o.b).distance_to(o.by.pos) < z.r:
		o.by.scald(o.by.profile.max_hp() * 0.12)

# ---------- 貫日 ----------
func sear(by, c: Dictionary, a: Vector3, d: Vector2, h: Dictionary) -> void:
	sears.append({"by": by, "c": c, "a": a, "b": a + Vector3(d.x, 0, d.y) * h.d, "h": h, "t": 0.0, "next": h.gap})

func _sear(o: Dictionary, _dt: float) -> bool:
	var h: Dictionary = o.h
	if o.t > h.T + 0.01:
		return false
	var k: float = 1.0 - smoothstep(0.6, 1.0, o.t / h.T)
	fx.gm.line(o.a, o.b, h.w * 0.30, HOT[0], 0.5 * k)
	fx.gm.line(o.a, o.b, h.w * 0.12, HOT[1], 1.0 * k)
	if randf() < 0.6:
		fx.spray(o.a.lerp(o.b, randf()), 1, 1.0, HOT, 1.0)
	if o.t >= o.next:
		o.next += h.gap
		var a := Vector2(o.a.x, o.a.z)
		var b := Vector2(o.b.x, o.b.z)
		for e in fx.world.enemies:
			var q := Geometry2D.get_closest_point_to_segment(e.pos, a, b)
			if e.alive() and q.distance_to(e.pos) < h.w + e.radius and absf(e.y + e.hover * 0.5 - o.a.y + 1.0) < 3.0:
				o.by.hurt(e, h, _way(e.pos - q), o.c, true, true)
	return true

# ---------- 凝神 ----------
## 在這裡站定：離開 r 公尺就散
func settle(by, k: String, r: float) -> void:
	camps = camps.filter(func(o): return o.by != by)
	if r > 0.0:
		camps.append({"by": by, "k": k, "p": by.pos, "r": r, "t": 0.0, "pts": fx._pts(by.pos, r, 24)})

func _camp(o: Dictionary, _dt: float) -> bool:
	if not o.by.buffs.has(o.k) or not o.by.alive():
		return false
	if o.by.pos.distance_to(o.p) > o.r:
		if not o.by.remote:
			o.by.buffs.erase(o.k)
			o.by._say("氣散了", "d")
		return false
	fx.gm.hoop(o.pts, Forest.ground(o.p.x, o.p.y), 0.05, ArtFx.EL.gold[1], 0.55 * smoothstep(0.0, 0.3, o.t))
	return true

func _later(o: Dictionary, _dt: float) -> bool:
	if o.t < 0.0:
		return true
	if o.e.alive():
		o.by.hurt(o.e, o.h, Vector2.ZERO, o.c, true, true)
	return false

# ---------- 離弦之前 ----------
## 人在動的時候射出去的箭：amble 是剩下幾成威力，被動 amble 補回來、amblex 反而更重
func aimed(p, o: Dictionary) -> Dictionary:
	if p.remote or p.vnow.length() < 1.0 and p.on_ground:
		return o
	var k: float = lerpf(o.get("amble", 1.0), 1.0, minf(1.0, p.perk("amble") / 100.0)) * (1.0 + p.perk("amblex") / 100.0)
	return o.merged({"dmg": o.get("dmg", 0.0) * k}, true) if k != 1.0 else o
