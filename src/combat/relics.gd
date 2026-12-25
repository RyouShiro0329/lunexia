class_name Relics
extends RefCounted
## 魔導具的招式留在場上的東西。
##   posts  留在外面自己射擊的魔導具 {T, gap 幾秒射一次, range, 命中欄位}
##   prisms 折光：一隻一隻彈過去的光 {d 第一段多遠, hop 之後每段多遠, n 再彈幾隻, keep 每彈一次剩幾成}
##   flips  反轉 {wait 幾秒後浮起來, r, up 多高, hang 停多久, 命中欄位是摔下來那一下, wave 落地時波及旁邊的命中欄位}
##   holes  黑星 {T, r, pull, tick, 命中欄位, boom 放開時的命中欄位}
##   ties   鎖印 {n 幾隻, T, k 分擔幾成, far 離多遠會斷, yoke 拉到一起撞的命中欄位}
##   domes  結界 {T, r, follow 跟著人走, fence 敵人也進不來, heal 每秒回復幾成生命}
##   charms 護符 {n 幾張, T, mend 擋下時回復幾成生命, inv 擋下後幾秒打不到, boom 碎掉時炸攻擊者}
##   hexes  貼在敵人身上的逆咒：牠一出手就炸
##   covers 合盾：罩住旁邊的同伴 {r, T}
##   pits   隕石砸出來的坑，下一顆落在同一個坑裡更痛（被動 pit）
## 別人放的只畫出來，傷害由他自己算（by.hurt 會擋掉）；結界、護符、合盾是每個人在自己的畫面上算自己的。

const COVER := 0.3               ## 合盾替同伴擋掉幾成
const THROWN := ["wave", "spike", "drop"]      ## 結界擋得住的：地面震波、地刺、落晶
const PIT := 4.0                 ## 坑留幾秒
const HOVER := Vector3(0, 1.5, 0)

var fx: ArtFx
var posts: Array = []
var prisms: Array = []
var flips: Array = []
var holes: Array = []
var ties: Array = []
var domes: Array = []
var charms: Array = []
var hexes: Array = []
var covers: Array = []
var pits: Array = []

func _init(f: ArtFx) -> void:
	fx = f

func clear() -> void:
	for l in [posts, prisms, flips, holes, ties, domes, charms, hexes, covers, pits]:
		l.clear()

func step(dt: float) -> void:
	for q in [[posts, _post], [prisms, _prism], [flips, _flip], [holes, _hole], [ties, _tie], [domes, _dome], [charms, _charm], [hexes, _hex], [covers, _cover], [pits, _pit]]:
		for i in range(q[0].size() - 1, -1, -1):
			var o: Dictionary = q[0][i]
			o.t += dt
			if not q[1].call(o, dt):
				q[0].remove_at(i)

func _mid(e) -> Vector3:
	return e.at() + Vector3(0, e.height * 0.55, 0)

func _to(e, p: Vector2, by) -> Vector2:
	return (e.pos - p).normalized() if e.pos.distance_to(p) > 0.05 else by.dir

func _in(p: Vector2, r: float) -> Array:
	return fx.spells._in(p, r)

## 離 p 最近的敵人，skip 裡的不算
func _near(p: Vector2, r: float, skip: Array = []) -> Array:
	var l: Array = _in(p, r).filter(func(e): return not skip.has(e))
	l.sort_custom(func(a, b): return a.pos.distance_to(p) < b.pos.distance_to(p))
	return l

# ---------- 留守 ----------
func post(by, c: Dictionary, h: Dictionary) -> void:
	posts = posts.filter(func(o): return o.by != by)
	var q: Vector2 = by.pos + by.dir * 0.6
	posts.append({"by": by, "c": c, "h": h, "t": 0.0, "p": Forest.ground(q.x, q.y) + HOVER, "tick": 0.3})
	by.snd("eye", 0.9, -4.0)

func post_of(by):
	for o in posts:
		if o.by == by:
			return o
	return null

func _post(o: Dictionary, dt: float) -> bool:
	var h: Dictionary = o.h
	if o.t > h.T or not o.by.alive() or o.by.weapon_id() != "relic":
		return false
	var p2 := Vector2(o.p.x, o.p.z)
	fx.gm.hoop(fx._pts(p2, 0.7, 16), Forest.ground(p2.x, p2.y), 0.05, ArtFx.EL.moon[0], 0.7 * clampf(h.T - o.t, 0.0, 1.0))
	o.tick -= dt
	if o.tick <= 0.0:
		var l := _near(p2, h.range)
		o.tick = h.gap if not l.is_empty() else 0.1
		if not l.is_empty():
			var v: Vector3 = (_mid(l[0]) - o.p).normalized() * h.speed
			fx.shot(o.by, o.c, "orb", o.p + v.normalized() * 0.4, v, h, 0.0)
			Sfx.at("swing", o.p, 1.7, -12.0)
	return true

# ---------- 折光 ----------
func prism(by, c: Dictionary, h: Dictionary) -> void:
	var a: Vector3 = by.blade().origin
	var e = by.foe(h.d)
	if e == null:      # 沒有敵人就是一道光射出去
		fx.beam(a, a + Vector3(by.dir.x, 0, by.dir.y) * h.d, 0.12, ArtFx.EL.moon[0])
		return
	prisms.append({"by": by, "c": c, "h": h, "t": 0.0, "a": a, "e": e, "skip": [e], "k": 1.0, "left": h.n})

func _prism(o: Dictionary, _dt: float) -> bool:
	if o.t < 0.0:
		return true
	var e = o.e
	if not is_instance_valid(e):
		return false
	var b := _mid(e)
	fx.beam(o.a, b, 0.05 + 0.10 * o.k, ArtFx.EL.moon[0])
	fx.glint(b, 0.9 * o.k, ArtFx.EL.moon[1])
	Sfx.at("iai_go", b, 1.5 + 0.2 * o.skip.size(), -7.0)
	if e.alive():
		o.by.hurt(e, o.h.merged({"dmg": o.h.dmg * o.k}, true), Vector2(b.x - o.a.x, b.z - o.a.z).normalized(), o.c, true)
	if o.left <= 0:
		return false
	var l := _near(e.pos, o.h.hop, o.skip)
	if l.is_empty():
		return false
	o.a = b
	o.e = l[0]
	o.skip.append(l[0])
	o.k *= o.h.keep
	o.left -= 1
	o.t = -0.07
	return true

# ---------- 反轉 ----------
func flip(by, c: Dictionary, h: Dictionary) -> void:
	flips.append({"by": by, "c": c, "h": h, "t": 0.0, "p": ArtEvents.spot(by, h.get("at", "foe"), h.get("f", 5.0)), "l": [], "up": false, "down": false})

func _flip(o: Dictionary, dt: float) -> bool:
	var h: Dictionary = o.h
	var ails: Ailments = fx.world.ails
	var g := Forest.ground(o.p.x, o.p.y)
	var col: Array = ArtFx.EL.dark
	var on := clampf(o.t / h.wait, 0.0, 1.0)
	if not o.down:
		fx.gm.floor_disc(fx._pts(o.p, h.r, 24), g + Vector3(0, 0.06, 0), col[0].darkened(0.4), 0.10 * on, 0.55 * on)
		fx.gm.hoop(fx._pts(o.p, h.r, 24), g, 0.10, col[1], on)
		if randf() < dt * (20.0 + 50.0 * on):      # 碎石子先飄起來
			var q: Vector2 = o.p + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * h.r
			fx.world.fx.add(Forest.ground(q.x, q.y), Vector3(0, randf_range(1.0, 2.6) * (0.4 + on), 0), randf_range(0.05, 0.13), 0.9, col[1].lerp(Color(0.5, 0.44, 0.38), randf()), 0.6, 0.0)
	if o.t < h.wait:
		return true
	if not o.up:
		o.up = true
		o.l = _in(o.p, h.r)
		fx.world.fx.shock(g, h.r, ArtFx.vec(col[0]))
		Sfx.at("eye", g, 0.5, 0.0)
		o.by.quake(0.4)
		for e in o.l:
			o.by.hurt(e, {"dmg": h.get("start", 8.0), "lift": 7.0, "stun": 0.6, "blunt": true, "el": "dark"}, _to(e, o.p, o.by), o.c, true, true)
	if o.t < h.wait + h.hang:      # 停在半空
		for e in o.l:
			var s: Dictionary = ails.of.get(e, {}) if is_instance_valid(e) else {}
			if s.get("lift", 0.0) > 0.0:
				s.lift = lerpf(s.lift, h.up + 0.12 * sin(o.t * 3.0 + e.pos.x), 1.0 - exp(-7.0 * dt))
				s.lv = 0.0
		return true
	if not o.down:
		o.down = true
		o.end = o.t
		for e in o.l:
			if is_instance_valid(e) and ails.lifted(e):
				ails.of[e].lv = -h.get("fall", 3.0)
	for i in range(o.l.size() - 1, -1, -1):      # 誰先著地誰先痛
		var e = o.l[i]
		if is_instance_valid(e) and e.alive() and ails.lifted(e) and o.t < o.end + 1.0:
			continue
		o.l.remove_at(i)
		if not is_instance_valid(e) or not e.alive() or h.dmg <= 0.0:
			continue
		var at := Forest.ground(e.pos.x, e.pos.y)
		fx.world.fx.shock(at, 1.8, ArtFx.vec(col[0]))
		fx.spray(at + Vector3(0, 0.2, 0), 8, 4.0, ArtFx.EL.earth, -8.0)
		Sfx.at("crash", at, 0.8, -3.0)
		o.by.quake(0.4)
		o.by.hurt(e, h, _to(e, o.p, o.by), o.c, true)
		if h.has("wave"):
			for q in _near(e.pos, h.wave.r, [e]):
				o.by.hurt(q, h.wave, _to(q, e.pos, o.by), o.c, true)
	return not o.l.is_empty()

# ---------- 黑星 ----------
func hole(by, c: Dictionary, h: Dictionary) -> void:
	holes.append({"by": by, "c": c, "h": h, "t": 0.0, "p": ArtEvents.spot(by, h.get("at", "there"), h.get("f", 6.0)), "tick": 0.0})

func _hole(o: Dictionary, dt: float) -> bool:
	var h: Dictionary = o.h
	var g := Forest.ground(o.p.x, o.p.y)
	if not o.by.alive():
		return false
	if o.t >= h.T:
		var col: Array = ArtFx.EL.dark
		fx.world.fx.shock(g, h.boom.r, ArtFx.vec(col[1]))
		fx.world.fx.shock(g, h.boom.r * 0.6, ArtFx.vec(col[0]))
		fx.spray(g + Vector3(0, 1.2, 0), 40, 9.0, col, -3.0)
		fx.world.rift.flash = maxf(fx.world.rift.flash, 0.5)
		Sfx.at("crash", g, 0.45, 4.0)
		o.by.quake(1.4)
		for e in _in(o.p, h.boom.r):
			o.by.hurt(e, h.boom, _to(e, o.p, o.by), o.c, true)
		return false
	var a := smoothstep(0.0, 0.3, o.t)
	ball(g + Vector3(0, 1.5, 0), (0.55 + 0.35 * o.t / h.T) * a, o.t, 1.0, h.r)
	o.tick -= dt
	var bite: bool = o.tick <= 0.0
	if bite:
		o.tick = h.tick
	for e in _in(o.p, h.r):
		var v: Vector2 = o.p - e.pos
		if not e.boss and not e.ghost and v.length() > 0.5:
			fx._drag(e, e.pos + v.normalized() * minf(h.pull * dt, v.length() - 0.4))
		if bite:
			o.by.hurt(e, h, v.normalized() if v.length() > 0.1 else o.by.dir, o.c, true, true)
	return true

## 黑色的球：中間全黑、外面一圈光，四周的碎屑往裡面捲
func ball(c: Vector3, r: float, t: float, a: float, wide: float) -> void:
	var col: Array = ArtFx.EL.dark
	var gm := fx.gm
	for k in 3:      # 外面一圈一圈的光
		var an := t * (2.4 - 0.5 * k) + k * 2.1
		var f := Vector3(cos(an), 0.35 * sin(an * 0.6 + k), sin(an)).normalized()
		gm.arc(c, f, f.cross(Vector3.UP).normalized(), r * (1.55 + 0.45 * k), 0.07, 2.4, col[1 if k == 0 else 0], a, 12)
	gm.rounds(c, gm.cam.x, gm.cam.y, r * 1.18, col[1], a, 14)
	gm.rounds(c + gm.cam.z * 0.02, gm.cam.x, gm.cam.y, r * 1.06, Color(0.05, 0.02, 0.09), a, 14)
	var g := Forest.ground(c.x, c.z)
	for k in 2:      # 地上一圈一圈往中間縮
		var u := 1.0 - fmod(t * 0.9 + k * 0.5, 1.0)
		gm.hoop(fx._pts(Vector2(c.x, c.z), maxf(0.2, wide * u), 22), g, 0.08, col[0].lerp(col[1], u), a * (1.0 - u) * 1.6)
	if randf() < 0.7:
		var q := Vector3(randf_range(-1, 1), randf_range(-0.4, 0.8), randf_range(-1, 1)).normalized() * wide * randf_range(0.4, 0.9)
		fx.world.fx.add(c + q, -q / 0.4, randf_range(0.04, 0.11), 0.4, col[0].lerp(col[1], randf()), 0.0, 0.0, 0.0, false)

# ---------- 咒印 ----------
## 照到的咒印立刻發動
func flare(by, c: Dictionary, e, h: Dictionary) -> void:
	if not fx.world.ails.has(e, "mark"):
		return
	if not h.get("keep", false):
		fx.world.ails.of[e].mark = 0.0
	fx.strike(by, c, e, h, 0.0, "burst")

## 替 e 補上印
func _stamp(by, c: Dictionary, e, secs: float, more: Dictionary = {}) -> void:
	by.hurt(e, {"dmg": 4.0, "mark": secs, "el": "gold"}.merged(more, true), _to(e, by.pos, by), c, true, true)
	fx.glint(_mid(e), 0.9, ArtFx.EL.gold[0])

## 倒下的那隻身上的印跳到旁邊
func jump(by, e, n: int) -> void:
	for q in _near(e.pos, 7.0, [e]).filter(func(x): return not fx.world.ails.has(x, "mark")).slice(0, n):
		fx.bolt(_mid(e), _mid(q), ArtFx.EL.gold[0])
		_stamp(by, by.moonlight(["rune"]), q, 6.0)

## 傳印：打有印的那隻，印傳給旁邊的
func pass_on(by, c: Dictionary, h: Dictionary) -> void:
	var l: Array = ArtEvents.near(by, h.range)
	var on: Array = l.filter(func(e): return fx.world.ails.has(e, "mark"))
	if l.is_empty():
		by._say("附近沒有敵人", "d")
		return
	var a = l[0] if on.is_empty() else on[0]
	fx.beam(by.blade().origin, _mid(a), 0.08, ArtFx.EL.gold[0])
	by.hurt(a, h, _to(a, by.pos, by), c, true)
	if on.is_empty():
		by._say("沒有印可以傳", "d")
		return
	var to := _near(a.pos, h.hop, [a]).slice(0, h.n)
	if to.is_empty():
		by._say("旁邊沒有別的敵人", "d")
	for q in to:
		fx.bolt(_mid(a), _mid(q), ArtFx.EL.gold[0])
		fx.bolt(_mid(a), _mid(q), ArtFx.EL.gold[1])
		by.hurt(q, h.merged({"dmg": h.dmg * h.k, "mark": h.secs}, true), _to(q, a.pos, by), c, true)
	Sfx.at("iai_click", _mid(a), 0.9, 0.0)

## 收印：身上有印的都收回來，一個換一顆魔石
func reclaim(by, c: Dictionary, h: Dictionary) -> void:
	var on: Array = ArtEvents.near(by, h.range).filter(func(e): return fx.world.ails.has(e, "mark")).slice(0, 3)
	if on.is_empty():
		by._say("沒有印可以收", "d")
	for e in on:
		fx.world.ails.of[e].mark = 0.0
		fx.bolt(_mid(e), by.blade().origin, ArtFx.EL.gold[1])
		by.hurt(e, h, _to(e, by.pos, by), c, true)
	if not on.is_empty():
		by.charge_gem(on.size(), true)

# ---------- 鎖印 ----------
func tie(by, c: Dictionary, h: Dictionary) -> void:
	var l: Array = ArtEvents.near(by, h.range).slice(0, 1)
	if l.is_empty():
		by._say("附近沒有敵人", "d")
		return
	l.append_array(_near(l[0].pos, h.far * 0.8, l).slice(0, h.n - 1))
	if l.size() < 2:
		by._say("只有一隻，鎖不起來", "d")
	for e in l:
		by.hurt(e, h, _to(e, by.pos, by), c, true)
	if l.size() < 2:
		return
	ties = ties.filter(func(o): return o.by != by)
	ties.append({"by": by, "c": c, "h": h, "l": l, "t": 0.0, "hit": false})
	Sfx.at("iai_click", _mid(l[0]), 0.6, 2.0)

func _tie(o: Dictionary, dt: float) -> bool:
	var h: Dictionary = o.h
	o.l = o.l.filter(func(e): return is_instance_valid(e) and e.alive() and e.pos.distance_to(o.l[0].pos) < h.far)
	if o.l.size() < 2 or o.t > h.T or not o.by.alive():
		if o.l.size() == 1 and o.t < h.T:
			fx.world.say(o.l[0].at() + Vector3(0, o.l[0].height + 0.6, 0), "鎖斷了", "d")
		return false
	for i in range(1, o.l.size()):
		_link(_mid(o.l[0]), _mid(o.l[i]), o.t, clampf((h.T - o.t) * 2.0, 0.0, 1.0))
	if h.has("yoke") and not o.hit:      # 拉到一起撞
		var c: Vector2 = o.l[0].pos
		if not o.l[0].boss:
			for e in o.l.slice(1):
				c = e.pos if e.boss else (c + e.pos) * 0.5
		var far := 0.0
		for e in o.l:
			var v: Vector2 = c - e.pos
			far = maxf(far, v.length() - e.radius)
			if o.t > 0.25 and not e.boss and not e.ghost and v.length() > 0.3:
				fx._drag(e, e.pos + v.normalized() * minf(v.length(), 16.0 * dt))
		if o.t > 0.25 and (far < 0.7 or o.t > 0.9):
			o.hit = true
			var g := Forest.ground(c.x, c.y)
			fx.world.fx.shock(g, 2.2, ArtFx.vec(ArtFx.EL.gold[0]))
			Sfx.at("crash", g, 0.9, 0.0)
			o.by.quake(0.7)
			for e in o.l:
				o.by.hurt(e, h.yoke, _to(e, c, o.by), o.c, true)
	return true

## 一節一節的鎖鏈
func _link(a: Vector3, b: Vector3, t: float, k: float) -> void:
	var n := clampi(int(a.distance_to(b) / 0.42), 2, 24)
	var last := a
	for i in range(1, n + 1):
		var u := float(i) / n
		var q := a.lerp(b, u) - Vector3(0, 0.5 * sin(PI * u) * (1.0 + 0.2 * sin(t * 4.0)), 0)
		fx.gm.spindle(last, q, 0.10 if i % 2 == 0 else 0.05, ArtFx.EL.gold[i % 2], k)
		last = q

## 鎖在一起的，一隻挨打其他的也分到幾成
func share(e, dmg: int, info: Dictionary) -> void:
	if info.get("tied", false) or info.get("src") == null:
		return
	for o in ties:
		if not o.l.has(e):
			continue
		for q in o.l:
			if q != e and is_instance_valid(q) and q.alive():
				q.take_hit({"dmg": dmg * o.h.k, "dir": _to(q, e.pos, o.by), "src": info.src, "skull": 1.0, "back": 1.0, "stun": 0.0, "ranged": true, "flat": true, "tied": true, "soft": true, "lv": 1, "el": "gold"})

# ---------- 逆咒 ----------
## 身上帶著逆咒：誰打你就炸誰
func retort(by, src) -> void:
	if by.remote or by.curse.is_empty() or src == null or not src.has_method("measure") or not src.alive():
		return
	_burst(by, by.curse.c, src, by.curse.h)
	if by.curse.h.has("left"):
		by.curse.left -= 1
		if by.curse.left <= 0:
			by.buffs.erase("curse")

func _burst(by, c: Dictionary, e, h: Dictionary) -> void:
	fx.world.fx.shock(e.at(), 1.6, ArtFx.vec(ArtFx.EL.gold[0]))
	fx.spray(_mid(e), 16, 5.0, ArtFx.EL.gold, -3.0)
	Sfx.at("shatter", _mid(e), 0.8, -1.0)
	by.hurt(e, h, _to(e, by.pos, by), c, true)
	if h.has("spill"):
		for q in _near(e.pos, h.spill, [e]):
			by.hurt(q, h.merged({"dmg": h.dmg * 0.4, "stun": 0.0}, true), _to(q, e.pos, by), c, true)

func hex(by, c: Dictionary, h: Dictionary) -> void:
	var e = by.foe(ArtEvents.RAY)
	if e == null:
		by._say("附近沒有敵人", "d")
		return
	hexes = hexes.filter(func(o): return o.e != e or o.by != by)
	hexes.append({"by": by, "c": c, "h": h, "e": e, "t": 0.0, "cool": 0.0})
	fx.glint(_mid(e), 1.2, ArtFx.EL.gold[0])
	Sfx.at("iai_click", _mid(e), 0.7, 0.0)

func _hex(o: Dictionary, dt: float) -> bool:
	var e = o.e
	if o.t > o.h.T or not is_instance_valid(e) or not e.alive() or not o.by.alive():
		return false
	_seal(e.at() + Vector3(0, e.height + 0.75, 0), 0.26, o.t)
	o.cool -= dt
	if o.cool <= 0.0 and e.striking():
		o.cool = 0.9
		_burst(o.by, o.c, e, o.h)
	return true

## 飄著的一張符：四角框加中間一點
func _seal(c: Vector3, r: float, t: float) -> void:
	var x := Vector3(cos(t * 1.6), 0, sin(t * 1.6)) * r * 0.7
	var y := Vector3(0, r, 0)
	fx.gm.quad(c - x - y, c + x - y, c + x + y, c - x + y, Color(ArtFx.EL.gold[1], 0.85), Color(ArtFx.EL.gold[0], 0.85))
	for q in [[-x - y, x - y], [x - y, x + y], [x + y, -x + y], [-x + y, -x - y]]:
		fx.gm.line(c + q[0], c + q[1], 0.03, ArtFx.EL.red[0], 1.0)
	fx.gm.line(c - y * 0.6, c + y * 0.6, 0.035, ArtFx.EL.red[0], 1.0)

# ---------- 護符 ----------
## 貼在附近傷得最重的人身上；一樣重就貼自己
func charm(by, c: Dictionary, h: Dictionary) -> void:
	var l: Array = fx.world.players.filter(func(p): return p.alive() and p.pos.distance_to(by.pos) < h.r)
	l.sort_custom(func(a, b): return _worn(a, by) < _worn(b, by))
	for i in h.n:
		var on = by if l.is_empty() else l[i % l.size()]
		var old := charms.filter(func(o): return o.on == on)
		if old.size() >= 2 or old.size() == 1 and h.n == 1:      # 一人一張，雙符可以疊兩張
			charms.erase(old[0])
		charms.append({"on": on, "by": by, "c": c, "h": h, "t": 0.0})
		fx.spray(on.ground() + Vector3(0, 1.2, 0), 12, 2.0, ArtFx.EL.gold, 0.5)
	Sfx.at("iai_click", by.ground(), 1.1, 0.0)

func _worn(p, by) -> float:
	return p.hp / p.profile.max_hp() - (0.001 if p == by else 0.0)

func _charm(o: Dictionary, _dt: float) -> bool:
	if o.t > o.h.T or not is_instance_valid(o.on) or not o.on.alive():
		return false
	var k := charms.filter(func(q): return q.on == o.on).find(o)
	var an: float = fx.world.time * 1.8 + k * PI
	_seal(o.on.ground() + Vector3(cos(an) * 0.62, 1.35, sin(an) * 0.62), 0.17, an)
	return true

# ---------- 結界與合盾 ----------
func dome(by, c: Dictionary, h: Dictionary) -> void:
	domes = domes.filter(func(o): return o.by != by)
	domes.append({"by": by, "c": c, "h": h, "t": 0.0, "p": by.pos, "ping": 0.0})
	fx.world.fx.shock(by.ground(), h.r, ArtFx.vec(ArtFx.EL.gold[0]))
	Sfx.at("eye", by.ground(), 0.7, 0.0)

func _dome(o: Dictionary, dt: float) -> bool:
	var h: Dictionary = o.h
	if o.t > h.T or not o.by.alive():
		return false
	if h.get("follow", false):
		o.p = o.by.pos
	o.ping = maxf(0.0, o.ping - dt * 3.0)
	_shell(o.p, h.r, smoothstep(0.0, 0.25, o.t) * clampf((h.T - o.t) / 0.5, 0.0, 1.0), o.t, o.ping)
	if h.has("heal"):
		for p in fx.world.players:
			if fx.world.is_local(p) and p.alive() and p.pos.distance_to(o.p) < h.r:
				p.hp = minf(p.profile.max_hp(), p.hp + p.profile.max_hp() * h.heal * dt)
	if h.get("fence", false):
		for e in _in(o.p, h.r + 0.3):
			var v: Vector2 = e.pos - o.p
			if e.state in ["charge", "leap"] and not o.get_or_add("met", []).has(e):
				o.met.append(e)
				o.ping = 1.0
				o.by.hurt(e, {"dmg": 24.0, "blunt": true, "stun": 1.6, "heavy": true, "el": "gold"}, _to(e, o.p, o.by), o.c, true)
			if not e.boss and not e.ghost:
				fx._drag(e, o.p + (v.normalized() if v.length() > 0.05 else o.by.dir) * (h.r + e.radius + 0.3))
	return true

## 半圓罩子：幾道弧線加一圈地上的光
func _shell(p: Vector2, r: float, a: float, t: float, ping: float) -> void:
	var g := Forest.ground(p.x, p.y)
	var col: Array = ArtFx.EL.gold
	fx.gm.hoop(fx._pts(p, r, 32), g, 0.09, col[1], a)
	for k in 6:
		var an := t * 0.25 + k * TAU / 6.0
		var f := Vector3(cos(an), 0, sin(an))
		var last := g + f * r
		for i in range(1, 9):
			var u := i / 8.0 * PI * 0.5
			var q := g + f * r * cos(u) + Vector3(0, r * 0.85 * sin(u), 0)
			fx.gm.line(last, q, 0.022 + 0.03 * ping, col[0].lerp(col[1], ping), a * (0.55 + 0.45 * ping))
			last = q
	for u in [0.42, 0.95]:
		fx.gm.ring(g + Vector3(0, r * 0.85 * sin(u), 0), Vector3.RIGHT, Vector3.BACK, r * cos(u), 0.05, col[0], a * (0.5 + 0.5 * ping), 26)

func cover(by, c: Dictionary, h: Dictionary) -> void:
	covers = covers.filter(func(o): return o.by != by)
	covers.append({"by": by, "c": c, "h": h, "t": 0.0})

func _cover(o: Dictionary, _dt: float) -> bool:
	if o.t > o.h.T or not o.by.alive():
		return false
	fx.gm.hoop(fx._pts(o.by.pos, o.h.r, 26), o.by.ground(), 0.07, ArtFx.EL.gold[0], 0.8)
	for p in fx.world.players:
		if p != o.by and fx.world.is_local(p) and p.pos.distance_to(o.by.pos) < o.h.r:
			p.shelter(COVER)
	return true

## 有人要挨打了：結界擋掉飛過來的，護符擋掉下一次。回傳空字串就是沒擋到
func guards(p, info: Dictionary) -> String:
	if info.get("kind", "") in THROWN:
		for o in domes:
			if o.p.distance_to(p.pos) < o.h.r and absf(Forest.height(o.p.x, o.p.y) - p.y) < 3.0:
				o.ping = 1.0
				Sfx.at("parry", p.ground(), 1.3, -6.0)
				_saved(p, o.by, info.dmg)
				return "ward"
	for o in charms:
		if o.on != p:
			continue
		charms.erase(o)
		p.inv = maxf(p.inv, o.h.get("inv", 0.4))
		p._say("護符擋下", "y")
		fx.spray(p.ground() + Vector3(0, 1.2, 0), 18, 4.0, ArtFx.EL.gold, -2.0)
		Sfx.at("shatter", p.ground(), 1.3, -2.0)
		if o.h.get("mend", 0.0) > 0.0:
			p.hp = minf(p.profile.max_hp(), p.hp + p.profile.max_hp() * o.h.mend)
		_saved(p, o.by, info.dmg)
		var src = info.get("src")
		if o.h.has("boom") and src != null and src.has_method("measure") and src.alive():
			_burst(o.by, o.c, src, o.h.boom)
		return "ward"
	return ""

func _saved(p, by, v: float) -> void:
	if by == p and by.has_method("shielded"):
		by.shielded(v)

# ---------- 坑 ----------
## 隕石落在 p：砸進別的坑裡就回傳要乘多少，並把那個坑用掉；不然就留下一個新的坑
func crater(by, c: Dictionary, p: Vector2, r: float) -> float:
	var k: float = by.perk("pit")
	if k <= 0.0 or not c.tags.has("star") or c.get("echo", false):
		return 1.0
	for o in pits:
		if o.by == by and o.p.distance_to(p) < o.r + r * 0.5:
			pits.erase(o)
			fx.world.say(Forest.ground(p.x, p.y) + Vector3(0, 1.0, 0), "同一個坑", "y")
			return 1.0 + k / 100.0
	var big: bool = by.perk("pitbig") > 0.0
	pits.append({"by": by, "p": p, "r": maxf(1.0, r * (0.9 if big else 0.6)), "t": 0.0, "T": PIT * (2.0 if big else 1.0)})
	if pits.size() > 6:
		pits.pop_front()
	return 1.0

func _pit(o: Dictionary, _dt: float) -> bool:
	var a := clampf((o.T - o.t) / 0.6, 0.0, 1.0)
	var g := Forest.ground(o.p.x, o.p.y) + Vector3(0, 0.05, 0)
	var l := fx._pts(o.p, o.r, 16)
	fx.gm.floor_disc(l, g, Color(0.10, 0.07, 0.05), 0.75 * a, 0.35 * a)
	fx.gm.hoop(l, g, 0.09, ArtFx.EL.fire[0], a * (0.35 + 0.2 * sin(o.t * 5.0)))
	return o.t < o.T

## 齊放：繞著的石頭全部朝敵人射出去
func sling(by, c: Dictionary, h: Dictionary, n: int, r: float, an: float) -> void:
	var l := _near(by.pos, 14.0)
	for k in n:
		var out := Vector2.from_angle(an + k * TAU / n)
		var from: Vector3 = by.ground() + Vector3(out.x * r, 1.1, out.y * r)
		var to: Vector3 = _mid(l[k % l.size()]) if not l.is_empty() else from + Vector3(by.dir.x, 0, by.dir.y) * 10.0
		fx.shot(by, c, "rock", from, (to - from).normalized() * h.speed, h, 0.0)
	Sfx.at("swing", by.ground(), 0.6)
