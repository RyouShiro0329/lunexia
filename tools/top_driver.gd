extends Node
## 斜俯視試玩的拍照與檢查。xvfb-run godot --rendering-method gl_compatibility --fixed-fps 30 --resolution 1688x780 res://src/top/top.tscn -- --top=shots:x_z,x_z --out=資料夾
var main
var arg := ""
var out := "/tmp/top"

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(out)
	if OS.get_environment("LOOK") != "":
		Game.settings.look = OS.get_environment("LOOK")
	if OS.get_environment("HERO") != "":
		Game.settings.hero = OS.get_environment("HERO")
	RenderingServer.render_loop_enabled = false
	await get_tree().create_timer(0.8).timeout
	await call("_" + arg.get_slice(":", 0))
	get_tree().quit()

func save(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	get_viewport().get_texture().get_image().save_jpg(out.path_join(n + ".jpg"), 0.92)

func quiet() -> void:
	main._start(false)
	main.world.remove_buddies()
	main.hud.visible = false
	main.touch.visible = false
	main.touch.enabled = false
	main.bag_btn.modulate.a = 0.0

func _shots() -> void:
	quiet()
	if OS.has_environment("MOOD"):
		main.mood = OS.get_environment("MOOD")
		main._use_mood()
	if OS.has_environment("WIDE"):
		main.tcam.wide = float(OS.get_environment("WIDE"))
	for k in arg.get_slice(":", 1).split(","):
		var v := k.split_floats("_")
		if v.size() > 2:
			main.tcam.heading = deg_to_rad(v[2])
			main._switch(true)
		main.player.respawn(Vector2(v[0], v[1]), 0.0)
		main.cam.step(0.0, main.player, main.view.cam, 0.0, true)
		for i in 10:
			await get_tree().process_frame
		await save(k)
