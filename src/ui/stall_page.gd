class_name StallPage
extends Control
## 村裡辦事的面板（公告欄、補給處）共用的外框：標題、分頁和最下面的按鈕固定，中間放不下就上下捲動。

var profile: PlayerProfile
var head: VBoxContainer          ## 上面固定的部分
var body: VBoxContainer          ## 中間可以捲動的部分
var foot: HFlowContainer         ## 最下面的按鈕，一列放不下會自己換行
var tight := false               ## 直向拿手機：一列擠不下，文字疊成兩行
var _sc: ScrollContainer
var _at := {}                    ## 每個分頁捲到哪裡，買賣之後重畫不會跳回最上面
var _key := ""
var _fs := 12

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false

## 轉方向或改字級之後重排
func refit(fs: int) -> void:
	_fs = fs
	_build()

func _build() -> void:
	pass

## 清掉舊內容，放一個置中的面板。wide 是最多幾個字寬，key 是哪一個分頁
func _frame(wide: float, key: String) -> void:
	if _sc != null and is_instance_valid(_sc):
		_at[_key] = _sc.scroll_vertical
	_key = key
	UiTheme.empty(self)
	var u := _fs / 12.0
	var dim := ColorRect.new()
	dim.color = Color(UiTheme.BG, 0.42)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = minf(size.x - 16 * u, wide * _fs)
	tight = panel.custom_minimum_size.x < _fs * 40
	cc.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", int(5 * u))
	panel.add_child(v)
	head = VBoxContainer.new()
	v.add_child(head)
	body = UiTheme.column(v)
	body.add_theme_constant_override("separation", int(5 * u))
	_sc = body.get_parent()
	foot = HFlowContainer.new()
	foot.alignment = FlowContainer.ALIGNMENT_END
	v.add_child(foot)
	for c in [head, body, foot]:
		c.minimum_size_changed.connect(_fit)
	_restore(_sc, _at.get(key, 0))

## 中間那一欄照內容多高就多高，最多到畫面放得下為止
func _fit() -> void:
	var u := _fs / 12.0
	var room := size.y - 12 * u - 18 * u - 10 * u - head.get_combined_minimum_size().y - foot.get_combined_minimum_size().y
	_sc.custom_minimum_size.y = minf(body.get_combined_minimum_size().y, room)

func _restore(sc: ScrollContainer, at: int) -> void:
	await get_tree().process_frame
	if is_instance_valid(sc):
		sc.scroll_vertical = at

func _tabs(l: Array, now: String, pick: Callable) -> void:
	var row := HBoxContainer.new()
	for e in l:
		row.add_child(UiTheme.choice(e[1], _fs, now == e[0], func(): pick.call(e[0]), 7.0))
	head.add_child(row)

## 一列：左邊兩段文字，右邊放按鈕。a_w 是第一段在寬畫面佔幾個字；窄畫面兩段疊起來。pic 是最左邊的圖示
func _line(a: String, a_w: float, col: Color, b: String, b_col: Color, right: Array, stack: bool = false, pic: String = "") -> void:
	var h := HBoxContainer.new()
	if pic != "":
		h.add_child(UiTheme.picture(pic, _fs * 2.6, Color.WHITE))
	var t := BoxContainer.new()
	t.vertical = tight or stack
	t.add_theme_constant_override("separation", 0 if t.vertical else _fs / 2)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	var la := UiTheme.label(a, col, t.vertical)
	la.custom_minimum_size.x = 0.0 if t.vertical else a_w * _fs
	la.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.add_child(la)
	var lb := UiTheme.label(b, b_col)
	lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.add_child(lb)
	h.add_child(t)
	for c in right:
		h.add_child(c)
	body.add_child(h)

func _button(text: String, cb: Callable, w: float, on: bool = true) -> Button:
	var b := UiTheme.button(text, _fs, cb, on, w)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b
