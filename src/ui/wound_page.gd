class_name WoundPage
extends VBoxContainer
## 傷勢頁：身上有哪些傷、傷口看起來怎樣、現在有什麼影響、該用哪一件。多久會變不寫出來。沒受傷時也看得到每種傷怎麼來、怎麼處理。

func setup(p: Hero, fs: int) -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var w := p.wounds
	var cap := roundi(w.cap())
	var most := roundi(p.profile.max_hp())
	add_child(UiTheme.label("生命 %d　現在的上限 %d／%d%s" % [maxi(0, roundi(p.hp)), cap, most, "，傷好了才會回來" if cap < most else ""], UiTheme.LIT))
	if w.all().is_empty():
		add_child(UiTheme.label("身上沒有傷。", UiTheme.INK))
	for n in [Wounds.GRAVE, Wounds.MID, Wounds.SMALL]:      # 重的放前面
		for k in Wounds.DEFS:
			if w.lv(k) == n:
				_hurt(w, k, fs)

## 每一處的三級傷怎麼來、怎麼處理
func guide(fs: int) -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.section(self, "傷有三級", fs)
	for s in ["小傷：過一陣子多半自己好，不用管它。", "中傷：用身上的東西就治得好，坐營火休息也會好。拖太久會變重傷。", "重傷：只能先穩住，回村治療才會全好。拖太久，或快倒下時又挨了一下，才會變成這樣。"]:
		add_child(UiTheme.label(s, UiTheme.BODY))
	UiTheme.section(self, "會受哪些傷", fs)
	for k in Wounds.DEFS:
		var d: Dictionary = Wounds.DEFS[k]
		var h := UiTheme.card(self, fs)
		h.add_child(UiTheme.picture(d.icon[1], fs * 2.6, Color.WHITE))
		h.add_child(_say("、".join(d.lv), UiTheme.INK, [d.why,
			"用%s%s。" % ["或".join(d.fix.map(func(i): return Items.name_of(i))), d.act] if not d.fix.is_empty() else "沒有隨身物品可以處理，要坐營火休息。"]))
	add_child(UiTheme.label("藥品鍵點一下是喝蜜鹽角補生命，按住是處理傷口。頭目戰的時候，傷不會自己變重。", UiTheme.DIM))

func _hurt(w: Wounds, k: String, fs: int) -> void:
	var d: Dictionary = Wounds.DEFS[k]
	var n := w.lv(k)
	var held := w.held(k)
	var h := UiTheme.card(self, fs)
	h.add_child(UiTheme.picture(w.icon(k), fs * 3.4, Color.WHITE))
	var l: Array = ["已經穩住，影響減半。再受同樣的傷會裂開。" if held else w.feel(k)]
	if not held and d.say[n - 1] != "":
		l.append(d.say[n - 1] + "。")
	if held:
		l.append("回村治療才會全好。")
	elif n == Wounds.SMALL:
		l.append("過一陣子多半自己好。" + ("先%s比較保險。" % d.act if d.has("turn") else ""))
	elif d.fix.is_empty():
		l.append("坐營火可以%s。" % ("先穩住，全好要回村治療" if n == Wounds.GRAVE else "治好"))
	else:
		var id := w.tool(k)
		var many: int = w.by.profile.count(id) if id != "" else 0
		l.append("按住藥品鍵，用%s%s（身上有 %d 個，要 %s 秒）。" % [Items.name_of(id), d.act, many, String.num(Items.CARE[id].t, 1)] if id != "" else "身上沒有%s。" % Items.name_of(d.fix[0]))
	h.add_child(_say("%s　%s" % [w.title(k), "已穩住" if held else ["小傷", "中傷", "重傷"][n - 1]], Hud.wound_col(w, k), l))

func _say(name: String, col: Color, lines: Array) -> VBoxContainer:
	var t := VBoxContainer.new()
	t.add_theme_constant_override("separation", 0)
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_child(UiTheme.label(name, col))
	for s in lines:
		t.add_child(UiTheme.label(s, UiTheme.BODY))
	return t
