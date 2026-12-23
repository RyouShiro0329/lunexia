class_name Trail
extends MeshInstance3D
## 刀光：把刀刃掃過的軌跡連成光滑的彎月形，內白外紅，用網點淡出。

const LIFE := 0.16
const SUB := 4
var edge := Color(0.86, 0.16, 0.12)
var core := Color(1.0, 0.98, 0.93)
var _p: Array = []

func _init() -> void:
	mesh = ImmediateMesh.new()
	var fm := ShaderMaterial.new()
	fm.shader = preload("res://shaders/flat.gdshader")
	material_override = fm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func clear() -> void:
	_p.clear()
	(mesh as ImmediateMesh).clear_surfaces()

func add(a: Vector3, b: Vector3) -> void:
	_p.append([a, b, 0.0])
	if _p.size() > 14:
		_p.pop_front()

func step(dt: float) -> void:
	for s in _p:
		s[2] += dt
	while _p.size() > 0 and _p[0][2] > LIFE:
		_p.pop_front()
	var im: ImmediateMesh = mesh
	im.clear_surfaces()
	var n := _p.size()
	if n < 2:
		return
	# 以曲線補足兩格之間的軌跡，低幀率時也不會變成折線
	var pts: Array = []
	for i in n - 1:
		var a: Array = _p[maxi(i - 1, 0)]
		var b: Array = _p[i]
		var c: Array = _p[i + 1]
		var d: Array = _p[mini(i + 2, n - 1)]
		for k in SUB:
			var w := float(k) / SUB
			pts.append([b[0].cubic_interpolate(c[0], a[0], d[0], w), b[1].cubic_interpolate(c[1], a[1], d[1], w), lerpf(b[2], c[2], w)])
	pts.append(_p[n - 1])
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pts.size() - 1:
		var p: Array = pts[i]
		var q: Array = pts[i + 1]
		var u0 := clampf(p[2] / LIFE, 0.0, 1.0)
		var u1 := clampf(q[2] / LIFE, 0.0, 1.0)
		# 越舊的部分從刀根往刀尖收窄
		var a0: Vector3 = p[0].lerp(p[1], u0 * 0.9)
		var a1: Vector3 = q[0].lerp(q[1], u1 * 0.9)
		var m0: Vector3 = a0.lerp(p[1], 0.76)
		var m1: Vector3 = a1.lerp(q[1], 0.76)
		var i0: Vector3 = a0.lerp(p[1], 0.34)
		var i1: Vector3 = a1.lerp(q[1], 0.34)
		_quad(im, a0, i0, i1, a1, Color(core, 0.42 * (1.0 - u0)))
		_quad(im, i0, m0, m1, i1, Color(core, 1.15 - u0))
		_quad(im, m0, p[1], q[1], m1, Color(edge, 1.25 - u0))
	im.surface_end()

func _quad(im: ImmediateMesh, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	im.surface_set_color(col)
	for v in [a, b, c, a, c, d]:
		im.surface_add_vertex(v)
