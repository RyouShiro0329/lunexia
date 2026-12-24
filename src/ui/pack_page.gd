class_name PackPage
extends StallPage
## 補給處：出發前買補給與武器、回來賣戰利品。武器、補給、戰利品共用一個負重上限，路上沒有地方補，所以要自己取捨。

signal done(packed: bool)

var tab := "pack"
var _d := {}                     ## 打算帶的補給，按下「付錢帶走」才算數
var _rows := {}
var _head: Label
var _sum: Label
var _bar: ColorRect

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

## 補給要補多少差額。放回去的照原價退
func _cost() -> int:
	return Items.price(_d) - Items.price(profile.supplies())

func _load() -> int:
	return profile.gear_weight() + Items.weight(_d)

func _build() -> void:
	_rows.clear()
	var u := _fs / 12.0
	var v := _panel()
	_head = _label("", UiTheme.LIT)
	v.add_child(_head)
	var back := ColorRect.new()
	back.color = Color(0.05, 0.045, 0.04, 0.9)
	back.custom_minimum_size = Vector2(_fs * 41.0, 4 * u)
	v.add_child(back)
	_bar = ColorRect.new()
	_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.add_child(_bar)
	var tabs := HBoxContainer.new()
	for e in [["pack", "補給"], ["gear", "武器"], ["sell", "賣戰利品"]]:
		var b := _button(e[1], func(): tab = e[0]; _build(), _fs * 7.0)
		b.toggle_mode = true
		b.button_pressed = tab == e[0]
		tabs.add_child(b)
	v.add_child(tabs)
	match tab:
		"pack": _tab_pack(v)
		"gear": _tab_gear(v)
		"sell": _tab_sell(v)
	_show()

func _tab_pack(v: VBoxContainer) -> void:
	for id in Items.PACK:
		var k: String = id
		var e: Dictionary = Items.PACK[k]
		var h := HBoxContainer.new()
		h.add_child(_label(Items.name_of(k), UiTheme.INK, _fs * 4.6))
		h.add_child(_label("%s，一%s %s" % [e.note, "個" if e.step == 1 else "份", Contracts.coin(e.price * e.step)], UiTheme.DIM, _fs * 18.6))
		var minus := _button("－", func(): _step(k, -1), _fs * 3.6)
		var num := _label("", UiTheme.INK, _fs * 3.6)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var plus := _button("＋", func(): _step(k, 1), _fs * 3.6)
		var w := _label("", UiTheme.DIM, _fs * 4.0, true)
		for x in [minus, num, plus, w]:
			h.add_child(x)
		_rows[k] = [minus, num, plus, w]
		v.add_child(h)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	_sum = _label("", UiTheme.INK, _fs * 9.0)
	_sum.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_sum)
	row.add_child(_button("全放下", func(): _load_kit({}), _fs * 5.4))
	var kit: Dictionary = Game.settings.get("pack", {})
	if not kit.is_empty():
		row.add_child(_button("和上次一樣", func(): _load_kit(kit), _fs * 7.0))
	row.add_child(_button("離開", func(): _close(false), _fs * 5.0))
	row.add_child(_button("付錢帶走", func(): _close(true), _fs * 7.0))
	v.add_child(row)

func _tab_gear(v: VBoxContainer) -> void:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", int(_fs))
	for id in Items.GEAR:
		var k: String = id
		var e: Dictionary = Items.GEAR[k]
		var own := profile.count(k) > 0
		var h := HBoxContainer.new()
		h.add_child(_label(Items.name_of(k), UiTheme.INK, _fs * 6.0))
		h.add_child(_label("重 %d" % e.w, UiTheme.DIM, _fs * 3.6))
		h.add_child(_button("已有" if own else Contracts.coin(e.price), func(): _buy(k), _fs * 9.0, not own and profile.coin - maxi(0, _cost()) >= e.price))
		g.add_child(h)
	v.add_child(g)
	v.add_child(_label("買了之後打開選單的武器頁換上。主武器帶一把，單手武器可以再配副手，帶在身上的才算重量。", UiTheme.DIM))
	_leave(v)

func _tab_sell(v: VBoxContainer) -> void:
	var l := profile.loot()
	if l.is_empty():
		v.add_child(_label("身上沒有可以賣的東西。", UiTheme.DIM, 0.0))
	for id in l:
		var k: String = id
		var e: Dictionary = Items.LOOT[k]
		var need := _reserved(k)
		var h := HBoxContainer.new()
		h.add_child(_label("%s ×%d" % [Items.name_of(k), l[k]], UiTheme.INK, _fs * 13.0))
		h.add_child(_label("一個 %s，重 %d%s" % [Contracts.coin(e.sell), e.w, "　委託要 %d" % need if need > 0 else ""], UiTheme.LIT if need > 0 else UiTheme.DIM, _fs * 17.0))
		h.add_child(_button("賣一個", func(): _sell(k, 1), _fs * 5.4))
		h.add_child(_button("全賣", func(): _sell(k, l[k]), _fs * 5.0))
		v.add_child(h)
	var spare := 0
	for k in l:
		spare += maxi(0, l[k] - _reserved(k)) * Items.LOOT[k].sell
	_leave(v, _button("委託用不到的都賣掉　%s" % Contracts.coin(spare), _sell_spare, _fs * 18.0, spare > 0))

func _leave(v: VBoxContainer, extra: Button = null) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	if extra != null:
		row.add_child(extra)
	row.add_child(_button("離開", func(): _close(false), _fs * 5.0))
	v.add_child(row)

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
	return profile.gear_weight() + Items.weight(t) <= Items.CAP and Items.price(t) - Items.price(profile.supplies()) <= profile.coin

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
	_head.text = "補給處　　錢 %s　　負重 %d／%d%s" % [Contracts.coin(profile.coin), w, Items.CAP, "　太重了，會跑不快" if w > Items.CAP else ""]
	_bar.anchor_right = clampf(float(w) / Items.CAP, 0.0, 1.0)
	_bar.color = UiTheme.RED if w > Items.CAP else UiTheme.LIT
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
