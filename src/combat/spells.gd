class_name Spells
extends RefCounted
## 法杖的法術留在場上的東西。
##   bolts  要劈下來的雷 {delay 幾秒後, r, follow 跟著目標走, field 劈過的地面, 命中欄位}
##   storms 雷雨 {n 幾道, most 同一隻最多中幾道, T 幾秒內落完, r, aim 對準敵人的機率, hit_r, show 那些雷只有樣子, last 最後匯成一道的命中欄位}
##   ices   凍在地上的敵人：化開時 shatter 是冰塊碎掉的傷害
##   jails  水牢 {T, choke 每半秒嗆多少, pop 水球破掉的命中欄位}
##   groves 石林 {n 幾根, r, T 幾秒後往內倒, fence 圍住自己不讓人進來, fall 倒下的命中欄位, spill 碎石再砸一圈}
##   pulls  整圈往內塌 {r, to 拖到離中心多近, 命中欄位}
##   peaks  從地面抬起來的山 {r, 命中欄位}
##   links  順著水、順著麻痺跳到別隻身上的傷害
## 別人放的只畫出來，傷害由他自己算（by.hurt 會擋掉）。

const CLOUD := Color(0.20, 0.23, 0.30, 0.55)
const SKY := 8.5                 ## 雲多高
const CHOKE := 0.5               ## 水牢裡幾秒嗆一次

var fx: ArtFx
var bolts: Array = []
var storms: Array = []
var ices: Array = []
var jails: Array = []
var groves: Array = []
var pulls: Array = []
var peaks: Array = []
var links: Array = []

func _init(f: ArtFx) -> void:
	fx = f

func clear() -> void:
	for l in [bolts, storms, ices, jails, groves, pulls, peaks, links]:
		l.clear()

func step(dt: float) -> void:
	for q in [[bolts, _bolt], [storms, _storm], [ices, _ice], [jails, _jail], [groves, _grove], [pulls, _pull], [peaks, _peak], [links, _link]]:
		for i in range(q[0].size() - 1, -1, -1):
			var o: Dictionary = q[0][i]
			o.t += dt
			if not q[1].call(o, dt):
				q[0].remove_at(i)

## 以 p 為中心半徑 r 內的敵人。土石打不到天上的
func _in(p: Vector2, r: float, air: bool = true) -> Array:
	var g := Forest.height(p.x, p.y)
	return fx.world.enemies.filter(func(e): return e.alive() and (air or not e.flying) and absf(e.y - g) < 3.5 and e.pos.distance_to(p) < r + e.radius)

func _away(e, p: Vector2, by) -> Vector2:
	return (e.pos - p).normalized() if e.pos.distance_to(p) > 0.05 else by.dir

func _hit(o: Dictionary, p: Vector2, h: Dictionary, air: bool = true, inward: bool = false) -> void:
	for e in _in(p, h.r, air):
		o.by.hurt(e, h, _away(e, p, o.by) * (-1.0 if inward else 1.0), o.c, true)

# ---------- 雷 ----------
func thunder(by, c: Dictionary, h: Dictionary) -> void:
	var n: int = h.get("n", 1)
	var e = by.foe(ArtEvents.RAY) if h.get("at", "foe") == "foe" else null
	var p := ArtEvents.spot(by, h.get("at", "foe"), h.get("f", 4.0))
	for i in n:
		bolts.append({"by": by, "c": c, "h": h, "t": -i * h.get("gap", 0.2), "p": p + by.dir * i * h.get("step", 2.5), "e": e if h.get("follow", false) else null})

func _bolt(o: Dictionary, dt: float) -> bool:
	var h: Dictionary = o.h
	if o.e != null and is_instance_valid(o.e) and o.e.alive():
		o.p = o.e.pos
	var g := Forest.ground(o.p.x, o.p.y)
	var u := clampf(o.t / h.delay, 0.0, 1.0)
	_cloud(o.p, h.r * 1.2, 0.0, dt * 26.0)
	if o.t < h.delay:
		fx.gm.hoop(fx._pts(o.p, h.r * (1.6 - 0.6 * u), 20), g, 0.07, ArtFx.EL.bolt[0], 0.3 + 0.6 * u)
		if randf() < dt * 14.0 * u:      # 雲裡先滾幾道小的
			var q: Vector3 = g + Vector3(randf_range(-1, 1) * h.r, SKY * 0.8, randf_range(-1, 1) * h.r)
			fx.bolt(q, q + Vector3(randf_range(-1.4, 1.4), randf_range(-0.6, 0.3), randf_range(-1.4, 1.4)))
		return true
	_strike(o, o.p, h)
	return false

## 劈下來的那一下。k 是多粗
func _strike(o: Dictionary, p: Vector2, h: Dictionary, k: float = 1.0) -> void:
	var g := Forest.ground(p.x, p.y)
	var top := g + Vector3(randf_range(-1.0, 1.0), SKY, randf_range(-1.0, 1.0))
	for i in 2 + int(k):
		fx.bolt(top, g + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)) * i, ArtFx.EL.bolt[mini(1, i)])
	if k > 1.0 or h.get("heavy", false) and h.r > 1.5:
		fx.beam(top, g, 0.35 * k, ArtFx.EL.bolt[1])
	fx.world.fx.shock(g, h.r, ArtFx.vec(ArtFx.EL.bolt[0]))
	fx.spray(g + Vector3(0, 0.2, 0), int(6 + 6 * k), 4.0 + k, ArtFx.EL.bolt, -7.0)
	Sfx.at("thunder", g, 0.85 if k > 1.0 else 1.15, 2.0 if k > 1.0 else -4.0)
	o.by.quake(0.2 * k + 0.1 * h.r)
	if h.get("show", false):
		return
	for e in _in(p, h.r):
		if h.has("most") and fx._shared(o, e, "storm"):      # 站著不動的大個子也不會每一道都中
			continue
		o.by.hurt(e, h, _away(e, p, o.by), o.c, true)
	if h.has("field"):
		fx.field(o.by, o.c, p, h.field)

func _cloud(p: Vector2, r: float, low: float, n: float) -> void:
	while randf() < n:
		n -= 1.0
		var q: Vector2 = p + Vector2.from_angle(randf() * TAU) * r * sqrt(randf())
		fx.world.fx.add(Vector3(q.x, Forest.height(q.x, q.y) + SKY - low + randf_range(-0.5, 0.5), q.y), Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6)), randf_range(0.6, 1.2), randf_range(0.7, 1.3), CLOUD, 0.0, 0.6, 0.5)

func storm(by, c: Dictionary, h: Dictionary) -> void:
	storms.append({"by": by, "c": c, "h": h, "t": 0.0, "p": ArtEvents.spot(by, h.get("at", "foe"), h.get("f", 6.0)), "next": 0.3, "left": h.n})

func _storm(o: Dictionary, dt: float) -> bool:
	var h: Dictionary = o.h
	_cloud(o.p, h.r, 0.0, dt * 70.0)
	fx.gm.hoop(fx._pts(o.p, h.r, 32), Forest.ground(o.p.x, o.p.y), 0.06, ArtFx.EL.bolt[0], 0.45)
	while o.left > 0 and o.t >= o.next:
		o.next += h.T / h.n
		o.left -= 1
		var at: Vector2 = o.p + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * h.r
		var l: Array = _in(o.p, h.r)
		if not l.is_empty() and randf() < h.aim:      # 先看準再劈，會動的敵人躲得開一部分
			at = l.pick_random().pos + Vector2.from_angle(randf() * TAU) * randf() * 0.8
		_strike(o, at, h.merged({"r": h.hit_r}, true))
	if o.left > 0:
		return true
	if h.has("last"):
		if o.t < h.T + 0.9:      # 全部的雷往一個地方收
			if not o.has("aim"):
				o.aim = _thick(o)
			var g := Forest.ground(o.aim.x, o.aim.y)
			var u := clampf((o.t - h.T) / 0.9, 0.0, 1.0)
			fx.gm.hoop(fx._pts(o.aim, lerpf(h.r, o.by.res(h.last).r if not o.by.remote else 4.2, u), 28), g, 0.16, ArtFx.EL.bolt[1], u)
			if randf() < dt * 30.0:
				var q: Vector2 = Vector2.from_angle(randf() * TAU) * h.r * (1.0 - u)
				fx.bolt(g + Vector3(q.x, SKY, q.y), g + Vector3(0, SKY * 0.9, 0))
			return true
		_strike(o, o.aim, h.last, 2.4)
		fx.world.rift.flash = maxf(fx.world.rift.flash, 0.6)
		o.by.quake(1.6)
	return false

## 敵人最多的地方
func _thick(o: Dictionary) -> Vector2:
	var best: Vector2 = o.p
	var most := 0.0
	for e in _in(o.p, o.h.r + 2.0):
		var n: float = _in(e.pos, o.h.last.r).size() + (0.5 if e.boss else 0.0)
		if n > most:
			most = n
			best = e.pos
	return best

# ---------- 冰 ----------
## 地面從中心往外結冰。濕透的敵人整隻凍住，沒濕的只變慢（見 Hero._reckon 的 freeze）
func frost(by, c: Dictionary, h: Dictionary) -> void:
	var p := ArtEvents.spot(by, h.get("at", "foe"), h.get("f", 5.0))
	var g := Forest.ground(p.x, p.y)
	fx.field(by, c, p, {"r": h.r, "T": maxf(1.0, h.get("freeze", 0.0)), "el": "ice"})
	fx.world.fx.shock(g, h.r, ArtFx.vec(ArtFx.EL.ice[0]))
	fx.spray(g + Vector3(0, 0.3, 0), 18, 4.0, ArtFx.EL.ice, -7.0)
	var n := int(5 + h.r * 2.0)
	fx.spikes(by, c, range(n).map(func(i): return [p + Vector2.from_angle(i * 2.4) * h.r * 0.9 * sqrt((i + 1.0) / n), i * 0.012, Vector2.ZERO]), {"show": true, "size": 0.55, "T": 0.7, "el": "ice"})
	Sfx.at("ice_form", g, 0.9, 2.0)
	by.quake(0.3)
	var l: Array = _in(p, h.r)
	for e in l:
		var wet: bool = fx.world.ails.has(e, "wet")
		by.hurt(e, h, _away(e, p, by), c, true)
		if wet and e.alive() and h.get("freeze", 0.0) > 0.0:
			ices.append({"by": by, "c": c, "h": h, "e": e, "t": 0.0, "T": h.freeze, "a": randf() * TAU})

func _ice(o: Dictionary, _dt: float) -> bool:
	var e = o.e
	if not is_instance_valid(e) or not e.alive() or not o.by.alive():
		return false
	var c: Vector3 = e.at()
	if o.t < o.T:
		for k in 6:      # 冰殼：一圈斜插的冰
			var an: float = o.a + k * TAU / 6.0
			var q: Vector3 = c + Vector3(cos(an), 0, sin(an)) * (e.radius + 0.12)
			fx.gm.spindle(q - Vector3(0, 0.2, 0), q + Vector3(-cos(an) * 0.25, e.height * (0.75 + 0.25 * sin(k * 2.7)), -sin(an) * 0.25), 0.17, ArtFx.EL.ice[k % 2], 0.75)
		return true
	fx.spray(c + Vector3(0, e.height * 0.5, 0), 14, 4.0, ArtFx.EL.ice, -9.0)
	Sfx.at("ice_break", c, 1.0, -1.0)
	if o.h.get("shatter", 0.0) > 0.0:
		o.by.hurt(e, {"dmg": o.h.shatter, "heavy": true, "el": "ice"}, _away(e, o.by.pos, o.by), o.c, true)
	return false

# ---------- 水牢 ----------
func jail(by, c: Dictionary, h: Dictionary) -> void:
	var e = by.foe(ArtEvents.RAY)
	if e == null:
		by._say("附近沒有敵人", "d")
		return
	var l := [e]
	for q in _in(e.pos, 5.0):
		if l.size() < h.get("n", 1) and q != e:
			l.append(q)
	for q in l:
		jails = jails.filter(func(o): return o.e != q)
		jails.append({"by": by, "c": c, "h": h, "e": q, "t": 0.0, "tick": CHOKE})
		by.hurt(q, h.merged({"slow": h.T + 1.0} if q.boss else {"jail": h.T, "thin": 1.0 if h.get("thin", false) else 0.0}, true), _away(q, by.pos, by), c, true)
		fx.spray(q.at() + Vector3(0, q.height * 0.5, 0), 14, 3.0, ArtFx.EL.water, -6.0)
		Sfx.at("bubble", q.at(), 0.9, 3.0)

func _jail(o: Dictionary, dt: float) -> bool:
	var h: Dictionary = o.h
	var e = o.e
	if not is_instance_valid(e) or not e.alive() or not o.by.alive():
		return false
	var c: Vector3 = e.at() + Vector3(0, e.height * 0.5, 0)
	if o.t >= h.T:
		fx.world.fx.splash(e.at(), 16)
		fx.world.fx.shock(Forest.ground(e.pos.x, e.pos.y), h.pop.r, ArtFx.vec(ArtFx.EL.water[0]))
		Sfx.at("water_burst", c, 1.0, 1.0)
		o.by.quake(0.4)
		if fx.world.ails.of.has(e):      # 先放出來再炸，不然自己的水牢會把這一下擋掉一半
			fx.world.ails.of[e].jail = 0.0
		_hit(o, e.pos, h.pop)
		return false
	var a := clampf(o.t / 0.2, 0.0, 1.0)
	var r: float = maxf(e.radius, e.height * 0.5) + (0.45 if not e.boss else 0.1)
	if not e.boss:
		fx.gm.orb(c, r, Color(ArtFx.EL.water[0], 0.5), ArtFx.EL.water[0].darkened(0.55), 0.42 * a)
	for k in 3:      # 水繞著球面轉
		var an: float = o.t * (2.0 + 0.5 * k) + k * 2.1
		var f := Vector3(cos(an), 0.5 * sin(an * 0.7 + k), sin(an)).normalized()
		fx.gm.arc(c, f, f.cross(Vector3.UP).normalized(), r, 0.07, 2.2, ArtFx.EL.water[1 if k == 1 else 0], a, 12)
	if randf() < dt * 14.0:
		fx.world.fx.add(c + Vector3(randf_range(-0.4, 0.4), -r * 0.6, randf_range(-0.4, 0.4)), Vector3(0, randf_range(0.8, 1.6), 0), randf_range(0.04, 0.09), 0.6, ArtFx.EL.water[1], 0.0, 0.0)
	if h.get("choke", 0.0) > 0.0:
		o.tick -= dt
		if o.tick <= 0.0:
			o.tick += CHOKE
			o.by.hurt(e, {"dmg": h.choke, "soft": true, "blunt": true, "inside": true, "el": "water"}, o.by.dir, o.c, true, true)
	return true

# ---------- 石林 ----------
func grove(by, c: Dictionary, h: Dictionary) -> void:
	var p := ArtEvents.spot(by, h.get("at", "foe"), h.get("f", 5.0))
	var l: Array = []
	for i in h.n:
		var d := Vector2.from_angle(by.dir.angle() + (i + 0.5) * TAU / h.n)
		var q: Vector2 = p + d * (h.r + 0.55)
		var k := fx._rock("spike")
		k.n.position = Forest.ground(q.x, q.y)
		l.append([k, d])
		fx.world.fx.dust(q.x, q.y, 6, 0.6)
	groves.append({"by": by, "c": c, "h": h, "t": 0.0, "p": p, "l": l, "met": [], "down": false})
	Sfx.at("rock_rise", Forest.ground(p.x, p.y), 0.8, 1.0)
	_hit({"by": by, "c": c}, p, h.merged({"r": h.r + 0.4}, true), false)

func _grove(o: Dictionary, dt: float) -> bool:
	var h: Dictionary = o.h
	var over: float = o.t - h.T
	var up := smoothstep(0.0, 0.14, o.t) * (1.0 - smoothstep(0.7, 1.1, over))
	var lean := lerpf(0.12, 1.25, smoothstep(0.0, 0.16, over))      # 先微微往內斜，時間到再一起倒下去
	for q in o.l:
		var d: Vector2 = q[1]
		q[0].t = 0.0
		q[0].n.basis = Basis(Vector3(-d.y, 0, d.x).normalized(), lean) * Basis(Vector3.UP, d.angle())
		q[0].n.scale = Vector3(1.15, maxf(0.05, 2.0 * up), 1.15)
	if h.get("fence", false) and over < 0.0:
		_fence(o, dt)
	if over >= 0.16 and not o.down:
		o.down = true
		var g := Forest.ground(o.p.x, o.p.y)
		fx.world.fx.shock(g, h.fall.r, ArtFx.vec(ArtFx.EL.earth[0]))
		fx.world.fx.dust(o.p.x, o.p.y, 18, 0.9)
		fx.spray(g + Vector3(0, 0.4, 0), 20, 5.0, ArtFx.EL.earth, -9.0)
		Sfx.at("rock_fall", g, 0.8, 2.0)
		o.by.quake(0.8)
		_hit(o, o.p, h.fall, false, not h.get("fence", false))
		if h.get("spill", false):
			fx.spikes(o.by, o.c, range(10).map(func(i):
				var d := Vector2.from_angle(i * TAU / 10.0)
				return [o.p + d * (h.fall.r + 0.6), 0.12 + 0.02 * (i % 3), d]), {"size": 0.9, "T": 0.6, "dmg": h.fall.dmg * 0.25, "most": 1, "blunt": true, "heavy": true, "el": "earth"})
	if over < 1.1:
		return true
	for q in o.l:
		fx._free_rock(q[0])
	return false

## 石陣：敵人擠不進來，衝過來的撞上石頭就暈
func _fence(o: Dictionary, _dt: float) -> void:
	for e in fx.world.enemies:
		var v: Vector2 = e.pos - o.p
		var lim: float = o.h.r + 0.55 + e.radius + 0.35
		if not e.alive() or e.flying or v.length() > lim or absf(e.y - Forest.height(o.p.x, o.p.y)) > 2.0:
			continue
		if e.state in ["charge", "leap"] and not o.met.has(e):
			o.met.append(e)
			o.by.hurt(e, {"dmg": 40.0, "blunt": true, "stun": 2.6, "heavy": true, "el": "earth"}, _away(e, o.p, o.by), o.c, true)
		if not e.boss and not e.ghost:
			fx._drag(e, o.p + _away(e, o.p, o.by) * lim)

# ---------- 往內塌、抬起來的山 ----------
func pull(by, c: Dictionary, h: Dictionary) -> void:
	pulls.append({"by": by, "c": c, "h": h, "t": 0.0, "p": ArtEvents.spot(by, h.get("at", "foe"), h.get("f", 5.0))})

func _pull(o: Dictionary, dt: float) -> bool:
	var h: Dictionary = o.h
	const LONG := 0.28
	var u := clampf(o.t / LONG, 0.0, 1.0)
	var g := Forest.ground(o.p.x, o.p.y)
	var col := ArtFx.el(h, "fire")
	for k in 18:
		var an := k * TAU / 18.0
		var q: Vector2 = o.p + Vector2.from_angle(an) * lerpf(h.r, h.to, u * u)
		var b := Forest.ground(q.x, q.y)
		fx.gm.tongue(b, b + Vector3(-cos(an) * 0.8, 2.2 + u, -sin(an) * 0.8), 0.7, col[1], col[0], 1.0)
	if o.t < LONG:
		for e in _in(o.p, h.r):
			var v: Vector2 = o.p - e.pos
			if not e.boss and not e.ghost and v.length() > h.to:
				fx._drag(e, e.pos + v.normalized() * minf(v.length() - h.to, h.r * dt / LONG))
		return true
	if h.get("el", "fire") == "fire":
		fx.world.fx.flare.explode(g, h.r * 0.7)
	else:
		fx.world.fx.shock(g, h.r * 0.6, ArtFx.vec(col[1]))
		fx.spray(g + Vector3(0, 1.0, 0), 34, 8.0, col, -4.0)
		Sfx.at(Tones.of(h.get("el", ""), "burst", "rock_fall"), g, 0.8)
	_hit(o, o.p, h, true, true)
	return false

func peak(by, c: Dictionary, h: Dictionary) -> void:
	var p := ArtEvents.spot(by, h.get("at", "foe"), h.get("f", 5.0))
	var g := Forest.ground(p.x, p.y)
	var l: Array = []
	for i in 9:      # 中間最高，外圍一圈往外斜
		var d := Vector2.from_angle(i * 2.4)
		var far: float = 0.0 if i == 0 else (0.38 if i < 4 else 0.72)
		var q: Vector2 = p + d * h.r * far
		var k := fx._rock("spike")
		k.n.position = Forest.ground(q.x, q.y) - Vector3(0, 0.3, 0)
		k.n.basis = Basis(Vector3(d.y, 0, -d.x), 0.45 * far) * Basis(Vector3.UP, i * 1.7)
		l.append([k, 4.2 - 3.4 * far, far * 0.12])
	peaks.append({"by": by, "c": c, "h": h, "t": 0.0, "p": p, "l": l})
	fx.world.fx.shock(g, h.r, ArtFx.vec(ArtFx.EL.earth[0]))
	fx.world.fx.dust(p.x, p.y, 26, 1.2)
	fx.spray(g + Vector3(0, 0.5, 0), 26, 8.0, ArtFx.EL.earth, -10.0)
	_hit({"by": by, "c": c}, p, h, false)

func _peak(o: Dictionary, _dt: float) -> bool:
	const STAY := 1.5
	for q in o.l:
		var up := smoothstep(q[2], q[2] + 0.18, o.t) * (1.0 - smoothstep(STAY, STAY + 0.5, o.t))
		q[0].t = 0.0
		q[0].n.scale = Vector3(1.7, maxf(0.05, q[1] * up), 1.7)
	if o.t < STAY + 0.5:
		return true
	for q in o.l:
		fx._free_rock(q[0])
	return false

# ---------- 跳過去的傷害 ----------
## 從 a 身上跳到旁邊 r 公尺內的 n 隻，已經打過的不算
func link(by, c: Dictionary, a, h: Dictionary, n: int, r: float, skip: Array = []) -> void:
	var l: Array = _in(a.pos, r).filter(func(e): return e != a and not skip.has(e))
	l.sort_custom(func(x, y): return x.pos.distance_to(a.pos) < y.pos.distance_to(a.pos))
	for i in mini(n, l.size()):
		var c2 := c.duplicate()
		c2.echo = true
		links.append({"by": by, "c": c2, "a": a.at() + Vector3(0, a.height * 0.5, 0), "e": l[i], "h": h, "t": -0.06 * (i + 1)})

func _link(o: Dictionary, _dt: float) -> bool:
	if o.t < 0.0:
		return true
	var e = o.e
	if is_instance_valid(e) and e.alive():
		var b: Vector3 = e.at() + Vector3(0, e.height * 0.5, 0)
		var col := ArtFx.el(o.h, "bolt")
		fx.bolt(o.a, b, col[0])
		fx.bolt(o.a, b, col[1])
		Sfx.at("zap" if o.h.el == "bolt" else "water_shot", b, 1.2, -5.0)
		o.by.hurt(e, o.h, Vector2(b.x - o.a.x, b.z - o.a.z).normalized(), o.c, true)
	return false
