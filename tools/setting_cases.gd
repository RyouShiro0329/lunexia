extends RefCounted
## 設定頁的「減少閃光」與「複製診斷資料」。由 dev_driver.gd 的 --dev=pages 呼叫，d 是那支驅動程式，ck 是記錄通過與否的函式。

static func run(d, ck: Callable) -> void:
	# 減少閃光：打開才有那兩張小畫面，關掉要收乾淨
	Game.settings.calm = false      # 前一項測試可能把它打開後存了檔，從關著開始才量得準
	await d.get_tree().process_frame
	await d.get_tree().process_frame
	var had: int = d.main.view.get_child_count()
	d.main._open_menu()
	d.main.menu._open_tab("set")
	var hit := func(text: String) -> bool:
		var l: Array = d.main.menu.find_children("*", "Button", true, false).filter(func(b): return b.text.begins_with(text) and not b.is_queued_for_deletion())
		if not l.is_empty():
			l[0].pressed.emit()
		return not l.is_empty()
	var off: bool = d.main.view._calm == null and hit.call("減少閃光：關")
	await d.get_tree().process_frame
	await d.get_tree().process_frame
	var on: bool = d.main.view._calm != null and d.main.view.grade.get_shader_parameter("calm") > 0.0 and hit.call("減少閃光：開")
	await d.get_tree().process_frame
	await d.get_tree().process_frame
	ck.call("減少閃光：預設關著，開關都有作用", off and on and d.main.view._calm == null and d.main.view.grade.get_shader_parameter("calm") == 0.0 and d.main.view.get_child_count() == had, "關 %s、開 %s、子節點 %d → %d" % [off, on, had, d.main.view.get_child_count()])
	# 複製診斷資料
	Game.settings.pack = {}
	Game.save_all()
	Game.load_all()      # 存檔讀回來的整數會變成小數，不能因此被當成改過
	ck.call("診斷資料：沒改過的設定不會列出來", Diag._changed() == "沒有", Diag._changed())
	Game.settings.px = 400
	var say := Diag.text(d.main)
	Game.settings.px = 0
	ck.call("診斷資料有版本、裝置與改過的設定", say.contains("v" + Game.VERSION) and say.contains(OS.get_name()) and say.contains("px=400") and say.contains("引擎記下的錯誤："), say)
	ck.call("設定頁按得到複製診斷資料", hit.call("複製診斷資料") and hit.call("已複製"))
	d.main.menu.close()
	var phone := "12-26 10:00:01.100 E/godot   ( 1234): USER ERROR: 找不到招式\n12-26 10:00:01.100 E/godot   ( 1234):    at: use (res://a.gd:7)\n12-26 10:00:02.200 I/godot   ( 1234): 平常的訊息\n12-26 10:00:03.300 E/godot   ( 1234): USER ERROR: 找不到招式\n12-26 10:00:03.300 E/godot   ( 1234):    at: use (res://a.gd:7)\n12-26 10:00:04.400 E/AndroidRuntime( 1234): FATAL EXCEPTION: main"
	ck.call("診斷資料挑得出錯誤，重複的只留一次", Diag.pick(phone) == ["12-26 10:00:03.300 E/godot   ( 1234): USER ERROR: 找不到招式（2 次）", "　at: use (res://a.gd:7)", "12-26 10:00:04.400 E/AndroidRuntime( 1234): FATAL EXCEPTION: main"], Diag.pick(phone))
	ck.call("訊息裡有括號的錯誤不會混在一起", Diag.pick("ERROR: 讀 foo(1): 沒有\n   at: a (b:1)\nERROR: 寫 bar(2): 沒有\n   at: a (b:1)").size() == 4)
	var many: Array = Diag.pick("\n".join(range(80).map(func(i): return "ERROR 一直出現" if i % 2 == 0 else "ERROR 第 %d 個" % i)))
	ck.call("一直出現的錯誤不會被擠掉", many.has("ERROR 一直出現（40 次）"), many)
	ck.call("診斷資料的錯誤最多三十行", Diag.pick("\n".join(range(99).map(func(i): return "ERROR 第 %d 個" % i))).size() == Diag.LINES and Diag.pick("平常的訊息").is_empty())
