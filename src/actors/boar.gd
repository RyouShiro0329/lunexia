class_name Boar
extends Enemy
## 污染野豬（受魔礦石粉塵污染而變異的野豬）：繞行、刨地預警後直線衝鋒、近身甩頭。衝鋒撞到樹或岩石會暈眩。

const TREE := ["b_body", [["b_head"], ["b_fUL", [["b_fLL"]]], ["b_fUR", [["b_fLR"]]], ["b_hUL", [["b_hLL"]]], ["b_hUR", [["b_hLR"]]]]]

var home: Vector2
var side := 1.0
var ph := 0.0
var spd := 0.0
var cd := 1.0
var wander := Vector2.ZERO
var wander_t := 0.0
var hit_done := false
var charge_dist := 0.0
var run := 0.0
var target = null

func _init(w, p: Vector2, index: int) -> void:
	world = w
	name = "污染野豬"
	pos = p
	home = p
	wander = p
	side = 1.0 if index % 2 == 0 else -1.0
	yaw = index * 1.7
	cd = 0.6 + 0.3 * index
	rig = Rig.new(TREE, ModelLib.make_mats(-1, 1.0))
	_place()

func _place() -> void:
	var f := facing()
	rig.root.position = Forest.ground(pos.x, pos.y)
	var sl := (Forest.height(pos.x + f.x * 0.6, pos.y + f.y * 0.6) - Forest.height(pos.x - f.x * 0.6, pos.y - f.y * 0.6)) / 1.2
	rig.root.rotation = Vector3(-atan(sl) * 0.8, yaw, 0)

func velocity() -> Vector2:
	return facing() * spd if state == "charge" else Vector2.ZERO

func warning() -> bool:
	return state == "tele" or state == "charge"

func stagger() -> void:
	if alive() and state != "stun":
		set_state("flinch")

func take_hit(info: Dictionary) -> void:
	if not alive():
		return
	var d: Vector2 = info.dir
	var front := -d.dot(facing())
	var src = info.get("src")
	var mul := 1.0
	var txt := ""
	var kind := ""
	if state == "stun" or state == "skid" or state == "flinch":
		mul = 1.5
		txt = "破綻"
		kind = "y"
		if src != null and src.profile.has_skill("execute"):
			mul += 0.5
	elif front > 0.55:
		mul = info.get("skull", 0.6)
		if mul < 1.0:
			txt = "顱骨"
			kind = "d"
	elif front < -0.2:
		mul = info.get("back", 1.25)
		if mul >= 2.0:
			txt = "背刺"
			kind = "y"
	if info.get("counter", false):
		txt = "反擊"
		kind = "y"
	var heavy: bool = info.get("heavy", false)
	var dmg := roundi(info.dmg * mul * randf_range(0.92, 1.08))
	hp -= dmg
	flash = 1.0
	world.hitstop(0.12 if heavy else 0.06)
	world.add_shake(0.35 if heavy else 0.16)
	Sfx.play("thud" if info.get("blunt", false) else "cut")
	if randf() < 0.6:
		Sfx.play("squeal")
	var g := Forest.ground(pos.x, pos.y)
	if not info.get("blunt", false):
		world.fx.blood(g + Vector3(-d.x * 0.4, 0.8, -d.y * 0.4), 12 if heavy else 7, d)
	world.say(g + Vector3(0, 1.5, 0), ("%s %d" % [txt, dmg]) if txt != "" else str(dmg), kind)
	pos += d * (0.5 if heavy else 0.18)
	if hp <= 0.0:
		hp = 0.0
		set_state("dead")
		rig.set_flag(0.0)
		world.fx.dust(pos.x, pos.y, 8, 0.5)
		Sfx.play("thud")
		world.on_enemy_killed(self, src)
	elif info.get("stun", 0.0) > 0.0:
		set_state("stun")
		world.say(g + Vector3(0, 1.9, 0), "暈眩", "y")
	elif heavy or state == "tele" or state == "gore":
		if state != "stun":
			set_state("flinch")
	elif state == "roam" or state == "stalk":
		set_state("stalk")
		cd = minf(cd, 0.5)

func step(dt: float) -> void:
	t += dt
	cd -= dt
	flash = maxf(0.0, flash - dt * 5.0)
	rig.set_hit(flash)
	if state == "dead":
		_pose(dt)
		return
	if target == null or not target.alive() or state == "roam" or state == "stalk":
		target = world.nearest_player(pos)
	var has := target != null
	var dv: Vector2 = (target.pos - pos) if has else Vector2(0, 1)
	var d := maxf(dv.length(), 0.001)
	var f := facing()
	var sp := 0.0
	var turn := 0.0
	var ty := yaw
	match state:
		"roam":
			wander_t -= dt
			if wander_t < 0.0:
				wander_t = randf_range(2, 6)
				var a := randf() * TAU
				wander = home + Vector2(cos(a), sin(a)) * randf_range(0, 6)
			var wv := wander - pos
			if wv.length() > 0.6:
				ty = atan2(wv.x, wv.y)
				sp = 1.1
				turn = 2.0
			if has and (d < 13.0 or hp < max_hp):
				set_state("stalk")
				cd = randf_range(0.8, 1.6)
				Sfx.play("grunt")
		"stalk":
			ty = atan2(dv.x, dv.y)
			turn = 3.2
			if not has:
				set_state("roam")
			else:
				if d > 9.0:
					sp = 2.4
				elif d < 4.2 and d > 2.1:
					sp = -1.2
				elif cd > 0.7:
					sp = 1.5
					ty += side * 1.2
				else:
					sp = 1.2 if d > 2.2 else 0.0
				var fc := dv.dot(f) / d
				if d < 2.3 and fc > 0.6 and cd < 0.6:
					set_state("gore")
					hit_done = false
					Sfx.play("grunt")
				elif cd < 0.0 and d > 4.5 and d < 16.0 and fc > 0.85 and _chargers() < 2:
					set_state("tele")
				if d > 30.0:
					set_state("roam")
		"tele":
			ty = atan2(dv.x, dv.y)
			turn = 5.0
			if sin(t * 13.0) > 0.9 and sin((t - dt) * 13.0) <= 0.9:
				Sfx.play("paw")
				world.fx.dust(pos.x + f.x * 0.5, pos.y + f.y * 0.5, 3, 0.3)
			if t > 0.95:
				set_state("charge")
				hit_done = false
				charge_dist = d + 5.0
				run = 0.0
				Sfx.play("squeal")
		"charge":
			ty = atan2(dv.x, dv.y)
			turn = 0.0 if dv.dot(f) < 0.0 else 0.75
			sp = 11.5 * smoothstep(0.0, 0.25, t)
			run += sp * dt
			if randf() < dt * 14.0:
				world.fx.dust(pos.x - f.x * 0.6, pos.y - f.y * 0.6, 1, 0.4)
			if not hit_done and has and d < 1.15:
				var r: String = target.take_hit({"dmg": 36.0, "dir": f, "down": true, "src": self, "kind": "charge"})
				if r != "miss":
					hit_done = true
				if r == "hit":
					Sfx.play("thud")
				elif r == "block":
					set_state("skid")
					spd = 2.0
					return
				elif r == "parry":
					return
			if run > charge_dist or t > 2.6:
				set_state("skid")
				spd = sp
				return
		"skid":
			spd *= exp(-4.0 * dt)
			sp = spd
			if randf() < dt * 20.0 and sp > 2.0:
				world.fx.dust(pos.x, pos.y, 1, 0.45)
			if t > 1.15:
				set_state("stalk")
				cd = randf_range(1.4, 2.6)
		"gore":
			if t < 0.4:
				ty = atan2(dv.x, dv.y)
				turn = 4.0
			sp = 3.5 if t > 0.38 and t < 0.56 else 0.0
			if t > 0.44 and t < 0.58 and not hit_done and has and d < 1.9 and dv.dot(f) / d > 0.35:
				hit_done = true
				target.take_hit({"dmg": 18.0, "dir": dv / d, "down": false, "src": self, "kind": "gore"})
			if t > 0.95 and state == "gore":
				set_state("stalk")
				cd = randf_range(1.0, 2.0)
		"stun":
			if t > 2.7:
				set_state("stalk")
				cd = randf_range(0.6, 1.2)
		"flinch":
			if t > 0.42:
				set_state("stalk")
				cd = maxf(cd, 0.5)
	var s := state
	yaw += clampf(angle_difference(yaw, ty), -turn * dt, turn * dt)
	var old := pos
	pos += facing() * sp * dt
	var res: Array = world.forest.collide(pos, radius)
	pos = res[0]
	var c = res[1]
	if c != null and s == "charge" and t > 0.3 and c.kind != "log":
		var nv := Vector2(c.x, c.z) - pos
		if nv.normalized().dot(f) > 0.55:
			set_state("stun")
			hp = maxf(1.0, hp - 10.0)
			Sfx.play("crash")
			world.add_shake(0.45 if d < 12.0 else 0.1)
			world.fx.dust(pos.x, pos.y, 8, 0.5)
			if c.kind == "tree":
				world.fx.leaves(c.x, c.z, 16)
			world.say(Forest.ground(pos.x, pos.y) + Vector3(0, 1.6, 0), "撞擊 暈眩", "y")
	for o in world.enemies:
		if o == self or not o.alive():
			continue
		var bv: Vector2 = pos - o.pos
		var bd := bv.length()
		if bd < 1.2 and bd > 0.01:
			pos = o.pos + bv / bd * 1.2
	if s != "charge":
		for p in world.players:
			if not p.alive():
				continue
			var pv: Vector2 = pos - p.pos
			if pv.length() < 1.0 and pv.length() > 0.01:
				pos = p.pos + pv.normalized() * 1.0
	if state != "skid":
		spd = old.distance_to(pos) / maxf(dt, 1e-4)
	ph += dt * (17.0 if s == "charge" else absf(sp) * 4.2)
	_place()
	_pose(dt)

func _chargers() -> int:
	var n := 0
	for b in world.enemies:
		if b.state == "tele" or b.state == "charge":
			n += 1
	return n

func _pose(dt: float) -> void:
	var tg := {}
	var by := 0.0
	var k := 1.0 - exp(-14.0 * dt)
	match state:
		"roam", "stalk":
			var m := clampf(spd / 2.2, 0.0, 1.0)
			_trot(tg, 0.5 * m, 0.7 * m)
			tg["b_body"] = Vector3(0, 0, sin(ph) * 0.03 * m)
			tg["b_head"] = Vector3(0.35 + sin(world.time * 1.3 + pos.x) * 0.15 if state == "roam" else -0.05, sin(ph) * 0.06, 0)
		"tele":
			var p := maxf(0.0, sin(t * 13.0))
			tg["b_body"] = Vector3(0.14, 0, 0)
			tg["b_head"] = Vector3(0.5, sin(t * 9.0) * 0.12, 0)
			tg["b_fUL"] = Vector3(-0.5 + 0.5 * p, 0, 0)
			tg["b_fLL"] = Vector3(0.9 * p, 0, 0)
			tg["b_hUL"] = Vector3(0.2, 0, 0)
			tg["b_hUR"] = Vector3(0.2, 0, 0)
			by = -0.05
		"charge":
			k = 1.0 - exp(-26.0 * dt)
			tg["b_fUL"] = Vector3(-sin(ph) * 0.95, 0, 0)
			tg["b_fUR"] = Vector3(-sin(ph + 0.35) * 0.95, 0, 0)
			tg["b_hUL"] = Vector3(sin(ph + 1.1) * 0.95, 0, 0)
			tg["b_hUR"] = Vector3(sin(ph + 1.45) * 0.95, 0, 0)
			tg["b_fLL"] = Vector3(0.9 * maxf(0.0, cos(ph)), 0, 0)
			tg["b_fLR"] = Vector3(0.9 * maxf(0.0, cos(ph + 0.35)), 0, 0)
			tg["b_hLL"] = Vector3(-0.8 * maxf(0.0, cos(ph + 1.1)), 0, 0)
			tg["b_hLR"] = Vector3(-0.8 * maxf(0.0, cos(ph + 1.45)), 0, 0)
			tg["b_body"] = Vector3(sin(ph + 0.6) * 0.1, 0, 0)
			tg["b_head"] = Vector3(0.42, 0, 0)
			by = absf(sin(ph + 0.3)) * 0.1
		"skid":
			tg["b_body"] = Vector3(-0.12, 0, 0)
			tg["b_head"] = Vector3(0.1, sin(t * 5.0) * 0.3, 0)
			for n in ["b_fUL", "b_fUR"]:
				tg[n] = Vector3(-0.6, 0, 0)
			for n in ["b_hUL", "b_hUR"]:
				tg[n] = Vector3(-0.5, 0, 0)
			for n in ["b_hLL", "b_hLR"]:
				tg[n] = Vector3(0.6, 0, 0)
			by = -0.08
		"gore":
			k = 1.0 - exp(-28.0 * dt)
			var w := smoothstep(0.0, 0.42, t)
			var sw := smoothstep(0.42, 0.56, t)
			tg["b_head"] = Vector3(lerpf(0.6 * w, -0.65, sw), lerpf(-0.7 * w, 0.8, sw), 0)
			tg["b_body"] = Vector3(lerpf(0.12 * w, -0.1, sw), lerpf(-0.15 * w, 0.2, sw), 0)
			tg["b_fUL"] = Vector3(-0.2 * sw, 0, 0)
			tg["b_fUR"] = Vector3(-0.2 * sw, 0, 0)
		"stun":
			var w := sin(t * 6.0)
			tg["b_body"] = Vector3(0.1, 0, w * 0.07)
			tg["b_head"] = Vector3(0.55, w * 0.35, w * 0.2)
			tg["b_fUL"] = Vector3(-0.3, 0, 0.15)
			tg["b_fUR"] = Vector3(-0.3, 0, -0.15)
			tg["b_fLL"] = Vector3(0.5, 0, 0)
			tg["b_fLR"] = Vector3(0.5, 0, 0)
			by = -0.14
		"flinch":
			var u := sin(clampf(t / 0.4, 0.0, 1.0) * PI)
			tg["b_body"] = Vector3(-0.15 * u, 0, 0.12 * u)
			tg["b_head"] = Vector3(-0.4 * u, 0.4 * u, 0)
			by = -0.05 * u
		"dead":
			k = 1.0 - exp(-8.0 * dt)
			tg["b_body"] = Vector3(0, 0, 1.42)
			tg["b_head"] = Vector3(0.2, 0.3, 0)
			tg["b_fUL"] = Vector3(-0.5, 0, -0.3)
			tg["b_fUR"] = Vector3(-0.2, 0, 0)
			tg["b_hUL"] = Vector3(0.4, 0, -0.3)
			tg["b_hUR"] = Vector3(0.2, 0, 0)
			tg["b_fLL"] = Vector3(0.4, 0, 0)
			tg["b_hLL"] = Vector3(-0.3, 0, 0)
			by = -0.42 * smoothstep(0.0, 0.5, t)
	rig.pose(tg, k)
	var b: Node3D = rig.joints["b_body"]
	b.position.y += (rig.rest_y("b_body") + by - b.position.y) * k

func _trot(tg: Dictionary, a: float, kn: float) -> void:
	for e in [["fUL", 0.0], ["hUR", 0.0], ["fUR", PI], ["hUL", PI]]:
		var n: String = e[0]
		tg["b_" + n] = Vector3(sin(ph + e[1]) * a, 0, 0)
		tg["b_" + n[0] + "L" + n[2]] = Vector3((1.0 if n[0] == "f" else -1.0) * kn * maxf(0.0, cos(ph + e[1])), 0, 0)
