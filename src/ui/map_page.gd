class_name MapPage
extends BoxContainer
## 地圖頁：左邊是羊皮紙地圖，走過的地方才看得清楚；右邊列出發現的驛站與車資，站在驛站旁可以搭到另一處。
## 直向拿手機時上下排（vertical 由選單設定）。

signal go(id: String)            ## 搭到哪一處驛站

var hero: Hero
var view: MapView
var _fs := 12

func setup(h: Hero, fs: int, wide: float, at: Dictionary) -> void:
	hero = h
	_fs = fs
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", fs)
	var land: Land = hero.world.land
	var q: Quest = hero.world.quest
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 0.0 if vertical else wide * 0.60
	side.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.size_flags_stretch_ratio = 1.5
	add_child(side)
	view = MapView.new()
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(view)
	view.setup(hero, fs)
	var row := HFlowContainer.new()
	side.add_child(row)
	row.add_child(UiTheme.button("放大", fs, func(): view.zoom_by(2.0), true, 4.0))
	row.add_child(UiTheme.button("縮小", fs, func(): view.zoom_by(0.5), true, 4.0))
	row.add_child(UiTheme.button("回到自己", fs, func(): view.home(), true, 6.0))
	var camp: bool = q.camp.get("map", "") == land.id
	for e in [["你", UiTheme.LIT, true], ["目標", UiTheme.GOLD, view.goal != null], ["驛站", MapView.POST, not land.posts().is_empty()], ["營地", MapView.CAMP, camp]]:
		if e[2]:
			var l := UiTheme.label("◆ " + e[0], e[1], false)
			l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(l)
	var v := UiTheme.column(self)
	v.get_parent().back("map", at)
	if not land.posts().is_empty():
		_posts(v, land, q)
	UiTheme.section(v, "營地", fs)
	v.add_child(UiTheme.label("營地搭好了，圖上有標記。坐在火旁可以養傷。" if camp else "這裡還沒有你的營地。樹枝、樹脂加一張獸皮，可以合成紮營組。", UiTheme.BODY))

func _posts(v: VBoxContainer, land: Land, q: Quest) -> void:
	var atlas: Atlas = hero.profile.atlas
	var known := land.posts().filter(func(e): return atlas.has(land.id, "post", e[0]))
	UiTheme.section(v, "驛站　%d／%d" % [known.size(), land.posts().size()], _fs)
	var why: String = q.no_ride()
	v.add_child(UiTheme.label(why if why != "" else "搭駕籠去哪裡？身上有 %s。" % Contracts.coin(hero.profile.coin), UiTheme.DIM if why != "" else UiTheme.LIT))
	var here: String = q.post_here()
	for e in known:
		var id: String = e[0]
		var cost: int = q.fare(here, id) if here != "" else 0
		var h := UiTheme.card(v, _fs)
		var n := UiTheme.label(land.places[id][0], UiTheme.INK)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		h.add_child(n)
		if id == here:
			h.add_child(UiTheme.button("在這裡", _fs, func(): pass, false, 6.0))
		else:
			h.add_child(UiTheme.button("前往　%s" % Contracts.coin(cost) if here != "" else "前往", _fs, func(): go.emit(id), why == "" and hero.profile.coin >= cost, 7.0))
	if known.size() < land.posts().size():
		v.add_child(UiTheme.label("自己走到驛站，才會記下來。", UiTheme.DIM))
