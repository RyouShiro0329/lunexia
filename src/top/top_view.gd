class_name TopView
extends PixelView
## 斜俯視的畫面：3D 場景用很低的解析度算，再整數倍放大，一格就是一個像素。
## 夜色、燈光、霧與描邊全部在場景畫完之後一次算好（top_mood.gdshader），地圖與角色的材質都不用另外做。

const PER_M := 27.0                 ## 每公尺幾個像素
const LINES := 256.0                ## 畫面大約幾行。手機上原本約 341 行，人物只有現在的四分之三大，打中的動作太小看不清楚
## 精細：格子切成四分之一大，看得到的範圍不變。2D 怪物的一格就變成四個小格，樣子不會變
static var sharp := true
const MARGIN := 4                   ## 四周多算幾個像素，平移時才不會露出邊

var on := true
var zoom := 1.0
var mood := ShaderMaterial.new()
var _quad: MeshInstance3D
var _k := 3.0                       ## 一個像素放大成幾個螢幕像素

func _init() -> void:
	super()
	mood.shader = preload("res://shaders/top_mood.gdshader")
	mood.render_priority = -128      # 最先畫的半透明層：不透明的場景都畫完了，火光與招式特效還沒畫
	_quad = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 2.0
	_quad.mesh = q
	_quad.material_override = mood
	_quad.extra_cull_margin = 16000.0
	_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cam.add_child(_quad)
	_quad.position.z = -5.0

func use(top: bool) -> void:
	on = top
	_quad.visible = top
	env.fog_enabled = not top      # 鏡頭在 60 公尺外，內建的霧會把血跡、火光、地上的圈都洗成淡紫色
	world_vp.msaa_3d = Viewport.MSAA_DISABLED if top else Viewport.MSAA_2X
	_tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	clip_contents = top
	if not top:
		_tex.position = Vector2.ZERO
		_tex.size = _area
		grade.set_shader_parameter("dots", Vector2.ZERO)
	_resize()

## 每公尺幾格
static func per_m() -> float:
	return PER_M * (2.0 if sharp else 1.0)

## 畫面上下看得到幾公尺
func high() -> float:
	return world_vp.size.y / (per_m() / zoom)

func fit(area: Vector2) -> void:
	super(area)
	_resize()

func _resize() -> void:
	if not on:
		super()
		return
	_k = maxf(1.0, roundf(minf(_area.x, _area.y) / LINES)) * (0.5 if sharp else 1.0)
	_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if is_equal_approx(_k, roundf(_k)) else CanvasItem.TEXTURE_FILTER_LINEAR
	var s := Vector2i(ceili(_area.x / _k) + MARGIN * 2, ceili(_area.y / _k) + MARGIN * 2)
	if world_vp.size != s:
		world_vp.size = s
	_tex.size = Vector2(s) * _k
	grade.set_shader_parameter("dots", Vector2(s))

func auto_tune(fps: float, dt: float) -> void:
	if not on:
		super(fps, dt)

## 鏡頭對齊到整數像素，剩下不到一個像素的部分移動整張圖，捲動才會順而且不閃
func align() -> void:
	if not on:
		return
	var m := high() / world_vp.size.y
	var b := cam.global_basis
	var o := cam.global_position
	var x := o.dot(b.x)
	var y := o.dot(b.y)
	var dx := x - snappedf(x, m)
	var dy := y - snappedf(y, m)
	cam.global_position = o - b.x * dx - b.y * dy
	_tex.position = (Vector2(-dx, dy) / m * _k - Vector2.ONE * MARGIN * _k).round()

func project(p: Vector3) -> Array:
	if not on:
		return super(p)
	var q := cam.unproject_position(p) * _k + _tex.position
	return [q, Rect2(Vector2.ZERO, size).grow(20).has_point(q)]
