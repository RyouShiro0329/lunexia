class_name SkillTree
extends Control
## 可以上下捲動的技能樹：圓形節點、分岔再合流的線、每個階段一種顏色。一次畫一頁（通用，或某一個職業）。
## 這是舊版的樣子；換成兩條路線的職業用 SkillGrid，全部換完之後這個就可以拿掉。

signal picked(id: String)

const R := {"p": 17.0, "a": 22.0, "x": 19.0, "c": 25.0}      ## 各種節點的半徑

var growth: Growth
var weapon := "dao"
var job := -1                    ## -1 是通用頁
var sel := ""
var fs := 12
var tops := {}                   ## 階段 -> 標題在哪個高度，跳階段用
var _at := {}
var _down := Vector2.INF

func setup(g: Growth, w: String, j: int, wide: float, p_fs: int) -> void:
	growth = g
	weapon = w
	job = j
	fs = p_fs
	mouse_filter = Control.MOUSE_FILTER_PASS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var u := fs / 12.0
	var gx := minf(wide / 5.0, 90 * u)
	var x0 := (wide - gx * 4.0) / 2.0
	var y := 4 * u
	tops.clear()
	_at.clear()
	var rows := {}
	for id in Arts.page(w, j):
		var n := Arts.node(w, id)
		rows[n.stage] = maxi(rows.get(n.stage, 0), n.row)
	for s in rows:
		tops[s] = y
		for id in Arts.page(w, j):
			var n := Arts.node(w, id)
			if n.stage == s:
				_at[id] = Vector2(x0 + n.x * gx, y + (50 + n.row * 84) * u)
		y += (50 + rows[s] * 84 + 54) * u
	custom_minimum_size = Vector2(wide, y)
	queue_redraw()

## 這個節點在哪個高度，捲過去用
func height_of(id: String) -> float:
	return _at[id].y if _at.has(id) else 0.0

func _gui_input(ev: InputEvent) -> void:
	if not (ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT):
		return
	if ev.pressed:
		_down = ev.global_position
	elif _down != Vector2.INF and ev.global_position.distance_to(_down) < fs:      # 手指有滑動就是在捲頁
		for id in _at:
			if _near(id, ev.position):
				sel = id
				Sfx.play("ui")
				picked.emit(id)
				queue_redraw()
				return

## 這個位置算不算點到這一格
func _near(id: String, p: Vector2) -> bool:
	return p.distance_to(_at[id]) < 31 * fs / 12.0

func _level(id: String) -> int:
	return growth.level(id) if growth.main == weapon else 0

func _draw() -> void:
	var u := fs / 12.0
	var font := UiTheme.font
	var ink := Color(0.03, 0.03, 0.026)
	var stages := tops.keys()
	for i in stages.size():
		var s: int = stages[i]
		var col: Color = Arts.COL[s]
		var y: float = tops[s]
		var h: float = (tops[stages[i + 1]] if i + 1 < stages.size() else size.y) - y - 4 * u
		var open: bool = growth.lv(weapon) >= Arts.GATE[s]
		draw_rect(Rect2(0, y, size.x, h), Color(col, 0.075 if open else 0.03))
		draw_rect(Rect2(0, y, 2 * u, h), Color(col, 0.75 if open else 0.3))
		var name: String = Arts.STAGE[s] if job < 0 else "%s　%s" % [Arts.STAGE[s], Arts.W[weapon].jobs[job].names[s - 1]]
		draw_string(font, Vector2(9 * u, y + 15 * u), name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col.lightened(0.25 if open else 0.0))
		if not open:
			var t := "熟練度 %d 開放" % Arts.GATE[s]
			draw_string(font, Vector2(size.x - 8 * u - font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, y + 15 * u), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(UiTheme.DIM, 0.8))
	for id in _at:
		var to: Vector2 = _at[id]
		for k in Arts.node(weapon, id).pre:
			var from: Vector2 = _at[k]
			from.y += (R[Arts.node(weapon, k).kind] + 21) * u      # 從名稱下面接出去，線才不會壓到字
			var lit: bool = _level(k) > 0 and _level(id) > 0
			var col := Color(UiTheme.LIT, 0.85) if lit else Color(UiTheme.LINE, 0.45)
			var w := (1.6 if lit else 1.0) * u
			var my: float = to.y - 31 * u
			if absf(from.x - to.x) < 1.0:
				draw_line(from, to, col, w)
			else:
				draw_polyline(PackedVector2Array([from, Vector2(from.x, my), Vector2(to.x, my), to]), col, w)
	for id in _at:
		var n := Arts.node(weapon, id)
		var c: Vector2 = _at[id]
		var lv := _level(id)
		var core: bool = n.kind == "c"
		var r: float = R[n.kind] * u
		var col: Color = Arts.COL[n.stage]
		var open: bool = lv > 0 or growth.main == weapon and growth.why(id) == ""
		draw_circle(c, r + 1.5 * u, Color(ink, 0.95))
		draw_circle(c, r, Color(col.darkened(0.62), 0.95) if lv > 0 else Color(0.09, 0.085, 0.075, 0.95))
		draw_arc(c, r, 0, TAU, 40, Color(UiTheme.LIT if core and lv > 0 else (col.lightened(0.15) if lv > 0 else (UiTheme.GOLD if open else UiTheme.LINE)), 1.0 if open else 0.45), 1.5 * u, true)
		if core:
			draw_arc(c, r - 3.5 * u, 0, TAU, 40, Color(UiTheme.GOLD, 0.5 if lv > 0 else 0.25), 1.0 * u, true)
		elif n.kind == "x":      # 進階：外面多一圈尖角
			for i in 4:
				var a := i * PI / 2 + PI / 4
				var d := Vector2.from_angle(a)
				draw_line(c + d * (r + 1.5 * u), c + d * (r + 5 * u), Color(col.lightened(0.2), 0.9 if lv > 0 else 0.4), 2.0 * u)
		UiTheme.icon(self, Arts.icon_of(weapon, id), c, r * 0.72, UiTheme.INK if lv > 0 else Color(UiTheme.DIM, 0.8 if open else 0.45))
		if id == sel:
			draw_arc(c, r + 5 * u, 0, TAU, 44, UiTheme.LIT, 2.0 * u, true)
		# 等級
		if lv > 0:
			var s := str(lv)
			var w := maxf(font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, 8 * u) + 6 * u
			var top: bool = lv >= Arts.TOP[n.kind]
			draw_rect(Rect2(c.x - w / 2, c.y + r - 7 * u, w, 13 * u), Color(ink, 0.95))
			draw_rect(Rect2(c.x - w / 2, c.y + r - 7 * u, w, 13 * u), Color(UiTheme.LIT if top else UiTheme.LINE, 0.9), false, 1.0 * u)
			draw_string(font, Vector2(c.x - w / 2, c.y + r + 4 * u), s, HORIZONTAL_ALIGNMENT_CENTER, w, fs, UiTheme.LIT if top else UiTheme.INK)
		# 帶在哪一格
		var k: int = growth.slots().find(id) if growth.main == weapon else -1
		if k >= 0 or growth.main == weapon and growth.core() == id:
			var p := c + Vector2(r * 0.80, -r * 0.80)
			draw_circle(p, 7.5 * u, UiTheme.LIT)
			draw_string(font, p + Vector2(-8 * u, 4.2 * u), str(k + 1) if k >= 0 else "核", HORIZONTAL_ALIGNMENT_CENTER, 16 * u, fs, Color("1a1712"))
		var nw := font.get_string_size(n.name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var np := c + Vector2(-nw / 2, r + 18 * u)
		draw_string_outline(font, np, n.name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(3 * u), Color(ink, 0.9))
		draw_string(font, np, n.name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiTheme.INK if lv > 0 else Color(UiTheme.DIM, 0.9 if open else 0.65))
