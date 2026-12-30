extends Node
## 連線規則測試：同一個程式裡開兩個世界，用假房間互通。用法：godot --headless --fixed-fps 30 res://tools/net_test.tscn
## 後面加 -- arts 只測招式同步，-- base 只測其他規則，兩份可以同時跑

class Stub:
	class H:
		func banner(t: String, _s: float = 2.0) -> void:
			print("    橫幅：", t)
	var world
	var hud := H.new()
	func _start(_multi: bool, _saved: Dictionary = {}) -> void:
		world.reset()

var ok := 0
var bad := 0
var part := "" if OS.get_cmdline_user_args().is_empty() else str(OS.get_cmdline_user_args()[0])

func check(name: String, v: bool, extra: String = "") -> void:
	if v:
		ok += 1
	else:
		bad += 1
	print(("  通過 " if v else "  失敗 ") + name + ("  " + extra if extra != "" else ""))

## 乙換裝，甲看到的要一樣
func _gear(a: Dictionary, b: Dictionary, tick: Callable) -> bool:
	var g: Growth = b.p.profile.growth
	var ra = a.n.peers.values()[0].actor
	var good := true
	for q in [["sword", "shield", 1], ["staff", "dagger", 2], ["relic", "shield", 1], ["greatsword", "", 0], ["hammer", "", 0], ["dao", "", -1]]:
		g.main = q[0]
		g.of().lv = 40
		g.of().job = q[2]
		g.set_off(q[1])
		tick.call(12)
		good = good and ra.weapon_id() == q[0] and ra.off_id() == q[1] and ra.profile.growth.job() == q[2] and ra.has_shield() == (q[1] == "shield")
	return good and ra.profile.carried() == ["dao"]

func _arts(a: Dictionary, b: Dictionary, tick: Callable) -> void:
	check("主武器、副手與職業同步", _gear(a, b, tick))
	var ra = a.n.peers.values()[0].actor
	var g: Growth = b.p.profile.growth
	var at := Vector2(Forest.path_x(-2.0), -2.0)
	for v in [a, b]:      # 其他敵人移走，只留一隻站著不動的。太遠的房主不會再傳，乙那邊要等舊位置都收完再自己移
		if v == b:
			tick.call(30)
			b.n._snap.clear()
		for x in v.w.enemies:
			if x.alive() and x.pos.x < Cave.X0:
				x.pos = Vector2(60, -60)
				x.home = x.pos
	a.p.pos = at + Vector2(9, 0)
	a.p.warp()
	var prey: Enemy = a.w.add_enemy(a.w.make_enemy("boar", at + Vector2(0, 2.2), 0))
	prey.max_hp = 900000.0      # 每一招都打完也不能倒，倒了最後一下就對不起來。十種武器打完約 29 萬
	prey.hp = 900000.0
	b.w.sandbox.nocd = true
	b.w.sandbox.core = true
	g.free = true
	var seen := 0
	var all := 0
	var lost: Array = []
	var big := 0
	var hp0 := prey.hp
	var told := [0, 0]      # 乙畫面上跳出的傷害、甲那邊燃燒與流血跳的
	var num := func(t: String, i: int) -> void:
		var s := t.get_slice(" ", t.get_slice_count(" ") - 1)
		if s.is_valid_int() and not t.begins_with("+") and not t.begins_with("吸收") and not ["氣勢", "閃過", "吃下", "加速"].any(t.begins_with):      # 長槍的氣勢層數、拳的搖閃與加速也會跳字，不是傷害
			told[i] += int(s)
	b.w.float_text.connect(func(_p, t, _k): num.call(t, 0))
	a.w.float_text.connect(func(q, t, _k):      # 只算靶子身上的：老獵人在別處打別隻，不能算進來
		if Vector2(q.x, q.z).distance_to(prey.pos) < 6.0:
			num.call(t, 1))
	for w in Arts.ORDER + Arts.CAST:
		for j in [0, 8] if Arts.W[w].has("seats") else range(Arts.W[w].jobs.size()):      # 兩兩搭配的挑兩種，四個屬性剛好各一次
			g.main = w
			g.choose(j)
			g.set_off("shield" if w == "sword" and j == 1 else "")
			var l: Array = Arts.moves(w, j) if Arts.is_grid(w, j) else Arts.moves(w, j).slice(0, 2) + [Growth.gift(w, j)]
			l.erase("rift")      # 次元斬要按住再放開，不是按一下的招
			if "m-half" in l and Arts.is_grid(w, j):      # 弦月、爪月的三種打法都要對得起來（平常是第一種變化）
				l = l + ["m-half:-1", "m-half:1", "m-claw:-1", "m-claw:1"]
			for e in l:
				var id: String = e.get_slice(":", 0)
				if ":" in e:
					g.choose_alt("g-halfx" if id == "m-half" else "g-clawx", int(e.get_slice(":", 1)))
				b.p.profile.bag.arrow = 60
				b.p.pos = at
				b.p.dir = Vector2(0, 1)
				b.p.yaw = 0.0
				b.p.warp()
				prey.pos = at + Vector2(0, 2.2)
				prey.home = prey.pos
				prey.state = "roam"
				a.w.ails.clear()
				b.w.ails.clear()
				tick.call(6)
				for i in 200:      # 盾還嵌在敵人身上、槍還沒回到手上的時候放不出招式，等它回來
					if not b.p._out and not b.p._bare:
						break
					tick.call(1)
				b.p.press(id)
				var saw := false
				all += 1
				for i in 75:
					tick.call(1)
					prey.pos = at + Vector2(0, 2.2)
					a.p.hp = 100.0
					b.p.hp = 100.0
					b.p.mp = 100.0
					saw = saw or ra.art == id
					big = maxi(big, JSON.stringify(b.n._state()).length())
				seen += int(saw)
				if not saw:
					lost.append(id)
	check("甲看得到乙放的每一招", lost.is_empty(), "%d／%d %s" % [seen, all, lost])
	tick.call(60)
	var lose: float = hp0 - prey.hp - told[1]
	check("招式傷害兩邊一致", lose > 10000.0 and absf(lose - told[0]) < 1.0, "乙看到 %d、房主扣 %d，另外燃燒流血 %d" % [told[0], lose, told[1]])
	check("放招時狀態不超過 4 KiB", big < 3600, "最大 %d 位元組" % big)
	# 異常狀態由房主生效：定身
	g.main = "bow"
	g.choose(1)
	a.w.ails.clear()
	tick.call(60)
	var pb = b.w.enemy_by_id(prey.id)
	b.p.hurt(pb, {"dmg": 5.0, "root": 3.0, "burn": 3.0}, Vector2(0, 1), {"pw": 1.0, "tags": ["light"], "core": false, "soak": 0.0, "crit": 0.0, "hid": false})
	tick.call(15)
	check("乙的定身與燃燒在房主那邊生效", a.w.ails.has(prey, "root") and a.w.ails.has(prey, "burn"))
	a.w.ails.clear()
	tick.call(60)
	var one := {"pw": 1.0, "tags": ["light"], "core": false, "soak": 0.0, "crit": 0.0, "hid": false}
	b.p.hurt(pb, {"dmg": 5.0, "slow": 5.0}, Vector2(0, 1), one, false, true)
	b.p.hurt(pb, {"dmg": 5.0, "slow": 1.0}, Vector2(0, 1), one, false, true)      # 同一格裡又來一個短的，會併成一筆
	tick.call(60)
	check("短的緩慢不會蓋掉長的", a.w.ails.has(prey, "slow"))
	var core0: float = b.p.ult
	b.w.sandbox.core = false
	b.p.ult = 0.0
	b.p.hurt(pb, {"dmg": 60.0}, Vector2(0, 1), {"pw": 1.0, "tags": ["light"], "core": false, "soak": 0.0, "crit": 0.0, "hid": false})
	check("乙打別人房裡的敵人也會集核心", b.p.ult > 1.0, "%.1f（原本 %.0f）" % [b.p.ult, core0])
	# 潛影：房主那邊也要看不見乙，時間到或一出手就解除，不能一直藏著
	b.w.sandbox.nocd = true
	g.main = "dagger"
	g.choose(Arts.node("dagger", "k-hide").job)
	g.choose_alt("k-hidex", -1)      # 原本的打法，不是長夜
	prey.pos = Vector2(60, -60)      # 移走，不然會衝過來打斷潛影
	prey.home = prey.pos
	for how in ["時間到", "一出手"]:
		b.p.set_state("idle")
		b.p.pos = at
		tick.call(20)
		b.p.press("k-hide")
		tick.call(24)
		var on: bool = b.p.hidden() and ra.hidden()
		if how == "一出手":
			b.p.input.attack = true
			tick.call(2)
			b.p.input.attack = false
		tick.call(16 if how == "一出手" else 400)      # 十級以上藏十秒，屏息滿級再多兩成五
		check("乙潛影，甲那邊也藏起來，%s就解除" % how, on and not b.p.hidden() and not ra.hidden() and ra.buffs.is_empty() == b.p.buffs.is_empty(), "藏 %s、之後乙 %s 甲 %s" % [on, b.p.hidden(), ra.hidden()])
	_stall(a, b, tick, at)
	prey.hp = 0.0
	prey.set_state("dead")
	b.w.sandbox.nocd = false
	g.free = false
	g.pick("dao")
	b.p.set_state("idle")
	tick.call(10)

## 網路卡住半秒：乙用範圍連擊打六隻，傷害一點都不能漏，狀態也不能太大
func _stall(a: Dictionary, b: Dictionary, tick: Callable, at: Vector2) -> void:
	var l: Array = []
	for i in 6:
		var e: Enemy = a.w.add_enemy(a.w.make_enemy("boar", at + Vector2(i * 2 - 5, 6), 0))
		e.max_hp = 90000.0
		e.hp = 90000.0
		l.append(e)
	tick.call(30)
	var c := {"pw": 1.0, "tags": ["light"], "core": false, "soak": 0.0, "crit": 0.0, "hid": false}
	var lb := l.map(func(e): return b.w.enemy_by_id(e.id))
	var big := 0
	var told := [0]      # 乙畫面上跳出來的傷害
	var hear := func(_p, t, _k): told[0] += int(t.get_slice(" ", t.get_slice_count(" ") - 1))
	b.w.float_text.connect(hear)
	for i in 15:
		for e in lb:
			b.p.hurt(e, {"dmg": 10.0, "slow": 2.0}, Vector2(0, 1), c, false, true)
		for x in [a, b]:
			x.w._hold = 0.0
			x.w.step(1.0 / 30.0)
		b.n.step(1.0 / 30.0)      # 甲這半秒什麼都沒收到
		big = maxi(big, NetTransport._hub["1234"][b.n.link.me()].length())
	b.w.float_text.disconnect(hear)
	tick.call(30)
	var lose: float = l.reduce(func(s, e): return s + 90000.0 - e.hp, 0.0)
	check("網路卡半秒，範圍連擊的傷害不會漏", told[0] > 400 and lose >= told[0], "乙看到 %d、房主扣 %d" % [told[0], lose])
	check("連擊時狀態不超過 4 KiB", big < 3600, "最大 %d 位元組" % big)
	for e in l:
		e.hp = 0.0
		e.set_state("dead")

## 乙換成別的角色：甲看到的要跟著換。米諾陶斯的鐵山靠撞別人房裡的敵人，也要由房主扣血
func _heroes(a: Dictionary, b: Dictionary, tick: Callable) -> void:
	var wear := func(id: String) -> void:
		var old: PlayerActor = b.p
		b.w.remove_player(old)
		b.p = b.w.add_player(old.profile, old.input, id)
		b.w.players.erase(b.p)
		b.w.players.push_front(b.p)
		b.p.pos = old.pos
		b.p.warp()
	var odd: Array = []
	for id in Heroes.ORDER:
		wear.call(id)
		tick.call(20)
		var ra = a.n.peers.values()[0].actor
		if a.n.count() != 2 or ra.who != id or ra.body.kin != b.p.body.kin or not ra.remote or ra.pos.distance_to(b.p.pos) > 0.3:
			odd.append(id)
	check("乙換成每一個角色，甲都看得到", odd.is_empty(), str(odd))
	wear.call("K2")
	var at := Vector2(Forest.path_x(-2.0), -2.0)
	a.p.pos = at + Vector2(9, 0)
	a.p.warp()
	b.p.pos = at
	b.p.dir = Vector2(0, 1)
	b.p.yaw = 0.0
	b.p.warp()
	var prey: Enemy = a.w.add_enemy(a.w.make_enemy("boar", at + Vector2(0, 2.2), 0))
	prey.max_hp = 900.0
	prey.hp = 900.0
	var stay := func() -> void:
		prey.pos = at + Vector2(0, 2.2)
		prey.home = prey.pos
		prey.state = "roam"
	for i in 20:
		stay.call()
		tick.call(1)
	b.p.input.cam_yaw = b.p.yaw
	b.p.input.roll = 0.28
	var saw := false
	var cuts := 0
	for i in 40:
		var had: float = prey.hp
		stay.call()
		tick.call(1)
		cuts += int(prey.hp < had)
		saw = saw or a.n.peers.values()[0].actor.kao()
	check("甲看得到乙的鐵山靠", saw)
	check("乙用鐵山靠撞到的，由房主扣血，只扣一次", cuts == 1 and prey.hp < 900.0, "900 → %d，扣 %d 次" % [prey.hp, cuts])
	prey.hp = 0.0
	prey.set_state("dead")
	wear.call("maggie")
	tick.call(20)

## 委託結算：每個人只領一次、房主也看得到結算、晚進房的不補報酬、誰按「再來一次」都是大家一起重來。
## 三支手機的時鐘故意弄不準：乙慢十分鐘、丙快五分鐘，都不能把房主和進度搶走
func _quest(add: Callable, tick: Callable) -> void:
	var l: Array = []
	var skew := [0.0, -600000.0, 300000.0]
	var enter := func(i: int) -> void:
		l[i].n.link.skew = skew[i]
		l[i].n.join("5678")
		l[i].n.main._start(true)
		tick.call(45)
	for i in 3:
		var x: Dictionary = add.call(i)
		x.fin = 0
		x.p.profile.coin = 0
		x.w.finished.connect(func(win): x.fin += int(win))
		l.append(x)
	var say := func() -> String: return "、".join(l.map(func(x): return "%s 階段 %d 錢 %d 結算 %d" % [x.p.profile.name, x.w.quest.stage, x.p.profile.coin, x.fin]))
	enter.call(0)
	l[0].w.quest._advance(1)
	enter.call(1)
	check("時鐘慢的人晚進房，不會搶走房主", l[0].n.is_host() and not l[1].n.is_host())
	check("也不會把進度變回零", l[0].w.quest.stage == 1 and l[1].w.quest.stage == 1, say.call())
	l[0].w.quest._advance(4)
	tick.call(20)
	l[1].w.quest._turn_in()
	tick.call(20)
	check("乙去回報，兩個人都拿到一次報酬、都看到結算", [0, 1].all(func(i): return l[i].w.quest.stage == 5 and l[i].p.profile.coin == 450 and l[i].fin == 1), say.call())
	enter.call(2)
	check("打完才進房的人不補報酬，但看得到「再來一次」", l[2].w.quest.stage == 5 and l[2].p.profile.coin == 0 and l[2].fin == 1 and l[0].n.is_host(), say.call())
	l[2].n.leave()
	tick.call(5)
	enter.call(2)
	check("退出再進也不補", l[2].p.profile.coin == 0, say.call())
	var ids: Array = l[0].n._enemies().map(func(e): return e[0])
	for id in ids:
		l[0].w.enemy_by_id(id).hp = 0.0
		l[0].w.enemy_by_id(id).set_state("dead")
	tick.call(20)
	var gone: bool = ids.size() > 0 and ids.all(func(id): return not l[1].w.enemy_by_id(id).alive())
	l[1].n.again()
	tick.call(20)
	check("乙按再來一次，三個人一起重來", l.all(func(x): return x.w.quest.stage == 0), say.call())
	tick.call(30)
	check("重來之後沒有人多領", l[0].p.profile.coin == 450 and l[1].p.profile.coin == 450 and l[2].p.profile.coin == 0, say.call())
	var near: Array = l[0].n._enemies()
	check("打死的敵人重來之後都活過來，三個人看到的一樣", gone and near.size() > 0 and l.all(func(x): return near.all(func(e): return x.w.enemy_by_id(e[0]) != null and x.w.enemy_by_id(e[0]).alive())), "死 %d 隻，重來之後附近 %d 隻" % [ids.size(), near.size()])
	l[0].w.quest._advance(4)
	tick.call(20)
	l[0].w.quest._turn_in()
	tick.call(20)
	check("第二場各領一次", l[0].p.profile.coin == 900 and l[1].p.profile.coin == 900 and l[2].p.profile.coin == 450, say.call())
	l[0].n.leave()
	tick.call(20)
	check("房主離開，剛好一個人接手", int(l[1].n.is_host()) + int(l[2].n.is_host()) == 1)
	l[2].n.again()
	tick.call(20)
	check("換了房主還是能一起重來", l[1].w.quest.stage == 0 and l[2].w.quest.stage == 0 and l[1].p.profile.coin == 900, say.call())
	for x in l:
		x.n.leave()
	for x in l:
		x.n.leave()
	_hosts(l, tick)

## 等連線視窗等很久才進得來
class Slow extends NetTransport:
	var wait := 0
	func status() -> String:
		return "joining" if wait > 0 else super()

## 不管怎麼進出，永遠剛好一個房主
func _hosts(l: Array, tick: Callable) -> void:
	var on := func() -> Array: return [0, 1, 2].filter(func(i): return l[i].n.code != "" and l[i].n.is_host())
	var odd: Array = []
	for gap in range(26, 35):      # 兩個人相差一秒左右都自認是房主，後進來的時鐘又比較慢
		for i in 2:
			l[i].n.link.skew = -600000.0 * i
			l[i].n.join("7%03d" % gap)
			tick.call(gap if i == 0 else 0)
		for t in 5:      # 房主中途也不能換來換去
			tick.call(30)
			if t > 3 and on.call().size() != 1:
				odd.append("%d 格 %s" % [gap, on.call()])
		for i in 2:
			l[i].n.leave()
		tick.call(3)
	check("兩個人差不多同時進房，最後只有一個房主", odd.is_empty(), "、".join(odd))
	var slow := Slow.new()
	slow.wait = 1
	l[2].n.link = slow
	l[0].n.join("8001")
	tick.call(30)
	l[1].n.join("8001")
	tick.call(20)
	l[2].n.join("8001")      # 丙一直卡在連線視窗，這時甲離開、乙接手
	tick.call(100)
	l[0].n.leave()
	tick.call(60)
	l[1].w.quest.stage = 2
	slow.wait = 0
	tick.call(40)
	check("等很久才連上的人，不會搶走剛接手的房主", on.call() == [1] and l[1].w.quest.stage == 2 and l[2].w.quest.stage == 2, "房主 %s、階段 %d %d" % [on.call(), l[1].w.quest.stage, l[2].w.quest.stage])
	for x in l:
		x.n.leave()


func _ready() -> void:
	NetTransport.fake = true
	var g := Game
	g.settings.mute = true
	var W: Array = []
	var add := func(i: int) -> Dictionary:
		var s := Stub.new()
		var w := GameWorld.new()
		add_child(w)
		s.world = w
		var pf := PlayerProfile.hero()
		pf.name = ["甲", "乙", "丙", "丁"][i]
		var p := w.add_player(pf, PlayerInput.new(), "maggie" if i == 1 else "ryohaku")
		var n := NetRoom.new(s)
		add_child(n)
		w.net = n
		W.append({"s": s, "w": w, "p": p, "n": n})
		return W[-1]
	add.call(0)
	add.call(1)
	var a: Dictionary = W[0]
	var b: Dictionary = W[1]
	var tick := func(k: int) -> void:
		for i in k:
			for x in W:
				if x.n.active():
					x.w._hold = 0.0
					x.w.step(1.0 / 30.0)
					x.n.step(1.0 / 30.0)
	a.n.join("1234")
	a.w.reset()
	tick.call(30)
	OS.delay_msec(5)
	b.n.join("1234")
	b.w.reset()
	tick.call(60)
	check("兩邊都看到對方", a.n.count() == 2 and b.n.count() == 2)
	check("先進房的是房主", a.n.is_host() and not b.n.is_host())
	check("乙的敵人交給房主控制", b.w.enemies.all(func(e): return e.ghost) and not a.w.enemies[0].ghost)
	# 老獵人一開場就在射這頭野豬：先把血加多，不然走到下面「敵人同步」之前牠可能已經死了，後面十幾項會一起沒過
	var ea = a.w.enemies[0]
	ea.max_hp = 9000.0
	ea.hp = 9000.0
	# 位置同步
	a.p.input.move = Vector2(0, 1)
	tick.call(40)
	a.p.input.move = Vector2.ZERO
	tick.call(20)
	var pa = b.n.peers.values()[0].actor
	check("乙看到甲的位置", pa.pos.distance_to(a.p.pos) < 0.2, "誤差 %.2f 公尺" % pa.pos.distance_to(a.p.pos))
	check("造型與名字", pa.who == "ryohaku" and a.n.peers.values()[0].actor.who == "maggie" and pa.tag == "甲")
	if part != "arts":
		_heroes(a, b, tick)
		pa = b.n.peers.values()[0].actor
	# 敵人同步：把兩人放到野豬旁
	ea.hp = ea.max_hp
	a.p.pos = ea.pos + Vector2(6, 0)
	b.p.pos = ea.pos + Vector2(0, -7)
	a.p.warp()
	b.p.warp()
	tick.call(60)
	var eb = b.w.enemy_by_id(ea.id)
	check("敵人位置同步", eb.pos.distance_to(ea.pos) < 1.5, "誤差 %.2f 公尺（含播放延遲）" % eb.pos.distance_to(ea.pos))
	check("敵人狀態同步", eb.state != "roam", "%s / %s" % [ea.state, eb.state])
	# 乙砍敵人，房主扣血
	var hp0: float = ea.hp
	eb.take_hit({"dmg": 30.0, "dir": Vector2(0, 1), "src": b.p, "skull": 1.0, "back": 1.0})
	tick.call(20)
	check("乙的攻擊由房主扣血", ea.hp < hp0, "%d → %d，乙看到 %d" % [hp0, ea.hp, eb.hp])
	# 打斷等級也要送到房主那邊：平常的野豬普攻打不斷，招式才行。併成一筆時取大的
	var seen := []
	var cut := func(l: Array) -> bool:
		ea.hp = 900.0
		ea.set_state("stalk")
		for q in a.w.buddies:
			q.follow_warp(ea.pos + Vector2(40, 0), 0.0)
		tick.call(20)      # 前一輪的先送完
		ea.set_state("stalk")
		for lv in l:
			eb.take_hit({"dmg": 1.0, "dir": Vector2(0, 1), "src": b.p, "skull": 1.0, "back": 1.0, "lv": lv, "soft": true})
		var sent: int = b.n._ev[-1][8]
		check("送出去的打斷等級", sent == l.max(), "%s → %d" % [l, sent])
		var was := false
		for i in 20:
			ea.cd = 5.0
			for q in a.w.buddies:      # 老獵人走遠一點，不然他剛好砍中這一頭也會打出破綻
				q.follow_warp(ea.pos + Vector2(40, 0), 0.0)
			tick.call(1)
			was = was or ea.state == "flinch"
			if ea.state == "flinch" and ea.t > 0.25:      # 播放晚 0.13 秒，這時候乙一定看到了
				seen.append([ea.firm, eb.state == "flinch" and eb.firm])
		return was
	check("乙的普攻打不斷野豬", not cut.call([1]))
	check("乙的招式打得斷野豬", cut.call([2]))
	check("併成一筆的打斷等級取大的", cut.call([1, 2, 1]))
	# 剝皮是每個人剝自己畫面上的那一具。房主那邊也要知道最後一下是刺、是燒；同一格併成一筆時照後面那一下，只上狀態、不傷人的（none）不算
	for q in [[["stab"], "stab"], [["cut", "bash"], "bash"], [["stab", "burn"], "burn"], [["stab", "none"], "stab"], [[""], ""]]:
		for i in 12:
			for o in a.w.buddies:
				o.follow_warp(ea.pos + Vector2(40, 0), 0.0)
			ea.hp = 900.0
			if i == 2:
				for s in q[0]:
					eb.take_hit({"dmg": 0.0 if s == "none" else 1.0, "dir": Vector2(0, 1), "src": b.p, "way": {"burn": "", "none": "cut"}.get(s, s), "el": "fire" if s == "burn" else ""})
			tick.call(1)
		check("房主知道最後一下怎麼打的", ea.end_way == q[1], "%s → 「%s」" % [q[0], ea.end_way])
		check("乙自己也記得", eb.end_way == q[1], "%s → 「%s」" % [q[0], eb.end_way])
	# 乙放的火慢慢燒：扣血在房主那邊，乙剝皮時也要算燒的
	ea.hp = 900.0
	eb.take_hit({"dmg": 1.0, "dir": Vector2(0, 1), "src": b.p, "way": "stab", "ail": {"burn": 1.4, "dot": 2.0}})
	var stab: String = eb.end_way
	tick.call(30)
	check("乙放的火燒著的，剝皮時算燒的", stab == "stab" and eb.end_way == "burn", "%s → %s" % [stab, eb.end_way])
	check("乙也知道野豬沒有露出破綻", not seen.is_empty() and seen.all(func(o): return o[0] and o[1]), str(seen))
	# 敵人打乙：由乙自己判斷。乙站在野豬衝得到的地方：中間沒有樹，也不在村莊門口
	for i in 16:
		var way := Vector2.from_angle(TAU * i / 16.0)
		if ea.lane(way, 8.0) and not Village.inside(ea.pos + way * 7.0, 3.0):
			b.p.pos = ea.pos + way * 7.0
			b.p.warp()
			break
	ea.hp = 900.0
	b.p.inv = 0.0
	b.p.hp = 100.0
	var hurt := false
	for i in 1000:      # 野豬可能先撞到樹暈過去，要等得到牠再衝一次
		tick.call(1)
		b.p.input.move = Vector2.ZERO
		a.p.pos = Vector2(60, -20)
		if b.p.hp < 100.0:
			hurt = true
			break
	check("敵人能打中乙", hurt, "乙 %d 血" % b.p.hp)
	var rb = a.n.peers.values()[0].actor
	tick.call(20)
	check("甲看到乙的血量", absf(rb.hp - b.p.hp) < 2.0, "%d / %d" % [rb.hp, b.p.hp])
	# 擊殺：兩邊都拿到經驗與任務進度
	var xp0: int = b.p.profile.xp + b.p.profile.level * 1000
	var c0: int = a.w.quest.count
	ea.hp = 40.0
	eb.take_hit({"dmg": 900.0, "dir": Vector2(0, 1), "src": b.p, "skull": 1.0, "back": 1.0})
	tick.call(30)
	check("擊殺同步", not ea.alive() and not eb.alive())
	check("乙也拿到經驗", b.p.profile.xp + b.p.profile.level * 1000 > xp0)
	check("任務進度同步", a.w.quest.count == c0 + 1 and b.w.quest.count == a.w.quest.count, "%d / %d" % [a.w.quest.count, b.w.quest.count])
	# 頭目與地刺
	a.p.pos = Cave.ARENA + Vector2(0, -6)
	b.p.pos = Cave.ARENA + Vector2(3, -6)
	a.p.warp()
	b.p.warp()
	var haz := 0
	for i in 900:
		tick.call(1)
		a.p.hp = 100.0
		b.p.hp = 100.0
		haz = maxi(haz, b.w.hazards._l.size())
		if a.w.boss != null and i > 150 and haz == 0:      # 貼身時常常連揮好幾爪，不等牠自己想到要放地刺
			a.w.boss.next = "spikes"
		if b.w.boss != null and haz > 0 and i > 300:
			break
	check("乙的頭目戰有開始", b.w.boss != null)
	check("危險區同步到乙", haz > 0, "最多同時 %d 個" % haz)
	var size := JSON.stringify(a.n._state()).length()
	check("狀態不超過 4 KiB", size < 3600, "%d 位元組" % size)
	# 招式：乙換遍八種武器、二十四個職業，甲看得到同一招，傷害只算乙的那一份
	if part != "base":
		_arts(a, b, tick)
	if part == "arts":
		return _done()
	# 倒地與扶起
	b.p.pos = Vector2(0, -30)
	a.p.pos = Vector2(0.8, -30)
	a.p.warp()
	b.p.warp()
	b.p._damage(500.0, Vector2(0, 1), true)
	tick.call(30)
	check("甲看到乙倒下", a.n.peers.values()[0].actor.state == "dead")
	tick.call(70)
	check("靠近能扶起乙", b.p.alive(), "乙 %d 血" % b.p.hp)
	# 委託安排的 NPC：由房主那邊推進，兩邊都看得到
	a.w.sync_allies()
	b.w.sync_allies()
	tick.call(40)
	check("主線有老獵人，只有房主在推進", a.w.buddies.size() == 1 and b.w.buddies.is_empty())
	var ha: PlayerActor = a.w.buddies[0].me
	var crew := func(x: Dictionary) -> Array: return x.w.players.filter(func(q): return q.cid != "")
	var l: Array = crew.call(b)
	check("乙也看到老獵人", l.size() == 1 and l[0].who == "o_" and l[0].tag == "老獵人" and l[0].remote and l[0].pos.distance_to(ha.pos) < 0.5)
	check("老獵人不算真人", b.n.count() == 2 and a.n.count() == 2)
	# 敵人受到同伴的攻擊，兩邊一致
	var at := Vector2(Forest.path_x(-2.0), -2.0)
	a.p.pos = at
	b.p.pos = at + Vector2(2, -2)
	a.p.warp()
	b.p.warp()
	for x in a.w.enemies:
		if x.alive() and x.pos.x < Cave.X0:
			x.pos = Vector2(60, -60)
			x.home = x.pos
	var prey: Enemy = a.w.add_enemy(a.w.make_enemy("boar", at + Vector2(0, 11), 0))
	prey.max_hp = 900.0
	prey.hp = 900.0
	prey.target = a.p
	prey.set_state("stalk")
	ha.hp = 100.0      # 前面打了很久，箭和血先補滿
	ha.profile.set_supplies({"tonic": 3, "arrow": 60})
	ha.set_state("idle")
	a.w.buddies[0].follow_warp(at, 0.0)
	var drew := false
	for i in 300:
		tick.call(1)
		a.p.hp = 100.0
		b.p.hp = 100.0
		drew = drew or l[0].state == "draw"
	var pb = b.w.enemy_by_id(prey.id)
	check("乙看到老獵人拉弓", drew)
	check("老獵人打到的傷兩邊一致", prey.hp < 900.0 and pb != null and absf(pb.hp - prey.hp) < 60.0, "%d / %d" % [prey.hp, pb.hp if pb != null else -1.0])
	prey.hp = 0.0
	prey.set_state("dead")
	# 真人倒下，老獵人過去扶
	b.p.pos = at + Vector2(6, -3)
	b.p.warp()
	tick.call(10)
	b.p._damage(500.0, Vector2(0, 1), true)
	a.p.pos = at + Vector2(-7, -5)
	a.p.warp()
	var up := -1
	for i in 360:
		tick.call(1)
		if b.p.alive():
			up = i
			break
	check("老獵人會去扶倒下的真人", up > 0 and b.p.pos.distance_to(at + Vector2(6, -3)) < 3.0, "%.1f 秒" % (up / 30.0))
	size = JSON.stringify(a.n._state()).length()
	check("加了 NPC 狀態仍不超過 4 KiB", size < 3600, "%d 位元組" % size)
	# 真人坐滿就讓位
	var c: Dictionary = add.call(2)
	c.n.join("1234")
	c.w.reset()
	tick.call(40)
	check("三個真人加老獵人剛好四人", a.w.players.size() == 4 and crew.call(a).size() == 1 and crew.call(c).size() == 1 and c.n.count() == 3)
	var d: Dictionary = add.call(3)
	d.n.join("1234")
	d.w.reset()
	tick.call(60)
	check("第四個真人進來，老獵人讓位", crew.call(a).is_empty() and a.w.buddies.is_empty())
	check("每個人看到的都是四個真人", W.all(func(x): return x.w.players.size() == 4 and x.n.count() == 4 and crew.call(x).is_empty()))
	d.n.leave()
	c.n.leave()
	tick.call(40)
	check("有人離開，老獵人就回來", crew.call(a).size() == 1 and crew.call(b).size() == 1)
	# 房主離開，乙接手
	a.n.leave()
	tick.call(60)
	check("房主離開後由乙接手", b.n.is_host() and b.n.count() == 1 and b.w.enemies.all(func(e): return not e.ghost))
	check("老獵人改由乙推進，只有一個", b.w.buddies.size() == 1 and crew.call(b).size() == 1 and b.w.players.size() == 2)
	b.n.leave()
	_quest(add, tick)
	_done()

func _done() -> void:
	print("RESULT 通過 %d 失敗 %d" % [ok, bad])
	get_tree().quit(1 if bad else 0)
