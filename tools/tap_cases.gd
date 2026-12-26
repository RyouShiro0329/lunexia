extends RefCounted
## 雙手觸控：真的送出好幾根手指的觸控事件，左手推著搖桿時，右手每顆鍵都要按得到，放開一邊不能影響另一邊。
## 平常的點擊測試一次只有一根手指，手機上「推著搖桿就按不到」「切出去再回來一直走」這種問題測不到。
## 由 dev_driver.gd 的 --dev=tap 呼叫，d 是那支驅動程式。

const SIZES := [[2340, 1080], [844, 390], [1080, 2340]]

static func run(d) -> void:
	var n := [0, 0]
	for s in SIZES:
		var where := "%d×%d" % s
		var ck := func(name: String, ok: bool, extra = "") -> void:
			n[0 if ok else 1] += 1
			if not ok or s == SIZES[0]:
				print("  %s %s %s　%s" % ["通過" if ok else "失敗", where, name, extra])
		await _one(d, Vector2i(s[0], s[1]), ck)
	print("RESULT 通過 %d 失敗 %d" % n)

static func _one(d, size: Vector2i, ck: Callable) -> void:
	var main = d.main
	var t: TouchControls = main.touch
	var inp: PlayerInput = main.input
	Game.settings.landscape = false
	Game.settings.layout = {}      # 用預設的按鍵位置，不管前面的測試留下什麼
	d.get_tree().root.size = size
	await _rest(d, 2)
	main._layout()
	main._start(false)
	main.world.remove_buddies()
	var p: PlayerActor = main.player
	d._solo()
	p.pos = Vector2(Forest.path_x(-9.0), -9.0)
	p.warp()
	main._set_zone(false)
	p.profile.growth.free = true
	p.profile.growth.plan(0)
	await _rest(d, 20)
	var left := t.get_global_transform() * t._stick_c
	var push := Vector2(0, -t._stick_r * 1.4)      # 推過頭，手指已經在圓圈外面
	var walks := func() -> bool: return inp.move.length() > 0.9 and t._touch.get(0, "") == "stick"
	# 左手推搖桿會走
	var from := p.pos
	_touch(0, left, true)
	await _rest(d)
	_drag(0, left + push, push)
	await _rest(d, 20)
	ck.call("左手推搖桿會走", p.pos.distance_to(from) > 0.5 and walks.call(), "走了 %.1f 公尺" % p.pos.distance_to(from))
	# 左手推著，右手每一顆看得到的鍵都按得到；放開之後左手照樣在走
	var miss := []
	for k in t._btn:
		if not t._shown(k) or k == "order":
			continue
		var at: Vector2 = t.get_global_transform() * Vector2(t._btn[k].c)
		_touch(1, at, true)
		await _rest(d)
		if t._touch.get(1, "") != k or not walks.call():
			miss.append(k)
		_touch(1, at, false)
		await _rest(d)
		if t._touch.has(1) or not walks.call():
			miss.append(k + "（放開後）")
	ck.call("左手推著搖桿，右手每顆鍵都按得到", miss.is_empty(), miss)
	# 按住招式、第三根手指格擋：各管各的
	var s1: Vector2 = t.get_global_transform() * Vector2(t._btn.s1.c)
	var block: Vector2 = t.get_global_transform() * Vector2(t._btn.block.c)
	_touch(1, s1, true)
	_touch(2, block, true)
	await _rest(d)
	ck.call("三根手指：走路、按住招式、格擋", walks.call() and inp.held == 0 and inp.block)
	_touch(0, left + push, false)
	await _rest(d)
	ck.call("放開搖桿，招式和格擋還按著", inp.move == Vector2.ZERO and inp.held == 0 and inp.block)
	_touch(1, s1, false)
	await _rest(d)
	ck.call("放開招式，格擋還按著", inp.held == -1 and inp.block)
	_touch(2, block, false)
	await _rest(d)
	ck.call("全部放開就都沒按", not inp.block and t._touch.is_empty())
	# 左手推著，右手在空白處拖：鏡頭轉，腳步不停
	_touch(0, left, true)
	_drag(0, left + push, push)
	var free := Vector2(size) * Vector2(0.55, 0.42)
	_touch(1, free, true)
	await _rest(d)
	var yaw: float = main.cam.yaw
	for i in 6:
		_drag(1, free + Vector2(12.0 * (i + 1), 0), Vector2(12, 0))
		await _rest(d)
	ck.call("左手推著搖桿，右手轉得動鏡頭", absf(angle_difference(main.cam.yaw, yaw)) > 0.05 and walks.call(), "轉了 %.2f" % absf(angle_difference(main.cam.yaw, yaw)))
	_touch(1, free, false)
	# 左手推著，右手點一般按鈕（背包、傷勢、補給處）。引擎只把第一根手指變成滑鼠，這些按鈕本來會點不到
	var mid := func(b: BaseButton) -> Vector2: return b.get_global_transform_with_canvas() * (b.size / 2.0)
	var hits := [0]      # 按鈕被按了幾次：要剛好一次
	var count := func() -> void: hits[0] += 1
	for b in t.taps:
		b.pressed.connect(count)
	var bag: Vector2 = mid.call(main.bag_btn)
	_touch(1, bag, true)
	await _rest(d)
	_touch(1, free, false)
	await _rest(d, 4)
	ck.call("右手從背包鍵滑開才放手，不算點", not main.menu.visible and walks.call())
	_touch(1, bag, true)
	await _rest(d)
	_touch(1, bag, false, true)
	await _rest(d, 4)
	ck.call("右手那一下被系統取消，不算點", hits[0] == 0 and not main.menu.visible and walks.call())
	_touch(1, bag, true)
	await _rest(d)
	_touch(1, bag, false)
	await _rest(d, 4)
	ck.call("左手推著搖桿，右手點得開背包", main.menu.visible and hits[0] == 1, "按了 %d 次" % hits[0])
	if main.menu.visible:
		ck.call("開了背包就停下來", inp.move == Vector2.ZERO and not inp.attack and inp.held == -1)
		var tab: Array = main.menu.find_children("*", "Button", true, false).filter(func(b): return b.text == "設定" and b.is_visible_in_tree())
		if not tab.is_empty():      # 左手還沒放開，右手接著點選單
			_touch(1, mid.call(tab[0]), true)
			await _rest(d)
			_touch(1, mid.call(tab[0]), false)
			await _rest(d, 4)
		ck.call("左手還按著，右手點得動選單", main.menu.tab == "set", main.menu.tab)
		hits[0] = 0
		_touch(1, Vector2(size) * Vector2(0.5, 0.98), true)
		_touch(2, bag, true)
		await _rest(d)
		_touch(2, bag, false)
		_touch(1, Vector2(size) * Vector2(0.5, 0.98), false)
		await _rest(d, 2)
		ck.call("選單開著，不會點穿到底下的背包鍵", hits[0] == 0 and main.menu.visible, "按了 %d 次" % hits[0])
		main.go_back()
		await _rest(d, 4)
		ck.call("關掉背包，沒有自己走起來", inp.move == Vector2.ZERO)
	_touch(0, left + push, false)
	await _rest(d)
	# 先按下的不一定是 0 號手指
	for ids in [[1, 0], [2, 1]]:
		hits[0] = 0
		_touch(ids[0], left, true)
		await _rest(d)
		_touch(ids[1], bag, true)
		await _rest(d)
		_touch(ids[1], bag, false)
		await _rest(d, 4)
		ck.call("左手是 %d 號、右手是 %d 號手指，背包剛好開一次" % ids, main.menu.visible and hits[0] == 1, "按了 %d 次" % hits[0])
		if main.menu.visible:
			main.go_back()
		_touch(ids[0], left, false)
		await _rest(d, 4)
	for q in [["傷勢", main.wound_btn, func(): return main.menu.visible, p.pos], ["羅盤開地圖", main.map_btn, func(): return main.menu.visible and main.menu.tab == "map", p.pos], ["補給處", main.act_btn, func(): return main.pack_page.visible, Village.COUNTER]]:
		p.pos = q[3]
		p.warp()
		for both in [false, true]:      # 只有一根手指、左手推著搖桿，兩種都要點得開
			p.wounds.all()["bleed"] = [1, false, 0.0, 700.0]
			await _rest(d, 6)
			if both:
				_touch(0, left, true)
			var id := 1 if both else 0
			var seen: bool = q[1].is_visible_in_tree()
			hits[0] = 0
			_touch(id, mid.call(q[1]), true)
			await _rest(d)
			_touch(id, mid.call(q[1]), false)
			await _rest(d, 4)
			ck.call("%s點得開%s" % ["左手推著搖桿，右手" if both else "一根手指", q[0]], seen and q[2].call() and hits[0] == 1, "按了 %d 次" % hits[0] if seen else "按鈕沒有出現")
			for i in 3:      # 傷勢頁要一層一層退
				if main.menu.visible or main.pack_page.visible:
					main.go_back()
					await _rest(d, 2)
			if both:
				_touch(0, left, false)
			await _rest(d, 4)
	p.wounds.cure()
	p.pos = Vector2(Forest.path_x(-9.0), -9.0)
	p.warp()
	await _rest(d, 2)
	# 推著搖桿時切到別的 App（來電、拉下通知）：系統不一定會送「放開」，回來不能一直走
	_touch(0, left, true)
	_drag(0, left + push, push)
	_touch(1, s1, true)
	await _rest(d)
	var went: bool = walks.call() and inp.held == 0
	d.get_tree().root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	d.get_tree().root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await _rest(d, 2)
	d.get_tree().root.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	d.get_tree().root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await _rest(d, 2)
	ck.call("推著搖桿切出去再回來，沒有一直走", went and inp.move == Vector2.ZERO and inp.held == -1)
	t.release_all()
	for b in t.taps:
		b.pressed.disconnect(count)
	p.profile.growth.free = false

static func _rest(d, frames: int = 1) -> void:
	for i in frames:
		await d.get_tree().process_frame

static func _touch(id: int, at: Vector2, down: bool, cancel := false) -> void:
	var ev := InputEventScreenTouch.new()
	ev.canceled = cancel
	ev.index = id
	ev.position = at
	ev.pressed = down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

static func _drag(id: int, at: Vector2, rel: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = id
	ev.position = at
	ev.relative = rel
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
