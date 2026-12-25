class_name Hurl
extends RefCounted
## 借月：先把對方的力道扛下來，再連人帶劍還回去。飛出去的是敵人，不是劍氣。
## 被重劍轟飛的敵人順著劍的方向整隻飛出去，撞到岩壁就摔下來，落地再往前犁出一道溝。頭目太重飛不起來，被推得往後滑，停下來的時候一樣再痛一次。
## 由 Reap 的 hurl 放出來：{v 飛多快（公尺／秒）, ram 一路撞到別的敵人的命中欄位, drop 摔回地上那一下的命中欄位（有 r 就砸出一個坑，r 公尺內都打得到）}
## slide 是貼著地面推出去，不會飛起來；wall 是推到岩壁上的命中欄位；lie 是摔下來之後躺幾秒
## 事件 pool：腳下的一輪月光，看得出四面八方都擋得下 {r, T 撐幾秒}。擋下的那一刻整輪被吸進劍裡，劍就一直亮到砍出去；沒等到人就散掉

const FLY := 0.50                ## 沒辦法量離地多高的（會飛的、別人房間裡的）幾秒後算落地
const HEAVE := 6.0               ## 頭目被推開的速度
const DRAW := 0.20               ## 月光幾秒被吸進劍裡

var fx: ArtFx
var l: Array = []
var pools: Array = []

func _init(f: ArtFx) -> void:
	fx = f

func clear() -> void:
	for o in l:
		if not o.e.alive() and not o.e.flying:
			o.e.hover = 0.0
	l.clear()
	pools.clear()

func pool(by, h: Dictionary) -> void:
	pools.append({"by": by, "h": h, "t": 0.0, "n": by.serial, "p": by.pos, "gone": -1.0, "in": false})

func add(by, c: Dictionary, h: Dictionary, e, d: Vector2) -> void:
	for o in l:
		if o.e == e:
			return
	var off: Vector2 = (e.pos - by.pos).normalized()
	var way: Vector2 = (d + off * 0.45).normalized()      # 站偏一點的往旁邊飛一點，不會全部疊在同一條線上
	l.append({"by": by, "c": c, "h": h, "e": e, "d": way, "v": HEAVE if e.boss else h.v, "t": 0.0, "met": [e], "down": h.get("slide", false), "mine": not by.remote and not e.ghost, "dead": not e.alive(), "rest": 0.0, "plow": [Vector3.ZERO, Vector3.ZERO]})
	fx.gust(e.pos, way, 1.6, 0.5)

func step(dt: float) -> void:
	if not l.is_empty() or not pools.is_empty():      # 色散會把月光染成彩虹
		fx.world.punch = minf(fx.world.punch, 0.15)
	for i in range(l.size() - 1, -1, -1):
		var o: Dictionary = l[i]
		if not fx.world.enemies.has(o.e) or not _fly(o, dt):
			l.remove_at(i)
	for i in range(pools.size() - 1, -1, -1):
		if not _still(pools[i], dt):
			pools.remove_at(i)

# ---------- 被轟飛的敵人 ----------
func _fly(o: Dictionary, dt: float) -> bool:
	var e = o.e
	o.t += dt
	var stuck := false
	if o.mine:
		var was: Vector2 = e.pos
		fx._drag(e, was + o.d * o.v * dt)
		stuck = o.t > 0.05 and o.v > 3.0 and (e.pos - was).dot(o.d) < o.v * dt * 0.35
	if o.down or e.boss:      # 在地上滑：愈滑愈慢，腳下的土往前堆
		o.v = maxf(0.0, o.v - (22.0 if o.down else 17.0) * dt)
		_drag_feet(o)
		if o.down and o.h.has("ram") and e.alive():
			_ram(o)
		if stuck and o.h.has("wall") and e.alive():
			_land(o, true)
			o.by.hurt(e, o.h.wall, o.d, o.c, true)
			return false
		if e.boss and not o.down and (o.v <= 0.6 or stuck):
			_land(o, false)
			return false
		return o.v > 0.6 and not stuck
	if o.dead:      # 一刀斃命的也飛出去，高度自己算
		e.hover = maxf(0.0, 4.2 * o.t - 0.5 * Ailments.GRAV * o.t * o.t)
	elif not e.alive():      # 飛到一半才被打倒
		o.dead = true
	if o.h.has("ram"):
		_ram(o)
	if randf() < 40.0 * dt:
		fx.world.fx.dust(e.pos.x, e.pos.y, 1, 0.35)
	_tumble(o)
	var high: bool = fx.world.ails.lifted(e) if o.mine and not o.dead and not e.flying else (e.hover > 0.0 if o.dead and not e.flying else o.t < FLY)
	if stuck or o.t > 0.08 and not high:
		_land(o, stuck)
		if stuck and o.h.has("wall") and e.alive():      # 整隻拍在岩壁上
			o.by.hurt(e, o.h.wall, o.d, o.c, true)
		o.down = true
		o.v = 0.0 if stuck else o.v * 0.55
	return true

## 在半空中往後翻：一開始翻得快，落地前剛好把背轉向地面
func _tumble(o: Dictionary) -> void:
	var e = o.e
	var r: Node3D = e.root()
	var side := Vector3(o.d.y, 0, -o.d.x)
	var a := 1.25 * sin(minf(1.0, o.t / FLY) * PI)
	var up := Vector3(0, e.height * 0.5, 0)
	var q := Basis(side, a)
	r.transform = Transform3D(q * r.basis, r.position + up - q * up)

## 飛過去的路上撞到誰，誰就跟著翻；撞到頭目就撞停了
func _ram(o: Dictionary) -> void:
	var e = o.e
	for x in fx.world.enemies:
		if o.met.has(x) or not x.alive() or x.pos.distance_to(e.pos) > x.radius + e.radius + 0.25 or absf(x.y - e.y) > 1.5:
			continue
		o.met.append(x)
		var v: Vector2 = x.pos - e.pos
		var way: Vector2 = (o.d + (v.normalized() if v.length() > 0.05 else o.d) * 0.7).normalized()
		o.by.hurt(x, o.h.ram.merged({"gash": Vector3(way.x, 0.5, way.y)}), way, o.c, true)
		o.by.snd("thud", 0.6, 3.0)
		fx.world.fx.dust(x.pos.x, x.pos.y, 6, 0.5)
		if x.boss:
			o.v = 0.5

## 摔回地上（或撞上岩壁、頭目滑到停下來）
func _land(o: Dictionary, wall: bool) -> void:
	var e = o.e
	var by = o.by
	var h: Dictionary = o.h.get("drop", {})
	var big: bool = h.has("r")
	fx.rubble._break(by, e.pos, 1.5 if big else 0.9, 6 if big else 0, 1.1, big)
	if big:
		fx.rubble.add(by, o.c, h.merged({"k": "boom", "earth": 1}), {"p": e.pos, "y": e.y, "d": o.d})
	else:
		by.snd("thud", 0.55, 2.0)
		by.snd("stomp", 0.6, 0.0)
		by.quake(0.5)
		if not h.is_empty() and e.alive():
			by.hurt(e, h.merged({"gash": Vector3(0, 1, 0)}), o.d, o.c, true)
	if o.h.has("lie") and e.alive() and not e.boss and not e.ghost:
		e.topple(o.h.lie)
	if wall:      # 撞上岩壁：碎石噴回來
		for i in 14:
			fx.world.fx.add(e.at() + Vector3(o.d.x * e.radius, randf_range(0.3, 1.3), o.d.y * e.radius), Vector3(-o.d.x * randf_range(1, 5) + randf_range(-2, 2), randf_range(1, 5), -o.d.y * randf_range(1, 5) + randf_range(-2, 2)), randf_range(0.06, 0.16), randf_range(0.5, 1.0), Color("6b6259"), -14.0, 0.2, 0.0, false)

## 腳（或身體兩側）拖過地面：兩道溝
func _drag_feet(o: Dictionary) -> void:
	var e = o.e
	for i in 2:
		var s: float = (0.6 if i == 0 else -0.6) * e.radius
		var g := Forest.ground(e.pos.x - o.d.y * s, e.pos.y + o.d.x * s)
		furrow(o.plow, i, g, o.d, 0.24 if e.boss else 0.18)

## 從上一次的位置犁到現在的位置。人被推著往後退的時候腳下也用這個
func furrow(at: Array, i: int, g: Vector3, d: Vector2, s: float) -> void:
	var was: Vector3 = at[i]
	if was != Vector3.ZERO and was.distance_to(g) < 0.06:
		return
	if was != Vector3.ZERO and was.distance_to(g) < 1.5:
		for k in 1 + int(was.distance_to(g) / 0.12):
			fx.rubble._soil(was.lerp(g, randf()), s)
		for k in 3:
			fx.rubble._clod(g, Vector3(d.x * randf_range(0.5, 3.0) + randf_range(-0.8, 0.8), randf_range(1.0, 3.2), d.y * randf_range(0.5, 3.0) + randf_range(-0.8, 0.8)), randf_range(0.05, 0.13))
		fx.world.fx.dust(g.x, g.z, 1, 0.4)
	at[i] = g

# ---------- 腳下的月光 ----------
## 對方的力道全撞在劍身上：火花往兩邊噴，風壓往後掃
func _clash(by) -> void:
	var c: Vector3 = by.blade() * Vector3(0, 0, 0.72)
	fx.star(c, 1.5, Color("fff3cf"))
	fx.world.fx.sparks(c, 26)
	fx.gust(by.pos, -by.dir, 1.6, 1.2)
	for i in 22:      # 順著劍身兩邊濺出去
		var a := randf_range(-1.3, 1.3)
		var d: Vector2 = (-by.dir as Vector2).rotated(a)
		fx.world.fx.add(c, Vector3(d.x, randf_range(0.1, 1.0), d.y) * randf_range(3.0, 9.0), randf_range(0.03, 0.08), randf_range(0.25, 0.6), Color("ffe9a8") if randf() < 0.6 else Color.WHITE, -9.0, 1.2)

## 借來的月光裹在劍上，一直抖
func _charged(o: Dictionary, k: float) -> void:
	var x: Transform3D = o.by.blade()
	var a := x * Vector3(0, 0, 0.18)
	var b := x * Vector3(0, 0, 1.62)
	var w := (0.13 + 0.03 * sin(o.t * 63.0)) * k
	fx.gm.spindle(a, b, w * 1.7, Reap.GLOW, 0.55 * k)
	fx.gm.spindle(a, b, w * 0.8, Color.WHITE, 0.9 * k)
	if randf() < 0.7:
		fx.world.fx.add(x * Vector3(0, 0, randf_range(0.3, 1.5)), Vector3(randf_range(-0.6, 0.6), randf_range(0.8, 2.2), randf_range(-0.6, 0.6)), randf_range(0.03, 0.07), randf_range(0.2, 0.45), Reap.GLOW.lightened(randf() * 0.6), 0.0, 0.5)

func _still(o: Dictionary, dt: float) -> bool:
	var by = o.by
	o.t += dt
	if o.gone < 0.0 and (not fx.world.players.has(by) or not by.doing(o.n) or o.t > o.h.T):
		o.gone = 0.0
		o.in = fx.world.players.has(by) and by.serial != o.n and by.cur.has("shove")      # 被打中了：整輪吸進劍裡
		if o.in:
			_clash(by)
	elif o.gone >= 0.0:
		o.gone += dt
	var out: float = 1.0 if o.gone < 0.0 else 1.0 - clampf(o.gone / (DRAW if o.in else 0.35), 0.0, 1.0)
	if o.in:
		_charged(o, 1.0 - out)
	if out <= 0.0:
		return o.in and fx.world.players.has(by) and by.state in ["art", "atk"] and by.serial <= o.n + 2 and not (by.state == "atk" and by.t >= by.atk.a0)
	var on := smoothstep(0.0, 0.16, o.t)
	var x: Transform3D = by.blade()
	var hub := Vector3(o.p.x, 0, o.p.y)
	var k := 1.0 - pow(1.0 - on, 3.0)
	for ring in 2:
		var r: float = o.h.r * [1.0, 0.72][ring] * k
		for i in 49:
			var a: float = i * TAU / 48.0 + ring * 0.7
			var d := Vector3(sin(a), 0, cos(a))
			var p0: Vector3 = hub + d * r * [0.80, 0.18][ring]
			var p1: Vector3 = hub + d * r
			p0.y = Forest.height(p0.x, p0.z) + 0.07
			p1.y = Forest.height(p1.x, p1.z) + 0.10 + 0.03 * sin(a * 3.0 + o.t * 2.4)
			if o.in:      # 先往劍收，愈近愈快
				var s := pow(1.0 - out, 1.6)
				var to := x * Vector3(0, 0, 0.80 - 0.55 * cos(a))
				p0 = p0.lerp(to, minf(1.0, s * 1.25))
				p1 = p1.lerp(to, s)
			fx.sm.rung(p0, p1, a * 1.3 + ring * 17.0 + o.t * 0.5, Vector2(0.06, 1.2), Color(Reap.GLOW, on * (out if not o.in else 1.0) * [0.85, 0.30][ring]), i > 0)
	return true
