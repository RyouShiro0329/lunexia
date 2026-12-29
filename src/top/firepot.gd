class_name Firepot
extends Node3D
## 提燈人丟過來的火罐：落點先有紅圈，落地後燒三秒多，站在上面會一直受傷。擋不住，只能走開。

const FLY := 0.75
const BURN := 3.2
const R := 1.05
const BITE := 0.6                ## 每隔幾秒燙一下

var by
var a: Vector3
var b: Vector3
var t := 0.0
var _was := 0.0
var _bite := 0.0
var _ring: GroundRing

func _init(owner_, from: Vector3, to: Vector2) -> void:
	by = owner_
	a = from
	var d := (to - Vector2(from.x, from.z)).limit_length(8.5)
	b = Vector3(from.x + d.x, 0.0, from.z + d.y)
	b.y = Land.height(b.x, b.z)
	_was = by.world.time
	_ring = by.world.hazards._ring(b, R, 0, Vector3(0.95, 0.25, 0.16))
	Sfx.at("throw", from, 0.8, -2.0)
	add_to_group("firepot")

func lit() -> bool:
	return t > FLY

func _process(_dt: float) -> void:
	var w = by.world
	var dt: float = clampf(w.time - _was, 0.0, 0.1)      # 跟著遊戲的時間走，打擊停頓時也停
	_was = w.time
	t += dt
	var fx = w.fx
	if t < FLY:
		var u := t / FLY
		_ring.progress(u)
		var p := a.lerp(b, u) + Vector3(0, sin(PI * u) * 1.9, 0)
		fx.add(p, Vector3.ZERO, 0.26, 0.10, Color(1.0, 0.72, 0.30))
		if randf() < dt * 40.0:
			fx.add(p, Vector3(randf_range(-0.4, 0.4), 0.3, randf_range(-0.4, 0.4)), 0.11, 0.4, Color(1.0, 0.45, 0.12), 2.0)
		return
	if _ring != null:
		_ring.done()
		_ring = null
		Sfx.at("fire_burst", b, 1.1, -2.0)
		fx.sparks(b + Vector3(0, 0.2, 0), 14)
		fx.shock(b + Vector3(0, 0.05, 0), 1.4, Vector3(1.0, 0.62, 0.25))
	if t > FLY + BURN:
		queue_free()
		return
	var left := minf(1.0, (FLY + BURN - t) * 1.4)
	for i in 4:
		if randf() < dt * 45.0 * left:
			var q := Vector2.from_angle(randf() * TAU) * sqrt(randf()) * R * 0.85
			var s := randf_range(0.20, 0.44) * left
			fx.add(b + Vector3(q.x, 0.08, q.y), Vector3(0, randf_range(0.9, 2.0), 0), s, randf_range(0.25, 0.5), [Color(1.0, 0.78, 0.32), Color(1.0, 0.50, 0.14), Color(0.86, 0.24, 0.08)][randi() % 3], -1.0)
	_bite -= dt
	if _bite > 0.0 or left < 0.3:
		return
	for p in w.players:
		var v := Vector2(p.pos.x - b.x, p.pos.y - b.z)
		if p.alive() and v.length() < R and absf(p.y - b.y) < 0.8:
			_bite = BITE
			p.take_hit({"dmg": 9.0, "dir": v.normalized() if v.length() > 0.05 else Vector2(0, 1), "lv": 1, "src": by, "kind": "burn", "area": true, "hard": true})
