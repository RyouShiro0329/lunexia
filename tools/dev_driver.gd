extends Node
## 開發用：自動操作並截圖。用法：godot -- --dev=<劇本>，前面加 LOOK=pixel 換成像素畫風（沒寫是厚塗寫實）
## shot 開場、tour 森林巡禮、cave 礦坑巡禮、climb 爬兩面藤蔓牆（鏡頭有沒有被牆擋住）、anim 主角連拍、foes 敵人連拍、fight=<武器> 自動對戰、play 自動跑完整個委託、
## look 固定鏡頭的對照圖（場景、每個角色與魔物、揮刀，環境變數 SPOTS 只拍幾張）、loop 遠征循環的規則逐條檢查、pages 每一頁在各種手機尺寸都放得下（有畫面時改成拍照）、trip=<委託> 從接委託到交付自動跑一趟、sound 檢查 Android 版的聲音、icon 產生 App 圖示、crew 逐條檢查同伴與指令、party 同伴的截圖、stall 公告欄與補給處的截圖、menu 選單、cost 每個像素的算圖成本、saves 舊版的存檔讀進來有沒有少東西（tools/save_cases.gd）、soak 玩很久記憶體會不會一直漲（tools/soak_cases.gd）、tap 兩隻手一起按（tools/tap_cases.gd）、heroes 選角色與各種族的規則（有畫面時改成拍照，tools/hero_cases.gd）、scan=<角色>:<武器>:<項目> 動作逐格量身體有沒有扭到或穿過去（tools/move_cases.gd）、heavy、charge、layout

const SaveCases := preload("res://tools/save_cases.gd")
const SoakCases := preload("res://tools/soak_cases.gd")
const TapCases := preload("res://tools/tap_cases.gd")

var main
var arg := ""
var CX: float = (load("res://src/world/cave.gd") as GDScript).get_script_constant_map().get("DX", 0.0)      ## 礦坑往東移了多少。畫面比對時這支也會拿去跑舊版，舊版沒有這個常數
var out := "user://"
var events := {}
var side := false       ## 姿勢檢查用：把鏡頭擺到角色側前方
var sheet: Image
var cells := 0
var cols := 6
## 畫面比對用（tools/verify.py --visual 會設 STILL=1）：不出操作提示，因為提示圈跟著真實時間閃，每次拍到的大小不一樣。
var still := OS.get_environment("STILL") != ""

func _process(_dt: float) -> void:
	if side:
		var p: PlayerActor = main.player
		var f := p.facing()
		var c := p.ground() + Vector3(0, 0.85, 0)
		main.view.cam.position = c + Vector3(f.x, 0, f.y).rotated(Vector3.UP, 1.0) * 3.3 + Vector3(0, 0.35, 0)
		main.view.cam.look_at(c)

func _ready() -> void:
	var name := arg.get_slice("=", 1)
	out = OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	await get_tree().create_timer(0.3).timeout
	Game.reset_progress()
	if "first_map" in main:      # 這裡的測試都在獵場村；月霞的在 map_cases.gd。畫面比對時這支也會拿去跑沒有這個欄位的舊版
		main.first_map = "hunt"
		main.world.use_map("hunt")
	if OS.get_environment("LOOK") != "":      # 用哪一種場景畫風：oil 或 pixel
		Game.settings.look = OS.get_environment("LOOK")
		if main.has_method("_swap_look"):      # 馬上換好，不等淡出：很多劇本一開始就把遊戲停住
			main._swap_look()
	if still:
		Game.set_setting("hints", Coach.TIPS.keys())
	if name == "title":
		await _wait(1.0)
		await _save("title")
		get_tree().quit()
		return
	# 引擎每次開機的亂數都不同，自動遠征、自動對戰的結果會跟著變。固定下來，同一份程式每次跑的結果才一樣；SEED=數字 可以換一組
	seed(int(OS.get_environment("SEED")) if OS.get_environment("SEED") != "" else 20261226)
	main._start(false)
	await get_tree().process_frame
	match name:
		"shot": await _shot_script()
		"fight": await _fight()
		"poses": await _poses()
		"menu": await _menu()
		"heavy": await _heavy()
		"charge": await _charge()
		"layout": await _layout_edit()
		"tour": await _tour()
		"look": await _look()
		"cave": await _cave()
		"climb": await _climb()
		"anim": await _anim()
		"foes": await _foes()
		"play": await _play()
		"loop": await _loop()
		"trip": await _trip()
		"sound": await _sound()
		"icon": await _icon()
		"crew": _crew()
		"party": await _party()
		"stall": await _stall()
		"hud": await _hud()
		"iairules": await _iai_rules()
		"shots": _shots()
		"rift": await _rift()
		"resume": await _resume()
		"pages": await _pages()
		"trap": await _trap()
		"perf": await _perf()
		"cost": await _cost()
		"film": await _film()
		"spam": await _spam()
		"saves": await SaveCases.run(self)
		"soak": await SoakCases.run(self)
		"tap": await TapCases.run(self)
		"maps": await load("res://tools/map_cases.gd").run(self)
		"mapshots": await load("res://tools/map_cases.gd").shots(self)
		"chart": load("res://tools/map/chart_hunt.gd").run(self)
		"heroes": await load("res://tools/hero_cases.gd").run(self)      # 要用到才讀：畫面比對會拿這支去跑還沒有這些角色的舊版
		"scan": await load("res://tools/move_cases.gd").run(self)
	print("亂數檢查碼 %d" % (randi() % 100000))      # 同一份程式每次跑都要一樣；不一樣就是有東西跟著時間在變
	get_tree().quit()

# ---------- 逐格推進的連拍 ----------
func _run(n: int, dt: float = 1.0 / 30.0) -> void:
	for i in n:
		main.world._hold = 0.0
		main.world.step(dt)

func _look_from(from: Vector3, to: Vector3) -> void:
	main.view.cam.position = from
	main.view.cam.look_at(to)
	main.world.fx.cam_basis = main.view.cam.global_basis
	RenderingServer.global_shader_parameter_set("player_pos", main.player.ground())
	RenderingServer.global_shader_parameter_set("lamp", Vector4(0.42, 0.34, 0.24, 8.0) if main.player.pos.x > Cave.X0 else Vector4(0, 0, 0, 1))

func _frame() -> Image:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	return main.view.world_vp.get_texture().get_image()

func _cell(crop: Rect2 = Rect2(0.2, 0.0, 0.6, 1.0)) -> void:
	var im: Image = await _frame()
	var s := Vector2(im.get_size())
	var r := Rect2i(s * crop.position, s * crop.size)
	im = im.get_region(r)
	im.convert(Image.FORMAT_RGB8)
	if sheet == null or cells == 0:
		sheet = Image.create(r.size.x * cols, r.size.y * 8, false, Image.FORMAT_RGB8)
	if r.size.y * (cells / cols + 1) <= sheet.get_height():
		sheet.blit_rect(im, Rect2i(Vector2i.ZERO, r.size), Vector2i((cells % cols) * r.size.x, cells / cols * r.size.y))
	cells += 1

func _sheet_done(n: String) -> void:
	if sheet == null:
		return
	var rows := ceili(float(cells) / cols)
	var h := sheet.get_height() / 8
	sheet.get_region(Rect2i(0, 0, sheet.get_width(), mini(8, rows) * h)).save_png(out.path_join(n + ".png"))
	cells = 0
	sheet = null

func _solo(keep: int = -1) -> void:
	for i in range(main.world.enemies.size() - 1, -1, -1):
		if i != keep:
			main.world.enemies[i].root().queue_free()
			main.world.enemies.remove_at(i)

func _tour() -> void:
	main.set_process(false)
	main.world.remove_buddies()
	var F: Forest = main.world.forest
	_run(10)
	var spots := [
		["t_start", Forest.ground(F.start.x, F.start.y - 5.5) + Vector3(0.6, 2.0, 0), Forest.ground(F.start.x, F.start.y + 4.0) + Vector3(0, 1.2, 0)],
		["t_square", Forest.ground(5.5, -40.0) + Vector3(0, 3.4, 0), Forest.ground(-4.0, -29.0) + Vector3(0, 1.2, 0)],
		["t_stall", Forest.ground(-0.4, -30.4) + Vector3(0, 1.8, 0), Forest.ground(-6.0, -31.8) + Vector3(0, 1.3, 0)],
		["t_gatein", Forest.ground(-1.6, -28.0) + Vector3(0, 2.2, 0), Forest.ground(-3.0, -17.0) + Vector3(0, 2.0, 0)],
		["t_gateout", Forest.ground(-2.0, -8.5) + Vector3(0, 2.2, 0), Forest.ground(-3.0, -18.0) + Vector3(0, 2.0, 0)],
		["t_top", Vector3(-1.0, 34.0, -12.0), Vector3(-1.0, 0, -31.0)],
		["t_house", Forest.ground(-1.5, -33.5) + Vector3(0, 1.9, 0), Forest.ground(5.0, -26.0) + Vector3(0, 2.6, 0)],
		["t_river", Vector3(0.5, 3.4, -4.0), Vector3(9.0, 0.0, 8.0)],
		["t_bridge", Vector3(BRX(-6.0), 2.4, BRZ(-8.5)), Vector3(Forest.BR.x, 0.8, Forest.BR.y)],
		["t_fall", Vector3(-31.0, 2.2, Forest.river_z(-31.0) + 0.5), Vector3(-45.0, 4.5, Forest.river_z(-45.0))],
		["t_wall", Forest.ground(2.0, 32.0) + Vector3(0, 1.8, 0), Vector3(Forest.PX, 5.0, 44.0)],
		["t_portal", Vector3(1.0, Forest.TOP + 2.2, 43.2), Vector3(Forest.PX - 0.6, Forest.TOP + 1.8, 52.0)],
		["t_back", Vector3(Forest.PX, Forest.TOP + 2.4, 46.0), Vector3(2.0, 2.0, 10.0)],
		["t_wide", Vector3(20, 30, -60), Vector3(0, 0, 10)],
	]
	for s in spots:
		var a = s[1]
		main.player.pos = Vector2(s[2].x, s[2].z)
		main.player.warp()
		main.player.body.root.visible = false
		_run(3)
		_look_from(a, s[2])
		main.world.forest.sun.reset_physics_interpolation()
		await _save(s[0])

## 固定鏡頭的對照圖：場景、主角近照、每個角色與魔物、揮刀。改美術前後各拍一次來比，環境變數 SPOTS 只拍其中幾張（逗號分隔）
func _look() -> void:
	main.set_process(false)
	for n in main._warm:      # 標題畫面用來預先編譯著色器的小方塊，拉近看會入鏡
		n.queue_free()
	main._warm.clear()
	main.world.remove_buddies()
	var F: Forest = main.world.forest
	_run(10)
	var only := OS.get_environment("SPOTS")
	var spots := [
		["village", Forest.ground(F.start.x, F.start.y - 5.5) + Vector3(0.6, 2.0, 0), Forest.ground(F.start.x, F.start.y + 4.0) + Vector3(0, 1.2, 0)],
		["square", Forest.ground(5.5, -40.0) + Vector3(0, 3.4, 0), Forest.ground(-4.0, -29.0) + Vector3(0, 1.2, 0)],
		["bridge", Vector3(0.5, 3.4, -4.0), Vector3(9.0, 0.0, 8.0)],
		["fall", Vector3(-31.0, 2.2, Forest.river_z(-31.0) + 0.5), Vector3(-45.0, 4.5, Forest.river_z(-45.0))],
		["wall", Forest.ground(2.0, 32.0) + Vector3(0, 1.8, 0), Vector3(Forest.PX, 5.0, 44.0)],
		["wide", Vector3(20, 30, -60), Vector3(0, 0, 10)],
	]
	for s in spots:
		if only != "" and not s[0] in only.split(","):
			continue
		main.player.pos = Vector2(s[2].x, s[2].z)
		main.player.warp()
		main.player.body.root.visible = false
		_run(3)
		_look_from(s[1], s[2])
		main.world.forest.sun.reset_physics_interpolation()
		await _save(s[0])
	var p: PlayerActor = main.player
	var fov0: float = main.view.cam.fov
	p.body.root.visible = true
	_solo()
	for s in [["hero", -1.45, -0.42, 0.92, 5.6], ["back", -1.5, PI - 0.55, 0.95, 5.6], ["face", -1.55, -0.40, 1.40, 3.4]]:      # 主角近照（順光）：鏡頭方位、身體相對鏡頭的角度、看的高度、距離
		if only != "" and not s[0] in only.split(","):
			continue
		p.pos = Vector2(Forest.path_x(-6.0), -6.0)
		p.yaw = s[1] + s[2]
		p.dir = Vector2(sin(p.yaw), cos(p.yaw))
		p.warp()
		_run(20)
		var c := p.ground() + Vector3(0, s[3], 0)
		_look_from(c + Vector3(sin(s[1]), 0.12, cos(s[1])) * s[4], c)
		main.view.cam.fov = 17.0 if s[0] == "face" else 24.0
		await _save(s[0])
	main.view.cam.fov = fov0
	if only == "" or "wolf" in only.split(","):
		p.pos = Vector2(Forest.path_x(14.0) + 1.0, 14.0)
		p.warp()
		p.body.root.visible = false
		var e = main.world.make_enemy("wolf", p.pos + Vector2(2.0, 2.0), 0)
		main.world.add_enemy(e)
		e.yaw = -0.9
		e.target = p
		_run(8)
		var c: Vector3 = e.at() + Vector3(0, 0.55, 0)
		main.view.cam.fov = 24.0
		_look_from(c + Vector3(-3.6, 0.9, 2.6), c)
		await _save("wolf")
		main.view.cam.fov = fov0
		p.body.root.visible = true
		_solo()
	if only == "" or "cast" in only.split(","):      # 每個角色與魔物的近照
		p.body.root.visible = false
		main.view.cam.fov = 24.0
		var at := Vector2(Forest.path_x(-6.0), -6.0)
		for q in [["maggie", 0.98, 5.4], ["hunter", 0.98, 5.4]]:
			var b: PlayerActor = main.world.add_buddy(q[0])
			b.pos = at
			b.yaw = -1.45 - 0.42
			b.dir = Vector2(sin(b.yaw), cos(b.yaw))
			b.warp()
			p.pos = at + Vector2(0.0, 1.0)
			_run(1)
			for i in 12:
				b.body.apply(1.0 / 30.0, "idle", 0.1)
			var c: Vector3 = b.ground() + Vector3(0, q[1], 0)
			_look_from(c + Vector3(sin(-1.45), 0.12, cos(-1.45)) * q[2], c)
			await _save("cast_" + q[0])
			main.world.remove_buddies()
		for n in main.world.folk:
			var c: Vector3 = n.me.ground() + Vector3(0, 0.98, 0)
			var y: float = n.me.yaw + 0.45
			_look_from(c + Vector3(sin(y), 0.12, cos(y)) * (3.2 if n == main.world.folk[0] else 5.4), c)
			p.pos = Vector2(c.x + sin(y) * 2.0, c.z + cos(y) * 2.0)
			_run(2)
			await _save("cast_folk%d" % main.world.folk.find(n))
		for q in [["wolf", 0.6, 4.6], ["boar", 0.75, 6.0], ["bat", 0.0, 5.4], ["bear", 1.3, 11.0]]:
			var e = main.world.make_enemy(q[0], at, 0)
			main.world.add_enemy(e)
			p.pos = at + Vector2(-3.0, 1.0)
			e.target = p
			_run(6)
			var c: Vector3 = e.at() + Vector3(0, q[1], 0)
			_look_from(c + Vector3(sin(e.yaw + 0.8), 0.22, cos(e.yaw + 0.8)) * q[2], c)
			await _save("cast_" + q[0])
			_solo()
		main.view.cam.fov = fov0
		p.body.root.visible = true
	for s in ["fight"]:
		if only != "" and not s in only.split(","):
			continue
		p.pos = Vector2(Forest.path_x(14.0) + 1.0, 14.0)
		p.yaw = 0.9
		p.warp()
		for q in [["wolf", Vector2(2.6, 2.0), -2.2], ["wolf", Vector2(0.6, 4.2), 3.0]]:
			var e = main.world.make_enemy(q[0], p.pos + q[1], 0)
			main.world.add_enemy(e)
			e.yaw = q[2]
			e.target = p
		_run(8)
		_look_from(p.ground() + Vector3(-1.7, 1.75, -2.5), p.ground() + Vector3(1.1, 0.75, 2.0))
		await _save(s)
		_solo()
	if only == "" or "slash" in only.split(","):      # 揮刀：同一招同一格
		var inp: PlayerInput = main.input
		p.pos = Vector2(Forest.path_x(12.0) + 0.6, 12.0)
		p.yaw = 0.0
		p.dir = Vector2(0, 1)
		p.warp()
		p.arm(true, true)
		var e = main.world.make_enemy("wolf", p.pos + Vector2(0.5, 2.1), 0)
		main.world.add_enemy(e)
		e.yaw = PI - 0.3
		e.target = p
		p.inv = 9.0
		_run(6)
		p.combo_i = 2
		p.combo_t = 1.0
		for i in 9:
			inp.attack = i == 0
			_run(1)
			if i in [5, 6, 7, 8]:
				_look_from(p.ground() + Vector3(2.7, 1.25, -0.6), p.ground() + Vector3(0.0, 0.85, 0.9))
				await _save("slash%d" % i)

func BRX(s: float) -> float:
	return Forest.BR.x + Forest.BR_D.x * s + 1.2

func BRZ(s: float) -> float:
	return Forest.BR.y + Forest.BR_D.y * s

func _cave() -> void:
	main.set_process(false)
	main.world.remove_buddies()
	main._set_zone(true)
	var spots := [
		["c_in", Vector2(166.2 + CX, -46.5), Vector2(170.5 + CX, -32.0), 1.9, 1.4],
		["c_hall", Vector2(172.5 + CX, -26.0), Vector2(178.0 + CX, -14.0), 2.2, 1.0],
		["c_hall2", Vector2(182.0 + CX, -14.0), Vector2(171.0 + CX, -22.0), 2.4, 1.4],
		["c_chest", Vector2(167.0 + CX, -15.0), Vector2(161.0 + CX, -12.6), 1.8, 0.8],
		["c_crys", Vector2(205.0 + CX, -7.0), Vector2(219.0 + CX, -10.0), 2.4, 1.6],
		["c_pool", Vector2(214.5 + CX, -6.5), Vector2(226.0 + CX, -14.0), 2.0, 2.4],
		["c_wall", Vector2(212.5 + CX, -5.0), Vector2(213.5 + CX, 4.0), 2.0, 3.2],
		["c_ledge", Vector2(210.0 + CX, 10.5), Vector2(204.0 + CX, 17.0), 2.0, 1.4],
		["c_boss", Vector2(192.0 + CX, 27.5), Vector2(184.0 + CX, 38.0), 2.6, 1.6],
		["c_boss2", Vector2(177.0 + CX, 47.0), Vector2(188.0 + CX, 33.0), 2.6, 2.2],
		["c_short", Vector2(171.5 + CX, 4.5), Vector2(171.2 + CX, 12.0), 1.8, 1.4],
	]
	for s in spots:
		main.player.pos = s[1] * 0.45 + s[2] * 0.55
		main.player.warp()
		_run(4)
		var a := Vector3(s[1].x, Cave.height(s[1].x, s[1].y) + s[3], s[1].y)
		_look_from(a, Vector3(s[2].x, Cave.height(s[2].x, s[2].y) + s[4], s[2].y))
		await _save(s[0])

## 爬上兩面藤蔓牆再往前走，用遊戲的跟隨鏡頭，檢查鏡頭到主角之間有沒有模型擋著。有畫面時順便拍照
func _climb() -> void:
	main.set_process(false)
	main.world.remove_buddies()
	_solo()
	var p: PlayerActor = main.player
	var ok := 0
	var bad := 0
	for q in [["森林岩壁", Vector2(Forest.PX, Forest.PZ - 5.0), Vector2(Forest.PX, Forest.PZ + 7.0), Forest.TOP], ["礦坑高台", Cave.WALL.c + Vector2(0, -5.0), Cave.WALL.c + Vector2(0, 5.5), Cave.height(Cave.WALL.c.x, Cave.WALL.c.y + 1.6)]]:
		p.set_state("idle")
		p.pos = q[1]
		p.dir = Vector2(0, 1)
		p.yaw = 0.0
		p.st = 100.0
		p.warp()
		main._set_zone(p.pos.x > Cave.X0)
		main.cam.yaw = 0.0
		main.cam.pitch = 0.28
		main.cam.step(0.0, p, main.view.cam, 0.0, true)
		var box := _solids(main.world.cave if p.pos.x > Cave.X0 else main.world.forest)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var space: PhysicsDirectSpaceState3D = box.get_world_3d().direct_space_state
		var hid := 0
		var worst := ""
		var up := false
		var n := 0
		while n < 420 and p.pos.distance_to(q[2]) > 0.6:
			main.input.move = Vector2(0, 1) if p.pos.y < q[2].y else Vector2.ZERO
			_run(1)
			main.cam.step(1.0 / 30.0, p, main.view.cam, 0.0)
			n += 1
			up = up or (p.on_ground and p.y > q[3] - 0.4)
			var eye: Vector3 = main.view.cam.position
			var back := p.ground() + Vector3(0, 1.1, 0)      # 量看得見的那一面：貼著牆爬時身體中心會陷進岩面的凸起
			back += ((eye - back) * Vector3(1, 0, 1)).normalized() * 0.4
			var who := _between(space, eye, back)
			if who != "":
				hid += 1
				worst = "%s，主角在 %s（%s）" % [who, p.ground().snappedf(0.1), p.state]
			if n % 12 == 0 and DisplayServer.get_name() != "headless":
				main.world.fx.cam_basis = main.view.cam.global_basis
				RenderingServer.global_shader_parameter_set("player_pos", p.ground())
				RenderingServer.global_shader_parameter_set("lamp", Vector4(0.42, 0.34, 0.24, 8.0) if p.pos.x > Cave.X0 else Vector4(0, 0, 0, 1))
				await _save("%s_%03d" % ["climb_c" if p.pos.x > Cave.X0 else "climb_f", n])
		main.input.move = Vector2.ZERO
		box.free()
		for c in [["%s爬得上去" % q[0], up and p.pos.distance_to(q[2]) <= 0.6, "走到 %s、高 %.1f" % [p.pos, p.y]], ["%s：鏡頭沒有被牆擋住" % q[0], hid == 0, "%d 格裡擋住 %d 格 %s" % [n, hid, worst]]]:
			ok += int(c[1])
			bad += int(not c[1])
			print("  %s %s  %s" % ["通過" if c[1] else "失敗", c[0], c[2]])
	print("RESULT 通過 %d 失敗 %d" % [ok, bad])

## 把場景裡看得見的模型變成看不見的硬殼，才能用射線量有沒有擋到。發光的光暈、光束和水不算
func _solids(root: Node3D) -> Node3D:
	var box := Node3D.new()
	add_child(box)
	for m in root.find_children("*", "GeometryInstance3D", true, false):
		var mat = m.material_override
		if not m.is_visible_in_tree() or mat is ShaderMaterial and mat.shader.resource_path.get_file().get_basename() in ["ray", "halo", "water", "fall", "sky"]:
			continue
		var l: Array = []
		var ms: Mesh = null
		if m is MeshInstance3D:
			ms = m.mesh
			l = [m.global_transform]
		elif m is MultiMeshInstance3D:
			ms = m.multimesh.mesh
			for i in m.multimesh.instance_count:
				l.append(m.global_transform * m.multimesh.get_instance_transform(i))
		if ms == null or ms.get_surface_count() == 0:
			continue
		var sh = ms.create_trimesh_shape()
		if sh == null:
			continue
		sh.backface_collision = true
		for t in l:
			var body := StaticBody3D.new()
			var c := CollisionShape3D.new()
			c.shape = sh
			body.add_child(c)
			body.set_meta("who", "%s（在 %s）" % [ms.surface_get_name(0) if ms is ArrayMesh else ms.get_class(), t.origin.snappedf(0.1)])
			box.add_child(body)
			body.global_transform = t
	return box

func _between(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> String:
	var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b))
	return "" if r.is_empty() else str(r.collider.get_meta("who"))

func _anim() -> void:
	main.set_process(false)
	main.world.remove_buddies()
	_solo()
	var only := arg.get_slice("=", 2) if arg.count("=") > 1 else ""
	var p: PlayerActor = main.player
	p.pos = Vector2(Forest.path_x(-14.0), -14.0)
	p.warp()
	var inp: PlayerInput = main.input
	inp.cam_yaw = 0.0
	var L := [
		["run", 12, 1, func(i): inp.move = Vector2(0, 1), 24],
		["l1", 12, 1, func(i): inp.attack = i == 0, 4],
		["l2", 12, 1, func(i): inp.attack = i == 0 or i == 6, 4],
		["l3", 18, 1, func(i): p.combo_i = 2 if i == 0 else p.combo_i; p.combo_t = 1.0; inp.attack = i == 0, 4],
		["sweep", 24, 2, func(i): inp.attack = i < 6, 4],
		["dash", 24, 2, func(i): inp.attack = i < 16, 4],
		["roll", 12, 2, func(i): inp.roll = 0.2 if i == 0 else 0.0, 4],
		["jump", 12, 2, func(i): inp.jump = 0.2 if i == 0 else 0.0; inp.move = Vector2(0, 1), 10],
		["plunge", 18, 1, func(i): inp.jump = 0.2 if i == 0 else 0.0; inp.attack = i == 9, 4],
		["block", 6, 3, func(i): inp.block = true, 4],
		["heal", 6, 5, func(i): p.hp = 40.0; p.profile.bag["tonic"] = 3; inp.item = 0.2 if i == 0 else 0.0, 4],
		["tend", 6, 5, func(i): inp.tend = true; if i == 0: p.profile.add("splint", 1); p.wounds.worsen("bone"); p._ask_tend = true, 4],
		["down", 12, 3, func(i): if i == 0: p.take_hit({"dmg": 5, "dir": Vector2(0, -1), "lv": 3, "src": p}), 4],
	]
	for e in L:
		if only != "" and only != e[0]:
			continue
		inp.move = Vector2.ZERO
		inp.attack = false
		inp.block = false
		p.inv = 0.0
		p.set_state("idle")
		p.combo_i = 0
		p.st = 100.0
		p.pos = Vector2(Forest.path_x(-14.0), -14.0)
		p.dir = Vector2(0, 1)
		p.yaw = 0.0
		p.warp()
		p.arm(true, true) if e[0] != "run" else p.arm(false, true)
		if e[0] == "run":
			inp.move = Vector2(0, 1)
		_run(e[4])
		for i in e[1]:
			e[3].call(i)
			_run(e[2])
			var c := p.ground() + Vector3(0, 0.80, 0)
			var o := Vector3(3.1, 0.7, 1.5) if e[0] in ["run", "roll", "jump", "down"] else Vector3(1.9, 0.8, 2.8)
			_look_from(c + o * 1.05, c)
			await _cell()
		_sheet_done("a_" + e[0])

func _foes() -> void:
	main.set_process(false)
	main.world.remove_buddies()
	_solo()
	var only := arg.get_slice("=", 2) if arg.count("=") > 1 else ""
	var w: GameWorld = main.world
	var p: PlayerActor = main.player
	p.pos = Vector2(Forest.path_x(-12.0) + 5.0, -8.0)
	p.warp()
	p.body.root.visible = false
	var L := [["boar", "roam", 6, 3], ["boar", "tele", 6, 4], ["boar", "charge", 6, 2], ["boar", "gore", 12, 2], ["boar", "stun", 6, 5], ["boar", "dead", 6, 3],
		["wolf", "circle", 12, 1], ["wolf", "crouch", 6, 3], ["wolf", "leap", 12, 1], ["wolf", "bite", 6, 3], ["wolf", "howl", 6, 5],
		["bat", "stalk", 6, 1], ["bat", "screech", 6, 2], ["bat", "dive", 6, 3],
		["bear", "walk", 6, 5], ["bear", "swipe", 12, 2], ["bear", "slam", 12, 4], ["bear", "charge", 6, 2], ["bear", "roar", 6, 8], ["bear", "spikes", 6, 6], ["bear", "sleep", 6, 3], ["bear", "dead", 12, 4]]
	for q in L:
		if only != "" and only != q[0] and only != q[0] + "_" + q[1]:
			continue
		var e := w.make_enemy(q[0], p.pos + Vector2(-5.5, 0.5), 0)
		w.add_enemy(e)
		e.yaw = PI / 2
		e.target = p
		if e.boss:
			e.woke = true
			w.cave.set_seal(false)
		_run(6)
		e.pos = p.pos + Vector2(-5.5, 0.5)
		if q[1] == "charge" and e.kind == "boar":
			e.charge_dist = 20.0
		if q[1] == "leap":
			e.from = e.pos
			e.to = e.pos + e.facing() * 4.0
		if q[1] == "dive":
			e.from = e.pos
			e.to = e.pos + e.facing() * 5.0
		if q[1] == "dead":
			e.die({"dir": Vector2(-1, 0)})
		else:
			e.set_state(q[1])
			_run(4 if q[1] in ["circle", "stalk", "walk", "roam"] else 1)
		for i in q[2]:
			if e.state != q[1] and not q[1] in ["leap", "charge"]:
				e.set_state(q[1])
			p.inv = 1.0
			_run(q[3])
			var c: Vector3 = e.at() + Vector3(0, 0.55 if not e.boss else 1.3, 0)
			var k := 1.0 if not e.boss else 2.1
			_look_from(c + Vector3(1.3, 0.7, 3.0) * k, c)
			await _cell(Rect2(0.08, 0.05, 0.84, 0.9))
		_sheet_done("f_%s_%s" % [q[0], q[1]])
		_solo()

## 各地點的繪製量：物件數、三角形數、繪製呼叫
## 每個像素的算圖成本：同一個鏡頭用兩種解析度各畫一段，差值除以多出來的像素。用軟體繪圖量，只能拿來比較兩個版本
func _cost() -> void:
	main.set_process(false)
	main.world.remove_buddies()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	for s in [["起點", Vector2(Forest.path_x(-36.0), -36.0), 0.0], ["河邊", Vector2(0, -3), 0.4], ["林間", Vector2(5, 20), 2.6], ["高台", Vector2(-1.2, 46), PI]]:
		var p: PlayerActor = main.player
		p.pos = s[1]
		p.warp()
		main.cam.yaw = s[2]
		main.cam.pitch = 0.2
		main.cam.step(0.0, p, main.view.cam, 0.0, true)
		_run(2)
		var ms := []
		var px := []
		for h in [400, 900]:
			main.view.short_px = h
			main.view._resize()
			for i in 4:
				await RenderingServer.frame_post_draw
			var best := 1e9
			for i in 10:
				var t0 := Time.get_ticks_usec()
				await RenderingServer.frame_post_draw
				best = minf(best, (Time.get_ticks_usec() - t0) / 1000.0)
			ms.append(best)
			px.append(main.view.world_vp.size.x * main.view.world_vp.size.y / 1e6)
		print("COST %s 400 行 %.1f ms、900 行 %.1f ms，每百萬像素 %.1f ms" % [s[0], ms[0], ms[1], (ms[1] - ms[0]) / (px[1] - px[0])])

func _perf() -> void:
	main.set_process(false)
	main.world.remove_buddies()
	for s in [["起點", Vector2(Forest.path_x(-36.0), -36.0), 0.0], ["河邊", Vector2(0, -3), 0.4], ["林間", Vector2(5, 20), 2.6], ["崖下", Vector2(-1.2, 34), 0.0], ["高台", Vector2(-1.2, 46), PI], ["礦坑入口", Vector2(166 + CX, -44), 0.2], ["坑木場", Vector2(172 + CX, -26), 0.4], ["晶洞", Vector2(205 + CX, -7), 1.6], ["頭目", Vector2(192 + CX, 28), -0.8]]:
		var p: PlayerActor = main.player
		p.pos = s[1]
		p.warp()
		main._set_zone(s[1].x > Cave.X0)
		main.cam.yaw = s[2]
		main.cam.pitch = 0.2
		main.cam.step(0.0, p, main.view.cam, 0.0, true)
		_run(2)
		await _frame()
		var v: RID = main.view.world_vp.get_viewport_rid()
		var o := []
		for t in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
			for i in [RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME]:
				o.append(RenderingServer.viewport_get_render_info(v, t, i))
		if s[0] in ["起點", "坑木場"]:
			var h := {}
			var st: Array = [main.world]
			var fr: Array = main.view.cam.get_frustum()
			while not st.is_empty():
				var n: Node = st.pop_back()
				st.append_array(n.get_children())
				if not (n is GeometryInstance3D) or not n.is_visible_in_tree():
					continue
				var bb: AABB = n.global_transform * n.get_aabb()
				var ok := true
				for pl in fr:
					var inside := false
					for c in 8:
						if not pl.is_point_over(bb.get_endpoint(c)):
							inside = true
							break
					if not inside:
						ok = false
						break
				var far: float = n.visibility_range_end
				if not ok or (far > 0.0 and bb.get_center().distance_to(main.view.cam.position) > far):
					continue
				var mt = n.material_override
				var key := "?"
				if n is MultiMeshInstance3D:
					key = "mm:" + n.multimesh.mesh.resource_path.get_file()
				elif n is MeshInstance3D and n.mesh != null:
					key = ("%s %s" % [n.mesh.resource_path.get_file(), (mt.shader.resource_path.get_file() if mt is ShaderMaterial else "-")])
				h[key] = h.get(key, 0) + 1
			var l: Array = []
			for k in h:
				l.append([h[k], k])
			l.sort_custom(func(a, b): return a[0] > b[0])
			print("  ", l.slice(0, 34))
		var t0 := Time.get_ticks_usec()
		_run(60)
		var cv: RID = main.screen.get_viewport_rid()
		print("  介面繪製呼叫 %d、圖元 %d" % [RenderingServer.viewport_get_render_info(cv, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_CANVAS, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), RenderingServer.viewport_get_render_info(cv, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_CANVAS, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)])
		print("PERF %s 可見：物件 %d 三角形 %d 呼叫 %d｜陰影：%d / %d / %d｜邏輯 %.2f ms" % [s[0], o[0], o[1], o[2], o[3], o[4], o[5], (Time.get_ticks_usec() - t0) / 60000.0])

func _hud() -> void:
	main.touch.visible = true
	await _wait(0.4)
	main.player.st = 40.0
	main.player.hp = 61.0
	main.player.mp = 55.0
	main.world.talk("麥琪", "味道不對。這裡的野豬，牙上都結了晶。")
	await _wait(0.4)
	await _save("hud_a")
	var w: GameWorld = main.world
	main.player.pos = Cave.ARENA + Vector2(1.0, -4.5)
	main.player.warp()
	main._set_zone(true)
	for b in w.buddies:
		b.follow_warp(main.player.pos, 0.0)
	await _wait(1.6)
	main.player.eye_on = true
	await _wait(1.2)
	await _save("hud_b")
	await _wait(1.0)
	await _save("hud_c")

## 換上一把武器，沒有就送一把。off 是 null 就不動副手；job 有給就把熟練度拉到能選職業
func _wear(id: String, off = null, job: int = -1) -> void:
	var pf: PlayerProfile = main.player.profile
	for k in [Arts.base(id), off]:
		if k != null and k != "" and not pf.owns(k):
			pf.bag[k] = 1
	pf.equip(id)
	if off != null:
		pf.equip_off(off)
	if job >= 0:
		pf.growth.of(id).lv = maxi(pf.growth.of(id).lv, Arts.GATE[1])
		pf.growth.choose(job)

func _save(n: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(n + ".png"))
	if still:
		_tally(n)

## 這一格要畫多少東西：繪圖次數與三角形數，連同陰影。和電腦快慢無關，所以改之前和現在可以直接比（tools/verify.py --visual）
func _tally(n: String) -> void:
	var v: RID = main.view.world_vp.get_viewport_rid()
	var sum := {RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME: 0, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME: 0}
	for k in sum:
		for t in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
			sum[k] += RenderingServer.viewport_get_render_info(v, t, k)
	var path := out.path_join("cost.txt")
	var f := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	f.seek_end()
	f.store_line("%s %d %d %d" % [n, sum.values()[0], sum.values()[1], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1024])

func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _shot_script() -> void:
	await _wait(0.5)
	await _save("start")

## 每種武器：待機、跑步、格擋或拉弓、輕擊、重擊、收在身上
func _poses() -> void:
	main.set_process(false)
	main.world.remove_buddies()
	_solo()
	cols = 7
	var p: PlayerActor = main.player
	var inp: PlayerInput = main.input
	inp.cam_yaw = 0.0
	for id in Arts.ORDER:
		_wear(id, "shield" if id == "sword" else null)
		var melee := Weapons.is_melee(id)
		for k in 7:
			inp.move = Vector2.ZERO
			inp.attack = false
			inp.block = false
			p.st = 100.0
			p.pos = Vector2(Forest.path_x(-14.0), -14.0)
			p.dir = Vector2(0, 1)
			p.yaw = 0.0
			p.warp()
			p.arm(k != 6, true)
			_run(6)
			match k:
				1, 6:
					inp.move = Vector2(0, 1)
					p.arm(k != 6, true)
					_run(17)
				2:
					if melee:
						inp.block = true
					else:
						inp.attack = true
					_run(10 if melee else 26)
				3:
					if melee:
						inp.attack = true
						_run(2)
						inp.attack = false
						_run(int(p.wdef().light[0].a1 * 30.0) - 2)
					else:      # 弓：拉到一半
						inp.attack = true
						_run(14)
				4:
					if melee:
						inp.attack = true
						_run(38)
				5:
					if melee:
						inp.attack = true
						_run(38)
						inp.attack = false
						_run(5)
			var c := p.ground() + Vector3(0, 0.80, 0)
			_look_from(c + Vector3(1.9, 0.7, 2.7), c)
			await _cell(Rect2(0.18, 0.0, 0.64, 1.0))
	_sheet_done("poses")

func _menu() -> void:
	main.player.profile.gain_xp(200)
	main._open_menu()
	for t in ["bag", "map", "weapon", "skill", "attr", "set"]:
		main.menu.tab = t
		main.menu._refresh()
		await _wait(0.3)
		await _save("menu_" + t)

## 模擬在補給處整理行囊
func _kit(mode: String) -> void:
	main.player.profile.set_supplies({"tonic": 3, "moss": 2, "arrow": 60 if mode == "bow" else 0})
	main.world.quest.on_packed(main.player)

## 換成了白自己的技能樹：核心是次元斬
func _own(off: String = "") -> void:
	var g: Growth = main.player.profile.growth
	g.teach("ryohaku")
	_wear("ryohaku", off)
	g.set_core("rift")

## 有招式好了就放：先看核心，再從第一格找起。回傳有沒有按
func _cast() -> bool:
	var p: Hero = main.player
	if not p.state in ["idle", "run"]:
		return false
	var c := p.core_id()
	if c != "" and c != "rift" and p.blocked(c) == "":
		p.use_core()
		return true
	for i in 4:
		var id: String = p.profile.growth.slots()[i]
		if id != "" and p.blocked(id) == "":
			p.press_slot(i)      # 電腦不會按住：照舊跑完整個動作（見 Holds）
			return true
	return false

## 自動操作：有敵人就打，沒有就往 goal 走。回傳目前的對手
func _brain(mode: String, goal: Vector2) -> Variant:
	var p: PlayerActor = main.player
	var w: GameWorld = main.world
	var inp: PlayerInput = main.input
	inp.move = Vector2.ZERO
	inp.block = false
	main.cam.drag_t = 0.0
	if not p.alive():
		return null
	if p.state == "climb":
		inp.attack = false
		inp.move = Vector2(0, 1)
		return null
	var e = null
	var bd := 13.0
	for x in w.enemies:
		if x.alive() and absf(x.y - p.y) < 3.0 and (not x.state in ["roam", "sleep"] or goal == Vector2.INF):
			var dd: float = x.pos.distance_to(p.pos)
			if dd < bd or goal == Vector2.INF and dd < 200.0 and bd == 13.0:
				bd = dd
				e = x
	if e == null:
		inp.attack = false
		if goal == Vector2.INF:
			return null
		var v := goal - p.pos
		main.cam.yaw = atan2(v.x, v.y)
		inp.cam_yaw = main.cam.yaw
		if p.hp < p.profile.max_hp() * 0.6 and p.profile.count("tonic") > 0 and p.state in ["idle", "run"]:
			inp.item = 0.2
			return null
		if p.state != "heal":
			inp.move = Vector2(0, 1)
		return null
	var dv: Vector2 = e.pos - p.pos
	var d := dv.length()
	main.cam.yaw = atan2(dv.x, dv.y)
	inp.cam_yaw = main.cam.yaw
	var reach: float = 9.0 if mode in ["staff", "relic"] else e.radius + (2.2 if mode == "spear" else 1.25)
	# 像一般玩家那樣看地面預警：震波用跳的，紅圈往外閃
	for h in w.hazards._l:
		var hv := p.pos - Vector2(h.c.x, h.c.z)
		var hd := hv.length()
		if h.k == "wave":
			var gap: float = hd - h.r * h.t / 0.85
			if gap > 0.0 and gap < 1.9 and p.on_ground and p.state in ["idle", "run", "atk", "block"]:
				inp.block = false
				inp.jump = 0.12
				inp.attack = false
				return e
		elif h.t < h.d and hd < h.r + 0.45 and p.state in ["idle", "run"]:
			var o := hv.normalized() if hd > 0.05 else Vector2(1, 0)
			main.cam.yaw = atan2(o.x, o.y)
			inp.cam_yaw = main.cam.yaw
			inp.move = Vector2(0, 1)
			inp.attack = false
			return e
	if Weapons.is_melee(mode):
		if e.warning() and d < 4.5 and not e.state in ["screech"]:
			if e.state in ["charge", "leap", "dive"] or (e.boss and e.state in ["slam", "tele"]):
				inp.attack = false
				if d < 3.6 and p.state in ["idle", "run", "block"]:
					inp.move = Vector2(1, 0.1)
					inp.roll = 0.15
			else:
				inp.block = true
				inp.attack = false
		elif d > reach:
			inp.move = Vector2(0, 1)
			inp.attack = false
		elif _cast():
			inp.attack = false
		elif p.st > 28.0 and p.state in ["idle", "run", "atk"]:
			inp.attack = not inp.attack
		if p.hp < 45.0 and p.profile.count("tonic") > 0 and d > 6.0:
			inp.item = 0.2
	else:
		if e.warning() and d < 5.0:
			inp.move = Vector2(1, 0)
			inp.roll = 0.2
			inp.attack = false
		elif d > 20.0:
			inp.move = Vector2(0, 1)
			inp.attack = false
		elif d < 12.0 and _cast():
			inp.attack = false
		else:
			inp.attack = p.state != "draw" or p.draw_t < 0.95
	return e

func _listen() -> void:
	var w: GameWorld = main.world
	w.player_event.connect(func(p, what): var k: String = ("" if p == main.player else "bot:") + what; events[k] = events.get(k, 0) + 1)
	w.float_text.connect(func(_pos, text, _k): var key: String = text.rstrip("0123456789 +"); events[key] = events.get(key, 0) + 1)
	w.message.connect(func(text, _s): print("  [%.0f] %s" % [w.time, text]))

## 森林裡的自動對戰，用來驗證規則與平衡
func _fight() -> void:
	var p: PlayerActor = main.player
	var w: GameWorld = main.world
	_listen()
	var mode := arg.get_slice("=", 2) if arg.count("=") > 1 else "dao"
	_wear(mode, "shield" if mode == "sword" else null)
	_kit(mode)
	p.pos = Vector2(Forest.path_x(-15.0), -15.0)
	p.warp()
	var last := ""
	var at := p.pos
	var stuck := 0.0
	var side := 1.0
	while w.time < 200.0 and p.alive() and w.kills < 7:
		await get_tree().process_frame
		var foe = _brain(mode, Vector2.INF)
		stuck += 1.0 / 30.0 if p.state == "run" and p.pos.distance_to(at) < 0.05 or stuck < 0.0 else -stuck
		at = p.pos
		if stuck > 1.0:      # 被樹或石頭擋住：往旁邊走一秒，還不行就換邊
			stuck = -1.0
			side = -side
		if stuck < 0.0 and p.state in ["idle", "run"]:
			main.input.move = Vector2(side, 0.25)
		if arg.count("=") > 2 and foe != null:
			var s := "%s | %s %s hp%d d%.1f y%.1f" % [p.state, foe.kind, foe.state, foe.hp, foe.pos.distance_to(p.pos), foe.y - p.y]
			if s.left(24) != last:
				last = s.left(24)
				print("%.1f %s st%d hp%d arr%d" % [w.time, s, p.st, p.hp, p.ammo()])
	print("EVENTS ", events)
	print("RESULT mode=%s t=%.0f alive=%s hp=%d kills=%d level=%d 熟練度=%d" % [mode, w.time, p.alive(), p.hp, w.kills, p.profile.level, p.profile.growth.lv()])

## 從指定地點自動玩幾秒，配合 --write-movie 錄影。film=地點=秒數[=武器]
func _film() -> void:
	Sfx.trace = true
	var p: PlayerActor = main.player
	var spot := arg.get_slice("=", 2)
	var secs := float(arg.get_slice("=", 3))
	Game.settings.px = 444
	main.view.short_px = 444
	main.view._resize()
	var arms := arg.get_slice("=", 4) if arg.count("=") > 3 else "dao"
	var S := {"hunt": [Vector2(Forest.path_x(-9.0) + 3.0, -11.0), 0.0, [Vector2(Forest.path_x(16.0), 16.0)]], "heavy": [Vector2(Forest.path_x(-9.0) + 3.0, -11.0), 0.0, [Vector2(Forest.path_x(16.0), 16.0)]],
		"wolf": [Vector2(Forest.path_x(-9.0) + 3.0, -11.0), 0.0, [Vector2(Forest.path_x(16.0), 16.0)]],
		"cave": [Vector2(168.0 + CX, -36.0), 0.4, [Vector2(171.5 + CX, -27), Vector2(174.5 + CX, -19), Vector2(181 + CX, -15.8), Vector2(187 + CX, -14.4), Vector2(195 + CX, -9), Vector2(203 + CX, -7.4)]],
		"crystal": [Vector2(203.0 + CX, -7.4), 1.6, [Vector2(210.5 + CX, -4.0), Vector2(213.5 + CX, 2.2), Vector2(213.3 + CX, 7.0), Vector2(209 + CX, 13), Vector2(199 + CX, 22.5)]],
		"boss": [Vector2(192.0 + CX, 29.0), -0.8, [Vector2(184 + CX, 37)]],
		"climb": [Vector2(Forest.PX, 36.0), 0.0, [Vector2(Forest.PX, 39.8), Vector2(Forest.PX, 44.5), Forest.PORTAL]],
		"river": [Vector2(Forest.path_x(-6.0), -8.0), 0.3, [Forest.BR - Forest.BR_D * 5.6, Forest.BR + Forest.BR_D * 5.6, Vector2(Forest.path_x(16.0), 16.0)]]}
	var s: Array = S[spot]
	if spot in ["climb", "heavy"]:
		_solo()
	p.pos = s[0]
	p.yaw = s[1]
	p.warp()
	p.profile.gain_xp(500)
	if arms != "dao":
		_wear(arms)
		_kit(arms)
	if spot in ["hunt", "wolf"]:
		var n := 0
		for e in main.world.enemies:
			if e.pos.x < Cave.X0 and e.kind == {"hunt": "boar", "wolf": "wolf"}[spot]:
				e.pos = p.pos + ([Vector2(-1.5, 15.0), Vector2(2.0, 24.0), Vector2(-2.0, 36.0)][n] if n < 3 else Vector2(0, 90.0 + n * 4.0))
				e.home = e.pos
				n += 1
	main._set_zone(p.pos.x > Cave.X0)
	for b in main.world.buddies:
		b.follow_warp(p.pos, p.yaw)
	main.cam.yaw = s[1]
	main.cam.step(0.0, p, main.view.cam, 0.0, true)
	var i := 0
	var t := 0.0
	while t < secs and p.alive():
		await get_tree().process_frame
		t += 1.0 / 30.0
		var goal: Vector2 = s[2][i]
		if p.pos.distance_to(goal) < 1.5 and i < s[2].size() - 1:
			i += 1
		var y0: float = main.cam.yaw
		if spot == "heavy":      # 按住攻擊蓄到底再放開
			main.input.attack = t > 1.0 and t < 3.4
			main.cam.yaw = lerpf(0.9, 2.2, smoothstep(0.8, 3.2, t))
			main.cam.drag_t = 1.0
			continue
		_brain(arms, goal)
		main.cam.yaw = lerp_angle(y0, main.cam.yaw, 0.08)      # 鏡頭不要瞬間轉向
		p.input.cam_yaw = p.input.cam_yaw

## 自動跑完整個委託：打三頭野豬 → 過橋 → 爬牆 → 礦坑 → 晶洞 → 頭目 → 捷徑 → 回報
func _play() -> void:
	var p: PlayerActor = main.player
	var w: GameWorld = main.world
	_listen()
	var mode := arg.get_slice("=", 2) if arg.count("=") > 1 else "dao"
	_wear(mode, "")
	w.quest.accept("source")
	_kit(mode)
	var win := [false]
	var deaths := [0]
	w.finished.connect(func(k): win[0] = k; deaths[0] += 0 if k else 1)
	var road: Array = []
	var B := Forest.BR
	for z in [-30.0, -22.0, -14.0, -6.0]:
		road.append(Vector2(Forest.path_x(z), z))
	road.append_array([B - Forest.BR_D * 5.6, B + Forest.BR_D * 5.6])
	for z in [16.0, 24.0, 31.0]:
		road.append(Vector2(Forest.path_x(z), z))
	road.append_array([Vector2(Forest.PX, 39.6), Vector2(Forest.PX, 44.5), Forest.PORTAL,
		Vector2(166.5 + CX, -40), Vector2(171.5 + CX, -27), Vector2(174.5 + CX, -19), Vector2(181 + CX, -15.8), Vector2(187 + CX, -14.4), Vector2(195 + CX, -9), Vector2(203 + CX, -7.4), Vector2(210.5 + CX, -4.0), Vector2(213.5 + CX, 2.2), Vector2(213.3 + CX, 7.0),
		Vector2(209 + CX, 13), Vector2(199 + CX, 22.5), Vector2(191.5 + CX, 29.5), Vector2(184 + CX, 37)])
	var back := [Vector2(177 + CX, 27), Vector2(174 + CX, 21.5), Vector2(171.2 + CX, 10), Vector2(173.6 + CX, -6.5), Vector2(174.5 + CX, -19), Vector2(171.5 + CX, -27), Vector2(166.5 + CX, -40), Cave.EXIT, Vector2(Forest.PX, 46), Vector2(Forest.PX, 40.2), Vector2(Forest.PX, 38.0)]
	for z in [31.0, 24.0, 16.0]:
		back.append(Vector2(Forest.path_x(z), z))
	back.append_array([B + Forest.BR_D * 5.6, B - Forest.BR_D * 5.6, Vector2(Forest.path_x(-14.0), -14.0), Vector2(Forest.path_x(-22.0), -22.0), Vector2(Forest.HOUSE.x - 3.4, Forest.HOUSE.y - 0.7)])
	var i := 0
	var stuck := 0.0
	var last := p.pos
	var best := 1e9          # 離目前路點最近曾經多近；太久沒有更近就退回前一個路點
	var idle := 0.0
	var was := -1
	var limit := 900.0
	var tele := 0
	var t := 0.0
	while t < limit and not win[0]:
		await get_tree().process_frame
		var dt: float = 1.0 / 30.0
		t += dt
		if not p.alive():
			if main.page_kind == "over":
				print("  -- 倒下 t=%.0f 位置 %s 階段 %d" % [t, p.pos, w.quest.stage])
				main._retry(not w.quest.camped)
				await _wait(1.0)
				i = 0
				if p.pos.x > Cave.X0:
					i = 12
				if p.pos.x > 190.0 + CX:
					i = road.size() - 2
			continue
		var goal := Vector2.INF
		if w.quest.stage == 0:
			var bb = null
			for e in w.enemies:
				if e.alive() and e.kind == "boar" and e.pos.x < Cave.X0 and (bb == null or e.pos.distance_to(p.pos) < bb.pos.distance_to(p.pos)):
					bb = e
			goal = bb.pos if bb != null else p.pos
			if bb != null and p.pos.y < 0.0 and bb.pos.y > 4.0:
				goal = B - Forest.BR_D * 5.6 if p.pos.distance_to(B) > 6.5 else B + Forest.BR_D * 5.6
		elif w.quest.stage < 4:
			if i == 0:      # 從最近的路點開始
				var bd := 1e9
				for k in road.size():
					if (road[k].x > Cave.X0) == (p.pos.x > Cave.X0) and road[k].distance_to(p.pos) < bd:
						bd = road[k].distance_to(p.pos)
						i = k
			goal = road[mini(i, road.size() - 1)]
			if p.pos.distance_to(goal) < 1.5 and i < road.size() - 1:
				i += 1
			if (road[i].x > Cave.X0) != (p.pos.x > Cave.X0) and p.pos.x > Cave.X0:
				i += 1
		elif not w.quest.met():      # 先剝巨熊的爪牙與結晶核
			var m = w.quest.marker()
			goal = Vector2(m.x, m.z) if m != null else p.pos
			if _carve(p):
				continue
		else:
			if i < 1000:
				i = 1000
			goal = back[mini(i - 1000, back.size() - 1)]
			if p.pos.distance_to(goal) < 1.5 and i - 1000 < back.size() - 1:
				i += 1
			if i - 1000 == 8 and p.pos.x > Cave.X0:
				i -= 1
			elif i - 1000 == 7 and p.pos.x < Cave.X0:
				i += 1
		var gate := Vector2(Village.gate_x(), Village.GATE_Z)
		if Village.inside(p.pos, 1.5) and not Village.inside(goal):      # 出村先對準大門再直走
			goal = gate + Vector2(0, 4.0 if absf(p.pos.x - gate.x) < 1.2 and p.pos.y > gate.y - 7.0 else -4.5)
		elif not Village.inside(p.pos, 0.5) and Village.inside(goal) and absf(p.pos.x - gate.x) > 1.2:
			goal = gate + Vector2(0, 4.0)
		var foe = _brain(mode, goal)
		if arg.count("=") > 2 and fmod(t, 15.0) < dt:      # play=dao=log：每 15 秒報告一次
			print("  %.0f 位置 %s y%.1f %s hp%d st%d 路點 %d %s 對手 %s" % [t, p.pos, p.y, p.state, p.hp, p.st, i, goal, "%s %s %s y%.1f hp%d" % [foe.kind, foe.state, foe.pos, foe.y, foe.hp] if foe != null else "無"])
		if i != was or foe != null:
			was = i
			best = 1e9
			idle = 0.0
		elif p.pos.distance_to(goal) < best - 0.3:
			best = p.pos.distance_to(goal)
			idle = 0.0
		else:
			idle += dt
			if idle > 6.0 and (i > 0 and i < 1000 or i > 1000):
				print("  .. 沒有進展，退回前一個路點 %s i=%d" % [p.pos, i])
				i -= 1
		if foe == null and p.state in ["idle", "run"]:
			stuck = stuck + dt if p.pos.distance_to(last) < 0.05 else maxf(0.0, stuck - dt)
			if stuck > 0.6 and fmod(stuck, 0.8) < dt:
				main.input.jump = 0.15
			if stuck > 5.0:
				tele += 1
				print("  !! 卡住 %s → %s (i=%d)" % [p.pos, goal, i])
				p.pos = goal
				p.warp()
				stuck = 0.0
		last = p.pos
	print("EVENTS ", events)
	print("RESULT mode=%s win=%s t=%.0f deaths=%d kills=%d level=%d 熟練度=%d stage=%d teleports=%d chest=%s" % [mode, win[0], w.time, deaths[0], w.kills, p.profile.level, p.profile.growth.lv(), w.quest.stage, tele, w.quest.chest_open])

## 長按放開才出重擊：檢查蓄力中與放開後的狀態
func _heavy() -> void:
	var p: PlayerActor = main.player
	for e in main.world.enemies:
		e.pos = Vector2(60, 60)
	side = true
	main.input.attack = true
	await _wait(0.2)
	var s1 := p.state
	await _wait(0.8)
	var s2 := p.state
	await _save("heavy_ready")
	main.input.attack = false
	await _wait(0.12)
	var s3 := p.state
	var a3: String = p.atk.get("anim", "")
	await _save("heavy_strike")
	await _wait(1.0)
	main.input.attack = true
	await _wait(0.1)
	main.input.attack = false
	await _wait(0.1)
	print("HEAVY 0.2s=%s 1.0s=%s released=%s/%s tap=%s/%s" % [s1, s2, s3, a3, p.state, p.atk.get("anim", "")])

func _layout_edit() -> void:
	main._open_menu()
	main.menu.request_layout_edit.emit()
	await _wait(0.3)
	var t: TouchControls = main.touch
	t._sel = "block"
	t._store("block", Vector2(t._area.x * 0.6, t._area.y * 0.7), 1.3)
	await _wait(0.3)
	await _save("layout_edit")
	t._finish_edit()
	await _wait(0.3)
	print("LAYOUT ", Game.settings.layout, " editing=", t.editing)
	await _save("layout_done")
	Game.set_setting("layout", {})
	main._open_menu()
	main.menu._open_tab("set")
	await _wait(0.3)
	await _save("set_1")
	_roll(main.menu._body).scroll_vertical = 9 * main._fs * 2.6
	await _wait(0.3)
	await _save("set_2")
	main.menu._show_keys(true)
	await _wait(0.3)
	await _save("set_keys")

## 各武器的蓄力段數：按住不同秒數後放開，回報出了哪一招
func _charge() -> void:
	var p: PlayerActor = main.player
	for e in main.world.enemies:
		e.pos = Vector2(60, 60)
	side = true
	for id in Arts.ORDER.filter(Weapons.is_melee):
		_wear(id)
		var out_s := []
		for hold in [0.1, 0.5, 1.3, 2.2]:
			p.st = p.profile.max_st()
			await _wait(1.4)
			main.input.attack = true
			await _wait(hold)
			var st: int = p.charge_stage
			if id == "greatsword" and hold > 2.0:
				await _save("charge_greatsword_ready")
			main.input.attack = false
			await _wait(0.1)
			out_s.append("%.1fs:段%d→%s(%d)" % [hold, st, p.atk.get("name", "輕擊"), p.atk.get("dmg", 0)])
			if id == "greatsword" and hold > 2.0:
				await _wait(0.12)
				await _save("charge_greatsword_hit")
		print("CHARGE %s max=%d  %s" % [id, p.charge_max, "  ".join(out_s)])



## 檢查會不會被困住：trap=x=z=y，從那一點往八個方向各走兩秒，看走得了多遠
func _trap() -> void:
	main.set_process(false)
	main.world.remove_buddies()
	_solo()
	var p: PlayerActor = main.player
	for k in 8:
		p.pos = Vector2(float(arg.get_slice("=", 2)), float(arg.get_slice("=", 3)))
		p.warp()
		p.y = float(arg.get_slice("=", 4))
		var a := k * TAU / 8.0
		main.input.cam_yaw = a
		main.input.move = Vector2(0, 1)
		var from := p.pos
		var far := 0.0
		for i in 60:
			main.world.step(1.0 / 30.0)
			main.input.cam_yaw = a
			main.input.move = Vector2(0, 1)
			far = maxf(far, p.pos.distance_to(from))
		print("  方向 %3d°：最遠 %.1f 公尺，停在 %s y%.1f %s" % [k * 45, far, p.pos, p.y, p.state])


## 存檔接續：在幾個階段存檔、重新讀檔、接續，確認位置、頭目、閘門都對
func _resume() -> void:
	var w: GameWorld = main.world
	var bad := 0
	for c in [["打完一頭豬", 0, 1, w.forest.start], ["準備爬牆", 1, 3, Forest.CAMP2], ["礦坑入口", 2, 3, Vector2(174.0 + CX, -19.0)], ["頭目戰前", 3, 3, Vector2(199.0 + CX, 23.0)], ["頭目已倒", 4, 3, Vector2(199.0 + CX, 23.0)]]:
		w.quest.contract = "source"
		w.quest.stage = c[1]
		w.quest.count = c[2]
		w.quest.checkpoint = c[3]
		w.quest.chest_open = c[1] == 4
		w.quest.done = false
		w.kills = 5
		w.quest.save()
		Game.quest_save = {}
		Game.load_all()
		main._start(false, Game.quest_save)
		for i in 60:
			await get_tree().process_frame
		var q: Quest = w.quest
		var p: PlayerActor = main.player
		var has_boss := w.enemies.any(func(e): return e.boss and e.alive())
		var body := w.enemies.any(func(e): return e.boss and not e.next_cut().is_empty())      # 打倒了還沒剝：屍體要在
		var ok: bool = q.stage == mini(c[1], 2) if c[1] < 4 else q.stage == 4
		ok = ok and body == (c[1] == 4) and q.count == c[2] and p.pos.distance_to(c[3]) < 1.5 and has_boss == (c[1] < 4) and w.kills >= 5 and main.world.cave.visible == (c[3].x > Cave.X0) and w.cave._gate.visible == (c[1] < 4) and w.buddies[0].me.pos.distance_to(p.pos) < 14.0
		bad += 0 if ok else 1
		print("  %s %s：階段 %d 位置 %s 頭目 %s 閘門 %s 目標 %s 計數 %d 討伐 %d 礦坑 %s 同伴距離 %.1f" % ["通過" if ok else "失敗", c[0], q.stage, p.pos, has_boss, w.cave._gate.visible, q.marker(), q.count, w.kills, w.cave.visible, w.buddies[0].me.pos.distance_to(p.pos)])
	main._start(false)
	# 手機的返回鍵：遊戲中叫出選單，再按一次關掉；公告欄開著就關公告欄
	var steps: Array = []
	main.go_back()
	steps.append(main.menu.visible)
	main.go_back()
	steps.append(not main.menu.visible and main.touch.enabled)
	_stand(Village.BOARD, 0.0)
	main._act()
	steps.append(main.board_page.visible)
	main.go_back()
	steps.append(not main.board_page.visible and main.playing)
	bad += 0 if steps.all(func(x): return x) else 1
	print("  %s 返回鍵一層一層往回退 %s" % ["通過" if not false in steps else "失敗", steps])
	print("RESULT 失敗 %d，重新開始後存檔 %s" % [bad, Game.quest_save])


## 腳邊有屍體就剝。回傳是不是正在忙這件事
func _carve(p: PlayerActor) -> bool:
	if p.state == "carve":
		main.input.move = Vector2.ZERO
		return true
	if main.world.corpse_near(p) == null or not p.state in ["idle", "run"] or main.world.nearest_enemy(p.pos, 9.0) != null and main.world.nearest_enemy(p.pos, 9.0).state != "roam":
		return false
	main.input.move = Vector2.ZERO
	main.input.attack = false
	main.input.use = 0.2
	return true

func _stand(at: Vector2, yaw: float) -> void:
	var p: PlayerActor = main.player
	p.pos = at
	p.yaw = yaw
	p.dir = p.facing()
	p.warp()
	main._set_zone(at.x > Cave.X0)
	main.cam.yaw = yaw
	main.cam.step(0.0, p, main.view.cam, 0.0, true)
	for b in main.world.buddies:
		b.follow_warp(p.pos, p.yaw)

func _fall(p: PlayerActor) -> void:
	p.hp = 0.0
	p.set_state("dead")
	main.world.on_player_dead(p)

## 公告欄、補給處、剝取的畫面
func _stall() -> void:
	var p: PlayerActor = main.player
	var w: GameWorld = main.world
	_stand(Village.BOARD + Vector2(1.4, 0.6), -PI / 2.0)
	await _wait(2.5)
	await _save("stall_a")
	main._act()
	await _wait(0.4)
	await _save("stall_b")
	main.board_page._pick("wolf")
	_stand(Village.COUNTER, -PI / 2.0)
	await _wait(2.5)
	main._act()
	main.pack_page._load_kit({"tonic": 3, "moss": 2, "arrow": 30})
	await _wait(0.4)
	await _save("stall_c")
	main.pack_page.tab = "gear"
	main.pack_page._build()
	await _wait(0.4)
	await _save("stall_d")
	p.profile.add("fang", 4)
	p.profile.add("pelt", 2)
	p.profile.add("hide", 3)
	main.pack_page.tab = "sell"
	main.pack_page._build()
	await _wait(0.4)
	await _save("stall_e")
	main.pack_page._close(false)
	main.touch.visible = true
	main._open_menu()
	await _wait(0.4)
	await _save("stall_f")
	main.menu.close()
	_solo()
	p.profile.add("hide", 5)
	w.remove_buddies()
	_stand(Vector2(Forest.path_x(-9.0), -9.0), 0.0)
	var e := w.add_enemy(w.make_enemy("wolf", p.pos + Vector2(0.2, 1.4), 0))
	await _wait(0.2)
	e.hp = 1.0
	e.take_hit({"dmg": 50.0, "dir": Vector2(0, 1), "src": p})
	await _wait(2.0)
	_stand(e.pos + Vector2(-1.0, 0.1), PI / 2.0)
	main.cam.yaw = 0.5
	await _wait(0.4)
	await _save("stall_g")
	main.input.use = 0.3
	await _wait(1.0)
	await _save("stall_h")
	await _wait(1.2)
	await _save("stall_i")
	_fall(p)
	await _wait(2.4)
	await _save("stall_j")

## 遠征循環的規則：接委託、買賣、負重、剝取、倒下、回村、交付、存檔接續
## 同伴的截圖：公告欄兩種頁面、指令選單、戰鬥中的麥琪與老獵人
func _party() -> void:
	var p: PlayerActor = main.player
	var w: GameWorld = main.world
	Game.settings.hints = Coach.TIPS.keys()
	_stand(Village.BOARD + Vector2(0.4, 1.2), 0.0)
	main._act()
	main.board_page.tab = "crew"
	main.board_page._build()
	await _wait(0.4)
	await _save("crew_solo")
	main.board_page._close()
	main._act()
	await _wait(0.4)
	await _save("board")
	main.board_page._close()
	w.quest.accept("source")
	var at := Vector2(Forest.path_x(-2.0), -2.0)
	_stand(at, 0.0)
	main.touch._open = 9.0
	await _wait(0.6)
	await _save("orders")
	main.touch._open = 0.0
	for e in w.enemies:
		if e.pos.x < Cave.X0:
			e.gone = true
			e.state = "dead"
	var e: Enemy = w.add_enemy(w.make_enemy("boar", at + Vector2(0.5, 7.0), 0))
	e.max_hp = 9000.0
	e.hp = 9000.0
	e.target = p
	e.set_state("stalk")
	w.order("attack")
	var done := {}
	for i in 900:
		await get_tree().process_frame
		p.hp = p.profile.max_hp()
		for b in w.buddies:
			var k: String = b.me.cid
			if not done.has(k) and (b.me.state == "draw" and b.me.draw_t > 0.8 if k == "hunter" else b.me.state == "atk" and b.me.body.eyeb.visible and b.me.pos.distance_to(e.pos) < 3.0):
				done[k] = true
				await _save("fight_" + k)
				main.set_process(false)
				var f: Vector2 = b.me.facing().rotated(0.6)
				for o in w.players:      # 別人不要擋鏡頭
					o.body.root.visible = o == b.me
				_look_from(b.me.ground() + Vector3(f.x * 3.6, 1.5, f.y * 3.6), b.me.ground() + Vector3(0, 0.8, 0))
				main.hud.visible = false
				main.touch.visible = false
				await _save("close_" + k)
				main.hud.visible = true
				main.touch.visible = true
				for o in w.players:
					o.body.root.visible = true
				main.set_process(true)
		if done.size() == 2:
			break
	print("RESULT 截圖 %s" % [done.keys()])

## 同伴：跟隨、三種指令、弓手的打法、扶人、公告欄的開關、委託安排的 NPC
func _crew() -> void:
	var p: PlayerActor = main.player
	var w: GameWorld = main.world
	var n := [0, 0]
	var ck := func(name: String, ok: bool, extra = "") -> void:
		n[0 if ok else 1] += 1
		print("  %s %s  %s" % ["通過" if ok else "失敗", name, extra])
	var said: Array = []
	w.spoke.connect(func(who, text): said.append([who, text]))
	var stay := func(secs: float) -> void:      # 主角站著不動、不會死，時間往前走
		for i in int(secs * 30.0):
			p.hp = p.profile.max_hp()
			main.input.move = Vector2.ZERO
			_run(1)
	var only := func(kind: String, at: Vector2, awake: bool) -> Enemy:      # 場上只留一隻
		for e in w.enemies:
			e.gone = true
			e.state = "dead"
		w._step_tiers(p)
		var e: Enemy = w.add_enemy(w.make_enemy(kind, at, 0))
		e.max_hp = 4000.0
		e.hp = 4000.0
		if awake:
			e.target = p
			e.set_state("stalk" if kind == "boar" else "circle")
		return e
	var leave := func(to: Vector2) -> void:      # 只有主角走開，同伴留在原地
		p.pos = to
		p.warp()
	main.set_process(false)
	var b: Buddy = w.buddies[0]
	var m: PlayerActor = b.me
	var at := Vector2(Forest.path_x(-2.0), -2.0)
	ck.call("單人預設麥琪同行", w.buddies.size() == 1 and m.cid == "maggie" and m.tag == "麥琪" and m.who == "maggie")
	ck.call("平時藍眼，有貓耳與尾巴", m.body.eyeo.visible and not m.body.eyeb.visible and m.body.ears.size() == 2 and m.body.strands.size() == 3)
	# 跟緊
	_stand(at, 0.0)
	b.follow_warp(p.pos, 0.0)
	var e: Enemy = only.call("boar", at + Vector2(0, 17), false)
	stay.call(3.0)
	ck.call("跟緊：遠處沒發現我們的敵人不去惹", e.hp == e.max_hp and m.pos.distance_to(p.pos) < 4.0, "離主角 %.1f" % m.pos.distance_to(p.pos))
	e = only.call("boar", at + Vector2(0, 5), true)
	stay.call(8.0)
	ck.call("跟緊：靠過來的敵人會打", e.hp < e.max_hp, "扣了 %d" % (e.max_hp - e.hp))
	ck.call("戰鬥狀態眼睛轉紫", m.armed and not m.body.eyeo.visible and (m.body.eyeb.visible or m.body.eyec.visible))
	# 進攻
	e = only.call("boar", at + Vector2(0, 14.5), false)
	_stand(at, 0.0)
	b.follow_warp(p.pos, 0.0)
	said.clear()
	w.order("attack")
	ck.call("指令會回話", said.size() == 1 and said[0][0] == "麥琪", said)
	w.order("attack")
	ck.call("連按不會一直回話", said.size() == 1)
	stay.call(0.1)
	var first: bool = b._foe == e and e.state == "roam"
	var spot := e.pos
	for i in 40:      # 野豬一直沒發現，看她會不會自己走過去打
		if e.hp < e.max_hp:
			break
		e.pos = spot
		e.set_state("roam")
		stay.call(0.2)
	ck.call("進攻：主動去打還沒發現我們的敵人", first and e.hp < e.max_hp and b.order == "attack", "扣了 %d" % (e.max_hp - e.hp))
	e.hp = 0.0
	e.set_state("dead")
	stay.call(4.0)
	ck.call("進攻：打完自動回到跟緊", b.order == "follow")
	# 守住
	_stand(at, 0.0)
	b.follow_warp(p.pos, 0.0)
	var post := m.pos
	w.order("hold")
	leave.call(at + Vector2(0, -12.0))
	stay.call(5.0)
	ck.call("守住：主角走開也留在原地", m.pos.distance_to(post) < 1.6, "離原地 %.1f" % m.pos.distance_to(post))
	e = only.call("boar", post + Vector2(0, 5), true)
	stay.call(6.0)
	ck.call("守住：打靠近的敵人", e.hp < e.max_hp)
	e.hp = 0.0
	e.set_state("dead")
	stay.call(5.0)
	ck.call("守住：打完回到原地", m.pos.distance_to(post) < 1.8, "離原地 %.1f" % m.pos.distance_to(post))
	said.clear()
	leave.call(Vector2(Forest.path_x(46.0), 46.0))
	stay.call(8.0)
	ck.call("守住：主角走太遠就跟上來", b.order == "follow" and m.pos.distance_to(p.pos) < 14.0 and said.size() == 1, "%s 離主角 %.1f" % [said, m.pos.distance_to(p.pos)])
	# 過河：對岸的敵人要走得到，不會卡在河裡
	var slow := []
	for q in [Vector2(1.7, 12.5), Vector2(8.0, 14.0), Vector2(-4.0, 11.5), Vector2(3.4, 13.5)]:
		_stand(Vector2(Forest.path_x(-2.0), -2.0), 0.0)
		b.follow_warp(p.pos, 0.0)
		e = only.call("boar", q, false)
		e.hp = 4000.0
		w.order("attack")
		var took := 0.0
		while took < 12.0 and m.pos.distance_to(e.pos) > 2.6:
			e.pos = q
			e.set_state("roam")
			stay.call(0.2)
			took += 0.2
		slow.append(snappedf(took, 0.1))
	w.order("follow")
	ck.call("進攻：對岸的敵人也走得到", slow.max() < 7.0, "各花 %s 秒" % [slow])
	# 倒下與扶起
	_stand(at, 0.0)
	b.follow_warp(p.pos, 0.0)
	m._damage(900.0, Vector2(0, 1), true)
	stay.call(0.5)
	var fell := not m.alive()
	_stand(m.pos + Vector2(0.8, 0), 0.0)
	stay.call(2.5)
	ck.call("同伴倒下，靠過去能扶起來", fell and m.alive())
	# 公告欄的開關
	_stand(Village.BOARD, 0.0)
	main._act()
	main.board_page.tab = "crew"
	main.board_page._build()
	main.board_page.request_buddy.emit(false)
	ck.call("公告欄可以請麥琪留在村裡", w.buddies.is_empty() and w.players.size() == 1 and Game.settings.buddy == false)
	main.board_page.request_buddy.emit(true)
	ck.call("也可以再找她一起走", w.buddies.size() == 1 and w.buddy_of("maggie") != null and w.buddies[0].me.pos.distance_to(p.pos) < 3.0)
	main.board_page._close()
	# 委託安排的 NPC
	var folk: Villager = w.folk.filter(func(f): return f.pre == "o_")[0]
	_stand(Village.BOARD + Vector2(0.5, 1.0), 0.0)
	w.quest.accept("boar")
	ck.call("沒安排人的委託不會有人加入", w.buddies.size() == 1)
	w.quest.abandon()
	said.clear()
	w.quest.accept("source")
	stay.call(0.5)
	ck.call("接下追查污染源，老獵人自己加入", w.buddy_of("hunter") != null and w.buddies.size() == 2 and w.players.size() == 3 and said.size() > 0 and said[0][0] == "老獵人", said)
	ck.call("老獵人跟著走，村裡就看不到他", not folk.me.body.root.visible)
	w.quest.abandon()
	stay.call(0.2)
	ck.call("放棄委託他就回村，麥琪還在", w.buddies.size() == 1 and w.buddy_of("maggie") != null and folk.me.body.root.visible)
	w.quest.accept("source")
	w.quest.save()
	main._start(false, Game.quest_save.duplicate(true))
	ck.call("存檔接續後他還在", w.buddy_of("hunter") != null and w.buddies.size() == 2)
	w.remove_buddy("maggie")
	b = w.buddy_of("hunter")
	m = b.me
	_stand(at, 0.0)
	b.follow_warp(p.pos, 0.0)
	# 弓手
	e = only.call("boar", at + Vector2(0, 12), true)
	var arrows: int = m.profile.count("arrow")
	var near := 0.0
	var shots := 0
	for i in 12:
		stay.call(1.0)
		near += m.pos.distance_to(e.pos)
	shots = arrows - m.profile.count("arrow")
	ck.call("弓手放箭打中敵人", shots >= 3 and e.hp < e.max_hp, "射了 %d 箭，扣了 %d" % [shots, e.max_hp - e.hp])
	ck.call("弓手保持距離", near / 12.0 > 4.0, "平均離敵人 %.1f 公尺" % (near / 12.0))
	m.profile.set_supplies({})
	stay.call(8.0)
	ck.call("箭用完就換短劍", m.weapon_id() == "dagger")
	# 頭目不會被同伴吵醒
	m.profile.set_supplies({"arrow": 60})
	for x in w.enemies:
		x.gone = true
		x.state = "dead"
	var bear: Enemy = w.add_enemy(w.make_enemy("bear", Cave.ARENA + Vector2(0, 3.5), 0))
	_stand(Vector2(199.0 + CX, 23.0), 0.0)
	b.command("hold")
	m.pos = bear.pos + Vector2(5, -5)
	m.warp()
	b.post = m.pos
	var from := m.ground() + Vector3(0, 1.0, 0)
	w.projectiles.fire(m, Weapons.get_def("bow"), from, (bear.at() + Vector3(0, 0.9, 0) - from).normalized() * 40.0, 30.0)
	stay.call(2.0)
	var slept: bool = bear.state == "sleep" and w.boss == null
	p.pos = bear.pos + Vector2(7, -7)
	p.warp()
	stay.call(0.3)
	ck.call("同伴走近或射到睡著的頭目都不會吵醒，真人走近才會", slept and bear.woke)
	w.quest.stage = 4
	w.quest._turn_in()
	ck.call("交付之後他就離隊", w.buddy_of("hunter") == null)
	w.quest.accept("source")
	main._show_title()
	ck.call("標題畫面只有麥琪", w.buddies.size() == 1 and w.buddies[0].me.cid == "maggie")
	# 同伴打的也分砍、刺、砸，不然他們怎麼打都沒有加成。各出一下，看敵人記下的最後一下是什麼
	for q in [["dagger", "cut"], ["bow", "stab"]]:
		e = only.call("boar", at + Vector2(0, 4), false)
		m.pos = e.pos + Vector2(0, -1.4)
		m.dir = Vector2(0, 1)
		var d: Dictionary = Weapons.DEFS[q[0]]
		if d.type == "bow":
			w.projectiles.fire(m, d, Vector3(m.pos.x, e.y + 0.6, m.pos.y + 0.3), Vector3(0, 0, 30), 5.0, 0.0)
			for i in 10:
				w.projectiles.step(1.0 / 60.0)
		else:
			m.profile.active = m.profile.slots.find(q[0])
			m._hitset.clear()
			m._melee_hits(d.light[0], d)
		ck.call("同伴用%s打的算%s" % [Items.name_of(q[0]), Matchup.WAY[q[1]]], e.hp < e.max_hp and e.end_way == q[1], "「%s」" % e.end_way)
	# 練第二把武器：打倒敵人，熟練度經驗真的照兩倍進來
	var gr: Growth = p.profile.growth
	var other := "bow" if gr.main != "bow" else "dao"
	for q in [[1, 7], [9, 14]]:
		gr.of().lv = 4
		gr.of().xp = 0
		gr.of(other).lv = q[0]
		e = only.call("boar", at + Vector2(0, 9), false)
		e.xp = 7
		e.last_by = null
		w.on_enemy_killed(e, null)
		ck.call("手上這把 4 級、另一把 %d 級：7 點經驗進來 %d 點" % q, gr.of().xp == q[1], str(gr.of().xp))
	print("RESULT 通過 %d 失敗 %d" % n)

## App 圖示：了白的半身像，背景全透明（主人 2026-12-24 選的）。存成 assets/icon/ 底下的 fg.png（前景）、bg.png（底層，整張透明）、icon.png（舊手機用的整張）。
## Android 8 以後的系統會先塗黑再疊圖層，所以手機桌面上看到的是黑底
func _icon() -> void:
	var v := SubViewport.new()
	v.size = Vector2i(432, 432)
	v.own_world_3d = true
	v.transparent_bg = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.62, 0.60, 0.72)
	v.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, 0.75, 0)
	sun.light_color = Color(1.0, 0.9, 0.72)
	sun.light_energy = 1.3
	v.add_child(sun)
	var me := PlayerActor.new(main.world, PlayerProfile.new(), PlayerInput.new(), 5, "ryohaku")
	me.pos = Vector2(0, 0)
	me.yaw = 0.38
	me.dir = me.facing()
	me.hide_weapons()
	me.warp()
	v.add_child(me.body.root)
	for i in 30:
		me.present(0.033)
	var c := Camera3D.new()
	c.fov = 24.0
	v.add_child(c)
	var g := me.ground()
	c.position = g + Vector3(0, 1.36, 3.35)
	c.look_at(g + Vector3(0, 1.30, 0))
	c.make_current()
	for i in 6:
		await RenderingServer.frame_post_draw
	var fg := v.get_texture().get_image()
	fg.convert(Image.FORMAT_RGBA8)
	var bg := Image.create_empty(432, 432, false, Image.FORMAT_RGBA8)      # 不給底層的話，Godot 會塞自己的預設圖
	var full := fg.get_region(Rect2i(72, 72, 288, 288))
	full.resize(192, 192, Image.INTERPOLATE_LANCZOS)
	DirAccess.make_dir_recursive_absolute(out)
	fg.save_png(out + "/fg.png")
	bg.save_png(out + "/bg.png")
	full.save_png(out + "/icon.png")

## Android 版的聲音：程式裡用到的名稱都要有檔案，而且真的有東西播出來
func _sound() -> void:
	var n := [0, 0]
	var ck := func(name: String, ok: bool, extra = "") -> void:
		n[0 if ok else 1] += 1
		print("  %s %s  %s" % ["通過" if ok else "失敗", name, extra])
	var t0 := Time.get_ticks_msec()
	var a := NativeAudio.new()
	add_child(a)
	var ms := Time.get_ticks_msec() - t0
	var rx := RegEx.create_from_string("(?:Sfx\\.(play|at|stop|mood)\\(|\\bsnd\\(|\"sfx\", \\[)\"([a-z_0-9]+)\"[,)\\]]")
	var lack: Array = []
	var used := 0
	var dirs := ["res://src"]
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		for x in DirAccess.get_directories_at(d):
			dirs.append(d + "/" + x)
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd"):
				for m in rx.search_all(FileAccess.get_file_as_string(d + "/" + f)):
					used += 1
					var k := ("song_" if m.get_string(1) == "mood" else "") + m.get_string(2)
					if not a.has(k) and k not in lack:
						lack.append(k)
	for k in ["step_grass", "step_dirt", "step_stone", "step_wood", "step_water", "song_title", "song_forest", "song_cave", "song_battle", "song_boss", "song_win"]:
		if not a.has(k):
			lack.append(k)
	ck.call("用到的聲音都有檔案", lack.is_empty() and used > 40, "查了 %d 處，缺 %s，載入 %d 毫秒" % [used, lack, ms])
	var cap := AudioEffectCapture.new()
	AudioServer.add_bus_effect(0, cap)
	var level := func(sec: float) -> float:      # 這段時間播出來的平均音量
		cap.clear_buffer()
		await get_tree().create_timer(sec).timeout
		var b := cap.get_buffer(cap.get_frames_available())
		var e := 0.0
		for v in b:
			e += v.length_squared()
		return sqrt(e / maxf(b.size(), 1.0))
	var quiet: float = await level.call(0.5)
	a.mood("battle")
	await get_tree().create_timer(0.4).timeout
	var song: float = await level.call(1.0)
	ck.call("配樂播得出來", quiet < 0.002 and song > 0.02, "%.4f → %.4f" % [quiet, song])
	a.duck(0.0)
	await get_tree().create_timer(0.4).timeout
	ck.call("大招時配樂會壓低", await level.call(0.5) < song * 0.2)
	a.play("roar", 1.0, 1.0, -0.8, 1.0)
	await get_tree().create_timer(0.1).timeout
	cap.clear_buffer()
	await get_tree().create_timer(0.8).timeout
	var l := 0.0
	var r := 0.0
	for v in cap.get_buffer(cap.get_frames_available()):
		l += v.x * v.x
		r += v.y * v.y
	ck.call("音效會偏向來源那一側", l > 0.5 and l > r * 1.8, "左 %.1f 右 %.1f" % [l, r])
	a.stop("roar", 0.05)
	a.volume(0.0, 1.0, 1.0, 1.0)      # 收音點在靜音開關之前，量不到，直接看開關
	var off := AudioServer.is_bus_mute(0)
	a.volume(1.0, 1.0, 1.0, 1.0)
	ck.call("設定裡關掉聲音就靜音，再打開會恢復", off and not AudioServer.is_bus_mute(0))
	a.duck(1.0)
	var hit := func() -> float:      # 播一聲音效，量它的音量
		a.play("cut", 1.0, 1.0, 0.0, 0.0)
		return await level.call(0.4)
	a.volume(1.0, 0.0, 1.0, 0.0)
	await get_tree().create_timer(3.0).timeout
	var hush: float = await level.call(0.4)
	var loud: float = await hit.call()
	a.volume(1.0, 1.0, 0.0, 0.0)
	await get_tree().create_timer(3.0).timeout
	var tune: float = await level.call(0.6)
	a.volume(1.0, 0.0, 0.0, 0.0)
	await get_tree().create_timer(3.0).timeout
	var none: float = await hit.call()
	ck.call("配樂與音效的音量分開調", hush < 0.003 and loud > 0.02 and tune > 0.02 and none < 0.003, "只留音效 %.4f、播一聲 %.4f；只留配樂 %.4f；都關 %.4f" % [hush, loud, tune, none])
	a.volume(1.0, 1.0, 1.0, 1.0)
	var on := func(k: String) -> int:      # 這種聲音正在響幾個
		return a._pool.filter(func(p): return p.playing and p.stream in a._bank[k].parts).size()
	var hush_all := func() -> void:
		for p in a._pool:
			p.stop()
	hush_all.call()
	for i in 15:
		a.play("step_grass", 1.0, 1.0, 0.0, 0.0)
	ck.call("腳步不會占滿播放位置", on.call("step_grass") == NativeAudio.FEET, "15 步響 %d 個" % on.call("step_grass"))
	for i in 30:
		a.play("howl", 1.0, 0.1, 0.0, 0.0)
	var full: bool = a._pool.all(func(p): return p.playing)
	a.play("level", 1.0, 1.0, 0.0, 0.0)
	a.play("tick", 1.0, 0.01, 0.0, 0.0)
	ck.call("位置滿了，大聲的換掉小聲的，更小聲的不播", full and on.call("level") == 1 and on.call("tick") == 0)
	hush_all.call()
	Sfx._out = a
	for i in 16:
		Sfx.play("gun", 1.0, -6.0)
	var many: int = on.call("gun")
	Sfx.play("gun")
	ck.call("同一瞬間同一種聲音只響幾個，明顯更大聲的照響", many == Sfx.CROWD and on.call("gun") == many + 1, "16 個響 %d 個" % many)
	hush_all.call()
	Sfx.play("iai_break", 3.0)      # 變快就會比淡出先播完
	await get_tree().create_timer(1.0).timeout
	var faded: float = a._pool.filter(func(p): return p.stream in a._bank["iai_break"].parts)[0].volume_linear
	await get_tree().create_timer(0.5).timeout
	for i in NativeAudio.VOICES:
		a.play("level", 1.0, 1.0, 0.0, 0.0)
	await get_tree().create_timer(0.3).timeout
	ck.call("碎開聲會收尾，而且不會拖累下一個聲音", faded < 0.3 and a._pool.all(func(p): return is_equal_approx(p.volume_linear, a._bank["level"].level)), "收到 %.2f" % faded)
	hush_all.call()
	Sfx._out = null
	print("RESULT 通過 %d 失敗 %d" % n)

func _loop() -> void:
	var p: PlayerActor = main.player
	var w: GameWorld = main.world
	var q: Quest = w.quest
	var pf: PlayerProfile = p.profile
	var g: PackPage = main.pack_page
	var n := [0, 0]
	var ck := func(name: String, ok: bool, extra = "") -> void:
		n[0 if ok else 1] += 1
		print("  %s %s  %s" % ["通過" if ok else "失敗", name, extra])
	var boss := func() -> bool: return w.enemies.any(func(e): return e.boss and e.alive())
	var alive := func(kind: String) -> int: return w.enemies.filter(func(e): return e.alive() and e.kind == kind).size()
	# 開場
	ck.call("新角色只有打刀與短弓、有起始的錢", pf.count("dao") == 1 and pf.count("bow") == 1 and pf.count("sword") == 0 and pf.coin == Items.START_COIN, pf.bag)
	ck.call("還沒接委託：沒有巨熊、指向公告欄", q.contract == "" and not boss.call() and q.title() == "到公告欄接委託" and q.marker() == Vector3(Village.BOARD.x, 2.0, Village.BOARD.y))
	_stand(Village.BOARD, 0.0)
	ck.call("公告欄前面可以看委託", main._spot() == "board")
	main._act()
	main.board_page._pick("boar")
	ck.call("接下野豬委託", q.contract == "boar" and not main.board_page.visible and q.title() == "到補給處整理行囊", q.title())
	q.accept("wolf")
	ck.call("一次只能接一件", q.contract == "boar")
	# 買補給
	_stand(Village.COUNTER, 0.0)
	ck.call("補給處前面可以買東西", main._spot() == "pack")
	main._act()
	g._load_kit({"tonic": 8, "arrow": 60})
	ck.call("錢不夠就買不下去", g._cost() <= pf.coin and g._d.arrow < 60 and g._load() <= Items.CAP, "花 %d 帶 %s" % [g._cost(), g._d])
	g._load_kit({"tonic": 5, "arrow": 30})
	g._close(true)
	ck.call("付錢帶走", pf.coin == 0 and pf.count("tonic") == 5 and pf.count("arrow") == 30, "剩 %d" % pf.coin)
	pf.add("arrow", -3)
	main._act()
	g._load_kit({})
	g._close(true)
	ck.call("放回去照剩下的數量退錢，不會多退", pf.coin == 47, pf.coin)
	pf.coin = 5000
	pf.add("hide", 4)
	main._act()
	g._load_kit({"tonic": 8, "arrow": 60})
	ck.call("有錢也不能超過負重", g._load() <= Items.CAP and g._d.arrow < 60, "%d／%d %s" % [g._load(), Items.CAP, g._d])
	g._close(false)
	pf.add("hide", -4)
	ck.call("按離開不算數", pf.coin == 5000 and pf.count("tonic") == 0)
	ck.call("買武器", pf.buy("sword") and pf.count("sword") == 1 and pf.coin == 5000 - Items.GEAR.sword.price and not pf.buy("sword"))
	pf.equip("greatsword")
	ck.call("沒買的武器換不上", pf.weapon() == "dao")
	pf.buy("greatsword")
	pf.set_supplies({"tonic": 3, "arrow": 20})
	var w0 := pf.weight()
	pf.equip("greatsword")
	ck.call("換上比較重的武器，負重跟著變", pf.weight() == w0 + Items.GEAR.greatsword.w - Items.GEAR.dao.w and p.weapon_id() == "greatsword", "%d → %d" % [w0, pf.weight()])
	pf.equip_off("sword")
	ck.call("雙手武器不能拿副手", pf.off() == "" and p.off_id() == "")
	pf.equip("dao")
	pf.equip_off("sword")
	ck.call("單手武器可以拿副手，副手也算重量", pf.off() == "sword" and p.off_id() == "sword" and pf.weight() == w0 + Items.GEAR.sword.w, "%d → %d" % [w0, pf.weight()])
	pf.equip_off("")
	_stand(Vector2(Forest.path_x(-9.0), -9.0), 0.0)
	main._open_menu()
	main.menu._open_tab("weapon")
	var swap := func() -> int: return main.menu._body.get_child(-1).find_children("*", "Button", true, false).filter(func(b): return not b.disabled).size()
	var outside: int = swap.call()
	main.menu.close()
	_stand(w.forest.start, 0.0)
	main._open_menu()
	main.menu._open_tab("weapon")
	ck.call("武器只能在村裡換", swap.call() > outside, "能按的鍵：村裡 %d、野外 %d" % [swap.call(), outside])
	main.menu.close()
	q.ready = false
	# 剝取
	w.remove_buddies()
	for e in w.enemies:
		if e.kind != "boar":
			e.pos.y += 400.0
	_stand(Vector2(Forest.path_x(-9.0), -9.0), 0.0)
	await _wait(0.3)
	ck.call("出門就算出發", q.ready and q.title() == "剝取污染野豬獠牙 0/3", q.title())
	var pig = w.enemies.filter(func(e): return e.kind == "boar")[0]
	pig.pos = p.pos + Vector2(0, 1.3)
	pig.hp = 1.0
	pig.take_hit({"dmg": 50.0, "dir": Vector2(0, 0.01), "src": p})
	ck.call("打倒不會自動拿到素材", not pig.alive() and pf.loot().is_empty())
	ck.call("用哪把武器打倒，那把的熟練度才會漲", pf.growth.of("dao").xp > 0 and pf.growth.of("greatsword").xp == 0 and pf.growth.of("sword").xp == 0, "打刀 %d" % pf.growth.of("dao").xp)
	await _wait(1.5)
	ck.call("屍體旁邊可以剝", w.corpse_near(p) == pig, pig.pos.distance_to(p.pos))
	main.input.use = 0.2
	await _wait(0.5)
	ck.call("剝取中", p.state == "carve")
	main.input.move = Vector2(0, -1)
	Input.action_press("ui_down")
	main.touch._stick_v = Vector2(0, 1)
	await _wait(0.4)
	main.touch._stick_v = Vector2.ZERO
	Input.action_release("ui_down")
	ck.call("中途走開就沒有", p.state != "carve" and pf.count("tusk") == 0 and pig.cuts == 0, p.state)
	_stand(pig.pos + Vector2(0, -1.3), 0.0)
	await _wait(0.2)
	main.input.use = 0.2
	await _wait(0.6)
	p.take_hit({"dmg": 5.0, "dir": Vector2(0, 1), "src": pig})
	await _wait(PlayerActor.CARVE_T)
	ck.call("剝取中被打就中斷", pig.cuts == 0 and pf.count("tusk") == 0, p.state)
	_stand(pig.pos + Vector2(0, -1.3), 0.0)
	await _wait(0.2)
	main.input.use = 0.2
	await _wait(PlayerActor.CARVE_T + 0.4)
	ck.call("第一刀是驗證部位", pf.count("tusk") == 1 and pig.cuts == 1, pf.loot())
	main.input.use = 0.2
	await _wait(PlayerActor.CARVE_T + 0.4)
	ck.call("第二刀是皮，剝完就沒了", pig.cuts == 2 and pig.next_cut().is_empty() and w.corpse_near(p) == null, pf.loot())
	# 超重
	await _wait(1.0)
	var light := p.spd
	ck.call("沒超重時不受影響", not p.heavy() and light == 0.0)
	pf.add("hide", 10)
	ck.call("撿太多會超重", p.heavy() and pf.over() > 0.0, "%d／%d" % [pf.weight(), Items.CAP])
	_stand(Vector2(Forest.path_x(-12.0), -14.0), 0.0)
	main.touch._stick_v = Vector2(0, -1)
	await _wait(0.6)
	ck.call("超重跑不快", p.spd < PlayerActor.RUN_SPEED * 0.89 and p.spd > 1.0, "%.2f" % p.spd)
	main.touch._stick_v = Vector2.ZERO
	pf.add("hide", -pf.count("hide"))
	# 存檔接續
	var coin := pf.coin
	pf.growth.gain("dao", 6090)      # 剛好 30 級，核心這時候才開放
	pf.growth.choose(1)
	pf.growth.plan(0)
	pf.equip_off("dagger" if pf.owns("dagger") else "sword")
	var kept: Array = [pf.growth.lv(), pf.growth.job(), pf.off(), pf.growth.core(), pf.growth.slots().duplicate(), pf.growth.left()]
	q.save()
	Game.quest_save = {}
	Game.load_all()
	main._start(false, Game.quest_save)
	w.remove_buddies()
	p = main.player
	pf = p.profile
	await _wait(0.2)
	ck.call("讀檔後委託、錢、素材、補給都在", q.contract == "boar" and pf.coin == coin and pf.count("tusk") == 1 and pf.count("tonic") == 3, "%s %d %s" % [q.contract, pf.coin, pf.loot()])
	ck.call("讀檔後打倒的不會復活", alive.call("boar") == 4 and w.dead_ids.size() == 1, alive.call("boar"))
	var back: Array = [pf.growth.lv(), pf.growth.job(), pf.off(), pf.growth.core(), pf.growth.slots(), pf.growth.left()]
	ck.call("讀檔後熟練度、職業、副手、核心、帶的招、剩下的點數都在", kept[0] == 30 and kept[1] == 1 and kept[3] == "triple" and back == kept, back)
	# 倒下
	pf.add("tusk", 4)
	_stand(w.forest.camp + Vector2(1.5, 0), 0.0)
	await _wait(0.2)
	_stand(Vector2(Forest.path_x(-9.0), -9.0), 0.0)
	pf.add("tonic", -2)
	_fall(p)
	await _wait(2.2)
	ck.call("倒下掉一半素材，零頭算掉", pf.count("tusk") == 2 and q.lost.get("tusk", 0) == 3 and main.page_kind == "over", q.lost)
	main._retry(true)
	await _wait(1.2)
	ck.call("回村休養：人在村裡、野獸補上、補給不補", Village.inside(p.pos) and p.alive() and alive.call("boar") == 5 and pf.count("tonic") == 1 and w.dead_ids.is_empty(), "%s 蜜鹽角 %d" % [p.pos, pf.count("tonic")])
	_stand(Forest.CAMP2, 0.0)
	await _wait(0.3)
	ck.call("在野外點過營火", q.camped, q.checkpoint)
	_fall(p)
	await _wait(2.2)
	main._retry(false)
	await _wait(1.2)
	ck.call("回到營火", p.pos.distance_to(Forest.CAMP2) < 4.0 and p.alive(), p.pos)
	# 在營火旁站著不動三秒：I、II 級治好，III 級穩住，生命不會補
	p.wounds.put("bleed", Wounds.MID)
	p.wounds.put("head", Wounds.SMALL)
	p.wounds.put("bone", Wounds.GRAVE)
	p.hp = 40.0
	await _wait(1.5)
	ck.call("營火旁還沒站滿三秒，傷還在", p.wounds.all().size() == 3, p.wounds.all())
	await _wait(2.0)
	ck.call("營火旁休息：I、II 級好了，III 級穩住，生命沒有補", p.wounds.all().keys() == ["bone"] and p.wounds.held("bone") and p.hp <= 41.0, "%s 生命 %.0f" % [p.wounds.all(), p.hp])
	await _wait(3.5)
	ck.call("穩住以後繼續站著，不會一直重來", p.wounds.all().keys() == ["bone"] and q._rest == 0.0, "%s %.1f" % [p.wounds.all(), q._rest])
	# 出門夠久再回村
	w.dead_ids.append(1)
	q._away = Quest.AWAY + 1.0
	_stand(w.forest.start, 0.0)
	await _wait(0.3)
	ck.call("出門夠久再回村，野獸補上、營火重算", w.dead_ids.is_empty() and not q.camped)
	ck.call("走回村裡，傷都治好了", p.wounds.all().is_empty(), p.wounds.all())
	# 交付
	pf.bag["tusk"] = 4
	coin = pf.coin
	ck.call("數量夠了就指向守望屋", q.met() and q.title() == "回獵場守望屋交付", q.title())
	_stand(Vector2(Forest.HOUSE.x - 3.4, Forest.HOUSE.y - 0.7), 0.0)
	await _wait(1.2)
	ck.call("交付：收走三份、留下多的、拿到報酬", q.contract == "" and pf.count("tusk") == 1 and pf.coin == coin + Contracts.DEFS.boar.pay and main.page_kind == "over", "%d → %d" % [coin, pf.coin])
	main._resume_play()
	ck.call("交付後可以直接接下一件", main.page_kind == "" and main.playing and q.title() == "到公告欄接委託", q.title())
	coin = pf.coin
	ck.call("賣掉多的", pf.sell("tusk", 9) == Items.LOOT.tusk.sell and pf.coin == coin + Items.LOOT.tusk.sell and pf.count("tusk") == 0)
	# 主線
	# 礦坑裡的蝙蝠：掉到地上也剝得到
	q.accept("bat")
	w.remove_buddies()
	pf.set_supplies({})
	for i in 4:
		var bat = w.enemies.filter(func(e): return e.alive() and e.kind == "bat")[0]
		for e in w.enemies:
			if e != bat and e.alive():      # 其他敵人移遠，免得一直來打斷
				e.pos = Vector2(171.5 + CX, 5.0) if bat.pos.distance_to(Vector2(171.5 + CX, 5.0)) > 25.0 else Vector2(216.0 + CX, -5.0)
				e.set_state("roam")
		_stand(bat.pos + Vector2(0, 0.9), PI)
		bat.hp = 1.0
		bat.take_hit({"dmg": 50.0, "dir": Vector2(0, -0.01), "src": p})
		await _wait(1.6)
		p.hp = pf.max_hp()
		main.input.use = 0.2
		await _wait(PlayerActor.CARVE_T + 0.4)
	ck.call("礦坑委託：四隻蝙蝠都剝得到", q.met() and q.ready and pf.count("wing") == 4, "%s %s" % [pf.loot(), q.title()])
	ck.call("在礦坑裡指向出口", q.marker() == Vector3(Cave.EXIT.x, 1.5, Cave.EXIT.y), q.marker())
	_stand(w.forest.start, 0.0)
	q.abandon()
	q.accept("source")
	ck.call("主線才有巨熊", boss.call())
	q.stage = 3
	var bear = w.enemies.filter(func(e): return e.boss)[0]
	bear.hp = 1.0
	bear.take_hit({"dmg": 500.0, "dir": Vector2(0, 0.01), "src": p})
	ck.call("打倒巨熊之後還要剝取", q.stage == 4 and not q.met() and q.title() == "剝取巨熊的爪牙與結晶核", q.title())
	for i in 2:
		w.carve(p, bear)
	ck.call("爪牙與結晶核都到手才能回報", q.met() and pf.count("claw") == 1 and pf.count("core") == 1 and not bear.next_cut().is_empty(), pf.loot())
	pf.drop_half()
	ck.call("倒下不會弄丟爪牙與結晶核", pf.count("claw") == 1 and pf.count("core") == 1)
	q.abandon()
	ck.call("放棄委託：回到沒接的狀態", q.contract == "" and not boss.call())
	# 站著不動也會被野豬打：貼近時、野豬背後就是村牆時
	var hx := Forest.path_x(-9.0)
	for c in [["野豬貼近時會出手", Vector2(hx, -9.0), Vector2(0, 4.0)], ["野豬退不了時也會出手", Vector2(hx - 6.0, Village.wall_z(hx - 6.0) + 4.6), Vector2(0, -3.0)]]:
		_solo()
		_stand(c[1], 0.0)
		p.hp = pf.max_hp()
		var b := w.add_enemy(w.make_enemy("boar", c[1] + c[2], 0))
		b.set_state("stalk")
		b.cd = 0.5
		var t0 := w.time
		while w.time - t0 < 14.0 and p.hp >= pf.max_hp():
			await get_tree().process_frame
		ck.call(c[0], p.hp < pf.max_hp(), "%.1f 秒，野豬在 %s %s" % [w.time - t0, b.pos, b.state])
	# 舊存檔
	var old := PlayerProfile.hero()
	old.from_dict({"level": 3, "bag": {"sword": 1, "musket": 1, "dao": 1, "bow": 1, "tusk": 5, "bandage": 2}, "slots": ["sword", "musket"]})
	ck.call("0.8 的存檔：武器保留、戰利品換成錢、步槍與繃帶照價退錢", old.count("musket") == 0 and old.owns("sword") and old.loot().is_empty() and old.coin == Items.START_COIN + 5 * Items.LOOT.tusk.sell + Items.REFUND.musket + 2 * Items.REFUND.bandage and old.weapon() == "sword" and old.growth.lv("sword") == 3 and old.growth.lv("bow") == 1, "%d 主武器 %s" % [old.coin, old.weapon()])
	old = PlayerProfile.hero()
	old.from_dict({"level": 9, "xp": 40, "attr_pts": 2, "attrs": {"vit": 3, "end": 1, "str": 4, "dex": 0}, "skill_pts": 3, "skills": {"iai": 1}, "bag": {"dao": 1, "bow": 1, "crossbow": 1, "bolt": 7, "shield": 1, "arrow": 12, "pelt": 2}, "coin": 300, "slots": ["dao", "crossbow"], "active": 1, "shield_on": true})
	ck.call("0.10 的存檔：等級、屬性、錢、背包都在，弩與弩箭退錢", old.level == 9 and old.attrs.str == 4 and old.attrs.spi == 0 and old.attr_pts == 2 and old.count("arrow") == 12 and old.count("pelt") == 2 and old.coin == 300 + Items.REFUND.crossbow + 7 * Items.REFUND.bolt, old.coin)
	ck.call("0.10 的存檔：拿著弩就改拿另一把，熟練度從角色等級開始；刀拿盾放不出招，盾先收著", old.weapon() == "dao" and old.off() == "" and old.owns("shield") and old.growth.slots()[0] == "iai" and old.growth.lv("dao") == 9 and old.growth.left("dao") == 8 and old.old, "%s＋%s 熟練度 %d" % [old.weapon(), old.off(), old.growth.lv("dao")])
	old = PlayerProfile.hero()
	old.from_dict({"level": 5, "bag": {"musket": 1, "crossbow": 1}, "coin": 0, "slots": ["musket", "crossbow"]})
	ck.call("只帶步槍與弩的存檔：拿回起始的打刀，不會空手，熟練度算在刀上", old.weapon() == "dao" and old.owns("dao") and old.growth.lv("dao") == 5 and old.coin == Items.REFUND.musket + Items.REFUND.crossbow, "%s %d" % [old.weapon(), old.growth.lv("dao")])
	q.from_dict({"stage": 2, "count": 3, "x": 0.0, "z": -34.0})
	ck.call("0.8 的委託進度接成主線", q.contract == "source" and q.stage == 2)
	print("RESULT 通過 %d 失敗 %d" % n)

## 每一頁在各種手機尺寸都要放得下，加上幾個跨頁的行為
## 這一塊裡第一個能捲的框
func _roll(c: Node) -> ScrollContainer:
	return c.find_children("*", "ScrollContainer", true, false).filter(func(k): return k.is_visible_in_tree())[0]

func _pages() -> void:
	var p = main.player
	var w: GameWorld = main.world
	var pf: PlayerProfile = p.profile
	var g := pf.growth
	var n := [0, 0]
	var ck := func(name: String, ok: bool, extra = "") -> void:
		n[0 if ok else 1] += 1
		print("  %s %s  %s" % ["通過" if ok else "失敗", name, extra])
	for q in [[60, 60.0, PixelView.AUTO_MAX], [30, 30.0, PixelView.AUTO_MAX], [60, 30.0, PixelView.AUTO_MIN], [30, 15.0, PixelView.AUTO_MIN], [30, 25.0, 600.0], [120, 120.0, PixelView.AUTO_MAX], [120, 50.0, 600.0]]:      # 自動畫質：跑得到上限就慢慢升，跑不到才降
		var v := PixelView.new()
		v.fit(Vector2(2400, 1080))
		Game.settings.cap = q[0]
		for i in 200:
			v.auto_tune(q[1], 1.0)
		ck.call("自動畫質：上限 %d、實際 %d" % [q[0], q[1]], absf(v.auto_px - q[2]) < 70.0, "%d 行" % v.auto_px)
		v.free()
	Game.settings.cap = Game.DEFAULTS.cap
	for k in Items.GEAR:
		pf.bag[k] = 1
	for k in Items.LOOT:
		pf.bag[k] = 12
	for k in Items.PACK:
		pf.bag[k] = Items.PACK[k].max
	pf.coin = 987654
	Game.settings.pack = {"tonic": 5}
	g.pick("sword")
	g.of().lv = 40
	g.choose(1)
	pf.equip_off("shield")
	for k in [1, 2, 0]:      # 三組配點都用過，按鈕上才都有職業名稱
		g.use_set(k)
	Game.settings.landscape = false
	var show := {
		"標題": func(): Game.quest_save = {}; main._show_title(),
		"標題 有進度": func(): Game.quest_save = {"contract": "boar"}; main._show_title(); Game.quest_save = {},
		"結算": func(): main._start(false); w.quest.last = {"name": Contracts.DEFS.source.name, "pay": 450}; main._show_over(true),
		"倒下": func():
			main._start(false)
			w.quest.camped = true
			w.quest.lost = Items.LOOT.duplicate()
			for k in Items.LOOT:
				w.quest.lost[k] = 12
			main._show_over(false),
		"連線": func(): main._show_net(),
		"選角色": func(): main._show_heroes(main._show_title, main._show_title, "開始冒險", false, "K2"),
		"選角色 多人": func(): main._show_heroes(main._show_net, main._show_net, "選好了", true),
	}
	for t in ["bag", "map", "weapon", "attr", "set"]:
		show["選單 " + t] = func(): main._open_menu(); main.menu._open_tab(t)
	show["選單 鍵盤"] = func(): main._open_menu(); main.menu._open_tab("set"); main.menu._show_keys(true)
	show["調整按鍵"] = func(): main._start(false); main.touch.start_edit()
	for q in [["通用", "common", false, -1], ["職業", "job", false, -1], ["職業卡", "job", true, -1], ["先看看", "job", false, 0], ["確認換職業", "job", true, -2]]:
		show["技能 " + q[0]] = func():
			main._open_menu()
			main.menu._open_tab("skill")
			var s: SkillPage = main.menu.skill
			s.tab = q[1]
			s.cards = q[2]
			s.peek = maxi(-1, q[3])
			s.ask = "job:0" if q[3] == -2 else ""
			s.refresh()
	for t in ["work", "crew"]:
		show["公告欄 " + t] = func(): main.board_page.open(pf, "boar" if t == "crew" else "", main._fs); main.board_page.tab = t; main.board_page._build()
	show["公告欄 已接"] = func(): main.board_page.open(pf, "source", main._fs)
	show["搭船"] = func(): main._open_boat()
	show["月霞 地圖"] = func():      # 驛站全發現，清單最長
		main.first_map = "tsukika"
		main._start(false)
		main.first_map = "hunt"
		for q in w.land.posts():
			pf.atlas.mark("tsukika", "post", q[0])
		main._open_menu("map")
	show["月霞 紮營組"] = func(): pf.bag.kit = 1; main._open_menu("bag"); main.menu.picked = "kit"; main.menu._refresh()
	show["月霞 公告欄"] = func(): main.board_page.open(pf, "", main._fs)
	show["月霞 搭船"] = func(): main._open_boat()
	for t in ["pack", "gear", "sell"]:
		show["補給處 " + t] = func(): main.pack_page.open(pf, main._fs); main.pack_page.tab = t; main.pack_page._build()
	# 更新視窗蓋在標題上：每一種狀態都用最長的字。放最後，因為回到標題之後選單就打不開了
	var up: UpdatePage = main.update_page
	up._version = "v10.10.10"
	up._bytes = 23680928
	var over_title := func(f: Callable): up.state = ""; main._show_title(); f.call()
	show["標題 載入中"] = over_title.bind(func(): main.loader.done = false; main._show_title(); main.loader.done = true)
	show["更新視窗 遊戲內"] = over_title.bind(func(): up._kind = "pack"; up.offer())
	show["更新視窗 重新安裝"] = over_title.bind(func(): up._kind = "apk"; up.offer())
	show["更新視窗 下載中"] = over_title.bind(func(): up.set_state("loading", "更新中", ""); up._on_progress(23000000, 23680928))
	show["更新視窗 失敗"] = over_title.bind(func(): up._on_finished("存不進去，空間可能不夠"))
	var pics := DisplayServer.get_name() != "headless"      # 有畫面時只拍現在這個大小
	for s in ([[get_tree().root.size.x, get_tree().root.size.y]] if pics else FitCheck.SIZES):
		get_tree().root.size = Vector2i(s[0], s[1])
		await get_tree().process_frame
		var no: Array = []
		if main._area != Vector2(s[0], s[1]):
			no.append("版面沒有跟著變：%s" % main._area)
		for k in show:
			main.menu.visible = false
			main.board_page.visible = false
			main.pack_page.visible = false
			main._clear_page()
			show[k].call()
			for i in 3:
				await get_tree().process_frame
			for e in FitCheck.bad(main.ui, main._area):
				no.append("%s：%s" % [k, e])
			if not pics and s in [[1080, 2400], [2400, 1080], [915, 412]]:      # 能捲的地方，手指從哪裡拖都要捲得動
				for e in FitCheck.drags(main.ui):
					no.append("%s：%s" % [k, e])
			if pics:
				await _wait(0.2)
				await _save("pages_%s" % k.replace(" ", "_"))
		up.state = ""
		main.menu.visible = false
		main.pack_page.visible = false
		main.board_page.visible = false
		main._start(false)
		await get_tree().process_frame
		for k in main.touch._btn:
			var b: Dictionary = main.touch._btn[k]
			if not Rect2(Vector2.ZERO, main._area).grow(-b.r).has_point(b.c):
				no.append("按鍵 %s 超出畫面" % k)
		var h = main.hud      # 同伴貼著鏡頭站，名字飄到血條上就不寫；飄到畫面中間照寫
		if h._life_end <= 0.0 or not h._on_status(Vector2(h._life_end, h.fs * 1.5)) or h._on_status(main._area * Vector2(0.5, 0.4)):
			no.append("同伴的名字會疊在血條上（血條到 %d）" % h._life_end)
		no.append_array(FitCheck.words(main))
		no.append_array(FitCheck.labels(main))
		no.append_array(FitCheck.floats(main))
		if pics:      # 戰鬥畫面上的字：提示加台詞、公告、地名
			for i in 3:
				main.hud.hint = Coach.TIPS.point[0] if i == 0 else ""
				main.hud._say = [Companions.DEFS.hunter.name, Companions.DEFS.hunter.say.start]
				main.hud._title = "針葉林獵場"
				main.hud._title_t = 2.0 if i == 2 else 0.0
				main.hud._banner_t = 99.0 if i == 1 else 0.0
				main.hud._banner = "雙手劍熟練度 120　可用技能點 100"
				main.hud._say_t = 99.0 if i == 0 else 0.0
				p.buffs = {"hard": 9.0, "read": 9.0} if i == 1 else {}
				main.coach.text = main.hud.hint
				main.coach._now = "point"
				main.coach._t = 0.0
				await _wait(0.4)
				await _save("pages_場上_%d" % i)
			main.hud.reset()
			main.coach.reset()
		main._code = ""
		main._show_net()
		await get_tree().process_frame
		for d in "407":
			main.page.find_children("*", "Button", true, false).filter(func(b): return b.text == d)[0].pressed.emit()
		for i in 2:
			await get_tree().process_frame
		if not main.page.find_children("*", "Label", true, false).any(func(l): return l.text.contains("4 0 7 _")):
			no.append("連線：看不到輸入的代碼")
		main._start(false)
		ck.call("%d×%d（字級 %d、寬 %.1f 字）" % [s[0], s[1], main._fs, main._area.x / main._fs], no.is_empty(), "\n        ".join(no))
	if not pics:
		await _turned(ck, show)
		await _flow(ck)
		await _prefs(ck)
		load("res://tools/warm_cases.gd").run(self, ck)
	print("RESULT 通過 %d 失敗 %d" % n)

## 面板開著的時候轉方向、開合摺疊機：要跟著重排
func _turned(ck: Callable, show: Dictionary) -> void:
	for q in [[1080, 2400, 2400, 1080], [2400, 1080, 1080, 2400], [2208, 1840, 2400, 1080], [1840, 2208, 1080, 2400], [2560, 1600, 1600, 2560]]:
		var no: Array = []
		for k in show:
			get_tree().root.size = Vector2i(q[0], q[1])
			await get_tree().process_frame
			main.menu.visible = false
			main.board_page.visible = false
			main.pack_page.visible = false
			main._clear_page()
			show[k].call()
			for i in 2:
				await get_tree().process_frame
			get_tree().root.size = Vector2i(q[2], q[3])
			for i in 3:
				await get_tree().process_frame
			for e in FitCheck.bad(main.ui, main._area):
				no.append("%s：%s" % [k, e])
		ck.call("開著時 %d×%d 變成 %d×%d" % q, no.is_empty(), "\n        ".join(no.slice(0, 12)))
	main.menu.visible = false
	main.board_page.visible = false
	main.pack_page.visible = false
	# 橫拿時調過按鍵，轉成直拿不能互相壓到，轉回來也還要在調過的地方；直拿另外調
	var size := func(x: int, y: int) -> void:
		get_tree().root.size = Vector2i(x, y)
		for i in 2:
			await get_tree().process_frame
	var t: TouchControls = main.touch
	Game.settings.layout = {}
	await size.call(1080, 2400)
	var plain: Vector2 = t._btn.attack.c
	await size.call(2400, 1080)
	t._store("attack", Vector2(1500, 500), 1.5)
	t._store("stick", Vector2(900, 700), 1.0)
	await size.call(1080, 2400)
	var clash: Array = FitCheck.labels(main)
	var same: bool = t._btn.attack.c == plain
	t._store("attack", plain + Vector2(-60, -20), 1.0)
	await size.call(2400, 1080)
	var back: bool = t._btn.attack.c.distance_to(Vector2(1500, 500)) < 1.0 and t._stick_c.distance_to(Vector2(900, 700)) < 1.0
	t._reset_layout()
	var fresh: bool = t._placed("attack").is_empty()
	await size.call(1080, 2400)
	var other: bool = t._btn.attack.c.distance_to(plain + Vector2(-60, -20)) < 1.0
	Game.settings.layout = {}
	t.layout(main._area, main._fs)
	ck.call("自訂的按鍵位置直拿橫拿分開記", clash.is_empty() and same and back and fresh and other, "轉直拿 %s、位置沒動 %s、轉回來 %s、重設 %s、直拿的還在 %s" % [clash.slice(0, 3), same, back, fresh, other])

## 設定：調整按鍵的每個功能、改鍵盤按鍵、存讀檔
func _prefs(ck: Callable) -> void:
	var t: TouchControls = main.touch
	var snap := func() -> Dictionary:
		var d := {}
		for k in ["stick"] + t._btn.keys():
			d[k] = [t._center_of(k), t._radius_of(k)]
		return d
	var alike := func(a: Dictionary, b: Dictionary) -> bool: return a.keys().all(func(k): return a[k][0].distance_to(b[k][0]) < 1.0 and absf(a[k][1] - b[k][1]) < 0.5)
	for s in [[2400, 1080], [1080, 2400], [915, 412], [1840, 2208]]:
		get_tree().root.size = Vector2i(s[0], s[1])
		await get_tree().process_frame
		Game.settings.layout = {}
		main._start(false)
		t._place()
		t.start_edit()
		for i in 2:
			await get_tree().process_frame
		var at := "%d×%d " % s
		var old: Dictionary = snap.call()
		ck.call(at + "預設的按鍵沒有互相疊到，也沒有被上方按鈕蓋住", t._clash().is_empty() and old.values().all(func(e): return e[0].y - e[1] > t._bar.get_rect().end.y or absf(e[0].x - t._area.x / 2) - e[1] > t._bar.size.x / 2), t._clash())
		var tap := func(p: Vector2, to = null) -> void:
			t._edit_pointer(0, true, p)
			if to != null:
				t._store(t._sel, to + t._grab, t._scale_of(t._sel))
			t._edit_pointer(0, false, p)
		tap.call(old.roll[0])
		t._ask_swap()
		tap.call(old.jump[0])
		var now: Dictionary = snap.call()
		ck.call(at + "對調：翻滾和跳躍換位置", now.roll[0].distance_to(old.jump[0]) < 1.0 and now.jump[0].distance_to(old.roll[0]) < 1.0 and absf(now.roll[1] - old.jump[1]) < 0.5, "")
		t._reset_one()
		ck.call(at + "還原這顆：只還原選到的", t._center_of("roll").distance_to(old.roll[0]) < 1.0 and t._center_of("jump").distance_to(old.roll[0]) < 1.0 and not t._clash().is_empty())
		t._reset_layout()
		ck.call(at + "全部重設", alike.call(old, snap.call()))
		t._mirror()
		ck.call(at + "左右相反：每顆都翻過去，沒有疊到", absf(t._stick_c.x - (t._area.x - old.stick[0].x)) < 1.0 and absf(t._btn.attack.c.x - (t._area.x - old.attack[0].x)) < 1.0 and t._clash().is_empty(), t._clash())
		t._mirror()
		ck.call(at + "再翻一次就回來", alike.call(old, snap.call()))
		tap.call(old.attack[0], Vector2(-500, 99999))
		t._size.value = 180
		var inside := Rect2(Vector2.ZERO, t._area).grow(0.5).encloses(Rect2(t._btn.attack.c - Vector2.ONE * t._btn.attack.r, Vector2.ONE * t._btn.attack.r * 2))
		ck.call(at + "拖出畫面、放到最大，整顆還在畫面裡", inside and absf(t._btn.attack.r / old.attack[1] - 1.8) < 0.01, t._btn.attack)
		tap.call(t._btn.attack.c, Vector2(t._area.x / 2, 20))
		ck.call(at + "拖不進上方按鈕底下", t._btn.attack.c.y - t._btn.attack.r > t._bar.get_rect().end.y - 1.0, t._btn.attack)
		Game.tune("key_alpha", 50)
		var faint: float = t._keys.modulate.a
		t._cancel_edit()
		ck.call(at + "取消：位置與濃淡都回到調整前", alike.call(old, snap.call()) and is_equal_approx(faint, 0.5) and is_equal_approx(t._keys.modulate.a, 1.0) and not t.editing and t.enabled)
	# 手機沒有替補的字型，缺的字會變成方框
	var gone := Array((Charset.ALL + Charset.ASCII).split("")).filter(func(c): return not UiTheme.font.has_char(c.unicode_at(0)))
	ck.call("遊戲用到的字，字型裡都有", gone.is_empty(), "缺 %s，重跑 tools/art/serif_font.py" % "".join(gone) if not gone.is_empty() else "")
	# 鍵盤
	var key := func(code: int, on: bool) -> void:
		var e := InputEventKey.new()
		e.keycode = code
		e.pressed = on
		get_viewport().push_input(e)
		main.screen.push_input(e.duplicate())
	main._open_menu()
	main.menu._open_tab("set")
	main.menu._show_keys(true)
	main.menu._wait_key = "attack"
	key.call(KEY_K, true)
	key.call(KEY_K, false)
	ck.call("改鍵盤：攻擊改成 K，原本用 K 的格擋換到 J", KeyMap.code("attack") == KEY_K and KeyMap.code("block") == KEY_J and main.menu._wait_key == "", Game.settings["keys"])
	main.menu.close()
	t._key(KEY_K, true)
	ck.call("改完按 K 就是攻擊", main.input.attack and not main.input.block)
	t._key(KEY_K, false)
	Game.settings["keys"] = {"attack": "壞掉", "jump": -3}
	ck.call("鍵盤設定壞掉就用預設", KeyMap.code("attack") == KEY_J and KeyMap.code("jump") == KEY_SPACE)
	Game.settings["keys"] = {}
	# 存讀檔與範圍
	Game.tune("vol_music", 35)
	Game.tune("cam_dist", 130)
	ck.call("鏡頭距離馬上生效", is_equal_approx(main.cam.dist, FollowCamera.DIST * 1.3), main.cam.dist)
	Game.save_all()
	Game.settings.vol_music = 100
	Game.load_all()
	ck.call("音量存得起來", int(Game.settings.vol_music) == 35, Game.settings.vol_music)
	Game.settings.vol_sfx = 99999
	ck.call("超出範圍的數值會收回來", is_equal_approx(Game.ratio("vol_sfx"), 1.0))
	Game.settings.layout = {"attack": [0.5, 0.5, 1.0]}
	Game.reset_settings()
	ck.call("設定改回預設：音量與鏡頭還原，按鍵位置留著", Game.settings.vol_music == 100 and Game.settings.vol_sfx == 100 and is_equal_approx(main.cam.dist, FollowCamera.DIST) and Game.settings.layout.has("attack"))
	Game.settings.layout = {}
	await load("res://tools/setting_cases.gd").run(self, ck)      # 用 load：畫面比對會拿這支去跑舊版，舊版沒有這些類別，寫在這裡會編譯不過

## 跨頁的行為：升級、重置、回標題
func _flow(ck: Callable) -> void:
	var p = main.player
	var w: GameWorld = main.world
	var pf: PlayerProfile = p.profile
	var g := pf.growth
	var says := func(t: String) -> bool: return main.menu.find_children("*", "Label", true, false).any(func(l): return l.is_visible_in_tree() and l.text.contains(t))
	var push := func(t: String) -> bool:
		for b in main.menu.find_children("*", "Button", true, false):
			if b.is_visible_in_tree() and b.text.begins_with(t):
				b.pressed.emit()
				return true
		return false
	get_tree().root.size = Vector2i(2400, 1080)
	Game.reset_progress()
	main._start(false)
	await get_tree().process_frame
	# 一次升好幾級：說的點數要和手上的一樣，兩種升級都要看得到
	var e = w.make_enemy("boar", Vector2.ZERO, 900)
	e.xp = 3000
	var said: Array = []
	w.on_enemy_killed(e, p)
	for i in 300:
		await get_tree().process_frame
		if main.hud._banner_t > 0.0 and not main.hud._banner in said:
			said.append(main.hud._banner)
	ck.call("一次升好幾級，屬性點與技能點都說對", pf.level > 2 and g.lv() > 2 and said.any(func(t): return t.contains("屬性點 %d" % pf.attr_pts)) and said.any(func(t): return t.contains("技能點 %d" % g.left())), said)
	e.root().queue_free()
	# 開著技能頁、武器頁時升級（連線時世界不會停）：頁面上的數字要跟著變
	for t in ["skill", "weapon"]:
		main._open_menu()
		main.menu._open_tab(t)
		await get_tree().process_frame
		g.gain("dao", 4000)
		for i in 3:
			await get_tree().process_frame
		ck.call("開著%s頁時升級，數字會更新" % ("技能" if t == "skill" else "武器"), says.call("剩 %d 點" % g.left() if t == "skill" else "熟練度 %d" % g.lv()), "熟練度 %d、剩 %d 點" % [g.lv(), g.left()])
		main.menu.close()
	# 重置要問過才做
	main._open_menu()
	main.menu._open_tab("set")
	await get_tree().process_frame
	var had := pf.level
	push.call("重置進度")
	await get_tree().process_frame
	var kept: bool = pf.level == had
	var no: bool = push.call("不要")
	await get_tree().process_frame
	push.call("重置進度")
	await get_tree().process_frame
	push.call("全部歸零")
	await get_tree().process_frame
	ck.call("重置進度要再確認一次", kept and no and pf.level == 1 and g.lv() == 1, "按一下之後 %d 級、確認之後 %d 級" % [had if kept else 1, pf.level])
	main.menu.close()
	# 重置之後委託也要歸零，不能又被寫回存檔
	main._start(false)
	w.quest.accept("boar")
	w.quest.count = 2
	w.quest.save()
	main._open_menu()
	main.menu._open_tab("set")
	await get_tree().process_frame
	push.call("重置進度")
	push.call("全部歸零")
	for i in 3:
		await get_tree().process_frame
	ck.call("重置之後回到標題，委託也歸零", main.page_kind == "title" and Game.quest_save.is_empty() and not main.menu.visible, "在 %s、存檔裡的委託 %s" % [main.page_kind if main.page != null else "遊戲中", Game.quest_save.get("contract", "沒有")])
	main.menu.close()
	# 別的事情讓頁面重畫時（連線時隊友打倒敵人也會），捲到哪裡、問到一半的都要留著
	main._start(false)
	for k in Items.LOOT:
		pf.bag[k] = 9
	main._open_menu()
	for t in ["bag", "attr", "set"]:
		main.menu._open_tab(t)
		for i in 2:
			await get_tree().process_frame
		_roll(main.menu._body).scroll_vertical = 90
		if t == "set":
			push.call("重置進度")
		await get_tree().process_frame
		var at: int = _roll(main.menu._body).scroll_vertical
		var fly: Array = await FitCheck.steady(main.menu, pf.changed.emit)
		ck.call("%s頁重畫時一格都沒有閃到最上面" % {"bag": "背包", "attr": "能力", "set": "設定"}[t], fly.is_empty(), "%s" % [fly])
		var now: int = _roll(main.menu._body).scroll_vertical
		ck.call("%s頁重畫之後停在原來的地方" % {"bag": "背包", "attr": "能力", "set": "設定"}[t], at == now and (t == "attr" or at > 0) and (t != "set" or push.call("不要")), "%d → %d" % [at, now])
	main.menu.close()
	# 補給處買賣之後重畫，也要停在原來的地方
	main.pack_page.open(pf, main._fs)
	for t in ["pack", "gear", "sell"]:
		main.pack_page.tab = t
		main.pack_page._build()
		for i in 3:
			await get_tree().process_frame
		main.pack_page.body.get_parent().scroll_vertical = 50
		await get_tree().process_frame
		var fly: Array = await FitCheck.steady(main.pack_page, func(): main.pack_page._build(); main.pack_page._build())
		ck.call("補給處 %s 重畫時停在原來的地方" % t, fly.is_empty(), "%s" % [fly])
	main.pack_page.visible = false
	# 帶著魔眼、剛受重擊就回標題
	p.eye_on = true
	p.rig_flash = 1.0
	main.hud.hurt = 1.0
	w.punch = 1.0
	w.shake = 1.0
	main._show_title()
	for i in 2:
		await get_tree().process_frame
	ck.call("回標題時魔眼、受傷、震動的畫面都收掉", not p.eye_on and p.rig_flash <= 0.0 and main.hud.hurt <= 0.0 and w.punch <= 0.0 and w.shake <= 0.0, "魔眼 %s 閃白 %.1f 泛紅 %.1f 色散 %.1f 震動 %.1f" % [p.eye_on, p.rig_flash, main.hud.hurt, w.punch, w.shake])
	# 連線時世界不會停：開著面板遇到升級、結算、回標題、重新開始
	NetTransport.fake = true
	main.net.host()
	main._start(true)
	for i in 5:
		await get_tree().process_frame
	main._open_menu()
	main.menu._open_tab("skill")
	main.hud._news.clear()
	main.hud._banner_t = 0.0
	main.hud._title_t = 0.0      # 剛開始時地名還在，公告本來就會等
	main.hud.news("level", "升級！測試", 2.5)
	for i in 100:
		await get_tree().process_frame
	main.menu.close()
	for i in 3:
		await get_tree().process_frame
	ck.call("開著面板時的公告，關掉面板才說", main.hud._banner == "升級！測試" and main.hud._banner_t > 1.0, "剩 %.1f 秒" % main.hud._banner_t)
	main._open_menu()
	main.menu._open_tab("skill")
	w.quest._advance(4)
	w.quest._turn_in()
	for i in 40:
		await get_tree().process_frame
	var over: bool = main.page_kind == "over" and not main.menu.visible
	main._clear_page()
	main.touch.start_edit()
	main._show_over(true)
	over = over and not main.touch.editing and not main.touch.enabled
	main.menu.open(pf, main._fs)
	main._show_title()
	await get_tree().process_frame
	var title: bool = main.page_kind == "title" and not main.menu.visible
	main.menu.open(pf, main._fs)
	main.board_page.open(pf, "", main._fs)
	main._start(false)
	var t0: float = w.time
	for i in 5:
		await get_tree().process_frame
	var on: bool = not main.menu.visible and not main.board_page.visible and w.time > t0
	ck.call("結算、回標題、重新開始時，開著的面板都會收掉", over and title and on, "結算 %s、標題 %s、開始 %s" % [over, title, on])
	NetTransport.fake = false
	# 放大招途中回標題：畫面不能一直暗著，也不能留著特效
	g.free = true
	g.pick("greatsword")
	for id in Arts.W.greatsword.arts:      # 找一招會壓暗畫面的核心技能
		if Arts.node("greatsword", id).kind == "c" and Arts.art("greatsword", id).seq.any(func(q): return q.has("gloom")):
			g.choose(Arts.node("greatsword", id).job)
			g.set_core(id)
			break
	_solo()
	p.ult = 100.0
	p.press(g.core())
	var dark := 0.0
	for i in 40:
		await get_tree().process_frame
		dark = maxf(dark, w.fxs.gloom)
	var mid: String = p.art
	main._show_title()
	for i in 3:
		await get_tree().process_frame
	ck.call("放大招途中回標題，畫面不會一直暗著", mid != "" and dark > 0.1 and w.fxs.gloom == 0.0 and not w.fxs._dark.visible and p.art == "" and p.state == "idle", "放到一半 %s 暗 %.2f；回標題後暗 %.2f、%s" % [mid, dark, w.fxs.gloom, p.state])
	g.free = false
	Game.reset_progress()

## 從接委託到交付自動跑一趟：買補給、出門、打獵、剝取、回村交付、賣掉多的，最後報告賺了多少
func _trip() -> void:
	var p: PlayerActor = main.player
	var w: GameWorld = main.world
	var q: Quest = w.quest
	var id := arg.get_slice("=", 2) if arg.count("=") > 1 else "boar"
	_listen()
	q.accept(id)
	main.pack_page.open(p.profile, 12)
	main.pack_page._load_kit({"tonic": 5, "arrow": 30})
	main.pack_page._close(true)
	var B := Forest.BR
	var win := [false, 0]
	w.finished.connect(func(k): win[0] = k; win[1] += 0 if k else 1)
	var t := 0.0
	var last := p.pos
	var stuck := 0.0
	var side := 1.0
	var on_bridge := func(v: Vector2) -> bool: return absf((v - B).dot(Forest.BR_D)) < 5.2 and absf((v - B).cross(Forest.BR_D)) < 1.5
	while t < 300.0 and not win[0]:
		await get_tree().process_frame
		t += 1.0 / 30.0
		if not p.alive():
			if main.page_kind == "over":
				print("  -- 倒下 t=%.0f 掉了 %s" % [t, q.lost])
				main._retry(true)
			continue
		if _carve(p):
			continue
		var m = q.marker()
		var goal := Vector2(m.x, m.z) if m != null else p.pos
		var bank := Forest.river_z(p.pos.x)
		if on_bridge.call(goal):      # 屍體在橋上：從橋頭走上去，不能站在河裡往上爬
			var foot := B + Forest.BR_D * 5.6 * (1.0 if p.pos.y > bank else -1.0)
			if not on_bridge.call(p.pos) and p.pos.distance_to(foot) > 1.0:
				goal = foot
		elif (p.pos.y > bank) != (goal.y > Forest.river_z(goal.x)):      # 隔著河：走橋
			var s := 1.0 if goal.y > Forest.river_z(goal.x) else -1.0
			var foot := B - Forest.BR_D * 5.6 * s
			goal = B + Forest.BR_D * 6.5 * s if p.pos.distance_to(foot) < 1.6 or p.pos.distance_to(B) < 5.5 else foot
		var gate := Vector2(Village.gate_x(), Village.GATE_Z)
		if Village.inside(p.pos, 1.5) and not Village.inside(goal):
			goal = gate + Vector2(0, 4.0 if absf(p.pos.x - gate.x) < 1.2 and p.pos.y > gate.y - 7.0 else -4.5)
		elif not Village.inside(p.pos, -2.0) and Village.inside(goal):
			goal = gate + Vector2(0, 3.0 if absf(p.pos.x - gate.x) > 1.0 and p.pos.y > gate.y + 1.0 else -4.5)
		var foe = _brain("dao", goal)
		# 被樹或石頭擋住：往旁邊走一秒再試，還不行就換邊
		if stuck > 1.5:
			stuck = -1.0
			side = -side
		if stuck < 0.0 and foe == null and p.state in ["idle", "run"]:
			main.input.move = Vector2(side, 0.25)
			stuck = minf(0.0, stuck + 1.0 / 30.0)
		elif foe == null and p.state == "run" and p.pos.distance_to(last) < 0.05:
			stuck += 1.0 / 30.0
		last = p.pos
		if arg.count("=") > 2 and fmod(t, 10.0) < 1.0 / 30.0:
			print("  %.0f %s %s hp%d 往 %s %s %s" % [t, p.pos, p.state, p.hp, goal, q.title(), p.profile.loot()])
	var pf := p.profile
	var left := pf.loot()
	var got := 0
	for k in left:
		got += pf.sell(k, left[k])
	print("EVENTS ", events)
	print("RESULT trip=%s win=%s t=%.0f deaths=%d kills=%d 報酬 %d 另外賣 %d %s 剩蜜鹽角 %d 錢 %d" % [id, win[0], t, win[1], w.kills, q.last.get("pay", 0), got, left, pf.count("tonic"), pf.coin])


## 次元斬演出：rift=forest 或 rift=boss，配合 --write-movie 錄影
func _rift() -> void:
	Sfx.trace = true
	var p: PlayerActor = main.player
	var w: GameWorld = main.world
	var boss: bool = arg.ends_with("boss")
	_own()
	_listen()
	Game.settings.px = 444
	main.view.short_px = 444
	main.view._resize()
	w.quest.ready = true
	p.pos = Cave.ARENA + Vector2(0.5, -5.0) if boss else Vector2(Forest.path_x(-9.0) + 3.0, -9.5)
	p.yaw = 0.0
	p.dir = Vector2(0, 1)
	p.warp()
	main._home = false
	main._set_zone(boss)
	for b in w.buddies:
		b.follow_warp(p.pos, p.yaw)
	main.cam.yaw = 0.35
	main.cam.step(0.0, p, main.view.cam, 0.0, true)
	main.coach.reset()
	Game.settings.hints = Coach.TIPS.keys()
	if not boss:
		var i := 0
		for e in w.enemies:
			if e.pos.x < Cave.X0 and e.kind in ["boar", "wolf"]:
				e.pos = p.pos + Vector2([-3.0, 2.5, 0.0, 5.0, -5.5, 1.0, -1.5][i % 7], [5.0, 6.5, 8.0, 4.0, 7.0, 10.0, 3.5][i % 7])
				e.home = e.pos
				i += 1
	var heard: Dictionary = Sfx.log.duplicate()
	for i in 245:
		if i == 40:
			main.input.ult = true
		elif i == 95:
			main.input.ult = false
		await get_tree().process_frame
		for k in Sfx.log:
			if Sfx.log[k] != heard.get(k, 0) and not k.begins_with("mood"):
				print("音效 %d %s" % [Engine.get_frames_drawn(), k])
		heard = Sfx.log.duplicate()
	print("EVENTS ", events, "  劍勢 %d　階段 %s　討伐 %d　頭目血 %s" % [p.ult, p.state, w.kills, w.boss.hp if w.boss != null else -1])


## 次元斬規則：沒蓄滿就鬆手、翻滾、中斷、劍勢不足、換刀、累積、頭目傷害
func _iai_rules() -> void:
	var p: PlayerActor = main.player
	var w: GameWorld = main.world
	w.quest.accept("source")      # 主線才有巨熊
	w.remove_buddies()
	var ok := func(name: String, v: bool) -> void: print("  %s %s" % ["通過" if v else "失敗", name])
	var go := func(n: int) -> void:
		for i in n:
			w.step(1.0 / 30.0)
	main.set_process(false)
	p.pos = Vector2(Forest.path_x(-9.0), -9.0)
	p.warp()
	var boar = null
	for e in w.enemies:
		if e.kind == "boar" and boar == null and e.pos.x < Cave.X0:
			boar = e
	boar.pos = p.pos + Vector2(0, 90)
	_wear("bow")
	main.input.ult = true
	go.call(12)
	ok.call("核心跟著武器走：拿弓、沒選職業時放不出次元斬，劍勢不扣", p.state != "iai" and p.weapon_id() == "bow" and p.ult >= 100.0)
	main.input.ult = false
	go.call(12)
	_own("shield")
	main.input.ult = true
	go.call(12)
	ok.call("拿著盾扶不了刀鞘，不能拔刀", p.state != "iai" and p.ult >= 100.0)
	main.input.ult = false
	go.call(12)
	_own()
	main.input.ult = true
	go.call(12)
	ok.call("把盾放下就能蓄力", p.state == "iai")
	boar.pos = p.pos + Vector2(0, 6)
	main.input.roll = 0.2
	go.call(2)
	ok.call("蓄力中翻滾是施放失敗，劍勢扣一半（%.0f）" % p.ult, p.state != "iai" and absf(p.ult - 50.0) < 1.0)
	main.input.ult = false
	go.call(40)
	p.ult = 100.0
	main.input.ult = true
	go.call(10)
	p.take_hit({"dmg": 10.0, "dir": Vector2(0, -1), "src": boar})
	go.call(1)
	ok.call("蓄力中被打是施放失敗，劍勢扣一半（%s %.0f）" % [p.state, p.ult], p.state == "hurt" and absf(p.ult - 50.0) < 1.0 and p.body.root.visible)
	p.ult = 100.0
	boar.pos = p.pos + Vector2(0, 60)
	go.call(20)
	ok.call("被打斷後一直按著不會自己重來", p.state != "iai")
	main.input.ult = false
	go.call(30)
	p.take_hit({"dmg": 10.0, "dir": Vector2(0, -1), "src": boar})
	go.call(1)
	var st0: String = p.state
	main.input.ult = true
	go.call(20)
	ok.call("受擊硬直中按住大招，恢復後就會蓄力（%s → %s）" % [st0, p.state], st0 == "hurt" and p.state == "iai")
	main.input.roll = 0.2
	go.call(2)
	main.input.ult = false
	go.call(40)
	p.ult = 100.0
	_wear("bow", null, 0)
	p.profile.growth.of().got["b-sun"] = 1
	p.profile.growth.set_core("b-sun")
	p.profile.set_supplies({"arrow": 40})
	main.input.attack = true
	go.call(8)
	st0 = p.state
	main.input.ult = true
	go.call(2)
	ok.call("拉弓中按核心會立刻放下弓弦出招（%s → %s）" % [st0, p.art], st0 == "draw" and p.art == "b-sun" and p.ult < 100.0)
	main.input.attack = false
	main.input.ult = false
	go.call(150)
	p.ult = 100.0
	_own()
	main.input.attack = true
	go.call(12)
	st0 = p.state
	main.input.ult = true
	go.call(3)
	ok.call("蓄重擊時按核心會立刻開始蓄次元斬（%s → %s）" % [st0, p.state], st0 == "ready" and p.state == "iai")
	main.input.attack = false
	main.input.roll = 0.2
	go.call(2)
	main.input.ult = false
	go.call(50)
	p.inv = 0.0
	boar.hp = boar.max_hp
	boar.pos = p.pos + Vector2(0, 8)
	boar.set_state("stun")
	for e in w.enemies:      # 其他敵人先支開，免得干擾
		if e != boar and e.pos.x < Cave.X0:
			e.pos = Vector2(-30, 10)
			e.home = e.pos
			e.set_state("roam")
	p.hp = 100.0
	p.set_state("idle")
	main.input.ult = true
	go.call(3)
	main.input.ult = false
	go.call(20)
	ok.call("只點一下放不出來，劍勢扣一半（%s %.0f）" % [p.state, p.ult], p.state != "iai" and absf(p.ult - 50.0) < 1.0 and boar.hp == boar.max_hp)
	p.ult = 100.0
	main.input.ult = true
	go.call(60)
	ok.call("蓄滿後可以繼續按著，不會自己出手", p.state == "iai" and p.iai_p == 0 and p.iai_c >= 1.0)
	main.input.ult = false
	go.call(2)
	ok.call("蓄滿後放開就出手", p.state == "iai" and p.iai_p == 1)
	var hp0: float = p.hp
	var bp: Vector2 = boar.pos
	go.call(20)
	var res: String = p.take_hit({"dmg": 50.0, "dir": Vector2(0, -1), "src": boar})
	ok.call("斬擊時敵人完全停住、主角無敵（位移 %.3f、%s、%.0f → %.0f）" % [boar.pos.distance_to(bp), res, hp0, p.hp], boar.pos.distance_to(bp) < 0.001 and res == "miss" and p.hp == hp0)
	go.call(150)
	ok.call("收刀後結算，野豬倒下，主角恢復控制", not boar.alive() and p.state in ["idle", "run"] and p.ult < 20.0 and p._wn["dao"].position == Vector3.ZERO)
	main.input.ult = true
	go.call(3)
	ok.call("劍勢不足不能用", p.state != "iai")
	main.input.ult = false
	var bear = null
	for e in w.enemies:
		if e.boss:
			bear = e
	p.pos = bear.pos + Vector2(0, -6)
	p.warp()
	main._set_zone(true)
	p.ult = 100.0
	go.call(60)
	main.input.ult = true
	go.call(50)
	main.input.ult = false
	var b0: float = bear.hp
	var was := b0
	var hits := 0
	for i in 130:      # 數頭目被扣了幾次血
		go.call(1)
		if bear.hp < was:
			hits += 1
			was = bear.hp
	go.call(20)
	ok.call("一次次元斬砍 12 下（扣血 %d 次、連斬數 %d），特效收乾淨" % [hits, w.combo.count], hits >= 11 and w.combo.count == IaiCombo.HITS and bear.rig_mesh().position == Vector3.ZERO)
	ok.call("對頭目有效但不會秒殺（%d → %d）" % [b0, bear.hp], bear.hp < b0 - 80.0 and bear.hp > bear.max_hp * 0.6)
	print("RESULT 劍勢 %.0f 生命 %.0f" % [p.ult, p.hp])

## 弓的命中率：野豬站在森林各處不動，主角與老獵人從不同方向與距離瞄準射擊，數射中幾發、幾發被地面擋下
func _shots() -> void:
	var p: PlayerActor = main.player
	var w: GameWorld = main.world
	main.set_process(false)
	w.quest.accept("source")
	var hunter: PlayerActor = w.buddy_of("hunter").me
	var boar = null
	for e in w.enemies:
		if e.kind == "boar" and boar == null and e.pos.x < Cave.X0:
			boar = e
	for e in w.enemies.duplicate():
		if e != boar:
			e.pos += Vector2(0, 400)
	seed(7)
	_wear("bow")
	for who in [p, hunter]:      # 玩家的箭走 ArtFx，同伴的箭走 Projectiles，兩邊都要量
		var me: PlayerActor = who
		me.mark = boar
		var n := 0
		var hit := 0
		var ground := 0
		var other := 0
		while n < 300:
			var z := randf_range(-10.0, 36.0)
			var a := Vector2(Forest.path_x(z) + randf_range(-6, 6), z)
			var b := a + Vector2.from_angle(randf() * TAU) * randf_range(6.0, 24.0)
			if b.y < -12.0 or b.y > 38.0 or absf(b.x - Forest.path_x(b.y)) > 12.0 or w.forest.blocked(a, Forest.height(a.x, a.y) + 1.0) or w.forest.blocked(b, Forest.height(b.x, b.y) + 0.5):
				continue
			n += 1
			me.pos = a
			me.warp()
			me.set_state("idle")
			boar.pos = b
			boar.y = Forest.height(b.x, b.y)
			boar.hp = 1e6
			me.input.cam_yaw = atan2(b.x - a.x, b.y - a.y)
			me.profile.set_supplies({"arrow": 30})
			w.projectiles.clear()
			w.fxs.clear()
			me._fire(me.wdef(), 1.0)
			var fly: Array = w.projectiles._l if me.bot else w.fxs._l.shot
			for i in 60:
				w.projectiles.step(1.0 / 60.0)
				w.fxs.step(1.0 / 60.0)
				fly = w.projectiles._l if me.bot else w.fxs._l.shot
				if boar.hp < 1e6 or fly.is_empty() or fly[0].stuck > 0.0:
					break
			if boar.hp < 1e6:
				hit += 1
			elif not fly.is_empty() and fly[0].p.y < Forest.height(fly[0].p.x, fly[0].p.z) + 0.2:
				ground += 1
			else:
				other += 1
		print("RESULT %s 射中 %d／%d　射進地面 %d　被樹或岩石擋住 %d" % ["老獵人" if me.bot else "玩家", hit, n, ground, other])

## 掉幀測試：狂按副手、狂放招式、拉弓連射、放次元斬。每段開始時印 MARK，外部量每格時間
func _spam() -> void:
	var p: PlayerActor = main.player
	main._home = false
	p.pos = Vector2(Forest.path_x(-9.0) + 3.0, -9.5)
	p.warp()
	main.world.quest.ready = true
	for e in main.world.enemies:      # 先請敵人走遠，最後放大招時再叫回來
		if e.pos.x < Cave.X0:
			e.pos += Vector2(0, 120)
			e.home = e.pos
	_wear("dao", "sword")
	await _wait(1.5)
	print("MARK 站著不動")
	await _wait(3.0)
	print("MARK 狂按副手鍵")
	for i in 24:
		main.input.swap = 0.2
		await _wait(0.12)
	main.world.sandbox.nocd = true
	for id in Arts.ORDER:      # 了白的樹在後面看次元斬時用
		_wear(id, null, 0)
		p.profile.growth.free = true
		p.profile.growth.touch()
		p.profile.set_supplies({"arrow": 60})
		await _wait(0.4)
		print("MARK 狂放招式：%s" % Items.name_of(id))
		for i in 16:
			main.input.art = i % 4
			await _wait(0.15)
	main.world.sandbox.nocd = false
	p.profile.growth.free = false
	_wear("bow")
	p.profile.set_supplies({"arrow": 0})
	print("MARK 沒箭狂按攻擊")
	for i in 24:
		main.input.attack = i % 2 == 0
		await _wait(0.1)
	print("MARK 拉弓連射")
	p.profile.set_supplies({"arrow": 40})
	for i in 24:
		main.input.attack = i % 2 == 0
		await _wait(0.1)
	main.input.attack = false
	_wear("dao", "")
	p.profile.growth.free = true
	_own()
	await _wait(0.8)
	var i := 0
	for e in main.world.enemies:
		if e.pos.x < Cave.X0 and e.kind in ["boar", "wolf"]:
			e.pos = p.pos + Vector2([-3.0, 2.5, 0.0, 5.0, -5.5, 1.0, -1.5][i % 7], [5.0, 6.5, 8.0, 4.0, 7.0, 10.0, 3.5][i % 7])
			e.home = e.pos
			i += 1
	p.ult = 100.0
	await _wait(0.3)
	print("MARK 蓄力")
	main.input.ult = true
	for j in 18:      # 要超過 1.5 秒才蓄得滿；測試時不讓敵人打斷
		p.inv = 1.0
		await _wait(0.1)
	main.input.ult = false
	while p.iai_p == 0:
		await get_tree().process_frame
	print("MARK 斬擊與靜止")
	while not p._clicked:
		await get_tree().process_frame
	print("MARK 收刀爆開後一秒")
	await _wait(1.0)
	print("MARK 結束")
	await _wait(0.5)
