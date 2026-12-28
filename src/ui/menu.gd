class_name Menu
extends Control
## 背包、地圖、武器、技能、能力、設定六個分頁。打開時遊戲暫停。
## 合成與傷勢從背包頁進去，各自是單獨一整頁，沒有分頁列，左上角返回背包。

signal closed
signal request_fullscreen
signal request_layout_edit
signal request_title
signal request_buddy(on: bool)
signal request_ride(id: String)   ## 從地圖頁搭駕籠到另一處驛站
signal request_pitch()            ## 從背包頁紮營

var profile: PlayerProfile
var tabs := [["bag", "背包"], ["map", "地圖"], ["weapon", "武器"], ["skill", "技能"], ["attr", "能力"], ["set", "設定"]]
var tab := "bag"
const BAG := {"item": "背包", "craft": "合成", "wound": "傷勢"}
var part := "item"               ## 背包分頁裡看的是哪一頁
var picked := ""                 ## 背包頁點了哪一格
var hero: Hero                   ## 傷勢要看角色現在的樣子，由主程式給
var calm := true                 ## 附近沒有敵人，可以合成
var bench := CraftPage.clean()   ## 合成的格子裡放了什麼
var home := true                 ## 人在村裡，可以更換武器與副手
var skill := SkillPage.new()     ## 一直留著，才記得看到哪一頁、捲到哪裡
var note := ""                   ## 分頁列中間的一句話
var _body: Control
var _tabs: HBoxContainer         ## 最上面一列：分頁，或單獨一頁的標題
var _head := ""                  ## 最上面那一列現在是給哪一頁的
var _late := false               ## 已經排好等一下要補畫
var _at := {}                    ## 背包、武器、能力、設定頁捲到哪裡，重畫之後停在原來的地方
var _fs := 12
var _keys_open := false          ## 設定頁正在看鍵盤按鍵
var _wait_key := ""              ## 正在等新按鍵的動作

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(skill) and skill.get_parent() == null:
		skill.free()

func open(p: PlayerProfile, fs: int, t: String = "") -> void:
	if not visible:
		_at.clear()
		_keys_open = false
		_wait_key = ""
	profile = p
	_fs = fs
	if BAG.has(t):
		tab = "bag"
		part = t
	elif t != "":
		tab = t
		part = "item"
	visible = true
	if not profile.changed.is_connected(_on_changed):
		profile.changed.connect(_on_changed)
	_build()

func close() -> void:
	_wait_key = ""
	bench.t = -1.0
	visible = false
	closed.emit()

## 內容可以用多寬
func wide() -> float:
	return size.x - 2 * UiTheme.SIDE * _fs / 12.0

## 直向拿手機：左右放不下兩欄，要改成上下排
func tall() -> bool:
	return size.x < size.y

func _build() -> void:
	HoldScroll.note(self, _at)      # 改設定、轉方向會整個重建，先記下來
	if skill.get_parent() != null:
		skill.get_parent().remove_child(skill)
	for c in get_children():
		c.queue_free()
	var u: int = max(1, _fs / 12)
	var panel := UiTheme.full_page(_fs)
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6 * u)
	panel.add_child(v)
	_tabs = HBoxContainer.new()
	_head = ""
	v.add_child(_tabs)
	v.add_child(UiTheme.rule(_fs))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_body)
	_refresh()

## 現在是不是單獨一整頁（合成、傷勢）
func alone() -> bool:
	return tab == "bag" and part != "item"

## 最上面一列。一般是六個分頁；合成與傷勢是「返回背包」和頁名
func _fill_head() -> void:
	var now := part if alone() else "tabs"
	if _head != now:
		_head = now
		UiTheme.empty(_tabs)
		var w := 2.9 if tall() else 5.0      # 直拿時六個分頁加關閉要排得進一列
		if alone():
			_tabs.add_child(UiTheme.button("返回背包", _fs, back, true, 5.6))
			_tabs.add_child(UiTheme.head(BAG[part], _fs, UiTheme.LIT))
		else:
			for e in tabs:
				var b := UiTheme.tab(e[1], _fs, tab == e[0], _open_tab.bind(e[0]), w)
				b.set_meta("tab", e[0])
				_tabs.add_child(b)
		var l := UiTheme.label(note if wide() > _fs * 44 and not alone() else "", UiTheme.DIM, false)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_tabs.add_child(l)
		_tabs.add_child(UiTheme.button("關閉", _fs, close, true, w))
	for b in _tabs.get_children():
		if b.has_meta("tab"):
			b.button_pressed = b.get_meta("tab") == tab

## 返回一層：從合成、傷勢回到背包。已經在分頁上就回傳 false
func back() -> bool:
	if not alone():
		return false
	bench.t = -1.0
	_go("item")
	return true

func _go(p: String) -> void:
	part = p
	_refresh()

func _open_tab(t: String) -> void:
	_keys_open = false
	_wait_key = ""
	tab = t
	part = "item"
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

func _refresh() -> void:
	if not visible or _body == null:
		return
	HoldScroll.note(_body, _at)
	_fill_head()
	if skill.get_parent() != null:
		skill.get_parent().remove_child(skill)
	UiTheme.empty(_body)
	match tab:
		"weapon":
			var w := WeaponPage.new()
			w.to_skills.connect(_open_tab.bind("skill"))
			_body.add_child(w)
			w.vertical = tall()
			w.at = _at
			w.setup(profile, _fs, wide(), home)
		"skill":
			_body.add_child(skill)
			skill.home = home
			skill.vertical = tall()
			skill.setup(profile, _fs, wide())
		"bag":
			_bag_page()
		"map":
			var m := MapPage.new()
			m.go.connect(func(id): request_ride.emit(id))
			m.vertical = tall()
			_body.add_child(m)
			m.setup(hero, _fs, wide(), _at)
		_:
			var v := UiTheme.column(_body)
			v.get_parent().back("keys" if _keys_open and tab == "set" else tab, _at)
			_page(v)

func _page(v: VBoxContainer) -> void:
	match tab:
		"attr": _attr(v)
		"set": _settings(v)

func _bag_page() -> void:
	if part == "item":
		var b := BagPage.new()
		b.at = _at
		b.go.connect(_go)
		b.to_tab.connect(_open_tab)
		b.pitch.connect(func(): request_pitch.emit())
		b.look.connect(func(id): picked = id; _refresh())
		b.mix.connect(func(id): bench.merge(CraftPage.clean().merged({"mix": [id], "look": id, "notes": false}, true), true); _go("craft"))
		_body.add_child(b)
		b.setup(profile, hero, _fs, tall(), picked)
		return
	if part == "craft":
		var c := CraftPage.new()
		c.vertical = tall()
		c.bench = bench
		c.calm = calm
		c.at = _at
		_body.add_child(c)
		c.setup(profile, _fs, wide())
		return
	var v := UiTheme.column(_body)
	v.get_parent().back(part, _at)
	var w := WoundPage.new()
	v.add_child(w)
	w.setup(hero, _fs)
	_more_wound(v)
	var g := WoundPage.new()
	v.add_child(g)
	g.guide(_fs)

## 試玩版在現有的傷底下多放幾顆測試用的按鈕
func _more_wound(_v: VBoxContainer) -> void:
	pass

## 上面名稱、下面說明的兩行字
func _two(name: String, say: String) -> VBoxContainer:
	var t := VBoxContainer.new()
	t.add_theme_constant_override("separation", 0)
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_child(_label(name, UiTheme.INK))
	t.add_child(_label(say, UiTheme.DIM))
	return t

func _attr(v: VBoxContainer) -> void:
	var p := profile
	v.add_child(_label("角色等級 %d　經驗 %d／%d　可用屬性點 %d" % [p.level, p.xp, Skills.xp_need(p.level), p.attr_pts], UiTheme.LIT))
	for id in Skills.ATTRS:
		var d: Dictionary = Skills.ATTRS[id]
		var h := UiTheme.card(v, _fs)
		h.add_child(_two("%s　%d" % [d.name, p.attrs[id]], d.desc))
		h.add_child(_button("＋1", func(): p.spend_attr(id), p.attr_pts > 0))
	v.add_child(_label("生命上限 %d　耐力上限 %d　近戰 ×%.2f　箭與投擲 ×%.2f　法術與劍氣 ×%.2f" % [p.max_hp(), p.max_st(), p.melee_mul(), p.ranged_mul(), p.magic_mul()], UiTheme.GOLD))
	v.add_child(_label("角色每升一級得到 %d 點屬性點。技能點另外算：武器的熟練度每升一級給 1 點，在技能頁用。" % Skills.ATTR_PER_LEVEL, UiTheme.DIM))

## 開關類的設定：亮著是開
func _switch(text: String, key: String, on: bool, value) -> Button:
	return UiTheme.choice(text, _fs, on, func(): Game.set_setting(key, value); _refresh(), 7.0)

## 一段設定：小標題，下面一排會自己換行的按鈕
func _group(v: VBoxContainer, title: String) -> HFlowContainer:
	UiTheme.section(v, title, _fs)
	var r := HFlowContainer.new()
	v.add_child(r)
	return r

## 百分比類的設定。寬的畫面一排放兩條；sound 是停手時試聽的聲音
func _slides(v: VBoxContainer, rows: Array) -> void:
	var g := GridContainer.new()
	g.columns = 1 if tall() else 2
	g.add_theme_constant_override("h_separation", _fs * 2)
	v.add_child(g)
	for e in rows:
		var s := UiTheme.slider(_fs, Game.RANGES[e[1]][0], Game.RANGES[e[1]][1], Game.settings[e[1]], func(n): Game.tune(e[1], n))
		if e.size() > 2:
			s.drag_ended.connect(func(_moved): Sfx.play(e[2]))
		g.add_child(UiTheme.slide_row(e[0], _fs, s, 6.2))

func _settings(v: VBoxContainer) -> void:
	if _keys_open:
		_key_page(v)
		return
	var s: Dictionary = Game.settings
	var r := _group(v, "聲音")
	r.add_child(_switch("聲音：%s" % ("關" if s.mute else "開"), "mute", not s.mute, not s.mute))
	_slides(v, [["全部音量", "vol_all", "cut"], ["配樂", "vol_music"], ["音效", "vol_sfx", "cut"], ["環境音", "vol_amb"]])
	r = _group(v, "操作")
	r.add_child(_button("調整觸控按鍵", func(): request_layout_edit.emit()))
	r.add_child(_button("更改鍵盤按鍵", func(): _show_keys(true)))
	r.add_child(_switch("戰鬥鏡頭輔助：%s" % ("開" if s.assist else "關"), "assist", s.assist, not s.assist))
	r.add_child(_switch("鏡頭上下：%s" % ("相反" if s.flip_y else "一般"), "flip_y", s.flip_y, not s.flip_y))
	var bz := _switch("手機震動：%s" % ("開" if s.buzz else "關"), "buzz", s.buzz, not s.buzz)
	bz.pressed.connect(func(): Game.buzz(40))
	r.add_child(bz)
	_slides(v, [["鏡頭靈敏度", "cam_speed"], ["鏡頭距離", "cam_dist"]])
	r = _group(v, "畫面")
	r.add_child(_label("場景畫風", UiTheme.BODY, false))
	for e in SceneLook.NAMES:
		r.add_child(UiTheme.choice(e[1], _fs, s.look == e[0], func(): Game.set_setting("look", e[0]); _refresh(), 6.4))
	r.add_child(_label("畫質", UiTheme.BODY, false))
	for e in [[0, "自動"], [400, "省電"], [600, "標準"], [860, "高"]]:
		r.add_child(UiTheme.choice(e[1], _fs, int(s.px) == e[0], func(): Game.set_setting("px", e[0]); _refresh()))
	r.add_child(_label("畫面幀數", UiTheme.BODY, false))
	for e in [[30, "30"], [60, "60"], [120, "120"], [0, "不限"]]:
		r.add_child(UiTheme.choice(e[1], _fs, int(s.cap) == e[0], func(): Game.set_setting("cap", e[0]); _refresh()))
	r.add_child(_switch("顯示幀數：%s" % ("開" if s.fps else "關"), "fps", s.fps, not s.fps))
	r.add_child(_switch("減少閃光：%s" % ("開" if s.calm else "關"), "calm", s.calm, not s.calm))
	r.add_child(_switch("方向：%s" % ("橫向" if s.landscape else "跟著手機"), "landscape", s.landscape, not s.landscape))
	r.add_child(_button("全螢幕", func(): request_fullscreen.emit()))
	_slides(v, [["畫面晃動", "shake"]])
	_more_settings(v)
	UiTheme.section(v, "操作說明", _fs)
	for l in ["移動與鏡頭：左下搖桿移動，拖曳畫面轉鏡頭，戰鬥時鏡頭會慢慢轉向敵人。跳起來可以越過圍欄與倒木；推著藤蔓牆往前走就會開始攀爬，爬牆會消耗耐力。",
		"戰鬥：攻擊鍵點一下是輕擊，按住蓄力、放開砍下重擊，空中按是下劈。格擋鍵在敵人打到的瞬間按下是完美格擋，翻滾閃過攻擊會放慢時間。橘色血條代表敵人正要出手。",
		"招式：1 到 4 號鍵和核心鍵點一下就出招。招式打到之後可以直接接下一招、翻滾或跳躍，不用等動作做完。副手鍵做一個動作就回到主武器，不佔招式格。",
		"核心技能：靠命中、完美格擋、看破與討伐集氣，滿了才能放。次元斬要按住蓄力 1.5 秒，蓄滿再放開才會出手；沒蓄滿就放開、翻滾或被打斷都算施放失敗，會扣一半。",
		"熟練度：用哪把武器打倒敵人，那把武器的熟練度就會漲，每級給 1 點技能點。15 級選職業，30、70、120 級再各轉一次。換職業只退回職業頁的點數，熟練度保留。每把武器可以存三組配點，在村裡的技能頁上方一點就整套換掉。"] + _more_help() + [
		"版本 v%s" % Game.VERSION]:
		v.add_child(_label(Heroes.teach(profile.who, l), UiTheme.DIM))
	UiTheme.section(v, "遇到問題", _fs)
	v.add_child(_label("按下面這顆，把版本、手機型號、設定與引擎記下的錯誤複製起來，連同當時在做什麼一起貼給開發者。只會放進剪貼簿，不會自己傳出去。", UiTheme.DIM))
	var dg := _button("複製診斷資料", func(): pass)
	dg.pressed.connect(func(): dg.text = "已複製，可以貼上了" if Diag.copy(get_tree().current_scene) else "這個瀏覽器不讓遊戲複製，再按一次試試")
	v.add_child(dg)
	v.add_child(_button("設定改回預設（進度、按鍵的位置與鍵盤按鍵不變）", func(): Game.reset_settings(); _refresh()))
	_last_settings(v)

# ---------- 鍵盤按鍵 ----------
func _show_keys(on: bool) -> void:
	_keys_open = on
	_wait_key = ""
	_refresh()
	for k in ["set", "keys"]:      # 兩頁來回切換都從頭看起
		_at.erase(k)
	_body.get_child(-1).hold(0)

func _key_page(v: VBoxContainer) -> void:
	_row(v, [_button("返回設定", func(): _show_keys(false)), _button("全部改回預設", func(): _wait_key = ""; Game.set_setting("keys", {}); _refresh())])
	v.add_child(_label("接了鍵盤才用得到。點一個動作，再按新的按鍵；按鍵本來有別的用途時，兩個動作會互換。按 Esc 取消。" if _wait_key == "" else "請按「%s」的新按鍵，按 Esc 取消。" % Heroes.teach(profile.who, KeyMap.DEFS[_wait_key][0]), UiTheme.DIM if _wait_key == "" else UiTheme.LIT))
	var g := GridContainer.new()
	g.columns = 2 if tall() else 4
	v.add_child(g)
	for id in KeyMap.DEFS:
		var b := UiTheme.choice("%s：%s" % [Heroes.teach(profile.who, KeyMap.DEFS[id][0]), "？" if _wait_key == id else KeyMap.label(KeyMap.code(id))], _fs, _wait_key == id, func(): _wait_key = "" if _wait_key == id else id; _refresh())
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(b)

func _input(ev: InputEvent) -> void:
	if not visible or _wait_key == "" or not ev is InputEventKey or not ev.pressed or ev.echo:
		return
	get_viewport().set_input_as_handled()
	var id := _wait_key
	_wait_key = ""
	if ev.keycode != KEY_ESCAPE and ev.keycode != KEY_NONE:
		KeyMap.bind(id, ev.keycode)
	_refresh()

# 試玩版沒有這三段
func _more_settings(v: VBoxContainer) -> void:
	var s: Dictionary = Game.settings
	var r := _group(v, "遊戲")
	r.add_child(_button("再教一次操作", func(): Game.set_setting("hints", []); close()))
	r.add_child(UiTheme.choice("單人時同伴同行：%s" % ("是" if s.buddy else "否"), _fs, s.buddy, func(): request_buddy.emit(not s.buddy); _refresh()))
	r.add_child(_button("回到標題", func(): request_title.emit()))

func _more_help() -> Array:
	return ["遠征：在公告欄接委託，到補給處買補給，出門後自己決定深入或折返。驗證部位要帶回公告欄或守望屋才算數。走到驛站就會記下來，之後站在任何一處驛站，付幾個銅錢就能搭駕籠到另一處。武器、副手、補給、戰利品都有重量，超過上限會跑得慢、翻滾更累。倒下會掉一半戰利品，用掉的補給不會補回來。",
		"野外：倒木和枯木撿得到樹枝，樹樁的木心有樹脂，溪邊長苔的石頭採得到水苔。樹枝、樹脂加一張獸皮，就能合成紮營組。在平坦的空地從背包打開，便有自己的營地，坐在火旁一會兒，I、II 級的傷會好。一次只能有一座，不能當成驛站。",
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
