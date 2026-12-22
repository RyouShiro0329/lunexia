class_name PlayerAnim
## 玩家各狀態的姿勢。每格算出各關節的目標角度，交給 Rig 平滑靠近。
## 角度慣例：rx 負值＝往前抬；右手在 -x 側；hand_r / hand_l 是武器掛點；shield 是盾的掛點

static func apply(p: PlayerActor, dt: float) -> void:
	var tg := {}
	var t := p.t
	var s := p.state
	var hy := 0.0
	var k := 1.0 - exp(-16.0 * dt)
	var w := p.wdef()
	var kind: String = w.type
	var shield := p.has_shield()
	if s in ["idle", "run", "block", "draw", "reload", "shot"]:
		var m := clampf(p.spd / PlayerActor.RUN_SPEED, 0.0, 1.0)
		if s != "run" and s != "idle":
			m = clampf(p.spd / 2.2, 0.0, 1.0) * 0.6
		var sn := sin(p.ph)
		var br := sin(p.world.time * 2.0) * 0.03
		tg["legUL"] = Vector3(lerpf(-0.12, -sn * 0.95, m), 0, 0.04)
		tg["legUR"] = Vector3(lerpf(0.14, sn * 0.95, m), 0, -0.04)
		tg["legLL"] = Vector3(lerpf(0.15, 0.3 + 0.9 * maxf(0.0, sin(p.ph - 1.9)), m), 0, 0)
		tg["legLR"] = Vector3(lerpf(0.2, 0.3 + 0.9 * maxf(0.0, sin(p.ph - 1.9 + PI)), m), 0, 0)
		tg["hips"] = Vector3(0.16 * m, lerpf(-0.3, sn * 0.12, m), 0)
		tg["torso"] = Vector3(0.08 * m + br, lerpf(-0.12, -sn * 0.22, m), 0)
		tg["head"] = Vector3(-0.1 * m, lerpf(0.4, sn * 0.1, m), 0)
		tg["armUL"] = Vector3(lerpf(0.05, sn * 0.8, m), 0, 0.12)
		tg["armLL"] = Vector3(lerpf(-0.3, -0.9, m), 0, 0)
		hy = -0.04 - absf(cos(p.ph)) * 0.05 * m
		if kind == "melee":
			tg["armUR"] = Vector3(lerpf(-0.5, -0.35 - sn * 0.25, m), 0, -0.25)
			tg["armLR"] = Vector3(lerpf(-1.15, -1.2, m), 0, 0)
			tg["hand_r"] = Vector3(lerpf(-0.25, -0.1, m), 0, lerpf(0.25, 0.0, m))
			if shield:
				tg["armUL"] = Vector3(lerpf(-0.25, -0.2 + sn * 0.3, m), 0, 0.2)
				tg["armLL"] = Vector3(-0.9, 0, 0)
		elif kind == "bow":
			tg["armUL"] = Vector3(lerpf(-0.35, -0.3 + sn * 0.25, m), 0, 0.15)
			tg["armLL"] = Vector3(-0.7, 0, 0)
			tg["hand_l"] = Vector3(0, 0, 0.3)
			tg["armUR"] = Vector3(lerpf(0.0, -sn * 0.6, m), 0, -0.1)
			tg["armLR"] = Vector3(lerpf(-0.3, -0.8, m), 0, 0)
		else:
			tg["armUR"] = Vector3(-0.3, 0, -0.15)
			tg["armLR"] = Vector3(-1.1, 0, 0)
			tg["hand_r"] = Vector3(1.0, 0.5, 0)
			tg["armUL"] = Vector3(-0.8, 0, -0.45)
			tg["armLL"] = Vector3(-0.9, 0, 0)
		if s == "block":
			k = 1.0 - exp(-30.0 * dt)
			tg["torso"] = Vector3(0.12, 0.25 if shield else -0.2, 0)
			tg["hips"] = Vector3(0.1, 0, 0)
			tg["head"] = Vector3(0, -0.2 if shield else 0.2, 0)
			hy -= 0.08
			if shield:
				tg["armUL"] = Vector3(-0.75, 0, -0.3)
				tg["armLL"] = Vector3(-1.1, 0, 0)
				tg["shield"] = Vector3(1.85, -1.57, 0)
				tg["armUR"] = Vector3(-0.2, 0, -0.5)
				tg["armLR"] = Vector3(-1.2, 0, 0)
			else:
				tg["armUR"] = Vector3(-1.25, 0.5, -0.2)
				tg["armLR"] = Vector3(-0.95, 0, 0)
				tg["hand_r"] = Vector3(0.6, 0, 1.15)
				tg["armUL"] = Vector3(-1.0, 0, -0.5)
				tg["armLL"] = Vector3(-1.2, 0, 0)
		elif s == "draw":
			var d := p.draw_t
			tg["torso"] = Vector3(0, -0.85, 0)
			tg["hips"] = Vector3(0, -0.45, 0)
			tg["head"] = Vector3(0, 1.15, 0)
			tg["armUL"] = Vector3(0, 0, 1.45)
			tg["armLL"] = Vector3(0, 0, 0.1)
			tg["hand_l"] = Vector3(0, 1.57, 1.57)
			tg["armUR"] = Vector3(-1.3, lerpf(1.5, 0.9, d), -0.3)
			tg["armLR"] = Vector3(lerpf(-0.5, -1.9, d), 0, 0)
		elif s == "reload":
			var u := sin(t * 9.0)
			tg["torso"] = Vector3(0.35, 0, 0)
			tg["head"] = Vector3(0.3, 0, 0)
			tg["armUR"] = Vector3(-0.5, 0, -0.1)
			tg["armLR"] = Vector3(-0.9, 0, 0)
			tg["hand_r"] = Vector3(0.2, 0.3, 0)
			tg["armUL"] = Vector3(-0.9 + u * 0.25, 0, -0.5)
			tg["armLL"] = Vector3(-1.0 - u * 0.3, 0, 0)
		elif s == "shot" and kind == "gun":
			k = 1.0 - exp(-30.0 * dt)
			var rc := 1.0 - smoothstep(0.0, 0.3, t)
			tg["torso"] = Vector3(-0.12 * rc, -0.35, 0)
			tg["head"] = Vector3(0, 0.3, 0)
			tg["armUR"] = Vector3(-1.0 - 0.3 * rc, 0, -0.1)
			tg["armLR"] = Vector3(-0.55, 0, 0)
			tg["hand_r"] = Vector3(1.55, 0.35, 0)
			tg["armUL"] = Vector3(-1.3, 0, -0.55)
			tg["armLL"] = Vector3(-0.3, 0, 0)
		elif s == "shot":
			tg["torso"] = Vector3(0, -0.85, 0)
			tg["hips"] = Vector3(0, -0.45, 0)
			tg["head"] = Vector3(0, 1.15, 0)
			tg["armUL"] = Vector3(0, 0, 1.45)
			tg["hand_l"] = Vector3(0, 1.57, 1.57)
			tg["armUR"] = Vector3(-1.3, 0.6, -0.6)
			tg["armLR"] = Vector3(-0.6, 0, 0)
	elif s == "atk" or s == "ready":
		k = 1.0 - exp(-34.0 * dt)
		var a := p.atk
		if s == "ready":      # 蓄力：停在重擊舉到最高的那一刻
			a = Weapons.heavy_attack(w, maxi(1, p.charge_stage))
			t = a.a0 - 0.02
			k = 1.0 - exp(-13.0 * dt)
		var u: float = t / a.dur
		var wu := smoothstep(0.0, a.a0 / a.dur, u)
		var sw := smoothstep(a.a0 / a.dur, a.a1 / a.dur, u)
		var rc := smoothstep(a.a1 / a.dur + 0.08, 1.0, u)
		match a.anim:
			"l1":
				var ry := lerpf(lerpf(0.1, -0.75, wu), 2.35, sw)
				tg["torso"] = Vector3(0.12, lerpf(lerpf(0.0, -0.75, wu), 0.75, sw) * (1.0 - rc * 0.6), 0)
				tg["armUR"] = Vector3(0.1, ry - rc * 0.9, lerpf(-1.15, -1.4, wu) + rc * 0.4)
				tg["armLR"] = Vector3(lerpf(-0.9, -0.15, sw), 0, 0)
				tg["hand_r"] = Vector3(lerpf(0.5, 1.25, sw), 0, 0)
				tg["armUL"] = Vector3(0.5, 0, 0.5)
				tg["armLL"] = Vector3(-0.9, 0, 0)
				tg["hips"] = Vector3(0.1, lerpf(-0.3, 0.35, sw), 0)
				tg["legUL"] = Vector3(-0.6 * sw + 0.1, 0, 0.1)
				tg["legLL"] = Vector3(0.5 * sw, 0, 0)
				tg["legUR"] = Vector3(0.45, 0, -0.1)
				tg["legLR"] = Vector3(0.3, 0, 0)
				hy = -0.1 * sw
			"l2":
				var ry := lerpf(lerpf(2.0, 2.5, wu), -0.45, sw)
				tg["torso"] = Vector3(0.12, lerpf(lerpf(0.5, 0.8, wu), -0.7, sw) * (1.0 - rc * 0.6), 0)
				tg["armUR"] = Vector3(0.1, ry + rc * 0.5, -1.35 + rc * 0.5)
				tg["armLR"] = Vector3(lerpf(-1.3, -0.15, sw), 0, 0)
				tg["hand_r"] = Vector3(lerpf(0.6, 1.3, sw), 0, 0)
				tg["armUL"] = Vector3(0.4, 0, 0.7)
				tg["armLL"] = Vector3(-0.6, 0, 0)
				tg["hips"] = Vector3(0.1, lerpf(0.35, -0.3, sw), 0)
				tg["legUR"] = Vector3(-0.6 * sw + 0.1, 0, -0.1)
				tg["legLR"] = Vector3(0.5 * sw, 0, 0)
				tg["legUL"] = Vector3(0.45, 0, 0.1)
				tg["legLL"] = Vector3(0.3, 0, 0)
				hy = -0.1 * sw
			"hv":
				tg["torso"] = Vector3(lerpf(lerpf(0.0, -0.38, wu), 0.62, sw) * (1.0 - rc * 0.7), lerpf(-0.3, 0.1, sw), 0)
				tg["armUR"] = Vector3(lerpf(lerpf(-0.6, -3.0, wu), -0.75, sw), 0, -0.2)
				tg["armLR"] = Vector3(lerpf(lerpf(-1.0, -0.7, wu), -0.1, sw), 0, 0)
				tg["hand_r"] = Vector3(lerpf(lerpf(0.2, -0.2, wu), 1.15, sw), 0, 0)
				tg["armUL"] = Vector3(lerpf(lerpf(-0.3, -2.6, wu), -0.9, sw), 0, 0.25)
				tg["armLL"] = Vector3(-0.9, 0, 0)
				tg["head"] = Vector3(lerpf(-0.2, 0.1, sw), 0, 0)
				tg["hips"] = Vector3(lerpf(-0.05, 0.25, sw), 0, 0)
				tg["legUL"] = Vector3(lerpf(0.1, -0.9, sw), 0, 0.08)
				tg["legLL"] = Vector3(0.75 * sw, 0, 0)
				tg["legUR"] = Vector3(lerpf(0.0, 0.55, sw), 0, -0.08)
				tg["legLR"] = Vector3(0.25 + 0.3 * sw, 0, 0)
				hy = -0.2 * sw * (1.0 - rc)
			"stab":
				tg["torso"] = Vector3(lerpf(0.0, 0.4, sw), lerpf(lerpf(0.0, -0.7, wu), 0.5, sw) * (1.0 - rc), 0)
				tg["armUR"] = Vector3(lerpf(lerpf(-0.4, 0.5, wu), -1.5, sw), 0, -0.15)
				tg["armLR"] = Vector3(lerpf(lerpf(-1.0, -1.7, wu), -0.05, sw), 0, 0)
				tg["hand_r"] = Vector3(1.5, 0, 0)
				tg["armUL"] = Vector3(0.6 * sw, 0, 0.4)
				tg["armLL"] = Vector3(-0.8, 0, 0)
				tg["hips"] = Vector3(0.25 * sw, 0, 0)
				tg["legUL"] = Vector3(-1.0 * sw, 0, 0.08)
				tg["legLL"] = Vector3(0.8 * sw, 0, 0)
				tg["legUR"] = Vector3(0.6 * sw, 0, -0.08)
				tg["legLR"] = Vector3(0.3, 0, 0)
				hy = -0.22 * sw * (1.0 - rc)
			"bash":
				tg["torso"] = Vector3(0.25 * sw, lerpf(lerpf(0.2, 0.6, wu), -0.5, sw) * (1.0 - rc), 0)
				tg["armUL"] = Vector3(lerpf(-0.7, -1.5, sw), 0, lerpf(-0.3, -0.1, sw))
				tg["armLL"] = Vector3(lerpf(-1.3, -0.25, sw), 0, 0)
				tg["shield"] = Vector3(lerpf(1.9, 1.7, sw), -1.57, 0)
				tg["armUR"] = Vector3(0.3, 0, -0.5)
				tg["armLR"] = Vector3(-1.0, 0, 0)
				tg["hips"] = Vector3(0.2 * sw, 0, 0)
				tg["legUL"] = Vector3(-0.8 * sw, 0, 0.08)
				tg["legLL"] = Vector3(0.6 * sw, 0, 0)
				tg["legUR"] = Vector3(0.5 * sw, 0, -0.08)
				tg["legLR"] = Vector3(0.3, 0, 0)
				hy = -0.15 * sw * (1.0 - rc)
	elif s == "roll":
		k = 1.0 - exp(-30.0 * dt)
		var u := clampf(t / 0.55, 0.0, 1.0)
		var tu := smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.8, 1.0, u))
		tg["torso"] = Vector3(0.9 * tu, 0, 0)
		tg["head"] = Vector3(0.6 * tu, 0, 0)
		tg["legUL"] = Vector3(-2.0 * tu, 0, 0.1)
		tg["legUR"] = Vector3(-2.0 * tu, 0, -0.1)
		tg["legLL"] = Vector3(2.2 * tu, 0, 0)
		tg["legLR"] = Vector3(2.2 * tu, 0, 0)
		tg["armUL"] = Vector3(-1.1 * tu, 0, 0.2)
		tg["armUR"] = Vector3(-1.0 * tu, 0, -0.5)
		tg["armLL"] = Vector3(-1.6 * tu, 0, 0)
		tg["armLR"] = Vector3(-1.3 * tu, 0, 0)
		tg["hand_r"] = Vector3(0.9, 0, 0)
		hy = -0.48 * tu
	elif s == "hurt" or s == "down":
		var u := smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.75, 1.05, t)) if s == "down" else sin(clampf(t / 0.4, 0.0, 1.0) * PI)
		tg["torso"] = Vector3(-0.45 * u, 0.3 * u, 0)
		tg["head"] = Vector3(-0.4 * u, 0, 0)
		tg["armUL"] = Vector3(-0.4, 0, 0.7 * u)
		tg["armUR"] = Vector3(-0.5, 0, -0.6 * u)
		tg["armLL"] = Vector3(-0.5, 0, 0)
		tg["armLR"] = Vector3(-0.9, 0, 0)
		tg["legUL"] = Vector3(-0.3 * u, 0, 0.1)
		tg["legUR"] = Vector3(0.3 * u, 0, -0.1)
		tg["legLL"] = Vector3(0.5 * u, 0, 0)
		tg["legLR"] = Vector3(0.5 * u, 0, 0)
		if s == "down":
			tg["hips"] = Vector3(-1.35 * u, 0, 0)
			tg["legUL"] = Vector3(-0.9 * u, 0, 0.15)
			tg["legLL"] = Vector3(1.1 * u, 0, 0)
			hy = -0.62 * u
		else:
			tg["hips"] = Vector3(-0.18 * u, 0, 0)
	elif s == "dead":
		k = 1.0 - exp(-7.0 * dt)
		tg["hips"] = Vector3(-1.5, 0, 0.1)
		tg["torso"] = Vector3(-0.1, 0.2, 0)
		tg["head"] = Vector3(-0.3, 0.5, 0)
		tg["armUL"] = Vector3(-0.2, 0, 1.3)
		tg["armUR"] = Vector3(0, 0, -1.0)
		tg["armLL"] = Vector3(-0.3, 0, 0)
		tg["armLR"] = Vector3(-0.4, 0, 0)
		tg["legUL"] = Vector3(-0.2, 0, 0.25)
		tg["legUR"] = Vector3(0.15, 0, -0.2)
		tg["legLL"] = Vector3(0.5, 0, 0)
		tg["legLR"] = Vector3(0.1, 0, 0)
		tg["hand_r"] = Vector3(1.2, 0, 0)
		hy = -0.74 * smoothstep(0.0, 0.5, t)
	elif s == "heal":
		tg["hips"] = Vector3(0.25, 0, 0)
		tg["torso"] = Vector3(0.3, 0.3, 0)
		tg["head"] = Vector3(0.35, -0.3, 0)
		tg["legUL"] = Vector3(-1.45, 0, 0.1)
		tg["legLL"] = Vector3(1.5, 0, 0)
		tg["legUR"] = Vector3(0.15, 0, -0.1)
		tg["legLR"] = Vector3(1.5, 0, 0)
		tg["armUL"] = Vector3(-0.9, 0, -0.5)
		tg["armLL"] = Vector3(-1.3 + sin(t * 14.0) * 0.2, 0, 0)
		tg["armUR"] = Vector3(-0.5, 0, 0.1)
		tg["armLR"] = Vector3(-1.4, 0, 0)
		tg["hand_r"] = Vector3(1.1, 0, 0.6)
		hy = -0.4
	if w.get("two_hand", false) and s in ["idle", "run", "block", "atk", "ready"] and tg.has("armUR"):
		# 雙手武器：左手跟著右手握在劍柄上
		var r: Vector3 = tg["armUR"]
		tg["armUL"] = Vector3(r.x - 0.15, r.y * 0.45 - 0.35, -0.45 - r.z * 0.2)
		tg["armLL"] = Vector3(tg.get("armLR", Vector3.ZERO).x - 0.35, 0, 0)
	var rig := p.rig
	rig.pose(tg, k)
	if s == "roll":       # 翻滾是整圈，不走平滑
		rig.set_rot("hips", Vector3(clampf(t / 0.55, 0.0, 1.0) * TAU, 0, 0))
	elif absf(rig.get_rot("hips").x) > 4.0:
		rig.set_rot("hips", Vector3.ZERO)
	var h: Node3D = rig.joints["hips"]
	h.position.y += (rig.rest_y("hips") + hy - h.position.y) * k
