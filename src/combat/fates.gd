class_name Fates
extends RefCounted
## 了白的招式留在場上的東西。前兩樣靠魔眼：先有果，再等因；後兩樣是土盧恩，改的是地形。
##   cuts  置斬：停在空中的刀痕，誰碰到誰裂開 {r 半長, T 留幾秒, cap 最多幾道, n 一次幾道, side 隔幾公尺, f 前方幾公尺, seek 幾秒後自己去找人, 命中欄位}
##   debts 遲斬：T 秒內打在這隻身上的傷害，有 k 成到時候再發生一次 {spill 旁邊三公尺的吃幾成, end 生命不到三成時多幾成, hard 打斷三級}
##   mires 陷地：化成爛泥的地 {r, T, wait 幾秒後才化開, root 陷住幾秒, pull 改成往中心拖, 命中欄位, close 時間到整片合起來的命中欄位, rubble 合起來之後留下的碎石場}
## 別人放的只畫出來，傷害由他自己算（by.hurt 會擋掉）。

const ARM := 0.28                ## 刀痕放下之後幾秒才碰得到人
const NEAR := 3.0                ## 結算會牽連到多遠
const TICK := 0.5                ## 站在爛泥裡，每隔幾秒再拖慢一次

var fx: ArtFx
var cuts: Array = []
var debts: Array = []
var mires: Array = []

func _init(f: ArtFx) -> void:
	fx = f

func clear() -> void:
	cuts.clear()
	debts.clear()
	mires.clear()

func step(dt: float) -> void:
	for q in [[cuts, _cut], [debts, _debt], [mires, _mire]]:
		for i in range(q[0].size() - 1, -1, -1):
			var o: Dictionary = q[0][i]
			o.t += dt
			if not q[1].call(o, dt):
				q[0].erase(o)

# ---------- 置斬 ----------
func wound(by, c: Dictionary, h: Dictionary) -> void:
	var s := Vector2(-by.dir.y, by.dir.x)
	var n: int = h.get("n", 1)
	for i in n:
		put(by, c, h, by.pos + by.dir * h.get("f", 1.5) + s * (i - (n - 1) / 2.0) * h.get("side", 0.0), s)

## 在 p 留一道，s 是刀痕的方向
func put(by, c: Dictionary, h: Dictionary, p: Vector2, s: Vector2) -> void:
	cuts.append({"by": by, "c": c, "h": h, "t": 0.0, "p": p, "y": Forest.height(p.x, p.y) + 1.05, "s": s, "tilt": randf_range(0.5, 1.0) * (1.0 if randf() < 0.5 else -1.0)})
	var own := cuts.filter(func(o): return o.by == by and o.c.id == c.id)
	if own.size() > h.get("cap", 3):      # 留太多，最舊的先散掉
		cuts.erase(own[0])

func _cut(o: Dictionary, dt: float) -> bool:
	var h: Dictionary = o.h
	if o.t > h.T or not o.by.alive():
		return false
	if h.has("seek") and o.t > h.seek:      # 不等人來碰，自己飛過去
		var to = null
		for e in fx.world.enemies:
			if e.alive() and e.pos.distance_to(o.p) < 14.0 and (to == null or e.pos.distance_to(o.p) < to.pos.distance_to(o.p)):
				to = e
		if to != null:
			var v: Vector2 = to.pos - o.p
			o.p += v.limit_length(20.0 * dt)
			o.y = lerpf(o.y, to.y + to.hover + to.height * 0.55, 1.0 - exp(-14.0 * dt))
			if v.length() > 0.1:
				o.s = Vector2(-v.y, v.x).normalized()
	var x: Vector3 = Vector3(o.s.x * cos(o.tilt), sin(o.tilt), o.s.y * cos(o.tilt)) * h.r
	var p := Vector3(o.p.x, o.y, o.p.y)
	var a := clampf(o.t / ARM, 0.0, 1.0) * clampf((h.T - o.t) / 0.4, 0.0, 1.0)
	var beat := 0.75 + 0.25 * sin(o.t * 5.0)
	fx.gm.spindle(p - x * 1.25, p + x * 1.25, 0.15, ArtFx.EL.red[0], a * beat * 0.8)
	fx.gm.spindle(p - x * 1.18, p + x * 1.18, 0.05, ArtFx.EL.red[1], a)
	if o.t < ARM:
		return true
	for e in fx.world.enemies:
		if not e.alive() or absf(e.y + e.hover + e.height * 0.5 - o.y) > e.height * 0.5 + 0.9:
			continue
		var q := Geometry2D.get_closest_point_to_segment(e.pos, o.p - o.s * h.r, o.p + o.s * h.r)
		if q.distance_to(e.pos) > e.radius + 0.25:
			continue
		fx.split(p - x * 1.5, p + x * 1.5, ArtFx.EL.red[1])
		fx.spray(p, 8, 3.0, ArtFx.EL.red, -3.0)
		Sfx.at("cut2", p, 1.25)
		o.by.quake(0.15)
		o.by.hurt(e, h, (e.pos - o.by.pos).normalized() if e.pos.distance_to(o.by.pos) > 0.05 else o.by.dir, o.c, true)
		return false
	return true

# ---------- 遲斬 ----------
## 一個人同時只能記一隻，換了目標，前一隻就當場結算
func owe(by, c: Dictionary, h: Dictionary, e) -> void:
	collect(by)
	debts.append({"by": by, "c": c, "h": h, "e": e, "sum": 0.0, "t": 0.0, "a": randf_range(-0.6, 0.6)})

## 剛才打在 e 身上多少
func tally(by, e, dmg: float) -> void:
	for o in debts:
		if o.by == by and o.e == e:
			o.sum += dmg

func collect(by) -> void:
	for o in debts.filter(func(q): return q.by == by):
		_settle(o)
		debts.erase(o)

func _debt(o: Dictionary, _dt: float) -> bool:
	var e = o.e
	if not is_instance_valid(e) or not e.alive() or not o.by.alive():
		return false
	if o.t >= o.h.T:
		_settle(o)
		return false
	var u: float = o.t / o.h.T      # 身上只有一條細細的紅線，愈接近時間愈亮
	var side := Vector3(cos(e.yaw + PI / 2), 0, -sin(e.yaw + PI / 2)) * cos(o.a) + Vector3(0, sin(o.a), 0)
	var p: Vector3 = e.at() + Vector3(0, e.height * 0.6, 0)
	var x: Vector3 = side * (e.radius + 0.35)
	fx.gm.spindle(p - x, p + x, 0.03 + 0.05 * u, ArtFx.EL.red[0], 0.35 + 0.65 * u)
	fx.gm.spindle(p - x, p + x * lerpf(-1.0, 1.0, u), 0.03, ArtFx.EL.red[1], 1.0)
	return true

func _settle(o: Dictionary) -> void:
	var e = o.e
	var by = o.by
	var h: Dictionary = o.h
	by.buffs.erase("owed")
	if not is_instance_valid(e) or not e.alive():
		return
	var p: Vector3 = e.at() + Vector3(0, e.height * 0.6, 0)
	var x: Vector3 = Vector3(cos(e.yaw), 0.5, -sin(e.yaw)) * (e.radius + 1.4)
	fx.split(p - x, p + x, ArtFx.EL.red[1])
	fx.spray(p, 16, 4.5, ArtFx.EL.red, -4.0)
	Sfx.at("iai_break", p, 1.4, -5.0)
	by.quake(0.4)
	if by.remote:
		return
	var v: float = o.sum * h.k
	if h.has("end") and e.hp < e.max_hp * 0.3:
		v *= 1.0 + h.end
	if v < 1.0:
		return
	_bill(o, e, v)
	if h.has("spill"):
		for e2 in fx.world.enemies:
			if e2 != e and e2.alive() and e2.pos.distance_to(e.pos) - e2.radius < NEAR:
				_bill(o, e2, v * h.spill)

## 已經算過倍率的傷害，不再加成一次
func _bill(o: Dictionary, e, v: float) -> void:
	var d: Vector2 = (e.pos - o.by.pos).normalized() if e.pos.distance_to(o.by.pos) > 0.05 else o.by.dir
	e.take_hit({"dmg": v, "dir": d, "heavy": true, "src": o.by, "skull": 1.0, "back": 1.0, "stun": 0.0, "ranged": true, "flat": true, "lv": 3 if o.h.get("hard", false) else 2, "el": "red"})

# ---------- 陷地 ----------
## 爛泥放在哪裡：張著魔眼，就放在他下一步要踏上的地方；閉著只能放在他現在站的地方
static func ahead(by, h: Dictionary) -> Vector2:
	var e = by.foe(ArtEvents.RAY)
	if h.has("f") or e == null:
		return by.pos + by.dir * h.get("f", 4.0)
	if not by.eye_on:
		return e.pos
	var l: Array = e.foresee()
	if l.is_empty():
		return e.pos + (e.velocity() * 0.8).limit_length(4.0)
	var g: Vector3 = l[-1].at
	return e.pos + (Vector2(g.x, g.z) - e.pos).limit_length(3.5)      # 直直衝過來的，放在半路上：化開要一點時間，剛好等牠踏進來

func mire(by, c: Dictionary, h: Dictionary) -> void:
	var p := ahead(by, h)
	fx.field(by, c, p, {"r": h.r, "T": h.T, "el": "earth"})
	var f: Dictionary = fx._l.field[-1]
	f.t = -h.get("wait", 0.3)
	mires.append({"by": by, "c": c, "h": h, "t": f.t, "p": p, "y": Forest.height(p.x, p.y), "f": f, "seen": {}, "tick": 0.0})
	fx.world.fx.dust(p.x, p.y, 10, 0.5)
	Sfx.at("earth_cast", Forest.ground(p.x, p.y), 0.9, -2.0)

func _inside(o: Dictionary, r: float) -> Array:
	return fx.world.enemies.filter(func(e): return e.alive() and not e.flying and absf(e.y - o.y) < 2.6 and e.pos.distance_to(o.p) < r + e.radius * 0.5)

func _mire(o: Dictionary, dt: float) -> bool:
	var h: Dictionary = o.h
	if o.t < 0.0:
		return true
	if o.t >= h.T:
		if h.has("close"):
			_close(o)
		return false
	o.tick -= dt
	var beat: bool = o.tick <= 0.0
	if beat:
		o.tick = TICK
	for e in _inside(o, h.r):
		if fx.world.ails.lifted(e):
			continue
		if not o.seen.has(e):
			o.seen[e] = true
			o.by.hurt(e, h, (o.p - e.pos).normalized() if e.pos.distance_to(o.p) > 0.05 else o.by.dir, o.c, true)
			fx.world.fx.dust(e.pos.x, e.pos.y, 6, 0.5)
		if (beat or e.boss and not fx.world.ails.has(e, "slow")) and e.alive() and not o.by.remote:
			fx.world.ails.afflict(e, {"slow": TICK + 0.4}, Vector2.ZERO, o.by)
		if h.get("pull", 0.0) > 0.0 and not o.by.remote and not e.boss and not e.ghost and e.pos.distance_to(o.p) > 0.5:
			fx._drag(e, e.pos + (o.p - e.pos).normalized() * h.pull * dt)
	return true

## 整片合起來：四周的石頭往中間夾
func _close(o: Dictionary) -> void:
	var h: Dictionary = o.h
	var by = o.by
	_jaws(o, h.r, 14)
	fx.world.fx.shock(Forest.ground(o.p.x, o.p.y), h.r, ArtFx.vec(ArtFx.EL.earth[0]))
	Sfx.at("quake", Forest.ground(o.p.x, o.p.y), 1.0, 1.0)
	by.quake(1.0)
	for e in _inside(o, h.r):
		by.hurt(e, h.close, (o.p - e.pos).normalized() if e.pos.distance_to(o.p) > 0.05 else by.dir, o.c, true)
	if h.has("again"):
		fx.spikes(by, o.c, range(12).map(func(i): return [o.p + Vector2.from_angle(i * 2.4) * h.r * 0.85 * sqrt(i / 11.0), 0.55 + i * 0.03]), h.again)
	if h.has("rubble"):
		fx.field(by, o.c, o.p, h.rubble)

func _jaws(o: Dictionary, r: float, n: int) -> void:
	fx.spikes(o.by, o.c, range(n).map(func(i):
		var a := Vector2.from_angle(i * TAU / n)
		return [o.p + a * r * 0.92, 0.0, -a]), {"show": true, "size": 1.0 + r * 0.12, "T": 0.9, "el": "earth"})

## 自己放的爛泥一口氣變回石頭。回傳夾住了幾片，一片都沒有就是 0
func harden(by, c: Dictionary, h: Dictionary) -> int:
	var l := mires.filter(func(o): return o.by == by and o.t >= 0.0 and not o.h.has("close"))
	for o in l:
		o.f.t = o.f.h.T
		mires.erase(o)
		var r: float = o.h.r + h.get("more", 0.0)
		_jaws(o, o.h.r, 8)
		var g := Forest.ground(o.p.x, o.p.y)
		fx.world.fx.shock(g, r, ArtFx.vec(ArtFx.EL.earth[0]))
		fx.world.fx.dust(o.p.x, o.p.y, 14, 0.8)
		fx.spray(g + Vector3(0, 0.3, 0), 18, 4.0, ArtFx.EL.earth)
		Sfx.at("rock_rise", g, 0.8)
		by.quake(0.6)
		for e in _inside(o, r):
			by.hurt(e, h, (e.pos - o.p).normalized() if e.pos.distance_to(o.p) > 0.05 else by.dir, c, true)
		if h.has("vein"):      # 地脈：從腳下一路頂到爛泥那裡
			var n := clampi(int(by.pos.distance_to(o.p) / 1.1), 3, 12)
			fx.spikes(by, c, range(n).map(func(i): return [by.pos.lerp(o.p, (i + 1.0) / n), i * 0.04]), h.vein)
	return l.size()
