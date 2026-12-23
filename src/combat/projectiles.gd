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

## 直線會射進地面時（目標在坡後或河谷裡），改走剛好越過坡頂的拋物線。回傳 [初速, 重力]，不需要就回傳空陣列
func arc(from: Vector3, to: Vector3, speed: float) -> Array:
	var flat := Vector2(to.x - from.x, to.z - from.z).length()
	for h in [0.0, 0.4, 0.8, 1.3, 2.0, 3.0]:
		var ok := true
		var n := ceili(flat / 0.6)
		for i in range(1, n):
			var u := float(i) / n
			if u * flat > flat - 0.6:      # 最後一小段讓箭落到目標身上
				break
			var p := from.lerp(to, u)
			if p.y + 4.0 * h * u * (1.0 - u) < Forest.height(p.x, p.z) + 0.12:
				ok = false
				break
		if ok:
			if h == 0.0:
				return []
			var tt := flat / speed
			return [(to - from) / tt + Vector3(0, 4.0 * h / tt, 0), 8.0 * h / (tt * tt)]
	return []

func fire(owner, wdef: Dictionary, from: Vector3, vel: Vector3, dmg: float, grav: float = -1.0) -> void:
	var n := Node3D.new()
	if wdef.proj == "bullet":
		var m := MeshInstance3D.new()
		m.mesh = _bullet_mesh
		m.material_override = _flat
		m.layers = PixelView.LAYER_COLOR
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(m)
	else:
		ModelLib.add_part(n, wdef.proj, ModelLib.make_mats())
	add_child(n)
	_l.append({"node": n, "p": from, "v": vel, "dmg": dmg, "owner": owner, "w": wdef, "t": 0.0, "stuck": 0.0, "hit": [], "pierce": int(wdef.get("pierce", 0)), "g": wdef.get("gravity", 0.0) if grav < 0.0 else grav})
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
			o.v.y -= o.g * h
			o.p += o.v * h
			var p2 := Vector2(o.p.x, o.p.z)
			for e in world.enemies:
				if not e.alive() or o.hit.has(e) or (e.state == "sleep" and o.owner != null and o.owner.bot):      # 同伴的流箭不會吵醒頭目
					continue
				var gy: float = e.y + e.hover - 0.1
				if p2.distance_to(e.pos) < e.radius + 0.2 and o.p.y > gy and o.p.y < gy + e.height + 0.2:
					o.hit.append(e)
					var d2 := Vector2(o.v.x, o.v.z).normalized()
					e.take_hit({"dmg": o.dmg, "dir": d2, "heavy": o.w.proj == "bullet", "src": o.owner, "ranged": true, "proj": o.w.proj, "skull": o.w.get("skull", 0.6), "back": 1.25})
					if o.pierce > 0:
						o.pierce -= 1
						o.dmg *= 0.6
					else:
						done = true
						break
			if done:
				break
			if o.p.y < Forest.height(o.p.x, o.p.z) + 0.03 or world.forest.blocked(p2, o.p.y):
				if o.w.proj == "bullet":
					world.fx.dust(o.p.x, o.p.z, 3, 0.25)
					done = true
				else:
					o.stuck = 12.0
					Sfx.at("arrow_hit", o.p, 0.9, -6.0)
				break
		_place(o)
		if done or o.t > 4.0:
			o.node.queue_free()
		else:
			keep.append(o)
	_l = keep
