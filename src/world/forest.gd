class_name Forest
extends Land
## 獵場：獵場村、針葉林與北側高台。地形是公式算的，開場一次全部建好。擺放用固定種子，所有玩家看到的地圖相同。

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
var clearings: Array = []
var _seed := 7
var _wild := false               ## 正在用亂數撒樹石：村莊範圍內跳過
var _climbs: Array = []

static func river_z(x: float) -> float:
	return 2.0 + 5.0 * sin(x * 0.07) + 1.6 * sin(x * 0.19 + 1.0)

## 地形的公式（不含木橋）
static func shape(x: float, z: float) -> float:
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

func _terrain(x: float, z: float) -> float:
	return shape(x, z)

func _height(x: float, z: float) -> float:
	var h := shape(x, z)
	var dx := x - BR.x
	var dz := z - BR.y
	if absf(dz) < 5.5 and absf(dx) < 4.5:
		var s := dx * BR_D.x + dz * BR_D.y
		if absf(s) < 4.5 and absf(dx * BR_D.y - dz * BR_D.x) < 1.45:
			h = maxf(h, 0.12 + 0.52 * (1.0 - s * s / 20.25))
	return h

static func path_x(z: float) -> float:
	return 6.0 * sin(z * 0.08) + 3.0 * sin(z * 0.031 + 2.0)

func _water(_x: float, _z: float) -> float:
	return WATER

func _safe(p: Vector2, m: float) -> bool:
	return Village.inside(p, m)

func _bound(p: Vector2) -> Vector2:
	return p.normalized() * 60.0 if p.length() > 60.0 else p

func _walls() -> Array:
	if _climbs.is_empty():
		_climbs = [Land.wall(Vector2(PX, PZ - 0.12), Vector2(0, -1), 4.3), Land.wall(Cave.WALL.c, Cave.WALL.n, Cave.WALL.w)]
	return _climbs

func floor_at(p: Vector2) -> String:
	var t := shape(p.x, p.y)
	if _height(p.x, p.y) > t + 0.05:
		return "step_wood"
	if t < WATER - 0.05:
		return "step_water"
	if t > 5.0:
		return "step_stone"
	return "step_dirt" if absf(p.x - path_x(p.y)) < 1.3 else "step_grass"

func place(p: Vector2, was: String) -> String:
	return "獵場村" if Village.inside(p, 0.8 if was == "獵場村" else -0.8) else "針葉林獵場"

func foes() -> Array:
	return [["boar", path_x(-7.0) + 3.5, -6.5], ["boar", path_x(14.0) + 9.0, 14.0], ["boar", path_x(14.0) + 5.0, 19.0],
		["wolf", path_x(30.0) - 5.0, 28.0], ["wolf", path_x(30.0) - 2.0, 32.0], ["wolf", path_x(30.0) - 6.5, 32.5], ["boar", -24.0, -4.0]]

func fires() -> Array:
	return [["camp1", camp, 3.0, 0.2], ["camp2", CAMP2, 3.6, 0.0]]

func hearths(p: Vector2) -> Array:
	return smokes if p.y < 0.0 else []

func splash_at(p: Vector2) -> float:
	return maxf(clampf(1.0 - absf(p.y - river_z(p.x)) / 15.0, 0.0, 1.0) * 0.45, clampf(1.0 - p.distance_to(Vector2(-44, 1)) / 34.0, 0.0, 1.0))

## 要去的地方在河對岸而且橋不遠，就先走到橋頭、過橋，不要跳進河裡。橋太遠就直接涉水
func route(from: Vector2, y: float, to: Vector2) -> Vector2:
	var b := to.y - river_z(to.x)
	if absf(b) < 3.2:      # 對方就在河裡
		return to
	var far := 1.0 if b > 0.0 else -1.0
	var here := from - BR
	var s := here.dot(BR_D) * far      # 沿著橋走了多遠，正的是快到對岸
	if absf(s) < 4.6 and absf(here.x * BR_D.y - here.y * BR_D.x) < 1.45 and y > -0.1:      # 已經在橋上
		return to if s > 3.0 else BR + BR_D * 5.6 * far
	var a := (from.y - river_z(from.x)) * far
	if a > -3.2 or minf(here.length(), to.distance_to(BR)) > 16.0:      # 同一岸、已經在河裡、或橋太遠
		return to
	var foot := BR - BR_D * 5.2 * far
	return foot if from.distance_to(foot) > 0.9 else BR + BR_D * 5.6 * far

func _rnd() -> float:
	_seed = (_seed * 16807) % 2147483647
	return _seed / 2147483647.0

func _rr(a: float, b: float) -> float:
	return a + (b - a) * _rnd()

func _init() -> void:
	id = "hunt"
	start = Vector2(path_x(-36.0), -36.0)
	camp = Vector2(2.2, -30.8)
	board = Village.BOARD
	counter = Village.COUNTER
	house = HOUSE
	turn_name = "獵場守望屋"
	dock = Vector2(5.6, -38.6)      # 驛車停在村口旁邊的空地
	chart = "res://assets/maps/hunt.webp"
	chart_at = Rect2(-66.0, -66.0, 132.0, 132.0)
	places = {"camp1": ["獵場村", camp, 0.0], "camp2": ["溪北營火", CAMP2, 0.0]}
	portal = PORTAL
	portal_out = Vector2(PX, 48.6)
	portal_name = "北側高台"
	folk = Village.FOLK
	mists = [Vector3(-43.4, WATER, 1.0)]
	Land.cur = self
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
	_sun()
	for i in 3:
		smokes.append(Village.chimney(i))

# ---------- 碰撞 ----------
func add_col(x: float, z: float, r: float, kind: String, h: float = -1.0) -> Dictionary:
	return {} if _wild and Village.inside(Vector2(x, z), 1.4) and Vector2(x, z).length() < 47.0 else super(x, z, r, kind, h)

func add_forage(kind: String, x: float, z: float) -> void:
	if not (_wild and Village.inside(Vector2(x, z), 1.4) and Vector2(x, z).length() < 47.0):
		super(kind, x, z)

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
			st.set_normal(Vector3(shape(x - e, z) - shape(x + e, z), 2.0 * e, shape(x, z - e) - shape(x, z + e)).normalized())
			st.add_vertex(Vector3(x, shape(x, z), z))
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
	gm.shader = SceneLook.shader("ground")
	for k in ["grass", "dirt", "rock"] + (["litter"] if SceneLook.oil() else []):
		gm.set_shader_parameter(k + "_tex", ModelLib.tex(k))
	gm.set_shader_parameter("noise_n", ModelLib.tex("noise"))
	gm.set_shader_parameter("noise_l", ModelLib.tex("noise"))
	gm.render_priority = 5      # 最後畫地形與天空，被擋住的像素就不用算
	return gm

# ---------- 建築與遠景 ----------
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
	_solid("ivywall", PX, PZ + 0.32, 0.0, false, -0.1, shape(PX, PZ - 1.0))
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
	_sky(380.0)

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
			add_forage("snag", x, z)
			add_col(x, z, 0.3, "tree")
		elif t < 0.88:
			_put("stump", x, z, _rr(0.9, 1.2), _rr(0, TAU), c)
			add_forage("stump", x, z)
			add_col(x, z, 0.36, "log", 0.6)
		else:
			var a := _rr(0, PI)
			_put("log", x, z, 1.0, a, c)
			add_forage("log", x, z)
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
