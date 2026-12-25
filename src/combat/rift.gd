class_name Rift
extends Node3D
## 次元斬的畫面：聚氣線、暗幕、球殼、滿場斬光、收刀後碎開。時間走真實秒數，不受世界變慢影響。
## 流程與傷害在 PlayerActor 的 iai 狀態，這裡只看它的階段來演出。

const LINES := 64
const FLOW := 30
var world
var gloom := 0.0                 ## 暗幕
var cut := 0.0                   ## 畫面被切開錯位的程度（調色著色器用）
var seams := 0.0                 ## 畫面上有幾道裂縫
var flash := 0.0                 ## 白光
var neg := 0.0                   ## 負片的一瞬間
var bars := 0.0                  ## 電影黑邊與介面淡出
var title := 0.0                 ## 招式名稱的透明度
var charge := PlayerActor.IAI_CHARGE      ## 蓄滿要幾秒
var far := PlayerActor.IAI_R1      ## 蓄滿的範圍（公尺）
var strict := false              ## 次元斬一定要蓄滿才放得出來；沒滿就鬆手或中途被打斷就是施放失敗，扣一半劍勢
var solo := false                ## 收尾只響碎開那一聲，後面 12 下連打、命中、倒下與拔刀都不出聲
var quiet := 0.0                 ## 碎開之後還要安靜幾秒（solo 才用到）
var _now := 0.0
var _brk := -1.0
var _on := false
var _cuts: Array = []            ## 每道斬光出現的時間與位置，用來排殘影與星芒
var _ci := 0
var _dust := 0.0
var _gleam := false
var _center := Vector2.ZERO
var _r := 10.0
var _mm := MultiMesh.new()
var _line := ShaderMaterial.new()
var _dome := MeshInstance3D.new()
var _dome_m := ShaderMaterial.new()
var _dark := MeshInstance3D.new()
var _dark_m := ShaderMaterial.new()
var _ring := GroundRing.new()

func _init(w) -> void:
	world = w
	_line.shader = preload("res://shaders/rift_line.gdshader")
	_line.render_priority = 20
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	q.subdivide_width = 14      # 彎月形要分段才彎得起來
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
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 28
	s.rings = 14
	_dome.mesh = s
	_dome_m.shader = preload("res://shaders/rift_dome.gdshader")
	_dome_m.render_priority = 18
	_dome.material_override = _dome_m
	_dark.mesh = q
	_dark_m.shader = preload("res://shaders/gloom.gdshader")
	_dark_m.render_priority = -100
	_dark.material_override = _dark_m
	_dark.custom_aabb = AABB(Vector3(-500, -500, -500), Vector3(1000, 1000, 1000))
	for x in [_dome, _dark]:
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(x)
	add_child(_ring)

## 範圍（公尺）
func reach(p) -> float:
	return lerpf(PlayerActor.IAI_R0, PlayerActor.IAI_R1, p.iai_c)

## 開始蓄力
func begin(p) -> void:
	_on = true
	visible = true
	_now = 0.0
	_brk = -1.0
	_cuts.clear()
	_ci = 0
	_center = p.pos
	_gleam = false
	for i in LINES:
		_mm.set_instance_custom_data(i, Color(1e6, 0, 0, 0))
	var hilt: Vector3 = p.ground() + Vector3(0, 0.55, 0)
	for i in FLOW:      # 從四周往刀柄收束的線
		var a := randf() * TAU
		var o := Vector3(cos(a), randf_range(-0.05, 0.9), sin(a)).normalized() * randf_range(2.6, 6.0)
		_mm.set_instance_transform(LINES + i, _along(hilt + o, hilt))
		_mm.set_instance_custom_data(LINES + i, Color(0, randf(), randf_range(0.05, 0.12), 1))
	_ring.show_at(p.ground(), PlayerActor.IAI_R1, 2, Vector3(0.78, 0.81, 0.87))

static func _along(a: Vector3, b: Vector3) -> Transform3D:
	var d := b - a
	var up := Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT
	var z := d.cross(up).normalized()
	return Transform3D(Basis(d, z.cross(d).normalized(), z), (a + b) * 0.5)

## 出手：排好每一道斬光。愈後面愈密
func slash(p, r: float) -> void:
	_r = r
	_now = 0.0
	neg = 1.0
	flash = 0.6
	for e in world.enemies:      # 時間停住前先把受擊閃白清掉，不然會一路白到底
		e.flash = 0.0
		e.rig_mesh().mat.set_shader_parameter("hit", 0.0)
	for o in world.players:
		o.rig_flash = 0.0
		for m in o.body.all_mats():
			m.set_shader_parameter("hit", 0.0)
	var mid: Vector3 = p.ground() + Vector3(p.dir.x, 0, p.dir.y) * r * 0.38
	for i in LINES:
		var a := randf() * TAU
		var k := sqrt(randf()) * r * 0.72
		var c := mid + Vector3(cos(a) * k, randf_range(0.4, 4.6), sin(a) * k)
		var b := randf() * TAU
		var tilt := randf_range(-0.75, 0.75)
		var arc := i % 5 == 2                 # 每五道有一道是彎月
		var big := i % 9 == 4                 # 每九道有一道橫貫全場
		if arc:
			tilt *= 0.5
			c.y = randf_range(0.9, 2.6)
		var d := Vector3(cos(b) * cos(tilt), sin(tilt), sin(b) * cos(tilt)) * (randf_range(3.0, 5.0) if arc else (randf_range(11.0, 15.0) if big else randf_range(4.5, 9.5)))
		var at := 0.10 + 0.86 * pow(float(i) / LINES, 0.75)
		_mm.set_instance_transform(i, _along(c - d, c + d))
		_mm.set_instance_custom_data(i, Color(at, randf(), randf_range(0.7, 1.3) if arc else (0.42 if big else randf_range(0.12, 0.30)), -randf_range(0.18, 0.34) if arc else 0.0))
		_cuts.append([at, Vector2(c.x, c.z)])

## 收刀喀聲：全部碎開
func shatter(p) -> void:
	_brk = 0.0
	flash = 0.8
	cut = 0.085
	seams = 7.0
	_ring.show_at(p.ground(), _r, 2, Vector3(0.84, 0.87, 0.92))
	for i in 40:
		var a := randf() * TAU
		var k := randf() * _r
		var q := Vector3(p.pos.x + cos(a) * k, p.y + randf_range(0.5, 4.0), p.pos.y + sin(a) * k)
		world.fx.add(q, Vector3(cos(a) * 3.0, randf_range(0.5, 4.0), sin(a) * 3.0), randf_range(0.05, 0.16), randf_range(0.5, 1.2), IaiCombo.SILVER, -9.0, 0.0, 0.0, false)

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
	_ring.done()
	visible = false

func step(dt: float) -> void:
	var p = world.players[0] if world.players.size() > 0 else null
	var act: bool = _on and p != null and p.state == "iai"
	var ph: int = p.iai_p if act else -1
	var c: float = p.iai_c if act else 0.0
	_now += dt
	flash = maxf(0.0, flash - dt * (5.0 if _brk < 0.0 else 3.6))
	neg = maxf(0.0, neg - dt * 11.0)
	if _brk >= 0.0:
		_brk += dt / 0.7
		cut = 0.085 * pow(maxf(0.0, 1.0 - _brk * 1.1), 2.0)
	match ph:
		0:
			gloom = move_toward(gloom, 0.26 + 0.24 * c, dt * 1.6)
			if c >= 1.0 and not _gleam:      # 蓄滿：刀鐔一閃
				_gleam = true
				world.fx.gleam(p.hilt())
				Game.buzz(25)
			bars = move_toward(bars, 0.55, dt * 3.0)
			cut = 0.0
			seams = 0.0
			_ring.progress(reach(p) / PlayerActor.IAI_R1)
			_dust -= dt
			if _dust < 0.0:      # 塵土與光點往上飄
				_dust = 0.03
				var a := randf() * TAU
				var k := randf_range(0.8, 4.0 + 4.0 * c)
				var x: float = p.pos.x + cos(a) * k
				var z: float = p.pos.y + sin(a) * k
				world.fx.add(Vector3(x, Forest.height(x, z) + 0.05, z), Vector3(-sin(a) * 1.2, randf_range(1.2, 3.0 + 2.0 * c), cos(a) * 1.2), randf_range(0.04, 0.10), randf_range(0.4, 0.9), IaiCombo.SILVER, 0.0, 0.0, 0.0, false)
		1:
			gloom = move_toward(gloom, 0.80, dt * 6.0)
			bars = move_toward(bars, 1.0, dt * 5.0)
			seams = minf(6.0, floorf(_now * 6.5))
			cut = 0.004 + 0.010 * absf(sin(_now * 37.0)) * float(_now < 1.0)
			while _ci < _cuts.size() and _cuts[_ci][0] <= _now:
				var e: Array = _cuts[_ci]
				_ci += 1
				if _ci % 3 == 0:
					p.echo(e[1])
				if _ci % 2 == 0:
					world.rift_spark(p, _r, _ci)
		2:
			gloom = move_toward(gloom, 0.40 if _brk < 0.0 else 0.0, dt * (1.2 if _brk < 0.0 else 2.4))
			bars = move_toward(bars, 1.0 if _brk < 0.35 else 0.0, dt * 4.0)
			if _brk < 0.0:
				cut = 0.0045
			title = move_toward(title, 1.0 if p.t > 0.25 and _brk < 0.5 else 0.0, dt * 3.5)
		_:
			gloom = move_toward(gloom, 0.0, dt * 3.0)
			bars = move_toward(bars, 0.0, dt * 4.0)
			title = move_toward(title, 0.0, dt * 4.0)
			if _brk < 0.0:
				cut = 0.0
				seams = 0.0
	if _ring.busy and ph != 0:
		if _brk >= 0.0 and _brk < 0.7:
			_ring.progress(1.0 - pow(1.0 - _brk / 0.7, 3.0))
		else:
			_ring.done()
	var dome := 0.0
	if ph == 1:
		dome = smoothstep(0.0, 0.12, _now)
	elif ph == 2:
		dome = 0.55 if _brk < 0.0 else 0.55 * maxf(0.0, 1.0 - _brk * 3.0)
	_dome.visible = dome > 0.01
	if _dome.visible:
		var s := _r * (1.0 - pow(1.0 - minf(1.0, (_now if ph == 1 else 1.0) / 0.22), 3.0)) * (1.0 + 0.25 * maxf(0.0, _brk))
		_dome.position = Vector3(p.pos.x, p.y, p.pos.y)
		_dome.scale = Vector3.ONE * maxf(0.01, s)
		_dome_m.set_shader_parameter("k", dome)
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
