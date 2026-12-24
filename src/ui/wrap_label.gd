class_name WrapLabel
extends Label
## 自己換行的文字：句號、逗號、右引號不會掉到下一行開頭，左引號不會留在行尾，英文與數字不從中間切開。
## 引擎要做到這件事得多帶約 4 MB 的斷行字典，對手機網頁不划算。

const NO_HEAD := "，。、；：！？」』）］％%…～／"
const NO_TAIL := "「『（［／"

var say := ""
var _now := []                   ## 上次換行時的寬度、字級、字型，沒變就不重算

func _init(s: String = "") -> void:
	say = s
	text = s
	clip_text = true             # 寬度由外面決定，高度照行數
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

## 換一句話。不能直接改 text：下次換行會蓋回原本那句
func tell(s: String) -> void:
	say = s
	text = s
	_now = []
	_fold()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_THEME_CHANGED:
		_fold()

func _fold() -> void:
	var f := get_theme_font("font")
	var fs := get_theme_font_size("font_size")
	var key := [int(size.x), fs, f]      # 剛放進畫面時可能還是引擎的預設字型，量出來的字寬不對
	if f == null or size.x < fs * 2 or key == _now:
		return
	_now = key
	text = fold(say, f, fs, size.x - 1.0)

static func fold(s: String, f: Font, fs: int, w: float) -> String:
	var out: PackedStringArray = []
	for para in s.split("\n"):
		var line := ""
		var x := 0.0
		for c in para:
			var cw := f.get_char_size(c.unicode_at(0), fs).x
			if x + cw > w and line != "":
				var k := _cut(line, c)
				out.append(line.left(k).strip_edges(false, true))
				line = line.substr(k).strip_edges(true, false)
				x = 0.0
				for d in line:
					x += f.get_char_size(d.unicode_at(0), fs).x
			line += c
			x += cw
		out.append(line)
	return "\n".join(out)

## 從第幾個字切開。next 是下一個字
static func _cut(line: String, next: String) -> int:
	for k in range(line.length(), maxi(0, line.length() - 14), -1):
		var a := line[k - 1]
		var b := next if k == line.length() else line[k]
		if not (b in NO_HEAD or a in NO_TAIL or _word(a) and _word(b)):
			return k
	return line.length()

static func _word(c: String) -> bool:
	var u := c.unicode_at(0)
	return u > 32 and u < 0x250
