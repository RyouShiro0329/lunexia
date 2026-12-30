extends Node
## 在某個舊版裡玩出一份存檔。由 tools/saves/make.sh 換掉那一版的 tools/dev_driver.gd 來執行，存檔由那一版自己寫，格式才是真的。
## 不寫型別、先看有沒有再用：這支要在每個舊版都編譯得過。
## early 剛開始玩：三級、打刀熟練 5、接了野豬委託。late 玩很久：九種武器都買了、選了職業、點數配完、改過設定與按鍵位置、主線打到一半。

var main
var arg := ""

func _ready() -> void:
	await get_tree().create_timer(0.3).timeout
	Game.reset_progress()
	seed(20261226)
	if main.get("first_map") != null:
		main.first_map = "hunt" if arg.get_slice("=", 1) == "late" else "tsukika"
	main._start(false)
	await get_tree().process_frame
	var late := arg.get_slice("=", 1) == "late"
	var pf = Game.local_profile()
	pf.name = "舊存檔"
	pf.level = 41 if late else 3
	pf.xp = 17
	pf.attr_pts = 4
	pf.attrs = {"vit": 6, "end": 5, "str": 9, "dex": 7, "spi": 3} if late else {"vit": 1, "end": 0, "str": 1, "dex": 0, "spi": 0}
	pf.coin = 1234 if late else 67
	for k in Items.LOOT:
		pf.bag[k] = 3 if late else 1
	for k in Items.PACK:
		pf.bag[k] = 1
	if late:
		for k in Items.GEAR:
			pf.bag[k] = 1
	var g = pf.get("growth")
	if g == null:      # 0.10 以前：帶兩把武器，還沒有熟練度
		pf.slots = ["greatsword", "bow"] if late else ["dao", "bow"]
		pf.active = 0
		pf.shield_on = false
		pf.skill_pts = 2
	else:
		var tree = load("res://src/data/arts.gd")      # 0.10 以前沒有這個檔，直接寫名字會編譯不過
		var i := 0
		for w in (Weapons.DEFS.keys() if late else ["dao"]):
			if not tree.W.has(w):
				continue
			g.pick(w)
			g.of(w).lv = 40 + i * 9 if late else 5
			g.of(w).xp = 11
			if late:
				g.choose(i % tree.W[w].jobs.size())
				g.plan(i % 2)
			i += 1
		if late and pf.get("made") != null:      # 0.22 起：自己做的補給、合成筆記、身上的傷
			pf.made = {Items.PACK.keys()[0]: 1}
			pf.wounds["bleed"] = [2, false, 30.0, 700.0]
		if late:
			g.pick("sword")
			g.set_off("shield")
	if late:
		for q in [["buzz", false], ["fps", false], ["vol_music", 35], ["cam_speed", 140], ["shake", 20], ["cap", 30], ["flip_y", true], ["nomusic", true]]:
			if Game.settings.has(q[0]):
				Game.settings[q[0]] = q[1]
		Game.settings.hints = ["move", "attack"]
		Game.settings.layout = {"attack": [0.8, 0.7, 1.2]}
	var q = main.world.quest
	q.contract = "source" if late else "boar"
	q.stage = 1
	q.count = 2 if late else 1
	var land = main.world.get("land")      # 0.24 起不只一張地圖：剛開始玩的在月霞送信，玩很久的在獵場做主線，月霞走過一輪、搭了營地
	q.checkpoint = Forest.CAMP2 if late else (land.start if land != null else main.world.forest.start)
	if land != null:
		if late:
			q.camp = {"map": "tsukika", "x": -120.5, "z": 60.25, "yaw": 0.5}
			for i in 40:
				pf.atlas.look("tsukika", Vector2(0, i * 10 - 200))
			for k in ["home", "castle", "port"]:
				pf.atlas.mark("tsukika", "found", k)
				pf.atlas.mark("tsukika", "post", k)
			pf.errands = ["letter"]
			main.world.picked[Vector2(12.5, -40.25)] = 2
		else:
			q.contract = "letter"
	main.world.kills = 5
	q.save()
	Game.save_all()
	print("存好了 v%s" % Game.VERSION)
	get_tree().quit()
