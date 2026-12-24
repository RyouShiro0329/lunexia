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
		if r.size.y < 60.0 * minf(room.size.x, room.size.y) / 412.0:
			l.append("捲動區只剩 %d 高" % r.size.y)
		room = Rect2(maxf(r.position.x, room.position.x), room.position.y, minf(r.end.x, room.end.x) - maxf(r.position.x, room.position.x), room.size.y)
		free = true
	for k in c.get_children():
		if k is Control:
			_walk(k, room, free, l)
