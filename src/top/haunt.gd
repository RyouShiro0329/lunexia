class_name Haunt
extends Enemy
## 斜俯視試玩的怪物：沼屍、骨狼、殘兵、提燈人、爬行者。圖是 2D 的（八個方向），一公尺 27 格、往下看 40 度，
## 和斜俯視的畫面一樣大，所以直接立在 3D 場景裡（haunt.gdshader）。數值單位照原圖用像素，算的時候再換成公尺。

const M := 1.0 / 27.0
const DIR := "res://assets/haunt/"
const K := {
	"bog": {"name": "沼屍", "hp": 330.0, "beat": 2, "walk": 34.0, "run": 46.0, "see": 200.0, "ring": 66.0, "near": 56.0, "cd": [0.7, 1.7], "poise": 80.0, "r": 0.36, "h": 1.7, "atk": ["atk1", "atk2"], "mv": "walk", "cry": ["grunt", 0.55], "xp": 40},
	"bone": {"name": "骨狼", "hp": 165.0, "beat": 3, "walk": 40.0, "run": 128.0, "see": 240.0, "ring": 96.0, "near": 92.0, "cd": [1.1, 2.6], "poise": 34.0, "r": 0.4, "h": 1.1, "atk": ["atk1"], "mv": "run", "cry": ["growl", 0.9], "xp": 34},
	"sold": {"name": "殘兵", "hp": 340.0, "beat": 2, "walk": 40.0, "run": 62.0, "see": 215.0, "ring": 84.0, "near": 76.0, "cd": [0.9, 2.0], "poise": 96.0, "r": 0.36, "h": 1.85, "atk": ["atk1", "atk1", "atk2"], "mv": "walk", "cry": ["sheath", 0.6], "xp": 50},
	"lant": {"name": "提燈人", "hp": 210.0, "beat": 3, "walk": 32.0, "run": 40.0, "see": 260.0, "ring": 150.0, "near": 190.0, "cd": [2.0, 3.4], "poise": 42.0, "r": 0.36, "h": 1.85, "atk": ["atk1"], "mv": "walk", "cry": ["grunt", 0.42], "xp": 46},
	"crawl": {"name": "爬行者", "hp": 150.0, "beat": 3, "walk": 46.0, "run": 104.0, "see": 215.0, "ring": 74.0, "near": 74.0, "cd": [0.8, 2.0], "poise": 28.0, "r": 0.4, "h": 0.95, "atk": ["atk1", "atk2"], "mv": "run", "cry": ["screech", 0.8], "xp": 30},
	"rail": {"name": "吞軌者", "hp": 3200.0, "beat": 0, "walk": 40.0, "run": 178.0, "see": 9999.0, "ring": 0.0, "near": 0.0, "cd": [0.6, 1.2], "poise": 420.0, "r": 0.95, "h": 2.4, "atk": [], "mv": "walk", "cry": ["growl", 0.6], "xp": 400}}
## 招式：dmg 傷害、reach 多遠、arc 左右各幾度、lunge 往前衝多快、pre／post 命中前後幾格在衝、lv 打斷幾級、shape 地上的線、how 1 是擋不住
const A := {
	"bog_atk1": {"dmg": 26.0, "reach": 52.0, "arc": 42.0, "lunge": 128.0, "lv": 2, "shape": "arc"},
	"bog_atk2": {"dmg": 19.0, "reach": 52.0, "arc": 82.0, "lunge": 110.0, "lv": 1, "shape": "arc"},
	"bone_atk1": {"dmg": 19.0, "reach": 32.0, "arc": 62.0, "lunge": 265.0, "pre": 3, "post": 1, "lv": 1, "shape": "line", "len": 98.0, "wide": 9.0},
	"sold_atk1": {"dmg": 27.0, "reach": 78.0, "arc": 15.0, "lunge": 120.0, "lv": 2, "shape": "line", "len": 84.0, "wide": 5.0},
	"sold_atk2": {"dmg": 23.0, "reach": 66.0, "arc": 86.0, "lunge": 70.0, "lv": 1, "shape": "arc"},
	"lant_atk1": {"dmg": 0.0, "reach": 0.0, "arc": 0.0, "lunge": 0.0, "shape": "", "how": 1},
	"crawl_atk1": {"dmg": 20.0, "reach": 34.0, "arc": 70.0, "lunge": 235.0, "pre": 3, "post": 0, "lv": 1, "shape": "line", "len": 88.0, "wide": 9.0},
	"crawl_atk2": {"dmg": 15.0, "reach": 44.0, "arc": 80.0, "lunge": 90.0, "lv": 1, "shape": "arc"},
	"rail_sw1": {"dmg": 32.0, "reach": 84.0, "arc": 80.0, "lunge": 150.0, "lv": 2, "shape": "arc"},
	"rail_sw2": {"dmg": 30.0, "reach": 84.0, "arc": 80.0, "lunge": 170.0, "lv": 2, "shape": "arc"},
	"rail_slam": {"dmg": 49.0, "reach": 62.0, "arc": 180.0, "lunge": 120.0, "lv": 3, "shape": "disc", "how": 1, "at": 46.0}}
const TELL := 0.55               ## 命中前幾秒地上開始出現線

static var _sets := {}

var c: Dictionary
var set_: Dictionary
var anim := ""
var fi := 0
var ft := 0.0
var rate := 1.0
var ended := false
var side := 1.0
var poise := 0.0
var armor := 0.0
var beat := 0                    ## 連著被打縮幾次；滿了就撐住、馬上還手，不能一路砍到死
var beat_t := 0.0
var lie := 1.25                  ## 倒地躺幾秒
var blood := 0.0
var _root := Node3D.new()
var _mat := ShaderMaterial.new()
var _dark := MeshInstance3D.new()

static func here() -> bool:
	return ResourceLoader.exists(DIR + "bog.png")

static func table(k: String) -> Dictionary:
	if not _sets.has(k):
		_sets[k] = JSON.parse_string(FileAccess.get_file_as_string(DIR + k + ".json"))
	return _sets[k]

func _init(w, k: String, p: Vector2, index: int) -> void:
	world = w
	kind = k
	c = K[k]
	if Feel.on and k != "rail":      # 血少了，出手就要更勤更痛，不然亂砍也會贏
		c = c.duplicate()
		c.cd = [c.cd[0] * Feel.HASTE, c.cd[1] * Feel.HASTE]
		c.poise *= Feel.FIRM
	set_ = table(k)
	name = c.name
	pos = p
	home = p
	wander = p
	yaw = index * 2.1
	side = 1.0 if index % 2 == 0 else -1.0
	hp = roundf(c.hp * (Feel.THIN if Feel.on else 1.0))
	max_hp = hp
	radius = c.r
	height = c.h
	xp = c.xp
	cd = randf_range(0.2, 1.0)
	crystal = Color(0.95, 0.30, 0.22)
	y = Land.height(p.x, p.y)
	q = null
	_mat.shader = preload("res://shaders/haunt.gdshader")
	_mat.set_shader_parameter("tex", load(DIR + k + ".png"))
	_mat.set_shader_parameter("tall", height * 27.0 * 0.85)
	var m := MeshInstance3D.new()
	m.mesh = _card()
	m.material_override = _mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.extra_cull_margin = 4.0
	_root.add_child(m)
	var s := CapsuleMesh.new()      # 影子另外用一根膠囊投，2D 的圖自己投出來會是一條線
	var long: bool = k in ["bone", "crawl", "rail"]
	s.radius = height * (0.22 if long else 0.13)
	s.height = height * (1.35 if long else 0.95)
	s.radial_segments = 8
	s.rings = 2
	_dark.mesh = s
	_dark.position.y = height * (0.42 if long else 0.48)
	if long:
		_dark.rotation.x = PI / 2
	_dark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_root.add_child(_dark)
	play("idle")
	fi = randi() % 6

## 三排頂點：頂端、腳底、底端，位置由著色器照這一格圖的大小擺
static var _mesh: ArrayMesh
static func _card() -> ArrayMesh:
	if _mesh == null:
		var uv := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0, 0.5), Vector2(1, 0.5), Vector2(0, 1), Vector2(1, 1)])
		var v := PackedVector3Array()
		for u in uv:
			v.append(Vector3(u.x - 0.5, 1.0 - u.y, 0.0))
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 1, 3, 2, 2, 3, 4, 3, 5, 4])
		_mesh = ArrayMesh.new()
		_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return _mesh

func root() -> Node3D:
	return _root

func rig_mesh() -> RigMesh:
	return null

# ---------- 圖 ----------
func has(a: String) -> bool:
	return set_.has(a)

func play(a: String, r: float = 1.0, restart: bool = true) -> void:
	rate = r
	if a == anim and not restart:
		return
	anim = a
	fi = 0
	ft = 0.0
	ended = false
	on_frame(0)

func hitframe() -> int:
	return int(set_[anim].hit)

## 還有幾秒打中
func tth() -> float:
	var s: float = -ft
	for i in range(fi, hitframe()):
		s += set_[anim].dur[i]
	return s / rate

func _roll(dt: float) -> void:
	ft += dt * rate
	while ft >= set_[anim].dur[fi]:
		var a := anim
		ft -= set_[anim].dur[fi]
		if fi + 1 >= int(set_[anim].n):
			if set_[anim].loop:
				fi = 0
			else:
				ended = true
				ft = 0.0
				break
		else:
			fi += 1
		on_frame(fi)
		if a != anim:
			break

func on_frame(i: int) -> void:
	match anim:
		"atk1", "atk2":
			if i == hitframe() - 1 and kind != "lant":
				Sfx.at("swing", at(), 0.8)
			if i == hitframe() and kind == "lant" and target != null:
				world.add_child(Firepot.new(self, at() + Vector3(facing().x * 0.4, 1.3, facing().y * 0.4), target.pos + target.vnow * 0.45))
			if i == hitframe() and kind == "bone":
				Sfx.at("bark", at(), 1.2, -4.0)
		"dieb", "dief":
			if i == {"bone": 4, "crawl": 6, "rail": 8}.get(kind, 7):
				thump()
		"down":
			if i == 4:
				thump()

func thump() -> void:
	Sfx.at("g_fall" if Sfx.more else "thud", at(), 0.9, 3.0 if Sfx.more else 0.0)
	world.fx.dust(pos.x, pos.y, 5, 0.4)
	if Feel.on:
		world.feel.kick(Vector2.DOWN, 1.8)

# ---------- 出招 ----------
func spec() -> Dictionary:
	return A.get(kind + "_" + anim, {})

func hard() -> bool:
	return state == "atk" and spec().get("how", 0) == 1

func warning() -> bool:
	return state == "atk" and fi <= hitframe() and tth() < TELL

func omen() -> Dictionary:
	if state != "atk" or not alive() or fi > hitframe() or tth() > TELL:
		return {}
	var a := spec()
	if a.get("shape", "") == "":
		return {}
	return {"shape": a.shape, "reach": a.reach * M, "arc": deg_to_rad(a.arc), "len": a.get("len", 0.0) * M, "wide": a.get("wide", 9.0) * M, "at": a.get("at", 0.0) * M, "k": clampf(1.0 - tth() / TELL, 0.0, 1.0), "hard": hard()}

func blow() -> Array:
	var a := spec()
	if state != "atk" or a.is_empty() or a.dmg <= 0.0 or a.shape == "disc":
		return []
	var h := hitframe()
	if fi < (h if a.get("pre", 1) == 1 else h - 1) or fi > h + 1:
		return []
	return [a.dmg * (Feel.BITE if Feel.on and kind != "rail" else 1.0), (a.reach + 6.0) * M - 0.38, cos(deg_to_rad(a.arc)), a.lv, 1.1, false]

func strike_at(u: Vector2) -> void:
	yaw = atan2(u.x, u.y)
	set_state("atk")
	play(c.atk[randi() % c.atk.size()])
	Sfx.at(c.cry[0], at(), c.cry[1], -2.0)

## 同時只有一兩隻出手，其他的在旁邊繞
func may() -> bool:
	var n := 0
	var m := 0
	for o in world.enemies:
		if o.alive() and o.pos.distance_to(pos) < 14.0 and not o.unaware():
			m += 1
			if o != self and (o.state == "atk" or o.warning()):
				n += 1
	return n < (2 if m >= 4 else 1)

func unaware() -> bool:
	return state == "roam"

func set_state(s: String) -> void:
	super(s)
	match s:
		"flinch":
			play("hitr" if has("hitr") and randf() < 0.5 else "hitl")
		"stun":
			play("stag")
		"down":
			play("down")
		"rise":
			play("rise", 0.95)

# ---------- 行動 ----------
func think(dt: float) -> void:
	var alone := target == null
	var dv: Vector2 = (target.pos - pos) if not alone else facing()
	var d := maxf(dv.length(), 0.001)
	var u := dv / d
	var l := d / M
	poise = maxf(0.0, poise - dt * 14.0)
	armor -= dt
	beat_t -= dt
	if beat_t <= 0.0:
		beat = 0
	if alone and state in ["notice", "chase", "circle"]:
		set_state("roam")
	match state:
		"roam":
			play("walk" if vel.length() > 0.3 else "idle", 0.8, false)
			if roam(dt, c.walk * M * 0.6, 3.0, c.see * M):
				_notice()
		"notice":
			face(atan2(u.x, u.y), 7.0, dt)
			play("howl" if has("howl") and side > 0.0 else "idle", 1.4, false)
			if t > 0.55 and (anim != "howl" or ended):
				set_state("chase")
		"chase":
			_chase(dt, u, l)
		"circle":
			_circle(dt, u, l)
		"atk":
			_attack(dt, u, l)
		"flinch":
			if ended:
				set_state("chase")
				if armor > 0.0 and l < c.near + 20.0:
					strike_at(u)
				cd = minf(cd, 0.35)
		"stun":
			if t > 2.0:
				set_state("chase")
				cd = 0.2
		"down":
			if ended and t > lie:
				lie = 1.25
				set_state("rise")
		"rise":
			if ended:
				set_state("chase")
				cd = 0.35

func _notice() -> void:
	set_state("notice")
	Sfx.at("howl" if kind == "bone" and side > 0.0 else c.cry[0], at(), 1.0 if kind == "bone" else c.cry[1], 2.0)
	for o in world.enemies:      # 旁邊的一起發現
		if o is Haunt and o != self and o.state == "roam" and o.pos.distance_to(pos) < 9.0:
			o.set_state("notice")
			o.side = -absf(o.side)

func _chase(dt: float, u: Vector2, l: float) -> void:
	if pos.distance_to(home) > 26.0:      # 追太遠就回去
		target = null
		hp = max_hp
		wander = home
		set_state("roam")
		return
	var fast: bool = l > c.near + 24.0
	face(atan2(u.x, u.y), 6.0, dt)
	if kind == "lant":
		play("walk", 1.2, false)
		if l < 105.0:
			set_state("circle")
		elif l < c.near:
			if cd <= 0.0 and may():
				strike_at(u)
			else:
				set_state("circle")
		else:
			go(facing(), c.walk * M, dt)
		return
	play(c.mv if fast else "walk", (1.45 if c.mv == "walk" else 1.0) if fast else 1.15, false)
	if l < c.near + 22.0 and (cd > 0.0 or not may()):
		set_state("circle")
		side = side if randf() < 0.6 else -side
	elif l < c.near and cd <= 0.0 and may():
		strike_at(u)
		return
	go(facing(), (c.run if fast else c.walk) * M, dt)

func _circle(dt: float, u: Vector2, l: float) -> void:
	face(atan2(u.x, u.y), 7.0, dt)
	play("walk", 1.1 if kind == "bone" else 0.95, false)
	var tang := Vector2(-u.y, u.x) * side
	var v := (tang * 0.85 + u * clampf((l - c.ring) / 26.0, -1.2, 1.0)).limit_length(1.0)
	if kind == "bone":
		yaw = atan2(u.x + tang.x * 0.7, u.y + tang.y * 0.7)
	var sp: float = c.walk * M * (1.25 if kind == "bone" else 0.72)
	if go(v.normalized(), sp * v.length(), dt)[1] != null and randf() < dt * 4.0:
		side = -side
	if l > c.ring + 46.0 or cd <= 0.0 and may():
		set_state("chase")

func _attack(dt: float, u: Vector2, l: float) -> void:
	var a := spec()
	var h := hitframe()
	var pre: int = a.get("pre", 1)
	if fi < h - pre:
		face(atan2(u.x, u.y), 5.0 if fi < 3 else 1.8, dt)
	if fi >= h - pre and fi <= h + a.get("post", 0) and not maimed():
		go(facing(), a.lunge * M * (clampf((l - 20.0) / 24.0, 0.15, 1.0) if pre == 1 else 1.0), dt)
	try_blow()
	if ended:
		set_state("chase")
		cd = randf_range(c.cd[0], c.cd[1])

# ---------- 挨打 ----------
func resist() -> int:      # 快打到人的那幾格收不住
	return 2 if armor > 0.0 or state == "atk" and fi <= hitframe() and tth() < (TELL if kind in ["bog", "sold"] else 0.3) else 1

func weak(info: Dictionary, front: float) -> Array:
	if kind == "sold" and front > -0.2 and not info.get("heavy", false) and not stun_state():
		return [0.78, "", "d"]      # 殘兵身上還有甲
	return super(info, front)

func floors(info: Dictionary) -> bool:      # 試玩：近戰重擊砍中就打倒
	return Feel.on and info.get("heavy", false) and not info.get("ranged", false) and has("down")

func on_hurt(lv: int, info: Dictionary) -> void:
	poise += info.dmg
	if unaware():
		_notice()
	if state in ["down", "rise"]:
		return
	if lv >= 3 and has("down") or floors(info):
		yaw = atan2(-info.dir.x, -info.dir.y)
		set_state("down")
	elif lv == 2 and armor <= 0.0 or poise > c.poise:
		poise = 0.0
		armor = 2.4
		set_state("stun")
		t = 2.0 - _long("stag")
	elif state != "stun" and Grit.breaks(lv, resist()):
		set_state("flinch")
		firm = lv < 2      # 輕攻擊打縮不算破綻，彈開或重擊才算
		beat += 1
		beat_t = 2.2
		if beat >= c.beat:
			beat = 0
			armor = 1.7
			cd = 0.0

func _long(a: String) -> float:
	var s := 0.0
	for d in set_[a].dur:
		s += d
	return s

func stun_state() -> bool:
	return state == "stun" or state == "down"

## 被完美格擋：整隻彈開，露出破綻
func stagger() -> void:
	if not alive():
		return
	poise = 0.0
	armor = 0.0
	push = -facing() * 3.0
	set_state("stun")
	rate = 0.75
	t = 2.0 - _long("stag") / 0.75

func reel() -> void:
	stagger()

func topple(secs: float) -> void:
	lie = secs
	set_state("down" if has("down") else "stun")
	if not has("down"):
		t = 2.0 - secs
	world.say(at() + Vector3(0, height + 0.8, 0), "倒地", "y")
	thump()

func cry() -> void:
	if Feel.on and Sfx.more:      # 痛叫已經跟著命中聲一起出了
		return
	Sfx.at("yelp" if kind == "bone" else "grunt", at(), 1.0 if kind == "bone" else 0.7)

func jerk(_side: float) -> void:
	flash = maxf(flash, 0.5)

func impact(info: Dictionary) -> void:
	var d: Vector2 = info.dir
	blood = minf(0.95, blood + (0.24 if info.get("heavy", false) else 0.12) * (0.2 if boss else 1.0))
	if info.get("soft", false):
		flash = maxf(flash, 0.6)
		world.fx.sparks(at() + Vector3(0, height * 0.6, 0), 2)
		push += d * 0.6 * (0.25 if boss else 1.0)
		return
	var heavy: bool = info.get("heavy", false)
	var p := at() + Vector3(-d.x * radius * 0.8, height * 0.6, -d.y * radius * 0.8)
	if Feel.on:
		world.feel.land(self, info, p)
		if heavy and info.get("src") == world.players[0]:
			world.player_event.emit(world.players[0], "heavy")
		return
	flash = 1.0
	world.hitstop(info.get("stop", 0.12 if heavy else 0.06))
	world.add_shake(0.35 if heavy else 0.16)
	if heavy and info.get("src") == world.players[0]:
		world.player_event.emit(world.players[0], "heavy")
	if not _hushed(info):
		var s := Tones.hit(info)
		Sfx.at(s[0], at(), 1.0, s[1])
	world.fx.impact(p, heavy, not info.get("ranged", false) and not info.get("blunt", false), info.get("rift", false), info.get("el", ""))
	world.fx.blood(p, 14 if heavy else 8, d)
	push += d * (5.0 if heavy else 2.4) * (0.15 if boss else 1.0)

func die(info: Dictionary) -> void:
	var d: Vector2 = info.get("dir", Vector2.ZERO)
	var back := facing().dot(d) < 0.0
	set_state("dead")
	push += d * 4.0
	play("dieb" if back or not has("dief") else "dief", 1.1)
	if not _hushed(info) and not (Feel.on and Sfx.more):
		Sfx.at("die_wolf" if kind == "bone" else ("die_bat" if kind == "crawl" else "die_boar"), at(), 1.0 if kind == "bone" else 0.62)

# ---------- 外觀 ----------
func present(dt: float) -> void:
	if state == "dead":
		_rot(dt)
	_roll(dt)
	_root.position = at()
	_dark.rotation.y = yaw
	var cam := _root.get_viewport().get_camera_3d() if _root.is_inside_tree() else null
	var h := 0.0
	if cam != null:
		var f := -cam.global_basis.z
		h = atan2(f.x, f.z)
	var r := yaw - h
	var i := posmod(roundi(atan2(-sin(r), -cos(r)) / (PI / 4.0)), 8)
	var f: Array = set_[anim].f[i * int(set_[anim].n) + fi]
	_mat.set_shader_parameter("box", Vector4(f[0], f[1], f[2], f[3]))
	_mat.set_shader_parameter("off", Vector2(f[4], f[5]))
	lit()
	_mat.set_shader_parameter("blood", blood)
	_mat.set_shader_parameter("flag", cue())

func sag(w: Vector3, lean: float, crush: float) -> void:
	var cam := _root.get_viewport().get_camera_3d() if _root.is_inside_tree() else null
	if cam != null:      # 往鏡頭這邊歪的看起來就是變矮
		_mat.set_shader_parameter("bend", Vector2(w.dot(cam.global_basis.x) * lean, crush + maxf(0.0, w.dot(cam.global_basis.z)) * lean * 0.35))

func lit() -> void:
	_mat.set_shader_parameter("hit", (0.35 * flash if boss else 1.0 if flash > 0.2 else 0.0) if Feel.on else flash * (0.35 if boss else 0.75))      # 全身變白一下就收，比慢慢淡掉更像挨了一下

func _rot(dt: float) -> void:
	if gone or t < 14.0:
		return
	sink = maxf(0.0, sink) + dt
	_mat.set_shader_parameter("fade", clampf(sink / 2.0, 0.0, 1.0))
	_dark.visible = false
	if sink > 2.0:
		gone = true
		_root.visible = false
