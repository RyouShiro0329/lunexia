class_name BrushMesh
extends MeshInstance3D
## 有刷痕、邊緣柔的光：斬擊甩過去的氣流、從地面炸起來的爆焰。圖案由著色器即時算，這裡只把帶子的形狀交給它。
## 和 GlowMesh 一樣每格重建，全部併成一個網格，手機上只多一次繪製。

var V := PackedVector3Array()
var C := PackedColorArray()
var U := PackedVector2Array()
var W := PackedVector2Array()
var I := PackedInt32Array()
var _am := ArrayMesh.new()
static var _grain: ImageTexture      ## 一小張亂數圖，放大之後就是柔柔的雜訊，手機算起來比公式便宜

func _init(shader: Shader, prio: int) -> void:
	mesh = _am
	var mt := ShaderMaterial.new()
	mt.shader = shader
	mt.render_priority = prio
	mt.set_shader_parameter("grain", grain())
	material_override = mt
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 100, 800))

static func grain() -> ImageTexture:
	if _grain == null:
		var r := RandomNumberGenerator.new()
		r.seed = 7
		var b := PackedByteArray()
		for i in 64 * 64:
			b.append(r.randi() & 255)
		_grain = ImageTexture.create_from_image(Image.create_from_data(64, 64, false, Image.FORMAT_R8, b))
	return _grain

func begin() -> void:
	V.clear()
	C.clear()
	U.clear()
	W.clear()
	I.clear()

func commit() -> void:
	_am.clear_surfaces()
	if I.is_empty():
		return
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = V
	a[Mesh.ARRAY_COLOR] = C
	a[Mesh.ARRAY_TEX_UV] = U
	a[Mesh.ARRAY_TEX_UV2] = W
	a[Mesh.ARRAY_INDEX] = I
	_am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)

## 帶子的一節：a 是 UV.y＝0 那一側、b 是 1 那一側，u 沿著帶子走多遠，w 與 c 的意思看各個著色器；link＝和前一節接起來
func rung(a: Vector3, b: Vector3, u: float, w: Vector2, c: Color, link: bool) -> void:
	var n := V.size()
	V.append(a)
	V.append(b)
	C.append(c)
	C.append(c)
	U.append(Vector2(u, 0.0))
	U.append(Vector2(u, 1.0))
	W.append(w)
	W.append(w)
	if link:
		I.append_array(PackedInt32Array([n - 2, n - 1, n + 1, n - 2, n + 1, n]))

## 一次放一整條算好的帶子（點兩兩一節）：u、w 是整條一起位移多少
func strip(v: PackedVector3Array, uv: PackedVector2Array, wt: PackedVector2Array, u: Vector2, w: Vector2, c: Color) -> void:
	var n := V.size()
	V.append_array(v)
	U.append_array(Transform2D(0.0, u) * uv)
	W.append_array(Transform2D(0.0, w) * wt)
	var cs := PackedColorArray()
	cs.resize(v.size())
	cs.fill(c)
	C.append_array(cs)
	for i in range(n + 2, n + v.size(), 2):
		I.append_array(PackedInt32Array([i - 2, i - 1, i + 1, i - 2, i + 1, i]))
