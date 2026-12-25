class_name Grips
## 拳的架式與抓投的姿勢。單位與寫法同 ArtPoses，由它呼叫。
## 抓在手上的敵人會貼著兩隻手掌擺（見 src/combat/grapples.gd），所以這裡只要把手放到對的地方。

const U := Body.U

static func v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z) * U

## 有這個姿勢就把它寫進 g 與 o，沒有就不動
static func pose(p, b: Body, g: Pose, c: Dictionary, t: float, u: float, time: float, o: Dictionary) -> void:
	match c.get("pose", ""):
		"carry":      # 抓著人：照 clasp 決定手在哪裡
			_carry(b, g, c, t, u, time, o)
		"pitch":      # 蹲下去再整個人往上送：0.18 秒之前往下沉
			var s := smoothstep(0.16, 0.30, t)
			g.hp = v(0, lerpf(-4.4, 1.0, s), lerpf(0.6, 0.0, s))
			g.hr = IK.eul(lerpf(14, -8, s), 0, 0)
			g.tr = IK.eul(lerpf(20, -16, s), 0, 0)
			g.ne = IK.eul(lerpf(-16, 26, s), 0, 0)
			g.r = v(-3.4, 1.6, 7.6).lerp(v(-4.6, 13.8, 3.4), s)
			g.l = v(3.4, 1.6, 7.6).lerp(v(4.6, 13.8, 3.4), s)
			o.wl = Vector2(3.6, 2.0) * U
			o.wr = Vector2(-3.6, -1.6) * U
			o.blend = 0.06
		"lurch":      # 抓空了、轉太快站不住：往前栽半步，兩手亂撈
			var s := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(c.dur * 0.6, c.dur, t))
			var w := sin(t * 21.0) * s
			g.hp = v(0.8 * w, -2.6 * s, 2.4 * s)
			g.hr = IK.eul(22 * s, 10 * w, 8 * w)
			g.tr = IK.eul(30 * s, -8 * w, 0)
			g.ne = IK.eul(-20 * s, 0, 10 * w)
			g.r = v(-5.0, 5.0, 4.0).lerp(v(-8.0, 3.0 + 2.0 * w, 7.0), s)
			g.l = v(5.0, 5.0, 4.0).lerp(v(8.4, 5.4 - 2.0 * w, 4.6), s)
			o.wl = Vector2(3.4, 4.4) * U
			o.wr = Vector2(-3.4, -3.8) * U
			o.blend = 0.06
		"sprawl":      # 撲空：整個人趴在地上，過一會兒才撐起來
			var w := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(c.dur - 0.28, c.dur, t))
			g.hr = IK.eul(76 * w, 0, 6 * w)
			g.hp = Vector3(0, -0.36 * w, 0.10 * w)
			g.tr = IK.eul(6 * w, 0, 0)
			g.ne = IK.eul(-46 * w, 0, 0)
			g.r = v(-6.0, 5.0, 4.0).lerp(v(-5.4, 11.4, 1.0), w)
			g.l = v(6.0, 5.0, 4.0).lerp(v(5.8, 10.6, 1.4), w)
			o.fl = v(2.6, 0.6 * w, lerpf(1.0, -9.6, w))
			o.fr = v(-2.6, 0.6 * w, lerpf(-1.0, -10.4, w))
			o.pl = 1.3 * w
			o.pr = 1.3 * w
			o.blend = 0.05
		"plunge_in":      # 擒抱：壓低身子整個人撲出去，兩手張開
			var s := smoothstep(0.0, 0.10, t)
			g.hp = v(0, -4.6 * s, 2.0 * s)
			g.hr = IK.eul(42 * s, 0, 0)
			g.tr = IK.eul(20 * s, 0, 0)
			g.ne = IK.eul(-50 * s, 0, 0)
			g.r = v(-7.6, 6.0, 7.0)
			g.l = v(7.6, 6.0, 7.0)
			o.fl = v(2.4, 1.4, 4.6)
			o.fr = v(-2.4, 1.6, -9.4)
			o.pr = 1.0
			o.blend = 0.04
		"shovel":      # 推行：肩膀頂著，兩腳蹬著往前推
			var w := sin(t * 15.0)
			g.hp = v(0, -4.0 + 0.3 * absf(w), 1.6)
			g.hr = IK.eul(30, 6 * w, 0)
			g.tr = IK.eul(12, -6 * w, 0)
			g.ne = IK.eul(-30, 0, 0)
			g.r = v(-4.0, 4.4, 8.4)
			g.l = v(4.0, 4.4, 8.4)
			o.fl = v(2.6, maxf(0.0, 3.0 * w), 1.0 + 5.0 * cos(t * 15.0))
			o.fr = v(-2.6, maxf(0.0, -3.0 * w), 1.0 - 5.0 * cos(t * 15.0))
			o.blend = 0.08
		"twist":      # 關節鎖：單膝跪著，抱住一隻腳往反方向扭。每一下先鬆再狠狠一扭
			var q := smoothstep(0.0, 0.10, t) * (1.0 - smoothstep(0.16, c.dur, t))
			g.hp = v(0.6, -5.6, 0.8)
			g.hr = IK.eul(20, lerpf(16, -24, q), 0)
			g.tr = IK.eul(28, lerpf(14, -26, q), lerpf(-6, 14, q))
			g.ne = IK.eul(-18, lerpf(-14, 26, q), 0)
			g.r = v(-2.8, lerpf(0.4, 2.8, q), 8.4)
			g.l = v(2.0, lerpf(2.6, 0.2, q), 8.0)
			o.wl = Vector2(3.4, 4.6) * U
			o.wr = Vector2(-3.4, -3.4) * U
			o.blend = 0.07
		"straddle":      # 壓制：騎在上面，兩手把牠按在地上；gnaw 是一拳接一拳
			var q := absf(sin(t * PI / 0.24)) if c.get("gnaw", false) else 0.0
			var odd := fposmod(t, 0.48) < 0.24
			g.hp = v(0, -6.0, 3.0)
			g.hr = IK.eul(20, 0, 0)
			g.tr = IK.eul(30 - 8 * q, (14.0 if odd else -14.0) * q, 0)
			g.ne = IK.eul(-10, 0, 0)
			g.r = v(-2.6, -1.6 + (9.0 * q if odd else 0.0), 7.6 - (3.0 * q if odd else 0.0))
			g.l = v(2.6, -1.6 + (9.0 * q if not odd else 0.0), 7.6 - (3.0 * q if not odd else 0.0))
			o.wl = Vector2(4.4, 3.6) * U
			o.wr = Vector2(-4.4, 3.0) * U
			o.blend = 0.07
		"strangle":      # 勒頸：兩手環住脖子往後仰，愈勒愈緊
			var w := sin(time * 19.0) * 0.25
			var s := smoothstep(0.0, c.dur, t)
			g.hp = v(w, -4.0 if p.perch != null else -2.0, 0.2)
			g.hr = IK.eul(lerpf(14, -10, s), 0, 4 * w)
			g.tr = IK.eul(lerpf(18, -6, s), 0, -8 * w)
			g.ne = IK.eul(-6, 18, 0)
			g.r = v(1.6, 2.6 + w, 5.8)
			g.l = v(-1.4, 3.6 - w, 5.0)
			if p.perch != null:
				o.fl = v(4.6, 1.6, 2.4)
				o.fr = v(-4.6, 1.6, 2.4)
			o.wl = Vector2(3.4, 3.0) * U
			o.wr = Vector2(-3.4, -2.4) * U
			o.blend = 0.10
		"await":      # 接招：壓低重心，兩手張開等著
			var w := sin(time * 5.0) * 0.3
			g.hp = v(0, -4.0 + w, -0.4)
			g.hr = IK.eul(12, 0, 0)
			g.tr = IK.eul(12, 0, 0)
			g.ne = IK.eul(-20, 0, 0)
			g.r = v(-6.6, 3.0 + w, 6.6)
			g.l = v(6.6, 3.4 - w, 6.6)
			o.wl = Vector2(4.4, 1.6) * U
			o.wr = Vector2(-4.4, -1.6) * U
			o.blend = 0.10
		"sway":      # 搖閃：兩拳護在下巴，上半身左右晃；閃過的那一下整個人往旁邊沉下去
			var hit: float = clampf(1.0 - (t - c.get("bob", -9.0)) / 0.34, 0.0, 1.0)
			var k: float = c.get("lean", 1.0) * sin(hit * PI)
			var w := sin(t * 5.2) * (1.0 - hit)
			g.hp = v(1.0 * w + 2.6 * k, -2.8 - 2.6 * absf(k), 0.4)
			g.hr = IK.eul(8, 0, -8 * w - 20 * k)
			g.tr = IK.eul(12 + 10 * absf(k), 12 * w, -10 * w - 24 * k)
			g.ne = IK.eul(-10, -10 * w, 10 * w + 24 * k)
			g.r = v(-2.2, 7.0, 6.4)
			g.l = v(2.2, 7.4, 6.6)
			g.rp = Vector3(-0.4, -1.0, 0.0)
			g.lp = Vector3(0.4, -1.0, 0.0)
			o.wl = Vector2(3.4, 2.4) * U
			o.wr = Vector2(-3.4, -2.6) * U
			o.cycle = c.has("walk")
			o.blend = 0.05 if hit > 0.7 else 0.12
		"shoulder":      # 沉肩：左肩頂在前面，整個人往下坐，右拳拉在後面等著
			var s := smoothstep(0.0, 0.16, t)
			var j := sin(time * 40.0) * 0.08
			g.hp = v(0, -4.2 * s, 0.6)
			g.hr = IK.eul(10 * s, -34 * s, 0)
			g.tr = IK.eul(12 * s, -30 * s, 8 * s)
			g.ne = IK.eul(-6 * s, 60 * s, 0)
			g.r = v(-6.4 + j, 2.2, -2.4)
			g.l = v(3.6, 4.4 + j, 6.0)
			o.wl = Vector2(2.6, 4.4) * U
			o.wr = Vector2(-3.4, -4.6) * U
			o.blend = 0.08
		"duck":      # 鑽進去：頭壓到胸口的高度，兩拳收在下巴
			g.hp = v(0, -6.0, 2.0)
			g.hr = IK.eul(28, -10, 0)
			g.tr = IK.eul(34, -8, 0)
			g.ne = IK.eul(-46, 14, 0)
			g.r = v(-2.4, 6.4, 5.2)
			g.l = v(2.4, 6.6, 5.6)
			o.fl = v(2.4, 0.6, 6.4)
			o.fr = v(-2.4, 1.2, -7.0)
			o.pr = 0.8
			o.blend = 0.04
		"settle_in":      # 一拳：沉腰坐馬，右拳一寸一寸收到腰後，愈收愈抖，最後完全靜止
			var w := smoothstep(0.0, c.dur, t) if not c.get("still", false) else 1.0
			var j := 0.0 if c.get("still", false) else 0.14 * w
			g.hp = v(0, lerpf(-1.4, -4.8, w), lerpf(0.4, -1.0, w))
			g.hr = IK.eul(6, lerpf(-6, -30, w), 0)
			g.tr = IK.eul(6, lerpf(-10, -38, w), 0)
			g.ne = IK.eul(-4, lerpf(14, 66, w), 0)
			g.r = v(-4.0, 5.0, 4.0).lerp(v(-6.4, 1.6, -3.4), w) + v(sin(time * 61.0), cos(time * 53.0), 0) * j
			g.l = v(3.0, 6.0, 7.0).lerp(v(1.4, 6.6, 9.4), w)
			o.wl = Vector2(3.0, lerpf(3.0, 5.0, w)) * U
			o.wr = Vector2(-3.4, lerpf(-2.8, -4.6, w)) * U
			o.blend = 0.16

static func _carry(b: Body, g: Pose, c: Dictionary, t: float, u: float, time: float, o: Dictionary) -> void:
	var w := sin(time * 31.0) * 0.12
	match c.get("clasp", "over"):
		"over":      # 舉過頭頂：先沉一下再推直
			var s := smoothstep(0.04, 0.24, t)
			g.hp = v(0, lerpf(-4.6, -0.8, s), lerpf(0.8, -0.4, s))
			g.hr = IK.eul(lerpf(16, -6, s), 0, 0)
			g.tr = IK.eul(lerpf(22, -8, s), 0, 0)
			g.ne = IK.eul(lerpf(-20, 16, s), 0, 0)
			g.r = v(-4.4, 1.6, 7.6).lerp(v(-5.6, 14.2 + w, 0.6), s)
			g.l = v(4.4, 1.6, 7.6).lerp(v(5.6, 14.2 - w, 0.6), s)
			g.rp = Vector3(-1.0, -0.2, 0.2)
			g.lp = Vector3(1.0, -0.2, 0.2)
			o.wl = Vector2(4.0, 1.6) * U
			o.wr = Vector2(-4.0, -1.6) * U
			o.blend = 0.06
		"slam":      # 從頭頂砸到身前，整個人跟著蹲下去
			var s := smoothstep(0.0, 0.15, t)
			g.hp = v(0, lerpf(-0.6, -5.8, s), lerpf(-1.0, 1.8, s))
			g.hr = IK.eul(lerpf(-10, 28, s), 0, 0)
			g.tr = IK.eul(lerpf(-18, 32, s), 0, 0)
			g.ne = IK.eul(lerpf(18, -34, s), 0, 0)
			g.r = v(-5.4, 14.0, 1.0).lerp(v(-5.0, -0.8, 9.0), s)
			g.l = v(5.4, 14.0, 1.0).lerp(v(5.0, -0.8, 9.0), s)
			o.wl = Vector2(3.8, 4.6) * U
			o.wr = Vector2(-3.8, -3.6) * U
			o.blend = 0.04
		"swing", "drag":      # 抓著後腿整個人往後仰，靠體重把牠甩起來
			var low: bool = c.clasp == "drag"
			var s := smoothstep(0.0, 0.25, t)
			g.hp = v(0, -3.0 if not low else -4.6, -1.8 * s)
			g.hr = IK.eul(-16 * s, 0, 0)
			g.tr = IK.eul(-8 * s if not low else 6.0, 0, 0)
			g.ne = IK.eul(10 * s, 0, 0)
			g.r = v(-1.8, 5.4 if not low else 2.4, 9.8)
			g.l = v(1.8, 5.0 if not low else 2.0, 9.8)
			o.wl = Vector2(3.6, 3.2) * U
			o.wr = Vector2(-3.6, -0.6) * U
			o.blend = 0.10
		"hug":      # 攔腰抱住
			g.hp = v(0, -2.8, 0.6)
			g.hr = IK.eul(10, 0, 0)
			g.tr = IK.eul(6, 0, 0)
			g.ne = IK.eul(-12, 20, 0)
			g.r = v(-1.6, 3.6 + w, 7.4)
			g.l = v(1.8, 3.0 - w, 7.4)
			g.rp = Vector3(-1.0, -0.3, 0.2)
			g.lp = Vector3(1.0, -0.3, 0.2)
			o.wl = Vector2(3.4, 2.6) * U
			o.wr = Vector2(-3.4, -2.2) * U
			o.blend = 0.08
		"invert":      # 頭下腳上抱著腰
			b.spin = TAU * c.get("spin", 0.0) * smoothstep(0.0, 0.92, u)
			g.hp = v(0, -1.0, -0.4)
			g.hr = IK.eul(-8, 0, 0)
			g.tr = IK.eul(-6, 0, 0)
			g.ne = IK.eul(6, 24, 0)
			g.r = v(-2.4, 4.4 + w, 6.8)
			g.l = v(2.4, 5.2 - w, 6.8)
			g.rp = Vector3(-1.0, -0.2, 0.1)
			g.lp = Vector3(1.0, -0.2, 0.1)
			o.wl = Vector2(3.4, 2.0) * U
			o.wr = Vector2(-3.4, -2.0) * U
			o.blend = 0.08
