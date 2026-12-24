class_name StallPage
extends Control
## 村裡辦事的面板（公告欄、補給處）共用的外框、文字與按鈕。

var profile: PlayerProfile
var _fs := 12

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false

## 清掉舊內容，放一個置中的面板，回傳直排容器
func _panel() -> VBoxContainer:
	for c in get_children():
		c.queue_free()
	var dim := ColorRect.new()
	dim.color = Color(UiTheme.BG, 0.42)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var panel := PanelContainer.new()
	cc.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", int(5 * _fs / 12.0))
	panel.add_child(v)
	return v

func _label(text: String, col: Color, w: float = 0.0, right: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", col)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = w
	if right:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return l

func _button(text: String, cb: Callable, w: float, on: bool = true) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = not on
	b.custom_minimum_size = Vector2(w, _fs * 2.7)
	b.pressed.connect(func(): Sfx.play("ui"); cb.call())
	return b
