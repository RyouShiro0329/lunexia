class_name Knives
extends RefCounted
## 短劍的招式留在場上的東西。
##   pegs   釘刀：哪一隻身上插著記號 {T 幾秒, more 飛刀打上去多痛幾成, jump 牠倒下時換到旁邊那隻}。記號還在的時候，丟出去的短劍全部飛向牠
##   gums   黏瓶：黏在敵人身上（或地上），fuse 秒後照 boom 炸開
##   beds   藏在地上的刀 {T, shape 排法（line 往前一片、ring 圍著自己、fall 落下來插在地上的）, n, gap, r, call 哪個增益還在就能再按一次叫起來,
##          fill 花幾秒落完、arm 再過幾秒踩到就會彈, barb 踩過去就割的命中欄位（gap 秒一次）, twice 落下來再割一次, 其他是彈起來的命中欄位}
##   ghosts 無聲之刃覺醒：站在敵人身後的影子，T 秒後一起出手
##   油：field 的 oil 是點著之後換成的欄位。火（自己的、朋友的、敵人身上燒著的）碰到就著
## 敵人踩中自己佈置的東西都會叫 tripped，被動 snare 靠它集核心。別人放的只畫出來，傷害由他自己算。

const NEAR := 0.75               ## 離一把刀多近算踩到
const LEN := 0.46                ## 短劍從握把到刀尖
const POP := 0.55                ## 彈起來到落下幾秒
const MUD := [Color(0.05, 0.045, 0.04), Color(0.46, 0.40, 0.55)]      ## 油的底色與反光

var fx: ArtFx
var pegs: Array = []
var gums: Array = []
var beds: Array = []
var ghosts: Array = []

func _init(f: ArtFx) -> void:
	fx = f

func clear() -> void:
	for l in [pegs, gums, beds, ghosts]:
		l.clear()

func step(dt: float) -> void:
	for q in [[pegs, _peg], [gums, _gum], [beds, _bed], [ghosts, _haunt]]:
		for i in range(q[0].size() - 1, -1, -1):
			var o: Dictionary = q[0][i]
			o.t += dt
			if not q[1].call(o, dt):
				q[0].remove_at(i)
	for o in fx._l.field:
		if o.h.has("oil"):
			_catch(o)

func _way(e, p: Vector2, d: Vector2) -> Vector2:
	return (e.pos - p).normalized() if e.pos.distance_to(p) > 0.05 else d

## 插在（或藏在）地上的一把短劍：tip 是刀尖在哪裡，d 是刀尖朝哪裡
func _draw(tip: Vector3, d: Vector3, s: float = 1.35) -> void:
	var up := Vector3.UP if absf(d.y) < 0.98 else Vector3.RIGHT
	fx.put("dagger", Transform3D(Basis.looking_at(-d, up).scaled(Vector3.ONE * s), tip - d * LEN * s))      # 模型的尖端朝 +z

# ---------- 踩中 ----------
## 敵人踩中 o（同一個東西每隻只算一次）：立刻多累積核心
func tripped(by, e, o: Dictionary) -> void:
	if by.remote or by.perk("snare") <= 0.0 or o.get_or_add("got", []).has(e):
		return
	o.got.append(e)
	by.gain_ult(by.perk("snare"))
	fx.glint(e.at() + Vector3(0, 0.3, 0), 1.0, ArtFx.EL.gold[1])
	if by.perk("snarecrack") > 0.0 and e.alive():
		by.hurt(e, {"dmg": 0.0, "crack": 3.0}, by.dir, o.c, true, true)

# ---------- 飛刀 ----------
## by 的迴刃還在外面飛嗎
func out(by) -> bool:
	return fx._l.shot.any(func(o): return o.by == by and o.proj == "dagger" and o.h.get("back", false))

func peg(by, c: Dictionary, e, h: Dictionary) -> void:
	pegs = pegs.filter(func(o): return o.by != by)
	if e.alive():
		pegs.append({"by": by, "c": c, "e": e, "h": h, "t": 0.0})
		fx.world.say(e.at() + Vector3(0, e.height + 0.8, 0), "釘住", "y")

## 現在釘著哪一隻，沒有就是 null
func pegged(by):
	for o in pegs:
		if o.by == by and o.e.alive():
			return o
	return null

func _peg(o: Dictionary, _dt: float) -> bool:
	if o.t > o.h.T or not fx.world.players.has(o.by):
		return false
	var e = o.e
	if not e.alive():
		if not o.h.get("jump", false):
			return false
		var l: Array = fx.world.enemies.filter(func(q): return q.alive() and q.pos.distance_to(e.pos) < 8.0)
		if l.is_empty():
			return false
		l.sort_custom(func(a, b): return a.pos.distance_to(e.pos) < b.pos.distance_to(e.pos))
		o.e = l[0]
		e = l[0]
		fx.trace(o.p, e.at() + Vector3(0, e.height * 0.6, 0))
	o.p = e.at() + Vector3(0, e.height * 0.6, 0)
	var f: Vector2 = _way(o.by, e.pos, Vector2.DOWN)
	var tip: Vector3 = o.p + Vector3(f.x, 0.1, f.y) * e.radius * 0.7
	_draw(tip, Vector3(-f.x, -0.25, -f.y).normalized())
	var k: float = 1.0 - o.t / o.h.T
	fx.gm.arc(tip + Vector3(f.x, 0.1, f.y) * 0.4, Vector3(f.y, 0, -f.x), Vector3.UP, 0.42, 0.05, PI * k, ArtFx.EL.gold[1], 0.9, 16)      # 剩多久：一圈慢慢縮短
	return true

## 一支短劍打中 e：釘住的那隻多痛一點，回程的另外算
func bite(o: Dictionary, e, home: bool) -> Dictionary:
	var h: Dictionary = o.h
	var q = pegged(o.by)
	if h.get("prey") == e and q != null:
		h = h.merged({"dmg": h.dmg * (1.0 + q.h.get("more", 0.0))}, true)
	if home and h.has("backk"):
		h = h.merged({"dmg": h.dmg * h.backk}, true)
	return h

## 懸刃：飛到盡頭停在原地轉，靠近的一直被割。回傳 false 是轉完了
func spin(o: Dictionary, dt: float) -> bool:
	o.hung = o.get("hung", 0.0) + dt
	o.saw = o.get("saw", 0.0) - dt
	if o.saw <= 0.0:
		o.saw = o.h.hang[1]
		Sfx.at("throw", o.p, 1.1, -7.0)
		for e in fx.world.enemies:
			var v: Vector2 = e.pos - Vector2(o.p.x, o.p.z)
			if e.alive() and v.length() < 1.2 + e.radius and absf(e.y + e.hover + e.height * 0.5 - o.p.y) < 1.8:
				fx._hurt(o, e, v.normalized() if v.length() > 0.05 else Vector2.DOWN, o.h.merged({"dmg": o.h.dmg * o.h.hang[2]}, true), true, true)
	for k in 2:
		fx._sickle(o.p, o.t * 24.0 + k * PI, 0.75, 0.42, 0.8, ArtFx.EL.steel)
	return o.hung < o.h.hang[0]

# ---------- 黏瓶 ----------
func stick(o: Dictionary, e) -> void:
	gums.append({"by": o.by, "c": o.c, "h": o.h, "t": 0.0, "e": e, "p": o.p, "off": o.p - e.at() if e != null else Vector3.ZERO})
	Sfx.at("thud", o.p, 1.3, -4.0)
	if e != null:
		fx.world.say(e.at() + Vector3(0, e.height + 0.8, 0), "黏住", "y")

func _gum(o: Dictionary, _dt: float) -> bool:
	if o.e != null and is_instance_valid(o.e) and o.e.alive():
		o.p = o.e.at() + o.off
	var k: float = o.t / o.h.fuse
	fx.gm.orb(o.p, 0.16, Color(0.55, 0.30, 0.12), Color(0.85, 0.55, 0.25), 1.0)
	if fmod(o.t * lerpf(3.0, 12.0, k), 1.0) < 0.5:      # 引信愈燒愈快
		fx.glint(o.p + Vector3(0, 0.22, 0), 0.45, ArtFx.EL.fire[1])
	if k < 1.0:
		return true
	fx.boom(o.by, o.c, o.p - Vector3(0, minf(0.5, o.p.y - Forest.height(o.p.x, o.p.z)), 0), o.h.boom)
	return false

# ---------- 油 ----------
## 四周有火，油就著了
func _catch(o: Dictionary) -> void:
	for e in fx.world.enemies:
		if e.alive() and not e.flying and fx.world.ails.has(e, "burn") and e.pos.distance_to(o.p) < o.h.r + e.radius:
			light(o)
			return
	for q in fx._l.field:
		if q.h.get("el", "fire") == "fire" and not q.h.has("oil") and q.h.has("dmg") and q.p.distance_to(o.p) < o.h.r + q.h.r:
			light(o)
			return

## 以 p 為中心 r 公尺內炸了一團火
func kindle(p: Vector2, r: float) -> void:
	for o in fx._l.field:
		if o.h.has("oil") and o.p.distance_to(p) < r + o.h.r:
			light(o)

func light(o: Dictionary) -> void:
	var h: Dictionary = o.h.oil
	o.h = h
	o.t = 0.0
	o.tick = 0.0
	o.by.buffs.erase("oiled")
	fx.world.fx.flare.explode(o.g, h.r * 0.8)
	Sfx.at("fire_burst", o.g, 1.0, -3.0)
	o.by.quake(0.3)

## 自己丟火星：把自己灑的油全部點著。都已經著了或乾了就只有一點火花
func spark(by) -> void:
	by.buffs.erase("oiled")
	for o in fx._l.field:
		if o.by == by and o.h.has("oil"):
			fx.trace(by.ground() + Vector3(0, 1.1, 0), o.g)
			light(o)

# ---------- 地上的刀 ----------
func bury(by, c: Dictionary, h: Dictionary) -> void:
	beds = beds.filter(func(o): return o.by != by or o.h.shape != h.shape and "fall" in [o.h.shape, h.shape])      # 同一招只留最新的
	var l: Array = []
	var p: Vector2 = by.pos
	match h.shape:
		"line":      # 往前一片，三支一排
			for i in h.n:
				for k in 3:
					l.append(p + by.dir * (1.2 + i * h.gap) + Vector2(-by.dir.y, by.dir.x) * (k - 1) * 0.95 * (1.0 + 0.12 * (i % 2)))
		"ring":      # 圍著自己兩圈
			for i in h.n:
				l.append(p + by.dir.rotated((i + 0.5) * TAU / h.n) * (h.r if i % 2 == 0 else h.r * 0.62))
		"fall":      # 從天上落下來插著的
			p = ArtEvents.spot(by, "there", 5.0)
			for i in h.n:
				l.append(p + Vector2.from_angle(i * 2.4) * h.r * sqrt((i + 0.5) / h.n))
	var o := {"by": by, "c": c, "h": h, "t": 0.0, "p": p, "l": [], "up": -1.0, "bit": {}, "in": []}
	var fill: float = h.get("fill", 0.0)
	for i in l.size():
		var q: Vector2 = fx.world.walk(p, l[i], by.y, 0.1)[0] if h.shape != "fall" else l[i]
		o.l.append([Forest.ground(q.x, q.y), Vector3(randf_range(-0.3, 0.3), 1.0, randf_range(-0.3, 0.3)).normalized(), randf() * fill])
	beds.append(o)
	if h.has("call") and not by.remote:
		by.buffs[h.call] = h.T
	if h.shape != "fall":
		Sfx.at("sheath", by.ground(), 1.2, -4.0)

func _on(o: Dictionary, e) -> bool:
	return e.alive() and o.l.any(func(q): return Vector2(q[0].x, q[0].z).distance_to(e.pos) < NEAR + e.radius and absf(e.y - q[0].y) < 1.6)

func _bed(o: Dictionary, dt: float) -> bool:
	var h: Dictionary = o.h
	var by = o.by
	if o.up >= 0.0:
		return _fly(o, dt)
	if o.t > h.T or not fx.world.players.has(by):
		return false
	var a := clampf(o.t / 0.2, 0.0, 1.0) * clampf((h.T - o.t) / 0.4, 0.0, 1.0)
	for q in o.l:
		if o.t > q[2]:
			if h.shape == "fall":      # 刀尖插在土裡，握把朝上
				_draw(q[0] - Vector3(0, 0.12 + 0.6 * (1.0 - a), 0), -q[1], 1.6)
			else:      # 只露出一點刀尖
				_draw(q[0] + q[1] * (0.30 * a if not h.has("barb") else 0.46 * a) - Vector3(0, 0.02, 0), q[1])
	var armed: float = h.get("fill", 0.0) + h.get("arm", 0.0)
	for e in fx.world.enemies:
		if e.flying or not _on(o, e):
			o.in.erase(e)
			continue
		var fresh: bool = not o.in.has(e)
		if fresh:
			o.in.append(e)
		if h.has("barb"):      # 倒刺：踩過去就割
			o.bit[e] = o.bit.get(e, 0.0) - dt
			if o.bit[e] <= 0.0:
				o.bit[e] = h.barb.gap
				by.hurt(e, h.barb, _way(e, o.p, by.dir), o.c, true, true)
				tripped(by, e, o)
		elif fresh and h.has("arm") and o.t > armed:      # 插在地上的短劍：有人踩進來就全部彈起來
			spring(o)
			return true
	return true

## 再按一次：自己埋的（或插著的）全部彈起來。回傳彈了幾處
func rouse(by, call: String) -> int:
	by.buffs.erase(call)
	var n := 0
	for o in beds:
		if o.by == by and o.up < 0.0 and o.h.get("call", "") == call:
			spring(o)
			n += 1
	return n

func spring(o: Dictionary) -> void:
	o.up = 0.0
	o.by.buffs.erase(o.h.get("call", ""))
	Sfx.at("draw", Forest.ground(o.p.x, o.p.y), 1.3, 2.0)
	Sfx.at("cut", Forest.ground(o.p.x, o.p.y), 0.8)
	o.by.quake(0.45)
	for q in o.l:
		fx.world.fx.dust(q[0].x, q[0].z, 1, 0.4)
	_slash(o, 1.0)

func _slash(o: Dictionary, k: float) -> void:
	for e in fx.world.enemies:
		if _on(o, e) and e.hover < 2.6:
			o.by.hurt(e, o.h.merged({"dmg": o.h.dmg * k, "lift": o.h.get("lift", 0.0) if k == 1.0 else 0.0}, true), _way(e, o.p, o.by.dir), o.c, true)
			if not e.flying:
				tripped(o.by, e, o)

## 彈到半空再落下來
func _fly(o: Dictionary, dt: float) -> bool:
	var was: float = o.up
	o.up += dt
	var u: float = o.up / POP
	var y: float = 2.6 * 4.0 * u * (1.0 - u)
	for i in o.l.size():
		var q: Array = o.l[i]
		var at: Vector3 = q[0] + Vector3(q[1].x, 0, q[1].z) * 1.4 * u + Vector3(0, y * (0.75 + 0.25 * sin(i * 2.1)), 0)
		_draw(at, q[1].lerp(-q[1], smoothstep(0.35, 0.65, u)).normalized() if absf(u - 0.5) > 0.02 else Vector3(q[1].z, 0.1, -q[1].x).normalized(), 1.5)
		if u < 0.5:
			fx.gm.spindle(at - Vector3(0, 0.9, 0), at, 0.05, ArtFx.EL.steel[1], 0.7 * (1.0 - u))
	if o.h.get("twice", false) and was < POP * 0.92 and o.up >= POP * 0.92:
		Sfx.at("arrow_hit", Forest.ground(o.p.x, o.p.y), 1.2)
		_slash(o, 0.5)
	return o.up < POP

# ---------- 站在身後的影子 ----------
func haunt(by, c: Dictionary, e, h: Dictionary) -> void:
	var p0: Vector3 = by.body.root.position
	var y0: float = by.yaw
	var f: Vector2 = e.facing()
	var r0: Basis = by.body.root.basis
	by.body.root.position = Vector3(e.pos.x - f.x * (e.radius + 0.9), e.y + e.hover, e.pos.y - f.y * (e.radius + 0.9))
	by.body.root.basis = Basis(Vector3.UP, atan2(f.x, f.y))
	fx.world.fx.after_image(by, ArtFx.EL.dark[1], h.T + 0.35)
	by.body.root.position = p0
	by.body.root.basis = r0
	by.yaw = y0
	ghosts.append({"by": by, "c": c, "e": e, "h": h, "t": 0.0})

func _haunt(o: Dictionary, _dt: float) -> bool:
	if o.t < o.h.T:
		return true
	if o.e.alive():
		var c: Vector3 = o.e.at() + Vector3(0, o.e.height * 0.55, 0)
		var f: Vector2 = o.e.facing()
		fx.slash(c, f, 1.8, randf_range(-0.6, 0.6), ArtFx.EL.red[0])
		Sfx.at("cut", c, 1.2, -4.0)
		o.by.hurt(o.e, o.h, f, o.c)
	return false
