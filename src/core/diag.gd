class_name Diag
## 「複製診斷資料」：出問題時查得到原因的東西，整理成一段文字給玩家貼出來。只放進剪貼簿，不會自己傳出去；沒有帳號、房間代碼這類個人的東西。
## 正式版的引擎不會記下腳本（.gd）的執行錯誤，記得到的是引擎自己的錯誤、push_error 與閃退，所以沒記到不代表沒出錯。

const LINES := 30      ## 錯誤最多附幾行
const WIDE := 220      ## 一行最長幾個字

static func text(main) -> String:
	var g := Game.local_profile().growth
	var a: Dictionary = g.of(g.main)
	var w = main.world
	var cave: bool = main.player.ground().x > Cave.X0
	var gl := RenderingServer.get_video_adapter_name()
	var l := ["《露涅希亞》診斷資料",
		"版本：v%s，App 本體第 %d 代%s" % [Game.VERSION, Boot.SHELL, "，遊戲內更新過" if Boot.mounted else ""],
		"時間：%s，開了 %d 分鐘" % [Time.get_datetime_string_from_system(false, true), Time.get_ticks_msec() / 60000],
		"裝置：%s" % _device(),
		"顯示晶片：%s，%s" % [gl if gl != "" else "不明", RenderingServer.get_video_adapter_api_version()],
		"畫面：%s，3D 畫面 %s，%d FPS，貼圖記憶體 %d MB" % [_size(DisplayServer.window_get_size()), _size(main.view.world_vp.size), Engine.get_frames_per_second(), int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)) / 1048576],
		"位置：%s%s，%s，第 %d 格" % ["標題畫面" if main.page_kind == "title" else "廢礦坑" if cave else "森林", "" if w.quest.contract == "" else "，委託 %s 第 %d 段" % [w.quest.contract, w.quest.stage], "單人" if w.net == null else "連線", Engine.get_process_frames()],
		"主角：%d 級，%s 熟練度 %d，招式 %s，動作 %s" % [Game.local_profile().level, g.main, a.lv, "、".join((a.slots + [a.core]).filter(func(s): return s != "")), main.player.state],
		"改過的設定：%s" % _changed()]
	var e := errors()
	l.append("引擎記下的錯誤：%s" % ("沒有記到" if e.is_empty() else ""))
	return "\n".join(l + e)

## 放進剪貼簿，回傳有沒有成功
static func copy(main) -> bool:
	var js := JavaScriptBridge.get_interface("LunLog") if OS.has_feature("web") else null
	if js != null:
		return bool(js.copy(text(main)))
	DisplayServer.clipboard_set(text(main))
	return true

static func _device() -> String:
	var js := JavaScriptBridge.get_interface("LunLog") if OS.has_feature("web") else null
	if js != null:
		return "瀏覽器，%s" % js.agent()
	return "%s，%s %s，%d 核心，記憶體 %.1f GB" % [OS.get_model_name(), OS.get_name(), OS.get_version(), OS.get_processor_count(), maxf(0.0, float(OS.get_memory_info().get("physical", 0))) / 1073741824.0]

static func _size(v: Vector2i) -> String:
	return "%d×%d" % [v.x, v.y]

## 和預設不同的設定。提示看過哪些、按鍵搬到哪裡太長，只寫有沒有改。從存檔讀回來的整數會變成小數，比數值才不會誤認成改過
static func _changed() -> String:
	var l := []
	for k in Game.DEFAULTS:
		var v = Game.settings[k]
		if k != "hints" and v != Game.DEFAULTS[k]:
			l.append(k if v is Dictionary else "%s=%s" % [k, int(v) if v is float else v])
	return "沒有" if l.is_empty() else "、".join(l)

## 引擎記下來的錯誤。Android 的程式讀得到自己的系統記錄（上次閃退的也還在），瀏覽器由 tools/web/log.js 留著，電腦上讀引擎的記錄檔
static func errors() -> Array:
	if OS.has_feature("web"):
		var js := JavaScriptBridge.get_interface("LunLog")
		return pick(str(js.take())) if js != null else []
	if OS.has_feature("android"):
		var got := []
		OS.execute("logcat", ["-d", "-v", "time", "godot:W", "AndroidRuntime:E", "*:S"], got, true)
		return pick("" if got.is_empty() else str(got[0]))
	return pick(FileAccess.get_file_as_string("user://logs/godot.log") if FileAccess.file_exists("user://logs/godot.log") else "")

## 從記錄裡挑出錯誤與它發生在哪一行（at: 開頭那行）。同一個錯誤只留最後一次，後面寫幾次
static func pick(log: String) -> Array:
	var all := []      # 一筆是 [錯誤那行, 發生在哪一行]
	for s in log.split("\n", false):
		if s.contains("ERROR") or s.contains("WARNING") or s.contains("AndroidRuntime") or s.contains("Uncaught"):
			all.append([s.strip_edges().left(WIDE), ""])
		elif s.contains(" at: ") and not all.is_empty() and all[-1][1] == "":
			all[-1][1] = s.substr(s.find(" at: ")).strip_edges().left(WIDE)
	var kinds := {}
	for e in all:
		var stamp: bool = e[0].length() > 6 and e[0][2] == "-" and e[0][5] == " "      # Android 的記錄前面有時間（12-26 10:00:01.100 E/godot ( 1234): ），比對時不看
		var id: String = e[0].substr(e[0].find("): ") if stamp else 0) + e[1]
		var n: int = kinds[id][1] if kinds.has(id) else 0
		kinds.erase(id)      # 重新排到最後面：一直出現的錯誤才不會被後來的擠掉
		kinds[id] = [e, n + 1]
	var out := []
	for k in kinds.values():
		out.append(k[0][0] + ("（%d 次）" % k[1] if k[1] > 1 else ""))
		if k[0][1] != "":
			out.append("　" + k[0][1])
	return out.slice(-LINES)
