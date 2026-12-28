class_name Villager
## 村民：站在原地，玩家靠近會轉頭看並說一句話。沿用玩家的骨架與待機動作，沒有武器。

var world
var me: PlayerActor
var name := ""
var pre := ""                    ## 模型前綴，用來認出他是不是跟著出門了
var lines: Array = []
var _said := false
var _yaw := 0.0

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
	w.forest.add_child(me.body.root)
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
	me.body.rig.set_tier(1 if d > 14.0 else 0)
	var near := d < 6.0
	me.look_at = p.ground() + Vector3(0, 1.45 * p.body.k if p.body.kin != "" else 1.1, 0) if near else Vector3.ZERO
	me.present(dt)
	if d < 3.6 and not _said:
		_said = true
		world.talk(name, lines[0])
