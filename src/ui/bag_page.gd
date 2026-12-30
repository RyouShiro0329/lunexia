class_name BagPage
extends VBoxContainer
## 背包頁：最上面是負重、錢，以及合成與傷勢兩個入口；底下一格一格放東西，點一格在旁邊（直拿在下面）看說明。
## 選了哪一格由選單記著，重畫之後還在。

signal go(part: String)          ## 去合成頁或傷勢頁
signal to_tab(tab: String)       ## 去別的分頁
signal mix(id: String)           ## 拿這樣材料去合成
signal look(id: String)          ## 點了哪一格
signal pitch()                   ## 在這裡紮營

const CELL := 4.4                ## 一格幾個字寬

var profile: PlayerProfile
var hero: Hero
var at := {}
var _fs := 12

func setup(p: PlayerProfile, h: Hero, fs: int, tall: bool, now: String) -> void:
	profile = p
	hero = h
	_fs = fs
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", fs / 2)
	_top(tall)
	var l := _groups()
	var all: Array = []
	for g in l:
		all.append_array(g[1])
	if not all.has(now):      # 還沒點過，先看第一樣補給
		now = l[mini(1, l.size() - 1)][1][0]
	var body := BoxContainer.new()
	body.vertical = tall
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", fs * 3 / 4)
	add_child(body)
	var v := UiTheme.column(body)
	v.get_parent().back("item", at)
	v.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
	for g in l:
		UiTheme.section(v, g[0], fs)
		var f := HFlowContainer.new()
		v.add_child(f)
		for id in g[1]:
			f.add_child(UiTheme.cell(Items.icon_of(id), -1 if Items.GEAR.has(id) else profile.count(id), fs, CELL, id == now, func(): look.emit(id)))
	_about(body, now, tall)

## 分成幾堆：[標題, 有哪些]。空的那一堆不列
func _groups() -> Array:
	var p := profile
	var gear := [p.weapon()]
	if p.off() != "" and p.off() != p.weapon():
		gear.append(p.off())
	var has := func(k: String) -> bool: return p.count(k) > 0
	var stuff := Items.DEFS.keys().filter(has)
	return [
		["帶在身上", gear],
		["補給", stuff.filter(func(k): return Items.DEFS[k].kind in ["consumable", "ammo"])],
		["材料", stuff.filter(func(k): return Craft.TRAITS.has(k) and not Items.LOOT.has(k))],
		["戰利品", stuff.filter(func(k): return Items.LOOT.has(k))],
		["放在村裡", Items.GEAR.keys().filter(func(k): return p.owns(k) and not k in gear)],
	].filter(func(g): return not g[1].is_empty())

# ---------- 最上面 ----------
func _top(tall: bool) -> void:
	var over := profile.over() > 0.0
	var box := BoxContainer.new()
	box.vertical = tall
	box.add_theme_constant_override("separation", _fs / 2)
	add_child(box)
	var h := UiTheme.card(box, _fs)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var row := HBoxContainer.new()
	v.add_child(row)
	row.add_child(UiTheme.label("負重 %d／%d%s" % [profile.weight(), Items.CAP, "　太重，跑不快" if over else ""], UiTheme.RED if over else UiTheme.INK))
	row.add_child(UiTheme.label("錢　%s" % Contracts.coin(profile.coin), UiTheme.LIT, false))
	v.add_child(UiTheme.meter(_fs, float(profile.weight()) / Items.CAP, UiTheme.RED if over else UiTheme.GOLD))
	var two := HBoxContainer.new()
	box.add_child(two)
	var can: int = Craft.RECIPES.keys().filter(func(k): return profile.notes.has(k) and not Craft.fill(k, profile.notes[k], profile.bag).is_empty()).size()
	two.add_child(_door("use", "合成", "現在能做 %d 種" % can if can > 0 else "三格材料湊東西", "craft", tall))
	var hurt: Array = hero.wounds.all().keys() if hero != null else []
	hurt.sort_custom(func(a, b): return hero.wounds.lv(a) > hero.wounds.lv(b))      # 重的寫前面
	two.add_child(_door(hero.wounds.icon(hurt[0]) if not hurt.is_empty() else "h-bone", "傷勢", _hurts(hurt, hero.wounds) if not hurt.is_empty() else "身上沒有傷", "wound", tall, not hurt.is_empty() and hero.wounds.lv(hurt[0]) > Wounds.SMALL))

## 一句話寫完身上的傷，太長會被按鈕切掉。l 是重的在前面
func _hurts(l: Array, w: Wounds) -> String:
	return w.title(l[0]) if l.size() == 1 else "%s等 %d 種" % [Wounds.DEFS[l[0]].name, l.size()]

## 通往另一頁的大按鈕：左邊圖，右邊名稱與一句現況
func _door(pic: String, name: String, say: String, to: String, tall: bool, warn: bool = false) -> Button:
	var b := UiTheme.button("%s\n%s" % [name, say], _fs, func(): go.emit(to))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.custom_minimum_size = Vector2(0.0 if tall else _fs * 14.5, _fs * 3.9)
	if tall:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if warn:
		b.add_theme_color_override("font_color", UiTheme.LIT)
	return UiTheme.with_icon(b, pic)

# ---------- 說明 ----------
func _about(to: Control, id: String, tall: bool) -> void:
	var d: Dictionary = Items.DEFS[id]
	var h := UiTheme.card(to, _fs)
	var p: Control = h.get_parent()
	if tall:
		p.custom_minimum_size.y = _fs * 13
	else:
		p.size_flags_stretch_ratio = 0.66
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var top := HBoxContainer.new()
	v.add_child(top)
	top.add_child(UiTheme.picture(Items.icon_of(id), _fs * 4.2, Color.WHITE))
	var t := VBoxContainer.new()
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_constant_override("separation", 0)
	top.add_child(t)
	t.add_child(UiTheme.label(d.name, UiTheme.LIT))
	t.add_child(UiTheme.label(_facts(id), UiTheme.DIM))
	v.add_child(UiTheme.rule(_fs, true))
	v.add_child(UiTheme.label(d.get("desc", Weapons.DEFS[id].trait if Weapons.DEFS.has(id) else ""), UiTheme.BODY))
	if Craft.TRAITS.has(id):
		v.add_child(UiTheme.label("特性：%s" % "、".join(Craft.TRAITS[id]), UiTheme.GOLD))
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(gap)
	var row := HFlowContainer.new()
	v.add_child(row)
	if Craft.TRAITS.has(id):
		row.add_child(UiTheme.button("拿去合成", _fs, func(): mix.emit(id), true, 7.0))
	if Items.LOOT.has(id):
		row.add_child(UiTheme.button("丟掉一個", _fs, func(): profile.add(id, -1), true, 7.0))
	if id == "kit" and hero != null:
		var why: String = hero.world.quest.no_camp()
		if why != "":
			v.add_child(UiTheme.label(why, UiTheme.RED))
			v.move_child(row, -1)
		row.add_child(UiTheme.button("在這裡紮營", _fs, func(): pitch.emit(), why == "", 7.0))
	if Items.GEAR.has(id):
		row.add_child(UiTheme.button("到武器頁", _fs, func(): to_tab.emit("weapon"), true, 7.0))

## 名稱底下的一行：幾個、多重、賣多少
func _facts(id: String) -> String:
	if Items.GEAR.has(id):
		return "重 %d%s" % [Items.GEAR[id].w, "　輕擊是" + Matchup.light(id) if Arts.ORDER.has(id) else ""]
	var l := ["有 %d 個" % profile.count(id)]
	if Items.LOOT.has(id):
		l.append("一個重 %d" % Items.LOOT[id].w)
		l.append("賣 %s" % Contracts.coin(Items.LOOT[id].sell))
	else:
		var e: Dictionary = Items.PACK.get(id, Items.MATS.get(id, {}))
		if not e.is_empty():
			l.append("%s重 %d" % ["一個" if e.step == 1 else "%d 個" % e.step, e.w])
	return "　".join(l)
