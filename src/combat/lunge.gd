class_name Lunge
extends RefCounted
## 貫月：平舉重劍往前衝，劍尖頂著一路上的小型敵人一起走，停下來再把整把劍捅穿出去。整招只有一條直線，光貼在劍上，不會自己飛出去。
## 事件叫 lunge，用 k 分種類：
##   run     跟著 dash 一起放：接下來 T 秒，劍尖碰到誰就頂著誰走 {T, reach 劍尖離人多遠, w 兩側多寬, 命中欄位}。頂到頭目、撞上岩壁就停，直接接下一個動作
##   thrust  把劍捅到底：前方 r 公尺、兩側 w 公尺內的一起貫穿 {r, w, 命中欄位}，地面跟著被劃開一條直溝。
##           load 衝刺時每撞上一隻，這一劍多痛幾成（最多算 FULL 隻，頂到頭目或岩壁直接算滿）；erupt 捅穿之後整條溝沿路炸開 {命中欄位}

const TRAIL := 0.30              ## 劍尖排開的風留多久
const STAY := 0.26               ## 捅出去的那道光亮多久
const FULL := 3                  ## 衝撞的力道最多算幾隻
const LATE := 0.20               ## 捅穿之後幾秒，溝才從腳邊開始炸
const RUN := 30.0                ## 沿著溝炸過去每秒幾公尺
const BURN := 0.34               ## 炸起來的光燒多久

var fx: ArtFx
var l: Array = []
var pins: Array = []
var _force := {}                 ## 這一次衝刺撞上幾隻，留給後面的捅穿用

func _init(f: ArtFx) -> void:
	fx = f

func clear() -> void:
	l.clear()
	pins.clear()
	_force.clear()

func add(by, c: Dictionary, h: Dictionary) -> void:
	var o := {"by": by, "c": c, "h": h, "t": 0.0, "n": by.serial, "d": by.dir, "p": by.pos, "y": by.y, "hit": 0}
	if h.k == "run":
		_force[by] = 0
		l.append(o.merged({"on": true, "at": [], "met": [], "got": [], "last": by.pos, "feet": [Vector3.ZERO, Vector3.ZERO], "u": randf() * 40.0}))
	else:
		_pierce(o)
		pins.append(o)

func step(dt: float) -> void:
	if not l.is_empty() or not pins.is_empty():      # 色散會把光染成彩虹
		fx.world.punch = minf(fx.world.punch, 0.15)
	for i in range(l.size() - 1, -1, -1):
		if not _run(l[i], dt):
			l.remove_at(i)
	for i in range(pins.size() - 1, -1, -1):
		pins[i].t += dt
		if pins[i].t < STAY:
			_pin(pins[i])
		if not (_erupt(pins[i]) if pins[i].h.has("erupt") else pins[i].t < STAY):
			pins.remove_at(i)

# ---------- 衝 ----------
func _run(o: Dictionary, dt: float) -> bool:
	var by = o.by
	o.t += dt
	if o.on and (o.t > o.h.T or not fx.world.players.has(by) or not by.doing(o.n)):
		o.on = false
	if o.on:
		var x: Transform3D = by.blade()
		o.at.append([x * Vector3(0, 0, 1.55), o.t])
		_push(o, dt)
		fx.hurls._charged(o, minf(1.0, o.t / 0.12))
		var side := Vector2(-o.d.y, o.d.x)
		for i in 2:      # 兩隻腳把土蹬起來
			var q: Vector2 = by.pos - o.d * 0.2 + side * [0.18, -0.18][i]
			fx.hurls.furrow(o.feet, i, Forest.ground(q.x, q.y), -o.d, 0.20)
		for i in 3:      # 腳後面揚起一大片土
			var q: Vector2 = by.pos - o.d * randf_range(0.2, 0.7) + side * randf_range(-0.3, 0.3)
			fx.rubble._clod(Forest.ground(q.x, q.y), Vector3(-o.d.x * randf_range(1.0, 5.0) + side.x * randf_range(-1.5, 1.5), randf_range(1.5, 4.8), -o.d.y * randf_range(1.0, 5.0) + side.y * randf_range(-1.5, 1.5)), randf_range(0.06, 0.17))
		fx.world.fx.dust(by.pos.x - o.d.x * 0.5, by.pos.y - o.d.y * 0.5, 2, 0.55)
	_wind(o)
	return o.on or not o.at.is_empty() and o.t - o.at[-1][1] < TRAIL

func _push(o: Dictionary, dt: float) -> void:
	var by = o.by
	var h: Dictionary = o.h
	var side := Vector2(-o.d.y, o.d.x)
	var mine: bool = not by.remote
	for e in fx.world.enemies:
		if not e.alive() or o.met.has(e) or absf(e.y - by.y) > 1.6:
			continue
		var v: Vector2 = e.pos - by.pos
		var f: float = v.dot(o.d)
		if f < -0.3 or f - e.radius > h.reach or absf(v.dot(side)) > h.w + e.radius * 0.6:
			continue
		o.met.append(e)
		_force[by] = FULL if e.boss else mini(FULL, o.met.size())
		if mine:
			fx.rubble._hit(o, e, h.merged({"gash": Vector3(o.d.x, 0.1, o.d.y), "stop": 0.12 if e.boss else (0.05 if o.met.size() == 1 else 0.0)}), o.d, false)      # 一口氣衝過去，不能每撞到一隻就頓一下
			fx.rubble._sip(by)
		by.snd("thud", 0.6, 3.0)
		fx.star(e.at() + Vector3(-o.d.x * e.radius, e.height * 0.5, -o.d.y * e.radius), 0.8, Color("fff3cf"))
		if e.boss:
			_stop(o)
			return
		if mine and e.alive() and not e.ghost and not e.flying:
			o.got.append({"e": e, "s": clampf(v.dot(side), -0.7, 0.7) * 0.6, "f": h.reach + 0.18 * o.got.size(), "feet": [Vector3.ZERO, Vector3.ZERO]})
	for g in o.got:
		var e = g.e
		if not e.alive():
			continue
		var to: Vector2 = by.pos + o.d * g.f + side * g.s
		var was: Vector2 = e.pos
		fx._drag(e, was.lerp(to, 1.0 - exp(-40.0 * dt)))
		if e.state != "stun":
			e.set_state("stun")
		e.t = 0.2
		_brace(e, o.d, -0.32 * minf(1.0, o.t / 0.15))
		for i in 2:      # 四隻腳撐在地上，還是被推著犁過去
			var q: Vector2 = e.pos + side * [0.6, -0.6][i] * e.radius
			fx.hurls.furrow(g.feet, i, Forest.ground(q.x, q.y), o.d, 0.19)
		if (e.pos - by.pos).dot(o.d) < g.f - 0.9 and (e.pos - was).dot(o.d) < 1.0 * dt:      # 被頂到岩壁上，走不動了
			_jam(o)
			return
	if mine and o.t > 0.12 and (by.pos - o.last).dot(o.d) < 1.0 * dt:      # 自己撞上岩壁或走到懸崖邊
		_jam(o)
	elif mine and o.t > 0.12 and by._dash.is_empty():      # 衝完了，馬上捅。不能照固定秒數切，畫面更新慢的時候會衝到一半就停下來
		by.t = maxf(by.t, by.cur.dur - 0.001)
	o.last = by.pos

## 被頂得往後仰：前腳離地，後腳還撐著
func _brace(e, d: Vector2, a: float) -> void:
	var r: Node3D = e.root()
	var q := Basis(Vector3(d.y, 0, -d.x), -a)
	r.transform = Transform3D(q * r.basis, r.position + Vector3(0, 0.12, 0))

## 撞上岩壁：力道全部壓在劍上
func _jam(o: Dictionary) -> void:
	var by = o.by
	_force[by] = FULL
	by.snd("crash", 0.6, 0.0)
	for i in 10:
		var q: Vector2 = by.pos + o.d * (o.h.reach + 0.4)
		fx.rubble._clod(Vector3(q.x, by.y + randf_range(0.3, 1.2), q.y), Vector3(-o.d.x * randf_range(1.0, 4.0) + randf_range(-2.0, 2.0), randf_range(1.0, 4.5), -o.d.y * randf_range(1.0, 4.0) + randf_range(-2.0, 2.0)), randf_range(0.06, 0.15))
	_stop(o)

func _stop(o: Dictionary) -> void:
	var by = o.by
	o.on = false
	if by.remote:
		return
	by.quake(0.7)
	by._dash = {}
	by.t = maxf(by.t, by.cur.dur - 0.001)

## 劍尖把風往兩邊排開，後面拖出一個人字
func _wind(o: Dictionary) -> void:
	var at: Array = o.at
	if at.size() < 2:
		return
	var side := Vector3(-o.d.y, 0, o.d.x)
	for s in [1.0, -1.0]:
		var far := 0.0
		for i in range(at.size() - 1, -1, -1):
			var p: Vector3 = at[i][0]
			var old: float = (o.t - at[i][1]) / TRAIL
			if old >= 1.0:
				break
			far += p.distance_to(at[i + 1][0]) if i < at.size() - 1 else 0.0
			var out := 1.0 - (1.0 - old) * (1.0 - old)
			var q: Vector3 = p + side * s * (0.02 + 1.9 * out) + Vector3(0, -0.30 * out, 0)
			q.y = maxf(q.y, Forest.height(q.x, q.z) + 0.12)
			var w := 0.22 + 1.05 * out
			fx.sm.rung(q - side * s * w * 0.8, q + Vector3(0, w * 0.75, 0), far * 0.7 + o.u + s * 9.0, Vector2(old * old * 0.95, minf(1.3, 0.35 + far * 1.6)), Color(Reap.GLOW, 1.0), i < at.size() - 1)

# ---------- 捅 ----------
func _pierce(o: Dictionary) -> void:
	var by = o.by
	var h: Dictionary = o.h
	var side := Vector2(-o.d.y, o.d.x)
	o.big = float(h.get("load", 0.0)) * int(_force.get(by, 0))      # 衝撞的力道全壓進這一劍
	_force.erase(by)
	o.line = []
	o.struck = []
	o.far = h.r + 0.3      # 光最遠到哪，前面有岩壁就到岩壁為止
	if not by.remote:
		for e in fx.world.enemies:
			if not e.alive() or absf(e.y - by.y) > 1.8:
				continue
			var v: Vector2 = e.pos - by.pos
			if v.dot(o.d) > -0.3 and v.dot(o.d) - e.radius < h.r and absf(v.dot(side)) - e.radius < h.w:
				fx.rubble._hit(o, e, h.merged({"dmg": h.dmg * (1.0 + o.big), "gash": Vector3(o.d.x, 0.2, o.d.y)}, true), o.d, false)
				fx.rubble._sip(by)
	var cr: Array = []      # 一條直溝，土往兩邊翻
	var a := Vector3.ZERO
	var n := int((h.r + 0.6) / 0.35)
	for i in n + 1:
		var f: float = 0.9 + (h.r - 0.3) * i / n
		var q: Vector2 = by.pos + o.d * f + side * (0.05 if i % 2 == 0 else -0.05)
		var g := Forest.ground(q.x, q.y)
		if absf(g.y - by.y) > 1.2:
			if g.y > by.y:
				o.far = f - 0.3
			break
		if i > 0:
			cr.append([a + Vector3(0, 0.05, 0), g + Vector3(0, 0.05, 0), 0.10 * (1.0 + o.big) * (1.0 - 0.8 * float(i) / n), 0.006 * i])
		a = g
		o.line.append([g, f])
		for s in [1.0, -1.0]:
			fx.rubble._soil(g + Vector3(side.x, 0, side.y) * s * 0.16, lerpf(0.30, 0.14, float(i) / n))
			for k in 2:
				fx.rubble._clod(g, Vector3(o.d.x * randf_range(2.0, 7.0) + side.x * s * randf_range(0.6, 2.8), randf_range(1.4, 4.6), o.d.y * randf_range(2.0, 7.0) + side.y * s * randf_range(0.6, 2.8)), randf_range(0.06, 0.16))
		if i % 2 == 0:
			fx.world.fx.dust(q.x, q.y, 2, 0.45)
	fx.rubble._crack(cr)
	fx.rubble._break(by, by.pos + o.d * 0.45 + side * -0.14, 0.7 + 0.5 * o.big, 0, 0.0, false)      # 前腳踩下去，腳下的土往外裂
	fx.gust(by.pos, o.d, 1.8, 0.7)
	var tip: Vector3 = by.blade() * Vector3(0, 0, 1.6)
	fx.star(tip, 1.1, Reap.GLOW)
	fx.world.fx.sparks(tip, 18 + roundi(20.0 * o.big))
	by.snd("crash", 0.55, 0.0)
	by.snd("stomp", 0.55, 2.0)
	by.quake(0.95)

## 溝裡剩下的月光沿路炸開：從腳邊一路竄到盡頭，炸到誰就把誰掀上半空
func _erupt(o: Dictionary) -> bool:
	var by = o.by
	var h: Dictionary = o.h.erupt
	var z: float = o.t - LATE
	var line: Array = o.line
	if line.is_empty():
		return false
	if z >= 0.0 and not o.has("lit"):
		o.lit = true
		by.snd("burst_moon", 0.85, 2.0)
		by.snd("crash", 0.7, -2.0)
		by.quake(0.6)
	if z >= 0.0 and not by.remote and z * RUN < line[-1][1] + 2.0:
		var side := Vector2(-o.d.y, o.d.x)
		for e in fx.world.enemies:
			if not e.alive() or o.struck.has(e) or absf(e.y - o.y) > 2.0:
				continue
			var v: Vector2 = e.pos - o.p
			if v.dot(o.d) > -0.3 and v.dot(o.d) - e.radius < minf(z * RUN, line[-1][1]) and absf(v.dot(side)) - e.radius < o.h.w:
				o.struck.append(e)
				fx.rubble._hit(o, e, h.merged({"gash": Vector3(0, 1, 0), "stop": 0.05}), o.d, false)
	var side3 := Vector3(-o.d.y, 0, o.d.x)
	for s in [1.0, -1.0]:      # 兩排往外倒的爆焰，中間高、兩頭低
		for i in line.size():
			var g: Vector3 = line[i][0]
			var f := float(i) / maxi(1, line.size() - 1)
			var tall: float = 2.3 * (0.35 + 0.65 * sin(PI * clampf(0.15 + 0.8 * f, 0.0, 1.0)))
			fx.bm.rung(g - Vector3(0, 0.1, 0), g + (Vector3.UP + side3 * s * 0.45 + Vector3(o.d.x, 0, o.d.y) * 0.25) * tall, i * 0.32 + s * 9.0, Vector2(z - line[i][1] / RUN, 0.14), Color(Reap.GLOW, 1.0), i > 0)
	return z < line[-1][1] / RUN + BURN + 0.35

## 從劍身捅出去的一道光：又直又長，前後收尖，愈來愈細
func _pin(o: Dictionary) -> void:
	var by = o.by
	var x: Transform3D = by.blade()
	var d := Vector3(o.d.x, 0, o.d.y)
	var a: Vector3 = x * Vector3(0, 0, 0.1)
	var out := 1.0 - pow(1.0 - minf((o.t + 0.05) / 0.07, 1.0), 2.0)
	var far: float = maxf(0.2, o.far - (Vector2(a.x, a.z) - by.pos).dot(o.d))      # 從劍身算起還有多長
	var b: Vector3 = a + d * lerpf(minf(1.6, far), far, out)
	b.y = minf(maxf(b.y, Forest.height(b.x, b.z) + 0.4), by.y + 1.7)      # 跟著坡走，但是不順著岩壁往上爬
	o.tip = b
	var k := 1.0 - smoothstep(0.30, 1.0, o.t / STAY)
	var fat: float = (1.0 + 0.8 * o.big) * minf(1.0, a.distance_to(b) / 3.0)      # 貼著岩壁時光很短，跟著變細
	var up: Vector3 = fx.gm.face(b - a)      # 永遠張開來面向鏡頭
	var side := Vector3(-o.d.y, 0, o.d.x)
	for s in [1.0, -1.0]:
		for i in 25:      # 光束：後面寬、往劍尖收成一根針，邊緣是刷痕
			var f := i / 24.0
			var q := a.lerp(b, f)
			var w: float = 0.62 * pow(f, 0.35) * pow(1.0 - f, 0.75) * 1.9 * lerpf(0.35, 1.0, k) * fat
			fx.sm.rung(q + up * s * w, q - up * s * w * 0.14, f * 5.0 + s * 7.0 - o.t * 14.0, Vector2(clampf(o.t / STAY, 0.0, 1.0) * 0.8, minf(1.4, minf(f * 9.0, (1.0 - f) * 5.0))), Color(Reap.GLOW, 1.0), i > 0)
		for i in 13:      # 兩側被排開的風
			var f := i / 12.0
			var q: Vector3 = a.lerp(b, f * 0.8) + side * s * (0.25 + 0.9 * (1.0 - f) * out)
			fx.sm.rung(q, q + side * s * (0.15 + 0.7 * (1.0 - f)) + Vector3(0, 0.15, 0), f * 2.6 + s * 5.0, Vector2(clampf(o.t / STAY, 0.0, 1.0), minf(1.3, minf(f, 1.0 - f) * 6.0)), Color(Reap.GLOW, 0.8), i > 0)
	fx.gm.spindle(a, b, 0.16 * k * fat, Color.WHITE, k)
