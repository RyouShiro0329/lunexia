class_name FlatHero
extends Node3D
## 主角的 2D 畫法（主人 2026-12-29 問：「那如果我的角色也弄成一樣的做法呢」）：
## 不另外畫圖，把 3D 角色即時畫進一張很小的圖，只取八個方向、一秒十幾格，再像怪物那樣立在場景裡。換裝、武器、招式都照舊。

const WIDE := 7.12             ## 圖涵蓋幾公尺，長槍揮到底也放得下
const NEAR_M := 40.0           ## 背後鏡頭的主角離鏡頭比怪物近，格子要小一點，畫面上看起來才一樣大
const LAYER := 1 << 12         ## 只有小圖的鏡頭看得到這一層
const MID := 1.0               ## 圖的中心對準身體多高（公尺）
const CALM := 1.0 / 12.0       ## 平常多久換一格
const BUSY := 1.0 / 24.0       ## 出招、翻滾、挨打時換得快一點，不然看不到打中的那一格

static var on := false

var vp := SubViewport.new()
var eye := Camera3D.new()
var card := MeshInstance3D.new()
var mat := ShaderMaterial.new()
var _t := 0.0
var _who: Node3D
var _was := ""
var _held := false
var cover := false             ## 主角另外有人畫（DrawnHero）：這裡只負責把 3D 的身體藏起來，影子留著

func _init() -> void:
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp.positional_shadow_atlas_size = 0
	add_child(vp)
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = WIDE
	eye.near = 0.1
	eye.far = 24.0
	eye.cull_mask = LAYER
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	eye.environment = e
	vp.add_child(eye)
	eye.current = true
	mat.shader = preload("res://shaders/flat_hero.gdshader")
	mat.set_shader_parameter("tex", vp.get_texture())
	card.mesh = Haunt._card()
	card.material_override = mat
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	card.extra_cull_margin = 8.0
	add_child(card)
	visible = false

## 每格在角色擺好姿勢之後呼叫。cam 是主鏡頭，tilt 是從水平往下看幾度（弧度）
func step(dt: float, p, cam: Camera3D, tilt: float, per_m: float) -> void:
	var use := on or cover
	if _who != null and (not use or _who != p.body.root):
		if is_instance_valid(_who):
			_sort(_who, false)
		_who = null
	visible = on and not cover and p.body.root.visible
	if not use:
		p.trail.layers = 1
		cam.cull_mask |= LAYER
		return
	cam.cull_mask &= ~LAYER
	_who = p.body.root
	position = _who.position
	if cover:
		_t -= dt
		p.trail.layers = 1
		if _t <= 0.0 or p.state != _was:      # 換武器、換衣服會多出新的東西，隔一下就再收一次
			_t = CALM
			_was = p.state
			_sort(_who, true)
		return
	var busy: bool = not p.state in ["idle", "run", "block", "ready"]
	_t -= dt
	var hit: bool = p.world._hold > 0.0 and not _held      # 打中停住的那一格一定要是當下的姿勢
	_held = p.world._hold > 0.0
	if _t > 0.0 and p.state == _was and not hit:
		return
	var gap := BUSY if busy else CALM
	_t = gap + clampf(_t, -gap, 0.0)      # 零頭留到下一次，不然實際會比設定的慢
	_was = p.state
	var side := roundf(WIDE * per_m * 0.5) * 2.0
	vp.size = Vector2i(int(side), int(side))
	eye.size = side / per_m
	mat.set_shader_parameter("side", side)
	mat.set_shader_parameter("fine", per_m)
	_sort(_who, true)
	p.trail.layers = LAYER
	eye.environment.ambient_light_color = cam.environment.ambient_light_color      # 光線跟著場景
	eye.environment.ambient_light_energy = cam.environment.ambient_light_energy
	# 人和鏡頭的夾角只取八個方向：轉的是小圖的鏡頭，人不動
	var f := -cam.global_basis.z
	var h := atan2(f.x, f.z)
	var turn: float = p.yaw - snappedf(p.yaw - h, PI / 4.0)
	var mid := _who.global_position + Vector3(0, MID, 0)
	eye.global_position = mid + Vector3(-sin(turn) * cos(tilt), sin(tilt), -cos(turn) * cos(tilt)) * 12.0
	eye.look_at(mid)
	mat.set_shader_parameter("foot", side * 0.5 + roundf(cos(tilt) * MID * per_m))
	mat.set_shader_parameter("tall", 1.0 / cos(tilt))
	mat.set_shader_parameter("lean", maxf(0.3, sin(tilt)))
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE

## 把一個人身上看得到的東西搬到小圖那一層；影子留在原處
func _sort(n: Node, there: bool) -> void:
	for m in n.find_children("*", "GeometryInstance3D", true, false):
		if m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		m.layers = LAYER if there else 1
