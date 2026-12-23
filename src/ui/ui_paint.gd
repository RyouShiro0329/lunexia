class_name UiPaint
extends RefCounted
## 介面專用的畫筆。形狀與圖示共用一張圖集和一個著色器，文字分成黑邊、字面兩層，
## 所以整個介面只要幾次繪製呼叫，也不會每格重建多邊形（手機瀏覽器對這兩件事特別慢）。
## 用法：begin() 之後依序呼叫 rect、disc、ring、diamond、icon、text。文字一定在形狀上面。

const CELL := 16
const SIDE := 8                  ## 圖集每邊幾格
const PX := float(CELL * SIDE)

static var _mat: ShaderMaterial
static var _img: Image
static var _atlas: ImageTexture
static var _slot := {}

var _shape: RID
var _ink: RID
var _text: RID

func _init(host: CanvasItem) -> void:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = preload("res://shaders/ui.gdshader")
		_img = Image.create(int(PX), int(PX), false, Image.FORMAT_RGBA8)
		_atlas = ImageTexture.create_from_image(_img)
	_shape = _item(host, 0)
	_ink = _item(host, 1)
	_text = _item(host, 2)
	RenderingServer.canvas_item_set_material(_shape, _mat.get_rid())

func _item(host: CanvasItem, order: int) -> RID:
	var r := RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(r, host.get_canvas_item())
	RenderingServer.canvas_item_set_draw_index(r, order)
	RenderingServer.canvas_item_set_default_texture_filter(r, RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_NEAREST)
	return r

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for r in [_shape, _ink, _text]:
			if r.is_valid():
				RenderingServer.free_rid(r)

func begin() -> void:
	RenderingServer.canvas_item_clear(_shape)
	RenderingServer.canvas_item_clear(_ink)
	RenderingServer.canvas_item_clear(_text)

func _put(r: Rect2, kind: int, col: Color, thick: float = 0.0, k: float = 1.0) -> void:
	var src := Rect2((2.0 * (kind + 8 * roundi(thick * 4.0)) + 0.5) * PX, (2.0 * roundf(k * 250.0) + 0.5) * PX, PX, PX)
	RenderingServer.canvas_item_add_texture_rect_region(_shape, r, _atlas.get_rid(), src, col, false, false)

func rect(r: Rect2, col: Color) -> void:
	if r.size.x > 0.0 and r.size.y > 0.0:
		_put(r, 1, col)

func disc(c: Vector2, r: float, col: Color) -> void:
	_put(Rect2(c - Vector2.ONE * r, Vector2.ONE * r * 2.0), 2, col)

## 圓環：r 是線條中心的半徑，k 是從正上方順時針畫到幾成
func ring(c: Vector2, r: float, thick: float, col: Color, k: float = 1.0) -> void:
	r += thick / 2.0
	_put(Rect2(c - Vector2.ONE * r, Vector2.ONE * r * 2.0), 3, col, thick, clampf(k, 0.0, 1.0))

func diamond(c: Vector2, half: Vector2, col: Color) -> void:
	_put(Rect2(c - half, half * 2.0), 4, col)

func icon(name: String, c: Vector2, px: float, col: Color, a: float = 1.0) -> void:
	var key := name + col.to_html()
	if not _slot.has(key):
		var n := _slot.size()
		assert(n < SIDE * SIDE)
		_slot[key] = Vector2(n % SIDE, n / SIDE) * CELL
		_img.blit_rect(Icons.image(name, col), Rect2i(0, 0, 14, 14), Vector2i(_slot[key]) + Vector2i.ONE)
		_atlas.update(_img)
	var s := Vector2.ONE * 14.0 * px
	RenderingServer.canvas_item_add_texture_rect_region(_shape, Rect2((c - s / 2).round(), s), _atlas.get_rid(), Rect2(_slot[key] + Vector2.ONE, Vector2(14, 14)), Color(1, 1, 1, a), false, false)

static func width(s: String, z: int) -> float:
	return UiTheme.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x

## 寫字，回傳寬度。edge 是黑邊顏色，透明就不描邊；zoom 是以文字中心放大幾倍（不換字級）
func text(pos: Vector2, s: String, z: int, col: Color, center: bool = false, a: float = 1.0, edge: Color = Color("0d0b0a"), zoom: float = 1.0) -> float:
	var w := width(s, z)
	if center:
		pos.x -= w / 2
	pos = pos.round()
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
