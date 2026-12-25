class_name Quad
## 四足獸：胸、臀、頭、顎各一節，四條腿用反向運動學踩地。姿勢目標由敵人每格填，彈簧跟上去會有重量感。

var root := Node3D.new()
var pre := ""
var rig: RigMesh
var _reg := {}
var chest: Node3D
var rear: Node3D
var head: Node3D
var jaw: Node3D
var tail: Strand
var legs: Array = []             ## 右前、左前、右後、左後
# 目標（弧度與公尺）
var cp := Vector3.ZERO
var cr := Vector3.ZERO           ## 胸：俯仰（正值低頭）、偏轉、側傾
var rr := Vector3.ZERO           ## 臀相對胸
var hr := Vector3.ZERO           ## 頭相對胸
var jw := 0.0
var stiff := 16.0                ## 彈簧快慢
var damp := 0.72                 ## 小於 1 會有一點晃動
var free: Array = [null, null, null, null]      ## 某條腿改由姿勢指定（根空間）
var brace := Vector2.ZERO        ## 站立時四腳的整體位移（煞車、蹲伏）
# 步態參數
var f0 := 1.0
var f1 := 0.25
var run_v := 6.0
var lift := 0.12
var flex := 0.16
var drop := 0.05                 ## 平時壓低身體，讓腿有彎曲
var ph := 0.0
var steps: Array = []            ## 這一格踩下的腳（世界座標）
var C := Transform3D.IDENTITY
var _s := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _v := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _cpv := Vector3.ZERO
var _rpv := Vector3.ZERO
var _hpv := Vector3.ZERO
var _jpv := Vector3.ZERO
var _slope := 0.0
var _parts: Array = []

func _init(prefix: String, foot_h: float, toe: float) -> void:
	pre = prefix
	var pv := func(n: String) -> Vector3: return ModelLib.pivot(pre + n)
	_cpv = pv.call("chest")
	_rpv = pv.call("rear") - _cpv
	_hpv = pv.call("head") - _cpv
	chest = _node(root, "chest")
	rear = _node(root, "rear")
	head = _node(root, "head")
	if ModelLib.has_part(pre + "jaw"):
		_jpv = pv.call("jaw") - pv.call("head")
		jaw = _node(root, "jaw")
	for k in ["fR", "fL", "hR", "hL"]:
		var a: String = k[0]
		var sd: String = k[1]
		var g := Leg.new()
		g.nu = _node(root, a + "U" + sd)
		g.nl = _node(root, a + "L" + sd)
		g.nf = _node(root, a + "F" + sd)
		var pu: Vector3 = pv.call(a + "U" + sd)
		g.s = pu - (_cpv if a == "f" else pv.call("rear"))
		g.a = pu.y - pv.call(a + "L" + sd).y
		g.b = pv.call(a + "L" + sd).y - pv.call(a + "F" + sd).y - foot_h * 0.6
		g.h = foot_h
		g.toe = toe
		g.pole = Vector3(0, 0, -1 if a == "f" else 1)
		g.base = Vector2(pu.x, pu.z)
		legs.append(g)
	if ModelLib.has_part(pre + "tail"):
		tail = Strand.new()
		tail.node = Node3D.new()
		tail.node.position = pv.call("tail") - pv.call("rear")
		rear.add_child(tail.node)
		tail.length = ModelLib.bend_len(pre + "tail")
		tail.mats = ModelLib.make_bend_mats(tail.length, 2.2)
		tail.mats[0] = tail.mats[0]
		if not Look.rig(pre).is_empty():
			tail.mats = [Look.skin("wolf", false), Look.skin("wolf", false)]
			tail.mats[0].set_shader_parameter("bend", tail.length)
		ModelLib.add_part(tail.node, pre + "tail", tail.mats)
		tail.rest = Vector3(0, -0.8, -0.7)
		tail.stiff = 8.0
		tail.sway = 0.2
		tail.back = 0.02

	var l: Array = []
	for n in ModelLib.rig_parts(pre):
		l.append(_reg[n.substr(2)])
	rig = RigMesh.new(pre, l, 2.2, 3.4 if pre == "e_" else 1.9)
	root.add_child(rig)

func _node(parent: Node3D, name: String) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	_reg[name] = n
	return n

func all_mats() -> Array:
	return [rig.mat, tail.mats[0]] if tail != null else [rig.mat]

func set_flag(v: float) -> void:
	rig.line_mat.set_shader_parameter("flag", v)
	if tail != null:
		tail.mats[1].set_shader_parameter("flag", v)

func reset_pose(at: Vector3, yaw: float) -> void:
	root.position = at
	root.rotation = Vector3(0, yaw, 0)
	for g in legs:
		g.place(at + Basis(Vector3.UP, yaw) * Vector3(g.base.x, 0, g.base.y), yaw)
	if tail != null:
		tail.reset()

func kick(i: int, imp: Vector3) -> void:      ## 0 胸 1 臀 2 頭：受擊時給一股衝量
	_v[i] += imp

func _spring(i: int, to: Vector3, dt: float, w: float, z: float) -> Vector3:
	var a: Vector3 = (to - _s[i]) * w * w - _v[i] * (2.0 * z * w)
	_v[i] += a * dt
	_s[i] += _v[i] * dt
	return _s[i]

## dt、世界位置、朝向、水平速度。kind：gait 走跑、stand 站立
func step(dt: float, at: Vector3, yaw: float, vel: Vector2, time: float) -> void:
	steps.clear()
	root.position = at
	root.rotation.y = yaw
	var spd := vel.length()
	var v3 := Vector3(vel.x, 0, vel.y)
	var run := clampf((spd - run_v * 0.35) / (run_v * 0.5), 0.0, 1.0)
	var bob := 0.0
	var pit := 0.0
	var fx := 0.0
	if spd > 0.35:
		var f := f0 + f1 * spd
		var beta := lerpf(0.66, 0.38, run)
		ph = fposmod(ph + f * dt, 1.0)
		var trot := clampf(spd / (run_v * 0.35), 0.0, 1.0)
		var W := [0.75, 0.25, 0.5, 0.0]
		var T := [0.0, 0.5, 0.5, 0.0]
		var G := [0.58, 0.46, 0.12, 0.0]
		for i in 4:
			legs[i].off = lerpf(lerpf(W[i], T[i], trot), G[i], run)
		var w := ph * TAU
		bob = lerpf(-0.012 * cos(2.0 * w), 0.055 * sin(w + 0.6), run)
		pit = 0.10 * run * sin(w - 0.7)
		fx = flex * run * sin(w - 0.2)
		for i in 4:
			var g: Leg = legs[i]
			if free[i] == null:
				g.cycle(dt, ph, beta, 1.0 / f, at, v3, yaw, lerpf(lift * 0.6, lift * 1.4, run), clampf(0.3 + run * 0.6, 0.0, 0.9))
				if g.landed:
					steps.append(g.p)
	else:
		for i in 4:
			var g: Leg = legs[i]
			if free[i] == null:
				var o: Leg = legs[i ^ 1]
				var q: Leg = legs[(i + 2) % 4]
				g.stand(dt, at, v3, yaw, g.base + brace, 0.0, (o.down or o.t > 0.8) and (q.down or q.t > 0.5), 0.14, 0.2)
				if g.landed:
					steps.append(g.p)
	var x := root.transform
	for i in 4:
		if free[i] != null:
			legs[i].put(x * free[i], yaw, 0.35, 1.0 - exp(-24.0 * dt))
	# 身體順著坡度
	var fw := Vector2(sin(yaw), cos(yaw)) * 0.6
	var sl := atan((Forest.height(at.x + fw.x, at.z + fw.y) - Forest.height(at.x - fw.x, at.z - fw.y)) / 1.2)
	_slope = lerpf(_slope, clampf(sl, -0.6, 0.6), 1.0 - exp(-8.0 * dt))
	var h := minf(dt, 0.033)
	var P := _spring(0, cp + Vector3(0, bob - drop, 0), h, stiff, damp)
	var A := _spring(1, cr + Vector3(pit - _slope * 0.8, 0, 0), h, stiff, damp)
	var B := _spring(2, rr + Vector3(fx, 0, 0), h, stiff * 0.9, damp)
	var D := _spring(3, hr + Vector3(-pit * 0.8 + _slope * 0.4, 0, 0), h, stiff * 1.1, damp * 0.9)
	var J := _spring(4, Vector3(jw, 0, 0), h, 24.0, 0.8)
	C = Transform3D(Basis.from_euler(A), _cpv + P)
	var R := C * Transform3D(Basis.from_euler(B), _rpv)
	var Hd := C * Transform3D(Basis.from_euler(D), _hpv)
	chest.transform = C
	rear.transform = R
	head.transform = Hd
	if jaw != null:
		jaw.transform = Hd * Transform3D(Basis(Vector3.RIGHT, maxf(0.0, J.x)), _jpv)
	var inv := x.affine_inverse()
	for i in 4:
		legs[i].solve(inv, (C if i < 2 else R) * legs[i].s, yaw)
	rig.sync(root.global_transform.affine_inverse())
	if tail != null:
		tail.node.visible = rig.tier < 3
		tail.node.get_child(1).visible = rig.tier < 1
	if tail != null and rig.tier < 2:
		tail.step(dt, time, Vector3.ZERO, at.y + 0.02)
