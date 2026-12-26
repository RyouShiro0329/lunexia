class_name MapView
extends Control
## 地圖頁的那張圖：底圖、迷霧、地名、驛站、營地、目標與自己。上北下南；用手指拖著看，放大三級。

const INK := Color("2b2013")     ## 紙上的墨色
const PAPER := Color("f3e6c4")
const POST := Color("e8894a")
const CAMP := Color("8fbf6a")

var hero: Hero
var zoom := 1.0
var center := Vector2.ZERO       ## 畫面正中央是地圖上的哪裡（公尺）
var _fs := 12
var _tex: Texture2D
var _fog: ImageTexture
var _land: Land
var goal = null                  ## 委託的目標在哪裡，沒有就是 null
var _drag := false

func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

func setup(h: Hero, fs: int) -> void:
	hero = h
	_fs = fs
	_land = hero.world.land
	_tex = load(_land.chart)
	goal = hero.world.quest.goal()
	center = _land.chart_at.get_center()
	if _land.foggy:
		_fog = _fog_of(hero.profile.atlas, _land.id)
	custom_minimum_size.y = fs * 12
	resized.connect(_clamp)

## 迷霧：一格一個點，放大時自己變柔。沒走過的地方只隱約看得到海岸
static func _fog_of(a: Atlas, id: String) -> ImageTexture:
	var n := Atlas.SIDE
	var im := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for j in n:
		for i in n:
			im.set_pixel(n - 1 - i, n - 1 - j, Color(0.075, 0.068, 0.058, 0.0 if a.seen(id, i, j) else 0.87))
	return ImageTexture.create_from_image(im)

## 一公尺畫成幾個像素。最小的時候剛好看得到整張
func _k() -> float:
	return minf(size.x, size.y) / _land.chart_at.size.x * zoom

## 地圖上的一點畫在哪裡：東邊是 x 的負方向，所以左右相反
func to_px(p: Vector2) -> Vector2:
	return size / 2 + (center - p) * _k()

func zoom_by(k: float) -> void:
	var was := zoom
	zoom = clampf(zoom * k, 1.0, 4.0)
	if was == 1.0 and zoom > 1.0:      # 從全圖放大：先看自己附近
		center = _me()
	_clamp()

func home() -> void:
	zoom = maxf(zoom, 2.0)
	center = _me()
	_clamp()

## 自己在圖上的位置。在礦坑裡就畫在洞口
func _me() -> Vector2:
	return hero.pos if hero.pos.x < Cave.X0 else _land.portal

## 不讓圖被拖出框外
func _clamp() -> void:
	var r := _land.chart_at
	var half := size / 2 / _k()
	for i in 2:
		var room: float = maxf(0.0, r.size[i] / 2 - half[i])
		center[i] = clampf(center[i], r.get_center()[i] - room, r.get_center()[i] + room)
	queue_redraw()

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		_drag = ev.pressed
		accept_event()
	elif ev is InputEventMouseMotion and _drag:
		center += ev.relative / _k()
		_clamp()
		accept_event()

func _name(at: Vector2, s: String, col: Color) -> void:
	var z := _fs
	var w := UiTheme.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x
	var p := Vector2(clampf(at.x - w / 2, 2.0, maxf(2.0, size.x - w - 2.0)), at.y)
	draw_string_outline(UiTheme.font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, maxi(3, _fs / 3), Color(INK, 0.92))
	draw_string(UiTheme.font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, col)

func _draw() -> void:
	if not is_instance_valid(_land):      # 換過地圖，上次那一頁還沒刪掉的那一格
		return
	var u := _fs / 12.0
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.075, 0.09, 0.92))
	var r := _land.chart_at
	draw_texture_rect(_tex, Rect2(to_px(r.end), r.size * _k()), false)
	if _fog != null:
		var half := Vector2.ONE * Atlas.CELL * Atlas.SIDE / 2.0
		draw_texture_rect(_fog, Rect2(to_px(half), half * 2.0 * _k()), false)
	var a: Atlas = hero.profile.atlas
	for q in _land.posts():
		if a.has(_land.id, "post", q[0]):
			UiTheme.gem(self, to_px(q[1]), 3.4 * u, POST)
	var camp: Dictionary = hero.world.quest.camp
	if camp.get("map", "") == _land.id:
		var p := to_px(Vector2(camp.x, camp.z))
		UiTheme.gem(self, p, 4.0 * u, CAMP)
		_name(p + Vector2(0, 14 * u), "營地", CAMP.lightened(0.45))
	for k in _land.places:
		if a.has(_land.id, "found", k) or not _land.foggy:
			_name(to_px(_land.places[k][1]) + Vector2(0, -7 * u), _land.places[k][0], PAPER)
	if goal != null and goal.x < Cave.X0:
		var p := to_px(Vector2(goal.x, goal.z))
		draw_arc(p, 8 * u, 0, TAU, 24, Color(UiTheme.GOLD, 0.9), 1.5 * u, true)
		UiTheme.gem(self, p, 4.2 * u, UiTheme.GOLD)
	for q in hero.world.players:
		if q != hero and q.pos.x < Cave.X0:
			draw_circle(to_px(q.pos), 2.6 * u, UiTheme.BLUE)
	var c := to_px(_me())
	var d := Vector2(-sin(hero.yaw), -cos(hero.yaw))
	var s := Vector2(-d.y, d.x)
	for e in [[11.0, INK], [8.4, UiTheme.LIT]]:      # 尖的那頭是面向
		var l: float = e[0] * u
		draw_colored_polygon(PackedVector2Array([c + d * l, c - d * l * 0.62 + s * l * 0.66, c - d * l * 0.28, c - d * l * 0.62 - s * l * 0.66]), e[1])
	draw_rect(Rect2(Vector2.ZERO, size), Color(UiTheme.LINE, 0.8), false, maxf(1.0, u))
	var n := Vector2(14 * u, 6 * u)      # 左上角的指北：小三角底下寫「北」，不會壓到地名
	draw_colored_polygon(PackedVector2Array([n, n + Vector2(4, 7) * u, n + Vector2(-4, 7) * u]), UiTheme.LIT)
	_name(n + Vector2(0, 19 * u), "北", UiTheme.LIT)
