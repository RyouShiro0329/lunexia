class_name Bear
extends Enemy
## 礦坑頭目「晶背巨熊」：吃下整條礦脈的粉塵、背上長滿魔礦結晶的巨熊。
## 揮爪連擊、站起來重砸（震波可以跳過）、結晶地刺、衝撞（撞牆會暈）、半血後召落晶雨。

var phase := 1
var poise := 0.0
const ALERT := 10.0
var _alert := 0.0                ## 被打斷過，還有幾秒打不斷
var combo := 0
var sw := 1.0                    ## 這一爪是右（1）還是左（-1）
var run := 0.0
var far := 14.0
var next := ""
var aim := Vector2.ZERO
var woke := false

func _init(w, p: Vector2, _index: int) -> void:
	world = w
	kind = "bear"
	name = "晶背巨熊"
	boss = true
	pos = p
	home = p
	yaw = PI
	hp = 1500.0
	max_hp = 1500.0
	height = 2.5
	radius = 1.25
	xp = 400
	state = "sleep"
	y = Land.height(p.x, p.y)
	q = Quad.new("e_", 0.16, 0.30)
	q.f0 = 0.55
	q.f1 = 0.12
	q.run_v = 9.0
	q.lift = 0.24
	q.flex = 0.20
	q.drop = 0.15
	q.reset_pose(at(), yaw)

func warning() -> bool:
	return (state == "swipe" and t < _wind()) or (state == "slam" and t < 0.95) or state == "tele" or state == "charge" or (state == "spikes" and t < 0.6)

func hard() -> bool:      # 只有揮爪擋得住
	return state != "swipe"

func omen() -> Dictionary:
	if state == "swipe" and t < _wind():
		return {"shape": "arc", "reach": 2.93, "arc": 1.5, "k": clampf(t / _wind(), 0.0, 1.0), "hard": false}
	if state == "slam" and t < 1.0:
		return {"shape": "disc", "reach": 3.45, "at": 0.0, "k": clampf(t / 0.95, 0.0, 1.0), "hard": true}
	if state == "tele" or state == "charge":
		return {"shape": "line", "len": 9.0 if state == "tele" else clampf(far - run, 1.0, 9.0), "wide": 1.3, "k": clampf(t / 0.95, 0.0, 1.0) if state == "tele" else 1.0, "hard": true}
	return {}

func _wind() -> float:
	return (0.62 if combo == 0 else 0.40) * (1.0 if phase == 1 else 0.82)

func stun_state() -> bool:
	return state == "stun" or state == "stagger"

func weak(_info: Dictionary, front: float) -> Array:
	if front < -0.1:      # 背後的結晶是弱點
		return [1.35, "結晶", "y"]
	return [1.0, "", ""]

func stagger() -> void:      # 被完美格擋：累積失衡
	if ghost:
		world.net_react(self, "parry")
		return
	_poise(60.0)
	if state != "stagger" and alive():
		set_state("walk")
		cd = 0.9
		q.kick(1, Vector3(-3, 0, 2))

func striking() -> bool:
	return state in ["swipe", "slam", "spikes", "charge", "rain"]

func topple(_secs: float) -> void:
	poise = 0.0
	if not stun_state():
		set_state("stagger")
		Sfx.at("roar", at(), 1.5, -2.0)
		world.say(head_pos(), "失衡", "y")

func _poise(v: float) -> void:
	poise += v
	if poise > 260.0 and not stun_state():
		poise = 0.0
		set_state("stagger")
		Sfx.at("roar", at(), 1.5, -2.0)
		world.say(head_pos(), "失衡", "y")

## 揮爪與刺地的預備動作是二級，招式打得斷；其他大動作三級，只能躲、擋或累積失衡。
## 被打斷過一次，十秒內都有防備，不會一直被壓著打
func resist() -> int:
	return 2 if _alert <= 0.0 and (state == "swipe" or state == "spikes" or state == "walk" or state == "rest") else 3

func on_hurt(lv: int, info: Dictionary) -> void:
	if state == "sleep":
		_wake()
	if Grit.breaks(lv, resist()) and (state == "swipe" and t < _wind() or state == "spikes" and t < 0.6):
		_alert = ALERT
		set_state("walk")
		cd = 0.9
		q.kick(1, Vector3(-3, 0, 2))
		world.say(head_pos(), "打斷", "y")
	_poise(info.dmg * (1.6 if info.get("heavy", false) else 1.0) * info.get("poise", 1.0))
	if hp < max_hp * 0.5 and phase == 1:
		phase = 2
		next = "rain"
		cd = 0.0
		world.banner("結晶共鳴——巨熊的動作變快了")

func blow() -> Array:
	match state:
		"swipe":
			if t > _wind() and t < _wind() + 0.16:
				return [20.0, 2.55, 0.05, 1, 1.7, false]      # 一級：抵抗二級的人撐得住（主人 2026-12-25）
		"slam":
			if t > 0.95 and t < 1.05:
				return [28.0, 3.1, -1.0, 3, 1.4, true]
		"charge":
			if t > 0.15:
				return [32.0, 1.35, 0.0, 3, 1.5, false]
	return []

func on_ghost_state() -> void:
	match state:
		"roar", "rain": Sfx.at("roar", at(), 1.0, 6.0)
		"slam", "swipe": Sfx.at("growl", at(), 0.6, 2.0)
		"charge": Sfx.at("roar", at(), 1.3)
		"stun": Sfx.at("crash", at(), 0.6, 6.0)

func cry() -> void:
	if randf() < 0.3:
		Sfx.at("growl", at(), 0.6)

func _wake() -> void:
	if woke:
		return
	woke = true
	set_state("roar")
	world.boss_start(self)

func foresee() -> Array:
	var o: Array = []
	if (state == "tele" or state == "charge"):
		var l := far if state == "tele" else maxf(1.0, far - run)
		for i in range(1, 5):
			var p := pos + facing() * l * i / 4.0
			o.append({"at": Vector3(p.x, Land.height(p.x, p.y), p.y), "yaw": yaw, "k": i / 4.0})
	elif state == "slam" and t < 0.95:
		o.append({"at": at() + Vector3(facing().x, 0, facing().y) * 0.8, "yaw": yaw, "k": 0.6})
	elif state == "swipe" and t < _wind():
		var p := pos + facing() * 1.3
		o.append({"at": Vector3(p.x, y, p.y), "yaw": yaw + 0.5 * sw, "k": 0.5})
	return o

func think(dt: float) -> void:
	var has := target != null
	var dv: Vector2 = (target.pos - pos) if has else facing()
	var d := maxf(dv.length(), 0.001)
	var ty := atan2(dv.x, dv.y)
	var fast := 1.0 if phase == 1 else 1.3
	poise = maxf(0.0, poise - dt * 9.0)
	_alert -= dt
	match state:
		"sleep":
			for p in world.players:      # 只有真人走近才會醒，免得同伴先跑進去，入口就封起來
				if not p.bot and p.alive() and p.pos.distance_to(pos) < 12.0:
					_wake()
		"roar":
			face(ty, 2.0, dt)
			if t > 0.55 and not hit_done:
				hit_done = true
				Sfx.at("roar", at(), 1.0, 6.0)
				world.add_shake(0.9)
				world.fx.shock(at() + Vector3(0, 0.1, 0), 7.0)
			if t > 2.1:
				set_state("walk")
				cd = 0.5
		"walk":
			if not has:
				if pos.distance_to(home) > 1.0:
					face(atan2(home.x - pos.x, home.y - pos.y), 2.0, dt)
					go(facing(), 2.0, dt)
				return
			face(ty, 2.2 * fast, dt)
			var fc := dv.dot(facing()) / d
			if d > 2.6:
				go(facing(), (2.4 if d < 8.0 else 3.6) * fast, dt)
			if cd < 0.0 and (fc > 0.8 or next == "rain") and (not maimed() or d < 3.9):
				_choose(d)
		"swipe":
			var w := _wind()
			if t < w * 0.8:
				face(ty, 3.6 * fast, dt)
			if t > w - 0.05 and t < w + 0.16:
				go(facing(), 5.5, dt)
			try_blow()
			if t > w and t - dt <= w:
				Sfx.at("swing", at(), 0.6, 2.0)
			if t > w + 0.34:
				combo += 1
				if combo < (2 if phase == 1 else 3) and has and d < 4.6:
					sw = -sw
					set_state("swipe")
				else:
					set_state("rest")
					cd = 0.55
		"slam":
			if t < 0.7:
				face(ty, 2.4, dt)
			try_blow()
			if t > 0.95 and t - dt <= 0.95:
				var c := pos + facing() * 1.4
				world.add_shake(1.0)
				world.hitstop(0.05)
				Sfx.at("crash", at(), 0.6, 6.0)
				world.fx.dust(c.x, c.y, 16, 0.9)
				world.hazards.wave(Vector3(c.x, y, c.y), 9.0 if phase == 2 else 7.5, 12.0, self)
			if t > 1.9:
				set_state("rest")
				cd = 0.5
		"spikes":
			face(ty, 2.0 if t < 0.45 else 0.0, dt)
			if t > 0.6 and not hit_done:
				hit_done = true
				Sfx.at("crash", at(), 0.8, 2.0)
				world.add_shake(0.5)
				var f := facing()
				for j in ([0.0] if phase == 1 else [-0.42, 0.0, 0.42]):
					var g := f.rotated(j)
					for i in 8:
						var p := pos + g * (2.0 + i * 1.35)
						world.hazards.spike(p, 0.75, 0.38 + i * 0.085, 15.0, self)
			if t > 1.35:
				set_state("rest")
				cd = 0.4
		"tele":
			face(ty, 3.0, dt)
			if fmod(t, 0.32) < dt:
				Sfx.at("paw", at(), 0.6, 3.0)
				world.fx.dust(pos.x, pos.y, 3, 0.5)
			if t > 0.95:
				set_state("charge")
				run = 0.0
				Sfx.at("roar", at(), 1.3, 0.0)
		"charge":
			if dv.dot(facing()) > 0.0:
				face(ty, 0.55, dt)
			var sp := 11.5 * smoothstep(0.0, 0.4, t)
			run += sp * dt
			if randf() < dt * 16.0:
				world.fx.dust(pos.x - facing().x, pos.y - facing().y, 2, 0.7)
			var old := pos
			var r := go(facing(), sp, dt)
			try_blow()
			if t > 0.45 and (r[1] != null or pos.distance_to(old) < sp * dt * 0.3):
				set_state("stun")
				Sfx.at("crash", at(), 0.6, 6.0)
				world.add_shake(1.1)
				world.fx.shards(at() + Vector3(0, 2, 0), 26, crystal)
				world.fx.dust(pos.x + facing().x, pos.y + facing().y, 14, 0.9)
				world.say(head_pos(), "撞擊 暈眩", "y")
				q.kick(1, Vector3(-8, 0, 2))
				world.hazards.rubble(pos + facing() * 1.0, self)
			elif run > far or t > 2.6:
				set_state("rest")
				cd = 0.6
		"rain":
			face(ty, 1.5, dt)
			if t > 0.7 and not hit_done:
				hit_done = true
				Sfx.at("roar", at(), 0.9, 5.0)
				world.add_shake(0.8)
				for p in world.players:
					if p.alive() and p.pos.distance_to(home) < 22.0:
						world.hazards.drop(p.pos, 1.15, 1.25, 18.0, self)
				for i in 9:
					world.hazards.drop(home + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * 12.0, 1.15, randf_range(1.1, 2.6), 18.0, self)
			if t > 2.0:
				set_state("walk")
				cd = 0.4
		"rest":
			if t > (0.75 if phase == 1 else 0.45):
				set_state("walk")
		"stun":
			if t > 3.2:
				set_state("walk")
				cd = 0.3
		"stagger":
			if t > 2.8:
				set_state("walk")
				cd = 0.3
		"flinch":
			set_state("walk")

func _choose(d: float) -> void:
	combo = 0
	sw = 1.0 if randf() < 0.5 else -1.0
	var pick := next
	next = ""
	if pick == "":
		var r := randf()
		if d < 3.9:
			pick = "swipe" if r < 0.6 else "slam"
		elif d < 7.5:
			pick = "spikes" if r < 0.42 else ("slam" if r < 0.6 else "tele")
		else:
			pick = "tele" if r < 0.55 else ("rain" if phase == 2 and r < 0.8 else "spikes")
	if maimed():      # 只剩沒被釘住的那隻爪子能揮
		pick = "swipe"
	far = clampf(d + 7.0, 9.0, 20.0)
	set_state(pick)
	if pick == "slam" or pick == "swipe":
		Sfx.at("growl", at(), 0.6, 2.0)

func pose(_dt: float) -> void:
	q.cp = Vector3.ZERO
	q.cr = Vector3.ZERO
	q.rr = Vector3.ZERO
	q.hr = Vector3(0.10, 0, 0)
	q.jw = 0.05
	q.brace = Vector2.ZERO
	q.stiff = 9.0
	q.damp = 0.75
	q.free = [null, null, null, null]
	var br := sin(world.time * 1.7)
	match state:
		"sleep":
			q.cp = Vector3(0, -0.72 + 0.02 * sin(world.time * 1.1), 0.1)
			q.rr = Vector3(0.05, 0.25, 0)
			q.hr = Vector3(0.42, 0.45, 0.2)
			q.free = [Vector3(-0.62, 0.05, 1.15), Vector3(0.55, 0.05, 1.05), Vector3(-0.72, 0.05, -0.45), Vector3(0.62, 0.05, -0.35)]
		"roar", "rain":
			var u := smoothstep(0.1, 0.55, t) * (1.0 - smoothstep(1.5, 1.95, t))
			_rear(u, 0.0)
			var cry_ := smoothstep(0.5, 0.65, t) * (1.0 - smoothstep(1.35, 1.6, t))
			q.hr = Vector3(lerpf(0.5 * u, 0.05, cry_) + 0.03 * sin(t * 55.0) * cry_, 0.12 * sin(t * 6.0) * cry_, 0)
			q.jw = 0.75 * cry_
		"walk", "rest":
			q.hr = Vector3(0.08 + 0.02 * br, _aim(0.6), 0)
			q.cp.y = 0.015 * br
			q.jw = 0.12
		"swipe":
			var w := _wind()
			var a := smoothstep(0.0, w * 0.85, t)
			var s := smoothstep(w - 0.04, w + 0.12, t)
			var r := smoothstep(w + 0.2, w + 0.34, t)
			q.stiff = 24.0 if t > w - 0.05 else 11.0
			q.cr = Vector3(lerpf(-0.42 * a, 0.12, s), lerpf(-0.45 * a, 0.62, s) * sw, lerpf(0.16 * a, -0.14, s) * sw) * (1.0 - r * 0.6)
			q.cp = Vector3(0, lerpf(0.34 * a, 0.02, s), lerpf(-0.22 * a, 0.30, s)) * (1.0 - r * 0.7)
			q.rr = Vector3(0.22 * a * (1.0 - s), -q.cr.y * 0.5, 0)
			q.hr = Vector3(0.30, -q.cr.y * 0.6, 0)
			q.jw = 0.45 * a
			var i := 0 if sw > 0.0 else 1
			var up := Vector3(-1.25 * sw, 2.15, 0.55)
			var mid := Vector3(-0.3 * sw, 1.35, 2.25)
			var lo := Vector3(1.05 * sw, 0.45, 1.65)
			var p := Vector3(-0.45 * sw, 0.0, 0.55).lerp(up, a)
			if s > 0.0:
				p = up.lerp(mid, minf(1.0, s * 2.0)) if s < 0.5 else mid.lerp(lo, s * 2.0 - 1.0)
			q.free[i] = p.lerp(Vector3(-0.45 * sw, 0.0, 0.6), r)
		"slam":
			var a := smoothstep(0.0, 0.62, t)
			var s := smoothstep(0.86, 0.96, t)
			var r := smoothstep(1.45, 1.85, t)
			q.stiff = 26.0 if t > 0.86 else 10.0
			_rear(a * (1.0 - s), 0.0)
			if s > 0.0:
				q.cr.x = lerpf(q.cr.x, 0.30 * (1.0 - r), s)
				q.cp = q.cp.lerp(Vector3(0, -0.34 * (1.0 - r), 0.15 * (1.0 - r)), s)
				q.hr.x = 0.1
				q.free[0] = Vector3(-0.55, 0.0, 1.25).lerp(Vector3(-0.42, 0, 0.55), r)
				q.free[1] = Vector3(0.55, 0.0, 1.25).lerp(Vector3(0.42, 0, 0.55), r)
			q.jw = 0.6 * a * (1.0 - r)
		"spikes":
			var a := smoothstep(0.0, 0.45, t)
			var s := smoothstep(0.54, 0.62, t)
			var r := smoothstep(0.95, 1.3, t)
			q.stiff = 22.0 if t > 0.5 else 11.0
			q.cr = Vector3(lerpf(-0.30 * a, 0.20, s) * (1.0 - r), 0, -0.10 * a * (1.0 - r))
			q.cp = Vector3(0, lerpf(0.22 * a, -0.18, s) * (1.0 - r), 0)
			q.free[1] = Vector3(0.45, lerpf(0.0, 1.5, a), 1.0).lerp(Vector3(0.45, 0.0, 1.35), s).lerp(Vector3(0.42, 0, 0.55), r)
			q.hr = Vector3(0.3, 0, 0)
			q.jw = 0.4
		"tele":
			var p := sin(t * 19.6)
			q.cr = Vector3(0.18, 0, 0.03 * sin(t * 40.0))
			q.cp = Vector3(0, -0.20, -0.25)
			q.hr = Vector3(0.25, 0, 0)
			q.jw = 0.4
			q.free[0] = Vector3(-0.45, 0.16 + 0.16 * p, 0.85 - 0.45 * p)
		"charge":
			q.stiff = 16.0
			q.hr = Vector3(0.22, 0, 0)
			q.jw = 0.5
			q.cp.y = -0.05
		"stun", "stagger":
			var u := smoothstep(0.0, 0.4, t) * (1.0 - smoothstep(2.5, 3.0, t))
			var w := sin(t * 3.6)
			q.stiff = 8.0
			q.cp = Vector3(0, -0.50 * u, 0)
			q.cr = Vector3(0.24 * u, 0.05 * w, 0.10 * w * u)
			q.hr = Vector3(0.35 * u, 0.3 * w, 0.2 * w)
			q.jw = 0.45 * u
			q.free[0] = Vector3(-0.75, 0.02, 0.95)
			q.free[1] = Vector3(0.75, 0.02, 0.85)
		"dead":
			var u := smoothstep(0.3, 1.3, t)
			q.stiff = 7.0
			q.damp = 0.85
			_rear(0.55 * smoothstep(0.0, 0.3, t) * (1.0 - u), 0.0)
			q.cr += Vector3(0, 0, 0.9 * u)
			q.cp += Vector3(0.35, -0.72, 0) * u
			q.hr = Vector3(0.4, 0.3, 0.2) * u
			q.jw = 0.5
			for i in 4:
				var g: Leg = q.legs[i]
				q.free[i] = Vector3(g.base.x - 0.75 * u, (0.75 if g.base.x < 0.0 else 0.2) * u, g.base.y * (1.0 + 0.2 * u))

func present(dt: float) -> void:
	super(dt)
	var g := 1.0
	if phase == 2:
		g = 1.25 + 0.35 * sin(world.time * 7.0)
	if state == "sleep":
		g = 0.55 + 0.15 * sin(world.time * 1.1)
	elif state == "dead":
		g = maxf(0.1, 1.0 - t * 0.6)
	q.rig.mat.set_shader_parameter("glow", g)

func on_step(p: Vector3) -> void:
	Sfx.at("stomp", p, 1.0, -4.0 if spd < 1.0 else 0.0)
	if state in ["walk", "charge"]:
		world.fx.dust(p.x, p.z, 1, 0.35)
		if world.local_dist(p) < 9.0:
			world.add_shake(0.10 if state == "walk" else 0.2)

## 後腳站立：u 是站起來的程度
func _rear(u: float, side: float) -> void:
	q.cr = Vector3(-1.02 * u, 0, 0.1 * side)
	q.cp = Vector3(0, 0.92 * u, -0.62 * u)
	q.rr = Vector3(0.40 * u, 0, 0)
	q.hr = Vector3(0.10 + 0.70 * u, 0, 0)
	if u > 0.02:
		q.free[0] = Vector3(-0.42, 0, 0.55).lerp(Vector3(-0.80, 2.25, 0.95), u)
		q.free[1] = Vector3(0.42, 0, 0.55).lerp(Vector3(0.80, 2.35, 0.95), u)
