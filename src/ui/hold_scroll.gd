class_name HoldScroll
extends ScrollContainer
## 重畫之後停在原來地方的捲動框。選單的頁面是點一下就整頁重畫，新的框要排完版才知道有多長；
## 晚一格才捲回去的話，畫面會先閃到最上面再跳回來。所以每量出一次長度就放回去一次，趕在畫出來之前。

## 手指從哪裡開始拖都要捲得動。引擎的按鈕、有底色的框預設會把手指吃掉，拖不到底下的捲動框，
## 所以每次手指按下來，先把裡面的東西全部改成「自己用完再往下傳」。新的頁面不用自己記得設定。

const SLIP := 0.6                ## 手指移動超過幾個字的距離才算在拖，不然抖一下就按不到按鈕
const SETTLE := 2                ## 幾格之內排版還會變。這段時間手指捲不動，所以愈短愈好

var key := ""                    ## 這是哪一頁的哪一塊，重畫之後照這個認
var _to := 0                     ## 正要放回去的位置
var _left := 0                   ## 還要顧幾格，0 是已經放好了
var _bar: Slider                 ## 手指按在哪一條滑桿上，還沒看出是要拖滑桿還是捲頁
var _bar_v := 0.0                ## 按下去之前的值
var _from := Vector2.ZERO

func _init() -> void:
	horizontal_scroll_mode = SCROLL_MODE_DISABLED
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	get_v_scroll_bar().changed.connect(_put)
	set_process(false)

func _input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		_bar = null
		if ev.pressed and is_visible_in_tree():
			_from = make_input_local(ev).position
			if Rect2(Vector2.ZERO, size).has_point(_from):
				scroll_deadzone = int(get_theme_font_size("font_size", "Label") * SLIP)
				_pass(self)
	elif ev is InputEventMouseMotion and _bar != null:
		_judge(make_input_local(ev).position - _from)

func _pass(n: Node) -> void:
	for c in n.get_children():
		if c is Control and c.is_visible_in_tree():
			if c.mouse_filter == MOUSE_FILTER_STOP:
				c.mouse_filter = MOUSE_FILTER_PASS
			if c is Slider and Rect2(Vector2.ZERO, c.size).has_point(c.get_global_transform().affine_inverse() * (get_global_transform() * _from)):
				_bar = c
				_bar_v = c.value
		_pass(c)

## 按在滑桿上：往旁邊拖是調滑桿，頁面不動；往上下拖是捲頁，滑桿放回原來的值
func _judge(d: Vector2) -> void:
	if maxf(absf(d.x), absf(d.y)) < scroll_deadzone * 0.8:
		return
	if absf(d.x) >= absf(d.y):
		_bar.mouse_filter = MOUSE_FILTER_STOP
	else:
		_bar.editable = false      # 讓滑桿放手
		_bar.value = _bar_v
		_bar.editable = true
	_bar = null

## 停在哪裡。剛重畫、還沒放好時回答的是正要放回去的位置，連續重畫兩次才不會變成 0
func spot() -> int:
	return _to if _left > 0 else scroll_vertical

func hold(at: int) -> void:
	_to = maxi(0, at)
	scroll_vertical = _to
	_left = SETTLE if _to > 0 else 0      # 本來就在最上面的不用顧
	set_process(_left > 0)

func _put() -> void:
	if _left > 0 and scroll_vertical != _to:
		scroll_vertical = _to

func _process(_dt: float) -> void:
	_put()
	_left -= 1
	if _left <= 0:
		set_process(false)

## 重畫之前：把 root 裡看得到的每一塊捲到哪裡記進 at
static func note(root: Node, at: Dictionary) -> void:
	for c in root.find_children("*", "ScrollContainer", true, false):
		if c is HoldScroll and c.key != "" and c.is_visible_in_tree():
			at[c.key] = c.spot()

## 重畫之後：給這一塊名字，放回記得的位置
func back(k: String, at: Dictionary) -> void:
	key = k
	hold(at.get(k, 0))
