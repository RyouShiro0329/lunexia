class_name UiTheme
## 介面外觀：近黑半透明底、暗金細線、明體、直角，照《往日餘暉》《零號病例》。
## 圖示有兩張圖集：彩色的由 tools/art/pics.sh 產生，還沒畫彩色版的用線條的（tools/art/icons.js）；字型由 tools/art/serif_font.py 裁出遊戲用到的字。

const BG := Color(0.040, 0.038, 0.034)
const GLASS := Color(0.040, 0.038, 0.034, 0.76)      ## 整頁與視窗的底：半透明，看得到後面的場景（主人 2026-12-24）
const PANEL := Color(0.060, 0.056, 0.048, 0.45)
const BOX := Color(0.094, 0.098, 0.082, 0.72)       ## 按鈕的底：比面板實一點，字才清楚
const BOX_LINE := Color("534d3e")
const SEL := Color(0.196, 0.173, 0.118, 0.86)
const LINE := Color("8d7a51")
const FINE := Color(0.553, 0.478, 0.318, 0.42)
const INK := Color("efe6cc")
const BODY := Color("d3cfc3")
const DIM := Color("a89f86")
const GOLD := Color("d2b579")
const LIT := Color("ffda91")
const RED := Color("d0705f")
const GREEN := Color("a9c98a")
const BLUE := Color("8fc3dd")
## 有質感的框用的顏色：[上緣的底, 下緣的底, 框線, 四個角的短線]。底由上往下漸暗，半透明，看得到後面
const SKIN := {
	"btn": [Color(0.165, 0.152, 0.122, 0.80), Color(0.066, 0.062, 0.052, 0.82), Color("574d38"), Color("8d7a51")],
	"hot": [Color(0.205, 0.186, 0.146, 0.84), Color(0.086, 0.080, 0.066, 0.84), Color("8d7a51"), Color("d2b579")],
	"on": [Color(0.360, 0.285, 0.150, 0.92), Color(0.130, 0.104, 0.060, 0.90), Color("b3935a"), Color("ffda91")],
	"off": [Color(0.075, 0.070, 0.060, 0.40), Color(0.050, 0.047, 0.040, 0.40), Color(0.340, 0.300, 0.220, 0.34), Color(0.340, 0.300, 0.220, 0.34)],
	"main": [Color(0.500, 0.372, 0.165, 0.95), Color(0.205, 0.150, 0.070, 0.95), Color("d2b579"), Color("ffeec2")],
	"card": [Color(0.128, 0.120, 0.098, 0.66), Color(0.058, 0.055, 0.046, 0.66), Color(0.400, 0.350, 0.240, 0.46), Color(0.620, 0.530, 0.345, 0.80)],
	"slot": [Color(0.026, 0.024, 0.020, 0.88), Color(0.118, 0.108, 0.086, 0.80), Color("574d38"), Color("8d7a51")],
	"want": [Color(0.075, 0.066, 0.044, 0.90), Color(0.205, 0.165, 0.095, 0.86), Color("d2b579"), Color("ffeec2")],
	"win": [Color(0.090, 0.084, 0.070, 0.88), Color(0.034, 0.032, 0.028, 0.88), Color("8d7a51"), Color("ffda91")],
}
const IDS := preload("res://src/ui/icon_ids.gd").IDS
const ICONS := preload("res://assets/ui/arts.png")
const COLS := 12
const SIDE := 19                 ## 整頁左右的留白
const CELL := 64
const Pic := preload("res://src/ui/pic_ids.gd")
const PICS := preload("res://assets/ui/bc_pics.webp")
const Med := preload("res://src/ui/med_ids.gd")      ## 醫療物品、材料與傷的圖示，由 tools/art/med_icons.py 產生
const MEDS := preload("res://assets/ui/med_pics.webp")
static var font: Font = preload("res://assets/fonts/serif.woff2")

## 按住時中間那一條上面的字、技能鍵上「長按」的字級
static func cue(fs: int) -> int:
	return roundi(fs * 1.25)

static func badge(fs: int) -> int:
	return maxi(9, roundi(fs * 0.92))

## 把遊戲會用到的字先畫進字型貼圖。沒先畫的話，每出現一個新字，整張貼圖都要重傳一次；每出現一個新字級，整個字型檔都要重新解開一次，手機會卡。
## 玩的時候會用到的字級都要列在這裡
static var _warmed := 0
static func warm(fs: int) -> void:
	if _warmed == fs or DisplayServer.get_name() == "headless":
		return
	_warmed = fs
	var ts := TextServerManager.get_primary_interface()
	var rid: RID = font.get_rids()[0]
	for s in [[fs, Charset.ALL + Charset.ASCII], [fs * 3 / 2, Charset.POP + Charset.ASCII], [fs * 2, Charset.BIG + Charset.ASCII], [fs * 3, Charset.TITLE], [fs * 5, "次元斬"], [cue(fs), Charset.CUE], [badge(fs), Charset.BADGE]]:
		for c in s[1]:
			var g := ts.font_get_glyph_index(rid, s[0], c.unicode_at(0), 0)
			ts.font_render_glyph(rid, Vector2i(s[0], 0), g)
			ts.font_render_glyph(rid, Vector2i(s[0], maxi(2, s[0] / 4)), g)

## 字級一律是 12 的整數倍。直拿時寬度本來就少，寧可小一級，一行至少放得下 28 個字。
## 平板與摺疊機接近正方形，照短邊算字會大得像招牌，所以長邊也要放得下 52 個字
static func font_size(area: Vector2) -> int:
	var k := floori(area.x / 340.0) if area.x < area.y else roundi(area.y / 340.0)
	return 12 * maxi(1, mini(k, floori(maxf(area.x, area.y) / 630.0)))

# ---------- 圖示 ----------
static var _pics := {}           ## 彩色圖示的名稱 -> [哪一張圖集, 在圖集裡的範圍]

## 有沒有彩色版
static func has_pic(id: String) -> bool:
	if _pics.is_empty():
		for s in [[Med, MEDS], [Pic, PICS]]:      # 兩張都有的話，用後面那張的正式美術
			for i in s[0].IDS.size():
				_pics[s[0].IDS[i]] = [s[1], Rect2(i % s[0].COLS * s[0].CELL, i / s[0].COLS * s[0].CELL, s[0].CELL, s[0].CELL).grow(-s[0].PAD)]
	return _pics.has(id)

## 圖示在哪一張圖集
static func sheet(id: String) -> Texture2D:
	return _pics[id][0] if has_pic(id) else ICONS

static func region(id: String) -> Rect2:
	if has_pic(id):
		return _pics[id][1]
	var i := maxi(0, IDS.find(id))
	return Rect2(i % COLS * CELL, i / COLS * CELL, CELL, CELL)

## 線條圖示直接染成 col；彩色圖示不染色，col 愈暗（還沒學、不能用）就愈灰暗
static func wash(id: String, col: Color) -> Color:
	if not has_pic(id):
		return col
	var k := lerpf(0.40, 1.0, smoothstep(0.55, 0.80, col.get_luminance()))
	return Color(k, k, k, clampf(col.a * 1.3, 0.0, 1.0))

## 圖示，r 是半徑。彩色圖示自己有留白，畫大一點才和線條的一樣醒目
static func icon(ci: CanvasItem, id: String, c: Vector2, r: float, col: Color) -> void:
	if has_pic(id):
		r *= 1.2
	ci.draw_texture_rect_region(sheet(id), Rect2(c - Vector2.ONE * r, Vector2.ONE * r * 2.0), region(id), wash(id, col))

static func tex(id: String) -> AtlasTexture:
	var t := AtlasTexture.new()
	t.atlas = sheet(id)
	t.region = region(id)
	return t

# ---------- 元件 ----------
static func box(bg: Color, border: Color, w: int = 1, pad: int = 5) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(w)
	s.set_corner_radius_all(0)
	s.set_content_margin_all(pad)
	s.anti_aliasing = false
	return s

static var _skins := {}          ## 畫好的框，同一種大小只畫一次

## 有質感的框：底由上往下漸暗、上緣一道細亮線、四個角各一小段亮金線。kind 是 SKIN 裡的哪一種
static func skin(kind: String, u: int, pad: int = 5, side: int = -1) -> StyleBoxTexture:
	var key := kind + str(u)
	if not _skins.has(key):
		_skins[key] = _plate(SKIN[kind], u)
	var s := StyleBoxTexture.new()
	s.texture = _skins[key]
	s.set_texture_margin_all(6 * u)
	s.set_content_margin_all(pad)
	if side >= 0:
		s.content_margin_left = side
		s.content_margin_right = side
	return s

static func _plate(c: Array, u: int) -> ImageTexture:
	var w := 12 * u + 2
	var h := 12 * u + 32
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		var bg: Color = c[0].lerp(c[1], clampf(float(y - 6 * u) / 31.0, 0.0, 1.0))
		im.fill_rect(Rect2i(0, y, w, 1), bg.blend(Color(1.0, 0.95, 0.82, 0.10)) if y >= u and y < 2 * u else bg)
		for x in [0, w - u]:
			im.fill_rect(Rect2i(x, y, u, 1), bg.blend(c[2]))
	for y in [0, h - u]:
		im.fill_rect(Rect2i(0, y, w, u), (c[0] if y == 0 else c[1]).blend(c[2]))
	for x in [0, w - 5 * u]:      # 四個角
		for y in [0, h - u]:
			im.fill_rect(Rect2i(x, y, 5 * u, u), c[3])
	for x in [0, w - u]:
		for y in [0, h - 5 * u]:
			im.fill_rect(Rect2i(x, y, u, 5 * u), c[3])
	return ImageTexture.create_from_image(im)

static func make(fs: int) -> Theme:
	var t := Theme.new()
	t.default_font = font
	t.default_font_size = fs
	var u: int = max(1, fs / 12)
	var p := 5 * u
	for e in [["normal", "btn"], ["hover", "hot"], ["pressed", "on"], ["hover_pressed", "on"], ["disabled", "off"]]:
		t.set_stylebox(e[0], "Button", skin(e[1], u, p))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_constant("h_separation", "Button", 5 * u)
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", INK)
	t.set_color("font_pressed_color", "Button", LIT)
	t.set_color("font_hover_pressed_color", "Button", LIT)
	t.set_color("font_disabled_color", "Button", Color(DIM, 0.6))
	t.set_color("font_color", "Label", BODY)
	t.set_stylebox("panel", "PanelContainer", skin("win", u, 8 * u))
	t.set_constant("separation", "VBoxContainer", 4 * u)
	t.set_constant("separation", "HBoxContainer", 6 * u)
	t.set_constant("h_separation", "HFlowContainer", 6 * u)
	t.set_constant("v_separation", "HFlowContainer", 5 * u)
	t.set_constant("h_separation", "GridContainer", 5 * u)
	t.set_constant("v_separation", "GridContainer", 5 * u)
	for e in [["slider", FINE], ["grabber_area", GOLD], ["grabber_area_highlight", GOLD]]:
		var line := StyleBoxFlat.new()
		line.bg_color = e[1]
		line.content_margin_top = 1.5 * u
		line.content_margin_bottom = 1.5 * u
		t.set_stylebox(e[0], "HSlider", line)
	var knob := Image.create(9 * u, 20 * u, false, Image.FORMAT_RGBA8)
	knob.fill(BG)
	knob.fill_rect(Rect2i(u, u, 7 * u, 18 * u), LIT)
	var grip := ImageTexture.create_from_image(knob)
	for k in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(k, "HSlider", grip)
	var bar := StyleBoxFlat.new()
	bar.bg_color = FINE
	bar.set_content_margin_all(1.5 * u)
	for k in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(k, "VScrollBar", bar)
	for k in ["scroll", "scroll_focus"]:
		t.set_stylebox(k, "VScrollBar", StyleBoxEmpty.new())
	return t

static func label(text: String, col: Color = BODY, wrap: bool = true) -> Label:
	var l := WrapLabel.new(text) if wrap else Label.new()
	l.text = text
	l.add_theme_color_override("font_color", col)
	return l

## 大一級的標題
static func head(text: String, fs: int, col: Color = LIT) -> Label:
	var l := label(text, col, false)
	l.add_theme_font_size_override("font_size", fs * 3 / 2)
	return l

static func button(text: String, fs: int, cb: Callable, on: bool = true, wide: float = 4.0) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = not on
	b.custom_minimum_size = Vector2(fs * wide, fs * 2.6)
	b.pressed.connect(func(): Sfx.play("ui"); cb.call())
	return b

## 滑桿。拖動時一直呼叫 cb(整數)
static func slider(fs: int, low: float, high: float, now: float, cb: Callable) -> HSlider:
	var s := HSlider.new()
	s.min_value = low
	s.max_value = high
	s.step = 5
	s.value = now
	s.scrollable = false
	s.focus_mode = Control.FOCUS_NONE      # 不搶鍵盤的方向鍵
	s.custom_minimum_size = Vector2(fs * 6, fs * 2.4)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.value_changed.connect(func(v): cb.call(int(v)))
	return s

## 一列：名稱、滑桿、百分比。wide 是名稱要幾個字寬
static func slide_row(text: String, fs: int, s: HSlider, wide: float) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l := label(text, INK, false)
	l.custom_minimum_size.x = fs * wide
	var n := label("", LIT, false)
	n.custom_minimum_size.x = fs * 2.8
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var show := func(v: float) -> void: n.text = "%d%%" % v
	show.call(s.value)
	s.value_changed.connect(show)
	for k in [l, s, n]:
		h.add_child(k)
	return h

## 一頁裡最主要的那一顆：深金底、金框。一頁只放一顆
static func primary(b: Button, fs: int) -> Button:
	var u := maxi(1, fs / 12)
	for k in ["normal", "hover"]:
		b.add_theme_stylebox_override(k, skin("main", u, 5 * u))
	for k in ["font_color", "font_hover_color"]:
		b.add_theme_color_override(k, Color("fff1cf"))
	return b

## 分頁：沒有框，選中的那一個底下亮起來，中間一顆菱形
static func tab(text: String, fs: int, now: bool, cb: Callable, wide: float = 4.0) -> Button:
	var b := choice(text, fs, now, cb, wide)
	var u := maxi(1, fs / 12)
	var none := StyleBoxEmpty.new()
	none.set_content_margin_all(3 * u)
	for k in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(k, none)
	b.add_theme_color_override("font_color", DIM)
	b.add_theme_color_override("font_hover_color", BODY)
	b.draw.connect(func():
		var w := b.size.x
		var h := b.size.y
		if b.button_pressed:
			_shade(b, Rect2(0, h * 0.25, w / 2, h * 0.75), [Color(GOLD, 0.0), Color(GOLD, 0.0), Color(GOLD, 0.26), Color(GOLD, 0.0)])
			_shade(b, Rect2(w / 2, h * 0.25, w / 2, h * 0.75), [Color(GOLD, 0.0), Color(GOLD, 0.0), Color(GOLD, 0.0), Color(GOLD, 0.26)])
		streak(b, Rect2(0, h - 1.5 * u, w, 1.5 * u), Color(LIT if b.button_pressed else LINE, 1.0 if b.button_pressed else 0.35))
		if b.button_pressed:
			gem(b, Vector2(w / 2, h - 0.75 * u), 3.0 * u, LIT))
	return b

## 四個角各自一個顏色的方塊（左上、右上、右下、左下），中間自己漸變
static func _shade(ci: CanvasItem, r: Rect2, cols: Array) -> void:
	ci.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray(cols))

## 兩頭淡出的細線；right 是從左邊實的開始，只有右邊淡掉
static func streak(ci: CanvasItem, r: Rect2, col: Color, right: bool = false) -> void:
	var no := Color(col, 0.0)
	var m := 0.0 if right else r.size.x / 2.0
	if m > 0.0:
		_shade(ci, Rect2(r.position, Vector2(m, r.size.y)), [no, col, col, no])
	_shade(ci, Rect2(r.position.x + m, r.position.y, r.size.x - m, r.size.y), [col, no, no, col])

## 小菱形
static func gem(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	for e in [[r * 1.6, Color(BG, col.a)], [r, col]]:
		ci.draw_colored_polygon(PackedVector2Array([c - Vector2(e[0], 0), c - Vector2(0, e[0]), c + Vector2(e[0], 0), c + Vector2(0, e[0])]), e[1])

static var _veil: GradientTexture2D

## 鋪滿整個畫面的半透明底：上下深一點、中間透一點，左右留得比上下多，字才不會貼到螢幕邊
static func full_page(fs: int) -> PanelContainer:
	var u := maxi(1, fs / 12)
	if _veil == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.16, 0.80, 1.0])
		g.colors = PackedColorArray([Color(BG, 0.93), Color(BG, 0.80), Color(BG, 0.80), Color(BG, 0.92)])
		_veil = GradientTexture2D.new()
		_veil.gradient = g
		_veil.width = 4
		_veil.height = 128
		_veil.fill_to = Vector2(0, 1)
	var s := StyleBoxTexture.new()
	s.texture = _veil
	s.set_content_margin_all(9 * u)
	s.content_margin_left = SIDE * u
	s.content_margin_right = SIDE * u
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.add_theme_stylebox_override("panel", s)
	p.draw.connect(func():      # 四個角的角線
		var m := 4.0 * u
		for k in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
			var c := Vector2(lerpf(m, p.size.x - m, k.x), lerpf(m, p.size.y - m, k.y))
			var d: Vector2 = Vector2.ONE - k * 2.0
			for v in [Vector2(16, 1), Vector2(1, 16)]:
				p.draw_rect(Rect2(c, v * u * d).abs(), Color(LINE, 0.8)))
	return p

## 細橫線：兩頭淡出。left 是從左邊一顆小菱形開始，往右淡掉
static func rule(fs: int, left: bool = false) -> Control:
	var u := maxi(1, fs / 12)
	var r := Control.new()
	r.custom_minimum_size.y = u
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.draw.connect(func():
		streak(r, Rect2(0, 0, r.size.x, u), Color(LINE, 0.85), left)
		gem(r, Vector2(2.0 * u if left else r.size.x / 2.0, u / 2.0), 2.4 * u, GOLD))
	return r

## 標題列：左邊頁名與補充，右邊放按鈕（關閉一律在最右邊），底下一條細線
static func title_bar(to: Control, text: String, note: String, fs: int, right: Array = []) -> WrapLabel:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", fs)
	h.add_child(head(text, fs, GOLD))
	var n := label(note, BODY) as WrapLabel
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(n)
	for b in right:
		h.add_child(b)
	to.add_child(h)
	to.add_child(rule(fs))
	return n

## 段落的小標題：金字，底下一條細線
static func section(to: Control, text: String, fs: int) -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", maxi(1, fs / 6))
	v.add_child(label(text, GOLD))
	v.add_child(rule(fs, true))
	to.add_child(v)

## 清單的一列：細框，裡面橫排
static func card(to: Control, fs: int) -> HBoxContainer:
	var u := maxi(1, fs / 12)
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", skin("card", u, 5 * u, 6 * u))
	var h := HBoxContainer.new()
	p.add_child(h)
	to.add_child(p)
	return h

## 選中會亮著的按鈕
static func choice(text: String, fs: int, now: bool, cb: Callable, wide: float = 4.0) -> Button:
	var b := button(text, fs, cb, true, wide)
	b.toggle_mode = true
	b.button_pressed = now
	return b

## 左右內距縮到最小的按鈕，給很窄的格子用
static func slim(b: Button, fs: int) -> Button:
	var u: int = maxi(1, fs / 12)
	for e in [["normal", "btn"], ["hover", "hot"], ["pressed", "on"], ["disabled", "off"]]:
		b.add_theme_stylebox_override(e[0], skin(e[1], u, 5 * u, u))
	return b

## 可以裝東西進去的格子：亮金框。now 是東西已經在這一格
static func target(b: Button, fs: int, now: bool) -> void:
	var u: int = maxi(1, fs / 12)
	for k in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(k, skin("on" if now else "want", u, 5 * u, u))
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(k, LIT if now else INK)

## 放一樣東西的方格：中間是圖，右下角是數量。id 是空的就是空格
static func cell(id: String, n: int, fs: int, side: float, now: bool, cb: Callable) -> Button:
	var u := maxi(1, fs / 12)
	var b := choice("", fs, now, cb)
	b.custom_minimum_size = Vector2.ONE * fs * side
	for e in [["normal", "slot"], ["hover", "slot"], ["pressed", "on"], ["hover_pressed", "on"], ["disabled", "slot"]]:
		b.add_theme_stylebox_override(e[0], skin(e[1], u, 2 * u))
	if id != "":
		var t := picture(id, 0.0, Color.WHITE)
		t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3 * u)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(t)
	if n >= 0:
		var l := label(str(n), INK if n > 0 else DIM, false)
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3 * u)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		l.add_theme_color_override("font_outline_color", BG)
		l.add_theme_constant_override("outline_size", 4 * u)
		b.add_child(l)
	return b

## 橫條：外框、底、有光澤的填色。k 是填到幾成
static func meter(fs: int, k: float, col: Color, high: float = 0.5) -> Control:
	var u := maxi(1, fs / 12)
	var c := Control.new()
	c.custom_minimum_size.y = fs * high
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var r := Rect2(Vector2.ZERO, c.size)
		c.draw_rect(r, Color("6d5c3a"))
		c.draw_rect(r.grow(-u), Color(BG, 0.95))
		var f := Rect2(r.position + Vector2.ONE * u, Vector2((r.size.x - 2 * u) * clampf(k, 0.0, 1.0), r.size.y - 2 * u))
		_shade(c, f, [col.lightened(0.22), col.lightened(0.22), col.darkened(0.35), col.darkened(0.35)]))
	return c

## 按鈕左邊放圖示
static func with_icon(b: Button, id: String) -> Button:
	b.icon = tex(id)
	b.expand_icon = true
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return b

static func picture(id: String, size: float, col: Color) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex(id)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.custom_minimum_size = Vector2.ONE * size
	t.modulate = wash(id, col)
	return t

## 裡面可以上下捲動的一欄。w 是 0 就吃掉剩下的寬度
static func column(parent: Control, w: float = 0.0) -> VBoxContainer:
	var sc := HoldScroll.new()
	sc.custom_minimum_size.x = w
	if w <= 0.0:
		sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	return v

## 清掉容器裡的東西。正在處理點擊的那一格也可能在裡面，所以先藏起來，晚一點才刪
static func empty(c: Node) -> void:
	for k in c.get_children():
		k.visible = false
		k.queue_free()
