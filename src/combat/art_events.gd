class_name ArtEvents
## 招式資料裡寫的事件一個一個做出來：位移、命中、特效、召喚物、增益、抓投。
## 事件寫法是 [幾秒時, 名稱, 參數]，參數裡的 dmg、stun… 是命中欄位（見 Arts）。

const SELF_ONLY := ["dash", "leap", "seize", "throw", "swap", "kick", "gain", "detonate", "clone", "turn", "shake", "flash", "mount", "ram", "drop", "ambush", "loose", "pop", "rip", "yank", "sever", "omen", "prime", "reclaim", "hound", "nail", "usher", "lend", "taunt", "refund", "skewer", "balm", "gaff", "fling", "flail", "hop", "alight", "part", "encore", "clatter", "relight", "gaze", "stumble", "snatch", "lob", "snag", "size", "inch", "soar", "wrench", "beyond", "chips", "loan", "keel", "say"]      ## 連線時別人的這些不用播
const LOAN := 100.0              ## 借勁最多存多少 %
const RAY := 13.0                ## 指定敵人的法術能放多遠

static func run(p: Hero, what: String, a) -> void:
	if p.remote and what in SELF_ONLY:
		return
	var o: Dictionary = p.res(a) if a is Dictionary else {}
	var w = p.world
	var g := p.ground()
	var d := p.dir
	var f3 := Vector3(d.x, 0, d.y)
	var col: Array = ArtFx.EL[o.get("el", "gold")]
	match what:
		"sfx":
			p.snd(a[0], a[1] if a.size() > 1 else 1.0, a[2] if a.size() > 2 else 0.0)
		"hit":
			p.around(p.pos + d * o.get("f", 0.0), o)
		"cuts":      # 眼前一片亂刃
			w.fxs.cuts(g + f3 * o.get("f", 1.2), o.r, ArtFx.EL[o.get("el", "moon")][1], o.get("n", 7))
			p.snd("cut2", 1.1)
			p.around(p.pos + d * o.get("f", 1.2), o)
		"burst":      # 一圈衝擊
			var c: Vector2 = p.pos + d * o.get("f", 0.0)
			var at := Forest.ground(c.x, c.y)
			w.fx.shock(at, o.r, ArtFx.vec(col[0]))
			w.fx.dust(c.x, c.y, 12, 0.8)
			if o.has("el"):
				w.fxs.spray(at + Vector3(0, 0.3, 0), 14, 4.0, col)
			p.quake(o.get("shake", 0.6))
			var bang := Tones.of(Tones.el(p, o), "burst")
			p.snd("crash" if bang == "" else bang, o.get("pitch", 1.0) if bang == "" else clampf(o.get("pitch", 1.0), 0.8, 1.2), -3.0 if bang == "" else -5.0)
			p.around(c, o)
		"dust":
			w.fx.dust(p.pos.x + d.x * o.get("f", 0.0), p.pos.y + d.y * o.get("f", 0.0), o.n, 0.45)
		"shock":
			w.fx.shock(g + f3 * o.get("f", 0.0), o.r, ArtFx.vec(col[0]))
		"glow":      # 身邊冒光點
			w.fxs.spray(g + Vector3(0, o.get("y", 1.0), 0) + f3 * o.get("f", 0.0), o.get("n", 10), o.get("v", 2.0), col, 0.0)
		"buff":
			if Arts.BUFF[o.k].has("blade"):      # 刃上一次只附一種，強化也跟著換
				for b in p.buffs.keys():
					if Arts.BUFF[b].has("blade"):
						p.buffs.erase(b)
				p.edge = {"each": o.get("each", false), "big": o.get("big", false), "thick": o.get("thick", 1.0)}
			if o.get("raw", false):      # 不是好處的，不吃增益時間
				p.buffs[o.k] = o.T
				return
			p.buff(o.k, o.T)
			p.snd("buff", 1.0, -4.0)
		"unbuff":
			p.buffs.erase(o.k)
		"prime":     # 下一個法術不用唸
			p.prime(o.T)
		"hush":      # 這一招繞在身邊的東西安靜收掉，不會炸開
			w.fxs._l.orbit = w.fxs._l.orbit.filter(func(q): return q.by != p or q.c.id != p.art)
		"rally":      # 隊友和同伴一起吃到。別人喊的時候，在自己的畫面上替自己加
			for q in w.players:
				if q != p and q.alive() and not q.remote and q.pos.distance_to(p.pos) < o.r:
					q.cheer(o.T)
		"gain":      # 回復耐力、魔力
			p.st = minf(p.profile.max_st(), p.st + o.get("st", 0.0))
			p.mp = minf(100.0, p.mp + o.get("mp", 0.0))
		"dash":
			dash(p, o)
		"leap":
			leap(p, o)
		"slash":
			w.fxs.slash(g + Vector3(0, 1.0 + o.get("y", 0.0), 0), d.rotated(o.get("a", 0.0)), o.r, o.get("tilt", randf_range(-0.35, 0.35)), ArtFx.tone(ArtFx.EL[o.el][0]) if o.has("el") else p.trail.color())
		"reap":      # 原地的大範圍斬擊
			w.fxs.reaps.add(p, p.ctx, p.widen(o))
		"rake":      # 貼著地面往前刨的爪痕
			w.fxs.rakes.add(p, p.ctx, p.deepen(o))
		"rubble":      # 重劍砸地
			w.fxs.rubble.add(p, p.ctx, p.widen(o) if o.has("r") else o)
		"lunge":     # 平舉重劍往前衝、捅穿
			w.fxs.lunges.add(p, p.ctx, p.widen(o) if o.has("r") else o)
		"pool":      # 立劍時腳下的一輪月光
			w.fxs.hurls.pool(p, o)
		"wake":      # 劍走到哪裡，光就留在哪裡
			w.fxs.wakes.add(p, o)
		"sweep":     # 全身橫掃的大圈刀光
			w.fxs.sweep(g + Vector3(0, o.get("y", 1.0), 0), d.rotated(o.get("a", 0.0)), o.r, o.get("roll", 0.0), ArtFx.EL[o.get("el", "moon")], o.get("turn", 1.0))
		"bloom":     # 一圈月牙往外綻開
			w.fxs.bloom(g + f3 * o.get("f", 0.0) + Vector3(0, o.get("y", 0.7), 0), o.r, ArtFx.EL[o.get("el", "moon")], o.get("n", 8))
		"shade":     # 自己的影子留在原地，過一會兒炸開
			w.fxs.shade(p, p.ctx, p.pos, o)
		"gather":    # 四周的光點往劍身收
			var x: Transform3D = p.blade()
			for i in o.get("n", 3):
				var c := x * Vector3(0, 0, randf_range(0.3, Hero.BLADE_LEN.get(p.weapon_id(), 0.5)))
				var v := Vector3(randf_range(-1, 1), randf_range(-0.25, 0.9), randf_range(-1, 1)).normalized() * randf_range(1.4, 2.8)
				var T := randf_range(0.22, 0.36)
				w.fx.add(c + v, -v / T, randf_range(0.04, 0.10), T, col[0].lerp(col[1], randf()), 0.0, 0.0, 0.0, false)
		"flash":     # 出手那一瞬間：白閃一下，四周跟著全暗，只剩劍氣是亮的
			w.rift.flash = maxf(w.rift.flash, o.get("k", 0.3))
			w.fxs.gloom = maxf(w.fxs.gloom, o.get("dark", 0.0))
			w.fxs.rush = maxf(w.fxs.rush, o.get("rush", 0.0))
			w.hitstop(o.get("hold", 0.0))
		"scar":
			w.fxs.scar(p.pos + d * o.get("f", 0.0), d, o)
		"gust":      # 風壓掃過草地
			w.fxs.gust(p.pos, d, o.get("k", 1.0), o.get("w", PI))
			for i in o.get("n", 8):
				var out := d.rotated(randf_range(-1.0, 1.0) * minf(o.get("w", PI), PI))
				var q: Vector2 = p.pos + out * randf_range(1.0, 3.5)
				var v := out * randf_range(4.0, 9.0)
				w.fx.add(Vector3(q.x, Forest.height(q.x, q.y) + 0.15, q.y), Vector3(v.x, randf_range(1.0, 4.0), v.y), randf_range(0.05, 0.12), randf_range(0.5, 1.0), Fx.LEAF, -5.0, 1.2)
		"gleam" when p.cur.get("coil", false):
			w.fxs.star(p.blade() * Vector3(0, 0, Hero.BLADE_LEN.get(p.weapon_id(), 0.5)), 1.5, ArtFx.EL[p.cur.glow][0])
			p.snd("rune", 1.5)
		"gleam":
			w.fx.gleam(p.blade() * Vector3(0, 0, Hero.BLADE_LEN.get(p.weapon_id(), 0.5)) if p.cur.get("pose", "") == "charge" else p.hilt() if p.weapon_id() == "dao" else g + f3 * 0.6 + Vector3(0, 1.1, 0))
		"mark":
			p._mark = g
		"trace":
			w.fxs.trace(p._mark + Vector3(0, 0.9, 0), g + Vector3(0, 0.9, 0))
		"line":      # 從記下的地方到現在的位置，一刀兩斷
			var m := Vector2(p._mark.x, p._mark.z)
			var to: Vector2 = p.pos
			if o.has("d"):      # 寫了 d 就是從腳下往前 d 公尺，人不動
				m = p.pos
				to = p.pos + d * o.d
			w.fxs.split(Vector3(m.x, g.y + 0.9, m.y) if o.has("d") else p._mark + Vector3(0, 0.9, 0), Vector3(to.x, g.y + 0.9, to.y), ArtFx.EL[o.get("el", "moon")][1])
			w.rift.flash = 0.45
			w.fx.shock(g, 3.0, ArtFx.vec(ArtFx.EL[o.get("el", "moon")][1]))
			for e in w.enemies:
				if e.alive() and absf(e.y - p.y) < 3.0 and Geometry2D.get_closest_point_to_segment(e.pos, m, to).distance_to(e.pos) < o.w + e.radius:
					p.hurt(e, o, (to - m).normalized())
		"shake":
			w.add_shake(o.k)
		"kick":      # 後座力
			p.vel -= d * o.k
		"smoke":
			for i in 5:
				var an := i * TAU / 5.0
				w.fx.smoke(g + Vector3(0, 0.5, 0), Vector3(cos(an), 0.2, sin(an)), 7)
			p.snd("smoke")
		"trap":
			w.fxs.trap(p, p.ctx, p.pos + d * o.f, d, stay(p, o))
			p.snd("trap" if p.weapon_id() == "bow" else "rope", 1.0, -3.0)
		"mines":
			var c := spot(p, "foe", o.get("f", 4.0))
			for i in o.n:
				w.fxs.mine(p, p.ctx, c + Vector2.from_angle(i * TAU / o.n) * (o.ring if i % 2 == 0 else o.ring * 0.45), 0.5 + 0.15 * i, o)
			p.snd("xbow_lock")
		"fire":
			shoot(p, o)
		"beam":      # 一直線貫穿
			w.rift.flash = maxf(w.rift.flash, o.get("flash", 0.4))
			p.quake(o.get("shake", 0.6))
			p.since_fire = 0.0
			p.snd("thunder" if o.get("bolt", false) else "beam", clampf(o.get("pitch", 0.6) / 0.6, 0.7, 1.4), o.get("db", -2.0))
			var ate := []      # 分成好幾股時，同一隻只中一股
			for i in o.get("n", 1):
				var dd := d.rotated((i - (o.get("n", 1) - 1) / 2.0) * o.get("fan", 0.0))
				var df := Vector3(dd.x, 0, dd.y)
				var from := g + df * 0.8 + Vector3(0, 1.05, 0)
				if p.weapon_id() == "relic":
					from = Vector3(p.blade().origin.x, minf(p.blade().origin.y, g.y + 1.12), p.blade().origin.z)
				var to: Vector3 = from + df * o.d
				if p.weapon_id() == "relic":      # 從浮著的高度往下壓，才會打在敵人身上而不是從頭上過去
					to.y = Forest.height(to.x, to.z) + 0.7 if absf(Forest.height(to.x, to.z) - p.y) < 2.0 else from.y
				w.fxs.beam(from, to, o.w, col[0])
				if o.get("bolt", false):
					for k in 3:
						w.fxs.bolt(from, from + df * o.d, col[k % 2])
				for e in w.enemies:
					if e.alive() and not ate.has(e) and absf(e.y + e.hover * 0.5 - p.y) < 3.0 and Geometry2D.get_closest_point_to_segment(e.pos, p.pos, p.pos + dd * o.d).distance_to(e.pos) < o.w + e.radius:
						ate.append(e)
						if o.has("rune"):      # 照到的咒印立刻發動
							w.fxs.relics.flare(p, p.ctx, e, o.rune)
						p.hurt(e, w.fxs.bows.prick(p, p.ctx, o, e, dd) if p.weapon_id() == "bow" else o, dd, {}, true)
		"wave":
			var n: int = o.get("n", 1)
			var up: float = clampf(p.y - Forest.height(p.pos.x, p.pos.y), 0.0, 2.0) * 0.6 + 0.95
			var h := p.hone(o)
			for i in n:
				var x := i - (n - 1) / 2.0
				w.fxs.wave(p, p.ctx, g + Vector3(-d.y, 0, d.x) * x * o.get("side", 0.0) + Vector3(0, up, 0), d.rotated(x * o.get("fan", 0.0)), h)
			var shot: String = "cleave" if o.get("el", "") == "steel" else Tones.of(o.get("el", ""), "shot", "wind_cut")
			if Tones.keen(p):      # 刀氣：先聽到刀，屬性墊在後面
				p.snd("cut", 0.7, -4.0)
				p.snd("swing", 0.6)
			p.snd(shot, 1.0, -8.0 if Tones.keen(p) else -2.0)
		"gale":
			var n: int = o.get("n", 1)
			for i in n:
				var dd := d.rotated((i - (n - 1) / 2.0) * o.get("fan", 0.6))
				w.fxs.gale(p, p.ctx, spot(p, "foe", 5.0) if o.has("at") else p.pos + dd * o.get("f", 1.5), dd, o)
			if Tones.keen(p):
				p.snd("swing", 0.5)
			p.snd({"fire": "fire_burn", "dark": "grav"}.get(o.get("el", ""), "gale"), 1.0, -5.0 if Tones.keen(p) else 0.0)
		"moon":
			w.fxs.moonrise(p, o.T, o.get("el", "moon"))
		"fall":      # 只落一個（寫 n 就接連落幾個，每個重新看準）
			for i in o.get("n", 1):
				w.fxs.fall(p, p.ctx, spot(p, o.get("at", "foe"), o.get("f", 4.0)) + d.orthogonal() * i * o.get("apart", 0.0), o if i == 0 else o.merged({"wait": o.wait + i * o.gap}, true))
		"rain":
			w.fxs.rain(p, p.ctx, spot(p, o.get("at", "foe"), o.get("f", 5.0)), o)
		"spike":
			w.fxs.spikes(p, p.ctx, _spikes(p, o), o)
		"pillar":
			w.fxs.pillars(p, p.ctx, _pillars(p, o), o)
		"thunder":
			w.fxs.spells.thunder(p, p.ctx, o)
		"storm":
			w.fxs.spells.storm(p, p.ctx, o)
		"frost":
			w.fxs.spells.frost(p, p.ctx, o)
		"jail":
			w.fxs.spells.jail(p, p.ctx, o)
		"grove":
			w.fxs.spells.grove(p, p.ctx, o)
		"pull":      # 整圈往內塌
			w.fxs.spells.pull(p, p.ctx, o)
		"peak":      # 地面抬起來變成一座山
			w.fxs.spells.peak(p, p.ctx, o)
		"field":
			w.fxs.field(p, p.ctx, spot(p, o.get("at", "front"), o.get("f", 0.0)), stay(p, o) if p.ctx.tags.has("trap") else o)
		"wall":
			var from: Vector2 = p.pos + d * o.get("f", 1.8)
			if o.get("at", "") == "behind":      # 插到敵人背後，斷牠的退路
				var e = p.foe(o.get("range", 9.0))
				if e != null:
					from = e.pos + (e.pos - p.pos).normalized() * (e.radius + 1.0)
			w.fxs.wall(p, p.ctx, from, d, stay(p, o))
		"orbit":
			if o.get("worn", false):      # 跟增益一起撐著的，時間也一起變長
				o = o.merged({"T": o.T * (1.0 + p.perk("buff_t") / 100.0)}, true)
			w.fxs.orbit(p, p.ctx, o)
		"rend":
			var n: int = o.get("n", 1)
			for i in n:
				var dd := d.rotated((i - (n - 1) / 2.0) * o.get("fan", 0.4))
				w.fxs.rend(p, p.ctx, p.pos + dd * 0.8, dd, o)
			p.snd("rock_rise", 0.8, -1.0)
		"circle":
			w.fxs.circle(p, o.r, o.get("el", "moon"), o.T, o.get("stay", false))
		"clone":      # 殘影輪流出手，沒有別的敵人就打同一個
			var l := near(p, o.get("r", 5.0))
			if o.get("lead", false) and not l.is_empty():      # 先撲自己正盯著的那一隻
				var e = p.foe(o.get("r", 5.0))
				if e != null:
					l.erase(e)
					l.push_front(e)
			for i in o.n if not l.is_empty() else 0:
				w.fxs.strike(p, p.ctx, l[i % l.size()], o, 0.06 + i * o.get("gap", 0.1), "clone")
		"detonate":      # 引爆身上有標記的敵人
			for e in near(p, o.get("range", 9.0)):
				w.fxs.relics.flare(p, p.ctx, e, o)
		"tag":      # 替附近的敵人刻上標記。n 是最多幾隻
			for e in near(p, o.r).slice(0, o.get("n", 99)):
				p.hurt(e, o, d)
				w.fxs.glint(e.at() + Vector3(0, e.height * 0.6, 0), 0.9, col[0])
		"wreck":      # 這一招打中過的敵人，身上的甲從裡面炸開，連旁邊的一起震到
			var got := []
			for q in p._swept:
				var at := Forest.ground(q.pos.x, q.pos.y)
				w.fx.shock(at, o.r, ArtFx.vec(col[0]))
				w.fxs.spray(at + Vector3(0, q.height * 0.6, 0), 18, 5.0, col)
				for e in w.enemies:
					if e.alive() and not e in got and e.pos.distance_to(q.pos) - e.radius < o.r:
						got.append(e)
			for e in got:
				p.hurt(e, o, (e.pos - p.pos).normalized(), p.ctx, true)
		"mount":      # 爬到大型敵人背上；小型的踩在腳邊
			if p.mount(o.r):
				p.snd("grab", 0.7)
			elif not o.get("soft", false):      # soft：沒抓到也繼續做完這一招
				p._say("沒搆到", "d")
				p.set_state("idle" if p.on_ground else "air")
		"ram":        # 用肩膀頂過去。撞到頭目，被彈開的是自己；brace 是對方正在出手就頂得住
			ram(p, o)
		"hang":       # 斬過的軌跡停在空中，等 drop 再一起落下
			w.fxs.hang(p, p.ctx, o)
		"drop":
			w.fxs.drop(p)
		"seize":
			if p.ctx.get("got", false):      # 前面已經抓到了
				return
			if p.seize(o.r):
				p.snd("grab", 0.8)
			elif not o.get("quiet", false):      # quiet：手還在伸，等一下還會再抓
				p._say("抓空了", "d")
		"throw":
			toss(p, o)
		"turn":      # 轉身往反方向摔
			p.dir = -p.dir
		"swap":
			swap(p, o)
		"weasel":    # 會自己找人的風
			w.fxs.gusts.weasel(p, p.ctx, o)
			p.snd("swing", 0.5)
		"rive":      # 看準一隻，隔空裂開
			w.fxs.gusts.rive(p, p.ctx, o)
		"mist":      # 蓋住身形的白霧
			w.fxs.gusts.mist(p, p.pos + d * o.get("f", 0.0), stay(p, o) if p.ctx.tags.has("trap") else o)
		"pop":       # 自己放出去、正在跑的風立刻炸開
			for q in w.fxs._l.gale:
				if q.by == p and q.h.has("boom"):
					q.t = q.h.T + 1.0
		"loose":     # 身上繞著的風刃全部射出去
			for q in w.fxs._l.orbit:
				if q.by == p:
					q.h = q.h.merged({"out": o})
					q.t = q.h.T + 1.0
		"blow":      # 把前面的敵人往外推，撞到東西更痛
			for e in near(p, o.r):
				var to: Vector2 = (e.pos - p.pos).normalized() if e.pos.distance_to(p.pos) > 0.05 else d
				if absf(d.angle_to(to)) < o.get("arc", PI):
					p.hurt(e, o, to)
					if e.alive() and not e.flying:
						w.fxs.hurls.add(p, p.ctx, o.push, e, to)
		"sand":      # 踢起一把沙土
			for i in o.get("n", 36):
				var out: Vector2 = d.rotated(randf_range(-1.0, 1.0) * o.arc) * randf_range(0.5, 1.0) * o.r * 2.3
				w.fx.add(g + f3 * 0.6 + Vector3(0, 0.3, 0), Vector3(out.x, randf_range(1.4, 3.6), out.y), randf_range(0.06, 0.17), randf_range(0.4, 0.8), Color(0.72, 0.60, 0.40).lerp(Color(0.50, 0.40, 0.26), randf()), -7.0, 1.6)
			w.fx.dust(p.pos.x + d.x, p.pos.y + d.y, 8, 0.7)
			p.around(p.pos, o)
		"jab":       # 只捅得到最近的那一隻
			var e = p.foe(o.r)
			if e != null:
				p.hurt(e, o, d)
				if o.has("heal"):
					p.mend(o.heal)
		"rip":       # 這一招砍中過的敵人，傷口同時再裂一次
			for i in p._swept.size():
				w.fxs.strike(p, p.ctx, p._swept[i], o, i * 0.03, "late")
		"ambush":    # 從藏身的地方出手
			p.ctx.hid = true
			p.buffs.erase("hide")
		"wound":     # 刀痕留在空中，誰碰到誰裂開
			w.fxs.fates.wound(p, p.ctx, o)
		"owe":       # 記在帳上：這幾秒打在他身上的，到時候再發生一次
			var e = p.foe(o.r)
			if e != null:
				w.fxs.fates.owe(p, p.ctx, o, e)
				if o.get("call", false) and not p.remote:
					p.buffs.owed = o.T
		"collect":
			w.fxs.fates.collect(p)
		"omen":      # 看準下一擊：times 是可以躲幾次
			p.foretell(o)
		"sever":     # 斬斷對方正在做的事
			sever(p, o)
		"mire":
			w.fxs.fates.mire(p, p.ctx, o)
		"harden":    # 沒有爛泥可以凝固，就只在腳邊冒一圈石刺
			if w.fxs.fates.harden(p, p.ctx, o) == 0:
				w.fxs.spikes(p, p.ctx, _spikes(p, {"shape": "ring", "n": 7, "r": 1.7, "out": true}), {"show": true, "size": 0.8, "T": 0.6, "el": "earth"})
				w.fx.shock(g, 2.6, ArtFx.vec(col[0]))
				p.quake(0.3)
				p.snd("rock_rise", 1.0, -4.0)
				p.around(p.pos, {"r": 2.6, "dmg": o.dmg * 0.4, "heavy": true, "blunt": true, "knock": 4.0, "el": "earth"})
		"yank":      # 衝到短劍插著的地方
			yank(p, o)
		"unpin":
			if p.dart != null:
				p.dart.stuck = 0.001
			p.dart = null
			p.buffs.erase("dart")
		"post":      # 魔導具留在原地自己射擊
			w.fxs.relics.post(p, p.ctx, o)
		"prism":     # 光一隻一隻彈過去
			w.fxs.relics.prism(p, p.ctx, o)
		"invert":    # 浮起來再摔下去
			w.fxs.relics.flip(p, p.ctx, o)
		"hole":
			w.fxs.relics.hole(p, p.ctx, o)
		"tether":
			w.fxs.relics.tie(p, p.ctx, o)
		"pass":
			w.fxs.relics.pass_on(p, p.ctx, o)
		"reclaim":
			w.fxs.relics.reclaim(p, p.ctx, o)
		"dome":
			w.fxs.relics.dome(p, p.ctx, o)
		"charm":
			w.fxs.relics.charm(p, p.ctx, o)
		"cover":
			w.fxs.relics.cover(p, p.ctx, o)
		"hex":       # 逆咒：on 是貼在敵人身上，不然帶在自己身上
			if o.get("on", false):
				w.fxs.relics.hex(p, p.ctx, o)
			else:
				p.buff("curse", o.T)
				p.curse = {"h": o, "c": p.ctx, "left": o.get("left", 0)}
		"hound":     # 追刺：對手還站不穩，就可以再追一次。追到最後一次記下來
			var e = p.foe(o.r)
			var open: bool = e != null and p.reeling(e)
			p.ctx.last = open and p.ctx.turn >= o.most
			if open and p.ctx.turn < o.most:
				p.buffs.chase = o.T
			else:
				p.buffs.erase("chase")
		"nail":      # 最後一刺把人推出去，撞到牆就釘在上面
			var e = p.foe(o.r)
			if p.ctx.get("last", false) and e != null and not e.boss:
				w.fxs.hurls.add(p, p.ctx, o.push, e, d)
				p.quake(0.4)
		"usher":     # 撥開的敵人順著自己的力道往前栽，撞進旁邊的敵人
			var e = p.ctx.get("src")
			if e != null and e.alive() and not e.boss and not e.flying:
				w.fxs.hurls.add(p, p.ctx, o.push, e, (p.pos - e.pos).normalized())
		"lend":      # 撥開的那一擊，力道改打在旁邊的敵人身上
			var src = p.ctx.get("src")
			var l: Array = near(p, o.r).filter(func(q): return q != src)
			if l.is_empty():
				p._say("旁邊沒有人", "d")
			else:
				w.fxs.split(g + Vector3(0, 1.0, 0), l[0].at() + Vector3(0, l[0].height * 0.5, 0), col[1])
				p.hurt(l[0], o, (l[0].pos - p.pos).normalized())
		"taunt":     # 敲盾叫陣：來的愈多，核心集得愈多
			var l := near(p, o.r)
			for e in l:
				p.hurt(e, o.merged({"dmg": 0.0}), d, {}, true, true)
			p.gain_ult(o.get("ult", 0.0) * mini(5, l.size()))
		"refund":    # 這一招馬上又可以用
			p.cds.erase(p.art)
			p._say("再來", "y")
		"balm":      # 吃下的力道，有幾成變回生命
			p.mend(p.ctx.soak * o.k / p.profile.max_hp())
		"recall":
			w.fxs.recall(p)
		"rampart":   # 四周翻起一圈石牆
			for i in o.n:
				var s := d.rotated((i + 0.5) * TAU / o.n)
				w.fxs.wall(p, p.ctx, p.pos + s * o.r, s, stay(p, o).merged({"n": 2, "cap": o.n}, true))
		# 長槍，見 src/combat/spears.gd
		"javelin":
			w.fxs.spears.toss(p, p.ctx, o)
			if o.has("call") and not p.remote:
				p.buffs[o.call] = o.get("stay", 1.0)
		"pluck":     # 踩著槍柄落地，順手拔起來
			w.fxs.spears.pluck(p)
		"whistle":   # 把插在外面的槍叫回來
			w.fxs.spears.recall(p)
			p.buffs.erase("javel")
		"alight":    # 槍插在哪裡，人就落到哪裡
			var to = w.fxs.spears.at(p)
			var u: float = o.T
			if to != null and not p.on_ground:
				var h: float = maxf(0.0, p.y - Forest.height(to.x, to.y))
				if to.distance_to(p.pos) > 0.3:
					p.dir = (to - p.pos).normalized()
				p._leap = (to - p.pos) / u
				p._leap_t = u
				p.vy = -(h / u - 0.5 * PlayerActor.GRAV * u)
		"banner":
			w.fxs.spears.plant(p, p.ctx, stay(p, o))
			p.snd("stomp", 0.7)
		"strew":
			w.fxs.spears.strew(p, p.ctx, stay(p, o))
		"uproot":
			w.fxs.spears.uproot(p, p.ctx, o)
		"muster":
			w.fxs.spears.muster(p, p.ctx, o)
			p.snd("charge_might", 0.8)
		"volley":
			w.fxs.spears.volley(p, p.ctx, o)
		"groove":    # 衝過的整條路犁開
			var from: Vector2 = p.ctx.get("from", p.pos)
			var l: float = from.distance_to(p.pos)
			if l > 1.0:
				w.fxs.rend(p, p.ctx, from, (p.pos - from) / l, o.merged({"d": l}, true))
		"gaff":      # 刺中了就挑在槍尖上。頭目挑不動，只被頂一下
			var q = p.held
			if p.seize(o.r) and (p.held != null or p.grip != null):
				var e = p.grip
				p.ctx.gaffed = p.held != null
				p.ctx.bounce = p.held == null
				p.hurt(e, o.merged({"spare": p.held != null}, true), p.dir)
				p.snd("stab_hit", 0.8, 3.0)
				p.quake(0.35)
				if p.held == null:
					p._say("挑不動", "d")
			elif q == null:
				p._say("沒刺中", "d")
		"flail":     # 挑著人掃一圈，旁邊的都被撞開
			p.around(p.pos, o, p.held)
			p.snd("swing_pole", 0.75, 2.0)
		"fling":     # 甩出去：to back 是甩到身後
			var e = p.grip
			if e != null:
				var way: Vector2 = d * (-1.0 if o.get("to", "") == "back" else 1.0)
				var high: float = e.hover
				if w.fxs.grapples.grabs.has(e):      # 抱著甩出去的，落地是側躺著
					w.fxs.grapples.lay(e, p)
					o = o.merged({"back": 1.0})
				p.let_go()
				p.grip = null
				p.hurt(e, o, way)
				if e.alive() and not e.boss and not e.ghost:      # 從槍尖的高度飛出去
					w.ails.loft(e, high, 2.2)
				var push: Dictionary = p.res(o.push).duplicate()
				for k in ["ram", "drop", "wall"]:
					if push.has(k):
						push[k] = p.res(push[k])
				w.fxs.hurls.add(p, p.ctx, push, e, way)
				p.snd("swing_pole", 0.7, 3.0)
				p.quake(0.4)
		"hop":       # 連躍：踩中了才能再跳，到最後一次就沒有了
			if p.ctx.get("hit", false) and p.ctx.turn + 1 < o.most:
				p.buffs.hop = o.T
			else:
				p.buffs.erase("hop")
		# 短劍，見 src/combat/knives.gd
		"bury":      # 把刀藏在地上（或讓落下來的短劍插著）
			w.fxs.knives.bury(p, p.ctx, stay(p, o))
		"rouse":     # 全部彈起來。沒有埋著的就只有一聲
			if w.fxs.knives.rouse(p, o.call) == 0:
				p.snd("tick", 0.7)
		"spark":     # 把自己灑的油點著
			w.fxs.knives.spark(p)
			p.snd("tick", 1.4)
		"relight":   # 灑了油，才可以再按一次點火
			p.buffs.oiled = o.T * (1.0 + p.perk("stay") / 100.0)
		"legion":    # 每隻敵人身後都站著一個影子
			for e in near(p, o.range).slice(0, 12):
				w.fxs.knives.haunt(p, p.ctx, e, o)
			p.snd("dark_cast", 1.1, 1.0)
		# 弓，見 src/combat/bows.gd
		"gaze":      # 凝神：r 是離開幾公尺就散，0 是走到哪裡都在。同時只有一種
			for k in Bows.GAZES:
				p.buffs.erase(k)
			p.buff(o.k, o.T)
			w.fxs.bows.settle(p, o.k, o.r)
			p.snd("buff", 0.9, -3.0)
		"castnet":   # 不搭弓，直接往四周撒開
			w.fxs.bows.unfurl(p, p.ctx, p.pos, o, null, true)
		"pegline":   # 打一根樁，走到別處再拉線（再按一次的期限是固定的，不吃佈置時間）
			w.fxs.bows.peg(p, o)
			p.buffs.strung = o.T
		"string":
			p.buffs.erase("strung")
			if w.fxs.bows.string(p, p.ctx, stay(p, o)):
				p.snd("rope", 1.1)
		"rearm":     # 用掉的夾子重新裝好
			if w.fxs.bows.rearm(p, o.get("big", 1.0), o.get("k", 1.0)) > 0:
				p._say("夾子重新裝好", "g")
		"sear":      # 箭飛過的路線一直燙
			w.fxs.bows.sear(p, p.ctx, g + f3 * 0.8 + Vector3(0, 1.05, 0), d, o)
		"stumble":
			p._say("踩空", "d")
		"scatter":   # 從半空往四面八方射：六成朝敵人，其他隨機落在 r 公尺內
			var l := near(p, o.r)
			var to: Vector2 = p.pos + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * o.r
			var at := Forest.ground(to.x, to.y)
			if not l.is_empty() and randf() < 0.6:
				var e = l.pick_random()
				at = e.at() + Vector3(0, e.height * 0.5, 0)
			var from: Vector3 = g + Vector3(0, 1.2, 0)
			w.fxs.shot(p, p.ctx, "arrow", from, (at - from).normalized() * o.speed, w.fxs.bows.aimed(p, o), 0.0)
			p.since_fire = 0.0
			p.snd("bow", 1.2, -5.0)
		"encore":    # 還可以再按：most 是總共幾次
			if p.ctx.turn + 1 < o.most and (p.ctx.get("hit", false) or not o.get("landed", false)):      # landed：打中了才有
				p.buffs[o.k] = o.T
			else:
				p.buffs.erase(o.k)
		"clatter":   # 落地有聲音，附近還沒發現人的都會過來看
			for e in near(p, o.r):
				if not e.ghost and e.unaware():
					e.heard = w.time + 2.0
					w.say(e.at() + Vector3(0, e.height + 0.8, 0), "！", "r")
		"part":      # 壓槍放開的那一下
			var e = p.ctx.get("bound")
			if e != null and e.alive():
				p.hurt(e, o, d)
		# 拳，見 src/combat/grapples.gd
		"snatch":    # 接招：抓住剛才撲過來的那一隻
			var e = p.ctx.get("src")
			if e != null and e.alive() and e.hover < 2.2:
				p.clutch(e)
				p.snd("grab", 0.8)
		"wrench":    # 扭一下，手不放開
			if p.grip != null:
				p.hurt(p.grip, o.merged({"spare": true, "back": 1.0} if p.held == p.grip else {}), d)
				p.snd("bone", 1.0, 2.0)
				p.quake(0.15)
		"size":      # 看眼前這一隻壓不壓得住：後面的動作用 when 分 got 與 big
			var e = p.foe(o.r)
			if e != null and p.ctx.get("hit", false):
				p.ctx.got = true
				p.ctx.big = e.boss or e.ghost
		"lob":
			w.fxs.grapples.lob(p, o)
		"snag":
			w.fxs.grapples.snag(p, o)
		"inch":
			w.fxs.grapples.inch(p, o)
		"beyond":
			w.fxs.grapples.beyond(p, o)
		"say":       # 喊一句話。前面有記下原因（ctx.why）就喊原因
			p._say(p.ctx.get("why", a), "d")
		"loan":      # 借勁：剛才吃下的力道存起來，加在下一記重拳招式上
			if p.ctx.soak > 0.0:
				p.loan = minf(LOAN, p.ctx.soak * o.k)
				p.buffs.loan = o.T
				p._say("存下 +%d%%" % roundi(p.loan), "y")
				p.snd("charge_might", 1.3, -2.0)
			else:
				p._say("沒有人打過來", "d")
		"keel":      # 被鎖死的頭目，落地的那一刻一定失衡
			for e in near(p, 3.0):
				if e.boss and not e.stun_state():
					e.topple(o.T)
					break
		"chips":
			w.fxs.grapples.chips(p, o)
		"cavein":
			w.fxs.grapples.sink(p, p.ctx, o)
		"soar":      # 抓著人跳起來。頭頂旁邊有岩壁就會撞到：跳不高，摔得也輕
			if tight(p, 2.4):
				p.ctx.pw *= 0.7
				p._say("撞到岩壁", "d")
				p.snd("thud", 0.7)
				o = o.merged({"v": o.v * 0.7}, true)
			leap(p, o)
		"skewer":    # 這一招刺過的每一隻，傷口再亮一次，光從背後穿出去打到後面的人
			for q in p._swept.slice(0, 8):
				if not q.alive() and q.state != "dead":
					continue
				var to: Vector2 = (q.pos - p.pos).normalized() if q.pos.distance_to(p.pos) > 0.05 else d
				var from: Vector3 = Forest.ground(q.pos.x, q.pos.y) + Vector3(0, q.height * 0.55, 0)
				w.fxs.beam(from, from + Vector3(to.x, 0, to.y) * o.d, 0.35, col[0])
				p.hurt(q, o, to)
				for x in w.enemies:
					if x != q and x.alive() and absf(x.y - q.y) < 2.0 and Geometry2D.get_closest_point_to_segment(x.pos, q.pos, q.pos + to * o.d).distance_to(x.pos) < 0.4 + x.radius:
						p.hurt(x, o.merged({"dmg": o.dmg * 0.5}, true), to, p.ctx, true)
		"repay":     # 明鏡收刀：剛才出過手的，不管多遠都裂開
			for e in p.ctx.get("foes", []):
				if e.alive() and e.pos.distance_to(p.pos) < o.r:
					w.fxs.strike(p, p.ctx, e, o, 0.0, "late")
		_:
			push_error("沒有這種招式事件：" + what)

## 紮營：自己佈置的東西撐得更久
static func stay(p: Hero, o: Dictionary) -> Dictionary:
	return o.merged({"T": o.T * (1.0 + p.perk("stay") / 100.0)}, true) if p.perk("stay") > 0.0 and o.has("T") else o

## 半徑 r 內的敵人，近的排前面
static func near(p: Hero, r: float) -> Array:
	var l: Array = p.world.enemies.filter(func(e): return e.alive() and absf(e.y - p.y) < 4.0 and e.pos.distance_to(p.pos) - e.radius < r)
	l.sort_custom(func(a, b): return a.pos.distance_to(p.pos) < b.pos.distance_to(p.pos))
	return l

## 法術落在哪裡：self 腳下、front 前方 f 公尺、foe 敵人身上（沒有敵人就是前方）、there 這一招第一次看準的地方（分好幾段的大招才不會跟著人跑）、ahead 同上，但是照敵人走的方向抓提前量（箭要飛一秒多才落地）
static func spot(p: Hero, at: String, f: float) -> Vector2:
	if at == "there":
		if not p.ctx.has("there"):
			p.ctx.there = spot(p, "foe", f)
		return p.ctx.there
	if at == "ahead":
		if not p.ctx.has("there"):
			var e = p._aim_target()
			p.ctx.there = e.pos + e.velocity() * 1.3 if e != null else p.pos + p.dir * f
		return p.ctx.there
	if at == "self":
		return p.pos
	if at == "foe":
		var e = p.foe(RAY)
		if e != null:
			return e.pos + e.velocity() * 0.12
	return p.pos + p.dir * f

static func _spikes(p: Hero, o: Dictionary) -> Array:
	var l: Array = []
	var n: int = o.get("n", 6)
	var gap: float = o.get("gap", 0.05)
	match o.get("shape", "line"):
		"line":
			for i in n:
				l.append([p.pos + p.dir * lerpf(1.3, o.d, float(i) / maxi(1, n - 1)), i * gap])
		"fan":
			for k in o.get("lines", 3):
				var d := p.dir.rotated((k - (o.get("lines", 3) - 1) / 2.0) * o.get("w", 0.42))
				for i in n:
					l.append([p.pos + d * lerpf(1.4, o.d, float(i) / maxi(1, n - 1)), i * gap])
		"ring":
			for i in n:
				var s := p.dir.rotated((i + 0.5) * TAU / n)
				l.append([p.pos + s * o.r, i * gap, s if o.get("out", false) else Vector2.ZERO])
		"rift":      # 裂縫兩側，一左一右往前排，石頭往外倒
			for i in n:
				var s := Vector2(-p.dir.y, p.dir.x) * (1.0 if i % 2 == 0 else -1.0)
				l.append([p.pos + p.dir * lerpf(1.6, o.d, float(i / 2) / maxi(1, (n - 1) / 2)) + s * o.get("side", 1.5), i / 2 * gap, s])
		"foe":
			var c := spot(p, o.get("at", "foe"), 4.0)
			for i in n:
				l.append([c + Vector2.from_angle(i * 2.4) * o.get("r", 1.2) * sqrt(float(i) / maxi(1, n - 1)), i * gap])      # 從腳下往外一圈一圈冒
	for q in l:
		q[1] += o.get("delay", 0.0)
	return l

static func _pillars(p: Hero, o: Dictionary) -> Array:
	var l: Array = []
	var n: int = o.get("n", 1)
	var gap: float = o.get("gap", 0.12)
	var first: float = o.get("delay", 0.0)
	match o.get("at", "foe"):
		"line":
			for i in n:
				l.append([p.pos + p.dir * (2.0 + i * o.get("step", 1.9)), first + i * gap])
		"ring":      # 一圈，可以好幾層往外擴。c 是圓心放哪裡
			var c := spot(p, o.get("c", "self"), o.get("f", 5.0))
			for k in o.get("rings", 1):
				var m: int = n + k * o.get("more", 3)
				for i in m:      # turn 是一根一根輪流冒
					var s := p.dir.rotated((i + 0.5 * k) * TAU / m)
					l.append([c + s * (o.ring + k * o.get("step", 2.2)), first + k * gap + i * o.get("turn", 0.0), s])
		"row":      # 橫著一排
			for i in n:
				l.append([p.pos + p.dir * o.f + Vector2(-p.dir.y, p.dir.x) * (i - (n - 1) / 2.0) * o.get("step", 1.3), first + absf(i - (n - 1) / 2.0) * gap])
		"each":      # 每個敵人腳下各一根
			for e in near(p, o.get("range", 10.0)).slice(0, n):
				l.append([e.pos, first + l.size() * gap])
			if l.is_empty():
				l.append([p.pos + p.dir * 4.0, first])
		_:
			var c := spot(p, o.get("at", "foe"), o.get("f", 4.0))
			for i in n:
				l.append([c + (Vector2.from_angle(i * TAU / n) * o.get("ring", 0.0) if n > 1 else Vector2.ZERO), first + i * gap])
	return l

## 縮地類的位移：先算終點，再由 Hero._move 沿路走過去。to：stick 推桿方向、foe 敵人面前、behind 敵人背後、back 後退、side 側閃
static func dash(p: Hero, o: Dictionary) -> void:
	var d := p.dir
	var to: Vector2 = p.pos + d * o.d
	var face = null
	var e = p.foe(o.d + 4.0, p._seen.slice(0, -1) if not p._seen.is_empty() else [])
	if o.has("cut") and p.res(o.cut).get("one", false):      # 盯著同一隻，牠倒了才換
		if p.ctx.get("prey") != null and p.ctx.prey.alive() and p.ctx.prey.pos.distance_to(p.pos) < o.d + 6.0:
			e = p.ctx.prey
		p.ctx.prey = e
	match o.get("to", "front"):
		"stick":
			if p.input.move.length() > 0.25:
				d = p.input.world_move().normalized()
			to = p.pos + d * o.d
		"back":
			to = p.pos - d * o.d
			face = d
			d = -d
		"side":
			var s := Vector2(-d.y, d.x) * (1.0 if randf() < 0.5 else -1.0)
			if p.input.move.length() > 0.25 and p.input.world_move().dot(s) < 0.0:
				s = -s
			to = p.pos + s * o.d
			face = d
			d = s
		"foe":
			if e != null and e.pos.distance_to(p.pos) > 0.05:
				d = (e.pos - p.pos).normalized()
				to = p.pos + d * clampf(p.pos.distance_to(e.pos) - e.radius - o.get("stop", 0.9), 0.0, o.d)
			else:
				to = p.pos + d * o.d * 0.6
		"flank":      # 繞到牠的側面，臉朝著牠。推桿決定走哪一邊
			var q = p.ctx.get("src", e)
			if q != null and q.pos.distance_to(p.pos) > 0.05:
				var off: Vector2 = (p.pos - q.pos).normalized()
				var s := off.orthogonal() * (1.0 if randf() < 0.5 else -1.0)
				if p.input.move.length() > 0.25 and p.input.world_move().dot(s) < 0.0:
					s = -s
				to = q.pos + s * (q.radius + 1.0)
				face = -s
				d = (to - p.pos).normalized()
		"ahead":     # 直直踏出去，擋在前面的人是誰就停在誰面前
			var far: float = o.d
			for q in p.world.enemies:
				var v: Vector2 = q.pos - p.pos
				if q.alive() and v.dot(d) > 0.0 and absf(v.dot(d.orthogonal())) < q.radius + 0.4:
					far = minf(far, maxf(0.0, v.dot(d) - q.radius - o.get("stop", 0.9)))
			to = p.pos + d * far
		"home":      # 回到出招的地方
			to = p.ctx.get("origin", p.pos)
			face = (p.pos - to).normalized() if to.distance_to(p.pos) > 0.05 else d
			d = -face
		"behind":
			if e != null and e.pos.distance_to(p.pos) > 0.05:
				d = (e.pos - p.pos).normalized()
				to = e.pos + d.rotated(randf_range(-1.0, 1.0) * o.get("skew", 0.0)) * (e.radius + 1.1)
				to = p.pos + (to - p.pos).limit_length(o.d + 2.0)
				face = (e.pos - to).normalized()
				d = (to - p.pos).normalized()
			else:
				to = p.pos + d * o.d * 0.6
	if (o.has("cut") or o.get("surge", false)) and p.ctx.get("tags", []).has("dash"):
		p.surged()
	p.ctx.from = p.pos
	p.dir = face if o.get("keep", false) else d      # keep：往後滑、往旁邊閃的時候照樣面向前方
	p._hitset.clear()
	p._dash = {"a": p.pos, "b": to, "T": o.T, "t": 0.0, "el": o.get("el", "gold"), "ease": o.get("ease", 1.0), "plain": o.get("plain", false)}
	if face != null:
		p._dash.face = face
	if o.get("chase", false) and e != null:
		p._dash.chase = [e, o.d, o.get("stop", 0.9)]
	if o.has("cut"):
		var cut: Dictionary = p.res(o.cut)
		p._dash.cut = cut.merged({"dmg": cut.dmg * p.ctx.get("dull", 1.0)}, true)
	if o.get("bolt", false):
		p.world.fxs.bolt(p.ground() + Vector3(0, 0.8, 0), Vector3(to.x, p.y + 0.8, to.y))
	Sfx.play("dodge", 1.3, -4.0)
	p.world.fx.dust(p.pos.x, p.pos.y, 5, 0.4)

## 跳起來：v 起跳速度、d 水平多遠、T 幾秒內到。to：foe 敵人面前（gap 離牠的身體多遠）、back 後躍、front 往前、over 越過敵人
static func leap(p: Hero, o: Dictionary) -> void:
	p.on_ground = false
	p.vy = o.v * (1.0 + o.get("climb", 0.0) * p.ctx.get("turn", 0))
	var d := p.dir
	var l: float = o.d
	var how: String = o.get("to", "foe")
	match how:
		"back": d = -p.dir
		"foe", "over":
			var e = p.foe(o.d + 3.0)
			if e != null and e.pos.distance_to(p.pos) > 0.05:
				d = (e.pos - p.pos).normalized()
				p.dir = d
				var gap: float = e.radius + o.gap if o.has("gap") else 1.1
				l = clampf(p.pos.distance_to(e.pos) - gap, 0.0 if o.has("gap") else 0.4, o.d) if how == "foe" else p.pos.distance_to(e.pos) + e.radius + 1.4
	p._leap_t = maxf(o.T, 2.0 * p.vy / PlayerActor.GRAV)
	p._leap = d * l / (p._leap_t if how == "back" else o.T)
	p.body.sqv += 0.9
	Sfx.play("jump", 1.0, -5.0)
	p.world.fx.dust(p.pos.x, p.pos.y, 5, 0.35)

## 射出去：箭、短劍、盾、石頭、法術彈。fan 散開角度、jit 隨機偏多少
static func shoot(p: Hero, o: Dictionary) -> void:
	var w = p.world
	var proj: String = o.get("proj", "arrow" if p.weapon_id() == "bow" else "orb")
	var e = p._aim_target() if p.weapon_id() == "bow" else p.foe(o.get("range", 18.0))
	var pin = w.fxs.knives.pegged(p) if proj == "dagger" else null
	if pin != null and pin.e.pos.distance_to(p.pos) < 22.0:      # 釘著一隻的時候，每支飛刀都往那裡去
		e = pin.e
		o = o.merged({"prey": e, "home": 18.0, "fan": o.get("fan", 0.0) * 0.4}, true)
	if p.ctx.get("tags", []).has("trap") and o.has("field"):
		o = o.merged({"field": stay(p, p.res(o.field))}, true)
	if not p.remote:
		if e != null and e.pos.distance_to(p.pos) > 0.05:
			p.dir = (e.pos - p.pos).normalized()
		elif p.weapon_id() == "bow":
			p.dir = p._aim_dir()
	if proj == "arrow":
		o = w.fxs.bows.aimed(p, o)
	p.since_fire = 0.0
	var d := p.dir
	var from := p.ground() + Vector3(d.x * 0.7, o.get("y", 1.05), d.y * 0.7)
	var post = w.fxs.relics.post_of(p) if p.weapon_id() == "relic" else null
	if post != null:      # 魔導具留守在外面，就從那裡射出去
		from = post.p
	var aim := from + Vector3(d.x, 0, d.y) * 20.0
	if e != null:
		var tt: float = p.pos.distance_to(e.pos) / o.speed
		var ep: Vector2 = e.pos + e.velocity() * tt * 0.5
		aim = Vector3(ep.x, e.y + e.hover + e.height * 0.6, ep.y)
	var v: Vector3 = (aim - from).normalized() * o.speed
	var grav := 0.0
	if e != null:
		var lob: Array = w.projectiles.arc(from, aim, o.speed)
		if not lob.is_empty():
			v = lob[0]
			grav = lob[1]
	var n: int = o.get("n", 1)
	for i in n:
		var ang: float = (i - (n - 1) / 2.0) * o.get("fan", 0.0) + randf_range(-1, 1) * o.get("jit", 0.0)
		w.fxs.shot(p, p.ctx, proj, from, v.rotated(Vector3.UP, ang), o, grav)
	if proj == "arrow" and o.get("heavy", false):      # 重箭離弦時推開空氣
		var r: float = o.get("push", 0.8)
		w.fxs.push(from, v.normalized(), r, 1.6, 3 if r < 1.0 else 5, ArtFx.EL[o.get("el", "gold")][0])
	var s: Array = Tones.SHOT.get(proj, ["swing", 1.5, -8.0])
	if proj == "arrow" and o.get("heavy", false):      # 重箭：弓弦更沉，箭推開空氣
		s = ["bow", 0.8, 1.5]
		p.snd("wind_cut", 1.3, -8.0)
	p.snd(s[0], s[1], s[2])

## 頭頂旁邊 r 公尺內有沒有比人高的岩壁
static func tight(p: Hero, r: float) -> bool:
	return range(8).any(func(i):
		var q: Vector2 = p.pos + Vector2.from_angle(i * TAU / 8.0) * r
		return Forest.height(q.x, q.y) > p.y + 2.2 or p.world.forest.blocked(q, p.y + 2.2))

## 摔出去：手上的敵人吃傷害，落點附近的也被砸到
static func toss(p: Hero, o: Dictionary) -> void:
	var e = p.grip
	if e == null:
		return
	if p.held == e:      # 抓在手上翻來翻去，不分正面背後
		o = o.merged({"back": 1.0})
	if not o.get("more", false):      # more：摔完還抓著，後面再摔一次
		if p.held != null:
			p.world.fxs.grapples.lay(e, p)
		p.let_go()
		p.grip = null
	var d := p.dir * (-1.0 if o.get("to", "front") == "back" else 1.0)
	var c: Vector2 = e.pos + d * o.get("land", 0.0)
	p.hurt(e, o.merged({"spare": true}) if o.get("more", false) and p.held == e else o, d)
	if o.get("r", 0.0) > 0.0:
		p.world.fx.shock(Forest.ground(c.x, c.y), o.r, Vector3(1.0, 0.93, 0.78))
		p.world.fx.dust(c.x, c.y, 12, 0.7)
		p.quake(0.6)
		p.snd("slam", 0.9, 2.0)
		p.around(c, {"dmg": o.dmg * 0.6, "blunt": true, "heavy": true, "knock": 4.0, "stun": o.get("stun", 0.0) * 0.6, "r": o.r}, e)

static func ram(p: Hero, o: Dictionary) -> void:
	var e = p.foe(o.get("r", 1.2))
	if e == null:
		return
	var to: Vector2 = (e.pos - p.pos).normalized() if e.pos.distance_to(p.pos) > 0.05 else p.dir
	p.hurt(e, o, to)
	p.quake(0.5)
	p.snd("shield_hit" if p.off_id() == "shield" else "punch_heavy", 0.9)
	p.world.fx.dust(e.pos.x, e.pos.y, 8, 0.5)
	if e.boss and not (o.get("brace", false) and p.ctx.get("clash", false)):
		p.ctx.bounce = true
		p.vel = -to * 8.0
		p._say("撞不動", "d")
	elif o.has("push") and not e.boss:
		p.world.fxs.hurls.add(p, p.ctx, o.push, e, to)

## 斷因：對方正在出手就一定打斷。頭目不會暈，只會停下手上的動作、累積失衡
static func sever(p: Hero, o: Dictionary) -> void:
	var e = p.foe(o.r)
	if e == null:
		return
	var to: Vector2 = (e.pos - p.pos).normalized() if e.pos.distance_to(p.pos) > 0.05 else p.dir
	var g: Vector3 = p.ground() + Vector3(0, 1.0, 0)
	if o.r > 5.0:
		p.world.fxs.split(g, e.at() + Vector3(0, e.height * 0.5, 0), ArtFx.EL.red[1])
	if not p.acting(e):
		p.hurt(e, o, to)
		return
	p.ctx.cutoff = true
	p.hurt(e, o.merged(o.full, true), to)
	p._say("斷因", "y")
	p.world.hitstop(0.10)
	p.snd("iai_go", 1.2)
	p.gain_ult(6.0)
	if e.alive() and e.boss:
		e.stagger()
	p.mp = minf(100.0, p.mp + o.get("mp", 0.0))
	if o.has("again") and p.cds.has(p.art):
		p.cds[p.art][0] *= o.again

## 沿著短劍飛過的路衝過去，停在它插著的東西前面
static func yank(p: Hero, o: Dictionary) -> void:
	if p.dart == null:
		dash(p, {"d": 3.0, "T": o.T, "el": o.get("el", "steel")})
		return
	var at := Vector2(p.dart.p.x, p.dart.p.z)
	if at.distance_to(p.pos) > 0.05:
		p.dir = (at - p.pos).normalized()
	var on = p.dart.get("on")
	dash(p, {"d": clampf(at.distance_to(p.pos) - (on.radius + 0.7 if on != null and on.alive() else 0.3), 0.0, o.d), "T": o.T, "el": o.get("el", "steel")})

## 和敵人換位置。頭目搬不動，改成自己繞到牠背後
static func swap(p: Hero, o: Dictionary) -> void:
	var e = p.foe(o.r)
	if e == null:
		p._say("旁邊沒有人", "d")
		return
	var a := p.pos
	var b: Vector2 = e.pos
	p.world.fx.after_image(p, ArtFx.EL[o.get("el", "wind")][0])
	if e.boss or e.ghost:
		b = e.pos + (e.pos - a).normalized() * (e.radius + 1.0)
	else:
		if absf(Forest.height(a.x, a.y) - p.y) < 0.6 and absf(e.y - p.y) < 2.0:      # 我踩著的地方換給牠；差太多（一個在台上一個在台下）就不換
			e.pos = p.world.walk(e.pos, a, p.y, e.radius)[0]
			e.y = Forest.height(e.pos.x, e.pos.y)
	if absf(Forest.height(b.x, b.y) - p.y) < 2.0:
		p.pos = p.world.walk(p.pos, b, maxf(p.y, Forest.height(b.x, b.y)), p.radius)[0]
		p.y = Forest.height(p.pos.x, p.pos.y)
	p.dir = (e.pos - p.pos).normalized() if e.pos.distance_to(p.pos) > 0.05 else p.dir
	p.yaw = atan2(p.dir.x, p.dir.y)
	p.hurt(e, o, p.dir)
	Sfx.play("dodge", 1.4, -3.0)
