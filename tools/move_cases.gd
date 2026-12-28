extends RefCounted
## 動作總檢查：照玩家的操作把每個動作跑一遍，逐格量身體有沒有扭到、穿過去、陷進地裡。做新種族、改動作時用。
## godot --headless --fixed-fps 60 -- --dev=scan=Q2:dao:run,combo,heavy1
## 第一欄是角色代號（src/data/heroes.gd）；第二欄是武器，後面加 + 是另一手拿盾；第三欄的 all 是全部基本動作、arts 是這把武器的全部招式，也可以寫招式的 id。
## 每一項印出超過標準的最嚴重一格。有畫面時加環境變數 SHOT=幾格一張，會照 VIEWS（back、side、right、front、left）從不同角度拍下來，存到 SHOT_DIR；FROM、TO 只拍中間幾格，MID、FOV 是看多高、看多寬。
## 這些數字只抓得到量得出來的錯。姿勢好不好看，要另外看連拍的圖。

const BASIC := "idle,idle0,walk,walk0,run,run0,circle,circle0,wcircle,wcircle0,flick,flick0,taps,taps0,combo,combomove,runatk,heavy1,heavy2,heavy3,readywalk,guard,guardwalk,guardhit,rollf,rollb,rolls,jump,jumprun,jumpatk,hurt1,hurt2,down,heal,heal0,healwalk,tend,carve,sheath"
## 名稱：[超過多少算有問題, 單位]
const LIMIT := {"腳擰": 72.0, "膝擰": 80.0, "腿碰": -7.0, "腿長": 1.06, "陷地": 2.5, "浮空": 7.0, "腳滑": 3.0, "腳跳": 34.0, "手長": 1.08, "肘跳": 75.0, "手腕": 85.0, "頭扭": 85.0, "腰扭": 75.0, "手穿身": 0.5, "繞背": 2.0, "武器穿身": 3.0, "武器穿頭": 3.0, "柄穿頭": 0.0, "武器穿腿": 3.0, "身跳": 16.0}

var main
var p
var b: Body
var out := ""
var every := 0
var foe = null
var home := Vector2.ZERO
var who := ""
var wp := ""
var was := {}
var worst := {}
var count := {}
var n_all := 0
var _floor: ShaderMaterial = null
var _bf: FileAccess = null

static func run(d) -> void:
	await new()._go(d)

func _go(d) -> void:
	main = d.main
	out = d.out
	every = int(OS.get_environment("SHOT"))
	var a: PackedStringArray = d.arg.get_slice("=", 2).split(":")
	who = a[0]
	wp = a[1]
	Game.settings.hero = who
	Body.front = OS.get_environment("CARRY") == "front"      # 劍持在胸前跑的那一種
	Body.real = OS.get_environment("REAL") == "1"      # 長劍照真實劍術的那一套
	RenderingServer.render_loop_enabled = false      # 只畫要拍的那幾格。靠 --fixed-fps 才能這樣做，遊戲裡有 GPU 粒子時要拿掉
	main._start(false)
	main.world.remove_buddies()
	main.world._clear_field()
	main.world.folk.clear()
	main.hud.visible = false
	main.touch.visible = false
	main.touch.set_process(false)      # 不然每一格都會把搖桿歸零
	main.bag_btn.modulate.a = 0.0
	p = main.player
	b = p.body
	home = Vector2(Forest.path_x(-28.0) - 4.0, -28.0)      # 村裡最平的一塊空地，往前衝十公尺也不會掉進河裡
	for k in Items.GEAR:
		p.profile.bag[k] = 1
	p.profile.growth.free = true
	p.profile.growth.touch()
	if wp in Arts.CAST:
		p.profile.growth.teach(wp)
	p.profile.equip(wp.trim_suffix("+"))
	if wp.ends_with("+"):
		p.profile.equip_off("shield")
	var l: Array = []
	for w in a[2].split(","):
		if w == "all":
			l.append_array(BASIC.split(","))
		elif w == "arts":
			l.append_array(_arts())
		else:
			l.append(w)
	for w in l:
		await _item(w)
	print("SCAN %s %s 看了 %d 格" % [who, wp, n_all])

func _arts() -> Array:
	return Arts.W[p.tree()].arts.keys()

func _reset(armed: bool) -> void:
	p.input.move = Vector2.ZERO
	p.input.attack = false
	p.input.block = false
	p.input.tend = false
	p.pos = home
	p.dir = Vector2(0, 1)
	p.yaw = 0.0
	p.hp = p.profile.max_hp()
	p.st = p.profile.max_st()
	p.profile.set_supplies({"arrow": 99, "tonic": 9})
	p._peace = 0.0
	p.set_state("idle")
	p.warp()
	p.arm(armed, true)
	for i in 24:
		await _tick()
	was.clear()
	worst.clear()
	count.clear()

func _tick() -> void:
	p.st = p.profile.max_st()
	p.hp = maxf(p.hp, 60.0)
	if foe != null:
		foe.pos = home + Vector2(0, 2.3)
		foe.hp = 9999.0
		foe.state = "idle"
		foe.t = 0.0
	await main.get_tree().process_frame

func _stick(a: float, m := 1.0) -> void:      # 世界方向（弧度，0 是 +z）
	var w := Vector2(sin(a), cos(a)) * m
	var c: float = p.input.cam_yaw
	p.input.move = Vector2(-cos(c) * w.x + sin(c) * w.y, sin(c) * w.x + cos(c) * w.y)

func _item(w: String) -> void:
	var unarmed := w == "down" or w.ends_with("0")      # 名字後面加 0 是武器收著做
	var title := w
	w = w.trim_suffix("0")
	var art: bool = title in _arts()
	if foe != null:
		main.world._clear_field()
		foe = null
	await _reset(not unarmed)
	if art or w.begins_with("guardhit"):
		foe = main.world.make_enemy("boar", home + Vector2(0, 2.3), 0)
		main.world.add_enemy(foe)
	var bow: bool = p.wdef().type == "bow"
	var hv: Array = p.wdef().get("heavy", [])
	if w.begins_with("heavy") and (int(w.right(1)) > hv.size() and not bow or bow and w != "heavy1"):
		return
	var n: int = {"idle": 60, "walk": 110, "run": 130, "circle": 200, "wcircle": 260, "flick": 200, "taps": 330, "combo": 230, "combomove": 230, "runatk": 120, "readywalk": 220, "guard": 60, "guardwalk": 240, "guardhit": 80, "rollf": 60, "rollb": 60, "rolls": 60, "jump": 90, "jumprun": 100, "jumpatk": 90, "hurt1": 50, "hurt2": 70, "down": 100, "heal": 100, "healwalk": 100, "tend": 80, "carve": 80, "sheath": 80}.get(w, 200)
	if w.begins_with("heavy"):
		n = 150
	if art:
		p.cds.clear()
		p.mp = 100.0
		p.ult = 100.0
		p.gems = p.gem_max()
		p.profile.bag["arrow"] = 99
		p.buffs.clear()
		p.want = ""
		if p.spec(w).get("need", "") == "hide":
			p.buffs["hide"] = 9.0
		if not p.start(w):
			print("ART %s 放不出來：%s" % [w, p.blocked(w)])
			return
	var calm := 0
	for i in n:
		_drive(w, i, hv, bow)
		if art and i > 30 and p.state in ["idle", "run"]:
			calm += 1
			if calm == 12 and p.renew(p.spec(w)):
				p.start(w)
			elif calm > 24:
				break
		await _tick()
		_measure(w, i)
		if OS.has_environment("BONES"):      # 每一格的骨頭寫成檔案，在外面算衣服有沒有被身體穿出來
			if _bf == null:
				_bf = FileAccess.open(OS.get_environment("BONES"), FileAccess.WRITE)
			_bf.store_pascal_string(title)
			_bf.store_32(i + 1)
			_bf.store_buffer(b.rig._b.to_byte_array())
			_bf.store_buffer(b.rig._roll.to_byte_array())
			var ri: Transform3D = b.rig.global_transform.affine_inverse()      # 兩手的武器：刀身多長、柄尾多長、握點、方向（模型空間）
			for j in 2:
				var gx: Transform3D = ri * b.grip[j].global_transform
				var d := gx.basis.z.normalized()
				var on: bool = b.blade[j] > 0.0 and b._armed(j)
				_bf.store_buffer(PackedFloat32Array([b.blade[j] if on else 0.0, b.butt if on else 0.0, gx.origin.x, gx.origin.y, gx.origin.z, d.x, d.y, d.z]).to_byte_array())
		if every > 0 and i >= int(OS.get_environment("FROM")) and (i - int(OS.get_environment("FROM"))) % every == 0 and (not OS.has_environment("TO") or i <= int(OS.get_environment("TO"))):
			await _snap(title, i)
	_say(title)

func _drive(w: String, i: int, hv: Array, bow: bool) -> void:
	var inp = p.input
	match w:
		"walk":
			_stick(0.0, 0.4 if i < 80 else 0.0)
		"run":
			_stick(0.0, 1.0 if i < 90 else 0.0)
		"circle":
			_stick(i / 72.0 * TAU, 1.0 if i < 170 else 0.0)
		"wcircle":
			_stick(-i / 110.0 * TAU, 0.4 if i < 230 else 0.0)
		"flick":
			_stick(PI * (i / 40 % 2) + 0.05, 1.0)
		"taps":      # 站著點一下搖桿：原地轉身
			_stick([PI / 2, PI, 0.3, -PI / 2, PI, 0.0][i / 55], 1.0 if i % 55 < 4 else 0.0)
		"combo", "combomove":
			if bow:
				inp.attack = i % 70 < 55
			else:
				inp.attack = i % 14 < 4 and i < 190
			if w == "combomove":
				_stick(i / 60 * 1.9, 1.0)
		"runatk":
			_stick(0.0, 1.0 if i < 50 else 0.0)
			inp.attack = i >= 48 and i < 52
		"heavy1", "heavy2", "heavy3":
			var hold: float = 1.0 if bow else float(hv[int(w.right(1)) - 1].hold) + 0.12
			inp.attack = i > 2 and i < 3 + int(hold * 60.0)
		"readywalk":
			inp.attack = i > 2 and i < 190
			_stick(i / 80.0 * TAU, 1.0 if i > 30 else 0.0)
		"guard":
			inp.block = i > 2 and i < 45
		"guardwalk":
			inp.block = i > 2 and i < 215
			_stick(i / 90.0 * TAU, 1.0 if i > 20 else 0.0)
		"guardhit":
			inp.block = i < 60
			if i in [30, 45]:
				p.take_hit({"dmg": 5.0, "dir": Vector2(0, -1), "src": foe, "lv": 1})
		"rollf", "rollb", "rolls":
			_stick({"rollf": 0.0, "rollb": PI, "rolls": PI / 2}[w], 1.0 if i > 5 and i < 22 else 0.0)
			if i == 8:
				inp.roll = 0.1
		"jump":
			if i == 4:
				inp.jump = 0.1
		"jumprun":
			_stick(0.0, 1.0 if i < 80 else 0.0)
			if i == 30:
				inp.jump = 0.1
		"jumpatk":
			if i == 4:
				inp.jump = 0.1
			inp.attack = i in [20, 21, 22]
		"hurt1":
			if i == 3:
				p.inv = 0.0
				p._damage(3.0, Vector2(0.3, -1).normalized(), 1)
		"hurt2":
			if i == 3:
				p.inv = 0.0
				p._damage(3.0, Vector2(-0.6, -1).normalized(), 2)
		"down":
			if i == 3:
				p.inv = 0.0
				p._damage(3.0, Vector2(0, -1), 3)
		"heal", "healwalk":
			if i == 3:
				p.set_state("heal")
			if w == "healwalk":
				_stick(i / 90.0 * TAU, 1.0)
		"tend", "carve":
			if i == 3:
				p.tending = [Wounds.DEFS.keys()[0], "moss"]
				p.body_at = Corpse.new()
				p.set_state(w)
			inp.tend = i > 2 and i < 60
		"sheath":
			if i in [5, 45]:
				p.arm(i != 5)

static func _yaw(v: Vector3) -> float:
	return atan2(v.x, v.z)

static func _seg(a0: Vector3, a1: Vector3, b0: Vector3, b1: Vector3) -> float:
	var r := Geometry3D.get_closest_points_between_segments(a0, a1, b0, b1)
	return r[0].distance_to(r[1])

func _put(k: String, v: float, i: int) -> void:
	if k == "腿碰":
		v = -v
	if not worst.has(k) or v > worst[k][0]:
		worst[k] = [v, i]
	if v > LIMIT[k]:
		count[k] = int(count.get(k, 0)) + 1

func _measure(w: String, i: int) -> void:
	n_all += 1
	var k := b.k
	var hp: Transform3D = b.hips.global_transform
	var up := hp.basis.y.normalized().y
	var hf := _yaw(hp.basis.z)
	var flat: bool = up > 0.6
	var pts := {}
	var bone := []
	for j in 2:
		var g: Leg = b.legs[j]
		var hipj := g.nu.global_position
		var knee := g.nl.global_position
		var ank := g.nf.global_position
		bone.append([hipj, knee, ank])
		pts["腳%d" % j] = ank
		if flat:
			_put("腳擰", absf(rad_to_deg(angle_difference(hf, g.yaw))), i)
			var mid := Geometry3D.get_closest_point_to_segment(knee, hipj, ank)
			var kd := knee - mid
			if Vector2(kd.x, kd.z).length() > 0.07:
				_put("膝擰", absf(rad_to_deg(angle_difference(hf, _yaw(kd)))), i)
		_put("腿長", hipj.distance_to(ank) / ((g.a + g.b) * k), i)
		var gy := Forest.height(g.p.x, g.p.z)
		_put("陷地", (gy - g.p.y) * 100.0, i)
		if was.has("p%d" % j) and g.down and was["d%d" % j]:
			var d: Vector3 = g.p - was["p%d" % j]
			_put("腳滑", Vector2(d.x, d.z).length() * 100.0, i)
		was["p%d" % j] = g.p
		was["d%d" % j] = g.down
	if flat:
		_put("腿碰", minf(_seg(bone[0][1], bone[0][2], bone[1][1], bone[1][2]), minf(_seg(bone[0][1], bone[0][2], bone[1][0], bone[1][1]), _seg(bone[1][1], bone[1][2], bone[0][0], bone[0][1]))) * 100.0, i)
	if p.on_ground and p.state in ["idle", "run", "atk", "block", "ready"]:
		var lo := 9.0
		for j in 2:
			var g: Leg = b.legs[j]
			lo = minf(lo, g.p.y - Forest.height(g.p.x, g.p.z))
		if p.state != "run":
			_put("浮空", lo * 100.0, i)
	var tt: Transform3D = b.torso.global_transform
	if flat:
		_put("腰扭", absf(rad_to_deg(b.torso.transform.basis.orthonormalized().get_euler().y)), i)
	_put("頭扭", absf(rad_to_deg(b.head.transform.basis.orthonormalized().get_euler().y)), i)
	pts["頭"] = b.head.global_position
	pts["骨盆"] = hp.origin
	var inv := tt.affine_inverse()
	var wide_x := absf(b.sh[1].x - b.sh[0].x) * 0.5 * 0.62
	for j in 2:
		var s: Vector3 = b.au[j].global_position
		var e: Vector3 = b.al[j].global_position
		var h: Vector3 = b.hand[j].global_position
		pts["手%d" % j] = h
		_put("手長", s.distance_to(h) / ((b._ua + b._la) * k), i)
		var ax := (h - s).normalized()
		var ed := (e - s).slide(ax)
		var key := "e%d" % j
		if ed.length() > 0.06 and was.has(key):
			_put("肘跳", rad_to_deg((was[key] as Vector3).angle_to(inv.basis * ed)), i)
		if ed.length() > 0.06:
			was[key] = inv.basis * ed
		else:
			was.erase(key)
		var fy: Vector3 = b.al[j].global_basis.y.normalized()
		_put("手腕", rad_to_deg(fy.angle_to(b.hand[j].global_basis.y)), i)
		var m := _inside(inv * h, wide_x)
		for u in [0.7, 0.85, 1.0]:
			m = maxf(m, _inside(inv * s.lerp(e, u), wide_x))
		for u in [0.2, 0.4, 0.6, 0.8]:
			m = maxf(m, _inside(inv * e.lerp(h, u), wide_x))
		_put("手穿身", m * k * 100.0, i)
		var sg := -1.0 if j == 0 else 1.0
		var back := -1.0      # 手臂從背後繞到另一邊
		for q: Vector3 in [inv * s.lerp(e, 0.7), inv * e, inv * e.lerp(h, 0.5), inv * h]:
			if q.y < b.sh[j].y:
				back = maxf(back, minf(-q.x * sg, b.sh[j].z * 0.5 - q.z))
		_put("繞背", back * k * 100.0, i)
	if p.armed:
		_blade(inv, bone, wide_x, i)
	# 每一格的跳動：扣掉人自己的移動
	var o: Vector3 = b.root.global_position
	for n in pts:
		var q: Vector3 = pts[n] - o
		if was.has(n) and i > 0:
			_put("腳跳" if n.begins_with("腳") else "身跳" if not n.begins_with("手") else "腳跳", q.distance_to(was[n]) * 100.0 * (0.0 if n.begins_with("手") else 1.0), i)
		was[n] = q

## 在胸腹那個橢圓柱裡面多深（模型空間）
func _inside(q: Vector3, wx: float) -> float:
	if not b._slab.is_empty():
		return b.deep(q)
	if q.y < -0.10 or q.y > b.sh[0].y - 0.03:
		return -1.0
	var d := Vector2(q.x / wx, (q.z - b.sh[0].z * 0.5) / (wx * 0.62)).length()
	return (1.0 - d) * wx * 0.62

func _blade(inv: Transform3D, bone: Array, wx: float, i: int) -> void:
	for j in 2:
		var on := false
		for n in b.grip[j].get_children():
			if n is Node3D and n.visible:
				on = true
		if not on or p.wdef().type == "bow" or p.weapon_id() in ["fist", "relic"]:
			continue
		var g: Transform3D = b.grip[j].global_transform
		var len: float = float(p.BLADE_LEN.get(p.weapon_id(), 1.0)) * b.gear
		if j == 1 and p.has_shield():
			continue
		var dir := g.basis.z.normalized()
		var a := g.origin + dir * 0.16
		var z := g.origin + dir * len
		for s in 13:
			var q := a.lerp(z, s / 12.0)
			_put("武器穿身", _inside(inv * q, wx) * b.k * 100.0, i)
		for s in 3:
			if b.butt > 0.0:
				_put("武器穿身", _inside(inv * (g.origin - dir * b.butt * b.k * (0.4 + 0.3 * s)), wx) * b.k * 100.0, i)
		var hc: Vector3 = b.head.global_transform * Vector3(0, 0.10, 0)
		_put("武器穿頭", (0.085 * b.k - _to_seg(hc, a, z)) * 100.0, i)
		if b.butt > 0.0:
			var top := -9.0
			for l: float in [0.0, 0.33, 0.66, 1.0]:
				var q: Vector3 = b.head.global_transform.affine_inverse() * (g.origin - dir * b.butt * b.k * l) - (b._brow[0] as Vector3)
				var r: Vector3 = b._brow[1]
				top = maxf(top, (1.0 - (q / r).length()) * minf(r.x, minf(r.y, r.z)))
			_put("柄穿頭", top * b.k * 100.0, i)
		for l in bone:
			_put("武器穿腿", (0.045 * b.k - minf(_seg(a, z, l[0], l[1]), _seg(a, z, l[1], l[2]))) * 100.0, i)

static func _to_seg(q: Vector3, a: Vector3, z: Vector3) -> float:
	return q.distance_to(Geometry3D.get_closest_point_to_segment(q, a, z))

func _say(w: String) -> void:
	var t := ""
	for k in worst:
		var bad: float = worst[k][0]
		if bad > LIMIT[k]:
			t += "  %s %.1f(第%d格,共%d格)" % [k, bad if k != "腿碰" else -bad, worst[k][1], count[k]]
	print("%s %s %-10s%s" % [who, wp, w, t if t != "" else "  沒問題"])
	if OS.has_environment("MAXES"):
		print("   ", worst)

var _cut := false

## 把場景收起來，只留人、武器和一塊有格線的地板：看得清楚，也快得多
func _studio() -> void:
	_cut = true
	var keep: Array = [p.body.root]
	var l: Array = [main.world]
	while not l.is_empty():
		var n = l.pop_back()
		if n in keep:
			continue
		if n is GeometryInstance3D:
			n.layers = 1 << 9
		l.append_array(n.get_children())
	var m := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(60, 60)
	m.mesh = q
	var sh := Shader.new()
	sh.code = "shader_type spatial; render_mode unshaded; varying vec3 w; void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;} void fragment(){vec2 g=abs(fract(w.xz*2.0)-0.5); float l=step(0.485,max(g.x,g.y)); ALBEDO=mix(vec3(0.42,0.44,0.46),vec3(0.25),l);}"
	var mt := ShaderMaterial.new()
	mt.shader = sh
	m.material_override = mt
	if OS.has_environment("PLAIN"):      # 拍給人看的：素底、沒有介面
		sh.code = "shader_type spatial; render_mode unshaded; uniform vec3 at; varying vec3 w; void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;} void fragment(){float d=length((w-at).xz); ALBEDO=pow(vec3(0.905,0.875,0.835),vec3(2.2))*(1.0-0.42*exp(-d*d*9.0));}"
		var s2 := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 40.0
		sp.height = 80.0
		s2.mesh = sp
		var sm := Shader.new()
		sm.code = "shader_type spatial; render_mode unshaded, cull_disabled; void fragment(){ALBEDO=pow(vec3(0.905,0.875,0.835),vec3(2.2));}"
		var m2 := ShaderMaterial.new()
		m2.shader = sm
		s2.material_override = m2
		main.world.add_child(s2)
		s2.global_position = Vector3(home.x, 0, home.y)
		_floor = mt
		var q2: Array = [main.get_tree().root]
		while not q2.is_empty():
			var n = q2.pop_back()
			if n is CanvasLayer and not n is ParallaxBackground:
				n.visible = false
			elif n is Control and n.get_parent() == main:
				print("UI ", n.name, " ", n.get_class())
			q2.append_array(n.get_children())
	main.world.add_child(m)
	m.global_position = Vector3(home.x, Forest.height(home.x, home.y) + 0.004, home.y)
	main.view.cam.cull_mask = 1

func _snap(w: String, i: int) -> void:
	if not _cut:
		_studio()
	if foe != null:
		foe.root().visible = false
	var cam: Camera3D = main.view.cam
	RenderingServer.render_loop_enabled = true
	var a := i / every % 2
	var first := true
	if _floor != null:
		_floor.set_shader_parameter("at", p.ground())
		main.bag_btn.visible = false
		main.act_btn.modulate.a = 0.0
	if OS.has_environment("NOWEAPON"):
		for h in p._hol.values():
			h.visible = false
		for h in p._wn.values():
			h.visible = false
	for v in [["f", 0.0, 0.03], ["q", deg_to_rad(38), 0.05], ["r", deg_to_rad(-38), 0.05], ["s", deg_to_rad(90), 0.04], ["b", PI, 0.07], ["bq", PI + deg_to_rad(38), 0.10], ["back", PI + 0.25, 0.30], ["side", deg_to_rad(58), 0.14], ["right", deg_to_rad(-52), 0.14], ["front", 0.0, 0.1], ["left", deg_to_rad(90), 0.1]]:
		if not v[0] in (OS.get_environment("VIEWS") if OS.has_environment("VIEWS") else "back,side").split(","):
			continue
		var put := func():
			var at: Vector3 = p.ground()
			var d := 6.4 * b.k / 1.2
			cam.fov = float(OS.get_environment("FOV")) if OS.has_environment("FOV") else 23.0
			cam.global_position = at + Vector3(sin(v[1]) * d, 1.0 + d * v[2], cos(v[1]) * d)
			cam.look_at(at + Vector3(0, float(OS.get_environment("MID")) if OS.has_environment("MID") else 1.0, 0))
			cam.force_update_transform()
		RenderingServer.frame_pre_draw.connect(put, CONNECT_ONE_SHOT)
		if first:
			first = false
			await RenderingServer.frame_post_draw
		else:
			RenderingServer.force_draw(false)
		main.get_viewport().get_texture().get_image().save_jpg(out.path_join("%s_%s_%03d.jpg" % [w, v[0], i + 1]), 0.9)
	RenderingServer.render_loop_enabled = false

## 假的屍體，讓剝取的動作能一直做
class Corpse:
	var pos := Vector2.ZERO
	func next_cut() -> Dictionary:
		return {"id": "tusk"}
