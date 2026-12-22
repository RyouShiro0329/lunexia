class_name FollowCamera
## 第三人稱跟隨鏡頭。拖曳畫面轉向；移動時會慢慢轉到行進方向。

var yaw := 0.0
var pitch := 0.34
var dist := 7.4
var drag_t := 9.0
var _target := Vector3.ZERO

func drag(d: Vector2) -> void:
	yaw -= d.x * 0.011
	pitch = clampf(pitch + d.y * 0.007, 0.08, 1.05)
	drag_t = 0.0

func zoom(f: float) -> void:
	dist = clampf(dist * f, 4.5, 11.0)

func step(dt: float, p: PlayerActor, cam: Camera3D, shake: float, snap: bool = false) -> void:
	drag_t += dt
	if drag_t > 2.5 and p.input.move.length() > 0.2 and p.state in ["run", "idle"]:
		yaw -= p.input.move.x * 0.95 * dt
	var k := 1.0 if snap else 1.0 - exp(-9.0 * dt)
	_target = _target.lerp(p.ground() + Vector3(0, 1.25, 0), k)
	var ch := cos(pitch) * dist
	var cp := _target + Vector3(-sin(yaw) * ch, sin(pitch) * dist, -cos(yaw) * ch)
	cp.y = maxf(cp.y, Forest.height(cp.x, cp.z) + 0.7)
	var sh := shake * shake * 1.2
	cam.position = cp + Vector3(randf_range(-sh, sh), randf_range(-sh, sh), randf_range(-sh, sh))
	cam.look_at(_target)
	p.input.cam_yaw = yaw
