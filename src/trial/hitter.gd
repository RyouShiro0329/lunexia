extends "res://src/trial/dummy.gd"
## 試作（可丟棄）：會打人的靶子。站到牠面前，每一秒半打你一下，固定是同一種傷，拿來試護具。

const WAYS := {"cutter": ["砍你的靶子", "cut", "soft"], "stabber": ["刺你的靶子", "stab", "tough"], "basher": ["砸你的靶子", "bash", "hard"]}
const HIT := 20.0

var how := "cut"

func _init(w, p: Vector2, index: int, id: String) -> void:
	super(w, p, index, WAYS[id][2])
	name = WAYS[id][0]
	how = WAYS[id][1]

func edge() -> String:
	return how

func blow() -> Array:
	return [HIT, 1.9, 0.0, 1, 1.4, false] if state == "gore" and t > 0.44 and t < 0.58 else []

func think(dt: float) -> void:
	super(dt)
	var p = world.players[0]
	var near: bool = p.alive() and pos.distance_to(p.pos) < 2.6
	if state == "roam" and near:
		face(atan2(p.pos.x - pos.x, p.pos.y - pos.y), 6.0, dt)
		if t > 0.9:
			set_state("gore")
	elif state == "gore":
		try_blow()
		if t > 0.75:
			set_state("roam")
