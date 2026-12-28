class_name Strides
## 腿長的種族走路與跑步時，腳的軌跡與步頻。軌跡取自人形骨架的動作（StrideData），再換成各族自己的腿長。

const DOWN := [StrideData.WALK_DOWN, StrideData.JOG_DOWN, StrideData.SPRINT_DOWN]
const AIR := [StrideData.WALK_AIR, StrideData.JOG_AIR, StrideData.SPRINT_AIR]

static var _w := [0.0, 0.0, 0.0]

## 三段動作各佔多少：走、慢跑、衝刺
static func mix(spd: float) -> Array:
	var run := smoothstep(2.0, 3.0, spd)
	var top := smoothstep(2.8, 4.8, spd)
	_w[0] = 1.0 - run
	_w[1] = run * (1.0 - top)
	_w[2] = run * top
	return _w

## 每秒幾個循環、踩地佔多少、抬腳的倍率。快跑時一秒約三步，每一步都有一段兩腳離地
static func gait(spd: float) -> Array:
	var run := smoothstep(2.0, 3.0, spd)
	return [lerpf(0.50 + 0.36 * spd, 1.16 + 0.055 * spd, run),
		lerpf(lerpf(0.62, 0.53, smoothstep(0.5, 2.0, spd)), lerpf(0.40, 0.28, smoothstep(2.6, 4.8, spd)), run),
		1.0 - 0.35 * run * (1.0 - smoothstep(2.8, 4.6, spd))]

## 腳在踩地（air 為假）或離地時第 u 的位置：前後、離地、腳跟抬起。長度是腿長的倍數
static func foot(air: bool, u: float, spd: float) -> Vector3:
	var w := mix(spd)
	var p := Vector3.ZERO
	var n := StrideData.AIR if air else StrideData.DOWN
	var a := clampf(u, 0.0, 1.0) * (n - 1)
	var i := mini(int(a), n - 2)
	var f := a - i
	for c in 3:
		if w[c] <= 0.001:
			continue
		var t: Array[float] = AIR[c] if air else DOWN[c]
		for d in 3:
			p[d] += lerpf(t[i * 3 + d], t[i * 3 + 3 + d], f) * w[c]
	return p
