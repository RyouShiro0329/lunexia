extends Hud
## 試作（可丟棄）：試招場的狀態列。多了增益、連段計數，拿掉羅盤上的委託。

const Look := preload("res://src/trial/look.gd")
const Arts := preload("res://src/trial/arts.gd")
const BUFF := {"hard": "強體", "flow": "借勢：拔刀斬免蓄勢", "read": "看穿：反擊斬可用", "quick": "速裝", "edge": "附刃"}

func _bar(r: Rect2, k: float, lag: float, col: Color, a: float = 1.0, _tips: bool = true) -> void:
	var u := fs / 12.0
	_pen.rect(r.grow(1.0 * u), Color(Look.LINE, 0.75 * a))
	_pen.rect(r, Color(0.05, 0.045, 0.04, 0.9 * a))
	_pen.rect(Rect2(r.position, Vector2(r.size.x * clampf(lag, 0, 1), r.size.y)), Color(CREAM, 0.75 * a))
	_pen.rect(Rect2(r.position, Vector2(r.size.x * clampf(k, 0, 1), r.size.y)), Color(col, a))

func _draw_status() -> void:
	var u := fs / 12.0
	var x := 14 * u
	var y := 14 * u
	var w := minf(160 * u, size.x * 0.24)
	var red := Color("b5473a")
	_bar(Rect2(x, y, w, 7 * u), player.hp / player.profile.max_hp(), _hp_lag / player.profile.max_hp(), red)
	_bar(Rect2(x, y + 14 * u, w * 0.7, 3.5 * u), player.mp / 100.0, 0.0, Color("6ba3c4"))
	var d: Dictionary = Arts.WEAPONS[player.book.main]
	var line: String = "%s＋%s" % [d.name, Arts.OFFS[player.book.off].name] if player.book.off != "" else d.name
	_ink(Vector2(x, y + 36 * u), line, Look.INK)
	_ink(Vector2(x, y + 51 * u), d.school + ("　未裝填" if player.wdef().type in ["gun", "crossbow"] and not player.is_loaded() else ""), Look.DIM)
	var yy := y + 68 * u
	for k in player.buffs:
		var n: float = player.buffs[k]
		_ink(Vector2(x, yy), BUFF[k] + ("　剩 %d 發" % n if k == "quick" else "　%.0f 秒" % ceilf(n)), Look.LIT)
		yy += 15 * u
	var t: Dictionary = world.tally
	if t.n > 0 and t.t < 2.6:
		var a := clampf((2.6 - t.t) * 2.0, 0.0, 1.0)
		var c := Vector2(size.x * 0.70, size.y * 0.30)
		_ink(c, "%d 連" % t.n, Look.LIT, fs * 2, true, a)
		_ink(c + Vector2(0, 18 * u), "合計 %d" % roundi(t.dmg), Look.INK, 0, true, a)
	_ink(Vector2(x, size.y - 5 * u), "試作版　%s" % (fps_text if Game.settings.get("fps", true) else ""), Color(Look.DIM, 0.85))

func _draw_compass() -> void:
	if _boss_a <= 0.0:
		_ink(Vector2(size.x / 2, 20 * fs / 12.0), world.quest.title(), Color(Look.INK, 0.85), 0, true)

func _draw_boss() -> void:
	if _boss_a <= 0.0 or _boss == null:
		return
	var u := fs / 12.0
	var W := minf(size.x * 0.40, 400 * u)
	_ink(Vector2(size.x / 2, 20 * u), _boss.name, Look.INK, 0, true, _boss_a)
	_bar(Rect2(size.x / 2 - W / 2, 27 * u, W, 6 * u), _boss.hp / _boss.max_hp, _lag.get(_boss.id, 0.0) / _boss.max_hp, Color("b5473a"), _boss_a)
	var pk: float = clampf(_boss.poise / 260.0, 0, 1)
	_pen.rect(Rect2(size.x / 2 - W / 2 * pk, 36 * u, W * pk, 1.5 * u), Color(Look.LIT, _boss_a))
