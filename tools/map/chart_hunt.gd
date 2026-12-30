extends RefCounted
## 把獵場村一帶的高度、溪、路、樹倒成資料檔，給 chart.py 畫地圖頁的底圖。
## 用法：OUT=/tmp/hunt.json godot --headless -- --dev=chart，再 python3 tools/map/chart.py /tmp/hunt.json

const HALF := 66
const CELL := 0.5

static func run(d) -> void:
	var l: Land = d.main.world.land
	var n := int(HALF * 2 / CELL) + 1
	var o := {"n": n, "cell": CELL, "h": [], "sea": [], "brook": [], "road": [], "trees": [], "houses": []}
	for i in n:
		for j in n:
			var x := HALF - i * CELL      # 由西到東：東是 x 的負方向
			var z := j * CELL - HALF
			var y := Land.terrain(x, z)
			o.h.append(snappedf(y, 0.01))
			o.sea.append(0)
			o.brook.append(1 if Land.water(x, z) > y else 0)
			o.road.append(snappedf(1.2 - absf(x - Forest.path_x(z)), 0.01) if z > -45.0 and z < 38.0 else -9)
	var seen := {}
	for k in l._cols:
		for c in l._cols[k]:
			if c.kind == "tree" and not seen.has(c):
				seen[c] = true
				o.trees.append([snappedf(-c.x, 0.1), snappedf(c.z, 0.1), "spruce"])
	for h in Village.HOMES:
		o.houses.append([-h[1].x, h[1].y, 2.4])
	o.houses.append([-l.house.x, l.house.y, 3.0])
	var f := FileAccess.open(OS.get_environment("OUT"), FileAccess.WRITE)
	f.store_string(JSON.stringify(o))
	print("樹 %d 棵" % o.trees.size())
