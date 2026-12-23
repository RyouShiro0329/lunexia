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
	for i in 2:
		var s := Stub.new()
		var w := GameWorld.new()
		add_child(w)
		s.world = w
		var pf := PlayerProfile.new()
		pf.name = ["甲", "乙"][i]
		var p := w.add_player(pf, PlayerInput.new(), ["ryohaku", "maggie"][i])
		var n := NetRoom.new(s)
		add_child(n)
		w.net = n
		W.append({"s": s, "w": w, "p": p, "n": n})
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
	# 房主離開，乙接手
	a.n.leave()
	tick.call(60)
	check("房主離開後由乙接手", b.n.is_host() and b.n.count() == 1 and b.w.enemies.all(func(e): return not e.ghost))
	print("RESULT 通過 %d 失敗 %d" % [ok, bad])
	get_tree().quit(1 if bad else 0)
