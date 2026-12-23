extends Node
## 連線規則測試：同一個程式裡開兩個世界，用假房間互通。用法：godot --headless --fixed-fps 30 res://tools/net_test.tscn

class Stub:
	class H:
		func banner(t: String, _s: float = 2.0) -> void:
			print("    橫幅：", t)
	var world
	var hud := H.new()

var ok := 0
var bad := 0

func check(name: String, v: bool, extra: String = "") -> void:
	if v:
		ok += 1
	else:
		bad += 1
	print(("  通過 " if v else "  失敗 ") + name + ("  " + extra if extra != "" else ""))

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
		var pf := PlayerProfile.new()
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
	# 位置同步
	a.p.input.move = Vector2(0, 1)
	tick.call(40)
	a.p.input.move = Vector2.ZERO
	tick.call(20)
	var pa = b.n.peers.values()[0].actor
	check("乙看到甲的位置", pa.pos.distance_to(a.p.pos) < 0.2, "誤差 %.2f 公尺" % pa.pos.distance_to(a.p.pos))
	check("造型與名字", pa.who == "ryohaku" and a.n.peers.values()[0].actor.who == "maggie" and pa.tag == "甲")
	# 敵人同步：把兩人放到野豬旁
	var ea = a.w.enemies[0]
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
	# 敵人打乙：由乙自己判斷
	b.p.inv = 0.0
	b.p.hp = 100.0
	var hurt := false
	for i in 400:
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
		if b.w.boss != null and haz > 0 and i > 300:
			break
	check("乙的頭目戰有開始", b.w.boss != null)
	check("危險區同步到乙", haz > 0, "最多同時 %d 個" % haz)
	var size := JSON.stringify(a.n._state()).length()
	check("狀態不超過 4 KiB", size < 3600, "%d 位元組" % size)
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
	# 雇用同伴：房主雇，兩邊都看得到
	a.p.pos = Village.BOARD + Vector2(1, 2)
	b.p.pos = Village.BOARD + Vector2(3, 3)
	a.p.warp()
	b.p.warp()
	tick.call(10)
	a.p.profile.coin = 100
	b.p.profile.coin = 100
	check("不是房主就不能雇人", not b.w.hire("hunter") and b.p.profile.coin == 100, b.w.hire_block("hunter"))
	check("房主雇老獵人", a.w.hire("hunter") and a.p.profile.coin == 40)
	tick.call(40)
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
	check("加了同伴狀態仍不超過 4 KiB", size < 3600, "%d 位元組" % size)
	# 真人坐滿就讓位
	var c: Dictionary = add.call(2)
	c.n.join("1234")
	c.w.reset()
	tick.call(40)
	check("三個真人加老獵人剛好四人", a.w.players.size() == 4 and crew.call(a).size() == 1 and crew.call(c).size() == 1 and c.n.count() == 3)
	check("滿了就不能再雇", a.w.hire_block("hunter") == "隊伍滿了")
	var coin: int = a.p.profile.coin
	var d: Dictionary = add.call(3)
	d.n.join("1234")
	d.w.reset()
	tick.call(60)
	check("第四個真人進來，老獵人讓位並退錢", crew.call(a).is_empty() and a.w.buddies.is_empty() and a.p.profile.coin == coin + 60)
	check("每個人看到的都是四個真人", W.all(func(x): return x.w.players.size() == 4 and x.n.count() == 4 and crew.call(x).is_empty()))
	d.n.leave()
	c.n.leave()
	tick.call(20)
	a.p.profile.coin = 100
	a.w.hire("hunter")
	tick.call(20)
	var had: int = crew.call(b).size()
	# 房主離開，乙接手
	a.n.leave()
	tick.call(60)
	check("房主離開後由乙接手", b.n.is_host() and b.n.count() == 1 and b.w.enemies.all(func(e): return not e.ghost))
	check("房主雇的人跟著他離開", had == 1 and crew.call(b).is_empty() and b.w.players.size() == 1)
	print("RESULT 通過 %d 失敗 %d" % [ok, bad])
	get_tree().quit(1 if bad else 0)
