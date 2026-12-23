class_name IK
## 兩節骨的反向運動學。結果放在靜態變數裡，避免每格產生新陣列。
## 骨頭在靜止時沿 -y 往下，正面朝 +z。

static var up := Basis.IDENTITY      ## 上段方位
static var lo := Basis.IDENTITY      ## 下段方位
static var mid := Vector3.ZERO       ## 肘或膝的位置
static var tip := Vector3.ZERO       ## 實際搆到的末端

## s 根關節，t 目標，a、b 骨長，pole 彎曲的方向，front 1＝正面跟彎曲方向相同（膝），-1＝相反（肘）
static func solve(s: Vector3, t: Vector3, a: float, b: float, pole: Vector3, front: float, max_k: float = 1.3) -> void:
	var d := t - s
	var l := d.length()
	if l < 0.001:
		d = Vector3(0, -0.001, 0)
		l = 0.001
	var n := d / l
	var k := 1.0
	var full := (a + b) * 0.999
	if l > full:      # 搆不到時稍微拉長，快速揮擊時像殘影一樣自然
		k = minf(l / full, max_k)
		a *= k
		b *= k
		l = minf(l, (a + b) * 0.9995)
	l = maxf(l, absf(a - b) * 1.02 + 0.01)
	var h := (a * a + l * l - b * b) / (2.0 * l)
	var r := sqrt(maxf(0.0, a * a - h * h))
	var p := pole - n * pole.dot(n)
	if p.length_squared() < 1e-6:
		p = Vector3(0, 0, 1) - n * n.z + Vector3(0.001, 0, 0)
	p = p.normalized()
	mid = s + n * h + p * r
	tip = s + n * l
	up = seg(mid - s, p * front, k)
	lo = seg(tip - mid, p * front, k)

static func seg(dir: Vector3, hint: Vector3, k: float) -> Basis:
	var y := -dir.normalized()
	var z := hint - y * hint.dot(y)
	if z.length_squared() < 1e-6:
		z = Vector3(0.01, 0.02, 1.0)
		z -= y * z.dot(y)
	z = z.normalized()
	return Basis(y.cross(z), y * k, z)

## 由刃尖方向與刀背方向組成武器方位
static func aim(dir: Vector3, back: Vector3) -> Quaternion:
	var z := dir.normalized()
	var y := back - z * back.dot(z)
	if y.length_squared() < 1e-6:
		y = Vector3(0, 1, 0.01) - z * z.y
	y = y.normalized()
	return Basis(y.cross(z), y, z).get_rotation_quaternion()

static func eul(x: float, y: float, z: float) -> Quaternion:      ## 角度制
	return Quaternion.from_euler(Vector3(deg_to_rad(x), deg_to_rad(y), deg_to_rad(z)))
