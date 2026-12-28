class_name ArtPoses
## 招式裡不是揮砍的姿勢。單位與寫法同 HeroAnim；回傳兩腳站位與換姿勢的快慢。

const U := Body.U

static func v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z) * U

static func _two(g: Pose, l: float) -> void:
	g.l = g.r + (Basis(g.rq) * Vector3(0, 0, 1)) * l * U

static func pose(p, b: Body, g: Pose, sty: String, vf: float, vs: float, time: float, dt: float) -> Dictionary:
	var c: Dictionary = p.cur
	var t: float = p.t
	var u := clampf(t / maxf(0.01, c.get("dur", 1.0)), 0.0, 1.0)
	var spd: float = p.vnow.length()
	var o := {"clip": "art_" + str(c.get("pose", "")), "blend": 0.09, "wl": Vector2(2.6, 2.8) * U, "wr": Vector2(-2.7, -2.6) * U}
	g.rp = Vector3(-0.7, -0.2, -0.7)
	g.lp = Vector3(0.7, -0.2, -0.7)
	match c.get("pose", ""):
		"wind":      # 停在某個揮砍的蓄勢，等著出手
			var a := {"anim": c.get("of", "hv"), "left": c.get("left", false)}
			var f := HeroAnim._swing(p, g, a, c.get("k", 0.8), sty)
			g.r += v(sin(time * 47.0), cos(time * 53.0), 0) * 0.09
			g.hp.y -= 0.05 * smoothstep(0.0, 0.4, t)
			o.wl = f[0]
			o.wr = f[1]
			o.blend = 0.12
			o.clip = "wind_" + str(a.anim) + str(a.left)
		"charge":      # 蓄力：慢慢擰到底，愈擰愈抖，出手前 still 秒完全靜止
			var a := {"anim": c.get("of", "moon"), "left": c.get("left", false)}
			var f := HeroAnim._swing(p, g, a, 0.5, sty)
			var w := smoothstep(0.0, c.dur - c.get("still", 0.1), t)
			g.tr = g.tr * IK.eul(0, lerpf(26.0, -8.0, w), 0)
			g.ne = g.ne * IK.eul(0, lerpf(-22.0, 6.0, w), 0)
			g.hp += v(0, lerpf(1.6, -0.7, w), lerpf(1.2, -0.5, w))
			if t < c.dur - c.get("still", 0.1):
				g.r += v(sin(time * 61.0), cos(time * 67.0), 0) * 0.16 * w
			o.wl = f[0]
			o.wr = f[1]
			o.blend = 0.20
		"chant", "invoke":      # 詠唱：杖（或武器）立在身前，左手在空中畫；大型的雙手高舉
			var big: bool = c.pose == "invoke"
			var up := smoothstep(0.0, 0.35, t)
			var sw := sin(time * 2.6)
			g.hp = v(0, -0.8 + 0.3 * sw, 0)
			g.hr = IK.eul(-3 if big else 2, -8, 0)
			g.tr = IK.eul(-10 * up if big else 3.0, -6, 0)
			g.ne = IK.eul(12 * up if big else 4.0, 8, 0)
			if big:
				g.r = v(-5.0, 4.0, 6.0).lerp(v(-3.6, 11.6 + 0.4 * sw, 4.6), up)
				g.rq = IK.aim(Vector3(0.16, 0.98, 0.12), Vector3(0, -0.12, 0.98))
				g.l = v(5.0, 3.0, 6.0).lerp(v(6.8, 10.4 + 0.5 * cos(time * 2.2), 3.6), up)
			else:
				g.r = v(-4.4, 4.6 + 0.3 * sw, 6.6)
				g.rq = IK.aim(Vector3(0.08, 0.96, 0.26), Vector3(0, -0.26, 0.96))
				g.l = v(4.2 + 1.2 * cos(time * 5.0), 6.6 + 1.2 * sin(time * 5.0), 8.0)
			if p.has_shield():
				g.lq = HeroAnim._shield(Vector3(0.4, 0.1, 0.9))
			elif p.dual():
				g.lq = IK.aim(Vector3(-0.1, 0.85, 0.5), Vector3(0, -0.5, 0.85))
			o.wl = Vector2(3.0, 2.0) * U
			o.wr = Vector2(-3.0, -2.2) * U
			o.cycle = c.has("walk")
			o.blend = 0.16
		"point":      # 唱完把法術送出去
			var s := smoothstep(0.0, 0.12, t)
			g.hp = v(0, -1.4 * s, 1.8 * s)
			g.hr = IK.eul(8 * s, 8 * s, 0)
			g.tr = IK.eul(10 * s, 18 * s, 0)
			g.ne = IK.eul(-10 * s, -22 * s, 0)
			g.r = v(-4.4, 7.0, 4.0).lerp(v(-2.4, 6.2, 10.2), s)
			g.rq = IK.aim(Vector3(0.05, 0.22, 0.97), Vector3(0, 0.97, -0.22))
			g.l = v(6.2, 4.0, 4.0).lerp(v(8.6, 3.6, -1.6), s)
			o.wl = Vector2(2.6, 4.4) * U
			o.wr = Vector2(-2.6, -3.6) * U
			o.blend = 0.05
		"stake":      # 舉起來往地上一頓
			var h: float = c.get("go", 0.24)
			var up := smoothstep(0.0, h * 0.8, t)
			var dn := smoothstep(h, h + 0.07, t)
			g.hp = v(0, lerpf(0.4 * up, -3.0, dn), 0.6 * dn)
			g.hr = IK.eul(12 * dn, 0, 0)
			g.tr = IK.eul(lerpf(-10 * up, 18, dn), 0, 0)
			g.ne = IK.eul(lerpf(6 * up, -20, dn), 0, 0)
			g.r = v(-4.2, 4.0, 6.0).lerp(v(-2.4, 10.6, 5.6), up).lerp(v(-2.2, 1.8, 8.4), dn)
			g.rq = IK.aim(Vector3(0.05, 0.99, 0.10), Vector3(0, -0.1, 0.99)) if sty in ["st", "none"] else IK.aim(Vector3(0.05, -0.99, 0.10), Vector3(0, 0.1, 0.99))
			if p.dual() or p.has_shield():
				g.l = v(7.0, 3.0, 2.0)
				g.lq = HeroAnim._shield(Vector3(0.8, 0.1, 0.6)) if p.has_shield() else IK.aim(Vector3(0.1, 0.35, 0.9), Vector3.UP)
			else:
				g.l = g.r + (Basis(g.rq) * Vector3(0, 0, 1)) * -3.2 * U
			o.wl = Vector2(3.0, 2.6) * U
			o.wr = Vector2(-3.0, -2.8) * U
			o.blend = 0.07
		"roar":      # 吸氣、張開手臂吼出去
			var i := smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.2, 0.3, t))
			var y := smoothstep(0.22, 0.34, t)
			g.hp = v(0, -1.8 * i - 1.2 * y, 0.6 * y)
			g.hr = IK.eul(10 * i - 4 * y, 0, 0)
			g.tr = IK.eul(22 * i - 14 * y, 0, 0)
			g.ne = IK.eul(10 * i + 16 * y, 0, 0)
			g.r = v(-4.0, 3.0, 5.0).lerp(v(-10.4, 3.4, 1.0), y) + v(sin(time * 60.0), cos(time * 57.0), 0) * 0.12 * y
			g.l = v(4.0, 3.0, 5.0).lerp(v(10.4, 3.4, 1.0), y)
			g.rq = IK.aim(Vector3(-0.5, 0.5, 0.7), Vector3.UP)
			g.lq = IK.aim(Vector3(0.5, 0.5, 0.7), Vector3.UP)
			o.wl = Vector2(3.8, 1.4) * U
			o.wr = Vector2(-3.8, -1.4) * U
			o.blend = 0.08
		"grab":      # 撲上去抓
			var s := smoothstep(0.04, 0.16, t)
			g.hp = v(0, -2.6, lerpf(-1.0, 3.0, s))
			g.hr = IK.eul(16, 0, 0)
			g.tr = IK.eul(20, 0, 0)
			g.ne = IK.eul(-26, 0, 0)
			g.r = v(-7.0, 5.0, 2.0).lerp(v(-3.0, 5.4, 10.6), s)
			g.l = v(7.0, 5.0, 2.0).lerp(v(3.0, 5.4, 10.6), s)
			g.rq = IK.aim(Vector3(-0.3, 0.5, 0.8), Vector3.UP)
			o.wl = Vector2(2.8, 5.0) * U
			o.wr = Vector2(-2.8, -4.6) * U
			o.blend = 0.05
		"hoist":      # 抓著：hold 是 [前方多遠, 舉多高]
			var h: Array = c.get("hold", [1.0, 0.4])
			var lift := clampf(h[1] / 1.6, 0.0, 1.0)
			b.spin = TAU * c.get("spin", 0.0) * smoothstep(0.0, 0.92, u)
			g.hp = v(0, lerpf(-2.4, -0.6, lift), lerpf(0.4, -0.6, lift))
			g.hr = IK.eul(lerpf(8, -8, lift), 0, 0)
			g.tr = IK.eul(lerpf(8, -14, lift), 0, 0)
			g.ne = IK.eul(lerpf(-8, 16, lift), 0, 0)
			g.r = v(-3.6, lerpf(4.6, 13.4, lift), lerpf(9.4, 2.6, lift))
			g.l = v(3.6, lerpf(4.6, 13.4, lift), lerpf(9.4, 2.6, lift))
			g.rq = IK.aim(Vector3(-0.2, 0.7, 0.6), Vector3.UP)
			o.wl = Vector2(3.4, 2.0) * U
			o.wr = Vector2(-3.4, -2.0) * U
			o.blend = 0.12
		"slam":      # 從頭頂摔到身前
			var s := smoothstep(0.0, 0.16, t)
			g.hp = v(0, lerpf(0.0, -4.4, s), lerpf(-1.0, 2.2, s))
			g.hr = IK.eul(lerpf(-10, 26, s), 0, 0)
			g.tr = IK.eul(lerpf(-18, 34, s), 0, 0)
			g.ne = IK.eul(lerpf(18, -40, s), 0, 0)
			g.r = v(-3.4, 13.4, 1.0).lerp(v(-3.4, -1.6, 9.4), s)
			g.l = v(3.4, 13.4, 1.0).lerp(v(3.4, -1.6, 9.4), s)
			g.rq = IK.aim(Vector3(-0.2, -0.5, 0.8), Vector3.UP)
			o.wl = Vector2(3.0, 4.6) * U
			o.wr = Vector2(-3.0, -3.8) * U
			o.blend = 0.04
		"kame":      # 兩手在腰側聚氣，go 秒後推出去
			var go: float = c.get("go", 0.5)
			var s := smoothstep(go, go + 0.08, t)
			var j := sin(time * 55.0) * 0.12 * (1.0 - s)
			g.hp = v(0, -3.0, lerpf(-1.6, 2.6, s))
			g.hr = IK.eul(lerpf(6, 14, s), lerpf(-26, 6, s), 0)
			g.tr = IK.eul(lerpf(12, 12, s), lerpf(-34, 10, s), 0)
			g.ne = IK.eul(-8, lerpf(56, -14, s), 0)
			g.r = v(-8.0 + j, -1.4, 0.4).lerp(v(-1.6, 5.8, 10.8), s)
			g.l = v(-4.6, -0.2 + j, 2.6).lerp(v(1.6, 5.8, 10.8), s)
			g.rq = IK.aim(Vector3(0, 0.3, 0.95), Vector3.UP)
			o.wl = Vector2(3.0, lerpf(3.4, 6.0, s)) * U
			o.wr = Vector2(-3.0, -4.2) * U
			o.blend = 0.09
		"focus":      # 閉眼調息：單手立在胸前
			var w := smoothstep(0.0, 0.25, t)
			g.hp = v(0, -1.0 * w, 0)
			g.tr = IK.eul(4, 0, 0)
			g.ne = IK.eul(12 * w, 0, 0)
			g.r = v(-7.0, 0.4, 3.0)
			g.rq = IK.aim(Vector3(-0.1, 0.2, 0.97), Vector3.UP)
			g.l = v(1.0, 4.6 + 0.2 * sin(time * 3.0), 7.0)
			if sty == "bow":
				g.l = v(6.8, -0.6, 3.6)
				g.lq = IK.aim(Vector3(-0.35, 0.72, 0.60), Vector3(0, 0.5, -0.8))
				g.r = v(-1.0, 4.6, 7.0)
			elif sty == "fs":
				g.r = v(-1.4, 4.2, 7.4)
				g.l = v(1.4, 4.2, 7.4)
			b.shut = maxf(b.shut, 0.05)
			o.wl = Vector2(3.0, 0.8) * U
			o.wr = Vector2(-3.0, -0.8) * U
			o.blend = 0.14
		"twirl":      # 在身前轉槍（轉杖）
			var a: float = t * c.get("rate", 21.0)
			g.hp = v(0, -1.6, 0)
			g.hr = IK.eul(4, -10, 0)
			g.tr = IK.eul(6, -10, 0)
			g.ne = IK.eul(-6, 20, 0)
			g.r = v(-1.4, 5.4, 9.4)
			g.rq = IK.aim(Vector3(cos(a), sin(a), 0.12), Vector3(-sin(a), cos(a), 0))
			g.l = v(3.6 + 1.6 * cos(a), 5.0 + 1.6 * sin(a), 8.4)
			o.wl = Vector2(2.8, 3.4) * U
			o.wr = Vector2(-2.8, -3.0) * U
			o.cycle = c.has("walk")
			o.blend = 0.05
		"slide":      # 貼地滑行射箭
			var s := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.78, 1.0, u))
			HeroAnim._bow(p, b, g, 1.0 if p.since_fire > 0.2 else 0.3, false, p.since_fire)
			p.draw_t = 1.0
			g.hp = v(0, -6.4 * s, -1.0 * s)
			g.hr = IK.eul(-10 * s, -36, -8 * s)
			o.fl = v(2.4, 0.2, lerpf(3.0, 10.6, s))
			o.fr = v(-2.8, 0.2, lerpf(-2.6, 1.6, s))
			o.pl = -0.5 * s
			o.pr = 0.9 * s
			o.blend = 0.07
		"hang":      # 停在半空：武器垂在身側，身子微弓
			var sw := sin(time * 2.4)
			g.hp = v(0, 0.5 * sw, 0)
			g.hr = IK.eul(-8, 0, 0)
			g.tr = IK.eul(-8, 0, 0)
			g.ne = IK.eul(18, 0, 0)
			g.r = v(-8.6, 1.4 + 0.4 * sw, 1.4)
			g.rq = IK.aim(Vector3(-0.4, -0.45, 0.8), Vector3.UP)
			g.l = v(8.6, 2.0 + 0.4 * sw, 1.0)
			g.lq = IK.aim(Vector3(0.4, -0.45, 0.8), Vector3.UP)
			o.fl = v(1.8, 0.6, 1.8)
			o.fr = v(-1.8, -0.8, -2.4)
			o.pl = 0.6
			o.pr = 0.9
			o.blend = 0.12
		"tumble":      # 往前翻身（空中砸下、鳶落）
			var e := smoothstep(0.0, 0.92, u)
			g.hr = Quaternion(Vector3.RIGHT, e * TAU)
			g.hp = v(0, -1.6 * sin(PI * u), 0)
			g.tr = IK.eul(36 * sin(PI * u), 0, 0)
			g.ne = IK.eul(16 * sin(PI * u), 0, 0)
			g.r = v(-5.0, 3.0, 5.0)
			g.l = v(5.0, 3.0, 5.0)
			g.rq = HeroAnim._edge_on(p, IK.aim(Vector3(-0.1, 0.8, -0.5), Vector3.UP))
			b.frame(g)
			o.fl = b.tuck(v(2.2, -6.4, 3.6))
			o.fr = b.tuck(v(-2.2, -6.8, 2.6))
			o.pl = e * TAU
			o.pr = e * TAU
			o.blend = 0.05
		"crouch":      # 蹲低藏住身形
			var w := smoothstep(0.0, 0.16, t)
			g.hp = v(0, -4.8 * w, -0.4)
			g.hr = IK.eul(14 * w, 0, 0)
			g.tr = IK.eul(28 * w, 0, 0)
			g.ne = IK.eul(-26 * w, 0, 0)
			g.r = v(-6.0, 1.0, 4.4)
			g.rq = IK.aim(Vector3(0.3, 0.1, -0.95), Vector3.UP)
			g.l = v(3.4, 5.4, 6.4)
			o.wl = Vector2(2.8, 3.6) * U
			o.wr = Vector2(-2.8, -3.6) * U
			o.blend = 0.08
		"kick":      # 低身迴旋掃腿
			var w := smoothstep(0.02, 0.14, t)
			b.spin = TAU * smoothstep(0.12, 0.46, t)
			g.hp = v(0, -5.2 * w * (1.0 - smoothstep(0.46, 0.62, t)), 0)
			g.hr = IK.eul(10 * w, 0, 12 * w)
			g.tr = IK.eul(26 * w, 10, 0)
			g.ne = IK.eul(-18, 0, 0)
			g.r = v(-8.6, 2.4, -1.0)
			g.l = v(6.0, -3.6, 4.0)
			g.rq = IK.aim(Vector3(-0.6, 0.2, -0.75), Vector3.UP)
			var out := smoothstep(0.1, 0.2, t) * (1.0 - smoothstep(0.44, 0.58, t))
			o.fl = v(1.6, 0.0, 0.4)
			o.fr = v(-2.4, 0.8 * out, lerpf(-2.0, 13.0, out))
			o.blend = 0.06
		"tense":
			var w := sin(PI * u)
			HeroAnim._loco(p, b, g, sty, 0.0, 0.0, 0.0, time, dt)
			g.hp.y -= 0.12 * w
			g.tr = IK.eul(-10 * w, 0, 0)
			g.ne = IK.eul(-8 * w, 0, 0)
			g.r += v(-1.6, 1.4, 1.0) * w
			g.l += v(1.6, 1.4, 1.0) * w
			o.wl = Vector2(3.6, 1.0) * U
			o.wr = Vector2(-3.6, -1.0) * U
		"dash":      # 壓低身子，刀拖在後面
			g.hp = v(0, -3.4, 1.0)
			g.hr = IK.eul(34, 0, 0)
			g.tr = IK.eul(20, 14, 0)
			g.ne = IK.eul(-40, -10, 0)
			g.r = v(-6.8, -0.6, -4.0)
			g.rq = IK.aim(Vector3(-0.25, -0.05, -0.96), Vector3.UP)
			g.l = v(6.6, 0.6, 3.6)
			if sty in ["2h", "gs"]:
				g.l = g.r + (Basis(g.rq) * Vector3(0, 0, -1)) * 4.4 * U
			elif p.dual() or sty == "dg":
				g.l = v(6.8, -0.6, -4.0)
				g.lq = IK.aim(Vector3(0.25, -0.05, -0.96), Vector3.UP)
			o.fl = v(2.0, 1.2, 7.0)
			o.fr = v(-2.0, 2.4, -8.0)
			o.pr = 0.9
			o.blend = 0.035
		"drag":      # 壓低身子跑，重劍拖在身後犁地
			var n := smoothstep(0.0, 0.25, t)
			g.hp = v(0, -2.4 + 0.5 * absf(sin(time * 12.0)), 0.8)
			g.hr = IK.eul(20, -12 * n, 0)
			g.tr = IK.eul(20, -22 * n, 0)
			g.ne = IK.eul(-30, 26 * n, 0)
			g.r = v(-6.0, -1.6, -3.4)
			g.rq = IK.aim(Vector3(-0.30, -0.42, -0.86), Vector3(-0.9, 0.2, 0.3))
			g.l = g.r + (Basis(g.rq) * Vector3(0, 0, -1)) * 4.8 * U
			o.cycle = true
			o.blend = 0.06
		"ram":       # 側過身，左肩頂在最前面，劍收在身後
			g.hp = v(0.4, -3.0, 2.2)
			g.hr = IK.eul(16, -58, 0)
			g.tr = IK.eul(18, -30, -6)
			g.ne = IK.eul(-10, 78, 0)
			g.r = v(-7.0, 1.0, -3.0)
			g.rq = IK.aim(Vector3(-0.35, 0.10, -0.92), Vector3.UP)
			g.l = g.r + (Basis(g.rq) * Vector3(0, 0, -1)) * 4.4 * U
			o.fl = v(1.4, 1.2, 7.4)
			o.fr = v(-1.8, 1.8, -7.6)
			o.pr = 0.7
			o.blend = 0.05
		"reel":      # 撞不動，被彈得往後仰
			var k := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.35, 0.7, t))
			g.hp = v(0, -1.4 * k, -2.4 * k)
			g.hr = IK.eul(-18 * k, 0, 0)
			g.tr = IK.eul(-24 * k, 14 * k, 0)
			g.ne = IK.eul(16 * k, 0, 0)
			g.r = v(-5.0, 3.0 + 4.0 * k, 4.0)
			g.rq = IK.aim(Vector3(-0.3, 0.6, 0.7), Vector3.UP)
			g.l = g.r + (Basis(g.rq) * Vector3(0, 0, -1)) * 4.4 * U
			o.blend = 0.05
		"ride":      # 跪在牠背上，兩手把劍往下壓，身體跟著晃
			var w := sin(time * 7.0)
			g.hp = v(0.6 * w, -4.6, 0)
			g.hr = IK.eul(14, 0, 5 * w)
			g.tr = IK.eul(22 + 5 * sin(time * 16.0), 0, -7 * w)
			g.ne = IK.eul(-14, 0, 0)
			g.r = v(-1.4, 3.0 + 0.7 * sin(time * 16.0), 6.2)
			g.rq = IK.aim(Vector3(0.04, -0.96, 0.26), Vector3(0, 0.26, 0.96))
			_two(g, -4.4)
			o.fl = v(3.4, 0.6, 3.6)
			o.fr = v(-3.4, 0.6, -3.0)
			o.wl = Vector2(3.4, 3.0) * U
			o.wr = Vector2(-3.4, -3.0) * U
			o.blend = 0.10
		"stance":
			p.iai_d = 0.03 * smoothstep(0.4, 1.0, u)
			HeroAnim._iai_stance(p, b, g, clampf(t * 4.0, 0.0, 1.0), time)
			o.wl = Vector2(3.4, -5.4) * U
			o.wr = Vector2(-2.6, 4.8) * U
			o.blend = 0.05
		"seiza":     # 跪坐下來，左手扶鞘、右手搭在柄上；等得愈久，拇指把刀推出愈多
			var w := smoothstep(0.0, 0.24, t)
			var k: float = p.ctx.get("stock", 0.0)
			p.iai_d = 0.035 * k
			g.hp = v(0.2, -7.6 * w, -0.6 * w)
			g.hr = IK.eul(3.0 + 5.0 * k, 6.0, 0)
			g.tr = IK.eul(4.0 + 9.0 * k, 10.0 + 8.0 * k, 0)
			g.ne = IK.eul(6.0 - 14.0 * k, -14.0 - 8.0 * k, 0)
			b.frame(g)
			var h: Transform3D = b.H * p._hol["dao"].transform
			var j := v(sin(time * 71.0), cos(time * 67.0), 0) * 0.10 * smoothstep(0.7, 1.0, k)
			g.r = b.chest(h * Vector3(0, 0, -0.03 - p.iai_d)) + j
			g.l = b.chest(h * Vector3(0.0, 0, 0.17))
			g.rp = Vector3(-0.9, 0.2, 0.0)
			g.lp = Vector3(0.9, 0.2, -0.6)
			b.shut = maxf(b.shut, 0.05)
			o.fl = v(2.4, lerpf(0.0, 1.0, w), lerpf(1.0, -4.6, w))
			o.fr = v(-2.4, lerpf(0.0, 1.0, w), lerpf(-1.0, -4.6, w))
			o.pl = 1.1 * w
			o.pr = 1.1 * w
			o.blend = 0.10
		"prone":     # 整個人往後倒在地上，貼著地面滑過去；刀橫在身側
			var w := smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(c.dur - 0.16, c.dur, t) * (1.0 if c.get("rise", false) else 0.0))
			g.hr = IK.eul(-78 * w, 0, 10 * w)
			g.hp = Vector3(0, -0.345 * w, -0.06 * w)
			g.tr = IK.eul(6 * w, 10 * w, 0)
			g.ne = IK.eul(26 * w, 0, 0)
			g.r = v(-7.6, 1.4, 4.4)
			g.rq = IK.aim(Vector3(-0.75, 0.55, 0.35), Vector3(0, 0, 1))
			g.l = v(6.6, 1.0, 3.0)
			o.fl = v(2.6, 1.0, lerpf(1.0, 9.0, w))
			o.fr = v(-2.6, 1.0 + 2.4 * w, lerpf(-1.0, 6.4, w))
			o.pl = -0.7 * w
			o.pr = -0.4 * w
			o.blend = 0.06
		"belly":     # 趴在地上瞄準，弓打橫。lain 是本來就趴著，end 是射完要爬起來
			var w := 1.0 if c.get("lain", false) else smoothstep(0.0, 0.22, t)
			if c.get("end", false):
				w *= 1.0 - smoothstep(c.dur - 0.34, c.dur - 0.02, t)
			var dr: float = maxf(0.01, c.get("draw", 0.5))
			var full: float = clampf(t / dr, 0.0, 1.0) if p.since_fire > 1.0 else 0.0
			p.draw_t = full
			g.hr = IK.eul(82.0 * w, 0, 0)
			g.hp = Vector3(0, -0.36 * w, -0.10 * w)
			g.tr = IK.eul(-20.0 * w, 0, 0)
			g.ne = IK.eul(-56.0 * w, 0, 0)
			b.frame(g)
			var to := Vector3(0, sin(p.aim_pitch) + 0.06, cos(p.aim_pitch)).normalized()
			var hand: Vector3 = b.T * b.sh[1] + to * 9.2 * U * b.ar
			var tb := b.T.basis.get_rotation_quaternion().inverse()
			g.l = b.chest(hand)
			g.lq = tb * IK.aim(Vector3(0.98, 0.16, 0), -to)
			g.r = b.chest(hand - to * (2.2 + 8.4 * full) * U + Vector3(0, 0.4, 0) * U)
			g.rq = tb * IK.aim(to, Vector3.UP)
			g.lp = Vector3(0.8, 0.3, 0.2)
			g.rp = Vector3(-0.9, 0.5, -0.3)
			o.fl = v(3.6, 0.6, lerpf(1.0, -11.0, w))
			o.fr = v(-3.2, 0.6, lerpf(-1.0, -11.6, w))
			o.pl = 1.3 * w
			o.pr = 1.3 * w
			o.blend = 0.08
		"noto":
			var k: float = c.get("click", 0.3)
			var tt := lerpf(0.42, PlayerActor.IAI_SEAT, t / k) if t < k else PlayerActor.IAI_SEAT + (t - k) * 1.9
			HeroAnim._iai_noto(p, b, g, tt, time)
			o.wl = Vector2(2.8, 4.6) * U
			o.wr = Vector2(-2.8, -4.4) * U
			o.blend = 0.08
		"leap", "vault":
			var a := smoothstep(0.0, 0.7, u)
			g.hp = v(0, 0.6, 0)
			g.hr = IK.eul(lerpf(14, -12, a), 0, 0)
			g.tr = IK.eul(lerpf(10, -20, a), lerpf(0, -14, a), 0)
			g.ne = IK.eul(lerpf(-10, 22, a), 8, 0)
			g.r = v(-4.0, 1.0, 5.0).lerp(v(-3.4, 10.6, 3.0), a)
			g.rq = IK.aim(Vector3(-0.2, -0.4, 0.8), Vector3.UP).slerp(HeroAnim._edge_on(p, IK.aim(Vector3(-0.12, 0.66, -0.72), Vector3(0, -0.7, -0.7))), a)
			g.l = v(6.4, 5.0, 3.0)
			if sty == "fs":
				g.r = v(-6.0, 9.0, -0.6)
				g.l = v(5.0, 7.0, 5.0)
			elif c.pose == "vault" or sty == "sp":
				g.r = v(-2.0, 9.0, 4.0)
				g.rq = IK.aim(Vector3(0.05, lerpf(-0.95, -0.55, a), lerpf(0.1, 0.85, a)), Vector3(0, 0.6, 0.6))
				_two(g, 7.0)
			elif sty in ["2h", "gs"]:
				g.l = g.r + (Basis(g.rq) * Vector3(0, 0, -1)) * 4.6 * U
			o.fl = v(2.2, 5.0, 3.0)
			o.fr = v(-2.4, 1.4, -4.4)
			o.pl = 0.4
			o.pr = 0.9
			o.blend = 0.08
		"couch":     # 平舉重劍（Swings 的 couch）：花 T 秒從 from 走到 to。0～1 往後收、蹲低，1～2 整個人往前壓出去，run 是邊跑邊舉著
			var w := smoothstep(0.0, 1.0, t / c.T)
			var f := HeroAnim._swing(p, g, {"anim": "couch"}, lerpf(c.from, c.to, w), sty)
			if c.has("run"):
				g.hp.y += 0.30 * U * absf(sin(time * 13.0))
				g.r += v(sin(time * 59.0), cos(time * 53.0), 0) * 0.10
				o.cycle = true
			o.wl = f[0]
			o.wr = f[1]
			o.blend = 0.06
		"bury":      # 重劍斜插進地裡當牆（Swings 的 brace）：花 T 秒從 from 走到 to，再撐在那裡
			var w := clampf(t / c.T, 0.0, 1.0)
			var f := HeroAnim._swing(p, g, {"anim": "brace"}, lerpf(c.from, c.to, w * w if c.from < 1.0 else 1.0 - (1.0 - w) * (1.0 - w)), sty)
			g.hp.y += 0.10 * U * sin(time * 2.4)
			if c.has("shove"):      # 整把劍被壓得一直抖，兩腳貼著地往後滑
				g.r += v(sin(time * 71.0), cos(time * 67.0), 0) * 0.28 * (1.0 - w)
				o.fl = v(f[0].x, 0.0, f[0].y)
				o.fr = v(f[1].x, 0.0, f[1].y)
				o.pl = 0.0
				o.pr = 0.0
			o.wl = f[0]
			o.wr = f[1]
			o.blend = 0.05
		"lock":      # 纏劍：劍壓在對方的武器上，整個人往前頂著，手一直在抖
			var a := smoothstep(0.0, 0.14, t)
			HeroAnim._loco(p, b, g, sty, spd, vf, vs, time, dt)
			var j := Vector3(sin(time * 57.0), cos(time * 49.0), 0) * 0.14 * U
			g.hp = g.hp.lerp(v(0, -2.6, 2.2), a)
			g.hr = IK.eul(12 * a, -12 * a, 0)
			g.tr = IK.eul(16 * a, -20 * a, 0)
			g.ne = IK.eul(-14 * a, 26 * a, 0)
			g.r = g.r.lerp(v(-1.2, 4.6, 9.4) + j, a)
			g.rq = IK.aim(Vector3(0.42, 0.46, 0.78), Vector3(-0.3, 0.8, -0.4))
			if p.has_shield():
				g.l = g.l.lerp(v(4.4, 3.6, 7.6), a)
				g.lq = HeroAnim._shield(Vector3(0.3, 0.1, 1))
			else:
				g.l = g.l.lerp(v(1.6, 5.4, 8.6) + j, a)      # 左手也頂上去壓著
			o.wl = Vector2(2.4, 5.0) * U
			o.wr = Vector2(-2.6, -4.2) * U
			o.blend = 0.08
			o.cycle = true
		"clang":     # 叫陣：盾立起來，用劍身敲三下
			var beat := 0.0
			for at in [0.18, 0.40, 0.62]:
				beat = maxf(beat, 1.0 - clampf(absf(t - at) / 0.11, 0.0, 1.0))
			beat = smoothstep(0.0, 1.0, beat)
			var a := smoothstep(0.0, 0.10, t) * (1.0 - smoothstep(0.82, 1.0, u))
			HeroAnim._loco(p, b, g, sty, spd, vf, vs, time, dt)
			g.hp = g.hp.lerp(v(0, -1.6, 0.6), a)
			g.tr = IK.eul((4 - 6 * beat) * a, (-10 + 16 * beat) * a, 0)
			g.ne = IK.eul(-10 * a, (6 - 10 * beat) * a, 0)
			g.l = g.l.lerp(v(2.6, 5.6, 7.8 - 0.8 * beat), a)
			g.lq = HeroAnim._shield(Vector3(0.12, 0.06, 1))
			g.r = g.r.lerp(v(-7.6, 7.4, 5.0).lerp(v(-2.6, 6.6, 9.6), beat), a)
			g.rq = IK.aim(Vector3(0.1, 0.75, 0.65).lerp(Vector3(0.86, 0.42, 0.28), beat), Vector3(0, -0.4, 0.9))
			o.wl = Vector2(3.0, 2.6) * U
			o.wr = Vector2(-3.0, -2.6) * U
			o.blend = 0.08
		"wall", "guard":
			HeroAnim._loco(p, b, g, sty, spd, vf, vs, time, dt)
			HeroAnim._block(p, g, sty)
			g.hp.y -= 0.07 * smoothstep(0.0, 0.15, t)
			if c.pose == "wall" and p.has_shield():
				g.tr = IK.eul(18, -14, 0)
				g.ne = IK.eul(-14, 16, 0)
				g.l.y -= 0.9 * U
			o.blend = 0.06
			o.wl = Vector2(3.0, 3.6) * U
			o.wr = Vector2(-3.2, -3.4) * U
			o.cycle = true
		"half":      # 半劍：右手在柄、左手握劍刃中段，貼著腰蓄勢
			g.hp = v(-0.2, -2.0, -1.6)
			g.hr = IK.eul(6, -24, 0)
			g.tr = IK.eul(8, -30, 0)
			g.ne = IK.eul(-6, 50, 0)
			g.r = v(-6.2, 6.6, 0.6) + v(sin(time * 51.0), cos(time * 47.0), 0) * 0.07
			g.rq = IK.aim(Vector3(0.62, 0.12, 0.78), Vector3.UP)
			_two(g, 8.0)
			o.wl = Vector2(2.6, 4.0) * U
			o.wr = Vector2(-2.8, -3.8) * U
		"whirl":     # 帶著劍轉
			b.spin = fposmod(t * 13.0, TAU)
			g.hp = v(0, -2.0, 0)
			g.hr = IK.eul(4, 0, 6)
			g.tr = IK.eul(8, 8, 0)
			g.ne = IK.eul(-6, 10, 0)
			g.r = v(-3.4, 2.6 + sin(t * 6.0), 8.6)
			g.rq = IK.aim(Vector3(-0.55, 0.05, 0.84), Vector3.UP)      # 劍面朝上，刃口劃圈
			g.l = g.r + (Basis(g.rq) * Vector3(0, 0, -1)) * 5.6 * U
			o.cycle = true
			o.blend = 0.04
			o.wl = Vector2(3.0, 1.4) * U
			o.wr = Vector2(-3.0, -1.4) * U
		"brace":     # 槍尾抵地
			var rc: float = p.recoil * 1.8
			g.hp = v(0, -4.2, -0.8 - rc * 0.4)
			g.hr = IK.eul(10, -20, 0)
			g.tr = IK.eul(16, -18, 0)
			g.ne = IK.eul(-18, 36, 0)
			g.r = v(-5.0, -2.6, -1.0 - rc)
			g.rq = IK.aim(Vector3(0.50, 0.62, 0.72), Vector3.UP)
			_two(g, 9.5)
			o.wl = Vector2(2.4, 5.4) * U
			o.wr = Vector2(-2.6, -5.2) * U
		"lance":
			g.hp = v(0, -2.8, 2.0)
			g.hr = IK.eul(26, -8, 0)
			g.tr = IK.eul(12, -10, 0)
			g.ne = IK.eul(-30, 16, 0)
			g.r = v(-4.6, 1.2, 3.0)
			g.rq = IK.aim(Vector3(0.24, 0.66, 0.78), Vector3.UP)
			_two(g, 7.5)
			o.fl = v(2.0, 1.0, 7.4)
			o.fr = v(-2.0, 2.0, -8.0)
			o.pr = 0.9
			o.blend = 0.05
		"gaff":      # 穿挑：人在槍尖上，後手往下壓、前手往上抬，整根槍從身前甩過頭頂
			var a: float = p.gaff_at() if p.has_method("gaff_at") else 0.3
			var k := smoothstep(0.2, 1.7, a)
			g.hp = v(0, lerpf(-3.4, -1.2, k), lerpf(1.2, -1.6, k))
			g.hr = IK.eul(lerpf(18, -16, k), -8, 0)
			g.tr = IK.eul(lerpf(16, -24, k), -8, 0)
			g.ne = IK.eul(lerpf(-14, 30, k), 12, 0)
			g.r = v(-4.0, 0.6, 2.6).lerp(v(-2.6, 11.4, 1.2), k)
			g.rq = IK.aim(Vector3(0.04, sin(a), cos(a)), Vector3(0, cos(a), -sin(a)))
			_two(g, 7.0)
			o.wl = Vector2(2.6, 5.2) * U
			o.wr = Vector2(-2.8, -5.0) * U
			o.blend = 0.05
		"press":     # 壓槍：槍桿橫著壓下去，整個人的重量都在上面
			var s := smoothstep(0.0, 0.12, t)
			var j := Vector3(sin(time * 43.0), cos(time * 37.0), 0) * 0.10 * U
			g.hp = v(0, -5.4 * s, 1.8 * s)
			g.hr = IK.eul(24 * s, -14 * s, 0)
			g.tr = IK.eul(26 * s, -12 * s, 0)
			g.ne = IK.eul(-22 * s, 18 * s, 0)
			g.r = v(-4.0, 9.0, 4.0).lerp(v(-3.2, 8.4, 4.6), s) + j
			g.rq = IK.aim(Vector3(lerpf(0.0, 0.30, s), 0.62, 0.72), Vector3.UP)      # 上半身往前壓了五十度，槍要抬回來才是平的
			_two(g, 9.0)
			o.wl = Vector2(2.6, 6.0) * U
			o.wr = Vector2(-3.0, -4.6) * U
			o.blend = 0.06
		"throw":
			var w := smoothstep(0.0, 0.14, t)
			var s := smoothstep(0.14, 0.24, t)
			g.hr = IK.eul(6 * s, lerpf(-14 * w, 14, s), 0)
			g.tr = IK.eul(lerpf(-8 * w, 16, s), lerpf(-26 * w, 28, s), 0)
			g.ne = IK.eul(-6, lerpf(30 * w, -30, s), 0)
			g.hp = v(0, -1.0, lerpf(-1.0, 1.6, s))
			g.r = v(-6.0, 9.6, -3.4).lerp(v(2.0, 3.0, 9.0), s)
			g.rq = IK.aim(Vector3(0, 0.3, 0.95), Vector3.UP)
			g.l = v(6.4, 3.6, 5.0).lerp(v(7.0, 1.0, -1.0), s)
			o.wl = Vector2(2.6, 3.6) * U
			o.wr = Vector2(-2.6, -3.0) * U
		"flip":      # 後空翻
			var e := smoothstep(0.0, 0.92, u)
			g.hr = Quaternion(Vector3.RIGHT, -e * TAU)
			g.hp = v(0, -2.0 * sin(PI * u), 0)
			g.tr = IK.eul(40 * sin(PI * u), 0, 0)
			g.ne = IK.eul(20 * sin(PI * u), 0, 0)
			g.r = v(-6.0, 0.0, 5.4)
			g.l = v(6.0, 0.0, 5.4)
			b.frame(g)
			o.fl = b.tuck(v(2.2, -6.4, 3.6))
			o.fr = b.tuck(v(-2.2, -6.8, 2.6))
			o.pl = -e * TAU
			o.pr = -e * TAU
			o.blend = 0.05
		"bow", "hop":
			HeroAnim._loco(p, b, g, sty, spd, vf, vs, time, dt)
			var dr: float = maxf(0.01, c.get("draw", 0.3))
			var shot: bool = p.since_fire < 0.5
			var re := clampf(p.since_fire / dr, 0.0, 1.0)
			var d := 1.0 if p.since_fire > 1.0 and t > dr else (clampf(t / dr, 0.0, 1.0) if p.since_fire > 1.0 else re)
			if p.weapon_id() == "bow":
				p.draw_t = d
				HeroAnim._bow(p, b, g, d, shot and p.since_fire < 0.05, p.since_fire)
			if c.pose == "hop":
				g.hr = g.hr * IK.eul(-14 * sin(PI * u), 0, 0)
				o.fl = v(2.4, 3.4 * sin(PI * u), 3.6)
				o.fr = v(-2.4, 2.0 * sin(PI * u), -2.8)
			o.cycle = c.pose == "bow"
			o.blend = 0.06
			o.wl = Vector2(2.0, 3.4) * U
			o.wr = Vector2(-2.6, -3.0) * U
		"plant":
			var w := smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.75, 1.0, u))
			g.hp = v(0, -5.6 * w, 0)
			g.hr = IK.eul(12 * w, 0, 0)
			g.tr = IK.eul(38 * w, 0, 0)
			g.ne = IK.eul(-10 * w, 0, 0)
			g.r = v(-3.0, -5.0 * w, 9.0)
			g.l = v(3.0, -5.0 * w, 9.4)
			g.rq = IK.aim(Vector3(0.9, 0.12, 0.3), Vector3.UP)
			o.wl = Vector2(2.6, 4.4) * U
			o.wr = Vector2(-2.6, -4.0) * U
			o.blend = 0.12
		"cast":      # 左手順著刀身抹過去
			var s := smoothstep(0.08, 0.4, t)
			g.hr = IK.eul(2, -10, 0)
			g.tr = IK.eul(4, -12, 0)
			g.ne = IK.eul(10, 12, 0)
			g.r = v(-4.0, 4.6, 6.4)
			g.rq = IK.aim(Vector3(0.82, 0.55, 0.14), Vector3(0, 0.2, -1))
			g.l = g.r + (Basis(g.rq) * Vector3(0, 0, 1)) * lerpf(2.0, 15.0, s) * U
			g.hp = v(0, -0.6, 0)
		"float":     # 浮在月下，刀高舉過頭
			var s := smoothstep(0.0, 0.5, t) if c.get("aim", "") != "" else 1.0
			var sw := sin(time * 2.2)
			g.hp = v(0, 0.6 * sw, 0)
			g.hr = IK.eul(-6, 0, 0)
			g.tr = IK.eul(-10, 0, 0)
			g.ne = IK.eul(12, 0, 0)
			g.r = v(-5.0, 2.0, 6.0).lerp(v(-2.6, 13.4, 2.6), s)
			g.rq = IK.aim(Vector3(0.2, 0.5, 0.84), Vector3.UP).slerp(IK.aim(Vector3(0.12, 0.98, 0.1), Vector3(0, 0.1, -1)), s)
			g.l = v(6.0, 2.0, 4.0).lerp(v(9.6, 3.4 + sw, 1.0), s)
			o.fl = v(1.8, 0.8, 2.4)
			o.fr = v(-1.8, -0.6, -1.8)
			o.pl = 0.6
			o.pr = 0.8
			o.blend = 0.16
		_:      # 拳的架式與抓投
			Grips.pose(p, b, g, c, t, u, time, o)
	if c.get("left", false) and c.pose != "wind":      # 左手出招：整個姿勢左右對調
		Swings.mirror(g)
		var wl: Vector2 = o.wl
		o.wl = Vector2(-o.wr.x, o.wr.y)
		o.wr = Vector2(-wl.x, wl.y)
	return o
