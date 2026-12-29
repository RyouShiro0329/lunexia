class_name HeroAnim
## 人形角色（玩家與同伴）每個狀態的姿勢。只讀 PlayerActor 的狀態，把結果寫進 Body.tg。

const U := Body.U
const RUN := 4.6
const QUICK := 1.18               ## 長腿的種族跑步的步頻是真人的幾倍：遊戲裡跑得比真人輕快一點才好看

static func v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z) * U

static func apply(p: PlayerActor, dt: float) -> void:
	var b: Body = p.body
	b.look_hands()
	if p.kao():
		KaoAnim.apply(p, dt)
		return
	var g := b.tg
	var s: String = p.state
	var t: float = p.t
	var style: String = p.style()
	var ry: float = b.root.rotation.y
	var vn: Vector2 = p.vnow
	var spd := vn.length()
	var vel := Vector3(vn.x, 0, vn.y)
	var at: Vector3 = b.root.position
	var time: float = p.world.time + p.index * 1.7
	var clip := s
	var blend := 0.13
	var feet := "stand"             # stand 站立跨步、free 由姿勢指定
	var wl := Vector2(2.4, 0.5) * U
	var wr := Vector2(-2.4, -0.7) * U
	var thr := 0.10
	var stp := 0.17
	var fl := Vector3.ZERO          # free 時的腳（根空間）
	var fr := Vector3.ZERO
	var pl := 0.0
	var pr := 0.0
	var look := false
	var toes: Array = []            # 踢技時兩隻腳的位置（左、右），欄位見 Fists.sample
	var walking := s in ["idle", "run", "block", "draw", "shot", "ready"]
	# 加減速與轉彎的傾斜
	var fw := Vector2(sin(ry), cos(ry))
	var vf := vn.dot(fw)
	var vs := vn.dot(Vector2(fw.y, -fw.x))
	var acc := (vn - p.vprev) / maxf(dt, 0.004)
	p.vprev = vn
	var k8 := 1.0 - exp(-8.0 * dt)
	b.lean.x = lerpf(b.lean.x, clampf(acc.dot(fw) * 0.011, -0.30, 0.26), k8)
	b.lean.y = lerpf(b.lean.y, clampf(-p.turn * spd * 0.055, -0.38, 0.38), k8)
	b.spin = 0.0
	b.pace = lerpf(b.pace, spd, 1.0 - exp(-14.0 * dt))
	b.haul = move_toward(b.haul, 0.5 * (smoothstep(0.55, 1.05, b.pace) + smoothstep(2.0, 3.6, b.pace)), dt * 4.5)      # 各族走路 1.1 到 1.8、跑步 4.5 以上：走路剛好停在一半
	b.tail = {"gs": 0.20, "2h": 0.17, "sp": 1.0, "half": 1.0}.get(style, 0.0) if b.fit and not s in ["iai", "heal"] else 0.0
	var art: bool = s == "atk" and LongSword.move(p, p.atk) == "" and Swings.axis(t, p.atk) < float(p.atk.get("keep", 2.45))
	b.close = move_toward(b.close, 1.0 if LongSword.on(p, b) and not art else 0.0, dt * 6.0)
	match s:
		"idle", "run", "block", "draw", "shot", "ready":
			_loco(p, b, g, style, spd, vf, vs, time, dt)
			clip = "loco_" + style
			look = true
			blend = 0.16
			if style != "none":
				wl = Vector2(2.7, -2.7) * U
				wr = Vector2(-2.5, 2.7) * U
				if p.has_shield() or style == "bow" or LongSword.on(p, b):
					wl = Vector2(2.6, 2.7) * U
					wr = Vector2(-2.7, -2.6) * U
			if s == "block":
				_block(p, g, style)
				clip = "block"
				blend = 0.07
				if spd < 0.5:
					wl = Vector2(2.9, 3.0) * U
					wr = Vector2(-3.0, -3.0) * U
			elif s == "ready":
				var a: Dictionary = Weapons.heavy_attack(p.wdef(), maxi(1, p.charge_stage))
				var f := _swing(p, g, a, 0.8, style)
				g.r += v(sin(time * 47.0), cos(time * 53.0), 0) * (0.02 if b.fit else 0.07) * (1.0 + p.charge_stage)
				g.hp.y -= 0.02 * p.charge_stage
				clip = "ready%d" % maxi(1, p.charge_stage)
				blend = 0.2
				look = false
				wl = f[0]
				wr = f[1]
			elif s == "draw" or s == "shot":
				_bow(p, b, g, p.draw_t if s == "draw" else 0.0, s == "shot", t)
				clip = "bow" if s == "draw" else "bowshot"
				blend = 0.15 if s == "draw" else 0.04
				look = false
				if spd < 0.5:
					wl = Vector2(2.0, 3.4) * U
					wr = Vector2(-2.6, -3.0) * U
		"atk":
			var a: Dictionary = p.atk
			var nm := _name(p, a)
			var k := Swings.axis(t, a)
			var f := _swing(p, g, a, k, style)
			if nm == "l3":
				b.spin = TAU * smoothstep(0.85, 1.95, k)
			elif a.has("spin"):      # 整個人跟著轉幾圈
				b.spin = TAU * a.spin * smoothstep(0.8, 2.1, k)
			var hold: float = a.get("keep", 2.45)      # 大招斬完停在那個姿勢久一點
			if k > hold and not nm in ["bash", "edge", "poke", "scoop"]:      # 收招時融回備戰姿勢
				var r := Pose.new()
				_loco(p, b, r, style, spd, vf, vs, time, 0.0)
				if b.fit:
					b.settle(g, r, smoothstep(hold, maxf(3.0, hold + 0.1), k))
					if style == "2h" and LongSword.on(p, b):      # 兩隻手從頭到尾都在握把上
						g.l = g.r + Basis(g.rq) * Vector3(0, 0, -4.2 * U)
				else:
					g.mix(r, smoothstep(hold, maxf(3.0, hold + 0.1), k))
			else:
				b._sk = 0.0
			if a.get("low", false):      # 壓低身子砍腿
				g.hp.y -= 2.2 * U
				g.r.y -= 2.4 * U
				g.l.y -= 2.4 * U
			if style == "dg":      # 短劍動作幅度小
				g.hp *= 0.8
			clip = "atk%d" % p.combo_n
			blend = minf(0.12, a.a0 * 0.75)
			wl = f[0]
			wr = f[1]
			thr = 0.07
			stp = 0.11
			if nm in ["hoist", "cleave"] and p.y - Land.height(p.pos.x, p.pos.y) > 0.10:      # 離地了：左膝提起、右腳拖在後面，往下劈時兩腳往前伸
				var dn := smoothstep(1.0, 1.7, k) if nm == "cleave" else 0.0
				feet = "free"
				fl = v(3.0, lerpf(3.6, 0.8, dn), lerpf(3.0, 5.4, dn))
				fr = v(-3.0, lerpf(1.6, 1.4, dn), lerpf(-4.6, -2.0, dn))
				pl = lerpf(0.5, -0.2, dn)
				pr = lerpf(1.0, 0.6, dn)
			if f.size() > 2:      # 踢技：離地的那隻腳由姿勢決定
				toes = [f[2], f[3]]
			if k >= 1.95 and not p.stomp:
				p.stomp = true
				b.sqv -= 1.5 if a.get("heavy", false) else 0.7
		"roll":
			var u := clampf(t / PlayerActor.ROLL_T, 0.0, 1.0)
			feet = "free"
			blend = 0.06
			clip = "roll"
			var e := smoothstep(0.02, 0.86, u)
			var tuck := smoothstep(0.0, 0.22, u) * (1.0 - smoothstep(0.72, 1.0, u))
			g.hr = Quaternion(Vector3.RIGHT, e * TAU)
			g.hp = Vector3(0, -0.13 * tuck + 0.30 * sin(PI * clampf(u / 0.9, 0.0, 1.0)), 0.02)
			if b.fit:      # 個子高的人不騰空：肩膀著地、背滾過去、再坐起來，骨盆離地多高照滾到哪裡決定
				g.hp.y = (_roll_y(e) * b._hy - b._hy) / b.lr
			g.tr = IK.eul(52 * tuck, 0, 0)
			g.ne = IK.eul(34 * tuck, 0, 0)
			g.r = v(-4.6, -1.0, 6.4).lerp(v(-7, -1, 2), 1.0 - tuck)
			g.l = v(4.6, -1.0, 6.4).lerp(v(7, -1, 2), 1.0 - tuck)
			g.rq = IK.aim(Vector3(-0.3, -0.1, -0.95), Vector3.UP)
			b.frame(g)
			fl = b.tuck(v(2.3, lerpf(-9.6, -5.4, tuck), lerpf(1.0, 4.6, tuck)))
			fr = b.tuck(v(-2.3, lerpf(-9.6, -6.2, tuck), lerpf(-1.0, 3.6, tuck)))
			pl = e * TAU
			pr = e * TAU
			if u > 0.82:
				feet = "stand"
				g.hr = IK.eul(14 * (1.0 - u) / 0.18, 0, 0)
				clip = "rollend"
		"air":
			var up := clampf(p.vy / 6.0, -1.0, 1.0)
			var rise := smoothstep(-0.35, 0.5, up)
			g.hp = v(0, 0.4, 0)
			g.hr = IK.eul(lerpf(2, 10, rise) + 6.0 * clampf(spd / RUN, 0, 1), 0, 0)
			g.tr = IK.eul(lerpf(12, -4, rise), 0, 0)
			g.ne = IK.eul(lerpf(16, -10, rise), 0, 0)
			g.r = v(lerpf(-9.4, -7.8, rise), lerpf(5.0, 1.0, rise), lerpf(2.0, 3.0, rise))
			g.l = v(lerpf(9.4, 7.4, rise), lerpf(5.6, 3.6, rise), lerpf(1.0, 4.0, rise))
			g.rq = IK.aim(Vector3(-0.45, 0.25, -0.85), Vector3.UP)
			g.lq = IK.aim(Vector3(0.3, 0.5, 0.8), Vector3.UP)
			if LongSword.on(p, b):      # 跳起來劍還是靠在右肩
				LongSword.hold(g, style == "2h", 1.0, 0.0, 0.0)
				if style == "1h":
					LongSword.shield(g, 0.25)
			elif b.fit and Body.front and style in ["1h", "2h"]:      # 劍留在胸前，兩手握的不放開
				g.r = v(-2.0 if style == "2h" else -5.4, lerpf(2.6, 1.4, rise), 7.0)
				g.rq = IK.aim(Vector3(-0.2 if style == "2h" else 0.0, lerpf(0.9, 0.75, rise), 0.5), Vector3(0, 0.5, -0.8))
				if style == "2h":
					g.l = g.r + Basis(g.rq) * Vector3(0, 0, -4.2 * U)
			elif b.fit and style in ["1h", "2h", "dg"]:      # 手臂往旁邊張開、刀順著手臂往外：原地跳偏前面，跑著跳偏後面
				var ahead := lerpf(0.55, -0.55, b.haul)
				g.r = b.hang(0, Vector3(-0.62, lerpf(-0.45, -0.80, rise), ahead * 0.7))
				g.rq = IK.aim(Vector3(-0.80, lerpf(0.05, -0.45, rise), ahead), Vector3.UP)
			feet = "free"
			fl = v(2.3, lerpf(0.6, 4.2, rise), lerpf(-1.2, 3.4, rise))
			fr = v(-2.4, lerpf(1.6, 0.2, rise), lerpf(1.8, -3.4, rise))
			pl = lerpf(0.5, 0.35, rise)
			pr = lerpf(0.3, 0.9, rise)
			clip = "air"
			blend = 0.1
		"climb", "mantle":
			if b.fit:
				_climb_tall(p, b, g, t)
			else:
				_climb(p, b, g, t)
			feet = "free"
			var c: float = p.cph
			if s == "climb":
				fl = v(3.0, 3.6 + 2.6 * sin(c), 5.4)
				fr = v(-3.0, 3.6 - 2.6 * sin(c), 5.4)
				pl = -0.5
				pr = -0.5
				blend = 0.14
			else:
				var u := clampf(t / PlayerActor.MANTLE_T, 0.0, 1.0)
				fl = v(2.4, lerpf(2.0, 0.2, u) + 7.0 * sin(PI * clampf(u * 1.4, 0, 1)), lerpf(4.0, 1.0, u))
				fr = v(-2.4, lerpf(0.0, 0.2, u) + 6.0 * sin(PI * clampf(u * 1.4 - 0.4, 0, 1)), lerpf(3.0, -1.0, u))
				blend = 0.1
		"hurt":
			var u := sin(clampf(t / 0.4, 0.0, 1.0) * PI)
			_loco(p, b, g, style, 0.0, 0.0, 0.0, time, dt)
			g.hp += v(0, -1.6 * u, -1.8 * u)
			g.tr = g.tr * IK.eul(-16 * u, 10 * u, 6 * u)
			g.ne = IK.eul(-14 * u, -12 * u, 0)
			g.r += v(-2.5, 1.5, -2.0) * u
			g.l += v(3.0, 3.0, -1.5) * u
			b.shut = maxf(b.shut, 0.05) if t < 0.3 else b.shut
			wl = Vector2(2.9, 1.0) * U
			wr = Vector2(-2.7, -3.6) * U
			clip = "hurt"
			blend = 0.05
		"down", "dead":
			var fly := smoothstep(0.0, 0.26, t)
			var up := smoothstep(0.70, 1.05, t) if s == "down" else 0.0
			var arc := sin(PI * clampf(t / 0.3, 0.0, 1.0))
			var lie := fly * (1.0 - up)
			g.hr = IK.eul(-84 * lie, 0, 6 * lie)
			g.hp = Vector3(0, -0.345 * lie + 0.20 * arc - 0.12 * sin(PI * up), -0.10 * lie)
			g.tr = IK.eul(lerpf(10, -6, fly) + 30 * sin(PI * up), 4, 0)
			g.ne = IK.eul(-6 * lie + 10 * sin(PI * up), 14 * lie, 0)
			g.r = v(-8.4, 3.6 * lie, 2.0).lerp(v(-6.4, -0.8, 3.0), up)
			g.l = v(8.8, 4.6 * lie, 1.2).lerp(v(6.4, -0.8, 3.0), up)
			g.rq = IK.aim(Vector3(-0.9, 0.1, 0.4), Vector3(0, 0, 1))
			b.shut = maxf(b.shut, 0.05) if t < 0.65 or s == "dead" else b.shut
			feet = "free" if up < 0.35 else "stand"
			fl = v(3.0, 1.2 + 5.0 * arc, lerpf(1.0, 9.6, fly))
			fr = v(-2.6, 0.6 + 3.0 * arc + 4.0 * lie * (1.0 if s == "down" else 0.0), lerpf(-1.0, 6.4, fly))
			pl = -0.7 * lie
			pr = -0.4 * lie
			clip = s + ("up" if up > 0.0 else "")
			blend = 0.09
		"iai":
			if p.iai_p == 0:
				_iai_stance(p, b, g, p.iai_c, time)
				wl = Vector2(3.4, -5.4) * U
				wr = Vector2(-2.6, 4.8) * U
				clip = "iai"
				blend = 0.16
			else:
				_iai_noto(p, b, g, t, time)
				wl = Vector2(2.8, 4.6) * U
				wr = Vector2(-2.8, -4.4) * U
				clip = "iai_out" if t < 0.40 else "iai_in"
				blend = 0.01 if t < 0.40 else 0.20
		"heal":      # 舉起獸角仰頭喝，腳下還能慢慢走。拿弓的左手沒空，改用右手
			_loco(p, b, g, style, spd, vf, vs, time, dt)
			var u := smoothstep(0.0, 0.30, t) * (1.0 - smoothstep(0.86, 1.0, t))
			var tip := smoothstep(0.25, 0.80, t)
			var lip := v(0.8, 8.4 + 1.2 * tip, 6.6)
			var way := IK.aim(Vector3(-0.10, -0.10 - 0.50 * tip, -0.90), Vector3.UP)
			g.ne *= IK.eul(-(6.0 + 20.0 * tip) * u, 0, 0)
			var cup := lip * Vector3(-1.0 if style == "bow" else 1.0, 1, 1)
			if b.fit:
				cup = b.sip(g, way, 0.13)
			if style == "bow":
				g.r = g.r.lerp(cup, u)
				g.rq = g.rq.slerp(way, u)
				g.rp = g.rp.lerp(Vector3(-1.0, -0.4, 0.0), u)
			else:
				g.l = g.l.lerp(cup, u)
				g.lq = g.lq.slerp(way, u)
				g.lp = g.lp.lerp(Vector3(1.0, -0.4, 0.0), u)
			walking = true
			clip = "heal"
			blend = 0.12
		"tend":      # 蹲下，左手壓著傷口，右手纏
			var u := sin(t * 11.0)
			g.hp = v(0, -4.6, -0.4)
			g.hr = IK.eul(6, -6, 0)
			g.tr = IK.eul(20, 8, 0)
			g.ne = IK.eul(20, 14, 0)
			g.l = v(3.4, 1.6, 7.6)
			g.r = v(1.6 + 1.6 * u, 2.6 + 1.4 * cos(t * 11.0), 8.2)
			g.rq = IK.aim(Vector3(-0.4, -0.6, 0.6), Vector3.UP)
			wl = Vector2(2.6, 4.6) * U
			wr = Vector2(-2.6, -4.2) * U
			clip = "tend"
			blend = 0.18
		"carve":      # 蹲低，左手按住屍體，右手的小刀來回割
			var u := sin(t * 8.0)
			g.hp = v(0, -5.4, -1.2)
			g.hr = IK.eul(10, -8, 0)
			g.tr = IK.eul(38, 10, 0)
			g.ne = IK.eul(16, 4, 0)
			g.l = v(3.0, -2.2, 9.4)
			g.r = v(-1.2 + 1.8 * u, -2.6 + 0.6 * cos(t * 16.0), 9.6)
			g.rq = IK.aim(Vector3(0.7, -0.5, 0.5), Vector3.UP)
			wl = Vector2(2.6, 5.0) * U
			wr = Vector2(-2.6, -4.6) * U
			clip = "carve"
			blend = 0.18
			look = false
		"art":      # 招式自己擺的姿勢（ArtPoses）
			var o: Dictionary = p.call("art_pose", b, g, style, vf, vs, time, dt)
			clip = o.clip
			blend = o.blend
			wl = o.wl
			wr = o.wr
			walking = o.get("cycle", false)
			if o.has("fl"):
				feet = "free"
				fl = o.fl
				fr = o.fr
				pl = o.get("pl", 0.0)
				pr = o.get("pr", 0.0)
	if b.fit:
		ry = b.whirl_feet(p.yaw, dt)
		var long: float = 0.0 if not p.armed or style in ["bow", "fs", "rl"] or s in ["iai", "roll", "climb", "mantle"] else float(p.BLADE_LEN.get(p.weapon_id(), 1.0)) * b.gear / b.k
		b.blade = [long, 0.0 if p.has_shield() else long]
		b.butt = {"sp": 0.54 - b.haft, "gs": 0.27}.get(style, 0.0) * b.gear / b.k if long > 0.0 else 0.0
		b.strap = p.has_shield() and p.armed
	# 看向目標：頭轉過去，身體不動
	var lk := Vector2.ZERO
	if look and p.look_at != Vector3.ZERO:
		var d: Vector3 = p.look_at - (at + Vector3(0, 1.45 * b.k if b.fit else 1.1, 0))
		var h := Vector2(d.x, d.z)
		if h.length() > 0.5:
			var body_yaw := (g.hr * g.tr).get_euler().y
			lk.x = clampf(angle_difference(ry + body_yaw, atan2(h.x, h.y)), -1.15, 1.15)
			lk.y = clampf(-atan2(d.y, h.length()), -0.5, 0.45)
	p.lk = p.lk.lerp(lk, 1.0 - exp(-9.0 * dt))
	if p.lk.length() > 0.01:
		g.ne = Quaternion.from_euler(Vector3(p.lk.y, p.lk.x, 0)) * g.ne.slerp(Quaternion.IDENTITY, clampf(p.lk.length() * 2.0, 0.0, 0.8))
	# 腳
	var rp: Leg = b.legs[0]
	var lp: Leg = b.legs[1]
	if b.fit:      # 腿長的種族：站位與抬腳照自己的腿長換算
		wl = b.plant(wl, 1.0)
		wr = b.plant(wr, -1.0)
		if s in ["climb", "mantle"]:
			fl.z *= 0.62
			fr.z *= 0.62
		fl = b.sole(fl, 1.0)
		fr = b.sole(fr, -1.0)
		thr *= 1.7
		stp *= 1.25
	if b.fit:      # 人在移動時腳先跟著人走，不然掉下來時兩隻腳會落後身體二三十公分
		var go := b.root.position - b.was_at
		b.was_at = b.root.position
		if feet == "free" and go.length() < 1.0:
			rp.p += go
			lp.p += go
	if feet == "free":
		var x := b.root.transform
		var k := 1.0 - exp(-26.0 * dt)
		rp.put(x * fr, ry, pr, k)
		lp.put(x * fl, ry, pl, k)
	elif spd > 0.55 and walking:
		var f := 1.22 + 0.30 * spd
		var beta := lerpf(0.62, 0.38, clampf((spd - 1.4) / 2.6, 0.0, 1.0))
		var h := lerpf(0.05, 0.13, clampf(spd / RUN, 0.0, 1.0))
		var kick := clampf(spd / RUN, 0.25, 1.0)
		var wide := lerpf(2.2, 1.5, kick) * U
		var w := Strides.gait(b.pace)
		if b.fit:      # 腿長的人步子大、步頻慢，腳的路線照真人
			f = w[0] * lerpf(1.0, QUICK, smoothstep(1.5, 3.5, b.pace))
			wide = lerpf(0.09, 0.055, kick) * b.k * maxf(1.0, b.xr)
		b.ph = fposmod(b.ph + f * dt, 1.0)
		for l in b.legs:
			l.base = Vector2(signf(l.s.x) * wide, 0.0)
			if b.fit:
				var sf := clampf(absf(vs) / maxf(spd, 0.1), 0.0, 1.0)      # 橫著走時左腳在前、右腳在後，兩條腿才不會相碰
				l.base += Vector2(0.035, 0.085) * signf(l.s.x) * sf * b.k
				l.stride(dt, b.ph, w[1], 1.0 / f, at, vel, ry, (l.a + l.b) * b.k, w[2])
			else:
				l.cycle(dt, b.ph, beta, 1.0 / f, at, vel, ry, h, kick)
			if l.landed:
				b.sqv -= (0.12 if b.fit else 0.28) * kick
				p.on_step(l.p)
	else:
		if not b.fit or b.pace < 0.6:      # 身體還在減速時先別換相位，手才不會一下子跳到另一邊
			b.ph = 0.0 if lp.t < rp.t else 0.5
			if LongSword.on(p, b) and spd < 0.05:      # 起步先提後面那隻腳
				b.ph = 0.0 if Vector2(lp.p.x - rp.p.x, lp.p.z - rp.p.z).dot(Vector2(sin(ry), cos(ry))) > 0.0 else 0.5
		if toes.is_empty():
			rp.stand(dt, at, vel, ry, wr, -0.16, lp.down or lp.t > 0.6, thr, stp)
			lp.stand(dt, at, vel, ry, wl, 0.16, rp.down or rp.t > 0.6, thr, stp)
			if absf(b.whirl) > 0.02:
				_pivot(b, ry, dt)
		else:
			var x := b.root.transform
			var k := 1.0 - exp(-34.0 * dt)
			for i in 2:
				var q: Vector4 = toes[1 - i]
				b.legs[i].put(x * b.sole(Vector3(q.x, q.y, q.z), -1.0 if i == 0 else 1.0), ry if b.fit else ry + b.spin, q.w, k)
	b.apply(dt, clip, blend)

## 原地轉圈：往左轉時左腳掌當軸，右腳提在身後跟著甩過去；往右轉時相反
static func _pivot(b: Body, ry: float, dt: float) -> void:
	var x := b.root.transform
	var w := absf(b.whirl)
	var on := 1 if b.whirl > 0.0 else 0
	for i in 2:
		var sg := -1.0 if i == 0 else 1.0
		var at := v(1.0 * sg, 0.0, 0.8) if i == on else v(2.4 * sg, 1.5, -2.6)
		b.legs[i].put(x * b.sole(at, sg), ry + 0.12 * sg, 0.5 if i == on else 0.85, w * (1.0 - exp(-30.0 * dt)))

## 翻滾到第 e 圈時骨盆離地多高（站著是 1）
static func _roll_y(e: float) -> float:
	const Y: Array[float] = [1.0, 0.78, 0.62, 0.55, 0.42, 0.28, 0.26, 0.38, 0.76]      # 每八分之一圈
	var a := clampf(e, 0.0, 1.0) * 8.0
	var i := mini(int(a), 7)
	return lerpf(Y[i], Y[i + 1], a - i)

## 揮砍與拳腳共用：把動作 a 在 k 的姿勢寫進 g。回傳兩腳站位 [左, 右]，踢技另外多兩格腳的位置
static func _swing(p: PlayerActor, g: Pose, a: Dictionary, k: float, style: String) -> Array:
	var nm := _name(p, a)
	var f: Array
	var free := Fists.has(nm)
	if free:
		f = Fists.sample(nm, k, g)
		if style != "fs":      # 手上拿著武器時踢人：武器橫在身側
			g.rq = IK.aim(Vector3(0.18, 0.60, 0.78), Vector3.UP)
			g.lq = IK.aim(Vector3(-0.18, 0.60, 0.78), Vector3.UP)
	else:
		f = Swings.sample(nm, k, g)
		if Feel.on and nm in Swings.CUTS:
			f = _drive(nm, k, g, f)
		if nm in Swings.CUTS and not a.get("blunt", false):
			g.rq = _edge_on(p, g.rq)
		if nm == "bash":
			_bash(g, k)
		elif nm == "edge":
			_edge(g, k)
		elif nm == "scoop":
			_scoop(g, k)
		elif nm == "poke":      # 人躲在盾後面，劍從盾的上緣送出去
			g.l = v(2.2, 3.8, 8.8)
			g.lq = _shield(Vector3(0.10, 0.08, 1))
			g.lp = Vector3(0.8, -0.5, -0.4)
		else:
			_left(g, style, p)
			if p.has_shield() and LongSword.KEYS.has(nm):
				LongSword.cover(g, nm, k)
	if a.get("left", false):
		Swings.mirror(g)
		if free:
			f = [Vector4(-f[1].x, f[1].y, f[1].z, f[1].w), Vector4(-f[0].x, f[0].y, f[0].z, f[0].w)]
		else:
			f = [Vector2(-f[1].x, f[1].y), Vector2(-f[0].x, f[0].y)]
	if free:
		var l: Array = [Vector2(f[0].x, f[0].z), Vector2(f[1].x, f[1].z)]
		return l + f if nm in Fists.KICKS and k < 2.7 else l
	return f

## 真人揮砍是腳先踩、髖先轉，肩膀跟上，手和刀最後才到（一節帶一節）。身體走在刀的前面，砍到底刀才追上來
static func _drive(nm: String, k: float, g: Pose, f: Array) -> Array:
	var ahead := 0.24 * smoothstep(0.55, 0.95, k) * (1.0 - smoothstep(1.6, 2.3, k))
	if ahead < 0.01:
		return f
	var b := Pose.new()
	var step: Array = Swings.sample(nm, k + ahead, b)
	g.hr = b.hr
	g.hp = b.hp
	g.tr = g.tr.slerp(b.tr, 0.6)
	return step

## 直劍在手裡轉四分之一圈，刃口朝著揮的方向；其他武器不變
static func _edge_on(p: PlayerActor, q: Quaternion) -> Quaternion:
	return q * Swings.edge(p.weapon_id() == "greatsword") if p.flat_blade() else q

static func _name(p: PlayerActor, a: Dictionary) -> String:
	var nm := LongSword.move(p, a)
	if nm != "":
		return nm
	nm = a.get("anim", "l1")
	if Feel.on and nm == "l3":      # 原本整個人轉一圈。真的劍術不會在對手面前背過身去：打刀改成從頭頂直劈（真向），短劍改成斜斬
		return "hv" if p.style() == "2h" or p.weapon_id() == "dao" else "l1"
	return nm

## 走、跑、站立（含備戰）的上半身與骨盆
static func _loco(p: PlayerActor, b: Body, g: Pose, style: String, spd: float, vf: float, vs: float, time: float, _dt: float) -> void:
	if b.fit:
		spd = b.pace
	var m := clampf(spd / RUN, 0.0, 1.0)
	var mv := smoothstep(0.12, 0.6, m)
	var fi := b.ph * TAU
	var c := cos(fi)
	var beta: float = Strides.gait(spd)[1] if b.fit else lerpf(0.62, 0.38, clampf((spd - 1.4) / 2.6, 0.0, 1.0))
	var sw := 1.0      # 手前後擺的幅度
	var br := sin(time * 1.8)
	var back := -1.0 if vf < -0.3 else 1.0
	# 骨盆
	var bob := -lerpf(0.012, 0.034, m) * cos(2.0 * (fi - PI * beta)) * mv
	if b.fit:      # 位移會照腿長放大，腿長的人起伏反而要小
		bob = bob * 0.55 - 0.022 * smoothstep(0.2, 1.0, spd)
		sw = 1.7
	g.hp = Vector3(sin(time * 0.6) * 0.010 * (1.0 - mv) + 0.012 * sin(fi - PI * beta) * mv, bob - 0.045 * mv + br * 0.0035 * (1.0 - mv), 0.0)
	var pitch := lerpf(1.5 + br, 9.0 * back, mv) + rad_to_deg(b.lean.x)
	g.hr = IK.eul(pitch, -15.0 * m * c * mv, 3.0 * sin(fi) * m + rad_to_deg(b.lean.y) * 0.7)
	g.tr = IK.eul(lerpf(2.0 + 1.6 * br, 7.0, mv), 24.0 * m * c * mv, rad_to_deg(b.lean.y) * 0.3)
	g.ne = IK.eul(-lerpf(1.0, 13.0, mv) - rad_to_deg(b.lean.x) * 0.6, -9.0 * m * c * mv + (1.0 - mv) * 16.0 * sin(time * 0.37) * sin(time * 0.23), -rad_to_deg(b.lean.y) * 0.6)
	var out := lerpf(0.55, 0.22, mv) if b.fit else 0.55      # 手臂長的人跑步時手肘往後收，不要往兩邊張開
	g.rp = Vector3(-out, -0.1, -1.0)
	g.lp = Vector3(out, -0.1, -1.0)
	g.rq = IK.aim(Vector3(0.1, -0.2, 0.97), Vector3.UP)
	g.lq = g.rq
	# 空手：跑步時手肘彎、前後擺；站著時垂在身側
	var kr := (c + 1.0) * 0.5
	var arc := 2.2 * (1.0 - c * c)
	var run_r := v(lerpf(-8.0, -4.4, kr), lerpf(-0.8, 1.8, kr) - arc, lerpf(-4.8, 7.0, kr))
	var run_l := v(lerpf(4.4, 8.0, kr), lerpf(1.8, -0.8, kr) - arc, lerpf(7.0, -4.8, kr))
	var idle_r := v(-7.4 - 0.1 * br, -2.3 + 0.12 * br, 1.2)
	var idle_l := v(7.4 + 0.1 * br, -2.3 + 0.12 * br, 1.2)
	if p.holster_side == "hip" and style == "none":
		idle_l = v(6.6, -1.0 + 0.1 * br, 4.6)       # 左手扶著刀鞘
		run_l = run_l.lerp(v(6.8, -0.6, 2.2), 0.45)
	g.r = idle_r.lerp(run_r, mv)
	g.l = idle_l.lerp(run_l, mv)
	match style:
		"2h":
			var r0 := v(-0.4, 1.7 + 0.15 * br, 7.3)
			var d0 := Vector3(0.05, 0.50, 0.86)
			var r1 := v(-8.0, -0.9 + 0.4 * c, -1.0 + 1.0 * c * sw)
			g.r = r0.lerp(r1, mv)
			g.rq = IK.aim(d0, Vector3.UP).slerp(IK.aim(Vector3(-0.30, -0.06 + 0.05 * c, -0.95), Vector3.UP), mv)
			var off := mv      # 左手放開柄尾多少
			if b.fit and Body.front:      # 兩手都不離開刀柄
				g.r = r0.lerp(_breast(-1.0, 2.0, c, bob), b.haul)
				g.rq = _slant(b, d0, -0.25)
				off = 0.0
			elif b.fit:
				g.r = _haul(b, -1.0, r0, c)
				g.rq = _carry(b, -1.0, d0)
				off = smoothstep(0.0, 0.5, b.haul)
			if off < 0.99:
				var on := g.r + (Basis(g.rq) * Vector3(0, 0, -1)) * 4.2 * U
				g.l = on.lerp(g.l, off)
			g.tr = g.tr * IK.eul(0, -10 * (1.0 - mv), 0)
			g.ne = IK.eul(0, 10 * (1.0 - mv), 0) * g.ne
			g.hp.y -= 0.045 * (1.0 - mv)
		"gs":
			var bounce := 0.5 * c * mv
			g.r = v(-6.6, 3.2 + 0.15 * br + bounce, 4.0)
			g.rq = IK.aim(Vector3(-0.24, 0.62 + 0.02 * bounce, -0.75), Vector3(0.1, -0.7, -0.6))
			g.l = (g.r + (Basis(g.rq) * Vector3(0, 0, -1)) * 6.0 * U).lerp(g.l, mv * 0.85)
			g.hp.y -= 0.04 * (1.0 - mv)
		"sp":      # 長槍：後手在腰側，前手順著槍桿往前
			g.r = v(-5.4, -0.4 + 0.15 * br, 0.2).lerp(v(-6.4, -0.6, 0.2 + 1.0 * c * sw), mv)
			g.rq = IK.aim(Vector3(0.26, 0.20, 0.94), Vector3.UP).slerp(IK.aim(Vector3(0.14, 0.34, 0.93), Vector3.UP), mv)
			_shaft(g)
			g.hp.y -= 0.04 * (1.0 - mv)
			g.tr = g.tr * IK.eul(0, -12 * (1.0 - mv), 0)
		"1h", "dg":
			var low := style == "dg"
			g.r = v(-6.0, 0.6 + 0.15 * br, 5.8).lerp(v(-7.8, -0.6, 0.6 + 2.4 * c * sw), mv)
			g.rq = IK.aim(Vector3(0.22, 0.50, 0.84), Vector3.UP).slerp(IK.aim(Vector3(-0.12, 0.12, 0.98 if low else -0.98), Vector3.UP), mv)
			if b.fit and not low and Body.front:
				g.r = v(-6.0, 0.6 + 0.15 * br, 5.8).lerp(_breast(-1.0, 5.0, c, bob), b.haul)
				g.rq = _slant(b, Vector3(0.22, 0.50, 0.84), -0.08 if p.dual() else 0.08)
			elif b.fit and not low:
				g.r = _haul(b, -1.0, v(-6.0, 0.6 + 0.15 * br, 5.8), c)
				g.rq = _carry(b, -1.0, Vector3(0.22, 0.50, 0.84))
			if low:
				g.l = v(5.6, 1.4 + 0.15 * br, 6.0).lerp(v(7.6, 0.2, 0.6 - 2.4 * c * sw), mv)
				g.lq = IK.aim(Vector3(-0.3, 0.42, 0.86), Vector3.UP)
				g.hp.y -= 0.06 * (1.0 - mv)
				g.hr = g.hr * IK.eul(8 * (1.0 - mv), 0, 0)
			elif p.dual():
				_other(g, br, c, mv, b, bob)
			elif not p.has_shield():
				g.l = v(7.0, 0.4, 2.6).lerp(g.l, mv)
			g.hp.y -= 0.03 * (1.0 - mv)
		"fs":      # 拳：左肩朝前，兩拳護在臉前
			var hop := 0.25 * sin(time * 5.2) * (1.0 - mv)
			g.r = v(-3.6, 6.0 + hop, 5.0).lerp(run_r, mv)
			g.l = v(3.0, 7.2 + hop, 7.6).lerp(run_l, mv)
			g.rp = Vector3(-0.45, -1.0, -0.2).lerp(g.rp, mv)
			g.lp = Vector3(0.45, -1.0, -0.2).lerp(g.lp, mv)
			g.hp.y += (0.3 * absf(sin(time * 2.6)) - 1.3) * U * (1.0 - mv)
			g.hr = g.hr * IK.eul(4 * (1.0 - mv), -18 * (1.0 - mv), 0)
			g.tr = g.tr * IK.eul(6 * (1.0 - mv), -12 * (1.0 - mv), 0)
			g.ne = IK.eul(-6 * (1.0 - mv), 28 * (1.0 - mv), 0) * g.ne
		"st":      # 法杖：站著時拄在身側，跑的時候斜提著
			g.r = v(-7.4, 1.4 + 0.12 * br, 4.6).lerp(v(-7.8, -0.4, 0.8 + 2.0 * c * sw), mv)
			g.rq = IK.aim(Vector3(0.10, 0.97, 0.20), Vector3(0, -0.2, 0.97)).slerp(IK.aim(Vector3(0.10, 0.50, 0.86), Vector3.UP), mv)
			if p.dual():
				_other(g, br, c, mv, b, bob)
			elif not p.has_shield():
				g.l = v(6.6, 0.2 + 0.1 * br, 3.0).lerp(g.l, mv)
			g.hp.y -= 0.01 * (1.0 - mv)
		"rl":      # 魔導具：右手空著，半舉在腰前引著它；左手垂著或拿副手
			g.r = v(-5.2, 1.6 + 0.35 * br, 5.6 + 0.3 * sin(time * 0.9)).lerp(v(-7.6, 0.2, 1.6 + 3.0 * c * sw), mv)
			g.rq = IK.aim(Vector3(0.20, 0.35, 0.92), Vector3(0.1, 0.92, -0.35)).slerp(IK.aim(Vector3(0.10, 0.10, 0.98), Vector3.UP), mv)
			if p.dual():
				_other(g, br, c, mv, b, bob)
		"bow":
			g.l = v(6.8, -0.6, 3.6).lerp(v(7.4, -0.4, 1.0 - 2.0 * c * sw), mv)
			g.lq = IK.aim(Vector3(-0.35, 0.72, 0.60), Vector3(0, 0.5, -0.8))
	if LongSword.on(p, b):
		var two := style == "2h"
		LongSword.hold(g, two, b.haul, br, bob)
		if not two:
			LongSword.shield(g, 0.25 * b.haul)
		var st := 1.0 - mv      # 站著：左腳在前，左肩朝著對手
		g.hr = IK.eul(pitch, -12.0 * st - 17.0 * m * c * mv, 3.0 * sin(fi) * m + rad_to_deg(b.lean.y) * 0.7)
		# 兩手都拿著東西就不能前後擺，肩膀和骨盆會轉得比空手多，而且比較接近一起轉（Arellano 與 Kram 2014、Seay 等 2011）
		g.tr = IK.eul(lerpf(3.0 + 1.6 * br, 7.0, mv), -14.0 * st + 30.0 * m * cos(fi - 0.35) * mv, rad_to_deg(b.lean.y) * 0.3)
		g.ne = IK.eul(-lerpf(2.0, 13.0, mv) - rad_to_deg(b.lean.x) * 0.6, 25.0 * st - 12.0 * m * c * mv, -rad_to_deg(b.lean.y) * 0.6)
		if two:
			g.lp = Vector3(0.9, -0.5, -0.2)
	elif p.has_shield() and style != "none":
		g.l = v(5.4, 1.9, 6.6).lerp(v(7.2, 0.8, 2.8 - 1.4 * c * sw), mv)
		g.lq = _shield(Vector3(0.45, 0.05, 1.0).lerp(Vector3(1.0, 0.1, 0.4), mv))
		g.lp = Vector3(0.9, -0.2, -0.6)
	# 收刀、拔刀：右手伸向刀柄
	if p.sheath_t > 0.0:
		var w := sin(PI * clampf(p.sheath_t / PlayerActor.SHEATH_T, 0.0, 1.0))
		var to := v(4.4, 0.2, 5.8) if p.holster_side == "hip" else v(-6.4, 9.4, -2.0)
		g.r = g.r.lerp(to, w)
		g.rp = Vector3(-0.8, 0.2, -0.4)
	if mv > 0.0:
		g.hr = g.hr * IK.eul(0, 0, -clampf(vs * 2.0, -8.0, 8.0) * mv)

## 單手拿的武器從備戰（a，朝前）到跑步（拖在身後），照 b.haul 走。side 是哪一邊的手（右手 -1）。
## 走路的時候垂在身側斜前方，跑起來從外側轉到後面：直接從前面轉到後面會橫著穿過胸口和盾，從下面轉會插進地裡。
## 刀要順著手臂出去（_haul）；手在腰前、刀卻朝後，手腕要折一百五十度，看起來就像反手拿。
static func _carry(b: Body, side: float, a: Vector3) -> Quaternion:
	var t := smoothstep(0.5, 1.0, b.haul)
	var turn := lerpf(0.34, 2.72, t)
	var to := IK.aim(Vector3(sin(turn) * side, lerpf(-0.50, -0.80, t), cos(turn)), Vector3.UP)
	return IK.aim(a, Vector3.UP).slerp(to, smoothstep(0.0, 0.5, b.haul)) if b.haul < 0.5 else to

## 拿著刀的那隻手：備戰的位置 r → 走路時垂在身側 → 跑步時往側後方垂著，幾乎伸直。
## 只跟著步子輕輕晃，重的東西不會像空手那樣大幅擺動
static func _haul(b: Body, side: float, r: Vector3, c: float) -> Vector3:
	var i := 0 if side < 0.0 else 1
	var low := b.hang(i, Vector3(0.34 * side, -0.92, 0.20 - 0.09 * c * side))
	if b.haul < 0.5:
		var t := smoothstep(0.0, 0.5, b.haul)
		return r.lerp(low, t) + v(2.6 * side, 0.0, 2.2) * sin(PI * t)      # 從大腿外側繞過去，直直走會穿過腰
	return low.lerp(b.hang(i, Vector3(0.26 * side, -0.88, -0.40 - 0.07 * c * side)), smoothstep(0.5, 1.0, b.haul))

## 持在胸前跑：手在胸口前面（離中線 out 格），跟著步子微微起伏，不前後擺
static func _breast(side: float, out: float, c: float, bob: float) -> Vector3:
	return v(out * side + 0.45 * c, 2.5, 6.8) - Vector3(0, bob * 0.6, 0)

## 持在胸前跑：劍尖斜向前上方，across 是往左（正）往右（負）斜多少
static func _slant(b: Body, a: Vector3, across: float) -> Quaternion:
	return IK.aim(a, Vector3.UP).slerp(IK.aim(Vector3(across, 0.88, 0.38), Vector3(0, 0.5, -0.8)), b.haul)

## 左手也拿著武器時的備戰姿勢
static func _other(g: Pose, br: float, c: float, mv: float, b: Body, bob: float) -> void:
	var r := v(6.4, 0.2 + 0.15 * br, 4.8)
	g.l = r.lerp(v(7.6, -0.4, 0.6 - 2.4 * c), mv)
	g.lq = IK.aim(Vector3(-0.24, 0.30, 0.92), Vector3.UP).slerp(IK.aim(Vector3(0.16, 0.05, -0.98), Vector3.UP), mv)
	if b.fit and Body.front:
		g.l = r.lerp(_breast(1.0, 5.0, c, bob), b.haul)
		g.lq = _slant(b, Vector3(-0.24, 0.30, 0.92), 0.08)
	elif b.fit:
		g.l = _haul(b, 1.0, r, c)
		g.lq = _carry(b, 1.0, Vector3(-0.24, 0.30, 0.92))

## 居合：壓低重心、身體往刀鞘那側扭，右手握柄、左手扶鞘口，臉仍看著前方
static func _iai_stance(p: PlayerActor, b: Body, g: Pose, c: float, time: float) -> void:
	var j := c * 0.012
	g.hp = v(0.4, -2.6 - 1.0 * c, -0.8) + Vector3(sin(time * 61.0), 0, cos(time * 53.0)) * j * 0.3
	g.hr = IK.eul(13.0 + 3.0 * c, 20.0, 0)
	g.tr = IK.eul(20.0 + 8.0 * c, 22.0 + 8.0 * c, -4.0)
	g.ne = IK.eul(-26.0 - 6.0 * c, -40.0 - 6.0 * c, 4.0)
	b.frame(g)
	var h: Transform3D = b.H * p._hol["dao"].transform
	g.r = b.chest(h * Vector3(0, 0, -0.03 - p.iai_d)) + Vector3(sin(time * 71.0), cos(time * 67.0), 0) * j
	g.l = b.chest(h * Vector3(0.0, 0, 0.17))
	g.rp = Vector3(-0.9, 0.35, 0.1)
	g.lp = Vector3(0.9, 0.3, -0.7)

## 斬完：單膝點地，刀先停在外側，再一寸一寸收進鞘裡
static func _iai_noto(p: PlayerActor, b: Body, g: Pose, t: float, time: float) -> void:
	var up := smoothstep(PlayerActor.IAI_CLICK + 0.28, PlayerActor.IAI_END, t)
	var click := exp(-maxf(0.0, t - PlayerActor.IAI_SEAT) * 14.0) if t >= PlayerActor.IAI_SEAT else 0.0
	g.hp = v(0, lerpf(-4.7, 0.0, up) - 0.5 * click, -0.4 * (1.0 - up))
	g.hr = IK.eul(5.0 * (1.0 - up), 8.0, 0)
	g.rp = Vector3(-0.9, 0.2, -0.3)
	g.lp = Vector3(0.9, 0.2, -0.6)
	if t < 0.40:      # 殘心
		g.tr = IK.eul(12, -20, 0)
		g.ne = IK.eul(10, 14, 0)
		g.r = v(-9.6, 1.4 + 0.2 * sin(time * 3.0), 3.4)
		g.rq = IK.aim(Vector3(-0.80, -0.18, 0.55), Vector3(0, 1, 0))
		g.l = v(6.4, -0.6, 4.2)
	else:
		var s := 1.0 - up
		g.tr = IK.eul(14.0 * s, 16.0 * s, 0)
		g.ne = IK.eul((16.0 + 5.0 * click) * s, -14.0 * s, 0)
		b.frame(g)
		var h: Transform3D = b.H * p._hol["dao"].transform
		g.r = b.chest(h * Vector3(0, 0, -0.03 - p.iai_d)).lerp(v(-7.4, -2.3, 1.2), up)
		g.l = b.chest(h * Vector3(0.0, 0, 0.17)).lerp(v(6.6, -1.0, 4.6), up)
		if t < PlayerActor.IAI_CLICK + 0.45:
			b.shut = maxf(b.shut, 0.05)      # 閉著眼收刀

## 盾面朝向 f 的方位（盾的模型面朝 +x）
static func _shield(f: Vector3) -> Quaternion:
	var x := f.normalized()
	var z := Vector3.UP.cross(x)
	if z.length_squared() < 1e-4:
		z = Vector3.BACK
	z = z.normalized()
	return Basis(x, z.cross(x), z).get_rotation_quaternion()

## 揮砍時的左手：雙手武器握著柄尾，單手武器當平衡
static func _left(g: Pose, style: String, p: PlayerActor) -> void:
	g.rp = Vector3(-0.8, -0.35, -0.6)
	g.lp = Vector3(0.8, -0.35, -0.6)
	if style == "2h" or style == "gs":
		g.l = g.r + (Basis(g.rq) * Vector3(0, 0, -1)) * (4.2 if style == "2h" else 6.0) * U
	elif style == "sp" or style == "half":
		_shaft(g)
	elif p.has_shield():
		g.l = v(6.0, 1.8, 4.6)
		g.lq = _shield(Vector3(0.8, 0.1, 0.7))
	elif style == "st" and not p.dual():      # 法杖：左手握在後半段
		g.l = g.r + (Basis(g.rq) * Vector3(0, 0, -1)) * 5.6 * U
	else:
		var y := g.tr.get_euler().y
		g.l = v(7.6, 1.6, 2.6 - 6.0 * y)
		g.lq = IK.aim(Vector3(0.1, 0.35, 0.9), Vector3.UP)

## 前手扶著槍桿（或劍刃中段）。往前刺出去時手沿著桿子滑回來，不會搆不到
static func _shaft(g: Pose) -> void:
	g.l = g.r + (Basis(g.rq) * Vector3(0, 0, 1)) * clampf(12.0 - g.r.z / U, 3.0, 9.5) * U

static func _block(p: PlayerActor, g: Pose, style: String) -> void:
	g.hp.y -= 0.06
	g.hr = IK.eul(6, -4, 0)
	g.tr = IK.eul(8, 6, 0)
	g.ne = IK.eul(-8, -2, 0)
	g.lp = Vector3(0.8, -0.5, -0.4)
	g.rp = Vector3(-0.8, -0.5, -0.4)
	var rc := p.recoil * 2.4
	if p.has_shield():
		g.tr = IK.eul(10, -14, 0)
		g.ne = IK.eul(-8, 18, 0)
		g.l = v(1.8, 4.4, 9.4 - rc)
		g.lq = _shield(Vector3(0.05, 0.08, 1))
		g.r = v(-7.6, 0.6, 0.6)
		g.rq = IK.aim(Vector3(-0.1, 0.45, 0.88), Vector3.UP)
		if LongSword.on(p, p.body):
			g.rq = g.rq * Swings.edge(false)
	elif LongSword.on(p, p.body):      # 架開：從犁式往前遞，劍斜過身前，劍尖還是對著對手
		g.hr = IK.eul(6, -10, 0)
		g.tr = IK.eul(7, -8, 0)
		g.ne = IK.eul(-8, 17, 0)
		g.r = v(-1.4, 4.2, 8.8 - rc)
		g.rq = IK.aim(Vector3(0.30, 0.78, 0.55), Vector3.UP) * Swings.edge(false)
		g.l = g.r + Basis(g.rq) * Vector3(0, 0, -4.2 * U)
	elif style == "dg":
		g.r = v(-1.6, 4.8, 8.6 - rc)
		g.rq = IK.aim(Vector3(0.72, 0.68, 0.1), Vector3(0, 0.1, -1))
		g.l = v(1.6, 4.8, 8.2 - rc)
		g.lq = IK.aim(Vector3(-0.72, 0.68, 0.1), Vector3(0, 0.1, -1))
	elif style == "fs":      # 兩臂並在臉前
		g.r = v(-2.0, 7.8, 7.4 - rc)
		g.l = v(2.2, 8.2, 7.0 - rc)
		g.rp = Vector3(-0.3, -1.0, 0.2)
		g.lp = Vector3(0.3, -1.0, 0.2)
	elif p.dual():      # 兩把武器交叉
		g.r = v(-2.2, 4.6, 8.2 - rc)
		g.rq = IK.aim(Vector3(0.62, 0.74, 0.22), Vector3(0, 0.1, -1))
		g.l = v(2.2, 4.4, 8.6 - rc)
		g.lq = IK.aim(Vector3(-0.62, 0.74, 0.22), Vector3(0, 0.1, -1))
	elif style == "st":
		g.r = v(-4.4, 6.0, 7.6 - rc)
		g.rq = IK.aim(Vector3(0.95, 0.28, 0.06), Vector3(0.1, -0.2, -1))
		g.l = g.r + (Basis(g.rq) * Vector3(0, 0, 1)) * 8.6 * U
	elif style == "rl":      # 魔導具自己擋在前面，兩手撐著
		g.r = v(-3.6, 5.2, 8.6 - rc)
		g.rq = IK.aim(Vector3(0.10, 0.80, 0.55), Vector3(0, -0.5, 0.85))
		g.l = v(3.6, 5.2, 8.6 - rc)
	elif style == "gs":
		g.r = v(-4.2, 8.4, 6.8 - rc)
		g.rq = IK.aim(Vector3(0.36, -0.92, 0.1), Vector3(0, 0, 1))
		g.l = v(1.6, 2.6, 8.4 - rc)
	elif style == "sp":
		g.r = v(-6.2, 1.6, 5.6 - rc)
		g.rq = IK.aim(Vector3(0.80, 0.58, 0.10), Vector3(0.1, -0.2, -1))
		_shaft(g)
	else:
		g.r = v(-6.0, 5.4, 7.0 - rc)
		g.rq = IK.aim(Vector3(0.96, 0.26, 0.06), Vector3(0.1, -0.2, -1))
		g.l = v(5.6, 7.6, 7.2 - rc) if style == "2h" else v(6.4, 2.0, 4.0)

static func _bash(g: Pose, k: float) -> void:
	var w := smoothstep(0.0, 0.9, k)
	var sw := smoothstep(0.9, 1.7, k)
	var rc := smoothstep(2.2, 3.0, k)
	g.hr = IK.eul(12 * sw, lerpf(12 * w, -16, sw), 0)
	g.hp = v(0, -2.0 * w, lerpf(-1.4, 3.0, sw) * (1.0 - rc))
	g.tr = IK.eul(12 * sw, lerpf(26 * w, -22, sw), 0)
	g.ne = IK.eul(-14 * sw, lerpf(-34 * w, 34, sw), 0)
	g.l = v(4.4, 3.6, 5.0).lerp(v(1.0, 5.2, 11.4), sw).lerp(v(5.4, 1.9, 6.6), rc)
	g.lq = _shield(Vector3(0.1, 0.12, 1))
	g.r = v(-7.8, 0.4, -0.6)
	g.rq = IK.aim(Vector3(-0.2, 0.4, 0.9), Vector3.UP)

## 盾緣下砸：盾舉過頭，用邊緣劈下去
static func _edge(g: Pose, k: float) -> void:
	var w := smoothstep(0.0, 0.85, k)
	var sw := smoothstep(1.0, 1.9, k)
	var rc := smoothstep(2.3, 3.0, k)
	g.l = v(5.4, 1.9, 6.6).lerp(v(3.4, 12.0, 3.6), w).lerp(v(1.4, -2.4, 9.4), sw).lerp(v(5.4, 1.9, 6.6), rc)
	g.lq = _shield(Vector3(0.45, 0.05, 1.0).lerp(Vector3(1.0, 0.1, 0.15), maxf(w - rc, 0.0)))
	g.lp = Vector3(0.9, 0.2, -0.4)
	g.r = v(-7.8, 0.4, -0.6)
	g.rq = IK.aim(Vector3(-0.2, 0.4, 0.9), Vector3.UP)

## 掀盾：盾緣插到對方腳下，整個人站起來往上掀
static func _scoop(g: Pose, k: float) -> void:
	var w := smoothstep(0.0, 0.85, k)
	var sw := smoothstep(0.95, 1.8, k)
	var rc := smoothstep(2.4, 3.0, k)
	g.l = v(5.4, 1.9, 6.6).lerp(v(3.0, -4.4, 6.4), w).lerp(v(1.6, 11.6, 7.4), sw).lerp(v(5.4, 1.9, 6.6), rc)
	g.lq = _shield(Vector3(0.45, 0.05, 1.0).lerp(Vector3(0.1, 0.75, 0.75), w).lerp(Vector3(0.0, 0.5, 0.86), sw).lerp(Vector3(0.45, 0.05, 1.0), rc))
	g.lp = Vector3(0.9, 0.0, -0.4)
	g.r = v(-7.8, 0.4, -0.6)
	g.rq = IK.aim(Vector3(-0.2, 0.4, 0.9), Vector3.UP)

static func _bow(p: PlayerActor, b: Body, g: Pose, d: float, shot: bool, t: float) -> void:
	g.hr = IK.eul(0, -36, 0)
	g.tr = IK.eul(0, -38, 0)
	g.ne = IK.eul(-4, 70, 0)
	g.hp.y -= 0.03
	b.frame(g)
	var dir := Vector3(0, sin(p.aim_pitch), cos(p.aim_pitch))
	var sl: Vector3 = b.T * b.sh[1]
	var lh := sl + dir * 9.6 * U * b.ar
	g.l = b.chest(lh)
	var tb := b.T.basis.get_rotation_quaternion().inverse()
	g.lq = tb * IK.aim(Vector3(0.16, 0.98, 0), -dir)
	g.lp = Vector3(0.6, -0.8, 0.2)
	var pull := 2.2 + 8.6 * d if not shot else lerpf(9.0, 13.0, smoothstep(0.0, 0.12, t))
	g.r = b.chest(lh - dir * pull * U + Vector3(-0.4, 0.2, 0) * U)
	g.rp = Vector3(-0.6, 0.25, -0.9)
	g.rq = tb * IK.aim(dir, Vector3.UP)
	if b.fit:      # 換算過的手臂長短不一，照真的拉弓算：弓臂伸直、弦拉到下巴、手肘往後
		var n := b.nock(g, dir, 1.0 if shot else d)
		var far: float = n[1]
		var back := lerpf(2.2 * U, far, clampf(d, 0.0, 1.0)) if not shot else far + lerpf(0.0, 0.10, smoothstep(0.0, 0.12, t))
		g.l = b._unfit(b.chest(n[0]))
		g.r = b._unfit(b.chest(n[0] - dir * back))
		g.rp = tb * Vector3(-0.45, 0.22, -1.0)
	if d >= 1.0:
		g.r += v(sin(p.world.time * 41.0), cos(p.world.time * 37.0), 0) * 0.08

## 高個子的攀爬：手要攀多高照他們的身高寫
static func _climb_tall(p: PlayerActor, b: Body, g: Pose, t: float) -> void:
	var c: float = p.cph
	if p.state == "climb":
		var k := sin(c)
		g.hp = v(-0.8 * k, 0.4 * absf(cos(c)), -1.8)
		g.hr = IK.eul(-3, 6 * k, 5 * k)
		g.tr = IK.eul(4, -8 * k, -4 * k)
		g.ne = IK.eul(-18, 0, 0)
		b.frame(g)
		g.r = b.chest(Vector3(-0.34, 1.86 - 0.20 * k, 0.32))
		g.l = b.chest(Vector3(0.34, 1.86 + 0.20 * k, 0.32))
	else:
		var u := clampf(t / PlayerActor.MANTLE_T, 0.0, 1.0)
		var push := smoothstep(0.0, 0.6, u)
		g.hp = v(0, -2.6 * sin(PI * u), 1.4 * sin(PI * u))
		g.hr = IK.eul(32 * sin(PI * u), 0, 0)
		g.tr = IK.eul(18 * sin(PI * u), 0, 0)
		g.ne = IK.eul(-18 * sin(PI * u), 0, 0)
		b.frame(g)
		g.r = b.chest(Vector3(-0.38, lerpf(1.80, 0.80, push), lerpf(0.34, 0.16, push)))
		g.l = b.chest(Vector3(0.38, lerpf(1.80, 0.80, push), lerpf(0.34, 0.16, push)))
	g.rp = Vector3(-1, -0.4, -0.3)
	g.lp = Vector3(1, -0.4, -0.3)
	g.rq = IK.aim(Vector3(-0.3, -0.1, -0.95), Vector3.UP)

static func _climb(p: PlayerActor, b: Body, g: Pose, t: float) -> void:
	var c: float = p.cph
	if p.state == "climb":
		var k := sin(c)
		g.hp = v(-0.8 * k, 0.5 * absf(cos(c)), -1.0)
		g.hr = IK.eul(-3, 6 * k, 5 * k)
		g.tr = IK.eul(4, -8 * k, -4 * k)
		g.ne = IK.eul(-26, 0, 0)
		b.frame(g)
		g.r = b.chest(v(-5.4, 26.0 - 3.6 * k, 7.6))
		g.l = b.chest(v(5.4, 26.0 + 3.6 * k, 7.6))
	else:
		var u := clampf(t / PlayerActor.MANTLE_T, 0.0, 1.0)
		var push := smoothstep(0.0, 0.6, u)
		g.hp = v(0, -3.0 * sin(PI * u), 1.6 * sin(PI * u))
		g.hr = IK.eul(30 * sin(PI * u), 0, 0)
		g.tr = IK.eul(16 * sin(PI * u), 0, 0)
		g.ne = IK.eul(-20 * sin(PI * u), 0, 0)
		b.frame(g)
		g.r = b.chest(v(-6.4, lerpf(24.0, 9.0, push), lerpf(7.6, 3.0, push)))
		g.l = b.chest(v(6.4, lerpf(24.0, 9.0, push), lerpf(7.6, 3.0, push)))
	g.rp = Vector3(-1, -0.4, -0.3)
	g.lp = Vector3(1, -0.4, -0.3)
	g.rq = IK.aim(Vector3(-0.3, -0.1, -0.95), Vector3.UP)
