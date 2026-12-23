extends GameWorld
## 試作（可丟棄）：試招場。地圖、敵人、判定都沿用正式版，只換掉任務、生怪、倒下的處理，再加上浮空、減速、定身。

const Actor := preload("res://src/trial/actor.gd")
const Profile := preload("res://src/trial/profile.gd")
const Effects := preload("res://src/trial/effects.gd")
const FreeQuest := preload("res://src/trial/quest.gd")
const Dummy := preload("res://src/trial/dummy.gd")
const NAT := {"boar": 2.7, "wolf": 2.2, "bat": 2.0}      ## 各種敵人原本暈幾秒，拿來換算招式指定的秒數
const FIELDS := {
	"dummy": ["稻草野豬", "不會動、打不死，看傷害用", [["dummy", 0, 3.6], ["dummy", -2.6, 5.2], ["dummy", 2.6, 5.2]]],
	"boar": ["野豬 ×2", "會衝鋒，拿來練架槍、盾牆、後之先", [["boar", -3, 9], ["boar", 4, 10]]],
	"wolf": ["狼群 ×4", "會包抄，拿來練範圍招式", [["wolf", -4, 9], ["wolf", 0, 11], ["wolf", 4, 9], ["wolf", 7, 6]]],
	"bat": ["蝙蝠 ×4", "在天上飛，拿來練弓弩和追身斬", [["bat", -3, 8], ["bat", 0, 9], ["bat", 3, 8], ["bat", 5, 5]]],
	"mix": ["混戰", "野豬、狼、蝙蝠一起來", [["boar", -4, 9], ["boar", 5, 9], ["wolf", -2, 11], ["wolf", 3, 12], ["bat", 0, 7], ["bat", -5, 6]]],
	"bear": ["晶背巨熊", "頭目，在礦坑深處打。不會暈、不會浮空", [["bear", 0, 9]]],
}

var book
var fxs
var field := "dummy"
var sandbox := {"nocd": false, "god": true, "core": true, "auto": true}
var status := {}                 ## 敵人 -> {slow, root, lift, lv}
var tally := {"n": 0, "dmg": 0.0, "t": 9.0, "t0": 0.0}      ## 這一輪連擊打了幾下、總傷害
var last_used := ""
var _hp := {}
var _wait := -1.0
var _down := -1.0

func _init() -> void:
	super()
	fxs = Effects.new(self)
	add_child(fxs)
	quest = FreeQuest.new(self)

func add_player(profile: PlayerProfile, input: PlayerInput, who: String = "ryohaku") -> PlayerActor:
	if not players.is_empty():
		return super(profile, input, who)
	var pf := Profile.new()
	pf.book = book
	var p := Actor.new(self, pf, input, 0, who)
	p.book = book
	players.append(p)
	add_child(p.body.root)
	add_child(p.trail)
	book.changed.connect(func(): pf.wear(); p.refresh_equipment())
	pf.wear()
	return p

func used(id: String) -> void:
	last_used = id

func center() -> Vector2:
	return Cave.ARENA + Vector2(0, -6.0) if field == "bear" else Vector2(2.0, 25.5)      # 兩塊林間空地連在一起，往前二十公尺都沒有樹

func spawn_all() -> void:
	pass

func go(f: String) -> void:
	field = f
	_clear_field()
	fxs.clear()
	status.clear()
	_hp.clear()
	_wait = -1.0
	_down = -1.0
	_over = false
	var p: PlayerActor = players[0]
	p.set_state("idle")
	p.cds.clear()
	p.buffs.clear()
	p.ult = 100.0
	p.respawn(center(), 0.0)
	p.arm(true, true)
	_fill()

func _fill() -> void:
	var c := center()
	for q in FIELDS[field][2]:
		var at := c + Vector2(q[1], q[2])
		var e = Dummy.new(self, at, enemies.size()) if q[0] == "dummy" else make_enemy(q[0], at, enemies.size())
		add_enemy(e)
		if q[0] != "bear":
			fx.dust(at.x, at.y, 6, 0.5)

func on_dodge(p) -> void:
	super(p)
	if p == players[0]:
		p.dodged()

func on_enemy_killed(e, _killer) -> void:
	kills += 1
	e.cuts = 99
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

# ---------- 異常狀態 ----------
func lifted(e) -> bool:
	return status.has(e) and status[e].lift > 0.0

func afflict(e, h: Dictionary, d: Vector2) -> void:
	var s: Dictionary = status.get(e, {"slow": 0.0, "root": 0.0, "lift": 0.0, "lv": 0.0})
	var stun: float = h.get("stun", 0.0)
	if stun > 0.0 and e.state == "stun" and NAT.has(e.kind):
		e.t = NAT[e.kind] - stun
	if h.get("slow", 0.0) > 0.0:
		if s.slow <= 0.0 and h.slow > 1.0:
			say(e.at() + Vector3(0, e.height + 0.8, 0), "緩慢", "d")
		s.slow = maxf(s.slow, h.slow)
	if h.get("root", 0.0) > 0.0 and not e.boss:
		if s.root <= 0.0:
			say(e.at() + Vector3(0, e.height + 0.8, 0), "定身", "g")
		s.root = h.root
	if h.has("knock"):
		e.push += d * h.knock * (0.25 if e.boss else 1.0)
	if s.lift > 0.0:      # 在半空中再被打到會多浮一下，可以接著追打
		s.lv = maxf(s.lv, 3.4)
	elif h.get("lift", 0.0) > 0.0 and not e.boss:
		if e.flying:
			e.set_state("stun")
		else:
			s.lift = 0.02
			s.lv = h.lift
			say(e.at() + Vector3(0, e.height + 0.8, 0), "浮空", "y")
	status[e] = s

func step(dt: float) -> void:
	if _hold > 0.0:
		super(dt)
		return
	for e in status.keys():
		if not enemies.has(e) or not e.alive():
			status.erase(e)
			if is_instance_valid(e) and not e.flying:
				e.hover = 0.0
			continue
		status[e].pos = e.pos
		if status[e].lift > 0.0:
			e.hover = 0.0
			e.set_state("stun") if e.state != "stun" else null
			e.t = 0.12
	var before := time
	super(dt)
	var d := time - before
	fxs.step(d)
	if d > 0.0:
		_step_status(d)
	_step_field(dt)

func _step_status(dt: float) -> void:
	for e in status:
		var s: Dictionary = status[e]
		if not s.has("pos") or not e.alive():
			continue
		if s.lift > 0.0:
			s.lv -= 17.0 * dt
			s.lift += s.lv * dt
			e.root().position.y += maxf(0.0, s.lift)
			e.hover = maxf(0.0, s.lift)
			if s.lift <= 0.0:
				s.lift = 0.0
				e.hover = 0.0
				e.t = NAT.get(e.kind, 2.0) - 1.1
				fx.dust(e.pos.x, e.pos.y, 8, 0.5)
				Sfx.at("thud", e.at())
		if s.root > 0.0:
			s.root -= dt
			e.pos = s.pos
			if randf() < dt * 10.0:
				fx.add(e.at() + Vector3(randf_range(-0.6, 0.6), 0.1, randf_range(-0.6, 0.6)), Vector3(0, 0.9, 0), 0.08, 0.6, Color(0.5, 0.95, 0.45), 0.0, 0.4)
		elif s.slow > 0.0:
			s.slow -= dt
			e.pos = s.pos.lerp(e.pos, 0.45)
			if e.state != "stun":
				e.t -= dt * 0.45
			if randf() < dt * 8.0:
				fx.add(e.at() + Vector3(randf_range(-0.6, 0.6), 0.5, randf_range(-0.6, 0.6)), Vector3(0, -0.4, 0), 0.07, 0.5, Color(0.55, 0.7, 1.0), 0.0, 0.4)

func _step_field(dt: float) -> void:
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
	if _down > 0.0:
		_down -= dt
		if _down <= 0.0:
			go(field)
		return
	if sandbox.god and p.alive():
		p.hp = p.profile.max_hp()
	if sandbox.auto and enemies.all(func(e): return not e.alive()):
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
