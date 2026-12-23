class_name Quest
## 委託的進度：狩獵 → 攀上北側岩壁 → 深入礦坑 → 頭目 → 回報。也管理重生點與寶箱。

const HUNT := 3
var world
var stage := 0
var count := 0
var checkpoint := Vector2.ZERO
var check_yaw := 0.0
var chest := 0.0
var chest_open := false
var done := false
var ready := false               ## 已經在村莊整理好行囊
var pack := {}                   ## 上次記錄時身上的補給品，倒下重來會回到這個數量
var _seen := {}
var _warn_t := 0.0

func _init(w) -> void:
	world = w

func reset() -> void:
	stage = 0
	count = 0
	chest = 0.0
	chest_open = false
	done = false
	ready = false
	pack = world.players[0].profile.supplies() if world.players.size() > 0 else {}
	_seen.clear()
	checkpoint = world.forest.start
	check_yaw = 0.0

## 單人時記下進行到哪裡，手機把遊戲關掉也能接續。頭目戰中途不記，從戰前的營火重來
func save() -> void:
	if world.net != null:
		return
	Game.quest_save = {} if done else {"stage": mini(stage, 2) if stage < 4 else stage, "count": count, "x": checkpoint.x, "z": checkpoint.y, "yaw": check_yaw,
		"chest": chest_open, "seen": _seen.keys(), "pack": pack, "ready": ready, "kills": world.kills, "time": world.time}
	Game.save_all()

func from_dict(d: Dictionary) -> void:
	stage = int(d.get("stage", 0))
	count = int(d.get("count", 0))
	checkpoint = Vector2(float(d.get("x", checkpoint.x)), float(d.get("z", checkpoint.y)))
	check_yaw = float(d.get("yaw", 0.0))
	ready = d.get("ready", true)
	pack = d.get("pack", pack)
	for k in d.get("seen", []):
		_seen[k] = true
	if d.get("chest", false):
		chest_open = true
		chest = 2.0
		world.cave.open_chest(1.0)

func title() -> String:
	match stage:
		0 when not ready: return "到補給處整理行囊"
		0: return "討伐污染野豬 %d/%d" % [count, HUNT]
		1: return "沿小徑往北，攀上藤蔓岩壁"
		2: return "進入廢礦坑，找出污染源"
		3: return "擊敗晶背巨熊"
		4: return "回獵場守望屋回報"
	return "委託完成"

## 目前要去的地方；null 表示不用指引
func marker() -> Variant:
	var me = world.players[0]
	var in_cave: bool = me.pos.x > Cave.X0
	if stage == 0 and not ready:
		return Vector3(Village.COUNTER.x, 2.0, Village.COUNTER.y)
	match stage:
		0:
			var best = null
			var bd := 1e9
			for e in world.enemies:
				if e.alive() and e.kind == "boar" and e.pos.x < Cave.X0:
					var d: float = e.pos.distance_to(me.pos)
					if d < bd:
						bd = d
						best = e.at() + Vector3(0, 1, 0)
			return best
		1:
			if in_cave:
				return null
			return Vector3(Forest.PX, 2.0 if me.y < 5.0 else 8.0, Forest.PZ - 0.4) if me.y < 5.0 else Vector3(Forest.PORTAL.x, 8.6, Forest.PORTAL.y)
		2, 3:
			if not in_cave:
				return Vector3(Forest.PX, 2.0, Forest.PZ - 0.4) if me.y < 5.0 else Vector3(Forest.PORTAL.x, 8.6, Forest.PORTAL.y)
			if me.pos.distance_to(Cave.ARENA) < 17.0:
				return null
			if me.pos.x > 199.0 or me.pos.y > 8.0:      # 晶洞以後
				if me.pos.y < 3.4 and me.y < 1.0:
					return Vector3(Cave.WALL.c.x, 0.0, Cave.WALL.c.y)
				return Vector3(Cave.SEAL.x, 2.0, Cave.SEAL.y)
			return Vector3(201.5, 0.0, -7.6)
		4:
			if in_cave:
				if me.pos.y > 8.5:
					return Vector3(Cave.GATE.x, 1.5, Cave.GATE.y)
				return Vector3(Cave.EXIT.x, 1.5, Cave.EXIT.y)
			return Vector3(Forest.HOUSE.x - 3.6, 2.0, Forest.HOUSE.y - 0.7)
	return null

func _advance(s: int) -> void:
	if s <= stage:
		return
	stage = s
	world.banner(title(), 3.5)
	Sfx.play("quest", 1.0, -3.0)
	if world.net != null:
		world.net.dirty_quest()
	save()

func on_kill(e) -> void:
	if e.kind == "boar" and stage == 0:
		count += 1
		if count >= HUNT:
			_advance(1)
		else:
			save()
	elif e.boss:
		_advance(4)

## 在補給處整理好了
func on_packed(p) -> void:
	pack = p.profile.supplies()
	if not ready:
		ready = true
		world.banner(title(), 3.0)
	save()

func on_zone(cave: bool) -> void:
	if cave and stage < 2:
		_advance(2)

func _check(id: String, at: Vector2, r: float, yaw: float) -> void:
	for p in world.players:
		if not p.bot and world.is_local(p) and p.alive() and not _seen.has(id) and p.pos.distance_to(at) < r:
			_seen[id] = true
			checkpoint = at + Vector2(sin(yaw), cos(yaw)) * 1.2
			for s in [1.7, -1.7]:      # 站到營火側邊，鏡頭才不會隔著火看主角
				var q: Vector2 = at + Vector2(cos(yaw), -sin(yaw)) * s + Vector2(sin(yaw), cos(yaw)) * 0.8
				var h := Forest.height(q.x, q.y)
				if absf(h - Forest.height(at.x, at.y)) < 0.5 and world.forest.collide(q, 0.5, h)[1] == null:
					checkpoint = q
					break
			check_yaw = yaw
			world.banner("已記錄重生點", 2.0)
			pack = p.profile.supplies()
			Sfx.play("quest", 1.0, -8.0)
			save()

func step(dt: float) -> void:
	_check("camp1", world.forest.camp, 3.0, 0.2)
	_check("camp2", Forest.CAMP2, 3.6, 0.0)
	_check("mine", Vector2(174.0, -19.0), 5.0, 1.2)
	_check("gate", Vector2(199.0, 23.0), 3.5, -0.9)
	if stage == 2 and world.boss != null:
		_advance(3)
	_chat(dt)
	for p in world.players:
		if p.bot or not world.is_local(p) or not p.alive():
			continue
		# 出入礦坑
		if p.pos.x < Cave.X0 and p.y > 5.0 and p.pos.distance_to(Forest.PORTAL) < 1.25:
			world.travel_asked.emit(p, true)
		elif p.pos.x > Cave.X0 and p.pos.distance_to(Cave.EXIT) < 1.3:
			world.travel_asked.emit(p, false)
		# 寶箱
		if not chest_open and p.pos.distance_to(Cave.CHEST) < 1.7 and p.state in ["idle", "run"]:
			chest += dt
			if chest > 0.4:
				chest_open = true
				p.profile.add("salve", 1)
				p.profile.add("bandage", 2)
				pack["bandage"] = int(pack.get("bandage", 0)) + 2
				p.profile.gain_xp(60)
				world.say(p.ground() + Vector3(0, 1.9, 0), "礦工藥膏　繃帶 +2", "g")
				Sfx.play("chest")
				world.fx.sparks(Vector3(Cave.CHEST.x, p.y + 0.7, Cave.CHEST.y), 16)
				save()
		# 回報
		if stage == 4 and p.pos.distance_to(Vector2(Forest.HOUSE.x - 3.4, Forest.HOUSE.y - 0.7)) < 1.8:
			done = true
			_advance(5)
			world.finished.emit(true)
	if chest_open and chest < 2.0:
		chest += dt
		world.cave.open_chest(smoothstep(0.4, 1.1, chest))

## 麥琪一路上的提醒，每句只說一次。台詞是暫定的，之後由作者改
func _chat(dt: float) -> void:
	_warn_t -= dt
	if world.buddies.is_empty() or not world.buddies[0].me.alive():
		return
	var b = world.buddies[0]
	var me = world.players[0]
	var cave: bool = me.pos.x > Cave.X0
	if stage == 0 and not cave and me.pos.y > Village.GATE_Z + 3.0:
		b.say_once("boar", "味道不對。這裡的野豬，牙上都結了晶。")
	if stage == 0 and not ready and not Village.inside(me.pos, 1.0):
		ready = true
		if Items.weight(me.profile.supplies()) == 0:
			b.say_once("empty", "你什麼都沒帶。外面沒地方補，要不要先回去準備？")
	if not cave and stage >= 1 and me.pos.distance_to(Vector2(Forest.PX, Forest.PZ)) < 11.0 and me.y < 3.0:
		b.say_once("wall", "藤蔓夠結實。推著牆走就能往上爬。")
	elif cave and me.pos.distance_to(Vector2(214, -6)) < 9.0:
		b.say_once("crystal", "別碰那些石頭。粉塵吸多了，會變得跟牠們一樣。")
	elif cave:
		b.say_once("mine", "有風。裡面還有別的出口。")
	if world.boss != null and world.boss.phase == 2:
		b.say_once("rain", "牠要叫了，看地上的圈！")
	if stage == 4:
		b.say_once("dead", "……牠背上那些，原本也只是礦石。")
	if _warn_t <= 0.0 and me.alive() and me.hp < me.profile.max_hp() * 0.3 and me.profile.count("bandage") > 0:
		_warn_t = 50.0
		world.talk("麥琪", "退後，先包紮。")
