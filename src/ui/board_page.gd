class_name BoardPage
extends StallPage
## 公會委託所的公告欄：一次接一件，做完或放棄才能換。

signal closed
signal picked(id: String)        ## 接下哪一件，空字串是放棄目前這件

var _now := ""

func open(p: PlayerProfile, now: String, fs: int) -> void:
	profile = p
	_now = now
	_fs = fs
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
	v.add_child(_label("冒險者公會委託所　　帶回驗證部位才算數" if _now == "" else "冒險者公會委託所　　一次只能接一件", UiTheme.YELLOW))
	for id in Contracts.DEFS:
		var k: String = id
		var d: Dictionary = Contracts.DEFS[k]
		var mine := k == _now
		var h := HBoxContainer.new()
		h.add_child(_label(d.grade, UiTheme.YELLOW, _fs * 1.6))
		var t := VBoxContainer.new()
		t.add_theme_constant_override("separation", 0)
		t.custom_minimum_size.x = _fs * 31.0
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.add_child(_label("%s　%s　%s" % [d.name, Contracts.coin(d.pay), Contracts.parts_text(d)], UiTheme.INK if _now == "" or mine else UiTheme.DIM))
		t.add_child(_label("%s。%s" % [d.place, d.note], UiTheme.DIM))
		h.add_child(t)
		if mine:
			h.add_child(_button("放棄", func(): _pick(""), _fs * 6.0))
		else:
			h.add_child(_button("接下", func(): _pick(k), _fs * 6.0, _now == ""))
		v.add_child(h)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_child(_button("離開", _close, _fs * 6.0))
	v.add_child(row)
