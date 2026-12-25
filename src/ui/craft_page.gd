class_name CraftPage
extends BoxContainer
## 合成頁（從背包進來的單獨一頁）：左半是三個格子、成品和製作鍵，右半用按鈕切換材料與筆記，不同時擠在一起。
## 直向拿手機時上下排（vertical 由選單設定）。放了什麼、做到哪裡記在 bench 裡，選單整頁重畫也不會不見。

var profile: PlayerProfile
var bench := {}                  ## {mix 格子裡的材料, look 剛點的材料, t 做了幾秒（-1 是沒在做）, n 這次做幾份, won 剛做好什麼}
var calm := true                 ## 附近沒有敵人，靜得下心來做
var at := {}
var _fs := 12
var _w := 0.0
var _go: Button

static func clean() -> Dictionary:
	return {"mix": [], "look": "", "t": -1.0, "n": 1, "won": ""}

func setup(p: PlayerProfile, fs: int, wide: float) -> void:
	profile = p
	_fs = fs
	_w = wide
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", fs)
	refresh()

func refresh() -> void:
	HoldScroll.note(self, at)
	UiTheme.empty(self)
	var top := VBoxContainer.new()
	top.custom_minimum_size.x = 0.0 if vertical else _w * 0.44
	add_child(top)
	_bench(top)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(side)
	var turn: bool = bench.get("notes", false)
	var h := HBoxContainer.new()
	side.add_child(h)
	for e in [["材料", false], ["筆記　%d／%d" % [_known().size(), Craft.RECIPES.size()], true]]:
		h.add_child(UiTheme.tab(e[0], _fs, turn == e[1], func(): bench.notes = e[1]; refresh(), 8.0))
	var v := UiTheme.column(side)
	v.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.get_parent().back("notes" if turn else "craft", at)
	if turn:
		_notes(v)
	else:
		_mats(v)

# ---------- 格子 ----------
func _bench(v: VBoxContainer) -> void:
	var mix: Array = bench.mix
	var got: String = Craft.check(mix).get("make", "")
	var busy: bool = bench.t >= 0.0
	v.add_theme_constant_override("separation", _fs * 2 / 3)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	var side := minf(_fs * 5.6, ((_w if vertical else _w * 0.44) - _fs * 4.4) / 4.0)
	for i in Craft.SLOTS:
		var k: String = mix[i] if i < mix.size() else ""
		h.add_child(_slot(k, Items.name_of(k) if k != "" else "", func(): _take(i), k == "" or busy, side))
	h.add_child(UiTheme.label("＝", UiTheme.GOLD, false))
	var out := _slot(got, "%s%s" % [Items.name_of(got), " ×%d" % Craft.RECIPES[got].n if Craft.RECIPES[got].n > 1 else ""] if got != "" else "？", func(): pass, true, side)
	UiTheme.target(out, _fs, got != "")
	out.add_theme_stylebox_override("disabled", out.get_theme_stylebox("normal"))
	h.add_child(out)
	var c := UiTheme.card(v, _fs)
	var t := VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.custom_minimum_size.y = _fs * 4.2
	c.add_child(t)
	var say: String = "做好了：%s" % bench.won if bench.won != "" else Craft.hint(mix)
	t.add_child(UiTheme.label(say, UiTheme.LIT if got != "" or bench.won != "" else UiTheme.INK))
	if got != "" and Items.DEFS[got].has("desc"):
		t.add_child(UiTheme.label("%s：%s" % [Items.name_of(got), Items.DEFS[got].desc], UiTheme.BODY))
	elif bench.look != "":
		t.add_child(UiTheme.label(_uses(bench.look), UiTheme.DIM))
	if not calm:
		t.add_child(UiTheme.label("附近有敵人，現在靜不下心來做。", UiTheme.RED))
	elif got != "" and not profile.fits(got):
		t.add_child(UiTheme.label("%s最多帶 %d 個，帶不下了。" % [Items.name_of(got), Items.PACK[got].max], UiTheme.RED))
	if not vertical:
		c.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
	var most := _most(got)
	var r := HBoxContainer.new()
	v.add_child(r)
	r.add_child(UiTheme.button("全部拿開", _fs, _clear, not mix.is_empty() and not busy, 5.4))
	_go = UiTheme.primary(UiTheme.button("做一份　%d 秒" % int(Craft.TIME), _fs, _start.bind(1), most > 0 and calm and not busy, 7.0), _fs)
	_go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(_go)
	if most > 1 and not busy:
		r.add_child(UiTheme.button("做 %d 份" % most, _fs, _start.bind(most), calm, 5.0))
	_tick()

## 一格：上面圖、下面名稱
func _slot(id: String, text: String, cb: Callable, off: bool, side: float) -> Button:
	var b := UiTheme.button(text, _fs, cb, not off, 4.0)
	var u := maxi(1, _fs / 12)
	for k in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(k, UiTheme.skin("slot", u, 4 * u, u))
	b.custom_minimum_size = Vector2(side, maxf(side, _fs * 5.4))
	if id != "":
		UiTheme.with_icon(b, Items.icon_of(id))
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.add_theme_color_override("icon_disabled_color", Color.WHITE)
		b.add_theme_color_override("font_disabled_color", UiTheme.INK)
	return b

## 現在的材料最多做幾份，帶不下的不算
func _most(id: String) -> int:
	if id == "":
		return 0
	var n := Craft.times(bench.mix, profile.bag)
	if Items.PACK.has(id):
		n = mini(n, (Items.PACK[id].max - profile.count(id)) / Craft.RECIPES[id].n)
	return maxi(0, n)

## 這樣材料做過什麼，還有幾種沒想到
func _uses(id: String) -> String:
	var all := Craft.uses(id)
	var known := all.filter(func(k): return profile.notes.has(k))
	var l: Array = []
	if not known.is_empty():
		l.append("做過" + "、".join(known.map(func(k): return Items.name_of(k))))
	if known.size() < all.size():
		l.append("還有 %d 種沒想到" % (all.size() - known.size()))
	return "%s（%s）：%s。" % [Items.name_of(id), "、".join(Craft.TRAITS[id]), "，".join(l) if not l.is_empty() else "暫時沒有用處"]

# ---------- 材料與筆記 ----------
func _mats(v: VBoxContainer) -> void:
	var g := GridContainer.new()
	g.columns = 2 if vertical or _w * 0.56 < _fs * 40 else 3
	v.add_child(g)
	var l := Craft.TRAITS.keys().filter(func(k): return profile.count(k) > 0)
	for id in l + Craft.TRAITS.keys().filter(func(k): return not l.has(k)):
		var n: int = profile.count(id) - bench.mix.count(id)
		var b := UiTheme.choice("%s ×%d\n%s" % [Items.name_of(id), n, "、".join(Craft.TRAITS[id])], _fs, bench.mix.has(id), _put.bind(id))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(_fs * 8, _fs * 3.6)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = profile.count(id) <= 0
		g.add_child(UiTheme.with_icon(b, Items.icon_of(id)))

## 已經記進筆記的配方
func _known() -> Array:
	return Craft.RECIPES.keys().filter(func(k): return profile.notes.has(k))

func _notes(v: VBoxContainer) -> void:
	var all := Craft.RECIPES.keys()
	var known := _known()
	for id in known:
		var h := UiTheme.card(v, _fs)
		h.add_child(UiTheme.picture(Items.icon_of(id), _fs * 2.6, Color.WHITE))
		var t := VBoxContainer.new()
		t.add_theme_constant_override("separation", 0)
		t.alignment = BoxContainer.ALIGNMENT_CENTER
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.add_child(UiTheme.label("%s　有 %d" % [Items.name_of(id), profile.count(id)], UiTheme.INK))
		t.add_child(UiTheme.label("＋".join(profile.notes[id].map(func(k): return Items.name_of(k))), UiTheme.DIM))
		h.add_child(t)
		var mix := Craft.fill(id, profile.notes[id], profile.bag)
		var lack := Craft.short(id, profile.bag)
		h.add_child(UiTheme.button("放上去" if not mix.is_empty() else ("缺「%s」" % lack if lack != "" else "材料不夠"), _fs, _load.bind(mix), not mix.is_empty(), 5.4))
	v.add_child(UiTheme.label("還有 %d 種沒想到。特性湊對了就做得出來，放錯不會扣材料；做成一次就會記進筆記。" % (all.size() - known.size()) if known.size() < all.size() else "目前能做的都記下來了。", UiTheme.DIM))

# ---------- 動作 ----------
func _put(id: String) -> void:
	bench.look = id
	bench.won = ""
	if bench.t < 0.0 and bench.mix.size() < Craft.SLOTS and profile.count(id) > bench.mix.count(id):
		bench.mix.append(id)
	refresh()

func _take(i: int) -> void:
	bench.won = ""
	bench.mix.remove_at(i)
	refresh()

func _clear() -> void:
	bench.merge(clean(), true)
	refresh()

func _load(mix: Array) -> void:
	if bench.t >= 0.0:
		return
	bench.merge(clean(), true)
	bench.mix = mix.duplicate()
	refresh()

func _start(n: int) -> void:
	bench.t = 0.0
	bench.n = n
	bench.won = ""
	Sfx.play("grab", 0.8, -6.0)
	refresh()

func _process(dt: float) -> void:
	if bench.is_empty() or bench.t < 0.0:
		return
	bench.t += dt
	if bench.t < Craft.TIME:
		_tick()
		return
	bench.t = -1.0
	var got := ""
	var n := 0
	for i in bench.n:
		var id := profile.craft(bench.mix)
		if id == "":
			break
		got = id
		n += Craft.RECIPES[id].n
	if got != "":
		bench.won = "%s ×%d。%s" % [Items.name_of(got), n, Craft.RECIPES[got].say]
		Sfx.play("chest", 1.3, -8.0)
	for k in bench.mix.duplicate():      # 用完的從格子裡拿掉
		if bench.mix.count(k) > profile.count(k):
			bench.mix.erase(k)
	refresh()

func _tick() -> void:
	if bench.t >= 0.0 and is_instance_valid(_go):
		_go.text = "製作中　%d%%" % int(bench.t / Craft.TIME * 100.0)
