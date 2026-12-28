class_name Preloader
extends Node
## 進遊戲之前，把所有模型、貼圖、著色器先讀好並一直留著，玩到一半就不用再從手機裡讀。
## 每格只花一點時間，標題畫面照常動。讀完之前標題顯示進度，不能開始。

signal finished

const DIRS := ["res://assets/models", "res://assets/tex", "res://shaders"]
const LOOK := ["res://assets/models_o", "res://assets/tex_o"]      ## 只有厚塗寫實用得到的，選那個畫風才讀，像素畫風不用多佔四十幾 MB
const BUDGET_MS := 12

var done := false
var failed: Array = []           ## 讀不到的檔案（測試用）
var _files: Array = []
var _keep: Array = []            ## 沒有人拿著的資源會被引擎丟掉，所以全部留在這裡
var _look: Array = []            ## 換了畫風才讀進來的

func _ready() -> void:
	for d in DIRS + (LOOK if SceneLook.oil() else []):
		_files.append_array(_list(d))

static func _list(d: String) -> Array:
	return Array(ResourceLoader.list_directory(d)).filter(func(f): return f.get_extension() in ["res", "gdshader"]).map(func(f): return d.path_join(f))

## 換了場景的畫風：厚塗的檔案馬上全部讀好，換回像素就放掉（畫面全黑的時候叫）
func relook() -> void:
	_look.clear()
	if SceneLook.oil():
		for d in LOOK:
			for f in _list(d):
				_look.append(load(f))
	else:
		_keep = _keep.filter(func(r): return not r.resource_path.get_base_dir() in LOOK)
		_files = _files.filter(func(f): return not f.get_base_dir() in LOOK)      # 還沒讀到的也不用讀了

func ratio() -> float:
	return float(_keep.size() + failed.size()) / maxi(1, _files.size())

func _process(_dt: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < BUDGET_MS:
		var i := _keep.size() + failed.size()
		if i >= _files.size():
			done = true
			set_process(false)
			print("［載入］讀好 %d 個檔案，讀不到 %s" % [_keep.size(), failed])
			finished.emit()
			return
		var r := load(_files[i])
		if r != null:
			_keep.append(r)
		else:
			failed.append(_files[i])
