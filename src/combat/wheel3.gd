class_name Wheel3
extends RefCounted
## 試作：月輪的新做法，錄給主人挑（2026-12-24）。挑完只留一種，併進 gyre.gd，這個檔案就刪掉。
## 共同的規則：人不連續轉圈、敵人不繞圈、不飄上天。
## 主人要的是雙手劍的重量感：劍起步慢、收不住、砸進土裡，地面要跟著壞掉。
##   tug    一把將敵人往面前拉一步 {r 多遠拉得到, m 拉幾公尺, f 拉到前方多遠, side 順著劍的方向再帶多遠}
##   plow   接下來 T 秒，劍尖碰到地面就犁出一道溝、翻起土塊
##   bite   劍尖砸進土裡：裂痕、土塊、塵土 {w 多重, n 幾塊石頭}
##   crater 整把劍砸進地面：大片裂痕、石板立起來 {f 往前, s 往左, w 多重, n 幾塊石頭, ring 石頭多遠；有 dmg 就打到 r 公尺內的敵人}
##   boom   一圈光往外炸開 {r, 其他是命中欄位}
##   moon   月光圈一圈一圈往插在地上的劍收，掃到誰就拖誰 {T 幾秒, n 幾圈, r, wait 收完再等幾秒, last 最後炸開的命中欄位}

const HIGH := 0.95
const SHUT := 0.52               ## 一圈月光幾秒收完
const HOLD := 0.95               ## 拉到離身體多近就停
const TIP := 1.5                 ## 劍身多長
const SOIL := [Color("5b4330"), Color("443122"), Color("7a6248")]
const FADE := 0.55

var fx: ArtFx
var l: Array = []
var pulls: Array = []
var plows: Array = []

func _init(f: ArtFx) -> void:
	fx = f

func clear() -> void:
	l.clear()
	pulls.clear()
	plows.clear()

func add(by, c: Dictionary, h: Dictionary) -> void:
	var o := {"by": by, "c": c, "h": h, "k": h.k, "t": 0.0, "p": by.pos, "y": by.y, "d": by.dir, "yaw": atan2(by.dir.x, by.dir.y), "beat": 0, "cuts": [], "rings": [], "done": false, "gone": 0.0, "slope": Vector2.ZERO, "met": []}
	for i in 2:
		var d := Vector2(1.5, 0) if i == 0 else Vector2(0, 1.5)
		o.slope[i] = clampf((Forest.height(o.p.x + d.x, o.p.y + d.y) - Forest.height(o.p.x - d.x, o.p.y - d.y)) / 3.0, -0.5, 0.5)
	if h.k == "plow":
		plows.append({"by": by, "t": 0.0, "T": h.T, "on": false, "p": Vector3.ZERO})
		return
	if h.k == "bite":
		var x: Vector3 = by.blade() * Vector3(0, 0, TIP - 0.15)
		_break(by, Vector2(x.x, x.z), h.get("w", 1.0), h.get("n", 0), 0.34)
		return
	if h.k == "crater":
		for e in fx.world.enemies:
			if h.has("dmg") and e.alive() and e.pos.distance_to(by.pos) - e.radius < h.r and absf(e.y - by.y) < 1.8:
				by.hurt(e, h.merged({"gash": Vector3(0, 1, 0)}), (e.pos - by.pos).normalized(), c)
		_break(by, by.pos + by.dir * h.get("f", 0.0) + Vector2(by.dir.y, -by.dir.x) * h.get("s", 0.0), h.get("w", 2.0), h.get("n", 7), h.get("ring", 1.0))
		return
	if h.k == "boom":
		o.done = true
		l.append(o)
		_blast(o, h)
		return
	if h.k == "tug":
		var to: Vector2 = by.pos + by.dir * h.get("f", 1.8)
		for e in fx.world.enemies:
			if e.alive() and not e.boss and not e.ghost and e.pos.distance_to(by.pos) - e.radius < h.r:
				var v: Vector2 = to - e.pos
				v = v.limit_length(minf(h.get("m", 1.0), maxf(0.0, v.length() - e.radius * 0.6))) + Vector2(by.dir.y, -by.dir.x) * h.get("side", 0.0)
				pulls.append({"e": e, "v": v, "t": 0.0, "T": 0.20})
		return
	l.append(o)

func step(dt: float) -> void:
	for i in range(pulls.size() - 1, -1, -1):      # 一下子拉過去，不是慢慢飄過來
		var q: Dictionary = pulls[i]
		var was: float = 1.0 - pow(1.0 - q.t / q.T, 2.0)
		q.t = minf(q.t + dt, q.T)
		var now: float = 1.0 - pow(1.0 - q.t / q.T, 2.0)
		if q.e.alive():
			fx._drag(q.e, q.e.pos + q.v * (now - was))
			fx.world.fx.dust(q.e.pos.x, q.e.pos.y, 1, 0.40)
		if q.t >= q.T:
			pulls.remove_at(i)
	for i in range(plows.size() - 1, -1, -1):
		if not _plow(plows[i], dt):
			plows.remove_at(i)
	if not l.is_empty():
		fx.world.punch = minf(fx.world.punch, 0.15)
	for i in range(l.size() - 1, -1, -1):
		var o: Dictionary = l[i]
		o.t += dt
		if o.done:
			o.gone += dt
		if o.gone > FADE + 0.35:
			l.remove_at(i)
			continue
		if o.k == "boom":
			_bloom(o, o.h.r, Reap.GLOW)
		else:
			_moon(o, dt)

func _near(o: Dictionary, r: float) -> Array:
	return fx.world.enemies.filter(func(e): return e.alive() and e.pos.distance_to(o.p) - e.radius <= r and absf(e.y + e.hover + e.height * 0.5 - o.y - HIGH) <= 1.8 + e.height * 0.3 and not fx.reaps._walled(o, e.pos))

func _pull(o: Dictionary, e, k: float, T: float) -> void:
	if e.boss or e.ghost:
		return
	var v: Vector2 = o.p - e.pos
	pulls.append({"e": e, "v": v.normalized() * minf(k, maxf(0.0, v.length() - HOLD - e.radius)), "t": 0.0, "T": T})

func _hit(o: Dictionary, e, h: Dictionary, d: Vector2, soft: bool) -> void:
	o.by.hurt(e, h, d, o.c, e.pos.distance_to(o.by.pos) - e.radius > o.h.r + 0.5, soft)

# ---------- 地面 ----------
## 劍尖拖過地面：犁出一道溝，土塊往劍走的方向翻起來
func _plow(o: Dictionary, dt: float) -> bool:
	o.t += dt
	if o.t > o.T or not fx.world.players.has(o.by):
		return false
	var x: Vector3 = o.by.blade() * Vector3(0, 0, TIP)
	var g := Forest.ground(x.x, x.z)
	if x.y > g.y + 0.16:
		o.on = false
		return true
	g.y += 0.05
	if o.on and o.p.distance_to(g) > 0.07:
		var v: Vector3 = (g - o.p).limit_length(1.2)
		if o.p.distance_to(g) < 1.4:
			for i in 1 + int(o.p.distance_to(g) / 0.18):
				_soil(o.p.lerp(g, randf()), 0.20)
		for i in clampi(ceili(v.length() * 9.0), 1, 9):
			_clod(o.p.lerp(g, randf()), v / maxf(dt, 0.01) * 0.10 + Vector3(randf_range(-1, 1), randf_range(1.4, 3.6), randf_range(-1, 1)), randf_range(0.05, 0.13))
		if randf() < 0.7:
			fx.world.fx.dust(g.x, g.z, 1, 0.3)
	elif o.on:
		return true
	o.on = true
	o.p = g
	return true

## 翻開的土：顏色不一的土貼在地上
func _soil(p: Vector3, s: float) -> void:
	var q := p + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4)) * s
	fx.world.fx.decal(Vector3(q.x, Forest.height(q.x, q.z) + 0.045, q.z), s * randf_range(0.8, 1.3), fx.world.fx.lit(SOIL[randi() % 2].darkened(randf() * 0.35), q.x, q.z))

func _clod(p: Vector3, v: Vector3, s: float) -> void:
	fx.world.fx.add(p + Vector3(0, 0.05, 0), v, s, randf_range(0.5, 1.0), fx.world.fx.lit(SOIL[randi() % 3] if randf() < 0.72 else Fx.LEAF, p.x, p.z), -15.0, 0.2, 0.0, false)

## 地面被砸壞：以 c 為中心往四面裂開，土塊飛起來；n 塊石板立起來圍成一圈
func _break(by, c: Vector2, k: float, n: int, ring: float) -> void:
	var g := Forest.ground(c.x, c.y)
	var cr: Array = []
	var m := 4 + roundi(2.5 * k)
	for i in roundi(7.0 * k):      # 中間整片土翻開，愈外面愈碎
		var f := sqrt(randf())
		var s := Vector2.from_angle(randf() * TAU) * f * 0.42 * k
		_soil(g + Vector3(s.x, 0, s.y), lerpf(0.42, 0.14, f) * sqrt(k))
	for i in m:
		var way := Vector2.from_angle((i + randf_range(-0.3, 0.3)) * TAU / m)
		var q := c
		var a := g + Vector3(0, 0.05, 0)
		var far := 4 + roundi(k)
		for j in far:
			way = way.rotated(randf_range(-0.9, 0.9))
			q += way * randf_range(0.10, 0.24) * (0.6 + 0.4 * k)
			var b := Forest.ground(q.x, q.y) + Vector3(0, 0.05, 0)
			if absf(b.y - a.y) > 0.6:
				break
			cr.append([a, b, 0.045 * sqrt(k) * (1.0 - float(j) / far), 0.012 * j])
			a = b
	fx._mark({"k": "scar", "t": 0.0, "T": 3.0, "bare": true, "l": cr, "el": ArtFx.el({"el": "moon"})})
	for i in roundi(13.0 * k):
		var d := Vector2.from_angle(randf() * TAU)
		_clod(g + Vector3(d.x, 0, d.y) * randf_range(0.0, 0.35 * k), Vector3(d.x * randf_range(0.8, 2.6) * k, randf_range(2.6, 5.2) * sqrt(k), d.y * randf_range(0.8, 2.6) * k), randf_range(0.07, 0.17) * sqrt(k))
	fx.world.fx.dust(c.x, c.y, roundi(8.0 * k), 0.55 * sqrt(k))
	if n > 0:
		var st: Array = []
		for i in n:
			var s := Vector2.from_angle((i + randf_range(-0.25, 0.25)) * TAU / n)
			st.append([c + s * ring * randf_range(0.85, 1.2), 0.0, s])
		fx.spikes(by, {}, st, {"show": true, "el": "earth", "T": 0.9, "size": 0.34 + 0.10 * k})
	by.snd("crash", 0.50, 1.0)
	by.snd("thud", 0.50, 3.0)
	by.snd("stomp", 0.55, 2.0)
	by.quake(minf(1.2, 0.55 * k))

## 四周的碎光、草屑直直往中心收
func _draw_in(o: Dictionary, r: float, dt: float, n: float) -> void:
	var m := n * dt
	while m > 0.0 and (m >= 1.0 or randf() < m):
		m -= 1.0
		var a := randf() * TAU
		var d := Vector2(sin(a), cos(a))
		var v := -d * randf_range(6.0, 11.0)
		fx.world.fx.add(_at(o, d * r * randf_range(0.9, 1.25), randf_range(0.1, 1.2)), Vector3(v.x, randf_range(0.0, 0.8), v.y), randf_range(0.04, 0.10), randf_range(0.20, 0.34), ArtFx.el(o.h)[1] if randf() < 0.5 else Fx.LEAF, 0.0, 0.3)

## 炸開：圈子裡的全部往外震
func _blast(o: Dictionary, h: Dictionary) -> void:
	var by = o.by
	var got := _near(o, o.h.r * 1.08)
	for e in got:
		var v: Vector2 = e.pos - o.p
		_hit(o, e, h.merged({"gash": Vector3(v.x, 0.6, v.y).normalized()}), v.normalized() if v.length() > 0.05 else o.d, false)
	by.snd("crash", 0.62, 1.0)
	by.snd("iai_break", 0.8, -3.0)
	by.quake(1.0)
	fx.gust(o.p, o.d, 1.6)
	fx.world.rift.flash = maxf(fx.world.rift.flash, 0.22)
	fx.rush = maxf(fx.rush, 0.55)
	for i in 34:
		var a := randf() * TAU
		var d := Vector2(sin(a), cos(a))
		fx.world.fx.add(_at(o, d * randf_range(0.4, 1.6), 0.4), Vector3(d.x * randf_range(5, 12), randf_range(1.5, 7.0), d.y * randf_range(5, 12)), randf_range(0.05, 0.14), randf_range(0.4, 0.9), Fx.LEAF if randf() < 0.4 else (Color.WHITE if randf() < 0.5 else ArtFx.el(o.h)[1]), -8.0, 1.0)

## 炸開的光：一圈寬氣流往外推，後面跟著一圈往外倒的爆焰
func _bloom(o: Dictionary, r: float, col: Color) -> void:
	var cam := Vector2(fx.gm.cam.z.x, fx.gm.cam.z.z).normalized()
	var t: float = o.gone
	var out := 1.0 - pow(1.0 - minf(t / 0.16, 1.0), 2.6)
	var old := clampf((t - 0.10) / 0.40, 0.0, 1.0)
	if old < 1.0:
		for ring in 2:
			var q := r * lerpf(0.25, [1.22, 0.86][ring], out)
			for i in 45:
				var s := i / 44.0
				var a: float = o.yaw + PI * 0.6 + ring + s * (TAU + 0.7)
				var d := Vector2(sin(a), cos(a))
				var back := d.dot(cam)
				fx.sm.rung(_at(o, d * q * 0.52, 0.25 + 0.5 * ring), _at(o, d * q, 0.55 + 0.55 * ring - 0.35 * back), a * 2.2 + ring * 40.0, Vector2(old, minf(1.4, minf(s, 1.0 - s) * 14.0)), Color(col, 1.0 - 0.5 * maxf(0.0, back)), i > 0)
	for i in 41:
		var a: float = o.yaw + i * TAU / 40.0
		var d := Vector2(sin(a), cos(a))
		var g := _at(o, d * r * 0.62, -0.10)
		var tall: float = o.h.get("blaze", 3.0) * lerpf(1.0, 0.32, smoothstep(-0.3, 0.8, d.dot(cam)))
		fx.bm.rung(g, g + Vector3(d.x * 0.75, 1.0, d.y * 0.75) * tall, i * 0.45, Vector2(t - 0.02, 0.22), Color(col, 1.0), i > 0)

# ---------- 第二種：插劍引月 ----------
func _moon(o: Dictionary, dt: float) -> void:
	var h: Dictionary = o.h
	var by = o.by
	var col: Color = Reap.GLOW
	while o.beat < h.n and o.t >= h.T * o.beat / h.n:
		o.beat += 1
		o.rings.append({"t": 0.0, "hit": []})
		by.snd("iai_go", 0.7 + 0.12 * o.beat, -4.0)
	for q in o.rings:
		var was: float = _close(q.t, h.r)
		q.t += dt
		var now: float = _close(q.t, h.r)
		if was > 0.76 and now <= 0.76:
			by.snd("thud", 0.45, 4.0)
			by.snd("crash", 0.45, -3.0)
			by.quake(0.55)
			by.body.sqv -= 1.7
			fx.world.fx.dust(o.p.x, o.p.y, 10, 0.6)
			for i in 12:
				var d := Vector2.from_angle(randf() * TAU)
				_clod(_at(o, d * 0.8, 0.0), Vector3(d.x * 1.4, randf_range(2.0, 4.4), d.y * 1.4), randf_range(0.06, 0.14))
		if q.t > SHUT + 0.2:
			continue
		if now > 0.8:      # 圈子推著草和土往中間擠
			for i in 3:
				var d := Vector2.from_angle(randf() * TAU)
				_clod(_at(o, d * now, 0.0), Vector3(-d.x * 3.0, randf_range(1.0, 2.6), -d.y * 3.0), randf_range(0.05, 0.12))
		for e in _near(o, was):      # 圈子收到誰那裡，就把誰一起往劍那邊拖
			var far: float = e.pos.distance_to(o.p)
			if far < now - 0.3:
				continue
			if not e.boss and not e.ghost and now < was and far > HOLD + e.radius:
				fx._drag(e, e.pos + (o.p - e.pos).normalized() * minf(minf(was - now, dt * 7.5), far - HOLD - e.radius))
				if randf() < 0.4:
					fx.world.fx.dust(e.pos.x, e.pos.y, 1, 0.4)
			if not q.hit.has(e) and far + e.radius >= now:
				q.hit.append(e)
				var a := randf() * TAU
				_hit(o, e, h, (o.p - e.pos).normalized() * 0.2, true)
				fx.gash(e.at() + Vector3(0, e.height * 0.55, 0), Vector3(sin(a), 0.2, cos(a)), e.radius + 0.6, ArtFx.el(h)[0])
		_halo(o, q, col)
	if not o.done:
		_draw_in(o, h.r, dt, 40.0)
		if o.t >= h.T + h.get("wait", 0.0):
			o.done = true
			by.snd("iai_break", 0.7, 0.0)
			_blast(o, h.last)
	else:
		_pillar(o, col)

func _close(t: float, r: float) -> float:
	return lerpf(r, 0.75, pow(clampf(t / SHUT, 0.0, 1.0), 2.3))

## 往內收的月光圈：貼著地的一整圈，愈收愈亮、愈高
func _halo(o: Dictionary, q: Dictionary, col: Color) -> void:
	var cam := Vector2(fx.gm.cam.z.x, fx.gm.cam.z.z).normalized()
	var r := _close(q.t, o.h.r)
	var on := smoothstep(0.0, 0.08, q.t)
	var old := clampf((q.t - SHUT + 0.02) / 0.2, 0.0, 1.0)
	var up := lerpf(0.5, 1.7, clampf(q.t / SHUT, 0.0, 1.0))
	for i in 53:      # 多繞一小段、頭尾收細疊在一起，才看不出接縫
		var s := i / 52.0
		var a: float = o.yaw + PI * 0.6 + s * (TAU + 0.7)
		var d := Vector2(sin(a), cos(a))
		var back := d.dot(cam)
		fx.sm.rung(_at(o, d * (r + 1.5), 0.10), _at(o, d * r, 0.14 + up * (1.0 - 0.55 * maxf(0.0, back))), a * 2.0 + 13.0, Vector2(maxf(old, 0.12), minf(1.4, minf(s, 1.0 - s) * 14.0)), Color(col, on * (1.0 - 0.4 * maxf(0.0, back))), i > 0)

## 拔劍往上一斬：月光從劍插過的地方直衝上去
func _pillar(o: Dictionary, col: Color) -> void:
	var t: float = o.gone
	var f := Vector2(o.d.x, o.d.y)
	var c := f * 1.1
	var up := 1.0 - pow(1.0 - minf(t / 0.14, 1.0), 2.4)
	var old := clampf((t - 0.16) / 0.42, 0.0, 1.0)
	if old < 1.0:
		var side := Vector3(fx.gm.cam.x.x, 0, fx.gm.cam.x.z).normalized()
		for k in 5:      # 一束往上竄的光，中間最高
			var x: float = [0.0, -0.45, 0.45, -1.0, 1.0][k]
			var tall: float = [7.5, 6.0, 6.0, 4.0, 4.0][k] * up
			var w: float = [1.30, 0.95, 0.95, 0.70, 0.70][k]
			for i in 13:
				var s := i / 12.0
				var p := _at(o, c, tall * s) + side * (x * (1.0 - 0.35 * s) + 0.06 * sin(s * 9.0 + k * 2.0))
				var v := side * w * pow(1.0 - s, 0.55) * (1.0 if x >= 0.0 else -1.0)
				fx.sm.rung(p - v, p + v, s * 3.0 + k * 19.0 - t * 5.0, Vector2(old, minf(s * 6.0 + 0.6, (1.0 - s) * 4.0)), Color(col.lerp(Color.WHITE, 0.45 if k == 0 else 0.15), 1.0), i > 0)
	_bloom(o, o.h.r * 0.85, col)

func _at(o: Dictionary, v: Vector2, y: float) -> Vector3:
	return Vector3(o.p.x + v.x, o.y + v.dot(o.slope) + y, o.p.y + v.y)
