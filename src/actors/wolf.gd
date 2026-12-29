class_name Wolf
extends Enemy
## 污染狼：成群行動，繞著目標打轉，一次只有一兩隻撲上來。撲空落地時有破綻。

const LEAP_T := 0.52
var from := Vector2.ZERO
var to := Vector2.ZERO
var orbit := 1.0
var low := false                 ## 這一撲是整個身體壓上來的撲倒，擋不住
var more := 0                    ## 這一口之後還要接幾口

func _init(w, p: Vector2, index: int) -> void:
	world = w
	kind = "wolf"
	name = "污染狼"
	pos = p
	home = p
	wander = p
	yaw = index * 2.1
	orbit = 1.0 if index % 2 == 0 else -1.0
	cd = 1.0 + 0.7 * index
	hp = 62.0
	max_hp = 62.0
	height = 1.1
	radius = 0.45
	xp = 32
	y = Land.height(p.x, p.y)
	q = Quad.new("w_", 0.05, 0.08)
	q.f0 = 1.2
	q.f1 = 0.22
	q.run_v = 7.0
	q.lift = 0.12
	q.flex = 0.30
	q.drop = 0.07
	q.reset_pose(at(), yaw)

func warning() -> bool:
	return state == "crouch" or state == "leap" or (state == "bite" and t < 0.32)

func hard() -> bool:
	return low and (state == "crouch" or state == "leap")

func omen() -> Dictionary:
	if state == "crouch" and target != null:
		var w := 0.95 if low else 0.55
		return {"shape": "line", "len": clampf(pos.distance_to(target.pos) + 0.4, 2.5, 7.5 if low else 6.5), "wide": 0.36, "k": clampf(t / (w + 0.2), 0.0, 1.0), "hard": low}
	if state == "leap" and t < LEAP_T * 0.8:
		return {"shape": "line", "len": maxf(0.6, pos.distance_to(to)), "wide": 0.36, "k": 1.0, "hard": low}
	if state == "bite" and t < 0.36:
		return {"shape": "arc", "reach": 1.38, "arc": 1.3, "k": clampf(t / 0.32, 0.0, 1.0), "hard": false}
	return {}

func weak(info: Dictionary, front: float) -> Array:
	var bk: float = info.get("back", 1.25)
	if front < -0.2:
		return [bk, "背刺" if bk >= 2.0 else "", "y"]
	return [1.0, "", ""]

func resist() -> int:      # 撲到半空中收不住，普攻打不下來
	return 2 if state == "leap" else 1

func blow() -> Array:
	if state == "leap" and t > LEAP_T * 0.25:
		return [26.0, 0.85, -0.2, 3, 1.5, false] if low else [20.0, 0.75, -0.2, 2, 1.5, false]
	if state == "bite" and t > 0.32 and t < 0.48:
		return [12.0, 1.0, 0.2, 1, 1.1, false]
	return []

func on_ghost_state() -> void:
	match state:
		"howl": Sfx.at("howl", at(), 1.0, 2.0)
		"crouch": Sfx.at("growl", at())
		"leap": Sfx.at("bark", at())

func cry() -> void:
	Sfx.at("yelp", at())

func foresee() -> Array:
	var o: Array = []
	if state == "crouch" and target != null:
		var d: Vector2 = target.pos - pos
		var l := minf(d.length() + 0.6, 6.5)
		for i in range(1, 5):
			var u := i / 4.0
			var p := pos + facing() * l * u
			o.append({"at": Vector3(p.x, Land.height(p.x, p.y) + sin(PI * u) * 0.9, p.y), "yaw": yaw, "k": u})
	elif state == "leap":
		for i in range(1, 4):
			var u := lerpf(t / LEAP_T, 1.0, i / 3.0)
			var p := from.lerp(to, u)
			o.append({"at": Vector3(p.x, Land.height(p.x, p.y) + sin(PI * u) * 0.9, p.y), "yaw": yaw, "k": u})
	return o

func think(dt: float) -> void:
	var has := target != null
	var dv: Vector2 = (target.pos - pos) if has else facing()
	var d := maxf(dv.length(), 0.001)
	var ty := atan2(dv.x, dv.y)
	hover = 0.0
	match state:
		"roam":
			if roam(dt, 1.4, 3.0, 15.0):
				set_state("howl" if world.howl_ok() else "circle")
				if state == "howl":
					Sfx.at("howl", at(), 1.0, 2.0)
		"howl":
			face(ty, 4.0, dt)
			if t > 1.25:
				set_state("circle")
		"circle":
			if not has or d > 34.0:
				set_state("roam")
				return
			var want := 5.2 if not maimed() else 1.7      # 撲不出去，只好走到跟前咬
			var tang := Vector2(dv.y, -dv.x) / d * orbit
			var mv := tang + dv / d * clampf((d - want) * 0.6, -1.2, 1.6)
			var sp := 3.4 if d < 9.0 else 6.2
			face(atan2(mv.x, mv.y), 7.0, dt)
			var r := go(facing(), sp, dt)
			if r[1] != null and randf() < dt * 6.0:
				orbit = -orbit
			if randf() < dt * 0.25:
				orbit = -orbit
			if cd < 0.0 and d < (7.5 if not maimed() else 2.6) and world.token(self, 2):
				more = randi() % 3 if Guard.on else 0
				low = Guard.on and randf() < 0.4
				set_state("bite" if d < 2.6 else "crouch")
				if state == "crouch":
					Sfx.at("growl", at(), 0.62 if low else 1.0, 5.0 if low else 0.0)
		"crouch":
			face(ty, 6.0, dt)
			if t > (0.95 if low else 0.55):
				from = pos
				var l := clampf(d + 0.4, 2.5, 7.5 if low else 6.5)
				to = pos + facing() * l
				set_state("leap")
				Sfx.at("bark", at())
		"leap":
			var u := clampf(t / LEAP_T, 0.0, 1.0)
			pos = world.walk(pos, from.lerp(to, u), y + 0.5, radius)[0]
			hover = sin(PI * u) * 0.75
			try_blow()
			if u >= 1.0:
				set_state("skid")
				spd = 4.5
				world.fx.dust(pos.x, pos.y, 3, 0.3)
		"skid":
			spd *= exp(-7.0 * dt)
			go(facing(), spd, dt)
			if t > (1.15 if low else 0.62):      # 撲倒撲空，要更久才站得穩
				set_state("back")
		"bite":
			if t < 0.3:
				face(ty, 7.0, dt)
			if t > 0.28 and t < 0.44:
				go(facing(), 7.5, dt)
			try_blow()
			if t > 0.58 and more > 0 and has and d < 3.0:      # 連咬
				more -= 1
				set_state("bite")
				t = 0.06
			elif t > 0.75:
				set_state("back")
		"back":      # 往後跳開再繼續繞
			face(ty, 6.0, dt)
			go(-dv / d, 5.0 * (1.0 - smoothstep(0.25, 0.4, t)), dt)
			if t > 0.45:
				set_state("circle")
				cd = randf_range(1.3, 3.0)
				orbit = 1.0 if randf() < 0.5 else -1.0
		"stun":
			if t > 2.2:
				set_state("circle")
				cd = 0.8
		"flinch":
			if t > 0.38:
				set_state("back")

func pose(_dt: float) -> void:
	q.cp = Vector3.ZERO
	q.cr = Vector3.ZERO
	q.rr = Vector3.ZERO
	q.hr = Vector3(0.05, 0, 0)
	q.jw = 0.06
	q.brace = Vector2.ZERO
	q.stiff = 18.0
	q.damp = 0.66
	q.free = [null, null, null, null]
	var br := sin(world.time * 2.8 + id * 1.3)
	match state:
		"roam":
			q.hr = Vector3(0.35 + 0.2 * sin(world.time * 0.9 + id), 0.3 * sin(world.time * 0.6 + id), 0)
			q.cp.y = 0.005 * br
		"howl":
			var u := smoothstep(0.1, 0.4, t) * (1.0 - smoothstep(1.0, 1.25, t))
			q.hr = Vector3(-0.95 * u, 0, 0.05 * sin(t * 30.0) * u)
			q.cr = Vector3(-0.16 * u, 0, 0)
			q.jw = 0.45 * u
		"circle", "back":
			q.hr = Vector3(0.10, _aim(1.0), 0)
			q.cr = Vector3(0.04, 0, 0)
			q.jw = 0.15 + 0.08 * br
		"crouch":
			var u := smoothstep(0.0, 0.3, t)
			if low:      # 壓得更低、往後縮得更多，看得出來是要整隻撲上來
				u *= lerpf(1.0, 1.55, smoothstep(0.2, 0.7, t))
			q.cp = Vector3(0, -0.17 * u, -0.16 * u)
			q.cr = Vector3(0.20 * u, 0, 0.02 * sin(t * 50.0))
			q.rr = Vector3(-0.22 * u, 0, 0)
			q.hr = Vector3(-0.18 * u, 0, 0)
			q.jw = 0.35
			q.stiff = 14.0
		"leap":
			var u := clampf(t / LEAP_T, 0.0, 1.0)
			q.stiff = 30.0
			q.cr = Vector3(lerpf(-0.42, 0.40, u), 0, 0)
			q.rr = Vector3(lerpf(-0.30, 0.34, u), 0, 0)
			q.hr = Vector3(lerpf(0.30, -0.42, u), 0, 0)
			q.jw = 0.65 if u < 0.75 else 0.1
			for i in 4:
				var g: Leg = q.legs[i]
				var fr: bool = i < 2
				q.free[i] = Vector3(g.base.x, (0.26 if fr else 0.10) + 0.05 * sin(PI * u), g.base.y + (lerpf(0.30, 0.34, u) if fr else lerpf(-0.36, 0.22, u)))
		"skid":
			var k := exp(-t * 4.0)
			q.cp = Vector3(0, -0.12 * k, -0.10 * k)
			q.cr = Vector3(0.18 * k, 0.2 * k, 0)
			q.brace = Vector2(0, 0.16 * k)
			q.jw = 0.3
		"bite":
			var w := smoothstep(0.0, 0.26, t)
			var s := smoothstep(0.28, 0.40, t)
			q.stiff = 28.0
			q.cp = Vector3(0, -0.06 * w, lerpf(-0.12 * w, 0.14, s) * (1.0 - smoothstep(0.5, 0.7, t)))
			q.hr = Vector3(lerpf(-0.35 * w, 0.18, s), 0, 0.3 * s)
			q.jw = 0.75 * w * (1.0 - smoothstep(0.38, 0.44, t))
		"stun":
			q.stiff = 9.0
			q.cp.y = -0.12
			q.cr = Vector3(0.05, 0, sin(t * 5.0) * 0.14)
			q.hr = Vector3(0.45, sin(t * 5.0 - 0.8) * 0.5, 0)
		"flinch":
			var u := sin(clampf(t / 0.36, 0.0, 1.0) * PI)
			q.cr = Vector3(-0.22 * u, 0.1 * u, 0.12 * u)
			q.hr = Vector3(-0.5 * u, 0.5 * u, 0)
			q.jw = 0.6 * u
		"dead":
			dead_pose(0.9)
