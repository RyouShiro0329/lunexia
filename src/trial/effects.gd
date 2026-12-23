extends Node3D
## 試作（可丟棄）：招式的飛行物與特效。月牙劍氣、旋風、箭、陷阱、光束、月亮、暗幕。
## 全部畫在同一個網格裡，每格重建；手機上只多一次繪製呼叫。

const MOON := Color(0.50, 0.68, 1.0)
const PALE := Color(0.90, 0.95, 1.0)
const GOLD := Color(1.0, 0.80, 0.42)
const TINT := {"gold": Color(1.0, 0.80, 0.42), "green": Color(0.55, 0.95, 0.50), "fire": Color(1.0, 0.55, 0.22), "blue": Color(0.45, 0.80, 1.0)}
var world
var gloom := 0.0
var _im := ImmediateMesh.new()
var _open := false
var _dark := MeshInstance3D.new()
var _dark_m := ShaderMaterial.new()
var _waves: Array = []
var _gales: Array = []
var _shots: Array = []
var _traps: Array = []
var _mines: Array = []
var _falls: Array = []
var _marks: Array = []           ## 只有畫面的東西：{k 種類, t, T, ...}
var _moon := {}
var _bullet: BoxMesh
var _flat := ShaderMaterial.new()

func _init(w) -> void:
	world = w
	var m := MeshInstance3D.new()
	m.mesh = _im
	var mt := ShaderMaterial.new()
	mt.shader = preload("res://src/trial/glow.gdshader")
	mt.render_priority = 10
	m.material_override = mt
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 100, 800))
	add_child(m)
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	_dark.mesh = q
	_dark_m.shader = preload("res://shaders/gloom.gdshader")
	_dark_m.render_priority = -100
	_dark.material_override = _dark_m
	_dark.custom_aabb = AABB(Vector3(-500, -500, -500), Vector3(1000, 1000, 1000))
	_dark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dark.visible = false
	add_child(_dark)
	_bullet = BoxMesh.new()
	_bullet.size = Vector3(0.05, 0.05, 0.7)
	_flat.shader = preload("res://shaders/flat.gdshader")

func clear() -> void:
	for o in _shots:
		o.node.queue_free()
	for l in [_waves, _gales, _shots, _traps, _mines, _falls, _marks]:
		l.clear()
	_moon = {}
	gloom = 0.0
	_dark.visible = false

# ---------- 放出來 ----------
func wave(by, p: Vector3, d: Vector2, h: Dictionary) -> void:
	_waves.append({"by": by, "p": p + Vector3(d.x, 0, d.y) * 0.9, "d": d, "h": h, "t": 0.0, "hit": [], "turned": false, "core": by.art != "" and by.def_of(by.art).get("core", false)})

func gale(by, p: Vector2, d: Vector2, h: Dictionary) -> void:
	_gales.append({"by": by, "p": p, "d": d, "h": h, "t": 0.0, "tick": 0.0})

func trap(by, p: Vector2, d: Vector2, h: Dictionary, pw: float) -> void:
	_traps.append({"by": by, "p": p, "d": d, "h": h, "pw": pw, "t": 0.0})
	if _traps.size() > 3:
		_traps.pop_front()

func mine(by, p: Vector2, fuse: float, h: Dictionary, pw: float) -> void:
	_mines.append({"by": by, "p": p, "fuse": fuse, "h": h, "pw": pw, "t": 0.0})

func moonrise(by, secs: float) -> void:
	_moon = {"by": by, "t": 0.0, "T": secs, "yaw": by.input.cam_yaw}

## 月光劍氣從天上落到附近的敵人身上
func fall(by, h: Dictionary) -> void:
	var l: Array = world.enemies.filter(func(e): return e.alive() and e.pos.distance_to(by.pos) < h.r)
	var e = l.pick_random() if not l.is_empty() and randf() < 0.85 else null
	var at: Vector2 = e.pos + Vector2.from_angle(randf() * TAU) * randf() * 0.5 if e != null else by.pos + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * h.r
	_falls.append({"by": by, "p": at, "h": h, "t": 0.0, "a": randf() * TAU, "done": false})

func shot(by, proj: String, from: Vector3, v: Vector3, h: Dictionary, grav: float) -> void:
	var n := Node3D.new()
	if proj == "bullet":
		var m := MeshInstance3D.new()
		m.mesh = _bullet
		m.material_override = _flat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(m)
	else:
		ModelLib.add_part(n, proj, ModelLib.make_mats())
	add_child(n)
	_shots.append({"by": by, "node": n, "proj": proj, "p": from, "v": v, "h": h, "g": grav, "t": 0.0, "stuck": 0.0, "hit": [], "left": int(h.get("pierce", 0)), "tail": [from]})

func slash(p: Vector3, d: Vector2, r: float, tilt: float, col: Color) -> void:
	_marks.append({"k": "slash", "t": 0.0, "T": 0.2, "p": p, "d": d, "r": r, "tilt": tilt, "col": col})

func trace(a: Vector3, b: Vector3) -> void:
	_marks.append({"k": "line", "t": 0.0, "T": 1.1, "a": a, "b": b, "w": 0.035, "col": PALE})

func split(a: Vector3, b: Vector3) -> void:
	_marks.append({"k": "line", "t": 0.0, "T": 0.4, "a": a, "b": b, "w": 0.34, "col": PALE})
	for i in 9:
		var c := a.lerp(b, (i + randf()) / 9.0) + Vector3(randf_range(-0.8, 0.8), randf_range(-0.4, 1.2), randf_range(-0.8, 0.8))
		var s := Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), randf_range(-1, 1)).normalized() * randf_range(1.0, 2.2)
		_marks.append({"k": "line", "t": -randf() * 0.1, "T": 0.3, "a": c - s, "b": c + s, "w": 0.09, "col": PALE})

func beam(a: Vector3, b: Vector3, w: float) -> void:
	_marks.append({"k": "line", "t": 0.0, "T": 0.6, "a": a, "b": b, "w": 0.22 + 0.22 * w, "col": Color(0.45, 0.85, 1.0)})
	for i in 24:
		world.fx.add(a.lerp(b, randf()), Vector3(randf_range(-1, 1), randf_range(0, 2), randf_range(-1, 1)), randf_range(0.04, 0.10), randf_range(0.3, 0.8), Color(0.55, 0.9, 1.0), 0.0, 1.0)

func bolt(a: Vector3, b: Vector3) -> void:
	var l: Array = [a]
	for i in range(1, 6):
		l.append(a.lerp(b, i / 6.0) + Vector3(randf_range(-0.35, 0.35), randf_range(-0.3, 0.4), randf_range(-0.35, 0.35)))
	l.append(b)
	for i in l.size() - 1:
		_marks.append({"k": "line", "t": 0.0, "T": 0.22, "a": l[i], "b": l[i + 1], "w": 0.07, "col": Color(0.65, 0.85, 1.0)})

func cuts(c: Vector3, r: float) -> void:
	for i in 7:
		var p := c + Vector3(randf_range(-0.5, 0.5) * r, randf_range(0.4, 1.5), randf_range(-0.5, 0.5) * r)
		var s := Vector3(randf_range(-1, 1), randf_range(-0.5, 0.5), randf_range(-1, 1)).normalized() * randf_range(0.8, 1.7)
		_marks.append({"k": "line", "t": -0.012 * i, "T": 0.22, "a": p - s, "b": p + s, "w": 0.08, "col": PALE})

func glint(p: Vector3, r: float) -> void:
	var s := Vector3(randf_range(-1, 1), randf_range(-0.7, 0.7), randf_range(-1, 1)).normalized() * r
	_marks.append({"k": "line", "t": 0.0, "T": 0.18, "a": p - s, "b": p + s, "w": 0.06, "col": MOON})

func boom(by, c: Vector3, h: Dictionary, pw: float) -> void:
	world.fx.shock(c, h.r, Vector3(1.0, 0.72, 0.42) if h.get("fire", false) else Vector3(0.55, 0.85, 1.0))
	world.fx.smoke(c, Vector3.UP, 8)
	for i in 22:
		var a := randf() * TAU
		var col := Color(1.0, randf_range(0.45, 0.85), 0.25) if h.get("fire", false) else Color(0.5, randf_range(0.8, 0.95), 1.0)
		world.fx.add(c + Vector3(0, 0.3, 0), Vector3(cos(a) * randf_range(1, 5), randf_range(1, 5), sin(a) * randf_range(1, 5)), randf_range(0.08, 0.24), randf_range(0.25, 0.6), col, -6.0, 1.5)
	world.add_shake(0.55)
	Sfx.at("gun", c, 0.7)
	for e in world.enemies:
		if e.alive() and e.pos.distance_to(Vector2(c.x, c.z)) < h.r + e.radius and absf(e.y - c.y) < 3.0:
			by.hurt(e, h, (e.pos - Vector2(c.x, c.z)).normalized(), pw / maxf(0.01, by._power), true)

# ---------- 每格 ----------
func step(dt: float) -> void:
	for l in [_waves, _gales, _shots, _traps, _mines, _falls, _marks]:
		for i in range(l.size() - 1, -1, -1):
			l[i].t += dt
	_im.clear_surfaces()
	_open = false
	_step_waves(dt)
	_step_gales(dt)
	_step_shots(dt)
	_step_traps()
	_step_falls()
	_step_marks()
	_step_moon(dt)
	if _open:
		_im.surface_end()
	var me = world.players[0]
	gloom = move_toward(gloom, me.gloom if me.art != "" else 0.0, dt * 3.4)
	_dark.visible = gloom > 0.01
	_dark_m.set_shader_parameter("k", gloom)

func _hurt(o: Dictionary, e, h: Dictionary, d: Vector2, ranged: bool = false) -> void:
	# 傷害在放出來的時候就算好了，這裡把目前招式的倍率除掉
	o.by.hurt(e, h, d, 1.0 / maxf(0.01, o.by._power), ranged)

func _step_waves(dt: float) -> void:
	for i in range(_waves.size() - 1, -1, -1):
		var o: Dictionary = _waves[i]
		var h: Dictionary = o.h
		var life: float = h.life
		if h.get("back", false) and not o.turned and o.t > life:
			o.turned = true
			o.hit.clear()
			o.t = 0.0
			o.d = -o.d
		if o.t > life:
			_waves.remove_at(i)
			continue
		if o.turned:
			o.d = (o.by.pos - Vector2(o.p.x, o.p.z)).normalized()
		var d: Vector2 = o.d
		o.p += Vector3(d.x, 0, d.y) * h.v * dt
		var g := Forest.height(o.p.x, o.p.z)
		o.p.y = maxf(o.p.y, g + 0.75) if g < o.p.y + 0.4 else o.p.y
		if g > o.p.y + 0.3 or world.forest.blocked(Vector2(o.p.x, o.p.z), o.p.y):
			world.fx.sparks(o.p, 8)
			_waves.remove_at(i)
			continue
		var side := Vector2(-d.y, d.x)
		var hw: float = h.size * absf(cos(h.get("roll", 0.0))) * 0.95 + 0.3
		for e in world.enemies:
			if not e.alive() or o.hit.has(e) or absf(e.y + e.hover + e.height * 0.5 - o.p.y) > h.size * 0.6 + 1.1:
				continue
			var v: Vector2 = e.pos - Vector2(o.p.x, o.p.z)
			if absf(v.dot(d)) < 0.6 + e.radius and absf(v.dot(side)) < hw + e.radius:
				o.hit.append(e)
				_hurt(o, e, {"dmg": h.dmg, "skull": 0.85, "cool": true, "knock": 1.5}, d, true)
		var a := clampf((life - o.t) / 0.14, 0.0, 1.0) * clampf(o.t / 0.04 + 0.3, 0.0, 1.0)
		var f := Vector3(d.x, 0, d.y)
		var s := Vector3(side.x, 0, side.y).rotated(f, h.get("roll", 0.0))
		_crescent(o.p, f, s, h.size, h.size * 0.42, 1.25, MOON, PALE, 1.1 * a)
		_crescent(o.p - f * 0.4, f, s, h.size * 0.86, h.size * 0.2, 1.1, MOON, MOON, 0.5 * a)
		if randf() < dt * 40.0:
			world.fx.add(o.p + s * randf_range(-1, 1) * h.size * 0.8 - f * 0.3, -f * 1.5 + Vector3(0, randf_range(0, 1), 0), randf_range(0.03, 0.08), randf_range(0.2, 0.45), MOON.lightened(randf() * 0.6), 0.0, 1.0)

func _step_gales(dt: float) -> void:
	for i in range(_gales.size() - 1, -1, -1):
		var o: Dictionary = _gales[i]
		var h: Dictionary = o.h
		if o.t > h.T:
			_gales.remove_at(i)
			continue
		if h.get("hunt", false):
			var e = world.nearest_enemy(o.p, 12.0)
			if e != null and e.pos.distance_to(o.p) > 0.4:
				o.d = o.d.slerp((e.pos - o.p).normalized(), 1.0 - exp(-3.0 * dt)).normalized()
		o.p = world.walk(o.p, o.p + o.d * h.v * dt, Forest.height(o.p.x, o.p.y), 0.4)[0]
		o.tick -= dt
		var hit: bool = o.tick <= 0.0
		if hit:
			o.tick = 0.28
			Sfx.at("swing", Vector3(o.p.x, 0, o.p.y), 0.55, -6.0)
		for e in world.enemies:
			var v: Vector2 = o.p - e.pos
			if not e.alive() or v.length() > h.r + 1.2 + e.radius:
				continue
			if not e.boss and v.length() > 0.3:
				e.pos = world.walk(e.pos, e.pos + v.normalized() * 3.6 * dt, e.y, e.radius)[0]
			if hit and v.length() < h.r + e.radius:
				_hurt(o, e, {"dmg": h.dmg, "skull": 1.0, "cool": true, "slow": 0.6}, o.d, true)
		var g := Forest.height(o.p.x, o.p.y)
		var a := clampf(o.t / 0.25, 0.0, 1.0) * clampf((h.T - o.t) / 0.4, 0.0, 1.0)
		for k in 11:      # 一圈一圈的細風刃，越往上越寬、轉得越慢
			var r: float = (0.30 + k * 0.13) * h.r / 2.0
			var an: float = o.t * (11.0 - k * 0.5) + k * 1.15
			var c := Vector3(o.p.x + sin(o.t * 5.0 + k * 0.6) * 0.10, g + 0.12 + k * 0.24, o.p.y + cos(o.t * 4.0 + k * 0.6) * 0.10)
			for m in 3:
				var ff := Vector3(cos(an + m * TAU / 3.0), 0.16, sin(an + m * TAU / 3.0))
				_arc(c, ff, Vector3(-ff.z, 0.0, ff.x), r, 0.050 + 0.008 * k, 1.0, PALE if (m + k) % 3 != 1 else MOON, a * (1.35 - k * 0.06))
		if randf() < dt * 30.0:
			var an := randf() * TAU
			world.fx.add(Vector3(o.p.x + cos(an) * 1.2, g + 0.1, o.p.y + sin(an) * 1.2), Vector3(-sin(an) * 3.0, randf_range(2.0, 4.5), cos(an) * 3.0), randf_range(0.05, 0.14), randf_range(0.4, 0.8), Fx.LEAF if randf() < 0.5 else MOON, 0.0, 0.6)

func _step_shots(dt: float) -> void:
	for i in range(_shots.size() - 1, -1, -1):
		var o: Dictionary = _shots[i]
		var h: Dictionary = o.h
		if o.stuck > 0.0:
			o.stuck -= dt
			if o.stuck <= 0.0:
				o.node.queue_free()
				_shots.remove_at(i)
			continue
		var done := false
		var n: int = maxi(1, ceili(o.v.length() * dt / 0.4))
		for k in n:
			o.v.y -= o.g * dt / n
			o.p += o.v * dt / n
			var p2 := Vector2(o.p.x, o.p.z)
			for e in world.enemies:
				if not e.alive() or o.hit.has(e):
					continue
				var gy: float = e.y + e.hover - 0.1
				if p2.distance_to(e.pos) < e.radius + 0.25 and o.p.y > gy and o.p.y < gy + e.height + 0.25:
					o.hit.append(e)
					_hurt(o, e, h, Vector2(o.v.x, o.v.z).normalized(), true)
					if h.has("spread"):
						for e2 in world.enemies:
							if e2 != e and e2.alive() and e2.pos.distance_to(e.pos) < h.spread + e2.radius:
								world.afflict(e2, {"root": h.root}, Vector2.ZERO)
					if h.has("boom"):
						boom(o.by, o.p, h.boom, h.dmg / maxf(1.0, _raw(h)))
						done = true
					elif o.left > 0:
						o.left -= 1
					else:
						done = true
					if done:
						break
			if done:
				break
			if o.p.y < Forest.height(o.p.x, o.p.z) + 0.03 or world.forest.blocked(p2, o.p.y):
				if h.has("boom"):
					boom(o.by, o.p, h.boom, 1.0)
					done = true
				elif o.proj == "bullet":
					world.fx.dust(o.p.x, o.p.z, 3, 0.25)
					done = true
				else:
					o.stuck = 6.0
					Sfx.at("arrow_hit", o.p, 0.9, -6.0)
				break
		o.node.position = o.p
		if o.v.length() > 0.1:
			o.node.look_at(o.p - o.v.normalized(), Vector3.UP)
			if o.proj == "dagger":
				o.node.rotate_object_local(Vector3.RIGHT, o.t * 26.0)
		o.tail.push_front(o.p)
		if o.tail.size() > 6:
			o.tail.pop_back()
		var col: Color = TINT.get(h.get("glow", ""), PALE)
		var w := 0.05 if h.has("glow") else 0.018
		for k in o.tail.size() - 1:
			_line(o.tail[k], o.tail[k + 1], w * (1.0 - k / 6.0), col, 0.9 - k * 0.16)
		if done or o.t > 3.0:
			o.node.queue_free()
			_shots.remove_at(i)

func _raw(h: Dictionary) -> float:
	return h.dmg

func _step_traps() -> void:
	for i in range(_traps.size() - 1, -1, -1):
		var o: Dictionary = _traps[i]
		var s: Vector2 = Vector2(-o.d.y, o.d.x) * o.h.r
		var a := Forest.ground(o.p.x - s.x, o.p.y - s.y)
		var b := Forest.ground(o.p.x + s.x, o.p.y + s.y)
		for q in [a, b]:
			_line(q, q + Vector3(0, 0.45, 0), 0.05, Color(0.62, 0.46, 0.28), 1.0)
		_line(a + Vector3(0, 0.32, 0), b + Vector3(0, 0.32, 0), 0.022, Color(0.95, 0.86, 0.62), 1.0)
		var hit := false
		for e in world.enemies:
			if e.alive() and not e.flying and absf(e.y - a.y) < 1.5 and Geometry2D.get_closest_point_to_segment(e.pos, o.p - s, o.p + s).distance_to(e.pos) < e.radius + 0.3:
				hit = true
				o.by.hurt(e, o.h, -o.d, o.pw / maxf(0.01, o.by._power))
				world.say(e.at() + Vector3(0, e.height + 0.8, 0), "絆倒", "y")
		if hit or o.t > 25.0:
			world.fx.dust(o.p.x, o.p.y, 8, 0.5)
			_traps.remove_at(i)
	for i in range(_mines.size() - 1, -1, -1):
		var o: Dictionary = _mines[i]
		var c := Forest.ground(o.p.x, o.p.y) + Vector3(0, 0.12, 0)
		var k: float = o.t / o.fuse
		var on := fmod(o.t * lerpf(4.0, 12.0, k), 1.0) < 0.5
		_disc(c, 0.26, Color(1.0, 0.45, 0.2) if on else Color(0.5, 0.36, 0.24), 1.0)
		if o.t >= o.fuse:
			boom(o.by, c, o.h, o.pw)
			_mines.remove_at(i)

func _step_falls() -> void:
	for i in range(_falls.size() - 1, -1, -1):
		var o: Dictionary = _falls[i]
		var g := Forest.ground(o.p.x, o.p.y)
		var u: float = clampf(o.t / 0.16, 0.0, 1.0)
		var top := g + Vector3(cos(o.a) * 1.6, 7.0, sin(o.a) * 1.6)
		if u < 1.0:
			var c := top.lerp(g, u * u)
			var f := (g - top).normalized()
			_crescent(c, f, Vector3(-sin(o.a), 0, cos(o.a)), 0.75, 0.42, 1.2, MOON, PALE, 1.1)
			_line(c, c - f * 2.2, 0.05, MOON, 0.7)
		elif not o.done:
			o.done = true
			world.fx.shards(g + Vector3(0, 0.3, 0), 4, MOON)
			if i % 3 == 0:
				world.fx.shock(g, 1.3, Vector3(0.7, 0.82, 1.0))
			for e in world.enemies:
				if e.alive() and e.pos.distance_to(o.p) < 1.0 + e.radius:
					_hurt(o, e, {"dmg": o.h.dmg, "skull": 1.0, "cool": true, "stun": 0.0}, Vector2(cos(o.a), sin(o.a)), true)
		if o.t > 0.34:
			_falls.remove_at(i)
		elif u >= 1.0:
			var a: float = 1.0 - (o.t - 0.16) / 0.18
			_line(g, g + Vector3(cos(o.a) * 0.5, 2.4 * a + 0.4, sin(o.a) * 0.5), 0.10 * a, PALE, a)

func _step_marks() -> void:
	for i in range(_marks.size() - 1, -1, -1):
		var o: Dictionary = _marks[i]
		if o.t > o.T:
			_marks.remove_at(i)
			continue
		if o.t < 0.0:
			continue
		var u: float = o.t / o.T
		if o.k == "line":
			var mid: Vector3 = (o.a + o.b) * 0.5
			var e := smoothstep(0.0, 0.18, u)
			var a: Vector3 = mid.lerp(o.a, e)
			var b: Vector3 = mid.lerp(o.b, e)
			var w: float = o.w * (1.0 - u)
			_spindle(a, b, w * 1.6, o.col, 1.0 - u * u)
			_spindle(a, b, w * 0.7, Color.WHITE, 1.2 - u)
		else:
			var f := Vector3(o.d.x, 0, o.d.y)
			var s := Vector3(-o.d.y, 0, o.d.x).rotated(f, o.tilt)
			_crescent(o.p + f * 0.3 * u, f, s, o.r * (0.85 + 0.25 * u), o.r * 0.36 * (1.0 - u), 1.35, o.col, Color(1, 0.98, 0.94), 1.2 * (1.0 - u))

func _step_moon(dt: float) -> void:
	if _moon.is_empty():
		return
	_moon.t += dt
	if _moon.t > _moon.T + 0.5:
		_moon = {}
		return
	var a := clampf(_moon.t / 0.5, 0.0, 1.0) * clampf((_moon.T + 0.5 - _moon.t) / 0.5, 0.0, 1.0)
	var p: Vector3 = _moon.by.ground()
	var y: float = _moon.by.input.cam_yaw
	var f := Vector3(sin(y), 0, cos(y))
	var c := p + f * 9.5 + Vector3(0, 2.6 + 1.5 * smoothstep(0.0, 1.0, _moon.t), 0)
	var s := Vector3(-f.z, 0, f.x)
	_round(c, s, Vector3.UP, 3.15, Color(0.42, 0.55, 0.9), 0.30 * a)
	_round(c - f * 0.1, s, Vector3.UP, 2.5, Color(0.93, 0.95, 0.98), 1.1 * a)
	for k in [[-0.9, 0.7, 0.5], [0.8, -0.4, 0.68], [0.5, 1.2, 0.32], [-0.6, -1.1, 0.36]]:
		_round(c - f * 0.2 + s * k[0] + Vector3(0, k[1], 0), s, Vector3.UP, k[2], Color(0.76, 0.81, 0.90), 0.8 * a)

# ---------- 畫形狀 ----------
func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ca: Color, cb: Color) -> void:
	if not _open:
		_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		_open = true
	for q in [[a, ca], [b, ca], [c, cb], [a, ca], [c, cb], [d, cb]]:
		_im.surface_set_color(q[1])
		_im.surface_add_vertex(q[0])

## 月牙：f 是前進方向、s 是側向、外緣半徑 r、最厚 th
func _crescent(c: Vector3, f: Vector3, s: Vector3, r: float, th: float, span: float, edge: Color, core: Color, a: float) -> void:
	var o := c - f * r * 0.75
	var pr: Array = []
	for i in 15:
		var an := lerpf(-span, span, i / 14.0)
		var d := f * cos(an) + s * sin(an)
		var w := th * pow(maxf(0.0, cos(an / span * PI / 2.0)), 0.75)
		pr.append([o + d * r, o + d * (r - w * 0.38), o + d * (r - w)])
	for i in 14:
		var p: Array = pr[i]
		var q: Array = pr[i + 1]
		_quad(p[0], q[0], q[1], p[1], Color(core, a), Color(core, a))
		_quad(p[1], q[1], q[2], p[2], Color(edge, a), Color(edge, a * 0.15))

func _arc(c: Vector3, f: Vector3, s: Vector3, r: float, w: float, span: float, col: Color, a: float) -> void:
	for i in 9:
		var a0 := lerpf(-span, span, i / 9.0)
		var a1 := lerpf(-span, span, (i + 1) / 9.0)
		var d0 := (f * cos(a0) + s * sin(a0)) * r
		var d1 := (f * cos(a1) + s * sin(a1)) * r
		var h := Vector3(0, w, 0)
		var k0 := i / 9.0
		var k1 := (i + 1) / 9.0
		_quad(c + d0 - h * k0, c + d0 + h * k0, c + d1 + h * k1, c + d1 - h * k1, Color(col, a * k0), Color(col, a * k1))

func _face(d: Vector3, at: Vector3) -> Vector3:
	var to: Vector3 = world.fx.cam_basis.z
	var s := d.cross(to)
	return s.normalized() if s.length_squared() > 1e-6 else Vector3.RIGHT

func _line(a: Vector3, b: Vector3, w: float, col: Color, k: float) -> void:
	var s := _face(b - a, a) * w
	_quad(a - s, a + s, b + s, b - s, Color(col, k), Color(col, k))

func _spindle(a: Vector3, b: Vector3, w: float, col: Color, k: float) -> void:
	var s := _face(b - a, a) * w
	var m := (a + b) * 0.5
	_quad(a, a, m + s, m - s, Color(col, k), Color(col, k))
	_quad(m - s, m + s, b, b, Color(col, k), Color(col, k))

func _disc(c: Vector3, r: float, col: Color, a: float) -> void:
	_round(c, Vector3.RIGHT, Vector3.BACK, r, col, a)

func _round(c: Vector3, x: Vector3, y: Vector3, r: float, col: Color, a: float) -> void:
	for i in 10:
		var a0 := i * TAU / 20.0
		var a1 := (i + 1) * TAU / 20.0
		var p := x * cos(a0) * r
		var q := x * cos(a1) * r
		_quad(c + p - y * sin(a0) * r, c + p + y * sin(a0) * r, c + q + y * sin(a1) * r, c + q - y * sin(a1) * r, Color(col, a), Color(col, a))
