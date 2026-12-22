class_name Enemy
## 敵人的共同介面。新敵人繼承這個，實作 step() 與 take_hit()。

var world
var rig: Rig
var pos := Vector2.ZERO          ## 世界座標的 (x, z)
var yaw := 0.0
var hp := 100.0
var max_hp := 100.0
var radius := 0.55
var height := 1.3
var xp := 40
var state := "roam"
var t := 0.0
var flash := 0.0
var name := "敵人"

func alive() -> bool:
	return state != "dead"

func facing() -> Vector2:
	return Vector2(sin(yaw), cos(yaw))

func set_state(s: String) -> void:
	state = s
	t = 0.0

func step(_dt: float) -> void:
	pass

## info：dmg、dir（攻擊行進方向）、heavy、src（玩家）、ranged、skull（正面倍率）、back（背後倍率）、stun（暈眩秒數）
func take_hit(_info: Dictionary) -> void:
	pass

## 被完美格擋或驚嚇時的短暫失衡
func stagger() -> void:
	pass

func velocity() -> Vector2:
	return Vector2.ZERO

func warning() -> bool:
	return false

func head_pos() -> Vector3:
	return Vector3(pos.x, Forest.height(pos.x, pos.y) + height + 0.25, pos.y)
