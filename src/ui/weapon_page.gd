class_name WeaponPage
extends BoxContainer
## 武器頁：左邊八種武器，右邊是主武器的說明、副手與目前帶的招。直向拿手機時上下排（vertical 由選單設定）。
## 正式版選單與招式試玩版共用。

signal to_skills                 ## 按了「技能與職業」

var profile: PlayerProfile
var home := true                 ## 人在村裡才能換武器
var _shown: Array = []           ## 目前畫出來的是哪些數字
var at := {}                     ## 左右兩欄各捲到哪裡，重畫之後停在原來的地方（選單給的，整頁重建也記得）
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
	return [g.main, g.off(), g.lv(), g.of().xp, g.title(), profile.wear, profile.weight()]

func catch_up() -> void:
	if _shown != _facts():
		refresh()

func refresh() -> void:
	HoldScroll.note(self, at)
	_shown = _facts()
	_fill()

func _fill() -> void:
	UiTheme.empty(self)
	var g := profile.growth
	var left := UiTheme.column(self, _w if vertical else _w * 0.46)
	left.get_parent().back("list", at)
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
		if not Heroes.can_hold(profile.who, Arts.base(w)):
			line = "%s拿不了" % Heroes.race(profile.who).name
		var b := UiTheme.choice("%s\n%s" % [Arts.W[w].name, line], _fs, g.main == w, func(): profile.equip(w); refresh())
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(_fs * 8, _fs * 3.9)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = not own or not home and g.main != w
		grid.add_child(UiTheme.with_icon(b, Arts.W[w].icon))
	if not home:
		left.add_child(UiTheme.label("要換武器、副手或護具得回村裡。招式和技能點隨時可以改。", UiTheme.DIM))
	elif not g.free:
		left.add_child(UiTheme.label("其他武器在村裡的補給處買。熟練度跟著武器走，用那把武器打倒敵人才會漲；還不到最高那把的一半，經驗拿兩倍。", UiTheme.DIM))
	var right := UiTheme.column(self)
	right.get_parent().back("info", at)
	var d: Dictionary = Arts.W[g.main]
	right.add_child(UiTheme.head(g.title(), _fs))
	right.add_child(UiTheme.label(d.say, UiTheme.BODY))
	right.add_child(UiTheme.label(Weapons.DEFS[profile.weapon()].trait, UiTheme.DIM))
	right.add_child(UiTheme.label("輕擊是%s。%s" % [Matchup.light(profile.weapon()), Matchup.RULE], UiTheme.GOLD))
	if not g.free:
		var p: Dictionary = g.of()
		var next: int = Arts.stage_at(p.lv) + 1
		right.add_child(UiTheme.label("熟練度 %d　%s%s" % [p.lv, "到頂了" if p.lv >= Arts.MAX_LV else "經驗 %d／%d" % [p.xp, Growth.need(p.lv)], "　%d 級%s" % [Arts.GATE[next], Arts.stage_name(g.main, next)] if next < Arts.GATE.size() else ""], UiTheme.GOLD))
	if Weapons.DEFS[profile.weapon()].get("two_hand", false):
		right.add_child(UiTheme.label("雙手武器，沒有副手。副手鍵是「%s」：%s" % Arts.BUTT[profile.weapon()], UiTheme.GOLD))
	else:
		_offs(right, g)
	_wear(right)
	var b := UiTheme.button("技能" if Arts.CAST.has(g.main) else "技能與職業", _fs, func(): to_skills.emit(), true, 9.0)
	right.add_child(b)

## 身上穿的。照正式規則要在村裡換
func _wear(to: Control) -> void:
	UiTheme.section(to, "護具", _fs)
	var row := HFlowContainer.new()
	to.add_child(row)
	for id in Wear.DEFS:
		var own: bool = id == "" or profile.owns(id)
		var b := UiTheme.choice("%s\n%s" % [Wear.name_of(id), "重 %d" % Wear.DEFS[id].w if own else "還沒有"], _fs, profile.wear == id, func(): profile.put_on(id); refresh(), 7.4)
		b.disabled = not own or not home and profile.wear != id
		row.add_child(UiTheme.with_icon(b, Wear.icon_of(id)))
	to.add_child(UiTheme.label("%s。%s" % [Wear.note(profile.wear), Items.DEFS[profile.wear].desc if profile.wear != "" else "平常穿的，不佔負重。"], UiTheme.BODY))
	to.add_child(UiTheme.label(Wear.RULE, UiTheme.DIM))
	var tire: float = Wear.DEFS[profile.wear].tire
	to.add_child(UiTheme.label("負重 %d／%d%s%s" % [profile.weight(), Items.CAP, profile.load_say(), "　翻滾多耗 %d%%，耐力慢回 %d%%" % [roundi(tire * 100.0), roundi(tire * 100.0)] if tire > 0.0 else ""], UiTheme.GOLD))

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
