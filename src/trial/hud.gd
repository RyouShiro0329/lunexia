extends Hud
## 試招場的狀態列：多了連擊計數，拿掉負重、委託與羅盤。

func _more_lines() -> Array:
	var pf := player.profile
	var g := pf.growth
	var l := [["%s　負重 %d／%d%s" % [Wear.name_of(pf.wear), pf.weight(), Items.CAP, pf.load_say()], UiTheme.BODY]]
	return l if g.free else l + [["熟練度 %d　剩 %d 點" % [g.lv(), g.left()], UiTheme.LIT if g.left() > 0 else UiTheme.DIM]]

func _draw_status() -> void:
	super()
	var u := fs / 12.0
	var t: Dictionary = world.tally
	if t.n > 0 and t.t < 2.6:
		var a := clampf((2.6 - t.t) * 2.0, 0.0, 1.0)
		var c := Vector2(14 * u, _end + 32 * u)      # 放左邊，傷害數字才不會飄過去疊在一起
		_ink(c, "%d 連" % t.n, UiTheme.LIT, fs * 2, false, a)
		_ink(c + Vector2(0, 17 * u), "合計 %d" % roundi(t.dmg), UiTheme.INK, 0, false, a)

## 每隻敵人頭上寫現在朝著你的這一面怕什麼。正式版沒有，要自己看出來
func _draw_floats() -> void:
	if world.sandbox.tips and world.sandbox.match:
		for e in world.enemies:
			var d: float = e.pos.distance_to(player.pos)
			var layer: String = e.flesh((player.pos - e.pos).normalized().dot(e.facing())) if e.alive() and not "how" in e and e.state != "sleep" and d < 20.0 else ""
			var pr: Array = view.project(e.at() + Vector3(0, e.height + 0.35, 0)) if layer != "" else [Vector2.ZERO, false]
			if pr[1]:
				var s: String = "%s・怕%s" % [Matchup.BODY[layer], Matchup.WAY[Matchup.WEAK[layer]]]
				_ink(pr[0] - Vector2(UiPaint.width(s, fs) + fs * 2.6, 0), s, UiTheme.LIT)      # 放在血條左邊，不跟傷害數字疊在一起
		for e in world.enemies:
			if "how" in e and e.pos.distance_to(player.pos) < 20.0:      # 會打人的靶子：寫牠打你算哪一種
				var pr: Array = view.project(e.at() + Vector3(0, e.height + 0.75, 0))
				if pr[1]:
					var s := "用%s的打你" % Matchup.WAY[e.how]
					_ink(pr[0] - Vector2(UiPaint.width(s, fs) / 2, 0), s, UiTheme.INK)
	super()

func _draw_compass() -> void:
	if _boss_a <= 0.0:
		_plaque(Vector2(size.x / 2, (20 if size.x > size.y else 50) * fs / 12.0), world.quest.title(), UiTheme.INK)
