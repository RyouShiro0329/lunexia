extends RefCounted
## 閃光安全：大片畫面一秒內閃太多下，有些人會被誘發光敏性癲癇。一格一格餵畫面進來，算出「一秒內閃超過 3 下」的地方有多大。
## 標準取自 Xbox 無障礙指引 118 與 WCAG 2.3.1：同一塊地方變亮或變暗一成以上（暗的那邊亮度低於 0.8）算一次變化，一亮一暗是閃一下；
## 飽和的紅色另外算，門檻更低。一秒內超過 3 下、而且面積佔畫面兩成以上就是不合格。這是簡化的算法，抓得到明顯太閃的，不能代替正式的檢測。
## 由 trial_driver.gd 的 --trial=flash 使用。

const TURNS := 7      ## 一亮一暗算一下，超過 3 下就是 7 次變化
const AREA := 0.2     ## 佔畫面多少就不合格
const STEP := 0.1     ## 亮度差多少算一次變化
const RED := 0.0625   ## 飽和紅色：紅減綠減藍差多少算一次變化

var fps: float
var _w := 0
var _h := 0
var _i := 0
var _c: Array = [[], []]      # 亮度、紅色。每一格 [上次往哪邊變, 最低, 最高, 最低時是不是飽和紅, 最高時是不是, [變化的時間]]
var worst := [0.0, 0.0]       ## 閃超過 3 下的面積，最大的時候佔畫面多少：亮度、紅色
var at := [0.0, 0.0]          ## 那時是第幾秒
var most := 0.0               ## 佔畫面兩成以上的地方，一秒最多閃幾下

func _init(f: float) -> void:
	fps = f

func add(im: Image) -> void:
	im = im.duplicate()
	im.convert(Image.FORMAT_RGB8)
	im.srgb_to_linear()
	while im.get_width() > 80:      # 縮成幾十格寬，每一格是一小塊畫面的平均
		im.shrink_x2()
	if _w == 0:
		_w = im.get_width()
		_h = im.get_height()
		for k in 2:
			for i in _w * _h:
				_c[k].append([0, 9.0, -9.0, false, false, []])
	var b := im.get_data()
	var many := [0, 0]
	var by := {}      # 變化幾次 -> 幾格
	for i in _w * _h:
		var r := b[i * 3] / 255.0
		var g := b[i * 3 + 1] / 255.0
		var u := b[i * 3 + 2] / 255.0
		var n := _turn(_c[0][i], 0.2126 * r + 0.7152 * g + 0.0722 * u, STEP, false, false)
		by[n] = by.get(n, 0) + 1
		many[0] += int(n >= TURNS)
		many[1] += int(_turn(_c[1][i], maxf(0.0, r - g - u), RED, true, r >= 0.8 * (r + g + u) and r > 0.0) >= TURNS)
	for k in 2:
		var part: float = float(many[k]) / (_w * _h)
		if part > worst[k]:
			worst[k] = part
			at[k] = _i / fps
	var sum := 0
	var ns := by.keys()
	ns.sort()
	ns.reverse()
	for n in ns:
		sum += by[n]
		if sum >= AREA * _w * _h:
			most = maxf(most, n / 2.0)
			break
	_i += 1

## 一格的新數值：夠大的反向變化才記一次。回傳最近一秒變了幾次
func _turn(c: Array, v: float, step: float, red: bool, sat: bool) -> int:
	if v < c[1]:
		c[1] = v
		c[3] = sat
	if v > c[2]:
		c[2] = v
		c[4] = sat
	var up: bool = c[0] <= 0 and v - c[1] >= step and (c[3] or sat if red else c[1] < 0.8)
	var down: bool = c[0] >= 0 and c[2] - v >= step and (c[4] or sat if red else v < 0.8)
	if up or down:
		c[0] = 1 if up else -1
		c[1] = v
		c[2] = v
		c[3] = sat
		c[4] = sat
		c[5].append(_i)
	while not c[5].is_empty() and c[5][0] <= _i - fps:
		c[5].pop_front()
	return c[5].size()

func bad() -> bool:
	return worst.max() >= AREA

## 用已知答案的假畫面確認算法：[說明, 一秒閃幾下, 佔畫面多少, 暗色, 亮色, 該不該不合格]
static func check() -> Array:
	var out := []
	for t in [["整片一秒閃 5 下", 5, 1.0, Color.BLACK, Color.WHITE, true], ["整片一秒閃 3 下", 3, 1.0, Color.BLACK, Color.WHITE, false],
			["一成的畫面一秒閃 5 下", 5, 0.1, Color.BLACK, Color.WHITE, false], ["三成的畫面一秒閃 5 下", 5, 0.3, Color.BLACK, Color.WHITE, true],
			["亮度只差一點點", 5, 1.0, Color(0.5, 0.5, 0.5), Color(0.53, 0.53, 0.53), false], ["兩邊都很亮", 5, 1.0, Color(0.92, 0.92, 0.92), Color.WHITE, false],
			["飽和的紅色", 5, 1.0, Color.BLACK, Color(0.6, 0, 0), true], ["一直亮著", 0, 1.0, Color.BLACK, Color.WHITE, false]]:
		var m = load("res://tools/flash_meter.gd").new(30.0)
		for i in 60:
			var im := Image.create(80, 40, false, Image.FORMAT_RGB8)
			var lit: bool = t[1] == 0 or fmod(i * t[1] / 30.0, 1.0) >= 0.5
			im.fill_rect(Rect2i(0, 0, roundi(80 * t[2]), 40), t[4] if lit else t[3])
			m.add(im)
		if m.bad() != t[5]:
			out.append("%s：算成%s（%s）" % [t[0], "不合格" if m.bad() else "合格", m.worst])
	return out
