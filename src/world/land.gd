class_name Land
extends Node3D
## 一張戶外地圖的共同部分：高度與水面的查詢、碰撞、建物合併、太陽與天空。
## 角色、招式與鏡頭一律問 Land.height() 這幾個靜態函式，不用知道現在是哪一張圖。
## 每張圖繼承它，改寫底線開頭的函式：獵場是 forest.gd，大張的、走到哪載到哪的是 isle.gd。

const SUN := Vector3(-0.62, 0.74, -0.30)
const DRY := -1e6                ## _water 回傳這個就是那裡沒有水

static var cur: Land = null      ## 現在站的這張圖

var id := ""
var start := Vector2.ZERO        ## 新的一趟從哪裡開始
var camp := Vector2.ZERO         ## 聚落裡的營火，標題畫面也在這裡
var board := Vector2.INF         ## 公告欄
var counter := Vector2.INF       ## 站在這附近就能整理行囊
var house := Vector2.INF         ## 交付委託的地方
var portal := Vector2.INF        ## 礦坑口，沒有礦坑的圖是 INF
var portal_out := Vector2.ZERO   ## 從礦坑出來站在哪裡
var portal_name := ""
var dock := Vector2.INF          ## 搭船（或往港口的驛車）的地方
var dock_yaw := 0.0              ## 到站之後面向哪裡
var turn_name := ""              ## 回哪裡交付委託
var chart := ""                  ## 地圖頁的底圖
var chart_at := Rect2()          ## 底圖蓋住的範圍，x、z 公尺
var foggy := false               ## 地圖頁要走過才看得到
var places := {}                 ## 代號 -> [名字, 位置, 半徑]
var marks := true                ## 走近營火就記成重生點。月霞沒有這種營火，倒下一律送回最近的聚落
var folk: Array = []             ## 村民：[模型, 位置, 面向, 名字, 台詞, 走去哪裡（可省）, 大小（可省）]
var smokes: Array = []           ## 煙囪口
var mists: Array = []            ## 瀑布底的水霧
var haze := Vector4(5.0, 0.0168, 1.30, 0.94)      ## 空氣：從幾公尺開始、多濃、多陡、最濃到多少
var reach := 420.0               ## 鏡頭看多遠
var sun: DirectionalLight3D
var _cols: Dictionary = {}       ## 格子編號 -> [{x, z, r, h, kind}]
var _stat := {}                  ## 靜態建物：貼圖面|淡出|格子 -> SurfaceTool
var _forage := {}                  ## 8 公尺一格 -> 撿得到東西的地方
var _halos: Array = []
var solid_far := 0.0             ## 建物多遠就不畫，0 是一直畫
var solid_cell := 40.0           ## 建物幾公尺見方併成一批

# ---------- 給全遊戲用的查詢 ----------
## 腳踩得到的高度：地形、橋、礦坑
static func height(x: float, z: float) -> float:
	return Cave.height(x, z) if x > Cave.X0 else cur._height(x, z)

## 地形本體（不含橋）
static func terrain(x: float, z: float) -> float:
	return cur._terrain(x, z)

static func ground(x: float, z: float) -> Vector3:
	return Vector3(x, height(x, z), z)

## 水面的高度
static func water(x: float, z: float) -> float:
	return Cave.pool_y if x > Cave.X0 else cur._water(x, z)

## 在不在聚落裡（敵人進不來）。m 是往外放寬幾公尺
static func safe(p: Vector2, m: float = 0.0) -> bool:
	return p.x < Cave.X0 and cur._safe(p, m)

## 可攀爬的藤蔓牆。回傳牆的資料或 null
static func climb_at(p: Vector2, y: float) -> Variant:
	for w in cur._walls():
		var d: Vector2 = p - w.c
		var dn: float = d.dot(w.n)
		if dn > -0.6 and dn < 0.98 and absf(d.x * w.n.y - d.y * w.n.x) < w.w and y > w.y0 - 0.6 and y < w.y1 - 0.9:
			return w
	return null

## 牆腳與牆頂的高度，攀爬時用
static func wall(c: Vector2, n: Vector2, w: float) -> Dictionary:
	var a := c + n * 0.8
	var b := c - n * 1.6
	return {"c": c, "n": n, "w": w, "y0": height(a.x, a.y), "y1": height(b.x, b.y)}

# ---------- 每張圖自己改寫 ----------
func _terrain(_x: float, _z: float) -> float:
	return 0.0

func _height(x: float, z: float) -> float:
	return _terrain(x, z)

func _water(_x: float, _z: float) -> float:
	return DRY

func _safe(_p: Vector2, _m: float) -> bool:
	return false

func _walls() -> Array:
	return []

## 走到邊界就停在邊界上
func _bound(p: Vector2) -> Vector2:
	return p

## 深到不能走
func deep(_x: float, _z: float) -> bool:
	return false

func on_path(_x: float, _z: float, _w: float) -> bool:
	return false

## 踩起來是什麼：step_grass、step_dirt、step_stone、step_wood、step_water
func floor_at(_p: Vector2) -> String:
	return "step_grass"

## 所在地的名字。was 是剛才的名字，站在交界時不會一直換
func place(_p: Vector2, _was: String) -> String:
	return ""

## 戶外的敵人：[種類, x, z]
func foes() -> Array:
	return []

## 營火：[代號, 位置, 多近算到了, 記錄之後面向哪裡]
func fires() -> Array:
	return []

## 驛站：[代號, 站在哪裡, 到站之後面向哪裡]
func posts() -> Array:
	return []

## 辦事的地方在哪裡，離 p 最近的那一處：board 公告欄、pack 補給處、turn 交付委託、boat 搭船。沒有就是 INF
func spot(kind: String, _p: Vector2) -> Vector2:
	match kind:
		"board": return board
		"pack": return counter
		"boat": return dock
	return house + Vector2(-3.4, -0.7) if house != Vector2.INF else Vector2.INF

## 倒下或休養之後在哪裡醒來：離 p 最近的聚落
func haven(_p: Vector2) -> Vector2:
	return start

## 要去 to 的話先往哪裡走：照著路走，不會直直撞上山壁
func guide(_from: Vector2, to: Vector2) -> Vector2:
	return to

## 指引的菱形放多高
func mark_at(p: Vector2) -> Vector3:
	return Vector3(p.x, 2.0, p.y)

## 村民現在站在哪裡，用名字找
func who_at(who: String) -> Vector2:
	for f in folk:
		if f[3] == who:
			return f[1]
	return Vector2.INF

## 水聲多大，0～1
func splash_at(_p: Vector2) -> float:
	return 0.0

## 同伴要走去 to，先往哪裡走（例如繞去橋頭）
func route(_from: Vector2, _y: float, to: Vector2) -> Vector2:
	return to

## p 附近看得到哪幾根煙囪冒煙
func hearths(_p: Vector2) -> Array:
	return []

## 每一格呼叫一次：要跟著人載入或移動的東西
func follow(_eye: Vector3, _p: Vector2) -> void:
	pass

# ---------- 碰撞 ----------
## 4 公尺一格。每一邊留兩萬格，四萬公尺見方都不會撞號
func _ck(x: float, z: float) -> int:
	return (floori(x / 4.0) + 10000) * 20000 + floori(z / 4.0) + 10000

func add_col(x: float, z: float, r: float, kind: String, h: float = -1.0) -> Dictionary:
	if h < 0.0:
		h = {"log": 0.7, "tree": 9.0, "rock": 2.4}.get(kind, 9.0)
	var c := {"x": x, "z": z, "r": r, "h": h, "kind": kind}
	for i in range(floori((x - r) / 4.0), floori((x + r) / 4.0) + 1):
		for j in range(floori((z - r) / 4.0), floori((z + r) / 4.0) + 1):
			var k := (i + 10000) * 20000 + j + 10000
			if not _cols.has(k):
				_cols[k] = []
			_cols[k].append(c)
	return c

## 拿掉一個障礙物（收營地用）
func drop_col(c: Dictionary) -> void:
	for k in _cols:
		_cols[k].erase(c)

## 記下一處撿得到東西的地方：枯木 snag、樹樁 stump、倒木 log、長水苔的石頭 mossrock
func add_forage(kind: String, x: float, z: float) -> void:
	var k := Vector2i(floori(x / 8.0), floori(z / 8.0))
	if not _forage.has(k):
		_forage[k] = []
	_forage[k].append([Vector2(x, z), kind])

## p 旁邊 r 公尺內、合條件的最近一處：[位置, 種類]，沒有是空的。ok 用來跳過撿光的
func forage_near(p: Vector2, r: float, ok: Callable) -> Array:
	if p.x > Cave.X0:
		return []
	_ready_cols(p)
	var best := []
	for i in range(floori((p.x - r) / 8.0), floori((p.x + r) / 8.0) + 1):
		for j in range(floori((p.y - r) / 8.0), floori((p.y + r) / 8.0) + 1):
			for q in _forage.get(Vector2i(i, j), []):
				var d := p.distance_to(q[0])
				if d < r and ok.call(q):
					r = d
					best = q
	return best

## p 附近的障礙物還沒準備好就先準備（一次全部建好的圖不用）
func _ready_cols(_p: Vector2) -> void:
	pass

## 把半徑 r 的圓推出障礙物。腳底高度 y 比障礙頂端高就能越過。回傳 [新位置, 撞到的障礙或 null]
func collide(p: Vector2, r: float, y: float) -> Array:
	if p.x > Cave.X0:
		return Cave.collide(p, r, y)
	_ready_cols(p)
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
			if l < m and l > 1e-4 and y < _terrain(c.x, c.z) + c.h - 0.12:
				p = Vector2(c.x, c.z) + d / l * m
				hit = c
	return [_bound(p), hit]

## 線段是否被樹或岩石擋住（給投射物用）
func blocked(p: Vector2, y: float) -> bool:
	if p.x > Cave.X0:
		return Cave.wall(p.x, p.y) < 0.05 or y > Cave.ceiling(p.x, p.y)
	_ready_cols(p)
	for c in _cols.get(_ck(p.x, p.y), []):
		if c.kind != "log" and Vector2(p.x - c.x, p.y - c.z).length() < c.r and y < _terrain(c.x, c.z) + c.h:
			return true
	return false

# ---------- 擺東西 ----------
## 放一個不會動的建物。同一區、同材質的最後會併成一個網格
func _solid(name: String, x: float, z: float, ry: float = 0.0, fade: bool = false, dy: float = 0.0, y: float = -99.0) -> void:
	fade = fade or not name in ["ivywall", "bridge", "rail", "garden", "step", "pier", "honmaru", "boat", "arch"]      # 會擋鏡頭的都用可淡出的材質
	var m := ModelLib.env(name, fade)
	var p := Vector3(x, (_terrain(x, z) if y < -98.0 else y) + dy, z)
	var xf := Transform3D(Basis(Vector3.UP, ry), p)
	for i in m.get_surface_count():
		var sn := m.surface_get_name(i)
		var k := "%s|%s|%d|%d" % [sn, fade, floori(x / solid_cell + 0.5), floori(z / solid_cell + 0.5)]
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
		m.visibility_range_end = solid_far
		add_child(m)
	_stat.clear()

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
	_halos.append([Vector3(x, _terrain(x, z) + 2.3, z), 1.1, Color(1.0, 0.55, 0.20)])

func _fire(p: Vector2) -> void:
	_halos.append([Vector3(p.x, _terrain(p.x, p.y) + 0.6, p.y), 1.9, Color(1.0, 0.52, 0.18)])
	_solid("campfire", p.x, p.y)
	add_col(p.x, p.y, 0.55, "log", 0.6)

## 一群同樣的草木石頭。l 的每一筆：[x, z, 大小, 轉向, 顏色, 高矮]。shadow：0 不投影、1 投影、2 只投影不顯示
func _multi(kind: String, l: Array, fade: bool, lod: Vector2, shrink: float, far: float, shadow: int) -> MultiMeshInstance3D:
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
		mm.set_instance_transform(n, Transform3D(b, Vector3(q[0], _height(q[0], q[1]) - 0.06, q[1]) - c))
		mm.set_instance_color(n, q[4])
	var a := MultiMeshInstance3D.new()
	a.multimesh = mm
	a.position = c
	a.visibility_range_end = far
	a.cast_shadow = [GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, GeometryInstance3D.SHADOW_CASTING_SETTING_ON, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY][shadow]
	add_child(a)
	return a

func _sun() -> void:
	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.84, 0.66)
	sun.light_energy = 1.78
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 42.0
	sun.shadow_bias = 0.07      # 再小的話，正面受光的臉和衣物會出現一條條黑線
	sun.shadow_normal_bias = 2.2
	sun.shadow_opacity = 0.88
	add_child(sun)
	sun.look_at_from_position(SUN * 50.0, Vector3.ZERO)

func _sky(r: float) -> MeshInstance3D:
	var sky := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 24
	sm.rings = 12
	sky.mesh = sm
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/sky.gdshader")
	mat.render_priority = 10
	sky.material_override = mat
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sky)
	return sky
