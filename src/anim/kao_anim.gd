class_name KaoAnim
## 米諾陶斯的鐵山靠（代替翻滾）：扭腰沉身、右腳蹬出去，左腳踏進對方中門，肩背同時撞到。
## 時間、傷害、霸體都在 PlayerActor，這裡只管樣子。數值和 HeroAnim 一樣照標準體型寫，Body 會換算成他自己的手腳長度。

const U := Body.U

static func v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z) * U

static func apply(p: PlayerActor, dt: float) -> void:
	var b: Body = p.body
	var g := b.tg
	var t: float = p.t
	var style: String = p.style()
	var vn: Vector2 = p.vnow
	var spd := vn.length()
	var vel := Vector3(vn.x, 0, vn.y)
	var at: Vector3 = b.root.position
	b.tail = {"gs": 0.20, "2h": 0.17, "sp": 1.0, "half": 1.0}.get(style, 0.0)
	b.pace = lerpf(b.pace, spd, 1.0 - exp(-12.0 * dt))
	b.spin = 0.0
	var ry := b.whirl_feet(p.yaw, dt)
	var fw := Vector2(sin(ry), cos(ry))
	var acc := (vn - p.vprev) / maxf(dt, 0.004)
	p.vprev = vn
	var k8 := 1.0 - exp(-6.0 * dt)      # 塊頭大，傾斜跟得慢一點
	b.lean.x = lerpf(b.lean.x, clampf(acc.dot(fw) * 0.014, -0.24, 0.24), k8)
	b.lean.y = lerpf(b.lean.y, clampf(-p.turn * spd * 0.05, -0.32, 0.32), k8)
	var hit := PlayerActor.KAO_HIT
	var coil := smoothstep(0.0, 0.07, t) * (1.0 - smoothstep(0.08, 0.19, t))
	var turn := smoothstep(0.08, hit, t)
	turn = turn * turn
	var out := 1.0 - smoothstep(0.43, PlayerActor.KAO_T, t)
	var on := turn * out
	var snap := smoothstep(hit - 0.05, hit + 0.01, t) * (1.0 - smoothstep(hit + 0.05, hit + 0.20, t))      # 撞上的瞬間多送一截
	var fly := sin(PI * clampf((t - 0.07) / (hit - 0.07), 0.0, 1.0))
	g.hp = v(0.4 * on, -4.0 * coil - 4.9 * on + 1.6 * fly - 0.7 * snap, -2.4 * coil + 2.4 * on + 1.2 * snap)
	g.hr = IK.eul(8.0 * coil + 2.0 * on, 24.0 * coil - 70.0 * on - 6.0 * snap, -9.0 * on - 5.0 * snap)
	g.tr = IK.eul(14.0 * coil - 10.0 * on - 8.0 * snap, 20.0 * coil - 34.0 * on - 12.0 * snap, -11.0 * on - 5.0 * snap)
	g.ne = IK.eul(-6.0 * coil + 6.0 * on, -34.0 * coil + 74.0 * on, 8.0 * on)
	# 左手先收到右肩前，撞的時候往胯前沉下去；右手拖著兵器往後甩開
	g.r = v(-7.6, 0.6, 1.0).lerp(v(-11.2, 1.6, -1.6), turn).lerp(v(-8.2, -1.6, 1.4), 1.0 - out)
	g.l = v(8.0, -1.4, 1.4).lerp(v(-1.6, 5.4, 6.4), smoothstep(0.0, 0.07, t)).lerp(v(4.6, -3.0, 4.0), turn).lerp(v(8.2, -1.6, 1.4), 1.0 - out)
	g.rq = IK.aim(Vector3(-0.3, -0.1, -0.95).lerp(Vector3(-0.93, -0.22, -0.20), on), Vector3.UP)
	g.lq = IK.aim(Vector3(0.2, 0.6, 0.7).lerp(Vector3(0.1, -0.75, 0.55), on), Vector3.UP.lerp(Vector3(0, 0.5, 0.8), on))
	if p.has_shield():
		g.l = g.l.lerp(v(7.4, 1.6, 3.6), on)
		g.lq = HeroAnim._shield(Vector3(0.6, 0.1, 0.8).lerp(Vector3(0.95, 0.1, 0.2), on))
	elif style == "bow":
		g.lq = IK.aim(Vector3(0.2, 0.6, 0.7), Vector3.UP)
	var fl := v(2.8, 2.6 * fly, lerpf(1.0 + 1.4 * coil, 9.4, smoothstep(0.06, hit, t))).lerp(v(3.0, 0.0, 1.2), 1.0 - out)
	var fr := v(lerpf(-3.0, -1.2, turn), 0.9 * sin(PI * clampf((t - 0.12) / (hit - 0.08), 0.0, 1.0)), lerpf(-1.0, -7.2, smoothstep(0.05, 0.17, t))).lerp(v(-3.0, 0.0, -1.2), 1.0 - out)
	var pl := -0.30 * fly * smoothstep(0.12, 0.2, t)      # 腳跟先落地
	var pr := 0.9 * smoothstep(0.06, 0.16, t) * (1.0 - smoothstep(hit - 0.02, hit + 0.06, t))
	var yl := -0.55 * on
	var yr := -1.25 * on
	# 這時候不看人，頭慢慢轉回正面
	p.lk = p.lk.lerp(Vector2.ZERO, 1.0 - exp(-6.0 * dt))
	if p.lk.length() > 0.01:
		var tilt := (g.hr * g.tr).get_euler().x
		var w := clampf(p.lk.length() * 2.0, 0.0, 0.8)
		g.ne = Quaternion.from_euler(Vector3(p.lk.y - tilt * 0.6 * w, p.lk.x, 0)) * g.ne.slerp(Quaternion.IDENTITY, w)
	var rp: Leg = b.legs[0]
	var lp: Leg = b.legs[1]
	if t <= 0.52:
		var x := b.root.transform
		var k := 1.0 - exp(-24.0 * dt)
		rp.put(x * b.sole(fr, -1.0), ry + yr, pr, k)
		lp.put(x * b.sole(fl, 1.0), ry + yl, pl, k)
		b.apply(dt, "roll", 0.05)
		return
	if b.pace < 0.6:      # 身體還在減速時先別換相位，手才不會一下子跳到另一邊
		b.ph = 0.0 if lp.t < rp.t else 0.5
	rp.stand(dt, at, vel, ry, b.plant(Vector2(-3.0, -1.0) * U, -1.0), -0.20, lp.down or lp.t > 0.6, 0.20, 0.24)
	lp.stand(dt, at, vel, ry, b.plant(Vector2(3.0, 0.8) * U, 1.0), 0.20, rp.down or rp.t > 0.6, 0.20, 0.24)
	b.apply(dt, "rollend", 0.12)
