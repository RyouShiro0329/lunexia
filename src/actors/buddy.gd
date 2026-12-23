class_name Buddy
## 同伴的電腦：看狀況填 PlayerInput，讓角色自己跟隨、作戰、閃避、攀爬。
## 角色規則與玩家完全相同，沒有特權，只有落後太遠時會趕到隊伍旁邊。

var world
var me: PlayerActor
var lead: PlayerActor
var input: PlayerInput
var _goal := Vector2.ZERO
var _stuck := 0.0
var _far := 0.0
var _last := Vector2.ZERO
var _tick := 0.0
var _foe = null
var _side := 1.0
var _rest := 0.0
var _flank := 1.0
var _said := {}

func _init(w, actor: PlayerActor, leader: PlayerActor) -> void:
	world = w
	me = actor
	lead = leader
	input = actor.input
	me.bot = true

## 跟著隊長換區
func follow_warp(at: Vector2, yaw: float) -> void:
	me.pos = at
	for o in [Vector2(1.3, -0.6), Vector2(-1.3, -0.6), Vector2(0, -1.6), Vector2(1.5, 0.6), Vector2(-1.5, 0.6)]:      # 找一個沒東西擋住、也不是懸崖的位置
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

## 朝世界方向 d 走（長度＝力道）
func _go(d: Vector2) -> void:
	input.move = Vector2(-d.x, d.y)

func say_once(id: String, text: String) -> void:
	if _said.has(id):
		return
	_said[id] = true
	world.talk("麥琪", text)

func think(dt: float) -> void:
	input.cam_yaw = 0.0
	input.block = false
	input.attack = false
	input.move = Vector2.ZERO
	if not me.alive():
		return
	_rest -= dt
	_tick -= dt
	var gap := me.pos.distance_to(lead.pos)
	var dy := lead.y - me.y
	# 落後太久就趕到隊長身後
	_far = _far + dt if gap > 13.0 or (absf(dy) > 2.6 and lead.on_ground) else 0.0
	if gap > 26.0 or _far > 5.0:
		_far = 0.0
		var at := lead.pos - lead.facing() * 1.6
		if absf(Forest.height(at.x, at.y) - lead.y) > 1.0 or world.forest.collide(at, 0.4, lead.y)[1] != null:
			at = lead.pos
		me.pos = at
		me.yaw = lead.yaw
		me.dir = me.facing()
		me.warp()
		return
	if me.state == "climb":
		input.move = Vector2(0, 1)
		return
	if _tick <= 0.0:
		_tick = 0.25
		_pick_foe()
	if _foe != null and _foe.alive():
		_fight(dt)
	else:
		_follow(dt, gap, dy)
	# 走不動：先試著跳，再換邊
	if input.move.length() > 0.5 and me.state in ["idle", "run"]:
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
	_last = me.pos

func _pick_foe() -> void:
	_foe = null
	var bd := 11.0
	for e in world.enemies:
		if not e.alive() or absf(e.y - me.y) > 3.0 or e.state in ["roam", "sleep"]:
			continue
		if e.pos.distance_to(lead.pos) > 14.0:
			continue
		var d: float = e.pos.distance_to(me.pos) + (2.0 if e.flying else 0.0)
		if d < bd:
			bd = d
			_foe = e
	if _foe != null and _foe.boss:
		say_once("boss", "背上的結晶！繞到後面打，牠會撐不住的。")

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
	if (me.pos - lead.pos).dot(r) * _flank < -0.6:
		_flank = -_flank
	var back := lead.pos + r * _flank * 1.7 + f * 0.7
	_goal = back if gap < 6.0 else lead.pos
	var d := _goal - me.pos
	if gap > 3.0 or (me.state == "run" and d.length() > 0.7 and gap > 1.6):
		_go(d.normalized() * clampf(gap / 4.0, 0.45, 1.0))
	elif me.hp < me.profile.max_hp() * 0.55 and me.profile.count("bandage") > 0:
		input.item = 0.1

func _fight(dt: float) -> void:
	var e = _foe
	var dv: Vector2 = e.pos - me.pos
	var d := dv.length()
	var u := dv / maxf(d, 0.01)
	# 對方要出手而且會波及自己：往旁邊閃
	if e.warning() and d < (3.8 if e.boss else 3.0) and e.facing().dot(-u) > 0.35 and me.state in ["idle", "run", "atk"] and _rest < 0.0 and me.st > 25.0:
		if randf() < 0.85:
			var side := Vector2(e.facing().y, -e.facing().x)
			_go((side * (1.0 if side.dot(-u) > 0.0 else -1.0) - u * 0.4).normalized())
			input.roll = 0.15
		_rest = 0.9
		return
	if e.boss and e.state in ["slam", "roar"] and d < 9.0 and e.t > 0.98 and e.t < 1.2 and me.on_ground:
		input.jump = 0.1
	if me.hp < me.profile.max_hp() * 0.35 and d > 5.0 and me.profile.count("bandage") > 0:
		input.item = 0.1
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
