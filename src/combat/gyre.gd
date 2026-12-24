class_name Gyre
extends RefCounted
## 旋風：揮著劍原地打轉，把身邊的敵人捲進來一圈一圈地割。不會飛出去，只跟著出招的人走（主人 2026-12-24 選的月輪打法）。
## 劍轉到誰那裡就割誰，每轉一圈割一次；轉完最後一刀把捲進來的一起斬開。
## 轉多久、轉幾圈照動作的 dur 和 turns，光才會一直黏著劍。參數：r 多遠割得到、far 再往外幾公尺也會被吸過來、pull 每秒吸近幾公尺、high 上下打得到多高、tall 旋風看起來多高、
##   last 最後一刀的命中欄位、其他是每一圈的命中欄位
##   rise 收尾時旋風竄上天 {T 幾秒, n 割幾下, tall 竄多高, 其他是命中欄位}
##   park 留在原地自己轉 {T 轉幾秒, turns 幾圈}，出招的人可以走開

const HIGH := 0.95               ## 劍在離地多高的地方
const HOLD := 0.95               ## 吸到離身體多近就停，才不會疊在人身上
const SWIRL := 4.2               ## 捲進來的敵人跟著轉，每秒幾公尺
const OPEN := 0.24               ## 旋風幾秒捲到最大
const FADE := 0.42               ## 最後一刀之後幾秒散掉
const LEAN := 0.26               ## 刀風的盤面往鏡頭立起多少
const LEAD := -0.45              ## 轉的時候劍尖在身體的哪個方向（見 ArtPoses 的 gyre）

var fx: ArtFx
var l: Array = []

func _init(f: ArtFx) -> void:
	fx = f

## 開始轉之後 t 秒，總共轉了幾弧度。頭一下慢、愈轉愈快，剛好轉完整數圈
static func turned(t: float, T: float, n: float) -> float:
	var a := 0.32
	var x := t * t / (2.0 * a) if t < a else t - a * 0.5
	return TAU * n * x / (T - a * 0.5)

func add(by, c: Dictionary, h: Dictionary) -> void:
	var park: Dictionary = h.get("park", {})
	var o := {"by": by, "c": c, "h": h, "art": by.art, "t": 0.0, "T": park.get("T", by.cur.get("dur", 1.5)), "n": park.get("turns", by.cur.get("turns", 5)), "park": not park.is_empty(),
		"p": by.pos, "y": by.y, "a": 0.0, "yaw": atan2(by.dir.x, by.dir.y) + LEAD, "met": [], "due": {}, "end": false, "gone": -1.0, "up": 0, "slope": Vector2.ZERO, "near": 0.0}
	_land(o)
	l.append(o)

func step(dt: float) -> void:
	if not l.is_empty():      # 重擊的色散會把這麼亮的光染成彩虹
		fx.world.punch = minf(fx.world.punch, 0.15)
	for i in range(l.size() - 1, -1, -1):
		var o: Dictionary = l[i]
		var h: Dictionary = o.h
		o.t += dt
		if not o.end and not o.park:
			if fx.world.players.has(o.by) and o.by.art == o.art and o.by.state in ["art", "atk"]:
				if o.t < o.T:      # 最後一刀甩出去之後，光就留在那裡散掉，不再跟著人
					o.p = o.by.pos
					o.y = o.by.y
					o.yaw = o.by.yaw + LEAD
			else:      # 中途被打斷，或隊友揮到一半離線：旋風直接散掉
				o.end = true
				o.gone = 0.0
				o.cut = true
		_land(o)
		var was: float = o.a
		if not o.end:
			o.a = turned(minf(o.t, o.T), o.T, o.n)
			_suck(o, dt)
			_cut(o)
			_hum(o, was)
			if o.t >= o.T + (0.0 if o.park else o.by.cur.get("a0", 0.05)):
				_finish(o)
		else:
			o.gone += dt
			if h.has("rise") and not o.has("cut"):
				_lift(o)
		if o.gone > _tail(o):
			l.remove_at(i)
			continue
		_draw(o, dt)

## 最後一刀之後還要多久才全部散掉
func _tail(o: Dictionary) -> float:
	return FADE if o.has("cut") or not o.h.has("rise") else o.h.rise.T + 0.35

## 腳下的地勢，差不多就好：查地形在手機上很慢，一格只問一次，四個方向輪流
func _land(o: Dictionary) -> void:
	var k: int = Engine.get_process_frames() % 2 if o.t > 0.0 else 0
	for i in ([0, 1] if o.t <= 0.0 else [k]):
		var d := Vector2(1.5, 0) if i == 0 else Vector2(0, 1.5)
		o.slope[i] = clampf((Forest.height(o.p.x + d.x, o.p.y + d.y) - Forest.height(o.p.x - d.x, o.p.y - d.y)) / 3.0, -0.5, 0.5)

## 旋風看起來多大：剛開始由小捲到大。打不打得到一開始就照全圈算
func _size(o: Dictionary) -> float:
	return o.h.r * lerpf(0.35, 1.0, smoothstep(0.0, OPEN, o.t))

## 在旋風的高度裡、中間沒有岩壁擋著
func _reach(o: Dictionary, e, high: float) -> bool:
	return e.alive() and absf(e.y + e.hover + e.height * 0.5 - o.y - HIGH) <= high + e.height * 0.3 and not fx.reaps._walled(o, e.pos)

## 往身邊吸，一邊跟著轉。頭目太重，吸不動；別人房間裡的由房主拉
func _suck(o: Dictionary, dt: float) -> void:
	var h: Dictionary = o.h
	var r: float = h.r
	for e in fx.world.enemies:
		var v: Vector2 = e.pos - o.p
		var far := v.length()
		if e.boss or e.ghost or far - e.radius > r + h.get("far", 0.0) or far < 0.05 or not _reach(o, e, h.get("high", 1.8)):
			continue
		var d := v / far
		var close: float = maxf(0.0, far - HOLD - e.radius)
		var in_: float = minf(h.get("pull", 4.0) * dt, close)
		var turn: float = SWIRL * dt * (1.0 - smoothstep(r * 0.6, r + 0.4, far - e.radius))
		fx._drag(e, e.pos - d * in_ + Vector2(d.y, -d.x) * turn)

## 劍轉到誰那裡就割誰，每個敵人每一圈割一次
func _cut(o: Dictionary) -> void:
	var h: Dictionary = o.h
	var by = o.by
	var r: float = h.r
	for e in fx.world.enemies:
		var v: Vector2 = e.pos - o.p
		var far := v.length()
		if far - e.radius > r or not _reach(o, e, h.get("high", 1.8)):
			continue
		var at: float = atan2(v.x, v.y) - o.yaw      # 從起點算起，劍轉到第幾弧度會碰到牠
		if not o.due.has(e):
			o.due[e] = o.a + fposmod(at - o.a, TAU)
		if o.a < o.due[e] or o.a <= 0.0:
			continue
		o.due[e] = o.due[e] + TAU
		var out: Vector2 = v / far if far > 0.05 else by.dir
		var along := Vector2(out.y, -out.x)
		_hit(o, e, h, along, true)
		fx.gash(e.at() + Vector3(0, e.height * 0.55, 0), Vector3(along.x, randf_range(-0.35, 0.35), along.y), e.radius + 0.55, ArtFx.el(h)[0])

func _hit(o: Dictionary, e, h: Dictionary, d: Vector2, soft: bool) -> void:
	var by = o.by
	if not o.met.has(e):
		o.met.append(e)
		if not by.remote:
			by.mp = minf(100.0, by.mp + by.perk("wavemp"))
	var more: float = by.perk("pierce") * mini(o.met.size() - 1, 3 + int(by.perk("piercen")))      # 穿月：捲進來愈多愈痛
	var k := {"dmg": h.dmg * (1.0 + more / 100.0), "stop": h.get("stop", 0.0)}
	if not soft:
		k.gash = Vector3(d.x, 0.2, d.y)
	by.hurt(e, h.merged(k, true), d, o.c, by.pos.distance_to(e.pos) - e.radius > o.h.r + 0.5, soft)

## 最後一刀：捲在裡面的一起斬開
func _finish(o: Dictionary) -> void:
	var h: Dictionary = o.h
	var by = o.by
	o.end = true
	o.gone = 0.0
	var any := false
	if h.has("last"):
		for e in fx.world.enemies:
			var v: Vector2 = e.pos - o.p
			if v.length() - e.radius <= h.r * 1.08 and _reach(o, e, h.get("high", 1.8)):
				any = true
				_hit(o, e, h.last, v.normalized() if v.length() > 0.05 else by.dir, false)
	if any and not by.remote:
		fx.world.hitstop(h.get("hold", 0.07))
	by.snd("crash", 0.8, -2.0)
	by.quake(0.7 if any else 0.4)
	fx.gust(o.p, by.dir, 1.2)
	var col := ArtFx.el(h)
	for i in 26:      # 捲在裡面的草屑、塵土一起往外飛
		var a := randf() * TAU
		var d := Vector2(sin(a), cos(a))
		var q: Vector2 = o.p + d * h.r * randf_range(0.5, 1.0)
		var w := Vector2(d.y, -d.x) * randf_range(2.0, 6.0) + d * randf_range(3.0, 7.0)
		fx.world.fx.add(_at(o, q - o.p, 0.3), Vector3(w.x, randf_range(1.5, 5.0), w.y), randf_range(0.05, 0.13), randf_range(0.5, 1.0), _bit(o) if randf() < 0.7 else col[1], -7.0, 1.2)

## 旋風竄上天，捲在裡面的在半空中再被割幾下
func _lift(o: Dictionary) -> void:
	var q: Dictionary = o.h.rise
	while o.up < q.n and o.gone >= q.T * (o.up + 1.0) / (q.n + 1.0):
		o.up += 1
		o.by.snd("swing", 1.0 + 0.12 * o.up, -3.0)
		for e in fx.world.enemies:
			var v: Vector2 = e.pos - o.p
			var was: float = e.hover
			e.hover = maxf(was, fx.world.ails.of.get(e, {}).get("lift", 0.0))      # 浮空的高度這時候還沒套上去，先補上，數字和切口才會出現在半空中
			var y: float = e.y + e.hover - o.y
			if e.alive() and v.length() - e.radius <= o.h.r * 1.15 and y < q.tall and y > -1.5 and not fx.reaps._walled(o, e.pos):
				var a := randf() * TAU
				_hit(o, e, q, Vector2(sin(a), cos(a)) * 0.2, true)
				fx.gash(e.at() + Vector3(0, e.height * 0.55, 0), Vector3(sin(a), randf_range(-0.5, 0.5), cos(a)), e.radius + 0.7, ArtFx.el(o.h)[0])
			e.hover = was

## 每轉一圈呼一聲，愈轉愈高
func _hum(o: Dictionary, was: float) -> void:
	if int(o.a / TAU) > int(was / TAU) and o.t < o.T:
		o.by.snd("swing", 0.62 + 0.28 * o.t / o.T, 1.0 if not o.park else -4.0)

# ---------- 畫面 ----------
## 從中心往 v 走、離地 y 公尺的地方。腳下是斜的就跟著斜
func _at(o: Dictionary, v: Vector2, y: float) -> Vector3:
	return Vector3(o.p.x + v.x, o.y + v.dot(o.slope) + y, o.p.y + v.y)

func _bit(o: Dictionary) -> Color:
	return Color("6b6259") if o.p.x > Cave.X0 else Fx.LEAF

func _draw(o: Dictionary, dt: float) -> void:
	var h: Dictionary = o.h
	var col: Color = Reap.GLOW if h.get("el", "moon") == "moon" else ArtFx.el(h)[0]
	var off: float = 0.0 if o.gone < 0.0 else clampf(o.gone / FADE, 0.0, 1.0)      # 散掉幾成
	var r := _size(o) * (1.0 + (0.0 if o.has("cut") else 0.30) * sqrt(off))      # 最後一刀往外撐開才散
	var cam := Vector2(fx.gm.cam.z.x, fx.gm.cam.z.z).normalized()
	var lead: float = o.yaw + o.a
	var tall: float = h.get("tall", 1.8)
	if off < 1.0:
		_blade(o, lead, r, col, off, cam)
		_wind(o, lead, r, tall, col, off, cam)
		_floor(o, lead, r, col, off)
	if h.has("rise") and o.end and not o.has("cut"):
		_column(o, col, cam)
	if o.end and not o.has("cut"):
		_burst(o, col, cam)
	if not o.end:
		_specks(o, r, dt)

## 劍甩出來的那一片光：兩條刀風追著跑，從劍尖往後拖。盤面朝鏡頭立起來一些，從背後看才是一大片，不會只剩一條線
func _blade(o: Dictionary, lead: float, r: float, col: Color, off: float, cam: Vector2) -> void:
	for arm in 3:
		var span: float = [4.9, 3.6, 2.8][arm]
		var n: int = [26, 18, 14][arm]
		var a0: float = lead + [0.0, PI, 1.7][arm]
		var r1: float = r * [1.06, 0.86, 0.58][arm]
		var r0: float = r * [0.40, 0.26, 0.10][arm]
		var y: float = HIGH + [0.0, 0.22, 0.50][arm]
		for i in n + 1:
			var s := span * i / n
			var a := a0 - s
			var d := Vector2(sin(a), cos(a))
			var back := -d.dot(cam)      # 1 在人的前方（離鏡頭遠）、-1 在鏡頭這一側
			var tilt := r * (LEAN * back + 0.07 * sin(a - o.t * 2.3))
			var c := Color(col, [1.0, 0.85, 0.7][arm] * (1.0 - 0.50 * maxf(0.0, -back)))
			fx.sm.rung(_at(o, d * r0, maxf(0.2, y + tilt * 0.35)), _at(o, d * r1, maxf(0.25, y + tilt)), a * 1.6 + arm * 23.0, Vector2(maxf(off, pow(s / span, 1.8) * 0.9), minf(s, span - s) / 0.8), c, i > 0)

## 往上捲的風牆：一片片又寬又斜的帶子，一邊繞一邊爬高，愈高愈開。靠鏡頭那一側淡掉，才不會擋住人
func _wind(o: Dictionary, lead: float, r: float, tall: float, col: Color, off: float, cam: Vector2) -> void:
	var up := tall * smoothstep(0.0, OPEN * 1.6, o.t) * (1.0 + 0.4 * off)
	for k in 6:
		var u0 := fposmod(o.t * 1.5 + k / 6.0, 1.0)      # 每片從腳邊爬到頂，爬完再從腳邊重來
		var a0: float = lead * 0.5 + k * 2.4
		var fade := pow(sin(PI * u0), 0.7)
		for i in 13:
			var s := i / 12.0
			var a := a0 - 2.9 * s
			var f := clampf(u0 - 0.22 * s, 0.0, 1.0)
			var d := Vector2(sin(a), cos(a))
			var q := r * lerpf(0.50, 0.94, f)
			fx.sm.rung(_at(o, d * q, 0.05 + up * f * 0.8), _at(o, d * q * 1.12, 0.05 + up * f * 0.8 + up * (0.42 + 0.25 * f)), a * 1.4 + k * 31.0, Vector2(maxf(off, 0.18 + 0.40 * s), minf(s, 1.0 - s) * 3.0 * fade), Color(col, 0.80 * fade * (1.0 - 0.85 * smoothstep(-0.25, 0.5, d.dot(cam)))), i > 0)

## 貼地的漩渦，從外面往腳邊捲進來：看得出是往裡面吸
func _floor(o: Dictionary, lead: float, r: float, col: Color, off: float) -> void:
	var out: float = r + o.h.get("far", 0.0) * 0.8
	for k in 3:
		var a0: float = lead * 0.42 + k * TAU / 3.0
		for i in 13:
			var s := i / 12.0
			var a := a0 - 2.4 * s
			var d := Vector2(sin(a), cos(a))
			var q := lerpf(r * 0.5, out, s)
			fx.sm.rung(_at(o, d * q * 0.55, 0.10), _at(o, d * q * 1.05, 0.16), a * 1.3 + k * 17.0, Vector2(maxf(off, 0.34 + 0.40 * s), minf(s, 1.0 - s) * 2.2), Color(col, 0.42), i > 0)

## 最後一刀劃過的地方，沿著外圈炸起一圈爆焰。靠鏡頭那一側矮一點
func _burst(o: Dictionary, col: Color, cam: Vector2) -> void:
	var r: float = o.h.r * 0.96
	if o.gone > 0.95:
		return
	for i in 37:
		var a: float = o.yaw + i * TAU / 36.0
		var d := Vector2(sin(a), cos(a))
		var tall := 1.5 * lerpf(1.0, 0.45, smoothstep(-0.3, 0.8, d.dot(cam)))
		var g := _at(o, d * r, -0.10)
		fx.bm.rung(g, g + Vector3(d.x * 0.35, 1.0, d.y * 0.35) * tall, i * 0.42, Vector2(o.gone - 0.12 * i / 36.0, 0.20), Color(col, 0.12 + 0.88 * minf(1.0, minf(i, 36 - i) / 3.0)), i > 0)      # 頭尾矮下來，接縫才不會是一刀切齊的直邊

## 收尾時竄上天的旋風：下窄上寬的一整根，帶子一條追著一條往上繞
func _column(o: Dictionary, col: Color, cam: Vector2) -> void:
	var q: Dictionary = o.h.rise
	var r: float = o.h.r
	for k in 8:
		var t: float = o.gone - 0.045 * k
		if t <= 0.0:
			continue
		var old := clampf((t - q.T * 0.50) / (q.T * 0.55), 0.0, 1.0)
		if old >= 1.0:
			continue
		var head: float = q.tall * (1.0 - pow(1.0 - minf(t / 0.42, 1.0), 2.0)) * (1.0 - 0.115 * k)
		var a0: float = o.yaw + k * 2.4 + t * 15.0
		for i in 17:
			var s := i / 16.0
			var a := a0 - 4.2 * s
			var d := Vector2(sin(a), cos(a))
			var y := maxf(0.05, head - q.tall * 0.30 * s)
			var w: float = r * lerpf(0.42, 0.92, clampf(y / q.tall, 0.0, 1.0))
			fx.sm.rung(_at(o, d * w, y), _at(o, d * w * 1.14, y + 0.55 + 0.20 * y), a * 1.4 + k * 13.0, Vector2(maxf(old, 0.50 * s), minf(s, 1.0 - s) * 3.4), Color(col, 1.0 - 0.80 * smoothstep(-0.2, 0.6, d.dot(cam)) * (1.0 - smoothstep(1.8, 3.2, y))), i > 0)

## 四周的草屑與塵土繞著圈被吸進來
func _specks(o: Dictionary, r: float, dt: float) -> void:
	var col := ArtFx.el(o.h)
	for i in 3:
		if randf() > dt * 38.0:
			continue
		var a := randf() * TAU
		var d := Vector2(sin(a), cos(a))
		var out: float = r + o.h.get("far", 0.0) * randf_range(0.2, 1.0)
		var v := Vector2(d.y, -d.x) * randf_range(5.0, 9.0) - d * randf_range(2.5, 5.0)
		fx.world.fx.add(_at(o, d * out, 0.15), Vector3(v.x, randf_range(0.6, 2.6), v.y), randf_range(0.05, 0.13), randf_range(0.4, 0.7), _bit(o) if randf() < 0.6 else col[1], -1.0, 0.4)
