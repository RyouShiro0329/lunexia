class_name UpdatePage
extends Control
## 有新版時蓋住標題畫面的大視窗（主人 2026-12-24）：按「更新」就下載，好了自己重新開啟，再進遊戲。
## 「先進遊戲」一定要留著：沒有網路流量、下載點連不上，或更新包在這支手機上開不起來時，玩家不能被擋在門外。

signal settled                   ## 查完了，不管有沒有新版

const WAIT := 6.0                ## 開機時最多等幾秒的檢查結果，網路太慢就先放行，查到了再跳視窗

var updater := Updater.new()
var allowed := false             ## 目前的畫面能不能顯示
var ready_to_play := false       ## 查完了，或等太久不等了
var state := ""                  ## 空字串沒有更新、ready 可以下載、loading 下載中、done 等重新開啟、failed 失敗
var _version := ""
var _kind := ""
var _bytes := 0
var _skipped := ""               ## 這次開機按過「先進遊戲」的版本，不再跳出來
var _panel := PanelContainer.new()
var _box := VBoxContainer.new()
var _head := WrapLabel.new()
var _text := WrapLabel.new()
var _bar := ProgressBar.new()
var _go := Button.new()
var _later := Button.new()
var _gap := Control.new()

func _init() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP      # 後面的「開始冒險」按不到
	add_child(updater)
	var dim := ColorRect.new()
	dim.color = Color(UiTheme.BG, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	cc.add_child(_panel)
	_panel.add_child(_box)
	_head.add_theme_color_override("font_color", UiTheme.LIT)
	_bar.show_percentage = false
	_bar.max_value = 1.0
	_later.text = "先進遊戲"
	_go.add_theme_color_override("font_color", UiTheme.LIT)
	_later.flat = true
	_later.add_theme_color_override("font_color", UiTheme.DIM)
	for l in [_head, _text]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for c in [_head, _text, _bar, _go, _gap, _later]:
		_box.add_child(c)
	_go.pressed.connect(_on_go)
	_later.pressed.connect(_on_later)
	updater.checked.connect(_settle)
	updater.available.connect(_on_available)
	updater.progress.connect(_on_progress)
	updater.finished.connect(_on_finished)

## 開機時檢查一次；從背景回到標題畫面，或玩完回到標題時再查
func check() -> void:
	updater.check()
	if not ready_to_play:
		await get_tree().create_timer(WAIT).timeout
		_settle()

func layout(area: Vector2, fs: int) -> void:
	var u := fs / 12.0
	var w := minf(area.x * 0.86, fs * 34.0)
	_panel.add_theme_stylebox_override("panel", UiTheme.box(Color(UiTheme.BG, 0.96), UiTheme.LINE, int(maxf(1.0, u)), int(16 * u)))
	_box.add_theme_constant_override("separation", int(9 * u))
	_head.add_theme_font_size_override("font_size", fs * 2)
	for l in [_head, _text]:
		l.custom_minimum_size.x = w
	_bar.custom_minimum_size = Vector2(w, 8 * u)
	_bar.add_theme_stylebox_override("background", UiTheme.box(UiTheme.PANEL, UiTheme.FINE, int(maxf(1.0, u)), 0))
	_bar.add_theme_stylebox_override("fill", UiTheme.box(UiTheme.GOLD, UiTheme.GOLD, 0, 0))
	_go.custom_minimum_size = Vector2(w, fs * 4.0)
	_go.add_theme_font_size_override("font_size", fs * 3 / 2)
	for k in ["normal", "hover"]:
		_go.add_theme_stylebox_override(k, UiTheme.box(UiTheme.SEL, UiTheme.GOLD, int(maxf(1.0, u)), 0))
	_gap.custom_minimum_size.y = 4 * u      # 兩顆隔開，免得按錯
	_later.custom_minimum_size = Vector2(fs * 10, fs * 2.6)
	_later.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

func show_on_top() -> void:
	allowed = true
	move_to_front()
	if ready_to_play:
		updater.check()

func _process(_dt: float) -> void:
	visible = allowed and state != ""

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and allowed and state == "":
		updater.check()

func _settle() -> void:
	if not ready_to_play:
		ready_to_play = true
		settled.emit()

func set_state(s: String, head: String, text: String, button: String = "") -> void:
	state = s
	_head.tell(head)
	_text.tell(text)
	_go.text = button
	_go.visible = button != ""
	_bar.visible = s == "loading"
	_later.visible = s in ["ready", "failed"]
	_gap.visible = _later.visible

func _on_available(version: String, kind: String, bytes: int) -> void:
	if state in ["loading", "done"] or version == _skipped:
		return
	_version = version
	_kind = kind
	_bytes = bytes
	offer()
	if kind == "pack" and "--autoupdate" in OS.get_cmdline_user_args():
		_on_go()

func offer() -> void:
	if _kind == "pack":
		set_state("ready", "有新版本 %s" % _version, "按「更新」就會在遊戲裡下載，約 %d MB。好了會自己重新開啟，紀錄都會留著。" % ceili(_bytes / 1048576.0), "更新")
	else:
		set_state("ready", "有新版本 %s" % _version, "這次連 App 本體也要換，手機系統規定要重新安裝一次。直接蓋過去安裝，紀錄都會留著。", "下載安裝檔")

func _on_go() -> void:
	Sfx.play("ui")
	if _kind != "pack":
		OS.shell_open(Updater.APK_URL)
		return
	_bar.value = 0.0
	set_state("loading", "更新中", "準備下載")
	updater.download()

func _on_later() -> void:
	Sfx.play("ui")
	_skipped = _version
	state = ""

func _on_progress(done: int, total: int) -> void:
	_bar.value = float(done) / maxi(1, total)
	_text.tell("下載 %d%%（%.1f／%.1f MB），請不要關掉遊戲" % [100.0 * done / maxi(1, total), done / 1048576.0, total / 1048576.0])

func _on_finished(error: String) -> void:
	if error != "":
		set_state("failed", "更新沒有完成", "%s。目前的版本沒有受影響，請再試一次。" % error, "重試")
		return
	set_state("done", "更新完成", "正在重新開啟遊戲")
	if "--autoupdate" in OS.get_cmdline_user_args():      # 自動測試自己重開
		return
	await get_tree().create_timer(0.8).timeout
	updater.restart()
	await get_tree().create_timer(5.0).timeout      # 還在這裡就是這支手機不讓 App 自己重開
	_text.tell("遊戲沒有自己重新開啟的話，請把它關掉再打開一次，就會是新版。")
