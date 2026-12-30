class_name PixelView
extends Control
## 3D 畫面。場景用高解析度算圖，像素感來自貼圖與方塊角色。畫面高度可以固定，也可以依實際影格率自動調整。

const LAYER_COLOR := 1
const AUTO_MIN := 330.0
const AUTO_MAX := 720.0      ## 再高肉眼差不多，手機卻要多畫四成；想要更細可以在設定選「高」

var world_vp: SubViewport
var cam: Camera3D
var env: Environment
var world: Node3D          ## 所有 3D 物件都掛在這裡
var short_px := 0          ## 算圖的畫面高度（行數），0＝自動
var auto_px := 600.0
var grade: ShaderMaterial
var _tex: TextureRect
var _area := Vector2(1280, 720)
var _good := 0.0
var _hold := 0.0
var _cap := AUTO_MAX
var _dark := 0.0
var _dark_to := 0.0
var _calm: CalmView = null      ## 設定「減少閃光」打開時才有

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	world_vp = SubViewport.new()
	world_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	world_vp.msaa_3d = Viewport.MSAA_2X
	world_vp.handle_input_locally = false
	world_vp.gui_disable_input = true
	world_vp.positional_shadow_atlas_size = 0
	world_vp.world_3d = World3D.new()
	add_child(world_vp)
	world = Node3D.new()
	world_vp.add_child(world)
	cam = Camera3D.new()
	cam.near = 0.12
	cam.far = 420.0
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.fog_enabled = true
	env.fog_sky_affect = 0.0
	cam.environment = env
	world_vp.add_child(cam)
	_tex = TextureRect.new()
	_tex.texture = world_vp.get_texture()
	_tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_tex.stretch_mode = TextureRect.STRETCH_SCALE
	_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grade = ShaderMaterial.new()
	grade.shader = preload("res://shaders/grade.gdshader")
	_tex.material = grade
	add_child(_tex)
	set_zone(false)

## 戶外是明亮的藍天，礦坑是近乎全黑的冷色。reach 是戶外看多遠
func set_zone(cave: bool, reach: float = 420.0) -> void:
	env.background_color = Color(0.012, 0.020, 0.032) if cave else Color(0.60, 0.68, 0.83)
	env.ambient_light_color = SceneLook.light("amb")
	env.ambient_light_energy = 0.0 if cave else SceneLook.light("dim")
	env.fog_light_color = Color(0.020, 0.052, 0.075) if cave else Color(0.50, 0.67, 0.82)
	env.fog_density = 0.015 if cave else 0.0100
	cam.far = 90.0 if cave else reach

func fade(to: float) -> void:
	_dark_to = to

## 每格更新調色
func look(dt: float, hurt: float, low: float, eye: float, punch: float, rush: float) -> void:
	_dark = move_toward(_dark, _dark_to, dt * 3.4)
	_soften(dt)
	grade.set_shader_parameter("dark", _dark)
	grade.set_shader_parameter("hurt", hurt)
	grade.set_shader_parameter("low", low)
	grade.set_shader_parameter("eye", eye)
	grade.set_shader_parameter("punch", punch)
	grade.set_shader_parameter("rush", rush)

const CALM := 0.035      ## 線性亮度。上下加起來再經過調色，不到標準算一次閃光的 0.1

func _soften(dt: float) -> void:
	var on: bool = Game.settings.calm
	if on != (_calm != null):
		if on:
			_calm = CalmView.new()
			add_child(_calm)
			_calm.setup(world_vp, grade)
		else:
			_calm.queue_free()
			_calm = null
		grade.set_shader_parameter("calm", CALM if on else 0.0)
	if on:
		if is_dark():
			_calm.reset()
		_calm.step(dt, cam, _area)

## 次元斬的畫面效果。減少閃光時不要整片白光與黑白反轉
func rift(r: Rift) -> void:
	grade.set_shader_parameter("cut", r.cut)
	grade.set_shader_parameter("seams", r.seams)
	grade.set_shader_parameter("flash", 0.0 if _calm else r.flash)
	grade.set_shader_parameter("neg", 0.0 if _calm else r.neg)
	grade.set_shader_parameter("aspect", _area.x / maxf(1.0, _area.y))
	grade.set_shader_parameter("lines", r.lines)      # 沿著看得到的裂口錯開
	grade.set_shader_parameter("spans", r.spans)
	grade.set_shader_parameter("safe", r.safe)
	grade.set_shader_parameter("drain", r.drain)

func is_dark() -> bool:
	return _dark > 0.99

func px() -> float:
	return float(short_px) if short_px > 0 else auto_px

func fit(area: Vector2) -> void:
	_area = area
	size = area
	_tex.size = area
	_resize()

func _resize() -> void:
	var k := minf(1.0, px() / minf(_area.x, _area.y))
	var s := Vector2i(ceili(_area.x * k), ceili(_area.y * k))
	if world_vp.size != s:
		world_vp.size = s

## 每秒呼叫一次，依影格率調整解析度。降得快、升得慢，升上去又掉就記住上限
func auto_tune(fps: float, dt: float) -> void:
	if short_px > 0:
		return
	_hold -= dt
	if Game.settings.cap > 0:      # 標準是每秒 60 次，上限設得更低時照比例算
		fps *= maxf(1.0, 60.0 / Game.settings.cap)
	if fps < 44.0 and _hold <= 0.0 and auto_px > AUTO_MIN:
		_cap = auto_px * 0.94
		auto_px = maxf(AUTO_MIN, auto_px * (0.80 if fps < 32.0 else 0.90))
		_good = 0.0
		_hold = 2.0
		_resize()
	elif fps > 56.0:
		_good += dt
		if _good > 6.0 and auto_px * 1.10 <= _cap and auto_px < minf(AUTO_MAX, minf(_area.x, _area.y)):
			auto_px = minf(AUTO_MAX, auto_px * 1.10)
			_good = 0.0
			_hold = 2.0
			_resize()
	else:
		_good = 0.0

func base_fov() -> float:
	return 64.0 if _area.x < _area.y else 50.0

## 世界座標轉成這個 Control 裡的座標；回傳 [位置, 是否在畫面內]
func project(p: Vector3) -> Array:
	if cam.is_position_behind(p):
		return [Vector2.ZERO, false]
	var q := cam.unproject_position(p) * (_tex.size / Vector2(world_vp.size))
	return [q, Rect2(Vector2.ZERO, size).grow(20).has_point(q)]
