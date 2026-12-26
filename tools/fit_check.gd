class_name FitCheck
## 介面檢查：把一頁裡看得到的按鈕與文字走過一遍，列出超出畫面、或字被切掉的。正式版與試玩版的自動測試共用

## 要看的手機尺寸：直拿、橫拿、摺疊機與平板
## 1020 寬與 850 高是字級剛好往上跳一級、最擠的情形
const SIZES := [[1080, 2400], [1206, 2622], [1260, 2800], [1290, 2796], [1190, 2532], [720, 1600], [1440, 3120], [1020, 2200], [1840, 2208],
	[2400, 1080], [2622, 1206], [1600, 720], [2532, 1190], [915, 412], [2400, 850], [2208, 1840], [2560, 1600]]

static func bad(root: Control, area: Vector2) -> Array:
	var l: Array = []
	_walk(root, Rect2(Vector2.ZERO, area), false, l)
	return l

## 做了 act 之後，每一塊能捲的都要停在原來的地方：接下來每一格畫出來的位置都看，一格都不准閃。回傳捲走的。
## 內容變短、捲不到那麼下面的不算；only 是只看名字開頭是這個的
static func steady(root: Node, act: Callable, only: String = "") -> Array:
	var spots := func() -> Dictionary:
		var d := {}
		for c in root.find_children("*", "ScrollContainer", true, false):
			if c is HoldScroll and c.key.begins_with(only) and c.is_visible_in_tree():
				var bar: VScrollBar = c.get_v_scroll_bar()
				d[c.key] = [c.scroll_vertical, maxi(0, int(bar.max_value - bar.page))]
		return d
	var was: Dictionary = spots.call()
	var no: Array = []
	var see := func() -> void:      # 每一格開頭看到的，就是上一格畫出來的
		var now: Dictionary = spots.call()
		for k in now:
			if was.has(k) and absi(now[k][0] - mini(was[k][0], now[k][1])) > 1:
				no.append("%s %d → %d" % [k, was[k][0], now[k][0]])
	var tree := root.get_tree()
	act.call()
	tree.process_frame.connect(see)
	for i in 5:
		await tree.process_frame
	tree.process_frame.disconnect(see)
	return no

## 每一塊能捲的都真的用手指拖拖看：從按鈕、格子、文字、空白處開始都要拖得動，而且拖完不能變成按到按鈕；
## 手指按下去抖一下的不算拖，按鈕要照樣按得到。回傳哪一塊從哪裡拖不動
static func drags(root: Control) -> Array:
	var no: Array = []
	var was := Input.emulate_touch_from_mouse
	Input.emulate_touch_from_mouse = true      # 沒有觸控螢幕的機器上，捲動框才肯理手指
	for c in root.find_children("*", "ScrollContainer", true, false):
		if not c.is_visible_in_tree():
			continue
		var bar: VScrollBar = c.get_v_scroll_bar()
		var most := int(bar.max_value - bar.page)
		var fs: float = c.get_theme_font_size("font_size", "Label")
		if most < 3:
			continue
		var hits := [0]
		var count := func(): hits[0] += 1
		var l: Array = c.find_children("*", "BaseButton", true, false).filter(func(b): return b.is_visible_in_tree())
		var calls := {}      # 拖的時候先把按鈕原本要做的事拿掉，只數按到幾次
		for b in l:
			calls[b] = b.pressed.get_connections().map(func(o): return o.callable)
			for f in calls[b]:
				b.pressed.disconnect(f)
			b.pressed.connect(count)
		var far := mini(most, int(fs * 4))
		var key: String = c.key if c is HoldScroll and c.key != "" else str(c.name)
		var dead: Array = []
		var tried := 0
		var y := fs * 0.7
		while y < c.size.y - fs * 0.5:
			for k in [0.04, 0.2, 0.36, 0.5, 0.64, 0.8, 0.93]:
				c.scroll_vertical = 0
				var at := Vector2(c.size.x * k, y)
				var xf: Transform2D = c.get_global_transform_with_canvas()
				_finger(root, xf * at, func(i): return xf * (at - Vector2(0, float(far + 40) * i / 8.0)))
				tried += 1
				if c.scroll_vertical < far * 0.6:
					var over: Array = _top_at(c, c.get_global_transform() * at)
					dead.append(over[0] if not over.is_empty() else "空白")
			y += fs * 1.6
		c.scroll_vertical = 0
		if not dead.is_empty():
			var kinds := {}
			for d in dead:
				kinds[d] = kinds.get(d, 0) + 1
			no.append("%s 拖不動（%d／%d 個位置）：%s" % [key, dead.size(), tried, kinds])
		if hits[0] > 0:
			no.append("%s 拖的時候按到按鈕 %d 次" % [key, hits[0]])
		hits[0] = 0
		var see: Array = l.filter(func(b): return not b.disabled and c.get_global_rect().encloses(b.get_global_rect()))
		for b in see.slice(0, 3):      # 按下去手指抖了一點點
			var xf: Transform2D = b.get_global_transform_with_canvas()
			_finger(root, xf * (b.size / 2.0), func(i): return xf * (b.size / 2.0 + Vector2(0, fs * 0.25 * i / 8.0)))
		if hits[0] < mini(3, see.size()):
			no.append("%s 手指抖一下就按不到按鈕（%d／%d）" % [key, hits[0], mini(3, see.size())])
		for b in c.find_children("*", "Slider", true, false):      # 滑桿：往旁邊拖調數字、頁面不動；往上下拖捲頁、數字不動
			c.scroll_vertical = 0
			if not c.get_global_rect().encloses(b.get_global_rect()):
				continue
			var xf: Transform2D = b.get_global_transform_with_canvas()
			var v: float = b.value
			var mid: Vector2 = b.size / 2.0
			_finger(root, xf * mid, func(i): return xf * (mid - Vector2(0, float(far + 40) * i / 8.0)))
			if b.value != v:
				no.append("%s 往上拖的時候動到滑桿（%s → %s）" % [key, v, b.value])
			c.scroll_vertical = 0
			_finger(root, xf * mid, func(i): return xf * (mid + Vector2(b.size.x * 0.4 * (1 if v < 50 else -1) * i / 8.0, 0)))
			if b.value == v or c.scroll_vertical != 0:
				no.append("%s 滑桿往旁邊拖沒有反應" % key)
			b.value = v
		c.scroll_vertical = 0
		for b in l:
			b.pressed.disconnect(count)
			for f in calls[b]:
				b.pressed.connect(f)
	Input.emulate_touch_from_mouse = was
	return no

## 無畫面時引擎沒有「手指進到按鈕上面」這件事，按鈕會不理點擊，所以送點擊之前先告訴每一顆
static func hover(root: Control) -> void:
	for b in root.find_children("*", "BaseButton", true, false):
		b.notification(Control.NOTIFICATION_MOUSE_ENTER)

## 一根手指：按下、分八步移動、放開。to 是第幾步到哪裡（螢幕座標）
static func _finger(root: Control, from: Vector2, to: Callable) -> void:
	var vp := root.get_viewport()
	var send := func(down: bool, at: Vector2) -> void:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		ev.pressed = down
		ev.position = at
		ev.global_position = at
		vp.push_input(ev)
	hover(root)
	send.call(true, from)
	var last := from
	for i in range(1, 9):
		var ev := InputEventMouseMotion.new()
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT
		ev.position = to.call(i)
		ev.global_position = ev.position
		ev.relative = ev.position - last
		last = ev.position
		vp.push_input(ev)
	send.call(false, last)

## 那一點最上面的東西叫什麼（給測試看的）
static func _top_at(c: Control, at: Vector2) -> Array:
	var l: Array = c.find_children("*", "Control", true, false).filter(func(k): return k.is_visible_in_tree() and k.mouse_filter == Control.MOUSE_FILTER_STOP and k.get_global_rect().has_point(at))
	return [l[-1].get_class()] if not l.is_empty() else []

## 戰鬥畫面上的字：把最長的提示、台詞、公告、地名和頭目血條一起放上去，不能超出畫面、互相蓋住、壓到按鍵
static func words(main) -> Array:
	var hud: Hud = main.hud
	var l: Array = []
	var u: float = main._fs / 12.0
	var long := func(a: String, b: String) -> bool: return a.length() > b.length()
	var tips := Coach.TIPS.values().map(func(t): return t[0])
	var says := []
	for c in Companions.DEFS.values():
		for t in c.say.values():
			says.append([c.name, t])
	tips.sort_custom(long)
	says.sort_custom(func(a, b): return a[1].length() > b[1].length())
	var had := [hud.hint, hud._boss, hud.player.buffs]
	hud.hint = tips[0]
	hud._say = says[0]
	hud.player.buffs = {"hard": 5.0, "read": 5.0}
	for boss in main.world.enemies.filter(func(e): return e.boss).slice(0, 1) + [null]:
		for title in ["", "針葉林獵場"]:
			hud._boss = boss
			hud._boss_a = 1.0 if boss != null else 0.0
			hud._title = title
			hud._title_t = 1.0 if title != "" else 0.0
			hud._banner = "雙手劍熟練度 120　可用技能點 100"
			hud._banner_t = 1.0
			hud._say_t = 1.0
			hud._low = main.touch.gap >= hud.fs * 9
			UiPaint.seen = []
			hud._pen.begin()
			hud._draw_status()
			hud._draw_compass()
			hud._draw_boss()
			hud._draw_words()
			var seen: Array = UiPaint.seen.filter(func(t): return not t[1].ends_with(" 公尺") and not t[1] in ["北", "西", "南", "東"])
			UiPaint.seen = null
			if boss != null:
				var w := minf(main._area.x * 0.42, 420 * u)
				seen.append([Rect2(main._area.x / 2 - w / 2, 49 * u, w, 10 * u), "頭目血條"])
			for i in seen.size():
				var r: Rect2 = seen[i][0]
				var say: String = seen[i][1].left(12)
				if not Rect2(Vector2.ZERO, main._area).encloses(r):
					l.append("「%s」超出畫面" % say)
				for b in main.ui.find_children("*", "BaseButton", true, false):
					if b != main.get("map_btn") and (b == main.act_btn or b.is_visible_in_tree()) and r.intersects(b.get_global_rect()):
						l.append("「%s」和按鈕「%s」重疊" % [say, b.text if b is Button else "背包"])
				for j in i:
					if r.intersects(seen[j][0]):
						l.append("「%s」和「%s」重疊" % [say, seen[j][1].left(12)])
				for k in main.touch._btn:
					var b: Dictionary = main.touch._btn[k]
					if k != "use" and b.c.distance_to(b.c.clamp(r.position, r.end)) < b.r:
						l.append("「%s」壓到按鍵 %s" % [say, k])
	hud.hint = had[0]
	hud._boss = had[1]
	hud.player.buffs = had[2]
	hud._boss_a = 0.0
	hud._title_t = 0.0
	hud._banner_t = 0.0
	hud._say_t = 0.0
	var once: Array = []
	for t in l:
		if not t in once:
			once.append(t)
	return once

## 連續命中：兩個站在一起的敵人輪流挨打、夾著異常狀態，傷害數字任何時候都不能疊成一團，也不能堆得太高
static func floats(main) -> Array:
	var hud: Hud = main.hud
	var at: Vector3 = main.player.ground() + Vector3(0, 1.4, 0) + Vector3(main.player.dir.x, 0, main.player.dir.y) * 2.5
	var deep := 0.0
	var tall := 0.0
	var pair := ""
	hud._floats.clear()
	for i in 75:
		if i % 4 == 0:
			hud.add_float(at, "破綻 %d" % (1000 + i), "y")
		if i % 6 == 0:
			hud.add_float(at + Vector3(0.7, 0, 0), str(2000 + i), "")
		if i % 15 == 0:
			hud.add_float(at + Vector3(0, 0.7, 0), "流血", "r")
			hud.add_float(at + Vector3(0, 0.7, 0), "暈眩", "y")
		UiPaint.seen = []
		hud.step(1.0 / 30.0)
		var seen: Array = UiPaint.seen.filter(func(t): return t[1].begins_with("破綻") or t[1] in ["流血", "暈眩"] or t[1].begins_with("20") and t[1].length() == 4)
		UiPaint.seen = null
		for a in seen.size():
			for b in a:
				var o: Rect2 = seen[a][0].intersection(seen[b][0])
				if minf(o.size.x, o.size.y) > deep:
					deep = minf(o.size.x, o.size.y)
					pair = "「%s」和「%s」" % [seen[a][1], seen[b][1]]
		for f in hud._floats:
			tall = maxf(tall, f.o)
	hud._floats.clear()
	var l: Array = []
	if deep > hud.fs * 0.2:
		l.append("%s疊在一起 %.1f 字" % [pair, deep / hud.fs])
	if tall > hud.fs * 14:
		l.append("傷害數字被頂高了 %.1f 字" % (tall / hud.fs))
	return l

## 按鍵下面的字：招式名最長四個字，不能壓到別的鍵、別的字，也不能超出畫面
static func labels(main) -> Array:
	var t: TouchControls = main.touch
	var fs: float = main._fs
	var say := {"off": "槍尾掃", "order": "進攻", "item": "蜜鹽角 6", "eye": "魔眼", "use": "剝取", "attack": "60 支"}
	var l: Array = []
	var r := {}
	for k in t._btn:
		if k in ["s1", "s2", "s3", "s4", "core"] or say.has(k):
			var w := UiPaint.width(say.get(k, "盾牆反擊"), main._fs)
			var b: Dictionary = t._btn[k]
			r[k] = Rect2(b.c.x - w / 2, b.c.y + b.r + fs * 0.1, w, fs)
	for k in r:
		if not Rect2(Vector2.ZERO, main._area).encloses(r[k]):
			l.append("鍵 %s 的字超出畫面" % k)
		if t._stick_r * 0.95 > t._stick_c.distance_to(t._stick_c.clamp(r[k].position, r[k].end)):
			l.append("鍵 %s 的字壓到搖桿" % k)
		for j in t._btn:
			var b: Dictionary = t._btn[j]
			var deep: float = b.r - b.c.distance_to(b.c.clamp(r[k].position, r[k].end))
			if j != k and deep > fs * 0.3:
				l.append("鍵 %s 的字壓到鍵 %s，%.1f 字" % [k, j, deep / fs])
			if r.has(j) and j < k and r[k].intersects(r[j].grow(-fs * 0.1)):
				l.append("鍵 %s 和 %s 的字重疊" % [k, j])
	return l

## room 是現在可以用的範圍；free 是在可以上下捲動的東西裡面，高度不用管
static func _walk(c: Control, room: Rect2, free: bool, l: Array) -> void:
	if not c.visible or c.is_queued_for_deletion():
		return
	var r := c.get_global_rect()
	if c is Button or c is Label:
		var say: String = c.text.replace("\n", "／").left(16)
		if r.position.x < room.position.x - 1.0 or r.end.x > room.end.x + 1.0:
			l.append("「%s」左右超出 %d" % [say, maxf(room.position.x - r.position.x, r.end.x - room.end.x)])
		elif not free and (r.position.y < room.position.y - 1.0 or r.end.y > room.end.y + 1.0):
			l.append("「%s」上下超出 %d" % [say, maxf(room.position.y - r.position.y, r.end.y - room.end.y)])
		elif c is Button or not c is WrapLabel:
			var f := c.get_theme_font("font")
			var fs := c.get_theme_font_size("font_size")
			var w := 0.0
			for line in c.text.split("\n"):
				w = maxf(w, f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
			if c is Button:
				w += c.get_theme_stylebox("normal").get_minimum_size().x + (fs if c.icon != null else 0)
			if w > r.size.x + 1.0 and c.autowrap_mode == TextServer.AUTOWRAP_OFF:
				l.append("「%s」字被切掉 %d" % [say, w - r.size.x])
	if c is ScrollContainer:
		if not free and (r.position.y < room.position.y - 1.0 or r.end.y > room.end.y + 1.0):
			l.append("捲動區上下超出 %d" % maxf(room.position.y - r.position.y, r.end.y - room.end.y))
		var inside: float = c.get_children().filter(func(k): return k is Control and k.visible).reduce(func(m, k): return maxf(m, k.size.y), 0.0)
		if inside > r.size.y + 1.0 and r.size.y < 60.0 * minf(room.size.x, room.size.y) / 412.0:
			l.append("捲動區只剩 %d 高" % r.size.y)
		room = Rect2(maxf(r.position.x, room.position.x), room.position.y, minf(r.end.x, room.end.x) - maxf(r.position.x, room.position.x), room.size.y)
		free = true
	for k in c.get_children():
		if k is Control:
			_walk(k, room, free, l)
