extends PlayerActor
## 試作（可丟棄）：照 arts.gd 的資料出招的主角。普攻、格擋、翻滾、次元斬沿用原本的 PlayerActor，這裡只多了「招式」。
## 揮砍的動作借用原本的 atk 狀態（刀光、前衝、判定都一樣），其他動作用自己的 art 狀態，姿勢在 poses.gd。

const Arts := preload("res://src/trial/arts.gd")
const Poses := preload("res://src/trial/poses.gd")
const MOON := Color(0.50, 0.68, 1.0)
const SPEAR := {
	"name": "長槍", "type": "melee", "model": "spear", "hand": "r", "two_hand": true, "trait": "",
	"light": [
		{"anim": "stab", "dur": 0.46, "a0": 0.16, "a1": 0.27, "dmg": 20, "st": 11, "reach": 3.1, "arc": 0.42, "lunge": 2.6},
		{"anim": "stab", "dur": 0.44, "a0": 0.14, "a1": 0.25, "dmg": 20, "st": 11, "reach": 3.1, "arc": 0.42, "lunge": 2.6},
		{"anim": "sweep", "dur": 0.74, "a0": 0.27, "a1": 0.42, "dmg": 29, "st": 16, "reach": 3.0, "arc": 1.9, "lunge": 1.6},
	],
	"heavy": [{"hold": 0.35, "name": "長刺", "anim": "stab", "dur": 0.85, "a0": 0.34, "a1": 0.48, "dmg": 62, "st": 28, "reach": 3.6, "arc": 0.4, "lunge": 7.0, "heavy": true}],
	"block": 0.9, "parry": 0.18, "riposte": 0.0, "back": 1.25, "charge_speed": 1.4,
}
const OFF := {      # 副手鍵的動作：做完就回到主武器，不能強化
	"shield": {"seq": [{"anim": "bash", "dur": 0.5, "a0": 0.12, "a1": 0.26, "dmg": 18, "blunt": true, "stun": 1.7, "reach": 2.0, "arc": 1.2, "lunge": 6.0}]},
	"bow": {"seq": [{"pose": "bow", "draw": 0.16, "dur": 0.42, "cancel": 0.3, "ev": [[0.2, "fire", {"dmg": 30, "speed": 44.0}]]}]},
	"crossbow": {"seq": [{"pose": "gun", "dur": 0.42, "cancel": 0.32, "ev": [[0.18, "fire", {"dmg": 56, "speed": 54.0}]]}]},
	"dagger": {"seq": [{"anim": "stab", "dur": 0.26, "a0": 0.08, "a1": 0.17, "dmg": 26, "back": 2.0, "reach": 1.9, "arc": 0.7, "lunge": 9.0}, {"pose": "hop", "dur": 0.34, "cancel": 0.24, "inv": [0.0, 0.3], "ev": [[0.0, "leap", {"v": 3.4, "d": 2.6, "T": 0.3, "to": "back"}]]}]},
}

var book                         ## 學了什麼、帶了哪幾招（book.gd）
var cds := {}                    ## 招式 -> [剩幾秒, 總共幾秒]
var buffs := {}                  ## 增益 -> 剩幾秒（quick 是剩幾發）
var art := ""                    ## 正在用的招式，空的是沒有
var lv := 1
var seq: Array = []
var cur := {}                    ## 正在做的那一個動作
var want := ""                   ## 剛按下、等著出的招式
var want_t := 0.0
var soak := 0.0                  ## 吸收了多少傷害
var gloom := 0.0                 ## 四周要壓多暗
var since_fire := 9.0            ## 這個動作射出去幾秒了（後座力姿勢用）
var _i := 0
var _rep := 0
var _loop := 0
var _done: Array = []
var _tk := [0.0, 0.0]
var _dash := {}
var _leap := Vector2.ZERO        ## 跳躍時的水平速度
var _leap_t := 0.0
var _mark := Vector3.ZERO
var _seen: Array = []
var _power := 1.0
var _tmp := ""                   ## 副手鍵暫時拿在手上的武器
var _half := false
var _flip := false
var _wave_at := -1.0             ## 附刃：這一刀揮到幾秒時放出劍氣
var _spark := 0.0

func _init(w, p_profile: PlayerProfile, p_input: PlayerInput, p_index: int, p_who: String = "ryohaku") -> void:
	super(w, p_profile, p_input, p_index, p_who)
	var hn := Node3D.new()
	hn.position = Vector3(-3.0, -12.0, -5.4) * Body.U
	hn.quaternion = IK.aim(Vector3(0.24, 0.97, 0.0), Vector3(0, 0, -1))
	body.torso.add_child(hn)
	var holder := Node3D.new()
	hn.add_child(holder)
	ModelLib.add_part(holder, "spear", body.mats)
	_hol["spear"] = hn
	_wn["spear"] = holder
	refresh_equipment()

func has(id: String) -> bool:
	return book != null and book.level(id) > 0

func weapon_id() -> String:
	return _tmp if _tmp != "" else profile.weapon()

func wdef() -> Dictionary:
	return SPEAR if weapon_id() == "spear" else Weapons.get_def(weapon_id())

func has_shield() -> bool:
	return book != null and book.off == "shield" and not _half and weapon_id() == "sword"

func style() -> String:
	if armed and _half:
		return "half"
	return "sp" if armed and weapon_id() == "spear" else super()

func gain_ult(v: float) -> void:
	super(v * (1.3 if has("calm") else 1.0))

func _place_weapons() -> void:
	if not _wn.has("spear"):
		return
	var act := weapon_id()
	holster_side = "hip" if act == "dao" or act == "dagger" else "back"
	for id in _wn:
		_wn[id].visible = false
	for id in profile.slots:
		var n: Node3D = _wn[id]
		n.visible = true
		var to: Node3D = body.grip[1 if id == "bow" else 0] if id == act and armed else _hol[id]
		if n.get_parent() != to:
			n.get_parent().remove_child(n)
			to.add_child(n)
		n.transform = Transform3D.IDENTITY
		if _flip and id == act and armed:      # 倒過來握：尾端朝前
			n.transform = Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, 0, 0.62))
	_saya.visible = "dao" in profile.slots
	var sh := has_shield()
	_shield.visible = sh and armed
	_shield_back.visible = book != null and book.off == "shield" and profile.weapon() == "sword" and not _shield.visible
	_off_hand.visible = armed and act == "dagger" and profile.weapon() == "dagger"
	_arrow.visible = false

# ---------- 出招 ----------
func press(id: String) -> void:
	if id != "":
		want = id
		want_t = 0.35

func press_off() -> void:
	press("off:" + book.off)

func def_of(id: String) -> Dictionary:
	return OFF[id.substr(4)] if id.begins_with("off:") else Arts.ARTS[id]

## 現在為什麼不能用這一招，空的是可以用
func blocked(id: String) -> String:
	var a := def_of(id)
	if cds.has(id) and not (id == "s-ripo" and buffs.has("read")):
		return "冷卻中"
	if a.get("need", "") == "shield" and book.off != "shield":
		return "沒有帶盾"
	if a.get("core", false) and ult < 100.0:
		return "核心還沒集滿"
	if mp < a.get("mp", 0):
		return "魔力不足"
	if st <= 0.0 and a.get("st", 0) > 0:
		return "耐力不足"
	return ""

func start(id: String) -> bool:
	want = ""
	var a := def_of(id)
	var why := blocked(id)
	if why != "":
		_say(why, "d")
		Sfx.play("tick", 0.6)
		return false
	_clean()
	var off := id.begins_with("off:")
	lv = 1 if off else maxi(1, book.level(id))
	st = maxf(0.0, st - a.get("st", 0))
	st_t = 0.75
	mp -= a.get("mp", 0)
	_power = 1.25 if lv >= 2 else 1.0
	var flow: bool = a.get("iai", false) and buffs.has("flow")
	if a.get("iai", false):
		_power *= (1.15 if has("stance") else 1.0) * (1.4 if flow else 1.0)
	if a.get("half", false) and has("s-half"):
		_power *= 1.15
	if id == "s-ripo" and buffs.has("read"):
		_power *= 2.0
	if weapon_id() in ["bow", "crossbow"] and (has("b-eye") or has("x-steady")):
		_power *= 1.1
	if a.get("core", false):
		ult = 0.0
	else:
		var cd: float = Arts.OFFS[id.substr(4)].cd if off else (a.get("cd3", a.cd) if lv >= 3 else a.cd)
		cd *= (0.8 if a.get("iai", false) and has("sheath") else 1.0) * (0.5 if id == "step" and has("twin") else 1.0)
		cds[id] = [cd, cd]
	art = id
	seq = a.seq
	soak = 0.0
	_i = 0
	_rep = 0
	_loop = 0
	_seen.clear()
	if off and book.off != "shield":
		_tmp = book.off
	if flow:
		buffs.erase("flow")
		if seq[0].get("pose", "") == "stance" and not seq[0].has("guard"):
			_i = 1
	if id == "s-ripo":
		cur = {"was_read": buffs.has("read")}
		buffs.erase("read")
	if not off:
		world.used(id)
	_enter()
	return true

## 第三段的欄位蓋上去
func _res(d: Dictionary) -> Dictionary:
	return d.merged(d.x3, true) if lv >= 3 and d.has("x3") else d

func _enter() -> void:
	var read: bool = cur.get("was_read", false)
	cur = _res(seq[_i]).duplicate()
	if read and cur.has("ripo_stun"):
		cur.stun = cur.ripo_stun
	_done.clear()
	_tk = [0.0, 0.0]
	since_fire = 9.0
	_leap_t = 0.0
	var h: bool = cur.get("half", false)
	var f: bool = cur.get("flip", false)
	if h != _half or f != _flip:
		_half = h
		_flip = f
		_place_weapons()
	_aim(cur.get("aim", ""))
	if cur.has("anim"):
		atk = {"st": 0, "lunge": 0.0, "arc": 1.0, "reach": 2.0, "dmg": 0, "auto": true}.merged(cur, true)
		combo_n += 1
		stomp = false
		_quaked = false
		arm(true, true)
		set_state("atk")
		Sfx.play("swing", 0.7 if cur.get("heavy", false) else 1.05)
	else:
		if cur.pose == "noto":      # 收刀：先握在手上，喀的那一聲才歸鞘
			cur.click = 0.3
			for e in cur.ev:
				if e[1] == "sfx" and e[2][0] == "iai_click":
					cur.click = e[0]
			arm(false, true)
		else:
			arm(not cur.get("sheathed", false), true)
		set_state("art")
	var cl := MOON if cur.get("moon", false) or buffs.has("edge") else Color(0.86, 0.16, 0.12)
	trail.edge = cl
	trail.core = Color(0.90, 0.95, 1.0) if cl == MOON else Color(1.0, 0.98, 0.93)

func _next(to: int = -1) -> void:
	if to >= 0:
		_i = to
		_enter()
		return
	if cur.has("rep") and _rep + 1 < cur.rep[1 if lv >= 3 else 0]:
		_rep += 1
		_enter()
		return
	_rep = 0
	if cur.has("miss_to"):
		_say("露出破綻", "d")
		_next(cur.miss_to)
		return
	_i += 1
	if cur.get("end", false) or _i >= seq.size():
		_loop += 1
		var a := def_of(art)
		if a.has("loop") and _loop < a.loop[1 if lv >= 3 else 0]:
			_i = 0
			_enter()
			return
		set_state("idle" if on_ground else "air")
		return
	_enter()

func _clean() -> void:
	art = ""
	cur = {}
	_dash = {}
	_leap_t = 0.0
	gloom = 0.0
	iai_d = 0.0
	if _tmp != "" or _half or _flip:
		_tmp = ""
		_half = false
		_flip = false
	_place_weapons()

func set_state(s: String) -> void:
	super(s)
	if art != "" and not s in ["art", "atk"]:
		_clean()

func _foe(r: float, skip: Array = []):
	var want_d := input.world_move().normalized() if input.move.length() > 0.25 else dir
	var best = null
	var bd := 1e9
	for e in world.enemies:
		if not e.alive() or absf(e.y - y) > 4.0:
			continue
		var v: Vector2 = e.pos - pos
		var d := v.length()
		if d - e.radius > r:
			continue
		var k := d * (1.35 - 0.45 * v.normalized().dot(want_d)) + (30.0 if skip.has(e) else 0.0)
		if k < bd:
			bd = k
			best = e
	return best

func _aim(how: String) -> void:
	if weapon_id() in ["bow", "crossbow", "musket"] and not cur.has("anim"):
		dir = _aim_dir()
		return
	var e = _foe(14.0, _seen) if how == "next" else (_foe(13.0) if how == "foe" else _foe(5.0))
	if e != null:
		if how == "next":
			_seen.append(e)
		dir = (e.pos - pos).normalized()
	elif input.move.length() > 0.25:
		dir = input.world_move().normalized()

func _tick_art(dt: float) -> void:
	var now := t + dt
	gloom = cur.get("gloom", 0.0)
	since_fire += dt
	yaw = lerp_angle(yaw, atan2(dir.x, dir.y), 1.0 - exp(-24.0 * dt))
	if cur.has("inv") and now >= cur.inv[0] and now <= cur.inv[1]:
		inv = maxf(inv, 0.06)
	if cur.get("draw", 0.0) > 0.0 or cur.get("kneel", false):
		if since_fire > 1.0:
			dir = _aim_dir()
	var me := cur
	for i in cur.get("ev", []).size():
		var e: Array = cur.ev[i]
		if now >= e[0] and not i in _done:
			_done.append(i)
			if e.size() < 4 or lv >= e[3]:
				_event(e[1], e[2] if e.size() > 2 else {})
			if me != cur:
				return
	for k in 2:
		var key: String = ["tick", "tick2"][k]
		if cur.has(key):
			_tk[k] -= dt
			if _tk[k] <= 0.0:
				_tk[k] += cur[key][0]
				_event(cur[key][1], cur[key][2])
	if cur.has("onland") and state == "atk" and on_ground and t > atk.a0:
		_land_events()
	if cur.get("trail", false) and world.time - _ghost_t > 0.05 and vnow.length() > 5.0:
		_ghost_t = world.time
		world.fx.after_image(self, Color(0.95, 0.80, 0.55))
	if cur.get("pose", "") == "noto":
		var c: float = cur.click
		iai_d = lerpf(0.30, 0.05, smoothstep(0.0, c - 0.04, now)) if now < c else 0.0
		_wn["dao"].position = Vector3(0, 0, -iai_d)
	if cur.has("walk") and input.move.length() > 0.15:
		var mv := input.world_move().normalized()
		_drive(mv * cur.walk * minf(1.0, input.move.length()), dt)
		if not cur.has("draw") and _foe(6.0) == null:
			dir = mv
	if _leap_t > 0.0 and not on_ground:
		_leap_t -= dt
		_drive(_leap, dt)
	# 收招或提早結束
	var dur: float = cur.dur
	if cur.get("release", false) and now > 0.25 and (want == art or not cur.has("walk") and input.roll > 0.0):
		if want == art:
			want = ""
			_next()
			return
	var last: bool = cur.get("end", false) or _i >= seq.size() - 1 and (not def_of(art).has("loop") or _loop + 1 >= def_of(art).loop[1 if lv >= 3 else 0]) and (not cur.has("rep") or _rep + 1 >= cur.rep[1 if lv >= 3 else 0])
	var can: float = cur.get("cancel", maxf(cur.a1 + 0.06, dur - 0.28) if cur.has("anim") else dur - 0.12)
	if last and now > can and on_ground and (want != "" or input.roll > 0.0 or input.jump > 0.0 or _buf_light > 0.0 or _buf_heavy > 0.0 or input.block and not cur.has("guard") or _ult_buf > 0.0):
		set_state("idle")
		if want != "":
			start(want)
		return
	if now >= dur and not (cur.get("anim", "") == "plunge" and not on_ground):
		_next()

## 原本的步伐每格會煞車，先把煞車的量補回來
func _drive(v: Vector2, dt: float) -> void:
	vcur = v + v.normalized() * 34.0 * dt

func step(dt: float) -> void:
	for k in cds.keys():
		cds[k][0] -= dt
		if cds[k][0] <= 0.0 or world.sandbox.nocd:
			cds.erase(k)
	for k in buffs.keys():
		if k != "quick":
			buffs[k] -= dt
			if buffs[k] <= 0.0:
				buffs.erase(k)
	want_t -= dt
	if want_t <= 0.0:
		want = ""
	if world.nearest_enemy(pos, 14.0) != null:      # 附近有對手就不要自動收刀
		_peace = 0.0
	if world.sandbox.core:
		ult = 100.0
	if art != "":
		_tick_art(dt)
	elif want != "" and state in ["idle", "run", "block", "ready", "draw", "reload", "shot"] and on_ground:
		start(want)
	elif want != "" and state == "atk" and not atk.get("auto", false) and t > atk.a1 + 0.02 and on_ground:      # 普攻打到之後就能接招
		start(want)
	elif want != "" and state == "atk" and atk.get("auto", false) and t > atk.a1 + 0.05:
		start(want)
	var st0 := st
	var mp0 := mp
	super(dt)
	if st > st0 and st - st0 < 5.0 and has("breath"):
		st = minf(profile.max_st(), st + (st - st0) * 0.4)
	if mp > mp0:
		mp = minf(100.0, mp + (mp - mp0) * (4.0 if has("m-sense") else 2.4))      # 試玩版魔力回得快一點，方便一直試
	if _wave_at >= 0.0 and state == "atk" and art == "":
		if t >= _wave_at:
			_wave_at = -1.0
			_event("wave", {"dmg": 30.0, "size": 1.3, "v": 15.0, "life": 0.5, "roll": randf_range(-0.5, 0.5)})
	elif state != "atk":
		_wave_at = -1.0
	_aura(dt)

func _aura(dt: float) -> void:
	_spark -= dt
	if _spark > 0.0 or not alive():
		return
	_spark = 0.05
	if buffs.has("edge") and armed:
		var x: Transform3D = body.root.transform * body.T * body.grip[0].transform
		var l: float = BLADE_LEN.get(weapon_id(), 1.6)
		world.fx.add(x * Vector3(0, 0, randf_range(0.25, l)), Vector3(randf_range(-0.3, 0.3), randf_range(0.2, 0.9), randf_range(-0.3, 0.3)), randf_range(0.03, 0.07), randf_range(0.25, 0.5), MOON.lightened(randf() * 0.6), 0.0, 1.0)
	if buffs.has("hard"):
		var a := randf() * TAU
		world.fx.add(ground() + Vector3(cos(a) * 0.5, randf_range(0.1, 1.4), sin(a) * 0.5), Vector3(0, 1.0, 0), 0.06, 0.4, Color(1.0, 0.82, 0.45), 0.0, 0.5)

func _try_iai() -> void:
	var c: String = book.core
	if c == "":
		_say("還沒選核心技能", "d")
	elif c == "rift":
		super()
	else:
		start(c)

func _melee(a: Dictionary, charged: bool = false) -> void:
	super(a, charged)
	if state != "atk" or atk != a:
		return
	var last: bool = combo_i % (wdef().light.size() + (1 if profile.has_skill("combo") else 0)) == 0 or a.get("heavy", false)
	var on := buffs.has("edge")
	trail.edge = MOON if on else Color(0.86, 0.16, 0.12)
	trail.core = Color(0.90, 0.95, 1.0) if on else Color(1.0, 0.98, 0.93)
	_wave_at = a.a0 + 0.04 if on and (last or book.level("m-edge") >= 3) else -1.0

func _fire(w: Dictionary, power: float) -> void:
	super(w, power)
	if w.type == "gun" and buffs.get("quick", 0) > 0:
		loaded[weapon_id()] = true
		buffs.quick -= 1
		if buffs.quick <= 0:
			buffs.erase("quick")

# ---------- 位移 ----------
func _move(dt: float) -> void:
	if not _dash.is_empty():
		_dash.t += dt
		var u := clampf(_dash.t / _dash.T, 0.0, 1.0)
		var to: Vector2 = _dash.a.lerp(_dash.b, u)
		var p0 := pos
		var n := maxi(1, ceili(pos.distance_to(to) / 0.35))
		for i in n:
			var q: Vector2 = world.walk(pos, pos + (to - pos) / (n - i), y, radius)[0]
			if absf(Forest.height(q.x, q.y) - y) > 1.0:
				u = 1.0
				break
			pos = q
			y = Forest.height(pos.x, pos.y)
		vnow = (pos - p0) / maxf(dt, 0.004)
		if vnow.length() > 9.0:
			vnow = vnow.normalized() * 9.0
		if _dash.has("cut"):
			for e in world.enemies:
				if e.alive() and not _hitset.has(e) and absf(e.y - y) < 2.0 and Geometry2D.get_closest_point_to_segment(e.pos, p0, pos).distance_to(e.pos) < 1.3 + e.radius:
					_hitset.append(e)
					hurt(e, _dash.cut, dir)
		if world.time - _ghost_t > 0.03:
			_ghost_t = world.time
			world.fx.after_image(self, MOON if _dash.get("bolt", false) else Color(1.0, 0.62, 0.45))
		if u >= 1.0:
			if _dash.has("face"):
				dir = _dash.face
			_dash = {}
		return
	if cur.has("hover"):
		on_ground = false
		vy = 0.0
		y = lerpf(y, Forest.height(pos.x, pos.y) + cur.hover, 1.0 - exp(-5.0 * dt))
		vnow = Vector2.ZERO
		return
	if cur.get("through", false) and state in ["art", "atk"]:      # 穿過敵人，沿路碰到的都算
		var p0 := pos
		var was := state
		state = "roll"      # 翻滾的走法不會被敵人擋住
		super(dt)
		state = was
		if was == "atk" and t <= atk.a1:
			for e in world.enemies:
				if e.alive() and not _hitset.has(e) and absf(e.y - y) < 2.0 and Geometry2D.get_closest_point_to_segment(e.pos, p0, pos).distance_to(e.pos) < 1.0 + e.radius:
					_hitset.append(e)
					hurt(e, atk, dir)
		return
	super(dt)

func _land(gy: float) -> void:
	super(gy)
	if art != "" and cur.has("onland") and state == "atk":
		_land_events()

func _land_events() -> void:
	var l: Array = cur.onland
	cur.erase("onland")
	for e in l:
		if e.size() < 3 or lv >= e[2]:
			_event(e[0], e[1])

# ---------- 打到人 ----------
## h 是招式欄位；k 是另外的倍率
func hurt(e, h: Dictionary, d: Vector2, k: float = 1.0, ranged: bool = false) -> void:
	if not e.alive():
		return
	var blunt: bool = h.get("blunt", false)
	var dmg: float = (h.dmg + soak * h.get("soak", 0.0)) * _power * k
	if h.has("vs") and (e.stun_state() or world.lifted(e)):
		dmg *= h.vs
	var core: bool = art != "" and def_of(art).get("core", false)
	e.take_hit({"dmg": dmg, "dir": d, "heavy": h.get("heavy", false), "src": self, "skull": h.get("skull", 1.0 if blunt or core else 0.6),
		"back": h.get("back", 2.0 if weapon_id() == "dagger" else 1.25), "stun": h.get("stun", 0.0), "blunt": blunt, "counter": h.get("counter", false), "rift": core or h.get("cool", false), "ranged": ranged})
	if e.alive():
		world.afflict(e, h, d)

## 以 c 為中心，半徑 r 內全部打到。arc 是正面半角，不給就是整圈
func around(c: Vector2, h: Dictionary) -> int:
	var n := 0
	for e in world.enemies:
		if not e.alive() or absf(e.y + e.hover * 0.5 - y) > h.get("top", 2.6) + 0.6:
			continue
		var v: Vector2 = e.pos - c
		if v.length() - e.radius > h.r:
			continue
		if h.has("arc") and v.length() > 0.7 and acos(clampf(v.normalized().dot(dir), -1.0, 1.0)) > h.arc:
			continue
		hurt(e, h, v.normalized() if v.length() > 0.05 else dir)
		n += 1
	return n

func _melee_hits(a: Dictionary, w: Dictionary) -> void:
	for e in world.enemies:
		if not e.alive() or _hitset.has(e) or absf(e.y + e.hover - y) > 1.9 + e.height * 0.5:
			continue
		var ev: Vector2 = e.pos - pos
		var d := ev.length()
		var reach: float = a.reach * (1.2 if has("p-reach") and art == "" and weapon_id() == "spear" else 1.0)
		if d - e.radius - 0.05 > reach:
			continue
		if d > 0.7 and acos(clampf(ev.dot(dir) / d, -1.0, 1.0)) > a.arc:
			continue
		_hitset.append(e)
		var to := ev / maxf(d, 0.001)
		if art != "":
			hurt(e, a, to)
		else:
			var counter: bool = a.get("auto", false) and not a.get("blunt", false)
			_power = 1.0
			hurt(e, {"dmg": a.dmg + (7.0 if buffs.has("edge") else 0.0), "heavy": a.get("heavy", false) or counter, "skull": 1.0 if a.get("auto", false) else 0.6, "back": w.get("back", 1.25), "stun": a.get("stun", 0.0), "blunt": a.get("blunt", false), "counter": counter}, to, profile.melee_mul())
		if buffs.has("edge"):
			world.fxs.glint(e.at() + Vector3(0, e.height * 0.6, 0), 0.9)

# ---------- 挨打 ----------
func take_hit(info: Dictionary) -> String:
	if state != "dead" and inv <= 0.0 and art != "" and cur.has("guard"):
		if cur.get("round", false) or facing().dot((info.src.pos - pos).normalized()) > 0.0:
			return _guarded(info)
	if world.sandbox.god:
		info = info.duplicate()
		info.dmg = 0.0
	var tough: bool = buffs.has("hard") or cur.get("armor", false) or state == "atk" and weapon_id() == "greatsword" and has("g-mass") or art != "" and def_of(art).get("need", "") == "shield" and has("s-hold")
	if tough and state != "dead" and inv <= 0.0 and state != "block":
		var dmg: float = info.dmg * (0.5 if buffs.has("hard") else 1.0)
		if hp > dmg:
			hp -= dmg
			rig_flash = 0.8
			vel = info.dir * 1.5
			inv = 0.3
			Sfx.play("block", 0.8)
			world.add_shake(0.2)
			_say("撐住", "y")
			return "hit"
	var r := super(info)
	if r in ["parry", "block"] and has("s-read"):
		buffs.read = 5.0
	if r == "parry" and has("flow"):
		buffs.flow = 5.0
	return r

func dodged() -> void:
	if has("flow"):
		buffs.flow = 5.0

func _guarded(info: Dictionary) -> String:
	var src = info.src
	var d: Vector2 = info.dir
	var to: Vector2 = (src.pos - pos).normalized()
	recoil = 1.0
	world.fx.sparks(ground() + Vector3(to.x * 0.7, 1.1, to.y * 0.7), 10)
	match cur.guard:
		"counter":
			dir = to
			inv = 0.6
			world.hitstop(0.14)
			world.slow(0.35, 0.3)
			world.add_shake(0.3)
			Sfx.play("parry")
			_say("後之先" if art == "after" else "擋下", "y")
			gain_ult(12.0)
			src.stagger()
			_next(cur.hit_to)
			return "parry"
		"spear":
			dir = to
			inv = 0.35
			Sfx.play("crash", 1.2)
			_say("撞上槍尖", "y")
			hurt(src, {"dmg": 95.0, "heavy": true, "stun": 2.8, "skull": 1.0, "knock": 4.0}, to)
			return "parry"
		"soak":
			var got: float = info.dmg
			soak += got
			inv = 0.12
			if not world.sandbox.god:
				hp = maxf(1.0, hp - got * 0.25)
			Sfx.play("block", 0.75)
			world.add_shake(0.25)
			_say("吸收 %d" % roundi(soak), "y")
			vel = d * 1.0
			return "block"
	Sfx.play("block")
	world.add_shake(0.2)
	vel = d * 1.2
	st = maxf(0.0, st - 4.0)
	_say("擋下", "y")
	gain_ult(5.0)
	if has("s-read"):
		buffs.read = 5.0
	if cur.has("reflect"):
		hurt(src, {"dmg": cur.reflect, "blunt": true, "knock": 6.0, "heavy": true}, to)
	return "block"

# ---------- 事件 ----------
func _event(what: String, a) -> void:
	var o: Dictionary = _res(a) if a is Dictionary else {}
	var g := ground()
	var f3 := Vector3(dir.x, 0, dir.y)
	match what:
		"sfx":
			Sfx.play(a[0], a[1] if a.size() > 1 else 1.0, a[2] if a.size() > 2 else 0.0)
		"hit":
			around(pos, o)
		"cuts":
			world.fxs.cuts(g + f3 * 1.2, o.r)
			Sfx.play("cut2", 1.1)
			around(pos + dir * 1.2, o)
		"burst":
			var c: Vector2 = pos + dir * o.get("f", 0.0)
			world.fx.shock(Vector3(c.x, y, c.y), o.r, Vector3(0.7, 0.82, 1.0) if o.get("moon", false) else Vector3(1.0, 0.93, 0.78))
			world.fx.dust(c.x, c.y, 12, 0.8)
			world.add_shake(0.6)
			Sfx.play("crash", 1.0, -3.0)
			around(c, o)
		"dust":
			world.fx.dust(pos.x + dir.x * o.get("f", 0.0), pos.y + dir.y * o.get("f", 0.0), o.n, 0.45)
		"shock":
			world.fx.shock(g + f3 * (1.8 if o.r > 3.0 else 0.0), o.r, Vector3(0.7, 0.82, 1.0) if o.get("moon", false) else Vector3(1.0, 0.93, 0.78))
		"buff":
			buffs[o.k] = o.T
		"dash":
			_go(o)
		"leap":
			_jump_to(o)
		"slash":
			world.fxs.slash(g + Vector3(0, 1.0 + o.get("y", 0.0), 0), dir, o.r, randf_range(-0.35, 0.35), trail.edge)
		"gleam":
			world.fx.gleam(hilt() if weapon_id() == "dao" else g + f3 * 0.6 + Vector3(0, 1.1, 0))
		"mark":
			_mark = g
		"trace":
			world.fxs.trace(_mark + Vector3(0, 0.9, 0), g + Vector3(0, 0.9, 0))
		"line":
			var a2 := Vector2(_mark.x, _mark.z)
			world.fxs.split(_mark + Vector3(0, 0.9, 0), g + Vector3(0, 0.9, 0))
			world.rift.flash = 0.45
			world.fx.shock(g, 3.0, Vector3(0.84, 0.87, 0.92))
			for e in world.enemies:
				if e.alive() and absf(e.y - y) < 3.0 and Geometry2D.get_closest_point_to_segment(e.pos, a2, pos).distance_to(e.pos) < o.w + e.radius:
					hurt(e, o, (pos - a2).normalized())
		"shake":
			world.add_shake(o.k)
		"kick":
			vel -= dir * o.k
		"smoke":
			for i in 5:
				var an := i * TAU / 5.0
				world.fx.smoke(g + Vector3(0, 0.5, 0), Vector3(cos(an), 0.2, sin(an)), 7)
			Sfx.play("thud", 0.7)
		"trap":
			world.fxs.trap(self, pos + dir * o.f, dir, o, _power)
			Sfx.play("thud", 1.2, -4.0)
		"mines":
			var e = _foe(13.0)
			var c: Vector2 = e.pos if e != null else pos + dir * 4.0
			for i in o.n:
				world.fxs.mine(self, c + Vector2.from_angle(i * TAU / o.n) * (o.ring if i % 2 == 0 else o.ring * 0.45), 0.55 + 0.17 * i, o, _power)
			Sfx.play("xbow_lock")
		"fire":
			_shoot(o)
		"beam":
			_shot_fx("bullet", dir)
			var from := g + f3 * 0.8 + Vector3(0, 1.05, 0)
			world.fxs.beam(from, from + f3 * o.d, o.w)
			world.rift.flash = 0.5
			for e in world.enemies:
				if e.alive() and absf(e.y + e.hover * 0.5 - y) < 3.0 and Geometry2D.get_closest_point_to_segment(e.pos, pos, pos + dir * o.d).distance_to(e.pos) < o.w + e.radius:
					hurt(e, o, dir, 1.0, true)
		"wave":
			var n: int = o.get("n", 1)
			var h := o.duplicate()
			h.dmg = o.dmg * _power * (1.15 if has("m-flow") else 1.0)
			for i in n:
				var ang: float = (i - (n - 1) / 2.0) * o.get("fan", 0.0)
				world.fxs.wave(self, g + Vector3(0, clampf(y - Forest.height(pos.x, pos.y), 0.0, 2.0) * 0.6 + 0.95, 0), dir.rotated(ang), h)
			Sfx.play("cut", 0.7, -4.0)
			Sfx.play("swing", 0.6)
		"gale":
			var h := o.duplicate()
			h.dmg = o.dmg * _power * (1.15 if has("m-flow") else 1.0)
			world.fxs.gale(self, pos + dir * 1.5, dir, h)
			Sfx.play("swing", 0.5)
		"moon":
			world.fxs.moonrise(self, o.T)
		"fall":
			var h := o.duplicate()
			h.dmg = o.dmg * _power * (1.15 if has("m-flow") else 1.0)
			world.fxs.fall(self, h)

## 縮地類的位移：先算終點，再由 _move 沿路走過去
func _go(o: Dictionary) -> void:
	var d := dir
	var to: Vector2 = pos + d * o.d
	var face = null
	var e = _foe(o.d + 4.0, _seen.slice(0, -1) if not _seen.is_empty() else [])
	match o.to:
		"stick":
			if input.move.length() > 0.25:
				d = input.world_move().normalized()
			to = pos + d * o.d
		"foe":
			if e != null:
				d = (e.pos - pos).normalized()
				to = pos + d * clampf(pos.distance_to(e.pos) - e.radius - 0.9, 0.0, o.d)
			else:
				to = pos + d * o.d * 0.6
		"behind":
			if e != null:
				d = (e.pos - pos).normalized()
				to = pos + d * minf(pos.distance_to(e.pos) + e.radius + 1.1, o.d + 2.0)
				face = -d
			else:
				to = pos + d * o.d * 0.6
	dir = d
	_dash = {"a": pos, "b": to, "T": o.T, "t": 0.0}
	if face != null:
		_dash.face = face
	if o.has("cut"):
		_dash.cut = o.cut
	if o.get("bolt", false):
		_dash.bolt = true
		world.fxs.bolt(ground() + Vector3(0, 0.8, 0), Vector3(to.x, y + 0.8, to.y))
	Sfx.play("dodge", 1.3, -4.0)
	world.fx.dust(pos.x, pos.y, 5, 0.4)

func _jump_to(o: Dictionary) -> void:
	on_ground = false
	vy = o.v
	var d := dir
	var l: float = o.d
	match o.get("to", "foe"):
		"back": d = -dir
		"foe":
			var e = _foe(o.d + 3.0)
			if e != null:
				d = (e.pos - pos).normalized()
				dir = d
				l = clampf(pos.distance_to(e.pos) - 1.1, 0.4, o.d)
	_leap_t = maxf(o.T, 2.0 * o.v / GRAV)
	_leap = d * l / (_leap_t if o.get("to", "foe") == "back" else o.T)
	body.sqv += 0.9
	Sfx.play("jump", 1.0, -5.0)
	world.fx.dust(pos.x, pos.y, 5, 0.35)

# ---------- 射擊 ----------
func _shot_fx(proj: String, d: Vector2) -> void:
	var from := ground() + Vector3(d.x * 0.7, 1.05, d.y * 0.7)
	if proj == "bullet":
		world.fx.smoke(from, Vector3(d.x, 0.1, d.y), 14)
		world.fx.sparks(from, 8)
		world.add_shake(0.4)
	Sfx.play({"bullet": "gun", "bolt": "xbow", "arrow": "bow"}.get(proj, "swing"))

func _shoot(o: Dictionary) -> void:
	var proj: String = o.get("proj", {"bow": "arrow", "crossbow": "bolt", "musket": "bullet"}.get(weapon_id(), "dagger"))
	var e = _aim_target() if proj != "dagger" else _foe(16.0)
	if e != null:
		dir = (e.pos - pos).normalized()
	elif proj != "dagger":
		dir = _aim_dir()
	since_fire = 0.0
	var from := ground() + Vector3(dir.x * 0.7, 1.05, dir.y * 0.7)
	var aim := from + Vector3(dir.x, 0, dir.y) * 20.0
	if e != null:
		var tt: float = pos.distance_to(e.pos) / o.speed
		var ep: Vector2 = e.pos + e.velocity() * tt * 0.5
		aim = Vector3(ep.x, e.y + e.hover + e.height * 0.6, ep.y)
	var v: Vector3 = (aim - from).normalized() * o.speed
	var grav := 0.0
	if e != null and proj != "bullet":
		var lob: Array = world.projectiles.arc(from, aim, o.speed)
		if not lob.is_empty():
			v = lob[0]
			grav = lob[1]
	var n: int = o.get("n", 1)
	var h := o.duplicate()
	h.dmg = o.dmg * _power
	for i in n:
		var ang: float = (i - (n - 1) / 2.0) * o.get("fan", 0.0) + randf_range(-1, 1) * o.get("jit", 0.0)
		world.fxs.shot(self, proj, from, v.rotated(Vector3.UP, ang), h, grav)
	_shot_fx(proj, dir)

# ---------- 刀光與姿勢 ----------
func _step_trail(dt: float) -> void:
	var id := weapon_id()
	var on: bool = state == "atk" and not atk.get("blunt", false) and t > atk.get("a0", 0.0) - 0.05 and t < atk.get("a1", 0.0) + 0.06
	if (id == "spear" and on or cur.get("pose", "") == "whirl") and armed:
		var x: Transform3D = body.root.transform * body.T * body.grip[0].transform
		if id == "spear":
			trail.add(x * Vector3(0, 0, 1.55), x * Vector3(0, 0, 2.4))
		else:
			trail.add(x * Vector3(0, 0, 0.45), x * Vector3(0, 0, 1.75))
		trail.step(dt)
		return
	super(dt)

## HeroAnim 遇到 art 狀態時來問姿勢
func art_pose(b: Body, g: Pose, sty: String, vf: float, vs: float, time: float, dt: float) -> Dictionary:
	return Poses.pose(self, b, g, sty, vf, vs, time, dt)
