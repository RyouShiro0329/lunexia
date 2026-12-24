extends Hud
## 試招場的狀態列：多了連擊計數，拿掉負重、委託與羅盤。

func _more_lines() -> Array:
	var g := player.profile.growth
	return [] if g.free else [["熟練度 %d　剩 %d 點" % [g.lv(), g.left()], UiTheme.LIT if g.left() > 0 else UiTheme.DIM]]

func _draw_status() -> void:
	super()
	var u := fs / 12.0
	var t: Dictionary = world.tally
	if t.n > 0 and t.t < 2.6:
		var a := clampf((2.6 - t.t) * 2.0, 0.0, 1.0)
		var c := Vector2(14 * u, _end + 32 * u)      # 放左邊，傷害數字才不會飄過去疊在一起
		_ink(c, "%d 連" % t.n, UiTheme.LIT, fs * 2, false, a)
		_ink(c + Vector2(0, 17 * u), "合計 %d" % roundi(t.dmg), UiTheme.INK, 0, false, a)

func _draw_compass() -> void:
	if _boss_a <= 0.0:
		_ink(Vector2(size.x / 2, (20 if size.x > size.y else 50) * fs / 12.0), world.quest.title(), Color(UiTheme.INK, 0.85), 0, true)
