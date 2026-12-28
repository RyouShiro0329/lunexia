extends "res://src/core/main.gd"
## 斜俯視試玩：月霞的一小塊，鏡頭可以和現在的背後鏡頭互換。只在試玩頁用，不匯出到正式版。

const MOODS := {
	"night": {"name": "霧夜", "night": Vector3(0.26, 0.32, 0.44), "mist": Vector3(0.24, 0.30, 0.34), "thick": 0.80, "rich": 1.0, "grey": 0.45, "rise": 1.6}}

var tcam: TopCamera
var tview: TopView
var mood := "night"
var _lamps: Array = []           ## [位置, 照多遠, 顏色, 晃動]

func _ready() -> void:
	Game.settings.buddy = false
	tcam = TopCamera.new()
	cam = tcam
	super()
	_use_mood()
	_switch(true)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--top="):
			var d: Node = load("res://tools/top_driver.gd").new()
			d.main = self
			d.arg = a.get_slice("=", 1)
			add_child(d)

func _make_view() -> PixelView:
	tview = TopView.new()
	tview.mood.set_shader_parameter("noise_l", ModelLib.tex("noise"))
	return tview

func _switch(top: bool) -> void:
	tcam.on = top
	tview.use(top)
	var b := tcam.back()
	RenderingServer.global_shader_parameter_set("top", Vector4(b.x, b.y, b.z, 1.0 if top else 0.0))
	world.land.sun.directional_shadow_max_distance = 62.0 if top else 42.0
	cam.step(0.0, player, view.cam, 0.0, true)
	tview.align()

func _use_mood() -> void:
	var m: Dictionary = MOODS[mood]
	for k in ["night", "mist", "thick", "rich", "grey"]:
		tview.mood.set_shader_parameter(k, m[k])

func _title_cam(dt: float) -> void:
	if not tcam.on:
		super(dt)
		return
	cam.step(dt, player, view.cam, 0.0, true)

func _step_lamps() -> void:
	var c := tcam.focus
	var l: Array = []
	for h in world.land._halos:
		var d: float = h[0].distance_to(c)
		if d < 26.0:
			l.append([d, h])
	l.sort_custom(func(a, b): return a[0] < b[0])
	var at := PackedVector4Array()
	var col := PackedVector4Array()
	for i in 14:
		if i < l.size():
			var h: Array = l[i][1]
			var big: float = h[1]
			at.append(Vector4(h[0].x, h[0].y, h[0].z, 9.0 if big > 1.5 else 6.0))
			var q: Color = h[2]
			var s := 1.7 if big > 1.5 else 1.2
			col.append(Vector4(q.r * s, q.g * s, q.b * s, 1.0 if big > 1.5 else 0.3))
		else:
			at.append(Vector4.ZERO)
			col.append(Vector4.ZERO)
	tview.mood.set_shader_parameter("lamps", at)
	tview.mood.set_shader_parameter("tints", col)
	tview.mood.set_shader_parameter("count", mini(14, l.size()))
	var g := player.ground()
	tview.mood.set_shader_parameter("hero", Vector4(g.x, g.y, g.z, MOODS[mood].rise))

func _process(delta: float) -> void:
	tview.zoom = 1.0 / tcam.wide
	tcam.high = tview.high()
	super(delta)
	if tcam.on:
		_step_lamps()
		tview.align()
