class_name Menu
extends Control
## 背包、能力、技能、設定四個分頁。打開時遊戲暫停。

signal closed
signal request_fullscreen
signal request_layout_edit
signal request_title
signal request_buddy(on: bool)

var profile: PlayerProfile
var tab := "bag"
var home := true                 ## 人在村裡，可以更換隨身武器
var _body: VBoxContainer
var _tabs: HBoxContainer
var _fs := 12

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false

func open(p: PlayerProfile, fs: int) -> void:
	profile = p
	_fs = fs
	visible = true
	if not profile.changed.is_connected(_refresh):
		profile.changed.connect(_refresh)
	_build()

func close() -> void:
	visible = false
	closed.emit()

func _build() -> void:
	for c in get_children():
		c.queue_free()
	var u: int = max(1, _fs / 12)
	var dim := ColorRect.new()
	dim.color = Color(UiTheme.BG, 0.7)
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
	panel.add_child(v)
	_tabs = HBoxContainer.new()
	v.add_child(_tabs)
	for e in [["bag", "背包"], ["attr", "能力"], ["skill", "技能"], ["set", "設定"]]:
		var b := _button(e[1], func(): tab = e[0]; _refresh())
		b.toggle_mode = true
		b.set_meta("tab", e[0])
		_tabs.add_child(b)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tabs.add_child(sp)
	_tabs.add_child(_button("關閉", close))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_body)
	_refresh()

func _button(text: String, cb: Callable, enabled: bool = true) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = not enabled
	b.custom_minimum_size = Vector2(_fs * 4, _fs * 2.6)
	b.pressed.connect(func(): Sfx.play("ui"); cb.call())
	return b

func _label(text: String, col: Color = UiTheme.INK, wrap: bool = true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

func _row(parts: Array) -> HBoxContainer:
	var h := HBoxContainer.new()
	for p in parts:
		h.add_child(p)
	_body.add_child(h)
	return h

func _refresh() -> void:
	if not visible or _body == null:
		return
	for b in _tabs.get_children():
		if b.has_meta("tab"):
			b.button_pressed = b.get_meta("tab") == tab
	for c in _body.get_children():
		c.queue_free()
	match tab:
		"bag": _bag()
		"attr": _attr()
		"skill": _skill()
		"set": _settings()

func _bag() -> void:
	var p := profile
	_body.add_child(_label("負重 %d／%d%s　　錢 %s" % [p.weight(), Items.CAP, "（太重，跑不快）" if p.over() > 0.0 else "", Contracts.coin(p.coin)], UiTheme.RED if p.over() > 0.0 else UiTheme.YELLOW))
	_body.add_child(_label("隨身武器（戰鬥中按「換武器」切換%s）" % ("" if home else "；要換成別把得回村裡"), UiTheme.YELLOW))
	for i in 2:
		_body.add_child(_label("%s：%s　重 %d%s" % ["一" if i == 0 else "二", Weapons.get_def(p.slots[i]).name, Items.GEAR[p.slots[i]].w, "　← 手上" if p.active == i else ""]))
	if p.count("shield") > 0:
		_row([_label("盾：%s，重 %d。%s" % ["帶著" if p.shield_on else "放在村裡", Items.GEAR.shield.w, Weapons.SHIELD.trait]), _button("放下" if p.shield_on else "帶上", func(): p.shield_on = not p.shield_on; p.changed.emit(), home)])
	_body.add_child(_label("武器", UiTheme.YELLOW))
	for id in Weapons.DEFS:
		if p.count(id) <= 0:
			continue
		var d: Dictionary = Weapons.DEFS[id]
		_row([_label("%s（重 %d）：%s" % [d.name, Items.GEAR[id].w, d.trait]), _button("裝到一", func(): p.equip(0, id), home and p.slots[0] != id), _button("裝到二", func(): p.equip(1, id), home and p.slots[1] != id)])
	_body.add_child(_label("物品（補給只能在村莊的補給處買，戰利品也在那裡賣）", UiTheme.YELLOW))
	for id in Items.DEFS:
		var d: Dictionary = Items.DEFS[id]
		if d.kind in ["weapon", "offhand"] or p.count(id) <= 0:
			continue
		if Items.LOOT.has(id):
			_row([_label("%s ×%d（一個重 %d）　%s" % [d.name, p.count(id), Items.LOOT[id].w, d.get("desc", "")]), _button("丟掉一個", func(): p.add(id, -1))])
		else:
			_body.add_child(_label("%s ×%d　%s" % [d.name, p.count(id), d.get("desc", "")]))

func _attr() -> void:
	var p := profile
	_body.add_child(_label("等級 %d　經驗 %d/%d　可用能力點 %d" % [p.level, p.xp, Skills.xp_need(p.level), p.attr_pts], UiTheme.YELLOW))
	for id in Skills.ATTRS:
		var d: Dictionary = Skills.ATTRS[id]
		_row([_label("%s %d　%s" % [d.name, p.attrs[id], d.desc]), _button("＋", func(): p.spend_attr(id), p.attr_pts > 0)])
	_body.add_child(_label("生命上限 %d　耐力上限 %d　近戰傷害 ×%.2f　遠程傷害 ×%.2f" % [p.max_hp(), p.max_st(), p.melee_mul(), p.ranged_mul()], UiTheme.DIM))
	_body.add_child(_label("每升一級得到 %d 點能力點與 %d 點技能點。" % [Skills.ATTR_PER_LEVEL, Skills.SKILL_PER_LEVEL], UiTheme.DIM))

func _skill() -> void:
	var p := profile
	_body.add_child(_label("可用技能點 %d" % p.skill_pts, UiTheme.YELLOW))
	for id in Skills.SKILLS:
		var d: Dictionary = Skills.SKILLS[id]
		var has := p.has_skill(id)
		_row([_label("%s：%s" % [d.name, d.desc], UiTheme.GREEN if has else UiTheme.INK), _button("已學會" if has else "學習", func(): p.learn(id), not has and p.skill_pts > 0)])

func _settings() -> void:
	var s: Dictionary = Game.settings
	var px := _row([_label("畫質", UiTheme.INK, false)])
	for e in [[0, "自動"], [400, "省電"], [600, "標準"], [860, "高"]]:
		var b := _button(e[1], func(): Game.set_setting("px", e[0]); _refresh())
		b.toggle_mode = true
		b.button_pressed = int(s.px) == e[0]
		px.add_child(b)
	_row([_button("聲音：%s" % ("關" if s.mute else "開"), func(): Game.set_setting("mute", not s.mute); _refresh()),
		_button("音樂：%s" % ("關" if s.get("nomusic", false) else "開"), func(): Game.set_setting("nomusic", not s.get("nomusic", false)); _refresh()),
		_button("影格率：%s" % ("顯示" if s.get("fps", true) else "隱藏"), func(): Game.set_setting("fps", not s.get("fps", true)); _refresh())])
	_row([_button("戰鬥鏡頭輔助：%s" % ("開" if s.get("assist", true) else "關"), func(): Game.set_setting("assist", not s.get("assist", true)); _refresh()),
		_button("再教一次操作", func(): Game.set_setting("hints", []); close()),
		_button("震動：%s" % ("開" if s.get("buzz", true) else "關"), func(): Game.set_setting("buzz", not s.get("buzz", true)); Game.buzz(40); _refresh())])
	_row([_button("方向：%s" % ("橫向" if s.landscape else "跟著手機"), func(): Game.set_setting("landscape", not s.landscape); _refresh()),
		_button("全螢幕", func(): request_fullscreen.emit()),
		_button("調整按鍵", func(): request_layout_edit.emit())])
	_row([_button("單人時麥琪同行：%s" % ("是" if s.get("buddy", true) else "否"), func(): request_buddy.emit(not s.get("buddy", true)); _refresh()),
		_button("回到標題", func(): request_title.emit())])
	_body.add_child(_label("移動與鏡頭：左下搖桿移動，拖曳畫面轉鏡頭，戰鬥時鏡頭會慢慢轉向敵人。跳起來可以越過圍欄與倒木；推著藤蔓牆往前走就會開始攀爬，爬牆會消耗耐力。", UiTheme.DIM))
	_body.add_child(_label("戰鬥：攻擊鍵點一下是輕擊，按住蓄力、放開砍下重擊，空中按是下劈。格擋鍵在敵人打到的瞬間按下是完美格擋，翻滾閃過攻擊會放慢時間。橘色血條代表敵人正要出手。", UiTheme.DIM))
	_body.add_child(_label("次元斬（了白）：按住專用鍵壓低身體蓄力，放開就斬開周圍整片範圍，收刀入鞘時一次結算傷害。蓄越久範圍越大。需要滿的劍勢，靠命中、完美格擋、看破與討伐累積；蓄力時翻滾可以取消。", UiTheme.DIM))
	_body.add_child(_label("遠征：在公告欄接委託，到補給處買補給，出門後自己決定深入或折返。驗證部位要帶回守望屋才算數。武器、補給、戰利品都有重量，超過上限會跑得慢、翻滾更累。倒下會掉一半戰利品，用掉的補給不會補回來。", UiTheme.DIM))
	_body.add_child(_label("同伴：按左側的指令鍵選一種。跟緊，只打靠近你的敵人；進攻，主動找附近的敵人，打完會自己回來；守住這裡，留在原地，你走太遠才會跟上。同伴倒下時靠過去就能扶起來。", UiTheme.DIM))
	_body.add_child(_label("魔眼：看見敵人正在進行的動作接下來會到哪裡。開著會消耗魔力，用到見底會傷眼。完美格擋與看破可以回復魔力。", UiTheme.DIM))
	_body.add_child(_label("鍵盤：WASD 移動、J 攻擊、K 格擋、空白鍵跳躍、Shift 翻滾、E 魔眼、R 次元斬、H 繃帶、Q 換武器、1／2／3 指揮同伴、Tab 背包。", UiTheme.DIM))
	_body.add_child(_label("版本 v%s" % Game.VERSION, UiTheme.DIM))
	_row([_button("重置進度（等級、點數、技能、錢、裝備、委託歸零）", func(): Game.reset_progress(); _refresh())])
