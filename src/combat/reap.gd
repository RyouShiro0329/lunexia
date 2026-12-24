class_name Reap
extends RefCounted
## 原地的大範圍斬擊：一刀甩過去，光從身後捲出來、橫掃眼前一大片，不會往前飛。斬過的地方再炸起一整排光刃。
## 光掃到誰就打誰，所以整排敵人是一個接一個被斬開的。
## 參數：r 多遠、w 左右各張開幾弧度、T 幾秒掃完、hang 光在原地留多久、roll 斜幾弧度、turn 1 從右往左／-1 從左往右、high 上下打得到多高、
##   pre 光從斬擊起點再往前幾弧度就開始捲（只有畫面，不打人）、full 掄滿一圈、stop 每打中一個頓幾秒（一般不要，刀才不會一頓一頓的）、hold 有砍到人的話整刀砍完再頓幾秒、
##   wall 沿著斬痕一根接一根炸起來的光刃 {T 斬完幾秒開始, run 幾秒炸完一排, stay 每根站多久, tall 看起來多高, high 打得到多高（沒寫就和斬擊一樣）, 其他是命中欄位}

const RIM := 0.05                ## 遠的那一緣抬高多少，從背後看才看得出是一整片
const HIGH := 0.9                ## 斬在離地多高的地方
const BLAZE := [Color("ff9d3a"), Color("ffe79a")]      ## 光刃剛炸起來的顏色：火光、刃緣
## 同一刀的四種畫法，只差在特效，打的範圍、傷害、節奏都一樣。主人挑定之後只留一種。
## in、out 光帶的內外緣（相對於 r）、lift 外緣抬高多少、hang 沒有光刃接手時留多久、col 主色、fade 不等光刃、自己先散、curtain 立起來的焰幕
const LOOKS := [
	{"name": "甲 氣流", "in": 0.54, "out": 1.04, "lift": 0.10, "hang": 0.34, "col": Color("46c4f4")},
	{"name": "乙 銳月", "in": 0.66, "out": 1.03, "lift": 0.08, "hang": 0.26, "col": Color("3f9cf2"), "fade": true},
	{"name": "丙 重鋼", "in": 0.30, "out": 1.02, "lift": 0.03, "hang": 0.22, "col": Color("a9c4e4"), "fade": true},
	{"name": "丁 月焰", "in": 0.98, "out": 1.04, "lift": 0.40, "hang": 0.40, "col": Color("52b4ff"), "curtain": true},
]
static var look := 0

const EDDY := Color("ffe28a")    ## 腳邊跟著捲起來的氣流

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

## 掃到第幾弧度了（從斬擊的起點算起，還在身後捲的時候是負的）
static func swept(h: Dictionary, u: float) -> float:
	var p: float = h.get("pre", 0.0)
	return (p + _span(h)) * u - p

func step(dt: float) -> void:
	if not l.is_empty():      # 重擊的色散會把這麼亮的光染成彩虹，斬的時候壓低
		fx.world.punch = minf(fx.world.punch, 0.15)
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
			if not o.hit.is_empty() and not o.by.remote and not o.has("dim"):      # 整刀砍完那一瞬間再頓一下；揮空就不頓
				fx.world.hitstop(h.get("hold", 0.06))
		var hang: float = h.get("hang", 0.34)
		if o.t > h.T + hang * 0.45 and not o.broke:
			o.broke = true
			_shatter(o)
		var life: float = h.T + hang
		var q: Dictionary = h.get("wall", {})
		if not q.is_empty():
			life = maxf(life, h.T + q.T + q.run + q.stay + 0.6)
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
	var got := []
	for e in fx.world.enemies:
		if not e.alive() or o.hit.has(e):
			continue
		var v: Vector2 = e.pos - o.p
		var far := v.length()
		if absf(e.y + e.hover + e.height * 0.5 - o.y - HIGH) > h.get("high", 1.8) + e.height * 0.3:
			continue
		if far - e.radius > h.r:
			continue
		var at := -1.0
		if far > 0.7:
			var wide := asin(clampf(e.radius / far, 0.0, 1.0))
			at = h.w - turn * o.d.angle_to(v)      # 從斬擊的起點算起，敵人在第幾弧度
			if h.get("full", false):
				at = fposmod(at, TAU)
			if at + wide < 0.0 or at - wide > now or _walled(o, e.pos):
				continue
		got.append([at, e, v, far])
	got.sort_custom(func(a, b): return a[0] < b[0])      # 一格就掃到好幾隻的時候，照刀經過的先後算
	for g in got:
		var e = g[1]
		var v: Vector2 = g[2]
		var far: float = g[3]
		var n: int = o.hit.size()
		o.hit.append(e)
		var out: Vector2 = v / far if far > 0.05 else o.d
		var along := Vector2(out.y, -out.x) * turn      # 劍走的方向
		var q := {"stop": h.get("stop", 0.0), "gash": Vector3(along.x, 0.12 * turn, along.y)}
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
		var d: Vector2 = o.d.rotated(_angle(o, span * (o.beat + 0.5) / 4.0))
		var c: Vector2 = o.p + d * h.r * 0.9
		by.snd("crash", 0.62 + 0.09 * o.beat, -5.0)
		for i in 7:      # 往上噴的碎光
			var w: Vector2 = o.p + o.d.rotated(_angle(o, span * (o.beat + randf()) / 4.0)) * h.r * 0.92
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
		by.hurt(e, h.wall.merged({"stop": 0.0, "gash": Vector3(0, 1, 0)}), v.normalized() if v.length() > 0.05 else o.d, o.c, true)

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
	var g := Forest.height(q.x, q.z) + 0.25      # 慢慢貼上地面，不要折一個角
	var k := clampf(0.5 + 0.5 * (q.y - g) / 1.8, 0.0, 1.0)
	q.y = lerpf(g, q.y, k) + 1.8 * k * (1.0 - k)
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
		var r: float = h.r * sqrt(randf_range(0.06, 1.0))
		var q: Vector2 = o.p + d * r
		var y := Forest.height(q.x, q.y)
		if y > o.y + 1.6:
			continue
		var v := along * randf_range(3.0, 8.0) + d * randf_range(1.5, 5.0)
		fx.world.fx.add(Vector3(q.x, y + 0.15, q.y), Vector3(v.x, randf_range(1.5, 4.5), v.y), randf_range(0.05, 0.13), randf_range(0.5, 1.0), bit if randf() < 0.75 else col[1], -7.0, 1.3)

## 半月撐不住了，沿著外緣碎成一片一片
func _shatter(o: Dictionary) -> void:
	var h: Dictionary = o.h
	var b := _plane(o)
	var col := ArtFx.el(h)
	var span := _span(h)
	for i in 10 if o.has("dim") else 26:
		var a := _angle(o, span * randf_range(0.06, 0.94))
		var q := _at(b, a, h.r * randf_range(0.78, 1.0))
		var out: Vector3 = (q - b[0]).normalized()
		fx.world.fx.add(q, out * randf_range(0.6, 2.6) + Vector3(0, randf_range(-0.2, 1.4), 0), randf_range(0.05, 0.13), randf_range(0.35, 0.8), col[1] if randf() < 0.5 else col[0], -1.2, 1.6)

func _draw(o: Dictionary) -> void:
	var h: Dictionary = o.h
	var b := _plane(o)
	var dim: bool = o.has("dim")
	var k: Dictionary = LOOKS[look]
	var col: Color = k.col if h.get("el", "moon") == "moon" else ArtFx.el(h)[0]
	var up: Vector3 = b[3]
	# 外緣一大道、劍身旁邊再一小道
	_sweep(o, col, 0.0, k.hang, 0.55 if dim else 1.0, func(an: float, x: float):
		var R: float = h.r * lerpf(0.52, 1.0, smoothstep(-1.6, 0.3, x))      # 身後繞得近，甩到眼前才放到最遠
		return [_at(b, an, R * k.in) - up * (0.45 if k.has("curtain") else 0.0), _at(b, an, R * k.out) + up * R * k.lift * smoothstep(-1.2, 0.6, x)])
	if dim:
		return
	_sweep(o, col, 0.01, 0.24, 0.9, func(an: float, x: float):
		if k.has("curtain"):
			return [_at(b, an, h.r * 0.42) - up * 0.3, _at(b, an, h.r * 0.45) + up * h.r * 0.12]
		return [_at(b, an, h.r * lerpf(0.47, 0.26, (1.0 - k.in) / 0.46)), _at(b, an, h.r * 0.47)])
	_eddy(o, b)
	if not h.get("wall", {}).is_empty():
		_blades(o, col)

## 沿著刀勢拖出一條氣流：at 傳回 [內緣, 外緣]，late 慢幾秒、hang 每一段留多久。身後那一段一閃就沒，不會賴在鏡頭前面
func _sweep(o: Dictionary, col: Color, late: float, hang: float, a: float, at: Callable) -> void:
	var h: Dictionary = o.h
	var t: float = o.t - late
	if t <= 0.0:
		return
	var x0: float = -h.get("pre", 0.0)
	var x1 := swept(h, minf(1.0, t / h.T))
	var q: Dictionary = h.get("wall", {})
	var l := []
	for i in maxi(5, ceili((x1 - x0) / 0.10)) + 1:
		var x := lerpf(x0, x1, float(i) / maxi(5, ceili((x1 - x0) / 0.10)))
		var was: float = h.T * (x - x0) / (_span(h) - x0)      # 刀經過這裡的時間
		var stay: float = hang if q.is_empty() or LOOKS[look].has("fade") else h.T + q.T + q.run * clampf(x / _span(h), 0.0, 1.0) + 0.09 - was      # 光一直亮著，等光刃炸到這裡才被吞掉
		var gone: float = (t - was) / lerpf(0.11, stay, smoothstep(-0.9, 0.1, x))
		if gone < 1.0:
			l.append([x, gone])
	for i in l.size():
		var x: float = l[i][0]
		var w: Array = at.call(_angle(o, x), x)
		fx.sm.rung(w[0], w[1], x + o.d.x * 7.0 + late * 90.0, Vector2(maxf(0.0, l[i][1] - 0.45) / 0.55, minf(x1 - x, x - l[0][0]) / 0.75), Color(col, a), i > 0)

## 刀風把腳邊的氣焰也帶著捲出去：貼著地面、慢半拍跟在刀後面
func _eddy(o: Dictionary, b: Array) -> void:
	var h: Dictionary = o.h
	var x0: float = -h.get("pre", 0.0)
	for i in 47:
		var f := i / 46.0
		var x := lerpf(x0, _span(h), f)
		var a := _angle(o, x)
		var d: Vector3 = b[1] * cos(a) + b[2] * sin(a)
		var p := Forest.ground(o.p.x + d.x * 0.8, o.p.y + d.z * 0.8) + Vector3(0, 0.12, 0)
		var q := Forest.ground(o.p.x + d.x * 3.6, o.p.y + d.z * 3.6)
		fx.bm.rung(p, q + Vector3(0, 1.0, 0), f * 11.0 + 50.0, Vector2(o.t - 0.03 - h.T * f, 0.16), Color(EDDY, 0.35 + 0.65 * sin(PI * f)), i > 0)

## 沿著斬痕炸起來的光刃：外面一道又高又尖，裡面一道矮的。剛炸開時帶火光，要散的時候退成月色
func _blades(o: Dictionary, col: Color) -> void:
	var h: Dictionary = o.h
	var q: Dictionary = h.wall
	var t: float = o.t - h.T - q.T
	if t <= 0.0:
		return
	var span := _span(h)
	for row in [[0.48, 0.34, 7.0], [0.93, 1.25, 5.0]]:      # 離多遠、多高、半圈有幾根刺
		var n := ceili(span / 0.09)
		var link := false
		for i in n + 1:
			var f := float(i) / n
			var z: float = t - q.run * f
			var d: Vector2 = o.d.rotated(_angle(o, span * f))
			var g := Forest.ground(o.p.x + d.x * h.r * row[0], o.p.y + d.y * h.r * row[0])
			if z <= -0.03 or z > q.stay + 0.6 or g.y > o.y + 1.6:
				link = false
				continue
			var top: Vector3 = (Vector3.UP + Vector3(d.x, 0, d.y) * 0.18) * q.tall * row[1]
			fx.bm.rung(g - Vector3(0, 0.12, 0), g + top, span * f / PI * row[2] + row[0] * 31.0, Vector2(z, q.stay), Color(col, 1.0 if h.get("full", false) else 0.15 + 0.85 * pow(sin(PI * f), 0.6)), link)
			link = true
