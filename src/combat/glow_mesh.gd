class_name GlowMesh
extends MeshInstance3D
## 發光的平面圖形：月牙、圓弧、光線、圓盤、法陣。每格重建，全部併成一個網格，手機上只多一次繪製。

var V := PackedVector3Array()
var C := PackedColorArray()
var cam := Basis.IDENTITY        ## 鏡頭的方位，面向鏡頭的圖形要用
var _am := ArrayMesh.new()
static var _ix := PackedInt32Array()      ## 四邊形的頂點順序都一樣，先做好一份共用

func _init() -> void:
	mesh = _am
	var mt := ShaderMaterial.new()
	mt.shader = preload("res://shaders/glow.gdshader")
	mt.render_priority = 10
	material_override = mt
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 100, 800))

func begin() -> void:
	V.clear()
	C.clear()

func commit() -> void:
	_am.clear_surfaces()
	var n := V.size() / 4 * 6
	if n == 0:
		return
	while _ix.size() < n:
		var k := _ix.size() / 6 * 4
		_ix.append_array(PackedInt32Array([k, k + 1, k + 2, k, k + 2, k + 3]))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = V
	a[Mesh.ARRAY_COLOR] = C
	a[Mesh.ARRAY_INDEX] = _ix if _ix.size() == n else _ix.slice(0, n)
	_am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)

## a、b 用顏色 ca，c、d 用顏色 cb
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ca: Color, cb: Color) -> void:
	V.append(a)
	V.append(b)
	V.append(c)
	V.append(d)
	C.append(ca)
	C.append(ca)
	C.append(cb)
	C.append(cb)

## 一次放很多片同一個顏色的，四個點一片
func quads(l: PackedVector3Array, c: Color) -> void:
	V.append_array(l)
	var cs := PackedColorArray()
	cs.resize(l.size())
	cs.fill(c)
	C.append_array(cs)

func face(d: Vector3) -> Vector3:
	var s := d.cross(cam.z)
	return s.normalized() if s.length_squared() > 1e-6 else Vector3.RIGHT

## 月牙：f 是前進方向、s 是側向、外緣半徑 r、最厚 th、半張角 span
func crescent(c: Vector3, f: Vector3, s: Vector3, r: float, th: float, span: float, edge: Color, core: Color, a: float, n: int = 12) -> void:
	var o := c - f * r * 0.75
	var ca := Color(core, a)
	var ea := Color(edge, a)
	var ez := Color(edge, a * 0.15)
	var p0 := Vector3.ZERO
	var p1 := Vector3.ZERO
	var p2 := Vector3.ZERO
	for i in n + 1:
		var an := lerpf(-span, span, float(i) / n)
		var d := f * cos(an) + s * sin(an)
		var w := th * pow(maxf(0.0, cos(an / span * PI / 2.0)), 0.75)
		var q0 := o + d * r
		var q1 := o + d * (r - w * 0.38)
		var q2 := o + d * (r - w)
		if i > 0:
			quad(p0, q0, q1, p1, ca, ca)
			quad(p1, q1, q2, p2, ea, ez)
		p0 = q0
		p1 = q1
		p2 = q2

## 有厚度的月牙：外緣一道亮芯，往後收成透明，兩面都有，所以從正後方看也是一整片，不會只剩一條線。
## f 前進方向、s 側向、u 厚度方向；外緣半徑 r、最寬 th、最厚的一半 h、從 a0 畫到 a1（以 span 為兩端的尖）
func blade(c: Vector3, f: Vector3, s: Vector3, u: Vector3, r: float, th: float, h: float, span: float, edge: Color, core: Color, a: float, n: int = 14, a0: float = -1.0, a1: float = 1.0) -> void:
	var o := c - f * r * 0.75
	var ec := Color(edge, a)
	var e0 := Color(edge, 0.0)
	var cc := Color(core, a)
	var pts := []
	for i in n + 1:
		var x := lerpf(a0, a1, float(i) / n)
		var d := f * cos(x * span) + s * sin(x * span)
		var k := pow(maxf(0.0, cos(x * PI / 2.0)), 0.75)
		var m := o + d * (r - th * k * 0.34)
		pts.append([o + d * r, m + u * h * k, m - u * h * k, o + d * (r - th * k)])
	for i in n:      # 沒有深度可以比，先畫後面整片、再畫外緣的亮芯，接縫才不會露出來
		var p: Array = pts[i]
		var q: Array = pts[i + 1]
		quad(p[1], q[1], q[3], p[3], ec, e0)
		quad(p[2], q[2], q[3], p[3], ec, e0)
	for i in n:
		var p: Array = pts[i]
		var q: Array = pts[i + 1]
		quad(p[0], q[0], q[1], p[1], cc, ec)
		quad(p[0], q[0], q[2], p[2], cc, ec)

## 直立的圓弧帶，尾端漸漸消失（旋風、環繞的刃）
func arc(c: Vector3, f: Vector3, s: Vector3, r: float, w: float, span: float, col: Color, a: float, n: int = 8) -> void:
	var p := Vector3.ZERO
	var h0 := Vector3.ZERO
	var c0 := Color(col, 0.0)
	for i in n + 1:
		var k := float(i) / n
		var an := lerpf(-span, span, k)
		var q := c + (f * cos(an) + s * sin(an)) * r
		var h := Vector3(0, w * k, 0)
		var c1 := Color(col, a * k)
		if i > 0:
			quad(p - h0, p + h0, q + h, q - h, c0, c1)
		p = q
		h0 = h
		c0 = c1

## 面向鏡頭的光線
func line(a: Vector3, b: Vector3, w: float, col: Color, k: float) -> void:
	var s := face(b - a) * w
	var c := Color(col, k)
	quad(a - s, a + s, b + s, b - s, c, c)

## 往後拖的流線：頭亮、尾巴收細淡掉
func streak(a: Vector3, b: Vector3, w: float, col: Color, k: float) -> void:
	var s := face(b - a) * w
	quad(a - s, a + s, b + s * 0.2, b - s * 0.2, Color(col, k), Color(col, 0.0))

## 兩頭尖、中間粗的光
func spindle(a: Vector3, b: Vector3, w: float, col: Color, k: float) -> void:
	var s := face(b - a) * w
	var m := (a + b) * 0.5
	var c := Color(col, k)
	quad(a, a, m + s, m - s, c, c)
	quad(m - s, m + s, b, b, c, c)

## 光束：一出手就是全寬，到末端才收尖
func shaft(a: Vector3, b: Vector3, w: float, col: Color, k: float) -> void:
	var s := face(b - a) * w
	var m := a.lerp(b, 0.03)
	var n := a.lerp(b, 0.72)
	var c := Color(col, k)
	quad(a, a, m + s, m - s, c, c)
	quad(m - s, m + s, n + s, n - s, c, c)
	quad(n - s, n + s, b, b, c, c)

## 立在空中的圓環，x、y 是環面的兩個方向
func ring(c: Vector3, x: Vector3, y: Vector3, r: float, w: float, col: Color, a: float, n: int = 18) -> void:
	var cc := Color(col, a)
	var p := x
	for i in n:
		var an := (i + 1) * TAU / n
		var q := x * cos(an) + y * sin(an)
		quad(c + p * r, c + q * r, c + q * (r - w), c + p * (r - w), cc, cc)
		p = q

## 底寬頂尖的火舌
func tongue(a: Vector3, b: Vector3, w: float, base: Color, tip: Color, k: float) -> void:
	var s := face(b - a) * w
	var m := a.lerp(b, 0.35)
	quad(a - s * 0.5, a + s * 0.5, m + s, m - s, Color(base, k * 0.5), Color(base, k))
	quad(m - s, m + s, b, b, Color(base, k), Color(tip, 0.0))

func rounds(c: Vector3, x: Vector3, y: Vector3, r: float, col: Color, a: float, n: int = 8) -> void:
	var cc := Color(col, a)
	var p := x * r
	var q := Vector3.ZERO
	for i in n:
		var a1 := (i + 1) * PI / n
		var p1 := x * cos(a1) * r
		var q1 := y * sin(a1) * r
		quad(c + p - q, c + p + q, c + p1 + q1, c + p1 - q1, cc, cc)
		p = p1
		q = q1

## 平躺在地上的圓
func disc(c: Vector3, r: float, col: Color, a: float) -> void:
	rounds(c, Vector3.RIGHT, Vector3.BACK, r, col, a)

## 會發光的球：外圈柔、中心亮
func orb(c: Vector3, r: float, edge: Color, core: Color, a: float) -> void:
	rounds(c, cam.x, cam.y, r * 1.7, edge, a * 0.22, 7)
	rounds(c, cam.x, cam.y, r * 1.15, edge, a * 0.6, 7)
	rounds(c, cam.x, cam.y, r * 0.7, core, a, 6)

## 沿著一串點畫帶子（法陣與區域的邊，點已經貼著地面）。寬度往 c 的方向長
func hoop(pts: PackedVector3Array, c: Vector3, w: float, col: Color, a: float) -> void:
	var n := pts.size()
	var cc := Color(col, a)
	for i in n:
		var p := pts[i]
		var q := pts[(i + 1) % n]
		quad(p, q, q + (c - q).normalized() * w, p + (c - p).normalized() * w, cc, cc)

## 從外圈往中心漸漸變淡的圓面
func floor_disc(pts: PackedVector3Array, c: Vector3, col: Color, rim: float, mid: float) -> void:
	var n := pts.size()
	var a := Color(col, rim)
	var b := Color(col, mid)
	for i in range(0, n, 2):
		quad(pts[i], pts[(i + 1) % n], c, c, a, b)
		quad(pts[(i + 1) % n], pts[(i + 2) % n], c, c, a, b)

## 平躺在地上的線
func flat(a: Vector3, b: Vector3, w: float, col: Color, k: float) -> void:
	var s := (b - a).cross(Vector3.UP).normalized() * w
	var c := Color(col, k)
	quad(a - s, a + s, b + s, b - s, c, c)
