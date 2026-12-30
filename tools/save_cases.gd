extends RefCounted
## 舊版存檔：tools/saves/ 裡每一份都是當時那個版本自己存的（產生方法見 tools/saves/make.sh）。
## 用平常開遊戲的那條路讀進來，逐項確認進度沒有少，接著玩得下去。由 dev_driver.gd 的 --dev=saves 呼叫，d 是那支驅動程式。
## 讀進來沒當掉不代表沒事：最怕的是默默少了東西，所以每一項都比對數字。

const DIR := "res://tools/saves/"
## 技能樹從哪一版起沒有動過。改了技能樹（拿掉招式、改前置或門檻），更早的存檔裡對不上的格子會退掉、點數還給玩家重配；
## 確定是故意要這樣，才把這個數字改成改技能樹的那一版
const TREE := "v0.19.0"
const GONE := ["salve"]      ## 拿掉而且沒有賣價的東西
const PAID := {"bandage": 4, "crossbow": 220, "musket": 500, "bolt": 2, "bullet": 5}      ## 拿掉但要退錢的，一個多少。另外寫一份，改到 Items.REFUND 才看得出來

static func run(d) -> void:
	var n := [0, 0]
	var path: String = Game._path
	Game._path = "user://saves_test.json"      # 用另一個檔，測試用的進度與設定才不會留給下一項測試
	var files := Array(DirAccess.get_files_at(DIR)).filter(func(f): return f.ends_with(".json"))
	files.sort_custom(func(a, b): return _num(a) < _num(b))
	for f in files:
		var bad: Array = await _one(d, f)
		n[0 if bad.is_empty() else 1] += 1
		print("  %s %s%s" % ["通過" if bad.is_empty() else "失敗", f, "" if bad.is_empty() else "：" + "；".join(bad)])
	# 存檔的欄位和最新那一份一不一樣：不一樣就是格式改了，要留一份新的，以後的版本才驗得到
	var last: String = files.filter(func(f): return f.ends_with("-late.json"))[-1]
	var was = _shape(JSON.parse_string(FileAccess.get_file_as_string(DIR + last)))
	d.main._start(false)
	Game.quest_save = {}
	d.main.world.quest.accept("boar")
	d.main.world.quest.save()
	var now = _shape(_now())
	var more := now.filter(func(k): return not k in was)
	var less := was.filter(func(k): return not k in now)
	var same := more.is_empty() and less.is_empty()
	n[0 if same else 1] += 1
	print("  %s 存檔的欄位和 %s 相同%s" % ["通過" if same else "失敗", last, "" if same else "：多了 %s、少了 %s。存檔格式改了，提交之後執行 tools/saves/make.sh HEAD，把產生的檔案一起提交" % [more, less]])
	DirAccess.remove_absolute(Game._path)
	Game._path = path
	Game.settings = Game.DEFAULTS.duplicate(true)
	Game.reset_progress()
	print("RESULT 通過 %d 失敗 %d" % n)

static func _num(f: String) -> int:
	var v := f.trim_prefix("v").split("-")[0].split(".")
	return int(v[0]) * 1000000 + int(v[1]) * 1000 + int(v[2])

## 現在的進度，換成和檔案一樣的樣子（數字都變成小數）
static func _now() -> Dictionary:
	return JSON.parse_string(JSON.stringify({"settings": Game.settings, "profile": Game.local_profile().to_dict(), "quest": Game.quest_save}))

## 存檔裡有哪些欄位
static func _shape(s: Dictionary) -> Array:
	var l := []
	for k in s.settings:
		l.append("settings." + k)
	for k in s.quest:
		l.append("quest." + k)
	for k in s.profile:
		l.append("profile." + k)
	for k in s.profile.growth:
		l.append("growth." + k)
	for k in s.profile.growth.data[s.profile.growth.main]:
		l.append("growth.data." + k)
	l.sort()
	return l

## 照名字排好，和從檔案讀進來的順序一樣才能比
static func _sorted(d: Dictionary) -> Dictionary:
	var r := {}
	var l := d.keys()
	l.sort()
	for k in l:
		r[k] = d[k]
	return r

static func _one(d, file: String) -> Array:
	var bad: Array = []
	var eq := func(what: String, got, want) -> void:
		if JSON.stringify(got) != JSON.stringify(want):
			bad.append("%s 應該是 %s，讀進來是 %s" % [what, JSON.stringify(want), JSON.stringify(got)])
	var text := FileAccess.get_file_as_string(DIR + file)
	var was: Dictionary = JSON.parse_string(text)
	var a: Dictionary = was.profile
	Game.reset_progress()
	Game.settings = Game.DEFAULTS.duplicate(true)
	Game._dirty = 0.0
	var f := FileAccess.open(Game._path, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	Game.load_all()
	var pf: PlayerProfile = Game.local_profile()
	var now := _now()
	var b: Dictionary = now.profile
	for k in ["name", "level", "xp", "attr_pts"]:
		eq.call(k, b[k], a[k])
	for k in a.attrs:
		eq.call("屬性 " + k, b.attrs.get(k), a.attrs[k])
	# 東西：還在的數量不變，拿掉的照價退錢
	var back := 0.0
	for k in a.bag:
		if Items.DEFS.has(k):
			eq.call("物品 " + k, b.bag.get(k), a.bag[k])
		elif PAID.has(k):
			back += PAID[k] * a.bag[k]
		elif not k in GONE:
			bad.append("物品 %s 不見了，也沒有退錢" % k)
	eq.call("錢", b.coin, a.coin + back)
	if a.has("made"):
		eq.call("made", b.made, a.made)
	if a.has("notes"):      # 記下的做法一樣都不能少；多出來的只能是這一版一開始就教的
		var taught: Dictionary = PlayerProfile.new().notes
		taught.merge(a.notes, true)
		eq.call("notes", b.notes, _sorted(taught))
	if a.has("atlas"):
		eq.call("走過的地圖", b.atlas, a.atlas)
	if a.has("errands"):
		eq.call("做完就沒有的委託", b.errands, a.errands)
	if a.has("wounds"):
		eq.call("受的傷", b.wounds, a.wounds)      # 哪些傷、幾級、穩住了沒、放了多久
	# 熟練度、職業、技能
	var g := pf.growth
	if a.has("growth"):
		eq.call("主武器", g.main, a.growth.main)
		for w in a.growth.data:
			var x: Dictionary = a.growth.data[w]
			var y: Dictionary = b.growth.data.get(w, {})
			if y.is_empty():
				bad.append("武器 %s 的熟練度整個不見了" % w)
				continue
			eq.call(w + " 熟練度", [y.lv, y.xp], [x.lv, x.xp])
			if g.spent(w) > g.points(w):
				bad.append("%s 花了 %d 點，只有 %d 點" % [w, g.spent(w), g.points(w)])
			var rev: int = Arts.W[w].get("rev", 0)
			if _num(file) >= _num(TREE):      # 技能樹沒動過：配好的要原封不動
				for k in ["job", "got", "slots", "core", "off"]:
					eq.call("%s 的 %s" % [w, k], y[k], x[k])
			else:      # 動過：格子可以退，職業不能丟。編號重排過的照對照表換，收起來的（-1）才請玩家重選
				eq.call(w + " 的職業", y.job, float(Arts.W[w].was[x.job]) if x.job >= 0 and int(x.get("rev", 0)) < rev else x.job)
	else:      # 0.10 以前：帶著的兩把從角色等級開始，拿在手上的當主武器
		eq.call("主武器", g.main, a.slots[a.active])
		for w in a.slots:
			eq.call(w + " 熟練度", g.lv(w), int(a.level))
	for m in g.slots():
		if m != "" and not g.fits(m):
			bad.append("格子裡的 %s 放不出來" % m)
	# 設定
	for k in was.settings:
		if k == "nomusic":
			if was.settings[k]:
				eq.call("音樂音量", now.settings.vol_music, 0.0)
		elif k == "layout" and not a.has("growth"):
			pass      # 0.10 以前沒有招式鍵，位置重新用預設的排法
		else:
			eq.call("設定 " + k, now.settings.get(k), was.settings[k])
	# 接著玩：委託在原來的地方、跑兩秒
	d.main._start(false, Game.quest_save)
	for i in 60:
		await d.get_tree().process_frame
	var q: Quest = d.main.world.quest
	eq.call("委託", [q.contract, q.stage, q.count], [was.quest.contract, int(was.quest.stage), int(was.quest.count)])
	eq.call("打倒幾隻", d.main.world.kills, int(was.quest.kills))
	eq.call("在哪張地圖", d.main.world.land.id, was.quest.get("map", "hunt"))
	if was.quest.has("camp"):
		eq.call("搭好的營地", q.camp, was.quest.camp)
	if was.quest.has("picked"):
		eq.call("撿過的地方", d.main.world.picked.size(), was.quest.picked.size())
	if d.main.player.pos.distance_to(Vector2(was.quest.x, was.quest.z)) > 2.0:
		bad.append("沒有回到存檔的地方：%s" % d.main.player.pos)
	# 用現在的版本存一次再讀，不能再變
	Game.save_all()
	var one := JSON.stringify(_now())
	Game.load_all()
	if JSON.stringify(_now()) != one:
		bad.append("存一次再讀，內容又變了")
	return bad
