class_name Village
## 獵場村：玩家唯一能補給的地方。木樁圍牆圍起來，北側一個大門，敵人進不來。
## 這裡放佈置與查詢，實際的網格由 Forest 一起合併。

const GATE_Z := -17.3
const STALL := Vector2(-5.6, -31.6)
const COUNTER := Vector2(-3.9, -31.6)      ## 站在這附近就能整理行囊
const WELL := Vector2(5.4, -37.4)
const BOARD := Vector2(-6.4, -21.8)
const GARDEN := Vector2(14.6, -29.6)
const HOMES := [["cottageA", Vector2(-11.8, -25.6), PI, 2.2, 2.7], ["cottageB", Vector2(-13.0, -34.2), PI - 0.25, 2.0, 2.2], ["cottageA", Vector2(-8.4, -40.6), PI * 0.5 + 0.12, 2.2, 2.7], ["cottageB", Vector2(12.8, -36.6), 0.22, 2.0, 2.2]]
const FOLK := [      # 角色模型、位置、面向、名字、台詞（台詞暫定，之後由作者改）
	["k_", Vector2(-5.75, -31.2), PI * 0.5, "補給處", ["要帶多少自己掂量。出了大門，外頭沒有地方補。"]],
	["f_", Vector2(3.6, -37.0), 0.6, "村民", ["狼群最近靠得很近。天黑前記得回來。"]],
	["o_", Vector2(-4.9, -22.8), 2.2, "老獵人", ["那座礦坑封了好些年。最近夜裡，裡頭有光。"]],
]

static func gate_x() -> float:
	return Forest.path_x(GATE_Z)

## 圍牆在 x 處的 z
static func wall_z(x: float) -> float:
	var d := maxf(0.0, absf(x - gate_x()) - 3.0)
	return GATE_Z - 0.030 * d * d

static func inside(p: Vector2, m: float = 0.0) -> bool:
	return p.y < wall_z(p.x) + m and p.x < Cave.X0

## 第 i 間農舍的煙囪口
static func chimney(i: int) -> Vector3:
	var h: Array = HOMES[i]
	var o := Basis(Vector3.UP, h[2]) * Vector3(1.0, 0, -h[4] * 0.5)
	return Land.ground(h[1].x + o.x, h[1].y + o.z) + Vector3(0, 5.9 if h[0] == "cottageA" else 5.1, 0)

## 不長草的地方：建築底下與廣場
static func bare(x: float, z: float) -> bool:
	for h in HOMES:
		if Vector2(x, z).distance_to(h[1]) < h[4] + 0.6:
			return true
	for q in [[STALL, 2.6], [WELL, 1.5], [GARDEN, 2.4]]:
		if Vector2(x, z).distance_to(q[0]) < q[1]:
			return true
	return Vector2((x + 1.2), (z + 31.5) * 0.8).length() < 4.6

static func build(f: Forest) -> void:
	for h in HOMES:
		var c: Vector2 = h[1]
		f._solid(h[0], c.x, c.y, h[2], true)
		for i in [-1.0, 0.0, 1.0]:
			for j in [-1.0, -0.33, 0.33, 1.0]:
				var o := Vector2(i * (h[3] - 0.8), j * (h[4] - 0.75))
				var b := Basis(Vector3.UP, h[2]) * Vector3(o.x, 0, o.y)
				f.add_col(c.x + b.x, c.y + b.z, 0.95, "rock", 6.0)
	f._solid("stall", STALL.x, STALL.y, PI, true)
	for k in 7:
		f.add_col(STALL.x + 0.78, STALL.y - 1.95 + k * 0.65, 0.42, "rock", 1.4)
		f.add_col(STALL.x - 1.1, STALL.y - 1.95 + k * 0.65, 0.42, "rock", 3.0)
	f._solid("well", WELL.x, WELL.y, 0.5)
	f.add_col(WELL.x, WELL.y, 1.05, "rock", 1.6)
	f._solid("board", BOARD.x, BOARD.y, PI - 0.35)
	f.add_col(BOARD.x, BOARD.y, 0.7, "rock", 2.0)
	f._solid("garden", GARDEN.x, GARDEN.y, 0.1)
	for q in [["sacks", -4.6, -28.6, 0.4, 0.55], ["barrel", -5.8, -28.5, 0.0, 0.5], ["barrel", -6.5, -29.0, 1.0, 0.5], ["crate", -4.9, -34.7, 0.3, 0.55], ["sacks", -6.1, -34.8, 2.0, 0.55], ["woodpile", -9.0, -28.9, 1.5, 0.8], ["woodpile", 9.8, -32.6, 0.2, 0.8], ["woodpile", 1.9, -21.2, 1.3, 0.8], ["crate", 0.6, -20.4, 0.7, 0.55], ["barrel", -9.8, -36.6, 0.0, 0.5], ["bench", 3.4, -39.8, 0.3, 0.45], ["crate", 10.6, -39.0, 1.2, 0.55], ["wagon", 8.2, -41.4, 1.9, 1.1], ["signpost", 5.5, -40.7, 0.3, 0.2]]:
		f._solid(q[0], q[1], q[2], q[3])
		f.add_col(q[1], q[2], q[4], "log", 0.85)
	# 圍牆：從大門往兩側沿曲線放，直到接上岩壁
	var gx := gate_x()
	f._solid("villagegate", gx, GATE_Z)
	for s in [-1.0, 1.0]:
		for u in [2.5, 3.05]:
			f.add_col(gx + s * u, GATE_Z, 0.42, "rock", 4.0)
		f._torch(gx + s * 3.5, GATE_Z - 0.8)
		var x: float = gx + s * 3.3
		var i := 0
		while Vector2(x, wall_z(x)).length() < 47.5 and i < 30:
			var a := Vector2(x, wall_z(x))
			var nx := x
			while Vector2(nx, wall_z(nx)).distance_to(a) < 2.4:
				nx += s * 0.05
			var b := Vector2(nx, wall_z(nx))
			var d: Vector2 = (b - a) * s
			f._solid("palisadeA" if i % 2 == 0 else "palisadeB", (a.x + b.x) / 2.0, (a.y + b.y) / 2.0, atan2(d.x, d.y) + PI)
			for k in 4:
				var c := a.lerp(b, (k + 0.5) / 4.0)
				f.add_col(c.x, c.y, 0.42, "rock", 3.0)
			x = nx
			i += 1
	for q in [Vector2(-3.4, -34.4), Vector2(9.0, -34.0), Vector2(-9.0, -31.2)]:
		f._torch(q.x, q.y)

## 後加的樹（不走亂數，免得影響外面的地圖）
static func trees(f: Forest) -> void:
	for q in [[-17.5, -30.5, "spruceB", 0.9], [18.6, -33.5, "spruceA", 1.0], [-2.6, -43.2, "spruceB", 1.05], [6.6, -43.0, "spruceA", 0.95], [-17.0, -38.0, "spruceA", 1.1], [18.5, -26.8, "spruceC", 0.9], [11.6, -23.4, "spruceB", 0.8], [-16.8, -23.9, "spruceC", 0.85]]:
		f._put(q[2], q[0], q[1], q[3], q[0], Color(1, 1, 1), true)
		f.add_col(q[0], q[1], 0.3, "tree")
