class_name Strand
## 會飄的長條（披風、圍巾、長髮、尾巴）：三節點鏈在世界座標模擬，著色器把網格沿曲線彎曲。

var node: Node3D              ## 掛點，方位跟著母節
var mats: Array
var rest := Vector3(0, -1, 0) ## 母節空間裡靜止時的方向
var length := 0.5
var stiff := 6.0
var grav := 9.0
var drag := 0.9
var back := 0.0               ## 母節空間 z 不可大於這個值（不穿進身體）；1 表示不限制
var sway := 0.0
var _p := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
var _o := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
var _fresh := true

func reset() -> void:
	_fresh = true

func step(dt: float, time: float, wind: Vector3, floor_y: float) -> void:
	var x := node.global_transform
	var sg := length / 3.0
	var dir := (x.basis * rest).normalized()
	if _fresh or _p[0].distance_to(x.origin) > 2.0:
		_fresh = false
		for i in 4:
			_p[i] = x.origin + dir * sg * i
			_o[i] = _p[i]
	_p[0] = x.origin
	_o[0] = x.origin
	var inv := x.affine_inverse()
	var n := 2 if dt > 0.022 else 1
	var h := dt / n
	for _s in n:
		for i in range(1, 4):
			var v := (_p[i] - _o[i]) * drag
			_o[i] = _p[i]
			var gust := wind * (0.6 + 0.4 * sin(time * 3.1 + i * 1.3 + x.origin.x))
			_p[i] += v + (Vector3(0, -grav, 0) + gust) * h * h
			var d := dir if i == 1 else dir.lerp((_p[i - 1] - _p[i - 2]).normalized(), 0.55)
			if sway > 0.0:
				d += x.basis.x * sin(time * 1.9 - i * 0.9) * sway + x.basis.z * cos(time * 1.3 - i * 0.7) * sway * 0.5
			_p[i] = _p[i].lerp(_p[i - 1] + d.normalized() * sg, clampf(stiff * h * (1.4 - 0.3 * i), 0.0, 1.0))
			if back < 1.0:
				var q := inv * _p[i]
				if q.z > back - 0.02 * i:
					q.z = back - 0.02 * i
					_p[i] = x * q
			if _p[i].y < floor_y:
				_p[i].y = floor_y
			var e := _p[i] - _p[i - 1]
			_p[i] = _p[i - 1] + e.normalized() * sg if e.length_squared() > 1e-8 else _p[i - 1] + dir * sg
	for m in mats:
		for i in range(1, 4):
			m.set_shader_parameter("b%d" % i, inv * _p[i])
