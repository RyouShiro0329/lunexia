class_name Preloader
extends Node
## 進遊戲之前，把所有模型、貼圖、著色器先讀好並一直留著，玩到一半就不用再從手機裡讀。
## 每格只花一點時間，標題畫面照常動。讀完之前標題顯示進度，不能開始。

signal finished

const DIRS := ["res://assets/models", "res://assets/tex", "res://shaders"]
const BUDGET_MS := 12

var done := false
var failed: Array = []           ## 讀不到的檔案（測試用）
var _files: Array = []
var _keep: Array = []            ## 沒有人拿著的資源會被引擎丟掉，所以全部留在這裡

func _ready() -> void:
	for d in DIRS:
		for f in ResourceLoader.list_directory(d):
			if f.get_extension() in ["res", "gdshader"]:
				_files.append(d.path_join(f))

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
