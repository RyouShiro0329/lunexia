class_name Forage
extends RefCounted
## 野外撿得到東西的地方：枯木、倒木、樹樁、長水苔的石頭。
## 動作和剝取屍體是同一套（Player 的 carve），所以一樣有 pos、y、next_cut()。撿光之後，回村再出門就長回來。

## 可以撿幾次、每次撿到什麼。樹樁的木心浸滿樹脂，拿來點火的「松明」就是從這裡劈的
const GIVES := {"log": ["twig", "twig"], "snag": ["twig", "twig"], "stump": ["resin"], "mossrock": ["bog", "bog"]}
const ACT := {"log": "撿柴", "snag": "撿柴", "stump": "取樹脂", "mossrock": "採水苔"}
const REACH := 1.9               ## 多近撿得到，從正中央算

var kind := ""
var pos := Vector2.ZERO
var y := 0.0
var _world

func _init(world, q: Array) -> void:
	_world = world
	pos = q[0]
	kind = q[1]
	y = Land.height(pos.x, pos.y)

## 還撿得到什麼：[物品 id, 機率]，沒有就是空的
func next_cut() -> Array:
	var n: int = _world.picked.get(pos, 0)
	return [GIVES[kind][n], 1.0] if n < GIVES[kind].size() else []

## 撿走一份
func take() -> void:
	_world.picked[pos] = _world.picked.get(pos, 0) + 1
