class_name Hud
extends Control
## 戰鬥中的資訊：生命、耐力、經驗、武器與彈藥、敵人血條、飄字、方向箭頭、橫幅。全部直接畫。

var view: PixelView
var world: GameWorld
var player: PlayerActor
var fs := 12
var fps_text := ""
var _floats: Array = []
var _banner := ""
var _banner_t := 0.0
var _flash := 0.0

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func add_float(pos: Vector3, text: String, kind: String) -> void:
	_floats.append({"p": pos, "s": text, "k": kind, "t": 0.0})

func banner(text: String, secs: float = 2.5) -> void:
	_banner = text
	_banner_t = secs

func flash() -> void:
	_flash = 1.0

func step(dt: float) -> void:
	for f in _floats:
		f.t += dt
	_floats = _floats.filter(func(f): return f.t < 0.9)
	_banner_t -= dt
	_flash = maxf(0.0, _flash - dt * 3.0)
	queue_redraw()

func _text(pos: Vector2, s: String, col: Color, size: int = 0, bg: bool = false, center: bool = false) -> float:
	var z := fs if size == 0 else size
	var w := UiTheme.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x
	if center:
		pos.x -= w / 2
	if bg:
		draw_rect(Rect2(pos + Vector2(-z * 0.3, -z * 0.95), Vector2(w + z * 0.6, z * 1.25)), Color(UiTheme.BG, 0.9))
	draw_string(UiTheme.font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, col)
	return w

func _draw() -> void:
	if player == null or world == null:
		return
	var u := fs / 12.0
	var S := size
	if _flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, S), Color(0.7, 0.15, 0.1, _flash * 0.45))
	# 敵人血條
	var near = null
	var nd := 1e9
	for e in world.enemies:
		if not e.alive():
			continue
		var d: float = e.pos.distance_to(player.pos)
		if d < nd:
			nd = d
			near = e
		var pr: Array = view.project(e.head_pos())
		if pr[1] and d < 26.0 and (e.hp < e.max_hp or e.state != "roam"):
			var p: Vector2 = pr[0]
			var bw := 44.0 * u
			var r := Rect2(p + Vector2(-bw / 2, 0), Vector2(bw, 6 * u))
			if e.warning():
				draw_rect(r.grow(2 * u), UiTheme.YELLOW)
			draw_rect(r, UiTheme.BG)
			draw_rect(Rect2(r.position + Vector2(u, u), Vector2((bw - 2 * u) * e.hp / e.max_hp, 4 * u)), UiTheme.RED)
	# 指向最近敵人的箭頭
	if near != null:
		var pr: Array = view.project(near.head_pos())
		if not pr[1] or nd > 24.0:
			var f := Vector2(sin(player.input.cam_yaw), cos(player.input.cam_yaw))
			var dv: Vector2 = (near.pos - player.pos) / maxf(nd, 0.01)
			var a := atan2(-(dv.x * f.y - dv.y * f.x), dv.x * f.x + dv.y * f.y)
			var c: Vector2 = S / 2 + Vector2(sin(a), -cos(a)) * minf(S.x, S.y) * 0.36
			var x := Transform2D(a, c)
			draw_colored_polygon(PackedVector2Array([x * Vector2(0, -12 * u), x * Vector2(9 * u, 8 * u), x * Vector2(-9 * u, 8 * u)]), UiTheme.RED)
	# 飄字
	for f in _floats:
		var pr: Array = view.project(f.p + Vector3(0, f.t * 1.1, 0))
		if pr[1]:
			var col: Color = {"y": UiTheme.YELLOW, "d": UiTheme.DIM, "g": UiTheme.GREEN}.get(f.k, UiTheme.INK)
			_text(pr[0], f.s, col, 0, true, true)
	# 左上：生命、耐力、經驗
	var pf := player.profile
	var x0 := 8 * u
	var y0 := 8 * u
	var bw := minf(220 * u, S.x * 0.4)
	draw_rect(Rect2(x0, y0, bw + 12 * u, 46 * u), Color(UiTheme.BG, 0.85))
	draw_rect(Rect2(x0, y0, bw + 12 * u, 46 * u), UiTheme.LINE, false, 2 * u)
	draw_rect(Rect2(x0 + 6 * u, y0 + 6 * u, bw, 10 * u), Color("3a342a"))
	draw_rect(Rect2(x0 + 6 * u, y0 + 6 * u, bw * clampf(player.hp / pf.max_hp(), 0, 1), 10 * u), UiTheme.RED)
	draw_rect(Rect2(x0 + 6 * u, y0 + 20 * u, bw, 10 * u), Color("3a342a"))
	draw_rect(Rect2(x0 + 6 * u, y0 + 20 * u, bw * clampf(player.st / pf.max_st(), 0, 1), 10 * u), UiTheme.YELLOW)
	if player.st < 14.0:
		draw_rect(Rect2(x0 + 6 * u, y0 + 20 * u, bw, 10 * u), UiTheme.RED, false, 2 * u)
	draw_rect(Rect2(x0 + 6 * u, y0 + 34 * u, bw, 5 * u), Color("3a342a"))
	draw_rect(Rect2(x0 + 6 * u, y0 + 34 * u, bw * clampf(float(pf.xp) / Skills.xp_need(pf.level), 0, 1), 5 * u), UiTheme.OLIVE)
	# 等級、武器、彈藥
	var w := player.wdef()
	var line := "等級 %d　%s" % [pf.level, w.name]
	if w.has("ammo"):
		line += "　%s %d" % [Items.name_of(w.ammo), pf.count(w.ammo)]
		if w.type == "gun":
			line += "（已裝填）" if player.is_loaded() else "（未裝填）"
	elif player.has_shield():
		line += "＋盾"
	_text(Vector2(x0 + 4 * u, y0 + 46 * u + fs * 1.2), line, UiTheme.INK, 0, true)
	if pf.attr_pts > 0 or pf.skill_pts > 0:
		_text(Vector2(x0 + 4 * u, y0 + 46 * u + fs * 2.6), "有未分配的點數，打開背包", UiTheme.YELLOW, 0, true)
	# 右上：敵人數
	var s := "討伐 %d/%d　%s" % [world.kills, world.enemies.size(), fps_text]
	var tw := UiTheme.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	_text(Vector2(S.x - tw - 100 * u, y0 + fs * 1.1), s, UiTheme.INK, 0, true)
	if _banner_t > 0.0:
		_text(Vector2(S.x / 2, S.y * 0.3), _banner, UiTheme.YELLOW, fs * 2, true, true)
