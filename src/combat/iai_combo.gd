class_name IaiCombo
extends RefCounted
## 次元斬收刀後的 12 下。總傷害由 Enemy.measure 算一次再拆成 12 份，所以比一擊不多也不少；最後一下敵人才會倒。
## 畫面沿用 Rift，這裡只管扣血與數字：每個敵人頭上一個累加的數字，不會同時跳出一大堆字。

const HITS := 12
const GAP := 0.045               ## 相鄰兩下的間隔（秒）
const SILVER := Color(0.93, 0.95, 0.98)      ## 次元斬所有光與碎片的顏色
const PART := [6, 6, 6, 7, 7, 7, 7, 8, 8, 8, 9, 21]      ## 每一下佔總傷害的百分比，最後一下最重
var world
var soft := 0.0                  ## 中間 11 下的音量再降多少分貝，讓第一響與最後一刀分明
var count := 0                   ## 這次已經打了幾下
var _t := 0.0
var _all: Array = []             ## [敵人, 總傷害, 傷害資訊, 已扣多少]

func _init(w) -> void:
	world = w

static func within(w, p, r: float) -> Array:
	return w.enemies.filter(func(e): return e.alive() and absf(e.y - p.y) < 7.0 and e.pos.distance_to(p.pos) < r + e.radius)

func release(p, r: float) -> void:
	clear()
	for e in within(world, p, r):
		var f: Dictionary = p.iai_info(e)
		_all.append([e, e.measure(f)[0], f, 0])
		if not e.boss:
			e.set_state("stun")

func clear() -> void:
	_all.clear()
	_t = 0.0
	count = 0

## 真實秒數，不受時間變慢影響
func step(dt: float) -> void:
	if _all.is_empty():
		return
	while count < HITS and _t >= count * GAP:
		_hit(count)
		count += 1
	_t += dt
	if count >= HITS:
		_all.clear()

func _hit(k: int) -> void:
	var last := k == HITS - 1
	var side := 1.0 if k % 2 == 0 else -1.0
	for a in _all:
		var e = a[0]
		if not e.alive():
			continue
		var head: Vector3 = e.at() + Vector3(0, e.height + 0.35, 0)
		if last:
			world.say(head, str(a[1]), "#%d!" % e.id)
			e.apply_hit(a[1] - a[3], a[2])
			continue
		var dmg := maxi(1, roundi(a[1] * PART[k] / 100.0))
		a[3] += dmg
		e.nick(dmg, a[2].dir.rotated(side * 0.9), side)
		world.say(head, str(a[3]), "#%d" % e.id)
	if last:
		Sfx.play("cut2", 0.95, -1.0)
	else:
		Sfx.play("cut", 1.05 + 0.03 * k, -9.0 - soft)
		var e = _all[k % _all.size()][0]      # 每一下輪流在一個敵人身上閃一道刀光
		world.fx.impact(e.at() + Vector3(0, e.height * randf_range(0.35, 0.8), 0), true, true, true)
