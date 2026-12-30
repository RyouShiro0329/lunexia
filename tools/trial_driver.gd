extends Node
## 八種武器與招式的自動測試、截圖。用法：
##   godot --headless --fixed-fps 30 res://src/trial/trial.tscn -- --trial=moves[:武器,武器]   每一招第 1 級與第 10 級（含進階）放給靶子；新版技能樹是每 5 級一次、二選一兩邊都放
##   --trial=solo[:武器]   同上，但場上只有一個靶子，比較打頭目時的傷害
##   --trial=cut[:武器]    每一招放到一半被打，要能復原
##   --trial=rules         熟練度、轉職、點數、副手、異常狀態的規則
##   --trial=grit          只測硬直三級
##   --trial=cases         以前出過的毛病，確認沒有再犯（含下一行五棵樹的逐招測試）
##   --trial=dao、ryohaku、staff、relic、sword、bow   只測那一棵樹：說明寫的段數、範圍、變化、被動，逐招對過
##   --trial=med           受傷、補生命、處理傷口、合成、退貨的規則
##   --trial=match         打對身體：砍、刺、砸對軟、韌、硬的倍率，皮完不完整，第二把武器的經驗
##   --trial=matchui[:場地] 上一行的畫面：選單、三種靶子頭上的字、打對與沒打對的數字。加場地（flesh、wolf…）只拍那幾張
##   --trial=wear          護具與負重：砍、刺、砸各擋多少，輕裝，鐵甲比較喘，存檔
##   --trial=wearui        上一行的畫面：裝備頁、背包、會打人的三個靶子
##   --trial=medui         上一行的畫面：喝蜜鹽角與處理傷口的動作、血條、傷勢頁、合成頁
##   --trial=edge[:武器]   揮砍時是不是刃口先走，逐招列出來
##   --trial=fields        每個場地、每把武器亂按二十秒
##   --trial=bear[:武器]   打巨熊。LV 熟練度、N 場數，WHO=1 會多印每一招打掉多少、放了幾次；WEAR=plate 是穿鐵甲；KIT=3 是帶 3 個蜜鹽角與各一份霜苔、洗塵囊、鯨骨夾，會找空檔喝、找空檔處理
##   --trial=shots:招式,招式[:等級]   招式連拍（要有畫面，見 tools/run_local.sh）
##   --trial=film:招式:等級  照遊戲真正的流程一格一格拍下來（含運鏡、頓幀、白閃），檔名 f_000.png 起；FOE 換場地、LEN 拍幾秒、EVERY 每幾格存一張、PIC 二選一選哪個（0、1）、APEX=1 極意也打開
##   --trial=pages         每一頁在各種手機尺寸都放得下（含下一行）
##   --trial=taps[:寬x高]  點了之後頁面不能自己捲走：四種大小，真的送點擊進去
##   --trial=drags         每一頁能捲的地方都用手指從各種位置拖一遍
##   --trial=gear          技能頁最下面那排格子裝招的規則
##   --trial=ui[:武器]     介面截圖。加武器只拍那一把：武器頁、技能頁、招式總覽、戰鬥畫面

## 本來就不直接造成傷害的招：增益、位移、只撞暈
const SOFT := ["m-edge", "hard", "step", "s-wall", "s-taunt", "k-hide", "k-smoke", "k-bury", "b-gaze", "b-cord", "p-flag", "w-blink", "w-veil", "w-crust", "w-prime", "d-haze", "y-omen", "r-light", "r-hex", "r-charm", "r-dome"]

## 只有某一種變化不造成傷害的：[招式, 選了哪個]。厚鎧說好不割人；怒擊只撞暈；收印要先有印才收得到；火圈是把目標關在中間、槍陣插到牠背後，只有一隻站著不動就碰不到
const CALM := [["d-wrap", 1], ["r-pass", 1], ["s-bash", 1], ["f-brace", 0]]
const RING := [["w-fwall", 1], ["p-hedge", 1]]

static var TREES: Array = Arts.ORDER + Arts.CAST      ## 十種武器加上特殊角色的樹

const MedCases := preload("res://tools/med_cases.gd")
const MatchCases := preload("res://tools/match_cases.gd")
const WearCases := preload("res://tools/wear_cases.gd")
const FlashMeter := preload("res://tools/flash_meter.gd")

var main
var arg := ""
var bad := 0
var out := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"

func _ready() -> void:
	await get_tree().create_timer(0.2).timeout
	reseed()      # 引擎每次開機的亂數都不同：眨眼、閒晃這些在開場就抽好的時間會跟著變，測試中途多抽一次，後面的落點就全部不一樣
	main._start(false)
	await get_tree().process_frame
	main.set_process(false)
	var rest := arg.get_slice(":", 1) if ":" in arg else ""
	var ws: Array = Array(rest.split(",")) if rest != "" else TREES
	if not arg.get_slice(":", 0) in ["bear", "shots", "film", "ui", "pages", "matchui", "wearui"] or OS.get_environment("MATCH") == "0":      # 其他測試量的是招式本身的傷害，剋不剋另外在 match 測。MATCH=0 可以把它關掉，比打巨熊差多少
		main.world.sandbox.match = false
	if "/" in rest:      # 1/3：全部武器分三份，這是第一份。一次跑完要好幾分鐘，分開跑才不會超過時限
		ws = range(int(rest.get_slice("/", 0)) - 1, TREES.size(), int(rest.get_slice("/", 1))).map(func(k): return TREES[k])
	match arg.get_slice(":", 0):
		"moves": _moves(ws)
		"solo": _moves(ws, true)
		"cut": _cut(ws)
		"rules": _rules()
		"cases": _cases()
		"grit": _case_grit()
		"tones": _case_tones()
		"blade": _case_blade()
		"dao": _case_dao()
		"ryohaku": _case_ryohaku()
		"staff": _case_staff()
		"relic": _case_relic()
		"sword": _case_sword()
		"spear": _case_spear()
		"dagger": _case_dagger()
		"one": _case_one()
		"sets": _case_sets()
		"gear": _case_gear()
		"taps": await _taps(rest)
		"drags": await _drags()
		"bow": _case_bow()
		"fist": _case_fist()
		"med": MedCases.run(self)
		"match": MatchCases.run(self)
		"wear": WearCases.run(self)
		"wearui": await _wear_ui()
		"medui": await _med_ui(rest)
		"matchui": await _match_ui(rest)
		"edge": _edge(ws, true)
		"fields": _fields(ws)
		"bear": _bear(ws)
		"shots": await _shots(rest.split(","), int(arg.get_slice(":", 2)) if arg.get_slice_count(":") > 2 else 10)
		"film": await _film(rest, int(arg.get_slice(":", 2)) if arg.get_slice_count(":") > 2 else 10)
		"flash": await _flash(ws)
		"pages":
			await _pages()
			await _taps()
			await _drags()
		"ui":
			if rest != "":
				await _ui_arm(rest)
			else:
				await _ui()
		"hold": _case_hold()
		"holdui": await _hold_ui()
	print("［試玩版］問題 %d 件　亂數檢查碼 %d" % [bad, randi() % 100000])      # 同一份程式每次跑、每台電腦跑，檢查碼都要一樣；不一樣就是有東西跟著時間或機器在變
	get_tree().quit(1 if bad > 0 else 0)

## 測試用固定的亂數種子，結果才會每次一樣。SEED=數字 可以換一組，用來找「剛好抽到才會過」的測試
func reseed() -> void:
	seed(int(OS.get_environment("SEED")) if OS.get_environment("SEED") != "" else 20261226)

func ok(c: bool, s: String) -> void:
	if not c:
		bad += 1
		print("✗ ", s)

func tick(n: int = 1) -> void:
	for i in n:
		main.world._hold = 0.0
		main.world._slow = 0.0
		main.world.step(1.0 / 30.0)

func grow() -> Growth:
	return main.player.profile.growth

func weapon_of(id: String) -> String:
	if OS.get_environment("WEAPON") != "":      # 三把武器共用的魔劍士招，指定用哪一把看
		return OS.get_environment("WEAPON")
	for w in TREES:
		if Arts.has_art(w, id) and (w == "greatsword" or not Arts.has_art("greatsword", id)):      # 共用的魔劍士招用雙手劍看
			return w
	return ""

## 直接加上被動的效果：引擎有、但是現在沒有哪一格在用的也要測
func fx(on: Array) -> void:
	for e in on:
		if not grow()._fx.has(e[0]):
			grow()._fx[e[0]] = {}
		grow()._fx[e[0]][e[1]] = grow()._fx[e[0]].get(e[1], 0.0) + e[2]

## 換上這把武器與這一招：lv 級，第 10 級時連進階一起；alt 是二選一選哪個，-1 是還沒開，2 是核心覺醒。被動、動作全部歸零，數字才看得出招式本身
func use(w: String, id: String, lv: int, alt: int = -1) -> void:
	var g := grow()
	g.free = true
	g.main = w
	var n := Arts.node(w, id)
	g.of(w).job = maxi(0, n.job)
	g.stage.clear()
	for k in Arts.W[w].order:
		var m := Arts.node(w, k)
		if m.kind in ["p", "b"]:
			g.stage[k] = 0
		elif m.kind == "e":
			g.stage[k] = int(alt == 2 and m.of == id)
		elif m.kind == "x":
			g.stage[k] = 5 if lv >= 10 else 0
		elif m.kind == "s":
			g.stage[k] = int(alt in [0, 1] and m.of == id)
			g.of(w).pick[k] = clampi(alt, 0, 1)
	g.stage[id] = lv
	g.of(w).off = "shield" if Arts.art(w, id).get("need", "") == "shield" else ("dagger" if w == "dagger" else "")
	g.touch()
	if n.kind == "c":
		g.set_core(id)
	else:
		g.put(0, id)

func go() -> void:
	main.world.go("dummy")
	for e in main.world.enemies:      # 靶子往前擺一點，近戰才打得到
		e.pos.y -= 1.7
		e.home = e.pos

## 出招。次元斬要按住再放開
func cast(id: String) -> void:
	if id == "k-throat":      # 只有藏著的時候能用
		main.player.buffs.hide = 5.0
	if id == "rift":
		main.input.ult = true
		tick(48)
		main.input.ult = false
	else:
		main.player.press(id)

## 按下去的下一格才真的出招
func send(id: String) -> void:
	cast(id)
	tick()

func idle() -> bool:
	return main.player.art == "" and not main.player.state in ["iai", "atk", "art"]

func clean(what: String) -> void:
	var p = main.player
	ok(not p._half and not p._flip and p.held == null and p._dash.is_empty(), "%s：動作沒有復原（%s）" % [what, p.state])

## 一招有哪幾種樣子要試：[等級, 二選一選哪個]
func forms(w: String, id: String) -> Array:
	var n := Arts.node(w, id)
	if not n.has("grid"):
		return [[1, -1], [10, -1]]
	var l := [1, 5, 10, 15].filter(func(k): return k <= n.top).map(func(k): return [k, -1])
	return l + ([[n.top, 0], [n.top, 1]] if Arts.art(w, id).has("split") else []) + ([[n.top, 2]] if Arts.art(w, id).has("wake") else [])

func _moves(ws: Array, solo: bool = false) -> void:
	var w = main.world
	var p = main.player
	for m in ws:
		for id in Arts.W[m].arts:
			var n := Arts.node(m, id)
			var line: String = "%-10s %-10s %s%s%s　" % [m, id, "通用" if n.job < 0 else "職%d" % (n.job + 1), ["", "選", "一", "二", "三"][n.stage], "核" if n.kind == "c" else ""] + n.name
			for q in forms(m, id):
				var lv: int = q[0]
				var what: String = "%d級" % lv + ["", "前", "後", "醒"][q[1] + 1]
				use(m, id, lv, q[1])
				ok(grow().fits(id), "%s 帶不了：%s" % [id, grow().misfit(id)])
				go()
				if solo:
					for e in w.enemies.slice(1):
						e.root().queue_free()
						w.enemies.erase(e)
				tick(6)
				var hp := 0.0
				var hits := 0
				var last := {}
				var each := {}      # 每隻各吃了多少：最多的那隻就是單體傷害
				for e in w.enemies:
					last[e] = e.hp
					each[e] = 0.0
				var secs := -1.0
				var began := false
				var struck := 0
				cast(id)
				for i in 480:
					tick()
					if p.art == id and p.cur.has("guard") and p.t > 0.12 and struck < 2 and i % 8 == 0:      # 架式要有人來打
						struck += 1
						p.inv = 0.0
						p.take_hit({"dmg": 20.0, "dir": (p.pos - w.enemies[0].pos).normalized(), "src": w.enemies[0], "heavy": false})
					for e in w.enemies:
						if e.hp < last[e]:
							hp += last[e] - e.hp
							each[e] = each.get(e, 0.0) + last[e] - e.hp
							hits += 1
						last[e] = e.hp
					began = began or not idle()
					if began and idle() and secs < 0.0:
						secs = i / 30.0 + (1.6 if id == "rift" else 0.0)
					if secs >= 0.0 and i / 30.0 > secs + (7.0 if hp <= 0.0 else 3.5):
						break
				ok(began, "%s 第%s：放不出來（%s）" % [id, what, p.blocked(id)])
				ok(secs >= 0.0, "%s 第%s：16 秒內沒有結束（%s、第 %d 個動作）" % [id, what, p.state, p._i])
				ok(hp > 0.0 or id in SOFT or [id, q[1]] in CALM or solo and [id, q[1]] in RING, "%s 第%s：沒有打到" % [id, what])
				clean("%s 第%s" % [id, what])
				line += "　│%s %5d 傷害 單體 %4d　%2d 下 %.1f 秒" % [what, hp, each.values().max(), hits, secs]
			print(line)
		if Arts.CAST.has(m):      # 副手鍵跟著手上的武器，前面測過了
			continue
		for o in ([""] if Weapons.DEFS[m].get("two_hand", false) else Arts.OFFS.keys()):      # 副手鍵
			use(m, Arts.moves(m, -1)[0], 1)
			grow().set_off(o)
			go()
			tick(6)
			var hp0 := 0.0
			for e in w.enemies:
				hp0 += e.hp
			p.press_off()
			tick(45)
			var hp1 := 0.0
			for e in w.enemies:
				hp1 += e.hp
			ok(hp1 < hp0, "副手 %s＋%s 沒有打到" % [m, o])
			ok(p.weapon_id() == m and p.state in ["idle", "run"], "副手 %s＋%s 沒有回到主武器（%s）" % [m, o, p.state])
			print("副手 %s＋%s　%d" % [m, o if o != "" else "沒拿", hp0 - hp1])
	var bank: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/audio/bank.json"))
	for n in Sfx.log:
		ok(n.begins_with("mood:") or bank.has(n), "播了沒有錄音的聲音：" + n)

## 每招放到一半被打、被中斷，都要能復原
func _cut(ws: Array) -> void:
	var w = main.world
	var p = main.player
	for m in ws:
		for id in Arts.W[m].arts:
			if id == "rift":
				continue
			var split: bool = Arts.art(m, id).has("split")
			var wake: bool = Arts.art(m, id).has("wake")
			for cut in [3, 9, 18, 40] + ([70, 100] if Arts.node(m, id).has("grid") else []):
				w.sandbox.god = true
				use(m, id, 15 if Arts.node(m, id).top == 15 else 10, cut / 9 % 2 if split else (2 if wake else -1))
				go()
				tick(4)
				p.press(id)
				tick(cut)
				p.inv = 0.0
				p.take_hit({"dmg": 5.0, "dir": Vector2.DOWN, "src": w.enemies[0], "heavy": true})
				if p.art == "":      # 真的被打斷了：劍上的光、頂著敵人走的力道都要跟著停
					tick()
					var f = w.fxs
					ok(not f.lunges.l.any(func(o): return o.on) and not f.wakes.l.any(func(o): return o.on) and not f.hurls.pools.any(func(o): return o.gone < 0.0) and f.rubble.carry.is_empty(), "%s 第 %d 格被打斷，招式的力道沒有停" % [id, cut])
				var n := 0
				while (p.art != "" or not p.state in ["idle", "run"]) and n < 480:
					tick()
					n += 1
				ok(n < 480, "%s 第 %d 格被打之後卡住（%s、%s）" % [id, cut, p.state, p.art])
				clean("%s 第 %d 格被打" % [id, cut])
		print("中斷 %s：%d 招" % [m, Arts.W[m].arts.size()])

func foe(kind: String, d: float) -> Variant:
	main.world.auto = false
	for e in main.world.enemies:
		e.root().queue_free()
	main.world.enemies.clear()
	main.world.ails.clear()
	var p = main.player
	return main.world.add_enemy(main.world.make_enemy(kind, p.pos + p.facing() * d, 0))

## 新版的職業頁（兩條路線）：剛選職業、熟練度 15 時的規則。回傳花了幾點
func _rule_paths(m: String) -> int:
	var g := grow()
	var j := g.job()
	var at := {}      # [排, 欄] -> id
	for k in Arts.page(m, j):
		at[[Arts.node(m, k, j).row, Arts.node(m, k, j).x]] = k
	var a: String = at[[0, 0]]
	var b: String = at[[1, 0]]
	ok(g.core() == "" and Growth.gifts(m, j) == [a, at[[0, 3]]], "%s 兩條路線的第一招都要送（%s）" % [m, Growth.gifts(m, j)])
	ok(g.why(b) == "熟練度 20 開放", "%s 第二排的門檻：%s" % [m, g.why(b)])
	g.of().lv = 20
	g.learn(a)
	ok(g.level(a) == 2 and g.why(b) == "「%s」要練到 3 級" % Arts.name_of(m, a), "%s 上一格 2 級時：%s" % [m, g.why(b)])
	g.learn(a)
	ok(g.why(b) == "", "%s 上一格 3 級還是不能點：%s" % [m, g.why(b)])
	g.of().lv = 15
	return 2

## 特殊角色的樹：沒有職業可以選、天生就會的一開始就在、沒得到之前換不過去，而且和手上那把武器的樹互不相干
func _rule_cast(m: String) -> void:
	var p = main.player
	var g := grow()
	var b := Arts.base(m)
	g.data.erase(m)
	g.pick(b)
	g.known.clear()
	p.profile.equip(m)
	ok(g.main == b, "還沒得到 %s 就換得過去" % m)
	g.teach("dao")
	g.teach(m)
	g.teach(m)
	ok(g.known == [m], "得到技能樹之後記成 %s" % [g.known])
	ok(not p.profile.bag.has(m), "技能樹變成背包裡的東西了")
	p.profile.equip(m)
	var first := Growth.first(m)
	var born: Array = [first] + Growth.gifts(m, 0)
	ok(g.main == m and p.weapon_id() == b and p.profile.carried() == [b], "換過去之後手上是 %s" % p.weapon_id())
	ok(g.job() == 0 and born.all(func(k): return g.level(k) == 1) and g.left() == 0 and g.spent() == 0, "%s 一開始該會 %s，不花點數（剩 %d）" % [m, born, g.left()])
	ok(g.core() in Arts.W[m].innate and g.slots().slice(0, 3) == born.slice(0, 3), "%s 一開始的格子 %s、核心 %s" % [m, g.slots(), g.core()])
	ok(g.why(g.core()) == "熟練度 30 開放" and g.why(born[1]) == "熟練度 15 開放", "天生會的招也要到那一排開放才能練（%s、%s）" % [g.why(g.core()), g.why(born[1])])
	g.choose(-1)
	g.choose(1)
	ok(g.job() == 0, "%s 換得了職業" % m)
	var other: int = g.of(b).xp + g.lv(b) * 1000
	g.gain(m, 6090)
	ok(g.lv() == 30 and g.of(b).xp + g.lv(b) * 1000 == other, "%s 的熟練度漲到 %d，或漲到別棵樹去了" % [m, g.lv()])
	g.plan(0)
	ok(g.core() == "rift" and g.level("rift") > 1, "%s 三十級走第一條路線，核心 %s 練到 %d" % [m, g.core(), g.level("rift")])
	g.wipe_page(true)
	ok(born.slice(1).all(func(k): return g.level(k) == 1) and g.spent_on_job() == 0, "%s 收回之後天生會的不見了" % m)
	g.plan(1)
	ok(g.core() == "y-sink" and g.level("rift") == 1, "%s 走另一條路線：核心 %s、次元斬 %d 級" % [m, g.core(), g.level("rift")])
	var h := Growth.new()
	h.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	ok(h.main == m and h.known == [m] and h.of(m) == g.of(m), "%s 存檔讀回來不一樣" % m)
	var d: Dictionary = JSON.parse_string(JSON.stringify(g.to_dict()))      # 存檔說拿著，卻沒有得到過
	d.known = ["dao", 5]
	h = Growth.new()
	h.from_dict(d)
	ok(h.main != m and h.known.is_empty(), "沒得到過的樹從存檔混進來了")
	g.set_off("shield")      # 次元斬要扶刀鞘
	g.set_core("rift")
	ok(p.blocked("rift").contains("刀鞘"), "拿著盾還能次元斬：%s" % p.blocked("rift"))
	g.set_off("")
	p.profile.equip(b)
	ok(g.main == b and p.core_id() != "rift", "換回刀，次元斬還在")
	ok(Arts.W[m].order.all(func(k): return not Arts.ORDER.any(func(w): return Arts.W[w].nodes.has(k))), "%s 和武器的樹有共用的格子" % m)

## 兩兩搭配的樹（法杖）：主屬性決定職業名稱、永遠在左邊；只換第二屬性時主屬性的點數不退；舊存檔的職業編號要換對
func _rule_pairs() -> void:
	var g := grow()
	for m in Arts.ORDER.filter(func(w): return Arts.W[w].has("seats")):
		var d: Dictionary = Arts.W[m]
		var n: int = Arts.job_count(m)
		ok(d.jobs.size() == n * (n - 1) and d.span == n - 1, "%s 有 %d 種搭配" % [m, d.jobs.size()])
		var seen := {}
		for j in d.jobs.size():
			var i: int = j / d.span
			seen["%s+%s" % [d.jobs[j].paths[0][0], Arts.second(m, j)]] = true
			ok(d.jobs[j].name == d.jobs[i * d.span].name and d.jobs[j].paths[0] == d.jobs[i * d.span].paths[0] and Arts.second(m, j) != d.jobs[j].paths[0][0], "%s 第 %d 種搭配的主屬性不對：%s" % [m, j, d.jobs[j].paths])
			for k in Arts.page(m, j):
				var q := Arts.node(m, k, j)
				ok(q.side == (0 if d.jobs[i * d.span].own in _tags_of(m, q) or q.job == j and Arts.node(m, k).job == i * d.span else 1) and q.side == q.x / 2, "%s 的 %s 排在 %d 欄、第 %d 條路線" % [m, k, q.x, q.side])
		ok(seen.size() == d.jobs.size(), "%s 的搭配有重複：%s" % [m, seen.keys()])
		g.free = false
		g.stage.clear()
		g.data[m] = Growth.fresh(m)
		g.pick(m)
		g.of().lv = 60
		g.choose(0)      # 主一、副二
		g.plan(0)
		var a: String = Arts.page(m, 0).filter(func(k): return Arts.node(m, k, 0).side == 0)[0]
		var b: String = Arts.page(m, 0).filter(func(k): return Arts.node(m, k, 0).side == 1)[0]
		g.learn(b, 2)
		var was: int = g.level(a)
		var paid: int = g.paid(0)
		var back: int = g.spent_on_job(1)
		var left: int = g.left()
		ok(was > 1 and back == g.paid(1), "只換第二屬性該退 %d 點，算出來是 %d" % [g.paid(1), back])
		g.choose(1)
		ok(g.level(a) == was and g.paid(0) == paid and g.level(b) == 0 and g.left() == left + back, "只換第二屬性之後：主屬性 %d → %d 點、剩 %d" % [paid, g.paid(0), g.left()])
		g.choose(d.span)      # 主副對調：兩種都還在，只是左右換邊
		g.choose(0)
		var both: int = g.spent()
		g.choose(d.span)
		ok(g.spent() == both and Arts.node(m, a, g.job()).side == 1 and g.title() == d.jobs[d.span].name, "主副對調不該退點數（%d → %d）" % [both, g.spent()])
		for q in d.was.size():      # 改版前存的
			var o: Dictionary = JSON.parse_string(JSON.stringify(g.to_dict()))
			o.data[m].erase("rev")
			o.data[m].job = q
			var h := Growth.new()
			h.from_dict(o)
			ok(h.of(m).job == d.was[q] and h.of(m).lv == 60 and h.left(m) >= 0, "舊存檔的職業 %d 換成了 %d、剩 %d 點" % [q, h.of(m).job, h.left(m)])
			var h2 := Growth.new()
			h2.from_dict(JSON.parse_string(JSON.stringify(h.to_dict())))
			ok(h2.of(m) == h.of(m), "轉換過的存檔再讀一次又變了")
	g.free = true

func _tags_of(m: String, n: Dictionary) -> Array:
	return Arts.art(m, n.id).get("tag", []) if n.kind in ["a", "c"] else []

## 新版的點數：兩條路線、覺醒、二選一、一鍵配點、存檔
func _rule_plan() -> void:
	var g := grow()
	var icons: Array = preload("res://src/ui/icon_ids.gd").IDS
	var bank: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/audio/bank.json"))
	var rx := RegEx.create_from_string("(?:Sfx\\.(?:play|at)\\(|\"sfx\", \\[)\"([a-z_0-9]+)\"")
	var heard := 0
	for d in ["res://src/data/arts", "res://src/combat", "res://src/actors"]:
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd"):
				for s in rx.search_all(FileAccess.get_file_as_string(d + "/" + f)):
					heard += 1
					ok(bank.has(s.get_string(1)), "%s 用了沒有的聲音 %s" % [f, s.get_string(1)])
	ok(heard > 300, "只查到 %d 個聲音" % heard)
	for m in TREES:
		for k in Arts.W[m].order:
			ok(Arts.icon_of(m, k) in icons, "%s 的 %s 缺圖示 %s" % [m, k, Arts.icon_of(m, k)])
			var n := Arts.node(m, k)
			if n.has("grid") and n.kind in ["a", "c"]:      # 每 5 級都要有看得到的變化，說明也要寫
				for i in range(2, n.top / 5 + 2):
					ok(Arts.art(m, k).has("t%d" % i), "%s 第 %d 級沒寫多了什麼" % [k, (i - 1) * 5])
				if n.top < 15:
					ok(not JSON.stringify(Arts.art(m, k)).contains("\"x4\""), "%s 最高 %d 級，卻寫了第 15 級的效果" % [k, n.top])
		for j in Arts.W[m].jobs.size():
			if not Arts.is_grid(m, j):
				continue
			var all := Arts.page(m, -1) + Arts.page(m, j)
			var full := [0, 0, 0]      # 通用頁、兩條路線
			for k in all:
				var n := Arts.node(m, k, j)
				full[n.side + 1] += n.top
				for q in n.pre:
					ok(Arts.node(m, q, j).gate <= n.gate and (Arts.node(m, q, j).x == n.x or n.kind == "c" and Arts.node(m, q, j).side == n.side), "%s 的前置 %s 不在同一欄或更晚才開" % [k, q])
				ok(n.pre.size() == (2 if n.kind == "c" else int(n.row > 0)), "%s 有 %d 個前置" % [k, n.pre.size()])
			ok(full == [84, 100, 100], "%s 每一頁點滿要的點數 %s，和文件寫的 84、100、100 不同" % [m, full])
			ok(2 * (Arts.ESSENCE + 1) > Arts.MAX_LV - 1, "%s 滿級拿得到兩個覺醒" % m)
			# 變化與覺醒寫了什麼，招式裡就要真的有
			for k in Arts.page(m, j):
				var n := Arts.node(m, k, j)
				var raw := JSON.stringify(Arts.art(m, n.of)) if n.kind in ["s", "e"] else ""
				for q in ({"s": [["xa", "a"], ["xb", "b"]], "e": [["xx", "x"]]}.get(n.kind, [])):
					ok(raw.contains("\"%s\":" % q[0]) or raw.contains("\"%s\"" % q[1]), "%s 的「%s」沒有寫任何變化" % [n.of, q[1]])
			g.pick(m)
			for side in 2:
				var top: String = all.filter(func(k): return Arts.node(m, k, j).kind == "e" and Arts.node(m, k, j).side == side)[0]
				var other: String = all.filter(func(k): return Arts.node(m, k, j).kind == "e" and Arts.node(m, k, j).side != side)[0]
				for lv in [15, 20, 30, 45, 70, 90, 120, 150]:
					g.data[m] = Growth.fresh(m)
					g.of().lv = lv
					g.choose(j)
					g.plan(side)
					ok(g.left() >= 0 and g.spent() == g.points() - g.left(), "%s %d 級一鍵配點後剩 %d" % [m, lv, g.left()])
					ok(g.left() == 0 or not all.any(func(k): return g.why(k) == "" and Arts.node(m, k, j).side != 1 - side), "%s %d 級一鍵配點剩 %d 點沒點完" % [m, lv, g.left()])
					ok(not g.slots().slice(0, mini(4, 2 + int(lv >= 20))).has("") and (lv < 30 or g.core() != ""), "%s %d 級一鍵配點後的格子 %s、核心 %s" % [m, lv, g.slots(), g.core()])
					ok(lv < 30 or g.node(g.core()).side == side, "%s 一鍵配點帶錯核心 %s" % [m, g.core()])
					ok((g.level(top) == 1) == (lv >= 120), "%s %d 級一鍵配點：覺醒 %d 級（這條投了 %d 點）" % [m, lv, g.level(top), g.paid(side)])
				ok(g.level(other) == 0 and g.why(other) != "", "%s 滿級還能再點另一個覺醒" % m)
				# 剩下的點數全部改投另一邊，也不夠
				g.wipe_page(false)
				var moved := true
				while moved:
					moved = false
					for k in Arts.page(m, j):
						if g.why(k) == "" and Arts.node(m, k, j).side != side:
							g.learn(k)
							moved = true
				ok(g.level(other) == 0 and g.level(top) == 1, "%s 把通用頁的點數改投另一邊，兩個覺醒都拿到了（%d、%d）" % [m, g.paid(0), g.paid(1)])
				# 存檔讀回來要一樣，二選一選哪個也要記得
				for k in all:
					if Arts.node(m, k, j).kind == "s":
						g.choose_alt(k, 1)
				var h := Growth.new()
				h.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
				ok(h.of(m) == g.of(m), "%s 存檔讀回來不一樣：%s／%s" % [m, h.of(m), g.of(m)])
			# 二選一：原本那一招要 10 級，選哪個隨時可以換，不用再花點數
			for k in all.filter(func(q): return Arts.node(m, q, j).kind == "s"):
				var n := Arts.node(m, k, j)
				g.data[m] = Growth.fresh(m)
				g.of().lv = 150
				g.choose(j)
				for i in 8:      # 把這條路線走通（核心要左右兩欄），只有原本那一招停在 9 級
					for q in Arts.page(m, j):
						if Arts.node(m, q, j).side == n.side and Arts.node(m, q, j).row < n.row:
							g.learn(q, (9 if q == n.of else (10 if Arts.art(m, q).has("split") else 3)) - g.level(q))
				ok(g.why(k) == "「%s」要練到 10 級" % Arts.name_of(m, n.of), "%s 的門檻：%s" % [k, g.why(k)])
				ok(g.extra(n.of) == 0, "%s 還沒開就有變化" % k)
				g.learn(n.of)
				g.learn(k)
				var spent := g.spent()
				ok(g.level(k) == 1 and g.extra(n.of) == 1, "%s 學了沒有作用（%s）" % [k, g.why(k)])
				g.choose_alt(k, 1)
				ok(g.extra(n.of) == 2 and g.spent() == spent, "%s 換另一種還要花點數" % k)
				g.choose_alt(k, -1)
				var back := Growth.new()
				back.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
				ok(g.extra(n.of) == 0 and g.level(k) == 1 and back.of(m).pick == g.of().pick, "%s 切不回原本的打法" % k)
	# 改版前的存檔：每一格都點滿也讀得進來，等級夾到新的上限，條件不合的退掉
	var old := {"g-chase": 5, "g-quakex": 5, "g-whirlx": 5, "m-apex": 1, "m-keen": 5, "g-sweep": 10, "g-grip": 10, "g-up": 10, "g-guard": 10, "g-step": 10, "m-flow": 10, "m-edge": 10, "m-half": 10, "m-dance": 10, "g-full": 10, "m-claw": 10, "g-halfx": 5, "g-wheel": 10, "g-tide": 10, "m-leap": 10, "g-clawx": 5, "g-eclipse": 10, "m-moon": 10, "zzz": 3}
	for lv in [15, 40, 90, 150]:
		var h := Growth.new()
		h.from_dict(JSON.parse_string(JSON.stringify({"main": "greatsword", "data": {"greatsword": {"lv": lv, "xp": 0, "job": 2, "got": old, "slots": ["m-half", "m-claw", "g-wheel", "m-edge"], "core": "m-dance", "off": ""}}})))
		ok(h.spent() <= h.points() and h.job() == 2 and h.lv() == lv, "%d 級的舊存檔讀進來花了 %d 點" % [lv, h.spent()])
		for k in h.of().got:
			ok(h.level(k) <= h.top(k) and (h.lack(k) == "" or h._given("greatsword", k) == 1) and Arts.node("greatsword", k).gate <= lv, "%d 級的舊存檔留著不合條件的 %s" % [lv, k])
		ok(h.slots()[0] == "m-half", "%d 級的舊存檔格子 %s" % [lv, h.slots()])

## 異常狀態的名字不能拿去當別的開關用（擲盾的 pin 撞過一次）：招式裡只要出現這些欄位，就一定是數字。dry 與 thin 本來就是開關
func _rule_names(m: String, id: String, x) -> void:
	if x is Dictionary:
		for k in x:
			ok(k in ["dry", "thin"] or not (NetRoom.AIL.has(k) and x[k] is bool), "%s %s 的 %s 和異常狀態撞名" % [m, id, k])
			_rule_names(m, id, x[k])
	elif x is Array:
		for v in x:
			_rule_names(m, id, v)

func _rules() -> void:
	var g := grow()
	var p = main.player
	var w = main.world
	# ---- 熟練度與職業 ----
	g.free = false
	g.stage.clear()
	for m in TREES:
		for id in Arts.W[m].arts:
			_rule_names(m, id, Arts.art(m, id))
	for m in Arts.CAST:
		_rule_cast(m)
	for m in Arts.ORDER:
		g.data[m] = Growth.fresh(m)
		g.pick(m)
		var first := Growth.first(m)
		ok(g.level(first) == 1 and g.slots()[0] == first and g.left() == 0, "%s 一開始要會一招、沒有點數" % m)
		ok(g.why(Arts.page(m, 0)[0]) == "先選這個職業", "%s 沒選職業就能點職業頁" % m)
		g.choose(1)
		ok(g.job() == -1, "%s 熟練度 1 就能選職業" % m)
		var xp := 0
		while g.lv() < 15:
			xp += 10
			g.gain(m, 10)
		ok(xp >= 1680 and xp < 1700, "%s 到 15 級用了 %d 經驗" % [m, xp])
		ok(g.left() == 14, "%s 15 級該有 14 點，實際 %d" % [m, g.left()])
		var cost := 0      # 在最後一個職業花了幾點
		for j in [8, 0, 8] if Arts.W[m].has("seats") else range(Arts.W[m].jobs.size()):      # 法杖挑兩種屬性完全不同的來換
			var gift := Growth.gift(m, j)
			g.set_off("shield" if Arts.art(m, gift).get("need", "") == "shield" else "")
			g.choose(j)
			ok(g.job() == j and Growth.gifts(m, j).all(func(k): return g.level(k) == 1) and g.left() == 14, "%s 選職業 %d 後不對（%d、剩 %d）" % [m, j, g.job(), g.left()])
			ok(g.title() == Arts.W[m].jobs[j].name, "%s 職業名稱不對：%s" % [m, g.title()])
			if Arts.is_grid(m, j):
				cost = _rule_paths(m)
				continue
			cost = 4
			ok(g.core() == gift, "%s 選職業 %d 後的核心是 %s" % [m, j, g.core()])
			var a: String = Arts.page(m, j)[1]
			ok(g.why(a) != "", "%s 沒學前置就能點 %s" % [m, a])
			g.learn(Arts.page(m, j)[0])
			ok(g.why(a) == "", "%s 學了前置還是不能點 %s：%s" % [m, a, g.why(a)])
			g.learn(a, 3)
			ok(g.level(a) == 3 and g.left() == 10 and g.slots().has(a), "%s 點三級後不對（%d 級、剩 %d）" % [m, g.level(a), g.left()])
			ok(g.why(Arts.page(m, j)[4]) == "熟練度 30 開放", "%s 一轉的門檻：%s" % [m, g.why(Arts.page(m, j)[4])])
		ok(g.spent_on_job() == cost, "%s 換職業會退 %d 點" % [m, g.spent_on_job()])
		var more: String = Arts.page(m, -1).filter(func(k): return k != first and g.why(k) == "")[0]
		g.learn(more, 2)
		g.choose(0)
		# 只有一個職業的（戰錘）沒有別的可以換，再選一次同一個，點數一點都不能動
		ok(g.left() == (12 if Arts.W[m].jobs.size() > 1 else 12 - cost) and g.level(more) == 2 and g.of().lv == 15, "%s 換職業要只退職業頁、熟練度不變（剩 %d）" % [m, g.left()])
		# 照順序一直點到沒點：150 級也點不滿
		g.of().lv = Arts.MAX_LV
		var every := Arts.page(m, -1) + Arts.page(m, 0)
		for l in [every.filter(func(k): return Arts.is_grid(m, 0) and Arts.node(m, k, 0).side == 0), every]:      # 新版的核心要專心走一條路線才拿得到
			var moved := true
			while moved:
				moved = false
				for k in l:
					if g.why(k) == "":
						g.learn(k)
						moved = true
		var full := 0
		for k in Arts.page(m, -1) + Arts.page(m, 0):
			full += Arts.node(m, k).top
		ok(g.left() == 0 and g.spent() == 149, "%s 150 級花了 %d、剩 %d" % [m, g.spent(), g.left()])
		ok(full == (84 if Arts.is_grid(m, -1) else 70) + (200 if Arts.is_grid(m, 0) else 120), "%s 通用頁加第一個職業全部點滿要 %d 點，和文件寫的不同" % [m, full])
		ok(g.core() != "" and not g.slots().has(""), "%s 點完之後格子還有空的" % m)
		# 存檔再讀回來要一樣
		var h := Growth.new()
		h.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
		ok(h.of(m) == g.of(m) and h.main == m, "%s 存檔讀回來不一樣：%s／%s" % [m, h.of(m), g.of(m)])
		g.wipe_page(true)
		ok(g.spent_on_job() == 0 and g.level(Growth.gift(m, 0)) == 1, "%s 收回職業頁不對" % m)
		g.wipe_page(false)
		ok(g.spent() == 0 and g.level(first) == 1, "%s 收回通用頁後還花著 %d 點" % [m, g.spent()])
	_rule_plan()
	_rule_pairs()
	print("一把武器和一個職業全部點滿要 188 點（新版 284 點），150 級有 149 點")
	# 前置收掉時，靠它的也要一起退；壞掉的存檔不能讓人卡住
	var broke := Growth.new()
	broke.from_dict({"main": "dao", "data": {"dao": {"lv": 3, "xp": 0, "job": 2, "got": {"iai": 10, "nothing": 3}, "slots": ["iai", "zzz", "", ""], "core": "zzz", "off": "gun"}, "musket": {"lv": 9}}})
	ok(broke.spent("dao") <= broke.points("dao") and broke.off() == "" and not broke.data.has("musket") and not broke.slots().has("zzz"), "壞掉的存檔沒有修好")
	# ---- 副手 ----
	g.free = true
	g.pick("dao")
	g.set_off("shield")
	ok(g.misfit("iai") != "" and not g.fits("iai"), "拿盾還能用拔刀招")
	g.set_off("")
	g.put(0, "iai")
	ok(g.slots()[0] == "iai", "收起盾之後放不回拔刀招")
	g.pick("greatsword")
	g.set_off("shield")
	ok(g.off() == "", "雙手劍拿得了盾")
	g.pick("sword")
	var need: Array = Arts.W.sword.arts.keys().filter(func(k): return Arts.art("sword", k).get("need", "") == "shield")
	g.choose(Arts.node("sword", need[0]).job)
	g.set_off("")
	ok(g.misfit(need[0]) == "要在副手拿盾", "沒拿盾也能用盾招")
	# ---- 異常狀態 ----
	w.sandbox.god = false
	use("sword", Growth.first("sword"), 1)
	w.go("dummy")
	var ctx := {"pw": 1.0, "tags": ["light"], "core": false, "soak": 0.0, "crit": 0.0, "hid": false}
	var e = foe("boar", 2.0)
	tick(2)
	p.hurt(e, {"dmg": 5.0, "lift": 6.0, "heavy": true}, p.dir, ctx)
	var top := 0.0
	for i in 40:
		tick()
		top = maxf(top, e.hover)
	ok(top > 0.8, "沒有把野豬打上半空（%.2f）" % top)
	tick(60)
	ok(e.hover == 0.0, "野豬沒有落地")
	e = foe("boar", 8.0)
	var from: Vector2 = e.pos
	p.hurt(e, {"dmg": 1.0, "root": 3.0}, Vector2.ZERO, ctx)
	tick(60)
	ok(e.pos.distance_to(from) < 0.05, "定身的敵人還在動 %.2f" % e.pos.distance_to(from))
	for q in [["boar", 3.0], ["wolf", 1.0]]:
		e = foe(q[0], 6.0)
		p.hurt(e, {"dmg": 5.0, "stun": q[1], "blunt": true, "heavy": true}, Vector2.DOWN, ctx)
		var n := 0
		while e.stun_state() and n < 300:
			tick()
			n += 1
		ok(absf(n / 30.0 - q[1]) < 0.2, "%s 該暈 %.1f 秒，實際 %.2f" % [q[0], q[1], n / 30.0])
	for q in ["burn", "bleed"]:
		e = foe("boar", 12.0)
		var hp1: float = e.hp
		p.hurt(e, {"dmg": 1.0, q: 3.0}, Vector2.DOWN, ctx)
		tick(120)
		ok(hp1 - e.hp > 10.0, "%s 三秒只扣了 %.1f" % [q, hp1 - e.hp])
	e = foe("boar", 6.0)
	var dealt := []
	for q in [{}, {"crack": 5.0}, {"mark": 5.0}]:
		w.ails.clear()
		if not q.is_empty():
			p.hurt(e, q.merged({"dmg": 0.0}), Vector2.DOWN, ctx)
		var hp2: float = e.hp
		p.hurt(e, {"dmg": 20.0, "skull": 1.0, "back": 1.0}, Vector2.DOWN, ctx)
		dealt.append(hp2 - e.hp)
	ok(dealt[1] > dealt[0] and dealt[2] > dealt[0], "破甲或標記沒有讓傷害變高：%s" % [dealt])
	# 強體：挨打不中斷、傷害減半
	w.go("dummy")
	tick(3)
	e = foe("boar", 5.0)
	p.buff("hard", 5.0)
	p.inv = 0.0
	var hp: float = p.hp
	ok(p.take_hit({"dmg": 20.0, "dir": Vector2.UP, "src": e, "heavy": false}) == "hit" and p.state != "hurt" and absf(hp - p.hp - 10.0) < 0.1, "強體沒作用（%s，少 %.1f）" % [p.state, hp - p.hp])
	# 冷卻、魔力、核心量表
	w.sandbox.core = false
	for id in Arts.moves("greatsword", -1).slice(0, 1):
		use("greatsword", id, 1)
		go()
		tick(3)
		p.press(id)
		tick(8)
		ok(p.blocked(id) == "冷卻中", "%s 放完沒有冷卻" % id)
	for id in Arts.ORDER:
		var c: String = Arts.moves(id, 0).filter(func(m): return Arts.node(id, m).kind == "c")[0]
		var old: bool = not Arts.art(id, c).has("t2")      # 舊版的頁面，第 5 級核心 85% 就能放；新版第 5 級另外有變化，一律要集滿
		use(id, c, 1)
		go()
		p.ult = 60.0
		ok(p.blocked(c) == "核心還沒集滿", "%s 的核心 60%% 就能放" % c)
		p.ult = 86.0
		ok(p.blocked(c) == "核心還沒集滿", "%s 第 1 級 86%% 就能放" % c)
		use(id, c, 5)
		p.ult = 86.0
		ok(p.blocked(c) == ("" if old else "核心還沒集滿"), "%s 第 5 級 86%%：%s" % [c, p.blocked(c)])
		p.ult = 100.0
		ok(p.blocked(c) == "", "%s 集滿了還不能放：%s" % [c, p.blocked(c)])
	w.sandbox.core = true
	# 倒下會重來
	w.sandbox.god = false
	w.go("boar")
	p.inv = 0.0
	p.hp = 1.0
	p.take_hit({"dmg": 50.0, "dir": Vector2.DOWN, "src": w.enemies[0], "heavy": true})
	ok(p.state == "dead", "沒有倒下")
	tick(80)
	ok(p.alive() and p.hp > 50.0, "倒下後沒有重來")

# ---------- 以前出過的毛病 ----------
## 聲音：對照表裡的名稱網頁版和 App 都要有；魔物倒下是自己的叫聲加倒地，不是水晶碎開；每種屬性的咒聽起來不一樣
func _case_tones() -> void:
	var w = main.world
	var p = main.player
	var app: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/audio/bank.json"))
	var web := FileAccess.get_file_as_string("res://tools/web/sfx.js")
	for n in Tones.SWING.values() + Tones.SHOT.values().map(func(q): return q[0]) + Tones.EL.values().reduce(func(a, q): return a + q.values(), []):
		ok(app.has(n) and web.contains("\"%s\":" % n), "聲音 %s 沒有錄音" % n)
	var rang := func(before: Dictionary) -> Dictionary:      # 從那時候之後響過什麼
		var out := {}
		for n in Sfx.log:
			if Sfx.log[n] > before.get(n, 0):
				out[n] = Sfx.log[n] - before.get(n, 0)
		return out
	for kind in Enemy.FALL:
		ok(app.has(Enemy.FALL[kind][0]) and web.contains("\"%s\":" % Enemy.FALL[kind][0]), "%s 倒下的聲音沒有錄音" % kind)
		use("dao", Arts.moves("dao", -1)[0], 1)
		w.go(kind)
		tick(4)
		var e = w.enemies[0]
		p.pos = e.pos + Vector2(0, -2.0)
		for q in w.enemies.slice(1):
			q.root().queue_free()
			w.enemies.erase(q)
		Sfx.ear(e.at(), Vector3.RIGHT)
		var before := Sfx.log.duplicate()
		e.apply_hit(99999, {"dir": Vector2(0, 1), "src": p, "dmg": 1})
		var l: Dictionary = rang.call(before)
		ok(l.get("die_" + kind, 0) == 1 and not l.has("shatter"), "%s 倒下的聲音不對：%s" % [kind, l])
		ok(["yelp", "squeal", "squeak", "growl"].all(func(n): return not l.has(n)), "%s 倒下時還疊了哀叫：%s" % [kind, l])
		tick(50)
		ok(rang.call(before).get("slam", 0) == 1, "%s 倒下沒有著地聲：%s" % [kind, rang.call(before)])
	var heard := {}
	for q in [["w-fire", "fire_"], ["w-strike", "thunder"], ["w-lance", "water_"], ["w-ice", "ice_"], ["w-wind", "wind_"], ["w-spikes", "rock_"]]:
		use("staff", q[0], 10)
		go()
		tick(4)
		var before := Sfx.log.duplicate()
		Sfx.ear(p.ground(), Vector3.RIGHT)
		cast(q[0])
		tick(300)
		var l: Dictionary = rang.call(before)
		ok(l.keys().any(func(n): return n.begins_with(q[1])) and not l.has("gun") and not l.has("crash"), "%s 沒有用自己屬性的聲音：%s" % [q[0], l])
		heard[q[0]] = l.keys().filter(func(n): return Tones.EL.values().any(func(k): return n in k.values()))
	for a in heard:
		for b in heard:
			ok(a >= b or heard[a] != heard[b], "%s 和 %s 聽起來一樣" % [a, b])
	# 刀的風招要聽得到刀鋒：每一招的刀聲至少響一次，而且不比風聲少。風聲低沉，蓋過刀聲就只剩敵人被砍中的聲音
	var keen := 0
	for id in Arts.W.dao.arts:
		if not ("wind" in Arts.art("dao", id).get("tag", []) and Arts.node("dao", id).get("kind", "") in ["a", "c"]):
			continue
		keen += 1
		use("dao", id, 10)
		go()
		tick(4)
		Sfx.ear(p.ground(), Vector3.RIGHT)
		var before := Sfx.log.duplicate()
		cast(id)
		tick(300)
		var l: Dictionary = rang.call(before)
		var edge: int = ["swing", "iai_go", "iai_charge"].reduce(func(a, n): return a + l.get(n, 0), 0)
		var air: int = ["gust", "gale", "wind_cut", "burst_wind"].reduce(func(a, n): return a + l.get(n, 0), 0)
		ok(Tones.keen(p) and edge >= 1 and edge >= air, "%s 的刀聲被風聲蓋過：%s" % [id, l])
		if id == "d-string":      # 揮刀那一下之外，每一道刀氣飛出去也要有自己的刀聲
			ok(l.get("swing", 0) >= 1 + l.get("wind_cut", 0), "風弦的刀氣飛出去時沒有刀聲：%s" % l)
	ok(keen >= 10, "刀的風招只找到 %d 招" % keen)

func _cases() -> void:
	main.world.sandbox.even = true
	_case_grit()
	_case_tones()
	main.world.sandbox.god = true
	_case_grab()
	_case_tired()
	_case_rift()
	_case_field()
	_case_saves()
	_case_swap()
	_case_words()
	_case_things()
	_case_basics()
	_case_tint()
	_case_moon()
	_case_blade()
	_case_dao()
	_case_ryohaku()
	_case_staff()
	_case_relic()
	_case_sword()
	_case_spear()
	_case_dagger()
	_case_one()
	_case_sets()
	_case_gear()
	_case_bow()
	_case_fist()
	_case_half()
	_case_claw()
	_case_wheel()
	_case_leap()
	_case_borrow()
	_case_lunge()
	_case_traps()
	MedCases.run(self)
	MatchCases.run(self)
	WearCases.run(self)
	_edge(["dao", "sword", "greatsword", "dagger"])

## 硬直三級：打斷比得上抵抗就打斷，抵抗三級什麼都打不斷，撐住照樣扣血
func _case_grit() -> void:
	var p = main.player
	var w = main.world
	w.sandbox.god = false
	for q in [[1, 1, true], [2, 1, true], [3, 1, true], [1, 2, false], [2, 2, true], [3, 2, true], [1, 3, false], [2, 3, false], [3, 3, false]]:
		ok(Grit.breaks(q[0], q[1]) == q[2], "打斷 %d 對抵抗 %d 應該是 %s" % q)

	# 每一種敵人的每一招是幾級
	for q in [["wolf", "bite", 0.4, 1], ["wolf", "leap", 0.3, 2], ["bat", "dive", 0.3, 1], ["boar", "gore", 0.5, 1], ["boar", "charge", 0.5, 3], ["bear", "swipe", 0.65, 1], ["bear", "slam", 1.0, 3], ["bear", "charge", 0.5, 3]]:
		var e = foe(q[0], 6.0)
		e.state = q[1]
		e.t = q[2]
		var b: Array = e.blow()
		ok(b.size() == 6 and b[3] is int and b[3] == q[3], "%s 的 %s 打斷等級不對：%s" % [q[0], q[1], b])

	# 我們挨打。回傳 [狀態, 還在不在出招, 扣了多少血]
	var hit := func(lv: int) -> Array:
		p.hp = p.profile.max_hp()
		p.inv = 0.0
		p.take_hit({"dmg": 10.0, "dir": -p.facing(), "lv": lv, "src": w.enemies[0], "kind": "bite"})
		return [p.state, p.art, p.profile.max_hp() - p.hp]
	var fresh := func(id: String, m: String) -> void:
		use(m, id, 5)
		foe("boar", 3.0)
		w.enemies[0].max_hp = 99999.0
		w.enemies[0].hp = 99999.0
		p.buffs.clear()
		go()
		tick(3)
	for m in TREES:
		fresh.call(Growth.first(m), m)
		ok(p.resist() == 1, "%s 站著的抵抗應該是一級，實際 %d" % [m, p.resist()])
		for lv in [1, 2, 3]:
			go()
			tick(2)
			var r: Array = hit.call(lv)
			ok(r[0] == ("down" if lv == 3 else "hurt") and r[2] > 0.0, "%s 站著挨 %d 級：%s" % [m, lv, r])
			var n := 0
			while p.state in ["hurt", "down"] and n < 90:
				tick()
				n += 1
			ok(absf(n / 30.0 - Grit.HURT[lv]) < 0.08, "%s 挨 %d 級停了 %.2f 秒" % [m, lv, n / 30.0])
	# 每一招出手途中：抵抗要跟說明頁寫的一樣；一級打不斷二級，三級打得斷二級，什麼都打不斷三級
	var held := {1: 0, 2: 0, 3: 0}
	var tried := {2: 0, 3: 0}
	for m in TREES:
		for id in Arts.W[m].arts:
			var kind: String = Arts.node(m, id).get("kind", "")
			if kind != "a" and kind != "c":
				continue
			fresh.call(id, m)
			if id == "rift":      # 次元斬是按住蓄力，不走一般招式的流程
				main.input.ult = true
				tick(6)
				ok(p.state == "iai" and p.resist() == 1 and Arts.hold(m, id) == 1, "次元斬蓄力時的抵抗：%s、%d" % [p.state, p.resist()])
				ok(hit.call(1)[0] == "hurt", "次元斬蓄力時該被打斷：%s" % p.state)
				main.input.ult = false
				held[1] += 1
				continue
			cast(id)
			for k in 8:
				if p.art == "":
					tick()
			var top := 0
			for k in 240:
				if p.art != id:
					break
				top = maxi(top, p.resist() if p.buffs.is_empty() else 0)
				if top == Arts.hold(m, id) and top > 1 and not p.cur.has("guard"):
					break
				tick()
			var want: int = Arts.hold(m, id)
			var later: bool = Arts.art(m, id).seq[0].has("guard") or Arts.art(m, id).tag.has("grab")      # 要先擋到、抓到才有後半段
			ok(top == want or later and want == 2, "%s %s 的抵抗最高 %d，說明頁寫 %d" % [m, id, top, want])
			held[want] += 1
			if want == 1 or p.art != id or p.resist() != want:
				continue
			tried[want] += 1
			for lv in [1, 2, 3]:
				if p.art != id:
					break
				var keep: bool = want == 3 or lv < want
				var r: Array = hit.call(lv)
				ok((r[1] == id and r[0] != "hurt" and r[0] != "down") == keep and r[2] > 0.0, "%s %s（抵抗 %d）挨 %d 級：%s" % [m, id, want, lv, r])
	for m in ["dao", "dagger", "bow"]:
		for id in Arts.W[m].arts:
			ok(Arts.hold(m, id) == (3 if Arts.node(m, id).get("kind", "") == "c" else 1), "%s %s 不該有抵抗：刀、短劍、弓靠躲不靠撐" % [m, id])

	# 增益：戰吼三級、耐力不回；岩鎧二級
	fresh.call("g-half" if Arts.has_art("greatsword", "g-half") else Growth.first("greatsword"), "greatsword")
	for q in [["cry", 3], ["rock", 2], ["iron", 2], ["hard", 2]]:
		p.buffs.clear()
		p.buffs[q[0]] = 9.0
		ok(p.resist() == q[1], "%s 的抵抗應該是 %d，實際 %d" % [q[0], q[1], p.resist()])
	for q in [["cry", false], ["rock", true]]:
		go()
		p.buffs.clear()
		p.buffs[q[0]] = 9.0
		p.st = 10.0
		p.st_t = 0.0
		tick(30)
		ok((p.st > 10.5) == q[1], "%s 期間耐力 %s 回來" % [q[0], "應該會" if q[1] else "不該"])
	p.buffs.clear()

	# 會倒的還是會倒：撐得住動作，撐不住生命
	go()
	p.buffs["cry"] = 9.0
	p.hp = 5.0
	p.inv = 0.0
	p.take_hit({"dmg": 30.0, "dir": -p.facing(), "lv": 1, "src": w.enemies[0], "kind": "bite"})
	ok(p.state == "dead", "抵抗三級不是無敵，生命歸零要倒下：%s" % p.state)
	p.buffs.clear()
	p.revive(1.0)
	tick(40)

	# 打敵人：普攻一級、重擊與招式二級、核心三級
	for q in [["light", {"tags": ["light"], "core": false, "id": ""}, {}, 1], ["重擊", {"tags": ["heavy"], "core": false, "id": ""}, {"heavy": true}, 2], ["招式", {"tags": [], "core": false, "id": "g-sweep"}, {}, 2], ["核心", {"tags": [], "core": true, "id": "g-whirl"}, {}, 3], ["招式自己寫的", {"tags": [], "core": false, "id": "x"}, {"lv": 1}, 1]]:
		var c: Dictionary = {"pw": 1.0, "soak": 0.0, "crit": 0.0, "hid": false}.merged(q[1])
		var i: Dictionary = p._reckon(w.enemies[0], {"dmg": 1.0}.merged(q[2]), Vector2(0, 1), c)
		ok(Grit.of(i) == q[3], "%s 應該打斷 %d 級，實際 %d" % [q[0], q[3], Grit.of(i)])
	ok(Grit.of(p._reckon(w.enemies[0], {"dmg": 1.0}, Vector2(0, 1), {"pw": 1.0, "soak": 0.0, "crit": 0.0, "hid": false, "tags": [], "core": false, "id": "g-sweep"}, false, true)) == 1, "連續的小傷害應該是一級")

	# 敵人撐不撐得住：[哪一種, 狀態, 第幾秒, 打斷幾級, 會不會被打斷]
	for q in [["wolf", "circle", 0.2, 1, true], ["wolf", "leap", 0.2, 1, false], ["wolf", "leap", 0.2, 2, true], ["bat", "dive", 0.05, 1, true],
			["boar", "stalk", 0.2, 1, false], ["boar", "stalk", 0.2, 2, true], ["boar", "tele", 0.2, 1, true], ["boar", "charge", 0.2, 1, false], ["boar", "charge", 0.2, 2, true],
			["bear", "swipe", 0.1, 1, false], ["bear", "swipe", 0.1, 2, true], ["bear", "slam", 0.3, 3, false], ["bear", "charge", 0.3, 3, false], ["bear", "tele", 0.3, 3, false]]:
		var e = foe(q[0], 6.0)
		if q[0] == "bear":
			e.woke = true
		e.state = q[1]
		e.t = q[2]
		e.apply_hit(1, {"dir": Vector2(0, 1), "lv": q[3], "src": p, "dmg": 1})
		var cut: bool = e.state != q[1]
		ok(cut == q[4], "%s 在 %s 挨 %d 級：變成 %s" % [q[0], q[1], q[3], e.state])
	# 破綻（接下來挨打 1.5 倍痛）：抵抗一級的一斷就露，二級的要重擊才露，招式只是讓牠停一下，也不能靠連打延長
	for q in [["wolf", "circle", 1, false, true], ["bat", "dive", 1, false, true], ["boar", "tele", 1, false, true], ["boar", "stalk", 2, false, false], ["boar", "stalk", 2, true, true], ["boar", "charge", 3, false, false],
			["wolf", "leap", 2, false, false], ["wolf", "leap", 2, true, true]]:
		var e = foe(q[0], 6.0)
		e.state = q[1]
		e.t = 0.2
		var h := {"dir": Vector2(0, 1), "lv": q[2], "heavy": q[3], "src": p, "dmg": 100.0}
		e.apply_hit(1, h)
		ok(e.state == "flinch" and (e.measure(h)[1] == "破綻") == q[4], "%s 在 %s 挨 %d 級%s，露出破綻：%s" % [q[0], q[1], q[2], "重擊" if q[3] else "", e.measure(h)])
		if q[0] == "boar" and q[4] and q[3]:
			e.t = 0.3
			h.heavy = false
			e.apply_hit(1, h)
			ok(e.t == 0.3 and e.measure(h)[1] == "破綻", "破綻開著時再挨招式，時間不能重算也不能提早收掉：%.2f %s" % [e.t, e.measure(h)])
	# 巨熊被打斷一次之後，十秒內打不斷
	var b2 = foe("bear", 6.0)
	b2.woke = true
	for k in [0, 1, 2]:
		b2.state = "swipe"
		b2.t = 0.1
		b2.apply_hit(1, {"dir": Vector2(0, 1), "lv": 3, "src": p, "dmg": 1})
		ok((b2.state != "swipe") == (k != 1), "巨熊第 %d 次揮爪：%s" % [k + 1, b2.state])
		if k == 1:
			b2._alert = 0.0
	print("硬直：招式抵抗一級 %d 招、二級 %d 招、三級 %d 招；出手途中真的挨打驗過：二級 %d 招、三級 %d 招" % [held[1], held[2], held[3], tried[2], tried[3]])
	foe("boar", 6.0)
	go()
	tick(30)

## 月輪：重劍往左、往右各掃一次，掄滿一圈再從頭頂砸下去。原地出招、打身邊一圈，每一下都砸進土裡
func _case_wheel() -> void:
	var p = main.player
	var w = main.world
	var f: ArtFx = w.fxs
	w.sandbox.god = true
	# 敵人釘在 [往右幾公尺, 往前幾公尺, 哪一種（預設野豬）]，放一次，回傳每隻每一下各痛多少、最高被掀到多高、自己走了多遠。go 是一直推桿加翻滾，out 是一放完就把人移開
	var run := func(lv: int, on: Dictionary, alt: int, at: Array, go: bool = false, out: bool = false) -> Dictionary:
		only("g-wheel", lv, on, alt)
		f.clear()
		foe("boar", 30.0).root().queue_free()
		w.enemies.clear()
		var from: Vector2 = p.pos
		var face: Vector2 = p.dir
		var l := []
		for q in at:
			var e = w.add_enemy(w.make_enemy(q[2] if q.size() > 2 else "boar", from + Vector2(-face.y, face.x) * q[0] + face * q[1], 0))
			e.max_hp = 99999.0
			e.hp = 99999.0
			l.append({"e": e, "at": e.pos, "last": e.hp, "each": [], "up": 0.0})
		cast("g-wheel")
		p.input.cam_yaw = atan2(-face.x, -face.y)
		var r := {"l": l, "walk": 0.0, "roll": false, "moons": 0, "T": 0.0}
		for k in 200:
			var on_: bool = p.art == "g-wheel"
			p.input.move = Vector2(0, 1) if go and on_ else Vector2.ZERO
			p.input.roll = 0.28 if go and on_ and k > 2 and r.T < 1.9 else 0.0
			if out and k > 20 and p.art == "":
				p.pos = from - face * 9.0
				p.y = Forest.height(p.pos.x, p.pos.y)
			for o in l:
				o.e.push = Vector2.ZERO
				o.e.pos = o.at
				o.e.yaw = atan2(o.at.x - p.pos.x, o.at.y - p.pos.y)      # 背對著人，傷害才不會混進頭骨的減傷
			if p.art != "":
				p.ctx["crit"] = 0.0
			tick()
			if on_ and not out:
				r.T += 1.0 / 30.0
				r.walk = maxf(r.walk, p.pos.distance_to(from))
				r.roll = r.roll or p.state == "roll"
			r.moons = maxi(r.moons, p.moons.size())
			ok(f._l.wave.is_empty(), "月輪第 %d 級放出會飛的劍氣" % lv)
			for o in l:
				o.up = maxf(o.up, o.e.hover)
				if o.e.hp < o.last:
					o.each.append(o.last - o.e.hp)
				o.last = o.e.hp
			w.ails.clear() if lv < 15 else null
		p.input.move = Vector2.ZERO
		p.input.roll = 0.0
		p.moons.clear()
		return r
	var cut := func(r: Dictionary) -> Array: return r.l.map(func(o): return o.each.size())
	# 眼前與兩側三掃一砸全吃，背後只吃得到掄滿一圈和砸地；圈外打不到；最後一砸最痛
	var l1: Dictionary = run.call(1, {}, -1, [[0, 2.2], [2.2, 0.3], [-2.2, 0.3], [0, -2.2], [0, 5.3], [0, -5.3]])
	ok(cut.call(l1) == [4, 4, 4, 2, 0, 0], "月輪第 1 級眼前與兩側該打四下、背後兩下、圈外打不到：%s" % [cut.call(l1)])
	ok(l1.l.slice(0, 4).all(func(o): return o.each.size() > 1 and o.each[-1] > o.each[0] * 1.8 and o.up < 0.1), "月輪最後一砸該最痛、第 15 級以前不會掀起來：%s" % [l1.l.map(func(o): return o.each)])
	# 代價：整招站在原地，不能走也不能翻滾，而且比弦月久
	var go: Dictionary = run.call(1, {}, -1, [[0, 30.0]], true)
	ok(go.walk < 0.1 and not go.roll and go.T > 2.2 and go.T < 3.6, "月輪出招時走了 %.1f 公尺、花了 %.1f 秒%s" % [go.walk, go.T, "；還能翻滾" if go.roll else ""])
	# 每 5 級的變化：第 5 級掃得更遠，第 10 級兩側的地面各炸一次，第 15 級震上半空再炸一次。頭目震不起來，但是照樣會痛
	ok(cut.call(run.call(5, {}, -1, [[0, 4.9], [0, 6.4]])) == [4, 0] and cut.call(run.call(1, {}, -1, [[0, 4.9]]))[0] < 4, "月輪第 5 級該掃得更遠")
	var l10: Array = cut.call(run.call(10, {}, -1, [[0, 1.8], [2.0, 0.8], [-2.0, 0.8], [0, -4.4]]))      # 會瞄最近的那隻，所以正前方要擺一隻最近的
	ok(l10[1] >= 5 and l10[2] >= 5 and l10[3] == 2, "月輪第 10 級劍砸進兩側的土裡該再炸一下，背後遠處炸不到：%s" % [l10])
	var l15: Dictionary = run.call(15, {}, -1, [[0, 2.2], [0, 3.6, "bear"], [0, -4.4]])
	ok(cut.call(l15)[0] >= 5 and cut.call(l15)[2] == 3 and l15.l[0].up > 1.0 and l15.l[1].up < 0.1 and cut.call(l15)[1] >= 5, "月輪第 15 級該把野豬震上半空再炸一次，頭目震不動：%s、%.1f、%.1f" % [cut.call(l15), l15.l[0].up, l15.l[1].up])
	# 巨輪打得最遠，但是起手更久；駐月把月刃留在坑裡，人走開了照樣割，砸下去那一下比較輕
	var big: Dictionary = run.call(10, {}, 0, [[0, 6.2], [0, -6.2], [0, 7.8]])
	ok(cut.call(big) == [4, 2, 0] and big.T > go.T + 0.25, "巨輪該打得到六公尺外、比原本久：%s、%.1f 秒對 %.1f 秒" % [cut.call(big), big.T, go.T])
	var stay: Dictionary = run.call(10, {}, 1, [[0, 2.2], [0, -4.8], [0, -2.4]], false, true)
	var here: Dictionary = run.call(10, {}, -1, [[0, 2.2], [0, -4.8], [0, -2.4]])
	ok(cut.call(stay)[0] >= cut.call(here)[0] + 8 and cut.call(stay)[1] < 9, "駐月在人走開之後該繼續割：%s、%s" % [stay.l.map(func(o): return o.each), here.l[0].each])
	ok(stay.l[2].each.max() < here.l[2].each.max() * 0.75, "駐月最後一砸該比較輕：%.0f 對 %.0f" % [stay.l[2].each.max(), here.l[2].each.max()])
	for alt in 2:      # 還沒練到 10 級時二選一不算數
		ok(cut.call(run.call(5, {}, alt, [[0, 2.2], [0, 6.4]])) == [4, 0], "月輪第 5 級選了第 %d 種變化，該照原本的打法" % (alt + 1))
	# 被動：長鋒掃得更遠、穿月同一掃砍到愈多隻愈痛、殘輪近身砍中會多出月刃、月影不加影子
	ok(cut.call(run.call(1, {"m-long": 5}, -1, [[0, 4.6]]))[0] == 4 and cut.call(run.call(1, {}, -1, [[0, 4.6]]))[0] < 4, "長鋒沒有讓月輪掃得更遠")
	var many := [[2.0, 1.0], [0.7, 2.2], [-0.7, 2.2], [-2.0, 1.0]]
	var sum := func(r: Dictionary) -> float: return r.l.reduce(func(a, o): return a + o.each.reduce(func(x, y): return x + y, 0.0), 0.0)
	var t0: float = sum.call(run.call(1, {}, -1, many))
	var t1: float = sum.call(run.call(1, {"m-thru": 5}, -1, many))
	ok(t1 > t0 * 1.2, "穿月沒有讓月輪愈砍愈痛：%.0f → %.0f" % [t0, t1])
	ok(run.call(15, {"m-round": 5}, -1, [[0, 2.2]]).moons >= 2, "月輪近身砍中，殘輪沒有多出月刃")
	ok(cut.call(run.call(1, {"m-apex": 5}, -1, [[0, 2.2]])) == [4], "月影不該讓月輪多砍")
	# 拉近：附近的一把拉到面前、太遠的不動、頭目拉不動。只算招式自己拉了多少（不讓敵人自己走過來）
	var pull := func(kind: String, d: float) -> float:
		only("g-wheel", 1, {}, -1)
		f.clear()
		var e = foe(kind, d)
		f.rubble.add(p, p.ctx, {"k": "tug", "r": 4.6, "f": 2.0, "m": 1.0})
		for k in 12:
			f.rubble.step(1.0 / 30.0)
		return d - e.pos.distance_to(p.pos)
	var got := [["boar", 4.2], ["boar", 6.0], ["bear", 3.5]].map(func(q): return pull.call(q[0], q[1]))
	ok(absf(got[0] - 1.0) < 0.1 and absf(got[1]) < 0.05 and absf(got[2]) < 0.05, "月輪把敵人拉近幾公尺：附近、太遠、頭目 %s" % [got])
	# 中途被打倒，後面的掃與砸都不會再來
	only("g-wheel", 15, {}, -1)
	f.clear()
	foe("boar", 2.2).max_hp = 99999.0
	var e = w.enemies[0]
	e.hp = 99999.0
	cast("g-wheel")
	tick(24)
	p.set_state("down")
	tick(12)
	var h0: float = e.hp
	tick(60)
	ok(e.hp == h0 and f.rubble.l.is_empty(), "月輪被打倒之後還在傷人（少了 %.0f）" % (h0 - e.hp))
	p.set_state("idle")
	# 別人放的：自己的畫面不晃、不頓，傷害由出招的人算；離線就不再犁地
	p.remote = true
	w.shake = 0.0
	w._hold = 0.0
	p.mp = 50.0
	e.pos = p.pos + p.dir * 2.0
	f.rubble.add(p, p.ctx, {"k": "bite", "w": 1.0, "n": 3, "r": 2.6, "dmg": 60.0})
	f.rubble.add(p, p.ctx, {"k": "boom", "r": 4.0, "dmg": 150.0, "el": "moon"})
	f.rubble.add(p, p.ctx, {"k": "park", "T": 0.5, "n": 3, "r": 3.0, "dmg": 20.0, "last": {"r": 3.0, "dmg": 100.0}, "el": "moon"})
	f.rubble.add(p, p.ctx, {"k": "plow", "T": 9.0})
	for k in 60:
		f.rubble.step(1.0 / 30.0)
	ok(w.shake == 0.0 and w._hold <= 0.0 and p.mp == 50.0 and e.hp == h0 and f.rubble.l.is_empty(), "別人放月輪，自己這邊晃 %.2f、頓 %.2f 秒、魔力 %.0f、敵人少了 %.0f" % [w.shake, w._hold, p.mp, h0 - e.hp])
	w.players.erase(p)
	f.rubble.step(1.0 / 30.0)
	ok(f.rubble.plows.is_empty(), "隊友掃到一半離線，地還在繼續犁")
	w.players.append(p)
	p.remote = false
	# 駐月留在原地的月刃畫得出來，回標題時擦乾淨
	f.rubble.add(p, p.ctx, {"k": "park", "T": 3.0, "n": 9, "r": 3.2, "dmg": 1.0, "el": "moon"})
	f.step(0.1)
	f.step(0.1)
	ok(f.sm._am.get_surface_count() == 1, "駐月的月刃沒有畫出來")
	f.clear()
	ok(f.rubble.l.is_empty() and f.sm._am.get_surface_count() + f.bm._am.get_surface_count() + f.gm.mesh.get_surface_count() == 0, "回標題之後，月輪還留在畫面上")
	w.shake = 0.0

## 躍月：拖劍重撩把人帶離地，再整把劈進土裡。飛在半空打不到，落地後劍卡在土裡動不了；一道飛出去的劍氣都沒有
func _case_leap() -> void:
	var p = main.player
	var w = main.world
	var f: ArtFx = w.fxs
	w.sandbox.god = true
	# 敵人釘在 [往右幾公尺, 往前幾公尺, 哪一種（預設野豬）]，放一次。loose 是不釘住，看牠被帶到哪裡
	var run := func(lv: int, on: Dictionary, alt: int, at: Array, loose: bool = false) -> Dictionary:
		only("m-leap", lv, on, alt)
		f.clear()
		foe("boar", 30.0).root().queue_free()
		w.enemies.clear()
		var from: Vector2 = p.pos
		var face: Vector2 = p.dir
		var l := []
		for q in at:
			var e = w.add_enemy(w.make_enemy(q[2] if q.size() > 2 else "boar", from + Vector2(-face.y, face.x) * q[0] + face * q[1], 0))
			e.max_hp = 99999.0
			e.hp = 99999.0
			l.append({"e": e, "at": e.pos, "last": e.hp, "each": [], "when": [], "far": [], "up": 0.0, "down": -1.0})
		cast("m-leap")
		var r := {"l": l, "T": 0.0, "air": 0.0, "high": 0.0, "far": 0.0, "slam": -1.0, "slams": 0, "walk": 0.0, "turn": 0.0, "bare": 0, "moons": 0, "pull": 0}
		var flying := false
		var land := Vector2.ZERO
		var way := Vector2.ZERO
		for k in 260:
			for o in l:
				if not loose:
					o.e.push = Vector2.ZERO
					o.e.pos = o.at
				o.e.yaw = atan2(o.e.pos.x - p.pos.x, o.e.pos.y - p.pos.y)
			if p.art != "":
				p.ctx["crit"] = 0.0
			p.input.move = Vector2(0.8, 1) if r.slam >= 0.0 else Vector2.ZERO
			p.input.roll = 0.28 if r.slam >= 0.0 and p.art != "" else 0.0
			tick()
			if p.art != "":
				r.T += 1.0 / 30.0
				if not p.on_ground:
					r.air += 1.0 / 30.0
					r.bare += int(p.inv <= 0.0)
				elif flying:
					r.slam = r.T
					r.slams += 1
					land = p.pos
					way = p.dir
					r.far = land.distance_to(from)
				elif r.slam >= 0.0:
					r.walk = maxf(r.walk, p.pos.distance_to(land))
					r.turn = maxf(r.turn, absf(way.angle_to(p.dir)))
				flying = not p.on_ground
				r.high = maxf(r.high, p.y - Forest.height(p.pos.x, p.pos.y))
			r.moons = maxi(r.moons, p.moons.size())
			r.pull = maxi(r.pull, f.rubble.pulls.size())
			ok(f._l.wave.is_empty() and f._l.shot.is_empty(), "躍月第 %d 級放出會飛的東西" % lv)
			for o in l:
				o.up = maxf(o.up, o.e.hover)
				if o.up > 0.5 and o.e.hover <= 0.0 and o.down < 0.0:
					o.down = r.T
				if o.e.hp < o.last:
					o.each.append(roundf(o.last - o.e.hp))
					o.when.append(snappedf(r.T, 0.01))
					o.far.append(snappedf(o.e.pos.distance_to(p.pos), 0.1))
				o.last = o.e.hp
		p.input.move = Vector2.ZERO
		p.input.roll = 0.0
		p.moons.clear()
		return r
	var cut := func(r: Dictionary) -> Array: return r.l.map(func(o): return o.each.size())
	# 眼前那隻先被撩到、再被整把劈中；一公尺半外站在旁邊的只吃得到震波；背後與太遠的打不到。最後一劈最痛
	var l1: Dictionary = run.call(1, {}, -1, [[0, 2.0], [2.9, 2.6], [0, -3.4], [0, 7.0]])
	ok(cut.call(l1) == [2, 1, 0, 0] and l1.l[0].each[1] > l1.l[0].each[0] * 2.5, "躍月第 1 級眼前該撩一下劈一下、旁邊只被震到、背後打不到：%s" % [l1.l.map(func(o): return o.each)])
	# 強項：人在半空每一刻都打不到，也跳得過去。代價：落地後劍卡在土裡，推桿與翻滾都沒用
	ok(l1.slams == 1 and l1.high > 1.3 and l1.air > 0.4 and l1.bare == 0, "躍月跳了 %.1f 公尺高、%.2f 秒，有 %d 格在半空卻打得到" % [l1.high, l1.air, l1.bare])
	ok(l1.walk < 0.05 and l1.T - l1.slam > 0.5, "躍月落地之後該卡住半秒以上：走了 %.2f 公尺、只卡 %.2f 秒" % [l1.walk, l1.T - l1.slam])
	ok(l1.l[0].when[1] - l1.slam < 0.1, "躍月落地跟砍中差了 %.2f 秒" % (l1.l[0].when[1] - l1.slam))
	# 跳得到的地方：第 1 級四公尺，第 5 級六公尺半，而且震得更開
	var far := func(lv: int, d: float) -> Array: return cut.call(run.call(lv, {}, -1, [[0, d]]))
	ok(far.call(1, 6.4) == [1] and far.call(1, 10.6) == [0] and far.call(5, 10.6) == [1], "躍月第 5 級該跳得比第 1 級遠：%s %s %s" % [far.call(1, 6.4), far.call(1, 10.6), far.call(5, 10.6)])
	ok(cut.call(run.call(5, {}, -1, [[0, 2.0], [4.4, 2.6]])) == [2, 1] and cut.call(run.call(1, {}, -1, [[0, 2.0], [4.4, 2.6]])) == [2, 0], "躍月第 5 級該震得更開")
	# 第 10 級把小型敵人一起帶上去、再砸下來；頭目太重帶不動，但是照樣會痛
	var up: Dictionary = run.call(10, {}, -1, [[0, 2.0]], true)
	ok(up.l[0].up > 1.2 and up.l[0].each.size() == 2 and up.l[0].down > 0.0 and up.l[0].down - up.slam < 0.25, "躍月第 10 級該把野豬帶上半空再砸回地上：掀到 %.1f 公尺、第 %.2f 秒落地（人在第 %.2f 秒）" % [up.l[0].up, up.l[0].down, up.slam])
	ok(run.call(5, {}, -1, [[0, 2.0]]).l[0].up < 0.1, "躍月第 5 級還不該把敵人掀起來")
	var big: Dictionary = run.call(10, {}, -1, [[0, 3.0, "bear"]])
	ok(big.l[0].up < 0.1 and big.l[0].each.size() >= 1, "巨熊太重，躍月撩不起來，但是該會痛：%.1f、%s" % [big.l[0].up, big.l[0].each])
	# 第 15 級地面沿著一條線往前裂：前面七公尺的打得到，旁邊同樣遠的打不到
	var r15: Dictionary = run.call(15, {}, -1, [[0, 2.0], [0.5, 7.0], [3.4, 6.0], [0, 9.6]])
	ok(cut.call(r15) == [3, 1, 0, 0], "躍月第 15 級的地裂該往前走一條線：%s" % [cut.call(r15)])
	ok(cut.call(run.call(10, {}, -1, [[0, 2.0], [0.5, 7.0]])) == [2, 0], "躍月第 15 級以前地面就裂出去了")
	# 掀月只跳一次，砸進土裡之後把前面整塊地掀翻：站在上面的先挨一下，地翻過去再砸在更前面的身上；站在旁邊與背後的只吃得到原本的震波
	var one: Dictionary = run.call(10, {}, -1, [[0, 2.0]])
	var spots := [[0, 2.0], [0, 5.6], [2.9, 2.6], [0, -2.6]]
	var bare: Array = cut.call(run.call(10, {}, -1, spots))
	var pry: Dictionary = run.call(10, {}, 0, spots)
	ok(pry.slams == 1 and cut.call(pry) == [bare[0] + 1, bare[1] + 1, bare[2], bare[3]], "掀月該只跳一次，地塊只打得到正前方：%d 次、%s，原本是 %s 下" % [pry.slams, pry.l.map(func(o): return o.each), bare])
	ok(pry.l[1].when[-1] - pry.l[0].when[-1] > 0.3, "整塊地該先翻過去才砸到更前面的：隔了 %.2f 秒" % (pry.l[1].when[-1] - pry.l[0].when[-1]))
	# 代價：站在原地比原本多一秒以上，推桿與翻滾都沒用，也不能轉向
	ok(pry.l[0].when[2] - pry.l[0].when[1] < 1.1, "掀月砸進土裡之後拖了 %.2f 秒才掀起來" % (pry.l[0].when[2] - pry.l[0].when[1]))
	var lone: float = run.call(10, {}, 0, [[0, 24.0]]).turn      # 附近沒有敵人可以對準的時候，推桿最容易把人轉過去
	ok(pry.walk < 0.05 and maxf(pry.turn, lone) < 0.02 and pry.T - pry.slam > one.T - one.slam + 0.8, "掀月掀的時候該不能動也不能轉向：走了 %.2f 公尺、轉了 %.2f 弧度、卡 %.2f 對 %.2f 秒" % [pry.walk, maxf(pry.turn, lone), pry.T - pry.slam, one.T - one.slam])
	# 小型敵人跟著整塊地被掀到前面，再被蓋住；頭目太重掀不動，地在牠身上撞碎，兩下一樣會痛
	var toss: Dictionary = run.call(10, {}, 0, [[0, 2.0]], true)
	var tl: Dictionary = toss.l[0]
	ok(toss.pull == 1 and tl.each.size() == 4 and tl.up > 0.6 and tl.far[3] > tl.far[2] + 1.0 and tl.e.hover <= 0.0, "掀月該把野豬連地一起掀到前面再蓋住：%s、掀高 %.1f、離人 %s 公尺" % [tl.each, tl.up, tl.far])
	var stuck: Dictionary = run.call(10, {}, 0, [[0, 3.0, "bear"]], true)
	ok(stuck.l[0].up < 0.1 and stuck.pull == 0 and stuck.l[0].each.size() >= 3 and stuck.l[0].when[-1] < stuck.slam + 1.8, "巨熊太重，掀月該掀不動但是兩下都痛：掀高 %.1f、%s" % [stuck.l[0].up, stuck.l[0].each])
	ok(cut.call(run.call(15, {}, 0, [[0, 2.0], [0, 9.0], [3.4, 9.0]])) == [3, 1, 0] and cut.call(run.call(10, {}, 0, [[0, 2.0], [0, 9.0]])) == [3, 0], "掀月第 15 級，地砸下去之後該再往前裂一條線")
	# 墜月跳得最高、砸得最痛，第 15 級往四面八方裂
	var drop: Dictionary = run.call(10, {}, 1, [[0, 2.0], [4.4, 2.6]])
	ok(drop.high > one.high * 1.6 and drop.bare == 0 and cut.call(drop) == [2, 1] and drop.l[0].each[1] > one.l[0].each[1] * 1.5 and drop.T - drop.slam > one.T - one.slam + 0.1, "墜月該跳更高、砸更痛、卡更久：%.1f 對 %.1f 公尺、%s 對 %s、%.2f 對 %.2f 秒" % [drop.high, one.high, drop.l[0].each, one.l[0].each, drop.T - drop.slam, one.T - one.slam])
	var five: Array = run.call(15, {}, 1, [[0, 2.0]]).l[0].each
	ok(five.size() == 3 and five[2] < r15.l[0].each[2] * 1.6, "墜月五道地裂，同一隻只該再吃一下：%s 對一道的 %s" % [five, r15.l[0].each])
	for alt in 2:      # 還沒練到 10 級時二選一不算數
		var r5: Dictionary = run.call(5, {}, alt, [[0, 2.0]])
		ok(r5.slams == 1 and cut.call(r5) == [2] and absf(r5.high - l1.high) < 0.2, "躍月第 5 級選了第 %d 種變化，該照原本的打法" % (alt + 1))
	# 被動：長鋒震得更開、穿月愈砍愈痛、聚魔砍中回魔力、殘輪近身砍中會多出月刃、月影不加影子
	ok(cut.call(run.call(1, {"m-long": 5}, -1, [[0, 2.0], [4.4, 2.6]])) == [2, 1] and cut.call(run.call(1, {}, -1, [[0, 2.0], [4.4, 2.6]])) == [2, 0], "長鋒沒有讓躍月震得更開")
	var row := [[0.0, 1.8], [1.1, 1.8], [-0.9, 1.9], [0.4, 2.3], [-0.3, 2.3]]
	var sum := func(r: Dictionary) -> float: return r.l.reduce(func(s, o): return s + (o.each[0] if not o.each.is_empty() else 0.0), 0.0)      # 只看撩起來那一下，五隻都在劍的範圍裡
	var t0: float = sum.call(run.call(1, {}, -1, row))
	var t1: float = sum.call(run.call(1, {"m-thru": 5}, -1, row))
	ok(t1 > t0 * 1.1, "穿月沒有讓躍月愈砍愈痛：%.0f → %.0f" % [t0, t1])
	ok(cut.call(run.call(1, {"m-apex": 5}, -1, [[0, 2.0]])) == [2], "月影不該讓躍月多砍")
	ok(run.call(1, {"m-round": 5}, -1, [[0, 2.0]]).moons >= 1, "躍月近身砍中，殘輪沒有多出月刃")
	var mana := []
	for on in [{}, {"m-flow": 5}]:
		only("m-leap", 1, on, -1)
		f.clear()
		foe("boar", 2.0).max_hp = 99999.0
		w.enemies[0].hp = 99999.0
		p.mp = 50.0
		f.rubble.add(p, p.ctx, {"k": "scoop", "r": 2.2, "dmg": 10.0, "T": 0.5})
		mana.append(p.mp - 50.0)
	ok(mana == [0.0, 1.0], "聚魔該讓躍月砍中一隻回 1 點魔力：%s" % [mana])
	# 起跳前沒有霸體：蓄力時挨打會中斷，後面的劈砍與地裂都不會來；離地之後同樣一下打不到
	var struck := func(at: int) -> Array:
		only("m-leap", 15, {}, -1)
		f.clear()
		var e = foe("boar", 2.0)
		e.max_hp = 99999.0
		e.hp = 99999.0
		w.sandbox.god = false
		p.hp = p.profile.max_hp()
		cast("m-leap")
		tick(at)
		var had: float = p.hp
		p.inv = p.inv if at > 14 else 0.0
		p.take_hit({"dmg": 20.0, "dir": -p.dir, "src": e, "heavy": false})
		var lost: float = had - p.hp
		var out := [lost > 0.0, p.art == ""]
		var hp0: float = e.hp
		tick(70)
		w.sandbox.god = true
		p.hp = p.profile.max_hp()
		return out + [e.hp < hp0]
	ok(struck.call(6) == [true, true, false], "躍月蓄力時挨打該會中斷：[有受傷, 招式停了, 後面還在打] = %s" % [struck.call(6)])
	ok(struck.call(18) == [false, false, true], "躍月在半空中該打不到：[有受傷, 招式停了, 後面還在打] = %s" % [struck.call(18)])
	# 撩到半空時人被打倒或離線，敵人自己掉下來，不會掛在空中
	only("m-leap", 15, {}, -1)
	f.clear()
	var e = foe("boar", 2.0)
	e.max_hp = 99999.0
	e.hp = 99999.0
	cast("m-leap")
	tick(20)
	ok(e.hover > 0.4 and f.rubble.carry.size() == 1, "躍月第 15 級沒有把野豬帶起來（%.1f 公尺）" % e.hover)
	w.players.erase(p)
	f.rubble.step(1.0 / 30.0)
	ok(f.rubble.carry.is_empty(), "隊友把敵人撩上去時離線，敵人還掛在半空")
	w.players.append(p)
	p.set_state("down")
	tick(60)
	ok(e.hover <= 0.0 and f.rubble.l.is_empty() and f.wakes.l.is_empty(), "躍月被打倒之後，野豬還浮在 %.1f 公尺" % e.hover)
	# 掀到一半被打倒：地落回去，誰都不會受傷，也不會留在畫面上。離線也一樣
	for gone in [false, true]:
		p.set_state("idle")
		only("m-leap", 10, {}, 0)
		f.clear()
		e.pos = p.pos + p.dir * 2.0
		cast("m-leap")
		for k in 90:
			tick()
			if not f.slabs.l.is_empty() and f.slabs.l[0].t > 0.2:
				break
		ok(f.slabs.l.size() == 1 and f.slabs.l[0].phase == 0, "掀月沒有開始掀")
		var had: float = e.hp
		if gone:
			w.players.erase(p)
			for k in 40:
				f.slabs.step(1.0 / 30.0)
			w.players.append(p)
		else:
			p.set_state("down")
			tick(40)
		ok(e.hp == had and f.slabs.l.is_empty(), "掀到一半%s，地還是翻了：敵人少了 %.0f" % ["離線" if gone else "被打倒", had - e.hp])
	p.set_state("idle")
	only("m-leap", 15, {"m-flow": 5}, -1)
	# 別人放的：自己的畫面不晃、不頓、不回魔力，敵人也不由自己這邊扣血；光還是看得到
	p.remote = true
	w.shake = 0.0
	w._hold = 0.0
	p.mp = 50.0
	e.pos = p.pos + p.dir * 2.0
	var h0: float = e.hp
	f.rush = 0.0
	f.rubble.add(p, p.ctx, {"k": "scoop", "r": 2.2, "dmg": 60.0, "T": 0.5})
	f.rubble.add(p, p.ctx, {"k": "chop", "f": 1.75, "s": -0.62, "w": 0.7, "dmg": 60.0})
	f.rubble.add(p, p.ctx, {"k": "boom", "earth": true, "r": 4.0, "dmg": 60.0, "el": "moon"})
	f.rubble.add(p, p.ctx, {"k": "rift", "f": 1.75, "n": 5, "d": 4.4, "v": 17.0, "w": 0.8, "dmg": 60.0, "el": "moon"})
	p.state = "atk"
	f.rubble.add(p, p.ctx, {"k": "flip", "f": 0.95, "r": 2.4, "wait": 0.1, "dmg": 60.0, "lift": 5.4, "drop": {"dmg": 60.0}})
	var flat := false
	for k in 90:
		f.rubble.step(1.0 / 30.0)
		f.slabs.step(1.0 / 30.0)
		flat = flat or f.slabs.l.any(func(o): return o.phase == 2)
	p.state = "idle"
	ok(flat and f.slabs.l.is_empty(), "別人放掀月，自己這邊沒看到地翻過去")
	ok(w.shake == 0.0 and w._hold <= 0.0 and f.rush == 0.0 and p.mp == 50.0 and e.hp == h0 and f.rubble.l.is_empty(), "別人放躍月，自己這邊晃 %.2f、頓 %.2f 秒、魔力 %.0f、敵人少了 %.0f" % [w.shake, w._hold, p.mp, h0 - e.hp])
	p.remote = false
	# 光黏著劍走，回標題時擦乾淨
	only("m-leap", 15, {}, -1)
	f.clear()
	foe("boar", 2.0)
	cast("m-leap")
	var seen := false
	for k in 34:
		tick()
		seen = seen or f.wakes.l.any(func(o): return o.p.size() > 3)
	ok(seen, "躍月的劍沒有留下光")
	f.rubble.add(p, p.ctx, {"k": "flip", "f": 0.95, "r": 2.4, "wait": 0.4, "dmg": 60.0, "drop": {"dmg": 60.0}})
	var node: Node = f.slabs.l[0].n
	f.clear()
	ok(node.is_queued_for_deletion() and f.slabs.l.is_empty() and f.rubble.l.is_empty() and f.wakes.l.is_empty() and f.rubble.carry.is_empty() and f.sm._am.get_surface_count() + f.bm._am.get_surface_count() + f.gm.mesh.get_surface_count() == 0, "回標題之後，躍月還留在畫面上")
	p.set_state("idle")
	w.shake = 0.0

## 貫月：平舉重劍往前衝，劍尖頂著小型敵人一起走，再整把捅穿。只打得到一條線，衝出去不能轉向；一道飛出去的劍氣都沒有
func _case_lunge() -> void:
	var p = main.player
	var w = main.world
	var f: ArtFx = w.fxs
	only("m-ring", 1, {})
	# 順著一個方向走，走到走不過去為止
	var reach := func(a: Vector2, d: Vector2, most: float) -> float:
		var q := a
		var y := Forest.height(a.x, a.y)
		while (q - a).dot(d) < most:
			var n: Vector2 = w.walk(q, q + d * 0.3, y, 0.6)[0]
			if (n - q).dot(d) < 0.28 or absf(Forest.height(n.x, n.y) - y) > 0.3:
				break
			q = n
			y = Forest.height(q.x, q.y)
		return (q - a).dot(d)
	# 找一條二十二公尺都走得直的路
	var lane := []
	for x in range(-12, 13, 3):
		for d in [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]:
			var a := Vector2(x, 25.5)
			if lane.is_empty() and reach.call(a, d, 22.0) >= 22.0 and reach.call(a, -d, 3.0) >= 3.0:
				lane = [a, d]
	ok(not lane.is_empty(), "試招場找不到二十二公尺的直路")
	if lane.is_empty():
		return
	# 敵人放在 [往右幾公尺, 往前幾公尺, 哪一種（預設野豬）]，還沒被打到之前釘在原地。from、dir 不給就站在那條直路上
	var run := func(lv: int, on: Dictionary, at: Array, frail: float = 99999.0, from: Vector2 = Vector2.INF, dir: Vector2 = Vector2.ZERO) -> Dictionary:
		only("m-ring", lv, on)
		f.clear()
		p.moons.clear()
		foe("boar", 30.0).root().queue_free()
		w.enemies.clear()
		w.sandbox.god = false
		p.hp = p.profile.max_hp()
		p.pos = lane[0] if from == Vector2.INF else from
		p.dir = lane[1] if from == Vector2.INF else dir
		p.y = Forest.height(p.pos.x, p.pos.y)
		var p0: Vector2 = p.pos
		var face: Vector2 = p.dir
		var l := []
		for q in at:
			var e = w.add_enemy(w.make_enemy(q[2] if q.size() > 2 else "boar", p0 + Vector2(-face.y, face.x) * q[0] + face * q[1], 0))
			e.max_hp = 99999.0
			e.hp = frail
			l.append({"e": e, "at": e.pos, "last": e.hp, "each": [], "when": [], "stay": [], "up": 0.0, "far": 0.0})
		cast("m-ring")
		var r := {"l": l, "T": 0.0, "walk": 0.0, "run": 0.0, "go": 0.0, "off": 0.0, "turn": 0.0, "seen": [], "moons": 0, "beam": 0.0, "bare": 0, "big": -1.0, "tilt": 0.0}
		for k in 150:
			for o in l:
				o.e.cd = 9.0
				if o.each.is_empty():
					o.e.push = Vector2.ZERO
					o.e.pos = o.at
					o.e.yaw = atan2(-face.x, -face.y)      # 面對主角，頭骨擋掉的才會一樣多
			if p.art != "":
				p.ctx["crit"] = 0.0
			p.input.move = Vector2(1, 0.2) if p.art != "" else Vector2.ZERO      # 一直往旁邊推，看會不會轉向
			tick()
			if p.art != "":
				r.T += 1.0 / 30.0
				if not r.seen.has(p._i):
					r.seen.append(p._i)
				var gone: Vector2 = p.pos - p0
				if p._i == 0:
					r.walk = maxf(r.walk, gone.length())
				elif p._i == 1:
					r.go += 1.0 / 30.0
					r.run = maxf(r.run, gone.dot(face))
					r.bare += int(p.inv <= 0.0 and p.t > 0.04)
				if p._i == 1 or p._i == 2 and p.t < 0.6:
					r.turn = maxf(r.turn, absf(p.dir.angle_to(face)))
					r.off = maxf(r.off, absf(gone.dot(Vector2(-face.y, face.x))))
			for o in l:
				if f.lunges.l.any(func(a): return a.on and a.got.any(func(g): return g.e == o.e)):      # 正在被劍尖頂著：離人多遠
					o.stay.append((o.e.pos - p.pos).dot(face))
			for a in f.lunges.pins:
				r.beam = maxf(r.beam, a.far)
				r.big = a.big
				if a.has("tip"):
					r.tilt = maxf(r.tilt, a.tip.y - p.y)      # 光的尾端比腳底高多少
			r.moons = maxi(r.moons, p.moons.size())
			ok(f._l.wave.is_empty() and f._l.shot.is_empty(), "貫月第 %d 級放出會飛的東西" % lv)
			for o in l:
				if o.e.hp < o.last:
					o.each.append(snappedf(o.last - o.e.hp, 0.01))
					o.when.append(snappedf(r.T, 0.01))
				o.last = o.e.hp
				o.up = maxf(o.up, o.e.hover)
				o.far = maxf(o.far, (o.e.pos - o.at).dot(face))
		p.input.move = Vector2.ZERO
		ok(f.lunges.l.is_empty() and f.lunges.pins.is_empty() and f.lunges._force.is_empty(), "貫月第 %d 級放完還留著東西" % lv)
		w.sandbox.god = true
		p.hp = p.profile.max_hp()
		p.moons.clear()
		return r
	var cut := func(r: Dictionary) -> Array: return r.l.map(func(o): return o.each.size())
	# 站在一條線上的被頂著走、再被捅穿；旁邊、背後、太遠的打不到
	var l1: Dictionary = run.call(1, {}, [[0, 4.0], [0.4, 6.0], [3.0, 5.0], [0, -2.5], [0, 20.0]])
	var a: Dictionary = l1.l[0]
	ok(cut.call(l1) == [2, 2, 0, 0, 0] and l1.seen == [0, 1, 2], "貫月第 1 級該只打中一條線上的兩隻、各兩下：%s、動作 %s" % [l1.l.map(func(o): return o.each), l1.seen])
	ok(a.each[1] > a.each[0] * 2.5, "貫月捅穿的那一劍該比衝撞痛得多：%s" % [a.each])
	ok(a.stay.size() >= 4 and a.stay.min() > 1.2 and a.stay.max() < 2.6 and a.far > 5.0, "貫月該把野豬頂在劍尖上一起走：離人 %s 公尺、推了 %.1f 公尺" % [a.stay, a.far])
	ok(l1.walk < 0.05 and l1.run > 7.5 and l1.off < 0.1 and l1.turn < 0.02 and l1.bare == 0, "貫月該直直衝出去：蓄勢時走了 %.2f、衝了 %.1f 公尺、偏了 %.2f、轉了 %.2f 弧度、%d 格打得到" % [l1.walk, l1.run, l1.off, l1.turn, l1.bare])
	# 第 5 級：衝得更遠、捅得更深
	var l5: Dictionary = run.call(5, {}, [[0, 4.0], [0.4, 6.0]])
	ok(l5.run > l1.run + 1.8 and l5.beam > l1.beam + 0.9 and l5.l[0].far > a.far + 1.5, "貫月第 5 級該衝得更遠、捅得更深：%.1f 對 %.1f 公尺、光 %.1f 對 %.1f、推了 %.1f 對 %.1f" % [l5.run, l1.run, l5.beam, l1.beam, l5.l[0].far, a.far])
	var tail := func(lv: int, on: Dictionary, z: float) -> int: return run.call(lv, on, [[0, z]]).l[0].each.size()
	ok(tail.call(1, {}, 15.8) == 0 and tail.call(5, {}, 15.8) == 1, "第 5 級才捅得到 15.8 公尺外的：第 1 級 %d 下、第 5 級 %d 下" % [tail.call(1, {}, 15.8), tail.call(5, {}, 15.8)])
	# 第 10 級：撞上愈多隻，捅穿的那一劍愈痛，最多算三隻；頂到頭目直接算滿
	var stab := func(lv: int, n: int, times: int = 1) -> Array:      # 多痛幾成、第一隻被捅多痛（傷害有正負 8% 的隨機，取平均）
		var at := []
		for k in n:
			at.append([0.3 * (k % 2), 4.0 + 0.9 * k])
		var got := [0.0, 0.0]
		for k in times:
			var r: Dictionary = run.call(lv, {}, at)
			got = [r.big, got[1] + r.l[0].each[1] / times]
		return got
	var s1: Array = stab.call(10, 1, 4)
	var s3: Array = stab.call(10, 3, 4)
	ok(is_equal_approx(s1[0], 0.2) and is_equal_approx(s3[0], 0.6) and is_equal_approx(stab.call(10, 5)[0], 0.6) and stab.call(5, 3)[0] == 0.0 and s3[1] > s1[1] * 1.18, "貫月第 10 級的力道：撞一隻、三隻、五隻多 %s 成，第 5 級 %.1f；捅一劍 %.0f 對 %.0f" % [[s1[0] * 10.0, s3[0] * 10.0, stab.call(10, 5)[0] * 10.0], stab.call(5, 3)[0], s1[1], s3[1]])
	var bear: Dictionary = run.call(10, {}, [[0, 6.0, "bear"]])
	ok(bear.l[0].each.size() == 2 and is_equal_approx(bear.big, 0.6) and bear.go < 0.40 and bear.run < 4.2 and bear.l[0].far < 1.0, "貫月頂到頭目該停下來直接捅，力道算滿：%s、多 %.1f 成、衝了 %.2f 秒 %.1f 公尺、把頭目推了 %.1f 公尺" % [bear.l[0].each, bear.big * 10.0, bear.go, bear.run, bear.l[0].far])
	# 第 15 級：溝沿路炸開，近的先炸、遠的後炸，把小型敵人掀上半空
	var top: Dictionary = run.call(15, {}, [[0, 13.6], [0, 16.6]])
	ok(cut.call(top) == [2, 2] and top.l[1].when[1] - top.l[0].when[1] > 0.05 and top.l[0].up > 0.6 and a.up < 0.4, "貫月第 15 級該沿路炸過去：%s、第 %s 秒、離地 %.1f（第 1 級 %.1f）" % [top.l.map(func(o): return o.each), top.l.map(func(o): return o.when), top.l[0].up, a.up])
	ok(cut.call(run.call(15, {}, [[1.9, 13.6], [0, 4.0]])) == [0, 3], "貫月第 15 級炸到線外面的敵人")
	# 被動：長鋒捅得更深、穿月愈捅愈痛、聚魔回魔力、殘輪有月刃、月影不多打
	ok(tail.call(1, {}, 15.5) == 0 and tail.call(1, {"m-long": 5}, 15.5) == 1, "長鋒沒有讓貫月捅得更深")
	var row := [[0, 11.2], [0, 12.4], [0, 13.6]]
	var thru := func(on: Dictionary) -> float:
		var sum := 0.0
		for k in 4:
			var o: Array = run.call(1, on, row).l
			sum += o[2].each[-1] / o[0].each[-1] / 4.0
		return sum
	var t0: float = thru.call({})
	var t1: float = thru.call({"m-thru": 5})
	ok(t1 > t0 * 1.15, "穿月沒有讓貫月愈捅愈痛：%.2f → %.2f" % [t0, t1])
	ok(cut.call(run.call(1, {"m-apex": 5}, [[0, 4.0]])) == [2], "月影不該讓貫月多打")
	ok(run.call(1, {"m-round": 5}, [[0, 4.0]]).moons >= 1, "貫月近身捅中，殘輪沒有多出月刃")
	# 一撞就死的不會卡在劍上；衝到一半被打死的也不會把人拉住
	var frail: Dictionary = run.call(15, {}, [[0, 3.0], [0, 6.0]], 10.0)
	ok(frail.l.all(func(o): return not o.e.alive()) and frail.run > 9.0, "撞死的野豬把貫月擋住了：衝了 %.1f 公尺" % frail.run)
	# 岩壁：找一段走不過去的牆，站在前面往牆衝。停下來直接捅、力道算滿、敵人不會被頂進牆裡、光不會順著牆翹起來
	var way := Vector2.DOWN
	var edge: Vector2 = w.center() + way * reach.call(w.center(), way, 40.0)
	ok(edge.y < 45.0, "試招場前面沒有岩壁")
	for lone in [false, true]:
		var hit: Dictionary = run.call(10, {}, [] if lone else [[0, 2.6]], 99999.0, edge - way * 6.0, way)
		ok(hit.go < 0.45 and hit.seen == [0, 1, 2] and hit.beam < 5.0 and is_equal_approx(hit.big, 0.6), "貫月撞上岩壁（%s）該停下來直接捅，力道算滿：衝了 %.2f 秒、光 %.1f 公尺、多 %.1f 成" % ["沒有敵人" if lone else "頂著野豬", hit.go, hit.beam, hit.big * 10.0])
		ok(hit.tilt < 1.8, "貫月貼著岩壁，光順著牆翹了 %.1f 公尺高" % hit.tilt)
		if not lone:
			var o: Dictionary = hit.l[0]
			ok(o.each.size() == 2 and (o.e.pos - edge).dot(way) < 0.5, "貫月不能把野豬頂進岩壁裡：%s、超過牆面 %.1f 公尺" % [o.each, (o.e.pos - edge).dot(way)])
	for far in range(8, 20):      # 離牆遠近都試，光都不能翹起來
		var hit: Dictionary = run.call(15, {}, [], 99999.0, edge - way * far, way)
		ok(hit.tilt < 1.8, "貫月離岩壁 %d 公尺放，光順著牆翹了 %.1f 公尺高" % [far, hit.tilt])
	# 別人放的：自己這邊看得到，但是不扣血、不移動敵人、不晃畫面
	only("m-ring", 15, {"m-flow": 5})
	f.clear()
	var e = foe("boar", 1.8)
	e.max_hp = 99999.0
	e.hp = 99999.0
	p.remote = true
	p.art = "m-ring"      # 別人正在放：招式名稱會跟著他的狀態一起送來，被打斷就變成空的
	p.mp = 50.0
	w.shake = 0.0
	w._hold = 0.0
	var at0: Vector2 = e.pos
	f.lunges.add(p, p.ctx, {"k": "run", "T": 0.4, "reach": 1.75, "w": 1.1, "dmg": 40.0, "el": "moon"})
	var lit := false
	for k in 12:
		f.lunges.step(1.0 / 30.0)
		lit = lit or f.lunges.l.any(func(o): return o.at.size() > 3)
	f.lunges.add(p, p.ctx, {"k": "thrust", "r": 5.0, "w": 0.9, "dmg": 150.0, "load": 0.2, "el": "moon", "erupt": {"dmg": 120.0, "el": "moon"}})
	for k in 50:
		f.lunges.step(1.0 / 30.0)
		f.rubble.step(1.0 / 30.0)
	ok(lit and e.pos == at0 and e.hp == 99999.0 and w.shake == 0.0 and w._hold <= 0.0 and p.mp == 50.0 and f.lunges.l.is_empty() and f.lunges.pins.is_empty(), "別人放貫月，自己這邊把敵人推了 %.1f 公尺、扣 %.0f、晃 %.1f、頓 %.2f、魔力 %.0f" % [e.pos.distance_to(at0), 99999.0 - e.hp, w.shake, w._hold, p.mp])
	p.remote = false
	# 衝到一半被清場或離線：頂著的敵人放得下來
	for how in ["清場", "離線", "野豬被別人打死"]:
		p.set_state("idle")
		only("m-ring", 5, {})
		f.clear()
		e = foe("boar", 3.0)
		e.max_hp = 99999.0
		e.hp = 99999.0
		cast("m-ring")
		tick(17)
		ok(f.lunges.l.any(func(o): return not o.got.is_empty()), "貫月衝到一半，沒有頂著野豬")
		if how == "清場":
			f.clear()
		elif how == "離線":
			w.players.erase(p)
		else:
			e.die({"dir": p.dir, "src": p})
			var lay: Vector2 = e.pos
			tick(8)
			ok(e.pos.distance_to(lay) < 0.9, "野豬死了還被劍尖頂著走了 %.1f 公尺" % e.pos.distance_to(lay))
			continue
		for k in 90:      # 暈眩最多 2.7 秒
			f.lunges.step(1.0 / 30.0)
			e.step(1.0 / 30.0)
		ok(f.lunges.l.is_empty() and not e.stun_state(), "貫月衝到一半%s，野豬還卡著（%s）" % [how, e.state])
		if how == "離線":
			w.players.append(p)
	p.set_state("idle")
	f.clear()

## 借月：把重劍插進地裡當牆，擋下的力道一把掄回去，將對方整隻轟飛。立著劍不能走，沒等到人出手就白費；一道飛出去的劍氣都沒有
func _case_borrow() -> void:
	var p = main.player
	var w = main.world
	var f: ArtFx = w.fxs
	# 敵人放在 [往右幾公尺, 往前幾公尺, 哪一種（預設野豬）]，第 who 隻在立劍 0.5 秒後出手，傷害 dmg（0 是都不出手）。被砍中之前釘在原地
	var run := func(lv: int, on: Dictionary, at: Array, who: int = 0, dmg: float = 30.0, frail: float = 99999.0) -> Dictionary:
		only("m-borrow", lv, on)
		f.clear()
		p.moons.clear()
		foe("boar", 30.0).root().queue_free()
		w.enemies.clear()
		w.sandbox.god = false
		p.hp = p.profile.max_hp()
		var from: Vector2 = p.pos
		var face: Vector2 = p.dir
		var l := []
		for q in at:
			var e = w.add_enemy(w.make_enemy(q[2] if q.size() > 2 else "boar", from + Vector2(-face.y, face.x) * q[0] + face * q[1], 0))
			e.max_hp = 99999.0
			e.hp = frail
			l.append({"e": e, "at": e.pos, "last": e.hp, "each": [], "when": [], "up": 0.0, "far": 0.0, "way": Vector2.ZERO, "spin": 0.0})
		cast("m-borrow")
		var r := {"l": l, "T": 0.0, "walk": 0.0, "turn": 0.0, "back": 0.0, "bare": 0, "seen": [], "hit": -1.0, "moons": 0, "lost": 0.0, "pool": 0, "glow": 0, "feet": 0, "dir": face, "reel": []}
		var stood := Vector2.ZERO
		for k in 200:
			for o in l:
				o.e.cd = 9.0      # 自己不出手，只照上面排好的時間打
				if o.each.is_empty():
					o.e.push = Vector2.ZERO
					o.e.pos = o.at
			if p.art != "":
				p.ctx["crit"] = 0.0
			var wait: bool = p.art != "" and p._i == 0
			p.input.move = Vector2(0.8, 1) if wait else Vector2.ZERO
			p.input.roll = 0.28 if wait and p.t < 1.4 else 0.0
			if wait and dmg > 0.0 and p.t >= 0.5:
				stood = p.pos
				r.hit = r.T
				p.inv = 0.0
				p.take_hit({"dmg": dmg, "dir": (p.pos - l[who].e.pos).normalized(), "src": l[who].e})
			tick()
			if p.art != "":
				r.T += 1.0 / 30.0
				if not r.seen.has(p._i):
					r.seen.append(p._i)
				if p._i == 0:
					r.walk = maxf(r.walk, p.pos.distance_to(from))
				elif p._i == 1:
					r.dir = p.dir
					r.reel = l.map(func(o): return o.e.stun_state())
					r.back = maxf(r.back, (stood - p.pos).dot(p.dir))
					r.feet = maxi(r.feet, f.rubble.plows.size())
				if p._i == 1 or p._i == 2 and p.t < 0.7:
					r.bare += int(p.inv <= 0.0)
				r.glow = maxi(r.glow, f.hurls.pools.filter(func(o): return o.in).size())
			r.pool = maxi(r.pool, f.hurls.pools.size())
			r.moons = maxi(r.moons, p.moons.size())
			ok(f._l.wave.is_empty() and f._l.shot.is_empty(), "借月第 %d 級放出會飛的東西" % lv)
			for o in l:
				if o.e.hp < o.last:
					o.each.append(roundf(o.last - o.e.hp))
					o.when.append(snappedf(r.T, 0.01))
				o.last = o.e.hp
				o.up = maxf(o.up, o.e.hover)
				o.spin = maxf(o.spin, o.e.root().basis.y.angle_to(Vector3.UP) if o.e.hover > 0.2 else 0.0)
				if o.e.pos.distance_to(o.at) > o.far:
					o.far = o.e.pos.distance_to(o.at)
					o.way = (o.e.pos - o.at).normalized()
		p.input.move = Vector2.ZERO
		r.lost = p.profile.max_hp() - p.hp
		w.sandbox.god = true
		p.hp = p.profile.max_hp()
		p.moons.clear()
		return r
	var cut := func(r: Dictionary) -> Array: return r.l.map(func(o): return o.each.size())
	# 前面與旁邊的被一刀砍中、整隻轟飛、落地再痛一次；背後與太遠的打不到
	var l1: Dictionary = run.call(1, {}, [[0, 2.0], [2.4, 1.8], [0, -2.8], [-3.0, 7.5]])
	var a: Dictionary = l1.l[0]
	ok(cut.call(l1) == [2, 2, 0, 0] and l1.seen == [0, 1, 2], "借月第 1 級該砍中前面與旁邊、各再摔一次：%s、動作 %s" % [l1.l.map(func(o): return o.each), l1.seen])
	ok(a.far > 4.0 and a.up > 0.4 and a.spin > 0.8 and absf(a.way.angle_to(l1.dir)) < 0.35, "借月該把野豬順著劍的方向整隻轟飛：飛了 %.1f 公尺、離地 %.1f、翻了 %.1f 弧度、偏了 %.2f 弧度" % [a.far, a.up, a.spin, a.way.angle_to(l1.dir)])
	ok(a.each[0] > a.each[1] * 2.5 and a.when[1] - a.when[0] > 0.25, "借月那一刀該比摔下來痛得多，而且先後分得開：%s、第 %s 秒" % [a.each, a.when])
	# 代價：立劍不能走也不能翻滾。擋下之後被推著往後退，再用全身的力氣掄回去，這段時間打不到
	ok(l1.walk < 0.05 and l1.lost == 0.0 and l1.bare == 0, "借月立劍時走了 %.2f 公尺、少了 %.0f 血、還手時有 %d 格打得到" % [l1.walk, l1.lost, l1.bare])
	ok(l1.back > 0.5 and l1.back < 1.5 and l1.feet >= 2 and a.when[0] - l1.hit > 0.4, "借月擋下之後該被推著往後犁：退了 %.2f 公尺、腳下 %d 道、隔 %.2f 秒才還手" % [l1.back, l1.feet, a.when[0] - l1.hit])
	ok(l1.pool == 1 and l1.glow == 1 and f.hurls.pools.is_empty(), "借月腳下的月光該被吸進劍裡：%d 圈、吸進去 %d 圈、還剩 %d 圈" % [l1.pool, l1.glow, f.hurls.pools.size()])
	# 強項：四面八方都擋得下，誰打的就轉過去還給誰
	for q in [[0, -2.0], [2.0, 0], [-2.0, 0]]:
		var r: Dictionary = run.call(1, {}, [q])
		var o: Dictionary = r.l[0]
		ok(r.lost == 0.0 and r.seen == [0, 1, 2] and o.each.size() == 2 and o.far > 4.0 and absf(o.way.angle_to((o.at - p.pos).normalized())) < 0.7, "借月擋 %s 來的：少了 %.0f 血、動作 %s、還了 %s、飛 %.1f 公尺" % [q, r.lost, r.seen, o.each, o.far])
	# 正對著一隻，背後那隻打過來：一樣擋得下，轉過去掄的是背後那隻；出手的站不穩，沒出手的不受影響
	var rear: Dictionary = run.call(1, {}, [[0, 2.0], [0.4, -2.6]], 1)
	ok(rear.lost == 0.0 and cut.call(rear) == [0, 2] and rear.reel == [false, true], "借月正對一隻、背後那隻出手：少了 %.0f 血、%s、站不穩 %s" % [rear.lost, rear.l.map(func(o): return o.each), rear.reel])
	# 沒等到人出手：不管幾級都誰也打不到，還要花時間把劍拔出來
	for lv in [1, 15]:
		var none: Dictionary = run.call(lv, {}, [[0, 2.0]], 0, 0.0)
		ok(cut.call(none) == [0] and none.seen == [0, 3] and none.T > 2.2 and none.glow == 0 and none.walk < 0.05, "借月第 %d 級沒等到對方出手：打了 %s、動作 %s、花 %.2f 秒、走了 %.2f 公尺" % [lv, cut.call(none), none.seen, none.T, none.walk])
	# 第 5 級掃得更遠、更開
	var far := func(lv: int, q: Array) -> int: return run.call(lv, {}, [[0, 2.0], q]).l[1].each.size()
	ok(far.call(1, [0.6, 4.4]) == 0 and far.call(5, [0.6, 4.4]) == 2, "借月第 5 級該掃得更遠：%d 下對 %d 下" % [far.call(1, [0.6, 4.4]), far.call(5, [0.6, 4.4])])
	ok(far.call(1, [2.6, -1.0]) == 0 and far.call(5, [2.6, -1.0]) == 2, "借月第 5 級該掃得更開：%d 下對 %d 下" % [far.call(1, [2.6, -1.0]), far.call(5, [2.6, -1.0])])
	# 第 10 級被轟飛的一路撞倒後面的；摔下來砸出一個坑，坑邊的也會痛
	var pin: Dictionary = run.call(10, {}, [[0, 2.0], [0, 6.6]])
	var no: Dictionary = run.call(5, {}, [[0, 2.0], [0, 6.6]])
	ok(pin.l[1].each.size() >= 1 and pin.l[1].far > 1.0 and no.l[1].each.is_empty(), "借月第 10 級該撞倒後面的：%s、推了 %.1f 公尺；第 5 級 %s" % [pin.l[1].each, pin.l[1].far, no.l[1].each])
	ok(pin.l[0].each.size() == 2 and pin.l[0].each[1] > a.each[1] * 2.5, "借月第 10 級摔下來該更痛：%s 對 %s" % [pin.l[0].each, a.each])
	var land: Vector2 = pin.l[0].at + pin.l[0].way * pin.l[0].far - p.pos
	var hole: Dictionary = run.call(10, {}, [[0, 2.0], [2.3, 10.0], [-2.3, 9.0]])
	ok(hole.l.slice(1).any(func(o): return not o.each.is_empty()), "借月第 10 級摔出來的坑沒有打到旁邊的：%s（落在前方 %.1f 公尺）" % [hole.l.map(func(o): return o.each), land.length()])
	# 第 15 級對方打得愈重還得愈重；第 10 級以前都一樣
	var blow := func(lv: int, dmg: float) -> float:
		var s := 0.0
		for k in 3:
			s += run.call(lv, {}, [[0, 2.0]], 0, dmg).l[0].each[0]
		return s
	var up15: float = blow.call(15, 40.0) / blow.call(15, 10.0)
	var up10: float = blow.call(10, 40.0) / blow.call(10, 10.0)
	ok(up15 > 1.2 and absf(up10 - 1.0) < 0.1, "借月第 15 級該把對方的力道一起還回去：挨 40 比挨 10 多 %.2f 倍，第 10 級 %.2f 倍" % [up15, up10])
	# 頭目太重飛不起來：被推得往後滑，停下來再痛一次
	var big: Dictionary = run.call(10, {}, [[0, 2.8, "bear"]])
	var b: Dictionary = big.l[0]
	ok(b.up < 0.1 and b.each.size() == 2 and b.far > 0.5 and b.far < 3.0 and b.when[1] - b.when[0] > 0.2, "巨熊太重飛不起來，但是該被推開、痛兩次：離地 %.1f、%s、推了 %.1f 公尺" % [b.up, b.each, b.far])
	# 一刀斃命的一樣整隻飛出去，再掉回地上
	var last: Dictionary = run.call(1, {}, [[0, 2.0]], 0, 30.0, 20.0)
	ok(last.l[0].far > 3.0 and last.l[0].up > 0.3 and last.l[0].e.hover <= 0.0 and f.hurls.l.is_empty(), "借月一刀斃命的該飛出去再落地：飛 %.1f 公尺、離地 %.1f、停在 %.1f" % [last.l[0].far, last.l[0].up, last.l[0].e.hover])
	# 被動：長鋒掃得更遠、穿月愈砍愈痛、殘輪多出月刃、月影不多砍
	ok(run.call(1, {"m-long": 5}, [[0, 2.0], [0.6, 4.4]]).l[1].each.size() == 2, "長鋒沒有讓借月掃得更遠")
	var row := [[0, 2.0], [1.3, 1.9], [-1.3, 1.9], [2.2, 1.6], [-2.2, 1.6]]
	var sum := func(on: Dictionary) -> float: return run.call(1, on, row).l.reduce(func(s, o): return s + (o.each[0] if not o.each.is_empty() else 0.0), 0.0)
	var t0: float = sum.call({})
	var t1: float = sum.call({"m-thru": 5})
	ok(t1 > t0 * 1.08, "穿月沒有讓借月愈砍愈痛：%.0f → %.0f" % [t0, t1])
	ok(cut.call(run.call(1, {"m-apex": 5}, [[0, 2.0]])) == [2], "月影不該讓借月多砍")
	ok(run.call(1, {"m-round": 5}, [[0, 2.0]]).moons >= 1, "借月近身砍中，殘輪沒有多出月刃")
	# 撞上岩壁就停在那裡摔下來，不會穿過去、也不會卡在半空
	only("m-borrow", 10, {})
	f.clear()
	var e = foe("boar", 2.0)
	e.max_hp = 99999.0
	e.hp = 99999.0
	var wall := e.pos as Vector2
	var side := Vector2.RIGHT
	for k in 400:      # 往右走到走不過去的地方
		var was: Vector2 = e.pos
		e.shift(was + side * 0.2)
		if (e.pos - was).dot(side) < 0.05:
			break
	wall = e.pos
	e.pos = wall - side * 1.5
	p.pos = wall - side * 3.5
	p.dir = side
	var h0: float = e.hp
	w.ails.afflict(e, {"lift": 4.2}, side, p)
	f.hurls.add(p, p.ctx, {"v": 14.0, "drop": {"dmg": 40.0}}, e, side)
	var most := 0.0
	for k in 60:
		f.hurls.step(1.0 / 30.0)
		w.ails.step(1.0 / 30.0)
		most = maxf(most, (e.pos - wall).dot(side))
	ok(most < 0.4 and e.hp < h0 and e.hover <= 0.0 and f.hurls.l.is_empty(), "撞上岩壁該停下來摔一下：穿過去 %.1f 公尺、痛 %.0f、停在 %.1f 公尺高" % [most, h0 - e.hp, e.hover])
	# 別人放的：自己的畫面不晃、不頓，敵人不由自己這邊移動也不扣血；光與坑還是看得到
	only("m-borrow", 15, {"m-flow": 5})
	f.clear()
	e = foe("boar", 2.0)
	e.max_hp = 99999.0
	e.hp = 99999.0
	h0 = e.hp
	p.remote = true
	p.mp = 50.0
	w.shake = 0.0
	w._hold = 0.0
	f.rush = 0.0
	var at: Vector2 = e.pos
	f.hurls.pool(p, {"r": 1.9, "T": 0.5})
	f.hurls.add(p, p.ctx, {"v": 14.0, "ram": {"dmg": 90.0}, "drop": {"dmg": 110.0, "r": 2.4}}, e, p.dir)
	var lit := false
	for k in 60:
		f.hurls.step(1.0 / 30.0)
		f.rubble.step(1.0 / 30.0)
		lit = lit or not f.hurls.pools.is_empty()
	ok(lit and e.pos == at and e.hp == h0 and w.shake == 0.0 and w._hold <= 0.0 and f.rush == 0.0 and p.mp == 50.0 and f.hurls.l.is_empty() and f.hurls.pools.is_empty(), "別人放借月，自己這邊把敵人推了 %.1f 公尺、扣 %.0f、晃 %.2f、頓 %.2f 秒" % [e.pos.distance_to(at), h0 - e.hp, w.shake, w._hold])
	p.remote = false
	# 別人房間裡的敵人：請房主讓牠站不穩，自己這邊不改牠的狀態
	e.ghost = true
	var st: String = e.state
	e.reel()
	ok(e.state == st, "別人房間裡的野豬，擋下之後自己這邊就改成 %s" % e.state)
	e.ghost = false
	e.react("reel")
	ok(e.stun_state(), "房主收到隊友用借月擋下，野豬沒有站不穩（%s）" % e.state)
	# 立劍時被打倒、離線、回標題：月光不會留在地上，飛到一半的也落得下來
	for how in ["倒下", "離線", "回標題"]:
		p.set_state("idle")
		only("m-borrow", 10, {})
		f.clear()
		e = foe("boar", 2.0)
		e.hp = 1.0
		cast("m-borrow")
		tick(10)
		ok(f.hurls.pools.size() == 1, "借月立劍時腳下沒有月光")
		e.die({"dir": p.dir, "src": p})
		f.hurls.add(p, p.ctx, {"v": 12.0, "drop": {"dmg": 40.0}}, e, p.dir)
		tick(3)
		ok(e.hover > 0.2, "一刀斃命的沒有飛起來（%.2f）" % e.hover)
		if how == "回標題":
			f.clear()
		elif how == "離線":
			w.players.erase(p)
			for k in 60:
				f.hurls.step(1.0 / 30.0)
			w.players.append(p)
		else:
			p.set_state("down")
			tick(60)
		ok(f.hurls.pools.is_empty() and f.hurls.l.is_empty() and e.hover <= 0.0, "立劍時%s，還剩 %d 圈月光、%d 隻在飛、停在 %.1f 公尺高" % [how, f.hurls.pools.size(), f.hurls.l.size(), e.hover])
	f.clear()
	p.set_state("idle")
	w.shake = 0.0

## 揮砍時刃口要走在前面，不能拿劍面去拍。照遊戲真正的姿勢流程擺出來，量劍身走的方向有多少落在刃口上（1 是正好用刃砍，0 是整片拍過去）
func _edge(ws: Array, show: bool = false) -> void:
	var p = main.player
	for w in ws:
		if not w in ["dao", "sword", "greatsword", "dagger"]:
			continue
		var l := {}
		var def: Dictionary = Weapons.DEFS[w]
		for a in def.light + def.heavy:
			l[_edge_key(a)] = [a, "普攻與重擊"]
		for id in Arts.W[w].order:
			for a in Arts.art(w, id).get("seq", []):
				if not a.get("blunt", false) and not a.get("half", false) and (a.get("anim", "") in Swings.CUTS + Swings.HEFT or a.get("pose", "") == "whirl"):
					var k := _edge_key(a)
					if not l.has(k):
						l[k] = [a, Arts.node(w, id).name]
		var g := grow()
		g.main = w
		g.of(w).off = "dagger" if w == "dagger" else ""
		g.touch()
		p.refresh_equipment()
		for k in l:
			var stab: bool = l[k][0].get("anim", "") in Swings.STAB
			var r := _edge_of(p, w, l[k][0], stab)
			if show:
				print("%-10s %-18s %.2f　%s" % [w, k, r, l[k][1]])
			ok(r > 0.80, "%s 的「%s」（%s）%s沒有走在前面（%.2f）" % [def.name, l[k][1], k, "捅出去時劍尖" if stab else "揮出去時刃口", r])

func _edge_key(a: Dictionary) -> String:
	return a.get("anim", a.get("pose", "")) + ("・轉%d" % a.spin if a.has("spin") else "") + ("・左" if a.get("left", false) else "")

func _edge_of(p, w: String, a: Dictionary, stab: bool = false) -> float:
	p.set_state("idle")
	p.armed = true
	for i in 20:
		HeroAnim.apply(p, 1.0 / 60.0)
	var cut: bool = a.has("anim")
	if cut:
		p.atk = a
		p.state = "atk"
	else:
		p.cur = a
		p.state = "art"
	p.t = 0.0
	var dt := 1.0 / 240.0
	var t0: float = a.a0 if cut else 0.2
	var t1: float = a.a1 if cut else 0.8
	var last := Vector3.ZERO
	var good := 0.0
	var all := 0.0
	var b: Body = p.body
	while p.t < t1:
		p.t += dt
		HeroAnim.apply(p, dt)
		var x: Transform3D = Transform3D(Basis(Vector3.UP, b.spin)) * b.T * b.grip[1 if a.get("left", false) else 0].transform
		var q: Vector3 = x * Vector3(0, 0, Hero.BLADE_LEN[w] * 0.75)
		if p.t > t0 + dt:
			var v := q - last
			if stab:      # 捅的要順著劍身往前走
				good += maxf(0.0, v.dot(x.basis.z.normalized()))
				all += v.length()
				last = q
				continue
			v -= x.basis.z.normalized() * v.dot(x.basis.z.normalized())
			good += absf(v.dot((x.basis.y if w == "dao" else x.basis.x).normalized()))
			all += v.length()
		last = q
	p.set_state("idle")
	return good / maxf(all, 1e-4)

func _case_grab() -> void:
	var p = main.player
	var w = main.world
	for id in Arts.moves("fist", 1) + ["f-forge"]:
		if not Arts.art("fist", id).seq.any(func(d): return d.has("hold")):
			continue
		for how in ["自己摔死", "別人打死"]:
			use("fist", id, 10)
			go()
			tick(5)
			var e = foe("wolf", 1.6)
			w.kills = 0
			e.hp = 20.0 if how == "自己摔死" else e.max_hp
			cast(id)
			var dead := -1
			var back := false
			for i in 240:
				tick()
				if how == "別人打死" and p.held == e and e.alive():
					e.apply_hit(9999, {"dir": Vector2.UP, "src": null})
				if not e.alive() and dead < 0:
					dead = i
				back = back or dead >= 0 and e.alive()
			ok(dead >= 0, "%s（%s）：敵人沒死" % [id, how])
			ok(not back, "%s（%s）：死掉的敵人又活過來" % [id, how])
			ok(w.kills == 1, "%s（%s）：一隻算了 %d 次" % [id, how, w.kills])
			clean(id)

## 沒耐力時放開重擊，不能每一格都射一發
func _case_tired() -> void:
	var p = main.player
	var l: Array = main.world.fxs._l.shot
	var l2: Array = main.world.fxs._l.wave
	for q in [["staff", ""], ["dao", "blade"], ["sword", "blade"], ["greatsword", "blade"]]:
		use(q[0], Growth.first(q[0]), 1)
		go()
		tick(5)
		if q[1] != "":
			for b in Arts.BUFF:
				if Arts.BUFF[b].has("blade"):
					p.buffs[b] = 99.0
					break
		var swings: int = p.combo_n
		var shots := 0
		for i in 300:
			p.input.attack = i % 19 < 17      # 比耐力回復得快
			for o in l + l2:
				o.old = true
			tick()
			shots += (l + l2).filter(func(o): return not o.has("old")).size()
		p.input.attack = false
		swings = p.combo_n - swings
		ok(swings > 5, "%s 重擊只出了 %d 下" % [q[0], swings])
		ok(shots <= swings, "%s 揮 %d 下卻射了 %d 發" % [q[0], swings, shots])
		print("重擊 %s：十秒 %d 下、%d 發" % [q[0], swings, shots])

## 次元斬也要吃被動、增益、標記；借勢時一按就是滿蓄
func _case_rift() -> void:
	var p = main.player
	var w = main.world
	var hit := func(perks: Array, mark: bool, hold: int) -> float:
		var sum := 0.0
		seed(11)      # 傷害有 ±8% 的亂數，每一組都用同一串才比得準
		for i in 6:
			use("ryohaku", "rift", 1)
			for k in perks:
				if k != "flow!":
					grow().stage[k] = 5
			grow().touch()
			go()
			tick(4)
			p.eye_on = "y-tear" in perks
			var e = w.enemies[0]
			if "flow!" in perks:
				p.buff("flow", 5.0)
			if mark:
				w.ails.afflict(e, {"mark": 9.0}, Vector2.ZERO, p)
			var h: float = e.hp
			var low := h
			main.input.ult = true
			tick(hold)
			main.input.ult = false
			for k in 150:
				tick()
				low = minf(low, e.hp)
			sum += h - low
		return sum / 6.0
	var bare: float = hit.call([], false, 50)
	var trained: float = hit.call(["y-tear", "y-eye", "y-keen", "y-fate"], false, 50)      # 張著魔眼 +25%、會心率 +15%
	var marked: float = hit.call([], true, 50)      # 不帶會心的被動，數字才不會跳
	var quick: float = hit.call([], false, 12)
	var flow: float = hit.call(["flow!"], false, 12)
	print("次元斬：沒被動 %d、被動點滿 %d、只加標記 %d；短蓄 %d、借勢短蓄 %d" % [bare, trained, marked, quick, flow])
	ok(trained > bare * 1.25, "次元斬沒吃到被動")
	ok(marked > bare * 1.1, "次元斬沒吃到標記")
	p.eye_on = false
	ok(flow > quick * 1.3 and flow > bare * 0.9, "借勢沒有讓次元斬直接滿蓄")
	ok(quick == 0.0, "次元斬沒蓄滿還是打出 %d 傷害" % quick)
	_rift_strict(p, w)
	var reach: Array = []      # 蓄滿之後按多久都一樣
	var seen: Array = []
	for hold in [48, 55, 90]:
		use("ryohaku", "rift", 1)
		go()
		tick(4)
		main.input.ult = true
		tick(hold)
		main.input.ult = false
		for k in 40:
			if p.iai_p == 0:
				tick()
		reach.append(w.rift._r)
		# 刀砍到地面的落點要真的貼著地
		for q in w.rift._hits.values():
			ok(absf(q.y - Forest.height(q.x, q.z)) < 0.25, "次元斬的刀痕落點離地 %.2f 公尺" % (q.y - Forest.height(q.x, q.z)))
		ok(w.rift._hits.size() >= 3, "次元斬只有 %d 刀砍到地面" % w.rift._hits.size())
		var a0: Vector3 = w.rift._axis[0][1].normalized()      # 起手那一刀不能又是一條橫跨畫面的水平線
		ok(absf(a0.y) > 0.3 and w.rift._axis[0][1].length() < 13.0, "次元斬起手又是一條橫線")
		ok(w.rift._floor.size() >= 12, "次元斬地面的細刀痕只有 %d 條" % w.rift._floor.size())
		for e in w.rift._laid + w.rift._floor:      # 地面上的刀痕要貼著地，不能浮起來或埋進土裡
			for k in 13:
				var q: Vector3 = e[0].lerp(e[1], k / 12.0)
				var gap: float = q.y - Forest.height(q.x, q.z)
				ok(gap > 0.0 and gap < 0.5, "次元斬的地面刀痕離地 %.2f 公尺" % gap)
		var side := [0, 0, 0, 0]      # 刀痕以自己為中心，前後左右都要有
		for e in w.rift._floor + w.rift._laid + w.rift._axis.map(func(q): return [q[0], q[0]]):
			var g: Vector3 = (e[0] + e[1]) * 0.5 - w.rift._field.position
			side[posmod(int(floorf(atan2(g.x, g.z) / (PI / 2))), 4)] += 1
		ok(side.min() >= 5, "次元斬的刀痕偏向一邊：四個方向各 %s 條" % [side])
		ok(w.rift._laid.size() >= 6, "次元斬貼地的刀只有 %d 刀" % w.rift._laid.size())
		for k in range(1, w.rift._laid.size()):      # 一刀接一刀，不能同時整批出現
			ok(w.rift._laid[k][2] > w.rift._laid[k - 1][2] + 0.02, "次元斬貼地的刀同時出現")
		ok(not seen.has(w.rift._laid[0]), "次元斬每次放都一樣")
		seen.append(w.rift._laid[0])
		Sfx.ear(p.ground(), Vector3.RIGHT)      # 耳朵在主角身上，遠近才算得對；沒設的話會當成太遠而不響
		var rang := Sfx.log.duplicate()
		var late := 0      # 招式結束後，碎掉的玻璃不能又冒出來
		for k in 200:
			tick()
			w.rift._drawn = -1      # 沒有畫面時不會真的拍照，當成已經拍好
			if p.state != "iai" and w.rift.visible and w.rift._pane.visible:
				late += 1
		# 收尾只能響一次
		var extra := []
		for n in Sfx.log:
			if Sfx.log[n] > rang.get(n, 0) and not n.begins_with("step") and not n.begins_with("mood"):
				extra.append("%s×%d" % [n, Sfx.log[n] - rang.get(n, 0)])
		extra.sort()
		ok(extra == ["iai_break×1", "iai_click×1", "iai_slide×1"], "次元斬收尾還有別的聲音：%s" % [extra])
		ok(late <= 1, "次元斬結束後玻璃還留了 %d 格" % late)
	print("次元斬範圍：按 1.6 秒 %.1f、1.8 秒 %.1f、3 秒 %.1f" % reach)
	ok(reach.min() == 15.0, "次元斬的範圍不該跟著按住的時間變")
	use("dao", "triple", 10)      # 收尾安靜只限次元斬，其他核心技能的命中聲要照響
	go()
	tick(90)
	Sfx.ear(p.ground(), Vector3.RIGHT)
	var cuts: int = Sfx.log.get("cut", 0) + Sfx.log.get("cut2", 0)
	p.press("triple")
	for k in 90:
		tick()
	ok(Sfx.log.get("cut", 0) + Sfx.log.get("cut2", 0) > cuts, "三連雷步打中了卻沒有命中聲")
	reseed()      # 原本是 randomize()：後面沒有自己設種子的測試每次抽到的都不同，箭雨、刀痕落點剛好偏一點就會沒過

## 蓄力的地面範圍：空地鋪滿 15 公尺，碰到岩壁停在牆腳，不能爬上去
func _case_field() -> void:
	var f := RiftField.new()
	main.world.add_child(f)
	var spots := [Vector2(2, 25.5), Vector2(2, 40), Vector2(2, 33), Vector2(-12, 38), Vector2(30, 28), Vector2(-34, 20), Vector2(2, 44), Cave.ARENA, Cave.ARENA + Vector2(0, -12), Vector2(-20, 10), Vector2(38, 14)]
	for q in spots:
		var t0 := Time.get_ticks_usec()
		f.open(Forest.ground(q.x, q.y), 15.0)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		var near := 15.0
		var steep := 0.0
		for i in 56:
			near = minf(near, f.edge[i])
			for j in 14:
				var a: Vector3 = f._v[j * 57 + i]
				var b: Vector3 = f._v[(j + 1) * 57 + i]
				var d := Vector2(b.x - a.x, b.z - a.z).length()
				if d > 0.3:
					steep = maxf(steep, absf(b.y - a.y) / d)
		print("範圍 %s：最近 %.1f 公尺、最陡 %.2f、%.1f 毫秒" % [q, near, steep, ms])
		ok(steep < 1.45, "次元斬的地面範圍在 %s 爬上牆（坡度 %.1f）" % [q, steep])
	f.open(Forest.ground(2, 25.5), 15.0)
	ok(Array(f.edge).min() > 14.9, "空地上的範圍沒有鋪滿 15 公尺")
	f.open(Forest.ground(2, 40), 15.0)
	ok(f.edge[14] < 1.8 and f.edge[14] > 0.8, "正對岩壁 1.6 公尺，範圍卻鋪到 %.1f 公尺" % f.edge[14])
	f.free()

## 次元斬：劍勢要滿、蓄滿後放開才出手；沒滿就鬆手或被打斷就是施放失敗
func _rift_strict(p, w) -> void:
	use("ryohaku", "rift", 1)      # 一直按著不會自己出手，放開才出
	go()
	tick(4)
	main.input.ult = true
	tick(80)
	ok(p.state == "iai" and p.iai_p == 0 and p.iai_c >= 1.0, "次元斬還沒放開就出手")
	main.input.ult = false
	tick(2)
	ok(p.state == "iai" and p.iai_p == 1, "次元斬蓄滿後放開沒有出手")
	tick(140)
	var core: bool = w.sandbox.core
	w.sandbox.core = false
	use("ryohaku", "rift", 1)      # 劍勢沒滿：按了沒反應
	go()
	tick(4)
	p.ult = p.core_cost() - 5.0
	main.input.ult = true
	tick(3)
	main.input.ult = false
	ok(p.state != "iai", "劍勢沒滿也放得出次元斬")
	for how in ["鬆手", "差一點", "挨打", "翻滾"]:      # 蓄力中斷：不出手，劍勢扣一半
		use("ryohaku", "rift", 1)
		go()
		tick(4)
		main.input.ult = true
		tick(42 if how == "差一點" else 12)
		ok(p.state == "iai" and p.iai_p == 0, "次元斬沒有開始蓄力")
		var had: float = p.ult
		if how == "翻滾":
			main.input.roll = 0.2
		elif how == "挨打":
			p.inv = 0.0
			p.take_hit({"dmg": 1.0, "dir": Vector2(0, 1), "src": w.enemies[0]})
		else:
			main.input.ult = false
		tick(1)
		ok(absf(p.ult - had * 0.5) < 1.0, "次元斬%s，劍勢從 %.0f 變成 %.0f" % [how, had, p.ult])
		main.input.ult = false
		var fired := false
		for k in 60:
			tick()
			fired = fired or p.state == "iai"
		ok(not fired, "次元斬中斷了還是放出來")
	w.sandbox.core = core

## 舊存檔與壞掉的存檔：能救的都要留下來
func _case_saves() -> void:
	var load_ := func(d: Dictionary) -> PlayerProfile:
		var pf := PlayerProfile.hero()
		pf.from_dict(JSON.parse_string(JSON.stringify(d)))
		return pf
	var a: PlayerProfile = load_.call({"level": 7, "bag": {"musket": 1, "crossbow": 1}, "coin": 0, "slots": ["musket", "crossbow"]})
	ok(a.weapon() == "dao" and a.growth.lv("dao") == 7, "兩把武器都沒了的舊存檔：%s 熟練度 %d，角色 %d 級" % [a.weapon(), a.growth.lv(a.weapon()), a.level])
	for q in [["dao", ""], ["sword", "shield"]]:
		a = load_.call({"level": 9, "bag": {"dao": 1, "sword": 1, "bow": 1, "shield": 1}, "coin": 0, "slots": [q[0], "bow"], "active": 0, "shield_on": true})
		ok(a.off() == q[1] and a.growth.slots()[0] == Growth.first(q[0]) and a.growth.fits(a.growth.slots()[0]), "拿著盾的舊存檔 %s：副手「%s」、格子 %s" % [q[0], a.off(), a.growth.slots()])
	# 一個欄位壞掉，其他的都要在
	var good := {"lv": 40, "xp": 5, "job": 1, "got": {"iai": 3, "d-pace": 2}, "slots": ["iai", "", "", ""], "core": "triple", "off": ""}
	for k in good:
		for bad in [null, "壞掉", [1], {"a": 1}]:
			if typeof(bad) == typeof(good[k]) and k != "slots" and k != "got":
				continue
			var d := good.duplicate(true)
			d[k] = bad
			a = load_.call({"level": 12, "coin": 77, "bag": {"dao": 1, "sword": 1}, "growth": {"main": "sword", "data": {"dao": d, "sword": {"lv": 22, "xp": 0, "job": -1, "got": {}, "slots": [], "core": "", "off": "shield"}}}})
			var g := a.growth
			ok(g.lv("sword") == 22 and g.main == "sword" and a.level == 12 and a.coin == 77, "刀的 %s 是 %s 時，其他資料也不見了（單手劍 %d、角色 %d）" % [k, bad, g.lv("sword"), a.level])
			ok(k == "lv" or g.lv("dao") == 40, "刀的 %s 是 %s 時，熟練度變成 %d" % [k, bad, g.lv("dao")])
	for k in ["level", "xp", "attr_pts", "attrs", "coin", "name", "bag"]:
		for bad in [null, [1], {"dao": null}]:
			var d := {"name": "測試", "level": 12, "xp": 3, "attr_pts": 4, "attrs": {"str": 5}, "coin": 77, "bag": {"dao": 1, "arrow": 9}, "growth": {"main": "dao", "data": {"dao": good.duplicate(true)}}}
			d[k] = bad
			a = load_.call(d)
			ok(a.growth.lv("dao") == 40 and (k == "level" or a.level == 12) and (k == "attrs" or a.attrs.str == 5) and a.owns(a.weapon()), "存檔的 %s 是 %s 時，其他資料也不見了（刀 %d、角色 %d）" % [k, bad, a.growth.lv("dao"), a.level])

	# 寫檔：先寫在旁邊再換過去，換完旁邊那份不能留著，也要能蓋掉前一次的
	var path: String = Game._path
	Game._path = "user://case.json"
	for c in [5, 6]:
		Game.profiles[0].coin = c
		Game.save_all()
		var x = JSON.parse_string(FileAccess.get_file_as_string(Game._path))
		ok(x is Dictionary and x.version == Game.VERSION and x.profile.coin == c and not FileAccess.file_exists(Game._path + ".new"), "存檔沒有寫好")
	# 0.10 以前的按鍵不一樣，自訂位置會壓到新按鍵：讀舊存檔時重新用預設排法。新存檔的要留著，壞掉的跳過
	var put := func(profile: Dictionary, layout: Dictionary) -> void:
		var f := FileAccess.open(Game._path, FileAccess.WRITE)
		f.store_string(JSON.stringify({"version": "x", "profile": profile, "settings": {"layout": layout}}))
		f.close()
		Game.load_all()
	var mine := {"attack": [0.5, 0.5, 1.2]}
	put.call({"level": 7, "bag": {"dao": 1, "bow": 1}, "coin": 0, "slots": ["dao", "bow"]}, mine)
	ok(Game.settings.layout.is_empty(), "舊存檔的按鍵位置還留著：%s" % Game.settings.layout)
	put.call(PlayerProfile.hero().to_dict(), {"attack": [0.5, 0.5, 1.2], "block": null, "roll": [1], "jump": ["a", {}, null], "stick": "x"})
	var t: TouchControls = main.touch
	t.layout(Vector2(1000, 500), 12)
	ok(t._btn.attack.c.is_equal_approx(Vector2(500, 250)) and t._btn.jump.c.x > 500.0 and t._scale_of("jump") == 1.0, "按鍵位置：攻擊 %s、跳躍 %s" % [t._btn.attack.c, t._btn.get("jump")])
	Game.settings.layout = {}
	t.layout(main._area, main._fs)
	DirAccess.remove_absolute(Game._path)
	Game._path = path

## 換副手再換回來，格子裡的招要原封不動；帶不了的時候按下去要說原因
func _case_swap() -> void:
	var p = main.player
	use("dao", "iai", 10)
	var g := grow()
	g.set_off("")
	for i in 4:
		g.put(i, ["iai", "noto", "lift", "after"][i])
	g.set_core("flash")
	var was: Array = g.slots().duplicate()
	g.set_off("shield")
	go()
	tick(4)
	p.press_slot(0)
	tick(3)
	ok(p.art == "", "拿著盾還能拔刀")
	ok(p.blocked("iai") != "" and p.blocked("lift") == "", "拿著盾：拔刀「%s」、挑斬「%s」" % [p.blocked("iai"), p.blocked("lift")])
	main.input.ult = true
	tick(3)
	main.input.ult = false
	ok(p.art == "" and p.state != "iai", "拿著盾還能放一閃")
	g.set_off("")
	ok(g.slots() == was and g.core() == "flash", "換副手再換回來，格子變成 %s、核心 %s" % [g.slots(), g.core()])

## 雙手劍，全部被動與動作歸零，只打開 on 裡的 {id: 等級}
func only(id: String, lv: int, on: Dictionary, alt: int = -1) -> void:
	use("greatsword", id, lv, alt)
	for k in on:
		grow().stage[k] = on[k]
	grow().touch()
	go()
	tick(4)
	main.player.mp = 100.0
	main.player.st = main.player.profile.max_st()

## 通用頁的四種動作：學了才有，沒學照舊
## 刀光的顏色：刀是銀白，其他武器是月色的藍；附了屬性就用屬性的顏色，特效擦得乾淨
func _case_tint() -> void:
	var p = main.player
	for w in ["dao", "sword", "greatsword", "spear", "dagger"]:
		use(w, Arts.W[w].order.filter(func(k): return Arts.node(w, k).kind == "a")[0], 1)
		go()
		tick(4)
		for e in main.world.enemies:
			e.pos = p.pos + Vector2(0, 1.6)
		p.input.attack = true
		tick(2)
		p.input.attack = false
		var most := 0
		for k in 20:
			tick()
			most = maxi(most, p.trail._p.size())
		ok(most > 1, "%s揮砍沒有刀光" % w)
		ok(p.trail.color() == (Flare.SILVER if w == "dao" else Reap.GLOW), "%s的刀光顏色不對" % w)
		p._tint("fire")
		ok(p.trail.color() == ArtFx.EL.fire[0], "%s附了火，刀光卻沒變色" % w)
		p._tint("")
	var f: Flare = main.world.fx.flare
	main.world.fx.impact(p.ground(), true, true)
	f.explode(p.ground(), 2.0)
	f.step(0.01)
	ok(f._am.get_surface_count() == 1, "命中與爆炸沒有畫出來")
	main.world.settle()
	ok(f._am.get_surface_count() == 0, "回標題時命中特效還留在畫面上")

func _case_basics() -> void:
	var p = main.player
	var i: PlayerInput = p.input
	for have in [0, 1]:
		var word: String = ["沒學", "學了"][have]
		# 衝刺斬：跑起來按攻擊
		only("g-sweep", 1, {"g-rush": have})
		tick(60)      # 上一輪的動作要先收完
		for e in main.world.enemies:
			e.pos = p.pos + Vector2(0, 30)
		i.cam_yaw = 0.0
		i.move = Vector2(0, 1)
		tick(20)
		i.attack = true
		tick(2)
		i.attack = false      # 放開才算輕擊，按住是蓄力
		tick(2)
		i.move = Vector2.ZERO
		ok(p.state == "atk" and (p.atk.get("name", "") == "衝刺斬") == (have == 1), "%s衝刺斬，跑步中攻擊是「%s」（%s）" % [word, p.atk.get("name", ""), p.state])
		tick(60)
		i.attack = true
		tick(2)
		i.attack = false
		tick(2)
		ok(p.state == "atk" and p.atk.get("name", "") != "衝刺斬", "站著攻擊也變成衝刺斬")
		# 連翻：第二次只耗一半，第三次不行
		only("g-sweep", 1, {"g-chain": have})
		var times := []
		var st0: float = p.st
		for k in 40:
			i.roll = 0.28
			var t0: float = p.t
			var was: String = p.state
			tick()
			if p.state == "roll" and (was != "roll" or p.t < t0):
				times.append(k)
		i.roll = 0.0
		ok(times.size() >= 2 and (times[1] - times[0] < 13) == (have == 1), "%s連翻，第二次翻滾隔了 %s 格" % [word, times])
		ok(have == 0 or times.size() < 3 or times[2] - times[1] > 13, "連翻可以一直翻下去：%s" % [times])
		ok(p.st < st0, "翻滾不耗耐力")
		# 受身與起身斬：被打倒的時候
		for q in [["g-tech", "roll"], ["g-rising", "atk"]]:
			only("g-sweep", 1, {q[0]: have})
			p.inv = 0.0
			p.take_hit({"dmg": 5.0, "dir": Vector2.DOWN, "src": main.world.enemies[0], "lv": 3})
			ok(p.state == "down", "沒有被打倒（%s）" % p.state)
			tick(2 if q[1] == "roll" else 10)
			for k in 3:
				if q[1] == "roll":
					i.roll = 0.28
				else:
					i.attack = true
				tick()
			i.attack = false
			i.roll = 0.0
			tick(2)
			ok((p.state == q[1]) == (have == 1), "%s %s，倒地時按下去變成 %s" % [word, q[0], p.state])
	# 體幹：爬起來比較快
	var up := func(k: int) -> int:
		only("g-sweep", 1, {"g-trunk": k})
		p.inv = 0.0
		p.take_hit({"dmg": 5.0, "dir": Vector2.DOWN, "src": main.world.enemies[0], "lv": 3})
		var n := 0
		while p.state == "down" and n < 200:
			tick()
			n += 1
		return n
	var a: int = up.call(0)
	var b: int = up.call(5)
	ok(b < a * 0.8, "體幹：爬起來要 %d 格，學滿 %d 格" % [a, b])

## 魔劍士容易漏掉的交界：倍率不重複乘、增益不留到下一把武器、推不進村莊、快結束時按鍵也照樣放
func _case_traps() -> void:
	var p = main.player
	var w = main.world
	var f: ArtFx = w.fxs
	var i: PlayerInput = p.input
	var swing := func():
		i.attack = true
		tick(2)
		i.attack = false
	# 近戰打倒敵人只回 8 點，核心只回 30 點，不能再乘上恢復速度
	only("m-half", 1, {"m-flow": 5})
	fx([["killmp", "", 8.0]])
	tick(60)
	var e = foe("boar", 1.6)
	e.hp = 1.0
	p.mp = 50.0
	swing.call()
	var most := 0.0
	for k in 20:
		var m0: float = p.mp
		tick()
		most = maxf(most, p.mp - m0)
	ok(not e.alive() and most > 7.9 and most < 9.0, "近戰打倒敵人那一格多了 %.1f 點魔力，該是 8 點加一點點自然恢復" % most)
	only("m-dance", 1, {})
	fx([["mpc", "", 20.0], ["coremp", "", 30.0]])
	tick(60)
	p.mp = 50.0
	p.ult = 100.0
	i.ult = true
	tick(2)
	i.ult = false
	tick()
	ok(p.art == "m-dance" and absf(p.mp - 64.0) < 1.0, "核心少耗兩成又回 30 點魔力：50 點變成 %.1f，該是 64" % p.mp)
	# 跑很久之後停下來，馬上就是普通攻擊
	only("g-sweep", 1, {"g-rush": 1})
	tick(60)
	foe("boar", 30.0)
	for k in 150:
		i.move = Vector2(0, 1 if k / 20 % 2 == 0 else -1)      # 來回跑，才不會撞到岩壁爬上去
		w.enemies[0].pos = p.pos + Vector2(0, 12.0)      # 附近有對手才不會收刀
		tick()
	i.move = Vector2.ZERO
	tick(12)
	swing.call()
	tick(2)
	ok(p.state == "atk" and p.atk.get("name", "") != "衝刺斬", "跑五秒、站定 0.4 秒再攻擊，還是「%s」（%s）" % [p.atk.get("name", ""), p.state])
	# 附刃的強化不會留給別的刃
	ArtEvents.run(p, "buff", {"k": "edge", "T": 8.0, "each": true, "big": true})
	ArtEvents.run(p, "buff", {"k": "gust", "T": 8.0})
	ok(not p.edge.get("each", false) and not p.edge.get("big", false) and p._blade() == "wind", "換成風刃之後還留著附刃的強化：%s、%s" % [p.edge, p._blade()])
	# 附刃放出去的也是劍氣，也是月屬性
	var edge := func(on: Dictionary, more: Array = []) -> Dictionary:
		only("m-edge", 1, on)
		fx(more)
		tick(60)
		f.clear()
		foe("boar", 12.0)
		cast("m-edge")
		tick(24)
		for k in 3:
			swing.call()
			for j in 24:
				tick()
				if not f._l.wave.is_empty():
					return f._l.wave[0].c
		return {"pw": 0.0, "crit": 0.0}
	var c0: Dictionary = edge.call({})
	var c1: Dictionary = edge.call({"m-flow": 5}, [["dmg", "moon", 15.0], ["crit", "wave", 12.5]])
	ok(absf(c1.pw / maxf(0.01, c0.pw) - 1.35) < 0.02 and c1.crit > 12.0, "附刃的劍氣：學滿被動之後倍率 %.2f → %.2f、會心 %.1f" % [c0.pw, c1.pw, c1.crit])
	# 拉不進村莊：站在門口裡面放月輪，外面的野豬最多到門口
	only("m-half", 1, {})
	f.clear()
	e = foe("boar", 3.0)
	e.pos = Vector2(Village.gate_x(), Village.wall_z(Village.gate_x()) + 1.6)
	e.y = Forest.height(e.pos.x, e.pos.y)
	p.ctx = {"pw": 0.0, "tags": ["wave"], "core": false, "id": "", "soak": 0.0, "crit": 0.0, "hid": false}
	var was_at: Vector2 = p.pos
	p.pos = Vector2(Village.gate_x(), Village.wall_z(Village.gate_x()) - 1.5)
	p.y = Forest.height(p.pos.x, p.pos.y)
	f.rubble.add(p, p.ctx, {"k": "tug", "r": 6.0, "f": 0.0, "m": 4.0})
	var from_gate: float = e.pos.y
	for k in 60:
		f.step(1.0 / 30.0)
	ok(e.pos.y < from_gate - 0.2 and not Village.inside(e.pos, e.radius), "月輪把野豬拉進村莊：%s（村界 %.1f）" % [e.pos, Village.wall_z(e.pos.x)])
	p.pos = was_at
	p.y = Forest.height(p.pos.x, p.pos.y)
	f.clear()
	# 站在門口裡面的野豬走得出來，也不會被打退進去
	e.home = Vector2(Village.gate_x(), Village.wall_z(Village.gate_x()) + 12.0)
	e.pos.y = Village.wall_z(e.pos.x) + 0.2
	for k in 30:
		e.go(Vector2(0, 1), 3.0, 1.0 / 30.0)
	ok(not Village.inside(e.pos, e.radius + 0.5), "野豬卡在村莊門口走不出來：%s" % e.pos)
	e.push = Vector2(0, -30.0)
	for k in 30:
		e.step(1.0 / 30.0)
	ok(not Village.inside(e.pos, e.radius), "野豬被打退進村莊：%s" % e.pos)
	# 長鋒對月影放出去的月牙有效
	var fly := func(id: String, lv: int, on: Dictionary, alt: int, n: int, which: Callable) -> Dictionary:
		only(id, lv, on, alt)
		f.clear()
		foe("boar", 4.0).max_hp = 9999.0
		w.enemies[0].hp = 9999.0
		cast(id)
		for k in n:
			tick()
			for o in f._l.wave:
				if which.call(o.h):
					return o.h
		return {"size": 0.0, "life": 0.0}
	for q in [["流月月影", "m-slip", 15, -1, 40, func(h): return h.dmg == 26]]:
		var a: Dictionary = fly.call(q[1], q[2], {}, q[3], q[4], q[5])
		var b: Dictionary = fly.call(q[1], q[2], {"m-long": 5}, q[3], q[4], q[5])
		ok(a.size > 0.0 and b.size > a.size * 1.1 and b.life > a.life * 1.3, "長鋒對%s：大小 %.2f → %.2f、時間 %.2f → %.2f" % [q[0], a.size, b.size, a.life, b.life])
	# 月影的影子不再多回一次魔力
	only("m-half", 1, {"m-flow": 5, "m-apex": 5})
	f.clear()
	foe("boar", 3.0)
	p.mp = 50.0
	f.wave(p, {"pw": 1.0, "tags": ["wave"], "core": false, "id": "", "soak": 0.0, "crit": 0.0, "hid": false}, p.ground() + Vector3(0, 0.95, 0), p.dir, {"dmg": 1.0, "size": 2.4, "v": 16.0, "life": 0.7, "el": "moon"})
	for k in 40:
		f.step(1.0 / 30.0)
	ok(is_equal_approx(p.mp, 51.0), "聚魔滿級加月影：打中一個回了 %.1f 點" % (p.mp - 50.0))
	# 沒耐力時連翻不會倒賺；受身不會讓無敵變短
	only("g-sweep", 1, {"g-chain": 1})
	tick(60)
	p.st = 24.0
	var again := false
	for k in 16:
		i.roll = 0.28
		var st0: float = p.st
		tick()
		ok(p.st <= st0 + 0.01, "連翻的時候耐力從 %.1f 變成 %.1f" % [st0, p.st])
		again = again or p._rolls == 2
	i.roll = 0.0
	ok(again and p.st < 0.1, "剩 2 點耐力也要翻得出第二次，翻完該是 0，實際 %.1f" % p.st)
	only("g-sweep", 1, {"g-tech": 1})
	tick(60)
	p.inv = 0.0
	p.take_hit({"dmg": 5.0, "dir": Vector2.DOWN, "src": w.enemies[0], "lv": 3})
	tick(2)
	i.roll = 0.28
	tick(2)
	i.roll = 0.0
	ok(p.state == "roll" and p.inv > 1.0, "受身之後無敵只剩 %.2f 秒，不受身有 1.3 秒" % p.inv)
	# 借月快結束時按攻擊或翻滾，照樣要把劍拔出來，不能提早脫身
	for key in ["attack", "roll"]:
		only("m-borrow", 15, {})
		tick(60)
		e = foe("boar", 3.0)
		cast("m-borrow")
		tick(2)
		var n := 0
		while p.art == "m-borrow" and p._i == 0 and n < 80:
			tick()
			n += 1
			if p.t > 1.5 and p._i == 0:
				i.set(key, true if key == "attack" else 0.28)
		i.set(key, false if key == "attack" else 0.0)
		ok(p.art == "m-borrow" and p._i == 3, "借月快結束時按%s，變成 %s 的第 %d 個動作" % [key, p.art, p._i])
	# 舊的等級設定超過新的上限
	only("g-sweep", 1, {"g-grip": 10})
	ok(grow().level("g-grip") == grow().top("g-grip"), "g-grip 變成 %d／%d 級" % [grow().level("g-grip"), grow().top("g-grip")])
	f.clear()
	p.moons.clear()

## 爪月：三道爪痕貼地往前刨，扇形散開。大型敵人站得近三道都吃，小型敵人整招只吃一道；出招時不能走、不能轉向；等級變化與二選一都要跟說明一樣
func _case_claw() -> void:
	var p = main.player
	var w = main.world
	var f: ArtFx = w.fxs
	w.sandbox.god = true
	# 敵人擺在 [往右幾公尺, 往前幾公尺, 哪一種（預設野豬）]，放一次，回傳每隻第幾格被打、各痛多少、有沒有流血、最後離多遠。pin 是釘在原地
	var run := func(lv: int, on: Dictionary, alt: int, at: Array, pin: bool = true) -> Array:
		only("m-claw", lv, on, alt)
		f.clear()
		foe("boar", 30.0).root().queue_free()
		w.enemies.clear()
		var from: Vector2 = p.pos
		var face: Vector2 = p.dir
		var l := []
		for q in at:
			var e = w.add_enemy(w.make_enemy(q[2] if q.size() > 2 else "boar", from + Vector2(-face.y, face.x) * q[0] + face * q[1], 0))
			e.max_hp = 99999.0
			e.hp = 99999.0
			l.append({"e": e, "at": e.pos, "last": e.hp, "when": [], "each": [], "bled": false, "far": 0.0, "cuts": 0})
		cast("m-claw")
		var most := 0
		for k in 100:
			for o in l:
				if pin:
					o.e.push = Vector2.ZERO
					o.e.pos = o.at
				o.e.yaw = atan2(-face.x, -face.y)
			if pin:
				p.dir = face      # 只看範圍，不讓他轉去瞄準最近的那一隻
			p.ctx["crit"] = 0.0
			tick()
			most = maxi(most, f.rakes.l.map(func(o): return o.lanes.size()).max() if not f.rakes.l.is_empty() else 0)
			ok(f._l.wave.is_empty(), "爪月第 %d 級放出會飛的劍氣" % lv)
			for o in l:
				o.bled = o.bled or w.ails.has(o.e, "bleed")
				o.cuts = maxi(o.cuts, f.rakes.l.reduce(func(n, r): return n + r.lanes.filter(func(q): return q.hit.has(o.e)).size(), 0))      # 吃了幾道爪痕，同一瞬間打中的也分開算
				if o.e.hp < o.last:
					o.when.append(k)
					o.each.append(o.last - o.e.hp)
				o.last = o.e.hp
				if k == 30:      # 剛刨完，敵人還沒開始自己走過來
					o.far = (o.e.pos - from).dot(face)
			w.ails.clear()      # 流血另外算，不混進次數裡
		ok(most == 3, "爪月第 %d 級一波該只有三道，實際 %d 道" % [lv, most])
		if pin:
			ok(p.pos.distance_to(from) < 0.1, "爪月第 %d 級是原地的招式，卻移動了 %.2f 公尺" % [lv, p.pos.distance_to(from)])
		return l
	var cut := func(l: Array) -> Array: return l.map(func(o): return o.each.size())
	# 扇形散開：中央與兩側都抓得到，由近到遠一個接一個；愈遠縫隙愈大，站在縫隙裡、太偏、太遠、背後都打不到
	var gap := [1.48, 9.0]
	var l1: Array = run.call(1, {}, -1, [[0, 2.5], [0, 6.0], [0, 10.5], [2.9, 9.0], [-2.9, 9.0], gap, [4.6, 6.0], [0, 14.5], [0, -2.0]])
	ok(cut.call(l1) == [1, 1, 1, 1, 1, 0, 0, 0, 0], "爪月第 1 級各打中 %s" % [cut.call(l1)])
	if cut.call(l1).slice(0, 5).min() > 0:
		ok(l1[0].when[0] < l1[1].when[0] and l1[1].when[0] < l1[2].when[0], "爪月沒有由近刨到遠：%s" % [l1.map(func(o): return o.when)])
	# 小型敵人整招只吃一道，站哪裡都一樣；巨熊站得近三道都吃，站遠了只剩一道
	for q in [[0.0, 2.2], [0.3, 2.6], [0.7, 4.0], [1.0, 6.0]]:
		var s1: Array = run.call(1, {}, -1, [q])
		ok(s1[0].cuts == 1, "爪月：小型敵人站在 %s 吃了 %d 道" % [q, s1[0].cuts])
	var big: Array = run.call(1, {}, -1, [[0, 4.0, "bear"]])
	ok(big[0].cuts == 3, "爪月：巨熊站在 4 公尺，三道該全吃，實際 %d 道" % big[0].cuts)
	ok(run.call(1, {}, -1, [[0, 10.0, "bear"]])[0].cuts == 1, "爪月：巨熊站遠了該只吃一道")
	# 第 5 級更遠；第 10 級沿路炸開，炸到才流血；第 15 級第二波兩道從縫隙補上
	var l5: Array = run.call(5, {}, -1, [[0, 14.5], [0, 18.5]])
	ok(cut.call(l5) == [1, 0] and not l5[0].bled, "爪月第 5 級該刨得更遠：%s" % [cut.call(l5)])
	var l10: Array = run.call(10, {}, -1, [[0, 3.0], [0, 12.0], gap])
	ok(cut.call(l10) == [2, 2, 0] and l10[0].bled and l10[1].bled, "爪月第 10 級該刨一下、炸一下，還會流血：%s" % [cut.call(l10)])
	var l15: Array = run.call(15, {}, -1, [[0, 3.0], [0, 12.0], gap, [-1.48, 9.0]])
	ok(cut.call(l15) == [2, 2, 2, 2] and l15.all(func(o): return o.cuts == 1), "爪月第 15 級站在縫隙裡也該被抓到，小型敵人一樣只吃一道、再炸一下：%s" % [cut.call(l15)])
	if cut.call(l15) == [2, 2, 2, 2]:
		for k in 2:
			ok(l15[0].when[k] < l15[1].when[k], "爪月第 15 級的第 %d 下沒有由近到遠，折返了：%s" % [k + 1, l15.map(func(o): return o.when)])
		ok(l15[2].when[0] > l1[3].when[0] + 1, "爪月第 15 級補縫隙的那一波沒有慢一點出來")
	var big15: Array = run.call(15, {}, -1, [[0, 4.0, "bear"]])
	ok(big15[0].cuts == 5, "爪月第 15 級：巨熊該吃五道，實際 %d 道" % big15[0].cuts)
	var free: Array = run.call(15, {}, -1, [[0, 6.0]], false)
	ok(free[0].far > 5.6, "爪月第 15 級把 6 公尺外的敵人拉到 %.1f 公尺" % free[0].far)
	print("爪月：第 1 級 野豬 %.0f、巨熊 %.0f；第 15 級 野豬 %.0f、巨熊 %.0f" % [[l1[0], big[0], l15[0], big15[0]].map(func(o): return o.each.reduce(func(n, x): return n + x, 0.0))].front())
	# 張爪張得更開，但是比較近；合爪只有一條線，小型敵人也三道全吃、最後一道抓暈。還沒練到 10 級時照原本的打法
	var wide: Array = run.call(10, {}, 0, [[2.8, 5.0], [-2.8, 5.0], [0, 5.0], [0, 11.5]])
	ok(cut.call(wide) == [2, 2, 2, 0], "張爪該抓得到兩側、抓不到遠的：%s" % [cut.call(wide)])
	var one: Array = run.call(10, {}, 1, [[0, 6.0], [1.9, 6.0]])
	ok(cut.call(one) == [4, 0] and one[0].each[2] > one[0].each[0] * 1.5, "合爪該在同一條線上抓三下，最後一下最痛：%s" % [one.map(func(o): return o.each)])
	for alt in 2:
		ok(cut.call(run.call(5, {}, alt, [[0, 6.0], [2.0, 6.0], [0, 14.5]])) == [1, 1, 1], "爪月第 5 級選了第 %d 種變化，該照原本的打法" % (alt + 1))
	# 長鋒刨得更遠
	ok(cut.call(run.call(1, {"m-long": 5}, -1, [[0, 13.0]])) == [1] and cut.call(run.call(1, {}, -1, [[0, 13.0]])) == [0], "長鋒沒有讓爪月刨得更遠")
	# 往前直飛的劍氣只有全平與直立兩種，斜著一片直直走很怪（主人 2026-12-24）。影子也一樣
	var tilt := func(o: Dictionary) -> bool: return absf(sin(2.0 * o.get("roll", 0.0))) > 0.02
	var bad := {}
	for m in TREES:
		for id in Arts.W[m].arts:
			var todo: Array = [Arts.art(m, id)]
			while not todo.is_empty():
				var x = todo.pop_back()
				if x is Array:
					if x.size() > 2 and x[1] is String and x[1] == "wave" and x[2] is Dictionary:
						for y in [x[2]] + x[2].values().filter(func(v): return v is Dictionary):
							if tilt.call(y):
								bad[m + " " + id] = y.roll
					todo.append_array(x)
				elif x is Dictionary:
					todo.append_array(x.values())
	ok(bad.is_empty(), "有歪一邊往前飛的劍氣：%s" % [bad])
	only("m-dance", 15, {"m-apex": 5})
	f.clear()
	foe("boar", 4.0)
	cast("m-dance")
	var flew := 0
	for k in 60:
		tick()
		flew = maxi(flew, f._l.wave.size())
		ok(not f._l.wave.any(func(o): return tilt.call(o.h)), "月影的影子歪一邊")
	ok(flew > 2, "月牙亂舞沒有放出劍氣")
	# 劍氣放出去就不折返（主人 2026-12-24）：會放劍氣的招式每一招都放一次，從出手到散掉只能往前。會回到手上的只有丟出去的短劍與盾
	foe("boar", 30.0)
	tick(60)
	var sent := 0
	for m in TREES:
		for id in Arts.W[m].arts:
			var d := str(Arts.art(m, id))
			if d.contains('"proj"') and d.contains('"back": true'):
				ok(id in ["k-boom", "s-disc"], "%s %s 丟出去會飛回來" % [m, id])
			if not d.contains('"wave", {'):
				continue
			for alt in ([-1, 0, 1] if Arts.art(m, id).has("split") else ([-1, 2] if Arts.art(m, id).has("wake") else [-1])):
				if m == "greatsword":
					only(id, 15, {}, alt)
				else:
					use(m, id, 10)
				f.clear()
				foe("boar", 6.0)
				var seen := {}      # 每一道劍氣走到哪裡：[出手的地方, 往哪裡飛, 走了多遠]
				cast(id)
				for k in 130:
					tick()
					for o in f._l.wave:
						var at := Vector2(o.p.x, o.p.z)
						var key: int = o.get("no", 0)
						if key == 0:
							sent += 1
							o.no = sent
							key = sent
							seen[key] = [at, o.d, 0.0]
						var go: float = (at - seen[key][0]).dot(seen[key][1])
						ok(go >= seen[key][2] - 0.02, "%s %s 的劍氣折返了" % [m, id])
						seen[key][2] = go
	ok(sent > 60, "只看到 %d 道劍氣，檢查不夠" % sent)
	print("劍氣不折返：看了 %d 道" % sent)
	# 代價：從蓄力到劈完都不能走、不能翻滾、不能轉向
	foe("boar", 30.0)
	tick(60)
	only("m-claw", 1, {})
	f.clear()
	foe("boar", 4.0)
	cast("m-claw")
	tick(2)
	var stood: Vector2 = p.pos
	var way := Vector2.ZERO
	var locked := 0
	var slid := 0.0
	for k in 90:
		p.input.move = Vector2(1, 0)
		p.input.roll = 0.28
		tick()
		if p.art != "m-claw":
			break
		locked += 1
		slid = maxf(slid, p.pos.distance_to(stood))
		if p._i == 1:
			way = p.dir if way == Vector2.ZERO else way
			ok(p.dir.distance_to(way) < 0.02, "爪月劈下去之後還能轉向")
	p.input.move = Vector2.ZERO
	p.input.roll = 0.0
	tick(30)
	ok(slid < 0.1 and locked >= 22, "爪月出招時滑了 %.2f 公尺、鎖住 %d 格" % [slid, locked])
	print("爪月：鎖住 %.2f 秒，滑動 %.2f 公尺" % [locked / 30.0, slid])
	# 碰到圍牆就停，不會刨進村子裡
	var keep: Vector2 = p.pos
	var x := Village.gate_x() + 9.0
	p.pos = Vector2(x, Village.wall_z(x) + 5.0)
	p.warp()
	p.dir = Vector2(0, -1)
	f.clear()
	p.ctx = {"pw": 1.0, "tags": ["wave", "moon"], "core": false, "id": "m-claw", "soak": 0.0, "crit": 0.0, "hid": false}
	var rake := {"dmg": 30.0, "mid": 3.0, "n": 3, "gap": 1.25, "w": 0.6, "d": 15.0, "v": 26.0, "tall": 3.0, "hold": 0.05, "after": {"T": 0.1, "run": 0.2, "stay": 0.3, "tall": 2.4, "dmg": 30.0}}
	f.rakes.add(p, p.ctx, rake)
	ok(f.rakes.l[0].lanes.all(func(q): return q.len < 5.0), "爪月刨穿村莊的圍牆：%s" % [f.rakes.l[0].lanes.map(func(q): return q.len)])
	p.pos = keep
	p.warp()
	# 別人放的爪月：這邊只有畫面。他中途離線，光也要自己散掉
	f.clear()
	tick(10)
	p.remote = true
	w.shake = 0.0
	w._hold = 0.0
	p.mp = 50.0
	var near = foe("boar", 3.0)
	p.dir = p.facing()
	f.rakes.add(p, p.ctx, rake)
	for i in 30:
		f.rakes.step(1.0 / 30.0)
	ok(w.shake == 0.0 and w._hold <= 0.0 and p.mp == 50.0 and near.hp == near.max_hp, "別人放爪月，自己這邊晃 %.2f、頓 %.2f、魔力 %.0f、敵人少了 %.0f" % [w.shake, w._hold, p.mp, near.max_hp - near.hp])
	w.players.erase(p)
	for i in 90:
		f.rakes.step(1.0 / 30.0)
	ok(f.rakes.l.is_empty(), "隊友離線後，爪月一直留在畫面上")
	w.players.append(p)
	p.remote = false
	# 畫得出來；回標題時擦掉
	f.rakes.add(p, p.ctx, rake)
	f.step(0.2)
	ok(f.sm._am.get_surface_count() == 1 and f.gm.mesh.get_surface_count() > 0, "爪月的爪子或地上的溝沒有畫出來")
	f.clear()
	ok(f.rakes.l.is_empty() and f.sm._am.get_surface_count() + f.bm._am.get_surface_count() + f.gm.mesh.get_surface_count() == 0, "回標題之後，爪月還留在畫面上")

## 法杖：四種屬性、濕透／麻痺／結冰／水牢、備咒與續詠
func _case_staff() -> void:
	var p = main.player
	var w = main.world
	var a: Array = []
	w.sandbox.god = true
	w.sandbox.even = true
	var set_up := func(id: String, lv: int, on: Dictionary = {}, alt: int = -1, job: int = -1) -> void:
		use("staff", id, lv, alt)
		if job >= 0:
			grow().of("staff").job = job
		for k in on:
			grow().stage[k] = on[k]
		grow().touch()
		go()
		tick(4)
		p.buffs.clear()
		p.cds.clear()
		p._paused = {}
		p.hp = p.profile.max_hp()
		p.mp = 100.0
		p.st = p.profile.max_st()
	# 靶子：[種類, 前方幾公尺, 右邊幾公尺]
	var put := func(l: Array) -> Array:
		var r := [foe(l[0][0], l[0][1])]
		for q in l.slice(1):
			r.append(w.add_enemy(w.make_enemy(q[0], p.pos + p.facing() * q[1] + Vector2(-p.facing().y, p.facing().x) * (q[2] if q.size() > 2 else 0.0), 0)))
		for e in r:
			e.max_hp = 99999.0
			e.hp = 99999.0
			e.yaw = p.yaw + PI / 2
		p.ult = 100.0
		return r
	var lost := func(e) -> float: return 99999.0 - e.hp
	# 靶子釘在原地發呆，n 格。free 是不要管位置（看牠會不會被拖動、帶走）
	var wait := func(l: Array, n: int, free: bool = false) -> void:
		var at := l.map(func(e): return e.pos)
		for k in n:
			tick()
			p.inv = 0.0
			for i in l.size():
				if not l[i].alive():
					continue
				if not free:
					l[i].pos = at[i]
				if not l[i].state in ["stun", "stagger", "flinch"]:
					l[i].state = "idle"
					l[i].t = 0.1
	var has := func(e, k: String) -> bool: return w.ails.has(e, k)
	var give := func(e, h: Dictionary) -> void: w.ails.afflict(e, h, Vector2.ZERO, p)
	# 打一下算多少（不含運氣）
	var blow := func(e, tags: Array, h: Dictionary = {}) -> float:
		return p._reckon(e, {"dmg": 100.0}.merged(h, true), p.dir, {"pw": 1.0, "tags": tags, "core": false, "soak": 0.0, "crit": 0.0, "hid": false, "id": "x"}, true).dmg

	# ---- 唸咒：主屬性快一成、過熱與熟練詠唱 ----
	var secs := func(on: Dictionary, job: int) -> float:
		set_up.call("w-pillar", 1, on, -1, job)
		put.call([["boar", 6.0]])
		send("w-pillar")
		return p.cur.dur
	var c0: float = secs.call({}, 3)      # 風＋炎：炎是第二屬性
	var c1: float = secs.call({}, 0)
	var c2: float = secs.call({"w-cast": 5, "w-over": 5}, 0)
	ok(absf(c0 - 0.9) < 0.01 and absf(c1 - 0.9 / 1.1) < 0.01 and absf(c2 - 0.9 / 1.5) < 0.01, "火柱的咒：第二屬性 %.2f、主屬性 %.2f、加熟練詠唱與過熱 %.2f" % [c0, c1, c2])

	# ---- 備咒 ----
	set_up.call("w-pillar", 1, {"w-prime": 1})
	a = put.call([["boar", 6.0]])
	ok(p.poses() == ["prime"], "學了備咒，長按副手鍵卻是 %s" % [p.poses()])
	p.input.pose = 0.2
	wait.call(a, 40)
	ok(p.buffs.has("primed") and p.buffs.primed > 10.0, "備咒唸完沒有留著（%s）" % [p.buffs])
	send("w-pillar")
	ok(p._i == 1 and not p.buffs.has("primed"), "備咒：火柱還是從頭唸（第 %d 個動作）" % p._i)
	wait.call(a, 30)
	ok(lost.call(a[0]) > 0.0, "備咒：放出來的火柱沒打到")
	p.cds.clear()
	p.set_state("idle")
	send("w-pillar")
	ok(p._i == 0, "備咒：第二個法術也不用唸了")
	p.input.pose = 0.2
	tick(2)
	ok(p.art == "w-pillar" and not p.cds.has("w-prime") and not p.buffs.has("primed"), "備咒：正在放別的法術時插得進來")
	set_up.call("w-judge", 1, {"w-prime": 1})
	a = put.call([["boar", 6.0]])
	p.prime(12.0)
	send("w-judge")
	ok(p._i == 0 and p.buffs.has("primed"), "備咒：核心技能不該免唸")
	set_up.call("w-pillar", 1, {"w-foot": 5})
	p.dodged()
	ok(p.buffs.has("primed"), "輕步滿級：看破之後沒有備咒")

	# ---- 續詠 ----
	var roll := func(on: int, late: int) -> Array:
		set_up.call("w-pillar", 1, {"w-resume": on})
		a = put.call([["boar", 6.0]])
		send("w-pillar")
		wait.call(a, 15)
		var mp: float = p.mp
		p.input.roll = 0.2
		p.input.move = Vector2(0, -1)
		tick(2)
		var st: String = p.state
		p.input.move = Vector2.ZERO
		wait.call(a, 25 + late)
		mp = p.mp
		p.press("w-pillar")
		tick(2)
		return [st, p.art, p.t if p.art != "" else 0.0, mp - p.mp]
	var r0: Array = roll.call(0, 0)
	var r1: Array = roll.call(1, 0)
	var r2: Array = roll.call(1, 130)
	ok(r0[0] == "roll" and r0[1] == "", "沒學續詠，翻滾之後同一招該在冷卻（%s）" % [r0])
	ok(r1[0] == "roll" and r1[1] == "w-pillar" and r1[2] > 0.45 and r1[3] < 1.0, "續詠：滾完該從唸到的地方接下去、不再扣魔力（%s）" % [r1])
	ok(r2[1] == "", "續詠：過了四秒還接得回去（%s）" % [r2])

	# ---- 唸到一半被打：一級抵抗會斷，熟練詠唱滿級撐得住二級以下，核心打不斷 ----
	var bash := func(id: String, on: Dictionary, lv: int) -> bool:
		set_up.call(id, 1, on)
		a = put.call([["boar", 6.0]])
		send(id)
		tick(8)
		p.inv = 0.0
		p.take_hit({"dmg": 1.0, "dir": -p.dir, "src": a[0], "lv": lv})
		return p.art == id
	ok(not bash.call("w-pillar", {}, 1) and bash.call("w-pillar", {"w-cast": 5}, 1) and not bash.call("w-pillar", {"w-cast": 5}, 2), "唸咒時的抵抗等級不對")
	for k in ["w-judge", "w-storm", "w-flood", "w-quake"]:
		ok(bash.call(k, {}, 3), "%s 的咒被打斷了" % Arts.name_of("staff", k))

	# ---- 炎 ----
	set_up.call("w-pillar", 15)
	a = put.call([["boar", 6.0]])
	send("w-pillar")
	wait.call(a, 50)
	ok(has.call(a[0], "burn") and a[0].stun_state(), "火柱：沒有燒起來或沒暈")
	wait.call(a, 45)
	ok(w.fxs._l.field.size() == 1, "火柱第 15 級：熄了之後地面沒有在燒")
	set_up.call("w-pillar", 10, {}, 1)
	a = put.call([["boar", 2.2], ["boar", 8.0]])
	send("w-pillar")
	wait.call(a, 45)
	ok(lost.call(a[0]) > 0.0 and lost.call(a[1]) == 0.0, "地火：該燒身邊的、燒不到遠的（%.0f、%.0f）" % [lost.call(a[0]), lost.call(a[1])])
	set_up.call("w-fwall", 10, {}, 0)
	a = put.call([["boar", 7.5]])
	send("w-fwall")
	wait.call(a, 45)
	var near: float = lost.call(a[0])
	wait.call(a, 70)
	ok(near == 0.0 and lost.call(a[0]) > 0.0, "推進：火牆沒有往前推到七公尺半（%.0f → %.0f）" % [near, lost.call(a[0])])
	set_up.call("w-fwall", 10, {}, 1)
	a = put.call([["boar", 6.0]])
	send("w-fwall")
	wait.call(a, 45)
	near = lost.call(a[0])
	a[0].pos += Vector2(3.0, 0)
	wait.call(a, 20)
	ok(near == 0.0 and lost.call(a[0]) > 0.0, "火圈：站在中間不該被燒，走出去才會（%.0f → %.0f）" % [near, lost.call(a[0])])
	set_up.call("w-snake", 10, {}, 0)
	a = put.call([["boar", 4.5], ["boar", 7.0, 3.5]])      # 兩條都離第一隻比較近
	send("w-snake")
	wait.call(a, 110)
	ok(lost.call(a[0]) > 0.0 and lost.call(a[1]) > 0.0, "雙蛇：兩條追同一隻去了（%.0f、%.0f）" % [lost.call(a[0]), lost.call(a[1])])
	set_up.call("w-rain", 1)
	a = put.call([["boar", 6.0]])
	send("w-rain")
	var balls := 0      # 直接數中了幾顆。看總傷害不準，會心多的時候五顆也會超過 300
	for i in 160:
		var was: float = lost.call(a[0])
		wait.call(a, 1)
		balls += int(lost.call(a[0]) - was > 15.0)      # 燃燒一次不到 15
	ok(balls in [4, 5], "火雨：單隻最多中五顆，實際中了 %d 顆、扣了 %.0f" % [balls, lost.call(a[0])])
	# 灼熱、延燒、焚身
	set_up.call("w-pillar", 1, {"w-heat": 5, "w-hot": 5, "w-spread": 5})
	a = put.call([["boar", 3.0], ["boar", 4.5]])
	var h0: float = blow.call(a[0], ["fire"])
	give.call(a[0], {"burn": 12.0, "dot": 10.0})
	wait.call(a, 95)
	var h1: float = blow.call(a[0], ["fire"])
	wait.call(a, 90)
	var h2: float = blow.call(a[0], ["fire"])
	ok(absf(h1 / h0 - 1.5) < 0.04 and absf(h2 / h0 - 1.7) < 0.04 and has.call(a[0], "crack"), "焚身：沒燒 %.0f、燒三秒 %.0f、燒滿五秒 %.0f，破甲 %s" % [h0, h1, h2, has.call(a[0], "crack")])
	ok(absf(blow.call(a[0], ["water"]) / h0 - 1.2) < 0.02, "焚身：別的屬性也跟著變痛了")
	a[0].hp = 1.0
	p.hurt(a[0], {"dmg": 50.0}, p.dir, p.moonlight([]))
	ok(not a[0].alive() and has.call(a[1], "burn"), "延燒：燒著的敵人倒下，火沒有傳出去")
	var dot := func(on: Dictionary) -> float:
		set_up.call("w-pillar", 1, on)
		a = put.call([["boar", 3.0]])
		p.hurt(a[0], {"dmg": 1.0, "burn": 3.0}, p.dir, {"pw": 1.0, "tags": [], "core": false, "soak": 0.0, "crit": 0.0, "hid": false, "id": "x"}, true)
		var x: float = lost.call(a[0])
		wait.call(a, 70)
		return lost.call(a[0]) - x
	var d0: float = dot.call({})
	var d1: float = dot.call({"w-hot": 5})
	ok(d0 > 0.0 and absf(d1 / d0 - 1.5) < 0.12, "灼熱滿級：燃燒 %.0f → %.0f，該多五成" % [d0, d1])
	set_up.call("w-judge", 15, {}, 2)
	a = put.call([["boar", 7.0], ["boar", 11.5]])
	send("w-judge")
	var mid: Vector2 = a[0].pos
	wait.call(a, 90)
	var n0: float = lost.call(a[1])
	while w.fxs.spells.pulls.is_empty() and p.art == "w-judge":
		wait.call(a, 1)
	wait.call(a, 6, true)
	ok(lost.call(a[0]) > 400.0 and a[1].pos.distance_to(mid) < 3.5, "劫火：該往內塌（離中心 %.1f 公尺）" % a[1].pos.distance_to(mid))
	wait.call(a, 20, true)
	ok(lost.call(a[1]) > n0 + 100.0, "劫火：塌下來的那一下不痛（%.0f → %.0f）" % [n0, lost.call(a[1])])

	# ---- 風 ----
	set_up.call("w-bolt", 1)
	a = put.call([["boar", 4.0], ["boar", 9.0], ["boar", 12.0, 3.0]])
	send("w-bolt")
	wait.call(a, 35)
	ok(lost.call(a[0]) > 0.0 and lost.call(a[1]) > 0.0 and lost.call(a[2]) == 0.0 and has.call(a[0], "shock"), "雷槍：該貫穿一直線並麻痺")
	set_up.call("w-bolt", 10, {}, 0)
	a = put.call([["boar", 8.0], ["boar", 7.2, 3.3], ["boar", 7.2, -3.3]])
	send("w-bolt")
	wait.call(a, 35)
	ok(a.all(func(e): return lost.call(e) > 0.0), "叉雷：三股沒有都打到（%s）" % [a.map(func(e): return lost.call(e))])
	set_up.call("w-bolt", 1, {"w-sense": 5, "w-static": 5})
	a = put.call([["boar", 4.0], ["boar", 4.0, 3.0], ["boar", 4.0, -3.0]])
	ok(absf(blow.call(a[0], ["wind"]) - 100.0) < 0.5, "靜電：沒麻痺也變痛")
	send("w-bolt")
	wait.call(a, 35)
	var s0: float = lost.call(a[0])
	ok(has.call(a[0], "shock") and w.ails.of[a[0]].shock > 6.5 and lost.call(a[1]) == 0.0, "靜電滿級：麻痺沒有多撐（%.1f 秒）" % w.ails.of[a[0]].shock)
	p.cds.clear()
	p.mp = 100.0
	send("w-bolt")
	wait.call(a, 40)
	ok(not has.call(a[0], "shock") and lost.call(a[0]) - s0 > s0 * 1.7 and lost.call(a[1]) > 0.0 and lost.call(a[2]) > 0.0, "感應：第二發 %.0f（第一發 %.0f），旁邊兩隻 %.0f、%.0f" % [lost.call(a[0]) - s0, s0, lost.call(a[1]), lost.call(a[2])])
	set_up.call("w-blink", 15, {}, 0)
	a = put.call([["boar", 4.0]])
	send("w-blink")
	wait.call(a, 20)
	ok(has.call(a[0], "shock") and lost.call(a[0]) > 0.0 and p.pos.distance_to(a[0].pos) > 1.5 and p.buffs.has("primed"), "雷步：穿過去沒有麻痺，或第 15 級沒有備咒")
	set_up.call("w-blink", 10, {}, 1)
	var from: Vector2 = p.pos
	put.call([["boar", 9.0]])
	send("w-blink")
	tick(10)
	ok(w.fxs._l.gale.size() == 1 and w.fxs._l.gale[0].p.distance_to(from) < 0.6 and p.pos.distance_to(from) > 4.0, "殘風：旋風沒有留在原地")
	set_up.call("w-cloud", 1)
	a = put.call([["wolf", 5.0], ["bear", 9.0, 6.0]])
	send("w-cloud")
	var up := 0.0
	for k in 90:
		tick()
		up = maxf(up, a[0].hover)
	ok(up > 0.5 and a[1].hover == 0.0, "捲雲：狼最高 %.1f 公尺，巨熊 %.1f" % [up, a[1].hover])
	set_up.call("w-strike", 1)
	a = put.call([["boar", 6.0]])
	send("w-strike")
	wait.call(a, 45)
	ok(lost.call(a[0]) == 0.0, "落雷：沒有等那一秒")
	wait.call(a, 25)
	ok(lost.call(a[0]) > 100.0, "落雷：沒有劈下來")
	var dodge := func(alt: int) -> float:
		set_up.call("w-strike", 10, {}, alt)
		a = put.call([["boar", 6.0]])
		send("w-strike")
		wait.call(a, 30)
		a[0].pos += Vector2(5.0, 0)
		wait.call(a, 30)
		return lost.call(a[0])
	ok(dodge.call(-1) == 0.0 and dodge.call(1) > 0.0, "落雷：走開就劈不到，追雷一定劈得到")
	set_up.call("w-storm", 1)
	a = put.call([["bear", 7.0]])
	send("w-storm")
	var hits := 0
	for k in 190:
		var was: float = lost.call(a[0])
		wait.call(a, 1)
		hits += int(lost.call(a[0]) > was)
	ok(hits > 2 and hits <= 6, "雷雨：站著不動的巨熊該中三到六道，實際 %d 道" % hits)
	give.call(a[0], {"ice": 3.0, "root": 3.0, "jail": 3.0})
	ok(not has.call(a[0], "ice") and not has.call(a[0], "root") and not has.call(a[0], "jail"), "頭目被凍住、定住或關起來了")
	set_up.call("w-storm", 10, {}, 2)
	a = put.call([["boar", 7.0], ["boar", 8.0], ["boar", 11.0, 5.0]])
	send("w-storm")
	wait.call(a, 160)
	ok(a.all(func(e): return lost.call(e) == 0.0), "雷殛：前面四秒的雷只有樣子")
	wait.call(a, 70)
	ok(lost.call(a[0]) > 500.0 and lost.call(a[1]) > 500.0 and lost.call(a[2]) == 0.0, "雷殛：該劈在敵人最多的地方（%s）" % [a.map(func(e): return roundi(lost.call(e)))])

	# ---- 水 ----
	set_up.call("w-lance", 1, {"w-tide": 5})
	a = put.call([["boar", 6.0]])
	send("w-lance")
	wait.call(a, 45)
	ok(has.call(a[0], "wet") and w.ails.of[a[0]].wet > 8.0, "水矛：沒有濕透，或潮汐滿級沒有多撐（%.1f）" % w.ails.of[a[0]].get("wet", 0.0))
	set_up.call("w-ice", 15)
	a = put.call([["wolf", 5.0], ["wolf", 6.0, 1.5], ["bear", 6.0, -2.5]])
	give.call(a[0], {"wet": 6.0})
	give.call(a[2], {"wet": 6.0})
	send("w-ice")
	wait.call(a, 35)
	ok(has.call(a[0], "ice") and not has.call(a[1], "ice") and has.call(a[1], "slow") and not has.call(a[2], "ice") and has.call(a[2], "slow"), "凝冰：濕透的凍住、沒濕的和頭目只變慢")
	a[0].state = "bite"      # 正要咬下去也停在半路
	a[0].t = 0.05
	a[0].pos = p.pos + p.facing() * 1.0
	w.ails.of[a[0]].pos = a[0].pos
	var hp0: float = p.hp
	w.sandbox.god = false
	for k in 40:
		tick()
	w.sandbox.god = true
	ok(a[0].state == "bite" and a[0].t < 0.12 and is_equal_approx(p.hp, hp0), "結冰的狼還會動（%s %.2f）" % [a[0].state, a[0].t])
	a[0].state = "idle"
	var ice0: float = lost.call(a[0])
	wait.call(a, 90)
	ok(not has.call(a[0], "ice") and lost.call(a[0]) > ice0, "凝冰第 15 級：化開時冰塊沒有碎")
	var crush := func(wet: bool) -> float:
		set_up.call("w-ice", 10, {}, 1)
		a = put.call([["boar", 5.0]])
		if wet:
			give.call(a[0], {"wet": 6.0})
		send("w-ice")
		wait.call(a, 35)
		ok(not has.call(a[0], "ice") and not has.call(a[0], "wet"), "碎冰：不該凍住，水也該乾掉")
		return lost.call(a[0])
	var k0: float = crush.call(false)
	var k1: float = crush.call(true)
	ok(absf(k1 / k0 - 2.0) < 0.1, "碎冰：沒濕 %.0f、濕透 %.0f，該加倍" % [k0, k1])
	var cell := func(alt: int) -> Array:
		set_up.call("w-jail", 10, {}, alt)
		a = put.call([["boar", 5.0], ["boar", 5.0, 3.0]])
		send("w-jail")
		wait.call(a, 45)
		var x: float = lost.call(a[0])
		var in0: bool = has.call(a[0], "jail") and a[0].stun_state() and a[0].hover > 0.2
		p.hurt(a[0], {"dmg": 100.0, "skull": 1.0, "back": 1.0}, Vector2(1, 0), p.moonlight([]), true)
		x = lost.call(a[0]) - x
		var in1: bool = has.call(a[1], "jail")
		wait.call(a, 105)
		return [in0, x, in1, has.call(a[0], "jail"), a[0].hover]
	var j0: Array = cell.call(-1)
	var j1: Array = cell.call(0)
	var j2: Array = cell.call(1)
	ok(j0[0] and j0[1] > 40.0 and j0[1] < 90.0 and not j0[2] and not j0[3] and j0[4] < 0.01, "水牢：關住、打起來一半、時間到放出來（%s）" % [j0])
	ok(j1[0] and absf(j1[1] / j0[1] - 2.0) < 0.1 and j2[2], "深水該照樣痛 %.0f、連牢該再關一隻 %s" % [j1[1], j2[2]])
	set_up.call("w-jail", 1)
	a = put.call([["bear", 6.0]])
	send("w-jail")
	wait.call(a, 45)
	ok(not has.call(a[0], "jail") and has.call(a[0], "wet") and has.call(a[0], "slow") and a[0].hover == 0.0, "水牢：頭目不該被包起來，只濕透與變慢")
	set_up.call("w-lance", 1, {"w-lead": 5})
	a = put.call([["boar", 5.0], ["boar", 5.0, 3.0], ["boar", 5.0, -3.5], ["boar", 9.0, 7.0]])
	give.call(a[0], {"wet": 6.0})
	send("w-lance")
	wait.call(a, 50)
	ok(lost.call(a[1]) > 5.0 and lost.call(a[2]) > 5.0 and lost.call(a[1]) < lost.call(a[0]) * 0.4 and lost.call(a[3]) == 0.0, "導引：一次出招只導一次、導到旁邊兩隻（%s）" % [a.map(func(e): return roundi(lost.call(e)))])
	set_up.call("w-lance", 1, {"w-deep": 5})
	a = put.call([["boar", 5.0]])
	send("w-lance")
	var m0: float = p.mp
	wait.call(a, 40)
	ok(p.mp - m0 > 3.0 + 1.0, "深流滿級：三支水矛只回了 %.1f 魔力" % (p.mp - m0))
	for alt in [-1, 1]:
		set_up.call("w-veil", 10, {}, alt)
		a = put.call([["boar", 1.8]])
		send("w-veil")
		wait.call(a, 60)
		ok((lost.call(a[0]) > 20.0) == (alt == -1) and p._buff("cut") == 35.0 and (p.mp_rate() > 3.0) == (alt == 1), "水幕（%d）：傷害 %.0f、減傷 %.0f、回魔 %.1f" % [alt, lost.call(a[0]), p._buff("cut"), p.mp_rate()])
	set_up.call("w-flood", 10, {}, 2)
	a = put.call([["boar", 6.0]])
	send("w-flood")
	wait.call(a, 95)
	ok(has.call(a[0], "ice") and lost.call(a[0]) > 300.0, "冰河：大水過後沒有凍住（%.0f）" % lost.call(a[0]))

	# ---- 岩 ----
	set_up.call("w-spikes", 10, {}, 1)
	a = put.call([["boar", 2.0], ["boar", 6.0]])
	send("w-spikes")
	wait.call(a, 45)
	ok(lost.call(a[0]) > 0.0 and lost.call(a[1]) == 0.0, "環刺：該頂四周的、頂不到遠的")
	set_up.call("w-bog", 15)
	a = put.call([["boar", 6.0]])
	send("w-bog")
	wait.call(a, 30)
	ok(has.call(a[0], "root") and has.call(a[0], "slow"), "泥沼第 15 級：剛踩進去沒有陷住")
	wait.call(a, 45)
	ok(not has.call(a[0], "root") and has.call(a[0], "slow"), "泥沼第 15 級：一直陷著出不來")
	set_up.call("w-bog", 10, {}, 1)
	a = put.call([["boar", 6.0]])
	send("w-bog")
	wait.call(a, 100)
	ok(not has.call(a[0], "root"), "硬化：時間還沒到就定住了")
	wait.call(a, 25)
	ok(has.call(a[0], "root"), "硬化：時間到沒有定住")
	var guard := func(alt: int) -> Array:
		set_up.call("w-crust", 10, {}, alt)
		a = put.call([["boar", 2.4]])
		send("w-crust")
		wait.call(a, 30)
		return [p._buff("cut"), p._buff("spd"), p.resist()]
	ok(guard.call(-1) == [45.0, -15.0, 2] and guard.call(1) == [25.0, 0.0, 2], "岩鎧與輕鎧的減傷、速度、抵抗：%s、%s" % [guard.call(-1), guard.call(1)])
	var pop := func(late: int) -> float:
		guard.call(0)
		var l: Array = w.enemies.duplicate()      # 函式裡換過的 a 傳不出來
		wait.call(l, late)
		send("w-crust")
		wait.call(l, 25)
		ok(not p.buffs.has("crust") and w.fxs._l.orbit.is_empty(), "碎鎧：炸開之後岩鎧還在")
		return lost.call(l[0])
	var p0: float = pop.call(10)
	var p1: float = pop.call(240)
	ok(p0 > p1 * 1.4 and p1 > 0.0, "碎鎧：剩愈久該愈痛（馬上炸 %.0f、快到時間才炸 %.0f）" % [p0, p1])
	guard.call(-1)
	a = w.enemies.duplicate()
	ok(lost.call(a[0]) == 0.0, "岩鎧：剛披上就傷到人")
	wait.call(a, 390)
	ok(not p.buffs.has("crust") and lost.call(a[0]) > 0.0, "岩鎧第 10 級：時間到沒有炸開（%.0f）" % lost.call(a[0]))
	set_up.call("w-grove", 1)
	a = put.call([["boar", 5.0]])
	send("w-grove")
	wait.call(a, 60)
	var g0: float = lost.call(a[0])
	ok(g0 > 0.0 and has.call(a[0], "root"), "石林：沒有夾住")
	wait.call(a, 75)
	ok(lost.call(a[0]) - g0 > g0, "石林：沒有往內倒（%.0f → %.0f）" % [g0, lost.call(a[0])])
	set_up.call("w-grove", 10, {}, 1)
	a = put.call([["boar", 5.5]])
	send("w-grove")
	wait.call(a, 50)
	a[0].state = "charge"
	a[0].charge_dist = 9.0
	a[0].run = 0.0
	a[0].t = 0.2
	a[0].yaw = p.yaw + PI
	a[0].pos = p.pos + p.facing() * 3.0
	tick(2)
	ok(a[0].pos.distance_to(p.pos) > 3.2 and a[0].stun_state(), "石陣：衝過來的豬沒有撞暈在外面（%.1f 公尺、%s）" % [a[0].pos.distance_to(p.pos), a[0].state])
	set_up.call("w-spikes", 1, {"w-siege": 5})
	a = put.call([["boar", 3.0]])
	a[0].yaw = atan2(-p.dir.x, -p.dir.y)      # 正面朝著自己
	var front: float = a[0].measure(p._reckon(a[0], {"dmg": 100.0}, p.dir, p.moonlight([]), true))[0]
	give.call(a[0], {"slow": 3.0})
	var held: float = a[0].measure(p._reckon(a[0], {"dmg": 100.0}, p.dir, p.moonlight([]), true))[0]
	ok(absf(held / front - 1.25 / 0.6 * 1.2) < 0.1, "圍困滿級：變慢的敵人該算打在背後（%.0f → %.0f）" % [front, held])
	set_up.call("w-quake", 10, {}, 2)
	a = put.call([["boar", 7.0], ["bear", 10.0]])
	send("w-quake")
	up = 0.0
	wait.call(a, 155, true)
	var q0: float = lost.call(a[1])
	for k in 45:
		tick()
		up = maxf(up, a[0].hover)
	ok(up > 1.5 and lost.call(a[1]) > q0 + 200.0 and a[1].hover == 0.0, "拔山：小的該頂上半空（%.1f 公尺）、巨熊照樣受傷（%.0f）" % [up, lost.call(a[1]) - q0])

## 魔導具：魔石存量、留守、兩個職業每一招的範圍、段數、變化與代價
func _case_relic() -> void:
	var p = main.player
	var w = main.world
	var R: Relics = w.fxs.relics
	var a: Array = []
	w.sandbox.god = true
	w.sandbox.even = true
	var set_up := func(id: String, lv: int, on: Dictionary = {}, alt: int = -1) -> void:
		use("relic", id, lv, alt)
		for k in on:
			grow().stage[k] = on[k]
		grow().touch()
		go()
		tick(4)
		p.buffs.clear()
		p.cds.clear()
		p.hp = p.profile.max_hp()
		p.mp = 100.0
		p.st = p.profile.max_st()
		p.gems = p.gem_max()
		p.gem_wait = 0.0
		p.bank = 0.0
		p.bog = 0.0
		p.cover = 0.0
	# 靶子：[種類, 前方幾公尺, 右邊幾公尺]
	var put := func(l: Array) -> Array:
		var r := [foe(l[0][0], l[0][1])]
		for q in l.slice(1):
			r.append(w.add_enemy(w.make_enemy(q[0], p.pos + p.facing() * q[1] + Vector2(-p.facing().y, p.facing().x) * (q[2] if q.size() > 2 else 0.0), 0)))
		for e in r:
			e.max_hp = 99999.0
			e.hp = 99999.0
			e.yaw = p.yaw + PI / 2
		p.ult = 100.0
		return r
	var lost := func(e) -> float: return 99999.0 - e.hp
	# 靶子釘在原地發呆，n 格；回傳每一隻一下一下各痛多少。free 是不要管位置（看牠會不會被拖動、帶走）
	var wait := func(l: Array, n: int, free: bool = false) -> Array:
		var at := l.map(func(e): return e.pos)
		var was := l.map(func(e): return e.hp)
		var out := l.map(func(_e): return [])
		for k in n:
			tick()
			p.inv = 0.0
			for i in l.size():
				if not is_instance_valid(l[i]):
					continue
				if l[i].hp < was[i]:
					out[i].append(roundi(was[i] - l[i].hp))
				was[i] = l[i].hp
				if not l[i].alive():
					continue
				if not free:
					l[i].pos = at[i]
				if not l[i].state in ["stun", "stagger", "flinch"]:
					l[i].state = "idle"
					l[i].t = 0.1
		return out
	var has := func(e, k: String) -> bool: return w.ails.has(e, k)
	var mark := func(e, secs: float = 20.0) -> void: w.ails.afflict(e, {"mark": secs}, Vector2.ZERO, p)
	var near := func(x: float, y: float, k: float = 0.06) -> bool: return absf(x - y) <= maxf(1.5, absf(y) * k)
	# 挨一下：kind 是什麼東西打過來的
	var bash := func(src, info: Dictionary = {}) -> String:
		p.inv = 0.0
		return p.take_hit({"dmg": 20.0, "dir": -p.dir, "src": src, "lv": 1}.merged(info, true))
	# 讓野豬從前方 d 公尺衝過來
	var rush := func(e, d: float) -> void:
		e.pos = p.pos + p.facing() * d
		e.state = "charge"
		e.charge_dist = 9.0
		e.run = 0.0
		e.t = 0.2
		e.yaw = p.yaw + PI
	# 放出去之後看 n 格
	var shoot := func(id: String, l: Array, n: int, free: bool = false) -> Array:
		send(id)
		return wait.call(l, n, free)

	# ---- 魔石：放招扣存量、隔一秒開始回充、一顆 1.8 秒 ----
	set_up.call("r-volley", 1)
	a.assign(put.call([["boar", 6.0]]))
	ok(p.gem_max() == 6.0, "魔導具該有六顆魔石：%s" % p.gem_max())
	send("r-volley")
	ok(near.call(p.gems * 100, 500, 0.0) and p.mp > 99.0, "連珠該花一顆魔石、不花魔力（剩 %.2f 顆、魔力 %.0f）" % [p.gems, p.mp])
	wait.call(a, 24)
	ok(p.gems < 5.01, "放完不到一秒就開始回充了（%.2f）" % p.gems)
	wait.call(a, 60)
	ok(p.gems > 5.9, "放完三秒，魔石該充好一顆（%.2f）" % p.gems)
	p.gems = 0.6
	p.gem_wait = 0.0
	p.cds.clear()
	ok(p.blocked("r-volley").contains("魔石"), "魔石不夠還放得出來（%s）" % p.blocked("r-volley"))
	wait.call(a, 27)
	ok(near.call(p.gems * 100, 110, 0.03), "九成秒該充半顆（0.6 → %.2f）" % p.gems)
	set_up.call("r-volley", 1, {"r-gem": 5})
	ok(p.gem_max() == 7.0, "蓄能滿級該多一顆魔石（%s）" % p.gem_max())
	p.gems = 0.0
	tick(54)
	ok(near.call(p.gems * 100, 130, 0.03), "蓄能五級該快三成（1.8 秒充了 %.2f 顆）" % p.gems)
	# 灌注：花 30 魔力充三顆；滿的、魔力不夠都不動
	set_up.call("r-volley", 1, {"r-pour": 1})
	ok(p.poses() == ["pour"], "學了灌注，長按副手鍵卻是 %s" % [p.poses()])
	p.input.pose = 0.2
	tick(2)
	ok(p.mp > 99.0, "魔石是滿的還扣魔力")
	p.gems = 1.0
	p.gem_wait = 9.0
	p.input.pose = 0.2
	tick(2)
	ok(near.call(p.gems * 100, 400, 0.0) and near.call(p.mp, 70, 0.02), "灌注：剩 %.2f 顆、魔力 %.0f" % [p.gems, p.mp])
	p.gems = 1.0
	p.mp = 20.0
	p.input.pose = 0.2
	tick(2)
	ok(p.gems < 1.1, "魔力不夠還灌得進去（%.2f）" % p.gems)
	# 普攻、打倒、看破、完美格擋、看破後免費
	for q in [[{}, 12], [{"r-focus": 5}, 22]]:
		set_up.call("r-volley", 1, q[0])
		a.assign(put.call([["boar", 4.0]]))
		p.gems = 2.0
		p.gem_wait = 9.0
		p.hurt(a[0], {"dmg": 10.0}, p.dir, p.moonlight([]).merged({"echo": false}, true))
		ok(near.call(p.gems * 100, 200 + q[1], 0.0), "普攻打中一下該回充 %d%% 顆（%.2f）" % [q[1], p.gems])
	set_up.call("r-volley", 1, {"r-mana": 5, "r-spark": 1, "r-foot": 5})
	a.assign(put.call([["boar", 4.0]]))
	p.gems = 1.0
	p.gem_wait = 99.0
	p.killed(a[0])
	ok(near.call(p.gems * 100, 150, 0.0), "導魔滿級：打倒敵人該回充半顆（%.2f）" % p.gems)
	p.dodged()
	ok(near.call(p.gems * 100, 250, 0.0) and p.buffs.has("gemfree"), "借光、輕步：看破該充一顆、下一招免費（%.2f、%s）" % [p.gems, p.buffs])
	send("r-volley")
	ok(near.call(p.gems * 100, 250, 0.0) and not p.buffs.has("gemfree"), "輕步滿級：看破後那一招還是花了魔石（%.2f、%s）" % [p.gems, p.buffs])
	set_up.call("r-volley", 1, {"r-spark": 1})
	a.assign(put.call([["boar", 1.6]]))
	p.gems = 1.0
	p.gem_wait = 99.0
	p.input.block = true
	tick(2)
	p.take_hit({"dmg": 5.0, "dir": -p.dir, "src": a[0], "lv": 1})
	p.input.block = false
	ok(near.call(p.gems * 100, 200, 0.01), "借光：完美格擋該充一顆（%.2f）" % p.gems)
	# 換成別的武器，存量不會亂動；魔導具浮在外面，不在手上
	set_up.call("r-volley", 1)
	ok(p.style() == "rl" and p._wn.relic.get_parent() == p.body.root, "魔導具沒有浮在身邊（%s）" % p.style())
	p.present(0.03)
	ok(p.blade().origin.distance_to(p.ground() + Vector3(0, 1.5, 0)) < 1.6, "魔導具離人太遠：%s" % (p.blade().origin - p.ground()))

	# ---- 連珠、折光、斥開 ----
	for q in [[1, 5], [5, 6]]:
		set_up.call("r-volley", q[0])
		a.assign(put.call([["boar", 9.0]]))
		send("r-volley")
		tick(4)
		ok(w.fxs._l.shot.size() == q[1], "連珠第 %d 級該有 %d 發：%d" % [q[0], q[1], w.fxs._l.shot.size()])
		wait.call(a, 40)
	var volley := func(lv: int, d: float) -> int:
		set_up.call("r-volley", lv)
		a.assign(put.call([["boar", d]]))
		return shoot.call("r-volley", a, 60)[0].reduce(func(s, v): return s + v, 0)
	var tight: Array = [1.4, 3.0, 5.0, 8.0, 12.0].map(func(d): return volley.call(1, d))
	ok(tight[0] > tight[2] * 2 and volley.call(10, 12.0) > tight[4] * 3, "連珠：該貼著打才會全中，第 10 級遠的也追得到（%s、%d）" % [tight, volley.call(10, 12.0)])
	for q in [[1, 3], [5, 4]]:
		set_up.call("r-prism", q[0])
		a.assign(put.call([["boar", 5.0], ["boar", 9.0], ["boar", 13.0], ["boar", 13.0, 4.0], ["boar", 13.0, 8.0]]))
		var l: Array = shoot.call("r-prism", a, 40)
		var got := l.filter(func(v): return not v.is_empty()).map(func(v): return v[0])
		ok(got.size() == q[1] and near.call(got[1], got[0] * 0.7, 0.08) and near.call(got[2], got[0] * 0.49, 0.1), "折光第 %d 級該打到 %d 隻、一次剩七成：%s" % [q[0], q[1], l])
	for q in [[5, false], [10, true]]:
		set_up.call("r-prism", q[0])
		a.assign(put.call([["boar", 5.0], ["boar", 12.5]]))
		ok(shoot.call("r-prism", a, 40)[1].is_empty() != q[1], "折光第 %d 級：七公尺半外的那隻不對" % q[0])
	for q in [[1, 3.5, false], [5, 4.3, true]]:
		set_up.call("r-repel", q[0])
		a.assign(put.call([["wolf", 1.5], ["wolf", q[1]]]))
		var l: Array = shoot.call("r-repel", a, 20, true)
		ok(not l[0].is_empty() and a[0].pos.distance_to(p.pos) > 3.0 and l[1].is_empty() != q[2], "斥開第 %d 級：%s、推到 %.1f 公尺" % [q[0], l, a[0].pos.distance_to(p.pos)])
	set_up.call("r-repel", 10)
	a.assign(put.call([["wolf", 1.5]]))
	shoot.call("r-repel", a, 14)
	ok(a[0].stun_state(), "斥開第 10 級沒有震暈")

	# ---- 留守：自己射、招式從那裡出去、期間不回充 ----
	set_up.call("r-post", 1)
	a.assign(put.call([["boar", 8.0]]))
	send("r-post")
	tick(8)
	var home = R.post_of(p)
	ok(home != null and near.call(p.gems * 100, 400, 0.0), "留守：沒有留在外面，或沒花兩顆魔石（%.2f）" % p.gems)
	var spot: Vector3 = home.p
	var from: Vector2 = p.pos
	p.pos += p.facing().orthogonal() * 5.0
	var got: Array = wait.call(a, 60)
	ok(home.p == spot and got[0].size() >= 2 and p.gems < 4.05, "留守：該留在原地射（%s），而且不回充（%.2f）" % [got, p.gems])
	p.present(0.03)
	ok(p.blade().origin.distance_to(spot) < 1.0, "留守：魔導具的樣子沒有停在那裡（差 %.1f 公尺）" % p.blade().origin.distance_to(spot))
	wait.call(a, 130)
	ok(R.post_of(p) == null, "留守：六秒過了還在外面")
	wait.call(a, 30)
	ok(p.gems > 4.1, "留守結束後沒有開始回充（%.2f）" % p.gems)
	p.pos = from
	var n1 := 0
	for q in [1, 5]:
		set_up.call("r-post", q)
		a.assign(put.call([["bear", 6.0]]))
		var n: int = shoot.call("r-post", a, 170)[0].size()
		ok(n > n1 * 1.2, "留守第 5 級該射得更快：%d 下對 %d 下" % [n, n1])
		n1 = n
	set_up.call("r-post", 10)
	a.assign(put.call([["bear", 6.0]]))
	shoot.call("r-post", a, 240)
	ok(R.post_of(p) != null, "留守第 10 級該留九秒")

	# ---- 重壓：頭目也變慢、自己踩進去也走不快 ----
	set_up.call("r-press", 1)
	a.assign(put.call([["bear", 4.0], ["boar", 5.0, 2.0], ["boar", 11.0]]))
	got = shoot.call("r-press", a, 30)
	ok(has.call(a[0], "slow") and has.call(a[1], "slow") and got[2].is_empty() and got[0].size() >= 2, "重壓：頭目沒變慢，或打到圈外（%s）" % [got])
	var quick: float = p.run_speed()
	p.pos = a[0].pos + Vector2(2.0, 0)
	tick(2)
	ok(p.run_speed() < quick * 0.6, "重壓：自己踩進去該走不快（%.1f → %.1f）" % [quick, p.run_speed()])
	p.pos = from
	tick(8)
	ok(p.run_speed() > quick * 0.98, "重壓：走出來還是很慢")
	for q in [[10, 3.4], [15, 4.4]]:
		set_up.call("r-press", q[0])
		a.assign(put.call([["boar", 4.0]]))
		send("r-press")
		wait.call(a, int((q[1] - 0.4) * 30))
		ok(not w.fxs._l.field.is_empty() and not a[0].stun_state(), "重壓第 %d 級太早結束" % q[0])
		wait.call(a, 14)
		ok(w.fxs._l.field.is_empty() and a[0].stun_state(), "重壓第 %d 級：最後沒有再壓一下（%s）" % [q[0], a[0].state])
	set_up.call("r-press", 10, {}, 0)
	a.assign(put.call([["wolf", 5.0], ["wolf", 6.6]]))
	shoot.call("r-press", a, 30, true)
	ok(a[0].pos.distance_to(a[1].pos) < 1.3, "崩點：沒有往中間拖（相隔 %.1f 公尺）" % a[0].pos.distance_to(a[1].pos))
	set_up.call("r-press", 10, {}, 1)
	a.assign(put.call([["wolf", 2.5], ["wolf", 8.0]]))
	send("r-press")
	wait.call(a, 10)
	ok(p.run_speed() < quick * 0.6, "重域：自己也該走不快")
	p.pos = a[1].pos + Vector2(1.5, 0)
	got = wait.call(a, 20)
	ok(got[0].is_empty() and not got[1].is_empty(), "重域：沒有跟著自己走（%s）" % [got])
	p.pos = from

	# ---- 引力球 ----
	set_up.call("r-well", 1)
	a.assign(put.call([["wolf", 4.0, 1.8], ["bear", 5.0, -2.2]]))
	send("r-well")
	wait.call(a, 30, true)
	var side: float = absf((a[0].pos - from).dot(p.facing().orthogonal()))
	ok(side < 1.2, "引力球：沒有把旁邊的拖到中間（還離 %.1f 公尺）" % side)
	set_up.call("r-well", 1)
	a.assign(put.call([["boar", 12.5]]))
	got = shoot.call("r-well", a, 150)
	ok(got[0].size() >= 1 and lost.call(a[0]) < 400.0, "引力球：該慢慢飄到十二公尺（%s）" % [got])
	set_up.call("r-well", 15, {}, 0)
	a.assign(put.call([["boar", 7.0]]))
	send("r-well")
	tick(8)
	ok(w.fxs._l.gale.size() == 1 and w.fxs._l.gale[0].p.distance_to(a[0].pos) < 0.6, "定球：沒有放在敵人那裡")
	wait.call(a, 140)
	ok(w.ails.lifted(a[0]) or a[0].stun_state(), "引力球第 15 級：炸開沒有把敵人拋上去")
	set_up.call("r-well", 10)
	a.assign(put.call([["boar", 4.0]]))
	var slow_boom: int = shoot.call("r-well", a, 150)[0].max()
	set_up.call("r-well", 10, {}, 1)
	a.assign(put.call([["boar", 4.0]]))
	got = shoot.call("r-well", a, 40)
	ok(got[0].size() == 1 and got[0][0] > slow_boom * 1.4, "觸發：碰到就該炸，而且更痛（%s 對 %d）" % [got, slow_boom])

	# ---- 輕身 ----
	var hop := func(on: Array) -> float:
		var top := 0.0
		p.input.jump = 0.2
		for i in 45:
			tick()
			top = maxf(top, p.y - Forest.height(p.pos.x, p.pos.y))
			if on.has(i):
				p.input.jump = 0.2
		return top
	set_up.call("r-light", 1)
	a.assign(put.call([["boar", 20.0]]))
	var low: float = hop.call([])
	quick = p.run_speed()
	send("r-light")
	tick(12)
	ok(p.airy() and near.call(p.run_speed() * 100, quick * 125, 0.02), "輕身：沒有跑快兩成五（%.2f → %.2f）" % [quick, p.run_speed()])
	var high: float = hop.call([])
	ok(high > low * 1.7, "輕身：沒有跳得更高（%.2f → %.2f）" % [low, high])
	ok(hop.call([12]) < high * 1.1, "輕身：沒選浮步卻能在空中再跳")
	var fly := func(lv: int, on: bool) -> float:
		set_up.call("r-light", lv)
		a.assign(put.call([["boar", 1.8]]))
		if on:
			send("r-light")
			tick(12)
		var o: Vector2 = p.pos
		bash.call(a[0], {"lv": 3, "heavy": true})
		tick(20)
		return p.pos.distance_to(o)
	var f0: float = fly.call(1, false)
	var f1: float = fly.call(1, true)
	var f2: float = fly.call(15, true)
	ok(f1 > f0 * 1.6 and f2 < f0 * 1.2, "輕身：挨打該飛得遠、第 15 級不會（平常 %.1f、輕身 %.1f、15 級 %.1f 公尺）" % [f0, f1, f2])
	set_up.call("r-light", 10)
	send("r-light")
	tick(12)
	ok(p.buffs.airy > 14.0, "輕身第 10 級該有十五秒（%s）" % [p.buffs])
	set_up.call("r-light", 10, {}, 0)
	send("r-light")
	tick(12)
	var twice: float = hop.call([12])
	ok(twice > high * 1.3, "浮步：在空中跳不了第二次")
	ok(hop.call([12, 22, 32]) < twice * 1.1, "浮步：在空中只該多跳一次")
	set_up.call("r-light", 10, {}, 1)
	a.assign(put.call([["boar", 2.0], ["boar", 9.0]]))
	send("r-light")
	wait.call(a, 14)
	ok(p.blocked("r-light").contains("空中"), "落體：站在地上也能按（%s）" % p.blocked("r-light"))
	p.input.jump = 0.2
	wait.call(a, 10)
	p.press("r-light")
	got = wait.call(a, 40)
	ok(got[0].size() == 1 and got[1].is_empty() and got[0][0] > 100 and p.on_ground and not p.airy(), "落體：該砸一下就恢復（%s、%s）" % [got, p.buffs])

	# ---- 反轉 ----
	var toss := func(lv: int, alt: int, l: Array, n: int) -> Dictionary:
		set_up.call("r-flip", lv, {}, alt)
		a.assign(put.call(l))
		send("r-flip")
		var r := {"up": -1.0, "top": 0.0, "air": 0, "end": -1.0, "hits": a.map(func(_e): return [])}
		var hp := a.map(func(e): return e.hp)
		for i in n:
			tick()
			p.inv = 0.0
			if w.ails.lifted(a[0]):
				r.air += 1
				if r.up < 0.0:
					r.up = i / 30.0
				r.top = maxf(r.top, w.ails.of[a[0]].lift)
			elif r.up >= 0.0 and r.end < 0.0:
				r.end = i / 30.0
			for k in a.size():
				if a[k].hp < hp[k]:
					r.hits[k].append(roundi(hp[k] - a[k].hp))
				hp[k] = a[k].hp
		return r
	var t0: Dictionary = toss.call(1, -1, [["wolf", 5.0], ["bear", 6.5, 1.0]], 140)
	ok(t0.up > 1.0 and t0.up < 1.4 and t0.top > 1.8, "反轉：該隔一秒才浮起來、浮得夠高（%s）" % t0)
	ok(t0.hits[0].size() == 2 and t0.hits[0][1] > t0.hits[0][0] * 6 and t0.hits[1].size() == 2, "反轉：摔下來那一下才痛，頭目浮不起來也會痛（%s）" % [t0.hits])
	set_up.call("r-flip", 1)
	a.assign(put.call([["wolf", 5.0]]))
	send("r-flip")
	tick(20)
	a[0].pos += p.facing() * 6.0
	got = wait.call(a, 90)
	ok(got[0].is_empty(), "反轉：一秒內走開的還是抓到了（%s）" % [got])
	var t1: Dictionary = toss.call(10, 0, [["wolf", 5.0]], 140)
	var t2: Dictionary = toss.call(10, 1, [["wolf", 5.0]], 200)
	var t3: Dictionary = toss.call(10, -1, [["wolf", 5.0]], 140)
	ok(t1.up < t0.up - 0.3 and t1.air < t0.air * 0.7 and t1.hits[0][1] > t3.hits[0][1] * 1.15, "倒墜：該更快摔下來、更痛（%s 對 %s）" % [t1, t3])
	ok(t2.air > 95 and t2.hits[0].size() == 1, "無重：該浮三秒半，而且摔下來不痛（%s）" % t2)
	var t4: Dictionary = toss.call(15, -1, [["wolf", 5.0], ["bear", 7.0, 1.6]], 140)
	ok(t4.hits[1].size() == 3, "反轉第 15 級：摔下來沒有震到旁邊的（%s）" % [t4.hits])

	# ---- 黑星 ----
	set_up.call("r-black", 1)
	a.assign(put.call([["bear", 6.0], ["boar", 6.0, 5.0]]))
	send("r-black")
	var mid: Vector2 = p.pos + p.facing() * 6.0
	var gone: Array = []      # 每一格靠近多少。挨打被推的比較少，拖動才有這麼快
	for i in 60:
		var o: Vector2 = a[1].pos
		tick()
		a[1].state = "idle"
		gone.append(o.distance_to(mid) - a[1].pos.distance_to(mid))
	ok(gone.max() > 0.15, "黑星：該把沒被打退的敵人往中間拖（一格最多 %.2f 公尺）" % gone.max())
	set_up.call("r-black", 1)
	a.assign(put.call([["wolf", 6.0, 5.0], ["bear", 6.0], ["wolf", 17.0]]))
	send("r-black")
	from = p.pos
	p.input.move = Vector2(0, -1)
	got = wait.call(a, 90, true)
	ok(p.pos.distance_to(from) < 0.3 and p.art == "r-black", "黑星：維持的時候自己不該走得動（走了 %.1f 公尺、%s）" % [p.pos.distance_to(from), p.art])
	p.input.move = Vector2.ZERO
	ok(a[0].pos.distance_to(a[1].pos) < 3.0 and got[2].is_empty(), "黑星：沒有把旁邊的吸過來（還差 %.1f 公尺）" % a[0].pos.distance_to(a[1].pos))
	bash.call(a[0], {"lv": 3})
	ok(p.art == "r-black", "黑星：被打斷了")
	var last: Array = wait.call(a, 90, true)
	ok(last[1].max() > got[1].max() * 5 and p.art == "", "黑星：最後沒有炸開（%s → %s）" % [got[1], last[1]])
	set_up.call("r-black", 15, {}, 2)
	a.assign(put.call([["wolf", 6.0, 2.0], ["bear", 6.0]]))
	got = shoot.call("r-black", a, 215, true)
	var big: Array = got[1].filter(func(v): return v > got[1].min() * 3)
	ok(big.size() == 2 and big[1] > big[0], "坍縮：放開之後該再吸回來撞一次（%s）" % [got[1]])

	# ---- 岩彈 ----
	set_up.call("r-rock", 1)
	a.assign(put.call([["boar", 8.0], ["boar", 8.0, 1.6]]))
	got = shoot.call("r-rock", a, 50)
	ok(not got[0].is_empty() and not got[1].is_empty(), "岩彈：該砸中並碎到旁邊（%s）" % [got])
	set_up.call("r-rock", 1)
	a.assign(put.call([["boar", 16.0]]))
	got = shoot.call("r-rock", a, 60)
	ok(got[0].is_empty(), "岩彈：打不遠才對，十六公尺還打得到（%s）" % [got])
	set_up.call("r-rock", 10, {}, 0)
	a.assign(put.call([["boar", 6.0]]))
	send("r-rock")
	tick(5)
	ok(w.fxs._l.shot.size() == 3, "三連：該有三塊（%d）" % w.fxs._l.shot.size())
	set_up.call("r-rock", 10, {}, 1)
	a.assign(put.call([["boar", 6.0]]))
	shoot.call("r-rock", a, 40)
	ok(a[0].state == "stun" and lost.call(a[0]) > 0.0, "重彈：沒有砸倒（%s）" % a[0].state)

	# ---- 星屑：站著不動全中，走開就落空 ----
	for q in [[1, 5], [5, 7]]:
		set_up.call("r-hail", q[0])
		a.assign(put.call([["boar", 6.0]]))
		got = shoot.call("r-hail", a, 70)
		ok(got[0].size() == q[1], "星屑第 %d 級：站著不動該中 %d 顆（%s）" % [q[0], q[1], got])
	var stroll := func(alt: int) -> int:
		set_up.call("r-hail", 10, {}, alt)
		a.assign(put.call([["boar", 6.0]]))
		send("r-hail")
		var hp: float = a[0].hp
		var n := 0
		for i in 70:
			tick()
			if i > 8:
				a[0].pos += p.facing() * 3.6 / 30.0
			a[0].state = "idle"
			if a[0].hp < hp:
				n += 1
			hp = a[0].hp
		return n
	var sums := [0.0, 0.0]      # 落點有隨機，各走八趟算平均
	for i in 8:
		sums[0] += stroll.call(-1) / 8.0
		sums[1] += stroll.call(0) / 8.0
	ok(sums[0] < 4.0 and sums[1] >= sums[0] + 1.5, "星屑：七顆裡，走開之後剩下的該落空（平均中 %.1f 顆），追星該跟得上（平均中 %.1f 顆）" % sums)
	print("星屑，敵人走開：平均中 %.1f 顆；追星：平均中 %.1f 顆" % sums)
	var strew := [0, 0]      # 八趟裡，落在中間和旁邊各幾顆
	for i in 8:
		set_up.call("r-hail", 10, {}, 1)
		a.assign(put.call([["bear", 6.0], ["bear", 6.0, 4.2], ["bear", 6.0, -4.2]]))
		got = shoot.call("r-hail", a, 90)
		strew[0] += got[0].size()
		strew[1] += got[1].size() + got[2].size()
	ok(strew[1] >= 8 and strew[1] * 6 > strew[0], "散星：沒有散開（中間 %d 顆、旁邊 %d 顆）" % strew)
	print("散星八趟：中間 %d 顆、旁邊 %d 顆" % strew)

	# ---- 星環：三顆魔石、貼著才打得到 ----
	set_up.call("r-ring", 1)
	a.assign(put.call([["bear", 2.2], ["boar", 6.0]]))
	send("r-ring")
	ok(near.call(p.gems * 100, 300, 0.0), "星環該花三顆魔石（剩 %.1f）" % p.gems)
	got = wait.call(a, 270)
	ok(got[0].size() >= 12 and got[1].is_empty(), "星環：貼著的該一直挨打、六公尺外打不到（%d 下、%s）" % [got[0].size(), got[1]])
	set_up.call("r-ring", 10, {}, 0)
	a.assign(put.call([["bear", 2.2]]))
	var spun: Array = shoot.call("r-ring", a, 200)
	ok(spun[0].size() > got[0].size() * 0.8 and w.fxs._l.orbit.is_empty(), "疾轉：五秒內該打得和八秒一樣多下（%d 對 %d）" % [spun[0].size(), got[0].size()])
	set_up.call("r-ring", 10, {}, 1)
	a.assign(put.call([["boar", 9.0]]))
	got = shoot.call("r-ring", a, 100)
	ok(got[0].size() >= 4, "齊放：沒有全部射向九公尺外的敵人（%s）" % [got])

	# ---- 落星 ----
	set_up.call("r-fall", 1)
	a.assign(put.call([["boar", 6.0]]))
	got = shoot.call("r-fall", a, 50)
	ok(got[0].is_empty(), "落星：不到兩秒就砸下來了")
	got = wait.call(a, 30)
	ok(got[0][0] > 100 and a[0].stun_state(), "落星：該砸一下、砸暈（%s、%s）" % [got, a[0].state])
	var one: int = got[0].max()
	set_up.call("r-fall", 1)
	a.assign(put.call([["boar", 6.0]]))
	send("r-fall")
	tick(20)
	a[0].pos += p.facing() * 5.0
	ok(wait.call(a, 70)[0].is_empty(), "落星：走開了還是砸到")
	set_up.call("r-fall", 10)
	a.assign(put.call([["boar", 6.0]]))
	one = shoot.call("r-fall", a, 90)[0].max()
	set_up.call("r-fall", 10, {}, 0)
	a.assign(put.call([["boar", 6.0]]))
	got = shoot.call("r-fall", a, 110)
	ok(got[0].filter(func(v): return near.call(v, one * 0.6, 0.15) or v > one * 0.5).size() == 2, "雙落：該砸兩下、各輕四成（%s 對 %d）" % [got, one])
	set_up.call("r-fall", 10, {}, 1)
	a.assign(put.call([["boar", 6.0]]))
	got = shoot.call("r-fall", a, 40)
	ok(not got[0].is_empty() and near.call(got[0].max(), one * 0.65, 0.1), "急墜：一秒多該砸下來、輕三成半（%s 對 %d）" % [got, one])
	set_up.call("r-fall", 15)
	a.assign(put.call([["boar", 6.0]]))
	shoot.call("r-fall", a, 70)
	ok(wait.call(a, 60)[0].size() >= 3, "落星第 15 級：地面沒有在燒")

	# ---- 星隕：魔石全部用光，剩愈多落愈多 ----
	var rainy := func(lv: int, gems: float, alt: int = -1) -> Array:
		set_up.call("r-comet", lv, {}, alt)
		a.assign(put.call([["bear", 6.0]]))
		p.gems = gems
		send("r-comet")
		var left: float = p.gems
		for i in 40:
			wait.call(a, 1)
			if not w.fxs._l.rain.is_empty():
				break
		var n: int = 0 if w.fxs._l.rain.is_empty() else w.fxs._l.rain[0].all
		return [n, left, wait.call(a, 150)[0]]
	var c0: Array = rainy.call(1, 0.0)
	var c6: Array = rainy.call(1, 6.0)
	var c15: Array = rainy.call(15, 6.0)
	ok(c0[0] == 4 and c6[0] == 16 and c15[0] == 22 and c6[1] < 0.05, "星隕：沒魔石 4 顆、六顆 16 顆、第 15 級 22 顆，放完歸零（%d、%d、%d、剩 %.1f）" % [c0[0], c6[0], c15[0], c6[1]])
	var cx: Array = rainy.call(15, 6.0, 2)
	ok(cx[2].max() > c15[2].max() * 3, "巨星：最後沒有落下大的（%s 對 %s）" % [cx[2], c15[2]])

	# ---- 光束與咒印 ----
	set_up.call("r-ray", 1)
	a.assign(put.call([["boar", 4.0], ["boar", 9.0], ["boar", 13.0], ["boar", 9.0, 2.5], ["boar", 17.0]]))
	got = shoot.call("r-ray", a, 24)
	ok(got.slice(0, 3).all(func(v): return v.size() == 1) and got[3].is_empty() and got[4].is_empty(), "光束：該貫穿一直線十四公尺（%s）" % [got])
	one = got[0][0]
	set_up.call("r-ray", 5)
	from = p.pos
	p.pos -= p.facing() * 5.0      # 十七公尺外就是高台了，往後退才有地方放
	a.assign(put.call([["boar", 17.0]]))
	ok(not shoot.call("r-ray", a, 24)[0].is_empty(), "光束第 5 級該照到二十公尺")
	p.pos = from
	set_up.call("r-ray", 1)
	a.assign(put.call([["boar", 5.0], ["boar", 5.0, 1.9]]))
	mark.call(a[0])
	got = shoot.call("r-ray", a, 24)
	ok(not has.call(a[0], "mark") and got[0].reduce(func(s, v): return s + v, 0) > one * 1.8 and not got[1].is_empty(), "光束：照到的咒印沒有發動（%s）" % [got])
	set_up.call("r-ray", 10, {}, 0)
	a.assign(put.call([["boar", 8.0], ["boar", 7.6, 2.5], ["boar", 7.6, -2.5]]))
	got = shoot.call("r-ray", a, 24)
	ok(got.all(func(v): return v.size() == 1), "三束：該散成三束（%s）" % [got])
	set_up.call("r-ray", 10, {}, 1)
	a.assign(put.call([["boar", 6.0], ["boar", 0.5, 6.0]]))
	send("r-ray")
	wait.call([a[0]], 12)
	from = p.pos
	p.input.move = Vector2(1, 0)      # 往右邊轉過去
	var yaw0: float = p.dir.angle()
	wait.call(a, 36)
	p.input.move = Vector2.ZERO
	var turned: float = absf(angle_difference(yaw0, p.dir.angle()))
	ok(turned > 0.9 and turned < 1.9 and p.pos.distance_to(from) < 0.2, "掃光：該站著慢慢轉（轉了 %.2f 弧度、走了 %.1f 公尺）" % [turned, p.pos.distance_to(from)])
	var seal := func(lv: int, alt: int, l: Array) -> Array:
		set_up.call("r-seal", lv, {}, alt)
		a.assign(put.call(l))
		shoot.call("r-seal", a, 10)
		return a.map(func(e): return has.call(e, "mark"))
	var five := [["boar", 2.0], ["boar", 3.0], ["boar", 4.0], ["boar", 5.0], ["boar", 8.0]]
	ok(seal.call(1, -1, five) == [true, true, true, false, false], "咒印：該刻最近的三隻")
	ok(seal.call(10, 1, five) == [true, true, true, true, true] and w.ails.of[a[0]].mark < 7.6, "廣印：該全部刻上，而且撐得短")
	var pain := func() -> int:
		var hp: float = a[0].hp
		p.hurt(a[0], {"dmg": 100.0}, p.dir, {"pw": 1.0, "tags": [], "core": false, "soak": 0.0, "crit": 0.0, "hid": false, "id": "x"}, true)
		return roundi(hp - a[0].hp)
	set_up.call("r-seal", 10)
	a.assign(put.call([["boar", 2.0]]))
	one = pain.call()
	seal.call(10, -1, [["boar", 2.0]])
	var m1: int = pain.call()
	ok(seal.call(10, 0, [["boar", 2.0], ["boar", 3.0]]) == [true, false], "重印：該只刻一隻")
	var m2: int = pain.call()
	ok(near.call(m1, one * 1.2, 0.03) and near.call(m2, one * 1.4, 0.03), "印的加傷：沒印 %d、有印 %d、重印 %d" % [one, m1, m2])
	seal.call(15, -1, [["boar", 2.0]])
	ok(has.call(a[0], "slow") and w.ails.of[a[0]].mark > 11.0, "咒印第 15 級：沒有變慢，或沒有十二秒")

	# ---- 傳印、收印 ----
	var hand := func(lv: int, alt: int, l: Array, on: Array) -> Array:
		set_up.call("r-pass", lv, {}, alt)
		a.assign(put.call(l))
		for i in on:
			mark.call(a[i])
		p.gems = 2.0
		p.gem_wait = 9.0
		return shoot.call("r-pass", a, 12)
	five = [["boar", 4.0], ["boar", 6.0], ["boar", 7.0], ["boar", 8.0], ["boar", 9.0], ["boar", 13.0]]
	got = hand.call(1, -1, five, [0])
	ok(a.map(func(e): return has.call(e, "mark")) == [true, true, true, false, false, false] and got[1][0] < got[0][0] * 0.6, "傳印：該傳給旁邊兩隻、那一下輕一半（%s）" % [got])
	got = hand.call(10, 0, five, [0])
	ok(a.filter(func(e): return has.call(e, "mark")).size() == 5, "散印：該再多傳兩隻")
	got = hand.call(1, -1, five, [])
	ok(a.filter(func(e): return has.call(e, "mark")).is_empty() and got[1].is_empty(), "傳印：沒有印也傳得出去")
	got = hand.call(10, 1, five, [0, 1, 2, 3])
	ok(near.call(p.gems * 100, 400, 0.03) and a.filter(func(e): return has.call(e, "mark")).size() == 1, "收印：該收三個印、換三顆魔石（2 − 1 ＋ 3，剩 %.2f）" % p.gems)

	# ---- 鎖印 ----
	set_up.call("r-tie", 1)
	a.assign(put.call([["wolf", 4.0], ["bear", 7.0], ["wolf", 8.5, 3.0]]))
	got = shoot.call("r-tie", a, 10)
	ok(got[2].is_empty() and R.ties.size() == 1, "鎖印：該只鎖兩隻（%s）" % [got])
	var hp1: float = a[1].hp
	one = pain.call()
	ok(near.call(hp1 - a[1].hp, one * 0.35, 0.05), "鎖印：另一隻該分到三成半（%d → %.0f）" % [one, hp1 - a[1].hp])
	a[1].pos += p.facing() * 9.0
	tick(2)
	ok(R.ties.is_empty(), "鎖印：離太遠沒有斷")
	set_up.call("r-tie", 10, {}, 0)
	a.assign(put.call([["wolf", 4.0], ["bear", 7.0], ["wolf", 8.5, 3.0]]))
	shoot.call("r-tie", a, 10)
	var hps := a.map(func(e): return e.hp)
	one = pain.call()
	ok(near.call(hps[1] - a[1].hp, one * 0.25, 0.06) and near.call(hps[2] - a[2].hp, one * 0.25, 0.06), "三鎖：另外兩隻各該分到兩成半")
	set_up.call("r-tie", 10, {}, 1)
	a.assign(put.call([["wolf", 4.0], ["wolf", 10.0]]))
	got = shoot.call("r-tie", a, 40, true)
	ok(a[0].pos.distance_to(a[1].pos) < 2.5 and got[0].max() > got[0][0] * 1.8, "拉鎖：沒有拉到一起撞（相隔 %.1f、%s）" % [a[0].pos.distance_to(a[1].pos), got])

	# ---- 咒印爆發 ----
	var burst := func(lv: int, alt: int, on: Array) -> Array:
		set_up.call("r-burst", lv, {}, alt)
		a.assign(put.call([["boar", 2.5], ["boar", 11.0], ["boar", 11.0, 6.0]]))
		for i in on:
			mark.call(a[i])
		return shoot.call("r-burst", a, 80)
	got = burst.call(1, -1, [])
	ok(got[0].size() == 1 and got[1].is_empty(), "咒印爆發：沒刻印該只打到身邊（%s）" % [got])
	got = burst.call(1, -1, [0, 1])
	ok(got[0].reduce(func(s, v): return s + v, 0) > got[1].reduce(func(s, v): return s + v, 0) and got[2].is_empty() and not has.call(a[1], "mark"), "咒印爆發：該引爆十一公尺外的印（%s）" % [got])
	one = got[1].reduce(func(s, v): return s + v, 0)
	got = burst.call(15, 2, [1])
	ok(got[1].size() == 2, "連環：該炸兩輪（%s）" % [got])

	# ---- 魔盾 ----
	w.sandbox.god = false
	var struck := func() -> float:
		p.hp = p.profile.max_hp()
		p.vel = Vector2.ZERO
		p.set_state("idle")
		bash.call(a[0])
		return p.profile.max_hp() - p.hp
	set_up.call("r-aegis", 1)
	a.assign(put.call([["wolf", 1.8]]))
	var bare: float = struck.call()
	p.set_state("idle")
	send("r-aegis")
	got = wait.call(a, 12, true)
	ok(not got[0].is_empty() and a[0].pos.distance_to(p.pos) > 2.6, "魔盾：張開時沒有把旁邊的撞開（%s、%.1f 公尺）" % [got, a[0].pos.distance_to(p.pos)])
	wait.call(a, 10)
	var warded: float = struck.call()
	ok(near.call(warded, bare * 0.7, 0.04) and p.state == "idle", "魔盾：該少受三成傷、不會被小傷害打斷（%.1f → %.1f、%s）" % [bare, warded, p.state])
	var weak: int = p._reckon(a[0], {"dmg": 100.0}, p.dir, p.moonlight([]), true).dmg
	p.buffs.erase("aegis")
	ok(near.call(weak, p._reckon(a[0], {"dmg": 100.0}, p.dir, p.moonlight([]), true).dmg * 0.9, 0.02), "魔盾：開著的時候攻擊沒有變弱")
	w.sandbox.god = true
	set_up.call("r-aegis", 1)
	a.assign(put.call([["wolf", 5.0]]))
	shoot.call("r-aegis", a, 30)
	a[0].pos = p.pos + p.facing() * 1.6
	wait.call(a, 24, true)
	ok(a[0].pos.distance_to(p.pos) > 2.2, "魔盾：靠近的敵人沒有被彈開（%.1f 公尺）" % a[0].pos.distance_to(p.pos))
	set_up.call("r-aegis", 10)
	a.assign(put.call([["boar", 2.0]]))
	one = shoot.call("r-aegis", a, 12)[0].max()
	set_up.call("r-aegis", 10, {}, 0)
	a.assign(put.call([["boar", 2.0]]))
	got = shoot.call("r-aegis", a, 12)
	ok(near.call(got[0].max(), one * 2.0, 0.05) and p.buffs.aegis < 3.0, "反衝：該痛一倍、只撐三秒（%s 對 %d、%s）" % [got, one, p.buffs])

	# ---- 合盾、護符：同伴也罩得到 ----
	var hurts := func(m) -> float:
		m.hp = m.profile.max_hp()
		m.inv = 0.0
		m.set_state("idle")
		m.take_hit({"dmg": 20.0, "dir": -p.dir, "src": a[0], "lv": 1})
		return m.profile.max_hp() - m.hp
	set_up.call("r-aegis", 10, {}, 1)
	var mate = w.add_buddy()
	a.assign(put.call([["boar", 4.0]]))
	mate.pos = p.pos + Vector2(1.5, 0)
	var raw: float = hurts.call(mate)
	send("r-aegis")
	wait.call(a, 12)
	mate.pos = p.pos + Vector2(1.5, 0)
	tick()
	var kept: float = hurts.call(mate)
	ok(near.call(kept, raw * 0.7, 0.03), "合盾：旁邊的同伴該少受三成傷（%.1f → %.1f）" % [raw, kept])
	mate.pos = p.pos + Vector2(9.0, 0)
	tick(10)
	ok(near.call(hurts.call(mate), raw, 0.03), "合盾：走遠了還罩得到")
	# 護符貼給傷得最重的；雙符兩個人各一張
	set_up.call("r-charm", 10)
	mate.pos = p.pos + Vector2(1.5, 0)
	mate.hp = mate.profile.max_hp() * 0.4
	send("r-charm")
	tick(8)
	ok(R.charms.size() == 1 and R.charms[0].on == mate, "護符：沒有貼給傷得最重的人")
	ok(hurts.call(mate) == 0.0 and hurts.call(mate) > 0.0, "護符：替同伴擋一下就該用掉")
	set_up.call("r-charm", 10, {}, 0)
	mate.pos = p.pos + Vector2(1.5, 0)
	send("r-charm")
	tick(8)
	ok(R.charms.size() == 2 and R.charms[0].on != R.charms[1].on, "雙符：兩個人該各一張")
	w.remove_buddy(mate.who)

	# ---- 護符：擋下一次就沒了 ----
	w.sandbox.god = false
	set_up.call("r-charm", 1)
	a.assign(put.call([["boar", 3.0]]))
	shoot.call("r-charm", a, 10)
	ok(R.charms.size() == 1 and R.charms[0].on == p, "護符：只有自己時該貼自己（%d 張）" % R.charms.size())
	p.hp = 50.0
	var r1: String = bash.call(a[0])
	ok(r1 == "ward" and p.hp >= 50.0 and R.charms.is_empty() and p.state != "hit", "護符：沒有擋下第一下（%s、%.0f）" % [r1, p.hp])
	bash.call(a[0])
	ok(p.hp < 50.0, "護符：第二下也擋掉了")
	set_up.call("r-charm", 15)
	shoot.call("r-charm", a, 10)
	p.hp = 50.0
	p.wounds.fresh = 30.0
	bash.call(a[0])
	ok(p.hp > 50.0 + p.profile.max_hp() * 0.09 and p.inv > 0.9, "護符第 15 級：該收回一成生命、一秒打不到（%.0f、%.1f）" % [p.hp, p.inv])
	set_up.call("r-charm", 10, {}, 0)
	shoot.call("r-charm", a, 10)
	ok(R.charms.size() == 2, "雙符：只有自己時該貼兩張（%d）" % R.charms.size())
	set_up.call("r-charm", 10, {}, 1)
	a.assign(put.call([["boar", 3.0]]))
	shoot.call("r-charm", a, 10)
	bash.call(a[0])
	ok(lost.call(a[0]) > 50.0 and a[0].stun_state(), "爆符：碎掉時沒有炸到打過來的（%.0f）" % lost.call(a[0]))

	# ---- 逆咒 ----
	set_up.call("r-hex", 1)
	a.assign(put.call([["boar", 3.0], ["boar", 4.5]]))
	shoot.call("r-hex", a, 10)
	p.hp = p.profile.max_hp()
	bash.call(a[0])
	ok(lost.call(a[0]) > 30.0 and lost.call(a[1]) == 0.0 and p.hp < p.profile.max_hp(), "逆咒：該炸打過來的那隻，自己還是會受傷（%.0f、%.0f）" % [lost.call(a[0]), lost.call(a[1])])
	set_up.call("r-hex", 15, {}, 0)
	a.assign(put.call([["boar", 3.0], ["boar", 4.5]]))
	shoot.call("r-hex", a, 10)
	bash.call(a[0])
	ok(a[0].stun_state() and lost.call(a[1]) > 0.0 and has.call(a[0], "slow"), "逆流第 15 級：該暈、波及旁邊、變慢")
	bash.call(a[0])
	bash.call(a[0])
	var hp3: float = a[0].hp
	bash.call(a[0])
	ok(a[0].hp == hp3 and not p.buffs.has("curse"), "逆流：該只炸三次")
	set_up.call("r-hex", 10, {}, 1)
	a.assign(put.call([["boar", 4.0]]))
	shoot.call("r-hex", a, 10)
	ok(R.hexes.size() == 1 and lost.call(a[0]) == 0.0, "代咒：沒有貼在敵人身上")
	rush.call(a[0], 8.0)
	tick(4)
	ok(lost.call(a[0]) > 30.0, "代咒：敵人出手時沒有炸")

	# ---- 結界：震波、地刺、落晶進不來，走進來的擋不住 ----
	set_up.call("r-dome", 1)
	a.assign(put.call([["boar", 2.0]]))
	shoot.call("r-dome", a, 12)
	p.hp = 80.0
	ok(["wave", "spike", "drop"].all(func(k): return bash.call(a[0], {"kind": k}) == "ward") and p.hp >= 80.0, "結界：飛過來的沒有擋住（%.0f）" % p.hp)
	bash.call(a[0])
	ok(p.hp < 80.0, "結界：連走進來的也擋掉了")
	from = p.pos
	p.set_state("idle")
	p.pos += Vector2(5.0, 0)
	p.hp = 80.0
	bash.call(a[0], {"kind": "wave"})
	ok(p.hp < 80.0, "結界：走出來了還擋得住")
	p.pos = from
	set_up.call("r-dome", 10, {}, 1)
	a.assign(put.call([["boar", 9.0]]))
	shoot.call("r-dome", a, 12)
	p.pos += Vector2(5.0, 0)
	tick(2)
	ok(bash.call(a[0], {"kind": "wave"}) == "ward", "隨界：沒有跟著自己走")
	p.pos = from
	set_up.call("r-dome", 10, {}, 0)
	a.assign(put.call([["wolf", 2.0], ["boar", 8.0]]))
	send("r-dome")
	wait.call(a, 16, true)
	ok(a[0].pos.distance_to(p.pos) > 4.4, "固界：沒有把敵人擠出去（%.1f 公尺）" % a[0].pos.distance_to(p.pos))
	rush.call(a[1], 5.6)
	tick(6)
	ok(a[1].stun_state(), "固界：衝過來的沒有撞暈（%s）" % a[1].state)
	set_up.call("r-dome", 15)
	a.assign(put.call([["boar", 9.0]]))
	shoot.call("r-dome", a, 12)
	p.hp = 50.0
	p.wounds.fresh = 30.0
	p.wounds.calm = 0.0
	wait.call(a, 60)      # 兩秒：平常要等三秒才開始緩
	ok(p.hp > 51.0, "結界第 15 級：站在裡面沒有早一點緩過來（%.1f）" % p.hp)
	w.sandbox.god = true

	# ---- 七曜 ----
	set_up.call("r-seven", 1)
	a.assign(put.call([["bear", 2.6], ["boar", 7.5]]))
	got = shoot.call("r-seven", a, 100)
	ok(got[0].size() >= 2 and got[0][-1] > got[0][0] * 2 and got[1].is_empty(), "七曜：最後一下該最痛，圈外打不到（%s）" % [got])
	set_up.call("r-seven", 15, {}, 2)
	a.assign(put.call([["bear", 2.6], ["boar", 7.0]]))
	got = shoot.call("r-seven", a, 140)
	ok(got[0].size() >= 4 and got[1].size() >= 1, "列柱：光柱沒有往外推到七公尺（%s）" % [got])

	# ---- 被動 ----
	# 墜落：從半空摔下來再痛一次，滿級震到旁邊
	set_up.call("r-flip", 1)
	a.assign(put.call([["wolf", 4.0], ["boar", 5.5]]))
	w.ails.afflict(a[0], {"lift": 5.0}, Vector2.ZERO, p)
	ok(wait.call(a, 40)[0].is_empty(), "沒點墜落，摔下來也會痛")
	set_up.call("r-flip", 1, {"r-drop": 5})
	a.assign(put.call([["wolf", 4.0], ["boar", 5.5]]))
	w.ails.afflict(a[0], {"lift": 5.0}, Vector2.ZERO, p)
	got = wait.call(a, 40)
	ok(got[0].size() == 1 and got[1].size() == 1 and got[0][0] > got[1][0], "墜落滿級：該痛一下、也震到旁邊（%s）" % [got])
	# 隕石坑：第二顆砸進同一個坑更痛，砸過就填平
	var dig := func(on: Dictionary) -> Array:
		set_up.call("r-fall", 1, on)
		a.assign(put.call([["boar", 6.0]]))
		var l := []
		for i in 3:
			p.cds.clear()
			p.gems = 6.0
			p.set_state("idle")
			l.append(shoot.call("r-fall", a, 72)[0].max())
		return l
	var d0: Array = dig.call({})
	var d1: Array = dig.call({"r-pit": 5})
	ok(near.call(d0[1], d0[0], 0.02) and near.call(d1[1], d1[0] * 2.0, 0.04) and near.call(d1[2], d1[0], 0.04), "隕石坑：第二顆該痛一倍、第三顆恢復（%s 對 %s）" % [d1, d0])
	# 跳印
	set_up.call("r-seal", 1, {"r-leap": 5})
	a.assign(put.call([["wolf", 4.0], ["wolf", 6.0], ["wolf", 7.0], ["wolf", 8.0]]))
	mark.call(a[0])
	p.killed(a[0])
	ok(a.slice(1).map(func(e): return has.call(e, "mark")) == [true, true, false], "跳印滿級：該跳到旁邊兩隻")
	# 刻痕：印多撐
	set_up.call("r-seal", 1, {"r-ink": 5})
	a.assign(put.call([["boar", 3.0]]))
	shoot.call("r-seal", a, 4)
	ok(w.ails.of[a[0]].mark > 10.1, "刻痕：印該多撐兩秒半（%.1f）" % w.ails.of[a[0]].mark)
	# 打中回充：四種標籤，一次出招只算一次
	for q in [["r-press", "r-drag"], ["r-rock", "r-still"], ["r-ray", "r-read"], ["r-aegis", "r-near"]]:
		set_up.call(q[0], 1, {q[1]: 5})
		a.assign(put.call([["boar", 2.2], ["boar", 2.6, 0.6]]))
		p.gems = 3.0
		send(q[0])
		p.gem_wait = 9.0
		wait.call(a, 24)
		ok(near.call(p.gems * 100, 250, 0.01), "%s 滿級：打中該回充半顆、只算一次（%.2f）" % [Arts.name_of("relic", q[1]), p.gems])
	# 蓄盾：擋掉的存起來，下一次核心還回去；堅守回血
	w.sandbox.god = false
	set_up.call("r-aegis", 1, {"r-bank": 5, "r-oath": 5})
	a.assign(put.call([["boar", 6.0]]))
	shoot.call("r-aegis", a, 20)
	p.hp = 60.0
	bash.call(a[0], {"dmg": 100.0})
	ok(near.call(p.bank, 15.0, 0.02), "蓄盾：擋掉三十該存一半（%.1f）" % p.bank)
	set_up.call("r-dome", 1, {"r-bank": 5, "r-oath": 5})
	a.assign(put.call([["boar", 6.0]]))
	shoot.call("r-dome", a, 12)
	p.hp = 60.0
	p.wounds.fresh = 30.0
	for i in 5:
		bash.call(a[0], {"dmg": 100.0, "kind": "wave"})
	ok(near.call(p.bank, 200.0, 0.01) and p.hp > 60.0 + p.profile.max_hp() * 0.09, "蓄盾滿級上限該是兩百、堅守每擋一次收回 2%%（%.0f、%.0f）" % [p.bank, p.hp])
	w.sandbox.god = true
	var seven := func(v: float) -> int:
		set_up.call("r-seven", 1)
		a.assign(put.call([["bear", 2.6]]))
		p.bank = v
		got = shoot.call("r-seven", a, 100)
		ok(p.bank == 0.0, "蓄盾：放了核心沒有用掉")
		return got[0].max()
	ok(seven.call(200.0) > seven.call(0.0) + 150, "蓄盾：存的沒有加在七曜上")
	R.clear()
	w.sandbox.god = true

## 弦月：原地蓄力、往前掃開一大片，不會有東西飛出去。範圍、先後、等級變化、二選一、被動都要跟說明一樣
func _case_sword() -> void:
	var p = main.player
	var w = main.world
	var f: ArtFx = w.fxs
	var a: Array = []
	w.sandbox.god = true
	w.sandbox.even = true
	var set_up := func(id: String, lv: int, on: Dictionary = {}, alt: int = -1) -> void:
		use("sword", id, lv, alt)
		for k in on:
			grow().stage[k] = on[k]
		grow().touch()
		go()
		f.clear()
		tick(4)
		p.buffs.clear()
		p.cds.clear()
		p.hp = p.profile.max_hp()
		p.mp = 100.0
		p.st = p.profile.max_st()
		p.cover = 0.0
	# 靶子：[種類, 前方幾公尺, 右邊幾公尺]
	var put := func(l: Array) -> Array:
		var r := [foe(l[0][0], l[0][1])]
		for q in l.slice(1):
			r.append(w.add_enemy(w.make_enemy(q[0], p.pos + p.facing() * q[1] + Vector2(-p.facing().y, p.facing().x) * (q[2] if q.size() > 2 else 0.0), 0)))
		for e in r:
			e.max_hp = 99999.0
			e.hp = 99999.0
			e.yaw = p.yaw + PI
		p.ult = 100.0
		return r
	var lost := func(e) -> float: return 99999.0 - e.hp
	var near := func(x: float, y: float, k: float = 0.06) -> bool: return absf(x - y) <= maxf(1.5, absf(y) * k)
	var has := func(e, k: String) -> bool: return w.ails.has(e, k)
	# 等 n 格（n<0 是等到招式結束），靶子照樣發呆；回傳每一隻一下一下各痛多少。free 是不要管位置
	var wait := func(l: Array, n: int, free: bool = false) -> Array:
		var at := l.map(func(e): return e.pos)
		var was := l.map(func(e): return e.hp)
		var out := l.map(func(_e): return [])
		for k in (n if n > 0 else 300):
			if n < 0 and p.art == "":
				break
			tick()
			for i in l.size():
				if l[i].hp < was[i]:
					out[i].append(roundi(was[i] - l[i].hp))
				was[i] = l[i].hp
				if not free:
					l[i].pos = at[i]
				l[i].set("poise", 0.0)
				if not l[i].state in ["stun", "stagger", "flinch"]:
					l[i].state = "idle"
					l[i].t = 0.1
		return out
	var shoot := func(id: String, l: Array, n: int = -1, free: bool = false) -> Array:
		send(id)
		return wait.call(l, n, free)
	# 挨一下
	var bash := func(src, info: Dictionary = {}) -> String:
		p.inv = 0.0
		return p.take_hit({"dmg": 20.0, "dir": (p.pos - src.pos).normalized(), "src": src, "lv": 1}.merged(info, true))
	var side := func(e) -> float: return (p.pos - e.pos).normalized().dot(e.facing())      # 1 是在牠正面，-1 是背後，0 是側面

	# ---- 通用 ----
	set_up.call("s-cross", 10)
	a.assign(put.call([["boar", 1.8]]))
	send("s-cross")
	tick(9)
	ok(has.call(a[0], "bleed"), "十字斬十級：第一劍沒有流血")
	ok(not str(Arts.art("sword", "s-cross")).contains("wave"), "十字斬還會放劍氣")

	# ---- 踏步連刺 ----
	for q in [[1, -1, 3], [10, -1, 5], [10, 1, 8], [10, 0, 5]]:
		set_up.call("s-lunge", q[0], {}, q[1])
		a.assign(put.call([["boar", 1.7]]))
		var from: Vector2 = p.pos
		var hits: Array = shoot.call("s-lunge", a)[0]
		ok(hits.size() == q[2], "踏步連刺 %d 級變化 %d：打了 %s" % [q[0], q[1], hits])
		if q[1] == 1:
			ok(p.pos.distance_to(from) < 0.9, "急刺：該站在原地，走了 %.1f 公尺" % p.pos.distance_to(from))
		if q[1] == 0:
			ok((p.pos - a[0].pos).dot(a[0].pos - from) > 0.0 and p.facing().dot((a[0].pos - p.pos).normalized()) > 0.7, "穿身：沒有停在背後看著敵人（在前面 %.1f、朝向 %.2f）" % [(p.pos - a[0].pos).dot((a[0].pos - from).normalized()), p.facing().dot((a[0].pos - p.pos).normalized())])
	# 刺到一半轉不了：敵人繞到旁邊就刺空
	set_up.call("s-lunge", 1)
	a.assign(put.call([["boar", 1.7]]))
	send("s-lunge")
	tick(6)
	var d0: Vector2 = p.dir
	a[0].pos = p.pos + d0.orthogonal() * 1.7
	wait.call(a, -1)
	ok(p.dir.dot(d0) > 0.99, "踏步連刺：刺到一半還會轉向")

	# ---- 飛刺 ----
	var gone := {}
	for alt in [-1, 0, 1]:
		set_up.call("s-fly", 10, {}, alt)
		a.assign(put.call([["boar", 3.0]]))
		var from: Vector2 = p.pos
		var hits: Array = shoot.call("s-fly", a)[0]
		gone[alt] = p.pos.distance_to(from)
		ok(hits.size() == (2 if alt == 0 else 1), "飛刺變化 %d：打了 %s" % [alt, hits])
		ok(near.call(p.cds["s-fly"][1], 4.0 if alt == 1 else 8.0, 0.01), "飛刺變化 %d：冷卻 %.1f 秒" % [alt, p.cds["s-fly"][1]])
	ok(gone[-1] > 5.0 and gone[1] < gone[-1] * 0.65 and gone[0] < gone[-1] * 0.7, "飛刺飛多遠：平常 %.1f、回馬 %.1f、短飛 %.1f" % [gone[-1], gone[0], gone[1]])

	# ---- 虛招 ----
	var feint := func(busy: bool, alt: int) -> float:
		set_up.call("s-feint", 10, {}, alt)
		a.assign(put.call([["boar", 2.0]]))
		send("s-feint")
		for k in 60:
			if p.art == "":
				break
			a[0].state = "tele" if busy and p._i < 2 else "idle"      # 野豬刨地就是要衝過來了
			a[0].t = 0.1
			tick()
			if p._i == 1 and p.t > 0.2 and alt == 1:
				ok(side.call(a[0]) < -0.6, "虛招（繞背）：沒有閃到背後（%.2f）" % side.call(a[0]))
				alt = 9
		return lost.call(a[0])
	var no: float = feint.call(false, -1)
	var yes: float = feint.call(true, -1)
	ok(yes > no * 1.6, "虛招：騙到 %.0f、沒騙到 %.0f" % [yes, no])
	feint.call(false, 1)
	feint.call(true, 0)
	ok(not p.cds.has("s-feint"), "虛招（連騙）：騙到之後還在冷卻")
	feint.call(false, 0)
	ok(p.cds.has("s-feint"), "虛招（連騙）：沒騙到也不用冷卻")

	# ---- 追刺 ----
	var chase := func(kind: String, lv: int, dizzy: bool) -> int:
		set_up.call("s-chase", lv)
		a.assign(put.call([[kind, 2.0]]))
		if dizzy:
			a[0].set_state("stun")
		var n := 1
		send("s-chase")
		for i in 6:
			for k in 60:
				if p.art == "":
					break
				tick()
				a[0].set("poise", 0.0)
			if p.blocked("s-chase") != "":
				break
			n += 1
			send("s-chase")
		return n
	for q in [["boar", 1, true, 3], ["boar", 10, true, 4], ["boar", 10, false, 1], ["bear", 10, false, 1]]:      # 站得穩的只刺得到一劍
		var n: int = chase.call(q[0], q[1], q[2])
		ok(n == q[3], "追刺 %s %d 級（站不穩 %s）：連追 %d 劍，該是 %d" % [q[0], q[1], q[2], n, q[3]])
		ok(p.cds.has("s-chase"), "追刺追完沒有進冷卻")
	set_up.call("s-chase", 10, {}, 1)
	a.assign(put.call([["boar", 2.0]]))
	send("s-chase")
	tick(6)
	ok(has.call(a[0], "bleed") and a[0].push.length() < 3.0, "追刺（纏步）：流血 %s、還把人打退 %.1f" % [has.call(a[0], "bleed"), a[0].push.length()])
	var pinned := func(alt: int) -> bool:      # 把人往高台推
		set_up.call("s-chase", 10, {}, alt)
		p.pos += p.facing() * 11.5
		p.y = Forest.height(p.pos.x, p.pos.y)
		a.assign(put.call([["wolf", 1.8]]))
		for i in 4:
			a[0].set_state("stun")
			a[0].t = -2.0
			send("s-chase")
			for k in 60:
				if p.art == "":
					break
				tick()
		tick(20)
		gone[alt] = lost.call(a[0])
		return a[0].state == "stun" and a[0].t > -1.9
	pinned.call(0)
	pinned.call(-1)
	ok(gone[0] > gone[-1] + 70.0, "追刺（釘牆）：撞到牆沒有釘住（%.0f、平常 %.0f）" % [gone[0], gone[-1]])

	# ---- 劍舞千刺・覺醒 ----
	for alt in [-1, 2]:
		set_up.call("s-thousand", 1, {}, alt)
		a.assign(put.call([["boar", 3.0], ["boar", 14.0, 0.0]]))
		send("s-thousand")
		var late := 0.0
		for k in 160:
			if p.art == "":
				break
			tick()
			a[1].pos = a[0].pos + (a[0].pos - p.pos).normalized() * 3.0      # 一直站在第一隻背後
			if p._i == 2 and p.t < 0.57:
				late = lost.call(a[1])
		ok((lost.call(a[1]) - late > 40.0) == (alt == 2), "劍舞千刺（%s）：站在後面的那隻，收尾之後又痛了 %.0f" % ["覺醒" if alt == 2 else "平常", lost.call(a[1]) - late])
		gone[alt] = lost.call(a[0])
	ok(gone[2] > gone[-1] * 1.05, "劍舞千刺（覺醒）：傷口沒有再亮一次（%.0f、%.0f）" % [gone[-1], gone[2]])

	# 光從背後穿出去：一直站很遠的那隻，行禮之後才走到傷口的正後方
	set_up.call("s-thousand", 1, {}, 2)
	a.assign(put.call([["boar", 3.0], ["boar", 3.0, 40.0]]))
	send("s-thousand")
	for k in 160:
		if p.art == "":
			break
		tick()
		if p._i == 2 and p.t > 0.5:
			a[1].pos = a[0].pos + (a[0].pos - p.pos).normalized() * 3.0
	ok(lost.call(a[1]) > 25.0, "劍舞千刺（覺醒）：光沒有穿到後面那隻（%.0f）" % lost.call(a[1]))
	# 只剩一個對手，第二劍起只剩一半
	set_up.call("s-thousand", 1)
	a.assign(put.call([["boar", 3.0]]))
	send("s-thousand")
	var pricks: Array = wait.call(a, 90)[0]
	ok(pricks.size() > 8 and near.call(pricks[1], pricks[0] * 0.5, 0.1) and near.call(pricks[7], pricks[0] * 0.5, 0.1), "劍舞千刺：重複刺同一隻該只剩一半 %s" % [pricks])

	# ---- 側身斬：閃出去之後要轉回來砍得到，畫面慢（每秒三十格）也一樣 ----
	for lv in [1, 5, 10]:
		for far in [1.9, 2.4]:
			set_up.call("s-side", lv)
			a.assign(put.call([["boar", far]]))
			send("s-side")
			ok(wait.call(a, 20)[0].size() == 1, "側身斬第 %d 級：前面 %.1f 公尺那隻沒有打到" % [lv, far])

	# ---- 反擊斬 ----
	var ripo := func(read: bool, alt: int) -> Array:
		set_up.call("s-ripo", 10, {}, alt)
		a.assign(put.call([["boar", 1.8]]))
		p.cds["s-ripo"] = [5.0, 6.0]
		if read:
			p.buff("read", 5.0)
		else:
			p.cds.clear()
		return shoot.call("s-ripo", a)[0]
	var r0: Array = ripo.call(false, -1)
	var r1: Array = ripo.call(true, -1)
	ok(r0.size() == 1 and r1.size() == 1 and near.call(r1[0], r0[0] * 2.0), "反擊斬：平常 %s、剛擋下 %s（冷卻中也要能按）" % [r0, r1])
	var r2: Array = ripo.call(true, 0)
	ok(r2.size() == 2 and near.call(r2[0], r1[0] * 0.7, 0.08) and a[0].state == "stun", "反擊斬（雙影）：%s、%s" % [r2, a[0].state])
	var r3: Array = ripo.call(true, 1)
	var r4: Array = ripo.call(false, 1)
	ok(near.call(r3[0], r0[0] * 3.0, 0.1) and near.call(r4[0], r0[0] * 0.5, 0.1), "反擊斬（孤注）：擋下 %s、沒擋 %s、平常 %s" % [r3, r4, r0])

	# ---- 撥轉 ----
	for alt in [-1, 0, 1]:
		set_up.call("s-turn", 10, {}, alt)
		a.assign(put.call([["wolf", 1.8], ["boar", -1.8, 0.0]]))      # 狼從前面咬，後面還站著一隻野豬
		send("s-turn")
		tick(3)
		ok(bash.call(a[0], {"lv": 2}) == "guard" or p._i == 1, "撥轉：二級的攻擊沒有撥開")
		var where := 9.0
		for k in 60:
			if p.art == "":
				break
			tick()
			if p._i == 2 and where > 8.0:
				where = side.call(a[0])
		if alt == 0:
			ok(where < -0.6, "撥轉（繞背）：人在牠的 %.2f" % where)
		else:
			ok(where < 0.95, "撥轉變化 %d：沒有繞開正面（%.2f）" % [alt, where])
		ok(lost.call(a[0]) > 80.0, "撥轉變化 %d：側面那一刺 %.0f" % [alt, lost.call(a[0])])
		ok(lost.call(a[1]) > 25.0, "撥轉變化 %d：旁邊那隻只痛了 %.0f" % [alt, lost.call(a[1])])
	# 三級的重擊、整片的攻擊、背後都擋不住
	for id in ["s-turn", "s-stance"]:
		for info in [{"lv": 3}, {"area": true}, {"back": true}]:
			set_up.call(id, 1)
			a.assign(put.call([["wolf", 1.8]]))
			send(id)
			tick(3)
			if info.has("back"):
				a[0].pos = p.pos - p.dir * 1.8
			bash.call(a[0], info)
			ok(p.art == "" and p.ctx.get("parried", false) == false, "%s 擋得下 %s" % [id, info])

	# ---- 招架架式 ----
	set_up.call("s-stance", 10, {}, 0)
	a.assign(put.call([["wolf", 1.8]]))
	send("s-stance")
	var back := 0
	for k in 300:
		if p.art == "":
			break
		if p._i == 0 and p.t > 0.1:
			a[0].pos = p.pos + p.dir * 1.8
			back += 1
			bash.call(a[0])
		tick()
	ok(back == 3, "招架架式（迴環）：還了 %d 次，最多該是三次" % back)
	var twist := {}
	for alt in [-1, 1]:
		set_up.call("s-stance", 10, {}, alt)
		a.assign(put.call([["wolf", 1.8]]))
		send("s-stance")
		tick(3)
		bash.call(a[0])
		wait.call(a, -1)
		twist[alt] = [lost.call(a[0]), has.call(a[0], "crack"), a[0].state]
	ok(twist[-1][0] > 90.0 and not twist[-1][1] and twist[1][0] < twist[-1][0] * 0.4 and twist[1][1] and twist[1][2] == "stun", "招架架式（絞落）：%s" % [twist])

	# ---- 纏劍 ----
	for q in [[1, -1, 2.0], [5, -1, 2.5], [10, 1, 1.7]]:
		set_up.call("s-bind", q[0], {}, q[1])
		a.assign(put.call([["wolf", 1.8]]))
		send("s-bind")
		var held := 0
		var acted := false
		for k in 200:
			if p.art == "" or p._i > 0:
				break
			tick()
			held += 1
			acted = acted or not a[0].foresee().is_empty()
			ok(has.call(a[0], "bind"), "纏劍壓到第 %d 格鬆掉了" % k)
		ok(near.call(held, q[2] * 30.0, 0.05) and not acted, "纏劍 %d 級變化 %d：壓了 %.2f 秒，該是 %.1f（牠還能出手 %s）" % [q[0], q[1], held / 30.0, q[2], acted])
		ok(q[1] != 1 or has.call(a[0], "bleed") and lost.call(a[0]) > 60.0, "纏劍（滑刺）：%.0f" % lost.call(a[0]))
		wait.call(a, -1)
		ok(not has.call(a[0], "bind") and lost.call(a[0]) > 80.0, "纏劍放開：還壓著 %s、痛 %.0f" % [has.call(a[0], "bind"), lost.call(a[0])])
	# 壓住的時候，敵人的動作一格都不會往前走
	set_up.call("s-bind", 1)
	a.assign(put.call([["boar", 1.9]]))
	send("s-bind")
	for k in 40:
		if w.ails.has(a[0], "bind"):
			break
		tick()
	ok(w.ails.has(a[0], "bind"), "纏劍：沒有壓住")
	var went := 0.0
	for k in 24:
		tick()
		went = maxf(went, a[0].t)
	ok(w.ails.has(a[0], "bind") and went < 0.05, "纏劍：被壓住的野豬還在動（%s、走了 %.2f 秒）" % [a[0].state, went])
	# 自己被打斷就鬆開；頭目一半時間；使盡全力的時候壓不住
	set_up.call("s-bind", 1)
	a.assign(put.call([["wolf", 1.8], ["boar", -2.0]]))
	send("s-bind")
	tick(10)
	bash.call(a[1], {"lv": 3})
	tick(14)
	ok(p.art == "" and not has.call(a[0], "bind"), "纏劍被打斷，敵人還被壓著")
	for q in [["walk", true], ["charge", false]]:
		set_up.call("s-bind", 1)
		a.assign(put.call([["bear", 2.4]]))
		a[0].set_state(q[0])
		send("s-bind")
		var held := 0
		while p.art != "" and p._i == 0 and held < 200:
			tick()
			held += 1
		ok((held > 20) == q[1] and held < 40, "纏劍壓巨熊（%s）：%d 格" % [q[0], held])
	set_up.call("s-bind", 1)
	put.call([["wolf", 9.0]])
	send("s-bind")
	tick(3)
	ok(p.art == "", "纏劍沒搆到人還站著")
	for alt in [-1, 0]:
		set_up.call("s-bind", 10, {}, alt)
		a.assign(put.call([["wolf", 1.8]]))
		var from: Vector2 = a[0].pos
		send("s-bind")
		p.input.cam_yaw = p.yaw
		p.input.move = Vector2(0, 1)
		tick(50)
		p.input.move = Vector2.ZERO
		gone[alt] = (a[0].pos - from).dot(p.dir)
	ok(gone[-1] < 0.3 and gone[0] > 0.9, "纏劍帶著走：平常拖了 %.1f 公尺、變化 %.1f" % [gone[-1], gone[0]])

	# ---- 終幕 ----
	for alt in [-1, 2]:
		set_up.call("s-final", 1, {}, alt)
		a.assign(put.call([["boar", 1.8], ["boar", 2.4, 0.6]]))
		var hits: Array = shoot.call("s-final", a)
		ok(hits[0].size() == (10 if alt == 2 else 9) and hits[1].is_empty(), "終幕：目標 %d 劍、旁邊那隻 %d 劍" % [hits[0].size(), hits[1].size()])
		gone[alt] = lost.call(a[0])
	ok(gone[2] > gone[-1] * 1.3, "終幕（覺醒）：%.0f、%.0f" % [gone[-1], gone[2]])
	set_up.call("s-final", 1, {}, 2)
	a.assign(put.call([["boar", 1.8]]))
	send("s-final")
	tick(24)
	ok(has.call(a[0], "root"), "終幕（覺醒）：前八劍沒有把人釘在原地")

	# ---- 決鬥者的被動 ----
	for q in [[0, 8], [4, 10], [5, 12]]:      # 連珠：八劍裡第三、第六劍各多一（兩）劍
		set_up.call("s-lunge", 10, {"s-beads": q[0]}, 1)
		a.assign(put.call([["boar", 1.7]]))
		send("s-lunge")
		var hits: Array = wait.call(a, 70)[0]
		ok(hits.size() == q[1], "連珠 %d 級：%s" % [q[0], hits])
	set_up.call("s-lunge", 1, {"s-beads": 4})
	a.assign(put.call([["boar", 1.7]]))
	send("s-lunge")
	ok(wait.call(a, 50)[0].size() == 4, "連珠：三劍該打四下")
	ok(p._pricks == 3, "連珠：連著刺了 %d 下" % p._pricks)
	a.assign(put.call([["boar", 1.7]]))
	p.cds.clear()
	send("s-lunge")
	ok(wait.call(a, 50)[0].size() == 4 and p._pricks == 3, "連珠：換一隻要重新算")
	for lv in [0, 5]:
		set_up.call("s-lunge", 1, {"s-sure": lv})
		put.call([["boar", 1.7]])
		p.buff("read", 5.0)
		send("s-lunge")
		gone[lv] = p.ctx.crit
	ok(near.call(gone[5] - gone[0], 100.0, 0.01), "必中：看破之後會心率多了 %.0f" % (gone[5] - gone[0]))

	# ---- 盾擊 ----
	var dizzy := func(e) -> float:      # 還要暈幾秒
		return 0.0 if e.state != "stun" else Ailments.NAT.get(e.kind, 2.0) - e.t
	set_up.call("s-bash", 1)
	a.assign(put.call([["boar", 1.6]]))
	send("s-bash")
	tick(8)
	var short: float = dizzy.call(a[0])
	set_up.call("s-bash", 10, {}, 1)
	a.assign(put.call([["boar", 1.6]]))
	send("s-bash")
	tick(8)
	ok(short > 1.5 and dizzy.call(a[0]) > 4.0 and lost.call(a[0]) == 0.0, "盾擊暈 %.1f 秒、怒擊暈 %.1f 秒，怒擊傷害 %.0f" % [short, dizzy.call(a[0]), lost.call(a[0])])
	for k in [0, 1]:      # 二十秒內第二次站得住，過了就又會暈
		wait.call(a, 30)
		a[0].set_state("idle")
		if k == 1:
			w.time += 21.0
		p.cds.clear()
		send("s-bash")
		tick(8)
		ok((dizzy.call(a[0]) > 4.0) == (k == 1), "怒擊第 %d 次：暈 %.1f 秒" % [k + 2, dizzy.call(a[0])])
	a[0].set_state("stun")
	a[0].t = Ailments.NAT.get("boar", 2.0) - 4.0
	a[0].take_hit({"dmg": 5.0, "dir": Vector2.UP, "src": p, "stun": 0.6, "ail": {"stun": 0.6}})
	ok(dizzy.call(a[0]) > 3.5, "暈四秒的敵人再挨一下短的，剩 %.1f 秒" % dizzy.call(a[0]))
	set_up.call("s-bash", 10, {}, 0)
	a.assign(put.call([["wolf", 1.6], ["boar", 4.2]]))
	var at0: Vector2 = a[0].pos
	send("s-bash")
	tick(24)
	ok(a[0].pos.distance_to(at0) > 1.5 and lost.call(a[1]) > 20.0, "盾擊（推撞）：飛了 %.1f 公尺、撞到別人 %.0f" % [a[0].pos.distance_to(at0), lost.call(a[1])])

	# ---- 盾牆 ----
	var guard := func(id: String, lv: int, alt: int, from_back: bool) -> float:      # 立著的時候挨一下掉多少血
		set_up.call(id, lv, {}, alt)
		a.assign(put.call([["wolf", -1.8 if from_back else 1.8]]))
		w.sandbox.god = false
		send(id)
		p.dir = -(p.pos - a[0].pos).normalized() if not from_back else (p.pos - a[0].pos).normalized()
		tick(4)
		p.hp = 60.0
		bash.call(a[0], {"lv": 3, "dmg": 20.0})
		var got: float = 60.0 - p.hp
		w.sandbox.god = true
		return got
	ok(guard.call("s-wall", 1, -1, false) < 0.1 and guard.call("s-wall", 1, -1, true) > 5.0, "盾牆：正面要全擋、背後是空的")
	ok(guard.call("s-wall", 10, 0, true) < 0.1 and a[0].state == "stun", "盾牆（反震）：背後也要擋得下，還要震暈（%s）" % a[0].state)
	for q in [[1, -1, 90, false], [5, -1, 120, false], [10, 0, 60, false], [10, 1, 120, true]]:
		set_up.call("s-wall", q[0], {}, q[1])
		put.call([["wolf", 9.0, 3.0]])
		w.enemies[0].state = "idle"
		send("s-wall")
		var from: Vector2 = p.pos
		p.input.move = Vector2(0, 1)
		p.input.cam_yaw = p.yaw
		var n := 0
		while p.art != "" and n < 200:
			tick()
			w.enemies[0].pos = from + Vector2(9, 9)
			n += 1
			if n == 40:
				ok((p.pos.distance_to(from) > 0.8) == q[3], "盾牆 %d 級變化 %d：走了 %.1f 公尺" % [q[0], q[1], p.pos.distance_to(from)])
		p.input.move = Vector2.ZERO
		ok(absi(n - q[2]) < 6, "盾牆 %d 級變化 %d：立了 %.1f 秒" % [q[0], q[1], n / 30.0])

	# ---- 盾後刺 ----
	ok(guard.call("s-poke", 1, -1, false) < 0.1 and p.art == "s-poke" and guard.call("s-poke", 1, -1, true) > 5.0, "盾後刺：刺的時候正面要擋得住")
	var poke := func(hit: bool, alt: int) -> Array:
		set_up.call("s-poke", 10, {}, alt)
		a.assign(put.call([["boar", 1.8]]))
		send("s-poke")
		var at1: Vector2 = a[0].pos
		var l := []
		var was: float = a[0].hp
		var push := 0.0
		for k in 200:
			if p.art == "":
				break
			if hit and k == 9:
				bash.call(a[0])
			tick()
			push = maxf(push, a[0].push.length())
			if a[0].hp < was:
				l.append(roundi(was - a[0].hp))
			was = a[0].hp
			a[0].pos = at1
			a[0].state = "idle"
			a[0].t = 0.1
		return [l, push]
	var k0: Array = poke.call(false, -1)
	ok(k0[0].size() == 7, "盾後刺十級該刺六劍再補一劍：%s" % [k0])
	var k1: Array = poke.call(true, 0)
	ok(k1[0].size() == 7 and near.call(k1[0][1], k0[0][1] * 2.0, 0.1) and near.call(k1[0][2], k0[0][2], 0.1), "盾後刺（擋刺）：只有擋下的下一刺加倍 %s，平常 %s" % [k1[0], k0[0]])
	ok(poke.call(false, 1)[1] > 8.0 and k0[1] < 4.0, "盾後刺（盾推）：最後沒有推開")

	# ---- 擲盾：盾回來之前手上沒有東西 ----
	set_up.call("s-disc", 1)
	a.assign(put.call([["boar", 5.0], ["boar", 7.0, 1.5]]))
	send("s-disc")
	tick(8)
	ok(f.flung(p) and not p.has_shield() and not p._shield.visible, "擲盾：盾飛出去了，手上還看得到（飛著 %s、有盾 %s、看得到 %s）" % [f.flung(p), p.has_shield(), p._shield.visible])
	ok(p.blocked("s-bash").contains("盾"), "盾還沒回來，盾擊照樣放得出來：%s" % p.blocked("s-bash"))
	while p.art != "":
		tick()
	if f.flung(p):
		p.input.block = true
		tick(2)
		ok(p.state != "block", "盾還沒回來就擋得住")
		p.input.block = false
	var n0 := 0
	while f.flung(p) and n0 < 120:
		tick()
		n0 += 1
	tick(2)
	ok(n0 < 120 and p.has_shield() and p._shield.visible and p.blocked("s-bash") == "", "擲盾：盾沒有回到手上（%d 格）" % n0)
	p.input.block = true
	tick(3)
	ok(p.state == "block", "盾回來了還不能擋（%s）" % p.state)
	p.input.block = false
	tick(3)
	# 嵌住：再按叫回來沿路再撞；不按四秒後自己回來
	for call in [true, false]:
		set_up.call("s-disc", 10, {}, 0)
		a.assign(put.call([["boar", 6.0], ["boar", 12.0, 9.0]]))      # 第二隻先站遠一點，盾飛過去之後才擋在路上
		send("s-disc")
		wait.call(a, 24)
		ok(f.flung(p) and p.buffs.has("lodge") and lost.call(a[0]) > 40.0, "擲盾（嵌住）：沒有卡在敵人身上（%s）" % [p.buffs.keys()])
		a[1].pos = p.pos.lerp(a[0].pos, 0.5)
		if call:
			ok(p.blocked("s-disc") == "", "擲盾（嵌住）：叫不回來：%s" % p.blocked("s-disc"))
			send("s-disc")
		var n := 0
		while f.flung(p) and n < 200:
			wait.call(a, 1)
			n += 1
		tick(2)
		ok((n < 40 if call else n > 80 and n < 150) and p.has_shield() and lost.call(a[1]) > 30.0 and not p.buffs.has("lodge"), "擲盾（嵌住，%s）：%d 格後回來、路上那隻痛 %.0f" % ["叫回來" if call else "等牠自己回來", n, lost.call(a[1])])
	set_up.call("s-disc", 10, {}, 1)
	a.assign(put.call([["boar", 5.0], ["boar", 5.5, 1.6]]))
	send("s-disc")
	tick(14)
	ok(a[0].stun_state() and lost.call(a[1]) == 0.0, "擲盾（重擲）：第一隻 %s、第二隻痛 %.0f" % [a[0].state, lost.call(a[1])])
	# 盾還在外面時換武器：盾照樣回得來，不會卡住
	set_up.call("s-disc", 1)
	put.call([["boar", 5.0]])
	send("s-disc")
	tick(20)
	use("greatsword", Growth.first("greatsword"), 1)
	tick(90)
	ok(not p._out, "丟盾之後換武器，盾一直沒有回來")

	# ---- 盾緣下砸 ----
	var edge := func(alt: int, stunned: bool, d: float = 1.6) -> float:
		set_up.call("s-edge", 10, {}, alt)
		a.assign(put.call([["boar", d]]))
		if stunned:
			a[0].set_state("stun")
			a[0].t = -3.0
		send("s-edge")
		wait.call(a, -1)
		return lost.call(a[0])
	var e0: float = edge.call(-1, false)
	ok(near.call(edge.call(-1, true), e0 * 1.6 * 1.5, 0.08), "盾緣下砸：平常 %.0f、暈著 %.0f（暈著本來就多五成）" % [e0, edge.call(-1, true)])
	ok(near.call(edge.call(0, false), e0 * 0.7, 0.08) and has.call(a[0], "crack"), "盾緣下砸（碎骨）：%.0f、破甲 %s" % [lost.call(a[0]), has.call(a[0], "crack")])
	ok(edge.call(-1, false, 6.4) == 0.0 and edge.call(1, false, 6.4) > 50.0 and near.call(p.cds["s-edge"][1], 10.0, 0.01), "盾緣下砸（躍砸）：六公尺外打到 %.0f，冷卻 %.1f 秒" % [lost.call(a[0]), p.cds["s-edge"][1]])

	# ---- 盾衝 ----
	set_up.call("s-charge", 1)
	put.call([["boar", 30.0]])
	send("s-charge")
	ok(p.resist() == 2, "盾衝：抵抗 %d 級" % p.resist())
	var way: Vector2 = p.dir
	p.input.cam_yaw = p.yaw
	p.input.move = Vector2(1, 0)
	tick(14)
	ok(p.dir.dot(way) > 0.99, "盾衝衝出去還轉得了彎")
	p.input.move = Vector2.ZERO
	set_up.call("s-charge", 15)
	put.call([["boar", 30.0]])
	send("s-charge")
	ok(p.resist() == 3, "盾衝十五級：抵抗 %d 級" % p.resist())
	set_up.call("s-charge", 10, {}, 1)
	a.assign(put.call([["boar", 30.0]]))
	send("s-charge")
	way = p.dir
	p.input.cam_yaw = p.yaw
	p.input.move = Vector2(1, 0)
	while p.art != "" and p._i == 0:
		a[0].pos = p.pos + way * 3.0      # 正前方一直有敵人，還是照推桿走
		tick()
	tick(3)
	ok(p._i == 1 and absf(p.dir.dot(way)) < 0.3, "盾衝（連衝）：第二段沒有照推桿轉向（%.2f）" % p.dir.dot(way))
	p.input.move = Vector2.ZERO
	set_up.call("s-charge", 10, {}, 0)
	a.assign(put.call([["boar", 9.0, 2.0]]))
	send("s-charge")
	var up := 0.0
	var secs := 0
	while p.art != "" and secs < 200:
		a[0].pos = p.pos + p.dir * 2.0 + p.dir.orthogonal() * 1.5
		tick()
		up = maxf(up, a[0].hover)
		secs += 1
	ok(up > 0.5 and secs > 48, "盾衝（破城）：撞上半空 %.1f 公尺、整招 %.1f 秒" % [up, secs / 30.0])

	# ---- 叫陣 ----
	w.sandbox.core = false
	var q2 = w.add_player(PlayerProfile.hero(), PlayerInput.new(), "maggie")
	set_up.call("s-taunt", 1)
	a.assign(put.call([["wolf", 7.0], ["boar", 11.0, 1.0], ["wolf", 12.0, 13.0]]))
	q2.pos = a[0].pos + Vector2(1.5, 0)
	for e in a:
		e.target = q2
	p.ult = 0.0
	send("s-taunt")
	tick(24)
	var on: Array = a.map(func(e): return w.ails.lure(e) == p)
	ok(on == [true, true, false] and a[0].target == p and a[1].target == p, "叫陣：十二公尺內的該來找我：%s" % [on])
	ok(near.call(p.ult, 8.0, 0.2) and lost.call(a[0]) == 0.0, "叫陣引來兩隻，核心該多 8%%：%.1f" % p.ult)
	for k in 190:
		tick()
		q2.pos = a[0].pos + Vector2(1.0, 0)
	w.sandbox.core = true
	ok(w.ails.lure(a[0]) == null, "叫陣過了六秒還在")
	w.remove_player(q2)
	set_up.call("s-taunt", 10, {}, 0)
	a.assign(put.call([["boar", 3.0]]))
	var plain: float = p._reckon(a[0], {"dmg": 100.0}, p.dir, {"pw": 1.0, "tags": [], "core": false, "soak": 0.0, "crit": -100.0, "hid": false}, false, true).dmg
	send("s-taunt")
	tick(24)
	a[0].set_state("idle")
	var mad: float = p._reckon(a[0], {"dmg": 100.0}, p.dir, {"pw": 1.0, "tags": [], "core": false, "soak": 0.0, "crit": -100.0, "hid": false}, false, true).dmg
	ok(has.call(a[0], "rile") and near.call(mad, plain * 1.2, 0.02), "叫陣（激怒）：傷害 %.0f → %.0f" % [plain, mad])
	a[0].set_state("idle")
	a[0].t = 0.0
	w.ails.step(0.4)
	ok(a[0].t > 0.09, "叫陣（激怒）：動作沒有變快")
	set_up.call("s-taunt", 10, {}, 1)
	a.assign(put.call([["wolf", 4.0], ["wolf", 8.0]]))
	send("s-taunt")
	tick(40)
	ok(p.resist() == 2 and has.call(a[0], "taunt") and not has.call(a[1], "taunt"), "叫陣（站穩）：抵抗 %d 級、近的 %s、遠的 %s" % [p.resist(), has.call(a[0], "taunt"), has.call(a[1], "taunt")])

	# ---- 掀盾 ----
	var toss := func(kind: String, alt: int) -> Dictionary:
		set_up.call("s-heave", 10, {}, alt)
		a.assign(put.call([[kind, 1.8]]))
		var f0: Vector2 = p.facing()
		send("s-heave")
		var high := 0.0
		var n := 0
		while p.art != "" and n < 200:
			tick()
			n += 1
			high = maxf(high, a[0].hover)
		return {"up": high, "n": n, "ahead": (a[0].pos - p.pos).dot(f0), "turn": p.facing().dot(f0), "lost": lost.call(a[0]), "state": a[0].state}
	var h0: Dictionary = toss.call("boar", -1)
	ok(h0.up > 1.2 and h0.n > 28, "掀盾：%s" % h0)
	var h1: Dictionary = toss.call("bear", -1)
	ok(h1.up < 0.1 and h1.lost > 40.0, "掀盾掀巨熊：%s" % h1)
	var h2: Dictionary = toss.call("boar", 0)
	ok(h2.lost > h0.lost * 1.7, "掀盾（接擊）：沒有補到 %s" % h2)
	var h3: Dictionary = toss.call("boar", 1)
	ok(h3.ahead < -0.8 and h3.turn < -0.5, "掀盾（過肩）：沒有摔到背後 %s" % h3)

	# ---- 盾牆反擊 ----
	var ultl := func(times: int, alt: int) -> float:
		set_up.call("s-ultl", 1, {}, alt)
		a.assign(put.call([["boar", 2.0]]))
		send("s-ultl")
		tick(3)
		for i in times:
			bash.call(a[0], {"dmg": 30.0, "lv": 3})
			tick(3)
		wait.call(a, -1)
		wait.call(a, 10)
		return lost.call(a[0])
	var u0: float = ultl.call(0, -1)
	var u3: float = ultl.call(3, -1)
	ok(u3 > u0 * 4.0, "盾牆反擊：沒挨打 %.0f、挨三下 %.0f" % [u0, u3])
	set_up.call("s-ultl", 15)
	a.assign(put.call([["boar", 2.0]]))
	w.sandbox.god = false
	p.hp = 60.0
	send("s-ultl")
	tick(3)
	bash.call(a[0], {"dmg": 40.0, "lv": 3})
	var low: float = p.hp
	wait.call(a, -1)
	ok(p.hp > low + 8.0, "盾牆反擊十五級：吃下的力道沒有還血（%.0f → %.0f）" % [low, p.hp])
	w.sandbox.god = true
	set_up.call("s-ultl", 1, {}, 2)
	a.assign(put.call([["wolf", 7.5]]))
	send("s-ultl")
	while p._i == 0 and p.art != "":
		tick()
	tick(8)
	var wall: Dictionary = f._l.wall[0] if not f._l.wall.is_empty() else {}
	ok(not wall.is_empty(), "盾牆反擊（覺醒）：沒有石牆")
	if not wall.is_empty():
		var p0: Vector2 = wall.p
		tick(12)
		ok(wall.p.distance_to(p0) > 3.0 and lost.call(a[0]) > 10.0, "盾牆反擊（覺醒）：牆走了 %.1f 公尺、撞到 %.0f" % [wall.p.distance_to(p0), lost.call(a[0])])

	# ---- 落城 ----
	set_up.call("s-fort", 1)
	a.assign(put.call([["boar", 5.0]]))
	send("s-fort")
	tick(4)
	var from: Vector2 = p.pos
	var land: Vector2 = p.dir
	a[0].pos = p.pos - p.dir * 6.0      # 跳起來之後敵人跑掉，落點不會跟著改
	p.input.move = Vector2(0, -1)
	p.input.cam_yaw = p.yaw
	while p._i == 0 and p.art != "":
		tick()
	p.input.move = Vector2.ZERO
	ok((p.pos - from).normalized().dot(land) > 0.99 and p.pos.distance_to(from) > 2.0, "落城：跳起來之後還改得了落點（%.2f、%.1f 公尺）" % [(p.pos - from).normalized().dot(land), p.pos.distance_to(from)])
	set_up.call("s-fort", 1, {}, 2)
	a.assign(put.call([["wolf", 12.0], ["wolf", 3.0]]))
	send("s-fort")
	while p.art != "":
		tick()
	var ring: Array = f._l.wall
	ok(ring.size() == 9 and f._rocks.filter(func(r): return r.kind == "slab" and r.n.visible).size() == 18, "落城（覺醒）：石牆 %d 面、石板 %d 塊" % [ring.size(), f._rocks.filter(func(r): return r.kind == "slab" and r.n.visible).size()])
	var heart: Vector2 = p.pos
	if ring.size() == 9:
		heart = ring.reduce(func(m, o): return m + o.p, Vector2.ZERO) / 9.0
	for q in [[0, 6.5, false], [1, 1.0, true]]:      # 外面的進不來、裡面的出不去
		var e = a[q[0]]
		e.set_state("idle")
		e.pos = heart + Vector2(q[1], 0).rotated(0.4)
		for k in 40:
			e.shift(e.pos + ((heart - e.pos).normalized() if not q[2] else Vector2(1, 0).rotated(0.4)) * 0.15)
			f.step(1.0 / 60.0)
		ok((e.pos.distance_to(heart) < 3.3) == q[2], "落城（覺醒）：%s，離中心 %.1f 公尺" % ["裡面的跑出去了" if q[2] else "外面的走進來了", e.pos.distance_to(heart)])
	tick(170)
	ok(f._l.wall.is_empty(), "落城（覺醒）：五秒後石牆還在")

	# ---- 騎士的被動 ----
	set_up.call("s-bash", 1, {"s-rear": 5})
	var mate = w.add_player(PlayerProfile.hero(), PlayerInput.new(), "maggie")
	put.call([["wolf", 20.0]])
	var hurt := func(at: Vector2, block: bool) -> float:
		mate.pos = at
		p.input.block = block
		tick(10)
		mate.pos = at
		mate.y = Forest.height(at.x, at.y)
		mate.hp = mate.profile.max_hp()
		tick(2)
		mate.pos = at
		w.sandbox.god = false
		mate.inv = 0.0
		mate.set_state("idle")
		mate.take_hit({"dmg": 40.0, "dir": Vector2.UP, "src": w.enemies[0], "lv": 1})
		w.sandbox.god = true
		var v: float = mate.profile.max_hp() - mate.hp
		mate.set_state("idle")
		p.input.block = false
		return v
	var open: float = hurt.call(p.pos - p.facing() * 3.0, false)
	var safe: float = hurt.call(p.pos - p.facing() * 3.0, true)
	ok(near.call(safe, open * 0.7, 0.02), "後盾五級：身後的隊友受傷 %.1f → %.1f" % [open, safe])
	ok(hurt.call(p.pos + p.facing() * 3.0, true) > open * 0.95, "後盾：站在前面的也罩到了")
	ok(near.call(hurt.call(p.pos - p.facing() * 7.0, true), open * 0.7, 0.02), "後盾滿級：七公尺也要罩得到")
	grow().stage["s-rear"] = 4
	grow().touch()
	ok(hurt.call(p.pos - p.facing() * 7.0, true) > open * 0.95, "後盾四級：七公尺不該罩到")
	w.remove_player(mate)
	var fell := 0
	for lv in [0, 5]:      # 追撞：滿級一定倒
		set_up.call("s-bash", 1, {"s-pile": lv})
		a.assign(put.call([["boar", 1.6]]))
		a[0].set_state("stun")
		a[0].t = 0.0
		send("s-bash")
		tick(8)
		fell += int(w.ails.of.get(a[0], {}).get("fell_t", -99.0) > -90.0 or w.ails.has(a[0], "fell")) * (1 if lv == 0 else 10)
	ok(fell == 10, "追撞：沒學 %d、滿級 %d" % [fell % 10, fell / 10])

	# ---- 舊存檔：收起來的職業請玩家重選，留下的照舊 ----
	for q in [[0, 0], [1, 1], [2, -1]]:
		var pf := PlayerProfile.hero()
		pf.from_dict(JSON.parse_string(JSON.stringify({"level": 40, "coin": 0, "bag": {"sword": 1, "shield": 1}, "growth": {"main": "sword", "data": {"sword": {"lv": 60, "xp": 3, "job": q[0], "got": {"s-thrust": 5, "s-lunge": 5, "s-bash": 5, "s-flame": 4, "s-hell": 1}, "slots": ["s-lunge", "s-bash", "s-flame", ""], "core": "s-hell", "off": "shield"}}}})))
		var g := pf.growth
		var o: Dictionary = g.data["sword"]
		ok(g.lv("sword") == 60 and o.job == q[1] and not o.got.has("s-flame") and o.core != "s-hell" and not o.slots.has("s-flame"), "舊單手劍存檔（職業 %d）：%s" % [q[0], o])
	grow().set_off("")

## 長槍：先鋒（突進、躍擊）、衛兵（架槍、槍陣）
func _case_spear() -> void:
	var p = main.player
	var w = main.world
	var f: ArtFx = w.fxs
	var a: Array = []
	w.sandbox.god = true
	w.sandbox.even = true
	var set_up := func(id: String, lv: int, on: Dictionary = {}, alt: int = -1, back: float = 0.0) -> void:      # back：往後站幾公尺，前面才有地方衝
		use("spear", id, lv, alt)
		for k in on:
			grow().stage[k] = on[k]
		grow().touch()
		go()
		f.clear()
		tick(4)
		p.input.move = Vector2.ZERO
		p.buffs.clear()
		p.cds.clear()
		p.hp = p.profile.max_hp()
		p.st = p.profile.max_st()
		p.cover = 0.0
		p._surge = 0
		p._surge_t = 0.0
		p.pos -= p.facing() * back
		p.y = Forest.height(p.pos.x, p.pos.y)
	# 靶子：[種類, 前方幾公尺, 右邊幾公尺]
	var put := func(l: Array) -> Array:
		var r := [foe(l[0][0], l[0][1])]
		for q in l:
			var at: Vector2 = p.pos + p.facing() * q[1] + Vector2(-p.facing().y, p.facing().x) * (q[2] if q.size() > 2 else 0.0)
			if is_same(q, l[0]):
				r[0].pos = at
			else:
				r.append(w.add_enemy(w.make_enemy(q[0], at, 0)))
		for e in r:
			e.max_hp = 99999.0
			e.hp = 99999.0
			e.yaw = p.yaw + PI
			e.y = Forest.height(e.pos.x, e.pos.y)
		p.ult = 100.0
		return r
	var lost := func(e) -> float: return 99999.0 - e.hp
	var near := func(x: float, y: float, k: float = 0.06) -> bool: return absf(x - y) <= maxf(1.5, absf(y) * k)
	var has := func(e, k: String) -> bool: return w.ails.has(e, k)
	var ail := func(e, k: String) -> float: return w.ails.of.get(e, {}).get(k, 0.0)
	# 等 n 格（n<0 是等到招式結束），靶子照樣發呆；回傳每一隻一下一下各痛多少。free 是不要管位置
	var wait := func(l: Array, n: int, free: bool = false) -> Array:
		var at := l.map(func(e): return e.pos)
		var was := l.map(func(e): return e.hp)
		var out := l.map(func(_e): return [])
		for k in (n if n > 0 else 300):
			if n < 0 and p.art == "":
				break
			tick()
			for i in l.size():
				if l[i].hp < was[i]:
					out[i].append(roundi(was[i] - l[i].hp))
				was[i] = l[i].hp
				if not free:
					l[i].pos = at[i]
				l[i].set("poise", 0.0)
				if not l[i].state in ["stun", "stagger", "flinch"]:
					l[i].state = "idle"
					l[i].t = 0.1
		return out
	var shoot := func(id: String, l: Array, n: int = -1, free: bool = false) -> Array:
		send(id)
		return wait.call(l, n, free)
	var bash := func(src, info: Dictionary = {}) -> String:
		p.inv = 0.0
		return p.take_hit({"dmg": 20.0, "dir": (p.pos - src.pos).normalized(), "src": src, "lv": 1}.merged(info, true))
	var front := func(e) -> float: return (e.pos - p.pos).dot(p.dir)      # 在我前面幾公尺，負的是背後
	# 從現在開始躺（暈）幾秒
	var lying := func(e) -> float:
		for k in 300:
			if not e.stun_state():
				return k / 30.0
			tick()
			e.set("poise", 0.0)
		return 10.0
	# 野豬從前方 d 公尺衝過來
	var charge := func(d: float) -> Array:
		a.assign(put.call([["boar", d]]))
		a[0].state = "charge"
		a[0].t = 0.2
		a[0].run = 0.0
		a[0].charge_dist = d + 6.0
		return a

	# ---- 突進刺 ----
	for q in [[1, 7.0], [5, 8.5], [10, 10.0]]:
		set_up.call("p-dash", q[0], {}, -1, 6.0)
		a.assign(put.call([["wolf", 3.0], ["wolf", 5.0, 0.4], ["wolf", 4.0, 3.0]]))
		var from: Vector2 = p.pos
		var hits: Array = shoot.call("p-dash", a)
		ok(near.call(p.pos.distance_to(from), q[1], 0.12) and absf(p.pos.distance_to(from) - q[1]) < 0.6, "突進刺 %d 級：衝了 %.1f 公尺，該是 %.1f" % [q[0], p.pos.distance_to(from), q[1]])
		ok(hits[0].size() == 1 and hits[1].size() == 1 and hits[2].is_empty(), "突進刺 %d 級：打了 %s" % [q[0], hits])
	set_up.call("p-dash", 15, {}, -1, 6.0)
	a.assign(put.call([["boar", 3.0]]))
	shoot.call("p-dash", a)
	ok(has.call(a[0], "bleed"), "突進刺十五級：沒有流血")
	set_up.call("p-dash", 10, {}, 0, 6.0)      # 掃開：停下來的地方四周都推開
	a.assign(put.call([["wolf", 10.0, 1.8], ["wolf", 10.0, -1.8], ["wolf", 5.0]]))
	var far0: Array = a.map(func(e): return e.pos)
	shoot.call("p-dash", a, -1, true)
	ok(range(2).all(func(i): return lost.call(a[i]) > 0.0 and a[i].pos.distance_to(far0[i]) > 0.8), "掃開：沒有把身邊的推開（%s）" % [range(2).map(func(i): return a[i].pos.distance_to(far0[i]))])
	set_up.call("p-dash", 10, {}, 1, 6.0)      # 點退：只刺第一隻，跳開
	a.assign(put.call([["wolf", 5.0], ["wolf", 6.2]]))
	var pin0: Array = shoot.call("p-dash", a)
	ok(pin0[0].size() == 1 and pin0[1].is_empty() and front.call(a[0]) > 4.0, "點退：打了 %s、離 %.1f 公尺" % [pin0, front.call(a[0])])

	# ---- 鉤腿 ----
	for q in [[1, 1.5], [10, 3.0]]:
		set_up.call("p-trip", q[0])
		a.assign(put.call([["wolf", 2.2], ["bat", 2.4, 0.6]]))
		send("p-trip")
		wait.call(a, 11)
		ok(a[0].stun_state() and lost.call(a[1]) == 0.0, "鉤腿 %d 級：狼 %s、蝙蝠少 %.0f" % [q[0], a[0].state, lost.call(a[1])])
		var secs: float = lying.call(a[0])
		ok(absf(secs - q[1]) < 0.35, "鉤腿 %d 級：躺了 %.1f 秒，該是 %.1f" % [q[0], secs, q[1]])
	set_up.call("p-trip", 1)      # 衝過來的摔得更久
	charge.call(6.4)
	send("p-trip")
	var long := 0.0
	for k in 40:
		tick()
		if a[0].stun_state():
			long = lying.call(a[0])
			break
	ok(long > 2.2, "鉤腿：衝過來的野豬只躺 %.1f 秒" % long)
	for q in [[-1, false], [1, true]]:      # 頭目：平常要兩次，連鉤一次就倒
		set_up.call("p-trip", 10, {}, q[0])
		a.assign(put.call([["bear", 2.6]]))
		a[0].state = "walk"
		send("p-trip")
		var fell := false
		for k in 40:
			tick()
			fell = fell or a[0].stun_state()
		ok(fell == q[1], "鉤腿變化 %d：巨熊倒下 %s" % [q[0], fell])
		if not fell:
			a[0].set("poise", 0.0)
			p.cds.clear()
			a[0].pos = p.pos + p.facing() * 2.6
			send("p-trip")
			for k in 40:
				tick()
				fell = fell or a[0].stun_state()
			ok(fell, "鉤腿：八秒內鉤第二次，巨熊沒有倒")
	set_up.call("p-trip", 10, {}, 0)      # 拖倒
	a.assign(put.call([["wolf", 3.2]]))
	send("p-trip")
	tick(30)
	ok(a[0].stun_state() and a[0].pos.distance_to(p.pos) < 2.0, "拖倒：離我 %.1f 公尺、%s" % [a[0].pos.distance_to(p.pos), a[0].state])
	var lens := []
	for lv in [1, 5]:      # 五級鉤得更遠
		set_up.call("p-trip", lv)
		a.assign(put.call([["wolf", 4.6]]))
		shoot.call("p-trip", a)
		lens.append(lost.call(a[0]) > 0.0)
	ok(lens == [false, true], "鉤腿搆得到四公尺半：%s" % [lens])

	# ---- 穿挑 ----
	var flew := {}
	for q in [[1, -1], [5, -1], [10, 0]]:
		set_up.call("p-toss", q[0], {}, q[1], 2.0)
		a.assign(put.call([["wolf", 4.0]]))
		send("p-toss")
		var high := 0.0
		for k in 90:
			tick()
			high = maxf(high, a[0].hover)
		flew[q] = front.call(a[0])
		ok(high > 1.2 and a[0].hover < 0.1, "穿挑 %s：舉到 %.1f 公尺、最後離地 %.1f" % [q, high, a[0].hover])
		ok(p.art == "" and p.held == null and p.grip == null, "穿挑 %s：手上還掛著東西" % [q])
	ok(flew[[1, -1]] < -4.0 and flew[[5, -1]] < flew[[1, -1]] - 1.0 and flew[[10, 0]] > 4.0, "穿挑甩去哪裡（前方幾公尺）：%s" % [flew])
	for q in [["bear", 1], ["boar", 1]]:      # 頭目挑不動，也不會抓空中斷
		set_up.call("p-toss", 10, {}, -1, 2.0)
		a.assign(put.call([[q[0], 4.0]]))
		var at: Vector2 = a[0].pos
		send("p-toss")
		var lift := 0.0
		for k in 40:
			tick()
			lift = maxf(lift, a[0].hover)
		ok((lift < 0.3) == (q[0] == "bear") and lost.call(a[0]) > 0.0, "穿挑 %s：抬了 %.1f、少 %.0f" % [q[0], lift, lost.call(a[0])])
		ok(q[0] == "boar" or a[0].pos.distance_to(at) < 1.5 and front.call(a[0]) > 0.0, "穿挑：巨熊被甩走了")
	for q in [[1, 0, false], [10, 1, true]]:      # 十級落地砸到旁邊
		set_up.call("p-toss", q[0], {}, -1, 2.0)
		a.assign(put.call([["wolf", 4.0]]))
		send("p-toss")
		var pal = null
		var struck := 0.0
		for k in 90:
			tick()
			if pal == null and a[0].hover > 1.0 and p.held == null:      # 剛離手，把另一隻放在落點附近
				pal = w.add_enemy(w.make_enemy("boar", p.pos, 0))
				pal.max_hp = 99999.0
				pal.hp = 99999.0
			if pal != null and a[0].hover > 0.1:
				pal.pos = a[0].pos + Vector2(1.9, 0).rotated(p.yaw)
				pal.state = "idle"
		ok(pal != null and (pal.hp < 99999.0) == q[2], "穿挑 %d 級：落地砸到旁邊 %s" % [q[0], pal != null and pal.hp < 99999.0])
	set_up.call("p-toss", 15, {}, -1, 2.0)      # 十五級躺三秒
	a.assign(put.call([["wolf", 4.0]]))
	send("p-toss")
	tick(24)
	ok(lying.call(a[0]) > 2.6, "穿挑十五級：沒有躺三秒")
	set_up.call("p-toss", 10, {}, 1, 2.0)      # 旋槍：旁邊的撞開
	a.assign(put.call([["wolf", 4.0], ["boar", 3.6, 2.6], ["boar", 3.6, -2.6]]))
	var stay := a.map(func(e): return e.pos)
	send("p-toss")
	var aside := [0.0, 0.0]
	for k in 60:
		if p.art == "":
			break
		tick()
		for i in [1, 2]:      # 旁邊那兩隻不要自己走開
			if lost.call(a[i]) <= 0.0:
				a[i].pos = stay[i]
		if p.held != null:
			var off: float = (a[0].pos - p.pos).dot((a[1].pos - p.pos).normalized())
			aside = [minf(aside[0], off), maxf(aside[1], off)]
	ok(aside[0] < -1.5 and aside[1] > 1.5, "旋槍：沒有挑著敵人繞一圈（%s）" % [aside])
	ok(lost.call(a[1]) > 0.0 and lost.call(a[2]) > 0.0 and lost.call(a[0]) > 0.0, "旋槍：掃到 %s" % [a.map(lost)])
	ok(front.call(a[0]) < -1.5, "旋槍：最後沒有甩到身後（%.1f）" % front.call(a[0]))
	set_up.call("p-toss", 1)      # 沒刺中不會卡住
	a.assign(put.call([["wolf", 13.0]]))
	send("p-toss")
	tick(30)
	ok(p.art == "" and p.held == null, "穿挑：沒刺中就卡住")

	# ---- 三連突 ----
	for q in [[1, -1, 4, 3], [10, -1, 6, 5], [1, -1, 1, 1], [1, -1, 2, 2], [10, 0, 1, 5]]:
		set_up.call("p-three", q[0], {}, q[1], 4.0)
		var spots := [["boar", 3.0], ["boar", 5.0, 2.5], ["boar", 3.0, -3.0], ["boar", 6.0, -1.0], ["boar", 1.0, 3.5], ["boar", 4.5, 5.0]]
		a.assign(put.call(spots.slice(0, q[2])))
		var hits: Array = shoot.call("p-three", a)
		var n: int = hits.reduce(func(s, h): return s + h.size(), 0)
		var who: int = hits.filter(func(h): return not h.is_empty()).size()
		if q[1] == 0:
			ok(n == q[3], "回頭：只有一隻時打了 %s" % [hits[0]])
		else:
			ok(who == q[3] and (q[2] > 1 or n == 1), "三連突 %d 級、%d 隻：刺到 %d 隻 %s" % [q[0], q[2], who, hits])
	set_up.call("p-three", 10, {}, 0, 4.0)      # 回頭：第一下、第三下都從正面刺，第三下只剩六成
	a.assign(put.call([["boar", 3.0]]))
	send("p-three")
	var again: Array = []
	var had: float = a[0].hp
	for k in 90:
		if p.art == "":
			break
		a[0].state = "idle"
		tick()
		if a[0].hp < had:
			again.append(had - a[0].hp)
			had = a[0].hp
	ok(again.size() == 5 and near.call(again[2], again[0] * 0.6), "回頭：再刺同一隻沒有變輕 %s" % [again])
	for q in [[-1, 5], [1, 7]]:      # 收割：打倒一隻多一次，最多兩次
		set_up.call("p-three", 10, {}, q[0], 4.0)
		a.assign(put.call([["wolf", 3.0], ["wolf", 5.0, 2.5], ["wolf", 3.0, -3.0], ["wolf", 6.0, -1.0], ["wolf", 1.0, 3.5], ["wolf", 4.5, 5.0], ["wolf", 1.0, -4.5], ["wolf", 6.5, 3.5], ["wolf", 6.0, -4.0]]))
		var n0 := 0
		var serial: int = p.serial
		send("p-three")
		for k in 120:
			if p.art == "":
				break
			for e in a:      # 只有這一次盯上的那隻會倒
				if e.alive():
					e.hp = 1.0 if not p._seen.is_empty() and is_same(p._seen[-1], e) else 99999.0
			tick()
		n0 = p.serial - serial - 1      # 最後還有一個收招的動作
		ok(n0 == q[1], "三連突變化 %d：每次都打倒，突進了 %d 次，該是 %d" % [q[0], n0, q[1]])
	set_up.call("p-three", 15, {}, -1, 4.0)
	a.assign(put.call([["boar", 3.0]]))
	shoot.call("p-three", a)
	ok(has.call(a[0], "slow"), "三連突十五級：沒有變慢")

	# ---- 貫穿突進 ----
	for q in [[1, 11.0], [5, 13.0], [10, 15.0]]:
		set_up.call("p-drive", q[0], {}, -1, 8.0)
		a.assign(put.call([["boar", 4.0], ["wolf", 9.0]]))
		var from: Vector2 = p.pos
		var hits: Array = shoot.call("p-drive", a)
		ok(absf(p.pos.distance_to(from) - q[1]) < 0.7 and hits[0].size() == 1 and hits[1].size() == 1, "貫穿突進 %d 級：衝了 %.1f 公尺、打了 %s" % [q[0], p.pos.distance_to(from), hits])
	set_up.call("p-drive", 1)
	p.pos += p.facing() * 11.5      # 前面就是岩壁
	a.assign(put.call([["wolf", 2.0]]))
	var wall_from: Vector2 = p.pos
	shoot.call("p-drive", a)
	ok(p.pos.distance_to(wall_from) < 7.0 and absf(p.y - Forest.height(wall_from.x, wall_from.y)) < 1.0, "貫穿突進：穿過岩壁，走了 %.1f 公尺" % p.pos.distance_to(wall_from))
	var plow := []
	for alt in [-1, 2]:      # 覺醒：路上再裂一次、停下的地方炸開
		set_up.call("p-drive", 15, {}, alt, 8.0)
		a.assign(put.call([["boar", 4.0], ["boar", 17.6, 2.4]]))
		var hits: Array = shoot.call("p-drive", a, 50)
		plow.append([hits[0].size(), hits[1].size()])
	ok(plow[0] == [1, 0] and plow[1][0] >= 2 and plow[1][1] >= 1, "貫穿突進覺醒：路上的、終點旁邊的各吃幾下 %s" % [plow])
	set_up.call("p-drive", 15, {}, -1, 8.0)
	a.assign(put.call([["boar", 4.0]]))
	shoot.call("p-drive", a)
	ok(has.call(a[0], "crack"), "貫穿突進十五級：沒有破甲")

	# ---- 躍刺 ----
	var jump := {}
	for q in [[1, -1], [5, -1], [10, 1]]:      # 沒有人的時候跳多遠
		set_up.call("p-jump", q[0], {}, q[1], 4.0)
		a.assign(put.call([["wolf", -12.0, 11.0]]))
		var from: Vector2 = p.pos
		shoot.call("p-jump", a)
		jump[q] = p.pos.distance_to(from)
	ok(absf(jump[[1, -1]] - 9.0) < 1.0 and absf(jump[[5, -1]] - 11.0) < 1.0 and absf(jump[[10, 1]] - 5.0) < 1.0, "躍刺跳多遠：%s" % [jump])
	var stabs := {}
	for alt in [-1, 0, 1]:
		set_up.call("p-jump", 10, {}, alt)
		a.assign(put.call([["boar", 4.0]]))
		var hits: Array = shoot.call("p-jump", a)[0]
		stabs[alt] = hits.max()
		ok(near.call(p.cds["p-jump"][1], 4.5 if alt == 1 else 9.0, 0.02), "躍刺變化 %d：冷卻 %.1f" % [alt, p.cds["p-jump"][1]])
		ok(alt != 0 or p.pos.distance_to(a[0].pos) > 3.6 and p.facing().dot((a[0].pos - p.pos).normalized()) > 0.8, "踩踏：落地後離 %.1f 公尺" % p.pos.distance_to(a[0].pos))
	ok(near.call(stabs[0], stabs[-1] * 0.85) and near.call(stabs[1], stabs[-1] * 0.8), "躍刺各種打法的第一下：%s" % [stabs])
	set_up.call("p-jump", 1)      # 起跳之後敵人走開就落空
	a.assign(put.call([["boar", 5.0]]))
	send("p-jump")
	tick(6)
	a[0].pos += p.facing().orthogonal() * 5.0
	wait.call(a, -1)
	ok(lost.call(a[0]) == 0.0, "躍刺：敵人走開了還是刺中")
	for q in [[5, false], [10, true]]:      # 十級震開四周
		set_up.call("p-jump", q[0])
		a.assign(put.call([["boar", 4.0], ["boar", 4.0, 3.6]]))
		shoot.call("p-jump", a)
		ok((lost.call(a[1]) > 0.0) == q[1], "躍刺 %d 級：旁邊那隻少 %.0f" % [q[0], lost.call(a[1])])
	set_up.call("p-jump", 15)
	a.assign(put.call([["boar", 4.0]]))
	shoot.call("p-jump", a, 38)
	ok(a[0].stun_state(), "躍刺十五級：沒有暈")

	# ---- 連躍 ----
	var hops := func(lv: int, alt: int, miss: int = -1) -> Array:      # 踩中就一直按。miss：第幾下（從 0 算）把敵人移開
		set_up.call("p-hop", lv, {}, alt)
		a.assign(put.call([["boar", 3.5]]))
		var out: Array = []
		var tops: Array = []
		for k in 6:
			if k > 0 and p.blocked("p-hop") != "":
				break
			var was: float = a[0].hp
			var top := 0.0
			send("p-hop")
			if k == miss:
				a[0].pos += Vector2(9, 0)
			for i in 60:
				if p.art == "":
					break
				wait.call(a, 1)
				top = maxf(top, p.y - Forest.height(p.pos.x, p.pos.y))
			out.append(roundi(was - a[0].hp))
			tops.append(top)
		out.append_array(tops)
		return out
	var h1: Array = hops.call(1, -1)
	ok(h1.size() == 6 and h1.slice(0, 3).all(func(v): return near.call(v, h1[0])), "連躍一級：%s" % [h1])
	ok(hops.call(10, -1).size() == 8, "連躍十級：該跳四次")
	ok(hops.call(1, -1, 0).size() == 2 and hops.call(1, -1, 1).size() == 4, "連躍：落空之後還能再跳")
	var hx: Array = hops.call(10, 0)
	ok(hx.size() == 8 and near.call(hx[1], hx[0] * 1.2) and near.call(hx[3], hx[0] * 1.6) and hx[7] > hx[4] * 1.3, "疊高：%s" % [hx])
	var hy: Array = hops.call(10, 1)
	ok(near.call(hy[0], hx[0] * 0.8), "踏倒：第一下 %d，平常 %d" % [hy[0], hx[0]])
	set_up.call("p-hop", 10, {}, 1)
	a.assign(put.call([["boar", 3.5]]))
	send("p-hop")
	wait.call(a, -1)
	ok(not a[0].stun_state(), "踏倒：踩第一下就倒了")
	a[0].state = "idle"
	send("p-hop")
	wait.call(a, 26)
	ok(a[0].stun_state(), "踏倒：踩第二下沒有倒（%s）" % a[0].state)
	for q in [[10, false], [15, true]]:
		set_up.call("p-hop", q[0])
		a.assign(put.call([["boar", 3.5], ["boar", 3.5, 3.3]]))
		shoot.call("p-hop", a)
		ok((lost.call(a[1]) > 0.0) == q[1], "連躍 %d 級：旁邊那隻少 %.0f" % [q[0], lost.call(a[1])])
	var free0: float = 0.0
	set_up.call("p-hop", 1)      # 後面幾跳不另外耗耐力
	a.assign(put.call([["boar", 3.5]]))
	send("p-hop")
	wait.call(a, -1)
	free0 = p.st
	send("p-hop")
	ok(p.st >= free0 - 0.01, "連躍：第二跳又扣了 %.0f 耐力" % (free0 - p.st))

	# ---- 迴旋槍 ----
	for q in [[1, -1, 2.6, 3], [1, -1, 1.1, 0], [10, -1, 2.6, 4], [1, -1, 4.9, 0], [5, -1, 4.9, 3]]:
		set_up.call("p-turn", q[0], {}, q[1])
		a.assign(put.call([["boar", q[2]]]))
		var hits: Array = shoot.call("p-turn", a)[0]
		ok(hits.size() == q[3], "迴旋槍 %d 級，敵人在 %.1f 公尺：打了 %s，該是 %d 下" % [q[0], q[2], hits, q[3]])
	set_up.call("p-turn", 10, {}, 1)      # 槍尾：貼身的被撞暈
	a.assign(put.call([["boar", 1.1]]))
	var butt: Array = shoot.call("p-turn", a, 58)[0]
	ok(butt.size() == 1 and a[0].stun_state(), "槍尾：打了 %s、%s" % [butt, a[0].state])
	var ways := []
	for alt in [-1, 0]:      # 風車：可以邊走邊掃
		set_up.call("p-turn", 10, {}, alt)
		a.assign(put.call([["boar", 3.0]]))
		var from: Vector2 = p.pos
		p.input.move = Vector2(1, 0)
		var hits: Array = shoot.call("p-turn", a, 12)[0]
		tick(30)
		p.input.move = Vector2.ZERO
		ways.append([p.pos.distance_to(from), hits[0]])
	ok(ways[0][0] < 0.8 and ways[1][0] > 2.0 and near.call(ways[1][1], ways[0][1] * 0.8), "風車：[走幾公尺, 一下多痛] %s" % [ways])
	set_up.call("p-turn", 15)
	a.assign(put.call([["boar", 2.6]]))
	shoot.call("p-turn", a)
	ok(has.call(a[0], "crack"), "迴旋槍十五級：沒有破甲")

	# ---- 擲落 ----
	for q in [[1, 2.0], [5, 3.0]]:
		set_up.call("p-fall", q[0])
		a.assign(put.call([["boar", 6.0]]))
		send("p-fall")
		var bare := 0
		var said := ""
		var hits := []
		var was: float = a[0].hp
		var at: Vector2 = a[0].pos
		var root := 0.0
		for k in 60:
			tick()
			a[0].pos = at
			if a[0].hp < was - 0.5:
				hits.append(roundi(was - a[0].hp))
				was = a[0].hp
				root = maxf(root, ail.call(a[0], "root"))
			if p._bare:
				bare += 1
				said = p.blocked("p-flurry")
				ok(not p.can_guard() and not p._wn["spear"].visible, "擲落：槍不在手上還能擋")
			if p.art == "":
				break
		ok(hits.size() == 2 and absf(root - q[1]) < 0.2, "擲落 %d 級：打了 %s、定身 %.1f 秒" % [q[0], hits, root])
		ok(bare > 5 and said == "槍還沒回來" and not p._bare, "擲落：空手 %d 格、別的招式說「%s」、最後還空手 %s" % [bare, said, p._bare])
		ok(p.pos.distance_to(a[0].pos) < 1.6, "擲落：人落在 %.1f 公尺外" % p.pos.distance_to(a[0].pos))
	for q in [[5, false], [10, true]]:
		set_up.call("p-fall", q[0])
		a.assign(put.call([["boar", 6.0], ["boar", 6.0, 3.2]]))
		shoot.call("p-fall", a)
		ok((lost.call(a[1]) > 0.0) == q[1], "擲落 %d 級：旁邊那隻少 %.0f" % [q[0], lost.call(a[1])])
	set_up.call("p-fall", 15)
	a.assign(put.call([["boar", 6.0]]))
	shoot.call("p-fall", a)
	ok(has.call(a[0], "crack"), "擲落十五級：沒有破甲")
	set_up.call("p-fall", 10, {}, 0)      # 串釘：後面三公尺內一起釘住
	a.assign(put.call([["boar", 5.0], ["boar", 7.4], ["boar", 10.5]]))
	send("p-fall")
	wait.call(a, 20)
	ok(has.call(a[0], "root") and has.call(a[1], "root") and not has.call(a[2], "root"), "串釘：釘住 %s" % [a.map(func(e): return has.call(e, "root"))])
	for early in [false, true]:      # 離手：人不跟下去，三秒才回來，再按一次提早
		set_up.call("p-fall", 10, {}, 1)
		a.assign(put.call([["boar", 6.0]]))
		send("p-fall")
		wait.call(a, 45)
		ok(p.art == "" and p._bare and has.call(a[0], "root") and p.pos.distance_to(a[0].pos) > 2.0, "離手：%s、空手 %s、離 %.1f 公尺" % [p.art, p._bare, p.pos.distance_to(a[0].pos)])
		p.press_light() if p.has_method("press_light") else null
		if early:
			send("p-fall")
		wait.call(a, 14)
		ok(p._bare != early, "離手：%s按第二次，空手 %s" % ["有" if early else "沒", p._bare])
		wait.call(a, 90)
		ok(not p._bare and not p.buffs.has("javel"), "離手：三秒過了槍還沒回來")
	set_up.call("p-fall", 1)      # 擲出去之後被打斷，槍自己會回來
	a.assign(put.call([["boar", 6.0]]))
	send("p-fall")
	tick(17)
	ok(p._bare, "擲落：這時候槍該在外面")
	p.set_state("idle")
	p._clean()
	tick(75)
	ok(not p._bare, "擲落：被打斷之後槍沒有回來")

	# ---- 天墜 ----
	var sky := {}
	for q in [[1, -1], [5, -1]]:
		set_up.call("p-heaven", q[0], {}, q[1], 4.0)
		a.assign(put.call([["wolf", -12.0, 11.0]]))
		var from: Vector2 = p.pos
		send("p-heaven")
		var up := 0
		for k in 90:
			tick()
			up += int(not p.on_ground)
		sky[q] = p.pos.distance_to(from)
		ok(up > 38 and up < 46, "天墜 %s：在天上 %.1f 秒" % [q, up / 30.0])
	ok(absf(sky[[1, -1]] - 10.0) < 1.5 and sky[[5, -1]] > sky[[1, -1]] + 1.8, "天墜跳多遠：%s" % [sky])
	var deep := []
	for alt in [-1, 2]:
		set_up.call("p-heaven", 15, {}, alt)
		a.assign(put.call([["boar", 5.0]]))
		var hits: Array = shoot.call("p-heaven", a, 95)[0]
		deep.append(hits.reduce(func(s, v): return s + v, 0))
		ok(not p._bare and p.art == "", "天墜 %d：做完槍還沒回來" % alt)
	ok(deep[1] > deep[0] * 1.15 and deep[1] < deep[0] * 1.7, "天墜覺醒：平常 %d、覺醒 %d" % deep)

	# ---- 長刺 ----
	for q in [[1, 5.4, 1], [1, 5.9, 0], [5, 5.9, 1]]:
		set_up.call("p-long", q[0])
		a.assign(put.call([["boar", q[1] + 0.6]]))      # 從牠身體的邊緣算
		var hits: Array = shoot.call("p-long", a)[0]
		ok(hits.size() == q[2], "長刺 %d 級，離 %.1f 公尺：打了 %s" % [q[0], q[1], hits])
	var slowly := []
	for lv in [10, 15]:
		set_up.call("p-long", lv)
		a.assign(put.call([["boar", 4.0]]))
		send("p-long")
		var n := 0
		while p.art != "" and n < 60:
			wait.call(a, 1)
			n += 1
		slowly.append(n)
	ok(slowly[1] < slowly[0] * 0.78, "長刺十五級：收槍 %s 格" % [slowly])
	set_up.call("p-long", 10, {}, 0)
	a.assign(put.call([["boar", 4.6]]))
	var pull: Array = shoot.call("p-long", a)[0]
	ok(pull.size() == 2 and has.call(a[0], "bleed"), "抽槍：打了 %s" % [pull])
	for q in [[-1, 1], [1, 3]]:
		set_up.call("p-long", 1 if q[0] < 0 else 10, {}, q[0])
		a.assign(put.call([["wolf", 2.4], ["wolf", 6.2, 0.2], ["wolf", 7.2, -0.2]]))
		var hits: Array = shoot.call("p-long", a)
		ok(hits.filter(func(h): return h.size() == 1).size() == q[1], "長刺變化 %d：刺穿 %s" % [q[0], hits])

	# ---- 架槍 ----
	var tips := []
	for on in [{}, {"p-impale": 5}]:      # 衝過來的自己撞上來。借力：衝得愈快愈痛
		set_up.call("p-brace", 1, on)
		send("p-brace")
		tick(6)
		charge.call(6.0)
		var hp: float = p.hp
		for k in 50:
			tick()
			if lost.call(a[0]) > 0.0:
				break
		tips.append(lost.call(a[0]))
		ok(p.hp == hp and a[0].stun_state(), "架槍：自己少 %.0f 血、野豬 %s" % [hp - p.hp, a[0].state])
	ok(tips[0] > 80.0 and tips[1] > tips[0] * 2.3 and tips[1] <= tips[0] * 3.05, "借力：平常 %.0f、滿級 %.0f" % tips)
	set_up.call("p-brace", 1, {"p-impale": 5})      # 站著不動的敵人不會變痛
	send("p-brace")
	a.assign(put.call([["boar", 1.8]]))
	tick(4)
	a[0].state = "idle"
	a[0].vel = Vector2.ZERO
	bash.call(a[0])
	ok(near.call(lost.call(a[0]), tips[0], 0.1), "借力：站著打也多痛（%.0f，平常 %.0f）" % [lost.call(a[0]), tips[0]])
	set_up.call("p-brace", 1)      # 背後是空的
	a.assign(put.call([["boar", 1.8]]))
	send("p-brace")
	tick(5)
	a[0].pos = p.pos - p.facing() * 1.6
	ok(bash.call(a[0]) == "hit", "架槍：背後也擋得住")
	for q in [[1, 2.2], [10, 3.5]]:
		set_up.call("p-brace", q[0])
		a.assign(put.call([["wolf", 9.0]]))
		send("p-brace")
		var n := 1
		while p.art != "" and n < 200:
			tick()
			n += 1
		ok(absf(n / 30.0 - q[1]) < 0.2, "架槍 %d 級：架了 %.1f 秒" % [q[0], n / 30.0])
	set_up.call("p-brace", 15)
	send("p-brace")
	tick(5)
	charge.call(5.0)
	for k in 40:
		tick()
		if lost.call(a[0]) > 0.0:
			break
	ok(w.ails.of.get(a[0], {}).get("fell_t", -99.0) > -90.0, "架槍十五級：撞上來的沒有倒地")
	set_up.call("p-brace", 10, {}, 0)      # 挑開
	a.assign(put.call([["boar", 1.9]]))
	send("p-brace")
	tick(5)
	a[0].state = "idle"
	bash.call(a[0])
	ok(p.cur.get("anim", "") == "up", "挑開：撞上之後沒有挑（%s）" % [p.cur.get("anim", p.cur.get("pose", ""))])
	var rose := 0.0
	for k in 30:
		tick()
		rose = maxf(rose, a[0].hover)
	ok(rose > 0.8 and has.call(a[0], "crack") and p.art == "", "挑開：挑到 %.1f 公尺、破甲 %s" % [rose, has.call(a[0], "crack")])
	var steps := []
	for alt in [-1, 1]:      # 迎步
		set_up.call("p-brace", 10, {}, alt)
		a.assign(put.call([["wolf", 9.0]]))
		var from: Vector2 = p.pos
		send("p-brace")
		p.input.move = Vector2(0, 1)
		tick(50)
		p.input.move = Vector2.ZERO
		steps.append(p.pos.distance_to(from))
	ok(steps[0] < 0.3 and steps[1] > 1.4, "迎步：走了 %s 公尺" % [steps])

	# ---- 輪轉 ----
	for q in [[1, -1, 1.8, "hit"], [10, -1, 3.0, "hit"], [10, 1, 1.5, "block"]]:
		set_up.call("p-wheel", q[0], {}, q[1])
		a.assign(put.call([["wolf", 9.0]]))
		send("p-wheel")
		tick(5)
		a[0].pos = p.pos + p.facing() * 1.6
		ok(bash.call(a[0]) == "block", "輪轉 %s：正面擋不住" % [q])
		a[0].pos = p.pos - p.facing() * 1.6
		var got: String = bash.call(a[0])
		ok(got == q[3] or got in ["block", "parry"] and q[3] == "block", "輪轉 %s：背後挨打是 %s" % [q, got])
		set_up.call("p-wheel", q[0], {}, q[1])
		a.assign(put.call([["wolf", 9.0]]))
		var from: Vector2 = p.pos
		send("p-wheel")
		p.input.move = Vector2(0, 1)
		var n := 1
		while p.art != "" and n < 200:
			tick()
			n += 1
		p.input.move = Vector2.ZERO
		ok(absf(n / 30.0 - q[2]) < 0.2, "輪轉 %s：轉了 %.1f 秒" % [q, n / 30.0])
		ok((p.pos.distance_to(from) > 1.5) == (q[1] != 1), "輪轉 %s：走了 %.1f 公尺" % [q, p.pos.distance_to(from)])
	for q in [[1, true], [5, false]]:
		set_up.call("p-wheel", q[0])
		a.assign(put.call([["wolf", 9.0]]))
		send("p-wheel")
		tick(5)
		a[0].pos = p.pos + p.facing() * 1.6
		var st: float = p.st
		bash.call(a[0])
		ok((p.st < st - 1.0) == q[1], "輪轉 %d 級：擋一下耗 %.1f 耐力" % [q[0], st - p.st])
	set_up.call("p-wheel", 15)
	a.assign(put.call([["boar", 2.2]]))
	shoot.call("p-wheel", a, 20)
	ok(has.call(a[0], "slow"), "輪轉十五級：靠近的沒有變慢")
	var shove := []
	for alt in [-1, 0]:
		set_up.call("p-wheel", 10, {}, alt)
		a.assign(put.call([["wolf", 9.0]]))
		send("p-wheel")
		tick(86)
		a[0].pos = p.pos + p.facing() * 2.4
		a[0].set_state("stun")      # 自己不會走
		var at: Vector2 = a[0].pos
		tick(30)
		shove.append(a[0].pos.distance_to(at) if lost.call(a[0]) > 30.0 else 0.0)
	ok(shove[1] > 1.2 and shove[1] > shove[0] + 0.8, "推開：推了 %s 公尺" % [shove])

	# ---- 退刺 ----
	for q in [[1, -1, 3], [10, -1, 4], [10, 0, 5], [10, 1, 4]]:
		set_up.call("p-back", q[0], {}, q[1])
		a.assign(put.call([["boar", 2.2]]))
		var from: Vector2 = p.pos
		var most := 0.0
		send("p-back")
		var hits := []
		var was: float = a[0].hp
		var at: Vector2 = a[0].pos
		for k in 90:
			if p.art == "":
				break
			tick()
			a[0].pos = at
			if not a[0].stun_state():
				a[0].state = "idle"
			if a[0].hp < was - 0.5:
				hits.append(roundi(was - a[0].hp))
				was = a[0].hp
			most = maxf(most, p.pos.distance_to(from))
		ok(hits.size() == q[2] and most > 2.3 and p.facing().dot((a[0].pos - p.pos).normalized()) > 0.9, "退刺 %s：打了 %s、最多退 %.1f 公尺" % [q, hits, most])
		if q[1] == 0:
			ok(hits[4] > hits[0] * 1.8 and p.pos.distance_to(from) < most - 1.0, "回馬槍：最後沒有往前刺（%s、離原地 %.1f）" % [hits, p.pos.distance_to(from)])
		if q[1] == 1:
			ok(has.call(a[0], "slow") and w.ails.of[a[0]].get("fell_t", -99.0) > -90.0, "絆步：慢 %s、沒有倒" % has.call(a[0], "slow"))
	for q in [[10, 1], [15, 2]]:
		set_up.call("p-back", q[0])
		a.assign(put.call([["boar", 2.2]]))
		send("p-back")
		ok(p.resist() == q[1], "退刺 %d 級：抵抗 %d 級" % [q[0], p.resist()])

	# ---- 架槍反衝 ----
	var recoil := func(lv: int, n: int, alt: int = -1, on: Dictionary = {}) -> Array:      # 挨 n 下再刺，回傳 [衝多遠, 多痛, 旁邊那隻少多少]
		set_up.call("p-recoil", lv, on, alt)
		a.assign(put.call([["bear", 2.6], ["boar", 5.5, 3.1]]))
		send("p-recoil")
		wait.call(a, 4)
		for k in n:
			p.inv = 0.0
			p.take_hit({"dmg": 20.0, "dir": (p.pos - a[0].pos).normalized(), "src": a[0], "lv": 1})
			wait.call(a, 5)
		a[0].pos = p.pos + p.facing() * 3.0
		var from: Vector2 = p.pos
		var hits: Array = wait.call(a, 90)
		a[0].pos += Vector2(20, 0)
		return [p.pos.distance_to(from), hits[0].reduce(func(s, v): return s + v, 0), lost.call(a[1])]
	var r0: Array = recoil.call(1, 0)
	var r3: Array = recoil.call(1, 3)
	ok(r3[1] > r0[1] + 120, "架槍反衝：沒挨打 %s、挨三下 %s" % [r0, r3])
	var runs := []
	for n in [0, 3]:      # 前面沒有人擋著，看衝多遠
		set_up.call("p-recoil", 1, {}, -1, 4.0)
		a.assign(put.call([["wolf", 12.5, 3.0]]))
		send("p-recoil")
		tick(4)
		for k in n:
			p.inv = 0.0
			p.take_hit({"dmg": 20.0, "dir": -p.facing(), "src": a[0], "lv": 1})
			tick(5)
		var from: Vector2 = p.pos
		wait.call(a, 90)
		runs.append(p.pos.distance_to(from))
	ok(runs[0] < 1.6 and runs[1] > runs[0] + 2.0, "架槍反衝：沒擋到衝 %.1f 公尺、擋了三下衝 %.1f 公尺" % runs)
	var rx: Array = recoil.call(15, 3, 2)
	ok(recoil.call(15, 3)[2] == 0.0 and rx[2] > 0.0, "架槍反衝覺醒：槍影沒有刺到旁邊的（%s）" % [rx])
	var more: Array = recoil.call(5, 3)
	ok(more[1] - recoil.call(5, 0)[1] > (r3[1] - r0[1]) * 1.25, "架槍反衝五級：還得沒有更重")

	# ---- 釘足 ----
	for q in [[1, 3.0], [10, 5.0]]:
		set_up.call("p-nail", q[0])
		a.assign(put.call([["boar", 2.6]]))
		send("p-nail")
		wait.call(a, 10)
		ok(absf(ail.call(a[0], "root") - q[1]) < 0.35, "釘足 %d 級：定身 %.1f 秒" % [q[0], ail.call(a[0], "root")])
	set_up.call("p-nail", 10, {}, 0)
	a.assign(put.call([["boar", 2.6], ["boar", 2.4, 1.6]]))
	var nails: Array = shoot.call("p-nail", a)
	ok(nails[0].size() == 1 and nails[1].size() == 1 and has.call(a[0], "root") and has.call(a[1], "root"), "連釘：打了 %s" % [nails])
	set_up.call("p-nail", 10, {}, 1)
	a.assign(put.call([["bear", 3.0]]))
	shoot.call("p-nail", a)
	ok(has.call(a[0], "slow") and has.call(a[0], "bleed") and not has.call(a[0], "root"), "挑筋：巨熊慢 %s、流血 %s" % [has.call(a[0], "slow"), has.call(a[0], "bleed")])

	# ---- 槍陣 ----
	for q in [[1, 5.0, 1.0, 1.0], [10, 8.0, 1.4, 1.4]]:
		for on in [{}, {"p-camp": 5}]:
			set_up.call("p-hedge", q[0], on)
			a.assign(put.call([["wolf", 12.0]]))
			send("p-hedge")
			var n := 0
			for k in 420:
				tick()
				if not f._l.wall.is_empty():
					n += 1
			ok(absf(n / 30.0 - q[1] * (1.0 if on.is_empty() else 1.4)) < 0.25, "槍陣 %d 級、紮營 %s：立了 %.1f 秒" % [q[0], on, n / 30.0])
	for jump_ in [false, true]:      # 自己走不過去，跳得過去
		set_up.call("p-hedge", 1)
		a.assign(put.call([["wolf", 13.0, 6.0]]))
		send("p-hedge")
		wait.call(a, -1)
		var from: Vector2 = p.pos
		var ahead: Vector2 = p.facing()
		p.input.move = Vector2(0, 1)
		p.input.cam_yaw = atan2(ahead.x, ahead.y)
		for k in 60:
			if jump_ and k == 10:
				p.on_ground = false
				p.vy = 7.0
			tick()
		p.input.move = Vector2.ZERO
		var gone: float = (p.pos - from).dot(ahead)
		ok((gone > 4.0) == jump_, "槍陣：%s走了 %.1f 公尺" % ["跳著" if jump_ else "", gone])
	set_up.call("p-hedge", 10)      # 敵人走不過來，撞上會痛
	a.assign(put.call([["boar", 6.0]]))
	send("p-hedge")
	wait.call(a, -1)
	for k in 60:
		a[0].state = "idle"
		a[0].shift(a[0].pos + (p.pos - a[0].pos).normalized() * 0.12)
		tick()
	ok(lost.call(a[0]) > 0.0 and has.call(a[0], "bleed") and front.call(a[0]) > 2.0, "槍陣：野豬少 %.0f、停在前方 %.1f 公尺" % [lost.call(a[0]), front.call(a[0])])
	var rooted := false
	set_up.call("p-hedge", 15)
	a.assign(put.call([["boar", 3.0]]))
	send("p-hedge")
	for k in 30:
		tick()
		rooted = rooted or has.call(a[0], "root")
	ok(rooted, "槍陣十五級：撞上來的沒有定身")
	set_up.call("p-hedge", 10, {}, 0)      # 圍籬：四面八方都走不出去
	a.assign(put.call([["wolf", 13.0, 6.0]]))
	send("p-hedge")
	wait.call(a, -1)
	var home: Vector2 = p.pos
	for i in 5:
		p.input.move = Vector2.from_angle(i * 1.31)
		tick(40)
		ok(p.pos.distance_to(home) < 3.0, "圍籬：往第 %d 個方向走出去了 %.1f 公尺" % [i, p.pos.distance_to(home)])
	p.input.move = Vector2.ZERO
	set_up.call("p-hedge", 10, {}, 1)      # 拋插：在敵人背後
	a.assign(put.call([["boar", 6.0]]))
	send("p-hedge")
	tick(12)
	ok(f._l.wall.size() == 1 and (f._l.wall[0].p - p.pos).dot(p.facing()) > 7.0, "拋插：沒有插在敵人背後")

	# ---- 壓槍 ----
	for q in [["boar", 1, -1, 2.0], ["boar", 10, -1, 3.0], ["boar", 10, 1, 4.5], ["bear", 1, -1, 1.0]]:
		set_up.call("p-press", q[1], {}, q[2])
		a.assign(put.call([[q[0], 2.2 if q[0] == "boar" else 2.8]]))
		if q[0] == "bear":
			a[0].state = "walk"
		send("p-press")
		var n := 0
		var moved := false
		for k in 200:
			if p.cur.get("pose", "") != "press":
				break
			tick()
			n += 1
			ok(q[0] != "bear" or not a[0].stun_state(), "壓槍：站著的巨熊被壓倒了")
			if k > 3 and k < 50 * q[3] / 2.0 and q[0] == "boar":
				moved = moved or not a[0].stun_state()
		ok(absf(n / 30.0 - q[3]) < 0.25 and not moved, "壓槍 %s：壓了 %.1f 秒、中途爬起來 %s" % [q, n / 30.0, moved])
	var lie := []
	for on in [false, true]:      # 本來就倒地的多躺兩秒
		set_up.call("p-press", 1)
		a.assign(put.call([["boar", 2.2]]))
		w.ails.afflict(a[0], {"fell": 1.6}, p.facing(), p)
		tick(2)
		if on:
			send("p-press")
		lie.append(lying.call(a[0]))
	ok(lie[1] - lie[0] > 1.7 and lie[1] - lie[0] < 2.6, "壓槍：倒地的本來躺 %.1f 秒、壓了之後 %.1f 秒" % lie)
	set_up.call("p-press", 10, {}, 0)
	a.assign(put.call([["boar", 2.2]]))
	var grind: Array = shoot.call("p-press", a)[0]
	ok(grind.size() >= 8 and has.call(a[0], "bleed"), "絞地：打了 %s" % [grind])
	set_up.call("p-press", 10, {}, 1)
	a.assign(put.call([["boar", 2.2]]))
	shoot.call("p-press", a)
	ok(ail.call(a[0], "crack") > 5.0, "放長：沒有破甲六秒（%.1f）" % ail.call(a[0], "crack"))
	set_up.call("p-press", 1)
	a.assign(put.call([["boar", 5.0]]))
	send("p-press")
	tick(4)
	ok(p.art == "", "壓槍：搆不到還壓著")

	# ---- 插旗 ----
	var pal2 = w.add_player(PlayerProfile.hero(), PlayerInput.new(), "maggie")
	for q in [[1, -1, 0.75, 4.0], [10, -1, 0.75, 4.0], [10, 0, 1.0, 4.0], [10, 1, 0.82, 2.4]]:
		set_up.call("p-flag", q[0], {}, q[1])
		a.assign(put.call([["wolf", 12.0]]))
		pal2.pos = p.pos + Vector2(q[3], 0)
		pal2.hp = pal2.profile.max_hp()
		send("p-flag")
		wait.call(a, -1)
		pal2.pos = p.pos + Vector2(q[3], 0)
		tick(2)
		w.sandbox.god = false
		var loss := func(who) -> float:
			who.hp = who.profile.max_hp()
			who.inv = 0.0
			who.take_hit({"dmg": 20.0, "dir": Vector2.UP, "src": a[0], "lv": 1})
			return who.profile.max_hp() - who.hp
		var bare: float = 20.0
		var got: float = loss.call(p)
		p.set_state("idle")
		tick()
		var got2: float = loss.call(pal2)
		pal2.set_state("idle")
		w.sandbox.god = true
		ok(near.call(got * 10.0, bare * q[2] * 10.0, 0.09), "插旗 %s：自己挨 20 只少 %.1f" % [q, got])
		ok(near.call(got2 * 10.0, bare * q[2] * 10.0, 0.09), "插旗 %s：隊友挨 20 只少 %.1f" % [q, got2])
		var flag: Dictionary = f.spears.flags[0]
		ok(near.call(flag.h.T * 10.0, (8.0 if q[0] == 1 else 12.0) * 10.0, 0.01), "插旗 %s：%.0f 秒" % [q, flag.h.T])
		var spot: Vector2 = p.pos
		p.pos += p.facing() * 9.0
		p.y = Forest.height(p.pos.x, p.pos.y)
		tick(20)
		ok((flag.p.distance_to(p.pos) < 1.0) == (q[1] == 1), "插旗 %s：走開之後旗子離我 %.1f 公尺" % [q, flag.p.distance_to(p.pos)])
		ok(p.buffs.has(flag.h.k) == (q[1] == 1), "插旗 %s：走出去還有增益 %s" % [q, p.buffs])
		p.pos = spot
	w.remove_player(pal2)
	set_up.call("p-flag", 15)
	a.assign(put.call([["wolf", 12.0]]))
	send("p-flag")
	wait.call(a, -1)
	p.hp = 40.0
	p.wounds.fresh = 30.0
	p.wounds.calm = 0.0
	w.sandbox.god = false
	tick(75)      # 兩秒半：平常要等三秒才開始緩
	w.sandbox.god = true
	ok(p.hp > 43.0 and p.hp < 45.0, "插旗十五級：站在旗下兩秒半緩回了 %.1f" % (p.hp - 40.0))

	# ---- 萬槍 ----
	for q in [[1, 8.0, 6.0], [15, 11.0, 7.2]]:
		seed(5)      # 槍落在誰頭上是隨機的，固定下來才看得出數值有沒有變
		set_up.call("p-myriad", q[0])
		a.assign(put.call([["bear", 5.0], ["boar", 5.0, 5.0], ["boar", -7.0]]))
		send("p-myriad")
		wait.call(a, 90)
		ok(f.spears.beds.size() == 1 and near.call(f.spears.beds[0].h.T, q[1], 0.01) and near.call(f.spears.beds[0].h.r, q[2], 0.01), "萬槍 %d 級：插著的槍 %s" % [q[0], f.spears.beds.map(func(o): return [o.h.T, o.h.r])])
		ok(has.call(a[1], "slow") and not has.call(a[2], "slow") and lost.call(a[0]) > 200.0, "萬槍 %d 級：絆住 %s、圈外 %s、巨熊少 %.0f" % [q[0], has.call(a[1], "slow"), has.call(a[2], "slow"), lost.call(a[0])])
		p.ult = 0.0
		ok(p.blocked("p-myriad") != "", "萬槍 %d 級：沒覺醒也能再按一次" % q[0])
	set_up.call("p-myriad", 15, {}, 2)      # 覺醒：再按一次全部刺起來，不用集氣
	a.assign(put.call([["bear", 5.0], ["boar", 5.0, 5.0]]))
	send("p-myriad")
	wait.call(a, 100)
	p.ult = 0.0
	var before: float = lost.call(a[1])
	w.sandbox.core = false
	ok(p.blocked("p-myriad") == "", "萬槍覺醒：槍還插著卻不能再按（%s）" % p.blocked("p-myriad"))
	send("p-myriad")
	wait.call(a, 20)
	ok(lost.call(a[1]) - before > 150.0, "萬槍覺醒：再刺一輪只多 %.0f" % (lost.call(a[1]) - before))
	ok(p.blocked("p-myriad") != "", "萬槍覺醒：刺完還能再刺")
	w.sandbox.core = true

	# ---- 被動 ----
	for q in [[0, 1.0, 1.0], [5, 1.1, 1.5]]:      # 氣勢：接著突進一次比一次痛，最多五次
		var dmg := []
		set_up.call("p-dash", 1, {"p-surge": q[0]}, -1, 6.0)
		for k in 7:
			a.assign(put.call([["boar", 3.0]]))
			p.cds.clear()
			p.st = 200.0
			dmg.append(shoot.call("p-dash", a)[0][0])
			p.pos -= p.facing() * 7.0
			p.y = Forest.height(p.pos.x, p.pos.y)
		if q[0] == 5:      # 滿級疊到八次
			ok(near.call(dmg[1], dmg[0] * 1.1, 0.03) and near.call(dmg[6], dmg[0] * 1.6, 0.04), "氣勢滿級：%s" % [dmg])
			tick(125)
			a.assign(put.call([["boar", 3.0]]))
			p.cds.clear()
			ok(near.call(shoot.call("p-dash", a)[0][0], dmg[0], 0.03), "氣勢：四秒沒突進還疊著")
		else:
			ok(near.call(dmg[6], dmg[0], 0.03), "氣勢：沒學也愈來愈痛 %s" % [dmg])
	var stack := []
	set_up.call("p-dash", 1, {"p-surge": 4}, -1, 6.0)      # 四級：每次 8%，最多五次
	for k in 8:
		a.assign(put.call([["boar", 3.0]]))
		p.cds.clear()
		p.st = 200.0
		stack.append(shoot.call("p-dash", a)[0][0])
		p.pos -= p.facing() * 7.0
		p.y = Forest.height(p.pos.x, p.pos.y)
	ok(near.call(stack[7], stack[0] * 1.4, 0.03), "氣勢四級：%s" % [stack])
	for q in [[0, 0.0, 9.0], [4, 0.16, 9.0], [5, 0.2, 6.3]]:      # 踏勢
		set_up.call("p-jump", 1, {"p-tread": q[0]})
		a.assign(put.call([["boar", 4.0]]))
		var first: int = shoot.call("p-jump", a)[0][0]
		p.cds.clear()
		tick(20)
		p.pos = a[0].pos - p.facing() * 4.0
		var st: float = p.st
		send("p-jump")
		var used: float = st - p.st
		var second: int = wait.call(a, -1)[0][0]
		ok((used < 1.0) == (q[0] > 0) and near.call(second, first * (1.0 + q[1]), 0.03) and near.call(p.cds["p-jump"][1], q[2], 0.02), "踏勢 %d 級：第二跳耗 %.0f 耐力、%d→%d、冷卻 %.1f" % [q[0], used, first, second, p.cds["p-jump"][1]])
	var land := {}
	for q in [["", 0], ["p-hedge", 5], ["p-flag", 5], ["p-myriad", 5], ["far", 5]]:      # 領地：自己的槍陣、旗子、插滿的槍旁邊
		set_up.call("p-long", 1, {"p-turf": q[1]})
		a.assign(put.call([["boar", 3.6]]))
		match q[0]:
			"p-hedge": f.wall(p, p.moonlight(["plant"]), p.pos + p.facing() * 5.0, p.facing(), {"what": "spear", "n": 4, "T": 5.0, "dmg": 1})
			"p-flag": f.spears.plant(p, p.moonlight(["plant"]), {"T": 8.0, "r": 5.0, "k": "warflag"})
			"p-myriad": f.spears.strew(p, p.moonlight(["plant"]), {"T": 8.0, "r": 6.0, "n": 6})
			"far":      # 旗子插在別的地方
				f.spears.plant(p, p.moonlight(["plant"]), {"T": 8.0, "r": 5.0, "k": "warflag"})
				f.spears.flags[0].p -= p.facing() * 14.0
		land[q[0]] = shoot.call("p-long", a)[0][-1]
		ok(has.call(a[0], "slow") == (not q[0] in ["", "far"]), "領地 %s：踩進來有沒有變慢 %s" % [q, has.call(a[0], "slow")])
	ok(near.call(land["p-hedge"], land[""] * 1.2, 0.04) and near.call(land["p-myriad"], land[""] * 1.2, 0.04) and near.call(land["far"], land[""], 0.04), "領地：%s" % [land])
	var ram := []
	for lv in [0, 4, 5]:      # 借力滿級：撞上槍陣也算
		set_up.call("p-hedge", 1, {"p-impale": lv})
		a.assign(put.call([["wolf", 12.0]]))
		send("p-hedge")
		tick(20)
		charge.call(8.0)
		var hits: Array = []
		var was: float = a[0].hp
		for k in 60:
			tick()
			if a[0].hp < was - 0.5:
				hits.append(was - a[0].hp)
				was = a[0].hp
				break
		ram.append(hits[0] if not hits.is_empty() else 0.0)
	ok(ram[0] > 0.0 and near.call(ram[1], ram[0], 0.05) and ram[2] > ram[0] * 1.8, "借力與槍陣：%s" % [ram])
	# 順勢刺：跑起來按攻擊是往前刺，不是橫斬
	set_up.call("p-flurry", 1, {"p-run": 1})
	a.assign(put.call([["boar", 9.0]]))
	p._run = 1.0
	p._melee(Weapons.DEFS.spear.light[0])
	ok(p.atk.get("anim", "") == "stab" and p.atk.dmg > 50, "順勢刺：揮的是 %s" % p.atk.get("anim", ""))

	# ---- 舊存檔 ----
	for q in [[0, 0], [1, 1], [2, -1]]:
		var pf := PlayerProfile.hero()
		pf.from_dict(JSON.parse_string(JSON.stringify({"level": 40, "coin": 0, "bag": {"spear": 1}, "growth": {"main": "spear", "data": {"spear": {"lv": 60, "xp": 3, "job": q[0], "got": {"p-flurry": 5, "p-dash": 5, "p-brace": 5, "p-spike": 4, "p-ruin": 1}, "slots": ["p-dash", "p-brace", "p-spike", ""], "core": "p-ruin", "off": ""}}}})))
		var g := pf.growth
		var o: Dictionary = g.data["spear"]
		ok(g.lv("spear") == 60 and o.job == q[1] and not o.got.has("p-spike") and o.core != "p-ruin" and not o.slots.has("p-spike"), "舊長槍存檔（職業 %d）：%s" % [q[0], o])

## 短劍：每一招的說明都要是真的
func _case_dagger() -> void:
	var p = main.player
	var w = main.world
	var f: ArtFx = w.fxs
	var a: Array = []
	w.sandbox.god = true
	w.sandbox.even = true
	var set_up := func(id: String, lv: int, alt: int = -1, on: Dictionary = {}, back: float = 0.0) -> void:
		use("dagger", id, lv, alt)
		for k in on:
			grow().stage[k] = on[k]
		grow().touch()
		go()
		f.clear()
		tick(4)
		p.input.move = Vector2.ZERO
		p.buffs.clear()
		p.cds.clear()
		p.hp = p.profile.max_hp()
		p.st = p.profile.max_st()
		p.dim = 0.0
		p._flick = null
		p._flicks = 0
		p.pos -= p.facing() * back
		p.y = Forest.height(p.pos.x, p.pos.y)
	# 靶子：[種類, 前方幾公尺, 右邊幾公尺, 背對著我嗎]
	var put := func(l: Array) -> Array:
		var r := [foe(l[0][0], l[0][1])]
		for q in l:
			var at: Vector2 = p.pos + p.facing() * q[1] + Vector2(-p.facing().y, p.facing().x) * (q[2] if q.size() > 2 else 0.0)
			if is_same(q, l[0]):
				r[0].pos = at
			else:
				r.append(w.add_enemy(w.make_enemy(q[0], at, 0)))
		for i in r.size():
			var e = r[i]
			e.max_hp = 99999.0
			e.hp = 99999.0
			e.yaw = p.yaw + (0.0 if l[i].size() > 3 and l[i][3] else PI)
			e.y = Forest.height(e.pos.x, e.pos.y)
		p.ult = 100.0
		return r
	var lost := func(e) -> float: return 99999.0 - e.hp
	var near := func(x: float, y: float, k: float = 0.06) -> bool: return absf(x - y) <= (0.12 if k == 0.0 else maxf(1.5, absf(y) * k))      # k 是 0：要一模一樣
	var has := func(e, k: String) -> bool: return w.ails.has(e, k)
	var ail := func(e, k: String) -> float: return w.ails.of.get(e, {}).get(k, 0.0)
	# 等 n 格（n<0 是等到招式結束），靶子照樣發呆；回傳每一隻一下一下各痛多少。free 是不要管位置
	var opt := {"calm": false}      # calm：連破綻都不留，好比每一下多痛
	var wait := func(l: Array, n: int, free: bool = false) -> Array:
		var at := l.map(func(e): return e.pos)
		var yaw := l.map(func(e): return e.yaw)
		var was := l.map(func(e): return e.hp)
		var out := l.map(func(_e): return [])
		for k in (n if n > 0 else 300):
			if n < 0 and p.art == "":
				break
			tick()
			for i in l.size():
				if l[i].hp < was[i]:
					out[i].append(roundi(was[i] - l[i].hp))
				was[i] = l[i].hp
				if not free:
					l[i].pos = at[i]
					l[i].yaw = yaw[i]
				l[i].set("poise", 0.0)
				if not l[i].state in ["stun", "stagger", "flinch", "dead"] or opt.calm and l[i].state != "dead":
					l[i].state = "idle"
					l[i].t = 0.1
		return out
	var shoot := func(id: String, l: Array, n: int = -1, free: bool = false) -> Array:
		send(id)
		return wait.call(l, n, free)
	var lying := func(e) -> float:      # 從現在開始躺（暈）幾秒
		for k in 300:
			if not e.stun_state():
				return k / 30.0
			tick()
			e.set("poise", 0.0)
		return 10.0
	var sum := func(l: Array) -> float: return l.reduce(func(x, y): return x + y, 0.0)
	var behind := func(e) -> bool: return (p.pos - e.pos).dot(e.facing()) < 0.0
	var bash := func(src, info: Dictionary = {}) -> float:
		p.inv = 0.0
		var h0: float = p.hp
		w.sandbox.god = false
		p.take_hit({"dmg": 20.0, "dir": (p.pos - src.pos).normalized(), "src": src, "lv": 1}.merged(info, true))
		w.sandbox.god = true
		return h0 - p.hp
	# 一支短劍的傷害：拿擲短劍當尺
	var power := func(id: String, lv: int) -> float: return Arts.power(lv) * p._attr(Arts.art("dagger", id).tag)

	# ---- 通用 ----
	set_up.call("k-flurry", 1)
	a.assign(put.call([["wolf", 1.5]]))
	var r: Array = shoot.call("k-flurry", a)
	ok(r[0].size() == 3 and r[0][2] > r[0][0] * 1.7 and not a[0].stun_state(), "貼身三連：%s" % [r])
	set_up.call("k-flurry", 10)
	a.assign(put.call([["wolf", 1.5], ["wolf", 0.2, 1.5]]))
	send("k-flurry")
	wait.call(a, 18)
	ok(a[0].stun_state() and lost.call(a[1]) > 0.0, "貼身三連十級：%s、旁邊那隻少 %.0f" % [a[0].state, lost.call(a[1])])
	for q in [[1, 2.5, 1], [5, 5.0, 1], [10, 5.0, 3]]:
		set_up.call("k-throw", q[0])
		a.assign(put.call([["wolf", 7.0]]))
		send("k-throw")
		var most := 0
		var slow := 0.0
		for k in 20:
			tick()
			most = maxi(most, f._l.shot.size())
			slow = maxf(slow, ail.call(a[0], "slow"))
		ok(most == q[2] and absf(slow - q[1]) < 0.1, "擲短劍 %d 級：%d 把、慢 %.1f 秒" % [q[0], most, slow])
	for q in [[1, 7.6, false], [5, 7.6, true]]:      # 五級滑得更遠
		set_up.call("k-slide", q[0])
		a.assign(put.call([["wolf", q[1]]]))
		shoot.call("k-slide", a)
		ok(behind.call(a[0]) == q[2], "滑步斬 %d 級：滑到背後 %s" % [q[0], behind.call(a[0])])
	set_up.call("k-slide", 10)
	a.assign(put.call([["wolf", 3.0]]))
	shoot.call("k-slide", a)
	ok(behind.call(a[0]) and has.call(a[0], "bleed"), "滑步斬十級沒有流血")
	for q in [[1, 5.0], [10, 8.0]]:
		set_up.call("k-heel", q[0])
		a.assign(put.call([["wolf", 1.6]]))
		send("k-heel")
		wait.call(a, 9)
		ok(absf(ail.call(a[0], "slow") - q[1]) < 0.4 and has.call(a[0], "bleed") == (q[0] == 10), "割踵 %d 級：慢 %.1f 秒" % [q[0], ail.call(a[0], "slow")])
		wait.call(a, -1)
		p.cds.clear()
		send("k-heel")
		var fell := false
		for k in 12:
			wait.call(a, 1)
			fell = fell or a[0].stun_state()
		ok(fell == (q[0] == 10), "割踵 %d 級：第二次割中倒下 %s" % [q[0], fell])
	for lv in [0, 5]:      # 暗手滿級：打背後回耐力
		set_up.call("k-flurry", 1, -1, {"k-dark": lv})
		a.assign(put.call([["wolf", 1.5, 0.0, true]]))
		p.st = 40.0
		send("k-flurry")
		p.st = 40.0
		p.st_t = 9.0
		wait.call(a, 16)
		ok(near.call(p.st, 40.0 + (6.0 if lv == 5 else 0.0), 0.0), "暗手 %d 級：耐力 40 → %.1f" % [lv, p.st])

	# ---- 繞背刺 ----
	for q in [[1, 8.6, false], [5, 8.6, true]]:
		set_up.call("k-behind", q[0])
		a.assign(put.call([["wolf", q[1] + 1.2]]))
		shoot.call("k-behind", a)
		ok(behind.call(a[0]) == q[2], "繞背刺 %d 級：繞到背後 %s" % [q[0], behind.call(a[0])])
	var by := {}
	for q in [[10, -1], [15, -1], [15, 0], [15, 1]]:
		set_up.call("k-behind", q[0], q[1])
		a.assign(put.call([["wolf", 4.0]]))
		var home0: Vector2 = p.pos
		var gone := 0.0
		send("k-behind")
		var out := []
		for k in 60:
			if p.art == "":
				break
			out.append_array(wait.call(a, 1)[0])
			gone = maxf(gone, p.pos.distance_to(home0))
		by[q] = [out, gone, p.pos.distance_to(home0), ail.call(a[0], "bleed"), ail.call(a[0], "slow")]
	ok(near.call(100.0 * by[[15, -1]][0][0] / by[[10, -1]][0][0], 100.0 * Arts.power(15) / Arts.power(10) * 2.9 / 2.4, 0.02) and by[[10, -1]][4] > 4.0, "繞背刺 15 級的倍率：%s" % [by])
	ok(by[[15, 0]][0].filter(func(v): return v > 60).size() == 2 and by[[15, 0]][3] > 3.0 and by[[15, -1]][3] == 0.0, "雙牙：%s" % [by[[15, 0]]])
	ok(near.call(by[[15, 1]][0][0], by[[15, -1]][0][0] * 41.0 / 48.0, 0.03) and by[[15, 1]][1] > 3.5 and by[[15, 1]][2] < 0.5, "掠影：%s" % [by[[15, 1]]])

	# ---- 潛影 ----
	for q in [[1, -1, 5.0], [5, -1, 7.0], [15, -1, 10.0], [15, 0, 20.0], [15, 1, 3.0]]:
		set_up.call("k-hide", q[0], q[1])
		a.assign(put.call([["wolf", 2.4]]))
		send("k-hide")
		wait.call(a, 6)
		ok(p.hidden() and absf(p.buffs.hide - q[2]) < 0.3, "潛影 %s：%.1f 秒" % [q, p.buffs.get("hide", 0.0)])
		ok(p.buffs.has("prowl") == (q[0] >= 10 and q[1] != 0) and p.buffs.has("night") == (q[1] == 0), "潛影 %s 帶著 %s" % [q, p.buffs.keys()])
		if q[1] == 0:      # 長夜：走得慢、挨打更痛
			ok(p._buff("spd") < -20.0, "長夜沒有走得比較慢（%.0f）" % p._buff("spd"))
			wait.call(a, -1)
			var ouch: float = bash.call(a[0])
			p.buffs.erase("night")
			p.set_state("idle")
			ok(near.call(ouch, bash.call(a[0]) * 1.3, 0.03), "長夜沒有比較痛（%.1f）" % ouch)
		elif q[1] == 1:
			var s := false
			for k in 24:
				wait.call(a, 1)
				s = s or a[0].stun_state()
			ok(s and p.hidden(), "假身沒有把旁邊的震暈")
		p.buffs.erase("hide")
		if q[1] == 0:
			p.buffs.night = 9.0
		tick(2)
		ok(not p.buffs.has("prowl") and not p.buffs.has("night"), "潛影散了，附帶的還在（%s）" % [p.buffs.keys()])

	# ---- 封喉 ----
	set_up.call("k-throat", 1)
	a.assign(put.call([["wolf", 2.0]]))
	p.press("k-throat")
	tick(2)
	ok(p.art == "" and p.blocked("k-throat") == "要在潛影中", "封喉：沒有潛影也放得出來（%s）" % p.blocked("k-throat"))
	var cut := {}
	for q in [[15, -1], [15, 0], [15, 1]]:
		set_up.call("k-throat", q[0], q[1])
		a.assign(put.call([["wolf", 2.0]]))
		send("k-throat")
		var when := 0
		for k in 60:
			ok(q[1] != 1 or lost.call(a[0]) > 0.0 or p.hidden() or k > 14, "沉息：還沒出手就現身了（第 %d 格）" % k)
			if wait.call(a, 1)[0].size() > 0:
				when = k
				break
		cut[q[1]] = [lost.call(a[0]), when]
		wait.call(a, -1)
		ok(not p.hidden() and ail.call(a[0], "bleed") > 5.0, "封喉 %s：割完還藏著、流血 %.1f" % [q, ail.call(a[0], "bleed")])
	ok(near.call(cut[0][0], cut[-1][0] * 0.8, 0.02) and near.call(cut[1][0], cut[-1][0] * 1.4, 0.02) and cut[1][1] - cut[-1][1] in [14, 15, 16], "封喉的變化：%s" % [cut])
	var top := 0.0      # 單發最高：同樣 15 級、從正面，比其他一刀一刀打的招式都痛
	for id in Arts.W.dagger.arts:
		if Arts.node("dagger", id).job == 0 and Arts.node("dagger", id).kind == "a" and id != "k-throat":
			for d in Arts.art("dagger", id).seq:
				top = maxf(top, d.get("dmg", 0.0))
	ok(Arts.art("dagger", "k-throat").seq[2].dmg > top * 1.8, "封喉不是單發最高（別招 %.0f）" % top)
	for low in [false, true]:      # 十級：殘血必定會心
		set_up.call("k-throat", 10)
		a.assign(put.call([["wolf", 2.0]]))
		if low:
			a[0].max_hp = 99999.0 * 4.0
		send("k-throat")
		wait.call(a, -1)
		by[low] = lost.call(a[0])
	ok(near.call(by[true], by[false] * 1.5, 0.03), "封喉：殘血沒有必定會心（%s、%s）" % [by[true], by[false]])
	for q in [[-1, true], [0, true], [0, false]]:      # 無聲：打倒才接著潛影
		set_up.call("k-throat", 10, q[0])
		a.assign(put.call([["wolf", 2.0]]))
		if q[1]:
			a[0].hp = 10.0
		send("k-throat")
		tick(24)
		ok(p.hidden() == (q[0] == 0 and q[1]) and p.cds.has("k-throat") != (q[0] == 0 and q[1]), "無聲 %s：藏著 %s、冷卻 %s" % [q, p.hidden(), p.cds])

	# ---- 倒鉤 ----
	var hook := {}
	for q in [[1, -1, false], [1, -1, true], [5, -1, true], [10, -1, true], [10, 1, true]]:
		set_up.call("k-hook", q[0], q[1])
		a.assign(put.call([["wolf", 1.6, 0.0, q[2]]]))
		send("k-hook")
		wait.call(a, 18)
		hook[q] = [lost.call(a[0]), ail.call(a[0], "bleed"), ail.call(a[0], "crack"), ail.call(a[0], "slow"), w.ails.of.get(a[0], {}).get("dot", 0.0)]
		wait.call(a, -1)
	var h0: Array = hook[[1, -1, false]]
	var h1: Array = hook[[1, -1, true]]
	ok(h0[1] == 0.0 and h0[0] > 0.0 and h1[0] > h0[0] * 5.0, "倒鉤：正面 %s、背後 %s" % [h0, h1])
	ok(h1[1] > 7.0 and hook[[5, -1, true]][1] > 11.0 and hook[[10, -1, true]][2] > 5.0 and h1[2] == 0.0, "倒鉤：%s" % [hook])
	ok(near.call(h1[4], 16.0 * p._attr([]) * Arts.power(1), 0.12), "倒鉤的流血沒有比較痛（%.1f）" % h1[4])
	ok(hook[[10, 1, true]][3] > 7.0 and hook[[10, 1, true]][1] < 6.5, "斷筋：%s" % [hook[[10, 1, true]]])
	set_up.call("k-hook", 10, 1)      # 斷筋：連中兩次就倒
	a.assign(put.call([["wolf", 1.6, 0.0, true]]))
	var tip := []
	for i in 2:
		p.cds.clear()
		send("k-hook")
		var fell := false
		for k in 20:
			wait.call(a, 1)
			fell = fell or a[0].stun_state()
		wait.call(a, -1)
		tip.append(fell)
	ok(tip == [false, true], "斷筋：倒下 %s" % [tip])
	for kind in ["wolf", "bear"]:      # 拖行：小型的跟著走，最後摔在地上；頭目拖不動，但是會流血
		set_up.call("k-hook", 10, 0)
		a.assign(put.call([[kind, 1.6 if kind == "wolf" else 2.4, 0.0, true]]))
		if kind == "bear":
			a[0].state = "walk"
		var at0: Vector2 = a[0].pos
		send("k-hook")
		var fell := false
		var blood := 0.0
		var jolt := 0.0      # 頭目的失衡比挨的傷害多出多少：勾著走不算破防
		for k in 72:
			if k == 12:
				p.input.move = Vector2(0, 1)
			var was := [float(a[0].poise) if kind == "bear" else 0.0, a[0].hp]
			tick()
			if kind == "wolf":
				a[0].set("poise", 0.0)
			else:
				jolt = maxf(jolt, a[0].poise - was[0] - (was[1] - a[0].hp) * 1.3)
			fell = fell or a[0].stun_state()
			blood = maxf(blood, ail.call(a[0], "bleed"))
		p.input.move = Vector2.ZERO
		ok(blood > 8.0 and jolt < 20.0, "拖行 %s：流血 %.1f 秒、勾住就多失衡 %.0f" % [kind, blood, jolt])
		if kind == "wolf":
			ok(a[0].pos.distance_to(at0) > 1.2 and fell, "拖行：狼被拖了 %.1f 公尺、倒下 %s" % [a[0].pos.distance_to(at0), fell])
	set_up.call("k-hook", 10)      # 頭目也會一直流血
	a.assign(put.call([["bear", 2.4, 0.0, true]]))
	shoot.call("k-hook", a)
	ok(ail.call(a[0], "bleed") > 8.0, "倒鉤：頭目流血 %.1f 秒" % ail.call(a[0], "bleed"))

	# ---- 百刺 ----
	for q in [[1, 13], [10, 19]]:
		set_up.call("k-hundred", q[0])
		a.assign(put.call([["wolf", 3.0]]))
		var n: int = shoot.call("k-hundred", a)[0].size()
		ok(n == q[1], "百刺 %d 級：打中 %d 下" % [q[0], n])
	for q in [[-1, false], [2, true]]:      # 覺醒：只刺一隻，頭目失衡
		set_up.call("k-hundred", 15, q[0])
		a.assign(put.call([["bear", 3.4], ["wolf", 3.4, 2.0]]))
		a[0].state = "walk"
		var side: Vector2 = a[1].pos
		send("k-hundred")
		var fell := false
		for k in 80:
			tick()
			a[0].set("poise", 0.0)
			fell = fell or a[0].stun_state()
			a[1].pos = side
		ok(fell == q[1], "百刺 %s：巨熊失衡 %s" % [q, fell])
		ok((lost.call(a[1]) == 0.0) == q[1], "百刺 %s：旁邊那隻少了 %.0f" % [q, lost.call(a[1])])

	# ---- 無蹤 ----
	for q in [[0, true], [5, true], [5, false]]:
		set_up.call("k-slide", 10, -1, {"k-unseen": q[0]})
		a.assign(put.call([["wolf", 1.5, 0.0, q[1]]]))
		a[0].hp = 3.0
		p.cds["k-hide"] = [10.0, 18.0]
		grow().stage["k-hide"] = 1
		p.hurt(a[0], {"dmg": 30.0}, p.facing(), p.moonlight([]))
		ok(p.hidden() == (q == [5, true]), "無蹤 %s：藏著 %s" % [q, p.hidden()])
		if q[1]:
			ok(near.call(p.cds["k-hide"][0], 7.0 if q[0] == 5 else 10.0, 0.0), "無蹤 %s：潛影的冷卻 %.1f" % [q, p.cds["k-hide"][0]])

	# ---- 殘影 ----
	for q in [[1, -1, 2], [15, -1, 3], [10, 0, 5]]:
		set_up.call("k-image", q[0], q[1])
		a.assign(put.call([["wolf", 5.0], ["wolf", 5.0, 2.5], ["wolf", 5.0, -2.5], ["wolf", 6.0, 1.2], ["wolf", 6.0, -1.2]]))
		send("k-image")
		r = wait.call(a, 45)
		ok(r.filter(func(l): return l.size() == 1).size() == q[2] and r.filter(func(l): return l.is_empty()).size() == 5 - q[2], "殘影 %s：%s" % [q, r])
		ok(a.any(func(e): return has.call(e, "slow")) == (q[0] >= 10), "殘影 %s：變慢不對" % [q])
		var each: Array = r.filter(func(l): return not l.is_empty()).map(func(l): return l[0])
		ok(each.max() - each.min() <= 2, "殘影 %s：影子忽輕忽重 %s" % [q, each])
	for q in [[1, 8.5, false], [5, 8.5, true]]:
		set_up.call("k-image", q[0])
		a.assign(put.call([["wolf", q[1]]]))
		send("k-image")
		wait.call(a, 30)
		ok((lost.call(a[0]) > 0.0) == q[2], "殘影 %d 級追到八公尺半：%.0f" % [q[0], lost.call(a[0])])
	set_up.call("k-image", 1)      # 影子是本人的六成
	opt.calm = true
	a.assign(put.call([["wolf", 1.6]]))
	send("k-image")
	r = wait.call(a, 40)
	opt.calm = false
	ok(r[0].size() == 3 and near.call(r[0][1], r[0][0] * 0.6, 0.05) and near.call(r[0][2], r[0][0] * 0.6, 0.05), "殘影：影子不是本人的六成（%s）" % [r])
	set_up.call("k-image", 10, 1)      # 隨影
	a.assign(put.call([["wolf", 1.6], ["wolf", 5.0, 2.0]]))
	send("k-image")
	wait.call(a, -1)
	ok(p.buffs.get("shade", 0.0) > 4.0 and lost.call(a[1]) == 0.0, "隨影：%s、另一隻少 %.0f" % [p.buffs, lost.call(a[1])])
	var b0: float = lost.call(a[0])
	p.input.attack = true
	wait.call(a, 2)
	p.input.attack = false
	r = wait.call(a, 24)
	ok(r[0].size() >= 2, "隨影：影子沒有照著做（%s、%.0f）" % [r, b0])

	# ---- 影連 ----
	opt.calm = true
	for q in [[1, -1, 4], [10, -1, 6], [10, 0, 6], [10, 1, 5]]:
		set_up.call("k-chain", q[0], q[1], {}, 4.0)
		a.assign(put.call([["wolf", 6.0]]))
		var home0: Vector2 = p.pos
		r = shoot.call("k-chain", a)
		ok(r[0].size() == q[2], "影連 %s：刺了 %d 下" % [q, r[0].size()])
		by[q] = r[0]
		ok((p.pos.distance_to(home0) < 0.6) == (q[1] == 1), "影連 %s：離原地 %.1f 公尺" % [q, p.pos.distance_to(home0)])
	# 一下正面、一下背後（背後 2.2 倍），除掉之後再比
	var flat := func(l: Array, k: Callable) -> bool:
		for i in l.size():
			var x: float = l[i] / float(l[0]) / k.call(i)
			if absf(x - 1.0) > 0.04 and absf(x - 2.2) > 0.08:
				return false
		return true
	ok(flat.call(by[[10, -1, 6]], func(i): return 1.0 if i == 0 else 0.75), "影連：回頭刺同一隻要輕兩成五（%s）" % [by[[10, -1, 6]]])
	ok(flat.call(by[[10, 0, 6]], func(i): return 1.0 + 0.25 * i) and near.call(by[[10, 0, 6]][0], by[[10, -1, 6]][0] * 18.0 / 26.0, 0.04), "盯死：%s" % [by[[10, 0, 6]]])
	for alt in [-1, 0]:      # 有別人就換人，盯死不換
		set_up.call("k-chain", 10, alt, {}, 4.0)
		a.assign(put.call([["wolf", 5.0], ["wolf", 6.5, 2.0], ["wolf", 6.5, -2.0]]))
		r = shoot.call("k-chain", a)
		ok(r.all(func(l): return l.size() > 0) if alt < 0 else r.filter(func(l): return l.size() > 0).size() == 1, "影連 %d：%s" % [alt, r])

	opt.calm = false
	# ---- 換位 ----
	for q in [[1, -1], [10, -1], [15, -1], [15, 0], [15, 1]]:
		set_up.call("k-swap", q[0], q[1])
		a.assign(put.call([["wolf", 7.0]]))
		var me: Vector2 = p.pos
		var it: Vector2 = a[0].pos
		send("k-swap")
		tick(3)
		ok(p.pos.distance_to(it) < 1.0 and a[0].pos.distance_to(me) < 1.0, "換位 %s：我離牠原本 %.1f、牠離我原本 %.1f" % [q, p.pos.distance_to(it), a[0].pos.distance_to(me)])
		ok(a[0].stun_state() == (q[0] >= 10), "換位 %s：%s" % [q, a[0].state])
		var hit0: float = lost.call(a[0])
		a[0].yaw = p.yaw
		a[0].pos = p.pos + p.dir * 1.8 if q[1] != 0 else a[0].pos
		wait.call(a, 22)
		if q[1] == 1:
			ok(lost.call(a[0]) == hit0 and near.call(p.cds["k-swap"][1], 5.6, 0.0), "遠換：還是補了一刺，或冷卻 %s" % [p.cds["k-swap"]])
		elif q[1] == 0:
			ok(lost.call(a[0]) > hit0, "留影：沒有炸到換過去的敵人")
		else:
			ok(lost.call(a[0]) > hit0 * 2.0 and has.call(a[0], "crack") == (q[0] == 15), "換位 %s：補刺 %.0f、破甲 %s" % [q, lost.call(a[0]) - hit0, has.call(a[0], "crack")])
	for q in [[1, 9.5, true], [1, 11.4, false], [5, 11.4, true]]:
		set_up.call("k-swap", q[0], -1, {}, 3.0)
		a.assign(put.call([["wolf", q[1]]]))
		send("k-swap")
		tick(4)
		ok((lost.call(a[0]) > 0.0) == q[2], "換位 %s：%.0f" % [q, lost.call(a[0])])
	set_up.call("k-swap", 10, 1, {}, 4.0)
	a.assign(put.call([["wolf", 15.0]]))
	send("k-swap")
	tick(4)
	ok(lost.call(a[0]) > 0.0, "遠換：十五公尺換不到")
	set_up.call("k-swap", 1)
	a.assign(put.call([["bear", 5.0]]))
	a[0].state = "walk"
	var bear0: Vector2 = a[0].pos
	send("k-swap")
	tick(3)
	ok(a[0].pos.distance_to(bear0) < 0.6 and behind.call(a[0]), "換位：巨熊被換動了，或沒有繞到背後")

	# ---- 空襲 ----
	var fall := {}
	for q in [[1, -1], [15, -1], [15, 0], [15, 1]]:
		set_up.call("k-drop", q[0], q[1])
		a.assign(put.call([["wolf", 5.0], ["wolf", 5.0, 2.2], ["wolf", 5.0, -2.2]]))
		var far = w.add_enemy(w.make_enemy("wolf", a[0].pos + p.facing().rotated(2.4) * 21.0, 0))      # 還沒發現人的
		far.state = "roam"
		send("k-drop")
		var held := 0
		for k in 16:
			wait.call(a, 1)
			held = maxi(held, a.filter(func(e): return ail.call(e, "root") > 0.0).size())
		var root: float = ail.call(a[0], "root")
		r = wait.call(a, 30)
		fall[q] = [r[0].max() if r[0].size() > 0 else 0, held, root, far.heard > 0.0]
		ok(held == (3 if q[1] == 0 else 1), "空襲 %s：按住 %d 隻" % [q, held])
		ok((far.heard > 0.0) == (q[1] != 1), "空襲 %s：遠處那隻聽到 %s" % [q, far.heard > 0.0])
	ok(fall[[15, -1]][2] - fall[[1, -1]][2] > 0.6, "空襲：按住的時間 %s" % [fall])
	ok(near.call(fall[[15, 0]][0], fall[[15, -1]][0] * 0.8, 0.04) and near.call(fall[[15, 1]][0], fall[[15, -1]][0] * 48.0 / 56.0, 0.04), "空襲的變化：%s" % [fall])
	for turned in [false, true]:      # 不管牠面向哪裡，都算打在背後
		set_up.call("k-drop", 1)
		a.assign(put.call([["wolf", 5.0, 0.0, turned]]))
		send("k-drop")
		r = wait.call(a, 45)
		by[turned] = r[0].max()
	ok(near.call(by[true], by[false], 0.02), "空襲：面向不同，傷害不同（%s、%s）" % [by[true], by[false]])
	set_up.call("k-drop", 1, -1, {"k-dark": 5})      # 從頭頂落下也算背後，暗手一樣回耐力
	a.assign(put.call([["wolf", 5.0]]))
	send("k-drop")
	p.st = 40.0
	p.st_t = 99.0
	wait.call(a, 45)
	ok(near.call(p.st, 42.0, 0.0), "空襲：沒有算在背後（耐力 %.1f）" % p.st)
	set_up.call("k-drop", 1)      # 聽到聲音真的會走過來
	a.assign(put.call([["wolf", 5.0]]))
	a[0].state = "roam"
	a[0].pos = p.pos - p.facing() * 20.0
	a[0].target = null
	ArtEvents.run(p, "clatter", {"r": 24.0})
	var come: float = a[0].pos.distance_to(p.pos)
	tick(45)
	ok(a[0].state != "roam" and a[0].pos.distance_to(p.pos) < come, "落地聲：狼 %s、%.1f → %.1f" % [a[0].state, come, a[0].pos.distance_to(p.pos)])

	# ---- 無聲之刃 ----
	var hush := {}
	for q in [[1, -1], [5, -1], [15, -1], [15, 2]]:
		set_up.call("k-void", q[0], q[1], {}, 3.0)
		a.assign(put.call([["wolf", 5.0], ["wolf", 6.0, 2.0]]))
		send("k-void")
		var jump := 0
		var ghost := 0
		var stab := [0.0, 0.0]
		r = [[], []]
		for k in 90:
			var one: Array = wait.call(a, 1)
			for i in 2:
				r[i].append_array(one[i])
			jump = maxi(jump, p._rep + 1)
			ghost = maxi(ghost, f.knives.ghosts.size())
			for i in 2:
				if ghost == 2 and f.knives.ghosts.is_empty() and stab[i] == 0.0:
					stab[i] = one[i].reduce(func(x, y): return x + y, 0.0) + 0.001
		hush[q] = [r[0].size() + r[1].size(), r[0].max(), sum.call(r[0]) + sum.call(r[1]), jump]
		ok(ghost == (2 if q[1] == 2 else 0) and stab.all(func(v): return (v > 200.0) == (q[1] == 2)), "無聲之刃 %s：站著 %d 個影子、一起出手 %s" % [q, ghost, stab])
		ok(r.all(func(l): return l.size() >= 2), "無聲之刃 %s：%s" % [q, r])
	ok(hush[[1, -1]][3] == 8 and hush[[5, -1]][3] == 10, "無聲之刃：五級沒有多跳兩次（%s）" % [hush])
	ok(near.call(hush[[15, 2]][1], hush[[15, -1]][1], 0.02), "無聲之刃：最後一下忽輕忽重（%s）" % [hush])

	# ---- 影隨 ----
	w.sandbox.core = false
	opt.calm = true
	for q in [0, 5]:
		set_up.call("k-image", 10, 0, {"k-follow": q})
		a.assign(put.call([["wolf", 5.0]]))
		send("k-image")
		p.ult = 0.0
		p.st = 40.0
		p.st_t = 9.0
		wait.call(a, 40)
		by[q] = [p.ult, p.st]
	ok(near.call(by[5][0], by[0][0] * 2.0, 0.2) and near.call(by[5][1] - by[0][1], 10.0, 0.0), "影隨：%s、%s" % [by[0], by[5]])
	opt.calm = false
	w.sandbox.core = true

	# ---- 扇擲 ----
	for q in [[1, -1, 5], [10, -1, 7], [10, 0, 7], [10, 1, 4]]:
		set_up.call("k-fan", q[0], q[1])
		a.assign(put.call([["wolf", 6.0], ["wolf", 6.0, 2.0], ["wolf", 6.0, -2.0]]))
		var me: Vector2 = p.pos
		send("k-fan")
		var most := 0
		for k in 30:
			wait.call(a, 1)
			most = maxi(most, f._l.shot.size())
		by[q] = a.map(func(e): return lost.call(e))
		ok(most == q[2], "扇擲 %s：丟出 %d 支" % [q, most])
		ok((p.pos.distance_to(me) > 3.0) == (q[1] == 1), "扇擲 %s：自己移動了 %.1f 公尺" % [q, p.pos.distance_to(me)])
	ok(by[[10, -1, 7]][1] > 0.0 and by[[10, 0, 7]][1] == 0.0 and by[[10, 0, 7]][2] == 0.0 and by[[10, 0, 7]][0] > by[[10, -1, 7]][0] * 1.8, "束擲：%s、平常 %s" % [by[[10, 0, 7]], by[[10, -1, 7]]])
	for q in [[10, false], [15, true]]:
		set_up.call("k-fan", q[0])
		a.assign(put.call([["wolf", 3.0]]))
		send("k-fan")
		wait.call(a, 14)
		ok(has.call(a[0], "bleed") == q[1], "扇擲 %d 級：流血 %s" % q)

	# ---- 釘刀 ----
	for q in [[1, -1, 3.0], [5, -1, 4.0], [10, 0, 4.0], [10, 1, 4.0]]:
		set_up.call("k-peg", q[0], q[1])
		a.assign(put.call([["wolf", 7.0], ["wolf", 3.5, 1.0]]))
		a[1].pos = p.pos - p.facing() * 12.0      # 先讓開，釘完再放回來
		send("k-peg")
		wait.call(a, 12)
		ok(f.knives.pegs.size() == 1 and is_same(f.knives.pegs[0].e, a[0]) and near.call(f.knives.pegs[0].h.T, q[2], 0.0), "釘刀 %s：%s" % [q, f.knives.pegs.size()])
		ok((ail.call(a[0], "slow") > 4.0) == (q[1] < 0) and has.call(a[0], "maim") == (q[1] == 0) and has.call(a[0], "crack") == (q[1] == 1), "釘刀 %s：%s" % [q, w.ails.of.get(a[0], {})])
		if q[1] >= 0:
			continue
		wait.call(a, -1)
		a[1].pos = p.pos + p.facing() * 3.0 + Vector2(-p.facing().y, p.facing().x) * 1.2      # 旁邊站著更近的，飛刀還是往釘住的飛
		w.ails.of.erase(a[0])
		a[0].state = "idle"
		var had: float = lost.call(a[0])
		ArtEvents.run(p, "fire", {"proj": "dagger", "dmg": 40.0, "speed": 34.0})
		r = wait.call(a, 14)
		ok(lost.call(a[1]) == 0.0 and lost.call(a[0]) > had, "釘刀 %d 級：飛刀打到旁邊那隻（%s）" % [q[0], r])
		by[q[0]] = sum.call(r[0])
		f.knives.pegs.clear()
		a[1].pos = p.pos - p.facing() * 12.0
		a[0].state = "idle"
		var had2: float = lost.call(a[0])
		ArtEvents.run(p, "fire", {"proj": "dagger", "dmg": 40.0, "speed": 34.0})
		wait.call(a, 14)
		ok(near.call(by[q[0]], (lost.call(a[0]) - had2) * 1.2, 0.03), "釘刀：沒有多痛兩成（%.1f、%.1f）" % [by[q[0]], lost.call(a[0]) - had2])
		p.cds.clear()
		send("k-peg")
		wait.call(a, 12)
		ok(f.knives.pegs.size() == 1, "釘刀：第二次沒釘上")
		wait.call(a, int(q[2] * 30.0) + 8)
		ok(f.knives.pegs.is_empty(), "釘刀的記號沒有消失")
	for q in [[10, false], [15, true]]:      # 十五級：倒下就換旁邊的
		set_up.call("k-peg", q[0])
		a.assign(put.call([["wolf", 5.0], ["wolf", 6.0, 3.0]]))
		send("k-peg")
		wait.call(a, 12)
		a[0].hp = 1.0
		p.hurt(a[0], {"dmg": 30.0}, p.facing(), p.moonlight([]))
		tick(3)
		ok((f.knives.pegs.size() == 1 and is_same(f.knives.pegs[0].e, a[1])) == q[1], "釘刀 %d 級：倒下之後 %d 個記號" % [q[0], f.knives.pegs.size()])
	# 釘爪：撲、衝、俯衝、震地都做不出來，咬和揮爪還是會
	for q in [["wolf", 5.0, ["crouch", "pounce", "leap"]], ["boar", 9.0, ["tele", "charge"]], ["bat", 5.0, ["screech", "dive"]], ["bear", 8.0, ["slam", "spikes", "tele", "charge", "rain"]]]:
		for pinned in [false, true]:
			set_up.call("k-peg", 10, 0)
			a.assign(put.call([[q[0], q[1]]]))
			a[0].target = p
			a[0].cd = 0.0
			var did := {}
			for k in 240:
				if pinned:
					w.ails.afflict(a[0], {"maim": 20.0}, Vector2.ZERO)
				p.inv = 1.0
				p.hp = p.profile.max_hp()
				tick()
				did[a[0].state] = true
			var bad: Array = did.keys().filter(func(s): return s in q[2])
			ok(bad.is_empty() == pinned, "釘爪 %s（釘住 %s）：做了 %s" % [q[0], pinned, did.keys()])
	set_up.call("k-peg", 10, 0)
	a.assign(put.call([["bear", 6.0]]))
	send("k-peg")
	wait.call(a, 14)
	ok(absf(ail.call(a[0], "maim") - 4.0) < 0.5, "釘爪：頭目 %.1f 秒" % ail.call(a[0], "maim"))

	# ---- 迴刃 ----
	var saw := {}
	for q in [[5, -1], [10, -1], [15, -1], [15, 0], [15, 1]]:
		set_up.call("k-boom", q[0], q[1])
		a.assign(put.call([["wolf", 5.0]]))
		send("k-boom")
		p.st = 40.0
		p.st_t = 99.0
		var most := 0
		var out := 0
		var why := {}
		var still := 0
		var last := Vector3.ZERO
		r = []
		for k in 200:
			r.append_array(wait.call(a, 1)[0])
			p.st_t = 99.0
			most = maxi(most, f._l.shot.size())
			if f._l.shot.size() > 0:
				out = k
				still += int(f._l.shot[0].p.distance_to(last) < 0.02)
				last = f._l.shot[0].p
				if p.art == "":
					why[p.blocked("k-fan")] = true
		saw[q] = [r, most, out, p.st, still]
		ok(why.keys() == ["刀還沒飛回來"] and p.blocked("k-fan") == "", "迴刃 %s：刀在外面時 %s、回來之後「%s」" % [q, why.keys(), p.blocked("k-fan")])
	ok(saw[[5, -1]][1] == 2 and saw[[15, 0]][1] == 1 and saw[[15, 1]][1] == 4, "迴刃：%s" % [saw])
	ok(near.call(saw[[5, -1]][3], 40.0, 0.0) and near.call(saw[[15, -1]][3], 48.0, 0.0) and near.call(saw[[15, 1]][3], 56.0, 0.0), "迴刃：接回來的耐力 %s" % [saw])
	ok(saw[[15, 0]][4] in range(56, 64) and saw[[15, -1]][4] == 0, "懸刃：在原地轉了 %d 格" % saw[[15, 0]][4])
	opt.calm = true
	for q in [[5, 1.0], [10, 1.4]]:      # 去一趟、回一趟
		set_up.call("k-boom", q[0], 0 if q[0] == 5 else 1)
		grow().stage["k-boomx"] = 0
		a.assign(put.call([["wolf", 2.6]]))
		send("k-boom")
		r = wait.call(a, 70)
		ok(r[0].size() >= 2 and near.call(100.0 * r[0][1] / r[0][0], 100.0 * q[1], 0.03), "迴刃 %d 級：來回各痛 %s" % [q[0], r])
	opt.calm = false
	set_up.call("k-boom", 10, 0)      # 懸刃：停在那裡一直割
	a.assign(put.call([["wolf", 9.0]]))
	send("k-boom")
	r = wait.call(a, 100)
	ok(r[0].size() >= 7, "懸刃：只割了 %d 下" % r[0].size())

	# ---- 連擲 ----
	var flow := {}
	for q in [[1, -1], [10, -1], [15, -1], [10, 0], [10, 1]]:
		set_up.call("k-stream", q[0], q[1])
		a.assign(put.call([["wolf", 5.0]]))
		var me: Vector2 = p.pos
		var when := []
		var seen := {}
		p.input.move = Vector2(1, 0)
		send("k-stream")
		var n := 0
		var stun := false
		for k in 200:
			if p.art == "":
				break
			wait.call(a, 1)
			for o in f._l.shot:
				if not o.has("seen"):
					o.seen = true
					seen[seen.size()] = true
					if when.is_empty() or when[-1] != k:
						when.append(k)
			stun = stun or a[0].stun_state()
			n = k
		p.input.move = Vector2.ZERO
		flow[q] = [when.size(), seen.size(), p.pos.distance_to(me), when[1] - when[0], when[7] - when[6], stun, p.buffs.has("restock"), p.blocked("k-fan"), lost.call(a[0])]
		tick(66)
		ok(p.blocked("k-fan") == "", "連擲 %s：過了兩秒還不能丟（%s）" % [q, p.blocked("k-fan")])
	ok(flow[[1, -1]][0] == 8 and flow[[10, -1]][0] == 12 and flow[[15, -1]][0] == 13 and flow[[10, 1]][1] == 36, "連擲：支數 %s" % [flow])
	ok(flow[[1, -1]][3] >= flow[[1, -1]][4] * 1.5, "連擲：沒有愈丟愈快（%s）" % [flow[[1, -1]]])
	ok(flow.values().all(func(v): return v[6] and v[7] == "短劍還沒補好"), "連擲：丟完還能馬上再丟（%s）" % [flow])
	ok(flow[[10, 0]][2] > 2.0 and flow[[10, -1]][2] < 0.5, "走擲：走了 %.1f、平常 %.1f" % [flow[[10, 0]][2], flow[[10, -1]][2]])
	ok(flow[[15, -1]][5] and not flow[[10, -1]][5], "連擲：最後一支暈 %s" % [flow])
	set_up.call("k-stream", 1)      # 再按一次就停手
	a.assign(put.call([["wolf", 5.0]]))
	send("k-stream")
	wait.call(a, 20)
	p.press("k-stream")
	var stop := 0
	while p.art != "" and stop < 60:
		wait.call(a, 1)
		stop += 1
	ok(stop < 16, "連擲：再按一次過 %d 格才停" % stop)

	# ---- 連中 ----
	for q in [[0, 5], [1, 6], [5, 7]]:      # 滿級多丟的兩支同時到，第二支打在破綻上
		set_up.call("k-fan", 1, -1, {"k-five": q[0]})
		a.assign(put.call([["wolf", 3.0]]))
		r = []
		for i in 5:
			ArtEvents.run(p, "fire", {"proj": "dagger", "dmg": 40.0, "speed": 34.0})
			for k in 14:
				a[0].state = "idle"      # 不要讓破綻多算五成
				r.append_array(wait.call(a, 1)[0])
		var own: int = 4 if q[0] == 5 else 5      # 滿級多丟的跟本身一樣重，分不出來
		ok(near.call(sum.call(r.slice(0, own)) / r[0] * 100.0, own * 100.0, 0.0), "連中 %d 級：還沒到第五支就多丟了（%s）" % [q[0], r])
		var got := roundi(sum.call(r) / r[0] * 100.0)
		ok(absi(got - {0: 500, 1: 520, 5: 750}[q[0]]) <= 12, "連中 %d 級：五支總共是一支的 %d%%" % [q[0], got])
	set_up.call("k-fan", 1, -1, {"k-five": 5})      # 換一隻就重算
	a.assign(put.call([["wolf", 3.0], ["wolf", 3.0, 3.0]]))
	for i in 5:
		p.dir = (a[int(i == 2)].pos - p.pos).normalized()
		p.flicked(a[int(i == 2)], {"dmg": 40.0}, p.moonlight(["throw"]).merged({"echo": false}, true))
	tick(20)
	ok(lost.call(a[0]) + lost.call(a[1]) == 0.0, "連中：換了目標沒有重算")

	# ---- 千刃 ----
	for q in [[1, 3], [10, 5]]:
		set_up.call("k-thousand", q[0])
		a.assign(put.call([["wolf", 6.0], ["wolf", 6.0, 3.0]]))
		send("k-thousand")
		var wave := 0
		var was := 0
		var up := 0.0
		for k in 200:
			if p.art == "":
				break
			wait.call(a, 1)
			if f._l.shot.size() >= was + 14:
				wave += 1
			was = f._l.shot.size()
			up = maxf(up, p.y)
		ok(wave == q[1] and a.all(func(e): return lost.call(e) > 0.0), "千刃 %d 級：射了 %d 波" % [q[0], wave])
	w.sandbox.core = false
	set_up.call("k-thousand", 15, 2)      # 覺醒：按一次一波，總共三波
	a.assign(put.call([["wolf", 6.0]]))
	var ripple := []
	for i in 4:
		p.ult = 100.0 if i == 0 else 0.0
		p.press("k-thousand")
		var n := 0
		for k in 75:
			wait.call(a, 1)
			for o in f._l.shot:
				if not o.has("seen"):
					o.seen = true
					n += 1
		ripple.append(n)
	ok(ripple[0] == 24 and ripple[1] == 24 and ripple[2] == 24 and ripple[3] == 0 and not p.buffs.has("volley"), "千刃覺醒：四次按下去射出 %s" % [ripple])
	w.sandbox.core = true

	# ---- 火藥瓶 ----
	for q in [[1, 3.0, 2.0], [5, 5.0, 2.0], [10, 5.0, 3.0]]:
		set_up.call("k-bomb", q[0])
		a.assign(put.call([["wolf", 5.0]]))
		send("k-bomb")
		wait.call(a, 16)
		ok(f._l.field.size() == 1 and near.call(f._l.field[0].h.T, q[1], 0.0) and near.call(f._l.field[0].h.r, q[2], 0.0) and lost.call(a[0]) > 60.0, "火藥瓶 %d 級：%s" % [q[0], f._l.field.map(func(o): return [o.h.T, o.h.r])])
		wait.call(a, -1)
		var hp0: float = p.hp
		w.sandbox.god = false
		p.inv = 0.0
		p.pos = f._l.field[0].p
		p.y = Forest.height(p.pos.x, p.pos.y)
		for k in 20:
			p.pos = f._l.field[0].p
			tick()
		ok(p.hp < hp0 and p.state != "hurt", "火藥瓶：自己踩進火裡沒有燙到（%.0f → %.0f）" % [hp0, p.hp])
		w.sandbox.god = true
	# 油瓶：不炸、走不快；再按一次點火；碰到火也會著
	for how in ["press", "fire", "wait"]:
		set_up.call("k-bomb", 10, 0)
		a.assign(put.call([["wolf", 5.0]]))
		send("k-bomb")
		wait.call(a, 24)
		ok(f._l.field.size() == 1 and f._l.field[0].h.has("oil") and lost.call(a[0]) < 40.0 and has.call(a[0], "slow") and not has.call(a[0], "burn"), "油瓶：%s、少了 %.0f" % [f._l.field.size(), lost.call(a[0])])
		ok(p.buffs.has("oiled") and p.blocked("k-bomb") == "", "油瓶：不能再按（%s）" % p.blocked("k-bomb"))
		var had: float = lost.call(a[0])
		if how == "press":
			send("k-bomb")
		elif how == "fire":
			w.ails.afflict(a[0], {"burn": 2.0, "dot": 1.0}, Vector2.ZERO)
		wait.call(a, 60)
		ok((lost.call(a[0]) > had + 60.0) == (how != "wait") and f._l.field[0].h.has("oil") == (how == "wait") and p.buffs.has("oiled") == (how == "wait"), "油瓶 %s：少了 %.0f、%s" % [how, lost.call(a[0]) - had, p.buffs])
	# 黏瓶：兩秒後才炸，跟著敵人走，不留火
	set_up.call("k-bomb", 10, 1)
	a.assign(put.call([["wolf", 5.0]]))
	send("k-bomb")
	wait.call(a, 20)
	var glued: float = lost.call(a[0])
	ok(f.knives.gums.size() == 1 and glued < 40.0, "黏瓶：%d 個、少了 %.0f" % [f.knives.gums.size(), glued])
	a[0].pos += Vector2(7, 0)
	wait.call(a, 66)
	ok(lost.call(a[0]) > glued + 80.0 and f.knives.gums.is_empty() and f._l.field.is_empty(), "黏瓶：過了兩秒少了 %.0f、火 %d" % [lost.call(a[0]) - glued, f._l.field.size()])

	# ---- 絆索 ----
	for q in [[1, -1, 1.4, 3.0, 0.0], [5, -1, 1.9, 3.0, 0.0], [10, -1, 1.9, 3.0, 6.0], [10, 0, 1.9, 0.0, 5.0], [10, 1, 3.9, 1.5, 3.0]]:
		set_up.call("k-wire", q[0], q[1])
		a.assign(put.call([["wolf", 9.0], ["bat", 9.0, 1.0]]))
		send("k-wire")
		wait.call(a, -1)
		ok(f._l.trap.size() == 1 and near.call(f._l.trap[0].h.r, {1: 1.5, 5: 2.0, 10: 4.0 if q[1] == 1 else 2.0}[q[0]], 0.0), "絆索 %s：%s" % [q, f._l.trap.map(func(o): return o.h.r)])
		var o: Dictionary = f._l.trap[0]
		var side := Vector2(-o.d.y, o.d.x)
		a[1].pos = o.p
		wait.call(a, 3)
		ok(f._l.trap.size() == 1, "絆索 %s：會飛的也絆到了" % [q])
		a[0].pos = o.p + side * q[2]
		send("k-slide")
		tick(1)
		var lie: float = lying.call(a[0])
		ok(f._l.trap.is_empty() and absf(lie - q[3]) < 0.4 and absf(ail.call(a[0], "root") + lie - q[4]) < 0.5 or q[4] == 0.0 and absf(lie - q[3]) < 0.4, "絆索 %s：暈了 %.1f 秒、還定著 %.1f 秒" % [q, lie, ail.call(a[0], "root")])
	set_up.call("k-wire", 10, -1)
	grow().stage["k-wire"] = 10
	for q in [[1, 1], [2, 2]]:      # 絆兩次（十五級）
		set_up.call("k-wire", 15 if q[0] == 2 else 10)
		a.assign(put.call([["wolf", 9.0], ["wolf", 9.0, 2.0], ["wolf", 9.0, 4.0]]))
		send("k-wire")
		wait.call(a, -1)
		var at: Vector2 = f._l.trap[0].p
		var n := 0
		for e in a:
			e.pos = at
			wait.call([e], 2)
			n += int(lost.call(e) > 0.0)
			e.pos = at + p.facing() * 8.0
		ok(n == q[1], "絆索 %s：絆了 %d 隻" % [q, n])

	# ---- 埋刃 ----
	var deep := func(l: Array) -> Array: return l.map(func(x): return x.filter(func(v): return v > 20))      # 流血一跳一跳的不算
	for q in [[1, 0, false], [5, 0, true]]:
		set_up.call("k-bury", q[0])
		a.assign(put.call([["wolf", 2.3], ["wolf", 6.2], ["wolf", 2.3, 4.0]]))
		send("k-bury")
		wait.call(a, 40)
		ok(a.all(func(e): return lost.call(e) == 0.0) and p.buffs.has("buried"), "埋刃：還沒叫就打到了（%s）" % [a.map(func(e): return lost.call(e))])
		send("k-bury")
		r = deep.call(wait.call(a, 30))
		ok(r[0].size() == 1 and (r[1].size() > 0) == q[2] and r[2].is_empty() and not p.buffs.has("buried"), "埋刃 %d 級：%s" % [q[0], r])
	set_up.call("k-bury", 10)      # 十級：落下來再割一次
	a.assign(put.call([["wolf", 2.3]]))
	send("k-bury")
	wait.call(a, -1)
	send("k-bury")
	r = deep.call(wait.call(a, 30))
	ok(r[0].size() == 2 and near.call(r[0][1], r[0][0] * 0.55 * 1.5, 0.05), "埋刃十級：%s" % [r])      # 第二下打在破綻上，多五成
	set_up.call("k-bury", 10, 0)      # 圓陣：四面八方，正前方遠的打不到
	a.assign(put.call([["wolf", 2.6], ["wolf", -2.6], ["wolf", 0.0, 2.6], ["wolf", 5.0]]))
	send("k-bury")
	wait.call(a, -1)
	send("k-bury")
	r = deep.call(wait.call(a, 12))
	ok(r[0].size() == 1 and r[1].size() == 1 and r[2].size() == 1 and r[3].is_empty(), "圓陣：%s" % [r])
	set_up.call("k-bury", 10, 1)      # 倒刺：踩著就一直割，不用叫
	a.assign(put.call([["wolf", 2.3]]))
	send("k-bury")
	r = wait.call(a, 90)
	ok(r[0].size() >= 3 and has.call(a[0], "slow") and has.call(a[0], "bleed") and not p.buffs.has("buried") and p.blocked("k-bury") != "", "倒刺：%s、%s" % [r, p.buffs])
	for q in [[10, 12.0], [15, 20.0]]:
		set_up.call("k-bury", q[0])
		a.assign(put.call([["wolf", 9.0]]))
		send("k-bury")
		wait.call(a, -1)
		ok(absf(p.buffs.buried - q[1]) < 0.5 and near.call(f.knives.beds[0].h.T, q[1], 0.0), "埋刃 %d 級撐 %.1f 秒" % [q[0], p.buffs.buried])

	# ---- 煙霧脫身 ----
	for q in [[1, -1, 3.0, 4.0], [5, -1, 3.8, 4.0], [10, -1, 3.8, 6.0], [15, -1, 3.8, 6.0], [10, 0, 3.8, 3.0], [10, 1, 1.9, 6.0]]:
		set_up.call("k-smoke", q[0], q[1])
		a.assign(put.call([["wolf", 1.5]]))
		var me: Vector2 = p.pos
		send("k-smoke")
		wait.call(a, 12)
		ok(has.call(a[0], "blind") and near.call(f.gusts.fogs[0].h.r, q[2], 0.0) and near.call(f.gusts.fogs[0].h.T, q[3], 0.0), "煙霧 %s：%s" % [q, f.gusts.fogs.map(func(o): return [o.h.r, o.h.T])])
		wait.call(a, 24)
		ok(p.pos.distance_to(me) > 3.5 and p.hidden() == (q[1] == 1) and p.buffs.has("fleet") == (q[0] == 15), "煙霧 %s：翻了 %.1f 公尺、%s" % [q, p.pos.distance_to(me), p.buffs])
		ok((lost.call(a[0]) > 20.0) == (q[1] == 0), "煙霧 %s：煙裡的少了 %.0f" % [q, lost.call(a[0])])
		if q[1] == -1 and q[0] == 1:      # 自己走進去也看不遠
			ok(p.foe(10.0) != null, "煙霧：煙外面也看不到")
			p.pos = f.gusts.fogs[0].p + Vector2(2.4, 0)
			a[0].pos = f.gusts.fogs[0].p + Vector2(-2.6, 0)
			tick(2)
			ok(p.foe(10.0) == null, "煙霧：自己在煙裡還看得到五公尺外的")
			p.pos = f.gusts.fogs[0].p + Vector2(8.0, 0)
			tick(8)
			ok(p.foe(14.0) != null, "煙霧：走出來還是看不到")
	set_up.call("k-smoke", 1)      # 看不見人：丟失目標；頭目只有前半段
	a.assign(put.call([["bear", 2.6]]))
	a[0].target = p
	send("k-smoke")
	var dark := 0
	for k in 120:
		wait.call(a, 1)
		dark += int(has.call(a[0], "blind"))
	ok(dark > 40 and dark < 80, "煙霧：頭目看不見 %.1f 秒" % (dark / 30.0))

	# ---- 刃雨 ----
	for q in [[1, -1], [15, -1]]:
		set_up.call("k-rain", q[0], q[1])
		seed(5)
		a.assign(put.call([["wolf", 5.0], ["wolf", 6.5, 1.5]]))
		send("k-rain")
		r = wait.call(a, 80)
		ok(r.all(func(l): return l.size() >= 2) and f.knives.beds.is_empty() and has.call(a[0], "bleed") == (q[0] == 15), "刃雨 %s：%s" % [q, r])
	for how in ["press", "step", "wait"]:      # 覺醒：插在地上，踩到或再按一次就彈
		set_up.call("k-rain", 15, 2)
		seed(5)
		a.assign(put.call([["wolf", 5.0]]))
		send("k-rain")
		if how == "step":
			wait.call(a, 30)
			a[0].pos += p.facing() * 9.0
			wait.call(a, 72)
		else:
			wait.call(a, 102)
		ok(f.knives.beds.size() == 1 and p.buffs.has("rained"), "刃雨覺醒：沒有插在地上（%s）" % [p.buffs])
		var had: float = lost.call(a[0])
		if how == "press":
			send("k-rain")
		elif how == "step":
			a[0].pos = f.knives.beds[0].p
		wait.call(a, 26)
		ok((lost.call(a[0]) > had + 250.0) == (how != "wait") and p.buffs.has("rained") == (how == "wait"), "刃雨覺醒 %s：少了 %.0f、%s" % [how, lost.call(a[0]) - had, p.buffs])

	# ---- 牽機 ----
	w.sandbox.core = false
	for q in [0, 5]:
		for id in ["k-wire", "k-bury", "k-bomb"]:
			set_up.call(id, 10, 1 if id == "k-bury" else -1, {"k-snare": q})
			a.assign(put.call([["wolf", 2.3 if id == "k-bury" else 5.0]]))
			send(id)
			tick(1)
			p.ult = 0.0
			if id == "k-wire":
				wait.call(a, -1)
				a[0].pos = f._l.trap[0].p
				p.ult = 0.0
				p.pos = a[0].pos + Vector2(0, 1.5)
				tick(2)
				ok(near.call(p.ult - by.get(id, 0.0), 6.0 if q == 5 else p.ult, 0.35), "牽機 %s %d 級：核心 %.1f（沒學 %.1f）" % [id, q, p.ult, by.get(id, 0.0)])
			else:
				wait.call(a, 28 if id == "k-bury" else 40)
				ok(q == 0 or near.call(p.ult - by[id], 6.0, 0.35), "牽機 %s %d 級：核心 %.1f（沒學 %.1f）" % [id, q, p.ult, by.get(id, 0.0)])
			by[id] = p.ult
			ok(has.call(a[0], "crack") == (q == 5), "牽機 %s：破甲 %s" % [id, has.call(a[0], "crack")])
	w.sandbox.core = true
	# ---- 佈置手法：全部撐得更久 ----
	for id in ["k-wire", "k-bury", "k-bomb", "k-smoke"]:
		var last := []
		for q in [0, 5]:
			set_up.call(id, 1, -1, {"k-hands": q})
			a.assign(put.call([["wolf", 5.0]]))
			send(id)
			wait.call(a, 18)
			last.append({"k-wire": f._l.trap, "k-bury": f.knives.beds, "k-bomb": f._l.field, "k-smoke": f.gusts.fogs}[id][0].h.T)
		ok(near.call(last[1], last[0] * 1.4, 0.02), "佈置手法 %s：%s" % [id, last])

	# ---- 別人（連線）放的，在自己這邊不算傷害 ----
	for id in ["k-bury", "k-bomb", "k-wire", "k-smoke", "k-rain", "k-void", "k-boom"]:
		set_up.call(id, 15, 2 if id in ["k-rain", "k-void"] else -1)
		a.assign(put.call([["wolf", 4.0]]))
		p.dir = p.facing()
		p.ctx = p.moonlight(Arts.art("dagger", id).tag).merged({"turn": 0, "id": id}, true)
		p.remote = true
		for d in Arts.art("dagger", id).seq:
			for v in d.get("ev", []):
				if not ArtEvents.SELF_ONLY.has(v[1]) and (v.size() < 4 or p._met(v[3])):
					ArtEvents.run(p, v[1], v[2] if v.size() > 2 else {})
		for k in 60:
			a[0].pos = p.pos + p.facing() * (2.0 + 2.5 * int(k > 20))
			f.step(1.0 / 30.0)
		p.remote = false
		ok(lost.call(a[0]) == 0.0 and not has.call(a[0], "blind"), "別人的 %s 在自己這邊也扣了血（%.0f）" % [id, lost.call(a[0])])
		p.set_state("idle")
	# ---- 換場：地上、敵人身上的東西都要收乾淨 ----
	f.clear()
	ok(f.knives.beds.is_empty() and f.knives.gums.is_empty() and f.knives.pegs.is_empty() and f.knives.ghosts.is_empty() and f.gusts.fogs.is_empty(), "換場之後還留著短劍的東西")

	# ---- 舊存檔 ----
	for q in [[0, 0], [1, 1], [2, -1]]:
		var pf := PlayerProfile.hero()
		pf.from_dict(JSON.parse_string(JSON.stringify({"level": 40, "coin": 0, "bag": {"dagger": 1}, "growth": {"main": "dagger", "data": {"dagger": {"lv": 60, "xp": 3, "job": q[0], "got": {"k-flurry": 5, "k-wind": 5, "k-ring": 4, "k-myriad": 1}, "slots": ["k-flurry", "k-wind", "k-ring", ""], "core": "k-myriad", "off": ""}}}})))
		var g := pf.growth
		var o: Dictionary = g.data["dagger"]
		ok(g.lv("dagger") == 60 and o.job == q[1] and not o.got.has("k-wind") and o.core != "k-myriad" and not o.slots.has("k-ring"), "舊短劍存檔（職業 %d）：%s" % [q[0], o])
	w.sandbox.even = false

## 弓的每一句說明，見 src/combat/bows.gd
func _case_bow() -> void:
	var p = main.player
	var w = main.world
	var f: ArtFx = w.fxs
	var b: Bows = f.bows
	var a: Array = []
	w.sandbox.god = true
	w.sandbox.even = true
	var set_up := func(id: String, lv: int, alt: int = -1, on: Dictionary = {}, lane: bool = false) -> void:      # lane：換到前面四十幾公尺都沒有東西擋住的地方
		use("bow", id, lv, alt)
		for k in on:
			grow().stage[k] = on[k]
			if Arts.node("bow", k).job >= 0:
				grow().of("bow").job = Arts.node("bow", k).job
		grow().touch()
		go()
		f.clear()
		if lane:
			p.pos = Vector2(-22.0, 28.5)
			p.yaw = PI / 2.0
			p.warp()
		p.dir = p.facing()
		p.input.move = Vector2.ZERO
		p.input.attack = false
		tick(4)
		p.input.cam_yaw = p.yaw
		p.buffs.clear()
		p.cds.clear()
		p.hp = p.profile.max_hp()
		p.st = p.profile.max_st()
		p._ran = 0.0
		p._rested = 9.0
		p._calm = 0.0
	# 靶子：[種類, 前方幾公尺, 右邊幾公尺, 背對著我嗎]
	var put := func(l: Array) -> Array:
		var r := [foe(l[0][0], l[0][1])]
		for q in l:
			var at: Vector2 = p.pos + p.facing() * q[1] + Vector2(-p.facing().y, p.facing().x) * (q[2] if q.size() > 2 else 0.0)
			if is_same(q, l[0]):
				r[0].pos = at
			else:
				r.append(w.add_enemy(w.make_enemy(q[0], at, 0)))
		for i in r.size():
			var e = r[i]
			e.max_hp = 99999.0
			e.hp = 99999.0
			e.yaw = p.yaw + (0.0 if l[i].size() > 3 and l[i][3] else PI)
			e.y = Forest.height(e.pos.x, e.pos.y)
		p.ult = 100.0
		return r
	var lost := func(e) -> float: return 99999.0 - e.hp
	var near := func(x: float, y: float, k: float = 0.06) -> bool: return absf(x - y) <= (0.12 if k == 0.0 else maxf(1.5, absf(y) * k))      # k 是 0：要一模一樣
	var has := func(e, k: String) -> bool: return w.ails.has(e, k)
	var ail := func(e, k: String) -> float: return w.ails.of.get(e, {}).get(k, 0.0)
	# 等 n 格（n<0 是等到招式結束），靶子照樣發呆；回傳每一隻一下一下各痛多少。free 是不要管位置
	var opt := {"calm": true}      # calm：連破綻都不留，好比每一下多痛
	var wait := func(l: Array, n: int, free: bool = false) -> Array:
		var at := l.map(func(e): return e.pos)
		var yaw := l.map(func(e): return e.yaw)
		var was := l.map(func(e): return e.hp)
		var out := l.map(func(_e): return [])
		for k in (n if n > 0 else 300):
			if n < 0 and p.art == "":
				break
			tick()
			for i in l.size():
				if l[i].hp < was[i]:
					out[i].append(roundi(was[i] - l[i].hp))
				was[i] = l[i].hp
				if not free:
					l[i].pos = at[i]
					l[i].yaw = yaw[i]
				l[i].set("poise", 0.0)
				if not l[i].state in ["stun", "stagger", "flinch", "dead"] or opt.calm and l[i].state != "dead":
					l[i].state = "idle"
					l[i].t = 0.1
		return out
	var shoot := func(id: String, l: Array, n: int = 50, free: bool = false) -> Array:
		send(id)
		return wait.call(l, n, free)
	var lying := func(e) -> float:      # 從現在開始躺（暈）幾秒
		for k in 300:
			if not e.stun_state():
				return k / 30.0
			tick()
			e.set("poise", 0.0)
		return 10.0
	var sum := func(l: Array) -> float: return l.reduce(func(x, y): return x + y, 0.0)
	# 射 d 公尺外的一隻：牠每一下痛多少（流血、燃燒一跳一跳的不算）
	var one := func(id: String, lv: int, alt: int = -1, d: float = 6.0, on: Dictionary = {}, n: int = 50) -> Array:
		set_up.call(id, lv, alt, on)
		a.assign(put.call([["wolf", d]]))
		return shoot.call(id, a, n)[0].filter(func(v): return v > 14)
	# n 格裡一共射出幾支箭，用掉幾格才射完最後一支
	var volley := func(n: int, l: Array = []) -> Array:
		var many := 0
		var last := 0
		for k in n:
			if l.is_empty():
				tick()
			else:
				wait.call(l, 1)
			for o in f._l.shot:
				if not o.has("seen"):
					o.seen = true
					many += 1
					last = k
		return [many, last]
	# 同一招不同等級、不同變化，倍率差多少（百分比），威力的成長先除掉
	var ratio := func(x: float, y: float, lx: int, ly: int) -> float: return 100.0 * x / y / (Arts.power(lx) / Arts.power(ly))
	var bash := func(src) -> float:
		p.inv = 0.0
		var h0: float = p.hp
		w.sandbox.god = false
		p.take_hit({"dmg": 20.0, "dir": (p.pos - src.pos).normalized(), "src": src, "lv": 1})
		w.sandbox.god = true
		return h0 - p.hp
	var r: Array
	var by := {}

	# ---- 通用 ----
	for q in [[1, 2], [5, 8]]:      # 蓄力箭：貫穿
		set_up.call("b-charge", q[0], -1, {}, true)
		a.assign(put.call(range(10).map(func(i): return ["wolf", 2.5 + 1.2 * i])))
		r = shoot.call("b-charge", a)
		ok(r.filter(func(l): return l.size() == 1).size() == q[1], "蓄力箭 %d 級穿過 %s" % [q[0], r])
	by.c5 = one.call("b-charge", 5)[0]
	by.c10 = one.call("b-charge", 10)[0]
	ok(near.call(ratio.call(by.c10, by.c5, 10, 5), 100.0 * 96 / 76, 0.02), "蓄力箭十級的倍率：%s" % [by])
	for q in [["b-charge", 1.0], ["b-twin", 0.92]]:      # 頭骨：蓄力箭完全不管，雙矢還是會被擋掉一點（一次兩支，折 0.8）
		var two := []
		for kind in ["wolf", "boar"]:
			set_up.call(q[0], 1)
			a.assign(put.call([[kind, 6.0]]))
			two.append(sum.call(shoot.call(q[0], a)[0]))
		ok((two[1] >= two[0] * 0.99) == (q[1] == 1.0), "%s 打頭骨：%s" % [q[0], two])
	set_up.call("b-charge", 10)      # 拉弓時不能走
	a.assign(put.call([["wolf", 8.0]]))
	var home0: Vector2 = p.pos
	p.input.move = Vector2(1, 0)
	send("b-charge")
	wait.call(a, 14)
	ok(p.pos.distance_to(home0) < 0.4, "蓄力箭：拉弓的時候走了 %.1f 公尺" % p.pos.distance_to(home0))
	var went := {}
	for q in [[1, 3], [5, 3], [10, 5]]:      # 三連箭
		set_up.call("b-three", q[0])
		a.assign(put.call([["wolf", 7.0]]))
		var still: Array = shoot.call("b-three", a)[0]
		set_up.call("b-three", q[0])
		a.assign(put.call([["wolf", 7.0]]))
		home0 = p.pos
		p.input.move = Vector2(1, 0)
		tick(8)
		home0 = p.pos
		send("b-three")
		var walk: Array = []
		for k in 60:
			p.input.move = Vector2(1, 0) if p.art != "" else Vector2.ZERO
			walk.append_array(wait.call(a, 1)[0])
			if p.art != "":
				went[q[0]] = p.pos.distance_to(home0)
		ok(still.size() == q[1] and walk.size() == q[1] and near.call(100.0 * sum.call(walk) / sum.call(still), 80.0, 0.03), "三連箭 %d 級：站著 %s、走著 %s" % [q[0], still, walk])
	ok(went[5] > went[1] * 1.4, "三連箭五級沒有走得更快：%s" % went)
	for q in [[1, 5.0, 1], [5, 7.0, 1], [10, 7.0, 3]]:      # 後躍射
		set_up.call("b-back", q[0])
		a.assign(put.call([["wolf", 2.5]]))
		home0 = p.pos
		send("b-back")
		var n: Array = volley.call(24, a)
		ok(n[0] == q[2] and absf(p.pos.distance_to(home0) - q[1]) < 0.8 and (p.pos - home0).dot(p.facing()) < 0.0 and lost.call(a[0]) > 0.0, "後躍射 %d 級：跳了 %.1f 公尺、%s 支" % [q[0], p.pos.distance_to(home0), n])
	for q in [[1, 5], [5, 5], [10, 9]]:      # 散射
		set_up.call("b-fan", q[0])
		a.assign(put.call([["wolf", 11.0]]))
		send("b-fan")
		var n: Array = volley.call(20)
		ok(n[0] == q[1], "散射 %d 級射了 %s" % [q[0], n])
		set_up.call("b-fan", q[0])
		a.assign(put.call([["wolf", 1.8]]))
		shoot.call("b-fan", a, 24, true)
		by["fan%d" % q[0]] = a[0].pos.distance_to(p.pos)
		var hits := []
		for d in [1.8, 11.0]:
			set_up.call("b-fan", q[0])
			a.assign(put.call([["wolf", d]]))
			shoot.call("b-fan", a)
			hits.append(lost.call(a[0]))
		ok(hits[0] > hits[1] * 1.8 and hits[1] > 0.0, "散射 %d 級：近 %.0f、遠 %.0f" % [q[0], hits[0], hits[1]])
	ok(by.fan5 > by.fan1 + 0.5, "散射五級沒有把敵人推開：%s" % by)
	for lv in [0, 1]:      # 搭箭：翻滾完一秒內按住攻擊
		for late in [2, 36]:
			set_up.call("b-charge", 1, -1, {"b-snap": lv})
			a.assign(put.call([["wolf", 9.0]]))
			p.input.roll = 0.2
			for k in 40:
				wait.call(a, 1)
				if k > 3 and p.state != "roll":
					break
			wait.call(a, late)
			p.input.attack = true
			wait.call(a, 8)
			ok(p.state == "draw" and (p.draw_t >= 0.7) == (lv == 1 and late == 2), "搭箭 %d 級、滾完 %d 格：%s、拉到 %.2f" % [lv, late, p.state, p.draw_t])
			p.input.attack = false
			tick(2)
	for lv in [0, 1]:      # 起身射
		set_up.call("b-charge", 1, -1, {"b-rising": lv})
		a.assign(put.call([["wolf", 3.0]]))
		p.set_state("down")
		p.input.attack = true
		for k in 24:
			tick()
			if p.state != "down":
				break
		p.input.attack = false
		tick(12)
		ok((lost.call(a[0]) > 40.0 and a[0].pos.distance_to(p.pos) > 3.8) == (lv == 1), "起身射 %d 級：少了 %.0f、離 %.1f 公尺" % [lv, lost.call(a[0]), a[0].pos.distance_to(p.pos)])

	# ---- 貫通箭 ----
	for q in [[1, -1], [5, -1], [10, -1], [15, -1], [15, 0], [15, 1]]:
		set_up.call("b-pierce", q[0], q[1], {}, true)
		a.assign(put.call([["wolf", 3.0], ["wolf", 5.0], ["wolf", 7.0], ["wolf", 9.0], ["wolf", 6.0, 1.15]]))
		send("b-pierce")
		var n: Array = [0, 0]
		r = a.map(func(_e): return [])
		for k in 45:
			var s: Array = wait.call(a, 1)
			for i in a.size():
				r[i].append_array(s[i])
			n[0] = maxi(n[0], f._l.shot.size())
		by[q] = r[0]
		var broken: bool = has.call(a[0], "crack")
		ok(broken == (q[0] >= 10) and range(4).all(func(i): return r[i].size() >= 1) and n[0] == (3 if q[1] == 1 else 1), "貫通箭 %s：%s、破甲 %s、%s 支" % [q, r, broken, n])
		if q[1] != 1:
			ok((r[4].size() > 0) == (q[0] >= 5), "貫通箭 %s：擦過的那隻 %s" % [q, r[4]])
		if q[1] == -1:      # 每穿過一隻多痛一成五
			ok(near.call(100.0 * r[1][0] / r[0][0], 115.0 if q[0] == 15 else 100.0, 0.02), "貫通箭 %s：第二隻 %s" % [q, r])
	ok(near.call(100.0 * by[[15, 0]][0] / by[[15, -1]][0], 80.0, 0.03), "貫通箭的變化：%s" % by)
	for d in [2.0, 10.0]:      # 三聯：很近才會三支都中同一隻，遠的只中中間那支
		by[d] = [one.call("b-pierce", 15, -1, d), one.call("b-pierce", 15, 1, d)]
	ok(near.call(100.0 * by[10.0][1][0] / by[10.0][0][0], 55.0, 0.03) and by[2.0][1][0] > by[2.0][0][0] * 1.6, "三聯：%s、%s" % [by[2.0], by[10.0]])
	for alt in [-1, 0]:      # 衝矢：一整排都往後推
		set_up.call("b-pierce", 10, alt)
		a.assign(put.call([["wolf", 3.0], ["wolf", 5.0]]))
		shoot.call("b-pierce", a, 50, true)
		by[alt] = a.map(func(e): return e.pos.distance_to(p.pos))
	ok(by[0][0] > by[-1][0] + 0.8 and by[0][1] > by[-1][1] + 0.8, "衝矢：%s，沒選 %s" % [by[0], by[-1]])

	# ---- 凝神 ----
	for q in [[1, "focus", 8.0, 1.5], [5, "focus", 12.0, 1.5], [10, "focus2", 12.0, 1.5], [15, "focus2", 12.0, 3.0]]:
		set_up.call("b-gaze", q[0])
		a.assign(put.call([["wolf", 9.0]]))
		send("b-gaze")
		wait.call(a, 12)
		ok(p.buffs.has(q[1]) and absf(p.buffs[q[1]] - q[2]) < 0.3 and b.camps.size() == 1, "凝神 %d 級：%s" % [q[0], p.buffs])
		wait.call(a, -1)
		home0 = p.pos
		p.pos = home0 + Vector2(q[3] - 0.2, 0)
		wait.call(a, 2)
		ok(p.buffs.has(q[1]), "凝神 %d 級：還在圈子裡就散了" % q[0])
		p.pos = home0 + Vector2(q[3] + 0.2, 0)
		wait.call(a, 2)
		ok(not p.buffs.has(q[1]) and b.camps.is_empty(), "凝神 %d 級：走出圈子還沒散" % q[0])
	for q in [["", 100.0, 1.0], ["focus", 130.0, 1.3], ["focus2", 130.0, 1.6], ["stroll", 115.0, 1.15], ["stroll2", 115.0, 1.3], ["hunt", 100.0, 1.6]]:      # 加成多少、拉弓快多少（招式的拉弓也跟著快）
		set_up.call("b-charge", 1)
		a.assign(put.call([["wolf", 6.0]]))
		if q[0] != "":
			p.buffs[q[0]] = 9.0
			if q[0] == "stroll":
				tick(1)
		var rate: float = p.draw_rate()
		send("b-charge")
		var n := 0
		while f._l.shot.is_empty() and n < 60:
			wait.call(a, 1)
			n += 1
		wait.call(a, 20)
		by["buff" + q[0]] = [lost.call(a[0]), rate, n]
		ok(near.call(100.0 * by["buff" + q[0]][0] / by.buff[0], q[1], 0.02) and near.call(100.0 * rate / by.buff[1], 100.0 * q[2], 0.01), "%s：%s" % [q, by["buff" + q[0]]])
		ok(q[0] == "" or n < by.buff[2] and n >= floori(by.buff[2] / q[2]) - 1, "%s：第 %d 格離弦，平常是第 %d 格" % [q[0], n, by.buff[2]])
	set_up.call("b-gaze", 15, 0)      # 行氣：走到哪裡都在，加成一半
	a.assign(put.call([["wolf", 9.0]]))
	send("b-gaze")
	wait.call(a, -1)
	p.pos += Vector2(7, 0)
	wait.call(a, 3)
	ok(p.buffs.has("stroll2") and Arts.BUFF.stroll2.dmg * 2 == Arts.BUFF.focus2.dmg and Arts.BUFF.stroll2.draw * 2 == Arts.BUFF.focus2.draw, "行氣：%s" % p.buffs)
	set_up.call("b-gaze", 15, 1)      # 一息：只管下一招射箭
	a.assign(put.call([["wolf", 9.0]]))
	send("b-gaze")
	wait.call(a, -1)
	ok(p.buffs.has("onebreath") and not p.buffs.has("focus2"), "一息：%s" % p.buffs)
	grow().stage["b-charge"] = 1
	grow().touch()
	var charge := func() -> float:
		p.cds.clear()
		p.st = 100.0
		var h0: float = lost.call(a[0])
		send("b-charge")
		wait.call(a, 45)
		return lost.call(a[0]) - h0
	var gasp: float = charge.call()
	ok(not p.buffs.has("onebreath"), "一息：放出去還在")
	ok(near.call(100.0 * gasp / charge.call(), 170.0 * 1.5 / (1.0 + p.ctx.crit / 200.0), 0.03), "一息：%.0f 對 %.0f" % [gasp, charge.call()])

	# ---- 曲射 ----
	for q in [[1, -1], [5, -1], [10, -1], [15, -1], [15, 0], [15, 1]]:
		seed(11)
		set_up.call("b-lob", q[0], q[1])
		a.assign(put.call([["wolf", 8.0], ["wolf", 8.0, 1.9], ["wolf", 8.0, -4.1]]))
		send("b-lob")
		var first := -1
		var end := 0
		r = a.map(func(_e): return [])
		var falls := 0
		for k in 250:
			var s: Array = wait.call(a, 1)
			for i in a.size():
				r[i].append_array(s[i])
			if not s[0].is_empty():
				end = k
			for o in f._l.fall:
				if not o.show and not o.has("seen"):
					o.seen = true
					falls += 1
				if first < 0 and not o.show and o.done:      # 第一支真的箭落地的那一格。落不落在第一隻狼身上是抽的，箭幕前六支全落空的機會有一成
					first = k
		by[q] = r[0]
		ok(falls == (3 if q[1] == 0 else 45 if q[1] == 1 else 9 if q[0] == 1 else 18), "曲射 %s：落下 %d 支" % [q, falls])
		ok(first > 40 and first < 70 and r[0].size() >= 1 and r[0].size() <= (3 if q[1] == 0 else 12 if q[1] == 1 else 5) and f._l.shot.is_empty(), "曲射 %s：第 %d 格落下、%s" % [q, first, r])
		ok(has.call(a[0], "slow") == (q[0] >= 10) or end < 200, "曲射 %s：慢 %s" % [q, ail.call(a[0], "slow")])
		ok((end - first > 50) == (q[1] == 1), "曲射 %s：從第 %d 格落到第 %d 格" % [q, first, end])
		if q[1] == 0:
			ok(r[1].is_empty() and r[2].is_empty() and r[0].size() == 3, "標靶：%s" % [r])
	ok(near.call(ratio.call(by[[15, 1]][0], by[[15, -1]][0], 1, 1), 50.0, 0.05), "箭幕沒有輕一半：%s" % by)
	for q in [[10, 0.0], [10, 1.0], [1, 1.0]]:      # 十級慢四秒
		set_up.call("b-lob", q[0])
		a.assign(put.call([["wolf", 8.0]]))
		send("b-lob")
		var slow := 0.0
		for k in 90:
			wait.call(a, 1)
			slow = maxf(slow, ail.call(a[0], "slow"))
		ok(absf(slow - (4.0 if q[0] == 10 else 0.0)) < 0.1, "曲射 %d 級：慢 %.1f 秒" % [q[0], slow])
	set_up.call("b-lob", 1)      # 照敵人走的方向抓提前量
	a.assign(put.call([["wolf", 8.0]]))
	p.ctx = {}
	a[0].vel = Vector2(3, 0)
	var to: Vector2 = ArtEvents.spot(p, "ahead", 8.0)
	ok(to.distance_to(a[0].pos + Vector2(3.9, 0)) < 0.1, "曲射：落點離敵人 %s" % [to - a[0].pos])
	a[0].pos += Vector2(9, 0)
	ok(ArtEvents.spot(p, "ahead", 8.0) == to, "曲射：射出去之後落點還跟著敵人跑")

	# ---- 伏射 ----
	for q in [[1, -1], [5, -1], [10, -1], [15, -1], [15, 0], [15, 1]]:
		set_up.call("b-prone", q[0], q[1], {}, true)
		a.assign(put.call([["wolf", 36.0], ["wolf", 37.5], ["wolf", 39.0], ["wolf", 40.5], ["wolf", 42.0], ["wolf", 43.5]]))
		home0 = p.pos
		p.input.move = Vector2(1, 0)
		send("b-prone")
		var when := 0
		var moved := 0.0
		var secs := 0
		r = a.map(func(_e): return [])
		for k in 90:
			var s: Array = wait.call(a, 1)
			for i in a.size():
				r[i].append_array(s[i])
			if when == 0 and not f._l.shot.is_empty():
				when = k
				moved = p.pos.distance_to(home0)
			if p.art != "":
				secs = k
		by[q] = [r[0], when, moved, secs, p.pos.distance_to(home0)]
		ok(r.filter(func(l): return l.size() > 0).size() == (5 if q[0] == 15 else 1) and moved < 0.3, "伏射 %s：%s、拉弓時動了 %.1f" % [q, r, moved])
	ok(by[[5, -1]][1] < by[[1, -1]][1] - 4 and absf(by[[1, -1]][3] / 30.0 - 1.6) < 0.2, "伏射：第幾格射出 %s" % [by[[1, -1]]])
	ok(near.call(100.0 * by[[15, 0]][0][0] / by[[15, -1]][0][0], 70.0, 0.03) and near.call(100.0 * by[[15, 1]][0][0] / by[[15, -1]][0][0], 85.0, 0.03), "伏射的變化：%s" % by)

	# ---- 貫日 ----
	for q in [[1, -1], [5, -1], [10, -1], [15, -1], [15, 2]]:
		set_up.call("b-sun", q[0], q[1], {}, true)
		a.assign(put.call([["wolf", 5.0], ["wolf", 16.0], ["wolf", 29.0], ["wolf", 10.0, 2.0], ["wolf", 37.0]]))
		home0 = p.pos
		p.input.move = Vector2(1, 0)
		send("b-sun")
		var charged := 0
		r = a.map(func(_e): return [])
		for k in 150:
			var s: Array = wait.call(a, 1)
			if lost.call(a[0]) == 0.0:
				charged = k
			for i in a.size():
				r[i].append_array(s[i])
			if k == 40:
				ok(p.inv <= 0.0 and p.pos.distance_to(home0) < 0.3, "貫日 %s：拉弓時無敵 %.2f、走了 %.1f 公尺" % [q, p.inv, p.pos.distance_to(home0)])
		p.input.move = Vector2.ZERO
		var big: Array = r[0].filter(func(v): return v > 60)
		by[q] = big[0]
		ok(absf(charged / 30.0 - 2.05) < 0.15 and range(3).all(func(i): return r[i].size() > 0) and r[4].is_empty() and (r[3].size() > 0) == (q[0] >= 5), "貫日 %s：第 %.2f 秒射出、%s" % [q, charged / 30.0, r])
		if q[1] == 2:      # 兩秒內每 0.4 秒燙一次，一共五次
			ok(r[1].filter(func(v): return v > 40 and v < 120).size() == 5, "貫日覺醒：路線燙了幾次 %s" % [r[1]])
		ok((r[0].size() >= 5 and r[1].size() >= 5) == (q[1] == 2) and (q[1] == 2 or r[0].size() == (2 if q[0] >= 10 else 1)), "貫日 %s：%s" % [q, r])
	opt.calm = false
	for q in [[10, 2.8], [15, 4.5]]:      # 十五級暈得更久
		set_up.call("b-sun", q[0])
		a.assign(put.call([["wolf", 12.0]]))
		send("b-sun")
		while lost.call(a[0]) == 0.0 and p.art != "":
			tick()
		by.lie = lying.call(a[0])
		ok(absf(by.lie - q[1]) < 0.7, "貫日 %d 級：暈了 %.1f 秒" % [q[0], by.lie])
	opt.calm = true
	for n in [0, 1, 3, 5]:      # 每挨一下輕一成五，最多三下；抵抗三級，不會斷
		set_up.call("b-sun", 1)
		a.assign(put.call([["wolf", 9.0]]))
		send("b-sun")
		wait.call(a, 8)
		for k in n:
			ok(bash.call(a[0]) > 0.0 and p.art == "b-sun", "貫日：挨打就斷了")
			wait.call(a, 6)
		wait.call(a, 80)
		by["sun%d" % n] = lost.call(a[0])
	ok(near.call(100.0 * by.sun1 / by.sun0, 85.0, 0.02) and near.call(100.0 * by.sun3 / by.sun0, 61.4, 0.03) and near.call(by.sun5, by.sun3, 0.02), "貫日挨打：%s" % [[by.sun0, by.sun1, by.sun3, by.sun5]])

	# ---- 雙矢 ----
	for q in [[1, -1, 2], [5, -1, 2], [10, -1, 3], [15, 0, 1], [15, 1, 3]]:
		set_up.call("b-twin", q[0], q[1])
		a.assign(put.call([["wolf", 11.0]]))
		send("b-twin")
		var speed := 0.0
		var many := 0
		for k in 24:
			wait.call(a, 1)
			for o in f._l.shot:
				speed = maxf(speed, o.v.length())
				if not o.has("seen"):
					o.seen = true
					many += 1
		ok(many == q[2] and (speed > 60.0) == (q[0] >= 5), "雙矢 %s：%d 支、每秒 %.0f 公尺" % [q, many, speed])
		by[["twin", q[0], q[1]]] = lost.call(a[0])
	var pair: Array = []
	for q in [[0, 2], [-1, 1]]:      # 合矢：貫穿一隻，傷害集中在一下
		set_up.call("b-twin", 15, q[0], {}, true)
		a.assign(put.call([["wolf", 4.0], ["wolf", 6.0], ["wolf", 8.0]]))
		r = shoot.call("b-twin", a)
		ok(r.filter(func(l): return l.size() > 0).size() == q[1], "雙矢 %s：穿過 %s" % [q, r])
		pair.append(r[0])
	ok(pair[0].size() == 1 and near.call(pair[0][0], 77.0 * Arts.power(15) * p._attr(Arts.art("bow", "b-twin").tag) * (1.0 + p.ctx.crit / 200.0), 0.03), "合矢：%s" % [pair])
	for alt in [-1, 1]:      # 連弦：可以邊走邊射
		set_up.call("b-twin", 10, alt)
		a.assign(put.call([["wolf", 11.0]]))
		send("b-twin")
		home0 = p.pos
		p.input.move = Vector2(1, 0)
		wait.call(a, 14)
		ok((p.pos.distance_to(home0) > 0.9) == (alt == 1), "雙矢 %d：走了 %.1f 公尺" % [alt, p.pos.distance_to(home0)])
	for q in [[15, true, 3.0], [15, false, 5.0], [10, true, 5.0]]:      # 十五級：打中弱點冷卻少兩秒，一次出手只算一次
		set_up.call("b-twin", q[0])
		a.assign(put.call([["wolf", 6.0, 0.0, q[1]]]))
		send("b-twin")
		var cd: float = p.cds["b-twin"][0]
		wait.call(a, 24)
		var rest: float = p.cds.get("b-twin", [0.0])[0]
		ok(near.call(cd - rest, 24.0 / 30.0 + 5.0 - q[2], 0.0), "雙矢 %s：冷卻少了 %.1f 秒" % [q, cd - rest])

	# ---- 補箭 ----
	# 插 n 支箭在 e 身上
	var stick := func(e, n: int) -> void:
		for i in n:
			b.lodge(p, e, e.at() + Vector3(0, 0.5, 0), Vector3(0, 0, 1), {})
	for q in [[1, 12.0], [5, 20.0]]:      # 插著的箭留多久
		set_up.call("b-refit", q[0])
		a.assign(put.call([["wolf", 6.0]]))
		shoot.call("b-refit", a, 30)
		var pin: Dictionary = b.quills[0] if b.stuck(p, a[0]) == 1 else {"T": 0.0}
		ok(near.call(pin.T, q[1], 0.0), "補箭 %d 級：插著 %d 支、留 %.0f 秒" % [q[0], b.stuck(p, a[0]), pin.T])
		pin.t = q[1] - 0.2
		wait.call(a, 3)
		ok(b.stuck(p, a[0]) == 1, "插著的箭太早掉")
		wait.call(a, 6)
		ok(b.stuck(p, a[0]) == 0, "插著的箭沒有掉")
	set_up.call("b-refit", 1)
	a.assign(put.call([["wolf", 6.0]]))
	stick.call(a[0], 20)
	ok(b.stuck(p, a[0]) == Bows.MOST, "一隻身上插了 %d 支" % b.stuck(p, a[0]))
	for q in [[1, -1, 0, 0.4], [1, -1, 3, 0.4], [1, -1, 12, 0.4], [10, -1, 12, 0.4], [15, -1, 5, 0.4], [15, 0, 5, 0.18], [15, 0, 12, 0.18], [15, 1, 5, 0.4]]:
		set_up.call("b-refit", q[0], q[1])
		a.assign(put.call([["wolf", 6.0], ["wolf", 7.2, 2.2], ["wolf", 6.0, 5.0]]))
		stick.call(a[0], q[2])
		r = shoot.call("b-refit", a, 30)
		var n: int = mini(q[2], 8 if q[0] == 1 else 12)
		by[["refit"] + q] = r[0][0]
		var base: float = 36.0 * Arts.power(q[0]) * p._attr(Arts.art("bow", "b-refit").tag) * (1.0 + p.ctx.crit / 200.0) * (25.0 / 36.0 if q[1] == 1 else 1.0)
		ok(near.call(100.0 * r[0][0] / base, 100.0 + 100.0 * q[3] * n, 0.03), "補箭 %s：%s，本來是 %.0f" % [q, r, base])
		ok(b.stuck(p, a[0]) == (mini(12, q[2] + 1) if q[1] == 0 else 1), "補箭 %s：射完還插著 %d 支" % [q, b.stuck(p, a[0])])
		ok(has.call(a[0], "bleed") == (q[0] == 15 and n > 0) and (r[1].size() > 0) == (q[1] == 1) and r[2].is_empty(), "補箭 %s：流血 %.1f、旁邊 %s" % [q, ail.call(a[0], "bleed"), r])

	# ---- 破眼箭 ----
	for q in [[1, -1, 0.0], [1, -1, 1.0], [5, -1, 1.0], [5, -1, 2.0], [10, -1, 0.0], [15, -1, 0.0], [15, 0, PI], [15, 0, 0.0], [10, 1, 0.0], [15, 1, 0.0], [15, 1, PI]]:      # 牠的臉偏開幾弧度
		opt.calm = false
		set_up.call("b-break", q[0], q[1])
		a.assign(put.call([["wolf", 8.0]]))
		a[0].yaw += q[2]
		send("b-break")
		while lost.call(a[0]) == 0.0 and p.t < 2.0:
			wait.call(a, 1)
		var got := [ail.call(a[0], "crack"), ail.call(a[0], "blind")]
		got.append(lying.call(a[0]))
		var eye: bool = q[2] < (1.3 if q[0] >= 5 else 0.72)
		var want := [0.0, 0.0, 0.0]
		if q[1] == 0:
			want = [10.0, 2.0, 0.0]
		elif eye:
			want = [10.0 if q[0] >= 10 else 6.0, 2.0 if q[0] == 15 else 0.0, 2.0] if q[1] == -1 else [0.0, 7.0 if q[0] == 15 else 5.0, 1.0]
		ok(range(3).all(func(i): return absf(got[i] - want[i]) < (0.5 if i == 2 else 0.2)), "破眼箭 %s：破甲、看不見、暈 %s，應該是 %s" % [q, got, want])
		opt.calm = true

	# ---- 近射 ----
	var close := {}
	for q in [[1, -1, 1.4], [1, -1, 2.75], [1, -1, 4.6], [5, -1, 1.4], [5, -1, 2.75], [10, 0, 1.4], [10, 0, 4.6], [10, 1, 0.7], [10, 1, 1.7], [10, -1, 1.4], [10, -1, 4.6]]:
		set_up.call("b-close", q[0], q[1])
		a.assign(put.call([["wolf", q[2] + 0.45]]))
		home0 = p.pos
		send("b-close")
		while lost.call(a[0]) == 0.0 and p.art != "":
			wait.call(a, 1)
		close[q] = [lost.call(a[0]), ail.call(a[0], "stun")]
		opt.calm = false
		set_up.call("b-close", q[0], q[1])
		a.assign(put.call([["wolf", q[2] + 0.45]]))
		home0 = p.pos
		send("b-close")
		while lost.call(a[0]) == 0.0 and p.art != "":
			wait.call(a, 1)
		close[q].append(lying.call(a[0]))
		opt.calm = true
		wait.call(a, -1)
		close[q].append(p.pos.distance_to(home0))
	var far1: float = close[[1, -1, 4.6]][0]
	var far10: float = close[[10, -1, 4.6]][0]
	ok(near.call(100.0 * close[[1, -1, 1.4]][0] / far1, 200.0, 0.02) and near.call(100.0 * close[[1, -1, 2.75]][0] / far1, 150.0, 0.03) and near.call(100.0 * close[[10, 1, 0.7]][0] / far10, 300.0, 0.02) and near.call(close[[10, 1, 1.7]][0], far10, 0.02), "近射的倍率：%s" % close)
	ok(near.call(100.0 * close[[10, 0, 1.4]][0] / far10, 150.0, 0.02) and near.call(close[[10, 0, 4.6]][0], far10, 0.02) and close[[10, 0, 1.4]][3] > 4.0 and close[[10, -1, 1.4]][3] < 0.3, "後跳射：%s" % close)
	ok(close.keys().all(func(q): return (close[q][2] > 0.7) == (q[0] >= 5 and q[2] < 1.5)), "近射暈了幾秒：%s" % close)
	for alt in [-1, 1]:      # 打退；頂弓不會推開
		set_up.call("b-close", 1 if alt < 0 else 10, alt)
		a.assign(put.call([["wolf", 1.1]]))
		shoot.call("b-close", a, 30, true)
		ok((a[0].pos.distance_to(p.pos) > 2.3) == (alt == -1), "近射 %d：打到離 %.1f 公尺" % [alt, a[0].pos.distance_to(p.pos)])
	for q in [[5, true], [10, true], [10, false]]:      # 十級：正在出手的必定會心
		set_up.call("b-close", q[0])
		a.assign(put.call([["wolf", 1.6]]))
		send("b-close")
		while lost.call(a[0]) == 0.0 and p.art != "":
			a[0].state = "crouch" if q[1] else "idle"
			a[0].t = 0.1
			var at0: Vector2 = a[0].pos
			tick()
			a[0].pos = at0
		by[["mad"] + q] = lost.call(a[0])
	ok(near.call(100.0 * by[["mad", 10, true]] / by[["mad", 10, false]], 150.0 / (1.0 + p.ctx.crit / 200.0), 0.03) and near.call(ratio.call(by[["mad", 5, true]], by[["mad", 10, false]], 5, 10), 100.0, 0.03), "近射會心：%s" % by)
	for q in [[10, 1.4, 0.0], [15, 1.4, 14.0], [15, 4.6, 0.0]]:
		set_up.call("b-close", q[0])
		a.assign(put.call([["wolf", q[1] + 0.45]]))
		send("b-close")
		p.st = 40.0
		p.st_t = 9.0
		wait.call(a, 16)
		ok(near.call(p.st, 40.0 + q[2], 0.0), "近射 %s：耐力 40 → %.1f" % [q, p.st])

	# ---- 弱點狙擊 ----
	opt.calm = false
	for q in [[1, 2.4], [5, 3.6]]:
		set_up.call("b-snipe", q[0])
		a.assign(put.call([["wolf", 9.0]]))
		send("b-snipe")
		while lost.call(a[0]) == 0.0 and p.art != "":
			tick()
		by.lie = lying.call(a[0])
		ok(absf(by.lie - q[1]) < 0.7, "弱點狙擊 %d 級：暈了 %.1f 秒" % [q[0], by.lie])
	opt.calm = true
	for q in [[5, false], [5, true], [10, false], [10, true]]:      # 十級：打中弱點（這裡是背後）必定會心
		by[["vital"] + q] = 0.0
		set_up.call("b-snipe", q[0])
		a.assign(put.call([["wolf", 9.0, 0.0, q[1]]]))
		send("b-snipe")
		wait.call(a, 24)
		ok(p.inv <= 0.0, "弱點狙擊瞄準時有無敵")
		wait.call(a, 40)
		by[["vital"] + q] = lost.call(a[0])
		ok(not has.call(a[0], "crack"), "弱點狙擊 %d 級就破甲了" % q[0])
	ok(near.call(100.0 * by[["vital", 10, true]] / by[["vital", 10, false]], 100.0 * by[["vital", 5, true]] / by[["vital", 5, false]] * 1.5 / (1.0 + p.ctx.crit / 200.0), 0.03), "弱點狙擊的會心：%s" % by)
	set_up.call("b-snipe", 15)
	a.assign(put.call([["wolf", 9.0]]))
	send("b-snipe")
	for k in 40:
		wait.call(a, 1)
		if not f._l.shot.is_empty():
			by.whole = f._l.shot[0].h.dmg
	ok(ail.call(a[0], "crack") > 7.0, "弱點狙擊十五級：破甲 %.1f 秒" % ail.call(a[0], "crack"))
	set_up.call("b-snipe", 15, 2)      # 覺醒：三支箭，一支暈、一支流血、一支跑不快
	a.assign(put.call([["wolf", 9.0]]))
	send("b-snipe")
	var flown := 0
	for k in 44:
		wait.call(a, 1)
		if f._l.shot.size() > flown:
			flown = f._l.shot.size()
			by.thirds = f._l.shot.map(func(o): return 1.0 * o.h.dmg / by.whole)
	ok(flown == 3 and ail.call(a[0], "crack") > 6.5 and ail.call(a[0], "bleed") > 6.0 and ail.call(a[0], "slow") > 4.0, "弱點狙擊覺醒：%d 支、%s" % [flown, w.ails.of.get(a[0], {})])
	ok(by.thirds.all(func(x): return near.call(x, 0.4, 0.0)), "弱點狙擊覺醒每一支是原本的 %s" % [by.thirds])

	# ---- 測距、趁隙 ----
	for lv in [0, 5]:
		for d in [4.0, 11.0, 17.0]:
			set_up.call("b-charge", 1, -1, {"b-yard": lv}, true)
			a.assign(put.call([["wolf", d + 0.45]]))
			send("b-charge")
			p.st = 40.0
			p.st_t = 9.0
			wait.call(a, 40)
			by[["yard", lv, d]] = lost.call(a[0])
			ok(near.call(p.st, 40.0 + (4.0 if lv == 5 and d > 15.0 else 0.0), 0.0), "測距 %d 級、%.0f 公尺：耐力 40 → %.1f" % [lv, d, p.st])
		if lv == 5:
			ok(range(3).all(func(i): return near.call(100.0 * by[["yard", 5, [4.0, 11.0, 17.0][i]]] / by[["yard", 0, [4.0, 11.0, 17.0][i]]], [100.0, 120.0, 130.0][i], 0.01)), "測距：%s" % by)
	for lv in [0, 5]:
		for back in [false, true]:
			set_up.call("b-charge", 1, -1, {"b-nerve": lv})
			a.assign(put.call([["wolf", 6.0, 0.0, back]]))
			var plain: float = p.draw_rate()
			send("b-charge")
			p.st = 40.0
			p.st_t = 9.0
			wait.call(a, 30)
			var on: bool = lv == 5 and back
			ok(near.call(p.st, 43.0 if on else 40.0, 0.0) and near.call(p.draw_rate() / plain, 2.0 if on else 1.0, 0.0), "趁隙 %d 級、背後 %s：耐力 %.1f、拉弓快 %.2f 倍" % [lv, back, p.st, p.draw_rate() / plain])
			p.cds.clear()
			a[0].yaw = p.yaw + PI      # 轉過來，下一箭就不是弱點了
			send("b-charge")
			ok(not p.buffs.has("quick"), "趁隙：下一箭用掉了還在")

	# ---- 捕獸夾 ----
	for q in [[1, -1, 1, 5.0], [5, -1, 1, 7.0], [10, -1, 1, 7.0], [15, -1, 1, 7.0], [15, 0, 3, 4.0], [15, 1, 1, 7.0]]:
		set_up.call("b-trap", q[0], q[1])
		a.assign(put.call([["wolf", 12.0], ["wolf", 12.0, 3.0], ["bat", 12.0, -3.0]]))
		send("b-trap")
		var when := 0
		for k in 50:
			wait.call(a, 1)
			if f._l.trap.is_empty():
				when = k
		ok(f._l.trap.size() == q[2] and (when > 24) == (q[1] == 1) and near.call(f._l.trap[0].h.r, 1.4 if q[1] == 1 else 0.7, 0.0), "捕獸夾 %s：%d 個、第 %d 格裝好" % [q, f._l.trap.size(), when])
		var row: Array = f._l.trap.map(func(o): return snappedf(o.p.distance_to(p.pos), 0.1))
		ok(q[1] != 0 or absf(row.max() - row.min() - 3.0) < 0.3, "連環：離 %s 公尺" % [row])
		var at: Vector2 = f._l.trap[-1].p
		a[2].pos = at
		wait.call(a, 3)
		ok(f._l.trap.size() == q[2], "捕獸夾 %s：會飛的也夾到了" % [q])
		a[2].pos += Vector2(0, 9)
		a[0].pos = at + Vector2(0.1, 0)
		a[1].pos = at + Vector2(-0.3, 0)
		r = wait.call(a, 2)
		by[["trap", q[0], q[1]]] = r[0][0] if not r[0].is_empty() else 0
		ok(f._l.trap.size() == q[2] - 1 and r[0].size() == 1 and r[1].is_empty() and absf(ail.call(a[0], "root") - q[3]) < 0.15 and absf(ail.call(a[0], "slow") - q[3]) < 0.15 and has.call(a[0], "bleed") == (q[0] >= 10), "捕獸夾 %s：%s、%s" % [q, r, w.ails.of.get(a[0], {})])
	ok(near.call(100.0 * by[["trap", 15, 0]] / by[["trap", 15, -1]], 60.0, 0.03) and near.call(100.0 * by[["trap", 15, 1]] / by[["trap", 15, -1]], 170.0, 0.03), "捕獸夾的變化：%s" % by)
	for q in [[10, 4], [15, 6]]:      # 最多放幾個
		set_up.call("b-trap", q[0])
		a.assign(put.call([["wolf", 13.0]]))
		for k in 8:
			p.cds.clear()
			p.st = 100.0
			send("b-trap")
			wait.call(a, -1)
			p.pos += Vector2(1.5, 0)
		ok(f._l.trap.size() == q[1], "捕獸夾 %d 級：放得下 %d 個" % [q[0], f._l.trap.size()])
	set_up.call("b-trap", 1)      # 頭目只會變慢
	a.assign(put.call([["bear", 9.0]]))
	send("b-trap")
	wait.call(a, -1)
	a[0].pos = f._l.trap[0].p
	wait.call(a, 2)
	ok(f._l.trap.is_empty() and not has.call(a[0], "root") and has.call(a[0], "slow"), "捕獸夾：頭目 %s" % w.ails.of.get(a[0], {}))
	var topple := []      # 大夾：頭目更容易失衡
	for alt in [-1, 1]:
		set_up.call("b-trap", 10, alt)
		a.assign(put.call([["bear", 9.0]]))
		send("b-trap")
		wait.call(a, -1)
		a[0].pos = f._l.trap[0].p
		a[0].poise = 0.0
		tick(1)
		topple.append(a[0].poise if a[0].state != "stagger" else 999.0)
	ok(topple[1] > topple[0] * 1.8, "大夾：頭目的失衡 %s" % [topple])

	# ---- 獵網 ----
	for q in [[1, -1, 3.5, 4.0], [5, -1, 5.0, 4.0], [10, -1, 5.0, 5.5], [15, -1, 5.0, 5.5], [15, 0, 5.0, 2.8]]:
		set_up.call("b-net", q[0], q[1])
		a.assign(put.call([["wolf", 8.0], ["wolf", 8.0, q[2] + 0.2], ["wolf", 8.0, -q[2] - 0.8], ["boar", 9.5]]))
		send("b-net")
		while lost.call(a[0]) == 0.0 and p.t < 3.0 and p.art != "":
			wait.call(a, 1)
		var held: Array = a.map(func(e): return ail.call(e, "root"))
		ok(absf(held[0] - q[3]) < 0.1 and absf(held[1] - q[3]) < 0.1 and held[2] == 0.0 and absf(held[3] - 1.5) < 0.1, "獵網 %s：定住 %s 秒" % [q, held])
		ok(has.call(a[0], "bleed") == (q[0] == 15) and b.caught.size() == 3 and f._l.field.any(func(o): return o.h.has("oil")) == (q[1] == 0), "獵網 %s：%s、網住 %d 隻" % [q, w.ails.of.get(a[0], {}), b.caught.size()])
		wait.call(a, 50)
		ok(not has.call(a[3], "root") and has.call(a[0], "root") and not b.caught.any(func(o): return o.e == a[3]), "獵網 %s：大型的掙扎 1.6 秒之後還困著" % [q])
		if q[1] == 0:      # 油網：碰到火就燒
			var had: float = lost.call(a[0])
			w.ails.afflict(a[0], {"burn": 2.0, "dot": 1.0}, Vector2.ZERO)
			wait.call(a, 40)
			ok(lost.call(a[0]) > had + 40.0, "油網：點著之後少了 %.0f" % (lost.call(a[0]) - had))
	set_up.call("b-net", 1)      # 頭目只會變慢；落在地上也會張開
	a.assign(put.call([["bear", 8.0]]))
	shoot.call("b-net", a, 24)
	ok(not has.call(a[0], "root") and has.call(a[0], "slow"), "獵網：頭目 %s" % w.ails.of.get(a[0], {}))
	set_up.call("b-net", 1)
	a.assign(put.call([["wolf", 8.0]]))
	send("b-net")
	while f._l.shot.is_empty() and p.art != "":
		wait.call(a, 1)
	f._l.shot[0].p = Vector3(a[0].pos.x + 2.5, a[0].y + 0.5, a[0].pos.y)
	f._l.shot[0].v = Vector3(0, -20, 0)
	wait.call(a, 4)
	ok(has.call(a[0], "root"), "獵網：落在旁邊的地上沒有張開")
	set_up.call("b-net", 10, 1)      # 撒網：不用箭，馬上罩住四周
	a.assign(put.call([["wolf", 4.6], ["wolf", -4.6], ["wolf", 7.0]]))
	ok(p.spec("b-net").need == "" and Arts.art("bow", "b-net").need == "arrow", "撒網：還是要箭")
	r = shoot.call("b-net", a, 9)
	ok(r[0].size() == 1 and r[1].size() == 1 and has.call(a[1], "root") and not has.call(a[2], "root") and f._l.shot.is_empty(), "撒網：%s" % [r])

	# ---- 火藥箭 ----
	for q in [[1, -1, 3.0], [5, -1, 4.0], [10, -1, 4.0], [15, 0, 4.0], [10, 1, 1.8], [15, 1, 1.8]]:
		set_up.call("b-fire", q[0], q[1])
		a.assign(put.call([["wolf", 8.0], ["wolf", 8.0, q[2] + 0.2], ["wolf", 8.0, -q[2] - 1.0]]))
		send("b-fire")
		var cd: float = p.cds["b-fire"][1]
		var burst := 0
		for k in 90:
			wait.call(a, 1)
			if lost.call(a[1]) == 0.0:
				burst = k
			elif burst > 0 and not by.has(["fire"] + q):
				by[["fire"] + q] = lost.call(a[1])
				ok(has.call(a[1], "burn"), "火藥箭 %s 沒有燒起來" % [q])
		ok(lost.call(a[1]) > 0.0 and lost.call(a[2]) == 0.0 and (burst > 60) == (q[1] == 0) and near.call(cd, 5.6 if q[1] == 1 else 8.0, 0.0), "火藥箭 %s：%s、第 %d 格炸、冷卻 %.1f" % [q, a.map(func(e): return lost.call(e)), burst, cd])
	for q in [[5, 0], [10, 1]]:      # 十級留一片火
		set_up.call("b-fire", q[0])
		a.assign(put.call([["wolf", 8.0]]))
		shoot.call("b-fire", a, 20)
		ok(f._l.field.size() == q[1] and (q[1] == 0 or near.call(f._l.field[0].h.T, 4.0, 0.0)), "火藥箭 %d 級：%d 片火" % [q[0], f._l.field.size()])
	for q in [[1, -1, true], [15, 1, false]]:      # 會把敵人推開；輕藥不會
		set_up.call("b-fire", q[0], q[1])
		a.assign(put.call([["wolf", 6.0], ["wolf", 6.0, 1.4]]))
		var gap: float = a[1].pos.distance_to(a[0].pos)
		shoot.call("b-fire", a, 30, true)
		ok((a[1].pos.distance_to(a[0].pos) > gap + 0.45) == q[2] or not q[2] and lost.call(a[1]) > 0.0, "火藥箭 %s：推開了 %.1f 公尺" % [q, a[1].pos.distance_to(a[0].pos) - gap])
	# 引爆自己的夾子：一個引一個；十五級的威力多五成；輕藥範圍外的不炸
	var jaw := func(at: Vector2) -> void:
		var h: Dictionary = {"what": "jaw", "r": 0.7, "dmg": 74.0, "root": 5.0, "slow": 5.0, "heavy": true, "T": 40.0}
		f.trap(p, p.ctx if p.ctx.has("tags") else p.moonlight(["trap"]), at, p.facing(), h)
	for q in [[10, -1, 1.0], [15, -1, 1.5]]:
		set_up.call("b-fire", q[0], q[1])
		a.assign(put.call([["wolf", 6.0], ["wolf", 6.0, 6.8]]))
		send("b-fire")
		jaw.call(a[0].pos + Vector2(-p.facing().y, p.facing().x) * 3.0)
		jaw.call(a[0].pos + Vector2(-p.facing().y, p.facing().x) * 4.9)
		jaw.call(a[0].pos - Vector2(-p.facing().y, p.facing().x) * 9.0)
		var k := 0
		while lost.call(a[1]) == 0.0 and k < 60:
			wait.call(a, 1)
			k += 1
		by[["rig", q[0]]] = lost.call(a[1])
		wait.call(a, 10)
		ok(f._l.trap.size() == 1 and lost.call(a[1]) > 0.0, "火藥箭 %s：剩 %d 個夾子、旁邊的少了 %.0f" % [q, f._l.trap.size(), lost.call(a[1])])
	ok(near.call(ratio.call(by[["rig", 15]], by[["rig", 10]], 15, 10), 150.0, 0.04), "火藥箭引爆：%s" % [[by[["rig", 10]], by[["rig", 15]]]])

	# ---- 引線 ----
	for q in [[1, 12.0], [5, 18.0]]:      # 線最長幾公尺
		set_up.call("b-cord", q[0], -1, {}, true)
		a.assign(put.call([["wolf", 30.0]]))
		send("b-cord")
		wait.call(a, -1)
		ok(p.buffs.has("strung") and b.pegs.size() == 1 and p.blocked("b-cord") == "", "引線：%s" % p.buffs)
		p.pos += Vector2(22, 0)
		send("b-cord")
		wait.call(a, -1)
		ok(b.cords.size() == 1 and b.pegs.is_empty() and not p.buffs.has("strung") and near.call(b.cords[0].a.distance_to(b.cords[0].b), q[1], 0.0) and p.cds.has("b-cord"), "引線 %d 級：%s" % [q[0], b.cords.map(func(o): return o.a.distance_to(o.b))])
	# 拉一條 8 公尺的線，回傳中間點
	var lay := func(lv: int, alt: int = -1) -> Vector2:
		set_up.call("b-cord", lv, alt, {}, true)
		a.assign(put.call([["wolf", 26.0], ["wolf", 28.0], ["wolf", 30.0], ["wolf", 32.0]]))
		send("b-cord")
		wait.call(a, -1)
		p.pos += Vector2(8, 0)
		send("b-cord")
		wait.call(a, -1)
		p.pos += Vector2(9, 0)
		return b.cords[0].a.lerp(b.cords[0].b, 0.5)
	for q in [[1, -1, 1, 1.2], [10, -1, 1, 1.5], [15, -1, 3, 1.5], [15, 0, 1, 0.0], [15, 1, 3, 0.0]]:
		var mid: Vector2 = lay.call(q[0], q[1])
		jaw.call(mid + Vector2(1.0, 4.5))
		jaw.call(mid + Vector2(-1.0, -7.0))
		var tripped := 0
		for i in 4:
			a[i].pos = mid + Vector2(2.0, 0.0)
			opt.calm = i > 0 or q[1] != -1
			wait.call([a[i]], 2, i == 0 and q[1] == 1)
			tripped += int(lost.call(a[i]) > 0.0)
			if not opt.calm:
				by.lie = lying.call(a[0])
				opt.calm = true
				ok(absf(by.lie - q[3]) < 0.4, "引線 %s：倒了 %.1f 秒" % [q, by.lie])
			if i == 0 and q[1] == 1:
				wait.call([a[0]], 24, true)
				ok(a[0].pos.distance_to(mid) < 0.6 and absf(ail.call(a[0], "root") - 3.0) < 0.5 and f._l.trap.size() == 2, "活結：離中間 %.1f 公尺、定住 %.1f 秒" % [a[0].pos.distance_to(mid), ail.call(a[0], "root")])
			a[i].pos = mid + Vector2(14.0 + i, 0.0)
		wait.call(a, 30)
		ok(tripped == q[2] and f._l.trap.size() == (2 if q[1] == 1 else 1) and b.cords.is_empty(), "引線 %s：絆了 %d 隻、剩 %d 個夾子" % [q, tripped, f._l.trap.size()])
	# 火索：沒有夾子也整條炸開；自己站在旁邊會燙到
	for stand in [0.8, 4.0]:
		var mid: Vector2 = lay.call(10, 0)
		p.pos = mid + Vector2(-2.0, stand)
		p.y = Forest.height(p.pos.x, p.pos.y)
		a[0].pos = mid + Vector2(3.0, 0)
		a[1].pos = mid + Vector2(-3.0, 1.6)
		a[2].pos = mid + Vector2(0, -4.0)
		p.hp = p.profile.max_hp()
		w.sandbox.god = false
		p.inv = 0.0
		wait.call(a, 4)
		w.sandbox.god = true
		ok(lost.call(a[1]) > 60.0 and lost.call(a[2]) == 0.0 and (p.hp < p.profile.max_hp()) == (stand < 1.0), "火索：站在 %.1f 公尺外剩 %.0f 生命、%s" % [stand, p.hp, a.map(func(e): return lost.call(e))])
	set_up.call("b-cord", 1, -1, {}, true)      # 最多兩條；十秒內沒拉好就要重打
	a.assign(put.call([["wolf", 40.0]]))
	for i in 6:
		p.cds.clear()
		p.st = 100.0
		send("b-cord")
		wait.call(a, -1)
		p.pos += Vector2(3, 0)
	ok(b.cords.size() == Bows.CORDS and Bows.CORDS == 2, "引線：同時 %d 條" % b.cords.size())
	p.cds.clear()
	send("b-cord")
	wait.call(a, 312)
	ok(not p.buffs.has("strung") and b.pegs.is_empty() and b.cords.size() == 2, "引線：過了十秒還能拉（%s）" % p.buffs)

	# ---- 狩獵時刻 ----
	for q in [[1, -1, 12.0, 24], [5, -1, 12.0, 36], [10, -1, 18.0, 36], [15, -1, 18.0, 36], [15, 2, 18.0, 36]]:
		seed(7)
		set_up.call("b-hour", q[0], q[1], {}, true)
		a.assign(put.call([["wolf", 6.0], ["wolf", 20.0]]))
		jaw.call(p.pos + p.facing() * 11.0)
		jaw.call(p.pos + p.facing() * 13.0)
		a[1].pos = p.pos + p.facing() * 11.0
		wait.call(a, 2)
		ok(f._l.trap.size() == 1 and b.spent.size() == 1, "狩獵時刻：夾子沒有被用掉（%d、%d）" % [f._l.trap.size(), b.spent.size()])
		a[1].pos = p.pos + p.facing() * 20.0
		w.ails.clear()
		send("b-hour")
		var falls := 0
		for k in 110:
			if k == 12:
				by.traps = f._l.trap.map(func(o): return [o.h.r, o.h.dmg])
				by.hunt = p.buffs.get("hunt", 0.0)
				by.slow = ail.call(a[1], "slow")
				by.gone = b.spent.size()
			wait.call(a, 1)
			for o in f._l.fall:
				if not o.show and not o.has("seen"):
					o.seen = true
					falls += 1
		var big: bool = q[1] == 2
		ok(by.traps.size() == 2 and by.gone == 0 and by.traps.all(func(x): return near.call(x[0], 1.4 if big else 0.7, 0.0) and near.call(x[1], 111.0 if big else 74.0, 0.0)), "狩獵時刻 %s：夾子 %s" % [q, by.traps])
		ok(absf(by.hunt - q[2]) < 0.3 and falls == q[3] and (by.slow > 3.0) == (q[0] == 15) and lost.call(a[0]) > 100.0, "狩獵時刻 %s：%.1f 秒、%d 支、慢 %.1f、少了 %.0f" % [q, by.hunt, falls, by.slow, lost.call(a[0])])
	set_up.call("b-hour", 1)      # 嘯聲把附近的敵人都引過來
	a.assign(put.call([["wolf", 14.0]]))
	a[0].state = "roam"
	a[0].target = null
	send("b-hour")
	tick(20)
	ok(a[0].state != "roam", "狩獵時刻：附近的敵人沒有被引過來（%s）" % a[0].state)
	for on in [false, true]:      # 普通的箭也會貫穿
		set_up.call("b-hour", 1, -1, {}, true)
		a.assign(put.call([["wolf", 5.0], ["wolf", 7.0], ["wolf", 9.0], ["wolf", 11.0]]))
		if on:
			p.buffs.hunt = 9.0
		p.input.attack = true
		wait.call(a, 34)
		p.input.attack = false
		r = wait.call(a, 20)
		ok(r.filter(func(l): return l.size() > 0).size() == (3 if on else 1), "狩獵時刻 %s：普通的箭穿過 %s" % [on, r])

	# ---- 滑射 ----
	for q in [[1, -1, 3, 5.0], [5, -1, 3, 7.0], [10, -1, 4, 7.0], [15, -1, 4, 7.0], [15, 0, 3, 7.0], [15, 1, 4, 4.0]]:
		set_up.call("b-slide", q[0], q[1])
		a.assign(put.call([["wolf", 13.0]]))
		p.input.move = Vector2(1, 0)
		tick(1)
		home0 = p.pos
		send("b-slide")
		p.input.move = Vector2(0, 1)      # 方向定了就不能改
		var many := 0
		var safe := 0
		for k in 24:
			wait.call(a, 1)
			safe += int(p.inv > 0.0 and p.art != "")
			for o in f._l.shot:
				if not o.has("seen"):
					o.seen = true
					many += 1
			if p.art == "":
				p.input.move = Vector2.ZERO
		p.input.move = Vector2.ZERO
		ok(many == q[2] and absf(p.pos.distance_to(home0) - q[3]) < 0.9 and (safe > 14) == (q[0] == 15), "滑射 %s：%d 支、滑了 %.1f 公尺、無敵 %d 格" % [q, many, p.pos.distance_to(home0), safe])
		if q[1] == 1:
			ok((p.pos - home0).dot(p.facing()) < -3.0 and p.facing().dot((a[0].pos - p.pos).normalized()) > 0.9, "倒滑：往後 %.1f 公尺" % (p.pos - home0).dot(p.facing()))
	for alt in [-1, 0]:      # 絆腳：滑過去鏟倒
		opt.calm = false
		set_up.call("b-slide", 10, alt)
		a.assign(put.call([["wolf", 3.0]]))
		p.input.move = Vector2(0, 1)
		send("b-slide")
		var fell := false
		for k in 20:
			wait.call(a, 1)
			fell = fell or a[0].stun_state()
		p.input.move = Vector2.ZERO
		ok(fell == (alt == 0), "滑射 %d：鏟倒 %s" % [alt, fell])
		opt.calm = true
	# 走動中射的箭輕兩成（連珠箭輕三成）；馳射補回來，滿級反而更痛
	for id in ["b-three", "b-rain"]:
		for lv in [0, 3, 5]:
			for go_ in [false, true]:
				set_up.call(id, 1, -1, {"b-gallop": lv})
				p.on_ground = true
				p.vnow = Vector2(3, 0) if go_ else Vector2.ZERO
				by[["amble", id, lv, go_]] = b.aimed(p, {"dmg": 100.0, "amble": 0.8 if id == "b-three" else 0.7}).dmg
			var left := 0.8 if id == "b-three" else 0.7
			var want: float = 100.0 * lerpf(left, 1.0, lv / 5.0) * (1.1 if lv == 5 else 1.0)
			ok(near.call(by[["amble", id, lv, true]], want, 0.0) and near.call(by[["amble", id, lv, false]], 100.0, 0.0), "馳射 %s %d 級：走動中 %.1f，應該是 %.1f" % [id, lv, by[["amble", id, lv, true]], want])
	for id in Arts.W.bow.arts:      # 說明寫了「比站著射輕兩成」的，每一支箭都有
		var said: bool = "輕兩成" in Arts.node("bow", id).say and id in ["b-three", "b-slide", "b-hoof"] or id == "b-rain"
		for d in Arts.art("bow", id).seq:
			for v in d.get("ev", []) + ([[0.0, d.tick[1], d.tick[2]]] if d.has("tick") else []):
				ok(v[1] != "fire" or (v[2].has("amble")) == said or v[2].get("heavy", false), "%s：走動中變輕的欄位不對" % id)

	# ---- 踏射 ----
	for q in [[1, -1, 3], [5, -1, 3], [10, -1, 5], [15, -1, 5], [15, 0, 4], [15, 1, 3]]:
		set_up.call("b-hoof", q[0], q[1])
		opt.calm = false
		a.assign(put.call([["boar", 2.6]]))
		home0 = p.pos
		send("b-hoof")
		var many := 0
		var safe := 0
		var dizzy := 0.0
		var kicked := 0.0
		for k in 40:
			var was0: float = lost.call(a[0])
			wait.call(a, 1)
			if kicked == 0.0 and lost.call(a[0]) > was0:
				kicked = lost.call(a[0]) - was0
				dizzy = 1.0 if a[0].stun_state() else 0.0
			many += int(lost.call(a[0]) > was0)      # 第一下是踩的，後面一箭一箭打中
			safe += int(p.inv > 0.0 and p._i == 1)
			if p.art == "":
				break
		var ahead: float = (p.pos - a[0].pos).dot((a[0].pos - home0).normalized())
		by[["hoof"] + q] = [many - 1, ahead, safe, dizzy]
		ok(kicked > 0.0 and many - 1 == q[2] and (dizzy > 0.0) == (q[0] >= 5) and (safe > 18) == (q[0] == 15), "踏射 %s：%s" % [q, by[["hoof"] + q]])
		ok((ahead < -4.0 and ahead > -8.5) == (q[1] == 0) and (q[1] == 0 or ahead > 1.0), "踏射 %s：落在牠 %.1f 公尺外" % [q, ahead])
		opt.calm = true
	set_up.call("b-hoof", 1)      # 太遠就踩空
	a.assign(put.call([["wolf", 6.0]]))
	r = shoot.call("b-hoof", a, 30)
	ok(r[0].is_empty() and f._l.shot.is_empty(), "踏射：六公尺外也踩得到（%s）" % [r])
	set_up.call("b-hoof", 10, 1)      # 連踏：一共三次
	a.assign(put.call([["boar", 2.6]]))
	var steps := 0
	for i in 4:
		p.press("b-hoof")
		tick(1)
		if p.art != "":
			steps += 1
		for k in 60:
			wait.call(a, 1)
			if p.art == "":
				break
		a[0].pos = p.pos + p.facing() * 2.2
		p.input.cam_yaw = p.yaw
	ok(steps == 3 and p.cds.has("b-hoof"), "連踏：踩了 %d 次" % steps)

	# ---- 束縛箭 ----
	for q in [[1, -1], [5, -1], [10, -1], [15, -1], [15, 0], [15, 1]]:
		set_up.call("b-bind", q[0], q[1])
		a.assign(put.call([["wolf", 9.0], ["wolf", 9.0, 2.9], ["wolf", 9.0, -6.0]]))
		send("b-bind")
		var most: Array = [0.0, 0.0, 0.0]
		for k in 40:
			wait.call(a, 1, q[1] == 1)
			for i in 3:
				most[i] = maxf(most[i], ail.call(a[i], "root"))
				if i == 0 and k == 20:
					by.slow = ail.call(a[0], "slow")
		if q[1] == 1:
			ok(absf(a[0].pos.distance_to(p.pos) - 4.0) < 0.8 and absf(most[0] - 1.0) < 0.1 and not has.call(a[1], "root"), "拖索：拖到 %.1f 公尺外、釘住 %s" % [a[0].pos.distance_to(p.pos), most])
			ok(ail.call(a[0], "slow") > 7.0, "拖索：沒有變慢（%.1f）" % ail.call(a[0], "slow"))
		else:
			ok(absf(most[0] - (2.0 if q[1] == 0 else 3.5)) < 0.1 and (most[1] > 1.5) == (q[0] >= 10) and most[2] == 0.0, "束縛箭 %s：定住 %s" % [q, most])
			ok(absf(by.slow - ((8.0 if q[0] >= 5 else 5.0) - 0.3)) < 0.45 and has.call(a[0], "crack") == (q[0] == 15), "束縛箭 %s：慢 %.1f、%s" % [q, by.slow, w.ails.of.get(a[0], {})])
	set_up.call("b-bind", 10, 1)      # 頭目釘不住、也拖不動
	a.assign(put.call([["bear", 9.0]]))
	shoot.call("b-bind", a, 40, true)
	ok(a[0].pos.distance_to(p.pos) > 8.5 and not has.call(a[0], "root") and has.call(a[0], "slow"), "束縛箭：頭目被拖到 %.1f 公尺、%s" % [a[0].pos.distance_to(p.pos), w.ails.of.get(a[0], {})])

	# ---- 回馬箭 ----
	for q in [[1, -1, 0.0, 1.0], [1, -1, 1.5, 2.0], [1, -1, 3.0, 3.0], [5, -1, 2.0, 3.0], [15, 0, 2.0, 2.0], [15, 0, 0.0, 1.0]]:
		set_up.call("b-parth", q[0], q[1])
		a.assign(put.call([["wolf", 11.0]]))
		p._ran = q[2]
		p._rested = 0.0
		send("b-parth")
		wait.call(a, 24)
		var pw: float = lost.call(a[0]) / (50.0 * Arts.power(q[0]) * p._attr(Arts.art("bow", "b-parth").tag) * (1.0 + p.ctx.crit / 200.0))
		ok(absf(pw - q[3]) < 0.08, "回馬箭 %s：%.2f 倍" % [q, pw])
	for alt in [-1, 0]:      # 連馳：射完不歸零
		set_up.call("b-parth", 10, alt)
		a.assign(put.call([["wolf", 11.0]]))
		p._ran = 5.0
		p._rested = 0.0
		send("b-parth")
		ok((p._ran > 4.0) == (alt == 0), "回馬箭 %d：射完剩 %.1f 秒" % [alt, p._ran])
	set_up.call("b-parth", 1, -1, {}, true)      # 真的跑：跑三秒才滿，停下來就歸零
	a.assign(put.call([["wolf", 40.0]]))
	p.input.move = Vector2(0, 1)
	wait.call(a, 80)
	ok(p._ran > 2.2 and p._ran < 2.8, "跑了 2.7 秒，記成 %.1f 秒" % p._ran)
	p.input.move = Vector2.ZERO
	wait.call(a, 16)
	ok(p._ran == 0.0, "停下來還留著 %.1f 秒" % p._ran)
	for q in [[1, 1, 0.0], [10, 1, 1.5], [15, 3, 1.5]]:      # 十級跑得久就暈；十五級穿三隻
		set_up.call("b-parth", q[0], -1, {}, true)
		a.assign(put.call([["wolf", 5.0], ["wolf", 7.0], ["wolf", 9.0], ["wolf", 11.0]]))
		p._ran = 5.0
		p._rested = 0.0
		opt.calm = false
		send("b-parth")
		var dizzy := 0.0
		for k in 30:
			wait.call(a, 1)
			if dizzy == 0.0 and lost.call(a[0]) > 0.0:
				dizzy = 1.0
		r = a.map(func(e): return lost.call(e))
		opt.calm = true
		ok(r.filter(func(v): return v > 0.0).size() == q[1] and a[0].stun_state() == (q[2] > 0.0), "回馬箭 %s：穿過 %s、暈著 %s" % [q, r, a[0].stun_state()])
	for q in [[0.0, 1], [2.0, 5]]:      # 散馳：跑得愈久射得愈多支
		set_up.call("b-parth", 10, 1)
		a.assign(put.call([["wolf", 13.0]]))
		p._ran = q[0]
		p._rested = 0.0
		send("b-parth")
		var n: Array = volley.call(20, a)
		ok(n[0] == q[1], "散馳：跑 %.0f 秒射了 %d 支" % [q[0], n[0]])

	# ---- 連珠箭 ----
	for q in [[1, -1, 15, 2.0], [10, -1, 22, 3.0], [15, -1, 22, 3.0]]:
		set_up.call("b-rain", q[0], q[1])
		a.assign(put.call([["wolf", 13.0]]))
		send("b-rain")
		var n: Array = volley.call(110, a)
		ok(absf(n[0] - q[2]) <= 1 and absf(n[1] / 30.0 - q[3]) < 0.25 and lost.call(a[0]) > 0.0, "連珠箭 %s：%s 支" % [q, n])
	for lv in [1, 5]:      # 可以邊走邊射，五級走得更快
		set_up.call("b-rain", lv)
		a.assign(put.call([["wolf", 13.0]]))
		send("b-rain")
		home0 = p.pos
		p.input.move = Vector2(1, 0)
		wait.call(a, 40)
		p.input.move = Vector2.ZERO
		by[["walk", lv]] = p.pos.distance_to(home0)
	ok(by[["walk", 1]] > 2.0 and by[["walk", 5]] > by[["walk", 1]] * 1.3, "連珠箭走了 %.1f、%.1f 公尺" % [by[["walk", 1]], by[["walk", 5]]])
	for lv in [10, 15]:      # 十五級每一箭都慢一秒半
		set_up.call("b-rain", lv)
		a.assign(put.call([["wolf", 6.0]]))
		send("b-rain")
		wait.call(a, 30)
		ok(has.call(a[0], "slow") == (lv == 15), "連珠箭 %d 級：慢 %s" % [lv, ail.call(a[0], "slow")])
	set_up.call("b-rain", 15, 2)      # 覺醒：跳上半空，四面八方；落地補最重的一箭；不能走
	a.assign(put.call([["wolf", 4.0], ["wolf", -4.0], ["wolf", 0.0, 4.5], ["wolf", 13.0]]))
	seed(3)      # 緊貼在出手前：前面的擺設抽了幾次亂數都不影響這四十支箭怎麼分
	send("b-rain")
	home0 = p.pos
	p.input.move = Vector2(1, 0)
	var high := 0.0
	r = a.map(func(_e): return [])
	for k in 150:
		var s: Array = wait.call(a, 1)
		high = maxf(high, p.y - Forest.height(p.pos.x, p.pos.y))
		if p.art == "":
			p.input.move = Vector2.ZERO
		for i in a.size():
			r[i].append_array(s[i])
	p.input.move = Vector2.ZERO
	ok(high > 1.8 and range(3).all(func(i): return r[i].size() >= 3) and r[3].size() <= 1 and p.pos.distance_to(home0) < 1.5, "連珠箭覺醒：飛 %.1f 公尺高、走了 %.1f、%s" % [high, p.pos.distance_to(home0), r])
	ok(r.map(func(l): return l.max() if not l.is_empty() else 0).max() > 250, "連珠箭覺醒：最後一箭 %s" % [r])

	# ---- 困獸 ----
	for lv in [0, 5]:
		for how in ["trap", "net", ""]:
			set_up.call("b-charge", 1, -1, {"b-caught": lv})
			a.assign(put.call([["wolf", 6.0]]))
			p.ctx = p.moonlight(["trap"])
			if how == "trap":
				jaw.call(a[0].pos)
			elif how == "net":
				b.unfurl(p, p.ctx, a[0].pos, {"dmg": 0.0, "net": 2.0, "root": 4.0})
			wait.call(a, 6)
			var hits := []
			for i in 2:
				p.cds.clear()
				p.st = 100.0
				var h0: float = lost.call(a[0])
				send("b-charge")
				wait.call(a, 40)
				hits.append(lost.call(a[0]) - h0)
			by[["caught", lv, how]] = hits
			ok(near.call(100.0 * hits[0] / hits[1], (150.0 + 40.0) / (1.0 + p.ctx.crit / 200.0) if lv == 5 and how != "" else 100.0, 0.03), "困獸 %d 級、%s：第一箭 %s" % [lv, how, hits])

	# ---- 別人（連線）放的，在自己這邊不算傷害 ----
	for id in Arts.W.bow.arts:
		for alt in [-1, 0, 1, 2]:
			if alt in [0, 1] and not Arts.art("bow", id).has("split") or alt == 2 and not Arts.art("bow", id).has("wake"):
				continue
			set_up.call(id, 15 if Arts.node("bow", id).top == 15 else 10, alt)
			a.assign(put.call([["wolf", 4.0]]))
			stick.call(a[0], 3)
			p.dir = p.facing()
			p.ctx = p.moonlight(Arts.art("bow", id).tag).merged({"turn": 0, "id": id}, true)
			p.remote = true
			for d in Arts.art("bow", id).seq:
				p.cur = p.res(d)
				for v in d.get("ev", []) + ([[0.0, d.tick[1], d.tick[2]]] if d.has("tick") else []):
					if not ArtEvents.SELF_ONLY.has(v[1]) and (v.size() < 4 or p._met(v[3])):
						ArtEvents.run(p, v[1], v[2] if v.size() > 2 else {})
			for k in 90:
				a[0].pos = p.pos + p.facing() * (1.4 + 2.5 * int(k > 20))
				f.step(1.0 / 30.0)
			p.remote = false
			ok(lost.call(a[0]) == 0.0 and w.ails.of.get(a[0], {}).keys().filter(func(k): return k in ["root", "crack", "blind", "slow", "bleed", "burn"]).is_empty() and p.hp == p.profile.max_hp(), "別人的 %s %d 在自己這邊也算（%.0f、%s）" % [id, alt, lost.call(a[0]), w.ails.of.get(a[0], {})])
			p.set_state("idle")
	# ---- 換場：地上、敵人身上的東西都要收乾淨 ----
	set_up.call("b-trap", 1)
	a.assign(put.call([["wolf", 4.0]]))
	stick.call(a[0], 3)
	b.settle(p, "focus", 2.0)
	b.sear(p, p.ctx, Vector3.ZERO, Vector2.DOWN, {"d": 5.0, "gap": 0.4, "T": 2.0, "w": 1.0, "dmg": 0.0})
	b.peg(p, {"T": 9.0, "len": 9.0})
	b.string(p, p.ctx, {"T": 9.0, "uses": 1, "range": 0.0, "dmg": 0.0})
	b.peg(p, {"T": 9.0, "len": 9.0})
	b.unfurl(p, p.moonlight(["trap"]), a[0].pos, {"dmg": 0.0, "net": 2.0, "root": 4.0})
	b.spent.append({"by": p})
	b.later.append({"t": -9.0, "e": a[0]})
	var all := [b.quills, b.caught, b.spent, b.pegs, b.cords, b.sears, b.camps, b.later]
	ok(all.all(func(l): return not l.is_empty()), "換場之前該有的東西沒有放好：%s" % [all.map(func(l): return l.size())])
	f.clear()
	all = [b.quills, b.caught, b.spent, b.pegs, b.cords, b.sears, b.camps, b.later]
	ok(all.all(func(l): return l.is_empty()), "換場之後還留著弓的東西：%s" % [all.map(func(l): return l.size())])

	# ---- 舊存檔：獵人、巡林者留著，元素弓手（附魔弓手）請玩家重選 ----
	for q in [[0, 0], [1, 1], [2, -1]]:
		var pf := PlayerProfile.hero()
		pf.from_dict(JSON.parse_string(JSON.stringify({"level": 40, "coin": 0, "bag": {"bow": 1}, "growth": {"main": "bow", "data": {"bow": {"lv": 60, "xp": 3, "job": q[0], "got": {"b-charge": 5, "b-tri": 5, "b-flame": 4}, "slots": ["b-charge", "b-tri", "b-flame", ""], "core": "b-tri", "off": ""}}}})))
		var g := pf.growth
		var o: Dictionary = g.data["bow"]
		ok(g.lv("bow") == 60 and o.job == q[1] and not o.got.has("b-tri") and o.core != "b-tri" and not o.slots.has("b-flame"), "舊弓存檔（職業 %d）：%s" % [q[0], o])
	w.sandbox.even = false

func _case_half() -> void:
	var p = main.player
	var w = main.world
	var f: ArtFx = w.fxs
	w.sandbox.god = true
	# 敵人擺在 [正面往右幾度, 幾公尺]，放一次，回傳每隻第幾格第一次被打、總共被打幾次、少多少血
	var run := func(lv: int, on: Dictionary, alt: int, at: Array) -> Array:
		only("m-half", lv, on, alt)
		f.clear()
		foe("boar", 30.0).root().queue_free()
		w.enemies.clear()
		var from: Vector2 = p.pos
		var face: Vector2 = p.dir
		var l := []
		for q in at:
			var e = w.add_enemy(w.make_enemy("boar", from + face.rotated(deg_to_rad(q[0])) * q[1], 0))
			e.max_hp = 99999.0
			e.hp = 99999.0
			l.append({"e": e, "at": e.pos, "last": e.hp, "first": -1, "n": 0, "sum": 0.0, "each": []})
		cast("m-half")
		var held := false
		for k in 100:
			for o in l:
				o.e.push = Vector2.ZERO      # 釘在原地，只看範圍
				o.e.pos = o.at
				o.e.yaw = atan2(-face.x, -face.y)
			p.dir = face      # 只看範圍，不讓他轉去瞄準最近的那一隻
			p.ctx["crit"] = 0.0      # 不看運氣
			tick()
			ok(f._l.wave.is_empty(), "弦月第 %d 級放出會飛的劍氣" % lv)
			for o in l:
				if o.e.hp < o.last:
					o.n += 1
					o.each.append(o.last - o.e.hp)
					o.sum += o.last - o.e.hp
					o.first = k if o.first < 0 else o.first
					o.last = o.e.hp
			held = held or w._hold > 0.0
			ok(w._hold <= 0.0 or f.reaps.l.all(func(o): return o.u <= 0.0 or o.u >= 1.0), "弦月第 %d 級刀還在掃，畫面就頓住了" % lv)
			ok(not held or l.any(func(o): return o.n > 0), "弦月第 %d 級還沒打到人畫面就先頓住" % lv)
		if not at.any(func(q): return q[1] < 1.5):      # 貼身的敵人釘在原地會把人擠開，那不算招式自己在動
			ok(p.pos.distance_to(from) < 0.1, "弦月（第 %d 級、敵人在 %s）是原地的招式，卻移動了 %.2f 公尺" % [lv, at, p.pos.distance_to(from)])
		return l
	var cut := func(l: Array) -> Array: return l.map(func(o): return o.n)
	# 前方一百八十度整片都打得到，貼身的也打得到；背後遠的、太遠的打不到；從左邊開始一個接一個
	var l1: Array = run.call(1, {}, -1, [[80, 5.0], [40, 5.5], [0, 5.5], [-40, 5.5], [-80, 5.0], [0, 1.4], [180, 4.6], [0, 8.6]])
	ok(cut.call(l1) == [2, 2, 2, 2, 2, 2, 0, 0], "弦月第 1 級該斬一下、光刃再炸一下，實際各打中 %s" % [cut.call(l1)])
	ok(l1[4].first < l1[2].first and l1[2].first < l1[0].first, "弦月沒有從左掃到右：%s" % [l1.map(func(o): return o.first)])
	ok(l1.slice(0, 5).all(func(o): return o.each[0] > o.each[1] * 1.5), "弦月該是斬的那一下比光刃痛：%s" % [l1.map(func(o): return o.each)])
	# 只斬眼前，貼在背後的打不到；整刀要在六格（0.2 秒）以內從頭掃到尾，中途不能頓
	ok(l1[0].first - l1[4].first <= 6, "弦月從左掃到右花了 %d 格，太慢" % (l1[0].first - l1[4].first))
	var rear: Array = run.call(1, {}, -1, [[180, 1.6], [150, 1.6], [-150, 1.6], [0, 5.5]])
	ok(cut.call(rear) == [0, 0, 0, 2], "弦月不該打到背後：%s" % [cut.call(rear)])
	ok(cut.call(run.call(5, {}, -1, [[0, 8.2], [180, 5.2]])) == [2, 0] and cut.call(run.call(1, {}, -1, [[0, 8.2]])) == [0], "弦月第 5 級的範圍沒有變大")
	var l3: Array = run.call(10, {}, -1, [[60, 4.0], [-60, 4.0], [180, 5.2]])
	ok(cut.call(l3) == [4, 4, 0] and l3[1].first < l3[0].first, "弦月第 10 級該反方向再斬一次、再炸一次：%s" % [cut.call(l3)])
	var l4: Array = run.call(15, {}, -1, [[60, 4.0], [-60, 4.0], [180, 5.2]])
	ok(cut.call(l4) == [4, 4, 0] and l4[0].each[3] > l3[0].each[3] * 2.0, "弦月第 15 級最後一排光刃該更痛：%s／%s" % [l4[0].each, l3[0].each])
	# 光刃站著的時候走進去會被打到，已經在散了就不會；別人放的弦月不能讓自己的畫面晃
	for q in [[0.30, true], [0.62, false]]:
		only("m-half", 1, {})
		f.clear()
		var e = foe("boar", 5.0)
		var h0: float = e.hp
		cast("m-half")
		var after := 99.0      # 斬完幾秒了
		for i in 90:
			var o = null if f.reaps.l.is_empty() else f.reaps.l[0]
			if o != null and o.u >= 1.0:
				after = o.t - o.h.T - o.h.wall.T
			elif o == null and after < 99.0:
				break
			e.pos = p.pos + p.dir * (5.0 if after < 99.0 and after >= q[0] + 0.1 else 20.0)
			e.y = Forest.height(e.pos.x, e.pos.y)
			tick()
		ok((e.hp < h0) == q[1], "弦月的光刃炸起 %.2f 秒後才走進去，該%s被打到" % [q[0] + 0.1, "" if q[1] else "不"])
	only("m-half", 1, {})
	cast("m-half")
	p.remote = true
	f.clear()
	f.reaps.add(p, p.ctx, {"dmg": 1.0, "r": 6.0, "w": 1.66, "T": 0.1, "wall": {"T": 0.0, "run": 0.1, "stay": 0.1, "tall": 3.0, "dmg": 1.0}})
	p.world.shake = 0.0
	p.world._hold = 0.0
	var near = foe("boar", 3.0)      # 就站在範圍裡：傷害、頓格、魔力都由出招的人那邊算，這邊只有畫面
	p.mp = 50.0
	for i in 12:
		f.reaps.step(1.0 / 30.0)
	ok(p.world.shake == 0.0, "別人放弦月，自己的畫面晃了 %.2f" % p.world.shake)
	ok(p.world._hold <= 0.0 and p.mp == 50.0 and near.hp == near.max_hp, "別人放弦月，自己這邊頓了 %.2f 秒、魔力 %.0f、敵人少了 %.0f" % [p.world._hold, p.mp, near.max_hp - near.hp])
	# 隊友揮到一半離線：光要自己散掉，不能永遠停在畫面上
	f.clear()
	p.state = "atk"
	f.reaps.add(p, p.ctx, {"dmg": 1.0, "r": 6.0, "w": 1.66, "T": 0.13})
	p.t = f.reaps.l[0].a0 + 0.05      # 剛好揮到一半，之後沒有人再推進他的動作
	f.reaps.step(1.0 / 30.0)
	w.players.erase(p)
	for i in 40:
		f.reaps.step(1.0 / 30.0)
	ok(f.reaps.l.is_empty(), "隊友揮到一半離線，弦月的光一直留在畫面上")
	w.players.append(p)
	p.remote = false
	p.set_state("idle")
	f.clear()
	# 回標題時最後一格的光要擦掉
	f.reaps.add(p, p.ctx, {"dmg": 1.0, "r": 6.0, "w": 1.66, "T": 0.1})
	f.step(0.1)
	ok(f.sm._am.get_surface_count() == 1, "弦月的光沒有畫出來")
	f.clear()
	ok(f.sm._am.get_surface_count() + f.bm._am.get_surface_count() + f.gm.mesh.get_surface_count() == 0, "回標題之後，弦月的光還留在畫面上")
	# 還沒練到 10 級時二選一不算數，照原本的打法
	for lv in [1, 5]:
		for alt in 2:
			ok(cut.call(run.call(lv, {}, alt, [[0, 4.0], [180, 3.0]])) == [2, 0], "弦月第 %d 級選了第 %d 種變化，該照原本的打法" % [lv, alt + 1])
	# 代價：從蓄力到斬完都不能走、不能翻滾逃掉；斬完才接得了下一個動作
	for lv in [1, 10]:
		foe("boar", 30.0)
		tick(60)      # 等上一段測試的招放完
		only("m-half", lv, {})
		f.clear()
		foe("boar", 4.0)
		p.input.move = Vector2.ZERO
		cast("m-half")
		tick(2)
		var stood: Vector2 = p.pos
		var locked := 0
		var slid := 0.0
		for k in 90:
			p.input.move = Vector2(1, 0)
			p.input.roll = 0.28
			tick()
			if p.art != "m-half":
				break
			locked += 1
			slid = maxf(slid, p.pos.distance_to(stood))
		p.input.move = Vector2.ZERO
		p.input.roll = 0.0
		tick(30)
		ok(slid < 0.1, "弦月第 %d 級出招時還能走，滑了 %.2f 公尺" % [lv, slid])
		ok(locked >= (34 if lv == 1 else 54), "弦月第 %d 級只鎖住 %d 格就能翻滾逃掉" % [lv, locked])
		print("弦月第 %d 級：鎖住 %.2f 秒，滑動 %.2f 公尺" % [lv, locked / 30.0, slid])
	# 斬擊的氣流與爆焰真的有畫出東西
	only("m-half", 1, {})
	f.clear()
	foe("boar", 4.0)
	cast("m-half")
	var most := 0
	for k in 60:
		tick()
		most = maxi(most, mini(f.sm.V.size(), f.bm.V.size()))
	ok(most > 40, "弦月：斬擊或爆焰沒有畫出來")
	# 雙交打得到天上的（在 _case_moon）；滿月前後左右都打得到，而且只斬一次
	ok(cut.call(run.call(10, {}, 0, [[60, 4.0], [-60, 4.0], [180, 3.0]])) == [3, 3, 0], "雙交該斬兩刀，第二刀帶光刃")
	var lb: Array = run.call(10, {}, 1, [[90, 4.0], [0, 4.0], [-90, 4.0], [180, 4.0]])
	ok(cut.call(lb) == [2, 2, 2, 2], "滿月該前後左右各斬一下、炸一下：%s" % [cut.call(lb)])
	# 長鋒範圍變大、穿月愈砍愈痛、月影多一道四成的影子、聚魔打中一個回 1 點
	ok(cut.call(run.call(1, {"m-long": 5}, -1, [[0, 7.9]])) == [2] and cut.call(run.call(1, {}, -1, [[0, 7.9]]))[0] < 2, "長鋒沒有把弦月的範圍變大")
	var row := [[-60, 4.0], [-20, 4.0], [20, 4.0], [60, 4.0]]
	var lt: Array = run.call(1, {"m-thru": 4}, -1, row).map(func(o): return o.each[0])
	ok(lt[2] > lt[0] and lt[3] > lt[1], "穿月：每砍過一個要更痛，由左到右是 %s" % [lt])      # 傷害有 ±8% 的亂數，隔一個比才準
	# 一格就掃完四隻，而且名單的順序和刀的方向相反：還是要照刀經過的先後算
	only("m-half", 1, {"m-thru": 4})
	f.clear()
	foe("boar", 30.0).root().queue_free()
	w.enemies.clear()
	var four := []
	for a in [60, 20, -20, -60]:
		var d4: Vector2 = p.dir.rotated(deg_to_rad(a))
		var e4 = w.add_enemy(w.make_enemy("boar", p.pos + d4 * 4.0, 0))
		e4.yaw = atan2(-d4.x, -d4.y)      # 都面向玩家，打中的部位才一樣
		e4.max_hp = 99999.0
		e4.hp = 99999.0
		four.append(e4)
	p.ctx = {"pw": 1.0, "tags": ["wave", "moon"], "core": false, "id": "m-half", "soak": 0.0, "crit": 0.0, "hid": false}
	ArtEvents.run(p, "reap", {"dmg": 1000.0, "r": 6.0, "w": 1.66, "T": 0.01, "turn": -1.0, "el": "moon"})
	f.step(1.0 / 30.0)
	lt = four.map(func(o): return 99999.0 - o.hp)
	ok(lt[3] > 0.0 and lt[1] > lt[3] and lt[0] > lt[2], "穿月：同一格掃到四隻時先後算反了，由左到右是 %s" % [[lt[3], lt[2], lt[1], lt[0]]])
	ok(cut.call(run.call(1, {"m-apex": 5}, -1, [[0, 4.0]])) == [3], "月影：弦月該多一道影子")
	only("m-half", 1, {"m-apex": 5})      # 重擊會讓對方露出破綻、第二下更痛，所以用輕的比倍率
	var es = foe("boar", 3.0)
	es.max_hp = 99999.0
	es.hp = 99999.0
	f.clear()
	p.ctx = {"pw": 1.0, "tags": ["wave", "moon"], "core": false, "id": "m-half", "soak": 0.0, "crit": 0.0, "hid": false}
	ArtEvents.run(p, "reap", {"dmg": 1000.0, "r": 5.0, "w": 1.6, "T": 0.13, "el": "moon"})
	var each := []
	for k in 40:
		var hp0: float = es.hp
		f.step(1.0 / 30.0)
		if es.hp < hp0:
			each.append(hp0 - es.hp)
	ok(each.size() == 2 and absf(each[1] / each[0] - 0.4) < 0.08, "月影：影子該是四成傷害，實際 %s" % [each])
	for q in [[{}, 0.0], [{"m-flow": 5}, 1.0], [{"m-flow": 5, "m-apex": 5}, 1.0]]:
		only("m-half", 1, q[0])
		f.clear()
		foe("boar", 3.0).hp = 9999.0
		p.mp = 50.0
		ArtEvents.run(p, "reap", {"dmg": 1.0, "r": 5.0, "w": 1.6, "T": 0.13, "el": "moon"})
		for k in 40:
			f.step(1.0 / 30.0)
		ok(is_equal_approx(p.mp, 50.0 + q[1]), "弦月打中一個（%s）回了 %.1f 點魔力，該是 %.0f 點" % [q[0], p.mp - 50.0, q[1]])

## 了白的技能樹：刀痕要碰到才裂、預見躲得掉也還得了手、遲斬照比例算、斷因要對方正在出手、爛泥放在下一步、短劍丟得出去拔得回來
func _case_ryohaku() -> void:
	var p = main.player
	var w = main.world
	var f: Fates = w.fxs.fates
	w.sandbox.god = true
	w.sandbox.even = true      # 比傷害的時候不看運氣
	var set_up := func(id: String, lv: int, on: Dictionary = {}, alt: int = -1) -> void:
		use("ryohaku", id, lv, alt)
		for k in on:
			grow().stage[k] = on[k]
		grow().touch()
		go()
		tick(4)
		p.buffs.clear()
		p.cds.clear()
		p.eye_on = false
		p.hp = p.profile.max_hp()
		p.mp = 100.0
		p.st = p.profile.max_st()
	var put := func(kind: String, ds: Array) -> Array:
		var l := [foe(kind, ds[0])]
		for d in ds.slice(1):
			l.append(w.add_enemy(w.make_enemy(kind, p.pos + p.facing() * d, 0)))
		for e in l:
			e.max_hp = 99999.0
			e.hp = 99999.0
			e.yaw = p.yaw + PI / 2      # 側面，沒有頭骨也沒有背後加成
		p.ult = 100.0
		return l
	var lost := func(e) -> float: return 99999.0 - e.hp
	var down := func(e) -> bool: return e.state in ["stun", "stagger"]
	# 每一格把靶子釘在 at，side 是牠面對的方向。state 空的就讓牠發呆
	var hold := func(e, at: Vector2, state: String = "idle", yaw: float = p.yaw + PI / 2) -> void:
		e.pos = at
		if not down.call(e) and e.state != "flinch":
			e.state = state
			e.t = 0.1
			e.yaw = yaw
	var wait := func(l: Array, n: int, state: String = "idle") -> void:
		var at := l.map(func(e): return e.pos)
		for k in n:
			tick()
			for i in l.size():
				hold.call(l[i], at[i], state)
	var strike := func(e, more: Dictionary = {}) -> String:
		p.inv = 0.0
		p.dodge_t = 0.0
		return p.take_hit({"dmg": 10.0, "dir": (p.pos - e.pos).normalized(), "src": e, "lv": 1}.merged(more))
	var calm := func(e, tags: Array = []) -> float:
		return p._reckon(e, {"dmg": 100.0}, p.dir, {"pw": 1.0, "tags": tags, "core": false, "soak": 0.0, "crit": -100.0, "hid": false}, false, true).dmg

	# ---- 魔眼 ----
	set_up.call("y-cut", 1)
	ok(p.can_eye(), "用了白的樹張不開魔眼")
	var me: String = p.who
	p.who = "hero"
	ok(p.can_eye(), "拜師的人（不是了白）用他的樹張不開魔眼")
	grow().main = "dao"
	ok(not p.can_eye(), "不是了白、也沒用他的樹，卻張得開魔眼")
	grow().main = "ryohaku"
	p.who = me
	var burn := func(on: Dictionary) -> float:
		set_up.call("y-cut", 1, on)
		put.call("boar", [9.0])
		p.input.eye = 0.2
		tick(2)
		p.input.eye = 0.0
		p.mp = 80.0
		wait.call(w.enemies, 30)
		return 80.0 - p.mp
	var b0: float = burn.call({})
	var b1: float = burn.call({"y-eye": 5})
	ok(p.eye_on and b1 < b0 * 0.75 and b1 > b0 * 0.6, "魔眼：每秒耗魔 %.1f，點滿 %.1f，該少三成" % [b0, b1])
	var dry := func(on: Dictionary) -> Array:
		set_up.call("y-cut", 1, on)
		put.call("boar", [9.0])
		w.sandbox.god = false
		p.eye_on = true
		p.mp = 0.1
		var hp: float = p.hp
		tick(2)
		w.sandbox.god = true
		return [p.eye_on, hp - p.hp, p.eye_lock]
	var d0: Array = dry.call({})
	var d1: Array = dry.call({"y-tear": 5})
	ok(not d0[0] and d0[1] > 11.0 and d0[2] > 5.5 and not d1[0] and d1[1] < 0.5 and d1[2] < 3.1, "魔眼用到見底：%s，血淚點滿 %s" % [d0, d1])
	# 被動：看準（對正要出手的）、血淚（張著眼）、因果律（看破時縮短冷卻）
	set_up.call("y-cut", 1, {"y-see": 5, "y-tear": 5, "y-fate": 5})
	var a: Array = put.call("boar", [3.0])
	hold.call(a[0], a[0].pos)
	var c0: float = calm.call(a[0])
	hold.call(a[0], a[0].pos, "tele")
	ok(absf(calm.call(a[0]) / c0 - 1.2) < 0.02, "看準：對正要出手的敵人該 +20%%（%.2f 倍）" % (calm.call(a[0]) / c0))
	hold.call(a[0], a[0].pos)
	p.eye_on = true
	ok(absf(calm.call(a[0]) / c0 - 1.15) < 0.02, "血淚：張著魔眼該 +15%%（%.2f 倍）" % (calm.call(a[0]) / c0))
	p.eye_on = false
	p.cds = {"y-cut": [5.0, 5.0], "y-stone": [5.0, 5.0]}
	p.dodged()
	ok(is_equal_approx(p.cds["y-cut"][0], 3.0) and is_equal_approx(p.cds["y-stone"][0], 5.0), "因果律滿級：看破時只有因果招式少兩秒（%s）" % p.cds)

	# ---- 置斬 ----
	set_up.call("y-cut", 1)
	a = put.call("boar", [7.0])
	send("y-cut")
	wait.call(a, 45)
	ok(f.cuts.size() == 1 and lost.call(a[0]) == 0.0, "置斬：沒人碰到就只是一道痕（%d 道、傷害 %.0f）" % [f.cuts.size(), lost.call(a[0])])
	hold.call(a[0], f.cuts[0].p)
	wait.call(a, 3)
	ok(f.cuts.is_empty() and lost.call(a[0]) > 40.0, "置斬：走進刀痕沒有裂開（%.0f）" % lost.call(a[0]))
	send("y-cut")
	a = put.call("boar", [9.0])
	wait.call(a, 9 * 30)
	ok(f.cuts.is_empty(), "置斬：八秒過了還在")
	var pile := func(lv: int, alt: int) -> int:
		set_up.call("y-cut", lv, {}, alt)
		put.call("boar", [11.0])
		for i in 4:
			p.cds.clear()
			p.st = 100.0
			send("y-cut")
			wait.call(w.enemies, 18)
		return f.cuts.size()
	var piles := [pile.call(1, -1), pile.call(15, -1), pile.call(10, 0), pile.call(15, 0)]
	ok(piles == [3, 4, 6, 8], "置斬：放四次最多留幾道 %s" % [piles])
	set_up.call("y-cut", 10, {}, 1)
	a = put.call("boar", [9.0])
	send("y-cut")
	wait.call(a, 30)
	ok(lost.call(a[0]) == 0.0, "追痕：還沒停滿一秒半就飛了")
	wait.call(a, 45)
	ok(lost.call(a[0]) > 30.0 and f.cuts.is_empty(), "追痕：九公尺外的敵人沒有追到")

	# ---- 預見 ----
	set_up.call("y-omen", 1)
	a = put.call("boar", [2.4])
	send("y-omen")
	wait.call(a, 14)
	ok(p.buffs.has("omen"), "預見：沒有看準")
	ok(strike.call(a[0], {"area": true}) != "miss" and p.buffs.has("omen"), "預見：震波也躲掉了")
	wait.call(a, 30)
	var from: Vector2 = (a[0].pos - p.pos).normalized()
	ok(strike.call(a[0]) == "miss" and not p.buffs.has("omen"), "預見：下一擊沒有躲開")
	ok((p.pos - a[0].pos).dot(from) > 0.8 and p.dir.dot((a[0].pos - p.pos).normalized()) > 0.95 and lost.call(a[0]) > 60.0, "預見：該繞到背後面向牠還手（位置 %.1f、傷害 %.0f）" % [(p.pos - a[0].pos).dot(from), lost.call(a[0])])
	ok(strike.call(a[0]) != "miss", "預見：第二擊也躲掉了")
	var twice := func(alt: int) -> Array:
		set_up.call("y-omen", 10, {}, alt)
		var l: Array = put.call("boar", [2.4, 5.0])
		send("y-omen")
		wait.call(l, 14)
		var r := []
		for i in 3:
			r.append(strike.call(l[0]) == "miss")
			tick(2)
		return [r, lost.call(l[0]), w.ails.has(l[1], "slow")]
	var o1: Array = twice.call(0)
	var o2: Array = twice.call(1)
	ok(o1[0] == [true, true, false] and not o1[2], "雙影：該躲兩次（%s）" % [o1])
	ok(o2[0] == [true, false, false] and o2[2] and o1[1] > o2[1] * 1.1 and o1[1] < o2[1] * 2.0, "遲滯：該躲一次、旁邊的變慢（%s；雙影 %.0f）" % [o2, o1[1]])
	set_up.call("y-omen", 1)
	a = put.call("boar", [2.4])
	send("y-omen")
	wait.call(a, 135)
	ok(not p.buffs.has("omen") and strike.call(a[0]) != "miss", "預見：四秒過了還躲得掉")

	# ---- 遲斬 ----
	var bill := func(lv: int, alt: int, low: bool) -> Array:      # [帳上多少, 結算多少, 旁邊那隻吃多少, 遠的吃多少]
		set_up.call("y-debt", lv, {}, alt)
		var l: Array = put.call("boar", [2.2, 3.6, 9.0])
		send("y-debt")
		wait.call(l, 12)
		if f.debts.is_empty():
			return [0.0, 0.0, 0.0, 0.0]
		if low:
			l[0].hp = 20000.0
		for q in [p, null]:      # 別人打的不算在自己帳上
			l[0].take_hit({"dmg": 1000.0, "dir": p.dir, "src": q, "flat": true, "lv": 1})
		var sum: float = f.debts[0].sum
		var hp := l.map(func(e): return e.hp)
		if alt == 1:
			ok(p.buffs.has("owed") and p.blocked("y-debt") == "", "提早：按不出第二次（%s）" % p.blocked("y-debt"))
			send("y-debt")
			wait.call(l, 14)
		else:
			wait.call(l, 110 if lv < 5 else 150)
			ok(l[0].hp == hp[0], "遲斬：時間沒到就結算了")
			wait.call(l, 60)
		ok(f.debts.is_empty() and not p.buffs.has("owed"), "遲斬：帳沒有清掉")
		return [sum] + range(3).map(func(i): return hp[i] - l[i].hp)
	var y0: Array = bill.call(1, -1, false)
	ok(y0[0] >= 1000.0 and y0[0] < 1300.0 and absf(y0[1] / y0[0] - 0.4) < 0.01 and y0[2] == 0.0, "遲斬：該是四成（%s）" % [y0])
	y0 = bill.call(10, -1, false)
	ok(absf(y0[1] / y0[0] - 0.5) < 0.01, "遲斬第 10 級：該是五成（%s）" % [y0])
	y0 = bill.call(15, -1, true)
	ok(absf(y0[1] / y0[0] - 0.75) < 0.01, "遲斬第 15 級：快倒的該再多五成（%s）" % [y0])
	y0 = bill.call(10, 0, false)
	ok(absf(y0[2] / y0[1] - 0.4) < 0.01 and y0[3] == 0.0, "牽連：旁邊吃四成、遠的不吃（%s）" % [y0])
	y0 = bill.call(10, 1, false)
	ok(absf(y0[1] / y0[0] - 0.5) < 0.01, "提早：再按一次沒有結算（%s）" % [y0])

	# ---- 斷因 ----
	var cut := func(state: String, d: float, lv: int, alt: int) -> Array:      # [第一隻, 旁邊那隻, 斬斷了嗎, 冷卻, 多了多少魔力]
		set_up.call("y-sever", lv, {}, alt)
		var l: Array = put.call("boar", [d, d + 1.5])
		var at := [l[0].pos, l[1].pos]
		p.mp = 40.0
		send("y-sever")
		var hit := false
		for k in 26:
			for i in 2:
				hold.call(l[i], at[i], state if i == 0 and not hit else "idle")
			tick()
			hit = hit or p.ctx.get("cutoff", false)
		return [lost.call(l[0]), lost.call(l[1]), hit, p.cds["y-sever"][1] if not hit else p.cds["y-sever"][0], p.mp - 40.0]
	var s0: Array = cut.call("idle", 2.6, 1, -1)
	var s1: Array = cut.call("tele", 2.6, 1, -1)
	ok(not s0[2] and s1[2] and s1[0] > s0[0] * 2.0 and s0[0] > 30.0, "斷因：沒出手 %s、正要出手 %s" % [s0, s1])
	ok(cut.call("tele", 8.0, 10, -1)[0] == 0.0 and cut.call("tele", 8.0, 10, 0)[0] > 100.0, "隔空：該斬得到八公尺外，平常斬不到")
	s0 = cut.call("idle", 2.6, 10, 1)
	s1 = cut.call("tele", 2.6, 10, 1)
	ok(s0[1] == 0.0 and s1[1] > 30.0, "連斷：斬斷了旁邊的才會一起停手（%s、%s）" % [s0, s1])
	ok(s1[4] > 24.0 and s0[4] < 10.0, "斷因第 10 級：斷成了該回 25 魔力（%.0f、%.0f）" % [s1[4], s0[4]])
	s1 = cut.call("tele", 2.6, 15, -1)
	ok(s1[2] and s1[3] < 6.0, "斷因第 15 級：斷成了冷卻該減半（剩 %.1f 秒）" % s1[3])
	for st in ["swipe", "slam", "charge"]:      # 頭目：抵抗三級也要停手，但是不會暈
		set_up.call("y-sever", 1)
		a = put.call("bear", [3.4])
		a[0].set_state(st)
		var at: Vector2 = a[0].pos
		send("y-sever")
		for k in 10:
			if a[0].state == st:
				a[0].pos = at
				a[0].t = 0.1
			tick()
		ok(a[0].state == "walk" and lost.call(a[0]) > 100.0 and a[0].poise > 40.0, "斷因：巨熊的 %s 沒有停下來（%s、傷害 %.0f、失衡 %.0f）" % [st, a[0].state, lost.call(a[0]), a[0].poise])

	# ---- 陷地 ----
	var bog := func(kind: String, eye: bool, state: String, lv: int = 1, alt: int = -1) -> Array:
		set_up.call("y-mire", lv, {}, alt)
		var l: Array = put.call(kind, [6.0])
		p.eye_on = eye
		var at: Vector2 = l[0].pos
		send("y-mire")
		for k in 60:
			hold.call(l[0], at, state, p.yaw + PI)
			if not f.mires.is_empty():
				break
			tick()
		return [l[0], at, f.mires[0] if not f.mires.is_empty() else {"p": Vector2(999, 999)}]
	var m: Array = bog.call("boar", false, "tele")
	ok(m[2].p.distance_to(m[1]) < 0.2, "陷地：閉著眼該放在牠現在的位置（差 %.1f）" % m[2].p.distance_to(m[1]))
	m = bog.call("boar", true, "idle")
	ok(m[2].p.distance_to(m[1]) < 0.3, "陷地：牠沒有要動，該放在腳下（差 %.1f）" % m[2].p.distance_to(m[1]))
	m = bog.call("boar", true, "tele")
	ok(m[2].p.distance_to(m[1]) > 2.0 and (m[2].p - m[1]).normalized().dot((p.pos - m[1]).normalized()) > 0.9, "陷地：張著眼該放在牠要衝過來的路上（差 %.1f）" % m[2].p.distance_to(m[1]))
	m[0].set_state("charge")      # 讓牠自己衝進來
	m[0].charge_dist = 11.0
	m[0].run = 0.0
	var fell := false
	for k in 70:
		tick()
		fell = fell or down.call(m[0])
	ok(fell and lost.call(m[0]) > 20.0, "陷地：衝進爛泥的野豬沒有摔倒（%s、傷害 %.0f）" % [m[0].state, lost.call(m[0])])
	m = bog.call("boar", false, "idle")
	wait.call([m[0]], 14)
	ok(w.ails.has(m[0], "root") and lost.call(m[0]) > 20.0, "陷地：站在上面的沒有陷住")
	m = bog.call("bear", false, "walk")
	for k in 14:
		tick()
		m[0].pos = m[1]
	ok(w.ails.has(m[0], "slow") and not w.ails.has(m[0], "root"), "陷地：頭目該變慢、不該陷住")
	m = bog.call("bat", false, "idle")
	wait.call([m[0]], 20)
	ok(lost.call(m[0]) == 0.0 and not w.ails.has(m[0], "root"), "陷地：會飛的也陷住了")
	var drift := func(alt: int) -> float:      # 沒人釘住的時候，兩秒往中心移多少
		var l: Array = bog.call("boar", false, "idle", 10, alt)
		var e = l[0]
		e.pos = l[2].p + Vector2(1.6, 0)
		for k in 60:
			var was: Vector2 = e.pos
			tick()
			if alt != 0:
				e.pos = was
			if not down.call(e):
				e.state = "idle"
		return 1.6 - e.pos.distance_to(l[2].p)
	ok(drift.call(0) > 1.0, "流沙：沒有往中心拖（%.1f 公尺）" % drift.call(0))
	set_up.call("y-mire", 10, {}, 1)
	put.call("boar", [4.0])
	send("y-mire")
	ok(p.cds["y-mire"][1] < 5.1, "絆腳：冷卻該短一半（%.1f 秒）" % p.cds["y-mire"][1])

	# ---- 凝固 ----
	var set_ := func(lv: int, alt: int, mud: bool, d: float, at: float) -> float:      # 靶子站在 d，爛泥放在 at
		set_up.call("y-set", lv, {}, alt)
		var l: Array = put.call("boar", [d])
		if mud:
			f.mire(p, {"pw": 1.0, "tags": ["earth"], "core": false, "soak": 0.0, "crit": 0.0, "hid": false, "id": "y-mire"}, {"f": at, "r": 2.6, "T": 9.0, "wait": 0.0, "dmg": 0.0, "el": "earth"})
		wait.call(l, 2)
		var hp: float = l[0].hp
		send("y-set")
		wait.call(l, 44)
		ok(f.mires.is_empty(), "凝固：爛泥還在")
		return hp - l[0].hp
	var e0: float = set_.call(1, -1, false, 1.8, 0.0)
	var e1: float = set_.call(1, -1, true, 6.0, 6.0)
	var e2: float = set_.call(1, -1, false, 6.0, 0.0)
	ok(e0 > 30.0 and e1 > e0 * 2.0 and e2 == 0.0, "凝固：腳邊 %.0f、爛泥裡 %.0f、沒爛泥的遠處 %.0f" % [e0, e1, e2])
	ok(set_.call(1, -1, true, 9.6, 6.0) == 0.0 and set_.call(5, -1, true, 9.6, 6.0) > 100.0, "凝固第 5 級：外圈一公尺才夾得到")
	ok(set_.call(10, -1, true, 2.4, 7.0) == 0.0 and set_.call(10, 0, true, 2.4, 7.0) > 30.0, "地脈：沿路的敵人才打得到")
	set_.call(10, 1, true, 6.0, 6.0)
	ok(w.ails.has(w.enemies[0], "crack"), "碎甲：沒有破甲")
	set_.call(15, -1, true, 6.0, 6.0)
	ok(p.buffs.has("rock"), "凝固第 15 級：自己沒有岩殼")

	# ---- 擲刃 ----
	var dart := func(lv: int, alt: int, d: float) -> Array:
		set_up.call("y-dart", lv, {}, alt)
		var l: Array = put.call("boar", [d, d + 1.8])
		send("y-dart")
		wait.call(l, 20)
		return l
	a = dart.call(1, -1, 8.0)
	var t0: float = lost.call(a[0])
	ok(t0 > 20.0 and p.dart != null and p.dart.get("on") == a[0] and p.buffs.has("dart"), "擲刃：沒有插在敵人身上（傷害 %.0f）" % t0)
	ok(p.blocked("y-dart") == "", "擲刃：插著的時候按不出第二次（%s）" % p.blocked("y-dart"))
	send("y-dart")
	wait.call(a, 24)
	ok(p.pos.distance_to(a[0].pos) < 3.0 and lost.call(a[0]) > t0 * 2.0 and p.dart == null and not p.buffs.has("dart"), "擲刃：衝過去拔出來（距離 %.1f、傷害 %.0f → %.0f）" % [p.pos.distance_to(a[0].pos), t0, lost.call(a[0])])
	ok(p.blocked("y-dart") == "冷卻中", "擲刃：拔完該進冷卻（%s）" % p.blocked("y-dart"))
	set_up.call("y-dart", 1)
	a = put.call("boar", [3.0])
	a[0].pos = p.pos - p.dir * 40.0
	var at0: Vector2 = p.pos
	send("y-dart")
	for k in 45:
		tick()
		a[0].pos = at0 - p.dir * 40.0
	ok(p.dart != null and p.dart.get("on") == null, "擲刃：沒中也該插在地上")
	if p.dart != null:
		send("y-dart")
		tick(12)
		ok(p.pos.distance_to(at0) > 5.0, "擲刃：衝不到插在地上的短劍（只走了 %.1f 公尺）" % p.pos.distance_to(at0))
	a = dart.call(1, -1, 8.0)
	wait.call(a, 160)
	ok(p.dart == null and not p.buffs.has("dart"), "擲刃：五秒過了短劍還在")
	var mark := func(alt: int) -> float:      # 拔出來的時候，旁邊那隻吃多少
		var l: Array = dart.call(10, alt, 8.0)
		var hp: float = l[1].hp
		l[1].pos = l[0].pos - p.dir * 3.4      # 衝過去之後會在背後，刀掃不到
		send("y-dart")
		wait.call(l, 24)
		return hp - l[1].hp
	ok(mark.call(1) > 40.0 and mark.call(-1) < 5.0, "刻印：拔出來該整塊炸開（%.0f、平常 %.0f）" % [mark.call(1), mark.call(-1)])

	# ---- 踢石 ----
	set_up.call("y-stone", 10, {}, 1)
	a = put.call("boar", [7.0])
	send("y-stone")
	wait.call(a, 12)
	a[0].yaw = p.yaw + PI
	a[0].set_state("charge")
	a[0].charge_dist = 11.0
	a[0].run = 0.0
	fell = false
	for k in 50:
		tick()
		fell = fell or down.call(a[0])
	ok(fell and p.pos.distance_to(a[0].pos) > 1.0, "留石：衝過來的野豬沒有撞暈（%s）" % a[0].state)
	var shard := func(alt: int, d: float) -> float:
		set_up.call("y-stone", 15, {}, alt)
		var l: Array = put.call("boar", [d])
		send("y-stone")
		wait.call(l, 50)
		return lost.call(l[0])
	var k0: Array = [shard.call(-1, 2.2), shard.call(0, 2.2), shard.call(0, 9.0)]
	ok(k0[1] > k0[0] * 0.9 and k0[1] < k0[0] * 1.6 and k0[2] < k0[1] * 0.6, "散石：貼近不能比整顆重太多，遠了要輕（整顆 %.0f、貼近 %.0f、九公尺 %.0f）" % k0)

	# ---- 陷界 ----
	var sink := func(lv: int, alt: int, away: bool) -> float:
		set_up.call("y-sink", lv, {}, alt)
		var l: Array = put.call("boar", [5.0])
		send("y-sink")
		wait.call(l, 60)
		if away:
			l[0].pos = f.mires[0].p + Vector2(12, 0)
		wait.call(l, 90)
		return lost.call(l[0])
	var z := [sink.call(1, -1, false), sink.call(1, -1, true), sink.call(15, 2, false)]
	ok(z[0] > 400.0 and z[1] < z[0] * 0.25 and z[2] > z[0] * 1.5, "陷界：站在裡面 %.0f、走出去 %.0f、覺醒 %.0f" % z)

	# ---- 次元斬 ----
	var rift := func(lv: int, alt: int, d: float, held: int = 50) -> float:
		set_up.call("rift", lv, {}, alt)
		# 覺醒留下的 12 道刀痕，範圍裡不到四隻時有幾道會隨機落在主角四周（Hero._iai_left），偶爾剛好落在靶子身上。
		# 排滿四隻、每隻隔三公尺，12 道就全部有主，每隻剛好 3 道
		var l: Array = put.call("boar", [d, d + 3.0, d + 6.0, d + 9.0] if alt == 2 else [d])
		main.input.ult = true
		wait.call(l, held)
		main.input.ult = false
		wait.call(l, 110)
		return lost.call(l[0])
	var r := [rift.call(1, -1, 5.0), rift.call(5, -1, 5.0), rift.call(10, -1, 5.0), rift.call(15, -1, 5.0)]
	ok(r[0] > 120.0 and r[1] > r[0] * 1.4 and r[2] > r[1] * 1.3 and r[3] > r[2] * 1.2, "次元斬：第 1、5、10、15 級 %s" % [r])
	ok(w.ails.has(w.enemies[0], "crack"), "次元斬第 15 級：沒有破甲")
	ok(rift.call(1, -1, 13.8) > 100.0 and rift.call(15, -1, 17.0) == 0.0, "次元斬每一級都該剛好斬到十五公尺")
	ok(rift.call(1, -1, 5.0, 36) == 0.0 and rift.call(5, -1, 5.0, 36) > 100.0, "次元斬第 5 級：該一秒就蓄滿")
	# 沒蓄滿就放開：扣一半，第 10 級起只扣四分之一
	var fail := func(lv: int) -> float:
		set_up.call("rift", lv)
		put.call("boar", [5.0])
		p.ult = 100.0
		main.input.ult = true
		tick(8)
		main.input.ult = false
		tick()
		return p.ult
	var left := [fail.call(5), fail.call(10)]
	ok(absf(left[0] - 50.0) < 2.0 and absf(left[1] - 75.0) < 2.0, "次元斬施放失敗後的劍勢：第 5 級剩 %.0f、第 10 級剩 %.0f" % left)
	var apex_: float = rift.call(15, 2, 5.0)
	ok(apex_ > r[3] * 1.25 and apex_ < r[3] * 2.4, "斷界：留下的刀痕該再補一輪（%.0f → %.0f）" % [r[3], apex_])
	ok(not f.cuts.is_empty() or apex_ > 0.0, "斷界：沒有留下刀痕")

	# ---- 通用 ----
	set_up.call("y-slip", 10)
	var elbow := func(hit: bool) -> float:
		p.cds.clear()
		p.st = 100.0
		var l: Array = put.call("boar", [1.7])
		send("y-slip")
		tick()
		if hit:
			ok(p.take_hit({"dmg": 10.0, "dir": -p.dir, "src": l[0], "lv": 1}) == "miss", "側身：沒有閃過")
		wait.call(l, 24)
		return lost.call(l[0])
	var q0: float = elbow.call(false)
	var q1: float = elbow.call(true)
	ok(q0 > 30.0 and q1 > q0 * 1.6, "側身第 10 級：看破之後那一肘該加倍（%.0f → %.0f）" % [q0, q1])
	set_up.call("y-sweep", 1)
	a = put.call("boar", [1.8])
	send("y-sweep")
	wait.call(a, 16)
	var one: bool = down.call(a[0])
	p.cds.clear()
	send("y-sweep")
	wait.call(a, 16)
	ok(not one and down.call(a[0]), "掃腿：第一次就倒 %s、第二次倒了 %s" % [one, down.call(a[0])])
	# 反噬滿級：因果招式的傷口再裂一次
	var gash := func(on: Dictionary) -> int:
		set_up.call("y-debt", 1, on)
		var l: Array = put.call("boar", [2.2])
		send("y-debt")
		var n := 0
		var hp: float = l[0].hp
		for k in 40:
			wait.call(l, 1)
			n += int(l[0].hp < hp)
			hp = l[0].hp
		return n
	ok([gash.call({}), gash.call({"y-debtor": 5})] == [1, 2], "反噬滿級：傷口沒有再裂一次")

## 刀：納刀、不動心、朧、明鏡、踢沙、擲鞘……每一條說明都對一次
func _case_dao() -> void:
	var p = main.player
	var w = main.world
	var f: ArtFx = w.fxs
	w.sandbox.god = true
	w.sandbox.even = true      # 比傷害的時候不看運氣
	var set_up := func(id: String, lv: int, on: Dictionary = {}, alt: int = -1) -> void:
		use("dao", id, lv, alt)
		for k in on:
			grow().stage[k] = on[k]
		grow().touch()
		go()
		tick(4)
		p.buffs.clear()
		p.heart = 0
		p.breath = 0
		p.hp = p.profile.max_hp()
		p.mp = 100.0
		p.st = p.profile.max_st()
	var put := func(kind: String, ds: Array) -> Array:
		var l := [foe(kind, ds[0])]
		for d in ds.slice(1):
			l.append(w.add_enemy(w.make_enemy(kind, p.pos + p.facing() * d, 0)))
		for e in l:
			e.max_hp = 99999.0
			e.hp = 99999.0
		p.ult = 100.0
		return l
	var lost := func(l: Array) -> float: return l.reduce(func(m, e): return m + 99999.0 - e.hp, 0.0)
	var down := func(e) -> bool: return e.state in ["stun", "stagger"]
	var pin := func(e, at: Vector2) -> void:
		e.pos = at
		e.set("poise", 0.0)
		if not down.call(e):
			e.state = "idle"
			e.t = 0.0
	var run := func(n: int = 300) -> int:      # 做到招式結束，回傳幾格
		for k in n:
			if p.art == "":
				return k
			tick()
		return n
	var strike := func(e, dmg: float = 10.0) -> String: return p.take_hit({"dmg": dmg, "dir": (p.pos - e.pos).normalized(), "src": e, "lv": 1})
	var calm := func(l: Array, dmg: float) -> float:      # 不管會心，量一下平均傷害
		var sum := 0.0
		for i in 40:
			sum += p._reckon(l[0], {"dmg": dmg}, p.dir, {"pw": 1.0, "tags": [], "core": false, "soak": 0.0, "crit": -100.0, "hid": false}, false, true).dmg
		return sum / 40.0

	# ---- 納刀 ----
	set_up.call("iai", 1, {"d-seat": 5})
	var a: Array = put.call("boar", [2.6])
	p.arm(true, true)
	p.input.pose = 0.28
	for k in 30:
		tick()
		pin.call(a[0], p.pos + p.dir * 2.6)
	ok(p.buffs.has("sheath") and not p.armed, "納刀：附近有敵人也要留在鞘裡（刀在手上 %s、增益 %s）" % [p.armed, p.buffs.keys()])
	var base: float = 99999.0 - a[0].hp
	p.input.attack = true
	tick()
	p.input.attack = false
	tick(2)
	ok(p.state == "atk" and p.atk.get("saya", false) and not p.buffs.has("sheath"), "納刀：下一次輕擊沒有變成拔刀（%s）" % p.state)
	tick(14)
	var drawn: float = 99999.0 - a[0].hp - base
	ok(drawn > 74.0 * 1.4, "納刀：滿級拔刀必定會心，傷害 %.0f" % drawn)
	tick(30)
	p.input.pose = 0.28
	tick(3)
	ok(p.buffs.has("sheath"), "納刀：第二次按不出來")
	for k in 250:
		tick()
		pin.call(a[0], p.pos + p.dir * 9.0)
	ok(not p.buffs.has("sheath"), "納刀：過了八秒還在")
	p.input.pose = 0.28
	tick(8)
	send("iai")
	ok(p._i == 1 and p.ctx.pw > 0.0 and not p.buffs.has("sheath"), "納刀：接拔刀招式該免蓄勢（第 %d 個動作）" % p._i)
	run.call()

	# ---- 武士・居合 ----
	set_up.call("noto", 10, {"d-slide": 5})
	a = put.call("boar", [2.2])
	send("noto")
	run.call()
	ok(p.buffs.has("flow"), "鞘走滿級：收刀聲之後該有借勢")
	send("d-seiza")
	set_up.call("d-seiza", 5)      # 第 10 級會流血，混進去就看不出刀本身差多少
	a = put.call("boar", [2.4])
	var kneel := func(wait: int, flow: bool) -> float:
		put.call("boar", [2.4])
		p.cds.clear()
		p.buffs.clear()
		if flow:
			p.buff("flow", 5.0)
		send("d-seiza")
		for k in wait:
			tick()
			pin.call(w.enemies[0], p.pos + p.dir * 2.4)
		if p._i == 0:
			p.press("d-seiza")
		for k in 60:
			if p.art == "":
				break
			tick()
			pin.call(w.enemies[0], p.pos + p.dir * 2.4)
		tick(4)
		return lost.call(w.enemies)
	var k0: float = kneel.call(2, false)
	var k1: float = kneel.call(60, false)
	var k2: float = kneel.call(0, true)
	ok(k1 > k0 * 2.0 and k2 > k0 * 2.0, "坐居合：等得愈久愈深（馬上拔 %.0f、等滿 %.0f、借勢 %.0f）" % [k0, k1, k2])
	set_up.call("d-seiza", 10, {}, 0)
	a = put.call("boar", [11.0])
	send("d-seiza")
	for k in 90:
		tick()
		pin.call(a[0], p.pos + p.dir * 11.0)
	ok(lost.call(a) > 0.0, "坐居合・遠間：十一公尺外斬不到")
	# 朧：傷口過半秒再裂一次
	set_up.call("noto", 10, {"d-mist": 5})
	a = put.call("boar", [2.0])
	var late := []
	send("noto")
	var was: float = a[0].hp
	for k in 70:
		tick()
		pin.call(a[0], p.pos + p.dir * 2.0)
		if a[0].hp < was:
			late.append(was - a[0].hp)
			was = a[0].hp
	ok(late.size() >= 5, "朧：砍中的傷口沒有再裂開（%s）" % [late])
	# 先手
	set_up.call("noto", 1, {"d-first": 5})
	a = put.call("boar", [2.0])
	var fresh: float = calm.call(a, 100.0)
	a[0].hp = 50000.0
	ok(absf(fresh / calm.call(a, 100.0) - 1.3) < 0.03, "先手：對沒受傷的敵人該 +30%%（%.2f 倍）" % (fresh / calm.call(a, 100.0)))
	p.cds = {"noto": [5.0, 5.0], "step": [4.0, 4.0]}
	p.killed(a[0])
	ok(is_equal_approx(p.cds.noto[0], 2.0) and is_equal_approx(p.cds.step[0], 4.0), "先手滿級：打倒敵人時拔刀招式少三秒（%s）" % p.cds)
	p.cds.clear()
	# 霞斬：看起來一刀，線上每隻裂開三道
	var slits := func(alt: int) -> Array:
		set_up.call("flash", 10, {}, alt)
		put.call("boar", [3.0, 6.0])
		send("flash")
		var n := [0, 0]
		var hp := [99999.0, 99999.0]
		for k in 90:
			tick()
			for i in 2:
				pin.call(w.enemies[i], w.enemies[i].home if p._i > 0 else w.enemies[i].pos)
				if w.enemies[i].hp < hp[i]:
					n[i] += 1
					hp[i] = w.enemies[i].hp
		return [n, lost.call(w.enemies)]
	var s0: Array = slits.call(-1)
	var s1: Array = slits.call(2)
	ok(s0[0] == [1, 1] and s1[0][0] >= 2 and s1[0][1] >= 2 and s1[1] > s0[1] * 1.25, "霞斬：%s 傷害 %.0f → %s 傷害 %.0f" % [s0[0], s0[1], s1[0], s1[1]])

	# ---- 武士・後之先 ----
	set_up.call("after", 15, {}, 0)
	a = put.call("boar", [1.8])
	send("after")
	var back := 0
	for k in 150:
		if p.cur.get("guard", "") == "counter" and p.t > 0.1:
			p.inv = 0.0
			back += int(strike.call(a[0]) == "parry")
		tick()
		pin.call(a[0], p.pos + p.dir * 1.8)
		if p.art == "":
			break
	ok(back == 3, "後之先・連返：該接三次，接了 %d 次" % back)
	set_up.call("d-scab", 10)
	a = put.call("boar", [1.8])
	send("d-scab")
	tick(2)
	ok(p._saya.get_parent() == p.body.grip[1], "鞘擊：刀鞘沒有握在左手")
	p.inv = 0.0
	ok(strike.call(a[0]) == "parry", "鞘擊：撥不開攻擊")
	run.call()
	tick()
	ok(lost.call(a) > 0.0 and down.call(a[0]) and p._saya.get_parent() == p._hol["dao"], "鞘擊：沒有打暈（%s）或刀鞘沒插回去" % a[0].state)
	var step := func(hit: bool) -> float:
		set_up.call("d-recede", 10, {"flow": 5, "d-heart": 5})
		put.call("boar", [1.6])
		send("d-recede")
		tick()
		if hit:
			ok(strike.call(w.enemies[0]) == "miss" and p.ctx.get("slipped", false), "退身斬：退開的瞬間沒有躲過")
		for k in 40:
			tick()
			pin.call(w.enemies[0], p.pos + p.dir * 1.8)
		return lost.call(w.enemies)
	var r0: float = step.call(false)
	ok(not p.buffs.has("flow") and p.heart == 0, "退身斬：沒人出手不該算看破")
	var r1: float = step.call(true)
	ok(r1 > r0 * 1.3 and p.buffs.has("flow") and p.heart == 1, "退身斬：看破之後該更重（%.0f → %.0f）、有借勢、不動心一層（%d）" % [r0, r1, p.heart])
	# 明鏡：接幾次就還幾次，收刀時加重；覺醒斬遍四周
	var mirror := func(n: int, alt: int) -> Array:
		set_up.call("d-mirror", 10, {}, alt)
		put.call("boar", [1.8, 2.0])
		w.enemies[1].pos = p.pos - p.dir * 2.0
		var at: Vector2 = w.enemies[1].pos
		send("d-mirror")
		tick(6)
		var got := []
		for i in n:
			p.inv = 0.0
			ok(strike.call(w.enemies[0]) == "parry" and p._i == 0, "明鏡：第 %d 次沒擋下" % (i + 1))
			got = [99999.0 - w.enemies[0].hp, 99999.0 - w.enemies[1].hp]
			for k in 6:
				tick()
				pin.call(w.enemies[0], p.pos + (w.enemies[0].pos - p.pos).normalized() * 1.8)
				pin.call(w.enemies[1], at)
		var hp: float = lost.call(w.enemies)
		for k in 200:
			if p.art == "":
				break
			tick()
			pin.call(w.enemies[0], p.pos + (w.enemies[0].pos - p.pos).normalized() * 1.8)
			pin.call(w.enemies[1], at)
		return [got, lost.call(w.enemies) - hp]
	var m0: Array = mirror.call(0, -1)
	var m1: Array = mirror.call(4, -1)
	var m2: Array = mirror.call(3, 2)
	ok(m1[1] > m0[1] * 2.0 and m1[0][0] > 150.0 and m1[0][1] == 0.0, "明鏡：沒人出手 %.0f、接了四次 %.0f，還手 %s" % [m0[1], m1[1], m1[0]])
	ok(m2[0][1] > 0.0, "明鏡覺醒：還手該斬遍四周（%s）" % [m2[0]])
	# 不動心：擋得漂亮就疊，最多五層，受傷掉一層，滿五層抵抗二級
	set_up.call("after", 1, {"d-heart": 5})
	a = put.call("boar", [3.0])
	var plain: float = calm.call(a, 100.0)
	for i in 7:
		p._poised()
	ok(p.heart == 5 and p.resist() == 2 and absf(calm.call(a, 100.0) / plain - 1.4) < 0.03, "不動心：%d 層、抵抗 %d 級、傷害 %.2f 倍" % [p.heart, p.resist(), calm.call(a, 100.0) / plain])
	w.sandbox.god = false
	p.inv = 0.0
	strike.call(a[0])
	w.sandbox.god = true
	ok(p.heart == 4 and p.resist() == 1, "不動心：受傷該掉一層（剩 %d）" % p.heart)
	# 見切滿級：反擊得手，那一招馬上可以再用
	set_up.call("after", 1, {"d-sight": 5})
	a = put.call("boar", [1.8])
	send("after")
	tick(4)
	p.inv = 0.0
	strike.call(a[0])
	ok(not p.cds.has("after"), "見切滿級：反擊得手後冷卻沒清掉")
	run.call()
	# 殘心：有人靠近才補刀，數到四；沒有人就收手
	var guard := func(d: float, alt: int, lv: int) -> int:
		set_up.call("d-zan", lv, {}, alt)
		put.call("boar", [d])
		send("d-zan")
		var n := 0
		var last := 0
		for k in 330:
			if p.art == "":
				break
			if p._i == 2 and last != 2:
				n += 1
			last = p._i
			tick()
			pin.call(w.enemies[0], p.pos + p.dir * d)
		return n
	ok([guard.call(1.8, -1, 10), guard.call(1.8, -1, 15), guard.call(1.8, 0, 10), guard.call(9.0, -1, 10)] == [4, 5, 7, 0], "殘心補刀次數不對：%s" % [[guard.call(1.8, -1, 10), guard.call(1.8, -1, 15), guard.call(1.8, 0, 10), guard.call(9.0, -1, 10)]])

	# ---- 浪人・縮地 ----
	set_up.call("bolt", 10, {"d-linger": 5, "d-gust": 5})
	a = put.call("boar", [6.0])
	p.st = 40.0
	send("bolt")
	late = []
	was = a[0].hp
	for k in 60:
		tick()
		if a[0].hp < was:
			late.append(was - a[0].hp)
			was = a[0].hp
	ok(late.size() >= 2 and late[1] > late[0] * 0.15 and late[1] < late[0] * 0.8, "殘影：衝刺砍中的敵人該再挨一次（%s）" % [late])
	var trip := func(alt: int) -> Array:
		set_up.call("triple", 10, {}, alt)
		put.call("boar", [3.0, 5.0, 7.0])
		send("triple")
		var n := 0
		var id: int = p.serial
		for k in 300:
			if p.art == "":
				break
			tick()
			if p.serial != id:
				id = p.serial
				n += int(p.cur.get("pose", "") == "dash")
		return [n, lost.call(w.enemies)]
	var t0: Array = trip.call(-1)
	var t1: Array = trip.call(2)
	ok(t0[0] == 3 and t1[0] == 15 and t1[1] > t0[1] * 1.5, "百步連斬：衝刺次數 %d → %d、傷害 %.0f → %.0f" % [t0[0], t1[0], t0[1], t1[1]])
	set_up.call("chase", 10)
	var follow := func(up: bool) -> float:
		put.call("boar", [3.0])
		p.cds.clear()
		if up:
			w.ails.afflict(w.enemies[0], {"lift": 7.0}, Vector2.ZERO, p)
			tick(5)
		send("chase")
		run.call()
		return lost.call(w.enemies)
	var g0: float = follow.call(false)
	var g1: float = follow.call(true)
	ok(g1 > g0 * 1.6, "追身斬：對半空中的敵人該加倍（%.0f → %.0f）" % [g0, g1])

	# ---- 浪人・亂刃 ----
	set_up.call("d-toss", 15)
	a = put.call("boar", [4.0])
	send("d-toss")
	for k in 30:
		tick()
		pin.call(a[0], p.pos + p.dir * 4.0)
	ok(lost.call(a) > 0.0 and p.buffs.has("bare") and not p._saya.visible, "擲鞘：沒砸中，或腰上的鞘還在")
	ok(p.blocked("iai") == "刀鞘不在身上" and p.blocked("d-toss") == "冷卻中", "擲鞘：鞘不在身上不能拔刀（%s）" % p.blocked("iai"))
	ok(f._l.shot.size() == 1 and f._l.shot[0].stuck > 0.0, "擲鞘：刀鞘沒有掉在地上")
	if f._l.shot.size() == 1:
		p.st = 10.0
		p.pos = Vector2(f._l.shot[0].p.x, f._l.shot[0].p.z)
		tick(2)
		ok(not p.buffs.has("bare") and p._saya.visible and p.blocked("d-toss") == "" and p.st > 25.0, "擲鞘：撿回來該馬上能再丟、回復耐力（%s、%.0f）" % [p.blocked("d-toss"), p.st])
	set_up.call("d-sand", 1)
	w.sandbox.god = true
	a = [foe("wolf", 2.0)]
	a[0].hp = 9999.0
	a[0].max_hp = 9999.0
	w.auto = true
	tick(10)
	ok(a[0].target == p, "踢沙：狼本來就沒看到人")
	send("d-sand")
	tick(12)
	ok(w.ails.has(a[0], "blind") and a[0].target == null, "踢沙：敵人還看得到人（%s）" % [w.ails.of.get(a[0], {})])
	tick(80)
	ok(not w.ails.has(a[0], "blind") and a[0].target == p, "踢沙：兩秒半之後該看得到")
	w.auto = false
	# 搏命：只捅一隻，生命愈低愈痛；覺醒捅倒了就撲下一隻
	w.sandbox.god = false      # 不會受傷的模式每一格都補滿血
	var gut := func(hp: float) -> Array:
		set_up.call("d-gut", 1)
		put.call("boar", [2.0, 2.4])
		w.enemies[1].pos = p.pos + p.dir.rotated(0.5) * 2.4
		p.hp = p.profile.max_hp() * hp
		send("d-gut")
		run.call()
		return w.enemies.map(func(e): return 99999.0 - e.hp)
	var u0: Array = gut.call(1.0)
	var u1: Array = gut.call(0.2)
	ok(u0.min() == 0.0 and u1.max() > u0.max() * 1.6, "搏命：滿血 %s、兩成血 %s" % [u0, u1])
	var chain := func(alt: int) -> Array:
		set_up.call("d-gut", 1, {}, alt)
		put.call("wolf", [2.0, 4.0, 6.0, 8.0])
		for e in w.enemies:
			e.hp = 60.0
		p.hp = p.profile.max_hp() * 0.3
		p.wounds.fresh = 60.0      # 回血的招只收得回剛失去的生命
		var l: Array = w.enemies.duplicate()
		send("d-gut")
		run.call()
		return [l.filter(func(e): return not e.alive()).size(), p.hp / p.profile.max_hp()]
	var c0: Array = chain.call(-1)
	var c1: Array = chain.call(2)
	ok(c1[0] == 3 and c1[0] > c0[0] and absf(c1[1] - 0.6) < 0.02 and c0[1] < 0.31, "搏命覺醒：捅倒 %d → %d 隻、生命 %.2f → %.2f" % [c0[0], c1[0], c0[1], c1[1]])
	w.sandbox.god = true
	# 臥斬：八秒內砍兩次就倒；裝死會被當成不在
	set_up.call("d-prone", 10, {}, 1)
	a = put.call("boar", [2.0])
	send("d-prone")
	run.call()
	ok(down.call(a[0]), "臥斬・連滾：一招沒砍倒（%s）" % a[0].state)
	set_up.call("d-prone", 10, {}, 0)
	a = put.call("boar", [2.2])
	send("d-prone")
	tick(20)
	ok(p.hidden() and w.nearest_player(a[0].pos) == null, "臥斬・裝死：敵人還找得到人")
	p.press("d-prone")
	for k in 40:
		tick()
		pin.call(a[0], p.pos + p.dir * 2.2)
	ok(not p.hidden() and lost.call(a) > 92.0 * 1.4, "臥斬・裝死：跳起來那一刀該更痛（%.0f）" % lost.call(a))
	set_up.call("d-hack", 1, {"d-gamble": 5})
	a = put.call("boar", [3.0])
	plain = calm.call(a, 100.0)
	p.hp = p.profile.max_hp() * 0.45
	ok(absf(calm.call(a, 100.0) / plain - 1.2) < 0.03, "賭命：少五成血該 +20%%（%.2f 倍）" % (calm.call(a, 100.0) / plain))
	set_up.call("d-hack", 1, {"d-prey": 5})
	a = put.call("boar", [3.0])
	plain = calm.call(a, 100.0)
	w.ails.afflict(a[0], {"blind": 2.0, "slow": 2.0}, Vector2.ZERO, p)
	ok(absf(calm.call(a, 100.0) / plain - 1.25) < 0.03, "趁勢：看不見的敵人該 +25%%、不會因為又慢又瞎而加兩次（%.2f 倍）" % (calm.call(a, 100.0) / plain))

	# ---- 隱士・風刃 ----
	set_up.call("d-void", 1)
	a = put.call("boar", [10.0, 8.0])
	a[1].pos = p.pos - p.dir * 8.0
	send("d-void")
	for k in 40:
		tick()
		pin.call(a[0], p.pos + p.dir * 10.0)
	ok(a[0].hp < 99999.0 and a[1].hp == 99999.0, "真空斬：十公尺外沒切到，或切到背後的")
	set_up.call("d-void", 10, {}, 1)
	a = put.call("wolf", [6.0, 9.0])
	send("d-void")
	var span: float = a[0].pos.distance_to(a[1].pos)
	var close := span
	for k in 40:
		tick()
		pin.call(a[0], p.pos + p.dir * 6.0)
		close = minf(close, a[0].pos.distance_to(a[1].pos))
	ok(close < 1.6, "真空斬・裂口：沒有把旁邊的吸過來（%.1f → %.1f 公尺）" % [span, close])
	set_up.call("d-haze", 1)
	a = put.call("boar", [2.0])
	send("d-haze")
	run.call()
	tick(10)
	ok(p.hidden() and w.nearest_player(a[0].pos) == null, "霞隱：站在霧裡還看得到人")
	p.input.attack = true
	tick()
	p.input.attack = false
	tick(6)
	ok(not p.hidden(), "霞隱：出手之後該露出位置")
	tick(110)
	ok(f.gusts.fogs.is_empty() and not p.hidden(), "霞隱：霧散了還看不到人")
	# 裂風：再按一次就在那裡炸開；連炸不用再按
	var pop := func(alt: int, again: int) -> Array:      # 幾格後開始受傷、總傷害
		set_up.call("d-cleft", 1 if alt < 0 else 10, {}, alt)
		put.call("boar", [6.0])
		send("d-cleft")
		var first := -1
		for k in 80:
			if k == again:
				p.press("d-cleft")
			tick()
			pin.call(w.enemies[0], p.pos + p.dir * 6.0)
			if first < 0 and w.enemies[0].hp < 99999.0:
				first = k
		return [first, lost.call(w.enemies)]
	var o0: Array = pop.call(-1, 24)
	var o1: Array = pop.call(-1, -1)
	var o2: Array = pop.call(0, -1)
	ok(o0[0] >= 24 and o0[0] < 30 and o1[1] == 0.0 and o2[1] > 0.0, "裂風：按了第 %d 格炸、不按打到 %.0f（風已經跑過頭）、連炸 %.0f" % [o0[0], o1[1], o2[1]])
	w.sandbox.god = false
	set_up.call("d-weasel", 1, {}, 2)
	a = put.call("boar", [4.0, 5.0])
	p.hp = p.profile.max_hp() * 0.4
	p.wounds.calm = -99.0      # 不要自己緩回來，才看得出是風收回來的
	p.wounds.fresh = 60.0
	send("d-weasel")
	var most := 0
	for k in 330:
		tick()
		most = maxi(most, f.gusts.l.size())
		for i in 2:
			pin.call(a[i], p.pos + p.dir.rotated(i - 0.5) * 4.5)
	ok(most == 3 and f.gusts.l.is_empty() and a.all(func(e): return e.hp < 99700.0) and p.hp > p.profile.max_hp() * 0.6, "鐮鼬覺醒：%d 陣、兩隻各受傷 %s、生命 %.2f" % [most, a.map(func(e): return 99999.0 - e.hp), p.hp / p.profile.max_hp()])
	w.sandbox.god = true
	# 三疊：第三次不耗魔力
	set_up.call("d-string", 1, {"d-third": 5})
	put.call("boar", [4.0])
	var cost := []
	for i in 6:
		p.cds.clear()
		p.mp = 80.0
		send("d-string")
		cost.append(p.mp < 79.0)
		run.call()
	ok(cost == [true, true, false, true, true, false], "三疊：每第三次不耗魔力（%s）" % [cost])

	# ---- 隱士・嵐 ----
	set_up.call("d-pull", 1)
	a = put.call("wolf", [6.0, 5.0])
	a[1].pos = p.pos - p.dir * 5.0
	send("d-pull")
	close = 99.0
	while p.art != "":
		tick()
		close = minf(close, a[0].pos.distance_to(p.pos))
	ok(close < 2.6 and a[1].pos.distance_to(p.pos) > 4.0, "引風：前面的該拉過來、後面的不動（%.1f、%.1f）" % [close, a[1].pos.distance_to(p.pos)])
	set_up.call("d-pull", 10, {}, 1)
	a = put.call("wolf", [2.5])
	send("d-pull")
	run.call()
	tick(15)
	ok(a[0].pos.distance_to(p.pos) > 5.0, "引風・推帆：沒有吹開（%.1f）" % a[0].pos.distance_to(p.pos))
	set_up.call("d-wrap", 10, {}, 0)
	a = put.call("boar", [6.0])
	send("d-wrap")
	run.call()
	tick(20)
	var orbit: float = lost.call(a)
	p.press("d-wrap")
	for k in 40:
		tick()
		pin.call(a[0], p.pos + p.dir * 6.0)
	ok(orbit == 0.0 and lost.call(a) > 0.0 and f._l.orbit.is_empty() and not p.buffs.has("wrap"), "風鎧・散鎧：再按一次該射出去（之前 %.0f、之後 %.0f）" % [orbit, lost.call(a)])
	set_up.call("d-wrap", 10, {}, 1)
	a = put.call("boar", [1.6])
	send("d-wrap")
	run.call()
	for k in 60:
		tick()
		pin.call(a[0], p.pos + p.dir * 1.6)
	ok(p.buffs.has("hull") and lost.call(a) == 0.0, "風鎧・厚鎧：說好不割人，卻扣了 %.0f" % lost.call(a))
	set_up.call("d-fall", 10, {}, 0)
	put.call("boar", [12.0])
	send("d-fall")
	tick(16)
	var from: Vector2 = p.pos
	p.input.move = Vector2(0, -1)
	tick(30)
	p.input.move = Vector2.ZERO
	ok(p.pos.distance_to(from) > 3.0 and p.y > Forest.height(p.pos.x, p.pos.y) + 1.5, "嵐落・懸空：半空走不動（%.1f 公尺、離地 %.1f）" % [p.pos.distance_to(from), p.y - Forest.height(p.pos.x, p.pos.y)])
	p.press("d-fall")
	run.call()
	ok(p.on_ground, "嵐落・懸空：沒有落地")
	set_up.call("m-gale", 1, {"d-crowd": 5})
	a = put.call("boar", [2.0])
	plain = calm.call(a, 100.0)
	a = put.call("boar", [2.0, 2.4, 2.8, 3.2])
	ok(absf(calm.call(a, 100.0) / plain - 1.3) < 0.03, "風眼：四隻該 +30%%（%.2f 倍）" % (calm.call(a, 100.0) / plain))
	set_up.call("d-heaven", 10, {}, 2)
	a = put.call("boar", [2.0, 2.6])
	send("d-heaven")
	run.call()
	var high := 0
	for k in 110:
		tick()
		high += int(a.all(func(e): return w.ails.lifted(e)))
	ok(high > 85, "天嵐覺醒：捲上去的該留在半空（110 格裡 %d 格）" % high)
	tick(80)
	ok(a.all(func(e): return not w.ails.lifted(e)), "天嵐覺醒：最後沒有砸回地面")
	clean("刀")
	w.sandbox.god = false

## 拳：拳鬥士、摔角手。說明裡的每一句話都要是真的
func _case_fist() -> void:
	var p = main.player
	var w = main.world
	var f: ArtFx = w.fxs
	var a: Array = []
	w.sandbox.god = true
	w.sandbox.even = true
	var set_up := func(id: String, lv: int, alt: int = -1, on: Dictionary = {}, back: float = 0.0) -> void:
		use("fist", id, lv, alt)
		for k in on:
			grow().stage[k] = on[k]
		grow().touch()
		go()
		f.clear()
		tick(4)
		p.input.move = Vector2.ZERO
		p.buffs.clear()
		p.cds.clear()
		p.loan = 0.0
		p.hp = p.profile.max_hp()
		p.st = p.profile.max_st()
		p.pos -= p.facing() * back
		p.y = Forest.height(p.pos.x, p.pos.y)
	# 靶子：[種類, 前方幾公尺, 右邊幾公尺, 背對著我嗎]
	var put := func(l: Array) -> Array:
		var r := [foe(l[0][0], l[0][1])]
		for q in l:
			var at: Vector2 = p.pos + p.facing() * q[1] + Vector2(-p.facing().y, p.facing().x) * (q[2] if q.size() > 2 else 0.0)
			if is_same(q, l[0]):
				r[0].pos = at
			else:
				r.append(w.add_enemy(w.make_enemy(q[0], at, 0)))
		for i in r.size():
			var e = r[i]
			e.max_hp = 99999.0
			e.hp = 99999.0
			e.yaw = p.yaw + (0.0 if l[i].size() > 3 and l[i][3] else PI)
			e.y = Forest.height(e.pos.x, e.pos.y)
			e.target = p
		p.ult = 100.0
		return r
	var lost := func(e) -> float: return 99999.0 - e.hp
	var near := func(x: float, y: float, k: float = 0.06) -> bool: return absf(x - y) <= (0.12 if k == 0.0 else maxf(1.5, absf(y) * k))      # k 是 0：要一模一樣
	var has := func(e, k: String) -> bool: return w.ails.has(e, k)
	var ail := func(e, k: String) -> float: return w.ails.of.get(e, {}).get(k, 0.0)
	# 等 n 格（n<0 是等到招式結束），靶子照樣發呆；回傳每一隻一下一下各痛多少。free 是不要管位置
	var opt := {"calm": false, "act": "idle"}      # calm：連破綻都不留，好比每一下多痛。act：牠一直停在這個動作（出手到一半）
	var wait := func(l: Array, n: int, free: bool = false) -> Array:
		var at := l.map(func(e): return e.pos)
		var yaw := l.map(func(e): return e.yaw)
		var was := l.map(func(e): return e.hp)
		var out := l.map(func(_e): return [])
		for k in (n if n > 0 else 400):
			if n < 0 and p.art == "":
				break
			tick()
			for i in l.size():
				if l[i].hp < was[i]:
					out[i].append(roundi(was[i] - l[i].hp))
				was[i] = l[i].hp
				if not free and p.held != l[i]:
					l[i].pos = at[i]
					l[i].yaw = yaw[i]
				l[i].set("poise", 0.0)
				if not l[i].state in ["stun", "stagger", "flinch", "dead"] or opt.calm and l[i].state != "dead":
					l[i].state = opt.act
					l[i].t = 0.1
		return out
	var shoot := func(id: String, l: Array, n: int = -1, free: bool = false) -> Array:
		send(id)
		return wait.call(l, n, free)
	# 整套：[招式, 等級, 變化]、靶子、等幾格、帶的被動
	var act := func(q: Array, l: Array, n: int = -1, on: Dictionary = {}, free: bool = false) -> Array:
		set_up.call(q[0], q[1], q[2] if q.size() > 2 else -1, on)
		a.assign(put.call(l))
		return shoot.call(q[0], a, n, free)
	var lying := func(e) -> float:      # 從現在開始躺（暈）幾秒
		for k in 300:
			if not e.stun_state():
				return k / 30.0
			tick()
			e.set("poise", 0.0)
		return 10.0
	var sum := func(l: Array) -> float: return l.reduce(func(x, y): return x + y, 0.0)
	var behind := func(e) -> bool: return (p.pos - e.pos).dot(e.facing()) < 0.0
	var bash := func(src, info: Dictionary = {}) -> float:
		p.inv = 0.0
		var h0: float = p.hp
		w.sandbox.god = false
		p.take_hit({"dmg": 20.0, "dir": (p.pos - src.pos).normalized(), "src": src, "lv": 1}.merged(info, true))
		w.sandbox.god = true
		return h0 - p.hp
	# 這一招寫 x 點，打在站好的敵人身上該是多少
	var worth := func(id: String, lv: int, x: float) -> float: return x * Arts.power(lv) * p._attr(Arts.art("fist", id).tag)
	var fits := func(got: Array, id: String, lv: int, l: Array) -> bool:      # 一下一下都對得上
		if got.size() != l.size():
			return false
		for i in l.size():
			if not near.call(got[i], worth.call(id, lv, l[i]), 0.03):
				return false
		return true
	var ahead := func(e) -> float: return (e.pos - p.pos).dot(p.facing())
	var flat := func(e) -> bool: return e.root().transform.basis.y.normalized().y < 0.6      # 身體躺著、倒著，不是四腳站好
	var held_ok := func() -> float:      # 抓著的敵人離兩隻手掌多遠（到牠身體表面）
		var e = p.held
		var s := Grapples.shape(e)
		var x: Transform3D = e.root().transform
		var m: Vector3 = x.affine_inverse() * Grapples.palms(p)
		var c := Vector3(clampf(m.x, -s[3], s[3]), clampf(m.y, 0.0, s[0]), clampf(m.z, -s[2], s[2]))
		return m.distance_to(c)
	var flown := func(q: Array, l: Array) -> float:      # 被打到之後飛了幾公尺
		var calm: bool = opt.calm
		opt.calm = false
		set_up.call(q[0], q[1], q[2] if q.size() > 2 else -1)
		a.assign(put.call(l))
		var from: Array = a.map(func(e): return e.pos)
		send(q[0])
		wait.call(a, -1, true)
		wait.call(a, 24, true)
		opt.calm = calm
		var least := 99.0
		for i in a.size():
			least = minf(least, a[i].pos.distance_to(from[i]))
		return least
	var r: Array
	var away := {}

	# ---- 通用 ----
	opt.calm = true
	for q in [[1, [11, 11, 12, 12, 32]], [5, [11, 11, 12, 12, 32]], [10, [11, 11, 12, 12, 12, 12, 12, 12, 32]]]:
		r = act.call(["f-rush", q[0]], [["wolf", 1.5]])
		ok(fits.call(r[0], "f-rush", q[0], q[1]), "連環拳 %d 級：%s" % [q[0], r])
		away[q[0]] = flown.call(["f-rush", q[0]], [["wolf", 1.5]])
	ok(away[1] > 1.2 and away[5] > away[1] + 0.8, "連環拳五級該把人推得更遠：%s" % [away])
	r = act.call(["f-rush", 1], [["wolf", 5.0]])
	ok(r[0].is_empty(), "連環拳：五公尺外也打得到（%s）" % [r])
	for q in [[1, 6.4], [5, 8.4], [10, 8.4]]:
		act.call(["f-upper", q[0]], [["wolf", 1.5], ["wolf", 1.0, 1.7]], 6, {}, true)
		var top := 0.0
		for k in 30:
			wait.call(a, 1, true)
			top = maxf(top, a[0].hover)
		ok(near.call(lost.call(a[0]), worth.call("f-upper", q[0], 46)) and absf(top - q[1] * q[1] / 34.0) < 0.35 and (lost.call(a[1]) > 0.0) == (q[0] == 10), "上勾拳 %d 級：打到 %.1f 公尺高、旁邊那隻少 %.0f" % [q[0], top, lost.call(a[1])])
	for lv in [1, 5, 10]:
		away[lv] = flown.call(["f-side", lv], [["wolf", 1.8]])
		act.call(["f-side", lv], [["wolf", 1.8], ["wolf", 0.4, 1.8]])
		ok(near.call(lost.call(a[0]), worth.call("f-side", lv, 50)) and lost.call(a[1]) == 0.0, "側踢 %d 級：%.0f、旁邊那隻少 %.0f" % [lv, lost.call(a[0]), lost.call(a[1])])
		opt.calm = false
		act.call(["f-side", lv], [["wolf", 1.8]], 12)
		ok((ail.call(a[0], "stun") > 0.0 or a[0].state == "stun") == (lv == 10), "側踢 %d 級：暈眩 %s" % [lv, a[0].state])
		opt.calm = true
	ok(away[1] > 2.0 and away[5] > away[1] + 0.8, "側踢五級該踹得更遠：%s" % [away])
	for q in [[1, 1.9, [48]], [5, 3.0, [48]], [10, 3.0, [48, 38]]]:
		set_up.call("f-slip", q[0])
		a.assign(put.call([["wolf", 2.4]]))
		var home: Vector2 = p.pos
		send("f-slip")
		r = wait.call(a, 4)
		var aside: float = absf((p.pos - home).dot(Vector2(-p.facing().y, p.facing().x)))
		ok(p.inv > 0.0 and lost.call(a[0]) == 0.0, "閃身拳：閃的時候沒有無敵")
		var gone: float = p.pos.distance_to(home)
		r = wait.call(a, -1)
		ok(fits.call(r[0], "f-slip", q[0], q[2]) and absf(gone - q[1]) < 0.35, "閃身拳 %d 級：閃了 %.1f 公尺（橫 %.1f）、%s" % [q[0], gone, aside, r])

	# ---- 鑽腹 ----
	for q in [[1, -1, [26, 26, 48]], [10, -1, [26, 26, 48]], [15, -1, [26, 26, 26, 26, 48]], [10, 0, [26, 26, 48]], [10, 1, [70]], [15, 1, [106]]]:
		set_up.call("f-body", q[0], q[1])
		a.assign(put.call([["wolf", 4.0]]))
		send("f-body")
		wait.call(a, 3)
		ok(p.inv > 0.0, "鑽腹 %s：鑽的時候沒有無敵" % [q])
		r = wait.call(a, -1)
		var real: Array = q[2].map(func(x): return x * 1.25) if q[1] == 0 else q[2]      # 穿襠打的是背
		ok(fits.call(r[0], "f-body", q[0], real) and behind.call(a[0]) == (q[1] == 0) and absf(ail.call(a[0], "slow") - (6.0 if q[1] == 1 else 0.0)) < 0.6, "鑽腹 %s：%s、在背後 %s、慢 %.1f 秒" % [q, r, behind.call(a[0]), ail.call(a[0], "slow")])
		ok(p.pos.distance_to(a[0].pos) - a[0].radius < 1.4, "鑽腹 %s：沒有貼上去（差 %.1f 公尺）" % [q, p.pos.distance_to(a[0].pos)])
	for q in [[1, false], [5, true]]:
		r = act.call(["f-body", q[0]], [["wolf", 8.3]])
		ok(r[0].is_empty() != q[1], "鑽腹 %d 級：八公尺外 %s" % [q[0], r])
	opt.calm = false
	for lv in [5, 10]:
		act.call(["f-body", lv], [["wolf", 3.0]])
		ok(a[0].stun_state() == (lv == 10), "鑽腹 %d 級：%s" % [lv, a[0].state])
	opt.calm = true

	# ---- 墊步直拳 ----
	for q in [[1, -1, [48]], [10, -1, [48]], [15, -1, [48, 30]], [10, 1, [48]]]:
		r = act.call(["f-step", q[0], q[1]], [["wolf", 3.0]])
		ok(fits.call(r[0], "f-step", q[0], q[2]), "墊步直拳 %s：%s" % [q, r])
		ok((p.pos.distance_to(a[0].pos) > 3.2) == (q[1] == 1), "墊步直拳 %s：打完離牠 %.1f 公尺" % [q, p.pos.distance_to(a[0].pos)])
		ok(near.call(p.cds["f-step"][1], 3.5, 0.0), "墊步直拳冷卻 %.1f 秒" % p.cds["f-step"][1])
	for q in [[1, false], [5, true]]:
		r = act.call(["f-step", q[0]], [["wolf", 6.6]])
		ok(r[0].is_empty() != q[1], "墊步直拳 %d 級：六公尺半外 %s" % [q[0], r])
	opt.calm = false
	for q in [[5, "crouch", false], [10, "crouch", true], [10, "idle", false]]:      # 截擊：對方正在出手才會暈
		opt.act = q[1]
		act.call(["f-step", q[0]], [["wolf", 2.6]], 10)
		ok(a[0].state == "stun" == q[2], "墊步直拳 %s：%s" % [q, a[0].state])
	opt.act = "idle"
	opt.calm = true
	set_up.call("f-step", 10, 0)      # 連墊：打中才能再按，最多三次，每次都耗耐力
	a.assign(put.call([["wolf", 2.6]]))
	var spent := 0.0
	var n := 0
	for k in 5:
		if p.blocked("f-step") != "" and not p.buffs.has("paces"):
			break
		var had: float = p.st
		send("f-step")
		spent += had - p.st
		n += wait.call(a, 14)[0].size()
	ok(n == 3 and spent > 20.0, "連墊：打了 %d 下、耗了 %.0f 耐力" % [n, spent])
	set_up.call("f-step", 10, 0)
	a.assign(put.call([["wolf", 12.0]]))
	send("f-step")
	wait.call(a, 14)
	ok(not p.buffs.has("paces") and p.blocked("f-step") == "冷卻中", "連墊：沒打中也可以再按")

	# ---- 搖閃 ----
	for q in [[1, -1, 0, 42], [1, -1, 1, 84], [1, -1, 3, 168], [15, -1, 4, 210], [10, 0, 3, 101], [10, 1, 3, 168]]:
		set_up.call("f-weave", q[0], q[1])
		a.assign(put.call([["wolf", 1.6]]))
		send("f-weave")
		wait.call(a, 3)
		var hurt := 0.0
		p.st = 20.0
		p.st_t = 9.0
		p.dodge_t = 9.0      # 看破本來就會回耐力，這裡不算
		for k in q[2]:
			hurt += bash.call(a[0], {"lv": 2})
			if k + 1 < q[2]:
				wait.call(a, 6)
		var gain: float = p.st - 20.0
		var back: float = lost.call(a[0])
		r = wait.call(a, -1)
		ok(hurt == 0.0 and near.call(r[0][-1], worth.call("f-weave", q[0], q[3]), 0.03), "搖閃 %s：少了 %.0f 血、最後一拳 %s（該是 %.0f）" % [q, hurt, r, worth.call("f-weave", q[0], q[3])])
		ok(near.call(gain, 8.0 * q[2] if q[0] >= 5 else 0.0, 0.0), "搖閃 %s：回了 %.1f 耐力" % [q, gain])
		ok(near.call(back, worth.call("f-weave", q[0], 24) * q[2] if q[1] == 0 else 0.0, 0.05), "搖閃 %s：還手 %.0f" % [q, back])
	for q in [["area", {"area": true}, 1.6], ["back", {}, -1.6], ["front", {}, 1.6]]:      # 整片的、從背後來的躲不掉
		set_up.call("f-weave", 1)
		a.assign(put.call([["wolf", 1.6], ["wolf", -1.6]]))
		send("f-weave")
		wait.call(a, 4)
		ok((bash.call(a[0] if q[2] > 0.0 else a[1], q[1]) > 0.0) == (q[0] != "front"), "搖閃（%s）：該不該躲掉弄反了" % q[0])
	for q in [[10, -1, 2.0], [15, -1, 2.6], [10, 1, 1.3], [15, 1, 1.8]]:
		set_up.call("f-weave", q[0], q[1])
		a.assign(put.call([["wolf", 9.0]]))
		var home: Vector2 = p.pos
		send("f-weave")
		p.input.move = Vector2(1, 0)
		n = 0
		while p.art != "" and p.cur.has("guard"):
			wait.call(a, 1)
			n += 1
		p.input.move = Vector2.ZERO
		ok(absf(n / 30.0 - q[2]) < 0.1 and (p.pos.distance_to(home) > 1.5) == (q[1] == 1), "搖閃 %s：搖了 %.1f 秒、走了 %.1f 公尺" % [q, n / 30.0, p.pos.distance_to(home)])
	opt.calm = false
	for lv in [5, 10]:
		act.call(["f-weave", lv], [["wolf", 1.6]])
		ok(a[0].stun_state() == (lv == 10), "搖閃 %d 級：%s" % [lv, a[0].state])
	opt.calm = true

	# ---- 旋風腿 ----
	for q in [[1, -1, [26, 33.8, 60]], [10, -1, [26, 33.8, 41.6, 49.4, 60]], [15, 0, [26, 33.8, 41.6, 49.4, 48]], [15, 1, [26, 33.8, 41.6, 49.4, 74]]]:
		r = act.call(["f-spin", q[0], q[1]], [["wolf", 1.7], ["wolf", -1.7]])
		ok(fits.call(r[0], "f-spin", q[0], q[2]), "旋風腿 %s：%s" % [q, r])
		ok(r[1].size() == q[2].size() - int(q[1] == 1), "旋風腿 %s：背後那隻 %s" % [q, r[1]])
	for q in [[1, false], [5, true]]:
		r = act.call(["f-spin", q[0]], [["wolf", 1.0, 3.5]], 12)
		ok(r[0].is_empty() != q[1], "旋風腿 %d 級：旁邊三公尺多的 %s" % [q[0], r])
	act.call(["f-spin", 1], [["wolf", 2.3]], 26, {}, true)      # 往中間帶
	ok(p.pos.distance_to(a[0].pos) < 2.1, "旋風腿：沒有往中間帶（離 %.1f 公尺）" % p.pos.distance_to(a[0].pos))
	away.spin = [flown.call(["f-spin", 10], [["wolf", 1.6], ["wolf", -1.6]]), flown.call(["f-spin", 10, 0], [["wolf", 1.6], ["wolf", -1.6]])]
	ok(away.spin[1] > 2.2 and away.spin[1] > away.spin[0] + 1.2, "旋風腿（踢開）：飛了 %s 公尺" % [away.spin])
	opt.calm = false
	for q in [[10, -1, 0.0], [15, -1, 2.2], [10, 1, 2.2], [15, 1, 3.4]]:
		set_up.call("f-spin", q[0], q[1])
		a.assign(put.call([["wolf", 1.7]]))
		send("f-spin")
		while p.art != "" and p.cur.get("pose", "") != "lurch":
			wait.call(a, 1)
		ok(p.art == "f-spin", "旋風腿 %s：轉完沒有站不穩" % [q])
		var lie: float = lying.call(a[0])
		ok(lie < 1.0 if q[2] == 0.0 else absf(lie - q[2]) < 0.6, "旋風腿 %s：躺了 %.1f 秒" % [q, lie])
	opt.calm = true
	set_up.call("f-spin", 1)      # 站不穩的時候什麼都不能做
	a.assign(put.call([["wolf", 9.0]]))
	send("f-spin")
	while p.art != "" and p.cur.get("pose", "") != "lurch":
		wait.call(a, 1)
	p.input.roll = 0.2
	n = 0
	while p.art == "f-spin":
		p.input.roll = 0.2
		wait.call(a, 1)
		n += 1
	p.input.roll = 0.0
	ok(n >= 12, "旋風腿：站不穩才 %d 格就能翻滾" % n)

	# ---- 百裂 ----
	for q in [[1, -1, 20, 92], [10, -1, 30, 92], [15, -1, 30, 138], [15, 2, 50, 138]]:
		r = act.call(["f-hundred", q[0], q[1]], [["wolf", 3.0], ["wolf", 1.0, 3.0]])
		ok(r[0].size() == q[2] + 1 + int(q[1] == 2) and near.call(r[0][q[2]], worth.call("f-hundred", q[0], q[3]), 0.03) and r[1].is_empty(), "百裂 %s：%d 下，最後一拳 %d、旁邊那隻 %s" % [q, r[0].size(), r[0][mini(q[2], r[0].size() - 1)] if not r[0].is_empty() else 0, r[1]])
	for q in [[1, false], [5, true]]:
		r = act.call(["f-hundred", q[0]], [["wolf", 12.4]])
		ok(r[0].is_empty() != q[1], "百裂 %d 級：十二公尺外 %d 下" % [q[0], r[0].size()])
	set_up.call("f-hundred", 1)
	a.assign(put.call([["wolf", 2.0], ["wolf", 0.0, 1.6]]))
	send("f-hundred")
	wait.call(a, 30)
	ok(bash.call(a[1]) > 0.0 and p.art == "f-hundred", "百裂：旁邊的打不到我，或一碰就斷（%s）" % p.art)
	for q in [[15, -1, false], [15, 2, true]]:      # 覺醒：打進岩壁裡
		set_up.call("f-hundred", q[0], q[1], {}, -8.0)      # 前面不遠就是岩壁
		a.assign(put.call([["wolf", 1.8]]))
		send("f-hundred")
		r = wait.call(a, -1, true)
		r[0].append_array(wait.call(a, 45, true)[0])
		ok(r[0].any(func(v): return near.call(v, worth.call("f-hundred", 15, 60 + 130 * 1.5), 0.03)) == q[2], "百裂 %s：撞上岩壁 %s" % [q, r[0].slice(-4)])

	# ---- 破甲拳 ----
	for q in [[1, -1, 100, 6.0], [10, -1, 100, 10.0], [10, 0, 100, 10.0], [10, 1, 150, 3.0]]:
		r = act.call(["f-crack", q[0], q[1]], [["wolf", 1.7], ["wolf", 4.4], ["wolf", 1.7, 1.6]], 16)
		ok(fits.call(r[0], "f-crack", q[0], [q[2]]) and absf(ail.call(a[0], "crack") - q[3]) < 0.4, "破甲拳 %s：%s、破甲 %.1f 秒" % [q, r, ail.call(a[0], "crack")])
		ok(r[2].is_empty() and fits.call(r[1], "f-crack", q[0], [70] if q[1] == 0 else []) and has.call(a[1], "crack") == (q[1] == 0), "破甲拳 %s：後面那隻 %s、旁邊那隻 %s" % [q, r[1], r[2]])
	r = act.call(["f-crack", 15], [["wolf", 1.7], ["wolf", 1.7, 1.6]], 16)
	ok(fits.call(r[1], "f-crack", 15, [16]) and absf(ail.call(a[1], "crack") - 3.0) < 0.4, "破甲拳十五級：旁邊那隻 %s、破甲 %.1f 秒" % [r[1], ail.call(a[1], "crack")])
	for q in [[1, false], [5, true]]:
		r = act.call(["f-crack", q[0]], [["wolf", 4.6]])
		ok(r[0].is_empty() != q[1], "破甲拳 %d 級：四公尺半外 %s" % [q[0], r])

	# ---- 震地拳 ----
	for q in [[1, 4.6, false], [5, 4.6, true]]:
		r = act.call(["f-ground", q[0]], [["wolf", 1.5], ["wolf", -1.8], ["wolf", 0.6, q[1]], ["bat", 1.5, 1.0]])
		ok(fits.call(r[0], "f-ground", q[0], [108]) and r[1].size() == 1 and (r[2].size() == 1) == q[2] and r[3].is_empty(), "震地拳 %d 級：%s" % [q[0], r])
	r = act.call(["f-ground", 10, 0], [["wolf", 1.8], ["wolf", 8.6], ["wolf", 0.4, 2.6]])
	ok(fits.call(r[0], "f-ground", 10, [108]) and r[1].size() == 1 and r[2].is_empty(), "震地拳（裂地）：%s" % [r])
	r = act.call(["f-ground", 10, 1], [["wolf", 1.5], ["wolf", -1.8]])
	ok(fits.call(r[0], "f-ground", 10, [76, 76]) and r[1].size() == 2, "震地拳（餘震）：%s" % [r])
	act.call(["f-ground", 15], [["wolf", 1.5]], 16)
	ok(absf(ail.call(a[0], "crack") - 4.0) < 0.4, "震地拳十五級：破甲 %.1f 秒" % ail.call(a[0], "crack"))
	opt.calm = false
	for q in [[1, 1.6], [10, 2.8]]:
		act.call(["f-ground", q[0]], [["wolf", 1.5]], 14, {}, true)
		var up := 0.0
		for k in 20:
			wait.call(a, 1, true)
			up = maxf(up, a[0].hover)
		act.call(["f-ground", q[0]], [["wolf", 1.5]], 14, {}, true)
		away[q[0]] = lying.call(a[0])
		ok(up > 0.35, "震地拳 %d 級：只掀到 %.1f 公尺高" % [q[0], up])
	ok(away[10] > away[1] + 0.9, "震地拳十級該暈得更久：%s" % [away])
	opt.calm = true

	# ---- 沉肩 ----
	for q in [[1, -1, 0, 56, 20.0], [1, -1, 1, 156, 20.0], [5, -1, 1, 156, 16.0], [10, 1, 3, 356, 16.0]]:
		set_up.call("f-brace", q[0], q[1])
		a.assign(put.call([["wolf", 1.6]]))
		send("f-brace")
		wait.call(a, 4)
		var ache := []
		for k in q[2]:
			ache.append(bash.call(a[0], {"lv": 2}))
			ok(p.art == "f-brace", "沉肩 %s：挨第 %d 下就斷了" % [q, k + 1])
			if k + 1 < q[2]:
				wait.call(a, 6)
		r = wait.call(a, -1)
		ok(fits.call(r[0], "f-brace", q[0], [q[3]]) and ache.all(func(v): return near.call(v, q[4], 0.0)), "沉肩 %s：扣了 %s、還了 %s" % [q, ache, r])
	set_up.call("f-brace", 1)
	a.assign(put.call([["wolf", 1.6]]))
	send("f-brace")
	wait.call(a, 4)
	bash.call(a[0], {"lv": 3})
	ok(p.art == "", "沉肩：三級的重擊也撐住了")
	for q in [[10, -1, 1.2], [15, -1, 2.2], [10, 1, 2.0], [15, 1, 3.0]]:
		set_up.call("f-brace", q[0], q[1])
		a.assign(put.call([["wolf", 9.0]]))
		send("f-brace")
		n = 0
		while p.art != "" and p.cur.has("guard"):
			wait.call(a, 1)
			n += 1
		ok(absf(n / 30.0 - q[2]) < 0.1, "沉肩 %s：撐了 %.1f 秒" % [q, n / 30.0])
	opt.calm = false
	for lv in [5, 10]:
		set_up.call("f-brace", lv)
		a.assign(put.call([["wolf", 1.6]]))
		send("f-brace")
		wait.call(a, 4)
		bash.call(a[0])
		wait.call(a, -1)
		ok(a[0].stun_state() == (lv == 10), "沉肩 %d 級：還完牠 %s" % [lv, a[0].state])
	opt.calm = true
	for q in [["f-ground", true, 1, 10, 1.8], ["f-ground", true, 3, 10, 2.0], ["f-body", true, 1, 10, 1.0], ["f-ground", false, 1, 10, 1.0]]:      # 借勁：存到下一記重拳，過了八秒就散
		set_up.call("f-brace", q[3], 0)
		grow().stage[q[0]] = q[3]
		grow().stage["f-bracex"] = 1
		grow().touch()
		a.assign(put.call([["wolf", 1.5]]))
		send("f-brace")
		wait.call(a, 4)
		bash.call(a[0], {"dmg": 20.0 if q[2] == 1 else 60.0})
		r = wait.call(a, -1)
		ok(r[0].is_empty() and p.buffs.has("loan"), "借勁：還是打出去了（%s、%s）" % [r, p.buffs])
		if not q[1]:
			for k in 245:
				wait.call(a, 1)
		r = shoot.call(q[0], a)
		ok(near.call(100.0 * r[0][0] / worth.call(q[0], q[3], 108 if q[0] == "f-ground" else 26), 100.0 * q[4], 0.03) and p.buffs.has("loan") == (q[0] == "f-body"), "借勁 %s：%s、%s" % [q, r, p.buffs])

	# ---- 寸勁 ----
	for q in [[1, -1, 1.7, 156], [1, -1, 3.8, 0], [10, 1, 4.6, 125], [10, 0, 1.7, 78]]:
		r = act.call(["f-inch", q[0], q[1]], [["wolf", q[2]], ["wolf", q[2], 1.6]], 16)
		ok(fits.call(r[0].slice(0, 1), "f-inch", q[0], [q[3]] if q[3] > 0 else []) and r[1].is_empty(), "寸勁 %s：%s" % [q, r])
	away.fly = [flown.call(["f-inch", 1], [["wolf", 1.7]]), flown.call(["f-inch", 5], [["wolf", 1.7]]), flown.call(["f-inch", 10, 0], [["wolf", 1.7]])]
	ok(away.fly[0] > 3.0 and away.fly[1] > away.fly[0] + 1.5 and away.fly[2] < 1.0, "寸勁：飛了 %s 公尺" % [away.fly])
	for q in [[10, 156], [15, 178]]:      # 透體：一秒後才炸
		r = act.call(["f-inch", q[0], 0], [["wolf", 1.7]], 30)
		ok(r[0].size() == 1, "透體 %d 級：不到一秒就炸了（%s）" % [q[0], r])
		r = wait.call(a, 16)
		ok(fits.call(r[0], "f-inch", q[0], [q[1]]), "透體 %d 級：炸開 %s" % [q[0], r])
	for lv in [5, 10]:      # 撞到別人
		set_up.call("f-inch", lv)
		opt.calm = false
		a.assign(put.call([["wolf", 1.7], ["wolf", 4.4]]))
		send("f-inch")
		wait.call(a, 24, true)
		ok(lost.call(a[1]) > 50.0 and (lying.call(a[1]) > 1.0) == (lv == 10), "寸勁 %d 級：被撞到的少了 %.0f、%s" % [lv, lost.call(a[1]), a[1].state])
	for lv in [10, 15]:      # 撞上岩壁
		set_up.call("f-inch", lv, -1, {}, -10.0)
		a.assign(put.call([["wolf", 1.7]]))
		send("f-inch")
		opt.calm = true
		r = wait.call(a, 30, true)
		ok(r[0].any(func(v): return near.call(v, worth.call("f-inch", lv, 44 + 80 * 1.5), 0.03)), "寸勁 %d 級：撞上岩壁沒有更痛（%s）" % [lv, r])
		opt.calm = false
		set_up.call("f-inch", lv, -1, {}, -10.0)
		a.assign(put.call([["wolf", 1.7]]))
		send("f-inch")
		wait.call(a, 30, true)
		away[lv] = lying.call(a[0])
	ok(away[15] > away[10] + 0.8, "寸勁：撞上岩壁暈了 %s 秒" % [away])
	opt.calm = true

	# ---- 一拳 ----
	for q in [[1, 3.0], [10, 2.5]]:
		set_up.call("f-one", q[0])
		a.assign(put.call([["wolf", 1.8], ["wolf", 1.8, 1.1], ["wolf", 4.6]]))
		send("f-one")
		n = 0
		while lost.call(a[0]) == 0.0 and n < 150:
			wait.call(a, 1)
			n += 1
		ok(absf(n / 30.0 - q[1] - 0.15) < 0.15 and near.call(lost.call(a[0]), worth.call("f-one", q[0], 560), 0.03) and lost.call(a[1]) + lost.call(a[2]) == 0.0, "一拳 %d 級：%.1f 秒後打出 %.0f，別隻少 %.0f" % [q[0], n / 30.0, lost.call(a[0]), lost.call(a[1]) + lost.call(a[2])])
	r = act.call(["f-one", 1], [["wolf", 3.6]])
	ok(fits.call(r[0].slice(0, 1), "f-one", 1, [560]), "一拳：三公尺半，踏一步還打不到（%s）" % [r])
	r = act.call(["f-one", 1], [["wolf", 7.0]])
	ok(r[0].is_empty(), "一拳：打空了還是打到 %s" % [r])
	for q in [[1, 20.0], [5, 13.0]]:      # 五級：準備的時候少受 35%
		set_up.call("f-one", q[0])
		a.assign(put.call([["wolf", 1.8]]))
		send("f-one")
		wait.call(a, 30)
		var ache: float = bash.call(a[0], {"lv": 2})
		ok(near.call(ache, q[1], 0.0) and p.art == "f-one", "一拳 %d 級：準備時挨打扣 %.1f（%s）" % [q[0], ache, p.art])
	for q in [[10, false], [15, true]]:      # 十五級：最後一秒也對得準
		set_up.call("f-one", q[0])
		a.assign(put.call([["wolf", 1.8]]))
		send("f-one")
		wait.call(a, 50)
		a[0].pos = p.pos + p.facing().rotated(2.2) * 1.8
		wait.call(a, -1)
		ok((lost.call(a[0]) > 0.0) == q[1], "一拳 %d 級：最後一秒繞到旁邊，少了 %.0f" % [q[0], lost.call(a[0])])
	set_up.call("f-one", 15, 2)      # 覺醒：拳頭停住，一秒後前面整片塌下去
	a.assign(put.call([["wolf", 1.8], ["wolf", 9.0, 2.0], ["wolf", 5.0, -2.4], ["wolf", 5.0, 4.4], ["wolf", -2.0], ["bat", 5.0]]))
	send("f-one")
	r = wait.call(a, 100)
	ok(r.all(func(l): return l.is_empty()) and f.grapples.sinks.size() == 1, "一拳覺醒：拳頭停下來就打到了（%s）" % [r])
	r = wait.call(a, 30)
	ok(range(3).all(func(i): return fits.call(r[i], "f-one", 15, [470])) and r[3].is_empty() and r[4].is_empty() and r[5].is_empty(), "一拳覺醒：塌下去 %s" % [r])

	# ---- 抓投：抓著的時候兩隻手真的貼在牠身上，摔下去側躺著 ----
	# 看著抓投一格一格做完：手離牠身體最遠幾公尺、有沒有倒過來、摔完躺著沒有
	var grips := func(q: Array, kind: String, d: float) -> Dictionary:
		set_up.call(q[0], q[1], q[2] if q.size() > 2 else -1)
		a.assign(put.call([[kind, d]]))
		var o := {"far": 0.0, "had": false, "lie": false, "low": 9.0, "n": 0}
		send(q[0])
		var after := 0
		for k in 400:
			after += int(p.art == "" and k > 5)
			if after > 25:      # 丟出去的還要飛一會兒
				break
			tick()
			if p.held == a[0] and p.cur.has("clasp") and p.t > 0.16 and not p.cur.clasp in ["side", "back"]:
				o.far = maxf(o.far, held_ok.call())
				o.n += 1
			if p.held == a[0]:
				o.had = true
				var s := Grapples.shape(a[0])
				var x: Transform3D = a[0].root().transform
				for c in [Vector3(0, s[0], 0), Vector3(0, s[1], 0), Vector3(0, s[1], s[2]), Vector3(0, s[1], -s[2])]:
					o.low = minf(o.low, (x * c).y - Forest.height((x * c).x, (x * c).z))
			if p.held == null and o.had and a[0].hover < 0.05 and a[0].stun_state():
				o.lie = o.lie or flat.call(a[0])
		return o
	for q in [["f-throw", 10], ["f-throw", 10, 0], ["f-throw", 10, 1], ["f-tackle", 10, 0], ["f-swing", 10], ["f-swing", 10, 0], ["f-swing", 10, 1], ["f-toss", 10], ["f-drop", 10], ["f-drop", 15, 2], ["f-lock", 10], ["f-lock", 10, 0], ["f-choke", 10], ["f-forge", 10], ["f-forge", 15, 2]]:
		for kind in ["wolf", "boar"]:
			if q[0] == "f-choke" and kind == "boar":      # 野豬爬得上去，走另一套
				continue
			var o: Dictionary = grips.call(q, kind, 2.4)
			ok(o.far < 0.30 and o.low > -0.30 and (q[0] == "f-lock" or o.n > 2), "%s 抓著%s：手離牠 %.2f 公尺、陷進地裡 %.2f 公尺（%d 格）" % [q, kind, o.far, -o.low, o.n])
			ok(q[0] in ["f-toss"] or o.lie, "%s：%s摔完沒有躺著（%s）" % [q, kind, o])
	for id in ["f-throw", "f-swing", "f-toss", "f-lock", "f-drop", "f-forge", "f-choke", "f-tackle"]:      # 抓空會站不穩，這時候什麼都不能做
		set_up.call(id, 1)
		a.assign(put.call([["wolf", 13.0]]))
		send(id)
		while p.art != "" and not p.cur.get("pose", "") in ["lurch", "sprawl"]:
			wait.call(a, 1)
		n = 0
		while p.art == id:
			p.input.roll = 0.2
			wait.call(a, 1)
			n += 1
		p.input.roll = 0.0
		ok(n >= (26 if id == "f-tackle" else 13), "%s：抓空只站不穩 %d 格" % [id, n])

	# ---- 抓投 ----
	for q in [[1, -1, [100], 1], [10, -1, [100], 1], [10, 0, [70, 70], 2]]:
		r = act.call(["f-throw", q[0], q[1]], [["wolf", 2.0], ["wolf", 1.2, 1.9]])      # 旁邊那隻面向我，震波從牠背後來
		ok(fits.call(r[0], "f-throw", q[0], q[2]) and r[1].size() >= 1 and near.call(r[1][0], worth.call("f-throw", q[0], q[2][0] * 0.6 * 1.25), 0.03), "抓投 %s：%s" % [q, r])
	for q in [[1, 6.0, false], [5, 6.0, true]]:
		r = act.call(["f-throw", q[0]], [["wolf", q[1]]])
		ok(r[0].is_empty() != q[2], "抓投 %d 級：六公尺外 %s" % [q[0], r])
	for q in [[5, 0], [10, 1]]:
		r = act.call(["f-throw", q[0]], [["wolf", 2.0], ["wolf", 1.2, 3.5]])
		ok(r[1].size() == q[1], "抓投 %d 級：四公尺外震到 %s" % [q[0], r[1]])
	opt.calm = false
	for q in [[10, 2.0], [15, 3.0]]:
		set_up.call("f-throw", q[0])
		a.assign(put.call([["wolf", 2.0]]))
		send("f-throw")
		while p.art != "" and lost.call(a[0]) == 0.0:
			tick()
		away[q[0]] = lying.call(a[0])
		ok(absf(away[q[0]] - q[1]) < 0.4, "抓投 %d 級：躺了 %.1f 秒" % [q[0], away[q[0]]])
	opt.calm = true
	set_up.call("f-throw", 10, 0)      # 連摔：第二次往反方向
	a.assign(put.call([["wolf", 2.0]]))
	var side := []
	var face: Vector2 = p.facing()
	send("f-throw")
	for k in 90:
		var h0: float = a[0].hp
		tick()
		if a[0].hp < h0:
			side.append(signf((a[0].pos - p.pos).dot(face)))
	ok(side == [1.0, -1.0], "連摔：兩次摔的方向 %s" % [side])
	set_up.call("f-throw", 10, 1)      # 過肩：往身後丟，砸倒後面的，前面的沒事
	a.assign(put.call([["wolf", 1.8], ["wolf", -3.6], ["wolf", 3.6]]))
	send("f-throw")
	wait.call(a.slice(1), 50, false)
	ok(ahead.call(a[0]) < -2.0 and lost.call(a[1]) > 60.0 and lost.call(a[2]) == 0.0, "過肩：丟到 %.1f 公尺、後面少 %.0f、前面少 %.0f" % [ahead.call(a[0]), lost.call(a[1]), lost.call(a[2])])
	for q in [[1, 2.2], [15, 3.0]]:      # 頭目：抱腿撞兩下膝蓋，八秒內撞兩次就倒
		set_up.call("f-throw", q[0])
		a.assign(put.call([["bear", 2.8]]))
		r = shoot.call("f-throw", a)
		ok(fits.call(r[0], "f-throw", q[0], [40, 46]) and not a[0].stun_state() and a[0].hover == 0.0, "抓投頭目 %d 級：%s、%s" % [q[0], r, a[0].state])
		p.cds.clear()
		opt.calm = false
		shoot.call("f-throw", a)
		ok(a[0].stun_state(), "抓投頭目 %d 級：撞兩次還沒倒（%s）" % [q[0], a[0].state])
		opt.calm = true

	# ---- 擒抱 ----
	for v in [1.0, 2.5, 4.0]:      # 就在面前、但是一直往後退的，也要撲得到
		set_up.call("f-tackle", 1)
		var back = put.call([["wolf", 1.7]])[0]
		p.press("f-tackle")
		var got := false
		for i in 16:
			if p.held != back:
				back.pos += Vector2(p.dir) * v / 30.0
				back.set_state("roam")
				back.cd = 5.0
			tick()
			got = got or p.held == back
		ok(got, "擒抱：狼在面前每秒退 %.1f 公尺，就撲空了" % v)
		tick(90)
		clean("f-tackle")
	for q in [[1, -1, [26, 84]], [15, -1, [26, 56, 84]], [10, 0, [26, 84]], [10, 1, [26, 22, 22, 22, 22, 22, 22, 44]]]:
		r = act.call(["f-tackle", q[0], q[1]], [["wolf", 5.0], ["wolf", 5.0, 3.4]])
		ok(fits.call(r[0], "f-tackle", q[0], q[2]), "擒抱 %s：%s" % [q, r])
		ok(q[1] >= 0 or r[1].size() == int(q[0] >= 10), "擒抱 %s：旁邊震到 %s" % [q, r[1]])
	for q in [[1, 9.6, false], [5, 9.6, true]]:
		set_up.call("f-tackle", q[0], -1, {}, 4.0)
		a.assign(put.call([["wolf", q[1]]]))
		r = shoot.call("f-tackle", a)
		ok(r[0].is_empty() != q[2], "擒抱 %d 級：十公尺外 %s" % [q[0], r])
	set_up.call("f-tackle", 10, 0, {}, 4.0)
	a.assign(put.call([["wolf", 4.0]]))
	var from: Vector2 = a[0].pos
	shoot.call("f-tackle", a)
	var ran: float = p.pos.distance_to(from)
	ok(ran > 4.0, "推行：只推了 %.1f 公尺" % ran)
	set_up.call("f-tackle", 10, 0, {}, -8.0)      # 推行：推到岩壁上痛一倍
	a.assign(put.call([["wolf", 3.0]]))
	r = shoot.call("f-tackle", a)
	ok(fits.call(r[0], "f-tackle", 10, [26, 168]), "推行：撞上岩壁 %s（平常推了 %.1f 公尺）" % [r, ran])
	set_up.call("f-tackle", 10, 1)      # 騎乘：誰都打得斷
	a.assign(put.call([["wolf", 3.0], ["wolf", 3.0, 1.6]]))
	send("f-tackle")
	while p.art != "" and p.cur.get("pose", "") != "straddle":
		wait.call(a, 1)
	wait.call(a, 4)
	bash.call(a[1])
	ok(p.art == "" and p.held == null, "騎乘：一級的攻擊打不斷")
	set_up.call("f-tackle", 1)
	a.assign(put.call([["bear", 4.5]]))
	a[0].poise = 0.0
	send("f-tackle")
	var tilt := 0.0
	for k in 60:
		if p.art == "":
			break
		tick()
		tilt = maxf(tilt, a[0].poise)
	ok(near.call(lost.call(a[0]), worth.call("f-tackle", 1, 26 + 30 + 52), 0.04) and tilt > 150.0 or a[0].stun_state(), "擒抱頭目：%.0f、失衡累積 %.0f" % [lost.call(a[0]), tilt])

	# ---- 旋投 ----
	for q in [[1, -1, 50], [10, -1, 50], [10, 1, 35]]:
		set_up.call("f-swing", q[0], q[1])
		a.assign(put.call([["wolf", 2.0], ["wolf", 0.8, 2.2], ["wolf", -1.2]]))
		send("f-swing")
		n = 0
		var spun := 0.0
		var was: Vector2 = p.dir
		var fell := false
		var out := []
		var swept := []      # 旁邊那隻被掃到的時間：同一隻隔一會兒才會再被掃到
		while p.art != "":
			opt.calm = false
			var h0: float = a[0].hp
			var h1: float = a[1].hp
			wait.call(a.slice(1), 1)
			if a[1].hp < h1 and p.cur.has("whirl"):
				swept.append(p.t)
			if a[0].hp < h0:
				out.append(roundi(h0 - a[0].hp))
			opt.calm = true
			fell = fell or a[1].state == "stun"
			if p.cur.has("whirl"):
				n += 1
				spun += absf(was.angle_to(p.dir))
			was = p.dir
		ok(near.call(spun / TAU * 10.0, 30.0 if q[0] == 1 else 50.0, 0.08), "旋投 %s：轉了 %.1f 圈" % [q, spun / TAU])
		ok(lost.call(a[1]) > 50.0 and lost.call(a[2]) > 50.0 and fell == (q[1] == 1), "旋投 %s：旁邊的少了 %.0f、%.0f，跌倒 %s" % [q, lost.call(a[1]), lost.call(a[2]), fell])
		ok(near.call(out[0], worth.call("f-swing", q[0], q[2] * 1.5), 0.03) and near.call(out[1], worth.call("f-swing", q[0], (60 if q[1] < 1 else 42) * 1.5), 0.03), "旋投 %s：丟出去 %s" % [q, out])
		ok(swept.size() > 1 and range(1, swept.size()).all(func(i): return swept[i] - swept[i - 1] > 0.33), "旋投 %s：掃到旁邊的時間 %s" % [q, swept])
		wait.call(a, 30, true)
		away[[q[0], q[1]]] = p.pos.distance_to(a[0].pos)
	ok(away[[1, -1]] > 4.5 and away[[10, -1]] > away[[1, -1]] + 1.0, "旋投：丟了 %.1f、%.1f 公尺" % [away[[1, -1]], away[[10, -1]]])
	opt.calm = false
	for lv in [10, 15]:      # 被砸中的
		set_up.call("f-swing", lv)
		a.assign(put.call([["wolf", 2.0]]))
		send("f-swing")
		while p.art != "" and p.cur.get("anim", "") != "palm":
			wait.call(a, 1)
		var x = w.add_enemy(w.make_enemy("wolf", p.pos + p.dir * 4.6, 0))
		x.max_hp = 99999.0
		x.hp = 99999.0
		wait.call([x], 22)
		ok(lost.call(x) > 60.0 and (lying.call(x) > 1.0) == (lv == 15), "旋投 %d 級：被砸中的少了 %.0f" % [lv, lost.call(x)])
	opt.calm = true
	set_up.call("f-swing", 10, 0)      # 鏈球：邊轉邊走
	a.assign(put.call([["wolf", 2.0]]))
	send("f-swing")
	while p.art != "" and not p.cur.has("whirl"):
		tick()
	var here: Vector2 = p.pos
	p.input.move = Vector2(1, 0)
	n = 0
	while p.art != "" and p.cur.has("whirl"):
		tick()
		n += 1
	p.input.move = Vector2.ZERO
	ok(p.pos.distance_to(here) > 3.0 and n / 30.0 > 2.3, "鏈球：走了 %.1f 公尺、轉了 %.1f 秒" % [p.pos.distance_to(here), n / 30.0])
	set_up.call("f-swing", 1)      # 轉的時候照樣會挨打，但是不會斷
	a.assign(put.call([["wolf", 2.0], ["wolf", 9.0]]))
	send("f-swing")
	while p.art != "" and not p.cur.has("whirl"):
		tick()
	tick(6)
	ok(bash.call(a[1]) > 0.0 and p.art == "f-swing", "旋投：轉的時候打不到我，或一碰就斷")
	for q in [[1, 86], [10, 112]]:
		set_up.call("f-swing", q[0])
		a.assign(put.call([["bear", 2.8]]))
		r = shoot.call("f-swing", a)
		ok(behind.call(a[0]) and r[0].size() == 1 and near.call(r[0][0], worth.call("f-swing", q[0], q[1]) * 1.25, 0.12), "旋投頭目 %d 級：%s、在背後 %s" % [q[0], r, behind.call(a[0])])

	# ---- 拋接 ----
	for q in [[1, -1, 60, 195], [5, -1, 90, 195], [10, 0, 90, 156], [10, 1, 90, 123]]:      # 離地的、抓著的都站不穩，多五成
		var top := 0.0
		for how in ["late", "early", "good"]:
			set_up.call("f-toss", q[0], q[1])
			a.assign(put.call([["wolf", 2.0], ["wolf", 1.2, 3.7]]))
			send("f-toss")
			while p.art == "f-toss" and not p.buffs.has("falling"):
				wait.call(a.slice(1), 1)
			ok(p.buffs.has("falling"), "拋接 %s：沒有拋上去" % [q])
			var h0: float = lost.call(a[0])
			ok(near.call(h0, worth.call("f-toss", q[0], 54), 0.05), "拋接 %s：拋的那一下 %.0f" % [q, h0])
			n = 0
			while a[0].hover > 0.0 and n < 90 and (how == "late" or how == "early" and n < 9 or how == "good" and (n < 9 or a[0].hover > 2.2 or w.ails.of[a[0]].lv > 0.0)):
				wait.call(a.slice(1), 1)
				n += 1
				top = maxf(top, a[0].hover)
			if how == "late":
				tick(2)
				ok(near.call(lost.call(a[0]) - h0, worth.call("f-toss", q[0], q[2]), 0.05) and not p.buffs.has("falling"), "拋接 %s：自己摔下來 %.0f" % [q, lost.call(a[0]) - h0])
				continue
			send("f-toss")
			var got := false
			for k in 90:
				if p.art == "":
					break
				wait.call(a.slice(1), 1)
				got = got or p.held == a[0]
			wait.call(a.slice(1), 24)
			var gain: float = lost.call(a[0]) - h0
			ok(got == (how == "good" or q[1] == 0), "拋接 %s（%s）：接到 %s" % [q, how, got])
			ok(not got or q[1] == 1 or near.call(gain, worth.call("f-toss", q[0], q[3]), 0.05), "拋接 %s（%s）：接住之後 %.0f" % [q, how, gain])
			ok(not got or q[1] != 1 or p.pos.distance_to(a[0].pos) > 4.0 and gain > worth.call("f-toss", q[0], 123 + 40), "拋接 %s：踢了 %.1f 公尺、%.0f" % [q, p.pos.distance_to(a[0].pos), gain])
			ok(q[1] == 1 or how == "early" and q[1] != 0 or (lost.call(a[1]) > 0.0) == (q[0] == 10), "拋接 %s：旁邊震到 %.0f" % [q, lost.call(a[1])])
		away[q] = top
	ok(away[[5, -1, 90, 195]] > away[[1, -1, 60, 195]] + 1.0, "拋接五級該拋得更高：%s" % [away])
	for q in [[10, false], [15, true]]:      # 十五級：三公尺多就接得到
		set_up.call("f-toss", q[0])
		a.assign(put.call([["wolf", 2.0]]))
		send("f-toss")
		while p.art == "f-toss" and not p.buffs.has("falling"):
			tick()
		while w.ails.of[a[0]].lv > 0.0:
			tick()
		tick(5)
		send("f-toss")
		var got := false
		for k in 20:
			got = got or p.held != null
			tick()
		ok(got == q[1], "拋接 %d 級：剛往下掉就按，接到 %s" % [q[0], got])
	for how in ["early", "good", "late"]:      # 頭目：頂下巴，再按一次撞膝蓋
		set_up.call("f-toss", 1)
		a.assign(put.call([["bear", 2.8]]))
		send("f-toss")
		while p.art == "f-toss" and not p.buffs.has("falling"):
			wait.call(a, 1)
		var h0: float = lost.call(a[0])
		ok(near.call(h0, worth.call("f-toss", 1, 56), 0.05) and a[0].hover == 0.0, "拋接頭目：頂下巴 %.0f" % h0)
		if how == "late":
			wait.call(a, 40)
			ok(p.blocked("f-toss") == "冷卻中", "拋接頭目：太晚了還按得下去")
			continue
		if how == "good":
			wait.call(a, 8)
		send("f-toss")
		wait.call(a, -1)
		ok(near.call(lost.call(a[0]) - h0, worth.call("f-toss", 1, 110) if how == "good" else 0.0, 0.05), "拋接頭目（%s）：撞膝蓋 %.0f" % [how, lost.call(a[0]) - h0])
	for far in [1.0, 5.0]:      # 走遠了就接不到，連跳上去接也一樣
		set_up.call("f-toss", 10, 0)
		a.assign(put.call([["wolf", 2.0]]))
		send("f-toss")
		while p.art == "f-toss" and not p.buffs.has("falling"):
			tick()
		tick(12)
		p.pos = a[0].pos - p.dir * far
		send("f-toss")
		var got := false
		for k in 10:
			got = got or p.held != null
			tick()
		ok(got == (far < 2.0), "拋接：離 %.0f 公尺，接到 %s" % [far, got])

	# ---- 天墜投 ----
	for q in [[1, -1, 230, 3.8], [5, -1, 230, 5.4], [10, -1, 270, 5.4], [15, -1, 270, 5.4], [15, 2, 270, 6.0]]:
		set_up.call("f-drop", q[0], q[1])
		a.assign(put.call([["wolf", 5.0], ["wolf", 10.9]]))      # 牠落在六公尺多的地方，這一隻在正後方五公尺
		send("f-drop")
		var top := 0.0
		var fell := false
		while p.art != "":
			wait.call(a.slice(1), 1)
			top = maxf(top, p.y - Forest.height(p.pos.x, p.pos.y))
			fell = fell or a[1].stun_state()
		away[q] = top
		tick(6)
		var gain: float = lost.call(a[0])
		ok(gain > worth.call("f-drop", q[0], q[2] * 1.5) * 0.97 and (q[1] == 2 or gain < worth.call("f-drop", q[0], q[2] * 1.5) * 1.6), "天墜投 %s：%.0f（該是 %.0f）" % [q, gain, worth.call("f-drop", q[0], q[2])])
		ok((lost.call(a[1]) > 0.0) == (q[0] >= 5), "天墜投 %s：旁邊五公尺的少了 %.0f" % [q, lost.call(a[1])])
	ok(away[[10, -1, 270, 5.4]] > away[[1, -1, 230, 3.8]] + 0.8 and away[[15, 2, 270, 6.0]] > away[[10, -1, 270, 5.4]] + 1.5, "天墜投：跳了多高 %s" % [away])
	for q in [[10, 1.0], [15, 2.4]]:      # 十五級：四周的敵人全部跌倒（震波本來就會暈一下）
		set_up.call("f-drop", q[0])
		a.assign(put.call([["wolf", 5.0], ["wolf", 4.0, 3.4]]))
		opt.calm = true
		send("f-drop")
		wait.call(a.slice(1), -1)
		opt.calm = false
		away[q[0]] = lying.call(a[1])
	set_up.call("f-drop", 1, -1, {}, -14.6)      # 旁邊有岩壁：跳不高也摔得輕
	a.assign(put.call([["wolf", 1.0]]))
	send("f-drop")
	var low := 0.0
	while p.art != "":
		tick()
		low = maxf(low, p.y - Forest.height(p.pos.x, p.pos.y))
	ok(low < away[[1, -1, 230, 3.8]] - 1.0 and lost.call(a[0]) < worth.call("f-drop", 1, 345) * 0.75, "天墜投：岩壁旁邊跳了 %.1f 公尺、%.0f" % [low, lost.call(a[0])])
	opt.calm = true
	for q in [[1, -1, 200], [10, -1, 235], [15, 2, 235]]:
		set_up.call("f-drop", q[0], q[1])
		a.assign(put.call([["bear", 5.0]]))
		r = shoot.call("f-drop", a)
		ok(r[0].any(func(v): return v > worth.call("f-drop", q[0], q[2]) * 0.9) and a[0].hover == 0.0, "天墜投頭目 %s：%s" % [q, r])

	# ---- 關節鎖 ----
	for q in [[1, -1, [28, 28, 28, 44], 6.0, 0.0], [5, -1, [28, 28, 28, 44], 8.0, 0.0], [10, -1, [28, 28, 28, 28, 28, 44], 8.0, 0.0], [15, -1, [28, 28, 28, 28, 28, 44], 8.0, 6.0], [10, 0, [28, 44], 8.0, 0.0], [10, 1, [28, 28, 28, 28, 28, 44], 8.0, 0.0]]:
		for kind in ["wolf", "bear"]:
			set_up.call("f-lock", q[0], q[1])
			a.assign(put.call([[kind, 2.0 if kind == "wolf" else 2.8]]))
			var stood: Vector2 = a[0].pos
			p.input.move = Vector2(1, 0) if q[1] == 1 else Vector2.ZERO
			send("f-lock")
			n = 0
			r = [[]]
			while p.art != "":
				r[0].append_array(wait.call(a, 1, true)[0])
				n += 1
			p.input.move = Vector2.ZERO
			away[q.slice(0, 2)] = n
			ok(fits.call(r[0], "f-lock", q[0], q[2] if kind == "wolf" else q[2].map(func(v): return 32 if v == 28 else 54)), "關節鎖 %s（%s）：%s" % [q, kind, r])
			ok(absf(ail.call(a[0], "slow") - q[3]) < 0.7 and absf(ail.call(a[0], "crack") - q[3]) < 0.7, "關節鎖 %s（%s）：慢 %.1f 秒、破甲 %.1f 秒" % [q, kind, ail.call(a[0], "slow"), ail.call(a[0], "crack")])
			ok(absf(ail.call(a[0], "maim") - (q[4] if kind == "wolf" else maxf(3.0, q[4]))) < 0.7, "關節鎖 %s（%s）：不能撲 %.1f 秒" % [q, kind, ail.call(a[0], "maim")])
			ok((a[0].pos.distance_to(stood) > 1.5) == (q[1] == 1 and kind == "wolf"), "關節鎖 %s（%s）：拖了 %.1f 公尺" % [q, kind, a[0].pos.distance_to(stood)])
			ok(p.held == null and p.perch == null, "關節鎖 %s（%s）：手沒有放開" % [q, kind])
	ok(away[[10, 0]] * 2 < away[[10, -1]], "快扣：花了 %d 格，原本 %d 格" % [away[[10, 0]], away[[10, -1]]])
	set_up.call("f-lock", 1)      # 頭目扣不住：扭到一半照樣打得到我
	a.assign(put.call([["bear", 2.8]]))
	send("f-lock")
	wait.call(a, 14)
	ok(a[0].state != "stun" and bash.call(a[0]) > 0.0, "關節鎖：頭目被扣得動不了，或打不到我")

	# ---- 接招 ----
	# 張開手等，第 k 格讓靶子撲過來。how 是牠當時的動作
	var caught := func(q: Array, l: Array, how: String, k: int) -> Array:
		set_up.call("f-catch", q[0], q[1])
		a.assign(put.call(l))
		send("f-catch")
		wait.call(a, k)
		a[0].state = how
		p.st = 50.0
		p.inv = 0.0
		w.sandbox.god = false
		var h0: float = p.hp
		p.take_hit({"dmg": 30.0, "dir": (p.pos - a[0].pos).normalized(), "src": a[0], "lv": q[2]})
		w.sandbox.god = true
		away.bled = h0 - p.hp
		away.st = p.st
		return wait.call(a, -1)
	for q in [[1, -1, 1, 150, 0], [5, -1, 2, 150, 0], [10, -1, 2, 190, 1], [15, -1, 2, 190, 1], [10, 1, 1, 133, 0]]:
		r = caught.call(q, [["wolf", 1.5], ["wolf", 1.6, 3.0]], "leap", 10)
		ok(away.bled == 0.0 and fits.call(r[0], "f-catch", q[0], [q[3]]) and r[1].size() == q[4], "接招 %s：少了 %.0f 血、%s" % [q, away.bled, r])
		ok(near.call(ail.call(a[0], "slow"), 8.0 if q[1] == 1 else 0.0, 0.1) and near.call(ail.call(a[0], "crack"), 8.0 if q[1] == 1 else 0.0, 0.1) and (ail.call(a[0], "maim") > 2.8) == (q[1] == 1), "接招 %s：慢 %.1f、破甲 %.1f、不能撲 %.1f" % [q, ail.call(a[0], "slow"), ail.call(a[0], "crack"), ail.call(a[0], "maim")])
		if q[1] == -1:
			away[q[0]] = p.st
	set_up.call("f-catch", 1)      # 旁邊有更近的，抓的還是撲過來的那一隻
	a.assign(put.call([["wolf", 2.0, 1.0], ["wolf", 1.2, -0.4]]))
	send("f-catch")
	wait.call(a, 10)
	a[0].state = "leap"
	p.inv = 0.0
	p.take_hit({"dmg": 30.0, "dir": (p.pos - a[0].pos).normalized(), "src": a[0], "lv": 1})
	wait.call(a, 4)
	ok(p.held == a[0], "接招：抓錯隻了（%s）" % [a.find(p.held)])
	opt.calm = false
	caught.call([1, -1, 1], [["wolf", 1.5]], "leap", 10)
	ok(a[0].stun_state() and flat.call(a[0]), "接招：砸下去沒有躺著（%s）" % a[0].state)
	act.call(["f-lock", 1], [["wolf", 2.0]])
	ok(a[0].stun_state(), "關節鎖：放手之後 %s" % a[0].state)
	opt.calm = true
	ok(away[15] > away[10] + 15.0, "接招十五級：耐力 %.0f，十級 %.0f" % [away[15], away[10]])
	set_up.call("f-catch", 10, 0)      # 借力拋：往前丟，路上的都被砸到
	a.assign(put.call([["wolf", 1.5], ["wolf", 4.5]]))
	send("f-catch")
	wait.call(a, 10)
	a[0].state = "leap"
	bash.call(a[0])
	opt.calm = false
	wait.call(a.slice(1), 60)
	opt.calm = true
	ok(p.pos.distance_to(a[0].pos) > 4.0 and lost.call(a[0]) > worth.call("f-catch", 10, 70 + 110) and near.call(lost.call(a[1]), worth.call("f-catch", 10, 120), 0.27), "借力拋：丟了 %.1f 公尺、%.0f、路上的 %.0f" % [p.pos.distance_to(a[0].pos), lost.call(a[0]), lost.call(a[1])])
	for q in [["charge", 10, 1, true], ["swipe", 10, 1, false]]:      # 頭目：正在衝的會栽倒，沒在衝的只是頂一下
		opt.calm = true
		opt.act = q[0]
		r = caught.call([1, -1, 1], [["bear", 2.2]], q[0], q[1])
		opt.act = "idle"
		ok(away.bled == 0.0 and near.call(r[0][0], worth.call("f-catch", 1, 112), 0.55) and r[0].size() == 1, "接招頭目（%s）：少了 %.0f 血、%s" % [q[0], away.bled, r])
		opt.calm = false
		caught.call([1, -1, 1], [["bear", 2.2]], q[0], q[1])
		ok(a[0].stun_state() == q[3], "接招頭目（%s）：%s" % [q[0], a[0].state])
		opt.calm = true
	for q in [[1, 1.2], [5, 2.0]]:      # 沒有人撲：等多久、之後露出破綻
		set_up.call("f-catch", q[0])
		a.assign(put.call([["wolf", 3.0]]))
		send("f-catch")
		n = 0
		while p.cur.get("guard", "") == "counter":
			wait.call(a, 1)
			n += 1
		ok(absf(n / 30.0 - q[1]) < 0.12 and p.art == "f-catch" and p.cur.get("pose", "") == "lurch", "接招 %d 級：等了 %.1f 秒" % [q[0], n / 30.0])
		wait.call(a, 3)
		ok(bash.call(a[0]) > 0.0 and p.art == "", "接招 %d 級：等空了沒有破綻" % q[0])

	# ---- 掃倒 ----
	for q in [[1, -1, [46, 26], 2.0], [10, -1, [46, 26], 3.0], [15, -1, [46, 26, 48], 3.0], [10, 1, [46, 62], 0.0], [15, 1, [46, 90], 0.0]]:
		r = act.call(["f-pin", q[0], q[1]], [["wolf", 1.6]])
		ok(fits.call(r[0], "f-pin", q[0], q[2]), "掃倒 %s：%s" % [q, r])
	for q in [[1, 2.0], [10, 3.0]]:      # 壓著的時候：牠側躺著動不了，自己也走不開
		set_up.call("f-pin", q[0])
		a.assign(put.call([["wolf", 1.6]]))
		opt.calm = false
		send("f-pin")
		while p.art != "" and not p.ctx.has("bound"):
			tick()
		var me: Vector2 = p.pos
		p.input.move = Vector2(1, 0)
		n = 0
		var lay := 0
		var moved := false
		while p.art != "" and p.cur.has("clinch"):
			tick()
			n += 1
			lay += int(flat.call(a[0]))
			moved = moved or not a[0].stun_state() and not has.call(a[0], "press")
		p.input.move = Vector2.ZERO
		ok(absf(n / 30.0 - q[1]) < 0.15 and lay > n * 0.75 and not moved and p.pos.distance_to(me) < 0.6, "掃倒 %d 級：壓了 %.1f 秒、躺了 %d 格、我走了 %.1f 公尺" % [q[0], n / 30.0, lay, p.pos.distance_to(me)])
	opt.calm = true
	for q in [[1, 2.7, false], [5, 2.7, true]]:
		r = act.call(["f-pin", q[0]], [["wolf", 1.6], ["wolf", 1.6 - q[1] * 0.5, q[1] + 0.2]])
		ok(r[1].is_empty() != q[2], "掃倒 %d 級：旁邊的 %s" % [q[0], r[1]])
	set_up.call("f-pin", 10, 0)      # 地面連打：一直打，誰都打得斷
	a.assign(put.call([["wolf", 1.6], ["wolf", 0.2, 3.6]]))
	r = shoot.call("f-pin", a)
	ok(r[0].size() >= 11 and r[0].size() <= 15 and near.call(r[0][-1], worth.call("f-pin", 10, 17), 0.05), "地面連打：%s" % [r])
	for q in [[0, true], [-1, false]]:
		set_up.call("f-pin", 10, q[0])
		a.assign(put.call([["wolf", 1.6], ["wolf", 0.2, 3.6]]))
		send("f-pin")
		wait.call(a, 34)
		ok(p.cur.has("clinch") and bash.call(a[1]) > 0.0 and (p.art == "") == q[1], "掃倒 %s：壓著的時候挨打，還在壓 %s" % [q, p.art])
	r = act.call(["f-pin", 10, 1], [["wolf", 1.6], ["wolf", -3.5]])      # 連掃：身後的也倒
	ok(r[1].size() == 1, "連掃：身後的 %s" % [r])
	set_up.call("f-pin", 1)      # 浮著的掃不到
	a.assign(put.call([["bat", 1.6]]))
	a[0].hover = 2.0
	send("f-pin")
	tick(12)
	ok(lost.call(a[0]) == 0.0, "掃倒：飛著的也掃到了")
	for q in [[1, 76], [15, 116]]:
		r = act.call(["f-pin", q[0]], [["bear", 2.4]])
		ok(fits.call(r[0], "f-pin", q[0], [46, q[1]]) and absf(ail.call(a[0], "slow") - 4.0) < 0.6 and not has.call(a[0], "press"), "掃倒頭目 %d 級：%s、慢 %.1f 秒" % [q[0], r, ail.call(a[0], "slow")])

	# ---- 勒頸 ----
	for q in [[1, -1, 3.6], [10, -1, 5.0], [10, 1, 1.0]]:      # 小型的直接從背後勒暈
		set_up.call("f-choke", q[0], q[1])
		a.assign(put.call([["wolf", 3.0]]))
		send("f-choke")
		r = wait.call(a, 14, true)
		ok(p.held == a[0] and behind.call(a[0]), "勒頸 %s：沒有繞到背後勒住" % [q])
		opt.calm = false
		wait.call(a, -1, true)
		ok(absf(lying.call(a[0]) - q[2]) < 0.6, "勒頸 %s：暈了多久不對" % [q])
		opt.calm = true
	for q in [[1, -1, 5.0, 3.0], [10, -1, 5.0, 4.4], [1, -1, 2.5, 3.0]]:      # 頭目：勒滿就倒，掙扎得愈兇愈快
		for kind in ["bear", "boar"]:
			set_up.call("f-choke", q[0], q[1])
			a.assign(put.call([[kind, 3.0]]))
			send("f-choke")
			while p.art != "" and p.perch == null:
				wait.call(a, 1, true)
			ok(p.perch == a[0] and behind.call(a[0]), "勒頸 %s（%s）：沒有爬到背上" % [q, kind])
			opt.act = "idle" if q[2] == 5.0 else {"bear": "swipe", "boar": "charge"}[kind]
			n = 0
			while p.perch != null and n < 400:
				p.st = 100.0
				a[0].state = opt.act
				a[0].t = 0.05
				a[0].set("poise", 0.0)
				tick()
				n += 1
			opt.act = "idle"
			ok(absf(n / 30.0 - q[2]) < 0.35 and lost.call(a[0]) >= worth.call("f-choke", q[0], 110) * 0.95 and a[0].stun_state(), "勒頸 %s（%s）：%.1f 秒、%.0f、%s" % [q, kind, n / 30.0, lost.call(a[0]), a[0].state])
			if kind == "boar":
				ok(absf(lying.call(a[0]) - q[3]) < 0.7, "勒頸 %s：倒的時間不對" % [q])
	for q in [[1, 14.0], [5, 9.8]]:      # 一直耗耐力，耗光就被甩下來
		set_up.call("f-choke", q[0])
		a.assign(put.call([["bear", 3.0]]))
		send("f-choke")
		while p.art != "" and p.perch == null:
			wait.call(a, 1, true)
		var st0: float = p.st
		wait.call(a, 30, true)
		ok(near.call((st0 - p.st) * 100.0, q[1] * 100.0, 0.09), "勒頸 %d 級：每秒耗 %.1f 耐力" % [q[0], st0 - p.st])
		p.st = 3.0
		wait.call(a, 14, true)
		ok(p.perch == null and p.state in ["hurt", "down"], "勒頸 %d 級：耐力耗光還掛著（%s）" % [q[0], p.state])
	set_up.call("f-choke", 10, 0)      # 拽頭：牠跟著推桿走
	a.assign(put.call([["bear", 3.0]]))
	send("f-choke")
	while p.art != "" and p.perch == null:
		wait.call(a, 1, true)
	var at0: Vector2 = a[0].pos
	p.input.move = Vector2(1, 0)
	var to0: Vector2 = p.input.world_move().normalized()
	wait.call(a, 45, true)
	p.input.move = Vector2.ZERO
	ok((a[0].pos - at0).dot(to0) > 2.4, "拽頭：牠走了 %.1f 公尺" % (a[0].pos - at0).dot(to0))
	set_up.call("f-choke", 10, 1)      # 鎖喉：一直扣血，扣到沒有耐力
	a.assign(put.call([["bear", 3.0]]))
	send("f-choke")
	n = 0
	while p.art != "" and p.perch == null:
		wait.call(a, 1, true)
	r = [[]]
	while p.perch != null and n < 500:
		r[0].append_array(wait.call(a, 1, true)[0])
		n += 1
	ok(n / 30.0 > 7.0 and r[0].size() >= 14 and near.call(r[0][-1], worth.call("f-choke", 10, 17 * 1.25), 0.08) and not a[0].stun_state(), "鎖喉：%.1f 秒、%s、%s" % [n / 30.0, r, a[0].state])
	for q in [[10, 0], [15, 1]]:      # 十五級：放手之前補一肘
		r = act.call(["f-choke", q[0]], [["wolf", 3.0]], -1, {}, true)
		ok(r[0].any(func(v): return near.call(v, worth.call("f-choke", q[0], 52 * 1.25), 0.03)) == (q[1] == 1), "勒頸 %d 級：%s" % [q[0], r])

	# ---- 百鍊投 ----
	for q in [[1, -1, 3], [10, -1, 5], [15, 2, 5]]:
		set_up.call("f-forge", q[0], q[1])
		a.assign(put.call([["wolf", 3.0], ["wolf", 3.0, 6.5]]))
		var f0: Vector2 = p.facing()
		var turns := []
		send("f-forge")
		r = [[]]
		var top := 0.0
		while p.art != "":
			var h0: float = a[0].hp
			wait.call(a.slice(1), 1)
			if a[0].hp < h0:
				r[0].append(roundi(h0 - a[0].hp))
				if turns.size() < q[2]:
					turns.append(signf(p.dir.dot(f0)))
			top = maxf(top, p.y - Forest.height(p.pos.x, p.pos.y))
		var twist: int = 4 if q[1] == 2 else 0
		ok(r[0].size() == q[2] + twist + 1 and near.call(r[0][1], worth.call("f-forge", q[0], 60 * 1.5), 0.03) and near.call(r[0][-1], worth.call("f-forge", q[0], 230 * 1.5), 0.03), "百鍊投 %s：%s" % [q, r])
		ok(range(1, turns.size()).all(func(i): return turns[i] == -turns[i - 1]), "百鍊投 %s：摔的方向 %s" % [q, turns])
		ok(top > 3.0 and lost.call(a[1]) == 0.0, "百鍊投 %s：跳了 %.1f 公尺、遠的那隻少了 %.0f" % [q, top, lost.call(a[1])])
		ok(near.call(ail.call(a[0], "crack"), 8.0 if q[0] == 15 else 0.0, 0.15) and near.call(ail.call(a[0], "slow"), 8.0 if q[1] == 2 else 0.0, 0.3), "百鍊投 %s：破甲 %.1f 秒、慢 %.1f 秒" % [q, ail.call(a[0], "crack"), ail.call(a[0], "slow")])
	for q in [[1, false], [5, true]]:      # 每一摔的震波
		set_up.call("f-forge", q[0])
		a.assign(put.call([["wolf", 2.0], ["wolf", 0.0, 3.3]]))      # 第一摔是往身後
		send("f-forge")
		while p.art != "" and lost.call(a[0]) == 0.0:
			wait.call(a, 1)
		wait.call(a, 1)
		ok((lost.call(a[1]) > 0.0) == q[1], "百鍊投 %d 級：第一摔旁邊的少了 %.0f" % [q[0], lost.call(a[1])])
	for q in [[1, -1, [42, 48, 42, 48, 160]], [5, -1, [46, 52, 46, 52, 160]], [10, -1, [46, 52, 46, 52, 46, 52, 160]]]:
		r = act.call(["f-forge", q[0], q[1]], [["bear", 3.0]])
		ok(fits.call(r[0], "f-forge", q[0], q[2]) and a[0].hover == 0.0, "百鍊投頭目 %s：%s" % [q, r])
	for q in [[10, -1], [15, 2]]:      # 覺醒：頭目落地一定失衡
		set_up.call("f-forge", q[0], q[1])
		a.assign(put.call([["bear", 3.0]]))
		send("f-forge")
		var down := false
		while p.art != "":
			a[0].set("poise", -9999.0)      # 光靠傷害倒不了
			tick()
			down = down or a[0].stun_state()
		ok(down == (q[1] == 2), "百鍊投頭目 %s：失衡 %s" % [q, down])

	# ---- 被動：新的那幾種 ----
	opt.calm = true
	# 同一招帶與不帶被動，第一隻靶子少了多少
	var with := func(id: String, k: int, q: Array, l: Array, prep: Callable = func(): pass) -> float:
		set_up.call(q[0], q[1], q[2] if q.size() > 2 else -1, {id: k})
		a.assign(put.call(l))
		prep.call()
		shoot.call(q[0], a)
		return lost.call(a[0])
	var gains := {}
	var chill := func(): a[0].state = "stun"
	for q in [["f-arm", ["f-crack", 1], 1.20], ["f-mind", ["f-one", 1], 1.15 * 1.049], ["f-glove", ["f-crack", 1], 1.12 * 1.025], ["f-close", ["f-crack", 1], 1.10], ["f-grapple", ["f-throw", 1], 1.20], ["f-joint", ["f-lock", 1], 1.20]]:      # 拳意、貼身還多了會心
		var l := [["wolf", 1.4]]
		gains[q[0]] = with.call(q[0], 5, q[1], l) / with.call(q[0], 0, q[1], l)
		ok(near.call(gains[q[0]] * 100.0, q[2] * 100.0, 0.035), "%s：傷害變成 %.3f 倍（該是 %.2f）" % [q[0], gains[q[0]], q[2]])
	for q in [[0, 0.0], [5, 1.0]]:      # 蓄勁、站樁：站定一秒以上
		for id in ["f-settle", "f-root"]:
			for calm in [0.0, 2.0]:
				set_up.call("f-crack", 1, -1, {id: q[0]})
				a.assign(put.call([["wolf", 1.4]]))
				p._calm = calm
				shoot.call("f-crack", a)
				gains[[id, q[0], calm]] = lost.call(a[0])
	ok(near.call(gains[["f-settle", 5, 2.0]] / gains[["f-settle", 0, 2.0]] * 100.0, 130.0, 0.03) and near.call(gains[["f-settle", 5, 0.0]], gains[["f-settle", 0, 0.0]], 0.02), "蓄勁：%s" % [gains])
	set_up.call("f-hundred", 1, -1, {"f-rhythm": 5})      # 節奏：愈打愈痛，最多十下；停手五秒才斷
	a.assign(put.call([["wolf", 1.4]]))
	r = shoot.call("f-hundred", a)
	ok(near.call(r[0][15] / float(r[0][0]) * 100.0, 130.0, 0.09) and r[0][15] == r[0][12], "節奏：%s" % [r])
	wait.call(a, 125)
	ok(p.rage > 0, "節奏：四秒就斷了")
	wait.call(a, 40)
	ok(p.rage == 0, "節奏：五秒半還沒斷")
	for q in [[0, 1.0], [5, 1.0]]:      # 加速：第一次打滿十下、二十下、三十下，同一招一次比一次快
		var took := []
		for k in [0, 10, 20, 30, 60]:
			set_up.call("f-rush", 1, -1, {"f-tempo": q[0]})
			a.assign(put.call([["wolf", 1.4]]))
			p._streak = k
			send("f-rush")
			n = 0
			while p.art != "":
				wait.call(a, 1)
				n += 1
			took.append(n)
			if k == 0:
				ok(p._streak == 5, "加速：打了五下只算 %d 下" % p._streak)
		gains[["tempo", q[0]]] = took
	ok(gains[["tempo", 0]][0] == gains[["tempo", 0]][3] and gains[["tempo", 5]][3] < gains[["tempo", 5]][1] and gains[["tempo", 5]][1] < gains[["tempo", 0]][1] and gains[["tempo", 5]][0] == gains[["tempo", 0]][0] and gains[["tempo", 5]][4] == gains[["tempo", 5]][3], "加速：%s、%s" % [gains[["tempo", 0]], gains[["tempo", 5]]])
	for k in [0, 5]:      # 墜震：摔死的砸出震波，震死的不會再震一次
		set_up.call("f-throw", 1, -1, {"f-crater": k})
		a.assign(put.call([["wolf", 2.0], ["wolf", 2.6, 3.0], ["wolf", -5.0]]))
		a[0].hp = 40.0
		send("f-throw")
		wait.call(a.slice(1), 50)
		ok(near.call(lost.call(a[1]), 80.0 * float(k > 0), 0.55) and (lost.call(a[1]) > 0.0) == (k > 0) and lost.call(a[2]) == 0.0, "墜震 %d 級：旁邊的少了 %.0f、遠的少了 %.0f" % [k, lost.call(a[1]), lost.call(a[2])])
	set_up.call("f-throw", 1, -1, {"f-crater": 5})      # 被震死的不會再震一圈
	a.assign(put.call([["wolf", 2.0], ["wolf", 2.6, 3.0], ["wolf", 2.6, 5.4]]))
	a[0].hp = 40.0
	a[1].hp = 10.0
	send("f-throw")
	wait.call(a.slice(1), 50)
	ok(not a[1].alive() and lost.call(a[2]) == 0.0, "墜震：震死的又震了一次（%s、%.0f）" % [a[1].alive(), lost.call(a[2])])
	set_up.call("f-pin", 1, -1, {"f-crater": 5})      # 不是抓投打死的不會震
	a.assign(put.call([["wolf", 1.6], ["wolf", 4.4]]))
	a[0].hp = 10.0
	send("f-pin")
	wait.call(a.slice(1), 40)
	ok(p.perk("crater") > 0.0 and not a[0].alive() and lost.call(a[1]) == 0.0, "墜震：腳掃死的也震（%s、%.0f）" % [a[0].alive(), lost.call(a[1])])
	set_up.call("f-lock", 1, 0, {"f-sprain": 5})      # 舊傷：同一隻愈鎖愈痛，最多五次
	a.assign(put.call([["bear", 2.8]]))
	var sores := []
	for k in 8:
		p.cds.clear()
		p.st = 100.0
		w.ails.of.clear()
		var h0: float = a[0].hp
		shoot.call("f-lock", a)
		sores.append((h0 - a[0].hp))
	ok(range(1, 6).all(func(i): return near.call(sores[i] / sores[0] * 100.0, 100.0 + 12.0 * i, 0.02)) and near.call(sores[7], sores[5], 0.02), "舊傷：%s" % [sores])
	for k in [0, 5]:      # 貼身：拳招式每一下回 1 耐力；鋼骨、拳眼：冷卻縮短
		set_up.call("f-rush", 1, -1, {"f-glove": k, "f-eye": k})
		a.assign(put.call([["wolf", 1.4]]))
		p.st = 40.0
		send("f-rush")
		var st0: float = p.st
		p.st_t = 9.0
		wait.call(a, 18)
		gains[["st", k]] = p.st - st0
		gains[["cd", k]] = p.cds["f-rush"][1]
		set_up.call("f-lock", 1, -1, {"f-steel": k, "f-sprain": k})
		a.assign(put.call([["wolf", 1.4]]))
		p.st = 90.0
		send("f-lock")
		gains[["lock", k]] = [p.cds["f-lock"][1], 90.0 - p.st]
	ok(gains[["st", 5]] - gains[["st", 0]] >= 3.0 and near.call(gains[["cd", 5]] * 100.0, 360.0, 0.01) and near.call(gains[["cd", 0]] * 100.0, 400.0, 0.01), "貼身與拳眼：%s、%s" % [[gains[["st", 0]], gains[["st", 5]]], [gains[["cd", 0]], gains[["cd", 5]]]])
	ok(near.call(gains[["lock", 5]][0] * 100.0, 900.0, 0.01) and near.call(gains[["lock", 5]][1] * 100.0, 1200.0, 0.12), "鋼骨與舊傷：%s" % [gains[["lock", 5]]])
	for q in [["f-arm", "f-crack", 15], ["f-grapple", "f-throw", 15]]:      # 出招時少受傷
		var hurts := []
		for k in [0, 5]:
			set_up.call(q[1], 1, -1, {q[0]: k})
			a.assign(put.call([["wolf", 1.8], ["wolf", -2.0]]))
			send(q[1])
			while p.inv > 0.0 or p.t < 0.1 and p._i == 0:
				wait.call(a, 1)
				if p.art == "":
					break
			hurts.append(bash.call(a[1]))
		ok(near.call(hurts[1] * 100.0, hurts[0] * (100.0 - q[2]), 0.03), "%s：出招時挨打 %s" % [q[0], hurts])
	set_up.call("f-crack", 1, -1, {"f-root": 5})      # 站樁：出重拳時一級的打不斷，二級的照樣打得斷
	a.assign(put.call([["wolf", 6.0]]))
	send("f-crack")
	tick(2)
	ok(p.resist() == 2, "站樁：抵抗 %d 級" % p.resist())
	for q in [[0, 1.7, true], [5, 1.7, true], [0, 2.1, false], [5, 2.1, true]]:      # 近身：再遠半公尺也算貼身
		var base: float = with.call("f-close", 0, ["f-crack", 1], [["wolf", q[1] + 0.45]])
		var more: float = with.call("f-close", q[0], ["f-crack", 1], [["wolf", q[1] + 0.45]])
		ok((more > base * 1.05) == (q[0] == 5) or q[1] == 1.7, "近身 %s：%.0f、%.0f" % [q, base, more])

	# ---- 動作 ----
	for id in ["f-dive", "f-rising"]:
		for have in [0, 1]:
			set_up.call("f-rush", 1, -1, {id: have})
			a.assign(put.call([["wolf", 1.6], ["wolf", -1.8]]))
			if id == "f-dive":
				p._run = 1.0
				p._melee(Weapons.DEFS.fist.light[0])
				wait.call(a, 14)
				ok((p.atk.get("anim", "") == "knee") == (have == 1) and (lost.call(a[0]) > 40.0) == (have == 1), "飛膝 %d：%s、%.0f" % [have, p.atk.get("anim", ""), lost.call(a[0])])
			else:
				bash.call(a[0], {"lv": 3})
				ok(p.state == "down", "起身掃腿：沒有被打倒")
				opt.calm = false
				a[0].pos = p.pos + p.facing() * 1.6
				a[1].pos = p.pos - p.facing() * 1.6
				wait.call(a, 10)
				p.input.attack = true
				wait.call(a, 3)
				p.input.attack = false
				wait.call(a, 14)
				ok((lost.call(a[0]) > 20.0 and lost.call(a[1]) > 20.0 and a[0].stun_state()) == (have == 1), "起身掃腿 %d：%.0f、%.0f、%s" % [have, lost.call(a[0]), lost.call(a[1]), a[0].state])
				opt.calm = true

	# ---- 別人（連線）放的，在自己這邊不算傷害 ----
	for id in Arts.W.fist.order:
		if not Arts.has_art("fist", id):
			continue
		var core: bool = id in ["f-hundred", "f-one", "f-drop", "f-forge"]
		set_up.call(id, 15, 2 if core else -1)
		a.assign(put.call([["wolf", 1.6]]))
		p.dir = p.facing()
		p.ctx = p.moonlight(Arts.art("fist", id).tag).merged({"turn": 0, "id": id}, true)
		p.remote = true
		for d in Arts.art("fist", id).seq:
			for v in d.get("ev", []) + d.get("onland", []).map(func(x): return [0.0] + x):
				if not ArtEvents.SELF_ONLY.has(v[1]) and (v.size() < 4 or p._met(v[3])):
					ArtEvents.run(p, v[1], v[2] if v.size() > 2 else {})
		for k in 60:
			a[0].pos = p.pos + p.facing() * 2.0
			f.step(1.0 / 30.0)
			w.ails.step(1.0 / 30.0)
		p.remote = false
		ok(lost.call(a[0]) == 0.0 and a[0].hover == 0.0, "別人的 %s 在自己這邊也扣了血（%.0f）" % [id, lost.call(a[0])])
		p.set_state("idle")
	# ---- 換場：抓在手上的、等著塌的都要收乾淨 ----
	set_up.call("f-throw", 1)
	a.assign(put.call([["wolf", 2.0]]))
	send("f-throw")
	while p.held == null and p.art != "":
		tick()
	tick(4)
	var g0 := f.grapples
	g0.sores[a[0]] = 2
	for l in [g0.lobs, g0.sinks, g0.quakes]:
		l.append({"by": p, "e": a[0], "t": 0.0})
	f.clear()
	ok(g0.grabs.is_empty() and g0.lies.is_empty() and g0.lobs.is_empty() and g0.sinks.is_empty() and g0.quakes.is_empty() and g0.sores.is_empty(), "換場之後還留著拳的東西")
	ok(a[0].root().transform.basis.y.normalized().y > 0.99, "換場之後敵人還歪著")
	set_up.call("f-lock", 1)      # 抓到一半自己被打倒：手要放開，牠要站好
	a.assign(put.call([["wolf", 2.0], ["wolf", -2.0]]))
	send("f-lock")
	while p.held == null and p.art != "":
		tick()
	tick(16)
	bash.call(a[1], {"lv": 3})
	ok(p.held == null and p.state == "down", "關節鎖：被打倒了手還抓著（%s）" % p.state)
	n = 0
	var late := 0
	for k in 90:
		tick()
		var flopped: bool = a[0].root().transform.basis.y.normalized().y < 0.5
		n += int(flopped)
		late += int(flopped and not a[0].stun_state())
	ok(late < 12, "關節鎖：醒了還躺著走路（%d 格）" % late)
	ok(n > 5, "關節鎖：手鬆了，牠沒有先倒在地上（%d 格）" % n)
	ok(a[0].root().transform.basis.y.normalized().y > 0.9, "關節鎖：打斷之後敵人還歪著（%s，%.2f、離地 %.2f）" % [a[0].state, a[0].root().transform.basis.y.normalized().y, a[0].hover])

	# ---- 舊存檔 ----
	for q in [[0, 0], [1, 1], [2, -1]]:
		var pf := PlayerProfile.hero()
		pf.from_dict(JSON.parse_string(JSON.stringify({"level": 40, "coin": 0, "bag": {"fist": 1}, "growth": {"main": "fist", "data": {"fist": {"lv": 60, "xp": 3, "job": q[0], "got": {"f-rush": 5, "f-ball": 5, "f-palm": 4, "f-kame": 1}, "slots": ["f-rush", "f-ball", "f-palm", ""], "core": "f-kame", "off": ""}}}})))
		var g := pf.growth
		var o: Dictionary = g.data["fist"]
		ok(g.lv("fist") == 60 and o.job == q[1] and not o.got.has("f-ball") and o.core != "f-kame" and not o.slots.has("f-palm"), "舊拳存檔（職業 %d）：%s" % [q[0], o])
	w.sandbox.even = false

## 雙手劍的三個職業：說明寫的每一個變化、覺醒、被動、架式都要真的發生
func _case_blade() -> void:
	var p = main.player
	var w = main.world
	var f: ArtFx = w.fxs
	w.sandbox.god = true
	# 身前 d 公尺擺幾隻，血很厚，不會自己動
	var put := func(kind: String, ds: Array) -> Array:
		var l := [foe(kind, ds[0])]
		for d in ds.slice(1):
			l.append(w.add_enemy(w.make_enemy(kind, p.pos + p.facing() * d, 0)))
		for e in l:
			e.max_hp = 99999.0
			e.hp = 99999.0
		p.ult = 100.0
		return l
	var lost := func(l: Array) -> float: return l.reduce(func(m, e): return m + 99999.0 - e.hp, 0.0)
	var run := func(id: String, n: int = 240) -> int:      # 放完為止，回傳幾格
		send(id)
		for k in n:
			tick()
			if p.art == "":
				return k + 1
		return n
	var down := func(e) -> bool: return e.state in ["stun", "stagger"]
	var pin := func(e, at: Vector2) -> void:      # 釘在那裡發呆：不走過來、不出手，頭目也不累積失衡
		e.pos = at
		e.set("poise", 0.0)
		if not down.call(e):
			e.state = "idle"
			e.t = 0.0

	# ---- 架式 ----
	only("g-sweep", 1, {"g-grit": 5, "g-pose": 5})
	put.call("boar", [9.0])
	var seen := []
	for k in 4:
		p.st = 50.0
		p.input.pose = 0.28
		tick()
		seen.append(p.buffs.keys().filter(func(b): return b in Hero.STANCES))
		ok(p.st <= 41.0, "換架式沒有耗耐力：%.1f" % p.st)
	ok(seen == [["grit"], ["ward"], ["fury"], ["grit"]], "長按副手鍵換架式的順序：%s" % [seen])
	ok(p.buffs.grit > 118.0 and p.resist() == 2, "忍痛滿級要撐 120 秒、抵抗二級：%.0f 秒、%d 級" % [p.buffs.grit, p.resist()])
	var roll: float = p.roll_cost()
	p.buffs.clear()
	ok(is_equal_approx(roll, p.roll_cost() * 1.5), "忍痛時翻滾該多耗五成：%.1f、%.1f" % [roll, p.roll_cost()])
	var pain := func(k: String) -> float:
		p.buffs.clear()
		if k != "":
			p.buffs[k] = 60.0
		p.set_state("idle")
		p.hp = p.profile.max_hp()
		p.inv = 0.0
		w.sandbox.god = false
		p.take_hit({"dmg": 40.0, "dir": Vector2.UP, "src": w.enemies[0], "lv": 1})
		w.sandbox.god = true
		return p.profile.max_hp() - p.hp
	var bare: float = pain.call("")
	ok(absf(pain.call("ward") / bare - 0.75) < 0.01 and absf(pain.call("fury") / bare - 1.1) < 0.01 and absf(pain.call("grit") / bare - 0.92) < 0.01, "架式受傷的倍率：守勢 %.2f、攻勢 %.2f、忍痛 %.2f" % [pain.call("ward") / bare, pain.call("fury") / bare, pain.call("grit") / bare])
	var hurt := func(k: String) -> float:
		p.buffs.clear()
		if k != "":
			p.buffs[k] = 60.0
		var e = w.enemies[0]
		e.set_state("idle")
		p._reckon(e, {"dmg": 1.0}, p.dir, {"pw": 1.0, "tags": [], "core": false, "soak": 0.0, "crit": 0.0, "hid": false}, false, true)
		var sum := 0.0
		for i in 60:
			sum += p._reckon(e, {"dmg": 100.0}, p.dir, {"pw": 1.0, "tags": [], "core": false, "soak": 0.0, "crit": 0.0, "hid": false}, false, true).dmg
		return sum
	var hit0: float = hurt.call("")
	ok(absf(hurt.call("ward") / hit0 - 0.9) < 0.03 and absf(hurt.call("fury") / hit0 - 1.2) < 0.03, "架式傷害的倍率：守勢 %.2f、攻勢 %.2f" % [hurt.call("ward") / hit0, hurt.call("fury") / hit0])
	p.buffs = {"grit": 60.0}
	use("dao", "iai", 1)
	p.refresh_equipment()
	ok(not p.buffs.has("grit"), "換武器之後架式還在")
	use("greatsword", "g-sweep", 1)
	p.input.pose = 0.28
	tick()
	ok(p.buffs.is_empty(), "沒學架式也能換：%s" % [p.buffs])

	# ---- 狂戰士・旋斬 ----
	for q in [[-1, 3, 9.0], [0, 2, 4.5], [1, 4, 9.0]]:
		only("g-three", 10, {}, q[0])
		put.call("boar", [1.8])
		send("g-three")
		var cd: float = p.cds["g-three"][0] if p.cds.has("g-three") else 0.0
		var acts := {}
		while p.art != "":
			acts[p._i] = true
			tick()
		ok(acts.size() == q[1] and absf(cd - q[2] * (0.85 if Arts.node("greatsword", "g-three").top < 5 else 1.0)) < 0.2, "三段斬%s：%d 劍、冷卻 %.1f 秒" % [["（收劍）", "（四段）", ""][q[0]], acts.size(), cd])
	for q in [[-1, true, false], [0, false, true], [1, true, false]]:
		only("g-air", 10, {}, q[0])
		var l: Array = put.call("boar", [2.6])
		send("g-air")
		var flew := false
		var fell := false
		while p.art != "":
			tick()
			flew = flew or not f._l.wave.is_empty()
			fell = fell or l[0].state == "stun"
		ok(flew == q[1] and fell == q[2], "斷空 %d：劍壓飛出去 %s、敵人倒地 %s" % [q[0], flew, fell])
	for q in [[-1, "cry", 25], [0, "howl", 45], [1, "order", 12]]:
		only("g-cry", 10, {}, q[0])
		put.call("boar", [2.0])
		run.call("g-cry")
		ok(p.buffs.has(q[1]) and p._buff("dmg") == q[2] and p.resist() == 3, "戰吼 %d：%s、傷害 +%d、抵抗 %d" % [q[0], p.buffs, p._buff("dmg"), p.resist()])
	# 號令：同伴也吃得到
	only("g-cry", 10, {}, 1)
	var pal := PlayerActor.new(w, p.profile, PlayerInput.new(), 7)
	pal.pos = p.pos + Vector2(3, 0)
	w.players.append(pal)
	send("g-cry")
	tick(12)
	ok(pal.lead > 5.0, "號令沒有帶到同伴：%.1f 秒" % pal.lead)
	w.remove_player(pal)
	# 拖斬：跑愈久掃愈重；犁地絆倒追上來的；急停按了就掄
	var tow := func(alt: int, stop: int) -> Array:
		only("g-tow", 10, {}, alt)
		var l: Array = put.call("boar", [30.0])
		send("g-tow")
		var n := 0
		while p.art != "" and p._i == 0 and n < 90:
			n += 1
			if n == stop:
				p.press("g-tow")
			tick()
		var at: Vector2 = p.pos + p.dir * 2.4      # 停下來的時候剛好在面前
		while p.art != "":
			pin.call(l[0], at)
			l[0].yaw = atan2(-p.dir.x, -p.dir.y)      # 一直面對我：正面有頭骨擋著、背後會加成，方向不固定就比不準
			tick()
		return [n, lost.call(l)]
	var slow: Array = tow.call(1, 12)
	var fast: Array = tow.call(1, 45)
	ok(slow[0] < 16 and fast[0] > slow[0] + 20 and fast[1] > slow[1] * 1.2, "拖斬（急停）：跑 %d 格 %.0f 傷害、跑 %d 格 %.0f 傷害" % [slow[0], slow[1], fast[0], fast[1]])
	var same: Array = tow.call(-1, 12)
	ok(same[0] > 45, "拖斬沒選急停也停得下來：%d 格" % same[0])
	only("g-tow", 10, {}, 0)
	var chase: Array = put.call("wolf", [20.0])
	send("g-tow")
	tick(24)
	var trail: Vector2 = p.pos
	tick(14)
	var fell := false
	for k in 40:
		if not down.call(chase[0]):
			chase[0].pos = trail
		tick()
		fell = fell or down.call(chase[0])
	ok(fell, "拖斬（犁地）：踩進翻起來的土沒有絆倒")
	# 旋風斬覺醒：割得更快，最後一劍把整圈掄出去
	var whirl := func(alt: int) -> Array:
		only("g-whirl", 15, {}, alt)
		var l: Array = put.call("boar", [2.2, 2.6])
		l[1].pos = p.pos - p.dir * 2.2
		send("g-whirl")
		var flung := 0
		while p.art != "":
			tick()
			flung = maxi(flung, f.hurls.l.size())
		return [lost.call(l), flung]
	var w0: Array = whirl.call(-1)
	var w1: Array = whirl.call(2)
	ok(w1[0] > w0[0] * 1.3 and w0[1] == 0 and w1[1] == 2, "旋風斬覺醒：傷害 %.0f → %.0f、掄出去 %d 隻" % [w0[0], w1[0], w1[1]])

	# ---- 狂戰士・重劈 ----
	for q in [[-1, 1], [1, 2]]:
		only("g-quake", 10, {}, q[0])
		put.call("boar", [1.8])
		var acts := 0
		send("g-quake")
		var was := -1
		while p.art != "":
			if p.serial != was:
				was = p.serial
				acts += 1
			tick()
		ok(acts == q[1], "踏地劈 %d：劈了 %d 次" % [q[0], acts])
	only("g-quake", 10, {}, 0)
	var far: Array = put.call("boar", [1.8, 7.5])
	run.call("g-quake")
	tick(10)
	ok(lost.call([far[1]]) > 0.0, "踏地劈（裂地）：七公尺半外沒有打到")
	# 頂肩：頭目頂不動自己被彈開；撞牆會暈；借力接重的
	only("g-ram", 5, {})
	put.call("bear", [3.0])
	send("g-ram")
	var acts := []
	while p.art != "":
		if not p._i in acts:
			acts.append(p._i)
		tick()
	ok(acts == [0, 1], "頂肩撞頭目應該被彈開，做了 %s" % [acts])
	var ram := func(busy: bool) -> float:
		only("g-ram", 10, {}, 1)
		var l: Array = put.call("boar", [2.6])
		var at: Vector2 = l[0].pos
		send("g-ram")
		while p.art != "":
			if lost.call(l) == 0.0:
				pin.call(l[0], at)
				if busy:
					l[0].state = "charge"
			tick()
		return lost.call(l)
	var calm: float = ram.call(false)
	var busy: float = ram.call(true)
	ok(busy > calm * 1.2, "頂肩（借力）：平常 %.0f、對方在出手 %.0f" % [calm, busy])
	only("g-ram", 10, {}, 0)
	var shoved: Array = put.call("wolf", [2.0])
	send("g-ram")
	tick(5)
	var from: Vector2 = shoved[0].pos
	tick(12)
	ok((shoved[0].pos - from).dot(p.dir) > 1.5 and shoved[0].hover < 0.1, "頂肩（撞牆）：只推了 %.1f 公尺" % (shoved[0].pos - from).dot(p.dir))
	# 躍斬・踏敵：砸中才有第二跳
	for q in [[1.8, 4], [30.0, 2]]:
		only("g-leap", 10, {}, 1)
		put.call("boar", [q[0]])
		send("g-leap")
		var n := {}
		while p.art != "":
			n[p._i] = true
			tick()
		ok(n.size() == q[1], "躍斬（踏敵）敵人在 %.0f 公尺：做了 %d 段" % [q[0], n.size()])
	# 壓劍：撐愈久愈重；不動什麼都打不斷；半壓只能蓄一半
	var press := func(alt: int, hold: int) -> float:
		only("g-press", 10, {}, alt)
		var l: Array = put.call("boar", [2.4])
		send("g-press")
		var res := 0
		for k in 200:
			if k == hold:
				p.press("g-press")
			res = maxi(res, p.resist() if p.art != "" else 0)
			pin.call(l[0], p.pos + p.dir * 2.4)
			seed(3)
			tick()
			if p.art == "":
				break
		ok(res == (3 if alt == 0 else 2), "壓劍 %d 撐著的抵抗是 %d" % [alt, res])
		return lost.call(l)
	var p0: float = press.call(-1, 10)
	var p1: float = press.call(-1, 70)
	var p2: float = press.call(1, 70)
	press.call(0, 30)
	ok(p1 > p0 * 2.0 and p2 < p1 * 0.75 and p2 > p0, "壓劍：剛舉 %.0f、撐滿 %.0f、半壓 %.0f" % [p0, p1, p2])
	# 斷岳覺醒：裂縫兩旁也打得到
	var side := func(alt: int) -> float:
		only("g-cleave", 10, {}, alt)
		var l: Array = put.call("boar", [7.0, 5.0])      # 正前方放一隻給他瞄
		l[0].pos += Vector2(-p.dir.y, p.dir.x) * 4.4
		var at: Vector2 = l[0].pos
		var front: Vector2 = l[1].pos      # 給他瞄的那一隻也要釘住：放著牠會繞著走，第二段重新瞄的時候劈的方向就跟著偏
		pin.call(l[1], front)
		send("g-cleave")
		while p.art != "":
			pin.call(l[0], at)
			pin.call(l[1], front)
			tick()
		return lost.call([l[0]])
	var s0: float = side.call(-1)
	var s1: float = side.call(2)
	ok(s0 == 0.0 and s1 > 0.0, "斷岳：旁邊將近四公尺，平常 %.0f、覺醒 %.0f" % [s0, s1])
	# 連掃、不死不休、慣勢、戰血、沉劍
	only("g-sweep", 1, {"g-gale": 5})
	put.call("boar", [1.5, 1.6, 1.7, 1.8])
	for k in w.enemies.size():
		w.enemies[k].pos = p.pos + p.dir.rotated(k * 0.5 - 0.75) * 1.8
	run.call("g-sweep")
	ok(is_equal_approx(p.gift, 40.0) and p._easy, "連掃滿級掃中四隻：下一招 +%.0f%%、不耗耐力 %s" % [p.gift, p._easy])
	p.cds.clear()
	p.st = 80.0
	send("g-sweep")
	ok(p.st >= 80.0 and p.gift == 0.0, "連掃：下一招還是耗了耐力（剩 %.0f）" % p.st)
	only("g-quake", 1, {"g-grudge": 5})
	put.call("boar", [1.8])
	p.st = 40.0
	send("g-quake")
	var st0: float = p.st
	for k in 19:
		tick()
	ok(is_equal_approx(p.spite, 50.0) and p.st >= st0 + 7.9, "不死不休：下一劍 +%.0f%%、耐力 %.0f → %.0f" % [p.spite, st0, p.st])
	only("g-sweep", 1, {"g-mom": 5})
	put.call("boar", [1.6])
	p.hurt(w.enemies[0], {"dmg": 1.0}, p.dir)
	tick(120)
	ok(p.rage == 1, "慣勢滿級：四秒沒打中就歸零了")
	tick(80)
	ok(p.rage == 0, "慣勢滿級：六秒多沒打中還沒歸零")

	# ---- 破甲士・半劍 ----
	for q in [[-1, false], [1, true]]:
		only("g-pierce", 10, {}, q[0])
		var l: Array = put.call("boar", [1.8])
		run.call("g-pierce")
		ok(w.ails.has(l[0], "bleed") == q[1], "精準刺擊 %d 的流血：%s" % [q[0], w.ails.has(l[0], "bleed")])
	for q in [[-1, 8.0], [0, 16.0], [1, 4.0]]:
		only("g-crack", 10, {}, q[0])
		var l: Array = put.call("boar", [1.6])
		send("g-crack")
		var most := 0.0
		while p.art != "":
			tick()
			most = maxf(most, w.ails.of.get(l[0], {}).get("crack", 0.0))
		ok(absf(most - q[1]) < 0.4, "碎甲 %d：破甲 %.1f 秒" % [q[0], most])
	only("g-crack", 10, {}, 0)
	var two: Array = put.call("boar", [1.6, 3.0])
	for e in two:
		p.hurt(e, {"dmg": 1.0, "crack": 12.0, "solo": 1}, p.dir)
	ok(not w.ails.has(two[0], "crack") and w.ails.has(two[1], "crack"), "碎甲（深裂）同時有兩隻破甲")
	for q in [[-1, 1], [0, 2], [1, 3]]:
		only("g-hook", 10, {}, q[0])
		var l: Array = put.call("boar", [1.5])
		send("g-hook")
		var n := 0
		var up := false
		var hp0: float = l[0].hp
		while p.art != "":
			tick()
			n += int(l[0].hp < hp0)
			hp0 = l[0].hp
			up = up or w.ails.lifted(l[0])
		ok(n == q[1] + (1 if q[0] == 1 else 0) or n == q[1], "劍柄重擊 %d：打了 %d 下" % [q[0], n])
		ok(up == (q[0] == 0), "劍柄重擊 %d 打上半空：%s" % [q[0], up])
	# 掀甲：有破甲才倒；頭目要翻身加上破甲三次；奪甲撿得到
	var pry := func(kind: String, alt: int, cracks: int) -> Array:
		only("g-pry", 10, {}, alt)
		var l: Array = put.call(kind, [2.4])
		l[0].set_state("idle")
		for k in cracks:
			w.ails.afflict(l[0], {"crack": 9.0}, p.dir, p)
		send("g-pry")
		var fell2 := false
		while p.art != "":
			tick()
			fell2 = fell2 or down.call(l[0])
			if kind == "bear":
				pin.call(l[0], l[0].pos)
		for k in 30:
			tick()
			if not f.plates.is_empty() and f.plates[0].t > 0.5:
				p.pos = f.plates[0].p
		return [fell2, p.buffs.has("plate")]
	ok(pry.call("boar", -1, 0) == [false, false], "掀甲：沒破甲也掀倒了")
	ok(pry.call("boar", -1, 1) == [true, false], "掀甲：破甲中的野豬沒倒")
	ok(pry.call("boar", 0, 1) == [true, true], "掀甲（奪甲）：撿不到甲片")
	ok(pry.call("bear", -1, 3)[0] == false, "掀甲：沒選翻身也掀倒頭目")
	ok(pry.call("bear", 1, 2)[0] == false, "掀甲（翻身）：頭目只破甲兩次就倒了")
	ok(pry.call("bear", 1, 3)[0], "掀甲（翻身）：頭目破甲三次還掀不倒")
	# 破甲穿擊覺醒：刺穿那一下失衡過了，扭轉劍身再倒一次
	for alt in [-1, 2]:
		only("g-drill", 10, {}, alt)
		var l: Array = put.call("bear", [3.0])
		send("g-drill")
		var fell2 := false
		while p.art != "":
			if p._i < 2:
				l[0].state = "idle"
				l[0].poise = 0.0
			tick()
			fell2 = fell2 or p._i == 2 and l[0].state == "stagger"
		ok(fell2 == (alt == 2), "破甲穿擊%s：頭目失衡 %s" % ["覺醒" if alt == 2 else "", fell2])

	# ---- 破甲士・獵獸 ----
	var leg := func(alt: int, kind: String, state: String) -> int:      # 掃第幾次才倒
		only("g-leg", 10, {}, alt)
		var l: Array = put.call(kind, [2.0])
		for k in 3:
			l[0].pos = p.pos + p.dir * 2.0
			l[0].set_state(state)
			p.cds.clear()
			send("g-leg")
			while p.art != "":
				if not down.call(l[0]) and p._i == 0:
					l[0].state = state
					l[0].t = 0.1
				tick()
				if down.call(l[0]):
					return k + 1
		return 0
	ok(leg.call(-1, "boar", "idle") == 2 and leg.call(0, "boar", "idle") == 1, "斷足：該掃兩次才倒，雙掃一招就倒")
	ok(leg.call(1, "boar", "charge") == 1 and leg.call(-1, "boar", "charge") == 2, "斷足（絆衝）：衝鋒的野豬該一次就倒")
	ok(leg.call(-1, "bear", "idle") == 2, "斷足：頭目掃兩次要失衡")
	# 鋸斬・抽鋸：再按一次就抽劍退開
	only("g-saw", 10, {}, 1)
	put.call("boar", [1.6])
	send("g-saw")
	while p.art != "" and p._i == 0:
		tick()
	tick(5)
	p.press("g-saw")
	tick(4)
	ok(p._i == 2, "鋸斬（抽鋸）按了沒有抽劍：第 %d 個動作" % p._i)
	from = p.pos
	while p.art != "":
		tick()
	ok((p.pos - from).dot(p.dir) < -2.5, "鋸斬（抽鋸）只退了 %.1f 公尺" % -(p.pos - from).dot(p.dir))
	# 踏背斬・騎背、掛劍：大型的真的在背上，小型的踩在腳邊
	for q in [["g-stepon", 1, "bear"], ["g-hang", -1, "bear"], ["g-hang", -1, "boar"], ["g-hang", -1, "wolf"], ["g-stepon", 1, "wolf"]]:
		only(q[0], 10, {}, q[1])
		var l: Array = put.call(q[2], [3.0])
		send(q[0])
		var up := 0.0
		var on := 0
		while p.art != "":
			tick()
			if p.perch != null:
				on += 1
				up = maxf(up, p.y - l[0].y)
		if q[2] == "wolf":
			ok(on == 0 and lost.call(l) > 60.0, "%s：小型敵人不該爬上去（%d 格、%.0f 傷害）" % [q[0], on, lost.call(l)])
		else:
			ok(on > 20 and up > l[0].height * 0.6, "%s 掛在 %s 背上 %d 格、最高 %.1f 公尺" % [q[0], q[2], on, up])
		tick(40)
		ok(p.on_ground and p.perch == null and p.state in ["idle", "run"], "%s 之後沒有回到地上（%s）" % [q[0], p.state])
	# 掛劍：耐力見底被甩下來、再按一次提早下來、拖得動、跳得遠
	only("g-hang", 1, {})
	put.call("bear", [3.0])
	send("g-hang")
	while p.perch == null and p.art != "":
		tick()
	tick(6)
	p.st = 6.0
	tick(16)
	ok(p.perch == null and p.state in ["hurt", "down"], "掛劍：耐力見底沒有被甩下來（%s）" % p.state)
	var hang := func(alt: int, early: bool) -> Array:
		only("g-hang", 10, {}, alt)
		var l: Array = put.call("boar", [3.0])
		send("g-hang")
		while p.perch == null and p.art != "":
			tick()
		var a: Vector2 = l[0].pos
		var n := 0
		p.input.move = Vector2(0, -1)
		var goto: Vector2 = p.input.world_move()
		while p.perch != null:
			n += 1
			if early and n == 12:
				p.press("g-hang")
			l[0].state = "idle"
			tick()
		p.input.move = Vector2.ZERO
		var moved: float = (l[0].pos - a).dot(goto)
		while p.art != "" or not p.on_ground:
			tick()
		return [n, moved, p.pos.distance_to(l[0].pos)]
	var h0: Array = hang.call(-1, false)
	var h1: Array = hang.call(0, false)
	var h2: Array = hang.call(1, false)
	var h3: Array = hang.call(-1, true)
	ok(h0[0] > 80 and h3[0] < 20, "掛劍：掛了 %d 格，提早下來 %d 格" % [h0[0], h3[0]])
	ok(h1[1] > h0[1] + 3.0, "掛劍（拖行）：平常動了 %.1f 公尺、拖行 %.1f 公尺" % [h0[1], h1[1]])
	ok(h2[2] > h0[2] + 3.0, "掛劍（跳離）：平常離 %.1f 公尺、跳離 %.1f 公尺" % [h0[2], h2[2]])
	# 屠龍覺醒：拖著劍跑過背脊
	for alt in [-1, 2]:
		only("g-dragon", 10, {}, alt)
		var l: Array = put.call("bear", [5.0])
		send("g-dragon")
		var on := 0
		while p.art != "":
			tick()
			on += int(p.perch != null)
		ok((on > 20) == (alt == 2) and lost.call(l) > 300.0, "屠龍%s：在背上 %d 格、傷害 %.0f" % ["覺醒" if alt == 2 else "", on, lost.call(l)])
	# 被動：居高臨下、剝甲、抓握
	only("g-crack", 1, {"g-back": 5, "g-rend": 5})
	var one: Array = put.call("bear", [2.4])
	var reck := func() -> Dictionary: return p._reckon(one[0], {"dmg": 1000.0}, p.dir, {"pw": 1.0, "tags": [], "core": false, "soak": 0.0, "crit": -99.0, "hid": false}, false, true)
	var avg := func() -> float: return range(40).reduce(func(m, _k): return m + reck.call().dmg, 0.0) / 40.0
	one[0].set_state("idle")
	var g0: float = avg.call()
	var lv0: int = reck.call().lv
	p.on_ground = false
	var g1: float = avg.call()
	p.on_ground = true
	ok(absf(g1 / g0 - 1.3) < 0.03, "居高臨下滿級：半空中 %.2f 倍" % (g1 / g0))
	w.ails.afflict(one[0], {"crack": 5.0}, p.dir, p)
	ok(reck.call().lv == lv0 + 1, "剝甲滿級：打破甲中的敵人打斷 %d → %d" % [lv0, reck.call().lv])
	var c0: float = w.ails.of[one[0]].crack
	p.hurt(one[0], {"dmg": 1.0}, p.dir)
	ok(absf(w.ails.of[one[0]].crack - c0 - 1.0) < 0.01, "剝甲滿級：破甲該延長一秒，%.1f → %.1f" % [c0, w.ails.of[one[0]].crack])

	# ---- 魔劍士補的變化 ----
	for q in [[-1, 12.0, 1.0], [0, 6.0, 2.0]]:
		only("m-edge", 10, {}, q[0])
		put.call("boar", [9.0])
		send("m-edge")
		tick(12)
		ok(absf(p.buffs.edge - q[1]) < 0.4 and p.edge.thick == q[2], "附刃 %d：%.1f 秒、%.0f 倍" % [q[0], p.buffs.edge, p.edge.thick])
	var recast := func(wait: int) -> float:
		only("m-edge", 10, {}, 1)
		var l: Array = put.call("boar", [2.6])
		run.call("m-edge")
		for k in wait:
			pin.call(l[0], p.pos + p.dir * 9.0)
			tick()
		p.mp = 0.0
		pin.call(l[0], p.pos + p.dir * 2.6)
		seed(3)
		send("m-edge")
		ok(p.art == "m-edge" and p._i == 1, "附刃（引刃）：第二次按沒有收刃（%s、%d）" % [p.art, p._i])
		while p.art != "":
			tick()
		ok(not p.buffs.has("edge") and p.cds.has("m-edge"), "附刃（引刃）：收刃之後附刃還在")
		return lost.call(l)
	var full: float = recast.call(2)
	var late: float = recast.call(330)
	ok(full > late * 1.3, "附刃（引刃）：剛附上 %.0f、快沒了 %.0f" % [full, late])
	for q in [[-1, "back", 5], [0, "side", 5], [1, "back", 1]]:
		only("m-slip", 10, {}, q[0])
		put.call("boar", [3.0])
		from = p.pos
		var face: Vector2 = p.dir
		send("m-slip")
		var n := 0
		while p.art != "":
			tick()
			n = maxi(n, f._l.wave.size())
		var go2: Vector2 = p.pos - from
		var off: float = absf(go2.dot(Vector2(-face.y, face.x)))
		ok((off > 3.0) == (q[1] == "side") and n == q[2], "流月 %d：往後 %.1f、往旁 %.1f、%d 道" % [q[0], -go2.dot(face), off, n])
	for q in [[-1, 55, false], [1, 97, false], [0, 55, true]]:
		only("m-borrow", 10, {}, q[0])
		var l: Array = put.call("boar", [7.0])
		var at: Vector2 = l[0].pos
		send("m-borrow")
		var n := 0
		while p.art != "" and p._i == 0:
			pin.call(l[0], at)
			tick()
			n += 1
		ok(absi(n - q[1]) <= 3, "借月 %d 立了 %d 格" % [q[0], n])
		p.set_state("idle")
		p.cds.clear()
		p.mp = 100.0
		send("m-borrow")
		tick(8)
		p.inv = 0.0
		p.take_hit({"dmg": 30.0, "dir": -p.dir, "src": l[0]})
		while p.art != "":
			if lost.call(l) == 0.0:
				pin.call(l[0], at)
			tick()
		ok((lost.call(l) > 0.0) == q[2], "借月 %d：退到七公尺外的對手吃了 %.0f" % [q[0], lost.call(l)])
	for q in [[-1, 8.0, 99.0], [1, 3.0, 8.0]]:
		only("m-ring", 10, {}, q[0])
		put.call("boar", [40.0])
		from = p.pos
		run.call("m-ring")
		ok(p.pos.distance_to(from) > q[1] and p.pos.distance_to(from) < q[2], "貫月 %d 衝了 %.1f 公尺" % [q[0], p.pos.distance_to(from)])
	only("m-ring", 10, {}, 0)
	var pick: Array = put.call("wolf", [3.0])
	send("m-ring")
	var most := 0.0
	while p.art != "":
		tick()
		most = maxf(most, pick[0].hover)
	ok(most > 1.0, "貫月（挑月）只挑起 %.1f 公尺" % most)
	# 月牙亂舞覺醒：軌跡停在空中，最後一起落下；被打斷就散掉
	only("m-dance", 5, {}, 2)
	put.call("boar", [2.0])
	send("m-dance")
	var kept := 0
	while p.art != "":
		tick()
		kept = maxi(kept, f.hung.size())
	ok(kept == 6 and f.hung.is_empty(), "月牙亂舞覺醒：停了 %d 道、最後剩 %d 道" % [kept, f.hung.size()])
	only("m-dance", 5, {}, 2)
	put.call("boar", [2.0])
	send("m-dance")
	while f.hung.size() < 2:
		tick()
	p.set_state("idle")
	tick(2)
	ok(f.hung.is_empty(), "月牙亂舞覺醒：中斷之後刀痕還停在空中")
	var moon := func(alt: int) -> float:
		only("m-moon", 10, {}, alt)
		var l: Array = put.call("bear", [2.0])
		run.call("m-moon")
		return lost.call(l)
	var m0: float = moon.call(-1)
	var m1: float = moon.call(2)
	ok(m1 > m0 * 1.15, "月下覺醒：傷害 %.0f → %.0f" % [m0, m1])
	p.buffs.clear()
	f.clear()

## 新版魔劍士：每個被動、二選一說的都要真的發生
func _case_moon() -> void:
	var p = main.player
	var w = main.world
	var f: ArtFx = w.fxs
	w.sandbox.god = true
	# 只放一道劍氣，敵人排成一直線，回傳每一隻吃了多少
	var line := func(on: Dictionary, h: Dictionary, far: Array, kind: String = "boar", dice: int = 5) -> Array:
		only("m-half", 1, on)
		f.clear()
		for e in w.enemies:
			e.root().queue_free()
		w.enemies.clear()
		w.ails.clear()
		w.auto = false
		p.ctx = {"pw": 1.0, "tags": ["wave", "moon"], "core": false, "id": "m-half", "soak": 0.0, "crit": 0.0, "hid": false}
		var l := []
		for d in far:
			l.append(w.add_enemy(w.make_enemy(kind, p.pos + p.dir * d, 0)))
		var hp := l.map(func(e): return e.hp)
		seed(dice)
		ArtEvents.run(p, "wave", h)
		for i in 60:
			f.step(1.0 / 30.0)
		var out := []
		for k in l.size():
			out.append(hp[k] - l[k].hp)
		return out
	var plain := {"dmg": 20.0, "size": 2.4, "v": 16.0, "life": 0.7, "roll": 0.0, "el": "moon"}
	var base: Array = line.call({}, plain, [3.0, 5.0, 7.0, 9.0])
	ok(base.min() > 0.0 and base.max() - base.min() <= 3.0, "劍氣沒有貫穿一整排：%s" % [base])
	var thru: Array = line.call({"m-thru": 4}, plain, [3.0, 5.0, 7.0, 9.0])
	ok(thru[1] > thru[0] and thru[2] > thru[1] and thru[3] > thru[2], "穿月：每貫穿一個要更痛，實際 %s" % [thru])
	var far1: Array = line.call({}, plain, [14.5])
	var far2: Array = line.call({"m-long": 5}, plain, [14.5])
	ok(far1[0] <= 0.0 and far2[0] > 0.0, "長鋒：十四公尺半外原本 %s、學滿 %s" % [far1, far2])
	var one := 0.0      # 每一下傷害有正負 8% 的隨機，只比一次會誤報，取 12 次的平均
	var echo := 0.0
	for k in 12:
		one += line.call({}, plain, [4.0], "boar", k)[0] / 12.0
		echo += line.call({"m-apex": 5}, plain, [4.0], "boar", k)[0] / 12.0
	ok(absf(echo / one - 1.4) < 0.08, "月影滿級：原本 %.1f，加上影子 %.1f，應該是 1.4 倍" % [one, echo])
	p.mp = 0.0
	var mp0 := []
	for k in [0, 5]:
		only("m-half", 1, {"m-flow": k})
		p.mp = 10.0
		var l: Array = line.call({"m-flow": k}, plain, [3.0, 5.0, 7.0])
		mp0.append(p.mp)
		ok(l.min() > 0.0, "聚魔：劍氣沒打到")
	# line 會把魔力補滿再放，所以改成直接看劍氣命中時加了多少
	only("m-half", 1, {"m-flow": 5})
	p.mp = 50.0
	p.ctx = {"pw": 1.0, "tags": ["wave"], "core": false, "id": "", "soak": 0.0, "crit": 0.0, "hid": false}
	foe("boar", 3.0)
	f.clear()
	ArtEvents.run(p, "wave", plain)
	for i in 30:
		f.step(1.0 / 30.0)
	ok(is_equal_approx(p.mp, 51.0), "聚魔滿級：打中一個該回 1 點魔力，實際 %.1f" % (p.mp - 50.0))
	# 高度：一般的打不到天上的蝙蝠，雙交打得到
	for q in [[-1, false], [0, true]]:
		only("m-half", 10, {}, q[0])
		f.clear()
		var e = foe("bat", 6.0)
		e.hover = 3.4
		var h0: float = e.hp
		var calm: String = e.state
		cast("m-half")
		for i in 90:
			if e.hp == h0:      # 讓牠一直停在天上，不要自己俯衝下來挨打
				e.state = calm
				e.t = 0.0
			e.hover = 3.4
			e.pos = p.pos + p.dir * 6.0 if i < 14 else e.pos
			tick()
		ok((e.hp < h0) == q[1], "弦月%s打天上的蝙蝠：少了 %.0f" % ["（雙交）" if q[1] else "", h0 - e.hp])
	# 附刃：第 10 級每一刀都放，第 15 級最後一刀放大月牙
	for q in [[1, 1], [10, 3]]:
		only("m-edge", q[0], {})
		f.clear()
		cast("m-edge")
		tick(24)
		var n := 0
		for k in 3:
			p.input.attack = true
			tick(2)
			p.input.attack = false
			for i in 24:
				var was: int = f._l.wave.size()
				tick()
				n += maxi(0, f._l.wave.size() - was)
		ok(n == q[1], "附刃第 %d 級：三下連段放出 %d 道劍氣，該是 %d 道" % [q[0], n, q[1]])
	# 借月：背後來的也擋得下，擋下時月暈回魔力
	for back in [false, true]:
		only("m-borrow", 1, {"m-halo": 5})
		cast("m-borrow")
		tick(8)
		var src = w.enemies[0]
		src.pos = p.pos + p.dir * (-2.0 if back else 2.0)
		p.inv = 0.0
		p.mp = 40.0
		var hp0: float = p.hp
		p.take_hit({"dmg": 30.0, "dir": (p.pos - src.pos).normalized(), "src": src})
		tick(1)
		ok(p.hp == hp0 and p._i == 1 and p.buffs.has("halo") and p.mp >= 59.0, "借月%s：少了 %.0f 血、第 %d 個動作、魔力 %.0f" % ["擋背後" if back else "", hp0 - p.hp, p._i, p.mp])
	# 流月：往後滑的時候打不到，劍氣往前飛
	only("m-slip", 1, {})
	var from: Vector2 = p.pos
	var face: Vector2 = p.facing()
	cast("m-slip")
	tick(6)
	ok(p.take_hit({"dmg": 30.0, "dir": Vector2.DOWN, "src": w.enemies[0]}) == "miss", "流月滑開的途中還會被打到")
	tick(10)
	ok((p.pos - from).dot(face) < -3.0 and p.dir.dot(face) > 0.9, "流月：往後退了 %.1f 公尺、面向差 %.2f" % [-(p.pos - from).dot(face), p.dir.dot(face)])
	# 殘輪：近身砍中就多一輪，最多三輪，八秒後消失
	only("m-half", 1, {"m-round": 5})
	f.clear()
	var e3 = foe("boar", 1.6)
	for k in 5:
		e3.hp = e3.max_hp
		e3.pos = p.pos + p.dir * 1.6
		p.hurt(e3, {"dmg": 1.0}, p.dir)
		tick(18)
	ok(p.moons.size() == 3, "殘輪：砍中五次之後有 %d 輪" % p.moons.size())
	var h1: float = e3.hp
	for i in 30:
		e3.pos = p.pos + p.dir * 1.6
		tick()
	ok(e3.hp < h1, "繞身的月刃沒有割到貼身的敵人")
	e3.pos = p.pos + p.dir * 20.0
	tick(250)
	ok(p.moons.is_empty(), "繞身的月刃八秒後還有 %d 輪" % p.moons.size())
	# 放核心回魔力、打倒回魔力、命中讓敵人變慢（之後法杖會用到）
	only("m-dance", 1, {})
	fx([["coremp", "", 30.0]])
	p.mp = 50.0
	cast("m-dance")
	tick(3)
	ok(p.mp > 60.0, "放核心回 30 點之後魔力 %.0f" % p.mp)
	only("m-half", 1, {})
	fx([["killmp", "", 8.0]])
	p.mp = 50.0
	p.killed(null)
	ok(is_equal_approx(p.mp, 58.0), "打倒敵人回 8 點之後魔力 %.0f" % p.mp)
	only("m-half", 1, {})
	fx([["chill", "", 50.0]])
	var slow := 0
	for k in 60:
		w.ails.clear()
		var e = w.enemies[0]
		e.hp = e.max_hp
		p.hurt(e, {"dmg": 1.0}, p.dir)
		slow += int(w.ails.has(e, "slow"))
	ok(slow > 18 and slow < 42, "該有五成機率變慢，六十下只有 %d 下" % slow)
	f.clear()
	p.moons.clear()

## 說明怎麼寫，算起來就要怎麼算
func _case_words() -> void:
	var p = main.player
	var w = main.world
	# 沉腰：蓄力途中也要減傷，站著不動就沒有
	var loss := func(st: String, k: int) -> float:
		use("greatsword", Growth.first("greatsword"), 1)
		grow().stage["g-mass"] = k
		grow().touch()
		go()
		tick(4)
		w.sandbox.god = false
		p.hp = p.profile.max_hp()
		p.inv = 0.0
		p.set_state(st)
		p.take_hit({"dmg": 40.0, "dir": Vector2.UP, "src": w.enemies[0]})
		w.sandbox.god = true
		return p.profile.max_hp() - p.hp
	var a: float = loss.call("ready", 0)
	var b: float = loss.call("ready", 5)
	ok(is_equal_approx(b, a * 0.7), "沉腰：蓄力途中受傷 %.1f，學滿之後 %.1f" % [a, b])
	ok(is_equal_approx(loss.call("idle", 5), a), "沉腰：沒在蓄力也減傷")
	# 「緩慢或定身的敵人傷害 +N%」：兩種都中也只加一次
	for m in TREES:
		for id in Arts.W[m].order:
			var n := Arts.node(m, id)
			if n.kind != "p" or n.fx[0][0] != "vs" or not n.say.contains("或"):
				continue
			use(m, Growth.first(m), 1)
			grow().of(m).job = maxi(0, n.job)
			var e = foe("boar", 3.0)
			w.ails.of[e] = {"slow": 9.0, "root": 9.0, "burn": 9.0, "bleed": 9.0}
			e.set_state("stun")
			for k in [n.top - 1, n.top]:      # 差一級只有每級加的；滿級另外送的那一種狀態分開算
				grow().stage[id] = k
				grow().touch()
				var v: float = p._on(e, -e.facing())
				var due: float = n.fx[0][2] * k
				for f in n.full.fx if n.has("full") and k >= n.top else []:
					if f[0] == "vs":
						due += f[2]
				ok(is_equal_approx(v, due), "%s 第 %d 級：說明是 +%s%%，全部狀態都中時加了 %s%%" % [n.name, k, Arts.num(due), Arts.num(v)])
	# 看破反擊：下一招剛好是反擊斬也要加
	var pw := func(k: int) -> float:
		use("sword", "s-ripo", 1)
		grow().stage["s-read"] = k
		grow().touch()
		go()
		tick(4)
		p.buff("read", 5.0)
		p.press("s-ripo")
		tick(2)
		return p.ctx.pw
	a = pw.call(0)
	b = pw.call(5)
	ok(is_equal_approx(b, a * 1.4), "看破反擊：反擊斬的倍率 %.2f，學滿之後 %.2f" % [a, b])
	# 副手擲短劍是投擲，看技巧
	var by := func(k: String) -> float:
		use("sword", Growth.first("sword"), 1)
		grow().set_off("dagger")
		p.profile.attrs[k] = 20
		go()
		tick(4)
		p.press_off()
		tick(2)
		p.profile.attrs[k] = 0
		return p.ctx.pw
	a = by.call("str")
	b = by.call("dex")
	ok(b > a * 1.5, "副手擲短劍：力量 20 時 %.2f 倍、技巧 20 時 %.2f 倍" % [a, b])
	grow().set_off("")

## 放在地上的、飛出去的東西
func _case_things() -> void:
	var p = main.player
	var w = main.world
	var f: ArtFx = w.fxs
	use("sword", Growth.first("sword"), 1)
	go()
	tick(4)
	var c := {"pw": 1.0, "tags": ["light"], "core": false, "id": "", "soak": 0.0, "crit": 0.0, "hid": false}
	var at: Vector2 = p.pos
	var up := func() -> int: return f._rocks.filter(func(r): return r.kind == "slab" and r.n.visible).size()
	# 第三面石牆擠掉第一面，石板也要一起收
	f.clear()
	for i in 3:
		f.wall(p, c, at + Vector2(0, 5 + i * 2), Vector2(0, 1), {"T": 6.0, "n": 3, "dmg": 1.0})
		tick(6)
	ok(f._l.wall.size() == 2 and up.call() == 6, "放第三面石牆後：牆 %d 面、石板 %d 塊" % [f._l.wall.size(), up.call()])
	# 模型滿了、閒著的都是別種石頭時，要換掉閒著的，不能去拆還立著的牆
	f.clear()
	while f._rocks.size() < ArtFx.ROCKS:
		f._rock("spike")
	for r in f._rocks:
		r.kind = "spike"
		f._free_rock(r)
	for i in 2:
		f.wall(p, c, at + Vector2(0, 5 + i * 2), Vector2(0, 1), {"T": 6.0, "n": 3, "dmg": 1.0})
		tick(6)
	ok(up.call() == 6 and f._rocks.size() == ArtFx.ROCKS, "石頭模型滿了再放兩面牆：石板 %d 塊、模型 %d 個" % [up.call(), f._rocks.size()])
	# 牆與陷阱的上限一人一份，朋友放的不會擠掉自己的
	var q = w.add_player(PlayerProfile.hero(), PlayerInput.new(), "maggie")
	q.pos = at + Vector2(3, 0)
	f.clear()
	for by in [p, q]:
		for i in 2:
			f.wall(by, c, at + Vector2(0, 5 + i * 2), Vector2(0, 1), {"T": 6.0, "n": 3, "dmg": 1.0})
		for i in 4:
			f.trap(by, c, at + Vector2(i * 2 - 4, 12), Vector2(0, 1), {"r": 1.0, "dmg": 1.0, "T": 20.0})
	ok(f._l.wall.size() == 4 and f._l.trap.size() == 8, "兩個人各放兩面牆、四個陷阱，剩下 %d 面、%d 個" % [f._l.wall.size(), f._l.trap.size()])
	w.remove_player(q)
	# 放出去之後，施放者跳起來或走到別的高度，照樣打得到
	for k in ["wall", "rend"]:
		f.clear()
		var e = foe("boar", 3.0)
		e.home = e.pos
		var h0: float = e.hp
		var d: Vector2 = (e.pos - at).normalized()
		if k == "wall":
			f.wall(p, c, e.pos, d, {"T": 1.0, "n": 3, "dmg": 10.0})
		else:
			f.rend(p, c, at, d, {"d": 8.0, "w": 0.8, "v": 20.0, "dmg": 10.0})
		for i in 20:
			p.y = Forest.height(p.pos.x, p.pos.y) + 5.0
			f.step(1.0 / 30.0)
		ok(e.hp < h0, "%s：施放者跳起來就打不到" % k)
	p.y = Forest.height(p.pos.x, p.pos.y)
	# 飛盾飛回來要和飛出去一樣快
	f.clear()
	foe("boar", 40.0)
	f.shot(p, c, "shield", p.ground() + Vector3(0, 1.2, 0), Vector3(p.dir.x, 0, p.dir.y) * 24.0, {"dmg": 1.0, "back": true, "life": 0.5}, 0.0)
	var o: Dictionary = f._l.shot[0]
	var fast := [0.0, 0.0]
	for i in 60:
		var a: Vector3 = o.p
		var was: bool = o.back
		f.step(1.0 / 30.0)
		if f._l.shot.is_empty():
			break
		if o.back == was:
			fast[int(was)] = maxf(fast[int(was)], o.p.distance_to(a) * 30.0)
	ok(fast[1] > fast[0] * 0.9, "飛盾出去每秒 %.1f 公尺，回來 %.1f" % fast)
	f.clear()
	# 剛好和敵人站在同一點：算不出方向，要維持原來的面向
	for how in ["輕擊", "招式"]:
		use("dagger", Growth.first("dagger"), 1)
		go()
		tick(4)
		var e = foe("bear", 3.0)
		e.pos = p.pos
		if how == "輕擊":
			p.input.attack = true
			tick(2)
			p.input.attack = false
		else:
			p.press(Growth.first("dagger"))
		var lost := false
		for i in 20:
			e.pos = p.pos
			tick()
			lost = lost or p.dir == Vector2.ZERO
		ok(not lost, "和敵人站在同一點用%s，面向變成零" % how)
	# 連線時別人打中敵人：自己的畫面不頓也不晃
	for kind in ["boar", "bat"]:
		var e = foe(kind, 3.0)
		w._hold = 0.0
		w.shake = 0.0
		e.apply_hit(5, {"dir": Vector2(0, 1), "src": p, "heavy": true, "remote": true})
		ok(w._hold == 0.0 and w.shake == 0.0, "別人打中%s，自己的畫面頓了 %.2f 秒、晃 %.2f" % [e.kind, w._hold, w.shake])

const PAGES := ["item", "craft", "筆記", "wound", "weapon", "skill", "cards", "field", "set"]

## 每一頁在各種手機尺寸都要放得下
func _pages() -> void:
	Game.settings.landscape = false
	main.set_process(true)      # 上面那排快捷鍵要不要出現，是每格決定的
	for s in FitCheck.SIZES:
		get_tree().root.size = Vector2i(s[0], s[1])
		await get_tree().process_frame
		var no: Array = []
		for t in ["標題", "場上", "item", "craft", "筆記", "wound", "weapon", "skill", "field", "set"]:
			main.menu.visible = false
			main.menu.bench.notes = t == "筆記"
			main._start(false)
			if t == "標題":
				main._show_title()
			elif t != "場上":
				main._open_tab("craft" if t == "筆記" else t)
			for i in 3:
				await get_tree().process_frame
			for e in FitCheck.bad(main.ui, main._area):
				no.append("%s：%s" % [t, e])
		main.menu.visible = false
		main._start(false)
		await get_tree().process_frame
		no.append_array(FitCheck.words(main))
		ok(no.is_empty(), "%d×%d（寬 %.1f 字）：%s" % [s[0], s[1], main._area.x / main._fs, "\n    ".join(no)])
	main.menu.visible = false
	print("試了 %d 種畫面大小" % FitCheck.SIZES.size())
	# 標題的兩顆開始鍵：自己配點的從選職業開始，直接停在技能頁；全部學會的直接上場
	grow().pick("dao")
	main._show_title()
	main._begin(Arts.MAX_LV)
	await get_tree().process_frame
	ok(not grow().free and grow().lv() == Arts.MAX_LV and grow().job() < 0 and grow().left() == Arts.MAX_LV - 1, "「自己配點」：全部學會 %s、熟練度 %d、職業 %d、剩 %d 點" % [grow().free, grow().lv(), grow().job(), grow().left()])
	ok(main.playing and main.menu.visible and main.menu.tab == "skill", "「自己配點」沒有停在技能頁")
	main.menu.close()
	main._show_title()
	main._begin(0)
	await get_tree().process_frame
	ok(grow().free and main.playing and not main.menu.visible, "「全部學會」沒有直接上場")

## 每個場地都跑二十秒，照按四招、核心、副手和普攻
func _fields(ws: Array) -> void:
	var w = main.world
	var p = main.player
	for m in ws:
		for j in Arts.W[m].jobs.size():
			for f in w.FIELDS:
				w.sandbox.god = true
				var g := grow()
				g.free = true
				g.stage.clear()
				g.pick(m)
				g.choose(j)
				w.go(f)
				for i in 600:
					p.input.attack = i % 40 in [30, 31, 32]
					if i % 25 == 5:
						p.press(g.slots()[i / 25 % 4])
					elif i % 90 == 60:
						p.press_off()
					elif i % 100 == 80:
						p.press(g.core())
					tick()
				p.input.attack = false
				ok(p.alive(), "%s 在 %s 倒下" % [m, f])
				ok(is_finite(p.pos.x) and p.y > -20.0, "%s 在 %s 掉出地圖" % [m, f])
		print("場地 %s：討伐累計 %d" % [m, w.kills])

## 巨熊打不打得死、會不會打人。每個職業照順序出招，最多打 90 秒
func _bear(ws: Array) -> void:
	var g := grow()
	var p = main.player
	var w = main.world
	var rounds := maxi(1, int(OS.get_environment("N")))      # 一場看不出強弱，可以用 N=8 多打幾場
	var lv: int = int(OS.get_environment("LV")) if OS.get_environment("LV") != "" else 40
	for m in ws:
		var qs: Array = range(Arts.W[m].jobs.size() * 2)      # 每個職業兩條路線，各照一鍵配點打一次
		if Arts.W[m].has("seats"):      # 兩兩搭配的只打四種主屬性
			qs = range(Arts.job_count(m)).map(func(i): return i * Arts.W[m].span * 2)
		for q in qs:
			var j: int = q / 2
			w.sandbox.god = false
			w.sandbox.core = false
			g.free = false
			g.stage.clear()
			g.data[m] = Growth.fresh(m)
			g.of(m).lv = lv
			g.pick(m)
			g.choose(j)
			var held: bool = Arts.page(m, j).any(func(k): return Arts.art(m, k).get("need", "") == "shield")
			g.set_off("shield" if held else "")      # 要盾的職業就把盾帶上
			g.plan(q % 2)
			var build := "%s・%s" % [g.title(), Arts.W[m].jobs[j].paths[q % 2][0]]
			var wins := 0
			var secs := 0.0
			var left := 0.0
			var hurt := [0.0, 0.0, 0.0]      # I、II、III 級
			var kept := 0.0
			var from := {}      # 哪一招打掉多少、放了幾次、還手幾次（WHO=1 才印）
			var used := {}
			for r in rounds:
				seed(r + 1)      # 同一份程式每次跑結果都一樣，改了東西才會變
				main._go("bear")
				var e = null
				for x in w.enemies:
					if x.kind == "bear":
						e = x
				ok(e != null, "%s 找不到巨熊" % m)
				if e == null:
					break
				var kit := int(OS.get_environment("KIT"))
				for k in Wounds.DEFS.values().map(func(o): return o.fix).reduce(func(x, y): return x + y, []):
					p.profile.bag[k] = int(kit > 0 and k != "stick")
				p.profile.bag["tonic"] = kit
				if OS.get_environment("WEAR") != "":      # 穿護具打，比比看差多少
					p.profile.put_on(OS.get_environment("WEAR"))
				var n := 0
				var tired := false      # 耐力見底就停手，回到一半再打
				var wait := g.slots().filter(func(k): return k != "" and (Arts.art(m, k).seq[0].has("guard") and not Arts.art(m, k).seq[0].has("dmg") or k in ["y-omen", "y-sever"]))      # 反擊招看到預警才按，不會拿來亂揮
				var draw := 0      # 次元斬要按住
				# 短劍：封喉等潛影；埋下去、潑出去的東西，等巨熊站在上面再叫
				var knack := func() -> String:
					if p.hidden() and g.slots().has("k-throat") and p.blocked("k-throat") == "":
						return "k-throat" if e.pos.distance_to(p.pos) < 4.0 else "-"
					if p.buffs.has("buried") and w.fxs.knives.beds.any(func(o): return o.by == p and w.fxs.knives._on(o, e)):
						return "k-bury"
					if p.buffs.has("oiled") and w.fxs._l.field.any(func(o): return o.by == p and o.h.has("oil") and o.p.distance_to(e.pos) < o.h.r + e.radius):
						return "k-bomb"
					return ""
				# 弓：補箭等箭插夠、近射與踏射等牠靠近、回馬箭先跑夠、趴著就接著射、拉線要先走開
				var hunts := func() -> String:
					var d: float = e.pos.distance_to(p.pos) - e.radius
					for k in g.slots():
						if k == "" or p.blocked(k) != "":
							continue
						match k:
							"b-refit": if w.fxs.bows.stuck(p, e) >= 5: return k
							"b-close": if d < 2.5: return k
							"b-hoof": if d < 2.2: return k
							"b-parth": if p._ran >= 2.0: return k
							"b-prone": if p.buffs.has("lying") or d > 4.0 and n % 24 == 5: return k
							"b-gaze": if d > 4.0: return k
							"b-cord":
								if not p.buffs.has("strung"):
									if w.fxs.bows.cords.is_empty() and d < 9.0: return k
								elif w.fxs.bows.pegs.any(func(o): return o.by == p and o.p.distance_to(p.pos) > 5.0): return k
					return ""
				# 拳：拋上去（頂得牠抬頭）的再按一次接住；連墊打中了就接著墊
				var fists := func() -> String:
					if p.buffs.has("falling"):
						return "f-toss" if p.buffs.falling < 0.75 else "-"
					return "f-step" if p.buffs.has("paces") else ""
				# 重拳搆不到就先走過去；一拳要準備三秒，等牠站不穩或在喘氣才按；快沒血了就不要再拿身體去接
				var apt := func(k: String) -> bool:
					if m != "fist" or not Arts.art(m, k).get("tag", []).has("smash"):
						return true
					if k == "f-one":
						return e.pos.distance_to(p.pos) < 4.0 and e.state in ["stagger", "stun", "rest"]
					return p.hp > 40.0 if k == "f-brace" else e.pos.distance_to(p.pos) < 4.0 + float(k == "f-inch")
				var able := func(k: String) -> bool:      # 太重的攻擊撥不開，就不要按
					return p.blocked(k) == "" and apt.call(k) and (e.state == "swipe" or not Arts.art(m, k).seq[0].has("upto"))
				while n < 2700 and e.alive() and p.alive():
					var to: Vector2 = e.pos - p.pos
					tired = p.st < (50.0 if tired else 22.0)
					p.input.cam_yaw = atan2(to.x, to.y)      # 面向巨熊往前走
					p.input.move = Vector2(0, 1) if to.length() > (8.0 if m in ["bow", "staff", "relic"] and not g.slots().has("r-aegis") else 2.6) else Vector2.ZERO
					if tired:      # 退開喘氣
						p.input.move = Vector2(0.4, -1.0) if to.length() < 7.0 else Vector2.ZERO
					p.input.attack = n % 24 in [10, 11] if m != "bow" else n % 36 < 28
					var roam: bool = m == "bow" and not tired and (p.buffs.has("strung") or g.slots().has("b-parth") and p.cds.get("b-parth", [0.0])[0] < 2.0)      # 繞著牠跑
					if roam:
						p.input.move = Vector2(1.0, clampf((to.length() - 7.0) * 0.3, -0.8, 0.5))
						p.input.attack = false
					p.input.eye = 0.2 if p.can_eye() and not p.eye_on and p.mp > 70.0 else 0.0      # 有魔就張著眼
					draw -= 1
					p.input.ult = draw > 0
					var brave: bool = e.warning() and p.ult >= p.core_cost() and g.core() != "" and Arts.art(m, g.core()).get("seq", [{}])[0].has("guard")      # 吃了再還的核心，要挨打才有威力
					p.input.block = g.off() == "shield" and e.warning() and not brave and p.art == ""      # 拿盾的看到預警就舉盾，其他人偶爾翻滾
					var hot: Array = g.slots().filter(func(k): return k != "" and Arts.art(m, k).has("read"))
					var trick: String = ""
					if p.art == "":
						match m:
							"dagger": trick = knack.call()
							"bow": trick = hunts.call() if p.ult < p.core_cost() or n % 24 != 12 else ""
							"fist": trick = fists.call()
					if p.input.block:
						p.input.attack = false
					elif trick != "":
						p.input.attack = false
						if trick != "-" and n % 3 == 0:
							p.press(trick)
					elif p.buffs.has("read") and not hot.is_empty():      # 擋下之後發亮的那一招先按
						p.input.attack = false
						p.press(hot[0])
					elif tired:
						p.input.attack = false
					elif draw > 0:
						p.input.attack = false
					elif g.core() == "rift" and p.ult >= p.core_cost():
						draw = 36
					elif p.ult >= p.core_cost() and (e.warning() if Arts.art(m, g.core()).get("seq", [{}])[0].has("guard") else n % 24 == 12 and apt.call(g.core())):
						p.press(g.core())
					elif e.state == "swipe" and e.warning() and e.t > 0.2 and p.art == "" and wait.any(func(k): return able.call(k) and Arts.art(m, k).seq[0].has("upto")):      # 練反擊的，每一掌都會去撥
						p.press(wait.filter(func(k): return able.call(k) and Arts.art(m, k).seq[0].has("upto"))[0])
					elif e.warning() and n % 45 >= 30 and p.art == "" and wait.any(able):
						p.press(wait.filter(able)[0])
					elif n % 24 == 5:
						if g.slots()[n / 24 % 4] in ["b-refit", "b-close", "b-hoof", "b-parth", "b-prone", "b-gaze", "b-cord"]:
							pass      # 看時機的，上面按過了
						elif not wait.has(g.slots()[n / 24 % 4]) and not (g.slots()[n / 24 % 4] in ["k-bury", "k-bomb"] and p.buffs.has({"k-bury": "buried", "k-bomb": "oiled"}[g.slots()[n / 24 % 4]])) and (g.slots()[n / 24 % 4] != "y-set" or not w.fxs.fates.mires.is_empty()) and (g.slots()[n / 24 % 4] == "" or apt.call(g.slots()[n / 24 % 4])):      # 有爛泥才凝固
							p.press(g.slots()[n / 24 % 4])
					elif n % 24 == 17:
						p.press_off()
					elif n % 45 == 30 and e.warning():
						p.input.roll = 0.28
					var gap: bool = not e.warning() and to.length() > 5.5 or e.state in ["rest", "stagger", "stun"]      # 趁牠喘氣或離得遠
					if kit > 0 and p.art == "" and p.hot <= 0.0 and p.hp < p.top() * 0.6 and p.profile.count("tonic") > 0:
						p.input.attack = false
						if gap and p.state in ["idle", "run"]:
							p.input.item = 0.2
						elif to.length() < 6.0:
							p.input.move = Vector2(0.5, -1.0)
					var cure: Array = p.wounds.plan() if kit > 0 else []
					p.input.tend = not cure.is_empty() and cure[1] != "" and p.art == "" and p.state != "heal" and gap
					if p.input.tend:
						p.input.attack = false
						p.input.move = Vector2.ZERO
					var was: float = e.hp
					var before: int = p.serial
					tick()
					n += 1
					if p.serial != before and p.art != "" and p._i == 0:
						used[p.art] = used.get(p.art, 0) + 1
					if p.art != "" and p.ctx.get("parried", false):
						p.ctx.parried = false
						used[p.art + "擋到"] = used.get(p.art + "擋到", 0) + 1
					from[p.art] = from.get(p.art, 0.0) + (was - e.hp) / rounds
				p.input.attack = false
				p.input.block = false
				p.input.tend = false
				for k in p.wounds.all():
					hurt[p.wounds.lv(k) - 1] += 1.0 / rounds
				kept += float(p.profile.count("tonic")) / rounds
				wins += int(not e.alive())
				secs += n / 30.0 / rounds
				left += e.hp / rounds
				if OS.get_environment("EACH") != "":      # 每一場各印一行，給 tools/balance.py 算誤差
					print("場 %s %s %.2f %.1f %.1f" % [m, build.replace(" ", ""), n / 30.0, (e.max_hp - maxf(0.0, e.hp)), p.hp])
			print("巨熊 %-10s %s：%d 場打倒 %d 場，平均 %.0f 秒，巨熊平均剩 %.0f，打完身上 I 級 %.2f、II 級 %.2f、III 級 %.2f 種，剩 %.1f 個蜜鹽角" % ([m, build, rounds, wins, secs, left] + hurt + [kept]))
			if OS.get_environment("WHO") != "":
				print("　　", from.keys().map(func(k): return "%s %d" % [k if k != "" else "普攻", from[k]]), "　帶的 ", g.slots(), " ", g.core(), "　%d 場共放 " % rounds, used)
			ok(left < 1200.0, "%s 打不動巨熊" % build)

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")

## 招式連拍：每招從側面拍 10 格，拼成一張
## 兩個覺醒都打開
func apex() -> void:
	for k in Arts.page(grow().main, grow().job()):
		if Arts.node(grow().main, k).kind == "e":
			grow().stage[k] = 1
	grow().touch()

func _shots(ids: PackedStringArray, lv: int) -> void:
	main.ui.visible = true
	main.touch.visible = false
	main.hud.visible = false
	main.quick.visible = false
	for id in ids:
		var w := weapon_of(id)
		use(w, id, lv, -1 if OS.get_environment("PIC") == "" else int(OS.get_environment("PIC")))
		if OS.get_environment("APEX") != "":
			apex()
		main.world.go("dummy")
		tick(6)
		var p = main.player
		if Arts.art(w, id).get("need", "") == "hide":      # 要先潛影才放得出來
			p.buffs.hide = 5.0
		if id == "rift":      # 次元斬從放開那一刻開始拍
			cast(id)
		else:
			p.press(id)
		tick()
		var total := 4.0 if id == "rift" else 0.0
		for s in p.seq:
			total += s.dur * (s.rep[1 if lv >= 10 else 0] if s.has("rep") else 1)
		var n := 10
		var sheet: Image
		var gap := maxi(1, roundi(minf(total * 1.05, 5.0) * 30.0 / n))
		var span := OS.get_environment("SPAN")      # 只看其中一段：SPAN=1.2:2.0（秒）
		if ":" in span:
			tick(roundi(float(span.get_slice(":", 0)) * 30.0))
			gap = maxi(1, roundi((float(span.get_slice(":", 1)) - float(span.get_slice(":", 0))) * 30.0 / n))
		var peak := [0, 0, 0.0]      # 最重的那一格：三角形、繪製呼叫、每步的邏輯毫秒
		for i in n:
			var t0 := Time.get_ticks_usec()
			tick(gap)
			peak[2] = maxf(peak[2], (Time.get_ticks_usec() - t0) / 1000.0 / gap)
			if p.cur.has("guard") and i >= 1:
				p.take_hit({"dmg": 20.0, "dir": -p.dir, "src": main.world.enemies[0], "heavy": false})
			var f: Vector2 = p.facing()
			var c: Vector3 = p.ground() + Vector3(f.x, 0, f.y) * 1.5 + Vector3(0, 1.1, 0)
			main.view.cam.position = c + Vector3(f.x, 0, f.y).rotated(Vector3.UP, 1.75) * 6.0 + Vector3(0, 0.9, 0)
			main.view.cam.look_at(c)
			if OS.get_environment("CAM") == "1":      # 玩家實際看到的角度
				main.cam.yaw = 0.0
				main.cam.step(1.0 / 30.0, p, main.view.cam, 0.0, true)
			main.world.fx.cam_basis = main.view.cam.global_basis
			RenderingServer.global_shader_parameter_set("player_pos", p.ground())
			main.world.fxs.step(0.0)
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var v: RID = main.view.world_vp.get_viewport_rid()
			peak[0] = maxi(peak[0], RenderingServer.viewport_get_render_info(v, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))
			peak[1] = maxi(peak[1], RenderingServer.viewport_get_render_info(v, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
			var im := get_viewport().get_texture().get_image()
			if OS.get_environment("CAM") == "1":
				im = im.get_region(Rect2i(im.get_width() / 2 - 266, 0, 532, 420))
				im.resize(380, 300)
			else:
				im = im.get_region(Rect2i(im.get_width() / 2 - 190, im.get_height() / 2 - 150, 380, 300))
			if sheet == null:
				sheet = Image.create(380 * 5, 300 * 2, false, im.get_format())
			sheet.blit_rect(im, Rect2i(0, 0, 380, 300), Vector2i(i % 5 * 380, i / 5 * 300))
		sheet.save_png(out + "/m_" + id + ".png")
		print("拍好 %s　最重的一格：三角形 %d、繪製呼叫 %d、邏輯 %.2f 毫秒" % ([id] + peak))

## 閃光安全：每一招照玩家看到的角度一格一格畫，看有沒有大片畫面一秒閃超過 3 下。要有畫面，一招約 10 到 20 秒。
## RES=480x222 tools/run_local.sh 900 --fixed-fps 30 res://src/trial/trial.tscn -- --trial=flash:武器或招式（逗號分隔，或 1/4 分四份）
func _flash(ws: Array) -> void:
	for s in FlashMeter.check():
		ok(false, "閃光算法不對：" + s)
	main.view.short_px = 216
	main.view._resize()
	main.view.z_index = 100      # 只量 3D 畫面：這麼小的畫面上字會放大好幾倍，傷害數字一疊就蓋掉半個畫面
	Game.settings.calm = OS.get_environment("CALM") == "1"      # 量設定「減少閃光」打開的樣子
	if Sfx._out is Node:      # 播聲音會抽亂數，抽幾次看當時有幾個聲音還在響：關掉，每次量的結果才一樣
		Sfx._out.queue_free()
	Sfx._out = null
	var todo := []
	for w in ws:
		if not TREES.has(w):
			if TREES.any(func(k): return Arts.has_art(k, w)):
				todo.append([weapon_of(w), w])
			else:
				ok(false, "沒有「%s」這一招" % w)
			continue
		for id in Arts.W[w].arts:
			if weapon_of(id) == w:      # 幾把武器共用的招只量一次
				todo.append([w, id])
	var top := []
	for t in todo:
		main._start(false)      # 每一招都從頭開始，不受前一招留下的東西影響
		await get_tree().process_frame
		reseed()
		use(t[0], t[1], 10, 2)      # 核心連覺醒一起量
		go()
		main._set_zone(false)
		if Arts.art(t[0], t[1]).get("need", "") == "hide":
			main.player.buffs.hide = 5.0
		for i in 15:
			main._process(1.0 / 30.0)
		var m := FlashMeter.new(30.0)
		var n := 0
		var rest := 0
		var went := false
		while n < 240 and rest < 15:      # 招式結束後再看半秒，收尾也算
			if t[1] == "rift":
				main.input.ult = n < 48
			elif n == 0:
				main.player.press(t[1])
			main._process(1.0 / 30.0)
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			m.add(get_viewport().get_texture().get_image())
			n += 1
			went = went or main.player.state not in ["idle", "run"]
			rest = rest + 1 if main.player.state in ["idle", "run"] and n > 5 and not main.input.ult else 0
		main.input.ult = false
		top.append([m.worst.max(), m.most, t[1]])
		print("%s 面積 %.1f%%" % [t[1], m.worst.max() * 100])
		ok(went, "%s 沒有放出來，沒量到" % t[1])
		ok(not m.bad(), "%s 閃光太多：第 %.1f 秒，畫面 %.0f%% 的地方一秒閃超過 3 下%s" % [t[1], m.at[0 if m.worst[0] >= m.worst[1] else 1], m.worst.max() * 100, "（飽和的紅色）" if m.worst[1] > m.worst[0] else ""])
	top.sort_custom(func(a, b): return a[0] > b[0] or a[0] == b[0] and a[1] > b[1])
	print("量了 %d 招。一秒閃超過 3 下的面積最大的幾招（兩成以上不合格）：" % top.size())
	for t in top.slice(0, 8):
		print("  %-10s 面積 %4.1f%%　兩成以上的畫面一秒最多閃 %.1f 下" % [t[2], t[0] * 100, t[1]])

func _film(id: String, lv: int) -> void:
	main.touch.visible = false
	main.hud.visible = false
	main.quick.visible = false
	var env := func(k: String, def: String) -> String: return OS.get_environment(k) if OS.get_environment(k) != "" else def
	use(weapon_of(id), id, lv, int(env.call("PIC", "-1")))
	var fps := float(env.call("FPS", "30"))
	if env.call("APEX", "") != "":
		apex()
	main.world.go(env.call("FOE", "dummy"))
	main._set_zone(env.call("FOE", "dummy") == "bear")
	for e in main.world.enemies:
		e.pos.y -= float(env.call("NEAR", "1.7"))
		e.home = e.pos
	var mid := Vector2.ZERO
	for e in main.world.enemies:
		mid += e.pos / main.world.enemies.size()
	for e in main.world.enemies:      # CLOSE 小於 1：敵人站近一點
		e.pos = mid + (e.pos - mid) * float(env.call("CLOSE", "1"))
		e.home = e.pos
	for i in 20:
		main._process(1.0 / 30.0)
	main.player.press(id)
	var k := 0
	var turn := float(env.call("YAW", "0"))      # 從側面看幾度
	for i in roundi(float(env.call("LEN", "1.8")) * fps):
		if turn != 0.0:
			main.cam.yaw = main.player.yaw + turn
			main.cam.drag_t = 0.0
		main._process(1.0 / fps)
		if i == roundi(0.6 * fps) and main.player.cur.has("guard") and env.call("HIT", "1") == "1":      # 架式要有人來打：離得最近的那隻出手。HIT=0 是沒人出手
			var by = main.world.enemies[0]
			for e in main.world.enemies:
				by = e if e.pos.distance_to(main.player.pos) < by.pos.distance_to(main.player.pos) else by
			main.player.take_hit({"dmg": 30.0, "dir": (main.player.pos - by.pos).normalized(), "src": by, "heavy": false})
		if i % int(env.call("EVERY", "1")) > 0:
			continue
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "/f_%03d.png" % k)
		k += 1
	print("拍了 %d 格" % k)

## 出門只帶一把（主人 2026-12-25：帶兩把的話技能幾乎能隨便放）：放得出來的只有四招與一顆核心，在村裡才換
func _case_one() -> void:
	var p = main.player
	var w = main.world
	var g := grow()
	var box: Dictionary = w.sandbox.duplicate()      # 測完照原樣放回去，後面的測試才不會被影響
	w.sandbox.nocd = false
	w.sandbox.core = false
	w.sandbox.god = true
	ok(not KeyMap.DEFS.has("swap") and not main.touch.BASE.has("swap") and not main.touch.NAMES.has("swap"), "戰鬥中還有換武器的鍵")
	# 試玩過兩把的存檔：讀回來只有手上那把，另一把的熟練度、配點都還在；看不懂的按鍵位置不能卡住
	g.free = false
	g.pick("sword")
	g.of("spear").lv = 77
	var d: Dictionary = JSON.parse_string(JSON.stringify(p.profile.to_dict()))
	d.growth.second = "spear"
	d.bag = {"sword": 1, "spear": 1, "dao": 1}
	var q := PlayerProfile.new()
	q.growth = Growth.new()
	q.from_dict(d)
	ok(q.weapon() == "sword" and q.carried() == ["sword"] and q.growth.lv("spear") == 77 and q.growth.slots().size() == 4, "帶過兩把的存檔：手上 %s、帶著 %s、長槍熟練度 %d" % [q.weapon(), q.carried(), q.growth.lv("spear")])
	ok(not q.to_dict().growth.has("second"), "存檔又把第二把寫回去")
	q.from_dict({"level": 9, "bag": {"dao": 1, "bow": 1}, "slots": ["bow", "dao"], "active": 0})      # 0.10 以前本來就帶兩把
	ok(q.weapon() == "bow" and q.carried() == ["bow"] and q.growth.lv("dao") == 9, "0.10 的存檔：手上 %s、帶著 %s" % [q.weapon(), q.carried()])
	var kept: Array = [Game.settings.layout.duplicate(true), Game.settings.keys.duplicate(true)]
	Game.settings.layout = {"swap": [0.5, 0.5, 1.2]}
	Game.settings.keys = {"swap": KEY_G}
	main._layout()
	ok(main.touch.BASE.keys().all(func(k): return main.touch.NAMES.has(k)) and KeyMap.find(KEY_G) != "swap", "以前調過換武器鍵的設定，讀進來有問題")
	Game.settings.layout = kept[0]
	Game.settings.keys = kept[1]
	main._layout()
	g.free = true
	# 重量只算手上那把和副手
	g.pick("sword")
	g.set_off("shield")
	var loot := 0
	for k in Items.LOOT:
		loot += p.profile.count(k) * Items.LOOT[k].w
	ok(p.profile.gear_weight() - loot == Items.GEAR.sword.w + Items.GEAR.shield.w, "重量不是一把武器加一面盾：%d" % (p.profile.gear_weight() - loot))
	# 在村裡換一把：附在武器上的散掉，身上的留著；上一把的冷卻不留
	use("greatsword", Arts.moves("greatsword", 0)[0], 10)
	w.go("dummy")
	p.respawn(p.pos, p.yaw)
	tick(2)
	var id: String = g.slots()[0]
	p.cds[id] = [9.0, 9.0]
	p.ult = 63.0
	for k in Arts.BUFF:
		p.buffs[k] = 30.0
	p.edge = {"dmg": 1.0}
	p.moons.assign([9.0, 9.0])
	p.bank = 40.0
	p.loan = 50.0
	p._streak = 12
	g.pick("spear")
	var gone := Arts.BUFF.keys().filter(func(k): return not p.buffs.has(k))
	gone.sort()
	ok(gone == ["edge", "flame", "focus", "focus2", "fury", "grit", "gust", "hunt", "loan", "lying", "onebreath", "primed", "quick", "sheath", "stroll", "stroll2", "ward", "wield"], "換武器散掉的是 %s" % [gone])
	ok(p.edge.is_empty() and p.moons.is_empty() and p.bank == 0.0 and p.loan == 0.0 and p._streak == 0 and is_equal_approx(p.ult, 63.0), "附刃 %s、殘輪 %s、蓄盾 %.0f、借勁 %.0f、加速 %d、核心 %.0f" % [p.edge, p.moons, p.bank, p.loan, p._streak, p.ult])
	ok(not p.cds.has(id), "上一把的冷卻還留著")
	p.press(id)
	tick(2)
	ok(p.art != id, "換掉的那把，招式還放得出來")
	p.buffs.clear()
	# 槍還插在外面就換掉：槍收回來，換上的那把馬上能打
	w.fxs.spears.javs = [{"by": p, "h": {"T": 30.0}, "back": -1.0, "t": 0.0, "T": 0.1, "a": Vector3.ZERO, "b": Vector3.ZERO, "p": p.ground(), "f": Vector3.FORWARD, "down": true, "e": null, "off": Vector3.ZERO}]
	tick(2)
	ok(not p.can_guard() and p.blocked("off:") == "槍還沒回來", "槍不在手上還能擋、還能打：%s" % p.blocked("off:"))
	g.pick("dao")
	tick(2)
	ok(p.can_guard() and p.blocked("off:") == "" and w.fxs.spears.javs.is_empty(), "換成刀還是不能打（%s），或槍還插在那裡" % p.blocked("off:"))
	# 每一把換上去：手上是它，別把都不在身上，第一招放得出來
	for a in Arts.ORDER:
		use(a, Arts.moves(a, 0)[0], 10)
		w.go("dummy")
		p.respawn(p.pos, p.yaw)
		p.arm(true, true)
		tick(2)
		ok(p._wn.keys().filter(func(k): return p._wn[k].visible) == ([] if a == "fist" else [a]), "換成%s，看得到的武器是 %s" % [Arts.W[a].name, p._wn.keys().filter(func(k): return p._wn[k].visible)])
	var page := WeaponPage.new()
	main.add_child(page)
	page.setup(p.profile, 12, 700.0, true)
	var words: Array = page.find_children("*", "Button", true, false).map(func(b): return b.text)
	ok(not words.any(func(t): return t.begins_with("多帶一把") or t.begins_with("對調") or "收著" in t), "武器頁還能多帶一把：%s" % [words])
	page.queue_free()
	w.sandbox.merge(box, true)
	g.pick("dao")

## 每把武器三組配點：整套一起換，等級共用、點數各算各的
func _case_sets() -> void:
	var g := Growth.new()
	g.free = false
	g.pick("sword")
	g.of().lv = 60
	g.choose(0)
	g.plan(0)
	g.set_off("shield")
	var one := JSON.stringify(Growth._pack(g.of()))
	var paid := g.spent()
	ok(g.left() == 59 - paid and paid > 30, "第一組只花了 %d 點" % paid)
	ok([g.set_title(0), g.set_title(1)] == [Arts.job_name("sword", 0), ""], "還沒用過的那組不是空的：%s" % g.set_title(1))
	g.use_set(1)
	ok(g.job() == 0 and g.off() == "shield" and g.left() == 59 and g.level(Growth.gifts("sword", 0)[0]) == 1, "新的一組：職業 %d、副手 %s、剩 %d 點" % [g.job(), g.off(), g.left()])
	g.choose(1)
	g.plan(1)
	g.set_off("")
	var alt: String = Arts.page("sword", 1).filter(func(id): return g.node(id).kind == "s")[0]
	g.choose_alt(alt, 1)
	var two := JSON.stringify(Growth._pack(g.of()))
	g.use_set(0)
	ok(JSON.stringify(Growth._pack(g.of())) == one and g.of().pick.is_empty(), "換回第一組，內容不一樣了")
	ok([g.set_title(0), g.set_title(1), g.set_title(2)] == [Arts.job_name("sword", 0), Arts.job_name("sword", 1), ""], "三組的名稱：%s、%s、%s" % [g.set_title(0), g.set_title(1), g.set_title(2)])
	g.use_set(0)
	g.use_set(-1)
	g.use_set(3)
	ok(g.of().set == 0 and JSON.stringify(Growth._pack(g.of())) == one, "點現在這一組、或不存在的組，內容變了")
	# 改這一組不會動到另一組；升級三組都多一點
	g.wipe_page(true)
	g.gain("sword", Growth.need(60))
	g.use_set(1)
	ok(JSON.stringify(Growth._pack(g.of())) == two and g.points() == 60 and g.of().pick == {alt: 1}, "改了第一組，第二組跟著變")
	# 存檔讀回來三組都在；每一組壞掉、改版都各自處理
	var back := func(change: Callable) -> Growth:
		var d: Dictionary = JSON.parse_string(JSON.stringify(g.to_dict()))
		change.call(d.data.sword)
		var n := Growth.new()
		n.from_dict(d)
		return n
	var n: Growth = back.call(func(_s): pass)
	ok(n.of().set == 1 and JSON.stringify(Growth._pack(n.of())) == two and JSON.stringify(n.of().sets) == JSON.stringify(g.of().sets), "存檔讀回來，三組配點不一樣")
	n = back.call(func(s): s.sets = "壞掉"; s.set = 99)
	ok(n.of().set == 2 and n.lv() == 61 and n.of().sets == [{}, {}, {}], "三組配點壞掉時：第 %d 組、熟練度 %d" % [n.of().set, n.lv()])
	n = back.call(func(s): s.sets[0] = {"job": 0, "got": {"沒有這招": 3, Growth.first("sword"): 99}, "slots": [1, null], "off": "gun"})
	n.use_set(0)
	ok(n.job() == 0 and n.off() == "" and n.level(Growth.first("sword")) == n.top(Growth.first("sword")) and n.left() >= 0, "其中一組看不懂的內容沒有丟掉")
	n = back.call(func(s):
		s.sets[0] = {"job": 0, "got": {}}
		for id in Arts.page("sword", 0) + Arts.page("sword", -1):
			s.sets[0].got[id] = 99)
	n.use_set(0)
	ok(n.left() >= 0 and n.job() == 0, "其中一組點數超過，沒有退回：剩 %d" % n.left())
	n = back.call(func(s): s.rev = 0; s.sets[0] = {"job": 2, "got": {}})
	n.use_set(0)
	ok(n.job() == clampi(Arts.W.sword.was[2], -1, 1), "改版前存的那一組，職業沒有換成新的：%d" % n.job())
	n = back.call(func(s): s.erase("sets"); s.erase("set"))
	ok(n.of().set == 0 and JSON.stringify(Growth._pack(n.of())) == two, "以前的存檔沒有三組，現在這組不見了")
	# 特殊角色沒有職業可選，也能存三組；短劍本來就是一對
	g.teach("ryohaku")
	g.pick("ryohaku")
	g.of().lv = 40
	g.plan(0)
	g.use_set(2)
	ok(g.job() == 0 and g.left() == 39 and g.core() != "" and g.set_title(2) == Arts.W.ryohaku.name, "特殊角色的新一組：職業 %d、剩 %d 點、核心 %s" % [g.job(), g.left(), g.core()])
	# 技能頁的按鈕：15 級才出現，不在村裡不能換
	var pf := PlayerProfile.hero()
	pf.growth.free = false
	pf.growth.pick("dao")
	pf.growth.of().lv = 14
	var page := SkillPage.new()
	main.add_child(page)
	page.setup(pf, 12, 700.0)
	var find := func(t: String) -> Array:
		return page.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree() and b.text.begins_with(t))
	ok(find.call("二　").is_empty(), "還不能選職業就出現三組配點")
	pf.growth.of().lv = 40
	pf.growth.choose(0)
	page.refresh()
	ok(find.call("一　" + Arts.job_name("dao", 0)).size() == 1 and find.call("二　空的").size() == 1, "技能頁沒有三組配點的按鈕")
	find.call("二　")[0].pressed.emit()
	ok(pf.growth.of().set == 1 and pf.growth.left() == 39 and find.call("二　" + Arts.job_name("dao", 0)).size() == 1, "按了第二組沒有換")
	page.home = false
	page.refresh()
	ok(find.call("一　")[0].disabled and not find.call("二　")[0].disabled, "不在村裡還能換一組")
	page.queue_free()

## 能捲的地方要真的拖得動（主人說這個老問題一再發生）。直拿、橫拿，還有直拿手機但畫面自己轉成橫的
func _drags() -> void:
	main.set_process(true)
	var g := grow()
	var n := 0
	for s in [[1080, 2340, false], [2340, 1080, false], [1080, 2340, true], [720, 1600, false], [915, 412, false]]:
		Game.settings.landscape = s[2]
		Input.emulate_touch_from_mouse = s[2]      # 畫面自己轉向只在有觸控的裝置上做
		get_tree().root.size = Vector2i(s[0], s[1])
		await get_tree().process_frame
		main._layout()
		var no: Array = []
		for t in PAGES:
			main.menu.visible = false
			main._start(false)
			if t == "cards":
				g.pick("staff")
				main.menu.skill.tab = "job"
				main.menu.skill.cards = true
			main.menu.bench.notes = t == "筆記"
			main._open_tab({"cards": "skill", "筆記": "craft"}.get(t, t))
			for i in 4:
				await get_tree().process_frame
			for e in FitCheck.drags(main.menu):
				no.append("%s：%s" % [t, e])
			n += 1
			main.menu.skill.cards = false
		ok(no.is_empty(), "%d×%d%s：\n    %s" % [s[0], s[1], "（畫面轉橫）" if s[2] else "", "\n    ".join(no)])
	Game.settings.landscape = false
	Input.emulate_touch_from_mouse = false
	main._layout()
	main.menu.visible = false
	print("拖了 %d 頁" % n)

## 點了之後頁面不能自己捲走。真的送點擊進去，之後每一格畫出來的位置都要和點之前一樣；
## 說明欄裡的按鈕、裝招的格子、武器頁也一樣
func _taps(only: String = "") -> void:
	Game.settings.landscape = false
	main.set_process(true)
	var g := grow()
	var sk: SkillPage = main.menu.skill
	var rest := func(n: int = 4) -> void:
		for i in n:
			await get_tree().process_frame
	var part := func(k: String) -> HoldScroll:      # 名字開頭是 k 的那一塊
		for c in main.menu.find_children("*", "ScrollContainer", true, false):
			if c is HoldScroll and c.key.begins_with(k) and c.is_visible_in_tree():
				return c
		return null
	var click := func(at: Vector2) -> void:
		FitCheck.hover(main.menu)
		for down in [true, false]:
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = down
			ev.position = at
			ev.global_position = at
			get_viewport().push_input(ev)
	var buttons := func(c: Control) -> Array:      # 整顆都看得到、按得下去的
		return c.find_children("*", "BaseButton", true, false).filter(func(b): return b.is_visible_in_tree() and not b.disabled and c.get_global_rect().encloses(b.get_global_rect()))
	var n := 0
	for s in [[540, 1170], [390, 844], [844, 390], [1170, 540]]:
		if only != "" and only != "%dx%d" % s:      # 四種大小可以分開同時跑
			continue
		get_tree().root.size = Vector2i(s[0], s[1])
		await get_tree().process_frame
		var where := "%d×%d" % s
		main.menu.visible = false
		sk._at.clear()      # 上一種大小捲到哪裡不算
		main._begin(150)
		g.pick("sword")
		g.choose(1)
		g.plan(0)
		main._open_tab("skill")
		for t in ["job", "common"]:
			sk.tab = t
			sk.refresh()
			await rest.call()
			if t == "job":      # 頭一次打開停在最上面，兩條路線的名稱才看得到
				ok(part.call("tree:").scroll_vertical == 0, "%s 頭一次打開技能頁就捲掉了上面 %d" % [where, part.call("tree:").scroll_vertical])
			# 樹上每一格：捲到看得到，點下去
			for id in Arts.page("sword", 1 if t == "job" else -1):
				var sc: HoldScroll = part.call("tree:")
				var tree: SkillTree = sc.get_child(0)
				sc.scroll_vertical = int(tree.height_of(id) - sc.size.y * 0.5)
				await rest.call(2)
				var p: Vector2 = tree.get_global_transform() * Vector2(tree._at[id])
				var no: Array = await FitCheck.steady(main.menu, click.bind(p), "tree:")
				ok(no.is_empty(), "%s 點「%s」，頁面捲走了：%s" % [where, Arts.name_of("sword", id), no])
				ok(sk._sel[sk._page_key()] == id, "%s 點不到「%s」" % [where, Arts.name_of("sword", id)])
				n += 1
				# 說明欄捲到底，裡面的每顆按鈕
				if not id in ["s-bash", "s-hold", "s-stam", "s-bashx"]:
					continue
				for i in 12:
					var info: HoldScroll = part.call("info:")
					info.scroll_vertical = 9999
					await rest.call(2)
					var l: Array = buttons.call(info)
					if i >= l.size():
						break
					var what: String = l[i].text
					no = await FitCheck.steady(main.menu, click.bind(l[i].get_global_rect().get_center()))
					ok(no.is_empty(), "%s「%s」的說明欄按「%s」，頁面捲走了：%s" % [where, Arts.name_of("sword", id), what, no])
					n += 1
		# 連續重畫兩次也不能忘記原本捲到哪裡（畫面大小一直變的時候）
		sk.tab = "job"
		sk.refresh()
		await rest.call()
		part.call("tree:").scroll_vertical = 200
		await rest.call(1)
		var twice: Array = await FitCheck.steady(main.menu, func(): sk.refresh(); sk.refresh(); main.menu._refresh(); main._layout(); main._layout())
		ok(twice.is_empty(), "%s 連續重畫，頁面捲走了：%s" % [where, twice])
		# 遊戲跑到一半才重畫（連線時隊友升級），排版已經來不及在這一格的開頭做，一樣不能閃
		var late: Array = await FitCheck.steady(main.menu, func(): create_tween().tween_callback(sk.refresh))
		ok(late.is_empty(), "%s 晚一點才重畫，頁面捲走了：%s" % [where, late])
		# 看被動的時候點下面那排：那一招已經看得到就不要捲，看不到才捲到看得到
		for far in [false, true]:
			sk.show_node(Arts.page("sword", 1).filter(func(k): return g.node(k).kind == "p")[0])
			await rest.call()
			var sc: HoldScroll = part.call("tree:")
			var tree: SkillTree = sc.get_child(0)
			var y: float = tree.height_of(g.slots()[0])
			sc.scroll_vertical = 9999 if far else maxi(0, int(y - sc.size.y * 0.5))
			await rest.call(2)
			var at0 := sc.scroll_vertical
			var cell: Button = main.menu.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree() and b.text.begins_with("1\n"))[0]
			click.call(cell.get_global_rect().get_center())
			await rest.call()
			sc = part.call("tree:")
			ok(sk._sel[sk._page_key()] == g.slots()[0], "%s 點第 1 格沒有跳去看那一招" % where)
			ok(y > sc.scroll_vertical and y < sc.scroll_vertical + sc.size.y, "%s 點第 1 格，那一招不在畫面裡" % where)
			ok(far or sc.scroll_vertical == at0, "%s 點第 1 格，那一招本來就看得到，頁面卻從 %d 捲到 %d" % [where, at0, sc.scroll_vertical])
		# 武器頁、職業卡、試招場：能捲的都捲下去一點再按
		for t in ["weapon", "cards", "field", "set"]:
			main._open_tab("skill" if t == "cards" else t)
			if t == "cards":
				g.pick("staff")
				sk.tab = "job"
				sk.cards = true
				sk.refresh()
			await rest.call()
			for i in 40:
				var all: Array = main.menu.find_children("*", "ScrollContainer", true, false).filter(func(c): return c.is_visible_in_tree())
				var l: Array = []
				for c in all:
					c.scroll_vertical = 40
				await rest.call(2)
				for c in all:
					l.append_array(buttons.call(c).filter(func(b): return not b.text in ["看招式", "選這個", "目前的職業", "技能與職業", "全螢幕", "調整觸控按鍵", "更改鍵盤按鍵"] and not b.text.begins_with("方向") and not "不會動" in b.text and not "\n會" in b.text and not "\n在" in b.text and not "\n野" in b.text and not "\n頭目" in b.text))
				if i >= l.size():
					break
				var what: String = l[i].text.get_slice("\n", 0)
				var at: Vector2 = l[i].get_global_rect().get_center()
				var no: Array = await FitCheck.steady(main.menu, func(): click.call(at); main._layout())
				ok(no.is_empty(), "%s %s 按「%s」，頁面捲走了：%s" % [where, t, what, no])
				n += 1
				if not main.menu.visible:
					main._open_tab(t)
			sk.cards = false
	print("點了 %d 下" % n)
	main.menu.visible = false

## 裝招只有最下面那一排：能裝的招點開之後，裝得下的格子亮起來，點哪格裝哪格
func _case_gear() -> void:
	var pf := PlayerProfile.hero()
	var g := pf.growth
	g.free = false
	g.pick("sword")
	g.of().lv = 150
	g.choose(1)
	g.set_off("shield")
	g.plan(0)
	var page := SkillPage.new()
	main.add_child(page)
	page.setup(pf, 12, 700.0)
	var cells := func() -> Array:      # 1～4 格與核心
		return page.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree() and (b.text.get_slice("\n", 0) in ["1", "2", "3", "4", "核心"]) and "\n" in b.text)
	var open := func() -> Array:
		return cells.call().map(func(b): return not b.disabled)
	var says := func(t: String) -> bool:
		return page.find_children("*", "Control", true, false).any(func(c): return c.is_visible_in_tree() and "text" in c and t in c.text)
	var arts: Array = g.slots().duplicate()
	page.show_node(arts[0])
	ok(cells.call().size() == 5 and open.call() == [true, true, true, true, false], "看普通招式時，該亮的是 1～4 格：%s" % [open.call()])
	ok(says.call("普通招式") and says.call("裝在第 1 格"), "沒有寫這是普通招式、裝在哪一格")
	ok(not says.call("放進"), "說明欄裡還有另一排裝招的按鈕")
	cells.call()[2].pressed.emit()
	ok(g.slots() == [arts[2], arts[1], arts[0], arts[3]] and says.call("裝在第 3 格"), "點第 3 格沒有換過去：%s" % [g.slots()])
	page.show_node(g.core())
	ok(open.call() == [false, false, false, false, true] and says.call("核心技能：裝進核心格"), "看核心技能時，只有核心格能點：%s" % [open.call()])
	var other: String = Arts.page("sword", 1).filter(func(id): return g.node(id).kind == "c" and id != g.core())[0]
	g.of().got[other] = 1
	g.touch()
	page.show_node(other)
	cells.call()[4].pressed.emit()
	ok(g.core() == other and says.call("就是現在的核心技能"), "點核心格沒有換核心：%s" % g.core())
	# 被動、變化不能裝：點格子是看那一招的說明
	var idle: String = Arts.page("sword", 1).filter(func(id): return g.node(id).kind == "p")[0]
	page.show_node(idle)
	ok(says.call("被動：學會就一直有效") and open.call() == [true, true, true, true, true], "看被動時，格子應該是拿來看說明的：%s" % [open.call()])
	var kept: Array = g.slots().duplicate()
	cells.call()[1].pressed.emit()
	ok(page._sel[page._page_key()] == kept[1] and g.slots() == kept, "看被動時點第 2 格，沒有跳去看那一招，或把招換掉了")
	# 還沒學會、副手合不來：不亮，而且說得出原因
	g.wipe_page(false)
	var new: String = Arts.moves("sword", -1).filter(func(id): return g.level(id) == 0)[0]
	page.show_node(new)
	ok(says.call("學會之後裝在 1～4 格") and open.call()[4] == (g.core() != ""), "還沒學會的招，沒有說學會之後裝在哪裡")
	g.set_off("")
	var bash: String = Arts.moves("sword", 1).filter(func(id): return page._needs_shield(id) and g.level(id) > 0)[0]
	page.show_node(bash)
	ok(says.call("現在不能用：要在副手拿盾"), "副手沒拿盾，沒有說為什麼不能裝")
	var was: Array = g.slots().duplicate()
	for b in cells.call():
		if not b.disabled:
			b.pressed.emit()
			break
	ok(g.slots() == was, "副手合不來還裝得上去")
	# 每一種格子都有標籤與一句話
	for w in TREES:
		for id in Arts.W[w].order:
			var k: String = Arts.node(w, id).kind
			ok(Arts.BADGE.has(k) and Arts.USE.has(k), "%s 的「%s」沒有種類標籤" % [w, Arts.name_of(w, id)])
	page.queue_free()

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func profile_free(w: String, j: int) -> void:
	main.menu._rule(0)
	main.player.profile.equip(w)
	grow().choose(j)

## 受傷與醫療的畫面
## 醫療與合成的畫面。only 是 pose 只拍動作，是 page 只拍畫面
func _match_menu() -> void:
	main._open_tab("field")
	await wait(0.4)
	await _shot("match_menu")
	for e in [["weapon", "sword", ""], ["skill", "sword", "s-bash"]]:
		profile_free(e[1], 0)
		main._open_tab(e[0])
		if e[2] != "":
			main.menu.skill.show_node(e[2])
		await wait(0.3)
		await _shot("match_" + e[0])

func _match_ui(only: String = "") -> void:
	main.set_process(true)
	await wait(0.6)
	if only == "":
		await _match_menu()
	main.menu.visible = false
	for q in [["flesh", "dao", -1], ["flesh", "dao", 0], ["flesh", "spear", 1], ["flesh", "fist", 2], ["flesh", "dao", 1], ["wolf", "dao", 1], ["boar", "spear", 0], ["bear", "dao", 0]]:
		if only != "" and not only.contains(q[0]):
			continue
		main.player.profile.equip(q[1])
		main.world.go(q[0])
		main._set_zone(q[0] == "bear")
		main.world.auto = false
		await wait(0.5)
		if q[2] >= 0:      # 站到那一隻前面打三下
			var e = main.world.enemies[q[2]]
			main.player.pos = e.pos + e.facing() * (3.0 if q[0] == "bear" else (2.2 if q[1] == "spear" else 1.7))
			main.player.yaw = e.yaw + PI
			main.cam.yaw = main.player.yaw
			main.player.warp()
			for i in 45:
				main.player.input.attack = i % 6 < 3
				main.input.attack = i % 6 < 3
				await get_tree().process_frame
			main.input.attack = false
			for i in 200 if q[0] == "bear" else 0:      # 等牠站起來準備重砸，肚子露出來
				if e.state == "slam" and e.t > 0.3:
					break
				await get_tree().process_frame
		await _shot("match_%s_%s_%d" % q)
	main.set_process(false)

func _wear_ui() -> void:
	main.set_process(true)
	main._show_title()
	await wait(0.6)
	await _shot("wear_title")
	main._begin_wear()
	await wait(0.4)
	for id in Wear.DEFS:
		main.player.profile.put_on(id)
		main.menu._refresh()
		await wait(0.3)
		if id in ["", "plate"]:
			await _shot("wear_page_" + id)
	main._open_tab("bag")
	await wait(0.3)
	await _shot("wear_bag")
	main.menu.close()
	for i in 3:
		main.player.profile.put_on(["leather", "mail", "plate"][i])
		var e = main.world.enemies[i]
		main.player.pos = e.pos + (main.world.center() - e.pos).normalized() * 1.5
		main.player.yaw = atan2(e.pos.x - main.player.pos.x, e.pos.y - main.player.pos.y)
		main.cam.yaw = main.player.yaw
		main.player.warp()
		main.player.hp = main.player.top()
		for k in 400:
			await get_tree().process_frame
			if main.player.state == "hurt":
				break
		await wait(0.25)
		await _shot("wear_hit_%d" % i)
	main.set_process(false)

func _med_ui(only: String = "") -> void:
	main.touch.visible = false
	main.hud.visible = false
	main.quick.visible = false
	main.world.go("dummy")
	main.world.stock(true)
	var p = main.player
	for w in ["dao", "sword", "bow", "greatsword"] if only != "page" else []:      # 動作：上排喝，下排處理傷口
		p.profile.equip(w)
		var sheet := Image.create(380 * 5, 300 * 2, false, Image.FORMAT_RGB8)
		for row in 2:
			tick(20)
			p.set_state("heal" if row == 0 else "idle")
			if row == 1:
				p.wounds.worsen("bleed")
				p._ask_tend = true
				p.input.tend = true
				p._tend()
			for i in 5:
				tick(5 if row == 0 else 6)
				var f: Vector2 = p.facing()
				var c: Vector3 = p.ground() + Vector3(0, 0.8, 0)
				main.view.cam.position = c + Vector3(f.x, 0, f.y).rotated(Vector3.UP, 0.75) * 5.6 + Vector3(0, 0.5, 0)
				main.view.cam.look_at(c)
				RenderingServer.global_shader_parameter_set("player_pos", p.ground())
				await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var im := get_viewport().get_texture().get_image()
				im.convert(Image.FORMAT_RGB8)
				im = im.get_region(Rect2i(im.get_width() / 2 - 190, im.get_height() / 2 - 150, 380, 300))
				sheet.blit_rect(im, Rect2i(0, 0, 380, 300), Vector2i(i * 380, row * 300))
			p.wounds.cure()
			p.set_state("idle")
		sheet.save_png(out + "/med_pose_" + w + ".png")
	if only == "pose":
		return
	main.touch.visible = true
	main.hud.visible = true
	main.set_process(true)
	main._show_title()
	await wait(0.6)
	await _shot("med_title")
	main._begin_hurt()
	main.world.sandbox.god = true
	await wait(1.0)
	await _shot("med_play")
	for q in [["bleed", 2], ["bone", 3], ["burn", 2], ["infect", 1], ["blunt", 1], ["poison", 1]]:
		p.wounds.put(q[0], q[1])
	p.wounds.fresh = 20.0
	p.hp = p.top() * 0.45
	p.hot = 20.0
	await wait(1.6)      # 等生命條縮完再拍
	await _shot("med_hurt")
	for t in ["item", "craft", "wound"]:
		main._open_menu(t)
		await wait(0.3)
		await _shot("med_" + t)
	main._open_menu("craft")
	for e in [[["bog", "salt"], "near"], [["horn", "berry", "salt"], "make"]]:
		main.menu.bench.mix = e[0]
		main.menu.bench.look = e[0][-1]
		main.menu._refresh()
		await wait(0.3)
		await _shot("med_" + e[1])
	main.menu.bench.notes = true
	main.menu._refresh()
	await wait(0.3)
	await _shot("med_notes")
	main.menu.close()

func _ui_arm(w: String) -> void:
	main.set_process(true)
	var s: SkillPage = main.menu.skill
	profile_free(w, 0)
	main._open_tab("weapon")
	await wait(0.4)
	await _shot("ui_arm_weapon")
	for id in [""] + Arts.moves(w, 0).slice(0, 1) + Arts.moves(w, -1).slice(0, 1):
		main._open_tab("skill")
		if id != "":
			s.show_node(id)
		await wait(0.3)
		await _shot("ui_arm_skill" + ("" if id == "" else "_" + id))
	for t in ["job", "common"]:
		s.tab = t
		s.cards = true
		s.refresh()
		await wait(0.3)
		await _shot("ui_arm_cards_" + t)
	main.menu.close()
	await wait(0.6)
	await _shot("ui_arm_play")

func _ui() -> void:
	main.set_process(true)
	await wait(1.2)
	await _shot("ui_play")
	var g := grow()
	for t in ["weapon", "skill", "field", "set"]:
		main._open_tab(t)
		await wait(0.3)
		await _shot("ui_" + t)
	var s: SkillPage = main.menu.skill
	profile_free("ryohaku", 0)      # 特殊角色的樹：沒有職業可以換
	for e in [["weapon", ""], ["skill", ""], ["skill", "rift"], ["skill", "y-omenx"], ["skill", "y-knife"]]:
		main._open_tab(e[0])
		if e[1] != "":
			s.show_node(e[1])
		await wait(0.3)
		await _shot("ui_cast_" + (e[1] if e[1] != "" else e[0]))
	main.menu.moon(0, 150)
	main.menu._open_tab("skill")
	await wait(0.3)
	await _shot("ui_job")
	for e in [["g-halfx", "ui_split"], ["m-apex", "ui_apex"], ["g-sweep", "ui_common"], ["g-rush", "ui_basic"]]:
		s.show_node(e[0])
		await wait(0.3)
		await _shot(e[1])
	s.tab = "job"
	s.cards = true
	s.refresh()
	await wait(0.3)
	await _shot("ui_cards")
	main.menu.moon(-1, 45)      # 熟練度 45，自己點到一半
	main.menu._open_tab("skill")
	for e in [["m-half", 9], ["m-claw", 5], ["m-flow", 4], ["m-wheel", 3]]:
		if Arts.has_art(g.main, e[0]) or not Arts.node(g.main, e[0]).is_empty():
			g.learn(e[0], e[1])
	s.show_node("m-half")
	await wait(0.3)
	await _shot("ui_rule")
	profile_free("staff", 1)      # 兩兩搭配的樹：四種主屬性，第二屬性另外挑
	for e in [["", "ui_pair"], ["w-prime", "ui_pair_basic"], ["w-lance", "ui_pair_right"], ["w-judgex", "ui_pair_apex"]]:
		main._open_tab("skill")
		if e[0] != "":
			s.show_node(e[0])
		await wait(0.3)
		await _shot(e[1])
	main._open_tab("weapon")
	await wait(0.3)
	await _shot("ui_pair_weapon")
	main._open_tab("skill")
	s.tab = "job"
	s.cards = true
	s.refresh()
	await wait(0.3)
	await _shot("ui_pair_cards")
	profile_free("relic", 0)      # 魔導具：花的是魔石，魔力條下面多一排存量
	for e in [["r-press", "ui_relic"], ["r-volley", "ui_relic_basic"], ["r-comet", "ui_relic_core"]]:
		main._open_tab("skill")
		s.show_node(e[0])
		await wait(0.3)
		await _shot(e[1])
	main._open_tab("weapon")
	await wait(0.3)
	await _shot("ui_relic_weapon")
	main.menu.close()
	main.player.gems = 3.4
	main.player.gem_wait = 9.0
	await wait(0.4)
	await _shot("ui_relic_play")
	main.menu._rule(0)
	main.player.profile.equip("dao")
	main.menu.close()
	main._go("dummy")
	await wait(0.5)
	main.touch._press("s1")
	await wait(0.7)
	main.touch._press("s2")
	await wait(0.6)
	await _shot("ui_fight")
	main._show_title()
	await wait(0.5)
	await _shot("ui_title")

## 按住與放開（見 Holds）：親手按鍵的招，按著是準備，放開才出手；電腦用的 press() 照舊
func _case_hold() -> void:
	var p = main.player
	var w = main.world
	var inp = main.input
	w.sandbox.god = true
	w.sandbox.even = true
	var set_up := func(m: String, id: String, lv: int = 5, alt: int = -1) -> void:
		inp.held = -1
		inp.ult = false
		inp.art = -1
		use(m, id, lv, alt)
		go()
		tick(4)
		p.buffs.clear()
		p.cds.clear()
		p.hp = p.profile.max_hp()
		p.mp = 100.0
		p.st = p.profile.max_st()
		p.ult = 100.0
	var put := func(kind: String, d: float) -> Variant:
		var e = foe(kind, d)
		e.max_hp = 99999.0
		e.hp = 99999.0
		e.home = e.pos
		return e
	var down := func() -> void:      # 手指按下第一格
		inp.art = 0
		inp.held = 0
	var up := func() -> void:
		inp.held = -1
	var beat := func(n: int = 1) -> void:      # 過 n 格，敵人釘在原地不還手
		for k in n:
			tick()
			for e in w.enemies:
				e.pos = e.home
				if not e.state in ["stun", "stagger"]:
					e.state = "idle"
					e.t = 0.0
	var run := func(n: int = 300) -> int:
		for k in n:
			if p.art == "":
				return k
			beat.call()
		return n
	# ---- 蓄力：坐居合 ----
	set_up.call("dao", "d-seiza")
	ok(p.touch_of("d-seiza") == "charge" and p.touch_of("iai") == "" and p.touch_of("rift") == "rift", "按法認錯了（坐居合 %s、居合 %s、次元斬 %s）" % [p.touch_of("d-seiza"), p.touch_of("iai"), p.touch_of("rift")])
	var kneel := func(frames: int) -> Array:      # 按這麼多格再放開：[傷害, 放開時還在蓄嗎, 放開後幾格出手]
		p.cds.clear()
		p.buffs.clear()
		var e = put.call("boar", 2.4)
		down.call()
		beat.call(frames)
		var held: bool = p.art == "d-seiza" and p._i == 0
		var bar: Dictionary = p.hold_bar()
		up.call()
		var n := 0
		for k in 90:
			if p.art != "d-seiza" or p._i > 0:
				break
			beat.call()
			n += 1
		run.call(90)
		beat.call(4)
		return [99999.0 - e.hp, held, n, bar]
	var k0: Array = kneel.call(2)
	var k1: Array = kneel.call(24)
	var k2: Array = kneel.call(150)
	print("坐居合　點一下 %.0f　按 0.8 秒 %.0f　按 5 秒 %.0f" % [k0[0], k1[0], k2[0]])
	ok(k0[0] > 0.0 and k0[2] <= 9, "坐居合點一下：該是最短的版本，馬上拔刀（%.0f 傷害、放開後 %d 格）" % [k0[0], k0[2]])
	ok(k1[1] and k1[2] <= 2 and k1[0] > k0[0] * 1.2, "坐居合按住 0.8 秒：放開那一刻就該拔刀，而且比點一下重（%.0f 對 %.0f、放開後 %d 格）" % [k1[0], k0[0], k1[2]])
	ok(k2[1] and k2[3].get("full", false) and k2[2] <= 2 and k2[0] > k0[0] * 2.0, "坐居合按住 5 秒：蓄滿了該扣著等放開（還在蓄 %s、條 %s、%.0f 對 %.0f）" % [k2[1], k2[3], k2[0], k0[0]])
	put.call("boar", 2.4)
	p.cds.clear()
	send("d-seiza")
	var auto: int = run.call()
	ok(auto > 60 and auto < 110, "坐居合用 press()（電腦、測試）：該照舊蓄滿自己出手（%d 格）" % auto)

	# 還不能出招的時候按下去、一直按著：緩衝的 0.35 秒過了也算數，能放的時候馬上開始蓄
	put.call("boar", 2.4)
	p.cds.clear()
	var late := func(keep: bool) -> bool:
		beat.call(20)
		p.cds.clear()
		p.set_state("down")      # 倒地一秒，比緩衝的 0.35 秒久
		down.call()
		if not keep:
			beat.call(2)
			up.call()
		var got := false
		for k in 70:
			beat.call()
			got = got or p.art == "d-seiza"
		up.call()
		run.call()
		return got
	ok(late.call(true), "坐居合：倒地時按下去一直按著，起來之後該開始蓄力")
	ok(not late.call(false), "坐居合：倒地時點一下就放開，過了緩衝時間不該再放出來")
	# ---- 維持：盾牆 ----
	set_up.call("sword", "s-wall")
	ok(p.touch_of("s-wall") == "keep", "盾牆的按法認成 %s" % p.touch_of("s-wall"))
	put.call("boar", 6.0)
	down.call()
	beat.call(40)
	var wall0: bool = p.art == "s-wall" and p.hold_bar().get("drain", false)
	up.call()
	var wall1: int = run.call(60)
	ok(wall0 and wall1 <= 3, "盾牆按住 1.3 秒：該還撐著，放開就收（撐著 %s、放開後 %d 格）" % [wall0, wall1])
	p.cds.clear()
	down.call()
	beat.call(2)
	up.call()
	var wall2: int = run.call(120)
	ok(wall2 >= 4 and wall2 <= 10, "盾牆點一下：該是最短的一下（%d 格）" % wall2)
	p.cds.clear()
	down.call()
	beat.call(2)
	var wall3: int = run.call(200) + 2
	up.call()
	ok(wall3 > 110 and wall3 < 130, "盾牆一直按著：撐滿四秒自己收（%d 格）" % wall3)
	p.cds.clear()
	send("s-wall")
	var wall4: int = run.call(200)
	ok(wall4 > 110 and wall4 < 130, "盾牆用 press()：該照舊撐滿四秒（%d 格）" % wall4)
	print("盾牆　按住再放 %d　點一下 %d　按到底 %d　press %d" % [wall1, wall2, wall3, wall4])
	# ---- 持續：連擲 ----
	set_up.call("dagger", "k-stream")
	ok(p.touch_of("k-stream") == "more", "連擲的按法認成 %s" % p.touch_of("k-stream"))
	var volley := func(frames: int) -> Array:      # 按這麼多格再放開：[丟了幾支, 總共幾格]
		p.cds.clear()
		p.buffs.clear()
		put.call("boar", 5.0)
		var most := 0
		down.call()
		var n := 0
		for k in 400:
			if k == frames:
				up.call()
			beat.call()
			if p.art == "":
				break
			if p._i == 0:
				most = maxi(most, p._rep + 1)
			n += 1
		up.call()
		return [most, n]
	var v0: Array = volley.call(2)
	var v1: Array = volley.call(30)
	var v2: Array = volley.call(999)
	print("連擲　點一下 %s　按一秒 %s　按到底 %s" % [v0, v1, v2])
	ok(v0[0] == 1 and v1[0] > v0[0] and v2[0] == 8 and v2[0] > v1[0], "連擲：按愈久丟愈多支（點一下 %d、按一秒 %d、按到底 %d）" % [v0[0], v1[0], v2[0]])
	# ---- 連續：追刺 ----
	set_up.call("sword", "s-chase")
	ok(p.touch_of("s-chase") == "chain", "追刺的按法認成 %s" % p.touch_of("s-chase"))
	var chase := func(hold: bool) -> int:      # 回傳追了幾劍
		p.cds.clear()
		p.buffs.clear()
		var e = put.call("boar", 2.0)      # 站不穩的才追得上第二劍
		e.set_state("stun")
		var most := 0
		down.call()
		if not hold:
			beat.call(2)
			up.call()
		for k in 240:
			if p.art == "s-chase":
				most = maxi(most, p._turn + 1)
			elif k > 60 and not p.buffs.has("chase"):
				break
			tick()
			e.set("poise", 0.0)
		up.call()
		return most
	var c0: int = chase.call(false)
	var c1: int = chase.call(true)
	print("追刺　點一下 %d 劍　按住 %d 劍" % [c0, c1])
	ok(c0 == 1 and c1 == 3, "追刺：點一下只有一劍，按住會自己接著追到三劍（%d、%d）" % [c0, c1])
	# ---- 看準：裂風（點一下就是馬上炸）----
	set_up.call("dao", "d-cleft")
	ok(p.touch_of("d-cleft") == "let", "裂風的按法認成 %s" % p.touch_of("d-cleft"))
	var cleft := func(frames: int) -> Array:      # [第幾格炸開, 按著的時候條上寫什麼]
		p.cds.clear()
		p.buffs.clear()
		var e = put.call("boar", 30.0)
		down.call()
		var cue := ""
		var at := -1
		for k in 120:
			if k == frames:
				cue = p.hold_bar().get("cue", "")
				up.call()
			beat.call()
			if at < 0 and p.art == "d-cleft" and p._i == 1:
				at = k
			if at >= 0 and p.art == "":
				break
		up.call()
		return [at, cue]
	var b0: Array = cleft.call(2)
	var b1: Array = cleft.call(26)
	print("裂風　點一下 %s　按 0.9 秒 %s" % [b0, b1])
	ok(b0[0] >= 0 and b0[0] < 14, "裂風點一下：風一出去就該炸（第 %d 格）" % b0[0])
	ok(b1[0] >= 26 and b1[0] <= 29 and b1[1] == "放開引爆", "裂風按住：該等到放開才炸，條上要寫放開引爆（第 %d 格、%s）" % [b1[0], b1[1]])
	# ---- 看準：拋接（要按著等，放開的那一刻接）----
	set_up.call("fist", "f-toss")
	ok(p.touch_of("f-toss") == "let", "拋接的按法認成 %s" % p.touch_of("f-toss"))
	var toss := func(how: String) -> Array:      # [有沒有接住, 敵人少了多少血, 條上寫什麼]
		p.cds.clear()
		p.buffs.clear()
		var e = put.call("wolf", 2.0)
		down.call()
		if how == "tap":
			beat.call(2)
			up.call()
		var got := false
		var live := 0
		var cue := ""
		for k in 240:
			tick()
			if p.buffs.has("falling"):
				live += 1
				if live == 6:
					cue = p.hold_bar().get("cue", "")
				if how == "good" and live > 9 and e.hover <= 2.2 and w.ails.of[e].lv <= 0.0:      # 落到手邊的那一刻放開
					up.call()
			got = got or live > 0 and p.held == e
			if k > 60 and p.art == "" and not p.buffs.has("falling"):
				break
		up.call()
		tick(30)
		return [got, 99999.0 - e.hp, cue]
	var t0: Array = toss.call("tap")
	var t1: Array = toss.call("good")
	var t2: Array = toss.call("late")
	print("拋接　點一下 %s　按住看準放開 %s　一直按著 %s" % [t0, t1, t2])
	ok(not t0[0] and t1[0] and not t2[0] and t1[1] > t0[1] * 1.3, "拋接：點一下只拋不接，按住到落下再放開才接，按著不放就摔下來（%s、%s、%s）" % [t0, t1, t2])
	ok(t1[2] == "看準了放開接住", "拋接按著的時候，條上該寫「看準了放開接住」（%s）" % t1[2])
	# ---- 詠唱：火球 ----
	set_up.call("staff", "w-fire")
	ok(p.touch_of("w-fire") == "chant", "火球的按法認成 %s" % p.touch_of("w-fire"))
	var spell := func(frames: int) -> Array:      # [第幾格施放, 放開前條滿了嗎, 放開前還在唸嗎]
		p.cds.clear()
		p.mp = 100.0
		put.call("boar", 6.0)
		down.call()
		var full := false
		var held := false
		var at := -1
		for k in 200:
			if k == frames:
				full = p.hold_bar().get("full", false)
				held = p.art == "w-fire" and p._i == 0
				up.call()
			beat.call()
			if at < 0 and p.art == "w-fire" and p._i == 1:
				at = k
			if at >= 0 and p.art == "":
				break
		up.call()
		return [at, full, held]
	var f0: Array = spell.call(2)
	var f1: Array = spell.call(75)
	print("火球　點一下 %s　按 2.5 秒 %s" % [f0, f1])
	ok(f0[0] >= 10 and f0[0] <= 18, "火球點一下：該照舊唸完就放（第 %d 格）" % f0[0])
	ok(f1[2] and f1[1] and f1[0] >= 75 and f1[0] <= 77, "火球按住：唸完該扣著，放開才放（第 %d 格、條滿 %s、還在唸 %s）" % [f1[0], f1[1], f1[2]])
	# ---- 核心鍵也一樣：盾牆反擊 ----
	set_up.call("sword", "s-ultl", 10)
	ok(p.touch_of("s-ultl") == "keep", "盾牆反擊的按法認成 %s" % p.touch_of("s-ultl"))
	put.call("boar", 6.0)
	p.ult = 100.0
	inp.ult = true
	beat.call(20)
	var core0: bool = p.art == "s-ultl" and p._i == 0
	inp.ult = false
	beat.call(3)
	ok(core0 and p.art == "s-ultl" and p._i == 1, "盾牆反擊按住核心鍵：該撐著吸收，放開就還回去（撐著 %s、之後第 %d 個動作）" % [core0, p._i])
	run.call()
	# ---- 第二段另外點一下的招：按鍵要亮框換名字 ----
	set_up.call("dao", "d-wrap", 10, 0)
	ok(p.touch_of("d-wrap") == "" and not Holds.again(p.spec("d-wrap"), 1).is_empty(), "風鎧・散鎧：該是點一下、第二段再點一下")
	put.call("boar", 6.0)
	down.call()
	beat.call(2)
	up.call()
	run.call()
	beat.call(6)
	var re: Dictionary = main.touch._again("d-wrap")
	ok(re.get("name", "") == "射出", "風鎧・散鎧放出去之後：按鍵該亮框寫「射出」（%s）" % re)
	down.call()
	beat.call(2)
	up.call()
	beat.call(8)
	ok(main.touch._again("d-wrap").is_empty() and not p.buffs.has("wrap"), "風鎧・散鎧再點一下：風刃該射出去，按鍵的框收掉")

## 按住的提示拍照：鍵上的「長按」、角色旁的那一條、第二段的亮框、說明頁的按法
func _hold_ui() -> void:
	main.set_process(true)
	var p = main.player
	var t: TouchControls = main.touch
	var g := grow()
	var until := func(f: Callable, most: float = 20.0) -> void:
		var t0 := Time.get_ticks_msec()
		while not f.call() and Time.get_ticks_msec() - t0 < most * 1000.0:
			await get_tree().process_frame
	use("dao", "d-seiza", 10)
	go()
	main.world.sandbox.god = true
	await wait(0.8)
	await _shot("hold_keys")
	t._press("s1")
	await until.call(func(): return p.hold_bar().get("k", 0.0) > 0.45)
	await _shot("hold_charge")
	await until.call(func(): return p.hold_bar().get("full", false))
	await wait(0.3)
	await _shot("hold_full")
	t._let_go("s1")
	await until.call(func(): return p.art == "")
	main._open_tab("skill")
	main.menu.skill.show_node("d-seiza")
	await wait(0.4)
	await _shot("hold_page")
	main.menu.close()
	use("dao", "d-cleft", 10)
	for e in [["d-wrap", 1], ["d-fall", 2]]:      # 風鎧・散鎧（第二段另外點）、嵐落・懸空（按住維持）
		g.stage[e[0]] = 10
		g.stage[e[0] + "x"] = 1
		g.of("dao").pick[e[0] + "x"] = 0
		g.put(e[1], e[0])
	g.touch()
	go()
	await wait(0.6)
	t._press("s2")
	await get_tree().process_frame
	t._let_go("s2")
	await until.call(func(): return p.art == "" and p.buffs.has("wrap"))
	await wait(0.3)
	await _shot("hold_again")
	t._press("s1")
	await until.call(func(): return p.buffs.has("cleft"))
	await wait(0.2)
	await _shot("hold_let")
	t._let_go("s1")
	await until.call(func(): return p.art == "")
	await wait(0.3)
	t._press("s3")
	await until.call(func(): return p.hold_bar().get("drain", false))
	await wait(0.3)
	await _shot("hold_keep")
	t._let_go("s3")
	await until.call(func(): return p.art == "")

