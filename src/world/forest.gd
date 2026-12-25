class_name Forest
extends Node3D
## 森林關卡：地形、樹石草的擺放、碰撞圓。擺放用固定種子，所有玩家看到的地圖相同。

const RADIUS := 44.0
const CELL := 24.0
const TREE_NEAR := 40.0
const PX := -1.2                 ## 北側高台：中心 x、崖面 z、高度
const PZ := 41.4
const TOP := 7.1
const WATER := -0.95             ## 河面高度
const BR := Vector2(4.9, 5.2)    ## 木橋中心
const BR_D := Vector2(0.361, 0.933)
const PORTAL := Vector2(PX, 51.6)
const CAMP2 := Vector2(PX + 4.6, 46.0)
const HOUSE := Vector2(6.4, -25.0)
var start := Vector2(path_x(-36.0), -36.0)
var house := HOUSE
var camp := Vector2(2.2, -30.8)
var clearings: Array = []
var _cols: Dictionary = {}       ## 格子編號 -> [{x, z, r, h, kind}]
var _seed := 7
var _wild := false               ## 正在用亂數撒樹石：村莊範圍內跳過
var sun: DirectionalLight3D
static var _climbs: Array = []

static func river_z(x: float) -> float:
	return 2.0 + 5.0 * sin(x * 0.07) + 1.6 * sin(x * 0.19 + 1.0)

## 地形本體（不含木橋）
static func terrain(x: float, z: float) -> float:
	var h := 1.2 * sin(x * 0.045 + 1.0) * cos(z * 0.05) + 0.4 * sin(x * 0.13 + z * 0.11)
	var dr := absf(z - river_z(x))
	if dr < 11.0:
		h = lerpf(h, clampf(h, -0.45, 0.1), smoothstep(11.0, 4.0, dr))
		h = lerpf(h, -1.5 + 0.08 * sin(x * 1.3 + z), smoothstep(3.4, 1.7, dr))
	var r2 := x * x + z * z
	if r2 > 1764.0:      # 獵場外圍是岩壁，西北側留一個看得到遠山的缺口，東側是瀑布的直崖
		var r := sqrt(r2)
		var a := atan2(x, z)
		var r0 := 46.5 + 1.8 * sin(a * 5.0) + 1.1 * sin(a * 13.0 + 1.0)
		var top := (12.0 + 4.5 * sin(a * 3.0 + 0.7) + 2.0 * sin(a * 11.0)) * (0.16 + 0.84 * smoothstep(0.12, 0.5, absf(angle_difference(a, 0.95))))
		var fall := smoothstep(0.17, 0.07, absf(angle_difference(a, -1.55)))
		top = lerpf(top, 11.0, fall)
		var u := clampf((r - r0) / lerpf(8.5, 1.6, fall), 0.0, 1.0)
		var led := floorf(u * 3.0) / 3.0 + smoothstep(0.0, 0.5, fmod(u * 3.0, 1.0)) / 3.0      # 三層岩階
		h += top * minf(1.0, led) + maxf(0.0, r - r0 - 8.5) * 0.12
	if z > PZ - 0.1 and absf(x - PX) < 14.0 and z < 60.0:      # 北側高台與礦坑口的岩壁
		var side := smoothstep(11.2, 9.8, absf(x - PX))
		var top := TOP + 0.10 * sin(x * 0.9) * cos(z * 0.8)
		if z < 53.0:
			h = lerpf(h, top, smoothstep(PZ, PZ + 0.5, z) * side)
		else:
			h = lerpf(h, lerpf(top, 15.0 + 1.5 * sin(x * 0.7), smoothstep(53.0, 54.6, z)), side)
	return h

## 腳踩得到的高度：地形、木橋、礦坑
static func height(x: float, z: float) -> float:
	if x > Cave.X0:
		return Cave.height(x, z)
	var h := terrain(x, z)
	var dx := x - BR.x
	var dz := z - BR.y
	if absf(dz) < 5.5 and absf(dx) < 4.5:
		var s := dx * BR_D.x + dz * BR_D.y
		if absf(s) < 4.5 and absf(dx * BR_D.y - dz * BR_D.x) < 1.45:
			h = maxf(h, 0.12 + 0.52 * (1.0 - s * s / 20.25))
	return h

static func path_x(z: float) -> float:
	return 6.0 * sin(z * 0.08) + 3.0 * sin(z * 0.031 + 2.0)

static func ground(x: float, z: float) -> Vector3:
	return Vector3(x, height(x, z), z)

## 可攀爬的藤蔓牆。回傳牆的資料或 null
static func climb_at(p: Vector2, y: float) -> Variant:
	if _climbs.is_empty():
		for w in [{"c": Vector2(PX, PZ - 0.12), "n": Vector2(0, -1), "w": 4.3}, Cave.WALL.duplicate()]:
			var a: Vector2 = w.c + w.n * 0.8
			var b: Vector2 = w.c - w.n * 1.6
			w["y0"] = height(a.x, a.y)
			w["y1"] = height(b.x, b.y)
			_climbs.append(w)
	for w in _climbs:
		var d: Vector2 = p - w.c
		var dn: float = d.dot(w.n)
		if dn > -0.6 and dn < 0.98 and absf(d.x * w.n.y - d.y * w.n.x) < w.w and y > w.y0 - 0.6 and y < w.y1 - 0.9:
			return w
	return null

func _rnd() -> float:
	_seed = (_seed * 16807) % 2147483647
	return _seed / 2147483647.0

func _rr(a: float, b: float) -> float:
	return a + (b - a) * _rnd()

func _init() -> void:
	clearings = [[start.x, start.y, 5.5], [path_x(-12.0), -12.0, 8.0], [path_x(13.0) + 7.0, 15.0, 8.5], [path_x(31.0) - 3.0, 30.0, 8.0], [house.x, house.y, 7.0], [camp.x, camp.y, 3.0], [PX, 37.5, 7.0], [BR.x, BR.y, 5.0], [-38.0, river_z(-38.0) + 4.0, 5.0]]
	_build_ground()
	_build_river()
	_build_props()
	_build_grass()
	_build_house()
	Village.build(self)
	_build_north()
	_build_far()
	_flush_solids()
	add_child(halos(_halos))
	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.93, 0.80)
	sun.light_energy = 1.45
	if Look.level > 0:
		sun.light_color = Color(1.0, 0.86, 0.66)
		sun.light_energy = 2.5
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 42.0
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.0 if Look.level == 0 else 1.8
	sun.shadow_opacity = 0.88
	add_child(sun)
	sun.look_at_from_position(Vector3(-0.62, 0.74, -0.30) * 50.0, Vector3.ZERO)

# ---------- 碰撞 ----------
func _ck(x: float, z: float) -> int:
	return (floori(x / 4.0) + 64) * 128 + floori(z / 4.0) + 64

func add_col(x: float, z: float, r: float, kind: String, h: float = -1.0) -> void:
	if _wild and Village.inside(Vector2(x, z), 1.4) and Vector2(x, z).length() < 47.0:
		return
	if h < 0.0:
		h = {"log": 0.7, "tree": 9.0, "rock": 2.4}.get(kind, 9.0)
	var c := {"x": x, "z": z, "r": r, "h": h, "kind": kind}
	for i in range(floori((x - r) / 4.0), floori((x + r) / 4.0) + 1):
		for j in range(floori((z - r) / 4.0), floori((z + r) / 4.0) + 1):
			var k := (i + 64) * 128 + j + 64
			if not _cols.has(k):
				_cols[k] = []
			_cols[k].append(c)

## 把半徑 r 的圓推出障礙物。腳底高度 y 比障礙頂端高就能越過。回傳 [新位置, 撞到的障礙或 null]
func collide(p: Vector2, r: float, y: float) -> Array:
	if p.x > Cave.X0:
		return Cave.collide(p, r, y)
	var hit = null
	var k0 := -1
	for i in 5:
		var o := Vector2.ZERO if i == 0 else Vector2.from_angle(i * PI / 2.0) * r
		var k := _ck(p.x + o.x, p.y + o.y)
		if k == k0:
			continue
		k0 = k if i == 0 else k0
		for c in _cols.get(k, []):
			var d := Vector2(p.x - c.x, p.y - c.z)
			var m: float = r + c.r
			var l := d.length()
			if l < m and l > 1e-4 and y < terrain(c.x, c.z) + c.h - 0.12:
				p = Vector2(c.x, c.z) + d / l * m
				hit = c
	if p.length() > 60.0:
		p = p.normalized() * 60.0
	return [p, hit]

## 線段是否被樹或岩石擋住（給投射物用）
func blocked(p: Vector2, y: float) -> bool:
	if p.x > Cave.X0:
		return Cave.wall(p.x, p.y) < 0.05 or y > Cave.ceiling(p.x, p.y)
	for c in _cols.get(_ck(p.x, p.y), []):
		if c.kind != "log" and Vector2(p.x - c.x, p.y - c.z).length() < c.r and y < terrain(c.x, c.z) + c.h:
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
	var xs: Array = []
	var zs: Array = []
	for i in 125:
		xs.append(-77.5 + i * 1.25)
		zs.append(-77.5 + i * 1.25)
	xs.append_array([PX - 11.2, PX - 9.8, PX + 9.8, PX + 11.2])
	zs.append_array([PZ - 0.02, PZ + 0.5, 53.0, 54.6])
	xs.sort()
	zs.sort()
	var nx := xs.size()
	var nz := zs.size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in zs:
		for x in xs:
			var e := 0.4
			st.set_normal(Vector3(terrain(x - e, z) - terrain(x + e, z), 2.0 * e, terrain(x, z - e) - terrain(x, z + e)).normalized())
			st.add_vertex(Vector3(x, terrain(x, z), z))
	for j in nz - 1:
		for i in nx - 1:
			var a := j * nx + i
			st.add_index(a); st.add_index(a + 1); st.add_index(a + nx)
			st.add_index(a + 1); st.add_index(a + nx + 1); st.add_index(a + nx)
	var m := st.commit()
	var g := MeshInstance3D.new()
	g.mesh = m
	g.material_override = _ground_mat()
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)

func _ground_mat() -> ShaderMaterial:
	var gm := ShaderMaterial.new()
	gm.shader = preload("res://shaders/ground.gdshader")
	for k in ["grass", "dirt", "rock"]:
		gm.set_shader_parameter(k + "_tex", ModelLib.tex(k))
		if Look.level > 0:
			gm.set_shader_parameter(k + "_n", Look.tex(k + "_n"))
	gm.set_shader_parameter("noise_n", ModelLib.tex("noise"))
	gm.set_shader_parameter("noise_l", ModelLib.tex("noise"))
	gm.render_priority = 5      # 最後畫地形與天空，被擋住的像素就不用算
	return gm

# ---------- 建築與遠景 ----------
var _stat := {}                  ## 靜態建物：貼圖面|淡出|格子 -> SurfaceTool

## 放一個不會動的建物。同一區、同材質的最後會併成一個網格
func _solid(name: String, x: float, z: float, ry: float = 0.0, fade: bool = false, dy: float = 0.0, y: float = -99.0) -> void:
	fade = fade or not name in ["ivywall", "bridge", "rail", "garden"]      # 會擋鏡頭的都用可淡出的材質
	var m := ModelLib.env(name, fade)
	var p := Vector3(x, (terrain(x, z) if y < -98.0 else y) + dy, z)
	var xf := Transform3D(Basis(Vector3.UP, ry), p)
	for i in m.get_surface_count():
		var sn := m.surface_get_name(i)
		var k := "%s|%s|%d|%d" % [sn, fade, floori(x / 40.0 + 0.5), floori(z / 40.0 + 0.5)]
		if not _stat.has(k):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			_stat[k] = [st, sn, fade]
		_stat[k][0].append_from(m, i, xf)

func _flush_solids() -> void:
	for k in _stat:
		var e: Array = _stat[k]
		var m := MeshInstance3D.new()
		m.mesh = e[0].commit()
		m.material_override = ModelLib.env_mat(e[1], e[2])
		if e[1] in ["flame", "glow", "dark"]:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
	_stat.clear()

func _build_river() -> void:
	# 河面：沿河道的長條，兩側頂點標成岸邊
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var W := [-3.5, -2.0, 0.0, 2.0, 3.5]
	var K := [0.0, 0.75, 1.0, 0.75, 0.0]
	for i in 41:
		var x := -50.0 + i * 2.5
		var x1 := x + 2.5
		for j in 4:
			var p := [Vector3(x, 0, river_z(x) + W[j]), Vector3(x1, 0, river_z(x1) + W[j]), Vector3(x1, 0, river_z(x1) + W[j + 1]), Vector3(x, 0, river_z(x) + W[j + 1])]
			var c := [K[j], K[j], K[j + 1], K[j + 1]]
			for k in [0, 1, 2, 0, 2, 3]:
				st.set_normal(Vector3.UP)
				st.set_color(Color(c[k], 0, 0))
				st.add_vertex(p[k])
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = Cave.water_mat(0.0)
	m.position.y = WATER
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	# 東側瀑布：順著岩壁的傾斜貼上去
	var fz := river_z(-46.5)
	var up := Vector3(-2.0, 10.8, 0).normalized()
	for i in 3:
		var w := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(4.6 - i * 1.1, 11.4)
		w.mesh = qm
		w.material_override = Cave._fall_mat(0.95 + i * 0.3, false)
		var xa := Vector3(0, 0, -1)
		w.transform = Transform3D(Basis(xa, up, xa.cross(up)), Vector3(-44.75 + i * 0.28, WATER + 5.4, fz + (i - 1) * 0.35))
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(w)
	add_child(Cave.make_pool(Vector2(-41.6, river_z(-41.6)), 4.6, WATER + 0.02, 0.0))
	# 木橋與橋頭
	_solid("bridge", BR.x, BR.y, atan2(BR_D.x, BR_D.y), false, 0.0, 0.12)
	for s in [-1.0, 1.0]:
		var o: Vector2 = Vector2(BR_D.y, -BR_D.x) * s * 1.42
		for u in 9:
			var q: Vector2 = BR + BR_D * (u - 4) * 1.02 + o
			add_col(q.x, q.y, 0.16, "log", 2.8)

var _halos: Array = []

## 一次畫完所有光暈。l 的每一筆：[位置, 大小, 顏色]
static func halos(l: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 2.0
	mm.mesh = q
	mm.instance_count = l.size()
	for i in l.size():
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * l[i][1]), l[i][0]))
		mm.set_instance_color(i, l[i][2])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/halo.gdshader")
	m.render_priority = 1
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

func _torch(x: float, z: float) -> void:
	_solid("torch", x, z)
	_halos.append([Vector3(x, terrain(x, z) + 2.3, z), 1.1, Color(1.0, 0.55, 0.20)])

func _fire(p: Vector2) -> void:
	_halos.append([Vector3(p.x, terrain(p.x, p.y) + 0.6, p.y), 1.9, Color(1.0, 0.52, 0.18)])
	_solid("campfire", p.x, p.y)
	add_col(p.x, p.y, 0.55, "log", 0.6)

func _build_house() -> void:
	_solid("house", house.x, house.y, 0.0, true)
	for i in [-1.0, 0.0, 1.0]:
		for j in [-1.0, -0.33, 0.33, 1.0]:
			add_col(house.x + i * 1.75, house.y + j * 2.35, 1.0, "rock", 6.0)
	for q in [[-4.0, 3.6, "crate"], [-3.3, 4.3, "crate"], [-3.8, -3.9, "crate"], [-3.6, 2.7, "barrel"], [-4.5, -3.2, "barrel"]]:
		_solid(q[2], house.x + q[0], house.y + q[1], q[0] * 3.0)
		add_col(house.x + q[0], house.y + q[1], 0.5, "log", 0.85)
	for q in [[-3.7, -2.4], [-3.7, 1.0]]:
		_torch(house.x + q[0], house.y + q[1])
	_fire(camp)
	_solid("bench", camp.x - 1.7, camp.y + 0.3, 1.4)
	_solid("bench", camp.x + 0.5, camp.y + 1.8, 0.2)
	add_col(camp.x - 1.7, camp.y + 0.3, 0.45, "log", 0.55)
	add_col(camp.x + 0.5, camp.y + 1.8, 0.45, "log", 0.55)
	var sz := -11.5
	_solid("signpost", path_x(sz) + 2.3, sz, 0.35)
	for z in range(-15, -8, 5):      # 小徑另一側的圍欄，每三節留一個開口
		if (z / 5) % 3 != 0:
			var x := path_x(z) - 3.4
			if Vector2(x, z).distance_to(camp) < 3.4:
				continue
			_solid("fence", x, z, atan2(path_x(z + 1.2) - path_x(z - 1.2), 2.4))
			for u in [-1.0, 0.0, 1.0]:
				add_col(x, z + u, 0.25, "log", 1.0)

## 北側岩壁：藤蔓牆、高台、礦坑口
func _build_north() -> void:
	_solid("ivywall", PX, PZ + 0.32, 0.0, false, -0.1, terrain(PX, PZ - 1.0))
	_solid("portal", PORTAL.x, PORTAL.y + 0.9)
	for s in [-1.0, 1.0]:
		_torch(PORTAL.x + s * 3.2, PORTAL.y - 0.9)
		add_col(PORTAL.x + s * 2.6, PORTAL.y + 0.9, 0.7, "rock", 6.0)
	for i in 4:
		_solid("rail", PORTAL.x, PORTAL.y - 0.4 - i * 1.5, 0.0, false, 0.02)
	_solid("cart", PORTAL.x - 2.9, PORTAL.y - 4.2, 0.7)
	add_col(PORTAL.x - 2.9, PORTAL.y - 4.2, 0.9, "log", 1.1)
	for q in [[-5.4, -2.2, "crate"], [-6.2, -3.0, "barrel"], [5.8, -1.6, "crate"], [6.4, -2.6, "crate"]]:
		_solid(q[2], PORTAL.x + q[0], PORTAL.y + q[1], q[0])
		add_col(PORTAL.x + q[0], PORTAL.y + q[1], 0.5, "log", 0.85)
	_fire(CAMP2)
	_solid("bench", CAMP2.x + 1.7, CAMP2.y + 0.2, 1.5)
	add_col(CAMP2.x + 1.7, CAMP2.y + 0.2, 0.45, "log", 0.55)

func _build_far() -> void:
	# 遠山：兩圈鋸齒山脊，靠霧拉開層次
	for ring in [[120.0, 34.0, 11.0, 0.0], [190.0, 74.0, 7.0, 2.0]]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 96
		var p := func(i: int, k: int) -> Vector3:
			var a := TAU * (i % n) / n
			var h: float = ring[1] * (0.45 + 0.30 * sin(a * 3.0 + ring[3]) + 0.16 * sin(a * ring[2] + 1.0) + 0.14 * sin(a * 23.0 + ring[3]) + 0.07 * sin(a * 41.0))
			var rr: float = ring[0] + [0.0, 16.0, 30.0][k] + 7.0 * sin(a * 17.0 + k * 2.0)
			return Vector3(sin(a) * rr, [-4.0, h * 0.55, maxf(6.0, h)][k], cos(a) * rr)
		for i in n:
			for k in 2:
				var a: Vector3 = p.call(i, k)
				var b: Vector3 = p.call(i + 1, k)
				var c: Vector3 = p.call(i + 1, k + 1)
				var d: Vector3 = p.call(i, k + 1)
				for tri in [[a, d, c], [a, c, b]]:
					var nn: Vector3 = (tri[1] - tri[0]).cross(tri[2] - tri[0]).normalized()
					if nn.dot(Vector3(-tri[0].x, 40.0, -tri[0].z)) < 0.0:
						nn = -nn
					for v in tri:
						st.set_normal(nn)
						st.add_vertex(v)
		var m := MeshInstance3D.new()
		m.mesh = st.commit()
		var gm := _ground_mat()
		m.material_override = gm
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
	var sky := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 380.0
	sm.height = 760.0
	sm.radial_segments = 24
	sm.rings = 12
	sky.mesh = sm
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/sky.gdshader")
	if Look.level > 0:
		mat.set_shader_parameter("sky", Look.tex("sky"))
	mat.render_priority = 10
	sky.material_override = mat
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sky)

# ---------- 樹、石、蕨 ----------
var _inst: Dictionary = {}

func _put(kind: String, x: float, z: float, s: float, ry: float, tint: Color, fade: bool = false, sy: float = 1.0) -> void:
	if _wild and Village.inside(Vector2(x, z), 1.4) and Vector2(x, z).length() < 47.0:
		return
	var c := CELL if kind.begins_with("spruce") else 46.0      # 小東西用大格子，減少繪製次數
	var k := "%s|%d|%d" % [kind, floori((x + 96.0) / c) if c == CELL else floori(x / c), floori((z + 96.0) / c) if c == CELL else floori(z / c)]
	if not _inst.has(k):
		_inst[k] = {"kind": kind, "l": [], "fade": fade}
	_inst[k].l.append([x, z, s, ry, tint, sy])

## 河道、木橋、高台不擺東西
func _keep(x: float, z: float, w: float) -> bool:
	return absf(z - river_z(x)) < w or (z > PZ - 3.5 and absf(x - PX) < 13.0) or Vector2(x, z).distance_to(BR) < 5.2

func _build_props() -> void:
	_wild = true
	var pts: Array = []
	var try_put := func(x: float, z: float, d: float) -> bool:
		for p in pts:
			if absf(p.x - x) < d and absf(p.y - z) < d and Vector2(p.x - x, p.y - z).length() < d:
				return false
		pts.append(Vector2(x, z))
		return true
	var i := 0
	while i < 4000 and pts.size() < 360:
		i += 1
		var x := _rr(-74, 74)
		var z := _rr(-74, 74)
		var r := Vector2(x, z).length()
		if r > 74.0 or (r > 44.5 and r < 56.0) or absf(x) > 74.0 or _keep(x, z, 3.4):
			continue
		var inside := r < RADIUS - 1.0
		if inside and (on_path(x, z, 2.6) or in_clear(x, z)):
			continue
		if not try_put.call(x, z, 5.0 if inside else 3.6):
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
		if on_path(x, z, 2.4) or in_clear(x, z, -1.0) or _keep(x, z, 3.0) or not try_put.call(x, z, 3.0):
			continue
		var t := _rnd()
		var g := _rr(0.88, 1.08)
		var c := Color(g, g, g)
		if t < 0.3:
			var s := _rr(0.8, 1.3)
			_put("rock2", x, z, s, _rr(0, TAU), c, false, _rr(0.8, 1.2))
			add_col(x, z, 1.55 * s, "rock", 3.0 * s)
		elif t < 0.6:
			var s := _rr(0.8, 1.4)
			_put("rock1", x, z, s, _rr(0, TAU), c)
			add_col(x, z, 0.95 * s, "rock", 1.35 * s)
		elif t < 0.75:
			_put("snag", x, z, _rr(0.9, 1.3), _rr(0, TAU), c, true)
			add_col(x, z, 0.3, "tree")
		elif t < 0.88:
			_put("stump", x, z, _rr(0.9, 1.2), _rr(0, TAU), c)
			add_col(x, z, 0.36, "log", 0.6)
		else:
			var a := _rr(0, PI)
			_put("log", x, z, 1.0, a, c)
			for u in [-1.2, -0.4, 0.4, 1.2]:
				add_col(x + sin(a) * u, z + cos(a) * u, 0.42, "log")
	for n in 460:
		var x := _rr(-50, 50)
		var z := _rr(-50, 50)
		if on_path(x, z, 1.5) or _keep(x, z, 2.6) or Vector2(x, z).distance_to(camp) < 2.4:
			continue
		var t := _rnd()
		var g := _rr(0.85, 1.12)
		if t < 0.62:
			_put("fern", x, z, _rr(0.8, 1.5), _rr(0, TAU), Color(g, g * _rr(0.95, 1.05), g))
		elif t < 0.8:
			_put("rock3", x, z, _rr(0.6, 1.3), _rr(0, TAU), Color(g, g, g))
		elif not in_clear(x, z, -3.0):
			_put("bush", x, z, _rr(0.9, 1.7), _rr(0, TAU), Color(g, g, g * 0.95))
	for i2 in 46:      # 河岸的石頭
		var x := _rr(-44, 44)
		var z := river_z(x) + (1.0 if _rnd() < 0.5 else -1.0) * _rr(2.3, 3.9)
		if on_path(x, z, 2.2):
			continue
		var g := _rr(0.85, 1.05)
		_put("rock3" if _rnd() < 0.75 else "rock1", x, z, _rr(0.6, 1.5) * (1.0 if _rnd() < 0.8 else 0.8), _rr(0, TAU), Color(g, g, g * 1.04))
	_wild = false
	Village.trees(self)
	for q in [[-8.6, 44.0, "spruceB"], [7.2, 43.6, "spruceB"], [-9.0, 49.6, "spruceA"], [8.0, 50.4, "spruceA"]]:      # 高台上的樹
		_put(q[2], PX + q[0], q[1], 0.9, q[0], Color(1, 1, 1), true)
		add_col(PX + q[0], q[1], 0.3, "tree")
	var all := {}
	for k in _inst:
		var e: Dictionary = _inst[k]
		if e.kind.begins_with("spruce"):      # 近處完整枝葉、遠處面片，每棵樹各自切換；影子用簡化的樹
			_multi(e.kind, e.l, e.fade, Vector2(0, TREE_NEAR), 0.0, TREE_NEAR + 17.0, 0)
			if not all.has(e.kind):
				all[e.kind] = []
			all[e.kind].append_array(e.l)
		elif e.kind == "fern":
			_multi(e.kind, e.l, false, Vector2.ZERO, 38.0, 66.0, 0)
		else:
			_multi(e.kind, e.l, e.fade or e.kind in ["rock1", "rock2"], Vector2.ZERO, 0.0, 0.0, 1)
	for k in all:
		_multi(k + "_far", all[k], false, Vector2(TREE_NEAR, 0), 0.0, 0.0, 0)
		_multi(k + "_sh", all[k].filter(func(q): return Vector2(q[0], q[1]).length() < 62.0), false, Vector2.ZERO, 0.0, 0.0, 2)
	_inst.clear()

## shadow：0 不投影、1 投影、2 只投影不顯示
func _multi(kind: String, l: Array, fade: bool, lod: Vector2, shrink: float, far: float, shadow: int) -> void:
	var c := Vector3.ZERO
	for q in l:
		c += Vector3(q[0], 0, q[1]) / l.size()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = ModelLib.env(kind, fade, false, lod, shrink)
	mm.instance_count = l.size()
	for n in l.size():
		var q: Array = l[n]
		var b := Basis(Vector3.UP, q[3]) * Basis.from_scale(Vector3(q[2], q[2] * q[5], q[2]))
		mm.set_instance_transform(n, Transform3D(b, Vector3(q[0], height(q[0], q[1]) - 0.06, q[1]) - c))
		mm.set_instance_color(n, q[4])
	var a := MultiMeshInstance3D.new()
	a.multimesh = mm
	a.position = c
	a.visibility_range_end = far
	a.cast_shadow = [GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, GeometryInstance3D.SHADOW_CASTING_SETTING_ON, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY][shadow]
	add_child(a)

# ---------- 草 ----------
func _build_grass() -> void:
	var nz := FastNoiseLite.new()
	nz.seed = 3
	nz.frequency = 0.09
	var cells := {}
	for n in 9000:
		var x := _rr(-47, 47)
		var z := _rr(-47, 47)
		if on_path(x, z, 1.5) or x * x + z * z > 2100.0 or (absf(x - house.x) < 3.0 and absf(z - house.y) < 3.6) or absf(z - river_z(x)) < 2.4 or (z > PZ - 0.6 and absf(x - PX) < 11.5) or Vector2(x, z).distance_to(camp) < 1.6:
			continue
		if z < -16.0 and Village.inside(Vector2(x, z), 0.6) and Village.bare(x, z):
			continue
		var v := nz.get_noise_2d(x, z)
		if v < -0.12 and _rnd() < 0.8:      # 成叢生長，留出空地
			continue
		var kind := "tuft" if v < 0.22 and absf(z - river_z(x)) > 4.2 else "tuft2"
		if _rnd() < 0.07:
			kind = "flower"
		var k := "%s|%d|%d" % [kind, floori((x + 96.0) / 24.0), floori((z + 96.0) / 24.0)]
		if not cells.has(k):
			cells[k] = {"kind": kind, "l": []}
		var g := _rr(0.82, 1.15)
		cells[k].l.append([x, z, _rr(0.75, 1.3), _rr(0, TAU), Color(g, g, g), _rr(0.8, 1.2)])
	for k in cells:
		_multi(cells[k].kind, cells[k].l, false, Vector2.ZERO, 35.0, 48.0, 0)
