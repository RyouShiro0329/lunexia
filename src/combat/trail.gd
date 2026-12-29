class_name Trail
extends MeshInstance3D
## 刀光：把刀刃掃過的軌跡連成一條光滑的帶子，兩頭收尖。刷痕與散開的樣子由 flare.gdshader 畫。

const LIFE := 0.24
const MAXN := 24
const SUB := 4
var plain := Reap.GLOW           ## 沒有附屬性時的顏色，跟著武器走
var tint := Color.TRANSPARENT    ## 附了屬性的顏色；透明就是沒有
var _p: Array = []

func _init() -> void:
	mesh = ImmediateMesh.new()
	material_override = Flare.make()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func color() -> Color:
	return tint if tint.a > 0.0 else plain

func clear() -> void:
	_p.clear()
	(mesh as ImmediateMesh).clear_surfaces()

func add(a: Vector3, b: Vector3) -> void:
	_p.append([a, b, 0.0])
	if _p.size() > MAXN:
		_p.pop_front()

## 一下子舊了 s 秒：打中時刀光馬上變細變淡
func age(s: float) -> void:
	for q in _p:
		q[2] += s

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
	var col := color()
	var far := 0.0
	n = pts.size()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in n:
		var q: Array = pts[i]
		if i > 0:
			far += q[1].distance_to(pts[i - 1][1])
		var k := minf(1.0, minf(i, (n - 1 - i) * 1.5 + 1.0) / 5.0)
		im.surface_set_color(col)
		im.surface_set_uv2(Vector2(clampf(q[2] / LIFE, 0.0, 1.0), 0.03))
		im.surface_set_uv(Vector2(far, 0.0))
		im.surface_add_vertex(q[0].lerp(q[1], 1.0 - k))
		im.surface_set_uv(Vector2(far, 1.0))
		im.surface_add_vertex(q[1] + (q[1] - q[0]) * 0.10)
	im.surface_end()
