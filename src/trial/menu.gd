extends Menu
## 試作（可丟棄）：武器、技能、試招場、設定。打開時遊戲暫停。

const Look := preload("res://src/trial/look.gd")
const Arts := preload("res://src/trial/arts.gd")
const TreeView := preload("res://src/trial/tree_view.gd")
signal go(field: String)

var book
var world
var _tree := ""
var _sel := {}                   ## 每棵樹選到哪個節點
var _scroll := {}
var _sc: ScrollContainer

func open(p: PlayerProfile, fs: int) -> void:
	if tab in ["bag", "attr"]:
		tab = "weapon"
	super(p, fs)

func show_tab(t: String, p: PlayerProfile, fs: int) -> void:
	tab = t
	open(p, fs)

func _build() -> void:
	for c in get_children():
		c.queue_free()
	var u: int = max(1, _fs / 12)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.018, 0.42)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 10 * u
	panel.offset_top = 8 * u
	panel.offset_right = -10 * u
	panel.offset_bottom = -8 * u
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6 * u)
	panel.add_child(v)
	_tabs = HBoxContainer.new()
	v.add_child(_tabs)
	for e in [["weapon", "武器"], ["skill", "技能"], ["field", "試招場"], ["set", "設定"]]:
		var b := _button(e[1], func(): tab = e[0]; _refresh())
		b.toggle_mode = true
		b.custom_minimum_size.x = _fs * 5
		b.set_meta("tab", e[0])
		_tabs.add_child(b)
	var sp := _label("試作：名稱、數值都還沒定案", Look.DIM, false)
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tabs.add_child(sp)
	_tabs.add_child(_button("回去打", close))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_body)
	_refresh()

func _refresh() -> void:
	if not visible or _body == null:
		return
	if _sc != null and is_instance_valid(_sc):
		_scroll[_tree] = _sc.scroll_vertical
	_sc = null
	for b in _tabs.get_children():
		if b.has_meta("tab"):
			b.button_pressed = b.get_meta("tab") == tab
	for c in _body.get_children():
		c.visible = false      # 這一格還在處理點擊，先藏起來，晚一點才刪
		c.queue_free()
	match tab:
		"weapon": _weapon()
		"skill": _skill()
		"field": _field()
		"set": _set_page()

func _area() -> Vector2:
	return size - Vector2.ONE * 40 * _fs / 12.0

## 裡面可以上下捲動的一欄
func _column(parent: Control, w: float) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.custom_minimum_size.x = w
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if w <= 0.0:
		sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	return v

func _pic(b: Button, id: String) -> void:
	b.icon = Look.tex(id)
	b.expand_icon = true
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

# ---------- 武器 ----------
func _weapon() -> void:
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", _fs)
	_body.add_child(row)
	var left := _column(row, _area().x * 0.42)
	var g := GridContainer.new()
	g.columns = 2
	left.add_child(g)
	for w in Arts.WEAPONS:
		var d: Dictionary = Arts.WEAPONS[w]
		var b := _button("%s\n%s" % [d.name, d.school.get_slice("／", 0)], func(): book.pick(w); _refresh())
		b.toggle_mode = true
		b.button_pressed = book.main == w
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(_fs * 8, _fs * 4.1)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_pic(b, d.icon)
		g.add_child(b)
	var right := _column(row, 0.0)
	var d: Dictionary = Arts.WEAPONS[book.main]
	var h := _label("%s　%s" % [d.name, d.school], Look.LIT)
	h.add_theme_font_size_override("font_size", _fs * 3 / 2)
	right.add_child(h)
	right.add_child(_label(d.say, Look.BODY))
	right.add_child(_label("副手（戰鬥中按副手鍵，做一個動作就回到主武器）", Look.GOLD))
	var offs := HFlowContainer.new()
	right.add_child(offs)
	for o in d.offs:
		var b := _button(Arts.OFFS[o].name, func(): book.set_off(o); _refresh())
		b.toggle_mode = true
		b.button_pressed = book.off == o
		b.custom_minimum_size = Vector2(_fs * 6, _fs * 2.8)
		_pic(b, Arts.OFFS[o].icon)
		offs.add_child(b)
	right.add_child(_label("%s：%s，每 %d 秒一次。" % [Arts.OFFS[book.off].name, Arts.OFFS[book.off].say, Arts.OFFS[book.off].cd], Look.DIM))
	if book.main == "sword" and book.off != "shield":
		right.add_child(_label("現在沒有拿盾，盾的招式不能帶，已經從招式格拿掉。", Look.RED))
	right.add_child(_label("現在帶的招", Look.GOLD))
	_loadout(right)
	right.add_child(_button("換招式", func(): tab = "skill"; _refresh()))

func _loadout(to: Control) -> void:
	var row := HBoxContainer.new()
	to.add_child(row)
	for i in 5:
		var id: String = book.core if i == 4 else book.slots()[i]
		var b := _button("%s\n%s" % ["核心" if i == 4 else str(i + 1), Arts.name_of(id) if id != "" else "空"], func():
			if id != "":
				_open_node(id))
		b.custom_minimum_size = Vector2(_fs * 4.6, _fs * 3.3)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if i == 4:
			b.add_theme_color_override("font_color", Look.LIT)
		row.add_child(b)

func _open_node(id: String) -> void:
	for t in book.trees():
		if Arts.TREES[t].nodes.any(func(n): return n[0] == id):
			_tree = t
			_sel[t] = id
	tab = "skill"
	_refresh()

# ---------- 技能樹 ----------
func _skill() -> void:
	var trees: Array = book.trees()
	if not _tree in trees:
		_tree = trees[0]
	if not _sel.has(_tree):
		_sel[_tree] = Arts.moves(_tree)[0]
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", _fs)
	_body.add_child(row)
	var left := VBoxContainer.new()
	var w := _area().x * 0.56
	left.custom_minimum_size.x = w
	row.add_child(left)
	var top := HBoxContainer.new()
	left.add_child(top)
	if trees.size() > 1:
		for t in trees:
			var b := _button(Arts.TREES[t].name, func(): _scroll[_tree] = _sc.scroll_vertical; _sc = null; _tree = t; _refresh())
			b.toggle_mode = true
			b.button_pressed = t == _tree
			top.add_child(b)
	else:
		top.add_child(_label(Arts.TREES[_tree].name, Look.LIT, false))
	var gap := _label("全部學會" if book.free else "剩 %d 點" % book.left(), Look.LIT if not book.free else Look.DIM, false)
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(gap)
	var tv := TreeView.new()
	_sc = ScrollContainer.new()
	_sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(_sc)
	tv.setup(book, _tree, w - _fs, _fs)
	tv.sel = _sel[_tree]
	tv.picked.connect(func(id): _sel[_tree] = id; _refresh())
	_sc.add_child(tv)
	var sc := _sc
	var at: int = _scroll.get(_tree, 0)
	(func():
		await get_tree().process_frame
		if is_instance_valid(sc):
			sc.scroll_vertical = at).call()
	for t in 4:      # 跳階段
		if not Arts.TREES[_tree].nodes.any(func(n): return n[2] == t):
			continue
		var b := _button(Arts.TIER[t], func(): sc.scroll_vertical = int(tv.tops[t]))
		b.custom_minimum_size = Vector2(_fs * 3.4, _fs * 2.6)
		b.add_theme_color_override("font_color", Arts.TIER_COL[t].lightened(0.2))
		top.add_child(b)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(right)
	_node_info(_column(right, 0.0), _sel[_tree])
	_loadout(right)

func _node_info(v: VBoxContainer, id: String) -> void:
	var n: Array = Arts.node(id)
	var lv: int = book.level(id)
	var head := HBoxContainer.new()
	v.add_child(head)
	var t := TextureRect.new()
	t.texture = Look.tex(id)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	t.custom_minimum_size = Vector2.ONE * _fs * 2.8
	t.modulate = Look.LIT if n[5] == "c" else Look.INK
	head.add_child(t)
	var h := VBoxContainer.new()
	h.add_theme_constant_override("separation", 0)
	head.add_child(h)
	var name := _label(n[1], Look.LIT, false)
	name.add_theme_font_size_override("font_size", _fs * 3 / 2)
	h.add_child(name)
	h.add_child(_label("%s　%s" % [Arts.TIER[n[2]], {"a": "招式", "p": "被動", "c": "核心技能"}[n[5]]], Arts.TIER_COL[n[2]].lightened(0.2), false))
	v.add_child(_label(n[7], Look.BODY))
	if Arts.ARTS.has(id):
		var a: Dictionary = Arts.ARTS[id]
		var cost: Array = []
		if a.has("cd"):
			cost.append("冷卻 %s 秒" % str(a.get("cd3", a.cd) if lv >= 3 else a.cd))
		if a.get("st", 0) > 0:
			cost.append("耐力 %d" % a.st)
		if a.get("mp", 0) > 0:
			cost.append("魔力 %d" % a.mp)
		if n[5] == "c":
			cost.append("要核心量表全滿")
		if a.get("need", "") == "shield":
			cost.append("要拿盾")
		v.add_child(_label("　".join(cost), Look.DIM))
		if a.has("t3"):
			v.add_child(_label("第二段：威力 +25%%。第三段：%s" % a.t3, Look.LIT if lv >= 3 else Look.DIM))
	if not book.free:
		var why: String = book.why(id)
		var r := HBoxContainer.new()
		v.add_child(r)
		r.add_child(_button("學習" if lv == 0 else "強化到第 %d 段" % mini(3, lv + 1), func(): book.learn(id); _refresh(), why == ""))
		if why != "":
			r.add_child(_label(why, Look.RED))
	if not Arts.ARTS.has(id):
		if book.free:
			v.add_child(_label("被動已經生效，不用裝。", Look.DIM))
		return
	if lv <= 0:
		return
	if not book.fits(id):
		v.add_child(_label("副手要換成盾才能帶這一招。", Look.RED))
		return
	if n[5] == "c":
		v.add_child(_button("已經是核心技能" if book.core == id else "設成核心技能", func(): book.set_core(id); _refresh(), book.core != id))
	else:
		v.add_child(_label("放進哪一格", Look.GOLD))
		var r := HBoxContainer.new()
		v.add_child(r)
		for i in 4:
			var b := _button(str(i + 1), func(): book.put(i, id); _refresh())
			b.toggle_mode = true
			b.button_pressed = book.slots()[i] == id
			b.custom_minimum_size.x = _fs * 2.8
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			r.add_child(b)
	if book.free and id != "rift":
		var r := HBoxContainer.new()
		v.add_child(r)
		r.add_child(_label("強化", Look.GOLD, false))
		for i in 3:
			var b := _button("%d 段" % (i + 1), func(): book.stage[id] = i + 1; book.touch(); _refresh())
			b.toggle_mode = true
			b.button_pressed = lv == i + 1
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			r.add_child(b)

# ---------- 試招場 ----------
func _field() -> void:
	var v := _column(_body, 0.0)
	v.add_child(_label("對手", Look.GOLD))
	var g := GridContainer.new()
	g.columns = 3
	v.add_child(g)
	for f in world.FIELDS:
		var d: Array = world.FIELDS[f]
		var b := _button("%s\n%s" % [d[0], d[1]], func(): close(); go.emit(f))
		b.toggle_mode = true
		b.button_pressed = world.field == f
		b.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		b.custom_minimum_size = Vector2(_area().x / 3.0 - _fs, _fs * 5)
		g.add_child(b)
	v.add_child(_label("規則", Look.GOLD))
	var r := HFlowContainer.new()
	v.add_child(r)
	for e in [["nocd", "招式沒有冷卻"], ["core", "核心技能隨時可放"], ["god", "我不會受傷"], ["auto", "打完自動補怪"]]:
		var on: bool = world.sandbox[e[0]]
		var b := _button("%s：%s" % [e[1], "開" if on else "關"], func(): world.sandbox[e[0]] = not on; _refresh())
		b.toggle_mode = true
		b.button_pressed = on
		r.add_child(b)
	v.add_child(_label("技能點", Look.GOLD))
	var r2 := HFlowContainer.new()
	v.add_child(r2)
	for e in [[true, "全部學會"], [false, "照規則點：每種武器 %d 點" % book.POINTS]]:
		var b := _button(e[1], func(): book.set_free(e[0]); _refresh())
		b.toggle_mode = true
		b.button_pressed = book.free == e[0]
		r2.add_child(b)
	if not book.free:
		r2.add_child(_button("這把武器的點數全部收回", func(): book.wipe(); _refresh()))
	v.add_child(_label("想感受取捨，就切到「照規則點」，再到技能頁自己點。學會一招 1 點，每強化一段再 1 點；精通階段左右兩個方向只能選一邊。", Look.DIM))

# ---------- 設定 ----------
func _set_page() -> void:
	var keep := _body
	_body = _column(keep, 0.0)
	var s: Dictionary = Game.settings
	var px := _row([_label("畫質", Look.GOLD, false)])
	for e in [[0, "自動"], [400, "省電"], [600, "標準"], [860, "高"]]:
		var b := _button(e[1], func(): Game.set_setting("px", e[0]); _refresh())
		b.toggle_mode = true
		b.button_pressed = int(s.px) == e[0]
		px.add_child(b)
	_row([_button("聲音：%s" % ("關" if s.mute else "開"), func(): Game.set_setting("mute", not s.mute); _refresh()),
		_button("音樂：%s" % ("關" if s.get("nomusic", false) else "開"), func(): Game.set_setting("nomusic", not s.get("nomusic", false)); _refresh()),
		_button("影格率：%s" % ("顯示" if s.get("fps", true) else "隱藏"), func(): Game.set_setting("fps", not s.get("fps", true)); _refresh())])
	_row([_button("戰鬥鏡頭輔助：%s" % ("開" if s.get("assist", true) else "關"), func(): Game.set_setting("assist", not s.get("assist", true)); _refresh()),
		_button("震動：%s" % ("開" if s.get("buzz", true) else "關"), func(): Game.set_setting("buzz", not s.get("buzz", true)); Game.buzz(40); _refresh()),
		_button("全螢幕", func(): request_fullscreen.emit()), _button("調整按鍵", func(): request_layout_edit.emit())])
	for l in ["一到四號鍵和核心鍵：點一下就出招。招式打到之後，可以直接接下一招、翻滾或跳躍，不用等動作做完。",
		"副手鍵：做一個動作就回到主武器，不佔招式格。",
		"攻擊鍵：點一下是普攻，按住蓄力、放開是重擊，空中按是下劈。格擋鍵在敵人打到的瞬間按下是完美格擋。",
		"次元斬：按住核心鍵蓄力，放開才斬出去。其他核心技能點一下就好。",
		"鍵盤：WASD 移動、J 攻擊、K 格擋、空白鍵跳躍、Shift 翻滾、1～4 招式、R 核心、Q 副手、Tab 選單。"]:
		_body.add_child(_label(l, Look.DIM))
	_body = keep
