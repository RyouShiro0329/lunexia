class_name Boar
extends Enemy
## 污染野豬（受魔礦石粉塵污染而變異的野豬）：繞行、刨地預警後直線衝鋒、近身甩頭。衝鋒撞到樹或岩石會暈眩。

var side := 1.0
var charge_dist := 0.0
var run := 0.0
var crashed := false             ## 上次衝鋒撞到東西
var pinned := 0.0                ## 背後被擋住退不了，剩幾秒改成走上前頂人
var flank := 0.0                 ## 繞路剩餘秒數
var more := 0                    ## 甩完這一下還要再甩幾下
var gs := 1.0                    ## 往哪一邊甩

func _init(w, p: Vector2, index: int) -> void:
	world = w
	kind = "boar"
	name = "污染野豬"
	pos = p
	home = p
	wander = p
	side = 1.0 if index % 2 == 0 else -1.0
	yaw = index * 1.7
	cd = 0.6 + 0.3 * index
	height = 1.25
	radius = 0.6
	y = Land.height(p.x, p.y)
	q = Quad.new("b_", 0.05, 0.08)
	q.f0 = 1.1
	q.f1 = 0.17
	q.run_v = 9.0
	q.lift = 0.10
	q.reset_pose(at(), yaw)

func warning() -> bool:
	return state == "tele" or state == "charge" or Guard.on and state == "gore" and t < 0.44

func hard() -> bool:
	return state == "tele" or state == "charge"

func omen() -> Dictionary:
	if state == "tele":
		return {"shape": "line", "len": 9.0, "wide": 0.8, "k": clampf(t / 0.95, 0.0, 1.0), "hard": true}
	if state == "charge":
		return {"shape": "line", "len": clampf(charge_dist - run, 0.8, 9.0), "wide": 0.8, "k": 1.0, "hard": true}
	if state == "gore" and t < 0.48:
		return {"shape": "arc", "reach": 1.88, "arc": 1.2, "k": clampf(t / 0.44, 0.0, 1.0), "hard": false}
	return {}

func weak(info: Dictionary, front: float) -> Array:
	if front > 0.55:
		var m: float = info.get("skull", 0.6)
		return [m, "顱骨" if m < 1.0 else "", "d"]
	return super(info, front)

func resist() -> int:      # 皮厚，普攻打不斷；刨地準備衝、甩頭的那一刻最脆弱
	return 1 if state == "tele" or state == "gore" else 2

func on_hurt(lv: int, info: Dictionary) -> void:
	super(lv, info)
	if state == "roam" or state == "stalk":
		set_state("stalk")
		cd = minf(cd, 0.5)

func blow() -> Array:
	if state == "charge" and t > 0.12:
		return [36.0, 0.75, 0.1, 3, 0.9, false]
	if state == "gore" and t > 0.44 and t < 0.58:
		return [18.0, 1.5, 0.35, 1, 1.1, false]
	return []

func react(what: String) -> void:
	if what == "block" and state == "charge":
		set_state("skid")
	else:
		super(what)

func on_ghost_state() -> void:
	if state == "charge":
		Sfx.at("squeal", at(), 0.9, 3.0)
	elif state == "gore" or state == "stalk":
		Sfx.at("grunt", at())

func cry() -> void:
	Sfx.at("squeal", at())

func foresee() -> Array:
	var o: Array = []
	if state == "tele" or state == "charge":
		var n := 5
		var far := 11.0 if state == "tele" else maxf(1.0, charge_dist - run)
		for i in range(1, n + 1):
			var p := pos + facing() * far * i / n
			o.append({"at": Vector3(p.x, Land.height(p.x, p.y), p.y), "yaw": yaw, "k": float(i) / n})
	elif state == "gore" and t < 0.44:
		var p := pos + facing() * 1.1
		o.append({"at": Vector3(p.x, y, p.y), "yaw": yaw + 0.4, "k": 0.4})
	return o

func think(dt: float) -> void:
	var has := target != null
	var dv: Vector2 = (target.pos - pos) if has else facing()
	var d := maxf(dv.length(), 0.001)
	var f := facing()
	var ty := atan2(dv.x, dv.y)
	match state:
		"roam":
			if roam(dt, 1.1, 2.0, 13.0):
				set_state("stalk")
				cd = randf_range(0.8, 1.6)
				Sfx.at("grunt", at())
		"stalk":
			if not has:
				set_state("roam")
				return
			var sp := 0.0
			if flank > 0.0:      # 剛撞過東西，繞到沒有遮擋的地方再衝
				flank -= dt
				sp = 3.0
				ty += side * 1.25
			elif d > 9.0:
				sp = 2.8
			elif d < 4.8 and d > 2.1 and not maimed():      # 退到超過起衝距離（4.5）才停，否則會在界線上來回抖動、永遠不出手
				sp = -1.3 if pinned <= 0.0 else 1.9
			elif cd > 0.7 and not maimed():
				sp = 1.7
				ty += side * 1.2
			elif d > 2.2:
				sp = 1.3
			face(ty, 3.2, dt)
			var was := pos
			if go(facing(), sp, dt)[1] != null and flank > 0.0 and t > 0.8:
				side = -side
				t = 0.0
			pinned = 2.0 if sp < 0.0 and pos.distance_to(was) < 0.3 * absf(sp) * dt else pinned - dt
			var fc := dv.dot(facing()) / d
			if d < 2.3 and fc > 0.6 and cd < 0.6:
				more = randi() % 2 if Guard.on else 0
				gs = 1.0
				set_state("gore")
				Sfx.at("grunt", at())
			elif cd < 0.0 and flank <= 0.0 and d > 4.5 and d < 16.0 and fc > 0.85 and not maimed() and world.token(self, 2):
				if crashed and not lane(dv / d, d - 1.2):
					flank = 1.4
				else:
					set_state("tele")
			elif d > 30.0:
				set_state("roam")
		"tele":
			face(ty, 5.0, dt)
			if sin(t * 13.0) > 0.9 and sin((t - dt) * 13.0) <= 0.9:
				Sfx.at("paw", at())
				world.fx.dust(pos.x + f.x * 0.5, pos.y + f.y * 0.5, 3, 0.3)
				world.fx.steam(at() + Vector3(f.x * 1.3, 0.6, f.y * 1.3), Vector3(f.x, 0.2, f.y))
			if t > 0.95:
				set_state("charge")
				charge_dist = d + 5.0
				run = 0.0
				Sfx.at("squeal", at(), 0.9, 3.0)
		"charge":
			if dv.dot(f) > 0.0:
				face(ty, 0.75, dt)
			var sp := 12.0 * smoothstep(0.0, 0.25, t)
			run += sp * dt
			if randf() < dt * 18.0:
				world.fx.dust(pos.x - f.x * 0.6, pos.y - f.y * 0.6, 1, 0.45)
			var r := go(facing(), sp, dt)
			var k := try_blow()
			if k == "hit":
				Sfx.at("thud", at())
			elif k == "block":
				set_state("skid")
				return
			elif k == "parry":
				return
			var c = r[1]
			if c != null and t > 0.3 and c.get("h", 9.0) > 1.2:
				var nv := Vector2(c.x, c.z) - pos if c.has("x") else f
				if nv.normalized().dot(f) > 0.5:
					crashed = true
					set_state("stun")
					hp = maxf(1.0, hp - 10.0)
					Sfx.at("crash", at())
					world.add_shake(0.45 if d < 12.0 else 0.1)
					world.fx.dust(pos.x, pos.y, 8, 0.5)
					world.fx.shards(at() + Vector3(0, 1, 0), 8, crystal)
					q.kick(1, Vector3(-9, 0, 3))
					if c.kind == "tree":
						world.fx.leaves(c.x, c.z, 16)
					world.say(head_pos(), "撞擊 暈眩", "y")
					return
			if run > charge_dist or t > 2.6:
				crashed = false
				set_state("skid")
				spd = sp
		"skid":
			spd *= exp(-4.0 * dt)
			go(f, spd, dt)
			if randf() < dt * 20.0 and spd > 2.0:
				world.fx.dust(pos.x, pos.y, 1, 0.45)
			if t > 1.15:
				spd = 0.0
				set_state("stalk")
				cd = randf_range(1.4, 2.6)
		"gore":
			if t < 0.4:
				face(ty, 4.0, dt)
			if t > 0.38 and t < 0.56:
				go(f, 4.0, dt)
			try_blow()
			if t > 0.74 and more > 0 and has and d < 3.0:      # 反方向再甩一次
				more -= 1
				gs = -gs
				set_state("gore")
				t = 0.10
				Sfx.at("grunt", at())
			elif t > 0.95:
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

func pose(_dt: float) -> void:
	q.cp = Vector3.ZERO
	q.cr = Vector3.ZERO
	q.rr = Vector3.ZERO
	q.hr = Vector3(0.12, 0, 0)
	q.jw = 0.0
	q.brace = Vector2.ZERO
	q.stiff = 15.0
	q.free = [null, null, null, null]
	var br := sin(world.time * 2.4 + id)
	match state:
		"roam":
			q.hr = Vector3(0.42 + 0.14 * sin(world.time * 1.3 + id), 0.18 * sin(world.time * 0.7 + id), 0)
			q.cp.y = 0.006 * br
		"stalk":
			q.hr = Vector3(0.05, _aim(0.7), 0)
			q.cp.y = 0.008 * br
		"tele":
			var p := sin(t * 13.0)
			q.cr = Vector3(0.20, 0, 0)
			q.cp = Vector3(0, -0.07, -0.10)
			q.rr = Vector3(-0.10, 0, 0)
			q.hr = Vector3(0.42, 0.10 * sin(t * 9.0), 0.06 * sin(t * 17.0))
			q.jw = 0.3
			q.free[0] = Vector3(-0.2, 0.10 + 0.10 * p, 0.42 - 0.22 * p)
		"charge":
			q.stiff = 22.0
			q.cr = Vector3(0.06, 0, 0)
			q.hr = Vector3(0.40, 0, 0)
			q.cp.y = -0.03
			q.jw = 0.35
		"skid":
			q.cr = Vector3(0.10 if t < 0.5 else 0.0, 0.25 * exp(-t * 2.0), 0)
			q.cp = Vector3(0, -0.10 * exp(-t * 2.0), -0.12 * exp(-t * 2.0))
			q.brace = Vector2(0, 0.20 * exp(-t * 2.5))
			q.hr = Vector3(-0.15 * exp(-t * 2.0), sin(t * 6.0) * 0.3 * smoothstep(0.3, 0.6, t), 0)
		"gore":
			q.stiff = 26.0
			var w := smoothstep(0.0, 0.40, t)
			var s := smoothstep(0.42, 0.54, t)
			q.hr = Vector3(lerpf(0.55 * w, -0.65, s), gs * lerpf(-0.75 * w, 0.75, s), gs * lerpf(0.25 * w, -0.35, s))
			q.cr = Vector3(lerpf(0.14 * w, -0.14, s), gs * lerpf(-0.18 * w, 0.24, s), 0)
			q.cp = Vector3(0, lerpf(-0.06 * w, 0.03, s), lerpf(-0.12 * w, 0.16, s))
			q.jw = 0.4 * w
		"stun":
			q.stiff = 9.0
			var w := sin(t * 5.0)
			q.cr = Vector3(0.10, w * 0.06, w * 0.13)
			q.cp.y = -0.12
			q.hr = Vector3(0.45, sin(t * 5.0 - 0.8) * 0.45, w * 0.3)
			q.jw = 0.45
		"flinch":
			var u := sin(clampf(t / 0.4, 0.0, 1.0) * PI)
			q.cr = Vector3(-0.16 * u, 0, 0.1 * u)
			q.hr = Vector3(-0.4 * u, 0.4 * u, 0)
			q.jw = 0.5 * u
		"dead":
			dead_pose()
