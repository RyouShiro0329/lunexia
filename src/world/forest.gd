class_name Forest
extends Node3D
## 森林關卡：地形、樹石草的擺放、碰撞圓。擺放用固定種子，所有玩家看到的地圖相同。

const RADIUS := 44.0
const CELL := 24.0
var start := Vector2(path_x(-36.0), -36.0)
var clearings: Array = []
var _cols: Dictionary = {}       ## 格子編號 -> [{x,z,r,kind}]
var _seed := 7

static func height(x: float, z: float) -> float:
	return 1.2 * sin(x * 0.045 + 1.0) * cos(z * 0.05) + 0.4 * sin(x * 0.13 + z * 0.11)

static func path_x(z: float) -> float:
	return 6.0 * sin(z * 0.08) + 3.0 * sin(z * 0.031 + 2.0)

static func ground(x: float, z: float) -> Vector3:
	return Vector3(x, height(x, z), z)

func _rnd() -> float:
	_seed = (_seed * 16807) % 2147483647
	return _seed / 2147483647.0

func _rr(a: float, b: float) -> float:
	return a + (b - a) * _rnd()

func _init() -> void:
	clearings = [[start.x, start.y, 5.5], [path_x(-12.0), -12.0, 8.0], [path_x(12.0) + 7.0, 13.0, 9.0], [path_x(33.0) - 3.0, 33.0, 8.0]]
	_build_ground()
	_build_props()
	_build_grass()
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 55.0
	sun.shadow_bias = 0.05
	sun.shadow_normal_bias = 1.2
	sun.light_cull_mask = PixelView.LAYER_COLOR
	add_child(sun)
	sun.look_at_from_position(Vector3(0.5, 0.82, -0.5) * 50.0, Vector3.ZERO)

# ---------- 碰撞 ----------
func _ck(x: float, z: float) -> int:
	return (floori(x / 4.0) + 64) * 128 + floori(z / 4.0) + 64

func add_col(x: float, z: float, r: float, kind: String) -> void:
	var c := {"x": x, "z": z, "r": r, "kind": kind}
	for i in range(floori((x - r) / 4.0), floori((x + r) / 4.0) + 1):
		for j in range(floori((z - r) / 4.0), floori((z + r) / 4.0) + 1):
			var k := (i + 64) * 128 + j + 64
			if not _cols.has(k):
				_cols[k] = []
			_cols[k].append(c)

## 把半徑 r 的圓推出障礙物與場地邊界。回傳 [新位置, 撞到的障礙或 null]
func collide(p: Vector2, r: float) -> Array:
	var hit = null
	var seen := {}
	for o in [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
		var k := _ck(p.x + o.x, p.y + o.y)
		if seen.has(k):
			continue
		seen[k] = true
		for c in _cols.get(k, []):
			var d := Vector2(p.x - c.x, p.y - c.z)
			var m: float = r + c.r
			var l := d.length()
			if l < m and l > 1e-4:
				p = Vector2(c.x, c.z) + d / l * m
				hit = c
	if p.length() > RADIUS:
		p = p.normalized() * RADIUS
	return [p, hit]

## 線段是否被樹或岩石擋住（給投射物用）
func blocked(p: Vector2) -> bool:
	for c in _cols.get(_ck(p.x, p.y), []):
		if c.kind != "log" and Vector2(p.x - c.x, p.y - c.z).length() < c.r:
			return true
	return false

func in_clear(x: float, z: float, m: float = 0.0) -> bool:
	for c in clearings:
		if Vector2(x - c[0], z - c[1]).length() < c[2] + m:
			return true
	return false

func on_path(x: float, z: float, w: float) -> bool:
	return absf(x - path_x(z)) < w

# ---------- 地形 ----------
func _build_ground() -> void:
	var n := 130
	var half := 130.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in n + 1:
		for i in n + 1:
			var x := -half + 2.0 * half * i / n
			var z := -half + 2.0 * half * j / n
			var e := 0.5
			st.set_normal(Vector3(height(x - e, z) - height(x + e, z), 2.0 * e, height(x, z - e) - height(x, z + e)).normalized())
			st.add_vertex(Vector3(x, height(x, z), z))
	for j in n:
		for i in n:
			var a := j * (n + 1) + i
			st.add_index(a); st.add_index(a + 1); st.add_index(a + n + 1)
			st.add_index(a + 1); st.add_index(a + n + 2); st.add_index(a + n + 1)
	var m := st.commit()
	var g := MeshInstance3D.new()
	g.mesh = m
	var gm := ShaderMaterial.new()
	gm.shader = preload("res://shaders/ground.gdshader")
	g.material_override = gm
	g.layers = PixelView.LAYER_COLOR
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)
	var gi := MeshInstance3D.new()
	gi.mesh = m
	gi.material_override = _black()
	gi.layers = PixelView.LAYER_ID
	gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(gi)

func _black() -> ShaderMaterial:
	var b := ShaderMaterial.new()
	b.shader = preload("res://shaders/black_id.gdshader")
	return b

# ---------- 樹、石、蕨 ----------
var _inst: Dictionary = {}

func _put(kind: String, x: float, z: float, s: float, ry: float, tint: Color, fade: bool = false, sy: float = 1.0) -> void:
	var k := "%s|%d|%d" % [kind, floori((x + 96.0) / CELL), floori((z + 96.0) / CELL)]
	if not _inst.has(k):
		_inst[k] = {"kind": kind, "fade": fade, "l": []}
	_inst[k].l.append([x, z, s, ry, tint, sy])

func _build_props() -> void:
	var pts: Array = []
	var try_put := func(x: float, z: float, d: float) -> bool:
		for p in pts:
			if absf(p.x - x) < d and absf(p.y - z) < d and Vector2(p.x - x, p.y - z).length() < d:
				return false
		pts.append(Vector2(x, z))
		return true
	var i := 0
	while i < 2600 and pts.size() < 330:
		i += 1
		var x := _rr(-62, 62)
		var z := _rr(-62, 62)
		var r := Vector2(x, z).length()
		if r > 64.0:
			continue
		var inside := r < RADIUS - 1.0
		if inside and (on_path(x, z, 2.6) or in_clear(x, z)):
			continue
		if not try_put.call(x, z, 4.2 if inside else 2.7):
			continue
		var t := _rnd()
		var kd := "spruceA" if t < 0.45 else ("spruceB" if t < 0.72 else "spruceC")
		var s := _rr(0.85, 1.25) * (1.0 if inside else 1.15)
		var g := _rr(0.86, 1.1)
		_put(kd, x, z, s, _rr(0, TAU), Color(g * _rr(0.92, 1.06), g, g * _rr(0.9, 1.05)), true)
		add_col(x, z, 0.3 * s, "tree")
	for n in 60:
		var x := _rr(-46, 46)
		var z := _rr(-46, 46)
		if on_path(x, z, 2.4) or in_clear(x, z, -2.0) or not try_put.call(x, z, 3.0):
			continue
		var t := _rnd()
		var g := _rr(0.88, 1.08)
		var c := Color(g, g, g)
		if t < 0.3:
			var s := _rr(0.8, 1.3)
			_put("rock2", x, z, s, _rr(0, TAU), c, false, _rr(0.8, 1.2))
			add_col(x, z, 1.55 * s, "rock")
		elif t < 0.6:
			var s := _rr(0.8, 1.4)
			_put("rock1", x, z, s, _rr(0, TAU), c)
			add_col(x, z, 0.95 * s, "rock")
		elif t < 0.75:
			_put("snag", x, z, _rr(0.9, 1.3), _rr(0, TAU), c, true)
			add_col(x, z, 0.3, "tree")
		elif t < 0.88:
			_put("stump", x, z, _rr(0.9, 1.2), _rr(0, TAU), c)
			add_col(x, z, 0.36, "tree")
		else:
			var a := _rr(0, PI)
			_put("log", x, z, 1.0, a, c)
			for u in [-1.2, -0.4, 0.4, 1.2]:
				add_col(x + sin(a) * u, z + cos(a) * u, 0.42, "log")
	for n in 420:
		var x := _rr(-50, 50)
		var z := _rr(-50, 50)
		if on_path(x, z, 1.5):
			continue
		var t := _rnd()
		var g := _rr(0.85, 1.12)
		if t < 0.62:
			_put("fern", x, z, _rr(0.8, 1.5), _rr(0, TAU), Color(g, g * _rr(0.95, 1.05), g))
		elif t < 0.8:
			_put("rock3", x, z, _rr(0.6, 1.3), _rr(0, TAU), Color(g, g, g))
		elif not in_clear(x, z, -3.0):
			_put("bush", x, z, _rr(0.8, 1.4), _rr(0, TAU), Color(g, g, g * 0.95))
	var mats := {}
	for k in _inst:
		var e: Dictionary = _inst[k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = ModelLib.mesh(e.kind)
		mm.instance_count = e.l.size()
		for n in e.l.size():
			var q: Array = e.l[n]
			var b := Basis(Vector3.UP, q[3]) * Basis.from_scale(Vector3(q[2], q[2] * q[5], q[2]))
			mm.set_instance_transform(n, Transform3D(b, Vector3(q[0], height(q[0], q[1]) - 0.06, q[1])))
			mm.set_instance_color(n, q[4])
			mm.set_instance_custom_data(n, Color(20 + floori(_rnd() * 200), 0, 0, 0))
		if not mats.has(e.fade):
			mats[e.fade] = ModelLib.make_mats(0, 0.0, e.fade, true)
		var a := MultiMeshInstance3D.new()
		a.multimesh = mm
		a.material_override = mats[e.fade][0]
		a.layers = PixelView.LAYER_COLOR
		add_child(a)
		var b2 := MultiMeshInstance3D.new()
		b2.multimesh = mm
		b2.material_override = mats[e.fade][1]
		b2.layers = PixelView.LAYER_ID
		b2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(b2)
	_inst.clear()

# ---------- 草 ----------
func _build_grass() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in 4:
		var a := b * 1.7
		var c := cos(a)
		var s := sin(a)
		var o := Vector3((b % 2 - 0.5) * 0.2, 0, (0.5 if b > 1 else -0.5) * 0.18)
		var h := 0.2 + 0.09 * (b % 3)
		st.set_color(Color.WHITE)
		st.set_normal(Vector3.UP)
		st.add_vertex(o + Vector3(-c * 0.045, 0, -s * 0.045))
		st.add_vertex(o + Vector3(c * 0.045, 0, s * 0.045))
		st.add_vertex(o + Vector3(c * 0.08, h, s * 0.08))
	var blade := st.commit()
	var cells := {}
	for n in 16000:
		var x := _rr(-54, 54)
		var z := _rr(-54, 54)
		if on_path(x, z, 1.2):
			continue
		var k := "%d|%d" % [floori((x + 96.0) / CELL), floori((z + 96.0) / CELL)]
		if not cells.has(k):
			cells[k] = []
		cells[k].append(Vector2(x, z))
	var gm := ShaderMaterial.new()
	gm.shader = preload("res://shaders/grass.gdshader")
	var bm := _black()
	for k in cells:
		var l: Array = cells[k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = blade
		mm.instance_count = l.size()
		for n in l.size():
			var p: Vector2 = l[n]
			var s := _rr(0.8, 1.5)
			var b := Basis(Vector3.UP, _rr(0, TAU)) * Basis.from_scale(Vector3(s, s * _rr(0.8, 1.3), s))
			mm.set_instance_transform(n, Transform3D(b, Vector3(p.x, height(p.x, p.y) - 0.02, p.y)))
			var t := _rnd()
			mm.set_instance_color(n, Color(0.85, 0.82, 0.62) if t < 0.012 else (Color(0.4, 0.52, 0.26) if t < 0.5 else (Color(0.47, 0.58, 0.29) if t < 0.8 else Color(0.31, 0.44, 0.25))))
		for pass_i in 2:
			var a := MultiMeshInstance3D.new()
			a.multimesh = mm
			a.material_override = gm if pass_i == 0 else bm
			a.layers = PixelView.LAYER_COLOR if pass_i == 0 else PixelView.LAYER_ID
			a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(a)
