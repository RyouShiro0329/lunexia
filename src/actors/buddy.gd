class_name Buddy
## 同伴的電腦：看狀況填 PlayerInput，讓角色自己跟隨、作戰、閃避、攀爬、扶人。所有同伴共用，差別只在 Companions 的資料。
## 角色規則與玩家完全相同，沒有特權，只有落後太遠時會趕到隊伍旁邊。
## 指令三種：follow 跟緊（預設，只打靠近隊長的敵人）、attack 進攻（主動找附近的敵人，打完自動回到跟緊）、hold 守住這裡。

const LEASH := {"follow": 9.0, "attack": 20.0, "hold": 8.0}      ## 敵人離隊長（守住時是離守的位置）多遠以內才打
const SHOOT := 17.0              ## 弓手開弓的最遠距離
const HOLD_MAX := 45.0           ## 守住時隊長走得比這遠，就自己跟上去

var world
var me: PlayerActor
var lead: PlayerActor
var input: PlayerInput
var def: Dictionary
var order := "follow"
var post := Vector2.ZERO         ## 守住的位置
var went := false                ## 已經跟著出過大門
var _goal := Vector2.ZERO
var _stuck := 0.0
var _far := 0.0
var _last := Vector2.ZERO
var _tick := 0.0
var _foe = null
var _side := 1.0
var _rest := 0.0
var _flank := 1.0
var _calm := 0.0                 ## 進攻時已經多久找不到敵人
var _clear := true               ## 弓手和目標之間沒有東西擋住

func _init(w, actor: PlayerActor, leader: PlayerActor, id: String) -> void:
	world = w
	me = actor
	lead = leader
	def = Companions.DEFS[id]
	input = actor.input
	me.bot = true
	me.cid = id
	_flank = 1.0 if world.buddies.size() % 2 == 0 else -1.0      # 兩名同伴各走一邊

## 自己帶滿補給
func supply() -> void:
	me.profile.set_supplies({"arrow": 60, "bandage": 3})

func say(id: String) -> void:
	if def.say.has(id):
		world.talk(def.name, def.say[id])

func command(what: String) -> void:
	order = what
	post = me.pos
	_calm = 0.0
	_tick = 0.0
	if what != "attack":
		me.mark = null

## 跟著隊長換區
func follow_warp(at: Vector2, yaw: float) -> void:
	if order == "hold":
		order = "follow"
	me.pos = at
	var l := [Vector2(1.3, -0.6), Vector2(-1.3, -0.6), Vector2(0, -1.6), Vector2(1.5, 0.6), Vector2(-1.5, 0.6)]
	for i in l.size():      # 找一個沒東西擋住、不是懸崖、也沒有別的同伴的位置
		var o: Vector2 = l[(i + world.buddies.find(self)) % l.size()]
		var q: Vector2 = at + Vector2(cos(yaw), -sin(yaw)) * o.x + Vector2(sin(yaw), cos(yaw)) * o.y
		var h := Forest.height(q.x, q.y)
		if absf(h - Forest.height(at.x, at.y)) < 0.6 and world.forest.collide(q, 0.5, h)[1] == null:
			me.pos = q
			break
	me.yaw = yaw
	me.dir = me.facing()
	var dead := me.state == "dead"
	me.warp()
	if dead:
		me.hp = me.profile.max_hp() * 0.5

## 朝世界方向 d 走（長度＝力道）。弓手瞄準時 cam_yaw 會轉向目標，所以要換算回來
func _go(d: Vector2) -> void:
	var s := sin(input.cam_yaw)
	var c := cos(input.cam_yaw)
	input.move = Vector2(s * d.y - c * d.x, s * d.x + c * d.y)

func think(dt: float) -> void:
	input.cam_yaw = 0.0
	input.block = false
	input.attack = false
	input.move = Vector2.ZERO
	if not me.alive():
		return
	_rest -= dt
	_tick -= dt
	if not Village.inside(lead.pos, 1.0):
		went = true
	elif me.profile.count("arrow") < 60 and Village.inside(me.pos):
		supply()
	var gap := me.pos.distance_to(lead.pos)
	var dy := lead.y - me.y
	if order == "hold" and (gap > HOLD_MAX or lead.in_cave() != me.in_cave()):
		order = "follow"
		say("lost")
	if order != "hold" and _catch_up(dt, gap, dy):
		return
	if me.state == "climb":
		input.move = Vector2(0, 1)
		return
	if _tick <= 0.0:
		_tick = 0.25
		_pick_foe()
	if order == "attack":      # 附近清乾淨了就自己回來
		_calm = 0.0 if _foe != null else _calm + dt
		if _calm > 3.0:
			order = "follow"
	var down = _fallen()
	if down != null:
		_rescue(down)
	elif _foe != null and _foe.alive():
		if def.style == "shoot" and _shoot(dt):
			pass
		else:
			_fight(dt)
	else:
		_ready_main()
		if order == "hold":
			_guard()
		else:
			_follow(dt, gap, dy)
	_unstick(dt)
	_last = me.pos

## 落後太久就趕到隊長身後
func _catch_up(dt: float, gap: float, dy: float) -> bool:
	_far = _far + dt if gap > 13.0 or (absf(dy) > 2.6 and lead.on_ground) else 0.0
	if gap <= 26.0 and _far <= 5.0:
		return false
	_far = 0.0
	var at := lead.pos - lead.facing() * 1.6
	if absf(Forest.height(at.x, at.y) - lead.y) > 1.0 or world.forest.collide(at, 0.4, lead.y)[1] != null:
		at = lead.pos
	me.pos = at
	me.yaw = lead.yaw
	me.dir = me.facing()
	me.warp()
	return true

## 走不動：先試著跳，再換邊
func _unstick(dt: float) -> void:
	if input.move.length() <= 0.5 or not me.state in ["idle", "run"]:
		return
	if me.pos.distance_to(_last) < 1.2 * dt:
		_stuck += dt
		if _stuck > 0.35 and _stuck < 0.6:
			input.jump = 0.1
		elif _stuck > 0.6:
			_side = -_side
			_stuck = 0.0
		_go((_goal - me.pos).normalized().rotated(_side * 1.2))
	else:
		_stuck = maxf(0.0, _stuck - dt * 2.0)

func _pick_foe() -> void:
	var was = _foe
	_foe = null
	var from: Vector2 = post if order == "hold" else lead.pos
	var bd := 99.0
	for e in world.enemies:
		if not e.alive() or absf(e.y - me.y) > 3.0 or e.state == "sleep" or (e.state == "roam" and order != "attack"):
			continue
		if e.pos.distance_to(from) > LEASH[order] + (e.radius if e.boss else 0.0) + (9.0 if def.style == "shoot" else 0.0) + (3.0 if e == was else 0.0):
			continue
		var d: float = e.pos.distance_to(me.pos) + (2.0 if e.flying else 0.0) - (1.5 if e == was else 0.0)
		if order == "attack" and e.pos.distance_to(lead.pos) < 4.0:      # 優先幫隊長解圍
			d -= 4.0
		if d < bd:
			bd = d
			_foe = e
	me.mark = _foe
	if _foe != null:
		_clear = def.style != "shoot" or _sees(_foe)
		if _foe.boss:
			world.remark("boss")

## 箭道上沒有樹、岩石、牆擋著
func _sees(e) -> bool:
	var a := me.ground() + Vector3(0, 1.1, 0)
	var b: Vector3 = e.at() + Vector3(0, e.hover + e.height * 0.6, 0)
	var n := ceili(a.distance_to(b) / 0.5)
	for i in range(1, n - 1):
		var p := a.lerp(b, float(i) / n)
		if world.forest.blocked(Vector2(p.x, p.z), p.y):
			return false
	return true

# ---------- 平時 ----------
## 收起備用武器，換回主武器
func _ready_main() -> void:
	if me.profile.active != 0 and me.state in ["idle", "run"] and (def.style != "shoot" or me.profile.count("arrow") > 0):
		input.swap = 0.1

func _follow(dt: float, gap: float, dy: float) -> void:
	# 需要攀爬時走向藤蔓牆
	if dy > 2.4 and lead.state in ["climb", "mantle", "idle", "run"]:
		var w: Dictionary = Cave.WALL if me.in_cave() else {"c": Vector2(Forest.PX, Forest.PZ - 0.12), "n": Vector2(0, -1)}
		var foot: Vector2 = w.c + w.n * 0.5 + Vector2(clampf(me.pos.x - w.c.x, -2.0, 2.0), 0)
		if foot.distance_to(me.pos) < 16.0:
			_goal = foot
			_go((foot - me.pos).normalized() if foot.distance_to(me.pos) > 0.4 else -w.n)
			return
	# 走在隊長側前方，不擋鏡頭
	var f := lead.facing()
	var r := Vector2(f.y, -f.x)
	if world.buddies.size() < 2 and (me.pos - lead.pos).dot(r) * _flank < -0.6:
		_flank = -_flank
	var back := lead.pos + r * _flank * 1.7 + f * 0.7
	_goal = back if gap < 6.0 else lead.pos
	var d := _goal - me.pos
	if gap > 3.0 or (me.state == "run" and d.length() > 0.7 and gap > 1.6):
		_go(d.normalized() * clampf(gap / 4.0, 0.45, 1.0))
	else:
		_bandage(0.55)

## 守住：回到原本的位置站好
func _guard() -> void:
	_goal = post
	var d := post - me.pos
	if d.length() > (0.6 if me.state == "run" else 1.4):
		_go(d.normalized() * clampf(d.length() / 3.0, 0.45, 1.0))
	else:
		_bandage(0.55)

func _bandage(k: float) -> bool:
	if me.hp < me.profile.max_hp() * k and me.profile.count("bandage") > 0:
		input.item = 0.1
		return true
	return false

# ---------- 扶人 ----------
## 需要去扶的隊友：敵人正貼著自己時先打
func _fallen():
	if _foe != null and _foe.alive() and _foe.pos.distance_to(me.pos) < 4.0 + _foe.radius:
		return null
	var best = null
	var bd := 22.0 if order != "hold" else 10.0
	for p in world.players:
		if p != me and p.state == "dead" and absf(p.y - me.y) < 2.5 and p.pos.distance_to(me.pos) < bd:
			bd = p.pos.distance_to(me.pos)
			best = p
	return best

func _rescue(p) -> void:
	if _goal.distance_to(p.pos) > 0.5:
		say("rescue")
	_goal = p.pos
	if me.pos.distance_to(p.pos) > 1.2:
		_go((p.pos - me.pos).normalized())

# ---------- 作戰 ----------
## 對方要出手而且會波及自己：往旁邊閃。回傳這一格是不是在閃
func _dodge(e, u: Vector2, d: float) -> bool:
	if e.boss and e.state in ["slam", "roar"] and d < 9.0 and e.t > 0.98 and e.t < 1.2 and me.on_ground:
		input.jump = 0.1
	if e.warning() and d < (3.8 if e.boss else 3.0) and e.facing().dot(-u) > 0.35 and me.state in ["idle", "run", "atk", "draw"] and _rest < 0.0 and me.st > 25.0:
		if randf() < 0.85:
			var side := Vector2(e.facing().y, -e.facing().x)
			_go((side * (1.0 if side.dot(-u) > 0.0 else -1.0) - u * 0.4).normalized())
			input.roll = 0.15
		_rest = 0.9
		return true
	return false

## 弓手：保持距離、看得到才射。敵人貼上來或沒有箭就回傳 false，改用刀
func _shoot(_dt: float) -> bool:
	var e = _foe
	var dv: Vector2 = e.pos - me.pos
	var d: float = dv.length() - e.radius
	var u := dv.normalized()
	var melee: bool = me.wdef().type == "melee"
	if me.profile.count("arrow") <= 0 or d < (3.6 if melee else 2.0):
		if not melee and me.state in ["idle", "run"]:
			input.swap = 0.1
		return false
	if melee:
		if me.state in ["idle", "run"]:
			input.swap = 0.1
		return true
	input.cam_yaw = atan2(u.x, u.y)
	if _dodge(e, u, d):
		return true
	if d > 6.0 and _bandage(0.35):
		return true
	_goal = e.pos
	if d > SHOOT or not _clear:      # 太遠或被擋住：往前繞到看得見的地方
		_go((u + Vector2(u.y, -u.x) * _side * (0.0 if _clear else 1.0)).normalized())
	else:
		if d < 6.5:      # 邊退邊瞄
			_goal = me.pos - u * 3.0 + Vector2(u.y, -u.x) * _side
			_go((_goal - me.pos).normalized())
		if me.state == "draw":
			input.attack = me.draw_t < 0.97
			if not input.attack:
				_rest = randf_range(0.25, 0.7)
		elif _rest < 0.0 and me.st > 20.0 and me.state in ["idle", "run"]:
			input.attack = true
	return true

func _fight(_dt: float) -> void:
	var e = _foe
	var dv: Vector2 = e.pos - me.pos
	var d := dv.length()
	var u := dv / maxf(d, 0.01)
	if _dodge(e, u, d):
		return
	if d > 5.0 and _bandage(0.35):
		return
	if me.wdef().type != "melee":
		if me.state in ["idle", "run"]:
			input.swap = 0.1
		return
	# 站到敵人背後或側面
	var want: Vector2 = e.pos - e.facing() * (e.radius + 0.7) if e.target != me else e.pos - u * (e.radius + 0.75)
	_goal = want
	var g := want - me.pos
	if d > e.radius + 1.05:
		var mv := g.normalized()
		if e.target != me and u.dot(e.facing()) < 0.0 and d < 3.5:      # 不從正面穿過去
			mv = (mv + Vector2(u.y, -u.x) * _side * 1.2).normalized()
		_go(mv)
	elif me.st > 18.0 and _rest < 0.0 and me.state in ["idle", "run", "atk"]:
		me.dir = u if me.state != "atk" else me.dir
		input.attack = fmod(world.time, 0.24) < 0.12      # 點放＝輕擊連段
		if me.combo_i >= 3 and me.state != "atk":
			_rest = randf_range(0.35, 0.9)
