class_name Atlas
## 玩家走過的地方：每張地圖哪幾格已經看過（地圖頁的迷霧）、到過哪些地點、發現了哪幾處驛站。
## 存在 PlayerProfile 裡，重新開始一趟委託也不會忘記。

const CELL := 32.0               ## 迷霧一格幾公尺
const SIDE := 36                 ## 一邊幾格，正中央是地圖的原點
const SIGHT := 50.0              ## 一次看得到多遠

var maps := {}                   ## 地圖代號 -> {"fog": 位元, "found": [地點], "post": [驛站]}

func of(map: String) -> Dictionary:
	if not maps.has(map):
		var fog := PackedByteArray()
		fog.resize(SIDE * SIDE / 8)
		maps[map] = {"fog": fog, "found": [], "post": []}
	return maps[map]

func seen(map: String, i: int, j: int) -> bool:
	var k := j * SIDE + i
	return i >= 0 and j >= 0 and i < SIDE and j < SIDE and of(map).fog[k >> 3] & (1 << (k & 7)) != 0

## 人在 p：附近的格子記成看過。回傳有沒有新的
func look(map: String, p: Vector2) -> bool:
	var fresh := false
	var at := p / CELL + Vector2.ONE * SIDE / 2.0
	var r := SIGHT / CELL
	for j in range(maxi(0, floori(at.y - r)), mini(SIDE, ceili(at.y + r))):
		for i in range(maxi(0, floori(at.x - r)), mini(SIDE, ceili(at.x + r))):
			if Vector2(i + 0.5, j + 0.5).distance_to(at) < r and not seen(map, i, j):
				var k := j * SIDE + i
				maps[map].fog[k >> 3] |= 1 << (k & 7)
				fresh = true
	return fresh

## 記下到過的地點或發現的驛站。回傳是不是第一次
func mark(map: String, what: String, id: String) -> bool:
	var l: Array = of(map)[what]
	if l.has(id):
		return false
	l.append(id)
	return true

func has(map: String, what: String, id: String) -> bool:
	return of(map)[what].has(id)

func to_dict() -> Dictionary:
	var d := {}
	for m in maps:
		d[m] = {"fog": Marshalls.raw_to_base64(maps[m].fog), "found": maps[m].found.duplicate(), "post": maps[m].post.duplicate()}
	return d

## 看不懂的丟掉：迷霧長度不對就當成沒走過
func from_dict(d: Dictionary) -> void:
	maps.clear()
	for m in d:
		if not m in Voyages.MAPS or not d[m] is Dictionary:
			continue
		var o := of(m)
		var s := Saved.text(d[m], "fog", "")
		var fog := Marshalls.base64_to_raw(s) if s != "" else PackedByteArray()
		if fog.size() == o.fog.size():
			o.fog = fog
		for k in ["found", "post"]:
			o[k] = Saved.list(d[m], k).filter(func(x): return x is String)
