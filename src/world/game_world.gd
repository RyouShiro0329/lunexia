class_name GameWorld
extends Node3D
## 一場遊戲的全部狀態：地圖、玩家、敵人、投射物、特效、任務進度。
## 所有規則都在 step() 裡推進；連線時敵人由房主推進，其他人只播放收到的狀態。

signal float_text(pos: Vector3, text: String, kind: String)
signal finished(win: bool)
signal player_event(player, what: String)
signal message(text: String, secs: float)
signal spoke(who: String, text: String)
signal travel_asked(player, cave: bool)      ## 走進洞口：先由畫面淡出，再呼叫 travel()
signal boss_state(boss)

const SPAWN_OFFSETS := [Vector2(0, 0), Vector2(1.5, -0.9), Vector2(-1.5, -0.9), Vector2(0, -1.9)]
const STEP_H := 0.55

var land: Land                   ## 現在的戶外地圖
var forest: Land:                ## 舊名字，測試程式還在用
	get: return land
var cave: Cave
var fx: Fx
var feel := Feel.new(self)         ## 打中的感覺，Feel.on 才有作用
var hazards: Hazards
var ghosts: Ghosts
var rift: Rift                   ## 次元斬的畫面
var combo: IaiCombo              ## 次元斬收刀後的 12 下
var projectiles: Projectiles
var fxs: ArtFx                   ## 招式放出來的東西
var ails: Ailments               ## 敵人身上的異常狀態
var sandbox := {"nocd": false, "god": false, "core": false}      ## 試招場的開關，正式遊戲全關。測試另外有 even：傷害取平均，不擲會心
var quest: Quest
var net = null                   ## 連線物件，單人時是 null
var players: Array = []          ## PlayerActor，最多 Game.MAX_PLAYERS
var buddies: Array = []          ## Buddy：操作同伴的電腦
var _smoke_t := 0.0
var folk: Array = []             ## 村民
var _said := {}                  ## 同伴這趟說過哪些提醒
var _ack := 0.0                  ## 上次回應指令的時刻
var enemies: Array = []          ## Enemy
var time := 0.0
var kills := 0
var picked := {}                 ## 這趟撿過的倒木、樹樁：位置 -> 撿了幾次
var dead_ids: Array = []         ## 這趟打倒的敵人編號，存檔接續時不會又活過來
var shake := 0.0
var punch := 0.0
var boss = null
var _hold := 0.0
var calm := 48.0                 ## 沒發現人的敵人離主角多遠就少更新（公尺）。看不到那麼遠的鏡頭可以設近一點
var _slow := 0.0
var _slow_k := 1.0
var _over := false
var _tries := 0                 ## 頭目戰重來過幾次
var _howl := 0.0
var _next_id := 1
var _blobs: Array = []

func _init(map: String = "hunt") -> void:
	Cave.load_data()
	land = make_land(map)
	add_child(land)
	cave = Cave.new()
	add_child(cave)
	fx = Fx.new()
	add_child(fx)
	hazards = Hazards.new(self)
	add_child(hazards)
	ghosts = Ghosts.new(self)
	add_child(ghosts)
	rift = Rift.new(self)
	add_child(rift)
	combo = IaiCombo.new(self)
	projectiles = Projectiles.new(self)
	add_child(projectiles)
	fxs = ArtFx.new(self)
	add_child(fxs)
	ails = Ailments.new(self)
	quest = Quest.new(self)

## 換一張戶外地圖：舊的整張收掉，敵人與村民跟著換。人要站在哪裡由呼叫的人決定
func use_map(map: String) -> void:
	if land.id == map or not map in Voyages.MAPS:
		return
	remove_buddies()
	_clear_field()
	fx.clear()
	folk.clear()      # 村民的身體掛在地圖底下，跟著地圖一起收
	land.queue_free()
	land = make_land(map)
	add_child(land)
	move_child(land, 0)
	settle_folk()

## 場景換了畫風：戶外地圖原地重蓋一次。敵人、同伴、村民、紮的營與撿過的東西都留著
func relook() -> void:
	for f in folk:
		land.remove_child(f.me.body.root)
	var map := land.id
	land.free()
	land = make_land(map)
	add_child(land)
	move_child(land, 0)
	for f in folk:
		land.add_child(f.me.body.root)
	quest.show_camp()
	cave.restyle()

## 村民照地圖的名單站好
func settle_folk() -> void:
	for i in land.folk.size():
		folk.append(Villager.new(self, land.folk[i], i))

## 依代號做出一張戶外地圖
static func make_land(map: String) -> Land:
	if map != "hunt":
		return Isle.new(map)
	return Forest.new()

func add_player(profile: PlayerProfile, input: PlayerInput, who: String = "ryohaku") -> PlayerActor:
	var p: PlayerActor = (Hero if profile.growth != null else PlayerActor).new(self, profile, input, players.size(), who)
	players.append(p)
	add_child(p.body.root)
	add_child(p.trail)
	return p

func remove_player(p: PlayerActor) -> void:
	players.erase(p)
	if p.profile.changed.is_connected(p.refresh_equipment):      # 換主角時角色資料是同一份，舊的那位不能再跟著換裝備
		p.profile.changed.disconnect(p.refresh_equipment)
	p.body.root.queue_free()
	p.trail.queue_free()

func add_enemy(e: Enemy, id: int = 0) -> Enemy:
	e.id = id if id > 0 else _next_id
	_next_id = maxi(_next_id, e.id) + 1
	enemies.append(e)
	add_child(e.root())
	return e

## 依名稱生成敵人（連線時也用這個還原）
func make_enemy(kind: String, p: Vector2, i: int) -> Enemy:
	match kind:
		"wolf":
			return Wolf.new(self, p, i)
		"bat":
			return Bat.new(self, p, i)
		"bear":
			return Bear.new(self, p, i)
	return Boar.new(self, p, i)

## 收掉場上所有敵人與危險區，礦坑的門回到還沒打贏頭目的樣子
func _clear_field() -> void:
	for e in enemies:
		e.state = "dead"      # 還記著牠的人（同伴、鏡頭）就知道不用再追
		e.gone = true
		e.root().queue_free()
	enemies.clear()
	dead_ids.clear()
	projectiles.clear()
	hazards.clear()
	fxs.clear()
	ails.clear()
	boss = null
	_tries = 0
	_next_id = 1
	cave.set_seal(false)
	cave.set_gate(true)
	boss_state.emit(null)

## 換一批敵人：接新委託、休養、出門夠久再回村時（只有單人）。主線已經打倒的頭目不再出現
func renew() -> void:
	_clear_field()
	picked.clear()
	spawn_all()
	if quest.contract == "source" and quest.stage >= 4:
		cave.set_gate(false)
		if not quest.met():      # 打倒了但還沒取核：屍體還在原地
			var e := add_enemy(make_enemy("bear", Cave.ARENA + Vector2(0, 3.5), 0))
			e.hp = 0.0
			e.set_state("dead")
			e.t = 60.0

## 回標題時把放到一半的招式與特效收掉，不然標題畫面會停在那一格（大招會壓暗畫面）
func settle() -> void:
	hazards.clear()
	projectiles.clear()
	fxs.clear()
	fx.flare.clear()
	combo.clear()
	rift.clear()
	shake = 0.0
	punch = 0.0
	feel.clear()
	for p in players:
		p.eye_on = false
		p.rig_flash = 0.0
		if p is Hero and p.alive() and (p.state == "iai" or p.art != ""):
			p.set_state("idle")

## 重新開始一場：敵人重生、玩家回起點
func reset() -> void:
	_clear_field()
	fx.clear()
	kills = 0
	time = 0.0
	_over = false
	_hold = 0.0
	_slow = 0.0
	_said.clear()
	_ack = 0.0
	cave.open_chest(0.0)
	picked.clear()
	quest.reset()
	for b in buddies:
		b.supply()
	for f in folk:
		f.reset()
	if net == null or net.is_host():
		spawn_all()
	for i in players.size():
		if is_local(players[i]):
			players[i].ult = 100.0
			players[i].respawn(land.start + SPAWN_OFFSETS[(i + (randi() % 4 if net != null else 0)) % 4])
	rift.clear()
	combo.clear()
	sync_allies()

## 接續上次的遠征。補給與戰利品照身上剩的算，已經打倒的敵人不會又活過來
func resume(d: Dictionary) -> void:
	var map := Saved.text(d, "map", "hunt")      # 0.23 以前只有獵場村
	if map in Voyages.MAPS:
		use_map(map)
	else:      # 看不懂的地圖：委託留著，位置是那張圖的座標，不能拿來用
		d = d.duplicate()
		for k in ["x", "z", "yaw", "dead", "picked", "hp"]:
			d.erase(k)
	quest.from_dict(d)
	kills = int(d.get("kills", 0))
	time = float(d.get("time", 0.0))
	renew()
	for id in d.get("dead", []):
		var e = enemy_by_id(int(id))
		if e != null and not e.boss:
			dead_ids.append(int(id))
			enemies.erase(e)
			e.root().queue_free()
	for q in Saved.list(d, "picked"):
		if q is Array and q.size() == 3 and q.all(func(v): return v is float or v is int):
			picked[Vector2(q[0], q[1])] = int(q[2])
	var me = players[0]
	me.respawn(quest.checkpoint, quest.check_yaw)
	if not land.marks and Saved.real(d, "hp", 0.0) > 0.0:
		me.hp = minf(Saved.real(d, "hp", 0.0), me.top())
		me.ult = clampf(Saved.real(d, "ult", me.ult), 0.0, 100.0)
	sync_allies()

func spawn_all() -> void:
	for q in land.foes():
		add_enemy(make_enemy(q[0], Vector2(q[1], q[2]), enemies.size()))
	if land.portal == Vector2.INF:      # 這張圖沒有礦坑
		return
	for q in [["bat", 176.0, -20.0], ["bat", 179.0, -15.0], ["bat", 173.0, -16.0], ["wolf", 182.0, -21.0], ["wolf", 183.0, -17.0],
		["bat", 211.0, -8.0], ["bat", 216.0, -3.0], ["wolf", 209.0, -12.0], ["boar", 218.0, -7.0], ["wolf", 214.0, -13.0],
		["bat", 205.0, 17.0], ["bat", 201.0, 21.5]]:
		add_enemy(make_enemy(q[0], Cave.at(q[1], q[2]), enemies.size()))
	if quest.contract == "source" and quest.stage < 4:      # 巨熊只在主線出現
		add_enemy(make_enemy("bear", Cave.ARENA + Vector2(0, 3.5), 0))

# ---------- 給角色與敵人用的查詢 ----------
## 從 a 走到 b：太陡的坡會擋住並沿著走，再推出障礙物。回傳 [位置, 撞到的東西]
func walk(a: Vector2, b: Vector2, y: float, r: float) -> Array:
	var d := b - a
	var l := d.length()
	var hit = null
	if l > 1e-5:
		var q := b + d / l * r
		if Land.height(q.x, q.y) > y + STEP_H:
			var e := 0.25
			var g := Vector2(Land.height(q.x + e, q.y) - Land.height(q.x - e, q.y), Land.height(q.x, q.y + e) - Land.height(q.x, q.y - e))
			hit = {"kind": "slope", "h": 9.0, "x": q.x, "z": q.y}
			if g.length_squared() > 1e-6:
				g = g.normalized()
				d -= g * maxf(0.0, d.dot(g))
				b = a + d
				q = b + d.normalized() * r * 0.5
				if d.length_squared() > 1e-10 and Land.height(q.x, q.y) > y + STEP_H:
					b = a
			else:
				b = a
		if land.deep(b.x, b.y) and not land.deep(a.x, a.y):      # 水太深走不過去，沿著岸滑
			for to in [Vector2(b.x, a.y), Vector2(a.x, b.y), a]:
				if not land.deep(to.x, to.y):
					b = to
					break
	var o := land.collide(b, r, y)
	if o[1] == null:
		o[1] = hit
	return o

func surface(p: Vector2) -> String:
	if p.x > Cave.X0:
		return "step_water" if Land.height(p.x, p.y) < Cave.pool_y else "step_stone"
	return land.floor_at(p)

## 礦坑裡沒有太陽：把烘好的光餵給角色材質
func light_actor(mats: Array, p: Vector2) -> void:
	var ins := p.x > Cave.X0
	for m in mats:
		if m.get_shader_parameter("indoor") != (1.0 if ins else 0.0):
			m.set_shader_parameter("indoor", 1.0 if ins else 0.0)
	if not ins:
		return
	var l := Cave.light(p.x, p.y)
	var a: Vector3 = l[0]
	var w: float = l[1]
	var d: Vector3 = l[2]
	var me = players[0]
	var k := clampf(1.0 - me.pos.distance_to(p) / 7.0, 0.0, 1.0)
	a = a * 1.9 + Vector3(0.20, 0.21, 0.25) + Vector3(0.24, 0.20, 0.15) * k      # 角色要比背景亮一點才看得清楚
	a = Vector3(a.x / (1.0 + 0.4 * a.x), a.y / (1.0 + 0.4 * a.y), a.z / (1.0 + 0.4 * a.z)) * 1.15
	var fl := 0.92 + 0.08 * sin(time * 8.0 + p.x)
	var key := Vector3(1.25, 0.74, 0.36) * minf(1.1, w * 2.0) * fl
	d = d.normalized() if d.length_squared() > 1e-5 else Vector3.UP
	for m in mats:
		m.set_shader_parameter("amb", a)
		m.set_shader_parameter("key", key)
		m.set_shader_parameter("key_dir", d)

func wading(p: Vector2, y: float) -> bool:
	return y < Land.water(p.x, p.y) - 0.15

func wind_at(p) -> Vector3:
	if p.pos.x > Cave.X0:
		return Vector3(0.25, 0, 0.35)
	var k := 0.6 + 0.6 * sin(time * 0.5) + (0.8 if p.y > 5.0 else 0.0)
	return Vector3(1.6 * k, 0, 0.9 * k)

func is_local(p) -> bool:
	return not p.remote

## 同時出手的敵人最多 n 隻
func token(e, n: int) -> bool:
	var c := 0
	for o in enemies:
		if o != e and o.alive() and o.warning() and o.pos.distance_to(e.pos) < 20.0:
			c += 1
	return c < n

func howl_ok() -> bool:
	if time < _howl:
		return false
	_howl = time + 9.0
	return true

func local_dist(p: Vector3) -> float:
	return players[0].ground().distance_to(p) if players.size() > 0 else 99.0

func nearest_player(pos: Vector2):
	var best = null
	var bd := 60.0
	for p in players:
		if not p.alive() or p.hidden() or Land.safe(p.pos):      # 村裡是安全的
			continue
		var d: float = p.pos.distance_to(pos) * (1.25 if p.bot else 1.0)      # 稍微偏好真人玩家
		if d < bd:
			bd = d
			best = p
	return best

## 找最近的敵人。cone 不是 null 時只看 dir 方向、夾角餘弦大於 cone 的
func nearest_enemy(pos: Vector2, maxd: float, dir: Vector2 = Vector2.ZERO, cone = null):
	var best = null
	var bd := maxd
	for e in enemies:
		if not e.alive():
			continue
		var v: Vector2 = e.pos - pos
		var d: float = v.length() - e.radius * 0.5
		if d >= bd:
			continue
		if cone != null and d > 0.01 and v.normalized().dot(dir) < cone:
			continue
		bd = d
		best = e
	return best

## 手邊可以剝取的屍體
func corpse_near(p):
	var best = null
	var bd := 1.3
	for e in enemies:
		if e.next_cut().is_empty() or e.t < 0.8 or absf(e.y - p.y) > 1.6:
			continue
		var d: float = e.pos.distance_to(p.pos) - e.radius
		if d < bd:
			bd = d
			best = e
	return best

## 手邊可以動手的東西：先看屍體，再看倒木、樹樁、水苔
func hand_near(p):
	var e = corpse_near(p)
	if e != null:
		return e
	var q: Array = land.forage_near(p.pos, Forage.REACH, func(w): return picked.get(w[0], 0) < Forage.GIVES[w[1]].size())
	return Forage.new(self, q) if not q.is_empty() and absf(Land.height(q[0].x, q[0].y) - p.y) < 1.6 else null

## 剝下一刀，或撿起一份
func carve(p, e) -> void:
	var c: Array = e.next_cut()
	if c.is_empty():
		return
	if e is Forage:
		e.take()
		p.profile.add(c[0], 1)
		say(p.ground() + Vector3(0, 1.7, 0), "%s +1" % Items.name_of(c[0]), "g")
		Sfx.at("grab", p.ground())
		if net == null:
			quest.save()
		else:
			Game.save_later()
		return
	e.cuts += 1
	fx.blood(e.at() + Vector3(0, 0.3, 0), 6, p.facing())
	if randf() <= c[1]:
		p.profile.add(c[0], 1)
		say(p.ground() + Vector3(0, 1.7, 0), "%s +1" % Items.name_of(c[0]), "g")
		Sfx.at("grab", p.ground())
	else:
		say(p.ground() + Vector3(0, 1.7, 0), "皮破了，賣不掉", "d")
	quest.on_carved(c[0])

func alive_enemies() -> int:
	var n := 0
	for e in enemies:
		if e.alive():
			n += 1
	return n

# ---------- 回饋 ----------
func hitstop(t: float) -> void:
	_hold = maxf(_hold, t * (0.5 if net != null else 1.0))

func add_shake(v: float) -> void:
	shake = maxf(shake, v)
	if v > 0.45:
		punch = maxf(punch, v)
	if v >= 0.8:
		Game.buzz(60)

## 放慢時間 secs 秒（連線時不慢）
func slow(secs: float, k: float) -> void:
	if net == null:
		_slow = secs
		_slow_k = k

func say(pos: Vector3, text: String, kind: String = "") -> void:
	float_text.emit(pos, text, kind)

func banner(text: String, secs: float = 3.0) -> void:
	message.emit(text, secs)

func talk(who: String, text: String) -> void:
	spoke.emit(who, text)

# ---------- 同伴 ----------
## 同伴的角色：武器與造型照 Companions 的資料
func make_companion(id: String) -> PlayerActor:
	var d: Dictionary = Companions.DEFS[id]
	var pf := PlayerProfile.new()
	pf.name = d.name
	pf.slots = d.slots.duplicate()
	pf.active = 0
	var p := add_player(pf, PlayerInput.new(), d.who)
	p.tag = d.name
	p.bot = true
	p.cid = id
	return p

## 這張地圖平常同行的是誰
func partner() -> String:
	return Companions.LOCAL[land.id]

## 加入一名由電腦操作的同伴，跟著第一位玩家
func add_buddy(id: String = partner()) -> PlayerActor:
	var p := make_companion(id)
	var b := Buddy.new(self, p, players[0], id)
	buddies.append(b)
	b.supply()
	return p

func buddy_of(id: String) -> Buddy:
	for b in buddies:
		if b.me.cid == id:
			return b
	return null

func remove_buddy(id: String) -> void:
	var b := buddy_of(id)
	if b != null:
		buddies.erase(b)
		remove_player(b.me)

func remove_buddies() -> void:
	while not buddies.is_empty():
		remove_buddy(buddies[-1].me.cid)

## 委託安排的 NPC 該在就在、該走就走。連線時只有房主管，隊伍滿了就不加
func sync_allies() -> void:
	var want: Array = quest.def().get("with", []) if (net == null or net.is_host()) and not quest.elsewhere() else []      # 委託在別張地圖，人就在那邊等
	for b in buddies.duplicate():
		if b.me.cid != partner() and not want.has(b.me.cid):
			remove_buddy(b.me.cid)
	for id in want:
		if buddy_of(id) == null and players.size() < Game.MAX_PLAYERS:
			add_buddy(id)
			buddy_of(id).follow_warp(players[0].pos, players[0].yaw)
			if Land.safe(players[0].pos) and not quest.ready:      # 接續遠征、搭船回來都已經認識了，不用再打招呼
				buddy_of(id).say("start")

## 這個村民是不是正跟著隊伍（包括房主那邊的）
func with_us(pre: String) -> bool:
	for p in players:
		if p.cid != "" and Companions.DEFS[p.cid].folk == pre:
			return true
	return false

## 真人要進來但隊伍滿了：NPC 先讓位
func make_room() -> void:
	while players.size() >= Game.MAX_PLAYERS and not buddies.is_empty():
		var p: PlayerActor = buddies[-1].me
		banner("%s把位子讓出來，先回村了" % p.tag, 3.0)
		remove_buddy(p.cid)

## 對所有同伴下指令：follow、attack、hold
func order(what: String) -> void:
	for b in buddies:
		b.command(what)
	if time - _ack > 2.0 or _ack == 0.0:      # 連按時不要一直回話
		for b in buddies:
			if b.me.alive():
				_ack = maxf(time, 0.01)
				b.say(what)
				break

## 路上的提醒，每句一趟只說一次。由排在前面、醒著、而且有這句台詞的同伴來說
func remark(id: String) -> void:
	if _said.has(id):
		return
	for b in buddies:
		if b.me.alive() and b.def.say.has(id):
			_said[id] = true
			b.say(id)
			return

func on_dodge(p) -> void:
	if p.dodge_t > 0.0:
		return
	p.dodge_t = 0.6
	say(p.ground() + Vector3(0, 1.9, 0), "看破", "y")
	p.mp = minf(100.0, p.mp + 18.0)
	p.gain_ult(9.0)
	p.st = minf(p.profile.max_st(), p.st + 20.0)
	p.dodged()
	slow(0.42, 0.35)
	Sfx.at("dodge", p.ground())
	fx.after_image(p)

func boss_start(e) -> void:
	boss = e
	cave.set_seal(true, net == null)
	fx.shards(Vector3(Cave.SEAL.x, 1.0, Cave.SEAL.y), 20, e.crystal)
	boss_state.emit(e)
	banner("晶背巨熊", 3.2)

func on_enemy_killed(e, killer) -> void:
	kills += 1
	dead_ids.append(e.id)
	for p in players:      # 合作：經驗每人各一份。素材要自己去剝，每個人的刀數也各算各的
		if p.bot or not is_local(p):
			continue
		var ups: int = p.profile.gain_xp(e.xp)
		if ups > 0:
			player_event.emit(p, "level")
		var w: String = p.profile.growth.main
		var was: int = p.profile.growth.lv(w)
		if p.profile.growth.gain(w, e.xp) > 0:
			player_event.emit(p, "skill")
			if Arts.stage_at(p.profile.growth.lv(w)) > Arts.stage_at(was):
				player_event.emit(p, "job")
	if killer != null:
		killer.killed(e)
	if e.boss:
		slow(1.6, 0.25)
		boss = null
		boss_state.emit(null)
		hazards.clear()
		cave.set_seal(false)
		cave.set_gate(false)
		fx.shards(Vector3(Cave.SEAL.x, 1.0, Cave.SEAL.y), 26, e.crystal)
	quest.on_kill(e)

func on_player_dead(p) -> void:
	if p.bot:
		p.down_t = 9.0
		banner("%s倒下了，靠過去可以扶起來" % p.tag, 3.0)
		return
	player_event.emit(p, "dead")
	p.down_t = 16.0
	for o in players:
		if o.alive() and (not o.bot or net != null):      # 連線時還有 NPC 站著，就有機會被扶起來
			return
	if not _over:
		_over = true
		quest.on_wiped()
		finished.emit(false)

## 倒下之後。home 是送回村裡休養（外面的敵人會補上），否則回到最近的營火：頭目回滿血，其他敵人維持原狀。
## 兩種都不會補回用掉的補給，戰利品在倒下時已經掉了一半
func retry(home: bool = false) -> void:
	_over = false
	if home:
		quest.go_home()
	hazards.clear()
	projectiles.clear()
	fxs.clear()
	ails.clear()
	if boss != null and (net == null or net.is_host()):
		_tries += 1
		boss.hp = boss.max_hp * maxf(0.64, 1.0 - 0.12 * _tries)      # 上一戰的傷沒有全好，愈打愈有機會
		boss.phase = 1
		boss.woke = false
		boss.pos = boss.home
		boss.set_state("sleep")
		boss.q.reset_pose(boss.at(), boss.yaw)
		boss = null
		cave.set_seal(false)
		boss_state.emit(null)
	for e in enemies:
		if e.alive() and not e.boss and not e.ghost:
			e.pos = e.home
			e.hp = e.max_hp
			e.set_state("roam")
	for i in players.size():
		if is_local(players[i]) and (net == null or not players[i].alive()):
			players[i].respawn(quest.checkpoint + SPAWN_OFFSETS[i % 4] * 0.8, quest.check_yaw)

func net_react(e, what: String) -> void:
	if net != null:
		net.send_react(e, what)

func enemy_by_id(id: int):
	for e in enemies:
		if e.id == id:
			return e
	return null

func net_hit(e, info: Dictionary) -> void:
	if net != null:
		net.send_hit(e, info)

## 把玩家連同同伴放到這裡
func put(p, at: Vector2, yaw: float) -> void:
	p.pos = at
	p.yaw = yaw
	p.dir = p.facing()
	p.warp()
	if p == players[0]:
		for b in buddies:
			b.follow_warp(at, yaw)

## 搭船到另一張地圖，在那邊的碼頭下船。只有單人能搭
func sail(map: String) -> void:
	use_map(map)
	renew()
	put(players[0], land.dock, land.dock_yaw)
	quest.arrive()
	sync_allies()

## 換區：把本機玩家與同伴一起移過去
func travel(p, to_cave: bool) -> void:
	var at := Cave.START if to_cave else land.portal_out
	var yaw := 0.0 if to_cave else PI
	put(p, at, yaw)
	quest.on_zone(to_cave)

# ---------- 每格 ----------
func step(dt: float) -> void:
	shake = maxf(0.0, shake - dt * 1.6)
	punch = maxf(0.0, punch - dt * 4.0)
	rift.step(dt)
	combo.step(dt)
	if Feel.on:
		feel.step(dt, _hold > 0.0)
	if _hold > 0.0:
		_hold -= dt
		if Feel.on:      # 停住的那一下，血已經開始噴
			fx.step(dt * 0.3)
		else:
			fx.flare.step(dt * 0.35)      # 頓格時特效仍慢慢走
		return
	if _slow > 0.0:
		_slow -= dt
		dt *= lerpf(1.0, _slow_k, clampf(_slow * 6.0, 0.0, 1.0))
	elif net == null and players.size() > 0 and players[0].eye_on:
		dt *= 0.55
	var me = players[0]
	var real := dt
	if me.state == "iai" and net == null and not me._clicked:      # 次元斬：蓄力時四周變慢，斬擊到收刀之間時間停住
		dt *= 0.22 if me.iai_p == 0 else 0.0
	time += dt
	for b in buddies:
		b.think(dt)
	if land.visible:
		for f in folk:
			f.step(dt)
		_smoke_t -= dt
		var chimneys: Array = land.hearths(players[0].pos) if _smoke_t <= 0.0 else []
		if not chimneys.is_empty():      # 農舍的炊煙
			_smoke_t = 0.35
			fx.add(chimneys[randi() % chimneys.size()], Vector3(0.35, 0.8, 0.2), randf_range(0.35, 0.55), randf_range(2.6, 3.6), Color(0.80, 0.82, 0.86, 0.55), 0.0, 0.4, 0.5)
	for p in players:
		var k: float = real if p == me else dt
		if k > 0.0:
			var n: int = feel.cuts(p, k) if Feel.on else 1
			for i in n:
				p.step(k / n)
				p.input.tick(k / n)
				if _hold > 0.0:      # 打中了，剩下的不走
					break
	if dt > 0.0:
		ails.pre()
	for e in enemies:
		if dt <= 0.0:
			break
		var near: float = me.pos.distance_to(e.pos)
		if net != null:
			for p in players:
				near = minf(near, p.pos.distance_to(e.pos))
		if (me.pos.x > Cave.X0) != (e.pos.x > Cave.X0) and (net == null or not _anyone_near(e)):
			if e.state != "roam" and e.alive() and not e.boss:
				e.set_state("roam")
			continue
		if near > calm and e.state in ["roam", "sleep"] and Engine.get_process_frames() % 6 != e.id % 6:
			continue      # 遠處的敵人少更新
		e.step(dt)
	for i in range(enemies.size() - 1, -1, -1):
		if enemies[i].gone and not enemies[i].boss:
			enemies[i].root().queue_free()
			enemies.remove_at(i)
	_step_tiers(me)
	if dt > 0.0:
		projectiles.step(dt)
		fxs.step(dt)
		ails.step(dt)
		hazards.step(dt)
		fx.ambient(dt, me)
	fx.step(real)
	ghosts.step(me)
	quest.step(dt)
	_step_blobs()

## 用了一招（試招場拿來計數）
func used(_id: String) -> void:
	pass

## 次元斬途中，範圍內敵人身上的刀光（只有畫面，傷害在收刀時算）
func rift_spark(p, r: float, i: int) -> void:
	var l := IaiCombo.within(self, p, r)
	if l.size() > 0:
		var e = l[i / 2 % l.size()]
		fx.impact(e.at() + Vector3(randf_range(-0.4, 0.4), e.hover + e.height * randf_range(0.3, 0.9), randf_range(-0.4, 0.4)), true, true, true)

## 依距離決定每隻角色畫多細
func _step_tiers(me) -> void:
	for e in enemies:
		var k := 1.9 if e.boss else 1.0
		var d: float = e.pos.distance_to(me.pos) / k
		var far: bool = (e.pos.x > Cave.X0) != (me.pos.x > Cave.X0)
		if e.rig_mesh() != null:
			e.rig_mesh().set_tier(3 if far or d > 62.0 else (2 if d > 30.0 else (1 if d > 15.0 else 0)))
	for p in players:
		if p != me:
			p.body.rig.set_tier(1 if p.pos.distance_to(me.pos) > 15.0 else 0)

## 擋在鏡頭與主角之間的同伴自動變淡
func clear_view(from: Vector3, dt: float) -> void:
	var me = players[0]
	var ab: Vector3 = me.ground() + Vector3(0, 1.0, 0) - from
	for p in players:
		if p == me:
			continue
		var q: Vector3 = p.ground() + Vector3(0, 0.9, 0) - from
		var k: float = q.dot(ab) / ab.length_squared()
		var on: bool = k > 0.0 and k < 0.92 and (q - ab * k).length() < 0.9
		p.veil = move_toward(p.veil, 1.0 if on else 0.0, dt * 5.0)
		p.body.set_near(lerpf(p.body.near, maxf(p.body.near, q.length() * 1.8), p.veil))

func _anyone_near(e) -> bool:
	for p in players:
		if (p.pos.x > Cave.X0) == (e.pos.x > Cave.X0):
			return true
	return false

## 腳下的圓影，跳起來時留在地面，方便判斷落點
func _step_blobs() -> void:
	var l: Array = []
	for p in players:
		l.append([p.pos, p.y, 0.40, p.pos.x > Cave.X0])
	for e in enemies:
		if not e.gone and (e.alive() or e.t < 4.0) and (e.pos.x > Cave.X0) == (players[0].pos.x > Cave.X0) and e.pos.distance_to(players[0].pos) < 40.0:
			l.append([e.pos, e.y + e.hover, e.radius * 1.25, e.pos.x > Cave.X0])
	while _blobs.size() < l.size():
		var m := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2.ONE * 2.0
		m.mesh = pm
		var bm := ShaderMaterial.new()
		bm.shader = preload("res://shaders/blob.gdshader")
		bm.render_priority = -1
		m.material_override = bm
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_blobs.append(m)
	for i in _blobs.size():
		var m: MeshInstance3D = _blobs[i]
		m.visible = i < l.size()
		if not m.visible:
			continue
		var p: Vector2 = l[i][0]
		var g := Land.height(p.x, p.y)
		var up: float = clampf(l[i][1] - g, 0.0, 6.0)
		var e := 0.3
		var n := Vector3(Land.height(p.x - e, p.y) - Land.height(p.x + e, p.y), 2.0 * e, Land.height(p.x, p.y - e) - Land.height(p.x, p.y + e)).normalized()
		var x := Vector3.RIGHT - n * n.x
		x = x.normalized()
		var s: float = l[i][2] * (1.0 - up * 0.07)
		m.transform = Transform3D(Basis(x * s, n, x.cross(n) * s), Vector3(p.x, g + 0.03, p.y))
		(m.material_override as ShaderMaterial).set_shader_parameter("power", (0.55 if l[i][3] else 0.30) * (1.0 - up * 0.08))
