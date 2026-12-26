extends SceneTree
## 畫面比對（做法取自《往日餘暉》的 abendrot-godot/tests/visual_diff.gd）：
##   godot --headless -s tools/visual_diff.gd -- 基準圖 新圖 [差異圖]
## 印出「比對 不同的像素比例 平均色差」。一個像素的紅綠藍裡有一個差超過 24（滿分 255）就算不同。
## 差異圖把不同的地方塗成桃紅色，其餘變成灰階。平常不用自己跑，tools/verify.py --visual 會用它。

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() < 2:
		print("比對 用法：-- 基準圖 新圖 [差異圖]")
		quit(2)
		return
	var base := Image.load_from_file(a[0])
	var shot := Image.load_from_file(a[1])
	if base == null or shot == null:
		print("比對 缺圖")
		quit(2)
		return
	if base.get_size() != shot.get_size():
		print("比對 大小不同 ", base.get_size(), " ", shot.get_size())
		quit(2)
		return
	base.convert(Image.FORMAT_RGB8)
	shot.convert(Image.FORMAT_RGB8)
	var pa := base.get_data()
	var pb := shot.get_data()
	var n := pa.size() / 3
	var bad := 0
	var total := 0
	var out := PackedByteArray()
	out.resize(pa.size())
	for i in n:
		var d := maxi(absi(pa[i * 3] - pb[i * 3]), maxi(absi(pa[i * 3 + 1] - pb[i * 3 + 1]), absi(pa[i * 3 + 2] - pb[i * 3 + 2])))
		total += d
		var g := pb[i * 3 + 1] / 3
		if d > 24:
			bad += 1
			out[i * 3] = 255
			out[i * 3 + 1] = 0
			out[i * 3 + 2] = 255
		else:
			out[i * 3] = g
			out[i * 3 + 1] = g
			out[i * 3 + 2] = g
	print("比對 %.4f %.2f" % [float(bad) / n, float(total) / n])
	if a.size() > 2:
		Image.create_from_data(base.get_width(), base.get_height(), false, Image.FORMAT_RGB8, out).save_png(a[2])
	quit(0)
