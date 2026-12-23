class_name BoardPage
extends StallPage
## 公會委託所的公告欄。委託一次接一件，做完或放棄才能換；同伴那頁決定麥琪要不要同行。

signal closed
signal picked(id: String)        ## 接下哪一件，空字串是放棄目前這件
signal request_buddy(on: bool)   ## 單人時要不要麥琪同行

var world: GameWorld
var tab := "work"
var _now := ""

func open(p: PlayerProfile, now: String, fs: int) -> void:
	profile = p
	_now = now
	_fs = fs
	tab = "work"
	visible = true
	_build()

func _pick(id: String) -> void:
	picked.emit(id)
	_now = id
	if id == "":      # 放棄之後留在公告欄，讓玩家挑下一件
		_build()
	else:
		_close()

func _close() -> void:
	visible = false
	closed.emit()

func _build() -> void:
	var v := _panel()
	var tabs := HBoxContainer.new()
	for e in [["work", "委託"], ["crew", "同伴"]]:
		var b := _button(e[1], func(): tab = e[0]; _build(), _fs * 7.0)
		b.toggle_mode = true
		b.button_pressed = tab == e[0]
		tabs.add_child(b)
	v.add_child(tabs)
	if tab == "work":
		_tab_work(v)
	else:
		_tab_crew(v)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_child(_button("離開", _close, _fs * 6.0))
	v.add_child(row)

func _tab_work(v: VBoxContainer) -> void:
	v.add_child(_label("冒險者公會委託所　　帶回驗證部位才算數" if _now == "" else "冒險者公會委託所　　一次只能接一件", UiTheme.YELLOW))
	for id in Contracts.DEFS:
		var k: String = id
		var d: Dictionary = Contracts.DEFS[k]
		var mine := k == _now
		var ink := UiTheme.INK if _now == "" or mine else UiTheme.DIM
		var b := _button("放棄", func(): _pick(""), _fs * 6.0) if mine else _button("接下", func(): _pick(k), _fs * 6.0, _now == "")
		_entry(v, d.grade, "%s　%s　%s" % [d.name, Contracts.coin(d.pay), Contracts.parts_text(d)], "%s。%s%s" % [d.place, d.note, "%s會一起去。" % "、".join(d.with.map(func(c): return Companions.DEFS[c].name)) if d.has("with") else ""], b, ink)

func _tab_crew(v: VBoxContainer) -> void:
	v.add_child(_label("和誰一起出門", UiTheme.YELLOW))
	var d: Dictionary = Companions.DEFS.maggie
	var on := world.buddy_of("maggie") != null
	_entry(v, "", "%s　%s" % [d.name, "同行中" if on else "留在村裡"], d.note, _button("留在村裡" if on else "一起走", func(): request_buddy.emit(not on); _build(), _fs * 7.0), UiTheme.INK)
	v.add_child(_label("有些委託會有人自己加入，寫在委託的說明裡。", UiTheme.DIM))
	v.add_child(_label("路上用左側的指令鍵指揮：跟緊、進攻、守住這裡。", UiTheme.DIM))

## 一列：前面的等級、兩行說明、右邊的按鈕
func _entry(v: VBoxContainer, head: String, title: String, note: String, b: Button, ink: Color) -> void:
	var h := HBoxContainer.new()
	if head != "":
		h.add_child(_label(head, UiTheme.YELLOW, _fs * 1.6))
	var t := VBoxContainer.new()
	t.add_theme_constant_override("separation", 0)
	t.custom_minimum_size.x = _fs * 31.0
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_child(_label(title, ink))
	t.add_child(_label(note, UiTheme.DIM))
	h.add_child(t)
	h.add_child(b)
	v.add_child(h)
