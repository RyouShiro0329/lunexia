class_name Enemy
## 敵人的共同部分：受擊、死亡、移動、外觀更新。新敵人繼承這個，實作 think() 與 pose()。

var world
var id := 0                      ## 連線用的編號
var kind := "boar"
var q: Quad
var pos := Vector2.ZERO          ## 世界座標的 (x, z)
var y := 0.0
var hover := 0.0                 ## 離地高度（飛行、跳撲）
var flying := false
var yaw := 0.0
var hp := 100.0
var max_hp := 100.0
var radius := 0.55
var height := 1.3
var xp := 40
var state := "roam"
var t := 0.0
var flash := 0.0
var name := "敵人"
var boss := false
var target = null
var home := Vector2.ZERO
var vel := Vector2.ZERO          ## 這一格實際移動的速度，動作系統用
var spd := 0.0
var push := Vector2.ZERO         ## 被打退的速度
var hit_done := false
var cd := 1.0
var wander := Vector2.ZERO
var wander_t := 0.0
var gone := false                ## 屍體消失後可以移除
var ghost := false               ## 連線時由房主控制，本機只播放
var heard := 0.0                 ## 聽到動靜：到這個時間為止會朝聲音走過去
var last_by = null               ## 連線時自己畫面上最後打到牠的人、那是什麼時候
var last_at := -9.0
var _held_at := -9.0
var firm := false                ## 這次被打斷只是停下動作，沒有露出破綻
var crystal := Color(0.45, 0.95, 0.92)
var cuts := 0                    ## 屍體已經剝了幾刀
var sink := -1.0                 ## 屍體開始消失後過了幾秒，負的是還留著
const FALL := {"wolf": ["die_wolf", 0.38, 1.15, -4.0], "boar": ["die_boar", 0.42, 1.0, -1.0], "bat": ["die_bat", 0.55, 1.6, -9.0], "bear": ["die_bear", 1.15, 0.6, 5.0]}      ## 倒下的叫聲、幾秒後身體著地、著地那一聲的音高與分貝
var _fall: Array = []            ## 還沒著地的那一聲
const KEEP := 150.0              ## 沒剝完的屍體最多留幾秒。頭目的一直留著

func alive() -> bool:
	return state != "dead"

func facing() -> Vector2:
	return Vector2(sin(yaw), cos(yaw))

func at() -> Vector3:
	return Vector3(pos.x, y + hover, pos.y)

func set_state(s: String) -> void:
	state = s
	firm = false
	t = 0.0
	hit_done = false

func root() -> Node3D:
	return q.root

func rig_mesh() -> RigMesh:
	return q.rig

func velocity() -> Vector2:
	return vel

func warning() -> bool:
	return false

## 現在這一招擋不擋得住（Guard 開著才有差）：true 的只能躲開
func hard() -> bool:
	return false

## 預備動作的外框：1 紅、-1 黃、0 沒有
func cue() -> float:
	if not warning():
		return 0.0
	return -1.0 if Guard.on and not hard() else 1.0

## 這一招要打到哪裡，給地上的線用（Omens）：shape 是 line（len、wide）、arc（reach、arc 左右各幾弧度）、disc（reach、at 前面多遠），
## k 從 0 長到 1，1 就是打中的那一刻；hard 擋不住。沒有在出招就回空字典
func omen() -> Dictionary:
	return {}

## 正在預備或出手：這時候被撞個正著就是借力
func striking() -> bool:
	return warning() or not blow().is_empty()

func head_pos() -> Vector3:
	return at() + Vector3(0, height + 0.25, 0)

func stun_state() -> bool:
	return state == "stun"

func stagger() -> void:
	if ghost:
		world.net_react(self, "parry")
	elif alive() and state != "stun":
		set_state("flinch")

## 整個人撞上來卻被重劍硬生生擋住：小型敵人站不穩，頭目照樣累積失衡
func reel() -> void:
	if ghost:
		world.net_react(self, "reel")
	elif boss:
		stagger()
	elif alive() and state != "stun":
		set_state("stun")

## 整隻倒下 secs 秒：掃腿、掀甲
func topple(secs: float) -> void:
	set_state("stun")
	t = Ailments.NAT.get(kind, 2.0) - secs
	world.say(at() + Vector3(0, height + 0.8, 0), "倒地", "y")
	world.fx.dust(pos.x, pos.y, 10, 0.6)
	Sfx.at("thud", at())

## 魔眼看到的軌跡：回傳 [{at, yaw, k}]，k 是時間先後 0~1。沒有預備動作時回傳空陣列
func foresee() -> Array:
	return []

## 子類別覆寫 -----------------------------------------------------------
func think(_dt: float) -> void:
	pass

func pose(_dt: float) -> void:
	pass

## 傷害倍率：回傳 [倍率, 文字, 顏色代號]
func weak(info: Dictionary, front: float) -> Array:
	if front < -0.2:
		var b: float = info.get("back", 1.25)
		return [b, "背刺" if b >= 2.0 else "", "y" if b >= 2.0 else ""]
	return [1.0, "", ""]

## lv 是這一擊的打斷等級
func floors(_info: Dictionary) -> bool:      # 這一下會不會直接把牠打倒，打倒就不用再暈
	return false

func on_hurt(lv: int, info: Dictionary) -> void:
	_flinch(lv, info)

## 打得斷就停下動作。抵抗二級的要重擊才會露出破綻（接下來挨打更痛），一般招式只是讓牠停一下
func _flinch(lv: int, info: Dictionary) -> void:
	if state == "stun" or not Grit.breaks(lv, resist()):
		return
	var f: bool = resist() == 2 and not info.get("heavy", false) and not info.get("open", false)
	if f and state == "flinch" and not firm:      # 破綻已經開著，不能靠連打一直延長
		return
	set_state("flinch")
	firm = f

## 現在的抵抗是幾級（見 Grit）
func resist() -> int:
	return 1

## 二級以上的攻擊也沒打斷牠：頭上跳「撐住」，連打時不要一直跳
func _held(lv: int) -> void:
	if lv >= 2 and state != "stun" and not Grit.breaks(lv, resist()) and warning() and world.time - _held_at > 1.5:
		_held_at = world.time
		world.say(at() + Vector3(0, height + 0.5, 0), "撐住", "d")

func cry() -> void:
	pass
# ----------------------------------------------------------------------

func step(dt: float) -> void:
	t += dt
	cd -= dt
	flash = maxf(0.0, flash - dt * 5.0)
	var old := pos
	if alive() and (world.ails.has(self, "ice") or world.ails.has(self, "bind")):      # 整隻凍住、武器被纏住：連正要咬下去的動作也停在半路
		t -= dt
	elif state != "dead" and not ghost:
		if target == null or not target.alive() or target.hidden() or Land.safe(target.pos) or (state in ["roam", "stalk", "circle"] and randf() < dt * 1.5):
			target = world.nearest_player(pos)
		var lure = world.ails.lure(self)
		if lure != null:      # 有人在敲盾叫陣，只看得見那個人
			target = lure
		if world.ails.has(self, "blind"):      # 沙子還在眼睛裡，看不見人
			target = null
		think(dt)
	elif ghost and alive():
		if try_blow() == "block":
			world.net_react(self, "block")
	push *= exp(-8.0 * dt)
	if not ghost:
		if push.length() > 0.05:
			shift(pos + push * dt)
		y = lerpf(y, Land.height(pos.x, pos.y), 1.0 - exp(-20.0 * dt))
	vel = (pos - old) / maxf(dt, 0.004)
	if vel.length() > 25.0:
		vel = Vector2.ZERO
	present(dt)

func present(dt: float) -> void:
	pose(dt)
	var mts := q.all_mats()
	for m in mts:
		m.set_shader_parameter("hit", flash)
	world.light_actor(mts, pos)
	q.set_flag(cue())
	q.step(dt, at(), yaw, vel, world.time)
	for p in q.steps:
		on_step(p)
	_rot(dt)

## 屍體還能剝到什麼：[物品 id, 機率]，沒有就是空的
func next_cut() -> Array:
	var l: Array = Items.CARVE.get(kind, [])
	return l[cuts] if state == "dead" and sink < 0.0 and cuts < l.size() else []

## 屍體留在原地讓人剝取，剝完或放太久才沉下去
func _rot(dt: float) -> void:
	if state != "dead" or gone:
		return
	if not _fall.is_empty() and t >= _fall[0]:      # 身體倒在地上
		Sfx.at("slam", at(), _fall[1], _fall[2])
		_fall = []
	if sink < 0.0:
		if t > 5.0 and (next_cut().is_empty() or (t > KEEP and not boss)):
			sink = 0.0
		return
	sink += dt
	root().position.y -= sink * 0.5
	if sink > 2.5:
		gone = true
		root().visible = false

func on_step(p: Vector3) -> void:
	Sfx.at(world.surface(Vector2(p.x, p.z)), p, 0.7, -10.0)

## 轉向 ty，每秒最多 turn 弧度
func face(ty: float, turn: float, dt: float) -> void:
	yaw += clampf(angle_difference(yaw, ty), -turn * dt, turn * dt)

## 移到 to：自己走、被打退、被招式推拉都用這個。進不了村莊，已經在門口裡面的只能往外走
func shift(to: Vector2) -> Array:
	var r: Array = world.walk(pos, to, y, radius)
	var m := radius + 0.5
	if not Land.safe(r[0], m) or Land.safe(pos, m) and r[0].y > pos.y:
		pos = r[0]
	return r

func go(dir: Vector2, sp: float, dt: float) -> Array:
	var r := shift(pos + dir * sp * dt)
	for o in world.enemies:      # 同伴之間保持距離
		if o == self or not o.alive() or o.flying != flying:
			continue
		var bv: Vector2 = pos - o.pos
		var lim: float = radius + o.radius + 0.1
		if bv.length() < lim and bv.length() > 0.01:
			pos = world.walk(pos, o.pos + bv.normalized() * lim, y, radius)[0]
	return r

## 往 dir 直走 dist 公尺會不會撞到東西
func lane(dir: Vector2, dist: float) -> bool:
	var p := pos
	var n := ceili(dist / 0.6)
	for i in n:
		var r: Array = world.walk(p, p + dir * 0.6, y, radius)
		if r[1] != null or r[0].distance_to(p) < 0.3:
			return false
		p = r[0]
	return true

func roam(dt: float, sp: float, turn: float, sight: float) -> bool:
	wander_t -= dt
	if wander_t < 0.0:
		wander_t = randf_range(2, 6)
		wander = home + Vector2.from_angle(randf() * TAU) * randf_range(0, 6)
	var wv := wander - pos
	if wv.length() > 0.6:
		face(atan2(wv.x, wv.y), turn, dt)
		go(facing(), sp, dt)
	return target != null and (pos.distance_to(target.pos) < sight and absf(target.y - y) < 3.5 or hp < max_hp or world.ails.has(self, "taunt") or heard > world.time)

## 還沒發現人
func unaware() -> bool:
	return state == "roam"

## 爪子（翅膀、蹄）被釘住了：撲、衝、震地這些都做不出來
func maimed() -> bool:
	return world.ails.has(self, "maim")

## 對玩家判定命中。shape：r 距離、cone 夾角餘弦、top 可跳過的高度；lv 打斷幾級
func strike(dmg: float, r: float, cone: float, lv: int, top: float = 1.1, area: bool = false) -> String:
	var res := "miss"
	for p in world.players:
		if not p.alive() or not world.is_local(p):
			continue
		var dv: Vector2 = p.pos - pos
		var d := dv.length()
		if d > r + p.radius or p.y - y > top or y - p.y > 1.6:
			continue
		if cone > -1.0 and d > 0.5 and dv.dot(facing()) / d < cone:
			continue
		var k: String = p.take_hit({"dmg": dmg, "dir": dv / maxf(d, 0.01), "lv": lv, "src": self, "kind": state, "area": area, "hard": hard()})
		if k != "miss":
			res = k
	return res

## info：dmg、dir（攻擊行進方向）、heavy、src（玩家）、ranged、skull（正面倍率）、back（背後倍率）、stun（暈眩秒數）
func take_hit(info: Dictionary) -> void:
	if not alive():
		return
	var m := measure(info)
	var dmg: int = m[0]
	if info.get("src") != null:
		world.fxs.fates.tally(info.src, self, dmg)
		world.fxs.relics.share(self, dmg, info)
	if dmg > 0:
		world.say(at() + Vector3(0, height + 0.1, 0), ("%s %d" % [m[1], dmg]) if m[1] != "" else str(dmg), m[2])
	if ghost:      # 連線：數字先顯示，實際扣血交給房主
		var i := info.duplicate()
		i.dmg = dmg
		world.net_hit(self, i)
		last_by = info.get("src")
		last_at = world.time
		if last_by != null and not info.get("rift", false):
			last_by.gain_ult(minf(dmg, hp) * 0.09)
		impact(info)
		_held(Grit.of(info))
		if info.has("ail"):
			world.ails.afflict(self, info.ail, info.dir, info.get("src"))
		return
	apply_hit(dmg, info)

## 算出這一擊實際多少傷害：回傳 [傷害, 說明文字, 顏色代號]
func measure(info: Dictionary) -> Array:
	if info.dmg <= 0.0:      # 只上狀態、不傷人
		return [0, "", ""]
	var d: Vector2 = info.dir
	var w := weak(info, -1.0 if info.get("behind", false) else -d.dot(facing()))
	var mul: float = w[0]
	var txt: String = w[1]
	var col: String = w[2]
	if world.ails.has(self, "crack"):      # 破甲：頭骨擋不住，全身都比較痛
		mul = maxf(mul, 1.0) * 1.25
	if world.ails.has(self, "jail"):      # 隔著一層水打不痛
		mul = maxf(mul, 1.0) * (1.0 if world.ails.of[self].get("thin", false) or info.get("inside", false) else 0.5)
	elif stun_state() or state == "skid" or state == "flinch" and not firm:
		mul = maxf(mul, 1.0) * 1.5
		txt = "破綻"
		col = "y"
	if info.get("flat", false):      # 倍率早就算過了
		mul = 1.0
	if info.get("crit", false):
		txt = "會心"
		col = "y"
	if info.get("counter", false):
		txt = "反擊"
		col = "y"
	return [maxi(1, roundi(info.dmg * mul * (1.0 if world.sandbox.get("even", false) else randf_range(0.92, 1.08)))), txt, col]

## 連斬中途的一刀：扣血但不會倒下，身體往刀的方向抖一下。side 是左右交替的 1、-1
func nick(dmg: int, d: Vector2, side: float) -> void:
	hp = maxf(1.0, hp - dmg)
	jerk(side)
	push += d * 0.6 * (0.25 if boss else 1.0)

func jerk(side: float) -> void:
	var k := 0.45 if boss else 1.0
	q.kick(1, Vector3(0, side * 2.2, side * 3.4) * k)
	q.kick(3, Vector3(-2.0, side * 6.0, 0) * k)

## 真正扣血與反應（單人、房主）
func apply_hit(dmg: int, info: Dictionary) -> void:
	var by = info.get("src")
	var was := state
	var t0 := t
	if info.get("spare", false):      # 還抓在手上、後面還要再摔：留一口氣，最後一摔才會倒
		dmg = mini(dmg, ceili(hp) - 1)
	if by != null and not info.get("rift", false):
		by.gain_ult(minf(dmg, hp) * 0.09 + (6.0 if dmg >= hp else 0.0))
	hp -= dmg
	impact(info)
	_held(Grit.of(info))
	if hp > 0.0 and randf() < 0.6 and not _hushed(info):      # 倒下有自己的叫聲，不要兩聲疊在一起
		cry()
	if hp <= 0.0:
		hp = 0.0
		die(info)
		world.on_enemy_killed(self, info.get("src"))
	elif info.get("stun", 0.0) > 0.0 and not boss and not floors(info):
		set_state("stun")
		world.say(at() + Vector3(0, height + 0.5, 0), "暈眩", "y")
	else:
		on_hurt(Grit.of(info), info)
	if alive() and info.has("ail"):
		world.ails.afflict(self, info.ail, info.dir, by, was)
	if was == "stun" and state == "stun":      # 本來就暈得比較久，不會被短的蓋掉
		t = minf(t, t0)

## 燃燒、流血慢慢扣血：不會打斷動作
func drain(dmg: int, by, col: String) -> void:
	if not alive():
		return
	world.say(at() + Vector3(randf_range(-0.3, 0.3), height + 0.1, 0), str(dmg), col)
	hp -= dmg
	flash = maxf(flash, 0.35)
	if hp <= 0.0:
		hp = 0.0
		die({"dir": Vector2.ZERO, "src": by})
		world.on_enemy_killed(self, by)

## 其他玩家格擋的結果
func react(what: String) -> void:
	if what == "parry":
		stagger()
	elif what == "reel":
		reel()

## 這一刻有沒有殺傷力：回傳 strike() 的參數 [傷害, 距離, 夾角餘弦, 打斷幾級, 可跳過的高度, 是不是整片]，沒有就回空陣列。房主與其他玩家都用這個判斷
func blow() -> Array:
	return []

## 對自己畫面上的玩家判定。回傳 miss、hit、block、parry
func try_blow() -> String:
	if hit_done:
		return "miss"
	var b := blow()
	if b.is_empty():
		return "miss"
	var k := strike(b[0], b[1], b[2], b[3], b[4], b[5])
	if k != "miss":
		hit_done = true
	return k

## 連線端換狀態時補上音效
func on_ghost_state() -> void:
	pass

## 被打彎：上半身往 w 歪 lean 弧度、整隻壓扁 crush
func sag(w: Vector3, lean: float, crush: float) -> void:
	var r := rig_mesh()
	var l := w.rotated(Vector3.UP, -yaw)
	r.basis = Basis(Vector3.UP.cross(l).normalized(), lean) * Basis.from_scale(Vector3(1.0 + crush * 0.5, 1.0 - crush, 1.0 + crush * 0.5)) if absf(lean) + crush > 0.001 else Basis.IDENTITY

## 把閃白畫上去
func lit() -> void:
	for m in q.all_mats():
		m.set_shader_parameter("hit", flash)

## 命中的視覺與聲音回饋
func impact(info: Dictionary) -> void:
	var d: Vector2 = info.dir
	var heavy: bool = info.get("heavy", false)
	if info.get("soft", false):      # 連續的小傷害（旋風、火牆）：不頓格也不搖畫面
		flash = maxf(flash, 0.6)
		world.fx.sparks(at() + Vector3(0, height * 0.6, 0), 2)
		push += d * 0.6 * (0.25 if boss else 1.0)
		return
	var c := at() + Vector3(-d.x * radius * 0.8, height * 0.6, -d.y * radius * 0.8)
	if Feel.on:
		world.feel.land(self, info, c)
		if heavy and info.get("src") == world.players[0]:
			world.player_event.emit(world.players[0], "heavy")
		_jolt(d, 2.6 if heavy else 1.7)
		return
	flash = 1.0
	if not info.get("remote", false):      # 連線時別人打中的：看得到火花與血，自己的畫面不頓也不晃
		world.hitstop(info.get("stop", 0.12 if heavy else 0.06))
		world.add_shake(0.35 if heavy else 0.16)
	if heavy and info.get("src") == world.players[0]:
		world.player_event.emit(world.players[0], "heavy")
	if not _hushed(info):
		var s := Tones.hit(info)
		Sfx.at(s[0], at(), 1.0, s[1])
	if info.has("gash"):      # 被大範圍斬擊掃過，畫切口就好，星芒會蓋住出招的人
		world.fxs.gash(at() + Vector3(0, height * 0.55, 0), info.gash, radius + 0.75, ArtFx.EL[info.el][0] if ArtFx.EL.has(info.get("el", "")) else Color.WHITE)
	else:
		world.fx.impact(c, heavy, not info.get("ranged", false) and not info.get("blunt", false), info.get("rift", false), info.get("el", ""))
	if not info.get("blunt", false):
		world.fx.blood(c, 12 if heavy else 7, d)
	if randf() < (0.8 if heavy else 0.35):
		world.fx.shards(c + Vector3(0, 0.3, 0), 5 if heavy else 3, crystal)
	push += d * (5.0 if heavy else 2.0) * (0.25 if boss else 1.0)
	_jolt(d, 1.6 if heavy else 0.9)

## 身體被打得往旁邊甩
func _jolt(d: Vector2, k: float) -> void:
	var l := Vector2(d.x * cos(yaw) - d.y * sin(yaw), d.x * sin(yaw) + d.y * cos(yaw))
	k *= 0.4 if boss else 1.0
	q.kick(1, Vector3(l.y * 3.0, -l.x * 2.5, -l.x * 4.0) * k)
	q.kick(3, Vector3(-3.0, -l.x * 7.0, 0) * k)

## 次元斬收尾只響碎開那一聲，命中、哀號與倒下都不再疊上去。其他核心技能的 rift 也是 true，所以要看是不是正在收尾
func _hushed(info: Dictionary) -> bool:
	return info.get("rift", false) and world.rift.quiet > 0.0

func die(info: Dictionary) -> void:
	set_state("dead")
	push += info.get("dir", Vector2.ZERO) * 4.0
	world.fx.dust(pos.x, pos.y, 8, 0.5)
	world.fx.shards(at() + Vector3(0, height * 0.7, 0), 14, crystal)
	if not _hushed(info):
		Sfx.at(FALL[kind][0], at())
		_fall = FALL[kind].slice(1)

## 頭要轉多少才看著目標
func _aim(lim: float) -> float:
	if target == null:
		return 0.0
	var dv: Vector2 = target.pos - pos
	return clampf(angle_difference(yaw, atan2(dv.x, dv.y)), -lim, lim)

## 側倒：身體翻 85 度，四腳離地伸直抽動一下
func dead_pose(k: float = 1.0) -> void:
	var u := smoothstep(0.0, 0.45, t)
	q.stiff = 13.0
	q.damp = 0.8
	q.cr = Vector3(0, 0, 1.45 * u)
	q.rr = Vector3(0.1, 0.15, 0)
	q.hr = Vector3(0.25, 0.2, 0.1)
	q.jw = 0.4
	q.cp = Vector3(0.10 * u, (-0.42 * u + 0.12 * sin(PI * clampf(t / 0.45, 0, 1))) * k, 0)
	var tw := 0.05 * sin(t * 24.0) * exp(-t * 2.5)
	for i in 4:
		var g: Leg = q.legs[i]
		var hi: bool = g.base.x < 0.0
		q.free[i] = Vector3(-0.62 * k * u + g.base.x * (1.0 - u), (0.42 if hi else 0.14) * k * u + tw, g.base.y * (1.0 + 0.15 * u) + tw)
