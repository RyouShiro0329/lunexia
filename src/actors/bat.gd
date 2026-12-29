class_name Bat
extends Enemy
## 污染蝙蝠：在頭上繞圈，尖叫後俯衝，衝過頭再拉高。血少但煩人。

class Rig:
	var root := Node3D.new()
	var mesh: RigMesh
	var body: Node3D
	var w1: Array = []
	var w2: Array = []
	var steps: Array = []
	var flap := 9.0              ## 拍翅頻率
	var fold := 0.0              ## 收翅程度 0~1
	var tilt := Vector3.ZERO
	var _t := 0.0
	var _r := Vector3.ZERO
	var _rv := Vector3.ZERO
	var _bob := 0.0

	func _init() -> void:
		var r := {}
		body = Node3D.new()
		root.add_child(body)
		r["body"] = body
		for s in ["R", "L"]:
			var a := Node3D.new()
			a.position = ModelLib.pivot("t_w1" + s)
			body.add_child(a)
			r["w1" + s] = a
			var b := Node3D.new()
			b.position = ModelLib.pivot("t_w2" + s) - ModelLib.pivot("t_w1" + s)
			a.add_child(b)
			r["w2" + s] = b
			w1.append(a)
			w2.append(b)
		var l: Array = []
		for n in ModelLib.rig_parts("t_"):
			l.append(r[n.substr(2)])
		mesh = RigMesh.new("t_", l, 2.2, 1.6)
		root.add_child(mesh)

	func all_mats() -> Array:
		return [mesh.mat]

	func set_flag(v: float) -> void:
		mesh.line_mat.set_shader_parameter("flag", v)

	func reset_pose(at: Vector3, yaw: float) -> void:
		root.position = at
		root.rotation = Vector3(0, yaw, 0)

	func kick(_i: int, imp: Vector3) -> void:
		_rv += imp

	func step(dt: float, at: Vector3, yaw: float, _vel: Vector2, _time: float) -> void:
		_t += dt * flap
		root.position = at
		root.rotation.y = yaw
		var h := minf(dt, 0.033)
		_rv += ((tilt - _r) * 200.0 - _rv * 18.0) * h
		_r += _rv * h
		body.rotation = _r
		var s := sin(_t)
		var c := sin(_t - 0.9)
		_bob = lerpf(_bob, -s * 0.07 * (1.0 - fold), 1.0 - exp(-30.0 * dt))
		body.position.y = 0.2 + _bob
		for i in 2:
			var k := -1.0 if i == 0 else 1.0
			w1[i].rotation = Vector3(0, k * fold * 0.9, k * lerpf(0.15 + 0.85 * s, 0.5, fold))
			w2[i].rotation = Vector3(0, k * fold * 1.5, k * lerpf(-0.35 + 0.75 * c, -0.7, fold))
		mesh.sync(root.global_transform.affine_inverse())

var orbit := 1.0
var a := 0.0
var from := Vector2.ZERO
var to := Vector2.ZERO
var hang := 2.0

func _init(w, p: Vector2, index: int) -> void:
	world = w
	kind = "bat"
	name = "污染蝙蝠"
	pos = p
	home = p
	yaw = index * 1.3
	orbit = 1.0 if index % 2 == 0 else -1.0
	a = index * 2.0
	flying = true
	hp = 26.0
	max_hp = 26.0
	radius = 0.45
	height = 0.7
	xp = 18
	cd = 1.5 + index * 0.6
	crystal = Color(0.75, 0.6, 1.0)
	y = Land.height(p.x, p.y)
	hover = hang
	q = null
	rig = Rig.new()
	rig.reset_pose(at(), yaw)

var rig: Rig

func root() -> Node3D:
	return rig.root

func rig_mesh() -> RigMesh:
	return rig.mesh

func warning() -> bool:
	return state == "screech" or state == "dive"

func blow() -> Array:
	return [11.0, 0.55, -1.0, 1, 1.7, false] if state == "dive" and t > 0.13 else []

func on_ghost_state() -> void:
	if state == "screech":
		Sfx.at("screech", at())

func cry() -> void:
	Sfx.at("squeak", at())

func foresee() -> Array:
	var o: Array = []
	if state == "screech" and target != null:
		var d: Vector2 = target.pos - pos
		for i in range(1, 5):
			var u := i / 4.0
			var p := pos + d * u * 1.35
			o.append({"at": Vector3(p.x, y + lerpf(hang, 0.7, sin(PI * minf(1.0, u * 0.74))), p.y), "yaw": atan2(d.x, d.y), "k": u})
	return o

func think(dt: float) -> void:
	var has := target != null
	var dv: Vector2 = (target.pos - pos) if has else facing()
	var d := maxf(dv.length(), 0.001)
	match state:
		"roam":
			hover = lerpf(hover, hang + 0.5, dt * 2.0)
			a += dt * orbit
			var w := home + Vector2.from_angle(a) * 2.0
			face(atan2(w.x - pos.x, w.y - pos.y), 5.0, dt)
			go(facing(), 2.0, dt)
			if has and (d < 12.0 and absf(target.y - y) < 4.0 or heard > world.time):
				set_state("stalk")
				Sfx.at("squeak", at())
		"stalk":
			if not has or d > 26.0:
				set_state("roam")
				return
			a += dt * orbit * 1.1
			hover = lerpf(hover, hang + 0.35 * sin(world.time * 1.7 + id), dt * 3.0)
			var w: Vector2 = target.pos + Vector2.from_angle(a) * 3.8
			var mv := w - pos
			go(mv.normalized(), minf(5.0, mv.length() * 2.0), dt)
			face(atan2(dv.x, dv.y), 6.0, dt)
			if cd < 0.0 and d < 7.0 and not maimed() and world.token(self, 2):
				set_state("screech")
				Sfx.at("screech", at())
		"screech":
			face(atan2(dv.x, dv.y), 9.0, dt)
			hover = lerpf(hover, hang + 0.4, dt * 4.0)
			if t > 0.55:
				from = pos
				to = pos + dv * 1.0 + dv / d * 2.6
				set_state("dive")
		"dive":
			var u := clampf(t / 0.62, 0.0, 1.0)
			pos = world.walk(pos, from.lerp(to, u), y, radius)[0]
			hover = lerpf(hang + 0.4, 0.55, sin(PI * minf(1.0, u * 0.95)))
			try_blow()
			if u >= 1.0:
				set_state("stalk")
				a = atan2(pos.y - target.pos.y, pos.x - target.pos.x) if has else a
				cd = randf_range(1.6, 3.4)
		"stun", "flinch":
			hover = lerpf(hover, 0.9, dt * 6.0)
			if t > (2.0 if state == "stun" else 0.4):
				set_state("stalk")
				cd = maxf(cd, 0.8)

func present(dt: float) -> void:
	rig.fold = 0.0
	rig.flap = 11.0
	rig.tilt = Vector3(0.15, 0, 0)
	match state:
		"screech":
			rig.flap = 19.0
			rig.tilt = Vector3(-0.45, 0, 0.1 * sin(t * 40.0))
		"dive":
			rig.fold = 0.75 * sin(PI * clampf(t / 0.62, 0, 1))
			rig.tilt = Vector3(0.7 * cos(PI * clampf(t / 0.62, 0, 1)), 0, 0)
		"stun", "flinch":
			rig.flap = 24.0
			rig.tilt = Vector3(-0.6, 0.4 * sin(t * 12.0), 0.7 * sin(t * 9.0))
		"dead":
			rig.fold = 0.8
			rig.tilt = Vector3(1.4, t * 3.0 if hover > 0.05 else 1.0, 2.6)
			hover = maxf(0.0, hover - (1.0 + t * 9.0) * dt)
	lit()
	world.light_actor([rig.mesh.mat], pos)
	rig.set_flag(cue())
	rig.step(dt, at(), yaw, vel, world.time)
	_rot(dt)

func lit() -> void:
	rig.mesh.mat.set_shader_parameter("hit", flash)

func jerk(side: float) -> void:
	rig.kick(0, Vector3(-3, side * 6.0, side * 7.0))

func impact(info: Dictionary) -> void:
	q = null
	var d: Vector2 = info.dir
	if info.get("soft", false):      # 連續的小傷害：不頓格也不搖畫面
		flash = maxf(flash, 0.6)
		world.fx.sparks(at(), 2)
		push += d * 0.6
		return
	if Feel.on:
		world.feel.land(self, info, at())
		rig.kick(0, Vector3(-14, d.x * 16.0, 22.0 * orbit))
		return
	flash = 1.0
	if not info.get("remote", false):
		world.hitstop(0.05)
		world.add_shake(0.12)
	var s := Tones.hit(info)
	Sfx.at(s[0], at(), 1.2, s[1])
	world.fx.impact(at(), false, not info.get("ranged", false), info.get("rift", false), info.get("el", ""))
	world.fx.blood(at(), 5, d)
	push += d * 6.0
	rig.kick(0, Vector3(-9, d.x * 10.0, 14.0 * orbit))
