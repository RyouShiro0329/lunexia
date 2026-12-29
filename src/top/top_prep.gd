class_name TopPrep
extends ColorRect
## 標題畫面的準備（主人 2026-12-30：「不直接標題就全部載好就好了就跟正式apk一樣」）：
## 用黑幕蓋住，底下把檔案讀完、每一種著色器畫過一次、每個地點、角色、鏡頭都真的走一趟，做完才出現「開始」。
## 只讀檔案不夠：圖和著色器要真的畫過一次，手機才會準備好它們，所以光讀檔的話，按下開始和第一次換鏡頭還是會卡。

const FILES := 0.3             ## 讀檔案占進度條多少

var main
var ratio := 0.0
var on := false                ## 還在準備
var _steps: Array = []         ## [要做的事, 做完再等幾格]
var _all := 0
var _wait := 0
var _keep: Array = []          ## 沒有人拿著的圖會被引擎丟掉，所以留在這裡
var _face: Control             ## 標題的字和進度條，放在黑幕上面
var _hid: Array = []
var _far: Array = []           ## 每一種場景材質挑一個代表，借它把不在畫面裡的也畫到
var _out
var _was := []

func begin(m) -> void:
	main = m
	on = true
	color = UiTheme.BG
	set_anchors_preset(Control.PRESET_FULL_RECT)
	main.ui.add_child(self)
	main.view.world_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED      # 先把標題的字和進度條畫出來，場景晚一點再畫
	main.touch.set_process_input(false)
	face()

## 把標題畫面拿來放在黑幕上。main.page 要空出來，底下才能真的開始玩
func face() -> void:
	if _face != null:
		_face.queue_free()
	_face = main.page
	main.page = null
	main.page_kind = ""
	top()

## 手機轉方向了：照新的大小重排標題的字，底下玩到哪裡就從哪裡繼續
func relay() -> void:
	var p: bool = main.playing
	main._show_title()
	face()
	if p:
		main._start(false)

func top() -> void:
	move_to_front()
	if _face != null:
		_face.move_to_front()

func step() -> void:
	if not main.loader.done:
		ratio = main.loader.ratio() * FILES
		return
	if _all == 0:
		_plan()
		_all = _steps.size()
	if _wait > 0:
		_wait -= 1
		return
	if _steps.is_empty():
		_end()
		return
	var s: Array = _steps.pop_front()
	s[0].call()
	_wait = s[1]
	ratio = FILES + (1.0 - FILES) * (1.0 - float(_steps.size()) / _all)
	top()

func _add(f: Callable, wait := 0) -> void:
	_steps.append([f, wait])

func _plan() -> void:
	_out = Sfx._out      # 走一趟的時候不要有聲音
	Sfx._out = null
	_was = [NewLook.on, FlatHero.on, main.place, Game.quest_save, main.player.profile.bag.duplicate()]
	if Haunt.here():
		for k in Haunt.K:
			_add(func():
				Haunt.table(k)
				_keep.append(load(Haunt.DIR + k + ".png")))
	var who: Array = Heroes.ORDER.filter(func(id): return not Heroes.DEFS[id].get("multi", false))
	for id in who:
		if NewLook.can(id):
			_add(NewLook._load.bind(id))
	_add(_hide)
	_add(_reach.bind(true))
	_add(func(): main.view.world_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS, 1)
	for i in 40:      # 場景一種一種露出來，進度條才會一直動，不會停在同一個地方好幾秒
		_add(_show_some)
	_add(_warm)
	for fog in [true, false]:
		for i in 36:      # 比 main._warm 多一點，用完就空過去
			_add(_warm_one.bind(i, fog))
	_add(_warm_end)
	_add(func(): main._start(false), 1)
	for id in who:
		for new in ([true, false] if NewLook.can(id) else [false]):
			for flat in [true, false]:
				_add(_try_on.bind(id, new, flat), 1)
	_add(_try_on.bind(main._solo(), _was[0], _was[1]), 1)
	for k in main.SPOTS:
		for t in [true, false]:
			_add(_visit.bind(k, t), 2)
	_add(_reach.bind(false))
	_add(_spar)
	for i in 24:
		_add(func(): main.input.attack = i % 8 < 3)
	_add(func(): main._show_more(), 1)
	_add(func(): main._close_more())
	_add(func(): main._open_menu(), 1)
	_add(func(): main.menu.close())

# ---------- 場景 ----------
func _sort_of(n: GeometryInstance3D) -> String:
	var l := [n.get_class(), n.cast_shadow, n.material_override]
	var m: Mesh = n.mesh if n is MeshInstance3D else n.multimesh.mesh if n is MultiMeshInstance3D and n.multimesh != null else null
	if n.material_override == null and m != null and m.get_surface_count() > 0:
		l[2] = m.surface_get_material(0)
	if l[2] is ShaderMaterial and l[2].shader != null:
		l[2] = l[2].shader.get_rid()
	return str(l)

func _hide() -> void:
	var by := {}
	for n in main.view.world_vp.find_children("*", "GeometryInstance3D", true, false):
		by.get_or_add(_sort_of(n), []).append([n, n.layers])
		n.layers = 0
	_hid = by.values()
	_far = by.values().map(func(l): return [l[0][0], l[0][0].extra_cull_margin, l[0][0].visibility_range_end])

## 瀑布、船、遠處的樹這些，要走到那裡、轉到那個方向才看得到。挑出來的代表不管多遠、在不在畫面裡都畫
func _reach(yes: bool) -> void:
	for e in _far:
		if is_instance_valid(e[0]):
			e[0].extra_cull_margin = 16000.0 if yes else e[1]
			e[0].visibility_range_end = 0.0 if yes else e[2]

func _show_some() -> void:
	for e in _hid.pop_front() if not _hid.is_empty() else []:
		if is_instance_valid(e[0]):
			e[0].layers = e[1]

# ---------- 特效 ----------
func _warm() -> void:
	while not _hid.is_empty():
		_show_some()
	main.warm()
	for m in main._warm:
		m.visible = false

func _warm_one(i: int, fog: bool) -> void:
	main.view.env.fog_enabled = fog
	if i < main._warm.size():
		main._warm[i].visible = true
		if i > 0:
			main._warm[i - 1].visible = false

func _warm_end() -> void:
	main.world.rift.clear()
	for m in main._warm:
		m.queue_free()
	main._warm.clear()
	main._switch(true)

# ---------- 走一趟 ----------
func _try_on(id: String, new: bool, flat: bool) -> void:
	NewLook.on = new
	FlatHero.on = flat
	main._set_hero(id, id != main._solo())      # 別人只借來站一下，自己的武器和背包不會動到

func _visit(k: String, t: bool) -> void:
	main._switch(t)
	main._go(k)

## 打一下狼，刀光、噴血、數字都出現過
func _spar() -> void:
	main._switch(true)
	main._go("shrine")
	var me = main.player
	me.arm(true, true)
	main.world._clear_field()
	main.world.add_enemy(main.world.make_enemy("wolf", me.pos + Vector2(me.facing().x, me.facing().y) * 1.6, 0))

func _end() -> void:
	on = false
	main.input.attack = false
	main.touch.release_all()
	main.touch.set_process_input(true)
	NewLook.on = _was[0]
	FlatHero.on = _was[1]
	main.place = _was[2]
	Game.quest_save = _was[3]
	main.player.profile.bag = _was[4]
	main._taught = {}
	main.world._clear_field()
	main.world.fx.clear()
	main._switch(true)
	Sfx._out = _out
	Sfx._mood = ""
	Sfx.refresh()
	main._show_title()
	if _face != null:
		_face.queue_free()
		_face = null
	move_to_front()
	main.page.move_to_front()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := create_tween()      # 黑幕退掉，露出營火
	tw.tween_property(self, "modulate:a", 0.0, 0.5)
	tw.tween_callback(hide)
	print("［準備］全部走過一趟")
