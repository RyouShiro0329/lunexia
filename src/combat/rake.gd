class_name Rake
extends RefCounted
## 貼著地面往前刨的爪痕：一次三道，扇形散開，各自直直往前、不會轉彎，也不會回頭（主人 2026-12-24）。
## 爪子刨到誰就打誰，所以是由近到遠一個接一個被抓開。大型敵人身體寬，站得近三道都吃得到；小型敵人被抓中一次就掀開了，整招只吃一道。
## 愈遠張得愈開，三道之間會有縫隙，站在縫隙裡的打不到；要到有 again 才會補起來。
## 參數：d 刨多遠、v 每秒幾公尺、n 幾道、fan 兩道之間張開幾弧度、gap 起點隔多寬、late 一道比一道慢幾秒、w 每一道的半寬、tall 爪子多高、high 打得到多高、
##   all 小型敵人也每一道都吃、hold 抓到第一個敵人時頓幾秒、last 最後一道換掉的命中欄位、其他是命中欄位
##   after 爪痕沿路炸開，每個敵人只炸一次 {T 刨完幾秒開始, run 幾秒炸到盡頭, stay 站多久, tall 多高, 其他是命中欄位}
##   again 第二波，少一道，剛好走在第一波的縫隙裡 {T 出手後幾秒, 其他欄位蓋掉第一波的}

const STEP := 0.4                ## 每一節多長
const FROM := 0.9                ## 從身前多遠開始刨
const CUT := 0.17                ## 地上的溝半寬
const HANG := 0.26               ## 光在原地留多久
const SMALL := 1.0               ## 身體半徑不到幾公尺算小型敵人（野豬 0.6、巨熊 1.25）

var fx: ArtFx
var l: Array = []

static var HOOK: Array = []      ## 爪子的形狀，第一次用到才算：側面一片、背面兩片、白芯兩片
static var UVS := PackedVector2Array()
static var TIPS := PackedVector2Array()      ## 離兩端多遠，尖端才會收細

func _init(f: ArtFx) -> void:
	fx = f

func add(by, c: Dictionary, h: Dictionary) -> void:
	var o := {"by": by, "c": c, "h": h, "d": by.dir, "t": 0.0, "lanes": _lanes(by, h), "met": [], "up": [], "thin": [], "beat": 0, "held": false}
	_go(o)
	if h.has("again"):      # 第二波補在第一波的縫隙裡。打過誰、炸過誰和第一波一起算
		var k := h.merged(h.again, true)
		for x in ["again", "hold", "last", "late"]:
			k.erase(x)
		k.n = h.n - 1
		var p := o.merged({"h": k, "t": -h.again.T, "fill": true, "lanes": _lanes(by, k)}, true)
		_go(p)
		if h.has("after"):      # 兩波的溝同一時間炸開
			k.after = h.after.merged({"T": o.out + h.after.T - h.again.T - p.out}, true)
	if by.apex() & 1 == 1:      # 月影：慢半拍再刨一次
		var q := h.duplicate()
		for k in ["after", "again", "last", "knock", "stun", "hold"]:
			q.erase(k)
		q.dmg = h.dmg * by.echo_k()
		q.tall = h.tall * 0.8
		_go(o.merged({"h": q, "t": -ArtFx.ECHO, "dim": true, "lanes": _lanes(by, q), "met": [], "up": [], "thin": []}, true))

func _go(o: Dictionary) -> void:
	o.out = o.lanes.map(func(q): return q.len / o.h.v + q.late).max()      # 幾秒刨完
	l.append(o)

## 每一道爪痕經過的地面。碰到岩壁、樹、太高的坎就停在那裡
func _lanes(by, h: Dictionary) -> Array:
	var g: Vector3 = by.ground()
	var n: int = h.get("n", 3)
	var r := []
	for i in n:
		var x := i - (n - 1) / 2.0
		var d: Vector2 = by.dir.rotated(x * h.get("fan", 0.0))
		var p: Vector2 = Vector2(g.x, g.z) + d * FROM + Vector2(-by.dir.y, by.dir.x) * x * h.get("gap", 0.0)
		var at: Array = [Forest.ground(p.x, p.y)]
		var far: float = h.d * (1.0 - 0.10 * absf(x))      # 中間那一爪最長
		for k in range(1, int(far / STEP) + 1):
			var q := p + d * STEP * k
			var b := Forest.ground(q.x, q.y)
			if absf(b.y - at[-1].y) > 0.6 or fx.world.forest.blocked(q, b.y + 0.5):
				break
			at.append(b)
		var rise := PackedVector2Array()      # 每一節火光多高、多亮：腳邊矮、愈遠愈高，才不會擋住人
		for k in at.size():
			rise.append(Vector2(lerpf(0.35, 1.0, smoothstep(0.0, 5.0, k * STEP)), 0.35 + 0.65 * sin(PI * clampf(k / maxf(1.0, at.size() - 1.0), 0.05, 0.95))))
		r.append({"rise": rise, "x": x, "p": p, "d": d, "at": at, "len": (at.size() - 1) * STEP, "late": h.get("late", 0.0) * i + 0.02 * absf(x), "rim": [], "s": -1.0, "hit": [], "last": i == n - 1})
	return r

func step(dt: float) -> void:
	for i in range(l.size() - 1, -1, -1):
		var o: Dictionary = l[i]
		o.t += dt
		if o.t < 0.0:
			continue
		var h: Dictionary = o.h
		for q in o.lanes:
			var s: float = clampf((o.t - q.late) * h.v, 0.0, q.len)
			if s > q.s and o.t >= q.late:
				_bite(o, q, q.s, s, h.merged(h.get("last", {}), true) if q.last else h)
				_dirt(o, q, maxf(q.s, 0.0), s)
				q.s = s
		if h.has("after"):
			_erupt(o)
		if o.t > _life(o):
			l.remove_at(i)
			continue
		for q in o.lanes:
			_draw(o, q)

## 幾秒後整個消失。影子只有光，沒有溝，早一點收
func _life(o: Dictionary) -> float:
	return o.out + (HANG + 0.1 if o.has("dim") else 2.2)

## 爪痕上第 f 成的地方幾秒時炸開
func _when(o: Dictionary, f: float) -> float:
	return o.out + o.h.after.T + o.h.after.run * f

## 爪子剛刨過 a 到 b 這一段
func _bite(o: Dictionary, q: Dictionary, a: float, b: float, h: Dictionary) -> void:
	var by = o.by
	for e in _near(o, q):
		if q.hit.has(e) or o.thin.has(e):
			continue
		var v: Vector2 = e.pos - q.p
		var s: float = v.dot(q.d)
		if s + e.radius < (a if a > 0.0 else -FROM) or s - e.radius > b:
			continue
		q.hit.append(e)
		if e.radius < SMALL and not h.get("all", false):
			o.thin.append(e)
		var more: float = by.perk("pierce") * mini(o.met.size() - int(o.met.has(e)), 3 + int(by.perk("piercen")))      # 穿月：愈穿愈痛
		if not o.met.has(e):
			o.met.append(e)
			if not by.remote and not o.has("dim"):
				by.mp = minf(100.0, by.mp + by.perk("wavemp"))
		var k := {"dmg": h.dmg * (1.0 + more / 100.0), "stop": 0.0, "gash": Vector3(q.d.x, 0.7, q.d.y)}
		by.hurt(e, h.merged(k, true), q.d, o.c, true)
		if not o.held and h.has("hold") and not by.remote:
			o.held = true
			fx.world.hitstop(h.hold)

## 站在這一道上的敵人
func _near(o: Dictionary, q: Dictionary) -> Array:
	var r := []
	for e in fx.world.enemies:
		if not e.alive():
			continue
		var v: Vector2 = e.pos - q.p
		var s: float = v.dot(q.d)
		if absf(v.cross(q.d)) > o.h.w + e.radius or s < -FROM - e.radius or s > q.len + e.radius:
			continue
		var g: float = q.at[clampi(roundi(s / STEP), 0, q.at.size() - 1)].y
		if absf(e.y + e.hover + e.height * 0.5 - g - 0.8) < o.h.get("high", 1.6) + e.height * 0.3:
			r.append(e)
	return r

## 爪痕沿路炸開，炸到誰，誰再吃一下
func _erupt(o: Dictionary) -> void:
	var h: Dictionary = o.h
	var by = o.by
	var a: Dictionary = h.after
	while o.beat < 4 and o.t >= _when(o, o.beat / 3.0):
		if not o.has("fill"):      # 兩波一起炸，只響一次
			by.snd("moon_cut", 1.2 + 0.08 * o.beat, -7.0)
			by.quake(0.35)
		o.beat += 1
	if o.beat == 0:
		return
	for q in o.lanes:
		for e in _near(o, q):
			if o.up.has(e):
				continue
			var z: float = o.t - _when(o, clampf((e.pos - q.p).dot(q.d) / maxf(q.len, 0.1), 0.0, 1.0))
			if z >= 0.0 and z <= a.stay:
				o.up.append(e)
				by.hurt(e, a.merged({"stop": 0.0, "gash": Vector3(0, 1, 0)}), q.d, o.c, true)

# ---------- 畫面 ----------
## 刨起來的土塊往兩邊噴
func _dirt(o: Dictionary, q: Dictionary, a: float, b: float) -> void:
	var bit := Color("6b6259") if q.p.x > Cave.X0 else Color("5a4630")
	var side := Vector2(-q.d.y, q.d.x)
	for i in ceili((b - a) * (2.0 if o.has("dim") else 5.0)):
		var g: Vector3 = _on(q, lerpf(a, b, randf()))
		var v: Vector2 = side * randf_range(-3.2, 3.2) + q.d * randf_range(0.5, 4.0)
		fx.world.fx.add(g + Vector3(0, 0.12, 0), Vector3(v.x, randf_range(2.0, 6.0), v.y), randf_range(0.05, 0.15), randf_range(0.4, 0.9), bit if randf() < 0.6 else Fx.LEAF if q.p.x <= Cave.X0 and randf() < 0.6 else ArtFx.el(o.h)[1], -11.0, 0.8)

func _on(q: Dictionary, s: float) -> Vector3:
	var k := clampf(s / STEP, 0.0, q.at.size() - 1.0)
	return q.at[int(k)].lerp(q.at[mini(int(k) + 1, q.at.size() - 1)], k - int(k))

func _draw(o: Dictionary, q: Dictionary) -> void:
	var h: Dictionary = o.h
	var col: Color = Reap.GLOW if h.get("el", "moon") == "moon" else ArtFx.el(h)[0]
	var a := 0.55 if o.has("dim") else 1.0
	var many: bool = h.has("again") or o.has("fill")      # 五道一起出來時夠密了：殘影少一層、火光每隔一節取一點
	_claw(q, o.t - q.late, h.v, h.tall, col, a, 2 if many else 3)
	if o.has("dim"):
		return
	_ditch(o, q, clampf((_life(o) - o.t) / 0.6, 0.0, 1.0))
	_fire(q, o.t - q.late - 0.03, -1.0 / h.v, 0.02, h.tall * 0.28, 2 if many else 1)
	if h.has("after") and o.beat > 0:
		var z: float = o.t - _when(o, 0.0)
		_fire(q, z, (o.t - _when(o, 1.0) - z) / maxf(q.len, 0.1), h.after.stay, h.after.tall, 2 if many else 1)

## 一道爪子：直立的一彎月牙，貼著地面往前刨。後面拖一兩道殘影和一線貼地的光；刨到盡頭往天空撕開才散
func _claw(q: Dictionary, t: float, v: float, tall: float, col: Color, a: float, many: int) -> void:
	var end: float = q.len
	if t <= 0.0 or end <= 0.0:
		return
	for k in many:
		var s := v * (t - 0.045 * k)
		if s <= 0.0:
			continue
		var over := maxf(0.0, s - end) / v      # 到盡頭之後過了幾秒
		if over < 0.24 and (k == 0 or over <= 0.0):
			var u := over / 0.24
			_talon(q, minf(s, end), tall * (0.75 + 0.25 * minf(1.0, s / 1.5) + 0.35 * u) * (1.0 + 0.025 * minf(s, end)), maxf(0.42 * k, u), Color(col, a * (1.0 - 0.35 * k)), k == 0)
	var far := minf(t * v, end)
	var f := Vector3(q.d.x, 0, q.d.y)
	var side := Vector3(-q.d.y, 0, q.d.x)
	var c := Color(col, a)
	var j0 := maxi(0, ceili((t - HANG) * v / STEP))      # 更後面的已經散了
	for j in range(j0, ceili(far / STEP) + 1):      # 貼地的那一線光
		var s := minf(j * STEP, far)
		var g := _on(q, s) + Vector3(0, 0.08, 0)
		fx.sm.rung(g - side * 0.34, g + side * 0.30 + Vector3(0, 0.22, 0) + f * 0.2, s * 0.8 + q.x * 13.0, Vector2((t - s / v) / HANG, minf(far - s + 0.05, s + 0.2)), c, j > j0)

## 離起點 s 公尺的地方立著一彎爪子：r 多高、old 散掉幾成、edge 中間要不要再燒一道白。筆直立著、順著前進的方向，不歪一邊
func _talon(q: Dictionary, s: float, r: float, old: float, col: Color, edge: bool) -> void:
	if HOOK.is_empty():
		_hook()
	var x := Transform3D(Basis(Vector3(-q.d.y, 0, q.d.x) * r, Vector3.UP * r, Vector3(q.d.x, 0, q.d.y) * r), _on(q, s))
	for i in HOOK.size() if edge else 3:
		var white: bool = i >= 3
		fx.sm.strip(x * HOOK[i], UVS, TIPS, Vector2(q.x * 13.0 + i * 5.0, 0), Vector2(old * (1.2 if white else 1.0), 0), Color(col.lerp(Color.WHITE, 0.75), col.a) if white else col)

## 爪子的形狀每一道都一樣，算一次就好：從側面看是往前鼓的月牙，從背後看是直直一道光。x 往旁邊、y 往上、z 往前
static func _hook() -> void:
	for i in 5:
		HOOK.append(PackedVector3Array())
	for i in 13:
		var y := i / 12.0
		var up := 1.08 * y - 0.05
		var z := 0.24 * sin(PI * pow(y, 0.8))      # 中段往前鼓，兩端落在後面
		var w := 0.21 * pow(sin(PI * pow(y, 0.7)), 0.8)
		HOOK[0].append_array([Vector3(0, up, z - 0.42 * sin(PI * y)), Vector3(0, up, z)])      # 側面
		for k in 4:      # 背面：左右各一片，在中線疊在一起燒白；後兩片是更細的白芯
			var sg := 1.0 if k % 2 == 0 else -1.0
			var n := w * (1.0 if k < 2 else 0.42)
			HOOK[k + 1].append_array([Vector3(-sg * n, up, z - n), Vector3(sg * n * 0.17, up, z)])
		for k in 2:
			UVS.append(Vector2(y * 2.6, k))
			TIPS.append(Vector2(0, minf(y, 1.0 - y) * 5.0))

## 從溝裡往兩側竄出來的火光，底邊就貼著溝。離起點 s 公尺的地方炸開了 z0 + k * s 秒；每 hop 節取一點
func _fire(q: Dictionary, z0: float, k: float, stay: float, tall: float, hop: int) -> void:
	var n := q.at.size() as int
	var j0 := n
	var j1 := -1
	for j in n:      # 正在燒的是哪一段（一定連在一起）
		var z := z0 + k * j * STEP
		if z > -0.03 and z <= stay + 0.6:
			j0 = mini(j0, j)
			j1 = j
	j0 -= j0 % hop
	var side := Vector3(-q.d.y, 0, q.d.x)
	for sg in [-1.0, 1.0]:
		var up: Vector3 = (Vector3.UP + side * (0.34 * sg + 0.12 * q.x)) * tall
		var u: float = q.x * 17.0 + sg * 7.0
		for i in range(j0, j1 + hop, hop):
			var j := mini(i, n - 1)
			var g: Vector3 = q.at[j]
			var e: Vector2 = q.rise[j]
			fx.bm.rung(g, g + up * e.x, j * STEP * 0.62 + u, Vector2(z0 + k * j * STEP, stay), Color(Reap.GLOW, e.y), i > j0)

## 刨開的溝：兩側翻起來的土、中間一條深的，剛刨開時還燒著，慢慢冷掉
func _ditch(o: Dictionary, q: Dictionary, k: float) -> void:
	var n: int = mini(q.at.size() - 1, ceili(q.s / STEP))
	if n < 1:
		return
	if q.rim.is_empty():
		_dig(q)
	for lay in 2:
		fx.gm.quads(q.rim[lay].slice(0, n * 4), Color(0.34, 0.27, 0.19, 0.85 * k) if lay == 0 else Color(0.12, 0.09, 0.08, k))
	var l: PackedVector3Array = q.rim[2]
	for j in range(maxi(0, floori((o.t - q.late - 0.55) * o.h.v / STEP)), n):      # 剛刨過的還燒著
		var z: float = o.t - q.late - j * STEP / o.h.v
		var c := Color(Color.WHITE.lerp(Reap.GLOW, smoothstep(0.0, 0.3, z)), 1.0 - smoothstep(0.05, 0.55, z))
		fx.gm.quad(l[j * 4], l[j * 4 + 1], l[j * 4 + 2], l[j * 4 + 3], c, c)

## 溝的形狀：土、深溝、火光三層，每一節四個點
func _dig(q: Dictionary) -> void:
	var side := Vector3(-q.d.y, 0, q.d.x)
	for lay in 3:
		var l := PackedVector3Array()
		var a := Vector3.ZERO
		var b := Vector3.ZERO
		for j in q.at.size():
			var w: float = CUT * (0.8 + 0.35 * sin(j * 2.3 + q.x * 5.0)) * sqrt(sin(PI * clampf(float(j) / (q.at.size() - 1), 0.04, 0.97))) * [1.75, 1.0, 0.55][lay]
			var c: Vector3 = q.at[j] + side * 0.05 * sin(j * 1.7 + q.x * 3.0) + Vector3(0, 0.07 + 0.012 * lay, 0)
			if j > 0:
				l.append_array([a, b, c + side * w, c - side * w])
			a = c - side * w
			b = c + side * w
		q.rim.append(l)
