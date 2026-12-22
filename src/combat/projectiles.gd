class_name Projectiles
extends Node3D
## 箭、弩箭、鉛彈。由世界統一推進與判定。

var world
var _l: Array = []
var _bullet_mesh: BoxMesh
var _flat: ShaderMaterial

func _init(w) -> void:
	world = w
	_bullet_mesh = BoxMesh.new()
	_bullet_mesh.size = Vector3(0.05, 0.05, 0.7)
	_flat = ShaderMaterial.new()
	_flat.shader = preload("res://shaders/flat.gdshader")

func clear() -> void:
	for o in _l:
		o.node.queue_free()
	_l.clear()

func fire(owner, wdef: Dictionary, from: Vector3, vel: Vector3, dmg: float) -> void:
	var n := Node3D.new()
	if wdef.proj == "bullet":
		var m := MeshInstance3D.new()
		m.mesh = _bullet_mesh
		m.material_override = _flat
		m.layers = PixelView.LAYER_COLOR
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(m)
	else:
		ModelLib.add_mesh(n, ModelLib.mesh(wdef.proj), ModelLib.make_mats())
	add_child(n)
	_l.append({"node": n, "p": from, "v": vel, "dmg": dmg, "owner": owner, "w": wdef, "t": 0.0, "stuck": 0.0, "hit": [], "pierce": int(wdef.get("pierce", 0))})
	_place(_l[-1])

func _place(o: Dictionary) -> void:
	o.node.position = o.p
	if o.v.length() > 0.1:
		# 模型的尖端朝 +z，look_at 會讓 -z 對準目標，所以反過來看
		o.node.look_at(o.p - o.v.normalized(), Vector3.UP)

func step(dt: float) -> void:
	var keep: Array = []
	for o in _l:
		if o.stuck > 0.0:
			o.stuck -= dt
			if o.stuck <= 0.0:
				o.node.queue_free()
				continue
			keep.append(o)
			continue
		o.t += dt
		var n: int = max(1, ceili(o.v.length() * dt / 0.5))
		var h := dt / n
		var done := false
		for i in n:
			o.v.y -= o.w.get("gravity", 0.0) * h
			o.p += o.v * h
			var p2 := Vector2(o.p.x, o.p.z)
			for e in world.enemies:
				if not e.alive() or o.hit.has(e):
					continue
				var gy := Forest.height(e.pos.x, e.pos.y)
				if p2.distance_to(e.pos) < e.radius + 0.2 and o.p.y > gy and o.p.y < gy + e.height:
					o.hit.append(e)
					var d2 := Vector2(o.v.x, o.v.z).normalized()
					e.take_hit({"dmg": o.dmg, "dir": d2, "heavy": o.w.proj == "bullet", "src": o.owner, "ranged": true, "skull": o.w.get("skull", 0.6), "back": 1.25})
					if o.pierce > 0:
						o.pierce -= 1
						o.dmg *= 0.6
					else:
						done = true
						break
			if done:
				break
			if o.p.y < Forest.height(o.p.x, o.p.z) + 0.03 or (world.forest.blocked(p2) and o.p.y < Forest.height(o.p.x, o.p.z) + 5.0):
				if o.w.proj == "bullet":
					world.fx.dust(o.p.x, o.p.z, 3, 0.25)
					done = true
				else:
					o.stuck = 12.0
				break
		_place(o)
		if done or o.t > 4.0:
			o.node.queue_free()
		else:
			keep.append(o)
	_l = keep
