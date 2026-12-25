class_name WeaponPage
extends BoxContainer
## 武器頁：左邊是帶哪兩把與全部武器，右邊是手上那把的說明與副手。直向拿手機時上下排（vertical 由選單設定）。
## 正式版選單與招式試玩版共用。

signal to_skills                 ## 按了「技能與職業」

var profile: PlayerProfile
var home := true                 ## 人在村裡才能換武器
var _shown: Array = []           ## 目前畫出來的是哪些數字
var _pair := false               ## 正在挑收在身上的那一把
var _fs := 12
var _w := 0.0

func setup(p: PlayerProfile, fs: int, wide: float, at_home: bool) -> void:
	profile = p
	_fs = fs
	_w = wide
	home = at_home
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", fs)
	refresh()

## 熟練度、經驗有沒有被別處改掉
func _facts() -> Array:
	var g := profile.growth
	return [g.main, g.second, g.off(), g.lv(), g.of().xp, g.title()]

func catch_up() -> void:
	if _shown != _facts():
		refresh()

func refresh() -> void:
	var at := get_children().filter(func(c): return c is ScrollContainer and c.visible).map(func(c): return c.scroll_vertical)
	_shown = _facts()
	_fill()
	if at.any(func(k): return k > 0):      # 重畫之後捲回原來的位置
		var now := get_children().filter(func(c): return c is ScrollContainer and c.visible)
		await get_tree().process_frame
		for i in mini(at.size(), now.size()):
			if is_instance_valid(now[i]):
				now[i].scroll_vertical = at[i]

func _fill() -> void:
	UiTheme.empty(self)
	var g := profile.growth
	var left := UiTheme.column(self, _w if vertical else _w * 0.46)
	_two(left, g)
	var grid := GridContainer.new()
	grid.columns = 2 if left.get_parent().custom_minimum_size.x > _fs * 20 else 1
	left.add_child(grid)
	for w in Arts.ORDER + g.known:
		var own: bool = profile.can_equip(w)
		var line: String = "熟練 %d　%s" % [g.of(w).lv, g.title(w)] if own else "還沒有"
		if g.free:
			line = g.title(w) if g.job(w) >= 0 else "%s種職業" % ["", "一", "兩", "三", "四"][Arts.job_count(w)]
		if Arts.CAST.has(w):      # 特殊角色：沒有職業，寫手上拿什麼
			line = "%s拿%s" % ["" if g.free else "熟練 %d　" % g.of(w).lv, Arts.W[Arts.base(w)].name]
		var tuck: bool = g.second == w
		var b := UiTheme.choice("%s%s\n%s" % [Arts.W[w].name, "（收著）" if tuck else "", line], _fs, tuck if _pair else g.main == w, func(): _choose(w))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(_fs * 8, _fs * 3.9)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = not own or not home and g.main != w or _pair and Arts.base(w) == Arts.base(g.main)
		grid.add_child(UiTheme.with_icon(b, Arts.W[w].icon))
	if not home:
		left.add_child(UiTheme.label("要換武器或副手得回村裡。招式和技能點隨時可以改。", UiTheme.DIM))
	elif not g.free:
		left.add_child(UiTheme.label("其他武器在村裡的補給處買。熟練度跟著武器走，用那把武器打倒敵人才會漲。", UiTheme.DIM))
	var right := UiTheme.column(self)
	var d: Dictionary = Arts.W[g.main]
	right.add_child(UiTheme.head(g.title(), _fs))
	right.add_child(UiTheme.label(d.say, UiTheme.BODY))
	right.add_child(UiTheme.label(Weapons.DEFS[profile.weapon()].trait, UiTheme.DIM))
	if not g.free:
		var p: Dictionary = g.of()
		var next: int = Arts.stage_at(p.lv) + 1
		right.add_child(UiTheme.label("熟練度 %d　%s%s" % [p.lv, "到頂了" if p.lv >= Arts.MAX_LV else "經驗 %d／%d" % [p.xp, Growth.need(p.lv)], "　%d 級%s" % [Arts.GATE[next], Arts.stage_name(g.main, next)] if next < Arts.GATE.size() else ""], UiTheme.GOLD))
	if Weapons.DEFS[profile.weapon()].get("two_hand", false):
		right.add_child(UiTheme.label("雙手武器，沒有副手。副手鍵是「%s」：%s" % Arts.BUTT[profile.weapon()], UiTheme.GOLD))
	else:
		_offs(right, g)
	var b := UiTheme.button("技能" if Arts.CAST.has(g.main) else "技能與職業", _fs, func(): to_skills.emit(), true, 9.0)
	right.add_child(b)

func _choose(w: String) -> void:
	if _pair:
		profile.equip_second(w)
		_pair = false
	else:
		profile.equip(w)
	refresh()

## 最上面：手上哪一把、收著哪一把
func _two(to: Control, g: Growth) -> void:
	to.add_child(UiTheme.label("點一把收在身上，戰鬥中用換武器鍵對調。兩把都算重量。" if _pair else "手上：%s　　收著：%s" % [Arts.W[g.main].name, Arts.W[g.second].name if g.second != "" else "沒有"], UiTheme.LIT if _pair else UiTheme.GOLD))
	if not home:
		return
	var row := HFlowContainer.new()
	to.add_child(row)
	if _pair:
		row.add_child(UiTheme.button("取消", _fs, func(): _pair = false; refresh(), true, 5.0))
		return
	row.add_child(UiTheme.button("換一把收著" if g.second != "" else "多帶一把", _fs, func(): _pair = true; refresh(), true, 6.6))
	if g.second != "":
		row.add_child(UiTheme.button("對調", _fs, func(): g.swap(); refresh(), true, 4.4))
		row.add_child(UiTheme.button("只帶一把", _fs, func(): profile.equip_second(""); refresh(), true, 5.6))

func _offs(to: Control, g: Growth) -> void:
	to.add_child(UiTheme.label("副手（按副手鍵做一個動作就回到主武器）", UiTheme.GOLD))
	var row := HFlowContainer.new()
	to.add_child(row)
	for o in Arts.OFFS:
		var b := UiTheme.choice(Arts.OFFS[o].name, _fs, g.off() == o, func(): profile.equip_off(o); refresh(), 6.2)
		b.disabled = o != "" and not profile.owns(o) or not home and g.off() != o
		row.add_child(UiTheme.with_icon(b, Arts.OFFS[o].icon))
	var d: Dictionary = Arts.OFFS[g.off()]
	if g.off() == "":
		to.add_child(UiTheme.label("%s副手鍵是「%s」：%s" % ([d.say] + Arts.BUTT[profile.weapon()]), UiTheme.DIM))
	else:
		to.add_child(UiTheme.label("%s每 %s 秒一次。" % [d.say, Arts.num(d.cd)], UiTheme.DIM))
	for id in Arts.W[g.main].arts:
		if g.level(id) > 0 and g.misfit(id) != "":
			to.add_child(UiTheme.label("「%s」現在不能用：%s。" % [Arts.name_of(g.main, id), g.misfit(id)], UiTheme.RED))
			break
