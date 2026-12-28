class_name Isle
extends Land
## 大張的戶外地圖：走到哪載到哪。地形、水面、草木的擺放都在 assets/data 的資料檔，由 tools/map 的腳本產生。
## 地形不建網格：一組由密到疏的方格跟著人走，高度由著色器查圖（land.gdshaderinc）。
## 近處的樹、石、蕨一小區一小區擺；遠處的樹每棵一片，一次擺完。碰撞另外算，沒畫出來的地方也查得到（連線時房主要用）。

const KINDS := ["spruceA", "spruceB", "spruceC", "maple", "bamboo", "rock1", "rock2", "rock3", "fern", "bush", "snag", "stump", "log"]      ## 順序和資料檔相同
const TREES := 5                 ## 前五種是樹
const TREE_NEAR := 40.0          ## 這個距離內是完整的樹，外面換成一片
const NEAR := {"tree": 41.0, "low": 40.0, "rock": 96.0}      ## 多近才擺出來
const SNAP := 32.0
const GRASS := 24.0              ## 草一塊幾公尺；5 × 5 塊跟著人走

var info := {}
var _n := 0
var _cell := 2.0
var _half := 0.0
var _tile := 32.0
var _h: PackedFloat32Array
var _w: PackedFloat32Array
var _face: PackedByteArray
var _form: PackedByteArray
var _buf: PackedFloat32Array
var _runs := {}                  ## 區 -> [[種類, 從第幾棵, 幾棵]]
var _solid_at := {}              ## 哪些區的碰撞算好了
var _last_tile := Vector2i(99999, 0)
var _shown := {}                 ## 區 -> {"tree": [節點], "low": [...], "rock": [...]}
var _todo: Array = []
var _eye := Vector2.INF
var _ground: Node3D
var _sea: MeshInstance3D
var _dome: MeshInstance3D
var _grass: Array = []
var _maps := {}                  ## 給著色器的三張圖
var _bridges: Array = []         ## [中心, 橋面高度, 走向]
var _brooks: PackedVector2Array
var _decks: Array = []           ## 平台與碼頭：[中心, 走向, 一半多長, 一半多寬, 高度]
var _deck_at := {}               ## 32 公尺一格 -> 哪幾個平台
var _fires: Array = []
var _posts: Array = []
var _havens: Array = []          ## 每個聚落醒來的地方
var _way: Array = [Vector2.INF, Vector2.INF, Vector2.INF]      ## 上次的指引：[從哪裡, 去哪裡, 先走到哪裡]
var _net: AStar2D                ## 全部的路連成一張網，給指引用

func _init(map: String) -> void:
	id = map
	Land.cur = self
	reach = 1000.0
	solid_cell = 96.0
	info = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/%s.json" % map))
	_load("res://assets/data/%s.bin" % map)
	for q in info.places:
		places[q[0]] = [q[1], Vector2(q[2], q[3]), float(q[4])]
	for q in info.bridges:
		_bridges.append([Vector2(q[0], q[1]), float(q[2]), Vector2(q[3], q[4])])
	foggy = true
	chart = "res://assets/maps/%s.webp" % map
	chart_at = Rect2(-521.0, -521.0, 1042.0, 1042.0)
	turn_name = "公告欄"
	for q in info.fires:
		_fires.append([q[0], Vector2(q[1], q[2]), 3.2, float(q[3])])
	marks = false
	for q in info.posts:
		_posts.append([q[0], Vector2(q[1], q[2]), float(q[3])])
	camp = _fires[0][1]
	dock = spot("boat", Vector2.ZERO)
	start = places.home[1] + Vector2(-1.0, -5.0)
	for q in info.folk:
		folk.append([q[0], Vector2(q[1], q[2]), float(q[3]), q[4], [q[5]], Vector2(q[6][0], q[6][1]) if q[6] else null, float(q[7])])
	_build_ground()
	_build_water()
	_build_far()
	_build_grass()
	_build_places()
	solid_far = 260.0
	_flush_solids()
	if not _halos.is_empty():
		add_child(halos(_halos))
	_dome = _sky(900.0)
	_sun()

# ---------- 資料 ----------
func _load(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	var tag := f.get_buffer(4).get_string_from_ascii()      # 不能寫在 assert 裡：正式版不會執行 assert，就少讀四個位元組
	assert(tag == "LND1")
	_n = f.get_32()
	_cell = f.get_32()
	_half = f.get_32()
	_tile = f.get_32()
	f.get_32()
	var part := func() -> PackedByteArray:
		var raw := f.get_32()
		return f.get_buffer(f.get_32()).decompress(raw, FileAccess.COMPRESSION_DEFLATE)
	var hb: PackedByteArray = part.call()
	_h = hb.to_float32_array()
	_w = part.call().to_float32_array()
	_face = part.call()
	_form = part.call()
	_buf = part.call().to_float32_array()
	var r: PackedInt32Array = part.call().to_int32_array()
	for i in range(0, r.size(), 5):
		var k := Vector2i(r[i], r[i + 1])
		if not _runs.has(k):
			_runs[k] = []
		_runs[k].append([r[i + 2], r[i + 3], r[i + 4]])
	_maps = {"h_tex": ImageTexture.create_from_image(Image.create_from_data(_n, _n, false, Image.FORMAT_RF, hb)),
		"face_tex": ImageTexture.create_from_image(Image.create_from_data(_n, _n, false, Image.FORMAT_RGBA8, _face)),
		"form_tex": ImageTexture.create_from_image(Image.create_from_data(_n, _n, false, Image.FORMAT_RGBA8, _form)),
		"grid": Vector3(_n, _cell, _half)}

func _mat(shader: Shader, tex: Array) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	for k in _maps:
		m.set_shader_parameter(k, _maps[k])
	for t in tex:
		m.set_shader_parameter(t[0], ModelLib.tex(t[1]))
	return m

# ---------- 查詢 ----------
func _terrain(x: float, z: float) -> float:
	var u := clampf((x + _half) / _cell, 0.0, _n - 1.001)
	var v := clampf((z + _half) / _cell, 0.0, _n - 1.001)
	var i := int(u)
	var j := int(v)
	u -= i
	v -= j
	var k := i * _n + j
	var b := _h[k + _n]
	var c := _h[k + 1]
	if u + v < 1.0:
		var a := _h[k]
		return a + (b - a) * u + (c - a) * v
	var d := _h[k + _n + 1]
	return d + (c - d) * (1.0 - u) + (b - d) * (1.0 - v)

## 建築的牆擋人：[一半多寬（x）, 一半多深（z）, 多高]，門口朝 -z
const BOX := {"minka": [4.7, 3.5, 5.0], "minka0": [4.7, 3.5, 5.0], "machiya": [4.3, 3.7, 5.0], "shop": [4.3, 3.7, 5.0], "inn": [5.7, 4.7, 7.0], "tenshu": [10.4, 9.0, 24.0], "yagura": [3.7, 3.1, 5.5], "todai": [2.3, 2.3, 9.0], "hokora": [2.0, 1.9, 4.0], "well": [0.7, 0.7, 1.2], "stall": [1.5, 1.0, 2.4],
	"crate": [0.4, 0.4, 0.85], "barrel": [0.3, 0.3, 0.9], "sacks": [0.6, 0.4, 0.6], "toro": [0.25, 0.25, 1.9], "bench": [0.9, 0.25, 0.5], "woodpile": [1.1, 0.4, 1.0], "cart": [0.9, 0.7, 1.0], "boat": [1.3, 4.0, 2.2],
	"yatai": [1.4, 0.75, 2.4], "yatai2": [1.4, 0.75, 2.4], "parasol": [0.15, 0.15, 2.2], "hasa": [2.4, 0.5, 2.0], "fishrack": [1.7, 0.55, 1.9], "net": [2.0, 0.2, 1.8], "taru": [0.95, 0.35, 1.2], "tub": [0.45, 0.45, 0.6], "jizo": [0.35, 0.3, 1.2],
	"takegaki": [1.2, 0.15, 1.1], "scarecrow": [0.2, 0.2, 1.8], "chochin": [0.12, 0.12, 2.6], "nobori": [0.12, 0.12, 3.5], "nobori2": [0.12, 0.12, 3.5], "garden": [1.8, 1.5, 0.5], "chozuya": [1.1, 0.6, 0.9],
	"hide": [1.0, 0.15, 1.9], "saltpile": [0.8, 0.8, 0.8], "kiln": [1.6, 1.1, 0.95], "beelog": [1.1, 0.35, 1.0], "makiwara": [0.25, 0.25, 1.7], "katana": [0.65, 0.2, 1.0], "wreck": [3.3, 7.2, 4.0], "cairn": [0.5, 0.5, 1.0], "signpost": [0.12, 0.12, 1.8], "board": [1.1, 0.25, 2.0], "eki": [2.4, 0.9, 1.3]}
const GRAND := ["tenshu", "yagura", "honmaru", "mon", "todai"]      ## 遠遠就看得到的
const DECK := Vector2(5.4, 1.5)      ## 橋一半多長、多寬

func _height(x: float, z: float) -> float:
	var h := _terrain(x, z)
	for b in _bridges:
		var d := Vector2(x, z) - b[0] as Vector2
		if absf(d.x) + absf(d.y) < 8.0:
			var s: float = d.dot(b[2])
			if absf(s) < DECK.x and absf(d.cross(b[2])) < DECK.y:
				h = maxf(h, b[1] + 0.34 * (1.0 - s * s / (DECK.x * DECK.x)))
	for q in _deck_at.get(Vector2i(floori(x / 32.0), floori(z / 32.0)), []):
		var d := Vector2(x, z) - q[0] as Vector2
		if absf(d.dot(q[1])) < q[2] and absf(d.cross(q[1])) < q[3]:
			h = maxf(h, q[4])
	return h

func _at(x: float, z: float) -> int:
	return clampi(roundi((x + _half) / _cell), 0, _n - 1) * _n + clampi(roundi((z + _half) / _cell), 0, _n - 1)

func _pix(x: float, z: float) -> int:
	return (clampi(roundi((z + _half) / _cell), 0, _n - 1) * _n + clampi(roundi((x + _half) / _cell), 0, _n - 1)) * 4

func _water(x: float, z: float) -> float:
	var w := _w[_at(x, z)]
	return w if w > -900.0 else DRY

func deep(x: float, z: float) -> bool:
	return _terrain(x, z) < -1.05 and _height(x, z) < 0.0

## 離海岸幾公尺，正的是陸地（-48～16，超過就停在兩端）
func shore(p: Vector2) -> float:
	return _form[_pix(p.x, p.y) + 2] / 255.0 * 64.0 - 48.0

func _safe(p: Vector2, m: float) -> bool:
	return p.distance_to(places.home[1]) < 52.0 + m or p.distance_to(places.port[1]) < 40.0 + m or p.distance_to(places.castle[1]) < 40.0 + m

func on_path(x: float, z: float, w: float) -> bool:
	return _face[_pix(x, z)] / 255.0 * 6.4 - 4.0 > -w

func floor_at(p: Vector2) -> String:
	if _height(p.x, p.y) > _terrain(p.x, p.y) + 0.05:
		return "step_wood"
	if _terrain(p.x, p.y) < _water(p.x, p.y) - 0.05:
		return "step_water"
	var k := _pix(p.x, p.y)
	if Vector2(_form[k] - 127.5, _form[k + 1] - 127.5).length() > 88.0:
		return "step_stone"
	return "step_dirt" if _face[k] > 160 or _face[k + 1] > 128 else "step_grass"

func place(p: Vector2, was: String) -> String:
	var best := ""
	var bd := 1.0
	for k in places:
		var q: Array = places[k]
		var d: float = p.distance_to(q[1]) / (q[2] + (6.0 if was == q[0] else 0.0))
		if d < bd:
			bd = d
			best = q[0]
	return best

## 傳送到這個地點時站在哪裡：路上、離中心一小段，面向中心
func arrive(k: String) -> Vector2:
	var c: Vector2 = places[k][1]
	var best := c
	var bd := 1e9
	for i in 24:
		for r in [9.0, 14.0, 20.0, 27.0]:
			var p: Vector2 = c + Vector2.from_angle(i * TAU / 24.0) * r
			var bad: float = 0.0 if on_path(p.x, p.y, 0.2) else 40.0
			bad += absf(r - 14.0) + absf(_terrain(p.x, p.y) - _terrain(c.x, c.y)) * 2.0 + (500.0 if _terrain(p.x, p.y) < 0.4 or p.y > c.y + 4.0 else 0.0)
			if bad < bd:
				bd = bad
				best = p
	return best

func foes() -> Array:
	return info.foes

func fires() -> Array:
	return _fires

func posts() -> Array:
	return _posts

func spot(kind: String, p: Vector2) -> Vector2:
	if kind == "turn":      # 看公告欄的地方就能交付
		kind = "board"
	var best := Vector2.INF
	for q in info.spots:
		var at := Vector2(q[1], q[2])
		if q[0] == kind and at.distance_squared_to(p) < best.distance_squared_to(p):
			best = at
	return best

func haven(p: Vector2) -> Vector2:
	if _havens.is_empty():
		_havens = [start, arrive("castle"), arrive("port")]
	var best: Vector2 = _havens[0]
	for q in _havens:
		if p.distance_squared_to(q) < p.distance_squared_to(best):
			best = q
	return best

func mark_at(p: Vector2) -> Vector3:
	return Vector3(p.x, _height(p.x, p.y) + 2.0, p.y)

## 沿著路走：先到最近的路，再往目的地走大約四十公尺外的那一點
func guide(from: Vector2, to: Vector2) -> Vector2:
	if from.distance_to(to) < 45.0:
		return to
	if from.distance_to(_way[0]) < 2.0 and to.distance_to(_way[1]) < 2.0:      # 每一格都會問，走了一段才重算
		return _way[2]
	_way = [from, to, _next_way(from, to)]
	return _way[2]

func _next_way(from: Vector2, to: Vector2) -> Vector2:
	if _net == null:
		_net = AStar2D.new()
		for r in info.roads:
			var last := -1
			for q in r:
				var at := Vector2(q[0], q[1])
				var near := _net.get_closest_point(at) if _net.get_point_count() > 0 else -1
				var k := near if near >= 0 and _net.get_point_position(near).distance_to(at) < 4.5 else _net.get_available_point_id()
				if k != near:
					_net.add_point(k, at)
				if last >= 0 and last != k:
					_net.connect_points(last, k)
				last = k
	var a := _net.get_closest_point(from)
	var b := _net.get_closest_point(to)
	if from.distance_to(_net.get_point_position(a)) > 40.0:      # 人不在路邊：先走到路上
		return _net.get_point_position(a) if from.distance_to(to) > 90.0 else to
	for q in _net.get_point_path(a, b):
		if q.distance_to(from) > 40.0:
			return q
	return to

func splash_at(p: Vector2) -> float:
	var s := clampf(1.0 - maxf(0.0, shore(p)) / 16.0, 0.0, 1.0) * 0.5
	s = maxf(s, clampf(1.0 - p.distance_to(Vector2(info.fall[0], info.fall[1])) / 75.0, 0.0, 1.0))
	for q in _brooks:
		s = maxf(s, 0.42 * (1.0 - p.distance_to(q) / 16.0))
	return s

# ---------- 碰撞 ----------
func _ready_cols(p: Vector2) -> void:
	var t := Vector2i(floori((p.x + _half) / _tile), floori((p.y + _half) / _tile))
	if t == _last_tile:
		return
	_last_tile = t
	for i in range(t.x - 1, t.x + 2):
		for j in range(t.y - 1, t.y + 2):
			_cols_of(Vector2i(i, j))

func _cols_of(t: Vector2i) -> void:
	if _solid_at.has(t):
		return
	_solid_at[t] = true
	for r in _runs.get(t, []):
		var kd: String = KINDS[r[0]]
		if kd in ["rock3", "fern", "bush"]:
			continue
		for n in range(r[1], r[1] + r[2]):
			var o := n * 16
			var x := _buf[o + 3]
			var z := _buf[o + 11]
			var s := Vector2(_buf[o], _buf[o + 2]).length()
			if Forage.GIVES.has(kd):
				add_forage(kd, x, z)
			match kd:
				"rock1":
					add_col(x, z, 0.95 * s, "rock", 1.35 * s)
				"rock2":
					add_col(x, z, 1.55 * s, "rock", 3.0 * _buf[o + 5])
				"bamboo":
					add_col(x, z, 0.55 * s, "tree")
				"stump":
					add_col(x, z, 0.36, "log", 0.6)
				"log":
					var a := Vector2(_buf[o + 2], _buf[o]).normalized()
					for u in [-1.2, -0.4, 0.4, 1.2]:
						add_col(x + a.x * u, z + a.y * u, 0.42, "log")
				_:
					add_col(x, z, 0.3 * s, "tree")

func _bound(p: Vector2) -> Vector2:
	var m := _half - 6.0
	return Vector2(clampf(p.x, -m, m), clampf(p.y, -m, m))

# ---------- 地形與海 ----------
## 一塊方格：n × n 格、每格 c 公尺，四周往下垂一圈裙邊
func _patch(n: int, c: float) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for j in n + 3:
		for i in n + 3:
			var edge := i == 0 or j == 0 or i == n + 2 or j == n + 2
			v.append(Vector3(clampi(i - 1, 0, n) * c, 0, clampi(j - 1, 0, n) * c))
			uv.append(Vector2(c * 1.6 if edge else 0.0, 0))
	for j in n + 2:
		for i in n + 2:
			var a := j * (n + 3) + i
			ix.append_array([a, a + 1, a + n + 3, a + 1, a + n + 4, a + n + 3])      # 對角線和 _terrain 相同
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

func _build_ground() -> void:
	_ground = Node3D.new()
	add_child(_ground)
	var mat := _mat(SceneLook.shader("isle"), [["grass_tex", "grass"], ["dirt_tex", "dirt"], ["rock_tex", "rock"], ["noise_n", "noise"], ["noise_l", "noise"]] + ([["litter_tex", "litter"]] if SceneLook.oil() else []))
	mat.render_priority = 5      # 最後畫，被擋住的像素就不用算
	for l in 5:      # 每往外一圈，格子大一倍；中間挖空，留給裡面那圈
		var c := 2.0 * (1 << l)
		var w := 16.0 * c
		var mesh := _patch(16, c)
		mesh.custom_aabb = AABB(Vector3(0, -10, 0), Vector3(w, 135, w))
		for i in range(-2, 2):
			for j in range(-2, 2):
				if l > 0 and i in [-1, 0] and j in [-1, 0]:
					continue
				var m := MeshInstance3D.new()
				m.mesh = mesh
				m.material_override = mat
				m.position = Vector3(i * w, 0, j * w)
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_ground.add_child(m)

func _build_water() -> void:
	_sea = MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(1900, 1900)
	q.subdivide_width = 7
	q.subdivide_depth = 7
	_sea.mesh = q
	_sea.material_override = _mat(preload("res://shaders/sea.gdshader"), [["tex", "water"], ["noise_l", "noise"]])
	_sea.material_override.render_priority = 4
	_sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sea)
	var W := [-4.6, -2.6, 0.0, 2.6, 4.6]
	var K := [0.0, 0.75, 1.0, 0.75, 0.0]
	var wm := Cave.water_mat(0.0)
	for s in info.streams:
		for from in range(0, s.size() - 1, 30):      # 約九十公尺一段，看不見的就不畫
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for i in range(from, mini(from + 30, s.size() - 1)):
				var a: Array = s[i]
				var b: Array = s[i + 1]
				if a[2] - b[2] > 6.0:      # 瀑布另外做
					_fall(Vector3(a[0], a[2], a[1]), Vector3(b[0], b[2], b[1]))
					continue
				var na := _side(s, i)
				var nb := _side(s, i + 1)
				for j in 4:
					var p := [Vector3(a[0] + na.x * W[j], a[2], a[1] + na.y * W[j]), Vector3(b[0] + nb.x * W[j], b[2], b[1] + nb.y * W[j]), Vector3(b[0] + nb.x * W[j + 1], b[2], b[1] + nb.y * W[j + 1]), Vector3(a[0] + na.x * W[j + 1], a[2], a[1] + na.y * W[j + 1])]
					var c := [K[j], K[j], K[j + 1], K[j + 1]]
					for k in [0, 1, 2, 0, 2, 3]:
						st.set_normal(Vector3.UP)
						st.set_color(Color(c[k], 0, 0))
						st.add_vertex(p[k])
			var m := MeshInstance3D.new()
			m.mesh = st.commit()
			m.material_override = wm
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
		for i in range(0, s.size(), 4):
			_brooks.append(Vector2(s[i][0], s[i][1]))

func _side(s: Array, i: int) -> Vector2:
	var a: Array = s[maxi(0, i - 1)]
	var b: Array = s[mini(s.size() - 1, i + 1)]
	return Vector2(b[1] - a[1], a[0] - b[0]).normalized()

## 瀑布：從 a 落到 b。水從崖頂往外衝一小段再直直落下，越往下越寬
func _fall(a: Vector3, b: Vector3) -> void:
	var hgt := a.y - b.y + 0.9
	var out := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	var side := Vector3(out.z, 0, -out.x)
	for l in 2:
		var half := 5.2 - l * 0.6
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var at := func(i: int, t: float) -> void:
			var u := lerpf(-half, half, i / 4.0)
			var p := a + out * (-1.2 + 4.6 * sqrt(t) + l * 0.45 + 0.5 * (1.0 - absf(u) / half)) + side * u * lerpf(0.72, 1.12, t)
			st.set_uv(Vector2(u, t * hgt))
			st.add_vertex(Vector3(p.x, a.y + 0.25 - t * hgt, p.z))
		for j in 8:
			var t0 := (j / 8.0) * (j / 8.0)
			var t1 := ((j + 1) / 8.0) * ((j + 1) / 8.0)
			for i in 4:
				for q in [[i, t0], [i + 1, t0], [i + 1, t1], [i, t0], [i + 1, t1], [i, t1]]:
					at.call(q[0], q[1])
		var m := MeshInstance3D.new()
		m.mesh = st.commit()
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/cascade.gdshader")
		mat.set_shader_parameter("wide", half)
		mat.set_shader_parameter("tall", hgt)
		mat.set_shader_parameter("layer", float(l))
		mat.set_shader_parameter("noise_l", ModelLib.tex("noise"))
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
	var foot := Vector3(a.x, b.y, a.z) + out * 3.6
	for i in 5:      # 潭邊的水霧
		_halos.append([foot + side * (i - 2) * 2.4 + Vector3(0, 1.0 + (i % 2) * 1.6, 0) + out * (i % 3), 4.6, Color(0.34, 0.39, 0.44)])
		mists.append(foot + side * (i - 2) * 1.8 + out * 0.6)

# ---------- 草木 ----------
func _mm(mesh: Mesh, data: PackedFloat32Array, shadow: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = data.size() / 16
	mm.buffer = data
	var a := MultiMeshInstance3D.new()
	a.multimesh = mm
	a.cast_shadow = shadow
	add_child(a)
	return a

## 遠處的樹：四區見方一批
func _build_far() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in [[-1, 0], [1, 0], [1, 1], [-1, 0], [1, 1], [-1, 1]]:
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2.ZERO)
		st.add_vertex(Vector3(q[0], q[1], 0))
	var quad := st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = SceneLook.shader("fartree")
	mat.set_shader_parameter("tex", ModelLib.tex("fartree_isle"))
	mat.set_shader_parameter("near", TREE_NEAR)
	var g := {}
	for t in _runs:
		var k := Vector2i(t.x / 4, t.y / 4)
		for r in _runs[t]:
			if r[0] < TREES:
				if not g.has(k):
					g[k] = [PackedFloat32Array(), AABB()]
				var from: int = g[k][0].size()
				g[k][0].append_array(_buf.slice(r[1] * 16, (r[1] + r[2]) * 16))
				for i in range(from + 15, g[k][0].size(), 16):
					g[k][0][i] = r[0] / 8.0
	for k in g:
		var m := _mm(quad, g[k][0], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		m.material_override = mat
		var w := _tile * 4.0
		m.custom_aabb = AABB(Vector3(k.x * w - _half - 4.0, 0, k.y * w - _half - 4.0), Vector3(w + 8.0, 125, w + 8.0))

## 草：每一塊的圖樣都一樣，跟著人搬來搬去；高度、哪裡不長由著色器決定
func _build_grass() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var mms := []
	for e in [["tuft", 380], ["tuft2", 210], ["flower", 26]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		var src := ModelLib.env(e[0])
		var mat: ShaderMaterial = ModelLib.env_mat(e[0], false, false, Vector2.ZERO, 39.0).duplicate()
		mat.shader = SceneLook.shader("env_land")
		for k in _maps:
			mat.set_shader_parameter(k, _maps[k])
		mm.mesh = src
		mm.instance_count = e[1]
		for i in e[1]:
			var s := r.randf_range(0.8, 1.35)
			var g := r.randf_range(0.82, 1.15)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, r.randf_range(0, TAU)) * Basis.from_scale(Vector3(s, s * r.randf_range(0.8, 1.2), s)), Vector3(r.randf_range(0, GRASS), 0, r.randf_range(0, GRASS))))
			mm.set_instance_color(i, Color(g, g, g))
		mms.append([mm, mat])
	for i in 5:
		for j in 5:
			var n := Node3D.new()
			add_child(n)
			for q in mms:
				var m := MultiMeshInstance3D.new()
				m.multimesh = q[0]
				m.material_override = q[1]
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				m.custom_aabb = AABB(Vector3(-1, 0, -1), Vector3(GRASS + 2.0, 125, GRASS + 2.0))
				n.add_child(m)
			_grass.append([n, i, j])

## 這一塊有沒有地方長草：整塊都是路、沙灘、海或鹽田就不用畫
func _grows(o: Vector2) -> bool:
	for i in 7:
		for j in 7:
			var k := _pix(o.x + i * 4.0, o.y + j * 4.0)
			if _face[k] < 118 and _face[k + 1] < 90 and _face[k + 3] < 180 and _form[k + 2] > 226:
				return true
	return false

# ---------- 跟著人走 ----------
func follow(eye: Vector3, _p: Vector2) -> void:
	var e := Vector2(eye.x, eye.z)
	_sea.position = Vector3(snappedf(e.x, 8.0), 0, snappedf(e.y, 8.0))
	_dome.position = Vector3(e.x, 0, e.y)
	_ground.position = Vector3(snappedf(e.x, SNAP), 0, snappedf(e.y, SNAP))
	var far := e.distance_to(_eye)
	if far > 1.0:
		_eye = e
		for g in _grass:      # 每一塊各自跳到離鏡頭最近的那個格子
			var c := Vector2(floorf(e.x / GRASS), floorf(e.y / GRASS)) - Vector2(2, 2)
			var o := Vector2(c.x + posmod(g[1] - int(c.x), 5), c.y + posmod(g[2] - int(c.y), 5)) * GRASS
			g[0].position = Vector3(o.x, 0, o.y)
			g[0].visible = _grows(o)
			for m in g[0].get_children():      # 裁切用的範圍貼著地面，才不會看著天空也畫草
				var y := _terrain(o.x + GRASS / 2, o.y + GRASS / 2)
				m.custom_aabb = AABB(Vector3(-1, y - 12.0, -1), Vector3(GRASS + 2.0, 26.0, GRASS + 2.0))
		_plan(e)
	var quota := 999 if far > 50.0 else 2
	while quota > 0 and not _todo.is_empty():
		var q: Array = _todo.pop_back()
		_show(q[0], q[1])
		quota -= 1

## 哪些區該擺、哪些該收。收的距離比擺的遠一點，站在交界時才不會一直重來
func _plan(e: Vector2) -> void:
	var dist := func(t: Vector2i) -> float:
		var a := Vector2(t) * _tile - Vector2(_half, _half)
		return Vector2(maxf(0.0, maxf(a.x - e.x, e.x - a.x - _tile)), maxf(0.0, maxf(a.y - e.y, e.y - a.y - _tile))).length()
	for t in _shown.keys():
		var d: float = dist.call(t)
		for g in _shown[t].keys():
			if d > NEAR[g] + 10.0:
				for m in _shown[t][g]:
					m.queue_free()
				_shown[t].erase(g)
		if _shown[t].is_empty():
			_shown.erase(t)
	_todo.clear()
	var c := Vector2i(floori((e.x + _half) / _tile), floori((e.y + _half) / _tile))
	var l := []
	for i in range(c.x - 4, c.x + 5):
		for j in range(c.y - 4, c.y + 5):
			var t := Vector2i(i, j)
			if not _runs.has(t):
				continue
			var d: float = dist.call(t)
			for g in NEAR:
				if d < NEAR[g] and not (_shown.has(t) and _shown[t].has(g)):
					l.append([d - NEAR[g], t, g])
	l.sort_custom(func(a, b): return a[0] > b[0])      # 最近的排最後，先拿出來做
	for q in l:
		_todo.append([q[1], q[2]])

func _show(t: Vector2i, g: String) -> void:
	if not _shown.has(t):
		_shown[t] = {}
	var out: Array = []
	for r in _runs[t]:
		var kd: String = KINDS[r[0]]
		var mine := "tree" if r[0] < TREES or kd == "snag" else ("low" if kd in ["fern", "bush"] else "rock")
		if mine != g:
			continue
		var data := _buf.slice(r[1] * 16, (r[1] + r[2]) * 16)
		if r[0] < TREES:
			out.append(_mm(ModelLib.env(kd, true, false, Vector2(0, TREE_NEAR)), data, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF))
			out.append(_mm(ModelLib.env(kd + "_sh"), data, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY))
		elif g == "low":
			out.append(_mm(ModelLib.env(kd, false, false, Vector2.ZERO, 38.0), data, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF))
		else:
			out.append(_mm(ModelLib.env(kd, kd in ["rock1", "rock2", "snag"]), data, GeometryInstance3D.SHADOW_CASTING_SETTING_ON))
	_shown[t][g] = out

# ---------- 建築 ----------
func _build_places() -> void:
	for b in _bridges:
		_solid("bridge", b[0].x, b[0].y, atan2(b[2].x, b[2].y), false, 0.0, b[1])
		var o := Vector2(b[2].y, -b[2].x) * 1.42
		for u in 9:
			for s in [-1.0, 1.0]:
				var q: Vector2 = b[0] + b[2] * (u - 4) * 1.02 + o * s
				add_col(q.x, q.y, 0.16, "log", b[1] - _terrain(q.x, q.y) + 0.95)
	for q in info.decks:
		var k := [Vector2(q[0], q[1]), Vector2(q[2], q[3]), float(q[4]), float(q[5]), float(q[6])]
		_decks.append(k)
		var r := maxf(k[2], k[3]) * 1.42
		for i in range(floori((q[0] - r) / 32.0), floori((q[0] + r) / 32.0) + 1):
			for j in range(floori((q[1] - r) / 32.0), floori((q[1] + r) / 32.0) + 1):
				var c := Vector2i(i, j)
				if not _deck_at.has(c):
					_deck_at[c] = []
				_deck_at[c].append(k)
	for far in [false, true]:      # 城和燈塔一直畫，民家走近才畫
		for q in info.props:
			if (q[0] in GRAND) == far:
				_prop(q[0], q[1], q[2], q[3], -99.0 if q[4] == null else q[4])
		solid_far = 0.0 if far else 260.0
		_flush_solids()
	for f in _fires:
		_fire(f[1])

func _prop(kd: String, x: float, z: float, ry: float, y: float) -> void:
	_solid(kd, x, z, ry, false, 0.0, y)
	if Forage.GIVES.has(kd):
		add_forage(kd, x, z)
	var base := _terrain(x, z) if y < -98.0 else y
	var at := func(u: float, w: float) -> Vector2:      # 模型裡的位置換成地圖上的
		return Vector2(x + cos(ry) * u + sin(ry) * w, z - sin(ry) * u + cos(ry) * w)
	var stop := func(u: float, w: float, r: float, top: float) -> void:
		var p: Vector2 = at.call(u, w)
		add_col(p.x, p.y, r, "rock", base + top - _terrain(p.x, p.y))
	match kd:
		"torii":
			for s in [-1.95, 1.95]:
				stop.call(s, 0.0, 0.32, 4.5)
		"mon":
			for s in [-1.0, 1.0]:
				for w in [-1.3, 0.0, 1.3]:
					stop.call(s * 3.4, w, 0.85, 6.0)
					stop.call(s * 4.6, w, 0.85, 6.0)
		"arch":
			for s in [-1.0, 1.0]:
				stop.call(s * 5.6, 0.0, 2.1, 6.0)
				stop.call(s * 7.4, 0.3, 2.0, 2.6)
		"den":
			for q in [[-4.2, 0.8, 2.3], [4.3, 0.6, 2.3], [-2.2, 3.2, 2.3], [2.2, 3.4, 2.4]]:
				stop.call(q[0], q[1], q[2], 4.6)
		"adit":
			for q in [[-3.4, 1.4, 2.3], [3.4, 1.4, 2.3], [0.0, 1.6, 1.7], [-1.0, 1.4, 1.4], [1.0, 1.4, 1.4], [-5.4, 2.6, 2.0], [5.4, 2.8, 2.0]]:
				stop.call(q[0], q[1], q[2], 5.0)
		"mossrock":
			stop.call(0.0, 0.0, 0.9, 0.6)
		"stump":
			stop.call(0.0, 0.0, 0.36, 0.6)
		"snag":
			stop.call(0.0, 0.0, 0.3, 4.0)
		"log":
			for w in [-1.2, -0.4, 0.4, 1.2]:
				stop.call(0.0, w, 0.4, 0.45)
		"honmaru":      # 上面一圈白牆，外面一圈石垣
			for e in [[23.4, 19.4, 0.55, 1.0, 1.9], [25.2, 21.2, 1.3, 2.0, -0.6]]:
				var n := ceili(e[0] * 2.0 / e[3])
				for i in n + 1:
					var u: float = lerpf(-e[0], e[0], float(i) / n)
					stop.call(u, e[1], e[2], e[4])
					if absf(u) > 3.6 + e[2]:
						stop.call(u, -e[1], e[2], e[4])
				n = ceili(e[1] * 2.0 / e[3])
				for i in n + 1:
					for s in [-1.0, 1.0]:
						stop.call(s * e[0], lerpf(-e[1], e[1], float(i) / n), e[2], e[4])
		_:
			if not BOX.has(kd):
				return
			var b: Array = BOX[kd]
			var r: float = minf(0.8, minf(b[0], b[1]))
			var nx := ceili((b[0] - r) * 2.0 / (r * 1.3))
			var nz := ceili((b[1] - r) * 2.0 / (r * 1.3))
			for i in nx + 1:
				for j in nz + 1:
					if i in [0, nx] or j in [0, nz]:
						stop.call(lerpf(r - b[0], b[0] - r, float(i) / maxi(1, nx)), lerpf(r - b[1], b[1] - r, float(j) / maxi(1, nz)), r, b[2])
	match kd:
		"chochin":
			var p: Vector2 = at.call(0.61, 0.0)
			_halos.append([Vector3(p.x, base + 2.08, p.y), 0.75, Color(1.0, 0.50, 0.24)])
		"toro":
			_halos.append([Vector3(x, base + 1.35, z), 0.8, Color(1.0, 0.62, 0.28)])
		"todai":
			_halos.append([Vector3(x, base + 7.6, z), 4.5, Color(1.0, 0.66, 0.30)])
		"campfire":
			_halos.append([Vector3(x, base + 0.6, z), 1.9, Color(1.0, 0.52, 0.18)])
		"minka":
			var p: Vector2 = at.call(1.6, 0.3)
			smokes.append(Vector3(p.x, base + 5.4, p.y))
		"kiln":
			smokes.append(Vector3(x, base + 4.4, z))
			_halos.append([Vector3(x, base + 0.5, z) + Vector3(-sin(ry), 0, -cos(ry)) * 1.3, 1.6, Color(1.0, 0.45, 0.16)])

func hearths(p: Vector2) -> Array:
	return smokes.filter(func(q): return Vector2(q.x, q.z).distance_squared_to(p) < 8100.0)
