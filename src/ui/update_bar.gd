class_name UpdateBar
extends PanelContainer
## 更新提示列：標題與結算畫面有新版時出現在上方，戰鬥中不顯示。下載可以一邊玩一邊跑。

var updater := Updater.new()
var allowed := false      ## 目前的畫面能不能顯示
var _state := ""          ## 空字串沒有更新、ready 可以下載、loading 下載中、done 等重新啟動
var _version := ""
var _kind := ""
var _area := Vector2.ZERO
var _text := Label.new()
var _go := Button.new()
var _later := Button.new()

func _init() -> void:
	visible = false
	add_child(updater)
	var row := HBoxContainer.new()
	add_child(row)
	_text.add_theme_color_override("font_color", UiTheme.YELLOW)
	_later.text = "稍後"
	for c in [_text, _go, _later]:
		row.add_child(c)
	_go.pressed.connect(_on_go)
	_later.pressed.connect(func(): _state = "")
	updater.available.connect(_on_available)
	updater.progress.connect(_on_progress)
	updater.finished.connect(_on_finished)
	resized.connect(_place)

func layout(area: Vector2, fs: int) -> void:
	_area = area
	for b in [_go, _later]:
		b.custom_minimum_size = Vector2(fs * 5, fs * 2.6)
	_place()

func show_on_top() -> void:
	allowed = true
	move_to_front()

func _place() -> void:
	position = Vector2((_area.x - size.x) / 2, _area.y * 0.02).round()

func _process(_dt: float) -> void:
	visible = allowed and _state != ""

func _set_bar(state: String, text: String, button: String) -> void:
	_state = state
	_text.text = text
	_go.text = button
	_go.visible = button != ""
	_later.visible = state != "loading"
	reset_size()

func _on_available(version: String, kind: String) -> void:
	_version = version
	_kind = kind
	if kind == "pack":
		_set_bar("ready", "有新版本 %s" % version, "更新")
		if "--autoupdate" in OS.get_cmdline_user_args():
			_on_go()
	else:
		_set_bar("ready", "有新版本 %s，這次要重新安裝" % version, "下載")

func _on_go() -> void:
	Sfx.play("ui")
	if _kind != "pack":
		OS.shell_open(Updater.APK_URL)
	elif _state == "done":
		updater.restart()
	else:
		_set_bar("loading", "準備下載", "")
		updater.download()

func _on_progress(done: int, total: int) -> void:
	_set_bar("loading", "下載更新 %d%%（%.1f／%.1f MB）" % [100.0 * done / total, done / 1048576.0, total / 1048576.0], "")

func _on_finished(error: String) -> void:
	if error == "":
		_set_bar("done", "%s 下載好了，重新啟動後生效" % _version, "重新啟動")
	else:
		_set_bar("ready", "更新失敗：%s" % error, "重試")
