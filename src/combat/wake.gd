class_name Wake
extends RefCounted
## 劍走過的地方留下的光：每格記下劍身在哪裡，把走過的面畫成一片氣流。光一直黏著劍，不會自己飛出去。
## 給上下揮的重招用（橫掃的是 Reap）。事件叫 wake：{T 記幾秒, hang 走過之後亮多久, r 光比劍尖長幾公尺, el}

const LONG := 1.5                ## 劍身多長
const FINE := 5                  ## 兩格之間再切幾段，畫面跑得慢的時候才不會變成折線

var fx: ArtFx
var l: Array = []

func _init(f: ArtFx) -> void:
	fx = f

func add(by, h: Dictionary) -> void:
	l.append({"by": by, "h": h, "t": 0.0, "n": by.serial, "on": true, "p": [], "u": randf() * 50.0})

func step(dt: float) -> void:
	for i in range(l.size() - 1, -1, -1):
		var o: Dictionary = l[i]
		o.t += dt
		if o.on and (o.t > o.h.T or not fx.world.players.has(o.by) or not o.by.doing(o.n)):
			o.on = false
		if o.on:
			var x: Transform3D = o.by.blade()
			o.p.append([x.origin, (x.basis.z as Vector3).normalized(), o.t])
			if o.by.state == "atk" and o.by.t >= o.by.atk.a1:      # 劍砸進土裡就不再記，拔劍的動作不能留下光
				o.on = false
		if not o.on and (o.p.is_empty() or o.t - o.p[-1][2] > o.h.hang):
			l.remove_at(i)
		else:
			_draw(o)

func _draw(o: Dictionary) -> void:
	var p: Array = o.p
	if p.size() < 2:
		return
	var h: Dictionary = o.h
	var col: Color = Reap.GLOW if h.get("el", "moon") == "moon" else ArtFx.el(h)[0]
	var more: float = h.get("r", 0.5)
	var all := (p.size() - 1) * FINE
	var run := PackedFloat32Array([0.0])      # 劍尖走了多遠。劍有時慢有時快，兩端收尖要看距離不看時間
	for i in range(1, p.size()):
		run.append(run[-1] + (p[i][0] + p[i][1] * LONG).distance_to(p[i - 1][0] + p[i - 1][1] * LONG))
	if run[-1] < 0.05:
		return
	for ring in 2:      # 外緣一大道，劍身旁邊再一小道
		var far := 0.0
		var last := Vector3.ZERO
		var link := false
		var was := Vector3.ZERO
		for i in all + 1:
			var k := mini(i / FINE, p.size() - 2)
			var w := float(i - k * FINE) / FINE
			var a: Array = p[maxi(k - 1, 0)]
			var b: Array = p[k]
			var c: Array = p[k + 1]
			var d: Array = p[mini(k + 2, p.size() - 1)]
			var at: Vector3 = (b[0] as Vector3).cubic_interpolate(c[0], a[0], d[0], w)
			var way: Vector3 = (b[1] as Vector3).slerp(c[1], w) if b[1].dot(c[1]) > -0.99 else c[1]
			var tip := at + way * (LONG + more)
			var side: Vector3 = (b[1] as Vector3).cross(c[1])      # 這一刀的正側面。外緣往外張一點，從正後面看才不會只剩一條線
			side = side.normalized() if side.length() > 0.001 else was
			was = side
			far += tip.distance_to(last) if i > 0 else 0.0
			last = tip
			var gone: float = (o.t - lerpf(b[2], c[2], w)) / (h.hang * (1.0 if ring == 0 else 0.7))
			if gone >= 1.0:
				link = false
				continue
			var s := lerpf(run[k], run[k + 1], w) / run[-1]
			var full := smoothstep(0.0, 0.45, s)      # 剛起步的地方窄，愈揮愈寬
			var q0 := at + way * (LONG * lerpf(0.75, 0.42, full) if ring == 0 else 0.35)
			var q1 := tip if ring == 0 else at + way * LONG * 0.62
			q0 -= side * 0.16 * full
			q1 += side * h.get("lean", 0.30) * full * (1.0 if ring == 0 else 0.4)
			for q in 2:      # 不要埋進土裡
				var v: Vector3 = [q0, q1][q]
				var y := Forest.height(v.x, v.z) + 0.08
				if v.y < y:
					if q == 0: q0.y = y
					else: q1.y = y
			fx.sm.rung(q0, q1, far * 0.55 + o.u + ring * 30.0, Vector2(maxf(0.0, gone - 0.45) / 0.55, minf(minf(s * 0.7, 1.0 - s) * run[-1] * 1.4, 1.3)), Color(col, [1.0, 0.7][ring]), link)
			link = true
