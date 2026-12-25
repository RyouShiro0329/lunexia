class_name SkillGrid
extends SkillTree
## 新版技能樹（主人同意過草圖）：四欄，左兩欄一條路線、右兩欄另一條，照熟練度一排一排往下開，同一欄由上往下接。
## 招式是方框、核心是雙框、被動是圓、動作是六角、二選一是菱形、覺醒是八角。裡面的尺寸都以 12 級字為準，畫的時候再乘 u。

const ROW := 80.0                ## 一排多高
const BAND := 27.0               ## 轉職橫牌連同間隔多高
const WARM := Color("7d735a")    ## 還沒學的線條
const NODE := Color(0.196, 0.173, 0.118, 0.92)
const EMPTY := Color(0.078, 0.075, 0.063, 0.88)
const LEGEND := [["a", "招式"], ["p", "被動"], ["b", "動作"], ["c", "核心"], ["s", "二選一"], ["e", "覺醒"]]
const OPENS := ["", "兩條路線的招式", "核心技能", "第四招", "核心覺醒"]      ## 橫牌上寫這一轉開放什麼。職業只有一個名字，不換名稱

var u := 1.0
var _x: Array = []               ## 四欄的中心
var _rows := {}                  ## 第幾排 -> [上緣, 熟練度]
var _left := 0.0                 ## 橫牌的左右邊
var _right := 0.0
var _foot := 0.0                 ## 圖例的上緣

func setup(g: Growth, w: String, j: int, wide: float, p_fs: int) -> void:
	growth = g
	weapon = w
	job = j
	fs = p_fs
	u = fs / 12.0
	mouse_filter = Control.MOUSE_FILTER_PASS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var room := minf(wide / u, 440.0)
	var x0 := (wide / u - room) / 2.0
	_left = x0 + 25.0
	_right = x0 + room - 1.0
	var gap := (_right - _left - 60.0) / 3.12      # 左右各留半個名稱的寬度，中間那道縫稍微寬一點
	_x = [0.0, 1.0, 2.12, 3.12].map(func(k): return _left + 30.0 + gap * k)
	var y := 2.0 if _paths().is_empty() else 86.0
	tops.clear()
	_at.clear()
	_rows.clear()
	for id in Arts.page(w, j):
		var n := Arts.node(w, id, j)
		if not _rows.has(n.row):
			if not tops.has(n.stage):
				tops[n.stage] = y * u
				y += BAND
			_rows[n.row] = [y, n.gate]
			y += ROW
		_at[id] = Vector2(_x[n.x], _rows[n.row][0] + 22.0) * u
	_foot = y
	custom_minimum_size = Vector2(wide, (y + (42.0 if _legend_wide() > _right - x0 else 24.0)) * u)
	queue_redraw()

func _near(id: String, p: Vector2) -> bool:
	var d: Vector2 = (p - _at[id]) / u
	return absf(d.x) < 31.0 and d.y > -27.0 and d.y < 48.0      # 連名稱一起算

func _paths() -> Array:
	return Arts.W[weapon].jobs[job].get("paths", []) if job >= 0 else []

func _tint(n: Dictionary) -> Color:
	return Arts.SIDE[n.side] if n.side >= 0 else Color("b9bd93")

# ---------- 畫 ----------
func _box(x: float, y: float, w: float, h: float, col: Color, line: float = 0.0) -> void:
	draw_rect(Rect2(x * u, y * u, w * u, h * u), col, line <= 0.0, line * u if line > 0.0 else -1.0)

func _wide(s: String, size: int = fs) -> float:
	return UiTheme.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x / u

## side：-1 靠左、0 置中、1 靠右
func _word(s: String, x: float, y: float, col: Color, side: int = -1, size: int = fs) -> void:
	var at := Vector2(x - (_wide(s, size) * (side + 1) / 2.0), y) * u
	draw_string_outline(UiTheme.font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, int(3 * u), Color(0.03, 0.03, 0.026, 0.85))
	draw_string(UiTheme.font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

func _shape(l: Array, c: Vector2, fill: Color, edge: Color, line: float) -> void:
	var q := PackedVector2Array(l.map(func(p): return (c + p) * u))
	draw_colored_polygon(q, fill)
	q.append(q[0])
	draw_polyline(q, edge, line * u, true)

## 各種節點的外框，k 是大小倍率
func _frame(kind: String, c: Vector2, k: float, fill: Color, edge: Color, line: float) -> void:
	match kind:
		"a", "c":
			var r := (23.0 if kind == "c" else 20.0) * k
			_box(c.x - r, c.y - r, r * 2, r * 2, fill)
			_box(c.x - r, c.y - r, r * 2, r * 2, edge, line)
			if kind == "c":
				_box(c.x - r + 4 * k, c.y - r + 4 * k, r * 2 - 8 * k, r * 2 - 8 * k, Color(edge, edge.a * 0.8), 1.0)
		"p":
			draw_circle(c * u, 17.5 * k * u, fill)
			draw_arc(c * u, 17.5 * k * u, 0, TAU, 44, edge, line * u, true)
		"b":
			_shape(range(6).map(func(i): return Vector2.from_angle(i * PI / 3.0) * 21.0 * k), c, fill, edge, line)
		"s":
			_shape([Vector2(0, -23 * k), Vector2(23 * k, 0), Vector2(0, 23 * k), Vector2(-23 * k, 0)], c, fill, edge, line)
		"e":
			var a := 10.0 * k
			var b := 24.0 * k
			_shape([Vector2(-a, -b), Vector2(a, -b), Vector2(b, -a), Vector2(b, a), Vector2(a, b), Vector2(-a, b), Vector2(-b, a), Vector2(-b, -a)], c, fill, edge, line)

func _draw() -> void:
	var lv := growth.lv(weapon)
	var mine: bool = growth.main == weapon
	_heads()
	# 中間的虛線與每一排的熟練度
	var mid: float = (_x[1] + _x[2]) / 2.0
	var last: float = _rows[_rows.keys().max()][0] + ROW - 12.0
	if job >= 0:
		draw_dashed_line(Vector2(mid, _rows[0][0]) * u, Vector2(mid, last) * u, Color(UiTheme.LINE, 0.4), u, 4 * u)
	for r in _rows:
		_word(str(_rows[r][1]), _left - 5.0, _rows[r][0] + 27.0, UiTheme.DIM if lv >= _rows[r][1] else WARM, 1)
	# 接下去的箭頭
	for id in _at:
		var n := Arts.node(weapon, id, job)
		for k in n.pre:
			var up := Arts.node(weapon, k, job)
			var on: bool = _level(id) > 0
			var ready: bool = _level(k) >= mini(n.need, up.top)
			var col: Color = Color(_tint(n), 0.85) if on else (Color(UiTheme.GOLD, 0.7) if ready else Color("5a5139", 0.6))
			var x: float = _x[n.x]
			var y0: float = _rows[up.row][0] + 68.0
			var y1: float = _rows[n.row][0] - 1.0
			if up.x != n.x:      # 核心的另一欄：從旁邊拐過去，箭頭指著核心的側面
				var out: float = 24.0 if up.x > n.x else -24.0
				var side: float = _at[id].y / u
				draw_polyline(PackedVector2Array([Vector2(_x[up.x], y0) * u, Vector2(_x[up.x], side) * u, Vector2(x + out + signf(out) * 6.0, side) * u]), col, 3 * u)
				draw_colored_polygon(PackedVector2Array([Vector2(x + out + signf(out) * 7.0, side - 5.5) * u, Vector2(x + out + signf(out) * 7.0, side + 5.5) * u, Vector2(x + out, side) * u]), Color(col, minf(1.0, col.a + 0.15)))
				continue
			draw_line(Vector2(x, y0) * u, Vector2(x, y1 - 5.0) * u, col, 3 * u)
			draw_colored_polygon(PackedVector2Array([Vector2(x - 5.5, y1 - 6.0) * u, Vector2(x + 5.5, y1 - 6.0) * u, Vector2(x, y1 + 1.0) * u]), Color(col, minf(1.0, col.a + 0.15)))
	# 轉職的橫牌
	for s in tops:
		var y: float = tops[s] / u
		var open: bool = lv >= Arts.GATE[s]
		_box(_left, y, _right - _left, 21.0, Color(0.078, 0.075, 0.059, 0.96))
		_box(_left, y, _right - _left, 21.0, Color(UiTheme.LINE, 0.7 if open else 0.35), 1.0)
		_word(Arts.stage_name(weapon, s), _left + 8.0, y + 15.0, UiTheme.LIT if open else WARM)
		_word(OPENS[s] if job >= 0 else ("兩條路線都用得到" if Arts.CAST.has(weapon) else "哪個職業都用得到"), _left + 16.0 + _wide(Arts.stage_name(weapon, s)), y + 15.0, UiTheme.INK if open else WARM)
		_word("熟練度 %d%s" % [Arts.GATE[s], "" if open else " 開放"], _right - 8.0, y + 15.0, UiTheme.DIM, 1)
	for id in _at:
		_node(id, mine)
	_legend()

## 兩條路線：名稱、一句話、投了幾點、離核心覺醒還有多遠
func _heads() -> void:
	var l := _paths()
	var mid: float = (_x[1] + _x[2]) / 2.0
	var here := growth.job(weapon) == job
	var all := growth.free and here      # 先看別的職業的時候，那一頁還是沒學
	for i in l.size():
		var x: float = [_left, mid + 5.0][i]
		var w: float = [mid - 5.0, _right][i] - x
		var full := 0
		var done := false      # 這條路線的核心覺醒了沒
		for id in _at:
			var n := Arts.node(weapon, id, job)
			if n.side == i:
				full += n.top
				done = done or n.kind == "e" and _level(id) > 0
		var got := full if all else (growth.paid(i, weapon) if here else 0)
		_word(l[i][0], x, 17.0, Arts.SIDE[i], -1, fs * 3 / 2)
		_word(l[i][1], x, 36.0, UiTheme.DIM)
		_box(x, 44.0, w, 5.0, Color(0.04, 0.04, 0.035))
		_box(x + 0.6, 44.6, (w - 1.2) * minf(1.0, float(got) / full), 3.8, Arts.SIDE[i])
		_box(x, 44.0, w, 5.0, Color(UiTheme.LINE, 0.7), 0.8)
		_box(x + w * Arts.ESSENCE / full - 0.8, 41.0, 1.6, 11.0, UiTheme.LIT)
		_word("全部學會" if all else "%d／%d 點" % [got, full], x, 68.0, UiTheme.DIM)
		_word("核心已覺醒" if done else ("點數夠了" if got >= Arts.ESSENCE else "覺醒要 %d" % Arts.ESSENCE), x + w, 68.0, UiTheme.LIT if done or got >= Arts.ESSENCE else UiTheme.DIM, 1)

func _node(id: String, mine: bool) -> void:
	var n := Arts.node(weapon, id, job)
	var c: Vector2 = _at[id] / u
	var lv := _level(id)
	var on := lv > 0
	var can: bool = mine and not on and growth.why(id) == ""      # 現在就能點
	var tint := _tint(n)
	var gold: bool = n.kind == "e" and on
	var edge: Color = UiTheme.LIT if gold else (tint if on else (UiTheme.GOLD if can else WARM))
	var fill: Color = Color(0.275, 0.227, 0.118, 0.95) if gold else (NODE if on else EMPTY)
	if id == sel:      # 選到的外面多一圈亮框
		_frame(n.kind, c, 1.22, Color(UiTheme.LIT, 0.10), UiTheme.LIT, 1.6)
	_frame(n.kind, c, 1.0, fill, edge, 1.8 if on else 1.0)
	var pick := growth.picked(id) if n.kind == "s" and on else -1
	if n.kind == "s":
		if pick >= 0:
			draw_colored_polygon(PackedVector2Array([(c + Vector2(0, -22)) * u, (c + Vector2(22.0 if pick == 1 else -22.0, 0)) * u, (c + Vector2(0, 22)) * u]), Color(tint, 0.38))
		draw_line((c + Vector2(0, -23)) * u, (c + Vector2(0, 23)) * u, edge, u)
	var ink: Color = UiTheme.LIT if gold else (UiTheme.INK if on else (UiTheme.GOLD if can else Color("8d8468")))
	UiTheme.icon(self, Arts.icon_of(weapon, id), c * u, {"c": 16.0, "a": 15.5, "p": 12.5, "b": 13.0, "s": 11.5, "e": 15.0}[n.kind] * u, ink)
	# 等級條：每 5 級一道刻痕
	if n.top > 1:
		_box(c.x - 22, c.y + 24.5, 44, 4, Color(0.04, 0.04, 0.035))
		_box(c.x - 21.4, c.y + 25.1, 42.8 * minf(1.0, float(lv) / n.top), 2.8, tint)
		_box(c.x - 22, c.y + 24.5, 44, 4, edge, 0.8)
		for k in range(5, n.top, 5):
			_box(c.x - 22 + 44.0 * k / n.top - 0.8, c.y + 24.5, 1.6, 4, Color(0.04, 0.04, 0.035))
		_word(str(lv), c.x + (30.0 if n.kind == "c" else 27.0), c.y + 20.0, UiTheme.BODY if on else WARM)
	# 名稱；二選一把選到的那個點亮
	if n.kind == "s":
		var s := [n.alts[0][0], "／", n.alts[1][0]]
		var x: float = c.x - _wide("".join(s)) / 2.0
		for i in 3:
			_word(s[i], x, c.y + 42.0, UiTheme.INK if on and i == pick * 2 else (UiTheme.GOLD if can else WARM))
			x += _wide(s[i])
	else:
		_word(n.name, c.x, c.y + 42.0, ink, 0)
	# 帶在哪一格
	var k: int = growth.slots().find(id) if mine else -1
	if k >= 0 or mine and growth.core() == id:
		var p := c + Vector2(22.0, -19.0)
		draw_circle(p * u, 7.5 * u, UiTheme.LIT)
		var t := str(k + 1) if k >= 0 else "核"
		draw_string(UiTheme.font, (p + Vector2(-_wide(t) / 2.0, 4.2)) * u, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("1a1712"))

func _legend_items() -> Array:
	var here := Arts.page(weapon, job).map(func(id): return Arts.node(weapon, id, job).kind)
	return LEGEND.filter(func(e): return e[0] in here)

func _legend_wide() -> float:
	return _legend_items().reduce(func(a, e): return a + 31.0 + e[1].length() * 12.0, 0.0)

func _legend() -> void:
	var x0 := _left - 25.0
	var x := x0
	var y := _foot + 8.0
	for e in _legend_items():
		var w: float = 21.0 + e[1].length() * 12.0
		if x + w > _right:
			x = x0
			y += 18.0
		_frame(e[0], Vector2(x + 8.0, y), 0.33 if e[0] != "p" else 0.38, Color(0, 0, 0, 0.2), UiTheme.GOLD, 1.0)
		if e[0] == "s":
			_box(x + 7.5, y - 7.0, 1.0, 14.0, UiTheme.GOLD)
		_word(e[1], x + 19.0, y + 4.5, UiTheme.DIM)
		x += w + 10.0
