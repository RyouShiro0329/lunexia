extends Menu
## 試招場的選單：武器、技能、試招場、設定。

signal go(field: String)

var world

func _init() -> void:
	super()
	tabs = [["bag", "背包"], ["weapon", "裝備"], ["skill", "技能"], ["field", "試招場"], ["set", "設定"]]
	tab = "weapon"
	note = "名稱、數值都還可以改"
	skill.plans = true

## 不用真的挨打，也能試每一種傷
func _more_wound(v: VBoxContainer) -> void:
	UiTheme.section(v, "試玩版專用　按一次是 I 級，再按會加重", _fs)
	var r := HFlowContainer.new()
	v.add_child(r)
	var w := hero.wounds
	for k in Wounds.DEFS:
		r.add_child(_button(Wounds.DEFS[k].name, func(): w.worsen(k); _refresh(), w.lv(k) < Wounds.GRAVE or w.held(k)))
	r.add_child(_button("過 5 分鐘", func(): w.age(300.0); _refresh(), w.all().keys().any(func(k): return w.lv(k) < Wounds.GRAVE)))
	r.add_child(_button("生命剩一半", func(): hero.hp = minf(hero.hp, hero.top() * 0.5); _refresh()))
	r.add_child(_button("坐營火休息", func(): w.rest(); _refresh()))
	r.add_child(_button("回村治療", func(): w.cure(); hero.hp = hero.top(); _refresh()))
	r.add_child(_button("物品和材料補滿", func(): world.stock(true); _refresh()))
	if world.sandbox.god:
		v.add_child(_label("「不會受傷」現在開著，敵人打不傷你。要試實戰，到試招場把它關掉。", UiTheme.LIT))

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
	for e in [["match", "打對身體加五成"], ["tips", "標出弱點"], ["god", "不會受傷"], ["core", "核心技能隨時能放"], ["nocd", "招式沒有冷卻"]]:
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
	v.add_child(_label("選了熟練度之後：到技能頁選職業，最下面有兩條路線的一鍵配點，配完還可以自己改；上方的「配點　一、二、三」可以存三組。", UiTheme.DIM))

const MOON := ["greatsword", 2]      ## 測試與截圖用的範例：雙手劍的魔劍士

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
