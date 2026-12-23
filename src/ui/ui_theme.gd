class_name UiTheme
## 介面外觀：深褐底、米色字、黃色標重點、紅色標危險，直角邊框，像素字型。

const BG := Color("16130f")
const INK := Color("efe6cc")
const DIM := Color("a99f84")
const LINE := Color("57503f")
const OLIVE := Color("b9b48c")
const RED := Color("e0412e")
const YELLOW := Color("f0c04c")
const GREEN := Color("9bd27a")
static var font: Font = preload("res://assets/fonts/fusion-pixel-12px.woff2")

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

## 字級一律是 12 的整數倍
static func font_size(area: Vector2) -> int:
	return 12 * max(1, roundi(min(area.x, area.y) / 340.0))

static func box(bg: Color, border: Color, w: int = 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(w)
	s.set_corner_radius_all(0)
	s.set_content_margin_all(w * 3)
	s.anti_aliasing = false
	return s

static func make(fs: int) -> Theme:
	var t := Theme.new()
	t.default_font = font
	t.default_font_size = fs
	var u: int = max(1, fs / 12)
	t.set_stylebox("normal", "Button", box(Color(BG, 0.9), LINE, 2 * u))
	t.set_stylebox("hover", "Button", box(Color(BG, 0.9), OLIVE, 2 * u))
	t.set_stylebox("pressed", "Button", box(OLIVE, OLIVE, 2 * u))
	t.set_stylebox("disabled", "Button", box(Color(BG, 0.6), Color(LINE, 0.5), 2 * u))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", INK)
	t.set_color("font_pressed_color", "Button", BG)
	t.set_color("font_disabled_color", "Button", DIM)
	t.set_color("font_color", "Label", INK)
	t.set_stylebox("normal", "LineEdit", box(Color(BG, 0.95), OLIVE, 2 * u))
	t.set_stylebox("focus", "LineEdit", box(Color(BG, 0.95), YELLOW, 2 * u))
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("font_placeholder_color", "LineEdit", DIM)
	t.set_stylebox("panel", "PanelContainer", box(Color(BG, 0.95), LINE, 2 * u))
	t.set_constant("separation", "VBoxContainer", 4 * u)
	t.set_constant("separation", "HBoxContainer", 6 * u)
	return t
