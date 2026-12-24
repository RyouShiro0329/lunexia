class_name Reap
extends RefCounted
## 原地的大範圍斬擊：光從劍身伸出去，跟著劍掃過去，在眼前留下一輪半月，不會往前飛。斬過的地方再炸起一整排光刃。
## 光掃到誰就打誰，所以整排敵人是一個接一個被斬開的。
## 參數：r 多遠、w 左右各張開幾弧度、T 幾秒掃完、hang 光在原地留多久、roll 斜幾弧度、turn 1 從右往左／-1 從左往右、high 上下打得到多高、
##   spin 整個人先轉幾圈（要和動作的 spin 一樣，光才會跟著劍）：光先貼著身體繞，繞到背後才愈甩愈開；full 從頭到尾都是最大的一圈、
##   stop 每打中一個頓幾秒、hold 有砍到人的話整刀砍完再頓幾秒、
##   wall 沿著斬痕一根接一根炸起來的光刃 {T 斬完幾秒開始, run 幾秒炸完一排, stay 每根站多久, tall 看起來多高, high 打得到多高（沒寫就和斬擊一樣）, 其他是命中欄位}

const RIM := 0.08                ## 遠的那一緣抬高多少，從背後看才看得出是一整片
const HIGH := 0.9                ## 斬在離地多高的地方
const NEAR := 1.7                ## 轉身那一圈，光一開始離身體多遠
const BLAZE := [Color("ff9d3a"), Color("ffe79a")]      ## 光刃剛炸起來的顏色：火光、刃緣
const PEAK := [[0.0, 0.40], [0.22, 0.47], [0.42, 0.68], [0.60, 1.0], [0.70, 0.66], [0.86, 0.44]]      ## 一個尖的輪廓：在這一段的哪裡、多高

var fx: ArtFx
var l: Array = []

func _init(f: ArtFx) -> void:
	fx = f

func add(by, c: Dictionary, h: Dictionary) -> void:
	var g: Vector3 = by.ground()
	var o := {"by": by, "c": c, "h": h, "p": Vector2(g.x, g.z), "y": g.y, "d": by.dir, "t": 0.0, "u": 0.0, "hit": [], "end": false, "broke": false, "up": [], "beat": 0, "n": by.serial, "a0": by.cur.get("a0", 0.0)}
	l.append(o)
	if by.apex() & 1 == 1:      # 月牙極意：慢半拍再斬一次
		var q := h.duplicate()
		for k in ["wall", "knock", "stun", "stop"]:
			q.erase(k)
		q.dmg = h.dmg * 0.4
		q.roll = h.get("roll", 0.0) - 0.42
		l.append(o.merged({"h": q, "hit": [], "t": -ArtFx.ECHO, "n": -1, "dim": true}, true))

## 真正斬在眼前之前，先轉了幾弧度
static func lead(h: Dictionary) -> float:
	return 0.0 if h.get("full", false) else TAU * absf(h.get("spin", 0.0))

## 掃到第幾弧度了（從起點算起）。整個人在轉的時候，光要跟著身體轉的快慢走
static func swept(h: Dictionary, u: float) -> float:
	var s: float = absf(h.get("spin", 0.0))
	return 2.0 * h.w * u + TAU * s * (smoothstep(0.8, 2.1, 1.0 + u) - smoothstep(0.8, 2.1, 1.0)) / (smoothstep(0.8, 2.1, 2.0) - smoothstep(0.8, 2.1, 1.0))

## 掃到第 x 弧度時，光伸得多遠
static func reach(h: Dictionary, x: float) -> float:
	var a := lead(h)
	return h.r if x >= a else lerpf(minf(NEAR, h.r), h.r, pow(maxf(0.0, x / a), 5.0))

func step(dt: float) -> void:
	for i in range(l.size() - 1, -1, -1):
		var o: Dictionary = l[i]
		if o.by.serial == o.n and o.by.state == "atk" and o.u < 1.0:      # 還在揮：直接看動作做到哪裡，光才會黏著劍
			o.t = maxf(0.0, o.by.t - o.a0)
		else:
			o.t += dt
		if o.t < 0.0:
			continue
		var h: Dictionary = o.h
		var was: float = o.u
		o.u = clampf(o.t / h.T, 0.0, 1.0)
		if not o.end:
			_cut(o)
			_debris(o, was)
		if o.u >= 1.0 and not o.end:
			o.end = true
			_billow(o)
			if not o.hit.is_empty() and not o.by.remote and not o.has("dim"):      # 整刀砍完那一瞬間再頓一下；揮空就不頓
				fx.world.hitstop(h.get("hold", 0.08))
		var hang: float = h.get("hang", 0.34)
		if o.t > h.T + hang * 0.45 and not o.broke:
			o.broke = true
			_shatter(o)
		var life: float = h.T + hang
		var q: Dictionary = h.get("wall", {})
		if not q.is_empty():
			life = maxf(life, h.T + q.T + q.run + q.stay + 0.32)
			if o.t > h.T + q.T:
				_erupt(o, (o.t - h.T - q.T) / q.run)
		if o.t > life:
			l.remove_at(i)
			continue
		_draw(o)

## 這一刻光已經掃過的敵人，還沒打過的就打
func _cut(o: Dictionary) -> void:
	var h: Dictionary = o.h
	var by = o.by
	var turn: float = h.get("turn", 1.0)
	var now := swept(h, o.u)
	for e in fx.world.enemies:
		if not e.alive() or o.hit.has(e):
			continue
		var v: Vector2 = e.pos - o.p
		var far := v.length()
		if absf(e.y + e.hover + e.height * 0.5 - o.y - HIGH) > h.get("high", 1.8) + e.height * 0.3:
			continue
		if far - e.radius > h.r:
			continue
		if far > 0.7:
			var wide := asin(clampf(e.radius / far, 0.0, 1.0))
			var before := lead(h)
			var at: float = h.w - turn * o.d.angle_to(v)      # 從斬擊的起點算起，敵人在第幾弧度
			if h.get("full", false):
				at = fposmod(at, TAU)
			var on := false
			for x in [before + at, before + at - TAU] if before > 0.0 and at > 2.0 * h.w else [before + at]:      # 背後的在轉身那一圈就掃到
				on = on or x + wide >= 0.0 and x - wide <= now and x - wide <= swept(h, 1.0) and far - e.radius <= reach(h, x)
			if not on:
				continue
			if _walled(o, e.pos):
				continue
		var n: int = o.hit.size()
		o.hit.append(e)
		var out: Vector2 = v / far if far > 0.05 else o.d
		var along := Vector2(out.y, -out.x) * turn      # 劍走的方向
		var q := {"stop": h.get("stop", 0.05), "gash": Vector3(along.x, 0.12 * turn, along.y)}
		if not by.remote:
			var more: float = by.perk("pierce") * mini(n, 3 + int(by.perk("piercen")))      # 穿月：愈砍愈痛
			q.dmg = h.dmg * (1.0 + more / 100.0)
			if not o.has("dim"):
				by.mp = minf(100.0, by.mp + by.perk("wavemp"))
		by.hurt(e, h.merged(q, true), (out + along * 0.55).normalized(), o.c, far - e.radius > 3.5)

## 中間隔著岩壁就砍不到（樹擋不住這一刀）
func _walled(o: Dictionary, to: Vector2) -> bool:
	var n := int(o.p.distance_to(to) / 0.8)
	for i in range(1, n):
		var q: Vector2 = o.p.lerp(to, float(i) / n)
		if Forest.height(q.x, q.y) > o.y + 1.6 or q.x > Cave.X0 and Cave.wall(q.x, q.y) < 0.05:
			return true
	return false

## 光刃沿著斬痕一路炸過去，炸到第 f 成。炸到誰，誰再吃一下
func _erupt(o: Dictionary, f: float) -> void:
	var h: Dictionary = o.h
	var by = o.by
	var span := _span(h)
	while o.beat < 4 and f >= o.beat / 4.0:
		var d: Vector2 = o.d.rotated(_angle(o, lead(h) + span * (o.beat + 0.5) / 4.0))
		var c: Vector2 = o.p + d * h.r * 0.9
		by.snd("crash", 0.62 + 0.09 * o.beat, -5.0)
		fx.world.fx.dust(c.x, c.y, 5, 0.6)
		for i in 7:      # 往上噴的碎光
			var w: Vector2 = o.p + o.d.rotated(_angle(o, lead(h) + span * (o.beat + randf()) / 4.0)) * h.r * 0.92
			fx.world.fx.add(Forest.ground(w.x, w.y) + Vector3(0, 0.3, 0), Vector3(d.x * randf_range(0, 3), randf_range(3.5, 9.0), d.y * randf_range(0, 3)), randf_range(0.06, 0.15), randf_range(0.4, 0.9), Color.WHITE if randf() < 0.5 else BLAZE[randi() % 2], -9.0, 0.6)
		by.quake(0.4)
		o.beat += 1
	if f > 1.0 + h.wall.stay / h.wall.run:      # 已經在散了，走進去也不會被打到
		return
	for e in fx.world.enemies:
		if not e.alive() or o.up.has(e) or absf(e.y + e.hover + e.height * 0.5 - o.y - HIGH) > h.wall.get("high", h.get("high", 1.8)) + e.height * 0.3:
			continue
		var v: Vector2 = e.pos - o.p
		var at: float = h.w - h.get("turn", 1.0) * o.d.angle_to(v)
		if h.get("full", false):
			at = fposmod(at, TAU)
		if v.length() - e.radius > h.r + 1.0 or v.length() > 0.7 and (at < 0.0 or at > span) or at / span > f or _walled(o, e.pos):
			continue
		o.up.append(e)
		by.hurt(e, h.wall.merged({"stop": 0.03, "gash": Vector3(0, 1, 0)}), v.normalized() if v.length() > 0.05 else o.d, o.c, true)

# ---------- 畫面 ----------
## 這一斬的平面：[圓心, 往前, 往右, 厚度方向]
func _plane(o: Dictionary) -> Array:
	var f := Vector3(o.d.x, 0, o.d.y)
	var s := Vector3(-o.d.y, 0, o.d.x).rotated(f, o.h.get("roll", 0.0))
	var t := (f + Vector3.UP * (0.0 if o.h.get("full", false) else RIM)).normalized()
	var u := s.cross(t)
	return [Vector3(o.p.x, o.y + HIGH, o.p.y), t, s, u if u.y > 0.0 else -u]

## 平面上角度 a（正的在右邊）、離圓心 r 的點。地勢高起來的地方跟著抬高，才不會埋進土裡
func _at(b: Array, a: float, r: float) -> Vector3:
	var q: Vector3 = b[0] + (b[1] * cos(a) + b[2] * sin(a)) * r
	q.y = maxf(q.y, Forest.height(q.x, q.z) + 0.25)
	return q

func _angle(o: Dictionary, x: float) -> float:
	return (o.h.w - x) * o.h.get("turn", 1.0)

## 正式斬在眼前的那一段有幾弧度
static func _span(h: Dictionary) -> float:
	return TAU if h.get("full", false) else 2.0 * float(h.w)

## 光掃過去的時候，草屑與塵土跟著被帶起來
func _debris(o: Dictionary, was: float) -> void:
	var h: Dictionary = o.h
	var w0 := swept(h, was)
	var w1 := swept(h, o.u)
	var turn: float = h.get("turn", 1.0)
	var n := ceili((w1 - w0) * (4.0 if o.has("dim") else 11.0))
	var col := ArtFx.el(h)
	var bit := Color("6b6259") if o.p.x > Cave.X0 else Fx.LEAF      # 礦坑裡沒有草，飛的是碎石
	for i in n:
		var x := lerpf(w0, w1, (i + randf()) / n)
		var d: Vector2 = o.d.rotated(_angle(o, x))
		var along := Vector2(d.y, -d.x) * turn
		var r: float = reach(h, x) * sqrt(randf_range(0.06, 1.0))
		var q: Vector2 = o.p + d * r
		var y := Forest.height(q.x, q.y)
		if y > o.y + 1.6:
			continue
		var v := along * randf_range(3.0, 8.0) + d * randf_range(1.5, 5.0)
		fx.world.fx.add(Vector3(q.x, y + 0.15, q.y), Vector3(v.x, randf_range(1.5, 4.5), v.y), randf_range(0.05, 0.13), randf_range(0.5, 1.0), bit if randf() < 0.75 else col[1], -7.0, 1.3)
		if i % 3 == 0:
			fx.world.fx.dust(q.x, q.y, 1, 0.55)

## 斬完那一下，身體兩側的塵土被風壓掀起來
func _billow(o: Dictionary) -> void:
	if o.has("dim") or lead(o.h) <= 0.0 and not o.h.get("full", false):
		return
	for i in 12:
		var d := Vector2.from_angle(i * TAU / 12.0)
		var q: Vector2 = o.p + d * randf_range(1.3, 2.2)
		var g := Forest.ground(q.x, q.y)
		fx.world.fx.add(g + Vector3(0, 0.2, 0), Vector3(d.x * 2.4, randf_range(0.4, 1.3), d.y * 2.4), randf_range(0.14, 0.28), randf_range(0.45, 0.8), Fx.lit(Color(0.72, 0.66, 0.48, 0.7), q.x, q.y), 0.0, 2.6, 1.2)

## 半月撐不住了，沿著外緣碎成一片一片
func _shatter(o: Dictionary) -> void:
	var h: Dictionary = o.h
	var b := _plane(o)
	var col := ArtFx.el(h)
	var full := swept(h, 1.0)
	var span := _span(h)
	for i in 10 if o.has("dim") else 26:
		var a := _angle(o, full - span * randf_range(0.06, 0.94))
		var q := _at(b, a, h.r * randf_range(0.78, 1.0))
		var out: Vector3 = (q - b[0]).normalized()
		fx.world.fx.add(q, out * randf_range(0.6, 2.6) + Vector3(0, randf_range(-0.2, 1.4), 0), randf_range(0.05, 0.13), randf_range(0.35, 0.8), col[1] if randf() < 0.5 else col[0], -1.2, 1.6)

func _draw(o: Dictionary) -> void:
	var h: Dictionary = o.h
	var b := _plane(o)
	var un: Vector3 = b[3]
	var col := ArtFx.el(h)
	var dim: bool = o.has("dim")
	if dim:
		col = [col[0].darkened(0.28), col[0]]
	var deep: Color = col[0].darkened(0.18)
	deep.s = minf(1.0, deep.s * 1.4)
	var hot: Color = col[1] if dim else Color.WHITE
	var u: float = o.u
	var v := clampf((o.t - h.T) / h.get("hang", 0.34), 0.0, 1.0)      # 掃完之後，光慢慢散掉
	var whole: bool = h.get("full", false)
	var before := lead(h)
	var head := swept(h, u)
	if before > 0.0 and not dim:
		_eddy(o, head, v)
	if v < 1.0:
		var a := (1.0 - v * v * v) * (0.75 if dim else 1.0)
		var tail := maxf(0.0, head - TAU * 0.86)
		if not whole:      # 轉身那一圈先收掉，只留眼前的半月
			tail = lerpf(tail, before, smoothstep(0.0, 0.22, v)) if before > 0.0 else 0.0
		tail = lerpf(tail, head, 0.6 * v * v * v)
		var R: float = h.r * (0.95 + 0.05 * u + 0.05 * sqrt(v))
		var set := smoothstep(0.55, 1.0, u) if before <= 0.0 else smoothstep(0.0, 0.22, v)
		var n := maxi(4, ceili((head - tail) / 0.13))
		var p := []
		for i in n + 1:
			var x := lerpf(tail, head, float(i) / n)
			var k0 := 1.0 if whole else pow(maxf(0.0, cos(clampf((x - before) / h.w - 1.0, -1.0, 1.0) * PI * 0.47)), 0.6)
			var k1 := pow(clampf((x - tail) / maxf(0.3, head - tail), 0.0, 1.0), 0.75)      # 還在掃：頭粗尾細
			var k := lerpf(k1, k0 * (k1 if whole else 1.0), set)
			var an := _angle(o, x)
			var rr: float = reach(h, x) / h.r * R
			var th: float = rr * (0.62 if x >= before else 0.52) * (1.0 - smoothstep(0.10, 1.0, v))      # 裡面先散，最後只剩外緣一道
			var lick := 0.72 + 0.22 * sin(x * 9.0 + o.t * 38.0) + 0.14 * sin(x * 17.0 - o.t * 51.0)
			var q0 := _at(b, an, rr)
			p.append([q0, _at(b, an, rr - th * k * 0.36) + un * rr * 0.030 * k, _at(b, an, rr - th * k * 0.36) - un * rr * 0.030 * k, _at(b, an, rr - th * k), _at(b, an, maxf(rr * 0.10, rr - th * k * 1.7)),
				q0 + Vector3(0, rr * 0.10 * k * lick * (1.0 - 0.6 * v), 0) + (q0 - b[0]).normalized() * rr * 0.05 * k, fx.gm if x >= before else fx.gn])
		var e0 := Color(col[0], 0.0)
		for i in n:      # 由裡到外疊：淡淡一整片、往上竄的光幕、藍的刃身、白的刃口
			var q: Array = p[i]
			var r: Array = p[i + 1]
			var gm: GlowMesh = q[6]
			gm.quad(q[3], r[3], r[4], q[4], Color(deep, 0.24 * a * (1.0 - v)), Color(deep, 0.0))
			if not dim:
				gm.quad(q[0], r[0], r[5], q[5], Color(col[0].lerp(col[1], 0.35), 0.62 * a), e0)
			for m in [1, 2]:
				gm.quad(q[m], r[m], r[3], q[3], Color(col[0], 1.05 * a), Color(deep, 0.24 * a))
		for i in n:
			var q: Array = p[i]
			var r: Array = p[i + 1]
			for m in [1, 2]:
				q[6].quad(q[0], r[0], r[m], q[m], Color(hot, 1.35 * a), Color(col[1].lerp(col[0], 0.3), 1.15 * a))
		for k in 3 if dim else 6:      # 刃身裡一道一道被拉長的流光
			var s0 := fposmod(sin((k + 1) * 12.9898) * 43758.5, 1.0)
			var far: float = (0.52 + 0.44 * s0) / h.r * R
			var x1 := head - (0.05 + 0.35 * fposmod(s0 * 7.7, 1.0)) * (0.4 + 0.6 * u)
			var x0 := maxf(tail, x1 - 0.5 - 0.9 * fposmod(s0 * 3.3, 1.0))
			var last := _at(b, _angle(o, x0), far * reach(h, x0))
			for j in 6:
				var x := lerpf(x0, x1, (j + 1) / 6.0)
				var q := _at(b, _angle(o, x), far * reach(h, x))
				var w := R * 0.007 * (j + 1) / 6.0 + 0.006
				fx.gm.quad(last - un * w, last + un * w, q + un * w * 1.2, q - un * w * 1.2, Color(col[1], 0.9 * a * j / 6.0), Color(hot, 1.1 * a * (j + 1) / 6.0))
				last = q
		if u < 1.0 or v < 0.16:      # 從劍身伸出去的那一大把光刃
			_long(o, b, _angle(o, head), reach(h, head) / h.r * R, col, hot, (1.0 - v / 0.16) * (0.6 if dim else 1.0))

## 轉身那一圈在地上捲起的亮痕，斬完還留一下子
func _eddy(o: Dictionary, head: float, v: float) -> void:
	var a := 1.0 - smoothstep(0.35, 1.0, v)
	if a <= 0.0:
		return
	var h: Dictionary = o.h
	var before := lead(h)
	for k in 2:
		var x0: float = before * [0.10, 0.52][k]
		var x1 := minf(head, before * [0.62, 0.96][k])
		if x1 <= x0:
			continue
		var n := maxi(3, ceili((x1 - x0) / 0.22))
		var last := []
		for i in n + 1:
			var f := float(i) / n
			var x := lerpf(x0, x1, f)
			var d: Vector2 = o.d.rotated(_angle(o, x))
			var r: float = reach(h, x) * [0.86, 0.72][k] + 0.25 * v
			var w: float = [0.62, 0.48][k] * sin(PI * pow(f, 0.7) * 0.94 + 0.06)
			var p: Vector2 = o.p + d * r
			var q: Vector2 = o.p + d * (r - w)
			var g := Forest.ground(p.x, p.y) + Vector3(0, 0.10 + 0.32 * w, 0)
			var now := [g, Forest.ground(q.x, q.y) + Vector3(0, 0.08, 0), g.lerp(Forest.ground(q.x, q.y) + Vector3(0, 0.1, 0), 0.4)]
			if not last.is_empty() and absf(now[0].y - last[0].y) < 0.8:
				fx.gn.quad(last[0], now[0], now[1], last[1], Color(BLAZE[1], 0.95 * a), Color(BLAZE[1], 0.10 * a))
				fx.gn.quad(last[0], now[0], now[2], last[2], Color(Color.WHITE, a), Color(BLAZE[1], 0.7 * a))
			last = now

## 光刃：根部接著手上的劍，愈往外愈寬，到刃尖收掉
func _long(o: Dictionary, b: Array, an: float, R: float, col: Array, hot: Color, a: float) -> void:
	var gm := fx.gm
	var from: Vector3 = o.by.blade() * Vector3(0, 0, 0.25)
	if from.distance_to(b[0]) > 2.2:
		from = b[0]
	var side: Vector3 = (b[2] * cos(an) - b[1] * sin(an)).normalized()
	for lay in [[1.0, col[0], 0.75], [0.46, hot, 1.4]]:
		for ax in [side, b[3]]:
			var last := from
			var w0: float = 0.05 * lay[0]
			for j in 5:
				var x := (j + 1) / 5.0
				var q := from.lerp(_at(b, an, R * 1.03), x)
				var w1: float = R * 0.052 * lay[0] * [0.55, 0.85, 1.0, 0.8, 0.0][j]
				gm.quad(last - ax * w0, last + ax * w0, q + ax * w1, q - ax * w1, Color(lay[1], lay[2] * a), Color(lay[1], lay[2] * a))
				last = q
				w0 = w1

## 光刃畫在地上的斬痕後面，斬痕才不會蓋在光上面
func blades() -> void:
	for o in l:
		if not o.h.get("wall", {}).is_empty():
			_blades(o, ArtFx.el(o.h))

## 沿著斬痕炸起來的光刃：外面一道又高又尖，裡面一道矮的，底下連成一整片。剛炸開時帶火光，要散的時候退成月色
func _blades(o: Dictionary, col: Array) -> void:
	var h: Dictionary = o.h
	var q: Dictionary = h.wall
	var t: float = o.t - h.T - q.T
	if t <= 0.0:
		return
	var span := _span(h)
	var turn: float = h.get("turn", 1.0)
	for i in 7:      # 夾在光刃裡的爆光
		var z: float = (t - q.run * (i + 0.5) / 7.0 - 0.03) / 0.26
		if z <= 0.0 or z >= 1.0:
			continue
		var d: Vector2 = o.d.rotated(_angle(o, lead(h) + span * (i + 0.5) / 7.0))
		var c := Forest.ground(o.p.x + d.x * h.r * 0.95, o.p.y + d.y * h.r * 0.95)
		if c.y > o.y + 1.6:
			continue
		var big: float = q.tall * [0.62, 0.44, 0.70, 0.50, 0.72, 0.44, 0.58][i] * (0.35 + 0.65 * sqrt(z))
		c.y += q.tall * 0.22
		for lay in [[1.0, BLAZE[0], 0.9], [0.62, BLAZE[1], 1.1]]:
			for j in 9:      # 往外迸的尖芒，長短不一
				var an := i * 1.7 + j * TAU / 9.0
				var far: float = big * lay[0] * (0.62 + 0.38 * sin(j * 2.6 + i * 1.3))
				var out: Vector3 = (fx.gm.cam.x * cos(an) + fx.gm.cam.y * sin(an) * 0.8) * far
				fx.gm.spindle(c - out * 0.35, c + out, big * 0.16 * lay[0] * (1.0 - z), lay[1], lay[2] * (1.0 - z * z))
	for row in [[0.50, 0.30, 7.0], [0.92, 1.0, 9.0]]:      # 離多遠、多高、半圈有幾個尖
		var n := ceili(span / PI * row[2])
		var l := []
		for i in n * PEAK.size() + 1:
			var m: int = i / PEAK.size()
			var c: Array = PEAK[i % PEAK.size()]
			var f: float = (m + c[0]) / n
			var z: float = t - q.run * f
			var a := 1.0 - smoothstep(q.stay, q.stay + 0.30, z)
			var d: Vector2 = o.d.rotated(_angle(o, lead(h) + span * f))
			var at: Vector2 = o.p + d * h.r * row[0]
			var g := Forest.ground(at.x, at.y)
			if z <= 0.0 or a <= 0.0 or g.y > o.y + 1.6 or f > 1.0:
				l.append(null)
				continue
			var seed := fposmod(sin(m * 12.9898 + row[0] * 78.233) * 43758.5, 1.0)
			var big: float = ([1.0, 0.58, 0.84, 0.50][m % 4] + 0.16 * seed) * (1.0 if h.get("full", false) else 0.58 + 0.42 * sin(PI * f))
			var tall: float = q.tall * row[1] * (c[1] * big if c[1] > 0.6 else c[1] * (0.35 + 0.55 * big))
			tall *= (1.0 - pow(1.0 - minf(1.0, z / 0.11), 3.0)) * (1.0 + 0.12 * z / q.stay) * (0.94 + 0.06 * sin(o.t * 34.0 + i * 1.7))
			var bend: Vector3 = (Vector3(d.y, 0, -d.x) * turn * (0.30 + 0.25 * seed) + Vector3(d.x, 0, d.y) * 0.20) * tall * c[1]
			l.append([g - Vector3(0, 0.1, 0), Vector3(0, tall, 0) + bend, a, z])
		fx.flames(l, 1.16, BLAZE[0], BLAZE[0], 0.9, 0.30)
		fx.flames(l, 1.0, BLAZE[1], col[0], 1.15, q.stay)
		fx.flames(l, 0.80, Color.WHITE, col[1], 1.3, q.stay + 0.2)
