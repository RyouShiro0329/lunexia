class_name Grapples
extends RefCounted
## 拳的抓投與重拳留在場上的東西（主人 2026-12-24：招式要有重量，抓投要看得出真的抓著）。
##   抓在手上的敵人：照動作的 clasp 決定牠是橫著、頭下腳上，還是被扯著腳甩，身體一定貼著兩隻手。摔下去之後側躺在地上，要起來了才翻正。
##     clasp：over 舉過頭頂、slam 從頭頂砸到地上、invert 頭下腳上、swing 抓著後腿甩、drag 抓著後腿貼地拖、hug 抱在胸前、side 側躺在地上、back 仰躺在地上、neck 從背後勒住脖子
##   lobs   拋接：拋上去（或被頂得抬起頭）的敵人，落到手邊的那一下才接得住
##   sinks  一拳覺醒：地面撐了一會兒才塌 {d 多長, w 半寬, wait 幾秒後塌, 其他是命中欄位}
##   quakes 墜震：用抓投打死的敵人砸出來的震波
##   sores  舊傷：每一隻被鎖過幾次（每次出招只算一次）
## 頭目與別人房間裡的敵人搬不動，招式照 ctx.big 走另一套動作，這裡都不會動到牠們的身體。

const SHAPE := {"boar": [0.86, 0.30, 0.62, 0.30], "wolf": [0.82, 0.42, 0.58, 0.20], "bat": [0.46, 0.18, 0.22, 0.24]}      ## 背脊多高、肚子多高、從中間到後腿多長、身體半寬
const RISE := 0.35               ## 翻正花幾秒
const REACH := 2.6               ## 拋接：人離牠多近才接得住
const SORE := 5                  ## 舊傷最多算幾次
const ROW := 2.4                 ## 塌陷：每隔幾公尺一排

var fx: ArtFx
var grabs := {}                  ## 敵人 -> {q 現在的方位, p 現在的位置, by}
var lies := {}                   ## 躺在地上的敵人 -> {a 倒向哪一邊, k 翻正到幾成, t}
var lobs: Array = []
var sinks: Array = []
var quakes: Array = []
var sores := {}
var _quaking := false

func _init(f: ArtFx) -> void:
	fx = f

func clear() -> void:
	for e in grabs.keys() + lies.keys():
		if is_instance_valid(e):
			_upright(e)
	grabs.clear()
	lies.clear()
	lobs.clear()
	sinks.clear()
	quakes.clear()
	sores.clear()

func step(dt: float) -> void:
	for q in [[lobs, _fall], [sinks, _sink], [quakes, _quake]]:
		for i in range(q[0].size() - 1, -1, -1):
			var o: Dictionary = q[0][i]
			o.t += dt
			if not q[1].call(o, dt):
				q[0].remove_at(i)
	for e in sores.keys():
		if not fx.world.enemies.has(e) or not e.alive():
			sores.erase(e)

# ---------- 抓在手上 ----------
static func shape(e) -> Array:
	return SHAPE.get(e.kind, [e.height * 0.7, e.height * 0.3, e.radius, e.radius * 0.5])

## 兩隻手掌的中間
static func palms(by) -> Vector3:
	var x: Transform3D = by.body.root.transform * by.body.T
	return (x * (by.body.hand[0].transform * Vector3(0, -0.10, 0)) + x * (by.body.hand[1].transform * Vector3(0, -0.10, 0))) * 0.5

func _upright(e) -> void:
	e.root().rotation = Vector3(0, e.yaw, 0)

## 敵人行動之前：牠自己的動作只會改左右轉，上一格的傾斜要先收掉
func pre() -> void:
	for e in grabs.keys() + lies.keys():
		if is_instance_valid(e):
			_upright(e)

## 敵人都走完、異常狀態也算完之後，把抓著的與躺著的擺好
func post(dt: float) -> void:
	for p in fx.world.players:
		var e = p.get("held")
		if e != null and e.alive() and p.get("art") != null and p.cur.has("clasp"):
			_grasp(e, p, dt)
	for e in grabs.keys():
		if not is_instance_valid(e) or not e.alive():
			grabs.erase(e)
		elif grabs[e].by.get("held") != e:      # 抓到一半被打斷，手鬆了：掉在地上，自己爬起來
			lay(e, grabs[e].by)
	for e in lies.keys():
		if not is_instance_valid(e) or not _lie(e, dt):
			lies.erase(e)

## 照 clasp 擺：身體的哪一點貼著手，背朝哪裡、頭朝哪裡
func _grasp(e, by, dt: float) -> void:
	var s := shape(e)
	var m := palms(by)
	var b: Basis = by.body.root.basis.orthonormalized()
	var f := b.z
	var r := b.x
	var up := Vector3.UP
	var back := up               # 牠的背朝哪裡
	var nose := f                # 牠的頭朝哪裡
	var hold := Vector3(0, s[0], 0)      # 牠身上被抓著的地方
	var ground: bool = false
	match by.cur.clasp:
		"over":
			back = -up
			nose = r
		"slam":      # 手從背後翻到肚子上，把牠按進地裡
			back = -up
			nose = r
			hold = Vector3(0, lerpf(s[0], s[1], smoothstep(0.02, 0.12, by.t)), 0)
		"invert":
			back = f
			nose = -up
			hold = Vector3(0, s[1] - 0.04, -s[2] * 0.25)
		"swing":
			nose = (f * 0.96 + up * 0.10).normalized()
			back = (up * 0.7 + r * 0.7).normalized()
			hold = Vector3(0, s[1], -s[2])
		"drag":
			nose = (f * 0.94 - up * 0.30).normalized()
			back = (up * 0.5 + r * 0.86).normalized()
			hold = Vector3(0, s[1], -s[2])
		"hug":
			nose = (-f * 0.45 + up * 0.89).normalized()
			back = f
			hold = Vector3(0, s[1], s[2] * 0.15)
		"neck":
			nose = (f * 0.80 + up * 0.60).normalized()
			back = up
			hold = Vector3(0, s[0] * 0.92, s[2] * 0.62)
		"side":
			back = f
			nose = r
			ground = true
		"back":
			back = -up
			nose = r
			ground = true
	back = (back - nose * back.dot(nose)).normalized()
	var q := Basis(back.cross(nose), back, nose).get_rotation_quaternion()
	var o: Dictionary = grabs.get_or_add(e, {"q": e.root().quaternion, "off": Vector3(e.pos.x, by.y, e.pos.y) - m, "by": by})      # off 是牠離兩隻手多遠：人在動也不會被甩在後面
	o.by = by
	lies.erase(e)
	var k := 1.0 - exp(-by.cur.get("snap", 20.0) * dt)
	o.q = o.q.slerp(q, k)
	var x := Basis(o.q)
	var to: Vector3 = -(x * hold)
	if ground:
		var g := Forest.ground(e.pos.x, e.pos.y)
		to = g + (up * s[3] - x * Vector3(0, (s[0] + s[1]) * 0.5, 0) if by.cur.clasp == "side" else up * 0.05 - x * Vector3(0, s[0], 0)) - m
	o.off = o.off.lerp(to, k)
	var at: Vector3 = m + o.off
	var sink := 0.0               # 砸到地面就停住，不會穿進土裡
	for c in [Vector3(0, s[0], s[2]), Vector3(0, s[0], -s[2]), Vector3(0, s[1] * 0.5, s[2]), Vector3(0, s[1] * 0.5, -s[2]), Vector3(s[3], s[1], 0), Vector3(-s[3], s[1], 0)]:
		var c1: Vector3 = at + x * c
		sink = maxf(sink, Forest.height(c1.x, c1.z) - c1.y)
	e.root().transform = Transform3D(x, at + up * sink)

## 摔在地上：側躺著，暈的時間快過完才翻起來。浮在半空的時候不管（往上拋、被丟出去有自己的翻法）
func lay(e, by) -> void:
	if not e.alive() or e.boss or e.ghost or e.flying:
		if grabs.erase(e):
			_upright(e)
		return
	var from: Quaternion = grabs[e].q if grabs.has(e) else e.root().quaternion
	lies[e] = {"q": from, "a": 1.0 if e.facing().orthogonal().dot(by.dir) > 0.0 else -1.0, "k": 0.0, "t": 0.0}
	grabs.erase(e)

func _lie(e, dt: float) -> bool:
	var o: Dictionary = lies[e]
	o.t += dt
	var down: bool = e.stun_state() or fx.world.ails.has(e, "press")      # 被人壓著也起不來
	if not e.alive() or not down and o.k >= 1.0:
		_upright(e)
		return false
	if grabs.has(e) or fx.world.ails.lifted(e) or e.hover > 0.15:
		return true
	var left: float = Ailments.NAT.get(e.kind, 2.0) - e.t      # 還要躺幾秒
	if not down or left < RISE and not fx.world.ails.has(e, "press"):
		o.k = minf(1.0, o.k + dt / RISE)
	var s := shape(e)
	var side := Quaternion(Vector3.UP, e.yaw) * Quaternion(Vector3(0, 0, 1), 1.45 * o.a)
	o.q = o.q.slerp(side, 1.0 - exp(-18.0 * dt))
	var w := smoothstep(0.0, 1.0, o.k)
	var q: Quaternion = o.q.slerp(Quaternion(Vector3.UP, e.yaw), w)
	var x := Basis(q)
	var c := Vector3(0, (s[0] + s[1]) * 0.5, 0)
	var at: Vector3 = e.at()
	e.root().transform = Transform3D(x, (at + Vector3(0, s[3] + 0.02, 0) - x * c).lerp(at, w))
	return true

# ---------- 旋投 ----------
## 甩著手上的敵人掃過去：碰到牠身體的才算打到，同一隻隔 gap 秒才會再被掃一次
func mow(by, h: Dictionary) -> void:
	var e = by.held
	var met: Dictionary = by.ctx.get_or_add("mown", {})
	var way := Vector2(by.dir.y, -by.dir.x) * signf(by.cur.get("whirl", 1.0)) * -1.0
	for x in fx.world.enemies:
		if x == e or not x.alive() or by.t - met.get(x, -9.0) < h.get("gap", 0.35) or absf(x.y - by.y) > 1.5 or x.flying and x.hover > 1.6:
			continue
		if Geometry2D.get_closest_point_to_segment(x.pos, by.pos + by.dir * 0.5, e.pos + by.dir * e.radius).distance_to(x.pos) > x.radius + e.radius * 0.7:
			continue
		met[x] = by.t
		by.hurt(x, h, way)
		by.snd("thud", 0.8, -2.0)
		fx.world.fx.dust(x.pos.x, x.pos.y, 4, 0.4)

# ---------- 拋接 ----------
func lob(by, h: Dictionary) -> void:
	var e = by.grip
	if e == null:
		return
	var big: bool = by.held == null
	if not big:
		h = h.merged({"back": 1.0})
	if h.has("drop"):
		h = h.merged({"drop": by.res(h.drop).merged({"back": 1.0})}, true)
	by.let_go()
	by.grip = null
	by.hurt(e, h, by.dir)
	by.snd("swing_fist", 0.7, 3.0)
	if not e.alive():
		return
	var T: float = 1.1
	if not big:
		grabs.erase(e)
		fx.world.ails.loft(e, 1.2, h.v)
		T = (h.v + sqrt(h.v * h.v + 2.0 * Ailments.GRAV * 1.2)) / Ailments.GRAV
	lobs = lobs.filter(func(o): return o.by != by)
	lobs.append({"by": by, "e": e, "t": 0.0, "T": T, "big": big, "h": h, "c": by.ctx, "a": e.yaw})
	by.buffs.falling = T

func _fall(o: Dictionary, _dt: float) -> bool:
	var e = o.e
	if not is_instance_valid(e) or not e.alive() or o.t > o.T + 0.3:
		return false
	if o.big:
		return o.t < o.T
	if not fx.world.ails.lifted(e):      # 沒接住，自己摔在地上
		o.by.buffs.erase("falling")
		if o.h.has("drop"):
			lay(e, o.by)
			o.by.hurt(e, o.h.drop, o.by.dir, o.c, false, true)
		return false
	var s := shape(e)
	var x := Basis(Vector3.UP, o.a) * Basis(Vector3.RIGHT, TAU * o.t / o.T)      # 在半空中翻一圈
	var c := Vector3(0, (s[0] + s[1]) * 0.5, 0)
	e.root().transform = Transform3D(x, e.at() + c - x * c)
	return true

## 再按一次：手伸出去的這一會兒，牠正在往下掉、落到 high 公尺以下，才接得住。air 是跳上去接，什麼時候都行。回傳有沒有接住，沒接住的原因記在 ctx.why
func snag(by, h: Dictionary) -> bool:
	by.buffs.erase("falling")
	by.ctx.why = "沒接住"
	for o in lobs:
		if o.by != by:
			continue
		var e = o.e
		if e.pos.distance_to(by.pos) - e.radius > REACH:
			by.ctx.why = "離太遠"
			return false
		by.ctx.why = "太早了"
		if o.big:
			if o.t < h.lo:      # 頭還沒低下來
				return false
		else:
			var s: Dictionary = fx.world.ails.of.get(e, {})
			if not h.get("air", false) and (s.get("lv", 0.0) > 0.0 or e.hover > h.high):
				return false
			if h.get("air", false):      # 人跟著上去
				by.on_ground = false
				by.y = by.y + maxf(0.0, e.hover - 1.0)
				by.vy = 2.0
		lobs.erase(o)
		by.clutch(e)
		by._say("接住了", "y")
		return true
	return false

# ---------- 勒頸 ----------
## 掛在背上勒：牠愈掙扎（跑動、出手）暈得愈快。回傳 true 是勒倒了
func choke(by, h: Dictionary, dt: float) -> bool:
	var e = by.perch
	var was: float = by.ctx.get("tight", 0.0)
	var k: float = dt / h.T * (h.get("wild", 1.0) if by.acting(e) or e.velocity().length() > 1.5 else 1.0)
	by.ctx.tight = was + k
	if int(was * 4.0) != int(by.ctx.tight * 4.0) and by.ctx.tight < 1.0:
		by._say("勒緊 %d%%" % (int(by.ctx.tight * 4.0) * 25), "y")
		by.snd("grab", 0.7, -4.0)
	if by.ctx.tight < 1.0:
		return false
	var d: Vector2 = e.facing()
	by.hurt(e, h, d)
	if e.alive() and not e.stun_state():      # 剛倒過不久的頭目不會再倒一次，累積失衡
		e.stagger()
	return true

# ---------- 舊傷 ----------
## 這一隻以前被鎖過幾次。同一次出招只算一次
func sore(e, c: Dictionary) -> int:
	var l: Dictionary = c.get_or_add("sore", {})
	if not l.has(e):
		l[e] = sores.get(e, 0)
		sores[e] = mini(SORE, l[e] + 1)
	return l[e]

# ---------- 重拳 ----------
## 寸勁：只打貼在面前的一隻，整隻往後飛。bore 是不飛，等一下從身體裡面炸開
func inch(by, h: Dictionary) -> void:
	var e = by.foe(h.r)
	if e == null:
		by._say("要貼到面前", "d")
		return
	var d: Vector2 = (e.pos - by.pos).normalized() if e.pos.distance_to(by.pos) > 0.05 else by.dir
	by.dir = d
	by.hurt(e, h, d)
	fx.gust(e.pos, d, 1.4, 0.7)
	fx.world.fx.dust(by.pos.x, by.pos.y, 10, 0.6)
	if h.has("bore"):
		fx.strike(by, by.ctx, e, by.res(h.bore).merged({"back": 1.0}), h.bore.get("wait", 1.0), "burst")
	if not h.get("push", {}).is_empty():
		var push: Dictionary = by.res(h.push).duplicate()
		for k in ["ram", "drop", "wall"]:
			if push.has(k):
				push[k] = by.res(push[k])
		lay(e, by)
		fx.hurls.add(by, by.ctx, push, e, d)

## 透勁：打中的那一隻背後一直線上的也被打到
func beyond(by, h: Dictionary) -> void:
	for e in by._swept.duplicate():
		var d: Vector2 = (e.pos - by.pos).normalized() if e.pos.distance_to(by.pos) > 0.05 else by.dir
		for i in int(h.d / 0.5):
			fx.world.fx.dust(e.pos.x + d.x * i * 0.5, e.pos.y + d.y * i * 0.5, 2, 0.45)
		for x in fx.world.enemies:
			if x == e or not x.alive() or by._swept.has(x) or absf(x.y + x.hover - by.y) > 2.0:
				continue
			if Geometry2D.get_closest_point_to_segment(x.pos, e.pos, e.pos + d * h.d).distance_to(x.pos) < x.radius + h.w:
				by.hurt(x, h, d)
		return

## 甲片崩開：打中的那一隻旁邊的也被碎片劃到
func chips(by, h: Dictionary) -> void:
	for e in by._swept.duplicate():
		fx.world.fx.sparks(e.at() + Vector3(0, e.height * 0.6, 0), 18)
		by.around(e.pos, h, e)
		return

func sink(by, c: Dictionary, h: Dictionary) -> void:
	sinks.append({"by": by, "c": c, "h": h, "p": by.pos, "d": by.dir, "y": by.y, "t": 0.0, "row": 0, "met": []})

## 拳頭停在面前，什麼都沒碰到。撐了一會兒，前面整片地一排一排往下塌
func _sink(o: Dictionary, _dt: float) -> bool:
	var h: Dictionary = o.h
	var by = o.by
	if o.t < h.wait:
		if randf() < 0.4:      # 塌下去之前，土先開始跳
			var q: Vector2 = o.p + o.d * randf_range(0.8, h.d) + o.d.orthogonal() * randf_range(-h.w, h.w)
			fx.world.fx.dust(q.x, q.y, 1, 0.4)
		return true
	var n := ceili(h.d / ROW)
	while o.row < n and o.t - h.wait >= o.row * 0.07:
		var a: float = 0.6 + o.row * ROW
		var c: Vector2 = o.p + o.d * (a + ROW * 0.5)
		for i in 3:
			fx.rubble._break(by, c + o.d.orthogonal() * (i - 1) * h.w * 0.66, 1.5, 4 if i != 1 else 0, 0.8, i == 1)
		for e in fx.world.enemies:
			if not e.alive() or o.met.has(e) or absf(e.y - o.y) > 2.5 or h.get("ground", false) and (e.hover > 0.6 or fx.world.ails.lifted(e)):
				continue
			var v: Vector2 = e.pos - o.p
			var f: float = v.dot(o.d)
			if f + e.radius < a or f - e.radius > a + ROW or absf(v.dot(o.d.orthogonal())) - e.radius > h.w:
				continue
			o.met.append(e)
			by.hurt(e, h, o.d, o.c, true)
		if o.row == 0:
			by.quake(1.4)
			by.snd("quake", 0.9, 1.0)
		o.row += 1
	return o.row < n

# ---------- 墜震 ----------
## 用抓投打死的敵人砸在地上，震到旁邊的。震波打死的不會再震一次
func crater(by, e, v: float) -> void:
	if _quaking or e.flying:
		return
	quakes.append({"by": by, "p": e.pos, "e": e, "v": v, "t": 0.0})

func _quake(o: Dictionary, _dt: float) -> bool:
	if o.t < 0.08:
		return true
	_quaking = true
	fx.rubble._break(o.by, o.p, 1.4, 5, 1.0)
	fx.world.fx.shock(Forest.ground(o.p.x, o.p.y), 3.0, Vector3(1.0, 0.93, 0.78))
	o.by.around(o.p, {"r": 3.0, "dmg": o.v, "blunt": true, "heavy": true, "stun": 1.2, "ground": true}, o.e, o.by.moonlight(["quake"]))
	_quaking = false
	return false
