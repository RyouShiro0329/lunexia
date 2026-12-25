class_name Spears
extends RefCounted
## 長槍的招式留在場上的東西。
##   javs   擲出去的槍 {range 找多遠的敵人, f 沒有敵人就丟到前方幾公尺, v 飛多快, stay 插著幾秒才飛回來, far 貫穿到後面幾公尺（整串釘住）, 命中欄位, boom 落地時炸開的命中欄位（deep 坑有多大）}
##          槍不在手上時 Hero._bare 是真的：不能擋、不能打，別的招式也放不出來
##   flags  插旗 {T, r, k 旗下的人有哪一種增益, heal 每秒回復幾成生命, worn 背在身上跟著走}
##   beds   插滿地面的槍 {T, r, n 幾把, slow 踩進去走不快, call 還能再叫起來（增益 myriad）}
##   rows   架槍時站在背後的一排槍影 {n 幾個, side 隔多遠}，volley 一起往前刺 {d 多長, w 多粗, 命中欄位}
## 槍陣（wall 的 what "spear"）也算自己佈置的東西：自己一樣走不過去，要用跳的（_fence）。
## 自己佈置的範圍叫領地 turf，被動 turf、turfslow 用它判斷。
## 別人放的只畫出來，傷害由他自己算；旗子的增益是每個人在自己的畫面上替自己加。

const BACK := 0.24               ## 槍飛回手上要幾秒
const NEAR := 2.0                ## 槍陣前後幾公尺算領地
const LEN := 2.2                 ## 握把到槍尖多長
const FENCE := 0.62              ## 自己的槍陣擋住自己的距離

var fx: ArtFx
var javs: Array = []
var flags: Array = []
var beds: Array = []
var rows: Array = []
var _tick := 0.0

func _init(f: ArtFx) -> void:
	fx = f

func clear() -> void:
	for l in [javs, flags, beds, rows]:
		l.clear()

func step(dt: float) -> void:
	for q in [[javs, _jav], [flags, _flag], [beds, _bed], [rows, _row]]:
		for i in range(q[0].size() - 1, -1, -1):
			var o: Dictionary = q[0][i]
			o.t += dt
			if not q[1].call(o, dt):
				q[0].remove_at(i)
	for o in fx._l.wall:
		if spiked(o):
			_fence(o)
	_tick -= dt
	if _tick <= 0.0:
		_tick = 0.4
		for by in fx.world.players:
			if by is Hero and not by.remote and by.perk("turfslow") > 0.0:
				_drown(by)

func _in(p: Vector2, r: float) -> Array:
	return fx.spells._in(p, r)

func _way(e, p: Vector2, d: Vector2) -> Vector2:
	return (e.pos - p).normalized() if e.pos.distance_to(p) > 0.05 else d

## 插在地上（或正在飛）的一把槍：tip 是槍尖在哪裡，d 是槍尖朝哪裡
func _draw(tip: Vector3, d: Vector3) -> void:
	var up := Vector3.UP if absf(d.y) < 0.98 else Vector3.RIGHT
	fx.put("spear", Transform3D(Basis.looking_at(-d, up), tip - d * LEN))      # 模型的尖端朝 +z

# ---------- 領地 ----------
static func spiked(o: Dictionary) -> bool:
	return o.h.get("what", "") == "spear"

## p 在不在 by 自己佈置的範圍裡
func turf(by, p: Vector2) -> bool:
	for l in [flags, beds]:
		for o in l:
			if o.by == by and o.p.distance_to(p) < o.h.r:
				return true
	return fx._l.wall.any(func(o): return o.by == by and spiked(o) and _off(o, p) < NEAR)

## 離那一排槍多遠
func _off(o: Dictionary, p: Vector2) -> float:
	var s: Vector2 = Vector2(-o.d.y, o.d.x) * o.h.get("n", 3) * 0.48
	return Geometry2D.get_closest_point_to_segment(p, o.p - s, o.p + s).distance_to(p)

## 領地練滿：踩在裡面的敵人走不快
func _drown(by) -> void:
	for e in fx.world.enemies:
		if e.alive() and not e.flying and turf(by, e.pos):
			by.hurt(e, {"dmg": 0.0, "slow": 0.7}, by.dir, by.moonlight(["plant"]), true, true)

## 自己插的槍，自己也走不過去；跳起來就越得過
func _fence(o: Dictionary) -> void:
	var by = o.by
	if by.remote or not by.alive() or o.t < 0.12:
		return
	var v: Vector2 = by.pos - o.p
	var s: float = v.dot(o.d)
	var was: float = o.get("was", s)
	var high: bool = by.y - Forest.height(by.pos.x, by.pos.y) > 0.9
	if not high and absf(v.dot(Vector2(-o.d.y, o.d.x))) < o.h.get("n", 3) * 0.48 + by.radius and (absf(s) < FENCE or s * was < 0.0 and absf(was) < 6.0):
		var k := FENCE if was >= 0.0 else -FENCE
		by.pos = fx.world.walk(by.pos, by.pos + o.d * (k - s), by.y, by.radius)[0]
		by._dash = {}
		s = k
	o.was = s

# ---------- 擲出去的槍 ----------
func away(by) -> bool:
	return javs.any(func(o): return o.by == by)

func toss(by, c: Dictionary, h: Dictionary) -> void:
	javs = javs.filter(func(o): return o.by != by)
	var e = by.foe(h.get("range", 11.0))
	var to: Vector2 = e.pos + e.velocity() * 0.08 if e != null else by.pos + by.dir * h.get("f", 5.0)
	var a: Vector3 = by.ground() + Vector3(by.dir.x * 0.4, 1.4, by.dir.y * 0.4)
	var d: Vector2 = (to - by.pos).normalized() if to.distance_to(by.pos) > 0.05 else by.dir
	var b := Forest.ground(to.x, to.y)
	javs.append({"by": by, "c": c, "h": h, "t": 0.0, "a": a, "b": b, "p": a, "from": by.pos, "d": d, "f": (b - a).normalized(), "T": maxf(0.05, a.distance_to(b) / h.get("v", 60.0)), "down": false, "e": null, "off": Vector3.ZERO, "back": -1.0})
	by.snd("swing", 0.6, 2.0)

## 槍插在哪裡（人要落到上面）。沒有就是 null
func at(by):
	for o in javs:
		if o.by == by:
			return Vector2(o.b.x, o.b.z) if not o.down else Vector2(o.p.x, o.p.z)
	return null

## 拔起來：槍回到手上
func pluck(by) -> void:
	javs = javs.filter(func(o): return o.by != by)

## 叫回來：自己飛回手上
func recall(by) -> void:
	for o in javs:
		if o.by == by and o.back < 0.0:
			o.back = 0.0

func _jav(o: Dictionary, dt: float) -> bool:
	var by = o.by
	var h: Dictionary = o.h
	if not fx.world.players.has(by) or not by.alive() or not "spear" in by.profile.carried():      # 換成另一把武器，槍照樣插在那裡
		return false
	if o.back >= 0.0:
		o.back += dt
		var u := clampf(o.back / BACK, 0.0, 1.0)
		var to: Vector3 = by.ground() + Vector3(0, 1.1, 0)
		_draw(o.p.lerp(to, u) + Vector3(0, sin(u * PI) * 0.8, 0), Vector3(sin(o.t * 26.0), 0.2, cos(o.t * 26.0)).normalized())
		if u >= 1.0:
			by.snd("grab", 1.0, -4.0)
		return u < 1.0
	if not o.down:
		var u := clampf(o.t / o.T, 0.0, 1.0)
		o.p = o.a.lerp(o.b, u)
		fx.gm.spindle(o.p - o.f * 3.0, o.p, 0.07, ArtFx.EL.steel[1], 0.8)
		if u >= 1.0:
			_stick(o)
	elif o.e != null and is_instance_valid(o.e) and o.e.alive():
		o.p = o.e.at() + o.off
	_draw(o.p - o.f * 0.25 if o.down else o.p, o.f)
	if o.down and o.t > o.T + h.get("stay", 1.0):
		o.back = 0.0
	return true

func _stick(o: Dictionary) -> void:
	var by = o.by
	var h: Dictionary = o.h
	o.down = true
	var p := Vector2(o.b.x, o.b.z)
	Sfx.at("arrow_hit", o.p, 0.6, 3.0)
	fx.world.fx.dust(p.x, p.y, 6, 0.5)
	by.quake(0.3)
	var end: Vector2 = p + o.d * h.get("far", 0.0)
	for e in fx.world.enemies:
		if not e.alive() or absf(e.y + e.hover - o.b.y) > 3.0:
			continue
		var near: bool = e.pos.distance_to(p) < e.radius + 0.9
		if h.has("far"):
			near = Geometry2D.get_closest_point_to_segment(e.pos, o.from, end).distance_to(e.pos) < e.radius + 0.6
		if near:
			by.hurt(e, h, o.d, o.c, true)
			if o.e == null and e.alive():
				o.e = e
				o.off = Vector3(0, e.height * 0.45, 0)
	if h.has("boom"):      # 天墜覺醒：槍先砸出第一個坑
		var k: Dictionary = by.res(h.boom)
		fx.rubble._break(by, p, k.get("deep", 1.6), 8, 1.8)
		fx.boom(by, o.c, o.b, k)

# ---------- 旗 ----------
func plant(by, c: Dictionary, h: Dictionary) -> void:
	flags = flags.filter(func(o): return o.by != by)
	flags.append({"by": by, "c": c, "h": h, "t": 0.0, "p": by.pos + by.dir * 0.8, "beat": 1.0})

func _flag(o: Dictionary, dt: float) -> bool:
	var h: Dictionary = o.h
	var by = o.by
	if o.t > h.T or not fx.world.players.has(by) or not by.alive():
		return false
	if h.get("worn", false):
		o.p = by.pos
	o.beat -= dt
	var beat: bool = o.beat <= 0.0
	if beat:
		o.beat = 1.0
	for q in fx.world.players:
		if q.remote or not q.alive() or q.pos.distance_to(o.p) > h.r or absf(q.y - Forest.height(o.p.x, o.p.y)) > 4.0:
			continue
		if q is Hero:
			q.buffs[h.k] = maxf(q.buffs.get(h.k, 0.0), 0.3)
			if beat and h.get("heal", 0.0) > 0.0:
				q.mend(h.heal)
		elif Arts.BUFF[h.k].has("cut"):
			q.shelter(Arts.BUFF[h.k].cut / 100.0)
	_cloth(o)
	return true

## 旗桿與旗面。背在身上的矮一點
func _cloth(o: Dictionary) -> void:
	var h: Dictionary = o.h
	var col: Array = ArtFx.EL.red if h.k == "warflag" else ArtFx.EL.gold
	var a := clampf(o.t / 0.2, 0.0, 1.0) * clampf((h.T - o.t) / 0.4, 0.0, 1.0)
	var back: Vector2 = -o.by.facing() * 0.25 if h.get("worn", false) else Vector2.ZERO
	var g := Forest.ground(o.p.x, o.p.y) + Vector3(back.x, o.by.y - Forest.height(o.p.x, o.p.y) if h.get("worn", false) else 0.0, back.y)
	var top := g + Vector3(0, 2.9 * a, 0)
	fx.gm.spindle(g - Vector3(0, 0.4, 0), top + Vector3(0, 0.25, 0), 0.05, Color(0.45, 0.32, 0.20), a)
	var side := Vector3(cos(0.6), 0, sin(0.6))
	var last := top
	for i in range(1, 7):      # 旗面順著風一波一波
		var u := i / 6.0
		var q := top + side * 1.25 * u + Vector3(0, sin(o.t * 5.0 - u * 4.0) * 0.10 * u, 0) + side.cross(Vector3.UP) * sin(o.t * 6.0 - u * 5.0) * 0.16 * u
		var c := Color(col[0].darkened(0.25 + 0.15 * sin(o.t * 6.0 - u * 5.0)), 0.92 * a)
		fx.gm.quad(last, last - Vector3(0, 0.85, 0), q - Vector3(0, 0.85 - 0.12 * u, 0), q, c, c)
		last = q
	fx.gm.hoop(fx._pts(o.p, h.r, 36), Forest.ground(o.p.x, o.p.y), 0.07, col[0], 0.55 * a)

# ---------- 插滿地面的槍 ----------
func strew(by, c: Dictionary, h: Dictionary) -> void:
	beds = beds.filter(func(o): return o.by != by)
	var p := ArtEvents.spot(by, "there", 5.0)
	var l: Array = []
	for i in h.n:
		var q: Vector2 = p + Vector2.from_angle(i * 2.4) * h.r * sqrt((i + 0.5) / h.n)
		l.append([Forest.ground(q.x, q.y), Vector3(randf_range(-0.28, 0.28), -1.0, randf_range(-0.28, 0.28)).normalized(), h.get("fill", 1.9) * i / h.n])
	l.shuffle()
	for i in l.size():
		l[i][2] = h.get("fill", 1.9) * i / l.size()
	beds.append({"by": by, "c": c, "h": h, "t": 0.0, "p": p, "l": l, "tick": 0.0, "up": -1.0})
	if h.get("call", false) and not by.remote:
		by.buffs.myriad = h.T

func _bed(o: Dictionary, dt: float) -> bool:
	var h: Dictionary = o.h
	var by = o.by
	var g := Forest.ground(o.p.x, o.p.y)
	if o.up >= 0.0:      # 全部從地底下往上再刺一輪
		o.up += dt
		var k := smoothstep(0.0, 0.08, o.up) * (1.0 - smoothstep(0.35, 0.6, o.up))
		for q in o.l:
			_draw(q[0] + Vector3(0, -0.4 + 2.6 * k, 0), Vector3(q[1].x, 1.0, q[1].z).normalized())
		return o.up < 0.6
	if o.t > h.T:
		return false
	var on := clampf((h.T - o.t) / 0.4, 0.0, 1.0)
	for q in o.l:
		if o.t > q[2]:
			_draw(q[0] - Vector3(0, 0.35 + 1.6 * (1.0 - on), 0), q[1])
	fx.gm.hoop(fx._pts(o.p, h.r, 32), g, 0.06, ArtFx.EL.gold[0], 0.35 * on)
	o.tick -= dt
	if o.tick <= 0.0:
		o.tick = 0.4
		for e in _in(o.p, h.r):
			if not e.flying:
				by.hurt(e, {"dmg": 0.0, "slow": h.get("slow", 0.7)}, by.dir, o.c, true, true)
	return true

## 萬槍覺醒：叫起來。沒有插著的槍就只有腳邊刺一圈
func uproot(by, c: Dictionary, h: Dictionary) -> void:
	by.buffs.erase("myriad")
	var p: Vector2 = by.pos
	var r := 3.0
	for o in beds:
		if o.by == by and o.up < 0.0:
			o.up = 0.0
			p = o.p
			r = o.h.r
	var g := Forest.ground(p.x, p.y)
	fx.world.fx.shock(g, r, ArtFx.vec(ArtFx.EL.gold[0]))
	fx.world.fx.dust(p.x, p.y, 24, 1.0)
	Sfx.at("crash", g, 0.7, 4.0)
	by.quake(0.9)
	for e in _in(p, r + 0.3):
		by.hurt(e, h, _way(e, p, by.dir), c, true)

# ---------- 槍影 ----------
func muster(by, c: Dictionary, h: Dictionary) -> void:
	rows = rows.filter(func(o): return o.by != by)
	rows.append({"by": by, "c": c, "h": h, "t": 0.0, "n": by.serial, "go": -1.0})

## 第 i 個槍影站在哪裡
func _post(o: Dictionary, i: int) -> Vector2:
	var by = o.by
	var x: float = i - (o.h.n - 1) / 2.0
	return by.pos - by.dir * (0.9 + 0.35 * absf(x)) + Vector2(-by.dir.y, by.dir.x) * x * o.h.get("side", 1.1)

func _row(o: Dictionary, dt: float) -> bool:
	var by = o.by
	if not fx.world.players.has(by) or o.go < 0.0 and (by.art == "" or by.serial > o.n + 1):
		return false
	if o.go >= 0.0:
		o.go += dt
	var a := clampf(o.t / 0.25, 0.0, 1.0) * (1.0 - clampf((o.go - 0.15) / 0.3, 0.0, 1.0))
	var out := smoothstep(0.0, 0.10, o.go) * 2.4 if o.go >= 0.0 else 0.0
	var f := Vector3(by.dir.x, 0.10 if o.go >= 0.0 else 0.42, by.dir.y).normalized()
	for i in o.h.n:
		var p := _post(o, i)
		var g := Forest.ground(p.x, p.y)
		var s: Vector3 = g + Vector3(0, 1.05, 0) + f * (out - 0.7)
		fx.gm.spindle(s, s + f * 2.9, 0.055, ArtFx.EL.gold[0], a)
		fx.gm.spindle(s + f * 2.2, s + f * 3.0, 0.10, ArtFx.EL.gold[1], a)
		fx.gm.spindle(g, g + Vector3(0, 1.65, 0), 0.24, ArtFx.EL.gold[0], 0.30 * a)      # 人影
		fx.gm.orb(g + Vector3(0, 1.72, 0), 0.13, ArtFx.EL.gold[0], ArtFx.EL.gold[0], 0.35 * a)
	return o.go < 0.45

## 一起出槍：每個影子往前刺一條線，同一隻只中一次
func volley(by, c: Dictionary, h: Dictionary) -> void:
	var ate := []
	for o in rows:
		if o.by != by or o.go >= 0.0:
			continue
		o.go = 0.0
		for i in o.h.n:
			var p := _post(o, i)
			var a := Forest.ground(p.x, p.y) + Vector3(0, 1.0, 0)
			fx.beam(a, a + Vector3(by.dir.x, 0, by.dir.y) * h.d, h.w * 0.35, ArtFx.EL.gold[0])
			for e in fx.world.enemies:
				if e.alive() and not ate.has(e) and absf(e.y + e.hover * 0.5 - by.y) < 2.4 and Geometry2D.get_closest_point_to_segment(e.pos, p, p + by.dir * h.d).distance_to(e.pos) < h.w + e.radius:
					ate.append(e)
					by.hurt(e, h, by.dir, c, true)
