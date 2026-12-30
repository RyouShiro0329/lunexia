extends GameWorld
## 試招場：地圖、敵人、招式都是正式版的，只換掉委託、生怪與倒下的處理，再加上連擊計數。

const FreeQuest := preload("res://src/trial/quest.gd")
const Dummy := preload("res://src/trial/dummy.gd")
const Hitter := preload("res://src/trial/hitter.gd")
const FIELDS := {      # 名稱、說明、敵人 [種類, 橫向, 往前]
	"dummy": ["稻草野豬", "不會動、打不死，看傷害用", [["dummy", 0, 3.6], ["dummy", -2.6, 5.2], ["dummy", 2.6, 5.2]]],
	"flesh": ["軟、韌、硬", "不會動，頭上寫著怕哪一種", [["soft", 5.2, 4.8], ["tough", 2.7, 4.4], ["hard", -1.2, 4.2]]],
	"wear": ["砍、刺、砸你", "會打你一下，拿來試護具", [["cutter", 3.6, 4.4], ["stabber", 0, 5.0], ["basher", -3.6, 4.4]]],
	"boar": ["野豬 ×2", "會衝鋒，拿來練架槍、盾牆、反擊", [["boar", -3, 9], ["boar", 4, 10]]],
	"wolf": ["狼群 ×4", "會包抄，拿來練範圍招式", [["wolf", -4, 9], ["wolf", 0, 11], ["wolf", 4, 9], ["wolf", 7, 6]]],
	"bat": ["蝙蝠 ×4", "在天上飛，拿來練弓、法杖和空中的招", [["bat", -3, 8], ["bat", 0, 9], ["bat", 3, 8], ["bat", 5, 5]]],
	"mix": ["混戰", "野豬、狼、蝙蝠一起來", [["boar", -4, 9], ["boar", 5, 9], ["wolf", -2, 11], ["wolf", 3, 12], ["bat", 0, 7], ["bat", -5, 6]]],
	"bear": ["晶背巨熊", "頭目，在礦坑深處打。不會暈、不會浮空", [["bear", 0, 9]]],
}

var field := "dummy"
var auto := true                 ## 打完自動補上
var tally := {"n": 0, "dmg": 0.0, "t": 9.0}      ## 這一輪連擊打了幾下、總傷害、離上一下幾秒
var last_used := ""
var _hp := {}
var _wait := -1.0
var _down := -1.0
var _kept := false
var _life := 0.0                 ## 上一格的生命，試護具時拿來算這一下扣了多少

func _init() -> void:
	super()
	quest = FreeQuest.new(self)
	sandbox = {"nocd": false, "god": true, "core": true, "match": true, "tips": true}
	_open_view()

## 起點正後方的樹拿掉：往後滑的招不會把鏡頭塞進樹裡
func _open_view() -> void:
	var c := center()
	var gone := {}
	for k in forest._cols:
		forest._cols[k] = forest._cols[k].filter(func(q):
			if q.kind != "tree" or absf(q.x - c.x) > 6.0 or q.z > c.y or q.z < c.y - 13.0:
				return true
			gone[Vector2(q.x, q.z)] = true
			return false)
	for m in forest.find_children("*", "MultiMeshInstance3D", true, false):
		for i in m.multimesh.instance_count:
			var t: Transform3D = m.multimesh.get_instance_transform(i)
			var at: Vector3 = m.position + t.origin      # 每一塊的位置是相對於那一塊的中心
			if gone.keys().any(func(p): return p.distance_to(Vector2(at.x, at.z)) < 0.1):
				m.multimesh.set_instance_transform(i, t.scaled_local(Vector3.ONE * 0.001))

func used(id: String) -> void:
	last_used = id

func center() -> Vector2:
	return Cave.ARENA + Vector2(0, -6.0) if field == "bear" else Vector2(2.0, 25.5)      # 兩塊林間空地連在一起，往前二十公尺都沒有樹

func spawn_all() -> void:
	pass

func go(f: String) -> void:
	field = f
	if f == "wear":      # 這裡要真的挨打才看得出差別，離開再照原本的設定
		_kept = _kept or sandbox.god
		sandbox.god = false
	elif _kept:
		_kept = false
		sandbox.god = true
	_clear_field()
	_hp.clear()
	_wait = -1.0
	_down = -1.0
	_over = false
	var p = players[0]
	p.set_state("idle")
	p.ult = 100.0
	p.respawn(center(), 0.0)
	p.arm(true, true)
	_life = p.hp
	_fill()

## 補滿：補給至少有一套，all 是連材料一起
const KIT := {"tonic": 3, "moss": 2, "flask": 1, "splint": 1, "char": 1, "balm": 1}
const STUFF := {"bog": 5, "twig": 4, "bark": 5, "resin": 3, "berry": 5, "hide": 2, "pelt": 1, "tusk": 3, "salt": 8, "honey": 3, "bone": 2, "bladder": 1, "horn": 2, "thong": 2}

func stock(all: bool) -> void:
	var bag: Dictionary = players[0].profile.bag
	for k in KIT:
		bag[k] = maxi(bag.get(k, 0), KIT[k])
	if all:
		for k in STUFF:
			bag[k] = maxi(bag.get(k, 0), STUFF[k])
	players[0].profile.changed.emit()

func _fill() -> void:
	var c := center()
	for q in FIELDS[field][2]:
		var at := c + Vector2(q[1], q[2])
		if Hitter.WAYS.has(q[0]):
			add_enemy(Hitter.new(self, at, enemies.size(), q[0]))
			continue
		add_enemy(Dummy.new(self, at, enemies.size(), "" if q[0] == "dummy" else q[0]) if q[0] in ["dummy", "soft", "tough", "hard"] else make_enemy(q[0], at, enemies.size()))
		if q[0] != "bear":
			fx.dust(at.x, at.y, 6, 0.5)

func on_enemy_killed(e, killer) -> void:
	kills += 1
	e.cuts = 99      # 不用剝，直接說皮完不完整
	var l: Array = Items.CARVE.get(e.kind, [])
	if l.size() == 2:
		var k: float = Matchup.pelt(l[1], e.end_way)[1]
		say(e.at() + Vector3(0, e.height + 0.9, 0), "皮完整的機會 %d%%" % roundi(k * 100.0), "g" if k > l[1][1] else "d")
	if killer != null:
		killer.killed(e)
	if e.boss:
		slow(1.6, 0.25)
		boss = null
		boss_state.emit(null)
		hazards.clear()
		cave.set_seal(false)

func on_player_dead(p) -> void:
	if p == players[0]:
		player_event.emit(p, "dead")
		_down = 1.8
		message.emit("倒下了，馬上重來", 1.6)

func step(dt: float) -> void:
	super(dt)
	if _hold > 0.0:
		return
	tally.t += dt
	for e in enemies:
		var was: float = _hp.get(e, e.hp)
		if e.hp < was:
			if tally.t > 2.6:
				tally.n = 0
				tally.dmg = 0.0
			tally.n += 1
			tally.dmg += was - e.hp
			tally.t = 0.0
		_hp[e] = e.hp
	for e in _hp.keys():
		if not enemies.has(e):
			_hp.erase(e)
	var p = players[0]
	p.profile.bag.arrow = 60
	if _down > 0.0:
		_down -= dt
		if _down <= 0.0:
			go(field)
			stock(false)
		return
	if field == "wear" and p.alive():
		if p.hp < _life:
			say(p.ground() + Vector3(0, 2.75, 0), _cost_of(p, _life - p.hp), "r")
		p.wounds.cure()
		p.hp = p.top()
		_life = p.hp
	elif sandbox.god and p.alive():
		p.hp = p.top()
	if auto and enemies.all(func(e): return not e.alive()):
		if _wait < 0.0:
			_wait = 2.4
		_wait -= dt
		if _wait <= 0.0:
			_wait = -1.0
			for e in enemies:
				e.root().queue_free()
			enemies.clear()
			_fill()
	if field != "bear" and p.pos.distance_to(center()) > 26.0:      # 走太遠就把怪叫過來
		for e in enemies:
			e.home = p.pos

## 試護具時頭上跳的字：這一下扣了多少，不穿的話會扣多少。招式學會的減傷兩邊都算在內
func _cost_of(p, lost: float) -> String:
	var near = enemies[0]
	for e in enemies:
		if e.pos.distance_to(p.pos) < near.pos.distance_to(p.pos):
			near = e
	var k := Wear.mul(p.profile.wear, near.how)
	return "扣 %d" % roundi(lost) + ("（沒穿扣 %d）" % roundi(lost / k) if k < 1.0 else "")
