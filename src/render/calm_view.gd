class_name CalmView
extends Node
## 「減少閃光」：記住最近大約半秒的畫面平均有多亮，忽明忽暗超過它太多的地方由 grade.gdshader 壓回來。
## 不管哪一招都有效，新招式不用另外做一份暗的特效。設定打開才會建立，關著時不佔效能。
## 兩張縮成 128 格寬的小畫面：_now 是這一格，_past 是最近的平均。畫的順序要是 3D 畫面、_now、_past，所以照這個順序加進場景。

const W := 128
const SLOW := 0.6      ## 平均多久的畫面。太短壓不住連閃，太長轉鏡頭時會跟不上
const BEAT := 0.05     ## 隔多久更新一次平均。每一格都疊的話，一次只疊一點點會被 8 位元的顏色捨去掉
const TURN := 4.0      ## 鏡頭轉得越快，平均跟得越快：那是玩家自己轉的，不是閃光
const SHAKE := 0.06    ## 一次更新之間鏡頭轉不到這個角度（弧度）的不算，畫面晃動才不會讓平均跟著閃

var _now := SubViewport.new()
var _past := SubViewport.new()
var _mix := ShaderMaterial.new()
var _t := 1.0
var _fresh := 3      ## 剛打開或剛換場景，這幾格直接換成現在的畫面。第一格 _now 還沒畫好，所以不只一格
var _look := Vector3.ZERO

func setup(src: SubViewport, grade: ShaderMaterial) -> void:
	for e in [[_now, src, preload("res://shaders/calm_now.gdshader")], [_past, _now, preload("res://shaders/calm_past.gdshader")]]:
		var v: SubViewport = e[0]
		v.disable_3d = true
		v.size = Vector2i(W, W)
		v.gui_disable_input = true
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(v)
		var r := TextureRect.new()
		r.texture = e[1].get_texture()
		r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		r.stretch_mode = TextureRect.STRETCH_SCALE
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.material = _mix if v == _past else ShaderMaterial.new()
		r.material.shader = e[2]
		v.add_child(r)
	_past.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
	grade.set_shader_parameter("calm_now", _now.get_texture())
	grade.set_shader_parameter("calm_past", _past.get_texture())

func reset() -> void:
	_fresh = 3

func step(dt: float, cam: Camera3D, area: Vector2) -> void:
	var s := Vector2i(W, clampi(roundi(W * area.y / maxf(1.0, area.x)), 8, W * 3))
	if _now.size != s:
		_now.size = s
		_past.size = s
		_fresh = 3
	_t += dt
	var due := _fresh > 0 or _t >= BEAT
	_past.render_target_update_mode = SubViewport.UPDATE_ONCE if due else SubViewport.UPDATE_DISABLED
	if due:
		var look := -cam.global_basis.z
		_mix.set_shader_parameter("rate", 1.0 if _fresh > 0 else 1.0 - exp(-_t / SLOW - maxf(0.0, look.angle_to(_look) - SHAKE) * TURN))
		_look = look
		_t = 0.0
		_fresh = maxi(0, _fresh - 1)
