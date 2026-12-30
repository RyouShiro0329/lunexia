class_name SkillPage
extends BoxContainer
## 技能頁：左邊是通用／職業兩頁的技能樹（還沒選職業時是三張職業卡），右邊是說明、加點與四招＋核心的配置。
## 直向拿手機時改成上下排（vertical 由選單設定）。
## 正式版選單與招式試玩版共用；試玩版的 growth.free 開著時，每招直接選強化到第幾級。

const ORIGIN := "原本的打法"

var profile: PlayerProfile
var growth: Growth
var home := true                 ## 人在村裡，可以換副手
var tab := "common"              ## common 通用、job 職業
var cards := false               ## 正在看職業卡
var _pair := {}              ## 法杖的職業卡：主屬性 -> 現在看的是第幾個第二屬性
var peek := -1                   ## 還沒選、先看看哪個職業的招式
var plans := false               ## 給一鍵配點的按鈕（試玩版用）
var ask := ""                    ## 等玩家確認的事：job:編號、wipe
var _sel := {}                   ## 每一頁選到哪個節點
var _at := {}                    ## 樹、說明、職業卡各捲到哪裡（HoldScroll.key -> 位置）
var _seek := ""                  ## 重畫之後要看得到的那一格
var _shown: Array = []           ## 目前畫出來的是哪些數字
var _sc: HoldScroll              ## 技能樹的捲動框
var _fs := 12
var _w := 0.0

func setup(p: PlayerProfile, fs: int, wide: float) -> void:
	profile = p
	growth = p.growth
	_fs = fs
	_w = wide
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", fs / 2 if vertical else fs)
	refresh()

func _go(f: Callable) -> void:
	f.call()
	refresh()

## 跳到某一招
func show_node(id: String) -> void:
	var n := growth.node(id)
	if n.is_empty():
		return
	tab = "common" if n.job < 0 else "job"
	cards = false
	peek = -1
	_pick(id)
	_seek = id
	refresh()

## 選這一格來看。說明從頭看起
func _pick(id: String) -> void:
	if _sel.get(_page_key(), "") != id:
		HoldScroll.note(self, _at)
		_at.erase("info:" + id)
	_sel[_page_key()] = id

## 下次打開時停在這個職業的這一招（空的就是第一格）
func aim_at(w: String, j: int, id: String) -> void:
	tab = "job"
	cards = false
	peek = -1
	_seek = id if id != "" else Arts.page(w, j)[0]
	_sel["%s:%d" % [w, j]] = _seek

func _job() -> int:
	return peek if peek >= 0 else growth.job()

func _page_key() -> String:
	return "%s:%d" % [growth.main, -1 if tab == "common" else _job()]

## 熟練度、點數、武器、職業有沒有被別處改掉
func _facts() -> Array:
	return [growth.main, growth.of().set, growth.off(), growth.lv(), growth.left(), growth.job()]

func catch_up() -> void:
	if _shown != _facts():
		refresh()

func refresh() -> void:
	_shown = _facts()
	HoldScroll.note(self, _at)
	var key := "tree:" + _page_key()
	var tall: float = _sc.size.y if is_instance_valid(_sc) and _sc.key == key and _sc.is_visible_in_tree() else 220.0 * _fs / 12.0      # 這一頁現在看得到多高；還沒畫過就先當作放得下第一排
	UiTheme.empty(self)
	var picking: bool = tab == "job" and (_job() < 0 or cards)
	var left := VBoxContainer.new()
	var wide := _w if picking or vertical else _w * 0.57
	left.custom_minimum_size.x = wide
	if vertical:
		left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(left)
	_head(left, picking)
	if picking:
		_cards(left)
		return
	var j := -1 if tab == "common" else _job()
	if not _sel.has(_page_key()):
		_sel[_page_key()] = Arts.moves(growth.main, j)[0]
	var sel: String = _sel[_page_key()]
	var tree: SkillTree = SkillGrid.new() if Arts.is_grid(growth.main, j) else SkillTree.new()
	_sc = HoldScroll.new()
	left.add_child(_sc)
	tree.setup(growth, growth.main, j, wide - _fs, _fs)
	tree.sel = sel
	tree.picked.connect(func(id): _pick(id); refresh())
	_sc.add_child(tree)
	if _seek != "":      # 已經看得到就不要動，看不到才捲過去
		var y := tree.height_of(_seek)
		var edge := 60 * _fs / 12.0
		if y < _at.get(key, 0) + edge or y > _at.get(key, 0) + tall - edge:
			_at[key] = int(maxf(0.0, y - edge * 1.5))
		_seek = ""
	_sc.back(key, _at)
	_jumps(left.get_child(0), tree)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if vertical:
		right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(right)
	var v := UiTheme.column(right)
	v.get_parent().back("info:" + sel, _at)
	_info(v, sel)
	loadout(right, sel)

func _head(to: Control, picking: bool) -> void:
	var row := HFlowContainer.new()      # 一列放不下就自己換行
	to.add_child(row)
	var name: String = Arts.job_name(growth.main, growth.job())
	row.add_child(UiTheme.choice("通用", _fs, tab == "common", func(): _go(func(): tab = "common"; cards = false; peek = -1; ask = ""), 3.4))
	row.add_child(UiTheme.choice(name if name != "" else "職業", _fs, tab == "job", func(): _go(func(): tab = "job"; cards = false; peek = -1; ask = ""), 4.2))
	var t := "全部學會" if growth.free else "剩 %d 點" % growth.left()
	var l := UiTheme.label(t, UiTheme.DIM if growth.free or growth.left() <= 0 else UiTheme.LIT, false)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(l)
	if tab == "job" and not picking:
		if peek >= 0:
			row.add_child(UiTheme.button("回職業卡", _fs, func(): _go(func(): peek = -1; cards = true), true, 6.0))
		elif Arts.W[growth.main].jobs.size() > 1:      # 特殊角色只有自己這一種
			row.add_child(UiTheme.button("換職業", _fs, func(): _go(func(): cards = true; ask = ""), true, 4.0))
	elif picking and growth.job() >= 0:
		row.add_child(UiTheme.button("返回", _fs, func(): _go(func(): cards = false; ask = "")))
	if not growth.free and peek < 0 and growth.lv() >= Arts.GATE[1]:
		_sets(to)

## 三組配點：一點就整套換掉（職業、點數、變化、四招、核心、副手）。跟武器一樣，在村裡才能換
func _sets(to: Control) -> void:
	var row := HFlowContainer.new()
	to.add_child(row)
	row.add_child(UiTheme.label("配點", UiTheme.DIM, false))
	for i in Growth.SETS:
		var t := growth.set_title(i)
		var on: bool = growth.of().set == i
		var b := UiTheme.choice("%s　%s" % ["一二三"[i], t if t != "" else "空的"], _fs, on, func(): _go(func(): cards = false; ask = ""; growth.use_set(i)))
		b.disabled = not home and not on
		row.add_child(b)

## 跳到各階段的按鈕
func _jumps(row: Control, tree: SkillTree) -> void:
	if tree.tops.size() < 2:
		return
	var sc := _sc
	for s in tree.tops:
		var b := UiTheme.button(["", "職", "一", "二", "三"][s], _fs, func(): sc.scroll_vertical = int(tree.tops[s]), true, 2.0)
		b.add_theme_color_override("font_color", Arts.COL[s].lightened(0.2))
		row.add_child(b)

# ---------- 職業卡 ----------
func _cards(to: Control) -> void:
	var w := growth.main
	var ok: bool = growth.free or growth.lv() >= Arts.GATE[1]
	if ask.begins_with("job:"):
		var j := int(ask.substr(4))
		var back := growth.spent_on_job(j)
		to.add_child(UiTheme.label("換成「%s」？職業頁的 %d 點會退回來，通用頁和熟練度不變。" % [Arts.job_name(w, j) + ("・第二屬性" + Arts.second(w, j) if Arts.second(w, j) != "" else ""), back], UiTheme.LIT))
		var r := HBoxContainer.new()
		to.add_child(r)
		r.add_child(UiTheme.button("確定換", _fs, func(): _choose(j), true, 6.0))
		r.add_child(UiTheme.button("先不要", _fs, func(): _go(func(): ask = ""), true, 6.0))
	elif not ok:
		to.add_child(UiTheme.label("熟練度 %d 可以選職業，現在是 %d。先看看各條路有什麼招。" % [Arts.GATE[1], growth.lv()], UiTheme.DIM))
	else:
		to.add_child(UiTheme.label("選一條路。之後可以換，熟練度會保留。", UiTheme.DIM))
	var row := BoxContainer.new()
	row.vertical = vertical
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", _fs * 2 / 3)
	if vertical:      # 上下排時三張卡一起捲，橫排時各捲各的
		var sc := HoldScroll.new()
		to.add_child(sc)
		sc.add_child(row)
		sc.back("cards:" + w, _at)
	else:
		to.add_child(row)
	var span: int = Arts.W[w].get("span", 1)      # 法杖：一張卡是一種主屬性，卡片裡再挑第二屬性
	for i in Arts.job_count(w):
		var j: int = i * span + _pair.get(i, growth.job() % span if growth.job() / span == i and growth.job() >= 0 else 0)
		var d: Dictionary = Arts.W[w].jobs[j]
		var on: bool = growth.job() == j
		var p := PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.size_flags_vertical = Control.SIZE_EXPAND_FILL
		p.add_theme_stylebox_override("panel", UiTheme.skin("on" if on else "card", maxi(1, _fs / 12), _fs * 2 / 3))
		row.add_child(p)
		var box := VBoxContainer.new()
		p.add_child(box)
		var v: VBoxContainer = VBoxContainer.new() if vertical else UiTheme.column(box)
		if vertical:
			v.size_flags_vertical = Control.SIZE_EXPAND_FILL
			box.add_child(v)
		else:
			v.get_parent().back("card:%s:%d" % [w, i], _at)
		var h := HBoxContainer.new()
		v.add_child(h)
		h.add_child(UiTheme.picture(d.icon, _fs * 2.6, UiTheme.LIT))
		h.add_child(UiTheme.head(d.name, _fs))
		v.add_child(UiTheme.label(d.say, UiTheme.BODY))
		if span > 1:
			v.add_child(UiTheme.label("第二屬性", UiTheme.GOLD))
			var pick := HFlowContainer.new()
			v.add_child(pick)
			for k in span:
				pick.add_child(UiTheme.choice(Arts.second(w, i * span + k), _fs, j == i * span + k, func(): _go(func(): _pair[i] = k; ask = ""), 2.6))
			v.add_child(UiTheme.label("主屬性的咒唸得快一成。之後只換第二屬性，主屬性的點數不用退。", UiTheme.DIM))
		var core: String = Growth.gift(w, j)
		if Arts.is_grid(w, j):
			for q in 2:
				v.add_child(UiTheme.label("%s　%s" % d.paths[q], Arts.SIDE[q]))
			v.add_child(UiTheme.label("兩條路線滿級只走得完一條。選了就送%s。" % "和".join(Growth.gifts(w, j).map(func(k): return "「%s」" % Arts.name_of(w, k))), UiTheme.DIM))
		else:
			v.add_child(UiTheme.label("選了就送核心「%s」：%s" % [Arts.name_of(w, core), Arts.node(w, core).say], UiTheme.DIM))
		if _needs_shield(core):
			v.add_child(UiTheme.label("這條路副手要拿盾。" + ("" if profile.owns("shield") else "補給處有賣。"), UiTheme.RED if not profile.owns("shield") else UiTheme.DIM))
		var r := HBoxContainer.new()
		box.add_child(r)
		var see := UiTheme.button("看招式", _fs, func(): _go(func(): peek = j if not on else -1; cards = false; ask = ""))
		see.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(see)
		var go := UiTheme.button("目前的職業" if on else "選這個", _fs, func(): _choose(j) if growth.free or growth.job() < 0 else _go(func(): ask = "job:%d" % j), ok and not on)
		go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(go)

func _choose(j: int) -> void:
	Sfx.play("level")
	ask = ""
	cards = false
	peek = -1
	growth.choose(j)
	var core := Growth.gift(growth.main, j)
	if _needs_shield(core) and Arts.node(growth.main, core).kind == "c" and profile.owns("shield") and home:      # 盾劍士一選就把盾拿起來
		profile.equip_off("shield")
		growth.set_core(core)
	refresh()

func _needs_shield(id: String) -> bool:
	return Arts.art(growth.main, id).get("need", "") == "shield"

# ---------- 說明與加點 ----------
func _info(v: VBoxContainer, id: String) -> void:
	var w := growth.main
	var n := Arts.node(w, id, _job())
	var lv := growth.level(id) if peek < 0 else 0
	var top := growth.top(id)
	var head := HBoxContainer.new()
	v.add_child(head)
	head.add_child(UiTheme.picture(Arts.icon_of(w, id), _fs * 2.8, UiTheme.LIT if n.kind == "c" else UiTheme.INK))
	var h := VBoxContainer.new()
	h.add_theme_constant_override("separation", 0)
	head.add_child(h)
	h.add_child(UiTheme.head(n.name, _fs))
	var grid: bool = n.has("grid")
	if grid:
		var side: String = Arts.W[w].jobs[n.job].paths[n.side][0] if n.side >= 0 else "通用"
		h.add_child(UiTheme.label("%s　%s" % [side, "%d／%d 級" % [lv, top] if top > 1 else ("已學會" if lv > 0 else "還沒學")], Arts.SIDE[n.side] if n.side >= 0 else UiTheme.GOLD, false))
	else:
		h.add_child(UiTheme.label("%s　%d／%d 級" % [Arts.stage_name(w, n.stage), lv, top], Arts.COL[n.stage].lightened(0.2), false))
	v.add_child(UiTheme.label(Arts.USE[n.kind] % Arts.name_of(w, n.of) if n.kind in ["s", "e", "x"] else Arts.USE[n.kind], UiTheme.LIT if n.kind in ["a", "c"] else UiTheme.GOLD))
	v.add_child(UiTheme.label(Arts.say_at(n, maxi(1, lv)), UiTheme.BODY))
	match n.kind:
		"p":
			if lv > 0 and lv < top and not growth.free:
				v.add_child(UiTheme.label("下一級：%s" % Arts.say_at(n, lv + 1), UiTheme.DIM))
			if grid:
				v.add_child(UiTheme.label("點滿 %d 級再加：%s" % [top, n.full.say], UiTheme.LIT if lv >= top else UiTheme.DIM))
		"b":
			pass
		"s":
			_alts(v, id, lv)
		"e":
			v.add_child(UiTheme.label("要在「%s」投滿 %d 點，現在 %s。兩條路線加起來要 %d 點，滿級只有 %d 點，所以只有一個核心能覺醒。" % [Arts.W[w].jobs[n.job].paths[n.side][0], Arts.ESSENCE, "是全部學會，兩個都開著" if growth.free and peek < 0 else "%d 點" % (growth.paid(n.side) if peek < 0 else 0), Arts.ESSENCE * 2, Arts.MAX_LV - 1], UiTheme.DIM))
		"x":
			v.add_child(UiTheme.label("每級再讓「%s」的傷害 +5%%。" % Arts.name_of(w, n.of), UiTheme.DIM))
		_:
			_art_info(v, id, lv)
	if peek >= 0:
		return
	if growth.free:
		_free_level(v, id, lv, top)
	else:
		_learn(v, id, lv, top)

## 二選一：兩種打法都寫出來，點哪個就用哪個，隨時可以換，也可以切回原本的打法
func _alts(v: VBoxContainer, id: String, lv: int) -> void:
	var n := Arts.node(growth.main, id)
	for i in [0, 1, -1]:
		var b := UiTheme.choice(n.alts[i][0] if i >= 0 else ORIGIN, _fs, lv > 0 and growth.picked(id) == i, func(): _go(func(): growth.choose_alt(id, i)), 6.0)
		b.disabled = lv <= 0
		v.add_child(b)
		v.add_child(UiTheme.label(n.alts[i][1] if i >= 0 else "兩種都不用，照「%s」原來的樣子放。" % Arts.name_of(growth.main, n.of), UiTheme.INK if lv > 0 and growth.picked(id) == i else UiTheme.DIM))

func _art_info(v: VBoxContainer, id: String, lv: int) -> void:
	var a := Arts.art(growth.main, id)
	var n := Arts.node(growth.main, id)
	var own: bool = a.has("t2")      # 每 5 級有自己的變化，不是大家都一樣的冷卻縮短
	var cost := []
	if a.has("cd"):
		cost.append("冷卻 %s 秒" % Arts.num(a.cd * (0.85 if lv >= 5 and not own else 1.0)))
	if a.get("st", 0) > 0:
		cost.append("耐力 %d" % a.st)
	if a.get("mp", 0) > 0:
		cost.append("魔力 %d" % a.mp)
	if a.get("gem", 0) > 0:
		cost.append("魔石 %d 顆" % a.gem)
	if a.get("drain", false):
		cost.append("魔石全部用掉")
	if n.kind == "c":
		cost.append("核心量表 %d%%" % (85 if lv >= 5 and not own else 100))
	var hold := Arts.hold(growth.main, id)
	if hold > 1:
		cost.append("抵抗%s" % Grit.WORD[hold])
	match a.get("need", ""):
		"shield": cost.append("副手要拿盾")
		"arrow": cost.append("用一支箭")
	cost.append("傷害 %d%%（每級 +6%%）" % roundi(Arts.power(maxi(1, lv)) * 100))
	v.add_child(UiTheme.label("　".join(cost), UiTheme.DIM))
	var how := Matchup.of_art(growth.main, id)
	if how != "":
		v.add_child(UiTheme.label("這一招是：" + how, UiTheme.GOLD))
	var alt := growth.extra(id) if peek < 0 else 0      # 按法照現在選的變化寫
	var touch := Holds.kind_of(growth.main, id, Arts.tier(maxi(1, lv)), alt)
	if touch != "":
		v.add_child(UiTheme.label("按法：" + Holds.HOW[touch], UiTheme.LIT))
	var re := Holds.again(a, alt)
	if not re.is_empty():
		v.add_child(UiTheme.label("第二段：" + Holds.AGAIN % re.get("name", "發動"), UiTheme.LIT))
	for e in [[5, a.t2 if own else ("核心量表 85% 就能放" if n.kind == "c" else "冷卻縮短 15%")], [10, a.get("t3", "")], [15, a.get("t4", "")]]:
		if e[1] != "" and e[0] <= n.top:
			v.add_child(UiTheme.label("第 %d 級：%s" % e, UiTheme.LIT if lv >= e[0] else UiTheme.DIM))
	if a.has("wake"):
		var e := Arts.node(growth.main, a.wake)
		var up: bool = peek < 0 and growth.level(a.wake) > 0
		v.add_child(UiTheme.label("%s：%s" % ["已經覺醒" if up else "熟練度 %d 覺醒" % e.gate, e.say], UiTheme.LIT if up else UiTheme.DIM))
	for k in Arts.W[growth.main].order:      # 這一招後面有二選一
		var x := Arts.node(growth.main, k)
		if x.kind == "s" and x.of == id:
			var on: bool = peek < 0 and growth.level(k) > 0
			v.add_child(UiTheme.label("熟練度 %d 起可以二選一：%s／%s%s" % [x.gate, x.alts[0][0], x.alts[1][0], "，現在用「%s」" % (x.alts[growth.picked(k)][0] if growth.picked(k) >= 0 else ORIGIN) if on else ""], UiTheme.LIT if on else UiTheme.DIM))

func _learn(v: VBoxContainer, id: String, lv: int, top: int) -> void:
	var why := growth.why(id)
	var r := HBoxContainer.new()
	v.add_child(r)
	r.add_child(UiTheme.button("學習" if lv == 0 else "加 1 點", _fs, func(): _go(func(): growth.learn(id)), why == "", 5.0))
	if Arts.node(growth.main, id).has("grid"):      # 每 5 級有新變化，所以直接給「練到幾級」
		var to := mini(top, (lv / 5 + 1) * 5)
		if to > lv + 1:
			r.add_child(UiTheme.button("練到 %d 級" % to, _fs, func(): _go(func(): growth.learn(id, to - lv)), why == "", 6.0))
	elif lv > 0 and lv < top - 1:
		r.add_child(UiTheme.button("加 5 點", _fs, func(): _go(func(): growth.learn(id, 5)), why == "", 5.0))
	if why != "":
		r.add_child(UiTheme.label(why, UiTheme.DIM if lv >= top else UiTheme.RED))

## 點了下面第 i 格。put 是要裝上去的招；空的就是去看那一格現在的招 now
func _tap_slot(i: int, put: String, now: String) -> void:
	if put == "":
		show_node(now)
	elif i == 4:
		_go(func(): growth.set_core(put))
	else:
		_go(func(): growth.put(i, put))

## 試玩：直接選強化到第幾級
func _free_level(v: VBoxContainer, id: String, lv: int, top: int) -> void:
	var r := HBoxContainer.new()
	v.add_child(r)
	r.add_child(UiTheme.label("等級", UiTheme.GOLD, false))
	for k in ([0, 1, 5, 10, 15].filter(func(q): return q <= top and (q > 0 or top <= 5))):
		var b := UiTheme.choice(str(k) if k > 0 else "沒學", _fs, lv == k, func(): _go(func(): growth.stage[id] = k; growth.touch()), 2.6)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(b)

## 目前帶的四招與核心。裝招只有這一個地方：正在看能裝的招時，裝得下的格子會亮起來，點哪格就裝哪格；
## 看別的東西時，點一格是看那一招的說明
func loadout(to: Control, sel: String = "") -> void:
	var n: Dictionary = Arts.node(growth.main, sel, _job()) if sel != "" and peek < 0 else {}
	var kind: String = n.get("kind", "")
	var gear: bool = kind in ["a", "c"]
	var no := growth.misfit(sel) if gear else ""
	var ready: bool = gear and no == ""
	var here: int = growth.slots().find(sel) if kind == "a" else (4 if growth.core() == sel else -1)
	var say := "帶著的招式，點一格看說明"
	if gear and growth.level(sel) <= 0:
		say = "學會之後裝在%s" % ("核心格" if kind == "c" else " 1～4 格")
	elif gear and no != "":
		say = "「%s」現在不能用：%s" % [n.name, no]
	elif ready and here >= 0:
		say = "「%s」就是現在的核心技能" % n.name if kind == "c" else "「%s」裝在第 %d 格，點別格可以換位置" % [n.name, here + 1]
	elif ready:
		say = "點一個金框的格子，裝上「%s」" % n.name
	to.add_child(UiTheme.label(say, UiTheme.RED if gear and no != "" and growth.level(sel) > 0 else (UiTheme.LIT if ready else UiTheme.DIM)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", _fs / 4)
	to.add_child(row)
	var room := ((_w if vertical else _w * 0.43 - _fs) / _fs - 1.0) / 5.0 - 0.35      # 一格放得下幾個字
	for i in 5:
		var id: String = growth.core() if i == 4 else growth.slots()[i]
		var name := Arts.name_of(growth.main, id) if id != "" else "空"
		if name.length() > room:
			name = name.insert(ceili(name.length() / 2.0), "\n")
		var open: bool = ready and (i == 4) == (kind == "c")      # 這一格裝得下正在看的這一招
		var b := UiTheme.slim(UiTheme.button("%s\n%s" % ["核心" if i == 4 else str(i + 1), name], _fs, func(): _tap_slot(i, sel if open else "", id), open or not ready and id != ""), _fs)
		if open:
			UiTheme.target(b, _fs, i == here)
		b.custom_minimum_size = Vector2(0, _fs * 3.2)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_stretch_ratio = 1.0
		b.clip_text = true
		if id != "" and not growth.fits(id):      # 副手合不來，留在格子裡但放不出來
			b.add_theme_color_override("font_color", UiTheme.RED)
		elif i == 4 and not ready:
			b.add_theme_color_override("font_color", UiTheme.LIT)
		row.add_child(b)
	if not growth.free:
		var r := HBoxContainer.new()
		to.add_child(r)
		if ask == "wipe":
			r.add_child(UiTheme.label("這一頁的點數全部收回？", UiTheme.LIT, false))
			r.add_child(UiTheme.button("收回", _fs, func(): _go(func(): growth.wipe_page(tab == "job"); ask = "")))
			r.add_child(UiTheme.button("不要", _fs, func(): _go(func(): ask = "")))
		else:
			r.add_child(UiTheme.button("收回這一頁的點數", _fs, func(): _go(func(): ask = "wipe"), peek < 0, 9.0))
			if plans and peek < 0 and growth.job() >= 0 and Arts.is_grid(growth.main, growth.job()):
				for i in 2:
					r.add_child(UiTheme.button("%s配點" % Arts.W[growth.main].jobs[growth.job()].paths[i][0], _fs, func(): _go(func(): growth.plan(i)), true, 5.0))
