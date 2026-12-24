class_name Wheel3
extends RefCounted
## 試作：月輪的三種新做法，錄給主人挑（2026-12-24）。挑完只留一種，併進 gyre.gd，這個檔案就刪掉。
## 共同的規則：人不連續轉圈、敵人不繞圈、不飄上天。
##   tug   第一種用的：一把將敵人往面前拉一步 {r 多遠拉得到, m 拉幾公尺, f 拉到前方多遠}
##   still 第二種用的：斬完一圈人定住，劍風留在身邊繼續割，最後往內一縮再炸開 {T 留幾秒, n 割幾下, r, far, last}
##   moon  第三種用的：月光圈一圈一圈往插在地上的劍收，掃到誰就拖誰 {T 幾秒, n 幾圈, r, last}

const HIGH := 0.95
const HOLD := 0.95               ## 拉到離身體多近就停
const SHUT := 0.13               ## 往內一縮要幾秒
const FADE := 0.55

var fx: ArtFx
var l: Array = []
var pulls: Array = []

func _init(f: ArtFx) -> void:
	fx = f

func clear() -> void:
	l.clear()
	pulls.clear()

func add(by, c: Dictionary, h: Dictionary) -> void:
	var o := {"by": by, "c": c, "h": h, "k": h.k, "t": 0.0, "p": by.pos, "y": by.y, "d": by.dir, "yaw": atan2(by.dir.x, by.dir.y), "beat": 0, "cuts": [], "rings": [], "done": false, "gone": 0.0, "slope": Vector2.ZERO, "met": []}
	for i in 2:
		var d := Vector2(1.5, 0) if i == 0 else Vector2(0, 1.5)
		o.slope[i] = clampf((Forest.height(o.p.x + d.x, o.p.y + d.y) - Forest.height(o.p.x - d.x, o.p.y - d.y)) / 3.0, -0.5, 0.5)
	if h.k == "tug":
		var to: Vector2 = by.pos + by.dir * h.get("f", 1.8)
		for e in fx.world.enemies:
			if e.alive() and not e.boss and not e.ghost and e.pos.distance_to(by.pos) - e.radius < h.r:
				var v: Vector2 = to - e.pos
				pulls.append({"e": e, "v": v.limit_length(minf(h.get("m", 1.0), maxf(0.0, v.length() - e.radius * 0.6))), "t": 0.0, "T": 0.13})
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
		if q.t >= q.T:
			pulls.remove_at(i)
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
		if o.k == "still":
			_still(o, dt)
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

# ---------- 第二種：一圈收刀 ----------
func _still(o: Dictionary, dt: float) -> void:
	var h: Dictionary = o.h
	var by = o.by
	var col: Color = Reap.GLOW
	while o.beat < h.n and o.t >= h.T * _pace((o.beat + 1.0) / (h.n + 1.0)):      # 愈割愈密
		o.beat += 1
		by.snd("cut2", 1.0 + 0.06 * o.beat, -6.0)
		for e in _near(o, h.r):
			var a := randf() * TAU
			_hit(o, e, h, (o.p - e.pos).normalized() * 0.2, true)
			_pull(o, e, h.get("pull", 0.45), 0.10)
			fx.gash(e.at() + Vector3(0, e.height * 0.55, 0), Vector3(sin(a), randf_range(-0.5, 0.5), cos(a)), e.radius + 0.6, ArtFx.el(h)[0])
		for i in 3:
			o.cuts.append({"t": -0.03 * i, "a": randf() * TAU, "off": randf_range(-0.55, 0.55), "y": randf_range(0.3, 1.5), "tilt": randf_range(-0.55, 0.55), "bow": randf_range(-0.35, 0.35), "s": randf() * 90.0})
	for q in o.cuts:
		q.t += dt
		if not o.done:
			_chord(o, q, col)
	if not o.done:
		var shut := clampf((o.t - h.T) / SHUT, 0.0, 1.0)      # 收劍：整圈風往內一縮
		var r: float = h.r * lerpf(1.0, 0.16, shut * shut) * (1.0 - 0.08 * smoothstep(0.0, h.T, o.t))
		_rim(o, r, col, smoothstep(0.0, 0.10, o.t), shut)
		_draw_in(o, h.r, dt, 30.0 if shut <= 0.0 else 160.0)
		if shut >= 1.0:
			o.done = true
			_blast(o, h.last)
	else:
		_bloom(o, h.r, col)

static func _pace(f: float) -> float:
	return 1.0 - pow(1.0 - f, 1.35)

## 劍風劃過去的一道細線：弦一樣橫過整個圈子，一閃就沒
func _chord(o: Dictionary, q: Dictionary, col: Color) -> void:
	if q.t <= 0.0 or q.t > 0.30:
		return
	var r: float = o.h.r
	var along := Vector2(sin(q.a), cos(q.a))
	var side := Vector2(along.y, -along.x)
	var half: float = r * sqrt(1.0 - q.off * q.off)
	var head := minf(1.0, q.t / 0.06)
	var gone := clampf((q.t - 0.06) / 0.24, 0.0, 1.0)
	for i in 15:
		var s := i / 14.0
		if s > head + 0.08:
			break
		var x := (s * 2.0 - 1.0) * half
		var v: Vector2 = along * x + side * (q.off * r + q.bow * r * (1.0 - pow(s * 2.0 - 1.0, 2.0)))
		var w := 0.20 * pow(sin(PI * clampf(s, 0.02, 0.98)), 0.6)
		var c := _at(o, v, q.y + q.tilt * x / r)
		fx.sm.rung(c - Vector3(0, w, 0), c + Vector3(0, w, 0), s * 2.0 + q.s, Vector2(gone, minf(s, 1.0 - s) * 7.0), Color.WHITE.lerp(col, 0.35 + 0.65 * gone), i > 0)

## 留在外圈的那道風：貼著地、斷成幾段，慢慢流。敵人在圈子裡面，不跟著轉
func _rim(o: Dictionary, r: float, col: Color, up: float, shut: float) -> void:
	var cam := Vector2(fx.gm.cam.z.x, fx.gm.cam.z.z).normalized()
	for k in 4:
		var a0: float = o.yaw + k * TAU / 4.0 + o.t * [2.6, 1.9, 2.3, 1.7][k] + shut * 2.4
		var span: float = [2.7, 2.0, 2.4, 1.8][k]
		var y: float = [0.12, 0.55, 0.30, 0.95][k]
		var q: float = r * [1.0, 0.90, 1.08, 0.97][k]
		for i in 17:
			var s := i / 16.0
			var a := a0 - span * s
			var d := Vector2(sin(a), cos(a))
			var back := d.dot(cam)
			fx.sm.rung(_at(o, d * q * 0.90, y), _at(o, d * q, y + (0.50 + 0.5 * up) * (1.0 - 0.5 * maxf(0.0, back))), a * 1.5 + k * 27.0, Vector2(0.10 + 0.45 * s, minf(s, 1.0 - s) * 3.6), Color(col, up * (1.0 - 0.45 * maxf(0.0, back))), i > 0)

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
	if not got.is_empty() and not by.remote:
		fx.world.hitstop(0.10)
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

# ---------- 第三種：插劍引月 ----------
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
		if q.t > 0.62:
			continue
		for e in _near(o, was):      # 圈子收到誰那裡，就把誰一起往劍那邊拖
			var far: float = e.pos.distance_to(o.p)
			if far < now - 0.3:
				continue
			if not e.boss and not e.ghost and now < was and far > HOLD + e.radius:
				fx._drag(e, e.pos + (o.p - e.pos).normalized() * minf(minf(was - now, dt * 6.5), far - HOLD - e.radius))
			if not q.hit.has(e) and far + e.radius >= now:
				q.hit.append(e)
				var a := randf() * TAU
				_hit(o, e, h, (o.p - e.pos).normalized() * 0.2, true)
				fx.gash(e.at() + Vector3(0, e.height * 0.55, 0), Vector3(sin(a), 0.2, cos(a)), e.radius + 0.6, ArtFx.el(h)[0])
		_halo(o, q, col)
	if not o.done or o.gone < 0.2:
		_crescent(o, col)
	if not o.done:
		_draw_in(o, h.r, dt, 40.0)
		if o.t >= h.T + h.get("wait", 0.0):
			o.done = true
			by.snd("iai_break", 0.7, 0.0)
			_blast(o, h.last)
	else:
		_pillar(o, col)

func _close(t: float, r: float) -> float:
	return lerpf(r, 0.75, pow(clampf(t / 0.42, 0.0, 1.0), 1.5))

## 劍插下去的地方，地上映出一彎月牙
func _crescent(o: Dictionary, col: Color) -> void:
	var a: float = smoothstep(0.0, 0.18, o.t) * (1.0 - smoothstep(0.0, 0.2, o.gone))
	var n := Vector3(-o.slope.x, 1.0, -o.slope.y).normalized()
	var w: float = o.yaw + 0.9 + o.t * 0.55
	var f := Vector3(sin(w), 0, cos(w))
	f = (f - n * f.dot(n)).normalized()
	var c := _at(o, Vector2.ZERO, 0.14)
	fx.gm.crescent(c, f, n.cross(f), 2.7, 1.15, 1.25, col.darkened(0.15), col, 0.55 * a, 20)
	fx.gm.crescent(c + n * 0.03, f, n.cross(f), 2.6, 0.62, 1.15, col, Color.WHITE, 0.50 * a, 20)

## 往內收的月光圈：貼著地的一整圈，愈收愈亮、愈高
func _halo(o: Dictionary, q: Dictionary, col: Color) -> void:
	var cam := Vector2(fx.gm.cam.z.x, fx.gm.cam.z.z).normalized()
	var r := _close(q.t, o.h.r)
	var on := smoothstep(0.0, 0.08, q.t)
	var old := clampf((q.t - 0.40) / 0.22, 0.0, 1.0)
	var up := lerpf(0.5, 1.5, clampf(q.t / 0.42, 0.0, 1.0))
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
