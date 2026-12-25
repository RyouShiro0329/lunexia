class_name WoundPage
extends VBoxContainer
## 傷勢頁：身上有哪些傷、現在有什麼影響、多久會變重、該用哪一件。沒受傷時也看得到四種傷怎麼來、怎麼處理。

func setup(p: Hero, fs: int) -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var w := p.wounds
	var cap := roundi(w.cap())
	var most := roundi(p.profile.max_hp())
	add_child(UiTheme.label("生命 %d　現在的上限 %d／%d%s" % [maxi(0, roundi(p.hp)), cap, most, "，處理傷口之後才會回來" if cap < most else ""], UiTheme.LIT))
	if w.all().is_empty():
		add_child(UiTheme.label("身上沒有傷。", UiTheme.INK))
	for k in Wounds.DEFS:
		if w.lv(k) > 0:
			_hurt(w, k, fs)

## 四種傷怎麼來、怎麼處理
func guide(fs: int) -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.section(self, "四種傷", fs)
	for k in Wounds.DEFS:
		var d: Dictionary = Wounds.DEFS[k]
		var h := UiTheme.card(self, fs)
		h.add_child(UiTheme.picture(d.icon, fs * 2.6, Color.WHITE))
		h.add_child(_say(d.name, UiTheme.INK, ["%s輕傷是「%s」，放著%s %d 秒會變成「%s」。" % [d.why, d.lv[0], "走動" if k == "bone" else "", d.T, d.lv[1]],
			"用%s%s。" % ["或".join(d.fix.map(func(i): return Items.name_of(i))), d.act] if not d.fix.is_empty() else "沒有隨身物品可以處理，要坐營火，重傷回村治療。"]))
	add_child(UiTheme.label("藥品鍵點一下是喝蜜鹽角補生命，按住是處理傷口。輕傷處理完就好了；重傷只會先穩住，要回村治療才會全好。頭目戰的時候，傷不會自己變重。", UiTheme.DIM))

func _hurt(w: Wounds, k: String, fs: int) -> void:
	var d: Dictionary = Wounds.DEFS[k]
	var held := w.held(k)
	var grave := w.lv(k) == Wounds.GRAVE
	var col := Hud.HELD if held else (Hud.GRAVE if grave else Hud.LIGHT)
	var h := UiTheme.card(self, fs)
	h.add_child(UiTheme.picture(d.icon, fs * 3.4, Color.WHITE))
	var l: Array = ["%s。" % d.say[w.lv(k) - 1] if not held else "影響減半，生命上限少 %d%%。" % roundi(Wounds.HELD * 100)]
	if held:
		l.append("回村治療才會全好。再受同樣的傷會裂開。")
	elif d.fix.is_empty():
		l.append("坐營火可以%s。" % ("先穩住，全好要回村治療" if grave else "治好"))
	else:
		var id := w.tool(k)
		var n: int = w.by.profile.count(id) if id != "" else 0
		l.append("按住藥品鍵，用%s%s（身上有 %d 個，要 %s 秒）。" % [Items.name_of(id), d.act, n, String.num(Items.CARE[id].t, 1)] if id != "" else "身上沒有%s。" % Items.name_of(d.fix[0]))
	var left := w.left(k)
	h.add_child(_say("%s　%s" % [w.title(k), "已穩住" if held else ("重傷" if grave else ("還有 %d 秒變重" % ceili(left)))], col, l))

func _say(name: String, col: Color, lines: Array) -> VBoxContainer:
	var t := VBoxContainer.new()
	t.add_theme_constant_override("separation", 0)
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_child(UiTheme.label(name, col))
	for s in lines:
		t.add_child(UiTheme.label(s, UiTheme.BODY))
	return t
