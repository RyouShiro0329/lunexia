extends Menu
## 試招場的選單：武器、技能、試招場、設定。

signal go(field: String)

var world

func _init() -> void:
	super()
	tabs = [["weapon", "武器"], ["skill", "技能"], ["field", "試招場"], ["set", "設定"]]
	tab = "weapon"
	note = "名稱、數值都還可以改"

func _page(v: VBoxContainer) -> void:
	if tab == "field":
		_field(v)
	else:
		super(v)

func _field(v: VBoxContainer) -> void:
	v.add_child(_label("對手", UiTheme.GOLD))
	var g := GridContainer.new()
	g.columns = 2 if tall() else 3
	v.add_child(g)
	for f in world.FIELDS:
		var d: Array = world.FIELDS[f]
		var b := UiTheme.choice("%s\n%s" % [d[0], d[1]], _fs, world.field == f, func(): close(); go.emit(f))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(_fs * 9, _fs * 4.4)
		b.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		g.add_child(b)
	v.add_child(_label("規則", UiTheme.GOLD))
	var r := HFlowContainer.new()
	v.add_child(r)
	for e in [["god", "不會受傷"], ["core", "核心技能隨時能放"], ["nocd", "招式沒有冷卻"]]:
		r.add_child(UiTheme.choice("%s：%s" % [e[1], "開" if world.sandbox[e[0]] else "關"], _fs, world.sandbox[e[0]], func(): world.sandbox[e[0]] = not world.sandbox[e[0]]; _refresh(), 9.0))
	r.add_child(UiTheme.choice("打完自動補敵人：%s" % ("開" if world.auto else "關"), _fs, world.auto, func(): world.auto = not world.auto; _refresh(), 9.0))
	v.add_child(_label("技能點", UiTheme.GOLD))
	var r2 := HFlowContainer.new()
	v.add_child(r2)
	var gr := profile.growth
	r2.add_child(UiTheme.choice("全部學會", _fs, gr.free, func(): _rule(0), 7.0))
	for n in [1, 15, 30, 70, 120, 150]:
		r2.add_child(UiTheme.choice("熟練度 %d" % n, _fs, not gr.free and gr.lv() == n, func(): _rule(n), 7.0))
	v.add_child(_label("「全部學會」是所有招式和被動都點滿，每招可以改成 1、5、10 級看差別。選熟練度就照正式規則：每級 1 點、15 級才能選職業，自己到技能頁點，體會要放棄什麼。每次改選都會重新開始點。", UiTheme.DIM))

## n 是每把武器的熟練度，0 是全部學會
func _rule(n: int) -> void:
	var g := profile.growth
	g.free = n == 0
	if n > 0:
		for w in Arts.ORDER:
			g.data[w] = Growth.fresh(w).merged({"lv": n, "off": g.of(w).off}, true)
	g.touch()
	_refresh()

func _more_settings(_v: VBoxContainer, _r: Control) -> void:
	pass

func _more_help() -> Array:
	return []

func _last_settings(_v: VBoxContainer) -> void:
	pass
