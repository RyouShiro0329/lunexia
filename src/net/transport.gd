class_name NetTransport
## 連線的管道。網頁版走 LunNet（claude.ai 的房間功能），測試時用同一個程式裡的假房間。

static var _hub := {}            ## 測試用：代碼 -> {名稱: 最新狀態}
var _js = null
var _code := ""
var _me := ""
var _last := {}
static var fake := false
var skew := 0.0                  ## 測試用：這支手機的時鐘差多少毫秒

func _init() -> void:
	if OS.has_feature("web"):
		_js = JavaScriptBridge.get_interface("LunNet")

func open(code: String) -> void:
	_code = code
	if _js != null:
		_js.open(code)
	elif fake:
		if not _hub.has(code):
			_hub[code] = {}
		_me = "p%d" % (_hub[code].size() + 1)
		_hub[code][_me] = ""

func close() -> void:
	if _js != null:
		_js.close()
	elif _hub.has(_code):
		_hub[_code].erase(_me)
	_last.clear()
	_code = ""

## 這個版本能不能連線：目前只有 claude.ai 上的網頁有房間功能，Android 版與公開網站沒有
func usable() -> bool:
	return fake or (_js != null and bool(_js.usable()))

## off、joining、on、fail
func status() -> String:
	if _js != null:
		return str(_js.status())
	return "on" if fake and _code != "" else "fail"

func reason() -> String:
	return str(_js.reason()) if _js != null else "unavailable"

func me() -> String:
	return str(_js.me()) if _js != null else _me

func now() -> float:
	return float(_js.now()) if _js != null else Time.get_unix_time_from_system() * 1000.0 + skew

func send(s: String) -> void:
	if _js != null:
		_js.send(s)
	elif _hub.has(_code):
		_hub[_code][_me] = s

## 收到的變化：[[對方, 狀態字串或 null], …]
func poll() -> Array:
	if _js != null:
		var s := str(_js.read())
		if s == "":
			return []
		var a = JSON.parse_string(s)
		return a if a is Array else []
	var o: Array = []
	if _hub.has(_code):
		for k in _hub[_code]:
			if k != _me and _hub[_code][k] != "" and _last.get(k, "") != _hub[_code][k]:
				_last[k] = _hub[_code][k]
				o.append([k, _hub[_code][k]])
		for k in _last.keys():
			if not _hub[_code].has(k):
				_last.erase(k)
				o.append([k, null])
	return o

## 平台的分享視窗：同伴要先受邀才能連線
func can_share() -> bool:
	return _js != null and bool(_js.canShare())

func share() -> void:
	if _js != null:
		_js.share()
