class_name PixelView
extends Control
## 把 3D 場景畫到低解析度畫布，再用最近點放大。
## 兩個畫布共用同一個世界：world_vp 畫顏色，id_vp 畫物件與零件編號，後製用編號找邊線。

const LAYER_COLOR := 1
const LAYER_ID := 2
const LAYER_POST := 4

var world_vp: SubViewport
var id_vp: SubViewport
var cam: Camera3D
var id_cam: Camera3D
var world: Node3D          ## 所有 3D 物件都掛在這裡
var post_mat: ShaderMaterial
var short_px := 230        ## 直向時短邊的像素數；橫向會乘 1.25
var _tex: TextureRect

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	id_vp = _make_vp()
	add_child(id_vp)
	world_vp = _make_vp()
	var w3d := World3D.new()
	world_vp.world_3d = w3d
	id_vp.world_3d = w3d
	add_child(world_vp)
	world = Node3D.new()
	world_vp.add_child(world)
	cam = Camera3D.new()
	cam.cull_mask = LAYER_COLOR | LAYER_POST
	cam.near = 0.6
	cam.far = 150.0
	cam.fov = 40.0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.6, 0.72, 0.72)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.BLACK
	cam.environment = env
	world_vp.add_child(cam)
	id_cam = Camera3D.new()
	id_cam.cull_mask = LAYER_ID
	var env2 := Environment.new()
	env2.background_mode = Environment.BG_COLOR
	env2.background_color = Color.BLACK
	env2.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env2.ambient_light_color = Color.BLACK
	id_cam.environment = env2
	id_vp.add_child(id_cam)
	# 後製用的全螢幕面
	var quad := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2, 2)
	quad.mesh = qm
	post_mat = ShaderMaterial.new()
	post_mat.shader = preload("res://shaders/post.gdshader")
	post_mat.set_shader_parameter("id_tex", id_vp.get_texture())
	quad.material_override = post_mat
	quad.layers = LAYER_POST
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quad.custom_aabb = AABB(Vector3(-1e4, -1e4, -1e4), Vector3(2e4, 2e4, 2e4))
	cam.add_child(quad)
	_tex = TextureRect.new()
	_tex.texture = world_vp.get_texture()
	_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_tex.stretch_mode = TextureRect.STRETCH_SCALE
	_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tex)

func _make_vp() -> SubViewport:
	var v := SubViewport.new()
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	v.msaa_3d = Viewport.MSAA_DISABLED
	v.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	v.use_taa = false
	v.handle_input_locally = false
	v.gui_disable_input = true
	v.positional_shadow_atlas_size = 0
	return v

## 依顯示區大小決定畫布解析度，放大倍率取整數
func fit(area: Vector2) -> void:
	size = area
	var target := short_px * (1.25 if area.x > area.y else 1.0)
	var k: int = max(1, roundi(min(area.x, area.y) / target))
	var s := Vector2i(ceili(area.x / k), ceili(area.y / k))
	world_vp.size = s
	id_vp.size = s
	_tex.position = Vector2.ZERO
	_tex.size = Vector2(s * k)
	cam.fov = 58.0 if area.x < area.y else 40.0

## 每格在鏡頭移動後呼叫，讓編號鏡頭跟上
func sync_cameras() -> void:
	id_cam.global_transform = cam.global_transform
	id_cam.fov = cam.fov
	id_cam.near = cam.near
	id_cam.far = cam.far

## 世界座標轉成這個 Control 裡的座標；回傳 [位置, 是否在畫面內]
func project(p: Vector3) -> Array:
	if cam.is_position_behind(p):
		return [Vector2.ZERO, false]
	var q := cam.unproject_position(p) * (_tex.size / Vector2(world_vp.size))
	return [q, Rect2(Vector2.ZERO, size).grow(20).has_point(q)]
