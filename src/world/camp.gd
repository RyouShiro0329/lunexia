class_name Camp
extends Node3D
## 玩家用紮營組搭的營地：一堆火、一面獸皮斜棚。一次只有一座，搭新的，舊的就收掉。
## 在火旁站一會兒可以養傷（Quest 的 _mend）。倒下還是送回聚落，也不能當成快速移動的目的地。

const AWAY := 2.0                ## 搭在面前幾公尺
const ROOM := 2.5                ## 四周幾公尺要平、要空
const WARM := 3.4                ## 離火多近算在休息

var at := Vector2.ZERO
var _land: Land
var _cols: Array = []

func _init(land: Land, p: Vector2, yaw: float) -> void:
	_land = land
	at = p
	position = Vector3(p.x, Land.height(p.x, p.y), p.y)
	var m := MeshInstance3D.new()
	m.mesh = ModelLib.env("camp", true)
	m.rotation.y = yaw
	add_child(m)
	add_child(Land.halos([[Vector3(0, 0.6, 0), 1.9, Color(1.0, 0.52, 0.18)]]))
	_cols.append(land.add_col(p.x, p.y, 0.5, "log", 0.6))
	for q in [[-1.25, 1.35, 0.15, 1.5], [1.25, 1.35, 0.15, 1.5], [1.5, 0.7, 0.45, 0.4], [-1.0, 2.6, 0.5, 0.8], [0.0, 2.6, 0.5, 0.8], [1.0, 2.6, 0.5, 0.8]]:      # 棚柱、柴堆、斜棚低的那一邊
		var o := p + Vector2(q[0], q[1]).rotated(-yaw)
		_cols.append(land.add_col(o.x, o.y, q[2], "log", q[3]))

## 收掉：擋路的也要一起拿走
func strike() -> void:
	for c in _cols:
		_land.drop_col(c)
	queue_free()

## 這裡搭得下嗎：地要平、不能有水、不能有東西擋著
static func fits(land: Land, p: Vector2, yaw: float) -> bool:
	var h := Land.height(p.x, p.y)
	var mid := p + Vector2(sin(yaw), cos(yaw)) * 1.2
	for r: float in [0.0, ROOM * 0.5, ROOM]:
		for i in (1 if r == 0.0 else 8):
			var q := mid + Vector2.from_angle(i * TAU / 8.0) * r
			var y := Land.height(q.x, q.y)
			if absf(y - h) > 0.55 or land._water(q.x, q.y) > y - 0.1 or land.collide(q, 0.35, y)[1] != null:
				return false
	return true

## 站在 p、面向 yaw 的人搭在哪裡：先試正前方，不行就往兩側找。回傳 [位置, 朝向]，搭不下是空的
static func find(land: Land, p: Vector2, yaw: float) -> Array:
	for i: int in [0, 1, -1, 2, -2, 3, -3, 4]:
		var a: float = yaw + i * PI / 4.0
		var q := p + Vector2(sin(a), cos(a)) * AWAY
		if fits(land, q, a):
			return [q, a]
	return []
