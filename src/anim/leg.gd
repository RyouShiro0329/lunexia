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
var _slack := Vector3.ZERO   ## 離地時和動作表差多少
var _air := false            ## 正照著動作表擺腿
var _stop := false           ## 跑到一半停下來的那一步：一開始快、踩下去慢
var _free := false           ## 腳的位置是姿勢直接指定的
var _was := Vector2.ZERO       ## 上一格要站的位置
var soft := false            ## 腿長的種族：兩腳同時換位置時不跳起來
var knee := 0.0              ## 膝蓋比腳掌多轉向骨盆那邊多少（弧度）

func place(at: Vector3, y: float) -> void:
	p = at
	from = at
	yaw = y
	fy = y
	down = true
	_air = false
	t = 1.0
	pitch = 0.0

## 整個人繞著 c 轉了 a：腳跟著一起轉，像踮著前腳掌轉身，不會留在原地把腿扭成麻花
func ride(c: Vector3, a: float) -> void:
	p = c + (p - c).rotated(Vector3.UP, a)
	from = c + (from - c).rotated(Vector3.UP, a)
	_slack = _slack.rotated(Vector3.UP, a)
	yaw += a
	fy += a

## 腳掌和骨盆差太多時，把腳帶過去：往外最多轉 out、往內最多轉 inn（弧度）。face 是骨盆朝哪裡，c 是人的中心
func untwist(c: Vector3, face: float, out: float, inn: float) -> void:
	var side := signf(s.x)
	var d := angle_difference(face, yaw) * side
	var e := d - clampf(d, -inn, out)
	if absf(e) > 0.0005:
		if _free:
			yaw -= e * side
		else:
			ride(c, -e * side)
		d -= e
	knee = -d * side * 0.35

## 兩隻腳不交叉：腳離身體中線至少 least。left 是人的左邊
func apart(c: Vector3, left: Vector3, least: float) -> void:
	var side := signf(s.x)
	var lat := (p - c).dot(left) * side
	if lat < least:
		p += left * side * (least - lat)

## 移動中：依相位支撐或擺盪。q0 相位，beta 支撐比例，period 一個循環的秒數，rot 把 base 轉到世界
func cycle(dt: float, q0: float, beta: float, period: float, root: Vector3, vel: Vector3, ry: float, height: float, kick: float) -> void:
	landed = false
	_free = false
	var q := fposmod(q0 + off, 1.0)
	if q < beta:
		if not down:
			down = true
			landed = true
			t = 1.0
		p.y = Land.height(p.x, p.z) if absf(p.y - root.y) < 0.7 else root.y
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
		to.y = Land.height(to.x, to.z)
		if absf(to.y - root.y) > 0.6:
			to.y = root.y
		var e := u * u * (3.0 - 2.0 * u)
		p = from.lerp(to, e)
		p.y += sin(PI * pow(u, 0.8)) * height
		yaw = lerp_angle(fy, ry, e)
		pitch = lerpf(1.15 * kick, -0.28 * kick, smoothstep(0.1, 0.95, u))
		t = u

## 移動中，腳的軌跡照人形骨架的走路與跑步。leg 是這條腿在世界裡的長度，lift 抬腳的高度倍率
func stride(dt: float, q0: float, beta: float, period: float, root: Vector3, vel: Vector3, ry: float, leg: float, lift_k: float) -> void:
	landed = false
	_free = false
	var spd := vel.length()
	var dir := vel / maxf(spd, 0.01)
	var half := spd * beta * period * 0.5      # 踩著的時候，身體從腳的後面走到前面，各走這麼遠
	var q := fposmod(q0 + off, 1.0)
	var home := _home(root, ry)
	if q < beta:
		if not down:
			down = true
			landed = true
			_air = false
			t = 1.0
		p.y = Land.height(p.x, p.z) if absf(p.y - root.y) < 0.7 else root.y
		pitch = _ease(Strides.foot(false, q / beta, spd).z, 1.0 - exp(-30.0 * dt))
		var dx := Vector2(p.x - home.x, p.z - home.z)      # 被推開或急轉彎時跟上，腿才不會被拉直
		var lim := maxf((a + b) * 1.05, half * 1.25)
		if dx.length() > lim:
			dx = dx.normalized() * lim
			p.x = home.x + dx.x
			p.z = home.z + dx.y
		return
	var u := (q - beta) / (1.0 - beta)
	var end := Strides.foot(true, 1.0, spd).x
	var start := Strides.foot(true, 0.0, spd).x
	var size := minf(2.0 * half / maxf(end - start, 0.1), leg * 1.1)
	half += (end + start) * 0.5 * size      # 跑步的腳落在身體前面一點點，蹬到身體後面很遠才離地
	var e := u * u * (3.0 - 2.0 * u)
	var s := Strides.foot(true, u, spd)
	var to := home + vel * (1.0 - u) * (1.0 - beta) * period + dir * half
	var gap := dir * (half - end * size)
	gap.y = clampf(Land.height(to.x, to.z) - root.y, -0.6, 0.6)
	var way := home + dir * s.x * size + gap * e
	way.y += maxf(s.y, 0.0) * leg * lift_k
	if not _air:      # 離地的位置和動作表有差，一路慢慢補回來
		_air = true
		down = false
		fy = yaw
		_slack = (p - way) / maxf(1.0 - e, 0.2)
	p += (way + _slack * (1.0 - e) - p).limit_length((3.0 + 2.6 * spd) * dt)      # 剛起跑時步子一下子變大，腳不要瞬間移過去
	var floor_y := Land.height(p.x, p.z)
	if floor_y - root.y < 0.6:
		p.y = maxf(p.y, floor_y)
	yaw = lerp_angle(fy, ry, e)
	pitch = _ease(s.z, 1.0 - exp(-40.0 * dt))
	t = u

## 站立：腳留在原地，離理想位置太遠才跨一步。ok＝另一隻腳有踩穩
func stand(dt: float, root: Vector3, vel: Vector3, ry: float, want: Vector2, turn: float, ok: bool, thr: float, step_t: float) -> void:
	landed = false
	var loose := _free and soft      # 剛落地、剛收腿：從腳現在的位置直接踩下去，不要兩腳又一起抬起來
	_free = false
	if loose:
		down = false
		t = 0.0
		from = p
		fy = yaw
		dur = minf(step_t, 0.13)
		lift = 0.0
		_stop = true
	elif soft and not down and not _air and want.distance_to(_was) > 0.12:      # 腳還在半空就換了招：從現在的位置重新踩過去，不要一格跳到新的路線上
		t = 0.0
		from = p - Vector3(0, p.y - Forest.height(p.x, p.z), 0)
		lift = maxf(0.02, (p.y - from.y) * 0.8)
		fy = yaw
		dur = step_t
		_stop = true
	_was = want
	if _air:      # 跑到一半停下來：從腳現在的位置放下去
		_air = false
		down = false
		t = 0.0
		from = p
		fy = yaw
		dur = step_t
		lift = 0.03
		_stop = true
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
			_stop = false
			lift = clampf(d * 0.35, 0.04, 0.12) if ok or not soft else 0.03      # 兩隻腳一起移的時候貼著地滑過去，不要整個人跳起來
		else:
			p.y = Land.height(p.x, p.z)
			if absf(p.y - root.y) > 0.6:
				p.y = root.y
	if not down:
		t = minf(1.0, t + dt / dur)
		to += vel * (1.0 - t) * dur
		to.y = Land.height(to.x, to.z)
		if absf(to.y - root.y) > 0.6:
			to.y = root.y
		var e := 1.0 - (1.0 - t) * (1.0 - t) if _stop else t * t * (3.0 - 2.0 * t)
		p = from.lerp(to, e)
		p.y += sin(PI * t) * lift
		yaw = lerp_angle(fy, wy, e)
		pitch = _ease(sin(PI * t) * 0.35, 1.0 - exp(-40.0 * dt)) if soft else sin(PI * t) * 0.35
		if t >= 1.0:
			down = true
			landed = true
			pitch = 0.0

## 腳由姿勢直接指定（翻滾、跳躍、攀爬、倒地），世界座標
func put(at: Vector3, y: float, pit: float, k: float) -> void:
	landed = false
	_air = false
	_free = true
	p = p.lerp(at, k)
	yaw = lerp_angle(yaw, y, k)
	pitch = _ease(pit, k) if soft else lerpf(pitch, pit, k)
	down = false
	t = 0.5
	from = p
	fy = yaw

## 腳掌的俯仰往 to 靠近，走最短的那一邊：翻滾完是轉了一整圈，等於沒轉，不要再倒著翻回來
func _ease(to: float, k: float) -> float:
	return lerpf(to + wrapf(pitch - to, -PI, PI), to, k)

func _home(root: Vector3, ry: float) -> Vector3:
	return root + Vector3(base.x * cos(ry) + base.y * sin(ry), 0, -base.x * sin(ry) + base.y * cos(ry))

## 求解並擺放。inv 是根節點的反矩陣（世界轉根空間），joint 是髖關節在根空間的位置
func solve(inv: Transform3D, joint: Vector3, ry: float, pole_k: Basis = Basis.IDENTITY) -> void:
	var sole := inv * p
	var yb := Basis(Vector3.UP, yaw - ry)
	var fb := yb * Basis(Vector3.RIGHT, pitch)
	var pv := toe if pitch > 0.0 else -toe * 0.45
	var ank := sole + yb * Vector3(0, 0, pv) + fb * Vector3(0, h, -pv)
	IK.solve(joint, ank, a, b, pole_k * (yb * pole).rotated(Vector3.UP, knee), 1.0 if pole.z > 0.0 else -1.0, 1.12)
	nu.transform = Transform3D(IK.up, joint)
	nl.transform = Transform3D(IK.lo, IK.mid)
	if nf != null:
		nf.transform = Transform3D(fb, IK.tip)
