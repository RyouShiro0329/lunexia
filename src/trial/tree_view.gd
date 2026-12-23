extends Control
## 試作（可丟棄）：可以上下捲動的技能樹。圓形節點、分岔再合流的線、每個階段一種顏色。

const Look := preload("res://src/trial/look.gd")
const Arts := preload("res://src/trial/arts.gd")
signal picked(id: String)

var book
var tree := "dao"
var sel := ""
var fs := 12
var tops: Array = []             ## 每個階段的標題在哪個高度，跳階段用
var _at := {}
var _down := Vector2.INF

func setup(p_book, p_tree: String, w: float, p_fs: int) -> void:
	book = p_book
	tree = p_tree
	fs = p_fs
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_filter = Control.MOUSE_FILTER_PASS
	var u := fs / 12.0
	var gx := minf(w / 5.0, 92 * u)
	var x0 := (w - gx * 5.0) / 2.0 + gx / 2.0
	var y := 6 * u
	tops.clear()
	_at.clear()
	for t in 4:
		var l: Array = Arts.TREES[tree].nodes.filter(func(n): return n[2] == t)
		tops.append(y)
		if l.is_empty():
			continue
		var rows := 0
		for n in l:
			rows = maxi(rows, n[4])
			_at[n[0]] = Vector2(x0 + n[3] * gx, y + (52 + n[4] * 90) * u)
		y += (52 + rows * 90 + 56) * u
	custom_minimum_size = Vector2(w, y)
	queue_redraw()

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			_down = ev.global_position
		elif _down != Vector2.INF and ev.global_position.distance_to(_down) < fs:
			for id in _at:
				if ev.position.distance_to(_at[id]) < 30 * fs / 12.0:
					sel = id
					Sfx.play("ui")
					picked.emit(id)
					queue_redraw()

func _draw() -> void:
	var u := fs / 12.0
	var font := UiTheme.font
	var sides: Array = Arts.TREES[tree].get("sides", ["", ""])
	for t in 4:
		var l: Array = Arts.TREES[tree].nodes.filter(func(n): return n[2] == t)
		if l.is_empty():
			continue
		var col: Color = Arts.TIER_COL[t]
		var y: float = tops[t]
		var end := size.y
		for k in range(t + 1, 4):
			if tops[k] > y:
				end = tops[k]
				break
		draw_rect(Rect2(0, y, size.x, end - y - 4 * u), Color(col, 0.07))
		draw_rect(Rect2(0, y, 2 * u, end - y - 4 * u), Color(col, 0.75))
		draw_string(font, Vector2(9 * u, y + 15 * u), Arts.TIER[t], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col.lightened(0.25))
		if t == 2 and l.any(func(n): return n[8] != "") and sides[0] != "":
			for k in 2:
				var s: String = sides[k]
				var sw := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				draw_string(font, Vector2(size.x * (0.30 if k == 0 else 0.76) - sw / 2, y + 15 * u), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Look.DIM)
	for n in Arts.TREES[tree].nodes:
		var to: Vector2 = _at[n[0]]
		for k in n[6]:
			if not _at.has(k):
				continue
			var from: Vector2 = _at[k]
			from.y += (45 if Arts.node(k)[5] != "p" else 38) * u      # 從名稱下面接出去，線才不會壓到字
			var lit: bool = book.level(k) > 0 and book.level(n[0]) > 0
			var col := Color(Look.LIT, 0.85) if lit else Color(Look.LINE, 0.45)
			var w := (1.6 if lit else 1.0) * u
			var my := to.y - 33 * u
			if absf(from.x - to.x) < 1.0:
				draw_line(from, to, col, w)
			else:
				draw_polyline(PackedVector2Array([from, Vector2(from.x, my), Vector2(to.x, my), to]), col, w)
	for n in Arts.TREES[tree].nodes:
		var id: String = n[0]
		var c: Vector2 = _at[id]
		var lv: int = book.level(id)
		var core: bool = n[5] == "c"
		var r := (25.0 if core else (22.0 if n[5] == "a" else 17.0)) * u
		var col: Color = Arts.TIER_COL[n[2]]
		var open: bool = lv > 0 or not book.free and book.why(id) == ""
		draw_circle(c, r + 1.5 * u, Color(0.03, 0.03, 0.026, 0.95))
		draw_circle(c, r, Color(col.darkened(0.62), 0.95) if lv > 0 else Color(0.09, 0.085, 0.075, 0.95))
		draw_arc(c, r, 0, TAU, 40, Color(Look.LIT if core and lv > 0 else (col.lightened(0.15) if lv > 0 else (Look.GOLD if open else Look.LINE)), 1.0 if open else 0.45), 1.5 * u, true)
		if core:
			draw_arc(c, r - 3.5 * u, 0, TAU, 40, Color(Look.GOLD, 0.5 if lv > 0 else 0.25), 1.0 * u, true)
		Look.icon(self, id, c, r * 0.74, Look.INK if lv > 0 else Color(Look.DIM, 0.75 if open else 0.4))
		if id == sel:
			draw_arc(c, r + 5 * u, 0, TAU, 44, Look.LIT, 2.0 * u, true)
		if Arts.ARTS.has(id) and lv > 0 and id != "rift":      # 強化段數
			for i in 3:
				draw_circle(c + Vector2((i - 1) * 8 * u, r + 1 * u), 3.2 * u, Color(0.03, 0.03, 0.026))
				draw_circle(c + Vector2((i - 1) * 8 * u, r + 1 * u), 2.2 * u, Look.LIT if i < lv else Color("4a4232"))
		var k: int = book.slots().find(id)
		if k >= 0 or book.core == id:
			var p := c + Vector2(r * 0.78, -r * 0.78)
			draw_circle(p, 7.5 * u, Look.LIT)
			var s := str(k + 1) if k >= 0 else "核"
			var sw := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(font, p + Vector2(-sw / 2, 4.2 * u), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("1a1712"))
		var nw := font.get_string_size(n[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var np := c + Vector2(-nw / 2, r + 15 * u)
		draw_string_outline(font, np, n[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(3 * u), Color(0.03, 0.03, 0.026, 0.9))
		draw_string(font, np, n[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Look.INK if lv > 0 else Color(Look.DIM, 0.8))
