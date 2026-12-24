extends SceneTree
## 從 src/data/arts/ 產生 docs/SKILLS.md。改了招式之後重跑一次：godot --headless -s tools/skills_doc.gd

func _init() -> void:
	var l := ["# 招式總表", "",
		"由 `tools/skills_doc.gd` 從 `src/data/arts/` 產生，不要手改。名稱、效果、數值都是提案，主人可以改。", "",
		"- 熟練度 %d 選職業，%d 一轉，%d 二轉，%d 三轉，目前上限 %d。每升一級給 1 點，只能點那把武器。" % [Arts.GATE[1], Arts.GATE[2], Arts.GATE[3], Arts.GATE[4], Arts.MAX_LV],
		"- 被動、招式、核心最高 10 級，進階最高 5 級。招式每級傷害 +6%；第 5 級冷卻縮短 15%；第 10 級多一個效果，寫在表格最後一欄。",
		"- 被動的數字是「第 1 級～第 10 級」。進階是把前面學過的某一招改掉，不佔招式格。",
		"- 消耗：耐＝耐力，魔＝魔力。核心技能不看冷卻，要靠命中、格擋、看破集滿。", ""]
	for w in Arts.ORDER:
		var d: Dictionary = Arts.W[w]
		l += ["## " + d.name, "", d.say, "", "### 通用", ""]
		l += _table(w, -1)
		for j in 3:
			l += ["### " + " → ".join(d.jobs[j].names), "", d.jobs[j].say, ""]
			l += _table(w, j)
	var f := FileAccess.open("res://docs/SKILLS.md", FileAccess.WRITE)
	f.store_string("\n".join(l).strip_edges() + "\n")
	f.close()
	print("docs/SKILLS.md 寫好了")
	quit()

func _table(w: String, job: int) -> Array:
	var l := ["| 階段 | 名稱 | 種類 | 效果 | 冷卻與消耗 | 第 10 級 |", "|---|---|---|---|---|---|"]
	for id in Arts.page(w, job):
		var n: Dictionary = Arts.node(w, id)
		var a: Dictionary = Arts.art(w, id)
		var say: String = n.say
		for i in n.fx.size():
			say = say.replace("{%d}" % i, "%s～%s" % [Arts.num(n.fx[i][2]), Arts.num(n.fx[i][2] * Arts.TOP.p)])
		if n.kind == "x":
			say = "改良「%s」：%s" % [Arts.name_of(w, n.of), say]
		var cost: Array = []
		if a.has("cd"):
			cost.append("%s 秒" % Arts.num(a.cd))
		if a.has("st"):
			cost.append("耐 %s" % Arts.num(a.st))
		if a.has("mp"):
			cost.append("魔 %s" % Arts.num(a.mp))
		if a.get("need", "") == "shield":
			cost.append("要拿盾")
		l.append("| %s | %s | %s | %s | %s | %s |" % [Arts.STAGE[n.stage], n.name, Arts.KIND[n.kind], say, "、".join(cost), a.get("t3", "")])
	return l + [""]
