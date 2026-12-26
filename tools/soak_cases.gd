extends RefCounted
## 長時間遊玩：同樣的一輪（村裡翻過每一頁、每一種武器配好四招、每招都放出來、進礦坑、回村重新開始）重複好幾次，
## 每輪結束停在同一個地方數一次物件、節點、記憶體。每輪都多出一些，代表用完沒收掉，玩久了會越來越卡、最後被手機關掉。
## 由 dev_driver.gd 的 --dev=soak 呼叫，d 是那支驅動程式。SOAK=輪數 可以跑更久。

const WARM := 2       ## 前幾輪不算：第一次用到的特效、聲音、模型會留著下次用，本來就會變多
const WATCH := {"節點": Performance.OBJECT_NODE_COUNT, "沒掛在畫面上的節點": Performance.OBJECT_ORPHAN_NODE_COUNT, "物件": Performance.OBJECT_COUNT, "資源": Performance.OBJECT_RESOURCE_COUNT}
const MEM_KB := 64.0      ## 每輪平均最多可以多幾 KB

static func run(d) -> void:
	var rounds := maxi(3, int(OS.get_environment("SOAK")) if OS.get_environment("SOAK") != "" else 4)
	var cast := {}      # 真的放出來的招式
	var seen := {}
	for k in WATCH:
		seen[k] = []
	seen["記憶體 KB"] = []
	for i in WARM + rounds:
		seed(20261226)      # 每一輪都一樣，多出來的才是沒收掉的
		await _round(d, cast)
		for k in WATCH:
			seen[k].append(int(Performance.get_monitor(WATCH[k])))
		seen["記憶體 KB"].append(int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1024.0))
	var n := [0, 0]
	var most: bool = cast.size() >= Arts.ORDER.size() * 3 and cast.has("同伴的箭")      # 招式沒放出來、同伴沒出手的話，下面量到的就只是站著
	n[0 if most else 1] += 1
	print("  %s 每輪放出 %d 種招式，同伴%s射箭" % ["通過" if most else "失敗", cast.size() - int(cast.has("同伴的箭")), "有" if cast.has("同伴的箭") else "沒有"])
	for k in seen:
		var l: Array = seen[k].slice(WARM)
		var per := float(l[-1] - l[0]) / (l.size() - 1)
		var up := range(1, l.size()).filter(func(i): return l[i] > l[i - 1]).size()      # 偶爾多一個不算，一直漲才算
		var ok: bool = per <= (MEM_KB if k == "記憶體 KB" else 0.0) or up <= l.size() / 2
		n[0 if ok else 1] += 1
		print("  %s %s：每輪 %+.1f　%s" % ["通過" if ok else "失敗", k, per, seen[k]])
	print("RESULT 通過 %d 失敗 %d" % n)

static func _round(d, cast: Dictionary) -> void:
	var main = d.main
	var w: GameWorld = main.world
	main._start(false)
	var p: PlayerActor = main.player
	w.quest.accept("wolf")
	w.add_buddy("hunter")      # 麥琪用短劍，老獵人射箭
	for t in ["item", "craft", "wound", "weapon", "skill", "attr", "set"]:
		main._open_menu(t)
		await _wait(d, 6)
		main.menu.visible = false
		main._close_menu()
		await _wait(d, 2)
	for f in [main._open_pack, main._open_board]:
		f.call()
		await _wait(d, 6)
		main.go_back()
		await _wait(d, 2)
	w.sandbox.nocd = true
	w.sandbox.god = true
	for id in Arts.ORDER:
		d._wear(id, null, 0)
		p.profile.growth.free = true
		p.profile.growth.plan(0)      # 配好四招
		p.profile.set_supplies({"arrow": 60, "tonic": 3})
		var foes := w.enemies.filter(func(e): return e.alive() and (e.pos.x > Cave.X0) == (id in ["staff", "relic"]))      # 法杖和魔導具在礦坑裡打
		p.pos = foes[0].pos + Vector2(0, -7.0) if not foes.is_empty() else Vector2(Forest.path_x(16.0), 12.0)
		p.warp()
		main._set_zone(p.pos.x > Cave.X0)
		for b in w.buddies:
			b.follow_warp(p.pos, p.yaw)
			b.order = "attack"
		for i in 5:
			main.input.held = i if i < 4 else -1      # 按住再放開，跟手指按技能鍵一樣；第五下是普通攻擊
			main.input.attack = i == 4
			if i < 4:
				main.input.art = i
			for k in 44:
				if k == 12:
					main.input.held = -1
					main.input.attack = false
				await _wait(d, 1)
				if p.art != "":
					cast[p.art] = true
				if not w.projectiles._l.is_empty():
					cast["同伴的箭"] = true
	p.profile.growth.free = false
	w.sandbox.nocd = false
	w.sandbox.god = false
	main._start(false)
	await _wait(d, 240)      # 飛在空中的、慢慢淡掉的都要有時間收完
	Game.reset_progress()
	main._start(false)
	await _wait(d, 30)

static func _wait(d, frames: int) -> void:
	for i in frames:
		await d.get_tree().process_frame
