class_name UiPaint
extends RefCounted
## 介面專用的畫筆。形狀共用一個著色器，圖示共用兩張圖集（彩色、線條），文字分成黑邊、字面兩層，
## 所以整個介面只要幾次繪製呼叫，也不會每格重建多邊形（手機瀏覽器對這兩件事特別慢）。
## 用法：begin() 之後依序呼叫 rect、gloss、fade、disc、ring、diamond、icon、text。由下往上固定是形狀、圖示、文字。

const PX := 128.0                ## 形狀著色器用的貼圖大小，內容用不到

static var _mat: ShaderMaterial
static var _blank: ImageTexture

var _shape: RID
var _pics: RID
var _ink: RID
var _text: RID

func _init(host: CanvasItem) -> void:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = preload("res://shaders/ui.gdshader")
		_blank = ImageTexture.create_from_image(Image.create(int(PX), int(PX), false, Image.FORMAT_RGBA8))
	_shape = _item(host, 0)
	_pics = _item(host, 1)
	_ink = _item(host, 2)
	_text = _item(host, 3)
	RenderingServer.canvas_item_set_default_texture_filter(_pics, RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS)
	RenderingServer.canvas_item_set_material(_shape, _mat.get_rid())

func _item(host: CanvasItem, order: int) -> RID:
	var r := RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(r, host.get_canvas_item())
	RenderingServer.canvas_item_set_draw_index(r, order - 8)      # 子節點從 0 開始排，永遠蓋在這幾層上面
	RenderingServer.canvas_item_set_default_texture_filter(r, RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_NEAREST)
	return r

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for r in [_shape, _pics, _ink, _text]:
			if r.is_valid():
				RenderingServer.free_rid(r)

func begin() -> void:
	RenderingServer.canvas_item_clear(_shape)
	RenderingServer.canvas_item_clear(_pics)
	RenderingServer.canvas_item_clear(_ink)
	RenderingServer.canvas_item_clear(_text)

func _put(r: Rect2, kind: int, col: Color, thick: float = 0.0, k: float = 1.0) -> void:
	var src := Rect2((2.0 * (kind + 8 * roundi(thick * 4.0)) + 0.5) * PX, (2.0 * roundf(k * 250.0) + 0.5) * PX, PX, PX)
	RenderingServer.canvas_item_add_texture_rect_region(_shape, r, _blank.get_rid(), src, col, false, false)

func rect(r: Rect2, col: Color) -> void:
	if r.size.x > 0.0 and r.size.y > 0.0:
		_put(r, 1, col)

## 血條那種有光澤的條：上緣一道亮光，往下漸暗
func gloss(r: Rect2, col: Color) -> void:
	if r.size.x > 0.0 and r.size.y > 0.0:
		_put(r, 5, col)

## 字底下的帶子，兩頭慢慢淡掉；right 是只有右邊淡掉
func fade(r: Rect2, col: Color, right: bool = false) -> void:
	if r.size.x > 0.0 and r.size.y > 0.0:
		_put(r, 7 if right else 6, col)

func disc(c: Vector2, r: float, col: Color) -> void:
	_put(Rect2(c - Vector2.ONE * r, Vector2.ONE * r * 2.0), 2, col)

## 圓環：r 是線條中心的半徑，k 是從正上方順時針畫到幾成
func ring(c: Vector2, r: float, thick: float, col: Color, k: float = 1.0) -> void:
	r += thick / 2.0
	_put(Rect2(c - Vector2.ONE * r, Vector2.ONE * r * 2.0), 3, col, thick, clampf(k, 0.0, 1.0))

func diamond(c: Vector2, half: Vector2, col: Color) -> void:
	_put(Rect2(c - half, half * 2.0), 4, col)

## 圖示，r 是半徑
func icon(id: String, c: Vector2, r: float, col: Color) -> void:
	RenderingServer.canvas_item_add_texture_rect_region(_pics, Rect2(c - Vector2.ONE * r, Vector2.ONE * r * 2.0), UiTheme.sheet(id).get_rid(), UiTheme.region(id), col, false, true)

static var seen = null           ## 自動檢查用：放一個陣列進來，之後寫的每段字都記下 [範圍, 內容]

static func width(s: String, z: int) -> float:
	return UiTheme.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x

## 寫字，回傳寬度。edge 是黑邊顏色，透明就不描邊；zoom 是以文字中心放大幾倍（不換字級）
func text(pos: Vector2, s: String, z: int, col: Color, center: bool = false, a: float = 1.0, edge: Color = Color("0d0b0a"), zoom: float = 1.0) -> float:
	var w := width(s, z)
	if center:
		pos.x -= w / 2
	pos = pos.round()
	if seen != null:
		seen.append([Rect2(pos.x, pos.y - z * 0.85, w, z), s])
	if zoom != 1.0:
		var c := pos + Vector2(w / 2, -z * 0.4)
		var m := Transform2D(0.0, Vector2.ONE * zoom, 0.0, c - c * zoom)
		RenderingServer.canvas_item_add_set_transform(_ink, m)
		RenderingServer.canvas_item_add_set_transform(_text, m)
	if edge.a > 0.0:
		UiTheme.font.draw_string_outline(_ink, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, maxi(2, z / 4), Color(edge, edge.a * a))
	UiTheme.font.draw_string(_text, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, Color(col, col.a * a))
	if zoom != 1.0:
		RenderingServer.canvas_item_add_set_transform(_ink, Transform2D.IDENTITY)
		RenderingServer.canvas_item_add_set_transform(_text, Transform2D.IDENTITY)
	return w
