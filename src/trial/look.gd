extends RefCounted
## 試作（可丟棄）：介面外觀。近黑半透明底、暗金細線、明體、直角，照《往日餘暉》《零號病例》。

const BG := Color(0.040, 0.038, 0.034, 0.80)
const PANEL := Color(0.060, 0.056, 0.048, 0.62)
const LINE := Color("8d7a51")
const FINE := Color(0.553, 0.478, 0.318, 0.42)
const INK := Color("efe6cc")
const BODY := Color("d3cfc3")
const DIM := Color("a89f86")
const GOLD := Color("d2b579")
const LIT := Color("ffda91")
const SEL := Color(0.196, 0.173, 0.118, 0.86)
const RED := Color("d0705f")
const GREEN := Color("a9c98a")
const IDS := preload("res://src/trial/icon_ids.gd").IDS
const ICONS := preload("res://src/trial/icons.png")

static func region(id: String) -> Rect2:
	var i := maxi(0, IDS.find(id))
	return Rect2(i % 12 * 64, i / 12 * 64, 64, 64)

static func icon(ci: CanvasItem, id: String, c: Vector2, r: float, col: Color) -> void:
	ci.draw_texture_rect_region(ICONS, Rect2(c - Vector2.ONE * r, Vector2.ONE * r * 2.0), region(id), col)

static func tex(id: String) -> AtlasTexture:
	var t := AtlasTexture.new()
	t.atlas = ICONS
	t.region = region(id)
	return t

static func box(bg: Color, border: Color, w: int, pad: int) -> StyleBoxFlat:
	var s := UiTheme.box(bg, border, w)
	s.set_content_margin_all(pad)
	return s

static func make(fs: int) -> Theme:
	var t := UiTheme.make(fs)
	var u: int = max(1, fs / 12)
	var p := 5 * u
	t.set_stylebox("normal", "Button", box(PANEL, FINE, u, p))
	t.set_stylebox("hover", "Button", box(PANEL, LINE, u, p))
	t.set_stylebox("pressed", "Button", box(SEL, GOLD, u, p))
	t.set_stylebox("hover_pressed", "Button", box(SEL, GOLD, u, p))
	t.set_stylebox("disabled", "Button", box(Color(PANEL, 0.35), Color(FINE, 0.2), u, p))
	t.set_color("font_color", "Button", INK)
	t.set_color("font_pressed_color", "Button", LIT)
	t.set_color("font_hover_pressed_color", "Button", LIT)
	t.set_color("font_disabled_color", "Button", Color(DIM, 0.6))
	t.set_color("font_color", "Label", BODY)
	t.set_stylebox("panel", "PanelContainer", box(BG, FINE, u, 8 * u))
	var bar := StyleBoxFlat.new()
	bar.bg_color = FINE
	bar.set_content_margin_all(1.5 * u)
	var none := StyleBoxEmpty.new()
	for k in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(k, "VScrollBar", bar)
	for k in ["scroll", "scroll_focus"]:
		t.set_stylebox(k, "VScrollBar", none)
	return t
