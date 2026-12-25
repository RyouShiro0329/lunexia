extends Menu
## 試招場的選單：武器、技能、試招場、設定。

signal go(field: String)

var world

func _init() -> void:
	super()
	tabs = [["weapon", "武器"], ["skill", "技能"], ["field", "試招場"], ["set", "設定"]]
	tab = "weapon"
	note = "名稱、數值都還可以改"
	skill.plans = true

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
	v.add_child(_label("「全部學會」是所有招式和被動都點滿，每招可以自己改級數看差別。選熟練度就照正式規則：每級 1 點、15 級才能選職業，體會要放棄什麼。每次改選都會重新開始點。", UiTheme.DIM))
	v.add_child(_label("雙手劍・魔劍士（新的技能樹）", UiTheme.GOLD))
	var r3 := HFlowContainer.new()
	v.add_child(r3)
	var here: bool = gr.main == MOON[0] and gr.job() == MOON[1] and not gr.free
	for e in [[0, "月牙配點"], [1, "月輪配點"], [-1, "自己點"]]:
		r3.add_child(UiTheme.button(e[1], _fs, func(): moon(e[0], gr.of(MOON[0]).lv if here else Arts.MAX_LV); _open_tab("skill"), true, 7.0))
	v.add_child(_label("照現在的熟練度把點數配好，不到 15 級就用 150 級。配完還可以自己改。", UiTheme.DIM))

const MOON := ["greatsword", 2]      ## 這一輪試玩的主角：雙手劍的魔劍士

## 拿起雙手劍、選魔劍士，照一條路線配好點數；side 是 -1 就留給玩家自己點
func moon(side: int, n: int) -> void:
	var g := profile.growth
	if g.free:      # 從「全部學會」換過來，其他武器也要有熟練度可以玩
		for w in Arts.ORDER + Arts.CAST:
			g.of(w).lv = Arts.MAX_LV
	g.free = false
	profile.equip(MOON[0])
	g.data[MOON[0]] = Growth.fresh(MOON[0]).merged({"lv": n if n >= Arts.GATE[1] else Arts.MAX_LV}, true)
	g.choose(MOON[1])
	if side >= 0:
		g.plan(side)
		for id in ["g-halfx", "g-clawx", "m-wheelx"]:      # 剛重做的招式先看原本的打法，變化在技能頁切換
			g.choose_alt(id, -1)
	skill.aim_at(MOON[0], MOON[1], g.slots()[0] if side >= 0 else "")

## n 是每把武器的熟練度，0 是全部學會
func _rule(n: int) -> void:
	var g := profile.growth
	g.free = n == 0
	if n > 0:
		for w in Arts.ORDER + Arts.CAST:
			g.data[w] = Growth.fresh(w).merged({"lv": n, "off": g.of(w).off}, true)
	g.touch()
	_refresh()

func _more_settings(_v: VBoxContainer) -> void:
	pass

func _more_help() -> Array:
	return []

func _last_settings(_v: VBoxContainer) -> void:
	pass
