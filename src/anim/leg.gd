class_name Leg
## 一條腿：腳掌踩在世界座標上不滑動，抬腳時預測下一個落點。人形與四足共用。

var nu: Node3D
var nl: Node3D
var nf: Node3D
var s := Vector3.ZERO        ## 髖關節在母節空間的位置
var a := 0.2
var b := 0.2
var h := 0.09                ## 腳踝離腳底的高度
var pole := Vector3(0, 0, 1)
var off := 0.0               ## 步態相位差
var base := Vector2.ZERO     ## 站立時腳相對角色中心的位置 (x, z)
var toe := 0.13              ## 腳踝到腳尖

var p := Vector3.ZERO        ## 目前腳底的世界位置
var yaw := 0.0
var pitch := 0.0             ## 正值＝腳跟抬起
var down := true
var t := 1.0
var dur := 0.2
var from := Vector3.ZERO
var fy := 0.0
var lift := 0.1
var landed := false          ## 這一格剛踩下（播腳步聲、揚塵用）

func place(at: Vector3, y: float) -> void:
	p = at
	from = at
	yaw = y
	fy = y
	down = true
	t = 1.0
	pitch = 0.0

## 移動中：依相位支撐或擺盪。q0 相位，beta 支撐比例，period 一個循環的秒數，rot 把 base 轉到世界
func cycle(dt: float, q0: float, beta: float, period: float, root: Vector3, vel: Vector3, ry: float, height: float, kick: float) -> void:
	landed = false
	var q := fposmod(q0 + off, 1.0)
	if q < beta:
		if not down:
			down = true
			landed = true
			t = 1.0
		p.y = Forest.height(p.x, p.z) if absf(p.y - root.y) < 0.7 else root.y
		pitch = lerpf(pitch, smoothstep(0.5, 1.0, q / beta) * 0.9 * kick, 1.0 - exp(-30.0 * dt))
		# 根轉向或被推開太遠時跟上，避免腿被拉直
		var home := _home(root, ry)
		var dx := Vector2(p.x - home.x, p.z - home.z)
		var lim := (a + b) * 1.05
		if dx.length() > lim:
			dx = dx.normalized() * lim
			p.x = home.x + dx.x
			p.z = home.z + dx.y
	else:
		var u := (q - beta) / (1.0 - beta)
		if down:
			down = false
			from = p
			fy = yaw
		var left := (1.0 - u) * (1.0 - beta) * period
		var to := _home(root, ry) + vel * (left + beta * period * 0.5)
		to.y = Forest.height(to.x, to.z)
		if absf(to.y - root.y) > 0.6:
			to.y = root.y
		var e := u * u * (3.0 - 2.0 * u)
		p = from.lerp(to, e)
		p.y += sin(PI * pow(u, 0.8)) * height
		yaw = lerp_angle(fy, ry, e)
		pitch = lerpf(1.15 * kick, -0.28 * kick, smoothstep(0.1, 0.95, u))
		t = u

## 站立：腳留在原地，離理想位置太遠才跨一步。ok＝另一隻腳有踩穩
func stand(dt: float, root: Vector3, vel: Vector3, ry: float, want: Vector2, turn: float, ok: bool, thr: float, step_t: float) -> void:
	landed = false
	var to := root + Vector3(want.x * cos(ry) + want.y * sin(ry), 0, -want.x * sin(ry) + want.y * cos(ry))
	var wy := ry + turn
	if down:
		var d := Vector2(p.x - to.x, p.z - to.z).length()
		pitch = lerpf(pitch, 0.0, 1.0 - exp(-20.0 * dt))
		if ok and (d > thr or absf(angle_difference(yaw, wy)) > 0.6) or d > thr * 3.2:
			down = false
			t = 0.0
			from = p
			fy = yaw
			dur = step_t
			lift = clampf(d * 0.35, 0.04, 0.12)
		else:
			p.y = Forest.height(p.x, p.z)
			if absf(p.y - root.y) > 0.6:
				p.y = root.y
	if not down:
		t = minf(1.0, t + dt / dur)
		to += vel * (1.0 - t) * dur
		to.y = Forest.height(to.x, to.z)
		if absf(to.y - root.y) > 0.6:
			to.y = root.y
		var e := t * t * (3.0 - 2.0 * t)
		p = from.lerp(to, e)
		p.y += sin(PI * t) * lift
		yaw = lerp_angle(fy, wy, e)
		pitch = sin(PI * t) * 0.35
		if t >= 1.0:
			down = true
			landed = true
			pitch = 0.0

## 腳由姿勢直接指定（翻滾、跳躍、攀爬、倒地），世界座標
func put(at: Vector3, y: float, pit: float, k: float) -> void:
	landed = false
	p = p.lerp(at, k)
	yaw = lerp_angle(yaw, y, k)
	pitch = lerpf(pitch, pit, k)
	down = false
	t = 0.5
	from = p
	fy = yaw

func _home(root: Vector3, ry: float) -> Vector3:
	return root + Vector3(base.x * cos(ry) + base.y * sin(ry), 0, -base.x * sin(ry) + base.y * cos(ry))

## 求解並擺放。inv 是根節點的反矩陣（世界轉根空間），joint 是髖關節在根空間的位置
func solve(inv: Transform3D, joint: Vector3, ry: float, pole_k: Basis = Basis.IDENTITY) -> void:
	var sole := inv * p
	var yb := Basis(Vector3.UP, yaw - ry)
	var fb := yb * Basis(Vector3.RIGHT, pitch)
	var pv := toe if pitch > 0.0 else -toe * 0.45
	var ank := sole + yb * Vector3(0, 0, pv) + fb * Vector3(0, h, -pv)
	IK.solve(joint, ank, a, b, pole_k * (yb * pole), 1.0 if pole.z > 0.0 else -1.0, 1.12)
	nu.transform = Transform3D(IK.up, joint)
	nl.transform = Transform3D(IK.lo, IK.mid)
	if nf != null:
		nf.transform = Transform3D(fb, IK.tip)
