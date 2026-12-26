class_name Quest
## 遠征：在公告欄接委託 → 補給處整備 → 出門 → 自己決定深入或折返 → 把驗證部位帶回守望屋交付。
## 「追查污染源」是原本的主線，有自己的階段：狩獵 → 攀上北側岩壁 → 深入礦坑 → 頭目 → 回報。也管理重生點與寶箱。

const HUNT := 3
const AWAY := 45.0               ## 離村超過這麼多秒再回來，外面的野獸就會補上
const REST := 3.0                ## 身上有傷時，在營火旁站著不動幾秒算休息過
var world
var contract := ""               ## 目前接的委託（Contracts.DEFS 的鍵），空的是沒接
var stage := 0                   ## 只有主線用
var count := 0
var checkpoint := Vector2.ZERO
var check_yaw := 0.0
var camped := false              ## 這趟出門有沒有在營火停過
var _rest := 0.0                 ## 在營火旁站著不動幾秒了
var chest := 0.0
var chest_open := false
var done := false
var ready := false               ## 已經在村莊整理好行囊
var last := {}                   ## 上一件交付的委託，結算畫面用
var lost := {}                   ## 上次倒下掉了哪些戰利品，倒下畫面用
var _seen := {}
var _warn_t := 0.0
var _away := 0.0

func _init(w) -> void:
	world = w

func reset() -> void:
	contract = "" if world.net == null else "source"      # 多人連線目前只有主線
	stage = 0
	count = 0
	chest = 0.0
	chest_open = false
	done = false
	ready = false
	last = {}
	lost = {}
	_home()

## 重生點回到村裡，外面的營火要重新點過才算
func _home() -> void:
	_away = 0.0
	camped = false
	_seen = {"camp1": true} if _seen.has("camp1") else {}      # 村裡的營火記過就不再提示
	checkpoint = world.land.start
	check_yaw = 0.0

# ---------- 委託 ----------
func def() -> Dictionary:
	return Contracts.DEFS.get(contract, {})

## 身上有幾份委託要的驗證部位，多的不算
func have() -> int:
	var n := 0
	for k in def().get("parts", {}):
		n += mini(world.players[0].profile.count(k), def().parts[k])
	return n

func need() -> int:
	var n := 0
	for k in def().get("parts", {}):
		n += def().parts[k]
	return n

## 可以去交付了嗎。多人連線只看主線階段，不必每個人都剝到
func met() -> bool:
	if contract == "" or (contract == "source" and stage < 4):
		return false
	return world.net != null or have() >= need()

func accept(id: String) -> void:
	if contract != "" or not Contracts.DEFS.has(id):
		return
	contract = id
	stage = 0
	count = 0
	done = false
	ready = false
	chest = 0.0
	chest_open = false
	_home()
	world.cave.open_chest(0.0)
	world.renew()
	world.banner("接下委託：" + def().name, 3.0)
	Sfx.play("quest", 1.0, -3.0)
	world.sync_allies()
	save()

## 放棄目前的委託，沒有處罰
func abandon() -> void:
	contract = ""
	stage = 0
	count = 0
	world.renew()
	world.sync_allies()
	save()

## 交付：收走驗證部位、付報酬
func _pay() -> void:
	var d := def()
	var pf: PlayerProfile = world.players[0].profile
	pf.coin += d.pay
	for k in d.parts:
		pf.add(k, -mini(d.parts[k], pf.count(k)))
	last = {"name": d.name, "pay": d.pay}

func _turn_in() -> void:
	if contract == "source":
		done = true
		_advance(5)
	else:
		_pay()
		Sfx.play("quest", 1.0, -3.0)
	if world.net == null:      # 單人：這件結束，留在村裡挑下一件
		contract = ""
		stage = 0
		count = 0
		done = false
		world.sync_allies()
		save()
	world.finished.emit(true)

# ---------- 存檔 ----------
## 單人時記下進行到哪裡，手機把遊戲關掉也能接續。頭目戰中途不記，從戰前的營火重來
func save() -> void:
	if world.net != null:
		return
	Game.quest_save = {"contract": contract, "stage": mini(stage, 2) if stage < 4 else stage, "count": count, "x": checkpoint.x, "z": checkpoint.y, "yaw": check_yaw, "camped": camped,
		"chest": chest_open, "seen": _seen.keys(), "ready": ready, "kills": world.kills, "time": world.time, "dead": world.dead_ids}
	Game.save_all()

func from_dict(d: Dictionary) -> void:
	contract = Saved.text(d, "contract", "source")      # 0.8 以前只有主線
	if contract != "" and not Contracts.DEFS.has(contract):
		contract = ""
	stage = Saved.num(d, "stage", 0)
	count = Saved.num(d, "count", 0)
	checkpoint = Vector2(Saved.real(d, "x", checkpoint.x), Saved.real(d, "z", checkpoint.y))
	if not d.has("map") and checkpoint.x > 140.0 and checkpoint.x < Cave.X0:      # 0.23 以前礦坑擺在比較近的地方
		checkpoint.x += Cave.DX
	check_yaw = Saved.real(d, "yaw", 0.0)
	ready = Saved.flag(d, "ready", true)
	camped = Saved.flag(d, "camped", not Land.safe(checkpoint))
	for k in Saved.list(d, "seen"):
		_seen[k] = true
	if Saved.flag(d, "chest"):
		chest_open = true
		chest = 2.0
		world.cave.open_chest(1.0)

# ---------- 目標 ----------
func title() -> String:
	if contract == "":
		return "到公告欄接委託"
	if stage == 0 and not ready:
		return "到補給處整理行囊"
	if contract != "source":
		if met():
			return "回獵場守望屋交付"
		return "剝取%s %d/%d" % [Items.name_of(def().parts.keys()[0]), have(), need()]
	match stage:
		0: return "討伐污染野豬 %d/%d" % [count, HUNT]
		1: return "沿小徑往北，攀上藤蔓岩壁"
		2: return "進入廢礦坑，找出污染源"
		3: return "擊敗晶背巨熊"
		4: return "回獵場守望屋回報" if met() else "剝取巨熊的爪牙與結晶核"
	return "委託完成"

## 離自己最近的某種敵人，只找同一區的。還沒剝到驗證部位的屍體優先
func _prey(kind: String, cave: bool) -> Variant:
	var me = world.players[0]
	var best = null
	var bd := 1e9
	for e in world.enemies:
		var c: Array = e.next_cut()
		var body: bool = not c.is_empty() and def().get("parts", {}).has(c[0])
		if (e.alive() or body) and e.kind == kind and (e.pos.x > Cave.X0) == cave:
			var d: float = e.pos.distance_to(me.pos) * (0.3 if body else 1.0)
			if d < bd:
				bd = d
				best = e.at() + Vector3(0, 1, 0)
	return best

## 從森林去礦坑：先到岩壁底下，爬上去再到洞口
func _to_portal(me) -> Vector3:
	return Vector3(Forest.PX, 2.0, Forest.PZ - 0.4) if me.y < 5.0 else Vector3(Forest.PORTAL.x, 8.6, Forest.PORTAL.y)

## 回守望屋
func _to_house(me, in_cave: bool) -> Vector3:
	if in_cave:
		if stage >= 4 and me.pos.y > 8.5:
			return Vector3(Cave.GATE.x, 1.5, Cave.GATE.y)
		return Vector3(Cave.EXIT.x, 1.5, Cave.EXIT.y)
	return Vector3(world.land.house.x - 3.6, 2.0, world.land.house.y - 0.7)

## 目前要去的地方；null 表示不用指引
func marker() -> Variant:
	var me = world.players[0]
	var in_cave: bool = me.pos.x > Cave.X0
	if contract == "":
		return null if not Land.safe(me.pos) else Vector3(world.land.board.x, 2.0, world.land.board.y)
	if stage == 0 and not ready:
		return Vector3(world.land.counter.x, 2.0, world.land.counter.y)
	if met():
		return _to_house(me, in_cave)
	if contract != "source":
		var p = _prey(def().kind, in_cave)
		if p != null:
			return p
		if _prey(def().kind, not in_cave) != null:
			return Vector3(Cave.EXIT.x, 1.5, Cave.EXIT.y) if in_cave else _to_portal(me)
		return _to_house(me, in_cave)      # 附近的都打光了，先回村
	match stage:
		0:
			return _prey("boar", false)
		1:
			return null if in_cave else _to_portal(me)
		2, 3, 4:
			if not in_cave:
				return _to_portal(me)
			if me.pos.distance_to(Cave.ARENA) < 17.0:
				return _prey("bear", true) if stage == 4 else null
			if me.pos.x > 199.0 + Cave.DX or me.pos.y > 8.0:      # 晶洞以後
				if me.pos.y < 3.4 and me.y < 1.0:
					return Vector3(Cave.WALL.c.x, 0.0, Cave.WALL.c.y)
				return Vector3(Cave.SEAL.x, 2.0, Cave.SEAL.y)
			return Vector3(201.5 + Cave.DX, 0.0, -7.6)
	return null

# ---------- 主線階段 ----------
func _advance(s: int) -> void:
	if s <= stage or contract != "source":
		return
	stage = s
	if s == 5:
		_pay()
	world.banner(title(), 3.5)
	Sfx.play("quest", 1.0, -3.0)
	if world.net != null:
		world.net.dirty_quest()
	save()

## 連線時房主送來的階段。回傳有沒有前進
func sync(s: int) -> bool:
	if s <= stage:
		return false
	stage = s
	if s == 5:
		_pay()
	return true

func on_kill(e) -> void:
	if contract == "source" and e.kind == "boar" and stage == 0:
		count += 1
		if count >= HUNT:
			_advance(1)
		else:
			save()
	elif e.boss and contract == "source":
		_advance(4)
	else:
		save()

## 剝到一份素材
func on_carved(id: String) -> void:
	if world.net == null and def().get("parts", {}).has(id) and met() and world.players[0].profile.count(id) == def().parts[id]:
		world.banner("夠了，回守望屋交付" if contract != "source" else title(), 3.0)
		Sfx.play("quest", 1.0, -3.0)
	save()

## 在補給處整理好了
func on_packed(_p) -> void:
	if not ready and contract != "":
		ready = true
		world.banner(title(), 3.0)
	save()

func on_zone(cave: bool) -> void:
	if cave and stage < 2:
		_advance(2)

# ---------- 倒下 ----------
## 全員倒下：掉一半戰利品
func on_wiped() -> void:
	lost = world.players[0].profile.drop_half()
	save()

## 送回村裡休養：重生點回到村莊，外面的野獸會補上
func go_home() -> void:
	if stage == 3:      # 頭目回去睡了，要重新走進去
		stage = 2
	_home()
	world.renew()
	save()

# ---------- 每格 ----------
func _check(id: String, at: Vector2, r: float, yaw: float) -> void:
	for p in world.players:
		if not p.bot and world.is_local(p) and p.alive() and not _seen.has(id) and p.pos.distance_to(at) < r:
			_seen[id] = true
			checkpoint = at + Vector2(sin(yaw), cos(yaw)) * 1.2
			for s in [1.7, -1.7]:      # 站到營火側邊，鏡頭才不會隔著火看主角
				var q: Vector2 = at + Vector2(cos(yaw), -sin(yaw)) * s + Vector2(sin(yaw), cos(yaw)) * 0.8
				var h := Land.height(q.x, q.y)
				if absf(h - Land.height(at.x, at.y)) < 0.5 and world.land.collide(q, 0.5, h)[1] == null:
					checkpoint = q
					break
			check_yaw = yaw
			camped = not Land.safe(at)
			world.banner("已記錄營火", 2.0)
			Sfx.play("quest", 1.0, -8.0)
			save()

## 出門夠久再回村，算一趟結束：外面的野獸補上，營火重新算
func _step_home(dt: float) -> void:
	if world.net != null:
		return
	var me = world.players[0]
	if not Land.safe(me.pos, 1.0):
		_away += dt
	elif _away > AWAY and me.alive() and Land.safe(me.pos, -1.5):
		go_home()

## 營火：[代號, 位置, 多近算到了, 記錄之後面向哪裡]
func _fires() -> Array:
	return world.land.fires() + [["mine", Cave.at(174.0, -19.0), 5.0, 1.2], ["gate", Cave.at(199.0, 23.0), 3.5, -0.9]]

## 療養所還沒做好：走回村裡先當作都治好了，不收錢。在營火旁站著不動 REST 秒算休息過：
## I、II 級的傷治好，III 級先穩住，生命不會補
func _mend(p, dt: float) -> void:
	var w: Wounds = p.wounds
	if w.all().is_empty():
		_rest = 0.0
	elif Land.safe(p.pos, -1.5):
		w.cure()
		world.banner("回到村裡，傷都治好了", 2.5)
	elif p.state == "idle" and w.all().keys().any(func(k): return not w.held(k)) and _fires().any(func(f): return p.pos.distance_to(f[1]) < f[2]):
		_rest += dt
		if _rest >= REST:
			_rest = 0.0
			w.rest(false)
			world.banner("在營火旁休息過，傷好多了", 2.5)
	else:
		_rest = 0.0

func step(dt: float) -> void:
	for f in _fires():
		_check(f[0], f[1], f[2], f[3])
	_step_home(dt)
	if not ready and contract != "" and not Land.safe(world.players[0].pos, 1.0):      # 沒去補給處就出門，也算出發了
		ready = true
	if stage == 2 and world.boss != null:
		_advance(3)
	_chat(dt)
	for p in world.players:
		if p.bot or not world.is_local(p) or not p.alive():
			continue
		_mend(p, dt)
		# 出入礦坑
		if p.pos.x < Cave.X0 and p.y > 5.0 and p.pos.distance_to(world.land.portal) < 1.25:
			world.travel_asked.emit(p, true)
		elif p.pos.x > Cave.X0 and p.pos.distance_to(Cave.EXIT) < 1.3:
			world.travel_asked.emit(p, false)
		# 寶箱
		if not chest_open and p.pos.distance_to(Cave.CHEST) < 1.7 and p.state in ["idle", "run"]:
			chest += dt
			if chest > 0.4:
				chest_open = true
				p.profile.give("flask", 1)
				p.profile.give("tonic", 2)
				p.profile.gain_xp(60)
				world.say(p.ground() + Vector3(0, 1.9, 0), "洗塵囊 +1　蜜鹽角 +2", "g")
				Sfx.play("chest")
				world.fx.sparks(Vector3(Cave.CHEST.x, p.y + 0.7, Cave.CHEST.y), 16)
				save()
		# 交付
		if met() and not done and p.pos.distance_to(Vector2(world.land.house.x - 3.4, world.land.house.y - 0.7)) < 1.8:
			_turn_in()
	if chest_open and chest < 2.0:
		chest += dt
		world.cave.open_chest(smoothstep(0.4, 1.1, chest))

## 同伴一路上的提醒。什麼時候說寫在這裡，說什麼寫在 Companions
func _chat(dt: float) -> void:
	_warn_t -= dt
	if world.buddies.is_empty():
		return
	var me = world.players[0]
	var cave: bool = me.pos.x > Cave.X0
	var out: bool = not Land.safe(me.pos, 1.0)
	if stage == 0 and not cave and me.pos.y > Village.GATE_Z + 3.0:
		world.remark("boar")
	if contract != "" and out and Items.weight(me.profile.supplies()) == 0:
		world.remark("empty")
	if contract != "" and not ready:
		world.remark("pack")
	if me.state == "carve":
		world.remark("carve")
	if out and me.profile.over() > 0.0:
		world.remark("heavy")
	if contract != "source" and met() and out:
		world.remark("enough")
	if not cave and me.pos.distance_to(Vector2(Forest.PX, Forest.PZ)) < 11.0 and me.y < 3.0:
		world.remark("wall")
	elif cave and me.pos.distance_to(Cave.at(214, -6)) < 9.0:
		world.remark("crystal")
	elif cave:
		world.remark("mine")
	if world.boss != null and world.boss.phase == 2:
		world.remark("rain")
	if stage == 4:
		world.remark("dead")
	if _warn_t <= 0.0 and me.alive() and me.hp < me.profile.max_hp() * 0.3 and me.profile.count("tonic") > 0:
		_warn_t = 50.0
		for b in world.buddies:
			if b.me.alive() and b.def.say.has("hurt"):
				b.say("hurt")
				break
