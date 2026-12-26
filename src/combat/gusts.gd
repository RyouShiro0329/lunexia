class_name Gusts
extends RefCounted
## 刀用的風與霧。
##   weasel 鐮鼬：會自己找人的風 {T 幾秒, v 每秒幾公尺, gap 同一隻隔幾秒才再割, n 幾陣, 命中欄位, first／second 前兩陣換掉的命中欄位, heal 最後一陣回到身邊收回幾成剛失去的生命}
##   rive   隔空裂開：看準 d 公尺內的一隻，delay 秒後那個位置整塊裂開 {d, r 多大, delay, a 切口斜幾弧度, 命中欄位, suck 裂口把附近的吸過去 {r, m}}
##   mist   白霧 {r, T, slow 走進來的慢幾秒, hide 自己站在裡面敵人就看不見（剛出手的那一下除外）, at, f}
##          短劍的煙也用它：murky 是灰的、blind 裡面的敵人看不見（頭目只有前半段）、dim 自己在裡面也看不遠、cover 自己在裡面時身上有哪個增益

const TURN := 9.0                ## 鐮鼬每秒轉幾弧度
const SHY := 1.6                 ## 出手之後幾秒內，霧藏不住人
const FOG := Color(0.88, 0.92, 0.95, 0.55)
const SMOKE := Color(0.40, 0.38, 0.40, 0.62)

var fx: ArtFx
var l: Array = []
var cracks: Array = []
var fogs: Array = []

func _init(f: ArtFx) -> void:
	fx = f

func clear() -> void:
	l.clear()
	cracks.clear()
	fogs.clear()

func step(dt: float) -> void:
	for q in [[l, _fly], [cracks, _crack], [fogs, _fog]]:
		for i in range(q[0].size() - 1, -1, -1):
			q[0][i].t += dt
			if not q[1].call(q[0][i], dt):
				q[0].remove_at(i)

# ---------- 鐮鼬 ----------
func weasel(by, c: Dictionary, h: Dictionary) -> void:
	var n: int = h.get("n", 1)
	for i in n:
		var d: Vector2 = by.dir.rotated((i - (n - 1) / 2.0) * 0.9)
		var k: Dictionary = h.merged(h.get(["first", "second"][i], {}), true) if n > 1 and i < 2 else h
		l.append({"by": by, "c": c, "h": k, "t": 0.0, "p": by.ground() + Vector3(d.x, 1.0, d.y), "d": d, "bit": {}, "tail": [], "last": n > 1 and i == n - 1, "i": i})

func _fly(o: Dictionary, dt: float) -> bool:
	var h: Dictionary = o.h
	var by = o.by
	var at := Vector2(o.p.x, o.p.z)
	var home: bool = o.t > h.T and o.last and h.has("heal")
	if o.t > h.T and not home or not by.alive() or o.t > h.T + 2.5:
		return false
	var to = null
	if home:
		to = by.pos
		if at.distance_to(by.pos) < 1.2:
			if not by.remote:
				by.mend(h.heal)
			return false
	else:
		var bd := 16.0
		for e in fx.world.enemies:      # 剛咬過的先放著，去找別隻
			if not e.alive() or e.pos.distance_to(by.pos) > 18.0:
				continue
			var k: float = e.pos.distance_to(at) + (7.0 if o.t - o.bit.get(e, -9.0) < h.gap else 0.0)
			if k < bd:
				bd = k
				to = e.pos
		if to == null:      # 沒有人就在主人身邊打轉
			to = by.pos + Vector2.from_angle(o.t * 3.0 + o.i * 2.1) * 2.6
	var w: Vector2 = to - at
	if w.length() > 0.2:
		o.d = o.d.rotated(clampf(o.d.angle_to(w), -TURN * dt, TURN * dt))
	at += o.d * h.v * dt
	var g := Forest.height(at.x, at.y)
	o.p = Vector3(at.x, lerpf(o.p.y, g + 0.95 + 0.25 * sin(o.t * 8.0 + o.i), 1.0 - exp(-12.0 * dt)), at.y)
	for e in fx.world.enemies:
		if home or not e.alive() or o.t - o.bit.get(e, -9.0) < h.gap or e.pos.distance_to(at) > e.radius + 0.7 or absf(e.y + e.hover + e.height * 0.5 - o.p.y) > e.height * 0.5 + 1.3:
			continue
		o.bit[e] = o.t
		by.hurt(e, h, o.d, o.c, true)
		fx.gash(e.at() + Vector3(0, e.height * 0.6, 0), Vector3(o.d.x, randf_range(-0.3, 0.3), o.d.y), 0.9, ArtFx.EL.wind[1])
		Sfx.at("cut", o.p, 1.4, -5.0)
	_draw(o, dt)
	return true

## 一彎鐮刀似的風刃，後面拖著一條細長的風
func _draw(o: Dictionary, dt: float) -> void:
	var col: Array = ArtFx.EL.wind
	var a := clampf(o.t / 0.15, 0.0, 1.0)
	var f := Vector3(o.d.x, 0, o.d.y)
	var s := Vector3(-o.d.y, 0, o.d.x)
	Flare.blade(fx.pm, o.p, f, s, Vector3.UP, 0.85, 0.42, 0.04, 1.2, ArtFx.tone(col[0]), a, -1.0, 1.0, 10, o.i)
	o.tail.push_front(o.p + s * 0.18 * sin(o.t * 21.0))
	if o.tail.size() > 14:
		o.tail.pop_back()
	for k in o.tail.size() - 1:
		fx.gm.line(o.tail[k], o.tail[k + 1], 0.10 * (1.0 - k / 14.0), col[k % 2], a * (0.9 - k * 0.06))
	if randf() < dt * 18.0:
		fx.world.fx.add(o.p, Vector3(randf_range(-1, 1), randf_range(0.2, 1.6), randf_range(-1, 1)), randf_range(0.05, 0.10), 0.5, Fx.LEAF, -2.0, 1.0)

# ---------- 隔空裂開 ----------
func rive(by, c: Dictionary, h: Dictionary) -> void:
	var e = by.foe(h.d)
	var p: Vector2 = e.pos + e.velocity() * h.get("delay", 0.2) * 0.8 if e != null else by.pos + by.dir * minf(6.0, h.d)
	var side: Vector2 = Vector2(-by.dir.y, by.dir.x)
	cracks.append({"by": by, "c": c, "h": h, "t": 0.0, "p": p, "y": Forest.height(p.x, p.y) + 1.05, "s": side, "d": by.dir, "cut": false})

func _crack(o: Dictionary, dt: float) -> bool:
	var h: Dictionary = o.h
	var wait: float = h.get("delay", 0.2)
	var col: Array = ArtFx.EL[h.get("el", "wind")]
	var tilt: float = h.get("a", 0.0)
	var x: Vector3 = Vector3(o.s.x * cos(tilt), sin(tilt), o.s.y * cos(tilt)) * (h.r + 0.5)
	var c := Vector3(o.p.x, o.y, o.p.y)
	if o.t < wait:      # 裂開之前只有一條幾乎看不見的細線
		var u: float = o.t / wait
		fx.gm.line(c - x * u, c + x * u, 0.025, col[1], 0.35 + 0.5 * u)
		return true
	if not o.cut:
		o.cut = true
		fx.split(c - x, c + x, col[1])
		fx.spray(c, 12, 3.4, col, -2.0)
		fx.world.fx.dust(o.p.x, o.p.y, 6, 0.5)
		Sfx.at("cut2", c, 1.2)
		Sfx.at("wind_cut", c, 1.1, -6.0)
		o.by.quake(0.25)
		for e in fx.world.enemies:
			if e.alive() and e.pos.distance_to(o.p) < h.r + e.radius and absf(e.y + e.hover + e.height * 0.5 - o.y) < 2.4:
				o.by.hurt(e, h, o.d, o.c, true)
	if not h.has("suck"):
		return false
	var left: float = wait + 0.8 - o.t      # 真空把四周的空氣連同敵人一起扯進來
	for e in fx.world.enemies:
		var v: Vector2 = o.p - e.pos
		if e.alive() and not e.boss and not e.ghost and v.length() > 0.5 and v.length() < h.suck.r + e.radius:
			fx._drag(e, e.pos + v.normalized() * minf(v.length(), h.suck.m * dt / 0.8))
	for k in 3:
		var an := randf() * TAU
		var q := Vector3(cos(an), randf_range(-0.3, 0.5), sin(an))
		fx.world.fx.add(c + q * h.suck.r * 0.7, -q * h.suck.r * 1.6, randf_range(0.04, 0.09), 0.4, col[0].lerp(col[1], randf()), 0.0, 0.0, 0.0, false)
	return left > 0.0

# ---------- 白霧 ----------
func mist(by, p: Vector2, h: Dictionary) -> void:
	fogs.append({"by": by, "c": by.ctx, "h": h, "t": 0.0, "p": p, "puff": 0.0})
	if h.get("hide", false):
		by.shown = SHY * 2.0
	for i in int(h.r * 5.0):
		_puff(p, h.r, 1.4, h.get("murky", false))

func _fog(o: Dictionary, dt: float) -> bool:
	var h: Dictionary = o.h
	var by = o.by
	o.puff += dt * h.r * 7.0
	while o.puff > 0.0 and o.t < h.T - 0.6:
		o.puff -= 1.0
		_puff(o.p, h.r, 0.4, h.get("murky", false))
	if h.get("hide", false) and not by.remote and by.alive() and by.pos.distance_to(o.p) < h.r and by.shown > SHY:
		by.buffs.hide = maxf(by.buffs.get("hide", 0.0), 0.25)
	if h.has("slow"):
		for e in fx.world.enemies:
			if e.alive() and not e.flying and e.pos.distance_to(o.p) < h.r and not fx.world.ails.has(e, "slow"):
				fx.world.ails.afflict(e, {"slow": h.slow}, Vector2.ZERO, by)
	if h.has("blind"):
		o.beat = o.get("beat", 0.0) - dt
		if o.beat <= 0.0:
			o.beat = 0.25
			for e in fx.world.enemies:
				if e.alive() and e.pos.distance_to(o.p) < h.r + e.radius * 0.5 and (not e.boss or o.t < h.T * 0.5):
					by.hurt(e, {"dmg": 0.0, "blind": h.blind}, by.dir, o.c, true, true)
	if by.pos.distance_to(o.p) < h.r and not by.remote:
		if h.get("dim", false):
			by.dim = 0.15
		if h.get("cover", "") != "":
			by.buffs[h.cover] = maxf(by.buffs.get(h.cover, 0.0), 0.2)
	return o.t < h.T

func _puff(p: Vector2, r: float, v: float, dark: bool = false) -> void:
	var an := randf() * TAU
	var q := p + Vector2.from_angle(an) * r * sqrt(randf())
	fx.world.fx.add(Vector3(q.x, Forest.height(q.x, q.y) + randf_range(0.2, 1.3), q.y), Vector3(cos(an) * v, randf_range(0.05, 0.35), sin(an) * v), randf_range(0.35, 0.75) * (1.25 if dark else 1.0), randf_range(1.0, 1.9), SMOKE if dark else FOG, 0.0, 1.0, 0.8)
