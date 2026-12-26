extends SceneTree
## 從 src/data/arts/ 產生 docs/SKILLS.md。改了招式之後重跑一次：godot --headless -s tools/skills_doc.gd

func _init() -> void:
	var l := ["# 招式總表", "",
		"由 `tools/skills_doc.gd` 從 `src/data/arts/` 產生，不要手改。名稱、效果、數值都是提案，主人可以改。", "",
		"- 熟練度 %d 選職業，%d 一轉，%d 二轉，%d 三轉，目前上限 %d。每升一級給 1 點，只能點那把武器。" % [Arts.GATE[1], Arts.GATE[2], Arts.GATE[3], Arts.GATE[4], Arts.MAX_LV],
		"- 被動、招式、核心最高 10 級，進階最高 5 級。招式每級傷害 +6%；第 5 級冷卻縮短 15%；第 10 級多一個效果，寫在表格最後一欄。",
		"- 被動的數字是「第 1 級～第 10 級」。進階是把前面學過的某一招改掉，不佔招式格。",
		"- 上面三條是舊版技能樹。雙手劍已經換成新版：每個職業兩條路線，照熟練度一排一排開；招式最高 %d 級（通用頁 10 級），每 5 級多一個變化；被動 5 級，點滿再多一項；上一格練到 %d 級才能學下一格；二選一要原本那一招 %d 級；核心左右兩欄都要練到；核心覺醒要在同一條路線投 %d 點，滿級只有 %d 點，所以只拿得到一個。" % [Arts.GRID_TOP.a, Arts.LINK, Arts.SPLIT, Arts.ESSENCE, Arts.MAX_LV - 1],
		"- 消耗：耐＝耐力，魔＝魔力。核心技能不看冷卻，要靠命中、格擋、看破集滿。",
		"- 按法（主人 2026-12-26）：沒標的點一下就放。標「長按」的要按住，放開才出手，點一下就是最短的版本：蓄力是按愈久愈重、蓄滿可以繼續按著；維持是按著撐住架式；持續是按著一直做，放開收尾；連續是按著自動接下一次；看準是按著等，放開的那一刻發動。法杖的咒點一下唸完就放，按住則唸完扣著。標「再點一下」的是放出去之後留在場上或身上，之後另外點一下發動第二段。",
		"- 硬直分三級：攻擊的「打斷」比得上對方的「抵抗」就打斷動作，抵抗三級什麼都打不斷。招式的打斷是二級、核心技能三級、普攻一級；抵抗沒寫的是一級。", ""]
	for w in Arts.ORDER + Arts.CAST:
		var d: Dictionary = Arts.W[w]
		l += ["## " + (d.name if w in Arts.ORDER else "特殊角色：" + d.name), "", d.say, ""]
		if w in Arts.CAST:
			l += ["技能樹完全獨立，得到這個角色或拜師才有。手上拿%s，沒有職業可以選，天生就會「%s」。" % [Arts.W[d.base].name, "」「".join(d.innate.map(func(k): return Arts.name_of(w, k)))], ""]
		l += ["### 通用", ""]
		l += _table(w, -1)
		for j in d.jobs.size():
			l += ["### " + (d.jobs[j].name if w in Arts.ORDER else "兩條路線"), "", d.jobs[j].say, ""]
			l += _table(w, j)
	var f := FileAccess.open("res://docs/SKILLS.md", FileAccess.WRITE)
	f.store_string("\n".join(l).strip_edges() + "\n")
	f.close()
	print("docs/SKILLS.md 寫好了")
	quit()

func _table(w: String, job: int) -> Array:
	if Arts.is_grid(w, job):
		return _grid(w, job)
	var l := ["| 階段 | 名稱 | 種類 | 效果 | 冷卻與消耗 | 第 10 級 |", "|---|---|---|---|---|---|"]
	for id in Arts.page(w, job):
		var n: Dictionary = Arts.node(w, id)
		var a: Dictionary = Arts.art(w, id)
		var say: String = n.say
		for i in n.fx.size():
			say = say.replace("{%d}" % i, "%s～%s" % [Arts.num(n.fx[i][2]), Arts.num(n.fx[i][2] * Arts.TOP.p)])
		if n.kind == "x":
			say = "改良「%s」：%s" % [Arts.name_of(w, n.of), say]
		l.append("| %s | %s | %s | %s | %s | %s |" % [Arts.STAGE[n.stage], n.name, Arts.KIND[n.kind], say, _cost(a, Arts.hold(w, id)), a.get("t3", "")])
	return l + [""]

func _cost(a: Dictionary, hold: int) -> String:
	var cost: Array = []
	if a.has("cd"):
		cost.append("%s 秒" % Arts.num(a.cd))
	if a.has("st"):
		cost.append("耐 %s" % Arts.num(a.st))
	if a.has("mp"):
		cost.append("魔 %s" % Arts.num(a.mp))
	if a.get("need", "") == "shield":
		cost.append("要拿盾")
	if hold > 1:
		cost.append("抵抗%s" % Grit.WORD[hold])
	var touch := Holds.kind(a)      # 還沒選變化時的按法；選了變化會不一樣的，寫在變化的說明裡
	if touch != "":
		cost.append(Holds.TAG[touch])
	if not Holds.again(a).is_empty():
		cost.append("再點一下：" + a.recast.get("name", "發動"))
	return "、".join(cost)

## 新版：照路線分兩張表，一排一排往下
func _grid(w: String, job: int) -> Array:
	var l := []
	for side in ([-1] if job < 0 else [0, 1]):
		if side >= 0:
			l += ["**%s**（%s）" % Arts.W[w].jobs[job].paths[side], ""]
		l += ["| 熟練度 | 名稱 | 種類 | 效果 | 冷卻與消耗 | 練上去的變化 |", "|---|---|---|---|---|---|"]
		for id in Arts.page(w, job):
			var n: Dictionary = Arts.node(w, id)
			if n.side != side:
				continue
			var a: Dictionary = Arts.art(w, id)
			var say: String = n.say
			for i in n.fx.size():
				say = say.replace("{%d}" % i, Arts.num(n.fx[i][2]) + ("～" + Arts.num(n.fx[i][2] * n.top) if n.top > 1 else ""))
			var more := []
			for e in [[5, a.get("t2", "")], [10, a.get("t3", "")], [15, a.get("t4", "")]]:
				if e[1] != "" and e[0] <= n.top:
					more.append("%d 級：%s" % e)
			if n.kind == "p":
				more.append("點滿：" + n.full.say)
			elif n.kind == "s":
				more = n.alts.map(func(q): return "「%s」%s" % q)
			l.append("| %d | %s | %s | %s | %s | %s |" % [n.gate, n.name, Arts.KIND[n.kind], say, _cost(a, Arts.hold(w, id)), "<br>".join(more)])
		l.append("")
	return l
