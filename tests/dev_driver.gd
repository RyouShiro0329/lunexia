extends Node
## 開發用：自動操作並截圖。用法：godot -- --dev=<劇本>
## 劇本：shot（開場截圖）、fight（自動對戰，回報結果）、poses（各武器姿勢）、menu（選單截圖）

var main
var arg := ""
var out := "user://"
var events := {}
var side := false       ## 姿勢檢查用：把鏡頭擺到角色側前方

func _process(_dt: float) -> void:
	if side:
		var p: PlayerActor = main.player
		var f := p.facing()
		var c := p.ground() + Vector3(0, 1.2, 0)
		main.view.cam.position = c + Vector3(f.x, 0, f.y).rotated(Vector3.UP, 1.0) * 4.2 + Vector3(0, 0.6, 0)
		main.view.cam.look_at(c)
		main.view.sync_cameras()

func _ready() -> void:
	var name := arg.get_slice("=", 1)
	out = OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	await get_tree().create_timer(0.5).timeout
	Game.reset_progress()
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
	get_tree().quit()

func _save(n: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(n + ".png"))

func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _shot_script() -> void:
	await _wait(0.5)
	await _save("start")

func _poses() -> void:
	var p: PlayerActor = main.player
	var pf: PlayerProfile = p.profile
	for e in main.world.enemies:
		e.pos = Vector2(60, 60)
	main.cam.yaw = 2.4
	main.cam.pitch = 0.2
	main.cam.dist = 4.6
	side = true
	var i := 0
	for id in ["sword", "dao", "dagger", "bow", "crossbow", "musket"]:
		pf.slots[0] = id
		pf.active = 0
		pf.changed.emit()
		await _wait(0.5)
		await _save("pose_%s_idle" % id)
		if Weapons.is_melee(id):
			main.input.block = true
			await _wait(0.4)
			await _save("pose_%s_block" % id)
			main.input.block = false
			await _wait(0.2)
			main.input.attack = true
			await _wait(0.75)
			await _save("pose_%s_heavy" % id)
			main.input.attack = false
			await _wait(0.8)
		else:
			main.input.attack = true
			await _wait(1.0)
			await _save("pose_%s_aim" % id)
			main.input.attack = false
			await _wait(0.15)
			await _save("pose_%s_shot" % id)
			await _wait(0.6)
			await _save("pose_%s_after" % id)
		i += 1

func _menu() -> void:
	main.player.profile.gain_xp(200)
	main._open_menu()
	for t in ["bag", "attr", "skill", "set"]:
		main.menu.tab = t
		main.menu._refresh()
		await _wait(0.3)
		await _save("menu_" + t)

## 簡單的自動對戰：靠近、格擋、攻擊，用來驗證規則跑得通
func _fight() -> void:
	var p: PlayerActor = main.player
	var w: GameWorld = main.world
	w.player_event.connect(func(_p, what): events[what] = events.get(what, 0) + 1)
	w.float_text.connect(func(_pos, text, _k): var key: String = text.rstrip("0123456789 +"); events[key] = events.get(key, 0) + 1)
	var mode := arg.get_slice("=", 2) if arg.count("=") > 1 else "sword"
	p.profile.slots[0] = mode
	p.profile.shield_on = mode != "dao"
	p.profile.active = 0
	p.profile.changed.emit()
	var log := []
	var t := 0.0
	var shots := 0
	var last := ""
	while t < 150.0 and p.alive() and w.alive_enemies() > 0:
		await get_tree().process_frame
		t += get_process_delta_time()
		var e = w.nearest_enemy(p.pos, 999.0)
		if e == null:
			break
		var dv: Vector2 = e.pos - p.pos
		var d := dv.length()
		main.cam.yaw = atan2(dv.x, dv.y)
		main.cam.drag_t = 0.0
		var inp: PlayerInput = main.input
		inp.move = Vector2.ZERO
		inp.block = false
		var melee := Weapons.is_melee(mode)
		if melee:
			if e.state == "charge" and d < 6.0:
				inp.block = true
			elif e.state == "gore":
				inp.block = true
			elif e.state == "tele":
				pass
			elif d > 1.9:
				inp.move = Vector2(0, 1)
			elif p.st > 30.0 and p.state in ["idle", "run"]:
				inp.attack = not inp.attack
			if p.hp < 45.0 and p.profile.count("bandage") > 0 and d > 6.0:
				inp.item = 0.2
		else:
			if e.state == "charge" and d < 5.0:
				inp.move = Vector2(1, 0)
				inp.roll = 0.2
				inp.attack = false
			elif d > 22.0:
				inp.move = Vector2(0, 1)
				inp.attack = false
			elif mode == "bow":
				inp.attack = p.state != "draw" or p.draw_t < 0.95
			else:
				inp.attack = not inp.attack if p.state in ["idle", "run"] else false
		var s: String = "%s|%s" % [e.state, p.state]
		if s != last and log.size() < 60:
			log.append("%.1f %s hp%d st%d ehp%d d%.1f" % [t, s, p.hp, p.st, e.hp, d])
			last = s
		if shots < 6 and (p.state in ["atk", "block", "draw", "shot"] and d < 9.0) and fmod(t, 1.0) < 0.05:
			shots += 1
			await _save("fight_%s_%d" % [mode, shots])
	print("EVENTS ", events)
	print("RESULT mode=%s t=%.0f alive=%s hp=%d kills=%d level=%d ammo=%d" % [mode, t, p.alive(), p.hp, w.kills, p.profile.level, p.ammo()])
	await _save("fight_%s_end" % mode)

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

## 各武器的蓄力段數：按住不同秒數後放開，回報出了哪一招
func _charge() -> void:
	var p: PlayerActor = main.player
	for e in main.world.enemies:
		e.pos = Vector2(60, 60)
	side = true
	for id in ["sword", "dagger", "dao", "greatsword"]:
		p.profile.slots[0] = id
		p.profile.active = 0
		p.profile.changed.emit()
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
