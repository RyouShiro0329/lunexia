class_name Menu
extends Control
## 背包、武器、技能、能力、設定五個分頁。打開時遊戲暫停。

signal closed
signal request_fullscreen
signal request_layout_edit
signal request_title
signal request_buddy(on: bool)

var profile: PlayerProfile
var tabs := [["bag", "背包"], ["weapon", "武器"], ["skill", "技能"], ["attr", "能力"], ["set", "設定"]]
var tab := "bag"
var home := true                 ## 人在村裡，可以更換武器與副手
var skill := SkillPage.new()     ## 一直留著，才記得看到哪一頁、捲到哪裡
var note := ""                   ## 分頁列中間的一句話
var _body: Control
var _tabs: HBoxContainer
var _late := false               ## 已經排好等一下要補畫
var _sc: ScrollContainer         ## 背包、能力、設定頁的捲動框
var _sc_tab := ""                ## 上面那個框是哪一頁的
var _at := {}                    ## 每一頁捲到哪裡，重畫之後停在原來的地方
var _back := 0                   ## 還要幾格把捲動位置放回去
var _fs := 12

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(skill) and skill.get_parent() == null:
		skill.free()

func open(p: PlayerProfile, fs: int, t: String = "") -> void:
	if not visible:
		_sc = null
		_at.clear()
	profile = p
	_fs = fs
	if t != "":
		tab = t
	visible = true
	if not profile.changed.is_connected(_on_changed):
		profile.changed.connect(_on_changed)
	_build()

func close() -> void:
	visible = false
	closed.emit()

## 內容可以用多寬
func wide() -> float:
	return size.x - 38 * _fs / 12.0

## 直向拿手機：左右放不下兩欄，要改成上下排
func tall() -> bool:
	return size.x < size.y

func _build() -> void:
	if skill.get_parent() != null:
		skill.get_parent().remove_child(skill)
	for c in get_children():
		c.queue_free()
	var u: int = max(1, _fs / 12)
	var dim := ColorRect.new()
	dim.color = Color(UiTheme.BG, 0.42)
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
	var tight := tall()
	for e in tabs:
		var b := UiTheme.choice(e[1], _fs, tab == e[0], _open_tab.bind(e[0]), 3.4 if tight else 5.0)
		b.set_meta("tab", e[0])
		_tabs.add_child(b)
	var l := UiTheme.label(note if wide() > _fs * 44 else "", UiTheme.DIM, false)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tabs.add_child(l)
	_tabs.add_child(UiTheme.button("關閉", _fs, close, true, 3.4 if tight else 5.0))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_body)
	_refresh()

func _open_tab(t: String) -> void:
	tab = t
	_refresh()

func _button(text: String, cb: Callable, enabled: bool = true) -> Button:
	return UiTheme.button(text, _fs, cb, enabled)

func _label(text: String, col: Color = UiTheme.BODY, wrap: bool = true) -> Label:
	return UiTheme.label(text, col, wrap)

func _row(to: Control, parts: Array) -> HBoxContainer:
	var h := HBoxContainer.new()
	for p in parts:
		h.add_child(p)
	to.add_child(h)
	return h

## 武器頁與技能頁按出來的變動它們自己會重畫。別處來的（連線時世界不會停，同伴打倒敵人照樣升級）在這裡補。
## 設定頁沒有角色的資料，不用跟著重畫，不然問到一半的「真的要全部重來？」會不見
func _on_changed() -> void:
	if visible and not _late and tab != "set":
		_late = true
		get_tree().process_frame.connect(_catch_up, CONNECT_ONE_SHOT)

func _catch_up() -> void:
	_late = false
	if not visible or tab == "set":
		return
	if not tab in ["weapon", "skill"]:
		_refresh()
	elif _body.get_child_count() > 0:
		_body.get_child(-1).catch_up()

## 重畫之後捲回原來的地方。排版完才知道有多長，所以在排版之後、畫出來之前放回去
func _process(_dt: float) -> void:
	if _back > 0:
		_back -= 1
		if is_instance_valid(_sc):
			_sc.scroll_vertical = _at.get(_sc_tab, 0)

func _refresh() -> void:
	if not visible or _body == null:
		return
	if _back == 0 and is_instance_valid(_sc):
		_at[_sc_tab] = _sc.scroll_vertical
	_sc = null
	for b in _tabs.get_children():
		if b.has_meta("tab"):
			b.button_pressed = b.get_meta("tab") == tab
	if skill.get_parent() != null:
		skill.get_parent().remove_child(skill)
	UiTheme.empty(_body)
	match tab:
		"weapon":
			var w := WeaponPage.new()
			w.to_skills.connect(_open_tab.bind("skill"))
			_body.add_child(w)
			w.vertical = tall()
			w.setup(profile, _fs, wide(), home)
		"skill":
			_body.add_child(skill)
			skill.home = home
			skill.vertical = tall()
			skill.setup(profile, _fs, wide())
		_:
			var v := UiTheme.column(_body)
			_sc = v.get_parent()
			_sc_tab = tab
			_back = 2
			_page(v)

func _page(v: VBoxContainer) -> void:
	match tab:
		"bag": _bag(v)
		"attr": _attr(v)
		"set": _settings(v)

func _bag(v: VBoxContainer) -> void:
	var p := profile
	v.add_child(_label("負重 %d／%d%s　　錢 %s" % [p.weight(), Items.CAP, "（太重，跑不快）" if p.over() > 0.0 else "", Contracts.coin(p.coin)], UiTheme.RED if p.over() > 0.0 else UiTheme.LIT))
	var gear := [p.weapon()]
	if p.off() != "" and p.off() != p.weapon():
		gear.append(p.off())
	v.add_child(_label("帶在身上：" + "、".join(gear.map(func(k): return "%s（重 %d）" % [Items.name_of(k), Items.GEAR[k].w])), UiTheme.GOLD))
	var rest := Items.GEAR.keys().filter(func(k): return p.owns(k) and not k in gear)
	v.add_child(_label("放在村裡：" + ("、".join(rest.map(func(k): return Items.name_of(k))) if not rest.is_empty() else "沒有"), UiTheme.DIM))
	v.add_child(_label("物品（補給只能在村莊的補給處買，戰利品也在那裡賣）", UiTheme.GOLD))
	for id in Items.DEFS:
		var d: Dictionary = Items.DEFS[id]
		if d.kind in ["weapon", "offhand"] or p.count(id) <= 0:
			continue
		if Items.LOOT.has(id):
			_row(v, [UiTheme.picture(Items.icon_of(id), _fs * 2.6, Color.WHITE), _label("%s ×%d（一個重 %d）　%s" % [d.name, p.count(id), Items.LOOT[id].w, d.get("desc", "")]), _button("丟掉一個", func(): p.add(id, -1))])
		else:
			_row(v, [UiTheme.picture(Items.icon_of(id), _fs * 2.6, Color.WHITE), _label("%s ×%d　%s" % [d.name, p.count(id), d.get("desc", "")])])

func _attr(v: VBoxContainer) -> void:
	var p := profile
	v.add_child(_label("角色等級 %d　經驗 %d／%d　可用屬性點 %d" % [p.level, p.xp, Skills.xp_need(p.level), p.attr_pts], UiTheme.LIT))
	for id in Skills.ATTRS:
		var d: Dictionary = Skills.ATTRS[id]
		_row(v, [_label("%s %d　%s" % [d.name, p.attrs[id], d.desc]), _button("＋1", func(): p.spend_attr(id), p.attr_pts > 0)])
	v.add_child(_label("生命上限 %d　耐力上限 %d　近戰 ×%.2f　箭與投擲 ×%.2f　法術與劍氣 ×%.2f" % [p.max_hp(), p.max_st(), p.melee_mul(), p.ranged_mul(), p.magic_mul()], UiTheme.GOLD))
	v.add_child(_label("角色每升一級得到 %d 點屬性點。技能點另外算：武器的熟練度每升一級給 1 點，在技能頁用。" % Skills.ATTR_PER_LEVEL, UiTheme.DIM))

## 開關類的設定：亮著是開
func _switch(text: String, key: String, on: bool, value) -> Button:
	return UiTheme.choice(text, _fs, on, func(): Game.set_setting(key, value); _refresh(), 7.0)

func _settings(v: VBoxContainer) -> void:
	var s: Dictionary = Game.settings
	var px := _row(v, [_label("畫質", UiTheme.GOLD, false)])
	for e in [[0, "自動"], [400, "省電"], [600, "標準"], [860, "高"]]:
		px.add_child(UiTheme.choice(e[1], _fs, int(s.px) == e[0], func(): Game.set_setting("px", e[0]); _refresh()))
	var r := HFlowContainer.new()
	v.add_child(r)
	r.add_child(_switch("聲音：%s" % ("關" if s.mute else "開"), "mute", not s.mute, not s.mute))
	r.add_child(_switch("音樂：%s" % ("關" if s.get("nomusic", false) else "開"), "nomusic", not s.get("nomusic", false), not s.get("nomusic", false)))
	r.add_child(_switch("戰鬥鏡頭輔助：%s" % ("開" if s.get("assist", true) else "關"), "assist", s.get("assist", true), not s.get("assist", true)))
	var bz := _switch("震動：%s" % ("開" if s.get("buzz", true) else "關"), "buzz", s.get("buzz", true), not s.get("buzz", true))
	bz.pressed.connect(func(): Game.buzz(40))
	r.add_child(bz)
	r.add_child(_switch("影格率：%s" % ("顯示" if s.get("fps", true) else "隱藏"), "fps", s.get("fps", true), not s.get("fps", true)))
	r.add_child(_switch("方向：%s" % ("橫向" if s.landscape else "跟著手機"), "landscape", s.landscape, not s.landscape))
	r.add_child(_button("全螢幕", func(): request_fullscreen.emit()))
	r.add_child(_button("調整按鍵", func(): request_layout_edit.emit()))
	_more_settings(v, r)
	for l in ["移動與鏡頭：左下搖桿移動，拖曳畫面轉鏡頭，戰鬥時鏡頭會慢慢轉向敵人。跳起來可以越過圍欄與倒木；推著藤蔓牆往前走就會開始攀爬，爬牆會消耗耐力。",
		"戰鬥：攻擊鍵點一下是輕擊，按住蓄力、放開砍下重擊，空中按是下劈。格擋鍵在敵人打到的瞬間按下是完美格擋，翻滾閃過攻擊會放慢時間。橘色血條代表敵人正要出手。",
		"招式：1 到 4 號鍵和核心鍵點一下就出招。招式打到之後可以直接接下一招、翻滾或跳躍，不用等動作做完。副手鍵做一個動作就回到主武器，不佔招式格。",
		"核心技能：靠命中、完美格擋、看破與討伐集氣，滿了才能放。次元斬要按住蓄力，放開才斬出去，蓄越久範圍越大，蓄力時翻滾可以取消。",
		"熟練度：用哪把武器打倒敵人，那把武器的熟練度就會漲，每級給 1 點技能點。15 級選職業，30、70、120 級再各轉一次。換職業只退回職業頁的點數，熟練度保留。"] + _more_help() + [
		"鍵盤：WASD 移動、J 攻擊、K 格擋、空白鍵跳躍、Shift 翻滾、1～4 招式、R 核心、Q 副手、E 魔眼、H 繃帶、F 剝取、Z／X／C 指揮同伴、Tab 選單。",
		"版本 v%s" % Game.VERSION]:
		v.add_child(_label(l, UiTheme.DIM))
	_last_settings(v)

# 試玩版沒有這三段
func _more_settings(_v: VBoxContainer, r: Control) -> void:
	var s: Dictionary = Game.settings
	r.add_child(_button("再教一次操作", func(): Game.set_setting("hints", []); close()))
	r.add_child(UiTheme.choice("單人時麥琪同行：%s" % ("是" if s.get("buddy", true) else "否"), _fs, s.get("buddy", true), func(): request_buddy.emit(not s.get("buddy", true)); _refresh()))
	r.add_child(_button("回到標題", func(): request_title.emit()))

func _more_help() -> Array:
	return ["遠征：在公告欄接委託，到補給處買補給，出門後自己決定深入或折返。驗證部位要帶回守望屋才算數。武器、副手、補給、戰利品都有重量，超過上限會跑得慢、翻滾更累。倒下會掉一半戰利品，用掉的補給不會補回來。",
		"同伴：按左側的指令鍵選一種。跟緊，只打靠近你的敵人；進攻，主動找附近的敵人，打完會自己回來；守住這裡，留在原地，你走太遠才會跟上。同伴倒下時靠過去就能扶起來。",
		"魔眼：看見敵人正在進行的動作接下來會到哪裡。開著會消耗魔力，用到見底會傷眼。完美格擋與看破可以回復魔力。"]

func _last_settings(v: VBoxContainer) -> void:
	var ask := HFlowContainer.new()
	var first := _button("重置進度（等級、熟練度、點數、錢、裝備、委託歸零）", func(): pass)
	first.pressed.connect(func(): first.visible = false; ask.visible = true)
	ask.visible = false
	ask.add_child(_label("真的要全部重來？之後救不回來。", UiTheme.RED, false))
	ask.add_child(_button("全部歸零", func(): Game.reset_progress(); request_title.emit()))      # 進行中的委託也不留，回標題重新開始
	ask.add_child(_button("不要", func(): first.visible = true; ask.visible = false))
	v.add_child(first)
	v.add_child(ask)
