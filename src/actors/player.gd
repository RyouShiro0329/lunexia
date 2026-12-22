class_name PlayerActor
## 一名玩家的角色。只讀自己的 PlayerInput 與 PlayerProfile，所以本機或連線玩家都用同一套。

const TREE := ["hips", [["torso", [["head"], ["armUL", [["armLL"]]], ["armUR", [["armLR"]]]]], ["legUL", [["legLL"]]], ["legUR", [["legLR"]]]]]
const BLADE_LEN := {"sword": 1.05, "dagger": 0.4, "dao": 0.97, "greatsword": 1.5}
const RUN_SPEED := 4.6

var world
var profile: PlayerProfile
var input: PlayerInput
var index := 0
var rig: Rig
var trail: MeshInstance3D
var pos := Vector2.ZERO          ## 世界座標的 (x, z)
var yaw := 0.0
var dir := Vector2(0, 1)         ## 面向
var move_dir := Vector2(0, 1)
var hp := 100.0
var st := 100.0
var st_t := 0.0
var state := "idle"
var t := 0.0
var ph := 0.0
var spd := 0.0
var vel := Vector2.ZERO          ## 被擊退的速度
var inv := 0.0                   ## 無敵時間
var radius := 0.38
var atk := {}                    ## 目前的招式
var combo_i := 0
var combo_t := 0.0
var block_t := 0.0
var draw_t := 0.0                ## 拉弓程度 0~1
var reload_t := 0.0
var loaded := {}                 ## 武器 id -> 是否已裝填
var charge := 0.0                ## 給介面畫蓄力圈：0~1
var charge_stage := 0            ## 重擊蓄到第幾段
var charge_max := 0              ## 這把武器的重擊共幾段
var _hitset: Array = []
var _hold := 0.0
var _atk_prev := false
var _buf_light := 0.0
var _buf_heavy := 0.0
var _buf_stage := 1
var rig_flash := 0.0
var _quaked := false
var _step_t := 0.0
var _weapon_nodes := {}
var _shield: Node3D
var _trail_pts: Array = []
var _shown := ""

func _init(w, p_profile: PlayerProfile, p_input: PlayerInput, p_index: int) -> void:
	world = w
	profile = p_profile
	input = p_input
	index = p_index
	rig = Rig.new(TREE, ModelLib.make_mats())
	rig.add_socket("hand_r", "armLR", Vector3(-0.265, 0.79, 0.01) - ModelLib.pivot("armLR"))
	rig.add_socket("hand_l", "armLL", Vector3(0.265, 0.79, 0.01) - ModelLib.pivot("armLL"))
	rig.add_socket("shield", "armLL", Vector3(0.075, -0.16, 0.0))
	for id in Weapons.DEFS:
		var d: Dictionary = Weapons.DEFS[id]
		var holder := Node3D.new()
		rig.joints["hand_l" if d.hand == "l" else "hand_r"].add_child(holder)
		ModelLib.add_mesh(holder, ModelLib.mesh(d.model), rig.mats)
		holder.visible = false
		_weapon_nodes[id] = holder
		if d.type == "gun":
			loaded[id] = true
	_shield = Node3D.new()
	rig.joints["shield"].add_child(_shield)
	ModelLib.add_mesh(_shield, ModelLib.mesh("shield"), rig.mats)
	trail = MeshInstance3D.new()
	trail.mesh = ImmediateMesh.new()
	var fm := ShaderMaterial.new()
	fm.shader = preload("res://shaders/flat.gdshader")
	trail.material_override = fm
	trail.layers = PixelView.LAYER_COLOR
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	profile.changed.connect(refresh_equipment)
	refresh_equipment()

# ---------- 查詢 ----------
func alive() -> bool:
	return state != "dead"

func weapon_id() -> String:
	return profile.weapon()

func wdef() -> Dictionary:
	return Weapons.get_def(profile.weapon())

func has_shield() -> bool:
	var w := wdef()
	return profile.shield_on and profile.count("shield") > 0 and w.type == "melee" and not w.get("two_hand", false)

func ammo() -> int:
	var w := wdef()
	return profile.count(w.ammo) if w.has("ammo") else -1

func is_loaded() -> bool:
	return loaded.get(weapon_id(), false)

func facing() -> Vector2:
	return Vector2(sin(yaw), cos(yaw))

func ground() -> Vector3:
	return Forest.ground(pos.x, pos.y)

func busy() -> bool:
	return state in ["roll", "hurt", "down", "dead", "heal", "atk"]

func refresh_equipment() -> void:
	var id := weapon_id()
	if id != _shown:
		_shown = id
		for k in _weapon_nodes:
			_weapon_nodes[k].visible = k == id
		if state in ["draw", "reload", "shot", "block", "ready"]:
			set_state("idle")
	_shield.visible = has_shield()

func set_state(s: String) -> void:
	state = s
	t = 0.0
	_hitset.clear()

func respawn(p: Vector2) -> void:
	pos = p
	yaw = 0.0
	dir = Vector2(0, 1)
	hp = profile.max_hp()
	st = profile.max_st()
	vel = Vector2.ZERO
	inv = 0.0
	combo_i = 0
	for k in loaded:
		loaded[k] = true
	set_state("idle")
	_place()

func _place() -> void:
	rig.root.position = ground()
	rig.root.rotation.y = yaw

func _say(text: String, kind: String = "") -> void:
	world.say(ground() + Vector3(0, 2.0, 0), text, kind)

# ---------- 每格推進 ----------
func step(dt: float) -> void:
	t += dt
	inv = maxf(0.0, inv - dt)
	var w := wdef()
	var melee: bool = w.type == "melee"
	var pressed := input.attack and not _atk_prev
	var released := not input.attack and _atk_prev
	_atk_prev = input.attack
	if pressed:
		_hold = 0.0
	if input.attack:
		_hold += dt
	_buf_light = maxf(0.0, _buf_light - dt)
	_buf_heavy = maxf(0.0, _buf_heavy - dt)
	charge = 0.0
	var prev_stage := charge_stage
	charge_stage = 0
	charge_max = w.heavy.size() if melee else 0
	var stage := Weapons.heavy_stage(w, _hold) if melee else 0
	if melee and alive():
		# 放開時才出手：按得短是輕擊，按滿蓄力時間是重擊
		if released:
			if stage == 0:
				_buf_light = 0.3
			else:
				_buf_heavy = 0.35
				_buf_stage = stage
		if input.attack:
			charge = Weapons.heavy_progress(w, _hold)
			charge_stage = stage
			if stage > prev_stage and stage > 1 and state == "ready":      # 蓄到下一段的提示
				Sfx.play("reload", 0.9 + 0.25 * stage)
				rig_flash = 0.7
				_say(w.heavy[stage - 1].name, "y")
	rig_flash = maxf(0.0, rig_flash - dt * 4.0)
	rig.set_hit(rig_flash)
	var mv := input.world_move()
	var m := minf(1.0, input.move.length())
	var mvn := mv.normalized() if m > 0.15 else Vector2.ZERO
	st_t -= dt
	if st_t <= 0.0 and st < profile.max_st() and alive():
		st = minf(profile.max_st(), st + (10.0 if state == "block" or state == "draw" else (12.0 if state == "heal" else 30.0)) * dt)
	combo_t -= dt
	if combo_t <= 0.0:
		combo_i = 0
	var sp := 0.0
	move_dir = dir
	var fast_turn := false
	match state:
		"idle", "run":
			if m > 0.15:
				dir = mvn
				move_dir = dir
				sp = RUN_SPEED * m
				state = "run"
			else:
				state = "idle"
			if input.swap > 0.0:
				input.swap = 0.0
				profile.active = 1 - profile.active
				profile.changed.emit()
				Sfx.play("reload", 0.8)
				_say(wdef().name)
			elif input.roll > 0.0 and st > 0.0:
				_roll(mvn)
			elif input.item > 0.0:
				input.item = 0.0
				if profile.count("bandage") <= 0:
					_say("沒有繃帶", "d")
				elif hp < profile.max_hp():
					set_state("heal")
			elif melee:
				if input.block and st > 0.0:
					set_state("block")
					block_t = 0.0
				elif _buf_heavy > 0.0:
					_melee(Weapons.heavy_attack(w, _buf_stage))
				elif _buf_light > 0.0:
					_melee(_light(w))
				elif input.attack and stage > 0 and st > 0.0:
					set_state("ready")
			elif w.type == "bow":
				if pressed and ammo() <= 0:
					_say("沒有箭", "d")
				elif input.attack and ammo() > 0:
					if st > 0.0:
						set_state("draw")
						draw_t = 0.0
						Sfx.play("reload", 0.6)
			elif pressed:
				if is_loaded():
					_fire(w, 1.0)
				elif ammo() > 0:
					set_state("reload")
					reload_t = 0.0
				else:
					_say("沒有彈藥", "d")
		"atk":
			fast_turn = true
			var a := atk
			if t < a.a1:
				sp = a.lunge * smoothstep(a.a0 - 0.14, a.a0, t) * (1.0 - smoothstep(a.a0, a.a1 + 0.05, t))
			if t >= a.a0 and t <= a.a1:
				_melee_hits(a, w)
				if a.get("quake", false) and not _quaked:      # 崩擊砸地
					_quaked = true
					var hp3 := pos + dir * 1.6
					world.fx.dust(hp3.x, hp3.y, 14, 0.7)
					world.add_shake(0.6)
					Sfx.play("crash")
			var window: float = a.dur - 0.3
			if t > window and t > a.a1 + 0.04 and not a.get("auto", false):
				if input.roll > 0.0 and st > 0.0:
					_roll(mvn)
				elif input.block and st > 0.0 and melee:
					set_state("block")
					block_t = 0.0
				elif _buf_heavy > 0.0 and melee:
					_melee(Weapons.heavy_attack(w, _buf_stage))
				elif _buf_light > 0.0 and melee:
					_melee(_light(w))
				elif melee and input.attack and stage > 0 and st > 0.0:
					set_state("ready")
			if state == "atk" and t >= a.dur:
				set_state("idle")
		"ready":       # 蓄力中：舉著武器慢慢走，放開就砍
			charge = 1.0
			var e = world.nearest_enemy(pos, 6.0)
			if e != null:
				dir = (e.pos - pos).normalized()
			elif m > 0.15:
				dir = mvn
			if m > 0.15:
				move_dir = mvn
				sp = w.get("charge_speed", 1.6) * m
			if input.roll > 0.0 and st > 0.0:
				_roll(mvn)
			elif input.block and st > 0.0:
				set_state("block")
				block_t = 0.0
			elif not input.attack:
				_melee(Weapons.heavy_attack(w, maxi(1, _buf_stage)), true)
				if state == "ready":
					set_state("idle")
		"block":
			block_t += dt
			var e = world.nearest_enemy(pos, 9.0)
			if e != null:
				dir = (e.pos - pos).normalized()
			elif m > 0.15:
				dir = mvn
			if m > 0.15:
				move_dir = mvn
				sp = 1.8 * m
			if input.roll > 0.0 and st > 0.0:
				_roll(mvn)
			elif _buf_heavy > 0.0:
				_melee(Weapons.heavy_attack(w, _buf_stage))
			elif _buf_light > 0.0:
				_melee(_light(w))
			elif not input.block or st <= 0.0 or not melee:
				set_state("idle")
		"draw":
			var rate := 1.25 if profile.has_skill("hunter") else 1.0
			draw_t = minf(1.0, draw_t + dt * rate / w.draw)
			charge = draw_t
			dir = _aim_dir()
			fast_turn = true
			if m > 0.15:
				move_dir = mvn
				sp = 1.7 * m
			if input.roll > 0.0 and st > 0.0:
				_roll(mvn)
			elif not input.attack:
				if draw_t > 0.25:
					_fire(w, draw_t)
				else:
					set_state("idle")
		"reload":
			var rate := 1.25 if profile.has_skill("hunter") else 1.0
			reload_t += dt * rate
			charge = clampf(reload_t / w.reload, 0.0, 1.0)
			if m > 0.15:
				dir = mvn
				move_dir = dir
				sp = 2.2 * m
			if input.roll > 0.0 and st > 0.0:
				_roll(mvn)
			elif input.swap > 0.0:
				set_state("idle")
			elif reload_t >= w.reload:
				loaded[weapon_id()] = true
				Sfx.play("reload")
				set_state("idle")
		"shot":
			if t > 0.4:
				set_state("idle")
				if w.type == "gun" and not is_loaded() and ammo() > 0:
					set_state("reload")
					reload_t = 0.0
		"roll":
			sp = 8.6 * (1.0 - smoothstep(0.3, 0.55, t))
			fast_turn = true
			if t >= 0.55:
				set_state("idle")
		"hurt":
			if t > 0.42:
				set_state("idle")
		"down":
			if t > 1.05:
				set_state("idle")
		"heal":
			var need := 1.6 * (0.65 if profile.has_skill("medic") else 1.0)
			charge = clampf(t / need, 0.0, 1.0)
			if t > need:
				var amount := 45.0 + (15.0 if profile.has_skill("medic") else 0.0)
				profile.add("bandage", -1)
				hp = minf(profile.max_hp(), hp + amount)
				Sfx.play("heal")
				_say("+%d" % int(amount), "g")
				set_state("idle")
	spd = sp
	vel *= exp(-7.0 * dt)
	pos += (move_dir * sp + vel) * dt
	pos = world.forest.collide(pos, radius)[0]
	if state != "roll":
		for e in world.enemies:
			if not e.alive():
				continue
			var dv: Vector2 = pos - e.pos
			var d := dv.length()
			if d < 1.0 and d > 0.01:
				pos = e.pos + dv / d
		for o in world.players:
			if o == self or not o.alive():
				continue
			var dv: Vector2 = pos - o.pos
			if dv.length() < 0.7 and dv.length() > 0.01:
				pos = o.pos + dv.normalized() * 0.7
	if sp > 0.5 and state in ["run", "block", "draw", "reload", "ready"]:
		ph += dt * sp * 2.05
		_step_t -= dt * sp
		if _step_t < 0.0:
			_step_t = 1.5
			Sfx.play("step", 1.0, -8.0)
	yaw += angle_difference(yaw, atan2(dir.x, dir.y)) * (1.0 - exp(-(30.0 if fast_turn else 13.0) * dt))
	_place()
	PlayerAnim.apply(self, dt)
	_step_trail(dt)

# ---------- 動作 ----------
func _light(w: Dictionary) -> Dictionary:
	var list: Array = w.light
	var n := list.size() + (1 if profile.has_skill("combo") else 0)
	var i := combo_i % n
	if i < list.size():
		return list[i]
	var a: Dictionary = list[0].duplicate()
	a.dmg = a.dmg * 1.3
	return a

func _roll(mvn: Vector2) -> void:
	st = maxf(0.0, st - 22.0 * (0.7 if profile.has_skill("light_foot") else 1.0))
	st_t = 0.75
	if mvn != Vector2.ZERO:
		dir = mvn
	input.roll = 0.0
	set_state("roll")
	inv = 0.36
	Sfx.play("roll")

## charged：已經蓄好力，跳過舉起武器的前段
func _melee(a: Dictionary, charged: bool = false) -> void:
	if st <= 0.0:
		return
	st = maxf(0.0, st - a.st)
	st_t = 0.75
	atk = a
	set_state("atk")
	_quaked = false
	if charged:
		t = maxf(0.0, a.a0 - 0.1)
	_buf_light = 0.0
	_buf_heavy = 0.0
	combo_i += 1
	combo_t = a.dur + 0.45
	var want := dir
	if input.move.length() > 0.25:
		want = input.world_move().normalized()
	var e = world.nearest_enemy(pos, 5.0, want, 0.1)
	if e == null:
		e = world.nearest_enemy(pos, 3.2)
	dir = (e.pos - pos).normalized() if e != null else want
	Sfx.play("swing", 0.7 if a.get("heavy", false) else 1.0)

## 完美格擋後的自動反擊
func _auto(a: Dictionary, enemy) -> void:
	atk = a
	set_state("atk")
	dir = (enemy.pos - pos).normalized()
	Sfx.play("swing", 1.2)

func _melee_hits(a: Dictionary, w: Dictionary) -> void:
	for e in world.enemies:
		if not e.alive() or _hitset.has(e):
			continue
		var ev: Vector2 = e.pos - pos
		var d := ev.length()
		if d - e.radius - 0.05 > a.reach:
			continue
		if d > 0.7 and acos(clampf(ev.dot(dir) / d, -1.0, 1.0)) > a.arc:
			continue
		_hitset.append(e)
		var counter: bool = a.get("auto", false) and not a.get("blunt", false)
		e.take_hit({"dmg": a.dmg * profile.melee_mul(), "dir": ev / maxf(d, 0.001), "heavy": a.get("heavy", false) or counter, "src": self,
			"skull": 1.0 if a.get("auto", false) else 0.6, "back": w.get("back", 1.25), "stun": a.get("stun", 0.0), "blunt": a.get("blunt", false), "counter": counter})

func _aim_target():
	var f := Vector2(sin(input.cam_yaw), cos(input.cam_yaw))
	return world.nearest_enemy(pos, 34.0, f, 0.72)

func _aim_dir() -> Vector2:
	var e = _aim_target()
	if e != null:
		return (e.pos - pos).normalized()
	return Vector2(sin(input.cam_yaw), cos(input.cam_yaw))

func _fire(w: Dictionary, power: float) -> void:
	profile.add(w.ammo, -1)
	st = maxf(0.0, st - w.st)
	st_t = 0.6
	dir = _aim_dir()
	var speed: float = lerpf(w.speed[0], w.speed[1], power) if w.type == "bow" else w.speed
	var dmg: float = (lerpf(w.dmg[0], w.dmg[1], power) if w.type == "bow" else w.dmg) * profile.ranged_mul()
	var from := ground() + Vector3(dir.x * 0.7, 1.35, dir.y * 0.7)
	var aim := from + Vector3(dir.x, 0, dir.y) * 20.0
	var e = _aim_target()
	if e != null:
		var tt: float = pos.distance_to(e.pos) / speed
		var ep: Vector2 = e.pos + e.velocity() * tt * 0.5
		aim = Forest.ground(ep.x, ep.y) + Vector3(0, 0.75 + 0.5 * w.get("gravity", 0.0) * tt * tt, 0)
	world.projectiles.fire(self, w, from, (aim - from).normalized() * speed, dmg)
	if w.type == "gun":
		loaded[weapon_id()] = false
	if w.get("smoke", false):
		world.fx.smoke(from, Vector3(dir.x, 0.1, dir.y), 14)
		world.fx.sparks(from, 6)
		world.add_shake(0.3)
		for en in world.enemies:
			if en.alive() and en.pos.distance_to(pos) < w.get("scare", 0.0) and en.state != "charge":
				en.stagger()
	Sfx.play("gun" if w.proj == "bullet" else ("xbow" if w.proj == "bolt" else "bow"))
	vel -= dir * (3.0 if w.proj == "bullet" else 0.5)
	set_state("shot")

# ---------- 受擊 ----------
## info：dmg、dir（攻擊行進方向）、down 是否擊倒、src 攻擊者、kind。回傳 miss / hit / block / parry
func take_hit(info: Dictionary) -> String:
	if state == "dead" or inv > 0.0:
		return "miss"
	var d: Vector2 = info.dir
	var src = info.src
	var down: bool = info.get("down", false)
	var w := wdef()
	if state == "block" and facing().dot((src.pos - pos).normalized()) > 0.2:
		var shield := has_shield()
		var window: float = w.parry + (0.08 if profile.has_skill("parry") else 0.0)
		if block_t <= window:
			world.hitstop(0.12)
			world.add_shake(0.25)
			Sfx.play("parry")
			world.fx.sparks(ground() + Vector3(dir.x * 0.6, 1.2, dir.y * 0.6), 10)
			_say("完美格擋", "y")
			st = minf(profile.max_st(), st + 15.0)
			inv = 0.6
			src.stagger()
			if shield:
				_auto(Weapons.BASH, src)
			elif w.riposte > 0.0:
				var r: Dictionary = Weapons.RIPOSTE.duplicate()
				r.dmg = w.light[0].dmg * w.riposte
				_auto(r, src)
			world.player_event.emit(self, "parry")
			return "parry"
		var k: float = (Weapons.SHIELD.block if shield else w.block) * (0.7 if profile.has_skill("guard") else 1.0)
		var red: float = (0.8 if down else 1.0) if shield else (0.4 if down else 0.75)
		st -= info.dmg * k
		st_t = 0.9
		if st <= 0.0:
			st = 0.0
			_say("破防", "d")
			return _damage(info.dmg * 0.6, d, false)
		hp -= info.dmg * (1.0 - red)
		vel = d * (6.0 if down else 2.5)
		Sfx.play("block")
		world.add_shake(0.2)
		world.fx.sparks(ground() + Vector3(dir.x * 0.6, 1.2, dir.y * 0.6), 4)
		_say("格擋")
		if hp <= 0.0:
			return _damage(0.0, d, false)
		return "block"
	return _damage(info.dmg, d, down)

func _damage(dmg: float, d: Vector2, down: bool) -> String:
	hp -= dmg
	vel = d * (9.0 if down else 5.0)
	world.add_shake(0.5 if down else 0.3)
	world.hitstop(0.07)
	Sfx.play("hurt")
	world.fx.blood(ground() + Vector3(0, 1.1, 0), 10 if down else 6, d)
	world.player_event.emit(self, "hurt")
	if hp <= 0.0:
		hp = 0.0
		set_state("dead")
		world.on_player_dead(self)
	else:
		set_state("down" if down else "hurt")
		inv = 1.3 if down else 0.5
	return "hit"

# ---------- 刀光 ----------
func _step_trail(dt: float) -> void:
	for s in _trail_pts:
		s.t += dt
	while _trail_pts.size() > 0 and _trail_pts[0].t > 0.14:
		_trail_pts.pop_front()
	var id := weapon_id()
	if state == "atk" and BLADE_LEN.has(id) and not atk.get("blunt", false) and t > atk.a0 - 0.06 and t < atk.a1 + 0.05:
		var x: Transform3D = rig.joints["hand_r"].global_transform
		var l: float = BLADE_LEN[id]
		_trail_pts.append({"a": x * Vector3(0, 0, l * 0.4), "b": x * Vector3(0, 0, l), "t": 0.0})
		if _trail_pts.size() > 10:
			_trail_pts.pop_front()
	var im: ImmediateMesh = trail.mesh
	im.clear_surfaces()
	if _trail_pts.size() < 2:
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	im.surface_set_color(Color(0.95, 0.94, 0.82, 1.0))
	for i in _trail_pts.size() - 1:
		var s0: Dictionary = _trail_pts[i]
		var s1: Dictionary = _trail_pts[i + 1]
		var a0: Vector3 = s0.b.lerp(s0.a, clampf(1.0 - s0.t / 0.14, 0.0, 1.0))
		var a1: Vector3 = s1.b.lerp(s1.a, clampf(1.0 - s1.t / 0.14, 0.0, 1.0))
		for v in [a0, s0.b, s1.b, a0, s1.b, a1]:
			im.surface_add_vertex(v)
	im.surface_end()
