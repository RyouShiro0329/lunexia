class_name RailBear
extends Haunt
## 首領「吞軌者」：揮爪可以擋；立起來重砸、刨地衝撞、結晶地刺都擋不住。引牠衝撞去撞石頭或樹會暈。半血之後變快、每次重砸都帶地刺。

var phase := 1
var chain := 0
var way := Vector2.ZERO
var spiked := false
var step_t := 0.0
var woke := false

func _init(w, p: Vector2, index: int) -> void:
	super(w, "rail", p, index)
	boss = true
	yaw = PI

func fast() -> float:
	return 1.0 if phase == 1 else 1.18

func hard() -> bool:
	return super() or state == "prep" or state == "charge"

func warning() -> bool:
	return super() or state == "prep" or state == "charge"

func striking() -> bool:
	return state in ["atk", "prep", "charge"]

func stun_state() -> bool:
	return state == "stun"

func resist() -> int:
	return 3

func omen() -> Dictionary:
	if state == "prep" or state == "charge":
		var k := clampf(t / (_long("prep") / rate), 0.0, 1.0) if state == "prep" else 1.0
		return {"shape": "line", "len": 9.0 if state == "prep" else 3.5, "wide": 0.95, "k": k, "hard": true}
	return super()

func _wake() -> void:
	if woke:
		return
	woke = true
	set_state("roar")
	play("roar", 0.8)
	spiked = true      # 醒來那一吼不出地刺
	world.boss = self
	world.boss_state.emit(self)
	world.banner("吞軌者", 3.2)

func set_state(s: String) -> void:
	super(s)
	spiked = false

func think(dt: float) -> void:
	poise = maxf(0.0, poise - dt * 9.0)
	armor -= dt
	if target == null:
		play("idle", 1.0, false)
		return
	var dv: Vector2 = target.pos - pos
	var d := maxf(dv.length(), 0.001)
	var u := dv / d
	var l := d / M
	var ty := atan2(u.x, u.y)
	var q := fast()
	match state:
		"roam":
			play("idle", 0.8, false)
			if d < 10.0:
				_wake()
		"roar":
			if fi >= 3 and fi <= 7:
				world.add_shake(0.12)
			if fi >= 3 and not spiked:
				spiked = true
				_erupt(target.pos, 3 + phase)
			if ended:
				set_state("chase")
				cd = 0.3
		"chase":
			face(ty, 3.6 * q, dt)
			if cd <= 0.0:
				_choose(u, l, q)
			elif l < 58.0:
				play("idle", 1.2, false)
			else:
				play("walk", 1.35 * q, false)
				go(facing(), (c.walk + 26.0) * M * q, dt)
		"atk":
			_swing(dt, u, l, q)
		"prep":
			face(ty, 3.0, dt)
			if ended:
				set_state("charge")
				play("run", 1.05)
				way = u
				yaw = ty
				Sfx.at("roar", at(), 1.3, -2.0)
		"charge":
			_charge(dt, u, l, q)
		"stun":
			if t > 2.0:
				set_state("chase")
				cd = 0.1

func _choose(u: Vector2, l: float, q: float) -> void:
	var r := randf()
	chain = randi() % 2 if phase == 1 else 1 + randi() % 2
	if phase == 2 and r < 0.2:
		set_state("roar")
		play("roar", 1.15)
		Sfx.at("roar", at(), 1.0, 5.0)
	elif l < 84.0:
		_strike("slam" if r > 0.68 else ("sw1" if r > 0.32 else "sw2"), u, q)
	elif l < 135.0 and r < 0.45:
		_strike("slam", u, q)
	elif l > 105.0 and r < 0.8:
		set_state("prep")
		play("prep", 0.95 * q)
		Sfx.at("growl", at(), 0.55, 4.0)
	else:
		cd = 0.5

func _strike(a: String, u: Vector2, r: float) -> void:
	yaw = atan2(u.x, u.y)
	set_state("atk")
	play(a, r)
	Sfx.at("growl", at(), 0.6, 2.0)

func _swing(dt: float, u: Vector2, l: float, q: float) -> void:
	if anim != "slam":
		_attack(dt, u, l)
	else:
		var h := hitframe()
		if fi < h - 3:
			face(atan2(u.x, u.y), 3.2, dt)
		elif fi < h:
			go(facing(), 120.0 * M, dt)
		elif fi <= h + 1 and not hit_done:
			_slam()
		if ended:
			set_state("chase")
	if state != "chase":
		return
	cd = randf_range(c.cd[0], c.cd[1]) / q
	if anim == "sw1" and l < 120.0 and chain > 0:
		chain -= 1
		_strike("sw2", u, q * 1.1)
	elif anim == "sw2" and l < 130.0 and chain > 0:
		chain -= 1
		_strike("slam", u, q)

func _slam() -> void:
	var a: Dictionary = A.rail_slam
	var p: Vector2 = pos + facing() * a.at * M
	hit_done = true
	world.add_shake(1.0)
	world.hitstop(0.05)
	Sfx.at("crash", at(), 0.6, 6.0)
	world.fx.dust(p.x, p.y, 16, 0.9)
	world.fx.shock(Vector3(p.x, y + 0.08, p.y), 3.4)
	if phase == 2:
		_erupt(p + facing() * 2.0, 3)
	for o in world.players:
		var v: Vector2 = o.pos - p
		if o.alive() and v.length() < a.reach * M and o.y - y < 1.2:
			o.take_hit({"dmg": a.dmg, "dir": v.normalized() if v.length() > 0.05 else facing(), "lv": 3, "src": self, "kind": "slam", "area": false, "hard": true})

func _charge(dt: float, u: Vector2, l: float, q: float) -> void:
	yaw = atan2(way.x, way.y)
	step_t -= dt
	if step_t <= 0.0:
		step_t = 0.16
		world.add_shake(0.14)
		Sfx.at("stomp", at(), 0.8, -4.0)
		world.fx.dust(pos.x - way.x, pos.y - way.y, 2, 0.6)
	var old := pos
	var sp: float = c.run * M * q
	var r := go(way, sp, dt)
	if not hit_done and l < 44.0 and way.dot(u) > 0.17:
		hit_done = true
		target.take_hit({"dmg": 40.0, "dir": (u + way).normalized(), "lv": 3, "src": self, "kind": "charge", "area": false, "hard": true})
	if t > 0.25 and (r[1] != null or pos.distance_to(old) < sp * dt * 0.3):
		Sfx.at("crash", at(), 0.6, 6.0)
		world.add_shake(1.0)
		world.fx.dust(pos.x + way.x, pos.y + way.y, 14, 0.9)
		world.fx.shards(at() + Vector3(0, 1.6, 0), 18, crystal)
		world.say(head_pos(), "撞擊 暈眩", "y")
		_reel(3.0)
	elif t > 2.4:
		set_state("chase")
		cd = 0.4

func _reel(secs: float) -> void:
	poise = 0.0
	set_state("stun")
	play("stag", 0.8)
	t = 2.0 - secs

## 從地上刺出來的結晶，紅圈先出現
func _erupt(p: Vector2, n: int) -> void:
	for i in n:
		var o := p + (Vector2.ZERO if i == 0 else Vector2.from_angle(i * 2.4 + randf()) * randf_range(1.7, 2.9))
		world.hazards.spike(o, 0.95, 0.75 + 0.12 * i, 20.0, self)

func stagger() -> void:
	_poise(150.0)

func topple(secs: float) -> void:
	_reel(secs)

func on_hurt(_lv: int, info: Dictionary) -> void:
	_wake()
	if phase == 1 and hp < max_hp * 0.52:
		phase = 2
		poise = 0.0
		set_state("roar")
		play("roar", 0.9)
		Sfx.at("roar", at(), 1.0, 6.0)
		world.banner("結晶撕開了吞軌者的背——牠的動作變快了")
		return
	_poise(info.dmg * info.get("poise", 1.0))

func _poise(v: float) -> void:
	poise += v
	if poise > c.poise and state != "stun" and state != "charge":
		Sfx.at("growl", at(), 0.5, 4.0)
		world.say(head_pos(), "失衡", "y")
		_reel(2.6)

func cry() -> void:
	if Feel.on and Sfx.more:      # 痛叫已經跟著命中聲一起出了
		return
	if randf() < 0.3:
		Sfx.at("growl", at(), 0.6)

func die(_info: Dictionary) -> void:
	set_state("dead")
	play("dieb")
	Sfx.at("die_bear", at(), 0.9)
