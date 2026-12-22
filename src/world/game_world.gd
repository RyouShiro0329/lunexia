class_name GameWorld
extends Node3D
## 一場遊戲的全部狀態：地圖、玩家、敵人、投射物、特效。
## 所有規則都在 step() 裡推進；之後連線時由主機跑這個函式，其他人只送 PlayerInput。

signal float_text(pos: Vector3, text: String, kind: String)
signal enemy_killed(enemy)
signal finished(win: bool)
signal player_event(player, what: String)

const SPAWN_OFFSETS := [Vector2(0, 0), Vector2(1.6, -0.8), Vector2(-1.6, -0.8), Vector2(0, -1.8)]

var forest: Forest
var fx: Fx
var projectiles: Projectiles
var players: Array = []          ## PlayerActor，最多 Game.MAX_PLAYERS
var enemies: Array = []          ## Enemy
var time := 0.0
var kills := 0
var shake := 0.0
var _hold := 0.0
var _over := false

func _init() -> void:
	forest = Forest.new()
	add_child(forest)
	fx = Fx.new()
	add_child(fx)
	projectiles = Projectiles.new(self)
	add_child(projectiles)

func add_player(profile: PlayerProfile, input: PlayerInput) -> PlayerActor:
	var p := PlayerActor.new(self, profile, input, players.size())
	players.append(p)
	add_child(p.rig.root)
	add_child(p.trail)
	return p

## 重新開始一場：敵人重生、玩家回起點並補給
func reset() -> void:
	for e in enemies:
		e.rig.root.queue_free()
	enemies.clear()
	projectiles.clear()
	fx.clear()
	kills = 0
	time = 0.0
	_over = false
	var sp := [Vector2(Forest.path_x(-12.0) + 2.0, -11.0), Vector2(Forest.path_x(12.0) + 9.0, 11.0), Vector2(Forest.path_x(12.0) + 5.0, 17.0),
		Vector2(Forest.path_x(33.0) - 5.0, 31.0), Vector2(Forest.path_x(33.0) - 1.0, 36.0), Vector2(-24.0, 2.0)]
	for i in sp.size():
		var b := Boar.new(self, sp[i], i)
		enemies.append(b)
		add_child(b.rig.root)
	for i in players.size():
		players[i].profile.resupply()
		players[i].respawn(forest.start + SPAWN_OFFSETS[i])

func hitstop(t: float) -> void:
	_hold = maxf(_hold, t)

func add_shake(v: float) -> void:
	shake = maxf(shake, v)

func say(pos: Vector3, text: String, kind: String = "") -> void:
	float_text.emit(pos, text, kind)

func step(dt: float) -> void:
	shake = maxf(0.0, shake - dt * 1.6)
	if _hold > 0.0:
		_hold -= dt
		return
	time += dt
	for p in players:
		p.step(dt)
		p.input.tick(dt)
	for e in enemies:
		e.step(dt)
	projectiles.step(dt)
	fx.step(dt)

func alive_enemies() -> int:
	var n := 0
	for e in enemies:
		if e.alive():
			n += 1
	return n

func nearest_player(pos: Vector2):
	var best = null
	var bd := 1e9
	for p in players:
		if not p.alive():
			continue
		var d: float = p.pos.distance_to(pos)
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
		var d := v.length()
		if d >= bd:
			continue
		if cone != null and d > 0.01 and v.dot(dir) / d < cone:
			continue
		bd = d
		best = e
	return best

func on_enemy_killed(e, killer) -> void:
	kills += 1
	enemy_killed.emit(e)
	for p in players:      # 合作：經驗與掉落每人各一份
		var ups: int = p.profile.gain_xp(e.xp)
		p.profile.add("tusk", 1)
		if randf() < 0.5:
			p.profile.add("hide", 1)
		if ups > 0:
			player_event.emit(p, "level")
	if killer != null and killer.profile.has_skill("second_wind"):
		killer.st = minf(killer.profile.max_st(), killer.st + 30.0)
	if alive_enemies() == 0 and not _over:
		_over = true
		finished.emit(true)

func on_player_dead(_p) -> void:
	if nearest_player(Vector2.ZERO) == null and not _over:
		_over = true
		finished.emit(false)
