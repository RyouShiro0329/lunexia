class_name Villager
## 村民：玩家靠近會轉頭看並說一句話。有的站著，有的在兩個地方之間來回走。沿用玩家的骨架與動作，沒有武器。

const WALK := 1.15               ## 走路每秒幾公尺

var world
var me: PlayerActor
var name := ""
var pre := ""                    ## 模型前綴，用來認出他是不是跟著出門了
var lines: Array = []
var _said := false
var _yaw := 0.0
var _ends: Array = []            ## 來回走的兩個地方
var _to := 1
var _rest := 0.0                 ## 到了之後還要站多久
var _skip := 0.0                 ## 遠的時候隔幾格才動一次，累積的時間

func _init(w, def: Array, i: int) -> void:
	world = w
	me = PlayerActor.new(w, PlayerProfile.new(), PlayerInput.new(), 5 + i * 3, def[0])
	me.pos = def[1]
	me.yaw = def[2]
	_yaw = def[2]
	name = def[3]
	pre = def[0]
	lines = def[4]
	me.dir = me.facing()
	me.hide_weapons()
	me.warp()
	w.land.add_child(me.body.root)
	me.trail.visible = false      # 村民不揮刀；掛在身體底下，地圖收掉時一起收
	me.body.root.add_child(me.trail)
	if def.size() > 5 and def[5] != null:
		_ends = [def[1], def[5]]
		_rest = 1.0 + i % 4
	if def.size() > 6:
		me.body.root.scale = Vector3.ONE * def[6]
	me.present(0.016)

func reset() -> void:
	_said = false

func step(dt: float) -> void:
	var p = world.players[0]
	var d: float = p.pos.distance_to(me.pos)
	if d > 40.0 or world.with_us(pre):      # 跟著出門的人不會同時站在村裡
		me.body.root.visible = false
		return
	me.body.root.visible = true
	me.body.rig.set_tier(2 if d > 28.0 else (1 if d > 14.0 else 0))
	_skip += dt
	if d > 22.0 and _skip < 0.06:
		return
	dt = _skip
	_skip = 0.0
	var near := d < 6.0
	me.look_at = p.ground() + Vector3(0, 1.45 * p.body.k if p.body.kin != "" else 1.1, 0) if near else Vector3.ZERO
	if not _ends.is_empty():
		_stroll(dt, d < 4.0)
	me.present(dt)
	if d < 3.6 and not _said:
		_said = true
		world.talk(name, lines[0])

## 走到一頭，站一會兒，再走回去。有人靠近就停下來
func _stroll(dt: float, wait: bool) -> void:
	var want := Vector2.ZERO
	if _rest > 0.0:
		_rest -= dt
	elif not wait:
		var d: Vector2 = _ends[_to] - me.pos
		if d.length() < 0.4:
			_to = 1 - _to
			_rest = randf_range(3.0, 8.0)
		else:
			want = d.normalized() * WALK
			_yaw = atan2(d.x, d.y)
	me.vnow = me.vnow.move_toward(want, dt * 3.0)
	var was: Vector2 = me.pos
	me.pos = world.walk(me.pos, me.pos + me.vnow * dt, me.y, 0.3)[0]
	if want != Vector2.ZERO and me.pos.distance_to(was) < WALK * dt * 0.2 and me.vnow.length() > 1.0:      # 被擋住就回頭
		_to = 1 - _to
		_rest = 1.0
	me.y = Land.height(me.pos.x, me.pos.y)
	me.yaw = lerp_angle(me.yaw, _yaw, 1.0 - exp(-6.0 * dt))
	me.dir = me.facing()
