class_name TopCamera
extends FollowCamera
## 斜俯視鏡頭：方向固定、正投影，只跟著人平移。on 關掉時就是原本的背後鏡頭。
## 正投影才能讓每公尺剛好佔固定幾個像素，移動時整數像素對齊，畫面不會閃（見 TopView）。

const TILT := deg_to_rad(40.0)      ## 和《灰線守夜》相同，從水平往下看 40 度
const AWAY := 30.0                  ## 正投影沒有遠近，只要夠遠，不要把樹頂切掉
const LEAD := 1.5                   ## 往跑的方向多看幾公尺

var on := true
var heading := 0.0                  ## 畫面上方是哪個方向（弧度，0 是 +z）
var high := 12.0                    ## 畫面上下看得到幾公尺，由 TopView 依像素算
var wide := 1.0                     ## 兩指縮放：0.8～1.35
var focus := Vector3.ZERO           ## 畫面中心
var _look := Vector2.ZERO

func drag(d: Vector2) -> void:
	if not on:
		super(d)

func zoom(f: float) -> void:
	if on:
		wide = clampf(wide * f, 0.8, 1.35)
	else:
		super(f)

## 從畫面中心指向鏡頭
func back() -> Vector3:
	return Vector3(-sin(heading) * cos(TILT), sin(TILT), -cos(heading) * cos(TILT))

func step(dt: float, p: PlayerActor, cam: Camera3D, shake: float, snap: bool = false) -> void:
	if not on:
		if cam.projection != Camera3D.PROJECTION_PERSPECTIVE:
			cam.projection = Camera3D.PROJECTION_PERSPECTIVE
			cam.near = 0.12
			cam.h_offset = 0.0
			cam.v_offset = 0.0
		super(dt, p, cam, shake, snap)
		p.input.aim_yaw = NAN
		return
	var go := p.input.world_move()
	# 沒有鏡頭可以轉，所以「往前」是搖桿推的方向；沒推就是人面對的方向
	p.input.aim_yaw = atan2(go.x, go.y) if go.length() > 0.25 else p.yaw
	yaw = heading
	p.input.cam_yaw = heading
	var g := p.ground()
	var foe = p.world.nearest_enemy(p.pos, 11.0)
	var to := go * LEAD
	if foe != null and not foe.state in ["roam", "sleep"]:      # 交手時讓兩邊都在畫面裡
		to = (foe.pos - p.pos) * 0.28
	_look = to if snap else _look.lerp(to, 1.0 - exp(-2.2 * dt))
	var want := g + Vector3(_look.x, 0.9, _look.y)
	var k := 1.0 if snap else 1.0 - exp(-9.0 * dt)
	focus.x = lerpf(focus.x, want.x, k)
	focus.z = lerpf(focus.z, want.z, k)
	focus.y = lerpf(focus.y, want.y, 1.0 if snap else 1.0 - exp(-4.0 * dt))
	var sh := shake * shake * 0.6 * Game.ratio("shake")
	var at := focus + Vector3(randf_range(-sh, sh), randf_range(-sh, sh), randf_range(-sh, sh))
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.near = 0.5
	cam.size = high
	cam.position = at + back() * AWAY
	cam.look_at(at)
