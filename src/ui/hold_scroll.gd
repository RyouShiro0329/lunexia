class_name HoldScroll
extends ScrollContainer
## 重畫之後停在原來地方的捲動框。選單的頁面是點一下就整頁重畫，新的框要排完版才知道有多長；
## 晚一格才捲回去的話，畫面會先閃到最上面再跳回來。所以每量出一次長度就放回去一次，趕在畫出來之前。

const SETTLE := 2                ## 幾格之內排版還會變。這段時間手指捲不動，所以愈短愈好

var key := ""                    ## 這是哪一頁的哪一塊，重畫之後照這個認
var _to := 0                     ## 正要放回去的位置
var _left := 0                   ## 還要顧幾格，0 是已經放好了

func _init() -> void:
	horizontal_scroll_mode = SCROLL_MODE_DISABLED
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	get_v_scroll_bar().changed.connect(_put)
	set_process(false)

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
