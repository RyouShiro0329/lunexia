extends Node
## 驗證每個現有圖示、招式、物品能取到新的彩色圖集，HUD 圓形格位也存在。
func _ready() -> void:
	var failures: Array[String] = []
	var ids := preload("res://src/ui/icon_ids.gd").IDS
	for id in ids:
		_check(id, failures)
	for w in Arts.W:
		for nid in Arts.W[w].order:
			_check(Arts.icon_of(w, nid), failures)
	for id in Items.DEFS:
		_check(Items.icon_of(id), failures)
	var pic_ids := preload("res://src/ui/pic_ids.gd").IDS
	var seen := {}
	var image := UiTheme.sheet("w-katana").get_image()
	if image.is_compressed():
		image.decompress()
	for id in pic_ids:
		if seen.has(id):
			failures.append("重複：" + id)
		seen[id] = true
		var rect := UiTheme.region(id)
		var tex := UiTheme.sheet(id)
		if not UiTheme.has_pic(id) or not Rect2(Vector2.ZERO, tex.get_size()).encloses(rect):
			failures.append("圖集越界：" + id)
		elif id.begins_with("hud-"):
			if image.get_pixelv(Vector2i(rect.get_center())).a < 0.5 or image.get_pixelv(Vector2i(rect.position)).a > 0.1:
				failures.append("圓形遮罩異常：" + id)
	for fail in failures:
		printerr(fail)
	print("圖集檢查：%d 格，問題 %d 件" % [pic_ids.size(), failures.size()])
	get_tree().quit(0 if failures.is_empty() else 1)

func _check(id: String, failures: Array[String]) -> void:
	if not UiTheme.has_pic(id) or not UiTheme.has_pic("hud-" + id):
		failures.append("缺少方形或圓形：" + id)
