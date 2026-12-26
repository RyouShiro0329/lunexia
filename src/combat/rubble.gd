class_name Rubble
extends RefCounted
## 重劍砸地：劍尖犁過草地、砸進土裡、把地面砸裂，還有砸下去往外炸開的光。給雙手劍有重量的招式用（主人 2026-12-24：招式要有雙手劍的重量感）。
## 規則：劍起步慢、收不住、砸進土裡，地面要跟著壞掉。人不連續轉圈、敵人不繞圈、不慢慢飄上天。
## 事件都叫 rubble，用 k 分種類：
##   tug    一把將敵人往面前拉一步 {r 多遠拉得到, arc 只拉正面半張角這麼大的, m 拉幾公尺, f 拉到前方多遠, side 順著劍的方向再帶多遠}。頭目太重拉不動，別人房間裡的由房主拉
##   plow   接下來 T 秒，劍尖碰到地面就犁出一道溝、翻起土塊
##   skid   接下來 T 秒，人被推著走，兩隻腳各犁出一道溝
##   bite   劍尖砸進土裡：裂痕、土塊、塵土 {w 多重, n 幾塊石頭；有 dmg 就炸到 r 公尺內的敵人}
##   crater 整把劍砸進地面：大片裂痕、石板立起來 {f 往前, s 往左, w 多重, n 幾塊石頭, ring 石頭多遠}
##   boom   一圈光往外炸開 {r, blaze 火光多高, earth 不放光圈、改成一圈泥土往外掀, f 往前, s 往左, wait 幾秒後才炸, high 上下打得到多高, 其他是命中欄位}
##   scoop  貼著地撩上來，砍到 r 公尺內眼前與右邊的敵人 {命中欄位}；有 lift 就把小型的一起帶上半空，T 秒內跟著人走，頭目太重帶不動
##   chop   整把劍劈在地上：從人到劍尖這條線上的敵人 {f 劍尖往前多遠, s 往左多遠, w 線多粗, 命中欄位}
##   rift   地面從劍尖往前裂開，石塊沿著裂縫依序立起來 {f, s 從哪裡裂, d 多遠, v 多快, w 多粗, n 幾道, 命中欄位}
##   flip   把前面整塊地掀起來、翻過去砸在更前面，欄位見 src/combat/slab.gd
##   park   一輪月刃留在原地自己轉 {T 轉幾秒, n 割幾下, r, last 收尾炸開的 boom 欄位, 其他是命中欄位}，出招的人可以走開

const HIGH := 0.95
const TIP := 1.5                 ## 劍身多長
const SOIL := [Color("5b4330"), Color("443122"), Color("7a6248")]
const FADE := 0.55
const STEP := 0.80               ## 裂縫每隔幾公尺立一塊石頭

var fx: ArtFx
var l: Array = []
var pulls: Array = []
var plows: Array = []
var carry: Array = []            ## 被劍撩起來、跟著人一起在半空的敵人

func _init(f: ArtFx) -> void:
	fx = f

func clear() -> void:
	l.clear()
	pulls.clear()
	plows.clear()
	carry.clear()

## base 可以換掉出發的地方（p 位置, y 高度, d 方向），沒寫就是人現在站的地方
func add(by, c: Dictionary, h: Dictionary, base: Dictionary = {}) -> void:
	var o := {"by": by, "c": c, "h": h, "k": h.k, "t": 0.0, "p": by.pos, "y": by.y, "d": by.dir, "yaw": atan2(by.dir.x, by.dir.y), "beat": 0, "hit": 0, "done": false, "gone": 0.0, "slope": Vector2.ZERO}
	o.merge(base, true)
	for i in 2:
		var d := Vector2(1.5, 0) if i == 0 else Vector2(0, 1.5)
		o.slope[i] = clampf((Forest.height(o.p.x + d.x, o.p.y + d.y) - Forest.height(o.p.x - d.x, o.p.y - d.y)) / 3.0, -0.5, 0.5)
	if h.k == "plow":
		plows.append({"by": by, "t": 0.0, "T": h.T, "on": false, "p": Vector3.ZERO})
		return
	if h.k == "skid":
		plows.append({"by": by, "t": 0.0, "T": h.T, "feet": [Vector3.ZERO, Vector3.ZERO]})
		return
	if h.k == "bite":
		var x: Vector3 = by.blade() * Vector3(0, 0, TIP - 0.15)
		if h.has("dmg"):
			o.p = Vector2(x.x, x.z)
			for e in _near(o, h.r):
				var v: Vector2 = e.pos - o.p
				_hit(o, e, h.merged({"gash": Vector3(0, 1, 0)}), v.normalized() if v.length() > 0.05 else o.d, true)
		_break(by, Vector2(x.x, x.z), h.get("w", 1.0), h.get("n", 0), 0.34)
		return
	var tip: Vector2 = o.p + o.d * h.get("f", 0.0) + Vector2(o.d.y, -o.d.x) * h.get("s", 0.0)
	if h.k == "flip":
		fx.slabs.add(o)
		return
	if h.k == "crater":
		_break(by, tip, h.get("w", 2.0), h.get("n", 7), h.get("ring", 1.0))
		return
	if h.k == "scoop":
		for e in _near(o, h.r):
			var v: Vector2 = e.pos - o.p
			if v.length() > 0.8 and (v / v.length()).dot(o.d.rotated(0.5)) < -0.2:      # 左後方掃不到
				continue
			_hit(o, e, h.merged({"gash": Vector3(-o.d.y * 0.3, 1.0, o.d.x * 0.3)}), o.d, false)
			_sip(by)
			if h.has("lift") and not e.boss and not e.ghost:
				carry.append({"e": e, "by": by, "p": by.pos, "T": h.T})
		return
	if h.k == "chop":
		for e in _near(o, 4.0):
			if Geometry2D.get_closest_point_to_segment(e.pos, by.pos, tip).distance_to(e.pos) - e.radius < h.w:
				_hit(o, e, h.merged({"gash": Vector3(0, -1, 0)}), o.d, false)
				_sip(by)
		return
	if h.k == "rift":
		var met := []      # 好幾道裂縫從同一個地方出去，一隻只吃一下
		for i in h.get("n", 1):
			var d: Vector2 = o.d.rotated(TAU * i / h.get("n", 1))
			var at: Array = [Forest.ground(tip.x, tip.y)]
			for j in range(1, int(h.d / STEP) + 1):
				var q := tip + d * STEP * j + Vector2(-d.y, d.x) * (0.16 if j % 2 == 0 else -0.16)
				var g := Forest.ground(q.x, q.y)
				if absf(g.y - at[-1].y) > 0.6 or fx.world.forest.blocked(q, g.y + 0.5):      # 裂到牆腳就停
					break
				at.append(g)
			l.append(o.merged({"p": tip, "d": d, "at": at, "hits": met}, true))
		return
	if h.k == "tug":
		var to: Vector2 = by.pos + by.dir * h.get("f", 1.8)
		for e in fx.world.enemies:
			if e.alive() and not e.boss and not e.ghost and e.pos.distance_to(by.pos) - e.radius < h.r and (not h.has("arc") or absf(by.dir.angle_to(e.pos - by.pos)) < h.arc):
				var v: Vector2 = to - e.pos
				v = v.limit_length(minf(h.get("m", 1.0), maxf(0.0, v.length() - e.radius * 0.6))) + Vector2(by.dir.y, -by.dir.x) * h.get("side", 0.0)
				pulls.append({"e": e, "v": v, "t": 0.0, "T": 0.20})
		return
	o.p = tip
	l.append(o)

func step(dt: float) -> void:
	for i in range(pulls.size() - 1, -1, -1):      # 一下子拉過去，不是慢慢飄過來
		var q: Dictionary = pulls[i]
		var was: float = 1.0 - pow(1.0 - q.t / q.T, 2.0)
		q.t = minf(q.t + dt, q.T)
		var now: float = 1.0 - pow(1.0 - q.t / q.T, 2.0)
		if q.e.alive():
			fx._drag(q.e, q.e.pos + q.v * (now - was))
			if q.e.hover < 0.1:
				fx.world.fx.dust(q.e.pos.x, q.e.pos.y, 1, 0.40)
		if q.t >= q.T:
			pulls.remove_at(i)
	for i in range(carry.size() - 1, -1, -1):
		var q: Dictionary = carry[i]
		q.T -= dt
		if q.T <= 0.0 or not q.e.alive() or not fx.world.players.has(q.by) or q.by.art == "":      # 被打斷就放開
			carry.remove_at(i)
			continue
		var to: Vector2 = q.by.pos + q.by.dir * 1.35      # 掛在劍上帶到面前，落地時剛好在劍刃底下
		fx._drag(q.e, q.e.pos + q.by.pos - q.p + (to - q.e.pos) * (1.0 - exp(-4.0 * dt)))
		q.p = q.by.pos
	for i in range(plows.size() - 1, -1, -1):
		if not _plow(plows[i], dt):
			plows.remove_at(i)
	if not l.is_empty():
		fx.world.punch = minf(fx.world.punch, 0.15)
	for i in range(l.size() - 1, -1, -1):
		var o: Dictionary = l[i]
		o.t += dt
		if o.k == "rift":
			if not _rift(o):
				l.remove_at(i)
			continue
		if o.done:
			o.gone += dt
		if o.gone > FADE + 0.35:
			l.remove_at(i)
			continue
		if o.k == "park":
			_park(o, dt)
			continue
		if not o.done and o.t >= o.h.get("wait", 0.0):
			o.done = true
			_blast(o, o.h)
		if o.done and not o.h.has("earth"):
			_bloom(o, o.h.r, Reap.GLOW)

func _near(o: Dictionary, r: float) -> Array:
	return fx.world.enemies.filter(func(e): return e.alive() and e.pos.distance_to(o.p) - e.radius <= r and absf(e.y + e.hover + e.height * 0.5 - o.y - HIGH) <= o.h.get("high", 1.8) + e.height * 0.3 and not fx.reaps._walled(o, e.pos))

## soft：連續的小傷害，不頓格也不晃。穿月：同一下打中愈多隻愈痛
func _hit(o: Dictionary, e, h: Dictionary, d: Vector2, soft: bool) -> void:
	var by = o.by
	o.hit += 1
	var more: float = 0.0 if by.remote else by.perk("pierce") * mini(o.hit - 1, 3 + int(by.perk("piercen")))
	by.hurt(e, h.merged({"dmg": h.dmg * (1.0 + more / 100.0)}, true), d, o.c, e.pos.distance_to(by.pos) - e.radius > o.h.get("r", 4.0) + 0.5, soft)

## 劍刃砍中一個敵人就回魔力（聚魔第 5 級），震到的不算
func _sip(by) -> void:
	if not by.remote:
		by.mp = minf(100.0, by.mp + by.perk("wavemp"))

# ---------- 地面 ----------
## 劍尖拖過地面：犁出一道溝，土塊往劍走的方向翻起來
func _plow(o: Dictionary, dt: float) -> bool:
	o.t += dt
	if o.t > o.T or not fx.world.players.has(o.by):
		return false
	if o.has("feet"):
		var d: Vector2 = o.by.dir
		for i in 2:
			var q: Vector2 = o.by.pos + d * [0.30, -0.27][i] + Vector2(-d.y, d.x) * [-0.17, 0.17][i]
			fx.hurls.furrow(o.feet, i, Forest.ground(q.x, q.y), -d, 0.17)
		return true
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
	fx.world.fx.add(p + Vector3(0, 0.05, 0), v, s, randf_range(0.5, 1.0), fx.world.fx.lit(SOIL[randi() % 3] if randf() < 0.72 or p.x > Cave.X0 else Fx.LEAF, p.x, p.z), -15.0, 0.2, 0.0, false)

## 地面被砸壞：以 c 為中心往四面裂開，土塊飛起來；n 塊石板立起來圍成一圈
func _break(by, c: Vector2, k: float, n: int, ring: float, loud: bool = true) -> void:
	var g := Forest.ground(c.x, c.y)
	var cr: Array = []
	var m := 4 + roundi(1.6 * k) if loud else 0      # 沿著一條線裂過去的時候，裂痕由那條線自己畫
	for i in roundi(7.0 * k):      # 中間整片土翻開，愈外面愈碎
		var f := sqrt(randf())
		var s := Vector2.from_angle(randf() * TAU) * f * 0.42 * k
		_soil(g + Vector3(s.x, 0, s.y), lerpf(0.42, 0.14, f) * sqrt(k))
	for i in m:
		var way := Vector2.from_angle((i + randf_range(-0.3, 0.3)) * TAU / m)
		var q := c
		var a := g + Vector3(0, 0.05, 0)
		var far := 4 + roundi(k)
		var bend := randf_range(0.35, 0.6) * (1.0 if randf() < 0.5 else -1.0)
		way = way.rotated(-bend * 0.5)
		for j in far:      # 左一折、右一折地往外裂；隨便亂彎會像樹根
			way = way.rotated(bend * (1.0 if j % 2 == 0 else -1.0))
			q += way * randf_range(0.10, 0.24) * (0.6 + 0.4 * k)
			var b := Forest.ground(q.x, q.y) + Vector3(0, 0.05, 0)
			if absf(b.y - a.y) > 0.6:
				break
			cr.append([a, b, 0.045 * sqrt(k) * (1.0 - float(j) / far), 0.012 * j])
			a = b
	if loud:
		_crack(cr)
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
	if not loud:
		return
	by.snd("crash", 0.50, 1.0)
	by.snd("thud", 0.50, 3.0)
	by.snd("stomp", 0.55, 2.0)
	by.quake(minf(1.2, 0.55 * k))

## 裂縫一路往前竄，每到一段就掀起一塊石頭；裂到誰腳下誰就被頂一下。裂縫底下透出一點月光，跟著石頭一起熄掉
func _rift(o: Dictionary) -> bool:
	var h: Dictionary = o.h
	var at: Array = o.at
	while o.beat < at.size() and o.t * h.v >= o.beat * STEP:
		var g: Vector3 = at[o.beat]
		if o.beat > 0:
			_crack([[at[o.beat - 1] + Vector3(0, 0.05, 0), g + Vector3(0, 0.05, 0), 0.17 * (1.0 - 0.6 * o.beat / at.size()), 0.0]])
			var c := Vector2(g.x, g.z)
			var side := Vector2(-o.d.y, o.d.x) * (1.0 if o.beat % 2 == 0 else -1.0)
			_break(o.by, c, 1.1, 0, 0.0, false)
			fx.spikes(o.by, {}, [[c + side * 0.36, 0.0, (side + o.d * 0.35).normalized()]], {"show": true, "el": "earth", "T": 1.1, "size": 0.66 + 0.05 * o.beat})      # 石板一左一右往外翻
			if o.beat % 2 == 1:
				o.by.snd("stomp", 0.62 + 0.03 * o.beat, -1.0)
				o.by.quake(0.35)
			for e in _near(o, h.d + 0.5):
				if not o.hits.has(e) and e.pos.distance_to(Vector2(g.x, g.z)) - e.radius < h.w:
					o.hits.append(e)
					_hit(o, e, h.merged({"gash": Vector3(0, 1, 0)}), o.d, false)
		o.beat += 1
	var n := 0
	for i in at.size():
		var t: float = o.t - i * STEP / h.v
		if t <= 0.0 or t > 0.50:
			continue
		var s := Vector3(-o.d.y, 0, o.d.x) * 0.05
		fx.bm.rung(at[i] - Vector3(0, 0.1, 0) + s, at[i] + Vector3(o.d.x * 0.25, h.get("tall", 1.5), o.d.y * 0.25), i * 0.9, Vector2(t, 0.30), Color(Reap.GLOW, 1.0), n > 0)
		n += 1
	return o.t < at.size() * STEP / h.v + 0.5

## 裂痕：一段一段的 [起點, 終點, 多粗, 晚幾秒]
func _crack(s: Array, lit: bool = true) -> void:
	fx._mark({"k": "scar", "t": 0.0 if lit else 0.55, "T": 3.0, "bare": true, "l": s, "el": ArtFx.el({"el": "moon"})})

## 炸開：圈子裡的全部往外震
func _blast(o: Dictionary, h: Dictionary) -> void:
	var by = o.by
	o.hit = 0
	var got := _near(o, h.r * 1.08)
	for e in got:
		var v: Vector2 = e.pos - o.p
		_hit(o, e, h.merged({"gash": Vector3(v.x, 0.6, v.y).normalized()}), v.normalized() if v.length() > 0.05 else o.d, false)
	if h.has("earth"):
		_heave(o, h.r)
		return
	by.snd("crash", 0.62, 1.0)
	by.snd("burst_moon", 0.85, 0.0)
	by.quake(1.0)
	fx.gust(o.p, o.d, 1.6)
	fx.world.rift.flash = maxf(fx.world.rift.flash, 0.22)
	if not by.remote:
		fx.rush = maxf(fx.rush, 0.55)
	for i in 34:
		var a := randf() * TAU
		var d := Vector2(sin(a), cos(a))
		fx.world.fx.add(_at(o, d * randf_range(0.4, 1.6), 0.4), Vector3(d.x * randf_range(5, 12), randf_range(1.5, 7.0), d.y * randf_range(5, 12)), randf_range(0.05, 0.14), randf_range(0.4, 0.9), Fx.LEAF if randf() < 0.4 else (Color.WHITE if randf() < 0.5 else ArtFx.el(o.h)[1]), -8.0, 1.0)

## 泥土往四面八方掀出去：愈外面愈矮，最外面剩一圈塵土，看得出震到多遠
func _heave(o: Dictionary, r: float) -> void:
	fx.gust(o.p, o.d, 1.3)
	if not o.by.remote:
		fx.rush = maxf(fx.rush, 0.4)
	for i in roundi(26.0 * r):
		var d := Vector2.from_angle(randf() * TAU)
		var f := sqrt(randf())
		var q: Vector2 = o.p + d * r * f * 0.8
		_clod(Vector3(q.x, Forest.height(q.x, q.y), q.y), Vector3(d.x * 3.4, lerpf(6.4, 2.2, f) * randf_range(0.6, 1.0), d.y * 3.4), lerpf(0.19, 0.08, f) * randf_range(0.7, 1.2))
	for i in roundi(7.0 * r):
		var d := Vector2.from_angle((i + randf()) * TAU / roundi(7.0 * r))
		for f in [0.55, 0.95]:
			var q: Vector2 = o.p + d * r * f
			fx.world.fx.dust(q.x, q.y, 1, 0.5)

## 炸開的光：一圈寬氣流往外推，後面跟著一圈往外倒的爆焰
func _bloom(o: Dictionary, r: float, col: Color) -> void:
	var cam := Vector2(fx.gm.cam.z.x, fx.gm.cam.z.z).normalized()
	var t: float = o.gone + (0.07 if o.h.has("wait") else 0.04)      # 打中的那一下會頓住，光要先撐開一點，才不會定格成一顆小球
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

## 留在原地的月輪：貼著地的一輪光，自己轉，走進去就被割。敵人不會被它帶著繞
func _park(o: Dictionary, dt: float) -> void:
	var h: Dictionary = o.h
	while o.beat < h.n and o.t >= h.T * (o.beat + 0.5) / h.n:
		o.beat += 1
		o.by.snd("swing_great", 0.95 + 0.04 * o.beat, -5.0)
		for e in _near(o, h.r):
			var v: Vector2 = e.pos - o.p
			var along := (Vector2(v.y, -v.x) if v.length() > 0.05 else o.d as Vector2).normalized()
			_hit(o, e, h, along * 0.2, true)
			fx.gash(e.at() + Vector3(0, e.height * 0.45, 0), Vector3(along.x, 0.15, along.y), e.radius + 0.5, ArtFx.el(h)[0])
	if o.t >= h.T and not o.done:
		o.done = true
		if h.has("last"):
			o.h = h.merged(h.last, true)
			_blast(o, o.h)
	var on := smoothstep(0.0, 0.18, o.t)
	if o.done:
		if o.h.has("last"):
			_bloom(o, o.h.r, Reap.GLOW)
		on *= 1.0 - clampf(o.gone / 0.35, 0.0, 1.0)
	if on <= 0.0:
		return
	var cam := Vector2(fx.gm.cam.z.x, fx.gm.cam.z.z).normalized()
	for ring in 2:      # 外圈一道寬的、內圈一道窄的，轉得不一樣快
		var q: float = o.h.r * [1.0, 0.58][ring]
		var turn: float = o.t * [-7.0, -10.5][ring] + ring * 2.4
		for i in 41:
			var s := i / 40.0
			var a: float = o.yaw + turn + s * 5.2
			var d := Vector2(sin(a), cos(a))
			var back := maxf(0.0, d.dot(cam))
			fx.sm.rung(_at(o, d * q * (0.66 - 0.06 * ring), 0.12), _at(o, d * q, 0.30 + 0.22 * ring), a * 1.8 + ring * 31.0, Vector2(0.10, minf(1.3, minf(s * 1.6, 1.0 - s) * 9.0)), Color(Reap.GLOW, on * (1.0 - 0.35 * back)), i > 0)
	if randf() < 14.0 * dt:
		var d := Vector2.from_angle(randf() * TAU)
		_clod(_at(o, d * o.h.r * randf_range(0.5, 0.95), 0.0), Vector3(-d.y * 3.0, randf_range(1.0, 2.4), d.x * 3.0), randf_range(0.05, 0.11))

func _at(o: Dictionary, v: Vector2, y: float) -> Vector3:
	return Vector3(o.p.x + v.x, o.y + v.dot(o.slope) + y, o.p.y + v.y)
