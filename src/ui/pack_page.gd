class_name PackPage
extends StallPage
## 補給處：出發前買補給、武器與護具、回來賣戰利品。武器、補給、戰利品共用一個負重上限，路上沒有地方補，所以要自己取捨。

signal done(packed: bool)

var tab := "pack"
var _d := {}                     ## 打算帶的補給，按下「付錢帶走」才算數
var _rows := {}
var _head: WrapLabel
var _sum: Label
var _bar: HBoxContainer

func open(p: PlayerProfile, fs: int) -> void:
	profile = p
	_fs = fs
	tab = "sell" if not p.loot().is_empty() else "pack"      # 帶著東西回來的，先賣再買
	_d = p.supplies()
	visible = true
	_build()

func _close(ok: bool) -> void:
	if ok:
		profile.coin -= _cost()
		profile.set_supplies(_d)
		Game.set_setting("pack", _d.duplicate())
	visible = false
	done.emit(ok)

## 補給要補多少差額。放回去的，買來的照原價退，自己做的退三分之一
func _cost() -> int:
	return profile.pack_cost(_d)

func _load() -> int:
	return profile.gear_weight() + Items.weight(_d)

func _build() -> void:
	_rows.clear()
	_frame(tab)
	_head = UiTheme.title_bar(head, "補給處", "", _fs, [_button("關閉", func(): _close(false), 5.0)])
	_bar = HBoxContainer.new()
	head.add_child(_bar)
	_tabs([["pack", "補給"], ["gear", "裝備"], ["sell", "賣戰利品"]], tab, func(t): tab = t; _build())
	match tab:
		"pack": _tab_pack()
		"gear": _tab_gear()
		"sell": _tab_sell()
	_show()

func _tab_pack() -> void:
	for id in Items.PACK:
		var k: String = id
		var e: Dictionary = Items.PACK[k]
		var num := UiTheme.label("", UiTheme.INK, false)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num.custom_minimum_size.x = _fs * 2.4
		var w := UiTheme.label("", UiTheme.DIM, false)
		w.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		w.custom_minimum_size.x = _fs * 3.4
		_rows[k] = [_button("－", func(): _step(k, -1), 3.4), num, _button("＋", func(): _step(k, 1), 3.4), w]
		_line(Items.name_of(k), 5.0, UiTheme.INK, "%s，一%s %s" % [e.note, "個" if e.step == 1 else "份", Contracts.coin(e.price * e.step)], UiTheme.DIM, _rows[k], false, Items.icon_of(k))
	_sum = UiTheme.label("", UiTheme.INK, false)
	_sum.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sum.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sum.size_flags_vertical = Control.SIZE_FILL
	_sum.custom_minimum_size.x = _fs * 9.0
	foot.add_child(_sum)
	foot.add_child(_button("全放下", func(): _load_kit({}), 4.6))
	var kit: Dictionary = Game.settings.get("pack", {})
	if not kit.is_empty():
		foot.add_child(_button("和上次一樣", func(): _load_kit(kit), 6.4))
	foot.add_child(UiTheme.primary(_button("付錢帶走", func(): _close(true), 6.0), _fs))

func _tab_gear() -> void:
	var g := GridContainer.new()
	g.columns = 1 if tight else 2
	g.add_theme_constant_override("h_separation", _fs)
	for id in Items.GEAR:
		var k: String = id
		var e: Dictionary = Items.GEAR[k]
		var own := profile.count(k) > 0
		var h := UiTheme.card(g, _fs)
		var no := not Heroes.can_hold(profile.who, k)      # 別的角色用得到，所以還是買得到
		var name := UiTheme.label(Items.name_of(k) + ("（%s拿不了）" % Heroes.race(profile.who).name if no else ""), UiTheme.DIM if no else UiTheme.INK, false)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(UiTheme.picture(Items.icon_of(k), _fs * 2.6, Color.WHITE))
		h.add_child(name)
		h.add_child(UiTheme.label("重 %d" % e.w, UiTheme.DIM, false))
		h.add_child(_button("已有" if own else Contracts.coin(e.price), func(): _buy(k), 9.0, not own and profile.coin - maxi(0, _cost()) >= e.price))
	body.add_child(g)
	UiTheme.section(body, "護具", _fs)
	for id in Wear.DEFS:
		if id == "":
			continue
		var k: String = id
		var own := profile.owns(k)
		_line(Items.name_of(k), 5.0, UiTheme.INK, "重 %d　%s" % [Wear.DEFS[k].w, Wear.note(k)], UiTheme.DIM,
			[_button("已有" if own else Contracts.coin(Wear.DEFS[k].price), func(): _buy(k), 9.0, not own and profile.coin - maxi(0, _cost()) >= Wear.DEFS[k].price)], false, Wear.icon_of(k))
	body.add_child(UiTheme.label(Wear.RULE, UiTheme.DIM))
	body.add_child(UiTheme.label("買了之後打開選單的裝備頁換上。主武器帶一把，單手武器可以再配副手，帶在身上的才算重量。", UiTheme.DIM))

func _tab_sell() -> void:
	var l := profile.loot()
	if l.is_empty():
		body.add_child(UiTheme.label("身上沒有可以賣的東西。", UiTheme.DIM))
	for id in l:
		var k: String = id
		var e: Dictionary = Items.LOOT[k]
		var need := _reserved(k)
		_line("%s ×%d" % [Items.name_of(k), l[k]], 13.0, UiTheme.INK, "一個 %s，重 %d%s" % [Contracts.coin(e.sell), e.w, "　委託要 %d" % need if need > 0 else ""], UiTheme.LIT if need > 0 else UiTheme.DIM,
			[_button("賣一個", func(): _sell(k, 1), 5.0), _button("全賣", func(): _sell(k, l[k]), 4.4)], false, Items.icon_of(k))
	var spare := 0
	for k in l:
		spare += maxi(0, l[k] - _reserved(k)) * Items.LOOT[k].sell
	foot.add_child(_button("委託用不到的都賣掉　%s" % Contracts.coin(spare), _sell_spare, 18.0, spare > 0))

var quest: Quest                 ## 由主程式給，用來知道委託還要交幾個

func _reserved(k: String) -> int:
	return int(quest.def().parts.get(k, 0)) if quest != null and quest.contract != "" else 0

func _sell(k: String, n: int) -> void:
	profile.sell(k, n)
	Sfx.play("grab", 1.2, -6.0)
	_build()

func _sell_spare() -> void:
	var l := profile.loot()
	for k in l:
		profile.sell(k, maxi(0, l[k] - _reserved(k)))
	Sfx.play("grab", 1.2, -6.0)
	_build()

func _buy(k: String) -> void:
	if profile.buy(k):
		Sfx.play("grab")
	_build()

## 帶得動也付得起才行
func _fits(t: Dictionary) -> bool:
	return profile.gear_weight() + Items.weight(t) <= Items.CAP and profile.pack_cost(t) <= profile.coin

## 一次放好整套；錢或負重不夠時，照表列順序能帶多少算多少
func _load_kit(d: Dictionary) -> void:
	for k in Items.PACK:
		_d[k] = 0
	for k in Items.PACK:
		var e: Dictionary = Items.PACK[k]
		var n := mini(int(d.get(k, 0)), e.max)
		while n > 0:
			var t := _d.duplicate()
			t[k] = n
			if _fits(t):
				_d = t
				break
			n = maxi(0, (ceili(float(n) / e.step) - 1) * e.step)
	_show()

func _step(k: String, s: int) -> void:
	var e: Dictionary = Items.PACK[k]
	var n: int = _d[k]
	n = int(floorf(float(n) / e.step) if s > 0 else ceilf(float(n) / e.step)) * e.step + s * e.step      # 對齊到整把
	var t := _d.duplicate()
	t[k] = clampi(n, 0, e.max)
	if s < 0 or _fits(t):
		_d = t
	_show()

func _show() -> void:
	var w := _load()
	_head.tell("錢 %s　　負重 %d／%d%s" % [Contracts.coin(profile.coin), w, Items.CAP, "　太重了，會跑不快" if w > Items.CAP else ("　輕裝" if w <= Items.LIGHT else "")])
	UiTheme.empty(_bar)
	_bar.add_child(UiTheme.meter(_fs, float(w) / Items.CAP, UiTheme.RED if w > Items.CAP else UiTheme.GOLD))
	if tab != "pack":
		return
	var c := _cost()
	_sum.text = "要付 %s" % Contracts.coin(c) if c > 0 else ("退回 %s" % Contracts.coin(-c) if c < 0 else "")
	for k in _rows:
		var e: Dictionary = Items.PACK[k]
		var r: Array = _rows[k]
		r[1].text = str(_d[k])
		r[3].text = "重 %d" % Items.weight({k: _d[k]})
		r[0].disabled = _d[k] <= 0
		var t := _d.duplicate()
		t[k] = mini(e.max, (_d[k] / e.step + 1) * e.step)
		r[2].disabled = _d[k] >= e.max or not _fits(t)
