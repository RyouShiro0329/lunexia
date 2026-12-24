extends SceneTree
## 把 src/ 與 tools/ 的每個腳本都載入一次，語法錯誤會印出來。
## 需要它的原因：check.sh 只編譯正式版開機會用到的腳本，匯入時的錯誤又只在檔案剛改過那一次出現。
## 用法：godot --headless -s res://tools/load_all.gd（由 tools/verify.py 執行）

func _process(_dt: float) -> bool:
	print("已載入 %d 個腳本" % (_go("res://src") + _go("res://tools")))
	return true

func _go(dir: String) -> int:
	var n := 0
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			load(dir.path_join(f))
			n += 1
	for d in DirAccess.get_directories_at(dir):
		n += _go(dir.path_join(d))
	return n
