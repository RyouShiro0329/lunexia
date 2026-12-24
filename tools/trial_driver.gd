extends Node
## 八種武器與招式的自動測試、截圖。用法：
##   godot --headless --fixed-fps 30 res://src/trial/trial.tscn -- --trial=moves[:武器,武器]   每一招第 1 級與第 10 級（含進階）放給靶子
##   --trial=solo[:武器]   同上，但場上只有一個靶子，比較打頭目時的傷害
##   --trial=cut[:武器]    每一招放到一半被打，要能復原
##   --trial=rules         熟練度、轉職、點數、副手、異常狀態的規則
##   --trial=cases         以前出過的毛病，確認沒有再犯
##   --trial=fields        每個場地、每把武器亂按二十秒
##   --trial=bear[:武器]   打巨熊
##   --trial=shots:招式,招式[:等級]   招式連拍（要有畫面，見 tools/run_local.sh）
##   --trial=film:招式:等級  照遊戲真正的流程一格一格拍下來（含運鏡、頓幀、白閃），檔名 f_000.png 起；FOE 換場地、LEN 拍幾秒、EVERY 每幾格存一張
##   --trial=pages         每一頁在各種手機尺寸都放得下
##   --trial=ui            介面截圖

## 本來就不直接造成傷害的招：增益、位移、只撞暈
const SOFT := ["m-edge", "hard", "step", "s-wall", "k-hide", "b-gaze", "p-rock", "w-blink"]

var main
var arg := ""
var bad := 0
var out := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"

func _ready() -> void:
	await get_tree().create_timer(0.2).timeout
	main._start(false)
	await get_tree().process_frame
	main.set_process(false)
	var rest := arg.get_slice(":", 1) if ":" in arg else ""
	var ws: Array = Array(rest.split(",")) if rest != "" else Arts.ORDER
	match arg.get_slice(":", 0):
		"moves": _moves(ws)
		"solo": _moves(ws, true)
		"cut": _cut(ws)
		"rules": _rules()
		"cases": _cases()
		"fields": _fields(ws)
		"bear": _bear(ws)
		"shots": await _shots(rest.split(","), int(arg.get_slice(":", 2)) if arg.get_slice_count(":") > 2 else 10)
		"film": await _film(rest, int(arg.get_slice(":", 2)) if arg.get_slice_count(":") > 2 else 10)
		"pages": await _pages()
		"ui": await _ui()
	print("［試玩版］問題 %d 件" % bad)
	get_tree().quit(1 if bad > 0 else 0)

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
	for w in Arts.ORDER:
		if Arts.has_art(w, id) and (w == "greatsword" or not Arts.has_art("greatsword", id)):      # 共用的魔劍士招用雙手劍看
			return w
	return ""

## 換上這把武器與這一招：lv 級，第 10 級時連進階一起。被動全部歸零，數字才看得出招式本身
func use(w: String, id: String, lv: int) -> void:
	var g := grow()
	g.free = true
	g.main = w
	var n := Arts.node(w, id)
	g.of(w).job = maxi(0, n.job)
	g.stage.clear()
	for k in Arts.W[w].order:
		var m := Arts.node(w, k)
		if m.kind == "p":
			g.stage[k] = 0
		elif m.kind == "x":
			g.stage[k] = 5 if lv >= 10 else 0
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
	if id == "rift":
		main.input.ult = true
		tick(40)
		main.input.ult = false
	else:
		main.player.press(id)

func idle() -> bool:
	return main.player.art == "" and not main.player.state in ["iai", "atk", "art"]

func clean(what: String) -> void:
	var p = main.player
	ok(not p._half and not p._flip and p.held == null and p._dash.is_empty(), "%s：動作沒有復原（%s）" % [what, p.state])

func _moves(ws: Array, solo: bool = false) -> void:
	var w = main.world
	var p = main.player
	for m in ws:
		for id in Arts.W[m].arts:
			var n := Arts.node(m, id)
			var line: String = "%-10s %-10s %s%s%s　" % [m, id, "通用" if n.job < 0 else "職%d" % (n.job + 1), ["", "選", "一", "二", "三"][n.stage], "核" if n.kind == "c" else ""] + n.name
			for lv in [1, 10]:
				use(m, id, lv)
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
						secs = i / 30.0 + (1.33 if id == "rift" else 0.0)
					if secs >= 0.0 and i / 30.0 > secs + (7.0 if hp <= 0.0 else 3.5):
						break
				ok(began, "%s 第%d級：放不出來（%s）" % [id, lv, p.blocked(id)])
				ok(secs >= 0.0, "%s 第%d級：16 秒內沒有結束（%s、第 %d 個動作）" % [id, lv, p.state, p._i])
				ok(hp > 0.0 or id in SOFT, "%s 第%d級：沒有打到" % [id, lv])
				clean("%s 第%d級" % [id, lv])
				line += "　│%d級 %5d 傷害 單體 %4d　%2d 下 %.1f 秒" % [lv, hp, each.values().max(), hits, secs]
			print(line)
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

## 每招放到一半被打、被中斷，都要能復原
func _cut(ws: Array) -> void:
	var w = main.world
	var p = main.player
	for m in ws:
		for id in Arts.W[m].arts:
			if id == "rift":
				continue
			for cut in [3, 9, 18, 40]:
				w.sandbox.god = true
				use(m, id, 10)
				go()
				tick(4)
				p.press(id)
				tick(cut)
				p.inv = 0.0
				p.take_hit({"dmg": 5.0, "dir": Vector2.DOWN, "src": w.enemies[0], "heavy": true})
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

func _rules() -> void:
	var g := grow()
	var p = main.player
	var w = main.world
	# ---- 熟練度與職業 ----
	g.free = false
	g.stage.clear()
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
		for j in 3:
			var gift := Growth.gift(m, j)
			g.set_off("shield" if Arts.art(m, gift).get("need", "") == "shield" else "")
			g.choose(j)
			ok(g.job() == j and g.level(gift) == 1 and g.core() == gift and g.left() == 14, "%s 選職業 %d 後不對（%d、%s、剩 %d）" % [m, j, g.job(), g.core(), g.left()])
			ok(g.title() == Arts.W[m].jobs[j].names[0], "%s 職業名稱不對：%s" % [m, g.title()])
			var a: String = Arts.page(m, j)[1]
			ok(g.why(a) != "", "%s 沒學前置就能點 %s" % [m, a])
			g.learn(Arts.page(m, j)[0])
			ok(g.why(a) == "", "%s 學了前置還是不能點 %s：%s" % [m, a, g.why(a)])
			g.learn(a, 3)
			ok(g.level(a) == 3 and g.left() == 10 and g.slots().has(a), "%s 點三級後不對（%d 級、剩 %d）" % [m, g.level(a), g.left()])
			ok(g.why(Arts.page(m, j)[4]) == "熟練度 30 開放", "%s 一轉的門檻：%s" % [m, g.why(Arts.page(m, j)[4])])
		ok(g.spent_on_job() == 4, "%s 換職業會退 %d 點" % [m, g.spent_on_job()])
		var more: String = Arts.page(m, -1).filter(func(k): return k != first and g.why(k) == "")[0]
		g.learn(more, 2)
		g.choose(0)
		ok(g.left() == 12 and g.level(more) == 2 and g.of().lv == 15, "%s 換職業要只退職業頁、熟練度不變（剩 %d）" % [m, g.left()])
		# 照順序一直點到沒點：150 級也點不滿
		g.of().lv = Arts.MAX_LV
		var moved := true
		while moved:
			moved = false
			for k in Arts.page(m, -1) + Arts.page(m, 0):
				if g.why(k) == "":
					g.learn(k)
					moved = true
		var full := 0
		for k in Arts.page(m, -1) + Arts.page(m, 0):
			full += Arts.TOP[Arts.node(m, k).kind]
		ok(g.left() == 0 and g.spent() == 149, "%s 150 級花了 %d、剩 %d" % [m, g.spent(), g.left()])
		ok(full - 2 == 188, "%s 全部點滿要 %d 點，和文件寫的 188 不同" % [m, full - 2])
		ok(g.core() != "" and not g.slots().has(""), "%s 點完之後格子還有空的" % m)
		# 存檔再讀回來要一樣
		var h := Growth.new()
		h.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
		ok(h.of(m) == g.of(m) and h.main == m, "%s 存檔讀回來不一樣：%s／%s" % [m, h.of(m), g.of(m)])
		g.wipe_page(true)
		ok(g.spent_on_job() == 0 and g.level(Growth.gift(m, 0)) == 1, "%s 收回職業頁不對" % m)
		g.wipe_page(false)
		ok(g.spent() == 0 and g.level(first) == 1, "%s 收回通用頁後還花著 %d 點" % [m, g.spent()])
	print("一把武器和一個職業全部點滿要 188 點，150 級有 149 點")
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
	var c := Growth.gift("greatsword", 0)
	use("greatsword", c, 1)
	go()
	p.ult = 60.0
	ok(p.blocked(c) == "核心還沒集滿", "核心 60% 就能放")
	p.ult = 86.0
	ok(p.blocked(c) != "", "第 1 級的核心 86% 就能放")
	use("greatsword", c, 5)
	p.ult = 86.0
	ok(p.blocked(c) == "", "第 5 級的核心 86%% 還不能放：%s" % p.blocked(c))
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
func _cases() -> void:
	main.world.sandbox.god = true
	_case_grab()
	_case_tired()
	_case_rift()
	_case_saves()
	_case_swap()
	_case_words()
	_case_things()

## 抓投第一下就打死敵人：只能算一次，也不能把死的拉活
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

## 次元斬也要吃被動、增益、標記；借勢時放開就是滿蓄
func _case_rift() -> void:
	var p = main.player
	var w = main.world
	var hit := func(perks: Array, mark: bool, hold: int) -> float:
		var sum := 0.0
		for i in 6:
			use("dao", "rift", 10)
			for k in perks:
				if k != "flow!":
					grow().stage[k] = 10
			grow().touch()
			go()
			tick(4)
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
			for k in 100:
				tick()
				low = minf(low, e.hp)
			sum += h - low
		return sum / 6.0
	var bare: float = hit.call([], false, 40)
	var trained: float = hit.call(["stance", "d-mist", "calm"], false, 40)
	var marked: float = hit.call([], true, 40)      # 不帶會心的被動，數字才不會跳
	var quick: float = hit.call([], false, 12)
	var flow: float = hit.call(["flow!"], false, 12)
	print("次元斬：沒被動 %d、被動點滿 %d、只加標記 %d；短蓄 %d、借勢短蓄 %d" % [bare, trained, marked, quick, flow])
	ok(trained > bare * 1.35, "次元斬沒吃到被動")
	ok(marked > bare * 1.1, "次元斬沒吃到標記")
	ok(flow > quick * 1.3, "借勢沒有讓次元斬直接滿蓄")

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
	var b: float = loss.call("ready", 10)
	ok(is_equal_approx(b, a * 0.7), "沉腰：蓄力途中受傷 %.1f，學滿之後 %.1f" % [a, b])
	ok(is_equal_approx(loss.call("idle", 10), a), "沉腰：沒在蓄力也減傷")
	# 「緩慢或定身的敵人傷害 +N%」：兩種都中也只加一次
	for m in Arts.ORDER:
		for id in Arts.W[m].order:
			var n := Arts.node(m, id)
			if n.kind != "p" or n.fx[0][0] != "vs" or not n.say.contains("或"):
				continue
			use(m, Growth.first(m), 1)
			grow().of(m).job = maxi(0, n.job)
			grow().stage[id] = 10
			grow().touch()
			var e = foe("boar", 3.0)
			w.ails.of[e] = {"slow": 9.0, "root": 9.0, "burn": 9.0, "bleed": 9.0}
			e.set_state("stun")
			var v: float = p._on(e, -e.facing())
			ok(is_equal_approx(v, n.fx[0][2] * 10), "%s：說明是 +%s%%，全部狀態都中時加了 %s%%" % [n.name, Arts.num(n.fx[0][2] * 10), Arts.num(v)])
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
	b = pw.call(10)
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

## 每一頁在各種手機尺寸都要放得下
func _pages() -> void:
	Game.settings.landscape = false
	main.set_process(true)      # 上面那排快捷鍵要不要出現，是每格決定的
	for s in FitCheck.SIZES:
		get_tree().root.size = Vector2i(s[0], s[1])
		await get_tree().process_frame
		var no: Array = []
		for t in ["標題", "場上", "weapon", "skill", "field", "set"]:
			main.menu.visible = false
			main._start(false)
			if t == "標題":
				main._show_title()
			elif t != "場上":
				main._open_tab(t)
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

## 每個場地都跑二十秒，照按四招、核心、副手和普攻
func _fields(ws: Array) -> void:
	var w = main.world
	var p = main.player
	for m in ws:
		for j in 3:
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
	for m in ws:
		for j in 3:
			w.sandbox.god = false
			w.sandbox.core = false
			# 照正式規則：熟練度 40、點數照順序點
			g.free = false
			g.stage.clear()
			g.data[m] = Growth.fresh(m)
			g.of(m).lv = 40
			g.pick(m)
			g.choose(j)
			var held: bool = Arts.page(m, j).any(func(k): return Arts.art(m, k).get("need", "") == "shield")
			g.set_off("shield" if held else "")      # 要盾的職業就把盾帶上
			var moved := true
			while moved:
				moved = false
				for k in Arts.page(m, j) + Arts.page(m, -1):
					if g.level(k) < 3 and g.why(k) == "":
						g.learn(k)
						moved = true
			for k in 4:
				if k < Arts.moves(m, j).size() and Arts.node(m, Arts.moves(m, j)[k]).kind == "a" and g.fits(Arts.moves(m, j)[k]):
					g.put(k, Arts.moves(m, j)[k])
			var wins := 0
			var secs := 0.0
			var left := 0.0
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
				var n := 0
				var tired := false      # 耐力見底就停手，回到一半再打
				while n < 2700 and e.alive() and p.alive():
					var to: Vector2 = e.pos - p.pos
					tired = p.st < (50.0 if tired else 22.0)
					p.input.cam_yaw = atan2(to.x, to.y)      # 面向巨熊往前走
					p.input.move = Vector2(0, 1) if to.length() > (8.0 if m in ["bow", "staff"] else 2.6) else Vector2.ZERO
					if tired:      # 退開喘氣
						p.input.move = Vector2(0.4, -1.0) if to.length() < 7.0 else Vector2.ZERO
					p.input.attack = n % 24 in [10, 11] if m != "bow" else n % 36 < 28
					p.input.block = g.off() == "shield" and e.warning()      # 拿盾的看到預警就舉盾，其他人偶爾翻滾
					var hot: Array = g.slots().filter(func(k): return k != "" and Arts.art(m, k).has("read"))
					if p.input.block:
						p.input.attack = false
					elif p.buffs.has("read") and not hot.is_empty():      # 擋下之後發亮的那一招先按
						p.input.attack = false
						p.press(hot[0])
					elif tired:
						p.input.attack = false
					elif n % 24 == 5:
						p.press(g.slots()[n / 24 % 4])
					elif p.ult >= p.core_cost() and n % 24 == 12:
						p.press(g.core())
					elif n % 24 == 17:
						p.press_off()
					elif n % 45 == 30 and e.warning():
						p.input.roll = 0.28
					tick()
					n += 1
				p.input.attack = false
				p.input.block = false
				wins += int(not e.alive())
				secs += n / 30.0 / rounds
				left += e.hp / rounds
			print("巨熊 %-10s %s：%d 場打倒 %d 場，平均 %.0f 秒，巨熊平均剩 %.0f" % [m, g.title(), rounds, wins, secs, left])
			ok(left < 1200.0, "%s 打不動巨熊" % g.title())

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")

## 招式連拍：每招從側面拍 10 格，拼成一張
func _shots(ids: PackedStringArray, lv: int) -> void:
	main.ui.visible = true
	main.touch.visible = false
	main.hud.visible = false
	main.quick.visible = false
	for id in ids:
		var w := weapon_of(id)
		use(w, id, lv)
		main.world.go("dummy")
		tick(6)
		var p = main.player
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

func _film(id: String, lv: int) -> void:
	main.touch.visible = false
	main.hud.visible = false
	main.quick.visible = false
	var env := func(k: String, def: String) -> String: return OS.get_environment(k) if OS.get_environment(k) != "" else def
	use(weapon_of(id), id, lv)
	main.world.go(env.call("FOE", "dummy"))
	for e in main.world.enemies:
		e.pos.y -= float(env.call("NEAR", "1.7"))
		e.home = e.pos
	for i in 20:
		main._process(1.0 / 30.0)
	main.player.press(id)
	var k := 0
	for i in roundi(float(env.call("LEN", "1.8")) * 30.0):
		main._process(1.0 / 30.0)
		if i % int(env.call("EVERY", "1")) > 0:
			continue
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "/f_%03d.png" % k)
		k += 1
	print("拍了 %d 格" % k)

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _ui() -> void:
	main.set_process(true)
	await wait(1.2)
	await _shot("ui_play")
	var g := grow()
	for t in ["weapon", "skill", "field", "set"]:
		main._open_tab(t)
		await wait(0.3)
		await _shot("ui_" + t)
	main.menu._open_tab("skill")
	main.menu.skill.tab = "job"
	main.menu.skill.refresh()
	await wait(0.3)
	await _shot("ui_job")
	main.menu.skill.show_node(Arts.moves(g.main, g.job())[-1])
	await wait(0.3)
	await _shot("ui_job2")
	main.menu.skill._sc.scroll_vertical = 9999
	await wait(0.3)
	await _shot("ui_job3")
	main.menu.skill.tab = "job"
	main.menu.skill.cards = true
	main.menu.skill.refresh()
	await wait(0.3)
	await _shot("ui_cards")
	main.menu._rule(30)
	main.menu._open_tab("skill")
	g.choose(2)
	g.learn(Arts.page(g.main, 2)[0], 4)
	g.learn(Arts.page(g.main, 2)[1], 5)
	main.menu.skill.show_node(Arts.page(g.main, 2)[1])
	await wait(0.3)
	await _shot("ui_rule")
	main.menu._rule(0)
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
