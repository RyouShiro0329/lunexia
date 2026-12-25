class_name UiTheme
## 介面外觀：近黑半透明底、暗金細線、明體、直角，照《往日餘暉》《零號病例》。
## 圖示：彩色的由 tools/art/pics.sh 產生，按鍵與物品一張、每把武器的招式各一張；還沒畫彩色版的用線條的（tools/art/icons.js）；字型由 tools/art/serif_font.py 裁出遊戲用到的字。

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
const IDS := preload("res://src/ui/icon_ids.gd").IDS
const ICONS := preload("res://assets/ui/arts.png")
const COLS := 12
const SIDE := 19                 ## 整頁左右的留白
const CELL := 64
const Pic := preload("res://src/ui/pic_ids.gd")
const PICS := preload("res://assets/ui/pics.png")
static var font: Font = preload("res://assets/fonts/serif.woff2")

## 把遊戲會用到的字先畫進字型貼圖。沒先畫的話，每出現一個新字或新字級，整張貼圖都要重傳一次，手機會卡
static var _warmed := 0
static func warm(fs: int) -> void:
	if _warmed == fs or DisplayServer.get_name() == "headless":
		return
	_warmed = fs
	var ts := TextServerManager.get_primary_interface()
	var rid: RID = font.get_rids()[0]
	for s in [[fs, Charset.ALL + Charset.ASCII], [fs * 3 / 2, Charset.POP + Charset.ASCII], [fs * 2, Charset.BIG + Charset.ASCII], [fs * 3, Charset.TITLE], [fs * 5, "次元斬"]]:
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
static var _pics := {}           ## 彩色圖示的名稱 -> [哪張圖集, 在圖集裡的範圍]
static var _sheets := {}         ## 招式的圖集一把武器一張，用到才載入：全部一起放在記憶體裡，手機負擔太重

## 有沒有彩色版
static func has_pic(id: String) -> bool:
	if _pics.is_empty():
		for k in Pic.SHEETS:
			for i in Pic.SHEETS[k].size():
				_pics[Pic.SHEETS[k][i]] = [k, Rect2(i % Pic.COLS * Pic.CELL, i / Pic.COLS * Pic.CELL, Pic.CELL, Pic.CELL).grow(-Pic.PAD)]
	return _pics.has(id)

## 圖示在哪一張圖集
static func sheet(id: String) -> Texture2D:
	if not has_pic(id):
		return ICONS
	var k: String = _pics[id][0]
	if k == "":
		return PICS
	if not _sheets.has(k):
		_sheets[k] = load("res://assets/ui/pics_%s.png" % k)
	return _sheets[k]

## 選單關掉之後只留手上這把武器的圖集，其他的還給記憶體
static func keep_sheet(weapon: String) -> void:
	for k in _sheets.keys():
		if k != weapon:
			_sheets.erase(k)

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

static func make(fs: int) -> Theme:
	var t := Theme.new()
	t.default_font = font
	t.default_font_size = fs
	var u: int = max(1, fs / 12)
	var p := 5 * u
	t.set_stylebox("normal", "Button", box(BOX, BOX_LINE, u, p))
	t.set_stylebox("hover", "Button", box(BOX, LINE, u, p))
	t.set_stylebox("pressed", "Button", box(SEL, GOLD, u, p))
	t.set_stylebox("hover_pressed", "Button", box(SEL, GOLD, u, p))
	t.set_stylebox("disabled", "Button", box(Color(PANEL, 0.35), Color(FINE, 0.2), u, p))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", INK)
	t.set_color("font_pressed_color", "Button", LIT)
	t.set_color("font_hover_pressed_color", "Button", LIT)
	t.set_color("font_disabled_color", "Button", Color(DIM, 0.6))
	t.set_color("font_color", "Label", BODY)
	t.set_stylebox("panel", "PanelContainer", box(GLASS, FINE, u, 8 * u))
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
		b.add_theme_stylebox_override(k, box(SEL, GOLD, u, 5 * u))
	for k in ["font_color", "font_hover_color"]:
		b.add_theme_color_override(k, LIT)
	return b

## 鋪滿整個畫面的半透明底，左右留得比上下多，字才不會貼到螢幕邊
static func full_page(fs: int) -> PanelContainer:
	var u := maxi(1, fs / 12)
	var s := box(GLASS, GLASS, 0, 9 * u)
	s.content_margin_left = SIDE * u
	s.content_margin_right = SIDE * u
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.add_theme_stylebox_override("panel", s)
	return p

## 細橫線
static func rule(fs: int) -> ColorRect:
	var r := ColorRect.new()
	r.color = FINE
	r.custom_minimum_size.y = maxi(1, fs / 12)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	v.add_child(rule(fs))
	to.add_child(v)

## 清單的一列：細框，裡面橫排
static func card(to: Control, fs: int) -> HBoxContainer:
	var u := maxi(1, fs / 12)
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", box(PANEL, FINE, u, 4 * u))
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
	for e in [["normal", BOX, BOX_LINE], ["hover", BOX, LINE], ["pressed", SEL, GOLD], ["disabled", Color(PANEL, 0.35), Color(FINE, 0.2)]]:
		var s := box(e[1], e[2], u, 5 * u)
		s.content_margin_left = u
		s.content_margin_right = u
		b.add_theme_stylebox_override(e[0], s)
	return b

## 可以裝東西進去的格子：亮金框。now 是東西已經在這一格
static func target(b: Button, fs: int, now: bool) -> void:
	var u: int = maxi(1, fs / 12)
	for k in ["normal", "hover", "pressed"]:
		var s := box(SEL if now else Color(BOX, 0.86), LIT if now else GOLD, u * 2, 5 * u)
		s.content_margin_left = u
		s.content_margin_right = u
		b.add_theme_stylebox_override(k, s)
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(k, LIT if now else INK)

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
