class_name Rift
extends Node3D
## 次元斬的畫面。流程、時間與傷害在 PlayerActor 的 iai 狀態，這裡只看它的階段來演出。時間走真實秒數，不受世界變慢影響。
## 一刀橫切，畫面上下錯開 → 十三刀各劈出一道裂口，裡面是黑空 → 收刀時空間凍住 → 喀的一聲，眼前的畫面像玻璃碎掉落地，露出後面已經被斬的敵人。

const LINES := 64
const FLOW := 30
const CUTS := 14                 ## 裂口：第一道是拔刀的橫斬，後面 13 道對準聲音
const ARCS := 13
const LOW := 8                   ## 貼著地面掃過去的刀，穿插在空中的刀之間
const FILL := 84                 ## 主要的刀之間再補上的細刀痕，鋪滿整個範圍
const FLOOR := 48                ## 細刀痕裡有幾條砍在地面上，其餘在空中
const SWIPE := 0.09              ## 一刀劃完要多久
const TAIL := 1.65               ## 碎開聲衰減的快慢：從碎開那一刻就平滑變小，大約 1.4 秒聽不見，沒有突然收掉的轉折
const LAYER := 2                 ## 拍照時主角暫時放到這一層，照片裡就沒有他
var world
var gloom := 0.0                 ## 暗幕
var cut := 0.0                   ## 畫面被切開錯位的程度（調色著色器用）
var seams := 0.0                 ## 畫面上有幾道裂縫
var flash := 0.0                 ## 白光
var neg := 0.0                   ## 負片的一瞬間
var bars := 0.0                  ## 電影黑邊與介面淡出
var title := 0.0                 ## 招式名稱的透明度
var quiet := 0.0                 ## 碎開之後還要安靜幾秒：收尾只響碎開那一聲，命中、哀號、倒下與拔刀都不出聲
var lines := PackedVector3Array()      ## 畫面上的切線（法線 xy、距離），給調色著色器錯開畫面
var spans := PackedVector2Array()      ## 每條切線在畫面上的兩端
var safe := Vector4(0, 0, 0, 0)        ## 主角在畫面上的位置與範圍，這裡不錯開
var drain := 0.0                       ## 世界褪色
var _at := PackedFloat32Array()        ## 每一刀的時間
var _axis: Array = []                  ## 每道裂口 [中心, 方向（半長）]
var _hits := {}                        ## 第幾刀 -> 砍到地面的位置
var _beat := 0
var _kick := 0.0
var _mote := 0.0
var _shot := SubViewport.new()
var _eye := Camera3D.new()
var _pane := MeshInstance3D.new()
var _pane_m := ShaderMaterial.new()
var _pane_t := -1.0                    ## 拍照之後過了幾秒；-1 是沒拍
var _wide := 1.12                      ## 照片比畫面寬一點，鏡頭晃也不會露邊
var _last := false
var _rang := false                     ## 碎開聲剛響，下一格開始衰減
var _laid: Array = []                  ## 貼地的每一刀 [起點, 終點, 時間]，照先後排
var _floor: Array = []                 ## 地面上的細刀痕 [起點, 終點]
var _field := RiftField.new()          ## 蓄力時地上往外擴散的範圍
var _swept := 0                        ## 貼地的刀已經出到第幾刀
var _low := MultiMesh.new()            ## 地面上的刀痕，和空中的用同一種畫法
var _low_n := MultiMeshInstance3D.new()
var _drawn := 0                        ## 拍照時畫到第幾格，照片要下一格才拍好
var _now := 0.0
var _brk := -1.0
var _on := false
var _gleam := false
var _r := 15.0
var _mm := MultiMesh.new()
var _line := ShaderMaterial.new()
var _dark := MeshInstance3D.new()
var _dark_m := ShaderMaterial.new()

func _init(w) -> void:
	world = w
	_line.shader = preload("res://shaders/rift_tear.gdshader")
	_line.set_shader_parameter("grain", BrushMesh.grain())
	_line.render_priority = 20
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	q.subdivide_width = 14      # 弧光要分段才彎得起來
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.use_custom_data = true
	_mm.mesh = q
	_mm.instance_count = LINES + FLOW
	for i in LINES + FLOW:
		_mm.set_instance_color(i, Color.WHITE)
		_mm.set_instance_custom_data(i, Color(1e6, 0, 0, 0))
	var n := MultiMeshInstance3D.new()
	n.multimesh = _mm
	n.material_override = _line
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 100, 800))
	add_child(n)
	_dark.mesh = q
	_dark_m.shader = preload("res://shaders/gloom.gdshader")
	_dark_m.render_priority = -100
	_dark.material_override = _dark_m
	_dark.custom_aabb = AABB(Vector3(-500, -500, -500), Vector3(1000, 1000, 1000))
	_dark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dark)
	add_child(_field)
	_shot.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_shot.size = Vector2i(16, 16)
	_shot.positional_shadow_atlas_size = 0
	_shot.gui_disable_input = true
	_shot.add_child(_eye)
	_pane_m.shader = preload("res://shaders/rift_pane.gdshader")
	_pane_m.render_priority = 19      # 暗幕之後、裂口之前：照片裡已經是暗的
	_pane.material_override = _pane_m
	_pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pane.custom_aabb = AABB(Vector3(-60, -60, -60), Vector3(120, 120, 120))
	_pane.visible = false
	_pane.top_level = true
	add_child(_shot)
	add_child(_pane)
	_at.append(0.0)
	for i in ARCS:
		_at.append(0.10 + 0.86 * pow((2.0 + 5.0 * i) / LINES, 0.75))
	lines.resize(7)
	spans.resize(7)
	_low.transform_format = MultiMesh.TRANSFORM_3D
	_low.use_custom_data = true
	_low.mesh = _mm.mesh
	_low.instance_count = LOW + FILL
	_low_n.multimesh = _low
	_low_n.material_override = _line
	_low_n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_low_n.custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 100, 800))
	_low_n.visible = false
	add_child(_low_n)

## 開始蓄力
func begin(p) -> void:
	_on = true
	visible = true
	_now = 0.0
	_brk = -1.0
	_gleam = false
	_beat = 0
	_last = false
	_low_n.visible = false
	_drop()
	for i in LINES:
		_mm.set_instance_custom_data(i, Color(1e6, 0, 0, 0))
	var hilt: Vector3 = p.ground() + Vector3(0, 0.55, 0)
	for i in FLOW:      # 從四周往刀柄收束的線
		var a := randf() * TAU
		var o := Vector3(cos(a), randf_range(-0.05, 0.9), sin(a)).normalized() * randf_range(2.6, 6.0)
		_mm.set_instance_transform(LINES + i, _along(hilt + o, hilt))
		_mm.set_instance_custom_data(LINES + i, Color(0, randf(), randf_range(0.05, 0.12), 1))
	_field.open(p.ground(), PlayerActor.IAI_R)

static func _along(a: Vector3, b: Vector3) -> Transform3D:
	var d := b - a
	var up := Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT
	var z := d.cross(up).normalized()
	return Transform3D(Basis(d, z.cross(d).normalized(), z), (a + b) * 0.5)

func stop() -> void:
	_on = false

## 立刻清掉所有效果（回標題、換場時用）
func clear() -> void:
	_on = false
	_brk = -1.0
	gloom = 0.0
	cut = 0.0
	seams = 0.0
	flash = 0.0
	neg = 0.0
	bars = 0.0
	title = 0.0
	drain = 0.0
	quiet = 0.0
	_rang = false
	_low_n.visible = false
	_field.visible = false
	_drop()
	visible = false

func _drop() -> void:
	_pane_t = -1.0
	_pane.visible = false
	_shot.render_target_update_mode = SubViewport.UPDATE_DISABLED

## 出手：排好每一刀的時間與位置
func slash(p, r: float) -> void:
	_r = r
	_now = 0.0
	neg = 1.0
	flash = 0.35
	for e in world.enemies:      # 時間停住前先把受擊閃白清掉，不然會一路白到底
		e.flash = 0.0
		e.rig_mesh().mat.set_shader_parameter("hit", 0.0)
	for o in world.players:
		o.rig_flash = 0.0
		for m in o.body.all_mats():
			m.set_shader_parameter("hit", 0.0)
	_axis.clear()
	_beat = 0
	var f := Vector3(p.dir.x, 0, p.dir.y)
	var s := Vector3(-f.z, 0, f.x)
	var mid: Vector3 = p.ground()      # 刀痕以自己為中心往四面八方散開，不看敵人在哪
	_hits.clear()
	_laid.clear()
	_floor.clear()
	_swept = 0
	for i in LINES:
		_mm.set_instance_custom_data(i, Color(1e6, 0, 0, 0))
	for i in LOW + FILL:
		_low.set_instance_custom_data(i, Color(1e6, 0, 0, 0))
	_line.set_shader_parameter("now", 0.0)      # 不先歸零的話，出手那一格會用蓄力的時間，全部的刀一起閃出來
	_low_n.visible = true
	var gaps := range(1, CUTS - 1)      # 貼地的刀隨機插在哪幾刀後面
	gaps.shuffle()
	gaps.resize(LOW)
	var turn := randf() * PI
	var tip: Vector3 = p.ground()      # 上一刀停在哪裡，下一刀就從近的那一端接著出
	var been: Array = []
	var thin := CUTS + ARCS + LOW + 1
	for i in CUTS:
		turn += randf_range(0.7, 2.4)      # 每一刀的方向都和上一刀差很多
		var g := clampf(wrapf(turn, -PI / 2, PI / 2), -1.15, 1.15)      # 太直的會插進地裡看不到
		if i == 0 and absf(g) < 0.5:      # 起手那一刀單獨在畫面上，橫的會像一條地平線，一定要斜
			g = 0.5 if g >= 0.0 else -0.5
			turn = g
		var c := Vector3.ZERO
		var d := Vector3.ZERO
		var a := Vector3.ZERO
		var b := Vector3.ZERO
		var fall := -1.0
		var wide := randf_range(0.30, 0.48) if i < CUTS - 1 else 0.50      # 裂口只比刀痕粗一點，太寬會擋住敵人
		for n in 6:
			c = mid + _apart(been, 0.50) + Vector3(0, randf_range(0.95, 2.65), 0)
			d = (s * cos(g) + Vector3.UP * sin(g) + f * randf_range(-0.75, 0.75)).normalized() * randf_range(0.30, 0.58) * r
			if i == CUTS - 1:      # 最後一刀斜斜劈下。往前一點，收刀時才在主角身後
				c = mid + f * 1.5 + Vector3(0, 1.6, 0)
				d = (s * 0.86 * (1.0 if randf() < 0.5 else -1.0) + Vector3.UP * -randf_range(0.45, 1.1)).normalized() * r * 0.8
			var down := d if d.y < 0.0 else -d
			fall = _meet(c, down, 1.8 if -down.y > down.length() * 0.25 else 1.0)      # 斜的刀一路劈到地上
			var up := _meet(c, -down, 1.0)
			a = c - down * (up if up > 0.0 else 1.0)
			b = c + down * (fall if fall > 0.0 else 1.0)
			if not _veils(a, b, mid):
				break
		if fall > 0.0:
			_hits[i] = b
		elif a.distance_to(tip) > b.distance_to(tip):
			var t := a
			a = b
			b = t
		tip = b
		_mm.set_instance_transform(i, _along(a, b))
		_mm.set_instance_custom_data(i, Color(_at[i], randf(), wide, 3.0 if _hits.has(i) else 2.0))
		_axis.append([(a + b) * 0.5, (b - a) * 0.5])
		var bow := CUTS + i - 1 if i > 0 else CUTS + ARCS + LOW
		_mm.set_instance_transform(bow, _along(a.lerp(b, 0.1), a.lerp(b, 0.9)))
		_mm.set_instance_custom_data(bow, Color(_at[i], randf(), randf_range(1.3, 2.2) * (1.0 if randf() < 0.5 else -1.0), -randf_range(0.75, 1.25)))
		for k in 2:      # 細線是同一刀帶出來的，緊跟在旁邊
			if thin < LINES:
				var o := Vector3(randf_range(-0.8, 0.8), randf_range(0.1, 0.9), randf_range(-0.8, 0.8))
				_mm.set_instance_transform(thin, _along(a.lerp(b, randf_range(-0.1, 0.2)) + o, a.lerp(b, randf_range(0.6, 0.95)) + o * randf_range(0.2, 1.6)))
				_mm.set_instance_custom_data(thin, Color(_at[i] + randf_range(0.01, 0.05), randf(), randf_range(0.03, 0.09), 0.0))
				thin += 1
		if gaps.has(i):
			tip = _sweep(been, tip, mid, s, f, r, lerpf(_at[i], _at[i + 1], 0.5))

	_fill(mid, s, f, r)

## 補滿整個範圍的細刀痕：和主要的刀同一種畫法，照順序一條接一條，愈後面愈快
func _fill(o: Vector3, s: Vector3, f: Vector3, r: float) -> void:
	var been: Array = []
	var turn := randf() * PI
	var low := range(FILL)      # 哪幾條砍在地面上，每次隨機
	low.shuffle()
	low.resize(FLOOR)
	for i in FILL:
		turn += randf_range(0.7, 2.4)
		var at := 0.12 + 0.86 * pow(float(i) / FILL, 0.75)
		if low.has(i):
			var e: Array = []
			for n in 6:
				var w := s * cos(turn) + f * sin(turn)
				e = _lay(o + _apart(been, 0.75), w * randf_range(1.8, 4.2))
				if e.size() == 3:
					break
			if e.size() == 3:
				_floor.append(e)
				_low.set_instance_transform(LOW + i, _along(e[0], e[1]))
				_low.set_instance_custom_data(LOW + i, Color(at, randf(), randf_range(0.20, 0.34), 4.0))
				continue
		var g := clampf(wrapf(turn, -PI / 2, PI / 2), -1.25, 1.25)
		var a := Vector3.ZERO
		var b := Vector3.ZERO
		var fall := -1.0
		for n in 6:
			var c := o + _apart(been, 0.85) + Vector3(0, randf_range(0.4, 4.4), 0)
			var d := (s * cos(g) + Vector3.UP * sin(g) + f * randf_range(-0.6, 0.6)).normalized() * randf_range(3.6, 9.0)
			var down := d if d.y < 0.0 else -d
			fall = _meet(c, down, 1.5 if -down.y > down.length() * 0.25 else 1.0)
			var up := _meet(c, -down, 1.0)
			a = c - down * (up if up > 0.0 else 1.0)
			b = c + down * (fall if fall > 0.0 else 1.0)
			if not _veils(a, b, o):
				break
		_low.set_instance_transform(LOW + i, _along(a, b) if fall > 0.0 or i % 2 == 0 else _along(b, a))
		_low.set_instance_custom_data(LOW + i, Color(at, randf(), randf_range(0.18, 0.32), 3.0 if fall > 0.0 else 2.0))

## 在主角四周隨機挑一個位置（離他最遠是範圍的 k 倍），離前面幾刀愈遠愈好，才不會全擠在一起。不會挑到岩壁裡面，也避開鏡頭跟前
func _apart(been: Array, k: float) -> Vector3:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var best := Vector3.ZERO
	var far := -1.0
	for i in 4:
		var a := randf() * TAU
		var c := Vector3(cos(a), 0, sin(a)) * sqrt(randf()) * k * _field.edge[int(a / TAU * 56.0) % 56]
		var near := 1e6
		if cam != null:
			var gap := _field.position + c - cam.global_position
			near = 0.0 if Vector2(gap.x, gap.z).length() < 3.0 else near
		for q in been.slice(-5):
			near = minf(near, c.distance_to(q))
		if near > far:
			far = near
			best = c
	been.append(best)
	return best

## 這一刀會不會橫在鏡頭和主角中間。會的話收刀時就從他臉上劃過
func _veils(a: Vector3, b: Vector3, o: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return false
	var eye := cam.global_position
	var way := o + Vector3(0, 0.9, 0) - eye
	for i in 25:
		var q := a.lerp(b, i / 24.0) - eye
		var k := q.dot(way) / way.length_squared()
		if k > 0.0 and k < 1.0 and (q - way * k).length() < 0.2 + 1.0 * k:
			return true
	return false

## 貼著地面掃過去的一刀：從上一刀停下的那一側出手，刀尖一路劃過地面。回傳停在哪裡
func _sweep(been: Array, tip: Vector3, o: Vector3, s: Vector3, f: Vector3, r: float, at: float) -> Vector3:
	for n in 4:
		var a := randf_range(-1.2, 1.2)
		var e := _lay(o + _apart(been, 0.60), (s * cos(a) + f * sin(a)) * randf_range(1.8, 3.6))
		if e.size() < 3:
			continue
		if e[0].distance_to(tip) > e[1].distance_to(tip):
			e = [e[1], e[0], true]
		var k := _laid.size()
		_laid.append([e[0], e[1], at])
		_low.set_instance_transform(k, _along(e[0], e[1]))
		_low.set_instance_custom_data(k, Color(at, randf(), randf_range(0.28, 0.40), 4.0))
		_mm.set_instance_transform(CUTS + ARCS + k, _along(e[0], e[1]))      # 刀光從地面上方掃過，弧背一定朝上
		_mm.set_instance_custom_data(CUTS + ARCS + k, Color(at, randf(), randf_range(0.45, 0.75) * (1.0 if (e[1] - e[0]).dot(s) > 0.0 else -1.0), -randf_range(0.25, 0.5)))
		return e[1]
	return tip

## 從 c 沿著 v 走，走到 v 的幾倍長會碰到地面；走完 far 倍還沒碰到是 -1
static func _meet(c: Vector3, v: Vector3, far: float) -> float:
	var gap := func(k: float) -> float:
		var q := c + v * k
		return q.y - Forest.height(q.x, q.z) - 0.05
	var last := 0.0
	for i in range(1, 25):
		var k := far * i / 24.0
		if gap.call(k) < 0.0:
			for n in 6:
				var m := (last + k) * 0.5
				if gap.call(m) < 0.0:
					k = m
				else:
					last = m
			return maxf(0.02, last)
		last = k
	return -1.0

## 把一條直線放到地上：兩端貼地，中間有起伏就整條抬高到剛好不埋進土裡；起伏太大就縮短。放得下時多回傳一個 true
static func _lay(c: Vector3, d: Vector3) -> Array:
	for k in [1.0, 0.7, 0.45, 0.25]:
		var a: Vector3 = c - d * k
		var b: Vector3 = c + d * k
		a.y = Forest.height(a.x, a.z)
		b.y = Forest.height(b.x, b.z)
		var up := 0.0
		var sag := 0.0      # 中間凹下去（河、橋邊）線就會懸空
		for i in range(1, 12):
			var q := a.lerp(b, i / 12.0)
			var h := Forest.height(q.x, q.z) - q.y
			up = maxf(up, h)
			sag = maxf(sag, -h)
		if up < 0.12 and up + sag < 0.3 and absf(a.y - b.y) < d.length() * k * 0.7:
			var lift := Vector3(0, up + 0.08, 0)
			return [a + lift, b + lift, true]
	return [c - d * 0.1, c + d * 0.1]

## 收刀喀聲：全部碎開
func shatter(p) -> void:
	_brk = 0.0
	quiet = 2.5
	_rang = true
	_low_n.visible = false
	cut = 0.0
	seams = 0.0
	flash = 0.30
	for i in 26:      # 銀色碎光，從主角背後往四周飛
		var a := randf() * TAU
		var k := sqrt(randf()) * _r * 0.8
		var q := Vector3(p.pos.x + cos(a) * k, p.y + randf_range(0.4, 3.5), p.pos.y + sin(a) * k)
		world.fx.flare.spark(q, Vector3(cos(a) * 4.0, randf_range(1.0, 6.0), sin(a) * 4.0), randf_range(0.4, 0.9), 0.05, Flare.SILVER, -9.0)
	for i in LINES:      # 裂口都在照片裡，跟著玻璃一起碎
		_mm.set_instance_custom_data(i, Color(1e6, 0, 0, 0))

func step(dt: float) -> void:
	var p = world.players[0] if world.players.size() > 0 else null
	var act: bool = _on and p != null and p.state == "iai"
	var ph: int = p.iai_p if act else -1
	var c: float = p.iai_c if act else 0.0
	_now += dt
	quiet = maxf(0.0, quiet - dt)
	flash = maxf(0.0, flash - dt * (5.0 if _brk < 0.0 else 3.6))
	neg = maxf(0.0, neg - dt * 11.0)
	_kick *= exp(-9.0 * dt)
	if _brk >= 0.0:
		_brk += dt / 0.7
	if _rang:
		_rang = false
		Sfx.stop("iai_break", TAIL)
	if ph == 0:      # 掃到最外圈就是蓄滿
		_field.charge(c)
	else:
		_field.close()
	_field.step(dt)
	match ph:
		0:
			gloom = move_toward(gloom, 0.21, dt * 1.6)      # 蓄力時要看得清楚周圍，不壓太暗
			drain = move_toward(drain, 0.40 * c, dt * 1.2)
			bars = move_toward(bars, 0.55, dt * 3.0)
			cut = 0.0
			seams = 0.0
			if c >= 1.0 and not _gleam:      # 蓄滿：刀鐔一閃
				_gleam = true
				world.fx.gleam(p.hilt())
				Game.buzz(25)
			if c >= 1.0:
				world.add_shake(0.07)
			_mote -= dt
			if _mote < 0.0:
				_mote = 0.05
				var o: Vector3 = p.ground() + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(0.7, 3.2)
				world.fx.flare.spark(o + Vector3(0, 0.05, 0), Vector3(0, randf_range(1.0, 2.4), 0), randf_range(0.4, 0.8), 0.025, Flare.SILVER, 0.5)
		1:
			gloom = move_toward(gloom, 0.62, dt * 6.0)
			bars = move_toward(bars, 1.0, dt * 5.0)
			drain = move_toward(drain, 0.62, dt * 8.0)
			for q in _laid:      # 刀尖劃過地面，一路濺起碎光
				if _now >= q[2] and _now < q[2] + SWIPE + dt:
					var way: Vector3 = (q[1] - q[0]).normalized() * 3.0
					for k in 2:
						world.fx.flare.spark(q[0].lerp(q[1], minf(1.0, (_now - q[2]) / SWIPE)), way + Vector3(randf_range(-1.2, 1.2), randf_range(1.0, 3.2), randf_range(-1.2, 1.2)), randf_range(0.18, 0.40), 0.035, Flare.SILVER, -9.0)
			while _swept < _laid.size() and _laid[_swept][2] <= _now:
				var q: Array = _laid[_swept]
				world.add_shake(0.14)
				if _swept % 2 == 0 and ((q[0] + q[1]) * 0.5).distance_to(p.ground()) > 3.5:      # 太近的殘影會擋住鏡頭
					_shade(p, [(q[0] + q[1]) * 0.5, (q[1] - q[0]) * 0.5])
				_swept += 1
			while _beat < CUTS and _at[_beat] <= _now:
				var big: bool = _beat in [0, CUTS - 1]
				_kick = (0.055 if big else 0.018) * (1.0 if _beat % 2 == 0 else -1.0)
				world.add_shake(0.44 if big else 0.22)
				if big:
					Game.buzz(30)
				if _hits.has(_beat):      # 刀砍進地面：濺起碎光
					for k in 4:
						world.fx.flare.spark(_hits[_beat], Vector3(randf_range(-2.0, 2.0), randf_range(1.5, 4.0), randf_range(-2.0, 2.0)), randf_range(0.2, 0.45), 0.04, Flare.SILVER, -9.0)
				if _beat > 0:
					var q: Array = _axis[_beat]
					_shade(p, q)
					world.rift_spark(p, _r, _beat * 2)
				_beat += 1
			seams = float(mini(_beat, 4))
			cut = 0.004 + _kick
		2:
			drain = move_toward(drain, 0.55, dt * 3.0)
			bars = move_toward(bars, 1.0 if _brk < 0.35 else 0.0, dt * 4.0)
			title = move_toward(title, 1.0 if p.t > 0.25 and _brk < 0.5 else 0.0, dt * 3.5)
			gloom = move_toward(gloom, 0.60, dt * 4.0) if _brk < 0.0 else 0.0
			if _brk < 0.0:
				seams = 6.0
				cut = 0.007 if _pane_t < 0.0 else 0.0
			if p._seated and _pane_t < 0.0 and _brk < 0.0:
				_photo(p)
		_:
			gloom = move_toward(gloom, 0.0, dt * 3.0)
			bars = move_toward(bars, 0.0, dt * 4.0)
			title = move_toward(title, 0.0, dt * 4.0)
			drain = move_toward(drain, 0.0, dt * 3.0)
			if _brk < 0.0:
				cut = 0.0
				seams = 0.0
	_dark.visible = gloom > 0.01
	_dark_m.set_shader_parameter("k", gloom)
	_line.set_shader_parameter("now", _now if ph < 2 else 9.0)
	_line.set_shader_parameter("brk", clampf(_brk, 0.0, 1.0))
	_line.set_shader_parameter("gather", (0.35 + 0.85 * c) if ph == 0 else 0.0)
	if ph < 0 and gloom <= 0.0 and bars <= 0.0 and flash <= 0.0 and title <= 0.0 and (_brk < 0.0 or _brk > 1.0):
		visible = false
		_on = false
		_brk = -1.0
		cut = 0.0
		seams = 0.0
	if p == null:
		return
	if _brk >= 0.0:
		drain = move_toward(drain, 0.0, dt * 8.0)
		if world.combo.count >= IaiCombo.HITS and not _last:
			_last = true
			world.add_shake(0.9)
			for e in IaiCombo.within(world, p, _r + 2.0).slice(0, 6):
				world.fx.flare.ring(e.at() + Vector3(0, 0.05, 0), 2.6, Flare.SILVER)
	if _pane_t >= 0.0 and _brk < 0.0 and ph != 2:      # 招式結束或被打斷：玻璃一定要收掉，不然會整片重新出現
		_drop()
	if _pane_t >= 0.0:
		_pane_t += dt
		_pane.visible = Engine.get_frames_drawn() > _drawn and _brk * 0.7 < 1.35      # 照片要下一格才拍好
		_pane_m.set_shader_parameter("now", _brk * 0.7 if _brk >= 0.0 else -1.0)
		if not _pane.visible and _brk > 0.5:
			_drop()
	var ping := exp(-_pane_t * 16.0) if _pane_t > 0.0 and _brk < 0.0 and _pane.visible else 0.0
	_line.set_shader_parameter("hush", ping)
	_project(p)

## 揮刀的殘影：站在裂口靠鏡頭的這一側，亮到暗幕蓋不住
func _shade(p, q: Array) -> void:
	var e: Vector3 = q[0] + q[1].normalized() * randf_range(1.6, 3.0) * (1.0 if _beat % 2 else -1.0)
	var at: Vector2 = Vector2(e.x, e.z) - p.dir * randf_range(0.2, 1.4)
	var h := Forest.height(at.x, at.y)
	if absf(h - p.y) > 4.0:
		return
	p.body.reset_pose(Vector3(at.x, h + (randf_range(0.0, 1.1) if _beat % 3 == 0 else 0.0), at.y), atan2(q[0].x - e.x, q[0].z - e.z) + randf_range(-0.5, 0.5))
	Swings.sample(["l1", "l2", "l3", "dash"][_beat % 4], randf_range(1.2, 1.8), p.body.tg)
	p.body.tg.l = p.body.tg.r + Vector3(0.12, -0.05, -0.05)
	p.body.apply(0.0, "echo%d" % randi(), 0.0001)
	p.body.rig.sync(p.body.root.global_transform.affine_inverse())
	world.fx.after_image(p, Color(0.62, 0.68, 0.80), 0.34)
	world.fx._after.back().m.shader = preload("res://shaders/rift_shade.gdshader")

## 把裂口投影到畫面上，畫面就沿著看得到的裂口錯開
func _project(p) -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null or _axis.is_empty() or seams < 0.5:
		return
	var z := Vector2(get_viewport().size)
	var pt := func(v: Vector3) -> Vector2: return (cam.unproject_position(v) - z * 0.5) / z.y
	for k in 7:
		var q: Array = _axis[0 if k == 0 else mini(CUTS - 1, k * 2)] if p.iai_p == 2 else _axis[clampi(_beat - 1 - k, 0, CUTS - 1)]
		var a: Vector3 = q[0] - q[1] * 0.3
		var b: Vector3 = q[0] + q[1] * 0.3
		lines[k] = Vector3.ZERO
		if cam.is_position_behind(a) or cam.is_position_behind(b):
			continue
		var u: Vector2 = pt.call(a)
		var w: Vector2 = pt.call(b)
		if u.distance_to(w) < 0.02:
			continue
		var n := (w - u).normalized().orthogonal()
		lines[k] = Vector3(n.x, n.y, n.dot(u))
		var g := Vector2(-n.y, n.x)
		var ends := Vector2(-9.0, 9.0)
		for j in 2:
			var v: Vector3 = q[0] + q[1] * (1.0 if j == 0 else -1.0)
			if not cam.is_position_behind(v):
				var o: float = g.dot(pt.call(v))
				if o > g.dot(u + w) * 0.5:
					ends.y = o
				else:
					ends.x = o
		spans[k] = ends
	safe = Vector4.ZERO
	if p.iai_p == 2 and not cam.is_position_behind(p.ground()):
		var c: Vector2 = pt.call(p.ground() + Vector3(0, 0.75, 0))
		var h: float = absf((pt.call(p.ground() + Vector3(0, 1.7, 0)) as Vector2).y - (pt.call(p.ground()) as Vector2).y)
		safe = Vector4(c.x, c.y, h * 0.62, h * 0.70)

## 刀入鞘的那一刻，把主角背後的世界拍成一張照片，貼在他身後的一片玻璃上
func _photo(p) -> void:
	_pane_t = 0.0
	_drawn = Engine.get_frames_drawn()
	_line.set_shader_parameter("hush", 0.0)
	var cam := get_viewport().get_camera_3d()
	var vp: Vector2 = Vector2(get_viewport().size)
	_shot.world_3d = get_viewport().world_3d if get_viewport().world_3d != null else get_viewport().find_world_3d()
	_shot.size = Vector2i(vp * minf(1.0, 720.0 / minf(vp.x, vp.y)))
	_eye.global_transform = cam.global_transform
	_eye.near = cam.near
	_eye.far = cam.far
	_eye.environment = cam.environment
	var tall := tan(deg_to_rad(cam.fov) * 0.5) * _wide
	_eye.fov = rad_to_deg(atan(tall)) * 2.0
	_eye.cull_mask = 0xFFFFF & ~LAYER
	_eye.current = true
	for m in p.body.root.find_children("*", "GeometryInstance3D", true, false):
		m.layers = LAYER
	_shot.render_target_update_mode = SubViewport.UPDATE_ONCE
	_pane_m.set_shader_parameter("shot", _shot.get_texture())
	var o := cam.global_transform
	var far: float = -(o.affine_inverse() * (p.ground() + Vector3(0, 0.8, 0))).z + 0.75
	var asp := vp.x / vp.y
	_pane.global_transform = Transform3D(o.basis, o.origin - o.basis.z * far)
	_pane_m.set_shader_parameter("down", o.basis.inverse() * Vector3.DOWN)
	_pane_m.set_shader_parameter("floor_d", _pane.global_position.y - p.y - 0.06)
	_pane.mesh = _break(cam, asp, tall * far)

## 一整面玻璃沿著裂口切開，太大的再補幾刀。座標：x -asp~asp、y -1~1
func _break(cam: Camera3D, asp: float, k: float) -> ArrayMesh:
	var vp := Vector2(get_viewport().size)
	var segs: Array = []      # 真的砍過的地方，只有這些邊會亮
	var all: Array = [PackedVector2Array([Vector2(-asp, -1), Vector2(asp, -1), Vector2(asp, 1), Vector2(-asp, 1)])]
	var to := func(v: Vector3) -> Vector2:
		var q := cam.unproject_position(v) / vp * 2.0 - Vector2.ONE
		return Vector2(q.x * asp, -q.y) / _wide
	for i in CUTS:
		var a: Vector3 = _axis[i][0] - _axis[i][1] * 0.3
		var b: Vector3 = _axis[i][0] + _axis[i][1] * 0.3
		if not cam.is_position_behind(a) and not cam.is_position_behind(b):
			var u: Vector2 = to.call(a)
			var w: Vector2 = to.call(b)
			if u.distance_to(w) > 0.05:
				var far := (w - u) * 1.17      # 上面只取了刀痕中間六成的一半，補回全長
				segs.append([u - far, w + far])
				all = _split(all, u, (w - u).orthogonal().normalized(), 0.0)
	for i in 3:
		all = _split(all, Vector2(randf_range(-0.5, 0.5) * asp, randf_range(-0.5, 0.5)), Vector2.from_angle(randf() * TAU), 0.10)
		all = _split(all, Vector2.INF, Vector2.ZERO, 0.16)
	var V := PackedVector3Array()
	var U := PackedVector2Array()
	var W := PackedVector2Array()
	var A := PackedFloat32Array()
	var B := PackedFloat32Array()
	var C := PackedColorArray()
	for g in all:
		var c := Vector2.ZERO
		for v in g:
			c += v / g.size()
		var rnd := randf()
		var ax := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-0.3, 0.3)).normalized()
		var sp := randf_range(1.6, 5.5) * (1.0 if randf() < 0.5 else -1.0)
		var wait := 0.13 * c.length() / asp + 0.05 * rnd
		for i in g.size():
			var half: Vector2 = (g[i] + g[(i + 1) % g.size()]) * 0.5
			var lit := 0.0
			for q in segs:
				if half.distance_to(Geometry2D.get_closest_point_to_segment(half, q[0], q[1])) < 0.004:
					lit = 1.0
					break
			for v in [c, g[i], g[(i + 1) % g.size()]]:
				C.append(Color(lit, 0, 0))
				V.append(Vector3(v.x, v.y, 0) * k)
				U.append(Vector2(v.x / asp * 0.5 + 0.5, 0.5 - v.y * 0.5))
				W.append(Vector2(1.0 if v == c else 0.0, rnd))
				A.append_array([c.x * k, c.y * k, 0.0, wait])
				B.append_array([ax.x, ax.y, ax.z, sp])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = V
	arr[Mesh.ARRAY_TEX_UV] = U
	arr[Mesh.ARRAY_TEX_UV2] = W
	arr[Mesh.ARRAY_COLOR] = C
	arr[Mesh.ARRAY_CUSTOM0] = A
	arr[Mesh.ARRAY_CUSTOM1] = B
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	return m

## 用一條線把多邊形切成兩半；小於 least 的不切。at 是 INF 時每一片各自從中間切
static func _split(all: Array, at: Vector2, n: Vector2, least: float) -> Array:
	var out: Array = []
	for g in all:
		var area := 0.0
		var c := Vector2.ZERO
		for i in g.size():
			area += g[i].cross(g[(i + 1) % g.size()]) * 0.5
			c += g[i] / g.size()
		var q := at
		var m := n
		if at == Vector2.INF:
			q = c
			m = Vector2.from_angle(randf() * TAU)
		if absf(area) < least or all.size() + out.size() > 150:
			out.append(g)
			continue
		var l := PackedVector2Array()
		var r := PackedVector2Array()
		for i in g.size():
			var a: Vector2 = g[i]
			var b: Vector2 = g[(i + 1) % g.size()]
			var da := (a - q).dot(m)
			var db := (b - q).dot(m)
			if da >= 0.0:
				l.append(a)
			else:
				r.append(a)
			if (da > 0.0 and db < 0.0) or (da < 0.0 and db > 0.0):
				var h := a.lerp(b, da / (da - db))
				l.append(h)
				r.append(h)
		for z in [l, r]:
			if z.size() >= 3:
				out.append(z)
	return out

## 運鏡。回傳 [目標（高度、俯仰、距離、視角、側移、轉角、傾斜）, 快慢]
func lens(p, pitch: float, dist: float) -> Array:
	match p.iai_p:
		0:
			var c: float = p.iai_c
			return [[1.25, 0.34 - pitch, 6.6 + 1.8 * c - dist, 8.0 * c, 0.55, 0.0, 0.0], 5.0]      # 在背後往前看，隨範圍拉遠，看得到圈內有誰
		1:
			return [[1.35, 0.24 - pitch, 3.2 + 1.5 * _now - dist, 8.0, 0.0, -0.30 + 0.60 * _now, _kick * 90.0], 10.0]
	if p._clicked:
		return [[1.5, 0.20 - pitch, 1.8, 6.0, 0.4, 0.25, 0.0], 3.2]
	return [[0.85, 0.17 - pitch, 4.1 - dist, 2.0, 0.75, 0.50, -1.5], 11.0]
