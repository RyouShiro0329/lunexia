class_name BoardPage
extends StallPage
## 公會委託所的公告欄。委託一次接一件，做完或放棄才能換；同伴那頁決定當地的同伴要不要同行。

signal closed
signal picked(id: String)        ## 接下哪一件，空字串是放棄目前這件
signal request_buddy(on: bool)   ## 單人時要不要同伴同行

var world: GameWorld
var tab := "work"
var _now := ""

func open(p: PlayerProfile, now: String, fs: int) -> void:
	profile = p
	_now = now
	_fs = fs
	tab = "work"
	visible = true
	_build()

func _pick(id: String) -> void:
	picked.emit(id)
	_now = id
	if id == "":      # 放棄之後留在公告欄，讓玩家挑下一件
		_build()
	else:
		_close()

func _close() -> void:
	visible = false
	closed.emit()

func _build() -> void:
	_frame(tab)
	UiTheme.title_bar(head, "公告欄", "冒險者公會委託所", _fs, [_button("關閉", _close, 5.0)])
	_tabs([["work", "委託"], ["crew", "同伴"]], tab, func(t): tab = t; _build())
	if tab == "work":
		_tab_work()
	else:
		_tab_crew()

func _tab_work() -> void:
	head.add_child(UiTheme.label("狩獵要帶回驗證部位才算數" if _now == "" else "一次只能接一件", UiTheme.DIM))
	for id in Contracts.DEFS:
		var k: String = id
		if Contracts.map_of(k) != world.land.id and k != _now:      # 別的地方的委託只有正在做的才列出來
			continue
		var d: Dictionary = Contracts.DEFS[k]
		var mine := k == _now
		if profile.errands.has(k) and not mine:
			continue
		var ink := UiTheme.INK if _now == "" or mine else UiTheme.DIM
		var b := _button("放棄", func(): _pick(""), 5.0) if mine else _button("接下", func(): _pick(k), 5.0, _now == "")
		var with := "%s會一起去。" % "、".join(d.with.map(func(c): return Companions.DEFS[c].name)) if d.has("with") else ""
		_line("%s　%s　%s　%s" % [d.grade, d.name, Contracts.coin(d.pay), Contracts.parts_text(d)], 0.0, ink, "%s。%s%s" % [d.place, d.note, with], UiTheme.DIM, [b], true)

func _tab_crew() -> void:
	head.add_child(UiTheme.label("和誰一起出門", UiTheme.LIT))
	var d: Dictionary = Companions.DEFS[world.partner()]
	var on := world.buddy_of(world.partner()) != null
	_line("%s　%s" % [d.name, "同行中" if on else "留在村裡"], 0.0, UiTheme.INK, d.note, UiTheme.DIM, [_button("留在村裡" if on else "一起走", func(): request_buddy.emit(not on); _build(), 6.0)], true)
	body.add_child(UiTheme.label("有些委託會有人自己加入，寫在委託的說明裡。", UiTheme.DIM))
	body.add_child(UiTheme.label("路上用左側的指令鍵指揮：跟緊、進攻、守住這裡。", UiTheme.DIM))
