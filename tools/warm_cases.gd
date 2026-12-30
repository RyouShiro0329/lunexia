extends RefCounted
## 標題畫面有沒有把會用到的著色器都先畫過一次（main.gd 的 _warm_up）。漏掉的話，第一次出現的那一刻畫面會停住。

## 不用排進去的：場景的，進地圖時畫面還是黑的，第一格就全部畫到了
const SCENE := ["env", "env_cut", "env_cut_fade", "env_fade", "env_land", "fartree", "ground", "isle", "sea", "sky", "halo", "grade"]
## 只有斜俯視試玩用到，由 top_prep.gd 準備
const TRIAL := ["haunt", "flat_hero", "top_mood", "grade_lite", "copy"]

static func run(d, ck: Callable) -> void:
	var main = d.main
	var was: Array = main._warm
	var peeks: Array = main._peeks
	main._warm = []
	main._peeks = []
	main._warm_up()
	var drawn := {}
	for m in main._warm:
		var mt = m.material if m is CanvasItem else m.material_override
		if mt is ShaderMaterial:
			drawn[mt.shader.resource_path.get_file().get_basename()] = true
	var miss := []
	for f in ResourceLoader.list_directory("res://shaders"):
		var n: String = f.get_basename().trim_suffix("_o")
		if f.get_extension() == "gdshader" and not n in SCENE + TRIAL and not drawn.has(n) and not drawn.has(n + "_o"):
			miss.append(n)
	ck.call("每一支著色器標題都先畫過，新加的要排進 main._warm_up", miss.is_empty(), miss)
	ck.call("　礦坑也先看過", not main._peeks.is_empty())
	main._peeks.pop_back()
	main._swap_look()
	ck.call("　準備到一半換場景畫風，礦坑從頭再看", main._peeks.size() == main._cave_views().size(), main._peeks.size())
	main.loader.done = false
	ck.call("　還沒看完礦坑不能開始", not main.prepared())
	main._show_title()
	main._warm_n = 0
	for i in 6:
		main._step_warm()
	ck.call("　檔案還沒讀完，畫過的先不丟", not main._warm.is_empty() and not main._warm[0].visible)
	main.loader.done = true
	ck.call("　讀完檔案、還沒看完礦坑，也不能開始", not main.prepared())
	for i in 20:
		main._step_warm()
	ck.call("　都畫過才收掉，才能開始，而且人回到外面", main._warm.is_empty() and main.prepared() and main.world.land.visible and not main.world.cave.visible and not Game.in_cave, [main._warm.size(), main._peeks.size()])
	main._swap_look()
	ck.call("　準備好之後才換場景畫風，礦坑當場就重新看過", main._peeks.is_empty(), main._peeks.size())
	main._warm = was
	main._peeks = peeks
