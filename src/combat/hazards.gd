class_name Hazards
extends Node3D
## 地面上的危險：震波（跳起來或翻滾躲過）、地刺、落晶。都有預警圈，看得出來才算公平。

const POOL := 26
var world
var _l: Array = []
var _rings: Array = []
var _ri := 0

func _init(w) -> void:
	world = w
	for i in POOL:
		var m := GroundRing.new()
		add_child(m)
		_rings.append(m)

func clear() -> void:
	for h in _l:
		_free(h)
	_l.clear()

func _ring(p: Vector3, r: float, mode: int, col: Vector3) -> GroundRing:
	for k in POOL:
		_ri = (_ri + 1) % POOL
		if not _rings[_ri].busy:
			break
	_rings[_ri].show_at(p, r, mode, col)
	return _rings[_ri]

func _free(h: Dictionary) -> void:
	if h.get("ring") != null:
		h.ring.done()
		h.ring = null
	if h.get("node") != null:
		h.node.queue_free()
		h.node = null

func _push(h: Dictionary) -> void:
	h["t"] = 0.0
	h["hit"] = []
	_l.append(h)

func _crystal(p: Vector3, name: String, s: float) -> Node3D:
	var n := Node3D.new()
	var m := MeshInstance3D.new()
	m.mesh = ModelLib.env(name)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(m)
	n.position = p
	n.rotation.y = randf() * TAU
	n.scale = Vector3.ONE * s
	add_child(n)
	return n

## 往外擴散的震波，跳起來就能躲過
func wave(c: Vector3, radius: float, dmg: float, src) -> void:
	_tell(["w", snappedf(c.x, 0.1), snappedf(c.z, 0.1), radius, 0.0, dmg, src.id])
	_push({"k": "wave", "c": c, "r": radius, "dmg": dmg, "src": src, "ring": _ring(c, radius, 1, Vector3(0.45, 0.95, 0.95))})

## 預警後從地上刺出的結晶
func spike(p: Vector2, r: float, delay: float, dmg: float, src) -> void:
	_tell(["s", snappedf(p.x, 0.1), snappedf(p.y, 0.1), r, snappedf(delay, 0.01), dmg, src.id])
	var c := Vector3(p.x, Forest.height(p.x, p.y), p.y)
	_push({"k": "spike", "c": c, "r": r, "d": delay, "dmg": dmg, "src": src, "ring": _ring(c, r, 0, Vector3(0.95, 0.25, 0.16)), "node": null, "s": randf_range(0.75, 1.15)})

## 從天而降的結晶
func drop(p: Vector2, r: float, delay: float, dmg: float, src) -> void:
	if Cave.wall(p.x, p.y) < 0.6:
		return
	_tell(["d", snappedf(p.x, 0.1), snappedf(p.y, 0.1), r, snappedf(delay, 0.01), dmg, src.id])
	var c := Vector3(p.x, Forest.height(p.x, p.y), p.y)
	_push({"k": "drop", "c": c, "r": r, "d": delay, "dmg": dmg, "src": src, "ring": _ring(c, r, 0, Vector3(0.95, 0.25, 0.16)), "node": null, "s": randf_range(0.7, 1.0)})

## 連線：房主把同一輪出現的危險合成一個事件，其他人照著重現
var _batch: Array = []

func _tell(a: Array) -> void:
	if world.net != null and world.net.is_host():
		_batch.append(a)

func from_net(l: Array) -> void:
	for a in l:
		if not (a is Array) or a.size() < 7:
			continue
		var src = world.enemy_by_id(int(a[6]))
		if src == null:
			continue
		var p := Vector2(a[1], a[2])
		match str(a[0]):
			"w": wave(Vector3(p.x, Forest.height(p.x, p.y), p.y), a[3], a[5], src)
			"s": spike(p, a[3], a[4], a[5], src)
			"d": drop(p, a[3], a[4], a[5], src)

func rubble(p: Vector2, src) -> void:
	for i in 4:
		drop(p + Vector2.from_angle(randf() * TAU) * randf_range(0.6, 3.0), 0.9, randf_range(0.6, 1.2), 14.0, src)

func _hurt(h: Dictionary, r0: float, r1: float, top: float, down: bool) -> void:
	for p in world.players:
		if not p.alive() or h.hit.has(p) or not world.is_local(p):
			continue
		var dv := Vector2(p.pos.x - h.c.x, p.pos.y - h.c.z)
		var d := dv.length()
		if d < r0 or d > r1 or p.y - h.c.y > top or h.c.y - p.y > 1.8:
			continue
		h.hit.append(p)
		p.take_hit({"dmg": h.dmg, "dir": dv / maxf(d, 0.01), "down": down, "src": h.src, "kind": h.k, "area": true})

func step(dt: float) -> void:
	if _batch.size() > 0:
		if world.net != null:
			world.net.send_hazard(_batch.slice(0, 30))
		_batch.clear()
	var keep: Array = []
	for h in _l:
		h.t += dt
		var done := false
		match h.k:
			"wave":
				var u: float = h.t / 0.85
				var r: float = h.r * u
				h.ring.progress(u)
				_hurt(h, r - 0.9, r + 0.25, 0.45, true)
				if u < 0.95 and randf() < 0.8:
					var a := randf() * TAU
					world.fx.dust(h.c.x + cos(a) * r, h.c.z + sin(a) * r, 1, 0.35)
				done = u >= 1.0
			"spike":
				if h.t < h.d:
					h.ring.progress(h.t / h.d)
				else:
					var u: float = h.t - h.d
					if h.node == null:
						h.ring.done()
						h.ring = null
						h.node = _crystal(h.c, "spike", h.s)
						Sfx.at("shatter", h.c, 0.7, -6.0)
						world.fx.shards(h.c + Vector3(0, 0.4, 0), 4, h.src.crystal)
						world.fx.dust(h.c.x, h.c.z, 2, 0.3)
					var e := minf(1.0, u / 0.08)
					var dn := smoothstep(0.55, 0.85, u)
					h.node.scale = Vector3(h.s, h.s * maxf(0.02, (1.15 - 0.15 * smoothstep(0.08, 0.2, u)) * e * (1.0 - dn)), h.s)
					if u < 0.2:
						_hurt(h, 0.0, h.r + 0.25, 1.2, false)
					done = u > 0.85
			"drop":
				if h.t < h.d:
					h.ring.progress(h.t / h.d)
					var left: float = h.d - h.t
					if left < 0.42:
						if h.node == null:
							h.node = _crystal(h.c, "spike", h.s)
							h.node.rotation = Vector3(PI, randf() * TAU, 0)
						h.node.position = h.c + Vector3(0, 1.4 + left * 24.0, 0)
				else:
					world.fx.shards(h.c + Vector3(0, 0.6, 0), 9, h.src.crystal)
					world.fx.dust(h.c.x, h.c.z, 4, 0.4)
					Sfx.at("shatter", h.c, 0.85, -2.0)
					if world.local_dist(h.c) < 9.0:
						world.add_shake(0.22)
					_hurt(h, 0.0, h.r + 0.2, 1.6, false)
					done = true
		if done:
			_free(h)
		else:
			keep.append(h)
	_l = keep
