class_name FollowCamera
## 第三人稱跟隨鏡頭。拖曳畫面轉向；移動時慢慢轉到行進方向；洞窟裡會避開岩壁與天花板。
## 手機上兩隻拇指常常都在忙，所以戰鬥時鏡頭會自己慢慢轉到看得見對手的方向（設定裡可以關）。

const DIST := 5.6

var yaw := 0.0
var pitch := 0.28
var dist := DIST
var drag_t := 9.0
var fov := 50.0
var _target := Vector3.ZERO
var _d := 5.6
var _cine := [1.18, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]      ## 大招運鏡：[注視高度, 仰角偏移, 距離偏移, 視角偏移, 左右偏移, 環繞角度, 畫面歪幾度]
var _foe = null                  ## 鏡頭正在照顧的敵人

func drag(d: Vector2) -> void:
	d *= Game.ratio("cam_speed")
	yaw -= d.x * 0.011
	pitch = clampf(pitch + d.y * (-0.007 if Game.settings.flip_y else 0.007), -0.30, 1.05)
	drag_t = 0.0

## 回到設定裡的遠近
func refit() -> void:
	dist = DIST * Game.ratio("cam_dist")

func zoom(f: float) -> void:
	dist = clampf(dist * f, 3.6, 9.5)

## 找正在交手的敵人。已經在照顧的優先，免得鏡頭在兩隻之間來回擺；玩家背對著逃跑時不干涉
func _pick(p: PlayerActor) -> bool:
	var best = null
	var boss = p.world.boss
	if boss != null and boss.alive() and p.pos.distance_to(boss.pos) < 24.0:
		best = boss
	elif Game.settings.get("assist", true):
		var bd := 10.0
		for e in p.world.enemies:
			if not e.alive() or e.state in ["roam", "sleep"] or absf(e.y - p.y) > 3.0:
				continue
			var d: float = e.pos.distance_to(p.pos) * (0.65 if e == _foe else 1.0)
			if d < bd:
				bd = d
				best = e
		if best != null and p.state == "run" and p.dir.dot((best.pos - p.pos).normalized()) < -0.25:
			return false
	_foe = best
	return best != null

func step(dt: float, p: PlayerActor, cam: Camera3D, shake: float, snap: bool = false) -> void:
	drag_t += dt
	var boss = p.world.boss
	if p.state == "climb" and drag_t > 0.8:
		yaw = lerp_angle(yaw, atan2(-p.wall.n.x, -p.wall.n.y), 1.0 - exp(-2.5 * dt))
	elif drag_t > 1.0 and _pick(p):
		var v: Vector2 = _foe.pos - p.pos
		var a := angle_difference(yaw, atan2(v.x, v.y))
		var free := 0.35 if _foe.boss else 0.60      # 在這個角度以內就不轉
		if absf(a) > free:
			yaw += clampf((a - signf(a) * free) * (1.0 - exp(-1.5 * dt)), -2.2 * dt, 2.2 * dt)
	elif drag_t > 2.5 and p.input.move.length() > 0.2 and p.state in ["run", "idle", "air"]:
		yaw -= p.input.move.x * 0.95 * dt
	# 次元斬運鏡：蓄力時推近壓低，斬擊時拉開看全場，收刀時貼近主角，碎裂後再拉開
	var to := [1.18, 0.0, 0.0, 0.0, 0.0, 0.0]
	var rate := 3.0
	var pull := 3.0                 # 往後拉開的快慢
	if p.state == "iai":
		var face := atan2(p.dir.x, p.dir.y)
		if p.iai_p == 0:
			yaw = lerp_angle(yaw, face, 1.0 - exp(-3.0 * dt))
			to = [0.72, 0.07 - pitch, -2.1 - 0.5 * p.iai_c, -5.0 * p.iai_c, 0.45, -2.25]      # 繞到側面，看得到壓低身體、手按刀柄
		elif p.iai_p == 1:
			to = [1.9, 0.24 - pitch, 3.2, 10.0, 0.0, 0.0]
			rate = 9.0
		else:
			yaw = lerp_angle(yaw, face + (PI if p.iai_full() else 0.0), 1.0 - exp(-8.0 * dt))      # 主角已經背對敵人，鏡頭在他面前，敵人在他身後
			if p._clicked:
				to = [1.5, 0.24 - pitch, 2.0, 6.0, 0.4, 0.25]
				rate = 5.0
			else:
				to = [0.66, 0.04 - pitch, 3.25 - dist, -4.0, 0.55, 0.62]
				rate = 11.0
		if p.world.rift.has_method("lens"):      # 試玩版的重做版次元斬自己運鏡
			var l: Array = p.world.rift.lens(p, pitch, dist)
			to = l[0]
			rate = l[1]
		drag_t = 0.0
	elif not p.cine().is_empty():      # 大招：蓄力時壓低推近，砍出去的瞬間往後拉開
		var c := p.cine()
		to = [c[0], c[1], c[2], c[3], c[5] if c.size() > 5 else 0.0, 0.0, c[6] if c.size() > 6 else 0.0]
		rate = c[4]
		pull = c[7] if c.size() > 7 else 3.0
		if c.size() > 8:      # 直劈從正後面看只剩一條線：至少繞到側面這麼多，本來就在側面就不動
			var now := angle_difference(p.yaw, yaw)
			var go: float = c[8] if now > -0.35 else -c[8]
			to[5] = go - now if absf(now) < c[8] else 0.0
	for i in 7:
		_cine[i] = lerpf(_cine[i], to[i] if i < to.size() else 0.0, 1.0 if snap else 1.0 - exp(-rate * dt))
	var pit: float = pitch + _cine[1]
	var yw: float = yaw + _cine[5]
	var g := p.ground()
	var k := 1.0 if snap else 1.0 - exp(-11.0 * dt)
	var ky := 1.0 if snap else 1.0 - exp(-(6.0 if p.on_ground or p.state == "climb" else 3.2) * dt)
	_target.x = lerpf(_target.x, g.x, k)
	_target.z = lerpf(_target.z, g.z, k)
	_target.y = lerpf(_target.y, g.y + _cine[0], ky)
	var want: float = maxf(1.6, dist + (1.6 if boss != null and p.state != "iai" else 0.0) + _cine[2])
	var dir := Vector3(-sin(yw) * cos(pit), sin(pit), -cos(yw) * cos(pit))
	var far := want
	if g.x > Cave.X0:
		var s := 0.35
		while s < want:      # 沿視線往後找，碰到岩壁或洞頂就停
			var q := _target + dir * s
			if Cave.wall(q.x, q.z) < 0.42 or q.y > Cave.ceiling(q.x, q.z) - 0.35 or q.y < Cave.height(q.x, q.z) + 0.25:
				break
			s += 0.22
		far = maxf(0.9, minf(want, s - 0.1))
	_d = far if snap or far < _d - 0.02 and far < 2.0 and g.x > Cave.X0 else lerpf(_d, far, 1.0 - exp(-(14.0 if far < _d or p.state == "iai" else pull) * dt))
	var cp := _target + dir * _d
	if g.x <= Cave.X0:
		cp.y = maxf(cp.y, Forest.height(cp.x, cp.z) + 0.4)
	var sh := shake * shake * 0.85 * Game.ratio("shake")
	cam.position = cp + Vector3(randf_range(-sh, sh), randf_range(-sh, sh), randf_range(-sh, sh))
	cam.look_at(_target + Vector3(0, 0.12, 0) + Vector3(-cos(yw), 0, sin(yw)) * _cine[4])
	cam.rotation.z += randf_range(-1.0, 1.0) * sh * 0.05 + deg_to_rad(_cine[6])
	cam.fov = fov - 4.0 * p.world.punch + _cine[3]
	p.input.cam_yaw = yaw
