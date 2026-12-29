class_name Omens
extends MeshInstance3D
## 敵人要打哪裡，先在地上畫線：金線擋得住，紅線擋不住只能躲。線從敵人腳下往外長，長滿的那一刻就是打中的那一刻，
## 那時候才按格擋就是完美格擋。

const GOLD := Color(1.0, 0.80, 0.34)
const RED := Color(0.98, 0.24, 0.17)
var world
var thin := true                 ## 斜俯視用兩格寬的線；背後鏡頭遠近不一，改用有寬度的帶子
var _fat: Array[Vector3] = []    ## 斜俯視時往右、往上各多畫一格
var _im := ImmediateMesh.new()
var _on := false

func _init() -> void:
	mesh = _im
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	m.disable_fog = true
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16000.0
	set_process_priority(100)

## lift 往鏡頭抬多少，才不會被草蓋掉；eye 是鏡頭的方向，m 是一格幾公尺
func step(lift: Vector3, eye: Basis = Basis.IDENTITY, m: float = 0.0) -> void:
	_fat = [Vector3.ZERO, eye.x * m, eye.y * m]
	_im.clear_surfaces()
	if world == null or not Guard.on:
		return
	var l: Array = []
	for e in world.enemies:
		if e.alive():
			var o: Dictionary = e.omen()
			if not o.is_empty():
				l.append([e, o])
	if l.is_empty():
		return
	_im.surface_begin(Mesh.PRIMITIVE_LINES if thin else Mesh.PRIMITIVE_TRIANGLES)
	for q in l:
		_draw_one(q[0], q[1], lift)
	_im.surface_end()

func _draw_one(e, o: Dictionary, lift: Vector3) -> void:
	var k: float = o.k
	var c: Color = Color(RED, 0.45 + 0.55 * k) if o.hard else Color(GOLD, 0.35 + 0.65 * k)
	var u: Vector2 = e.facing()
	var n := Vector2(-u.y, u.x)
	var p: Vector2 = e.pos
	match o.shape:
		"line":
			var w: Vector2 = n * o.wide * 0.5 if o.wide > 0.5 else n * o.wide
			var a: Vector2 = u * minf(0.45, o.len * 0.2)
			var b: Vector2 = u * maxf(o.len * k, 0.5)
			for s in [-1.0, 1.0]:
				_path([p + a + w * s, p + b + w * s, p + b + u * 0.24], c, lift, 6)
		"arc":
			var r: float = o.reach
			var m: float = u.angle()
			for z in [1.0, 0.9]:
				var pts: Array = []
				for i in 17:
					pts.append(p + Vector2.from_angle(m + o.arc * 0.92 * k * (i / 8.0 - 1.0)) * r * z)
				_path(pts, Color(c, c.a * (1.0 if z == 1.0 else 0.45)), lift, 1)
		"disc":
			for z in [1.0, k, 0.95]:
				var pts: Array = []
				for i in 29:
					pts.append(p + u * o.at + Vector2.from_angle(TAU * i / 28.0) * o.reach * z)
				_path(pts, Color(c, c.a * (1.0 if z == 1.0 else 0.6)), lift, 1)

## 沿著地面畫折線，長的每段再切成 cut 段才會貼著坡
func _path(pts: Array, c: Color, lift: Vector3, cut: int) -> void:
	var was := Vector3.INF
	for i in range(1, pts.size()):
		for j in range(0 if i == 1 else 1, cut + 1):
			var q: Vector2 = pts[i - 1].lerp(pts[i], float(j) / cut)
			var v := Vector3(q.x, Land.height(q.x, q.y) + 0.05, q.y) + lift
			if was != Vector3.INF:
				_seg(was, v, c)
			was = v

func _seg(a: Vector3, b: Vector3, c: Color) -> void:
	if thin:
		for o in _fat:
			for v in [a + o, b + o]:
				_im.surface_set_color(c)
				_im.surface_add_vertex(v)
		return
	var d := b - a
	var w := Vector3(-d.z, 0, d.x).normalized() * 0.03
	for v in [a - w, a + w, b + w, a - w, b + w, b - w]:
		_im.surface_set_color(c)
		_im.surface_add_vertex(v)
