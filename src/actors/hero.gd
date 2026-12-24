class_name Hero
extends PlayerActor
## 真人玩家的角色：在 PlayerActor 的普攻、格擋、翻滾之外，多了招式、核心技能、副手與被動。
## 招式照 Arts 的資料一個動作一個動作做：揮砍借用 atk 狀態（刀光、前衝、判定都一樣），其他用 art 狀態，姿勢在 ArtPoses。
## 每個動作裡的事件（放特效、位移、抓人…）在 ArtEvents；放出去的東西由 ArtFx 推進，打到人時回來呼叫 hurt()。

const MAGIC := ["wave", "fire", "water", "wind", "earth", "moon", "ice", "chant", "qi"]      ## 有這些標籤就算法術，看精神
const OFF := {      # 副手鍵的動作：做完就回到主武器，不能強化
	"shield": {"seq": [{"anim": "bash", "dur": 0.5, "a0": 0.12, "a1": 0.26, "dmg": 18, "blunt": true, "stun": 1.7, "reach": 2.0, "arc": 1.2, "lunge": 6.0}]},
	"sword": {"seq": [{"anim": "l1", "left": true, "dur": 0.42, "a0": 0.12, "a1": 0.24, "dmg": 42, "reach": 2.0, "arc": 1.2, "lunge": 4.5}]},
	"dagger": {"tag": ["light", "off", "throw"], "seq": [{"pose": "throw", "left": true, "dur": 0.34, "cancel": 0.24, "ev": [[0.12, "fire", {"proj": "dagger", "dmg": 30, "speed": 30.0, "skull": 0.8}]]}]},
}
const BUTT := {      # 沒有副手時的動作
	"dao": {"anim": "butt", "dur": 0.42, "a0": 0.12, "a1": 0.24, "dmg": 16, "blunt": true, "stun": 0.9, "reach": 1.7, "arc": 1.0, "lunge": 5.0},
	"spear": {"anim": "sweep", "flip": true, "dur": 0.5, "a0": 0.16, "a1": 0.3, "dmg": 18, "blunt": true, "knock": 6.0, "reach": 2.2, "arc": 1.7, "lunge": 1.0},
	"dagger": {"anim": "elbow", "dur": 0.36, "a0": 0.1, "a1": 0.2, "dmg": 16, "blunt": true, "stun": 0.8, "reach": 1.5, "arc": 0.9, "lunge": 6.0},
	"bow": {"anim": "fkick", "dur": 0.46, "a0": 0.13, "a1": 0.26, "dmg": 16, "blunt": true, "knock": 8.0, "reach": 1.8, "arc": 0.9, "lunge": 2.0},
	"fist": {"anim": "fkick", "dur": 0.42, "a0": 0.12, "a1": 0.24, "dmg": 24, "blunt": true, "knock": 8.0, "reach": 1.9, "arc": 0.9, "lunge": 3.0},
	"staff": {"anim": "stab", "flip": true, "dur": 0.44, "a0": 0.13, "a1": 0.25, "dmg": 16, "blunt": true, "knock": 6.0, "reach": 2.0, "arc": 0.7, "lunge": 3.0},
}
const RUSH := {"name": "衝刺斬", "anim": "dash", "dur": 0.74, "a0": 0.14, "a1": 0.30, "dmg": 62, "reach": 3.0, "arc": 1.6, "lunge": 11.0, "st": 14, "heavy": true, "knock": 7.0}
const RISING := {"name": "起身斬", "anim": "l3", "dur": 0.80, "a0": 0.20, "a1": 0.44, "dmg": 54, "reach": 3.1, "arc": 3.2, "lunge": 0.0, "st": 14, "heavy": true, "knock": 8.0}
static var _brawl := Weapons.DEFS.staff.merged({"light": Weapons.STAFF_ARTS}, true)

var cds := {}                    ## 招式 -> [剩幾秒, 總共幾秒]
var buffs := {}                  ## 增益 -> 剩幾秒
var sneak := false               ## 連線中的別人：他自己說正藏著
var art := ""                    ## 正在用的招式，空的是沒有
var lv := 1
var tier := 1                    ## 招式強化到第幾段
var adv := 0                     ## 這一招的「進階」幾級；二選一是 1 或 2（選了前面還是後面那個）
var seq: Array = []
var cur := {}                    ## 正在做的那一個動作
var ctx := {}                    ## 出招那一刻的倍率：{pw 倍率, tags, core, id, soak}
var want := ""                   ## 剛按下、等著出的招式
var want_t := 0.0
var held = null                  ## 抓在手上的敵人
var grip = null                  ## 正被我抓投的敵人（頭目抓不動，但一樣吃傷害）
var gloom := 0.0                 ## 四周要壓多暗
var since_fire := 9.0            ## 這個動作射出去幾秒了（後座力姿勢用）
var serial := 0                  ## 做到第幾個動作，連線同步用
var rage := 0                    ## 連續打中幾下
var _rage_t := 0.0
var _calm := 0.0                 ## 站著不動幾秒了
var _sharp := 0.0                ## 看破之後的加成還剩幾秒
var _i := 0
var _rep := 0
var _loop := 0
var _back := 0                   ## again：已經做完幾輪
var _done: Array = []
var _tk := [0.0, 0.0]
var _dash := {}
var _leap := Vector2.ZERO        ## 跳躍時的水平速度
var _leap_t := 0.0
var _high := 0.0                ## 從多高開始往下劈
var _mark := Vector3.ZERO
var _seen: Array = []
var _half := false
var _flip := false
var _wave_at := -1.0             ## 附刃：這一刀揮到幾秒時放出劍氣
var _wave_el := ""               ## 那道劍氣的屬性
var _wave_big := false           ## 那道劍氣是不是連段的最後一下
var edge := {}                   ## 附刃強化到哪裡：each 每一刀都放、big 最後一刀放大月牙
var _run := 0.0                  ## 連續跑了幾秒，衝刺斬用
var _rolls := 0                  ## 連翻：這一串翻了幾次
var _second := false             ## 正要翻的是第二次，只耗一半
var moons: Array = []            ## 月輪極意：繞在身邊的月刃，各剩幾秒
var moon_cut := 0.0              ## 繞身月刃再幾秒割下一次
var far_apex := 0                ## 別人的角色學了哪個極意（見 apex）
var _moon_t := 0.0               ## 月輪極意：隔一下才會再多一輪
var _cast_at := -1.0             ## 法杖：這一下在幾秒時射出魔力彈
var _spark := 0.0
var _said := 0                   ## 咒文唸到第幾句
var _tip: Array = []             ## 踢技與拳技的刀光用

# ---------- 查詢 ----------
func perk(key: String, tag: String = "") -> float:
	return profile.growth.sum(key, tag) if not remote else 0.0

## 招式標籤的加成全部加起來
func perks(key: String, tags: Array) -> float:
	return profile.growth.sums(key, tags) if not remote else 0.0

func wdef() -> Dictionary:
	return _brawl if weapon_id() == "staff" and perk("brawl") > 0.0 else super()

func cine() -> Array:
	return cur.get("cam", [])

func hidden() -> bool:
	return sneak if remote else buffs.has("hide")

func busy() -> bool:
	return super() or state == "art"

func style() -> String:
	return "half" if armed and _half else super()

func run_speed() -> float:
	return super() * (1.0 + _buff("spd") / 100.0)

func draw_rate() -> float:
	return super() * (1.0 + _buff("draw") / 100.0)

## 目前增益的某一項加總
func _buff(k: String) -> float:
	var v := 0.0
	for b in buffs:
		v += Arts.BUFF[b].get(k, 0.0)
	return v

func gain_ult(v: float) -> void:
	super(v * (1.0 + perk("core") / 100.0))

func core_cost() -> float:
	return 85.0 if Arts.tier(profile.growth.level(core_id())) >= 2 and not def_of(core_id()).has("t2") else 100.0

func iai_mul() -> float:
	var lv: int = profile.growth.level("rift")
	return profile.melee_mul() * (Arts.power(lv) * 4.6 if lv > 0 else 1.0) * _grip()      # 三轉學會的是完整版；隱藏人物一開始就會的維持原來的威力

## 沒拿副手＝兩手握同一把
func _grip() -> float:
	return 1.1 if off_id() == "" and not Weapons.DEFS[weapon_id()].get("two_hand", false) else 1.0

## 屬性倍率：法術看精神，箭與投擲看技巧，其他看力量
func _attr(tags: Array) -> float:
	if weapon_id() == "staff" or tags.any(func(k): return k in MAGIC):
		return profile.magic_mul()
	return profile.ranged_mul() if weapon_id() == "bow" or tags.has("throw") or tags.has("trap") else profile.melee_mul()

func _place_weapons() -> void:
	super()
	if _flip and armed and weapon_id() != "fist":      # 倒過來握：尾端朝前
		_wnode(weapon_id()).transform = Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, 0, 0.62 if weapon_id() == "spear" else 0.0))
	if _half and off_id() in ["sword", "dagger"]:      # 兩手都握在劍上，副手先收著
		_move_to(_lnode(off_id())[0], _lnode(off_id())[1])

func refresh_equipment() -> void:
	super()
	if art != "" and not Arts.has_art(weapon_id(), art) and not art.begins_with("off:"):      # 換了武器，招式就停
		set_state("idle")
	for id in cds.keys():
		if not id.begins_with("off:") and not Arts.has_art(weapon_id(), id):
			cds.erase(id)

func respawn(p: Vector2, face: float = 0.0) -> void:
	super(p, face)
	cds.clear()
	buffs.clear()
	moons.clear()
	edge = {}
	rage = 0

# ---------- 出招 ----------
func press(id: String) -> void:
	if id != "":
		want = id
		want_t = 0.35

func press_slot(i: int) -> void:
	var id: String = profile.growth.slots()[i]
	if id == "":
		_say("這格還沒放招式", "d")
	press(id)

func press_off() -> void:
	press("off:" + off_id())

func def_of(id: String) -> Dictionary:
	if not id.begins_with("off:"):
		return Arts.art(weapon_id(), id)
	var o := id.substr(4)
	return OFF[o] if o != "" and not (o == "dagger" and weapon_id() == "dagger") else {"seq": [BUTT.get(weapon_id(), BUTT.dao)]}

func is_core(id: String) -> bool:
	return Arts.node(weapon_id(), id).get("kind", "") == "c"

## 現在為什麼不能用這一招，空的是可以用
func blocked(id: String) -> String:
	var a := def_of(id)
	if cds.has(id) and not (a.has("read") and buffs.has("read")):
		return "冷卻中"
	var no := profile.growth.clash(id)
	if no != "":
		return no
	if a.get("need", "") == "arrow" and ammo() <= 0:
		return "沒有箭"
	if is_core(id) and ult < core_cost():
		return "核心還沒集滿"
	if mp < a.get("mp", 0) * _thrift(a):
		return "魔力不足"
	if st <= 0.0 and a.get("st", 0) > 0:
		return "耐力不足"
	return ""

func _thrift(a: Dictionary) -> float:
	return maxf(0.3, 1.0 - perks("mpc", a.get("tag", [])) / 100.0)

func start(id: String) -> bool:
	want = ""
	var a := def_of(id)
	if a.is_empty():
		return false
	var why := blocked(id)
	if why != "":
		_say(why, "d")
		Sfx.play("tick", 0.6)
		return false
	_clean()
	var off := id.begins_with("off:")
	var tags: Array = a.get("tag", ["light", "off"])
	lv = 1 if off else maxi(1, profile.growth.level(id))
	tier = 1 if off else Arts.tier(lv)
	adv = 0 if off else profile.growth.extra(id)
	st = maxf(0.0, st - a.get("st", 0) * maxf(0.3, 1.0 - perks("st", tags) / 100.0))
	st_t = 0.75
	mp -= a.get("mp", 0) * _thrift(a)
	var plus := perks("dmg", tags) + (0.0 if a.has("split") else 5.0 * adv)
	var pw := Arts.power(lv) * _attr(tags) * _grip()
	if buffs.has("read"):      # 反擊斬、盾擊自己的倍率之外，看破反擊照樣加
		pw *= a.get("read", 1.0)
		plus += perk("read")
		buffs.erase("read")
	var flow: bool = tags.has("iai") and buffs.has("flow")
	if flow:
		plus += perk("flow")
	ctx = {"pw": pw * (1.0 + plus / 100.0), "tags": tags, "core": is_core(id), "id": id, "soak": 0.0, "crit": perks("crit", tags), "hid": hidden()}
	if not a.get("quiet", false):
		buffs.erase("hide")
	if ctx.core:
		ult = maxf(0.0, ult - core_cost())
		mp = minf(100.0, mp + perk("coremp"))
	else:
		var o := off_id()
		var cd: float = Arts.OFFS["" if o == weapon_id() else o].cd if off else a.cd * (0.85 if tier >= 2 and not a.has("t2") else 1.0) * maxf(0.4, 1.0 - perks("cd", tags) / 100.0)
		cds[id] = [cd, cd]
	if a.get("need", "") == "arrow":
		profile.add("arrow", -1)
	art = id
	seq = a.seq.filter(_uses)
	_i = 0
	_rep = 0
	_loop = 0
	_back = 0
	_seen.clear()
	if flow:
		buffs.erase("flow")
		if seq[0].get("pose", "") == "stance" and not seq[0].has("guard"):      # 免蓄勢
			_i = 1
	if not off:
		world.used(id)
	_enter()
	return true

## 這個動作要不要做
func _uses(d: Dictionary) -> bool:
	return _met(d.get("only", 0))

## 條件：數字是要強化到第幾段，"x" 學了進階、"a"、"b" 二選一選了哪個，前面加減號是反過來；陣列是全部都要
func _met(o) -> bool:
	if o is int:
		return tier >= o
	if o is Array:
		return o.all(_met)
	match o:
		"x": return adv > 0
		"-x": return adv == 0
		"a": return adv == 1
		"b": return adv == 2
		"-a": return adv != 1
		"-b": return adv != 2
	return false

## 強化（x2～x4）、進階（xx）與二選一（xa、xb）的欄位一層一層蓋上去
func res(d: Dictionary) -> Dictionary:
	var o := _grown(d)
	var k: String = "xx" if adv > 0 and d.has("xx") else ["", "xa", "xb"][adv if adv < 3 else 0]
	return o.merged(_grown(d[k]), true) if d.has(k) else o

func _grown(d: Dictionary) -> Dictionary:
	var o := d
	for i in range(2, tier + 1):
		var k: String = ["x2", "x3", "x4"][i - 2]
		if d.has(k):
			o = o.merged(d[k], true)
	return o

## 重複幾次：兩個數字是 [平常, 第 10 級]，四個數字是每一段各幾次
func _times(l: Array) -> int:
	return l[tier - 1] if l.size() == 4 else l[1 if tier >= 3 else 0]

## 第 n 個動作還在做嗎。被打斷的時候編號不會變，跟著動作走的特效要用這個問，不能只比編號
func doing(n: int) -> bool:
	return serial == n and art != ""

func _enter() -> void:
	serial += 1
	cur = res(seq[_i]).duplicate()
	_done.clear()
	_tk = [0.0, 0.0]
	_said = 0
	since_fire = 9.0
	_high = 0.0
	if not cur.has("dive"):      # 空中重劈接在起跳後面，往前的力道還在
		_leap_t = 0.0
	var h: bool = cur.get("half", false)
	var f: bool = cur.get("flip", false)
	if h != _half or f != _flip:
		_half = h
		_flip = f
		_place_weapons()
	if not remote:
		_aim(cur.get("aim", ""))
	if cur.has("chant"):
		cur.dur = cur.dur / (1.0 + perk("cast") / 100.0)
		world.fxs.circle(self, cur.get("r", 1.1), cur.get("el", "moon"), cur.dur)
		snd("eye", 0.8, -6.0)
	if cur.has("anim"):
		atk = {"st": 0, "lunge": 0.0, "arc": 1.0, "reach": 2.0, "dmg": 0, "auto": true}.merged(cur, true)
		combo_n += 1
		stomp = false
		_quaked = false
		arm(true, true)
		set_state("atk")
		snd("swing", 0.7 if cur.get("heavy", false) else 1.05)
	else:
		if cur.pose == "noto":      # 收刀：先握在手上，喀的那一聲才歸鞘
			cur.click = 0.3
			for e in cur.ev:
				if e[1] == "sfx" and e[2][0] == "iai_click":
					cur.click = e[0]
			arm(false, true)
		else:
			arm(not cur.get("sheathed", false), true)
		set_state("art")
	_tint(cur.get("glow", _blade()))

## 刀光的顏色
func _tint(e: String) -> void:
	trail.tint = ArtFx.tone(ArtFx.EL[e][0]) if e != "" else Color.TRANSPARENT

## 武器上附著什麼屬性
func _blade() -> String:
	for b in buffs:
		if Arts.BUFF[b].has("blade"):
			return Arts.BUFF[b].blade
	return ""

func _next(to: int = -1) -> void:
	if to >= 0:
		_i = to
		_enter()
		return
	if cur.has("rep") and _rep + 1 < _times(cur.rep):
		_rep += 1
		_enter()
		return
	_rep = 0
	if cur.has("again"):      # 這一段和前面幾段一起重複
		_back += 1
		if _back < _times(cur.again.slice(0, -1)):
			_i = cur.again[-1]
			_enter()
			return
	if cur.has("miss_to"):
		if not cur.get("calm", false):
			_say("露出破綻", "d")
		_next(cur.miss_to)
		return
	_i += 1
	if cur.get("end", false) or _i >= seq.size():
		_loop += 1
		var a := def_of(art)
		if a.has("loop") and _loop < _times(a.loop):
			_i = 0
			_enter()
			return
		set_state("idle" if on_ground else "air")
		return
	_enter()

func _clean() -> void:
	art = ""
	cur = {}
	_dash = {}
	_leap_t = 0.0
	gloom = 0.0
	iai_d = 0.0
	grip = null
	if held != null:
		world.ails.release(held)
		held = null
	if _half or _flip:
		_half = false
		_flip = false
		_place_weapons()
	if _wn.has("dao"):
		_wn["dao"].position = Vector3.ZERO

func set_state(s: String) -> void:
	super(s)
	if art != "" and not s in ["art", "atk"]:
		_clean()

## 半徑 r 內最想打的敵人：近的、推桿方向的優先
func foe(r: float, skip: Array = []):
	var to := input.world_move().normalized() if input.move.length() > 0.25 else dir
	var best = null
	var bd := 1e9
	for e in world.enemies:
		if not e.alive() or absf(e.y - y) > 4.0:
			continue
		var v: Vector2 = e.pos - pos
		var d := v.length()
		if d - e.radius > r:
			continue
		var k := d * (1.35 - 0.45 * v.normalized().dot(to)) + (30.0 if skip.has(e) else 0.0)
		if k < bd:
			bd = k
			best = e
	return best

func _aim(how: String) -> void:
	if how == "keep":
		return
	if weapon_id() == "bow" and not cur.has("anim"):
		dir = _aim_dir()
		return
	var e = foe(14.0, _seen) if how == "next" else foe(13.0 if how == "foe" else 5.0)
	if e != null:
		if how == "next":
			_seen.append(e)
		if e.pos.distance_to(pos) > 0.05:
			dir = (e.pos - pos).normalized()
	elif input.move.length() > 0.25:
		dir = input.world_move().normalized()

## 到時間的事件做掉。回傳 false 表示中途換成別的動作了
func _tick_events(now: float, dt: float) -> bool:
	var me := cur
	var l: Array = cur.get("ev", [])
	for i in l.size():
		var e: Array = l[i]
		if now >= e[0] and not i in _done:
			_done.append(i)
			if e.size() < 4 or _met(e[3]):
				ArtEvents.run(self, e[1], e[2] if e.size() > 2 else {})
			if me != cur or art == "":
				return false
	for k in 2:
		var key: String = ["tick", "tick2"][k]
		if cur.has(key):
			_tk[k] -= dt
			if _tk[k] <= 0.0:
				_tk[k] += cur[key][0]
				ArtEvents.run(self, cur[key][1], cur[key][2])
	if cur.has("chant"):
		var say: PackedStringArray = cur.chant.split("／")
		if _said < say.size() and now >= cur.dur * _said / say.size():
			world.say(ground() + Vector3(0, 2.25, 0), say[_said], "g")
			_said += 1
	return true

func _tick_art(dt: float) -> void:
	if cur.has("dive"):
		_dive(dt)
	var now := t + dt
	gloom = cur.get("gloom", 0.0)
	since_fire += dt
	yaw = lerp_angle(yaw, atan2(dir.x, dir.y), 1.0 - exp(-24.0 * dt))
	if cur.has("inv") and now >= cur.inv[0] and now <= cur.inv[1]:
		inv = maxf(inv, 0.06)
	if cur.get("draw", 0.0) > 0.0 or cur.get("kneel", false) or cur.get("track", false):
		if since_fire > 1.0:
			_aim(cur.get("aim", "foe"))
	if not _tick_events(now, dt):
		return
	if cur.has("onland") and state == "atk" and on_ground and t > atk.a0:
		_land_events()
	if held != null and not held.alive():      # 抓在手上時被別人打死
		held = null
	if cur.has("hold") and held != null:
		world.ails.hold(held, self, cur.hold[0], cur.hold[1])
	if cur.get("trail", false) and world.time - _ghost_t > 0.05 and vnow.length() > 5.0:
		_ghost_t = world.time
		world.fx.after_image(self, ArtFx.EL[cur.get("glow", "gold")][0])
	if cur.get("pose", "") == "noto":
		var c: float = cur.click
		iai_d = lerpf(0.30, 0.05, smoothstep(0.0, c - 0.04, now)) if now < c else 0.0
		_wn["dao"].position = Vector3(0, 0, -iai_d)
	if cur.has("walk") and input.move.length() > 0.15:
		var mv := input.world_move().normalized()
		_drive(mv * cur.walk * minf(1.0, input.move.length()), dt)
		if not cur.has("draw") and foe(6.0) == null:
			dir = mv
	if cur.has("shove"):      # 被對方的力道推著往後退，愈退愈慢
		_drive(-dir * cur.shove * exp(-5.0 * t), dt)
	if _leap_t > 0.0 and not on_ground:
		_leap_t -= dt
		_drive(_leap, dt)
	# 收招或提早結束
	var dur: float = cur.dur
	if cur.get("release", false) and now > 0.25 and want == art:
		want = ""
		_next()
		return
	if cur.has("chant") and input.roll > 0.0 and now > 0.1 and not cur.get("armor", false):      # 詠唱可以翻滾取消
		set_state("idle")
		return
	var a := def_of(art)
	var last: bool = not cur.has("miss_to") and (cur.get("end", false) or _i >= seq.size() - 1) and (not a.has("loop") or _loop + 1 >= _times(a.loop)) and (not cur.has("rep") or _rep + 1 >= _times(cur.rep))
	var can: float = cur.get("cancel", maxf(cur.a1 + 0.06, dur - 0.28) if cur.has("anim") else dur - 0.12)
	if last and now > can and on_ground and (want != "" or input.roll > 0.0 or input.jump > 0.0 or _buf_light > 0.0 or _buf_heavy > 0.0 or input.block and not cur.has("guard") or _ult_buf > 0.0):
		set_state("idle")
		if want != "":
			start(want)
		return
	if now >= dur and not (cur.get("anim", "") == "plunge" and not on_ground):
		_next()

## 空中的重劈：在最高點把劍甩到背後（a0 之前），再連人帶劍掉下來。劍揮到哪裡看離地多高，所以人落地的那一瞬間劍剛好砸進土裡
func _dive(dt: float) -> void:
	if on_ground:
		return
	if t + dt < atk.a0:
		vy = maxf(vy, -cur.get("sink", 1.0))
		return
	var h := y - Forest.height(pos.x, pos.y)
	if _high <= 0.0:
		_high = maxf(h, 0.3)
		vy = minf(vy, -cur.dive)
	vy -= 45.0 * dt
	t = lerpf(atk.a0, atk.a1 - 0.01, clampf(1.0 - h / _high, 0.0, 1.0)) - dt

## 原本的步伐每格會煞車，先把煞車的量補回來
func _drive(v: Vector2, dt: float) -> void:
	vcur = v + v.normalized() * 34.0 * dt

func step(dt: float) -> void:
	if remote:
		_fade_buffs(dt)
		if not sneak:
			buffs.erase("hide")
		super(dt)
		_aura(dt)
		return
	_count_down(dt)
	if input.art >= 0:
		press_slot(input.art)
		input.art = -1
	if input.swap > 0.0:
		input.swap = 0.0
		press_off()
	if world.nearest_enemy(pos, 14.0) != null:      # 附近有對手就不要自動收刀
		_peace = 0.0
	if world.sandbox.core:
		ult = 100.0
	_basics(dt)
	if art != "":
		_tick_art(dt)
	elif want != "" and state in ["idle", "run", "block", "ready", "draw", "shot"] and on_ground:
		start(want)
	elif state == "atk" and t > atk.a1 + 0.02 and on_ground:      # 普攻打到之後就能接招
		if want != "":
			start(want)
		elif _ult_buf > 0.0:
			_ult_buf = 0.0
			use_core()
	super(dt)
	if state == "atk" and art == "":
		if _wave_at >= 0.0 and t >= _wave_at:
			_wave_at = -1.0
			var big: bool = _wave_big and edge.get("big", false)
			var c := ctx
			if _wave_el == "moon":      # 附刃放出去的也是劍氣、也是月屬性，兩種被動都吃得到
				ctx = moonlight(["wave", "moon"])
				ctx.hid = c.hid
			ArtEvents.run(self, "wave", {"edge": true, "dmg": 62.0 if big else 26.0, "size": 3.2 if big else 1.3, "v": 15.0, "life": 0.6 if big else 0.5, "roll": randf_range(-0.2, 0.2) if big else randf_range(-0.5, 0.5), "heavy": big, "el": _wave_el, "burn": 2.0 if _wave_el == "fire" else 0.0})
			ctx = c
		if _cast_at >= 0.0 and t >= _cast_at:
			_cast_at = -1.0
			ArtEvents.run(self, "fire", atk.cast)
	else:
		_wave_at = -1.0
		_cast_at = -1.0
	_aura(dt)

func _count_down(dt: float) -> void:
	for k in cds.keys():
		cds[k][0] -= dt
		if cds[k][0] <= 0.0 or world.sandbox.nocd:
			cds.erase(k)
	_moon_t -= dt
	for i in range(moons.size() - 1, -1, -1):
		moons[i] -= dt
		if moons[i] <= 0.0:
			moons.remove_at(i)
	_fade_buffs(dt)
	want_t -= dt
	if want_t <= 0.0:
		want = ""
	_rage_t -= dt
	if _rage_t <= 0.0:
		rage = 0
	_sharp -= dt
	_calm = _calm + dt if vnow.length() < 0.4 else 0.0
	if world.sandbox.nocd:
		mp = 100.0

func _fade_buffs(dt: float) -> void:
	for k in buffs.keys():
		buffs[k] -= dt
		if buffs[k] <= 0.0:
			buffs.erase(k)

## 通用頁的「動作」：連翻、受身、起身斬。衝刺斬在 _melee
func _basics(dt: float) -> void:
	_run = minf(0.6, _run + dt) if state == "run" and vnow.length() > 3.4 else maxf(0.0, _run - 1.5 * dt)      # 停下來 0.2 秒內還算在跑
	if state in ["down", "hurt"]:
		t += dt * perk("rise") / 100.0
	if st <= 0.0:
		return
	var way := input.world_move().normalized() if input.move.length() > 0.25 else Vector2.ZERO
	if state == "roll" and _rolls == 1 and t > 0.28 and input.roll > 0.0 and perk("chain") > 0.0:
		_second = true
		_roll(way)
		_second = false
	elif state == "down" and t < 0.45 and input.roll > 0.0 and perk("tech") > 0.0:
		_say("受身", "y")
		var safe := inv
		_roll(way if way != Vector2.ZERO else vel.normalized())
		inv = maxf(inv, safe)      # 倒地本來就有的無敵時間留著
		vel = Vector2.ZERO
	elif state == "down" and t > 0.30 and (_buf_light > 0.0 or _buf_heavy > 0.0) and perk("rising") > 0.0:
		_say("起身斬", "y")
		_melee(RISING)
		inv = maxf(inv, 0.6)

func _roll(mvn: Vector2) -> void:
	_rolls = 2 if _second else 1
	super(mvn)

func roll_cost() -> float:
	return super() * (0.5 if _second else 1.0)

func mp_rate() -> float:
	return 1.8 * (1.0 + 0.03 * profile.attrs.spi + perk("mp") / 100.0)

func buff(k: String, secs: float) -> void:
	buffs[k] = secs * (1.0 + perk("buff_t") / 100.0)

## 手上武器的位置：原點是握把，+z 是刃尖的方向
func blade() -> Transform3D:
	return body.root.transform * body.T * body.grip[0].transform

## 身上與武器上的光點
func _aura(dt: float) -> void:
	_spark -= dt
	if _spark > 0.0 or not alive():
		return
	_spark = 0.05
	var b := _blade()
	if b != "" and armed:
		var x := blade()
		world.fx.add(x * Vector3(0, 0, randf_range(0.25, BLADE_LEN.get(weapon_id(), 0.5))), Vector3(randf_range(-0.3, 0.3), randf_range(0.2, 0.9), randf_range(-0.3, 0.3)), randf_range(0.03, 0.07), randf_range(0.25, 0.5), ArtFx.EL[b][0].lightened(randf() * 0.6), 0.0, 1.0)
	for k in buffs:
		if Arts.BUFF[k].has("el"):
			var a := randf() * TAU
			world.fx.add(ground() + Vector3(cos(a) * 0.5, randf_range(0.1, 1.4), sin(a) * 0.5), Vector3(0, 1.0, 0), 0.06, 0.4, ArtFx.EL[Arts.BUFF[k].el][0].lightened(randf() * 0.4), 0.0, 0.5)

## 目前的核心技能。了白天生就會次元斬，還沒選別的核心時拿刀就能用
func core_id() -> String:
	var c: String = profile.growth.core()
	return "rift" if c == "" and who == "ryohaku" and weapon_id() == "dao" and off_id() != "shield" else c

## 次元斬放開的那一刻：和其他招式一樣算被動、看穿、借勢
func _step_iai() -> void:
	var was := iai_p
	super()
	if state != "iai" or was != 0 or iai_p != 1:
		return
	var tags: Array = def_of("rift").tag
	var plus := perks("dmg", tags)
	for k in ["read", "flow"]:
		if buffs.has(k):
			plus += perk(k)
			buffs.erase(k)
	ctx = {"pw": iai_mul() * (1.0 + plus / 100.0), "tags": tags, "core": true, "id": "rift", "soak": 0.0, "crit": perks("crit", tags), "hid": hidden()}
	buffs.erase("hide")

func iai_info(e) -> Dictionary:
	return _reckon(e, {"dmg": lerpf(95.0, 180.0, iai_c), "heavy": true, "back": 1.0, "stun": 2.2}, (e.pos - pos).normalized(), ctx)

func use_core() -> void:
	var c := core_id()
	if c == "":
		_say("選了職業才有核心技能" if profile.growth.job() < 0 else "還沒學會核心技能", "d")
	elif c != "rift":
		start(c)
	elif blocked(c) != "":
		_say(blocked(c), "d")
	else:
		world.used("rift")
		begin_iai()
		if buffs.has("flow"):      # 借勢：免蓄勢，放開就是滿的
			t = IAI_CHARGE

# ---------- 普攻 ----------
func _basic(a: Dictionary) -> void:
	var tags: Array = ["heavy"] if a.get("heavy", false) else ["light"]
	var plus := perks("dmg", tags)
	if buffs.has("read"):
		plus += perk("read")
		buffs.erase("read")
	ctx = {"pw": _attr(tags) * _grip() * (1.0 + plus / 100.0), "tags": tags, "core": false, "id": "", "soak": 0.0, "crit": perks("crit", tags), "hid": hidden()}
	buffs.erase("hide")

func _melee(a: Dictionary, charged: bool = false) -> bool:
	if _run > 0.35 and not a.get("heavy", false) and on_ground and perk("rush") > 0.0:
		a = RUSH
	if not super(a, charged):
		return false
	_run = 0.0
	_basic(a)
	var last: bool = combo_i % combo_len(wdef()) == 0 or a.get("heavy", false)
	var b := _blade()
	_tint(b)
	_wave_at = a.a0 + 0.04 if b != "" and (last or perk("edge") > 0.0 or edge.get("each", false)) else -1.0
	_wave_big = last
	_wave_el = b      # 揮到一半附刃到期也照樣飛出去
	_cast_at = a.a0 if a.has("cast") else -1.0
	return true

func _auto(a: Dictionary, enemy) -> void:
	super(a, enemy)
	_basic(a)
	_tint(_blade())

func _loose(w: Dictionary, from: Vector3, v: Vector3, _dmg: float, grav: float, power: float) -> void:
	_basic({"heavy": power >= 1.0})
	var h := {"dmg": lerpf(w.dmg[0], w.dmg[1], power), "skull": w.skull, "heavy": power >= 1.0 and buffs.has("hunt"), "pierce": 2 if buffs.has("hunt") else 0}
	if perk("affinity") > 0.0:      # 附魔弓手：每一箭換一種屬性
		var e: String = ["fire", "wind", "ice"][combo_n % 3]
		combo_n += 1
		h.merge({"el": e, "home": 2.5 if e == "wind" else 0.0, "burn": 2.0 if e == "fire" else 0.0, "slow": 1.5 if e == "ice" else 0.0})
		h.dmg *= 1.0 + perk("affinity") / 100.0
	world.fxs.shot(self, ctx, "arrow", from, v, h, grav)

# ---------- 位移 ----------
func _move(dt: float) -> void:
	if not _dash.is_empty():
		_step_dash(dt)
		return
	if cur.has("hover"):
		on_ground = false
		vy = 0.0
		y = lerpf(y, Forest.height(pos.x, pos.y) + cur.hover, 1.0 - exp(-5.0 * dt))
		vnow = Vector2.ZERO
		return
	if _leap_t > 0.0 and not on_ground and state == "atk" and cur.get("fly", false):      # 揮砍中的步伐由招式決定，起跳往前的力道要自己帶著
		vcur = _leap
	if cur.get("hang", false) and not on_ground:      # 在空中慢慢落下
		vy = maxf(vy, -1.4)
	if cur.get("through", false) and state in ["art", "atk"]:      # 穿過敵人，沿路碰到的都算
		var p0 := pos
		var was := state
		state = "roll"      # 翻滾的走法不會被敵人擋住
		super(dt)
		state = was
		if was == "atk" and t <= atk.a1:
			_along(p0, pos, 1.0, atk)
		return
	super(dt)

func _step_dash(dt: float) -> void:
	_dash.t += dt
	var u := clampf(_dash.t / _dash.T, 0.0, 1.0)
	var to: Vector2 = _dash.a.lerp(_dash.b, pow(u, _dash.get("ease", 1.0)))      # ease 大於 1 就是起步慢、愈衝愈快
	var p0 := pos
	var n := maxi(1, ceili(pos.distance_to(to) / 0.35))
	for i in n:
		var q: Vector2 = world.walk(pos, pos + (to - pos) / (n - i), y, radius)[0]
		if absf(Forest.height(q.x, q.y) - y) > 1.0:
			u = 1.0
			break
		pos = q
		y = Forest.height(pos.x, pos.y)
	vnow = (pos - p0) / maxf(dt, 0.004)
	if vnow.length() > 9.0:
		vnow = vnow.normalized() * 9.0
	if _dash.has("cut"):
		_along(p0, pos, 1.3, _dash.cut)
	if world.time - _ghost_t > 0.03 and not _dash.get("plain", false):
		_ghost_t = world.time
		world.fx.after_image(self, ArtFx.EL[_dash.el][0])
	if u >= 1.0:
		if _dash.has("face"):
			dir = _dash.face
		_dash = {}

## 從 a 走到 b 途中擦過的敵人
func _along(a: Vector2, b: Vector2, w: float, h: Dictionary) -> void:
	for e in world.enemies:
		if e.alive() and not _hitset.has(e) and absf(e.y - y) < 2.0 and Geometry2D.get_closest_point_to_segment(e.pos, a, b).distance_to(e.pos) < w + e.radius:
			_hitset.append(e)
			hurt(e, h, dir)

func _land(gy: float) -> void:
	super(gy)
	if art != "" and _high > 0.0 and state == "atk":
		t = atk.a1
	if art != "" and cur.has("onland") and state == "atk":
		_land_events()

func _land_events() -> void:
	var l: Array = cur.onland
	cur.erase("onland")
	for e in l:
		if e.size() < 3 or _met(e[2]):
			ArtEvents.run(self, e[0], e[1])

# ---------- 打到人 ----------
## h 是命中欄位，c 是出招那一刻的倍率（不給就是現在這一招的）
func hurt(e, h: Dictionary, d: Vector2, c: Dictionary = {}, ranged: bool = false, soft: bool = false) -> void:
	if remote or not e.alive():
		return
	if c.is_empty():
		c = ctx
	e.take_hit(_reckon(e, h, d, c, ranged, soft))
	rage = mini(10, rage + 1)
	_rage_t = 3.0
	if not ranged and _moon_t <= 0.0 and perk("moons") > 0.0 and not c.get("echo", false):      # 月輪極意：近身砍中就多一輪月刃繞著自己
		_moon_t = 0.5
		if moons.size() < int(perk("moons")):
			moons.append(8.0)
			snd("eye", 1.5, -8.0)
		else:
			moons[moons.find(moons.min())] = 8.0
	if buffs.has("shade") and not c.get("echo", false):      # 影子跟著補一下
		var c2 := c.duplicate()
		c2.echo = true
		world.fxs.strike(self, c2, e, {"dmg": h.get("dmg", 0.0) * 0.4, "el": "dark"}, 0.3, "clone")

## 算出打在 e 身上的這一擊：招式倍率、被動、增益、會心與附帶的異常狀態
func _reckon(e, h: Dictionary, d: Vector2, c: Dictionary, ranged: bool = false, soft: bool = false) -> Dictionary:
	var blunt: bool = h.get("blunt", false)
	var tags: Array = c.tags
	var dmg: float = (h.get("dmg", 0.0) + c.soak * h.get("soak", 0.0)) * c.pw
	var far: float = pos.distance_to(e.pos) - e.radius
	var add := _buff("dmg") + rage * perk("rage") + _on(e, d)
	if far > 8.0 - perk("farat"):
		add += perk("far")
	elif far < 1.8 + perk("nearat"):
		add += perk("near")
	if _calm > 0.4:
		add += perk("still")
	if _sharp > 0.0:
		add += perk("dodge")
	if c.hid:
		add += 50.0 + perk("vs", "hide")
	dmg *= 1.0 + add / 100.0
	if h.has("vs") and (e.stun_state() or world.ails.lifted(e)):
		dmg *= h.vs
	var crit: bool = dmg > 0.0 and randf() * 100.0 < c.crit
	if crit:
		dmg *= 1.5 + perks("critd", tags) / 100.0
	var skull: float = h.get("skull", 1.0 if blunt or c.core else 0.6)
	var info := {"dmg": dmg, "dir": d, "heavy": h.get("heavy", false), "src": self, "skull": skull + (1.0 - skull) * minf(1.0, perk("skull") / 100.0),
		"back": h.get("back", 2.0 if weapon_id() == "dagger" else 1.25), "stun": h.get("stun", 0.0) * (1.0 + perk("stun") / 100.0), "blunt": blunt, "counter": h.get("counter", false),
		"rift": c.core or h.get("cool", false), "ranged": ranged, "crit": crit, "soft": soft, "proj": h.get("proj", ""), "spare": h.get("spare", false), "lv": _force(h, c, soft), "el": h.get("el", h.get("glow", "steel" if weapon_id() == "dao" else ""))}
	for k in ["stop", "gash"]:
		if h.has(k):
			info[k] = h[k]
	var ail := {"stun": info.stun, "dot": 8.0 * c.pw}
	for k in ["slow", "root", "burn", "bleed", "crack", "mark", "knock", "lift", "slam"]:
		if h.get(k, 0.0) != 0.0:
			ail[k] = h[k]
	for k in ["bleed", "burn"]:
		if not ail.has(k) and randf() * 100.0 < perks(k, tags):
			ail[k] = 3.0
	if not ail.has("slow") and randf() * 100.0 < perk("chill"):
		ail.slow = 2.0
	if ail.size() > 2 or info.stun > 0.0:
		info.ail = ail
	return info

## 這一擊打斷幾級：核心三級，招式與重擊二級，普攻、箭與連續的小傷害一級
func _force(h: Dictionary, c: Dictionary, soft: bool) -> int:
	if c.core:
		return 3
	return h.get("lv", 2 if h.get("heavy", false) or c.get("id", "") != "" and not soft else 1)

## 對手現在的狀態讓傷害加多少 %。"slow|root" 是緩慢或定身，兩種都中也只加一次
func _on(e, d: Vector2) -> float:
	var v := 20.0 if world.ails.has(e, "mark") else 0.0
	for k in profile.growth.tags("vs"):
		for s in k.split("|"):
			if _seems(e, s, d):
				v += perk("vs", k)
				break
	return v

func _seems(e, k: String, d: Vector2) -> bool:
	match k:
		"stun": return e.stun_state()
		"boss": return e.boss
		"back": return d.dot(e.facing()) > 0.2
	return world.ails.has(e, k)

## 以 c 為中心，半徑 r 內全部打到。arc 是正面半角，不給就是整圈
func around(c: Vector2, h: Dictionary, skip = null, with: Dictionary = {}) -> int:
	var n := 0
	for e in world.enemies:
		if not e.alive() or e == skip or absf(e.y + e.hover * 0.5 - y) > h.get("top", 2.6) + 0.6:
			continue
		var v: Vector2 = e.pos - c
		if v.length() - e.radius > h.r:
			continue
		if h.has("arc") and v.length() > 0.7 and acos(clampf(v.normalized().dot(dir), -1.0, 1.0)) > h.arc:
			continue
		hurt(e, h, v.normalized() if v.length() > 0.05 else dir, with)
		n += 1
	return n

func _melee_hits(a: Dictionary, w: Dictionary) -> void:
	if art != "" and not cur.has("dmg"):      # 這個動作只有姿勢，傷害由事件算
		return
	for e in world.enemies:
		if not e.alive() or _hitset.has(e) or absf(e.y + e.hover - y) > 1.9 + e.height * 0.5:
			continue
		var ev: Vector2 = e.pos - pos
		var d := ev.length()
		if d - e.radius - 0.05 > a.reach * (1.0 + perk("reach") / 100.0 if art == "" else 1.0):
			continue
		if d > 0.7 and acos(clampf(ev.dot(dir) / d, -1.0, 1.0)) > a.arc:
			continue
		_hitset.append(e)
		var to := ev / maxf(d, 0.001)
		if art != "":
			hurt(e, a, to)
		else:
			var counter: bool = a.get("auto", false) and not a.get("blunt", false)
			hurt(e, {"dmg": a.dmg + (7.0 if _blade() != "" else 0.0), "heavy": a.get("heavy", false) or counter, "skull": 1.0 if a.get("auto", false) or a.get("blunt", false) else 0.6, "back": w.get("back", 1.25), "stun": a.get("stun", 0.0), "blunt": a.get("blunt", false), "counter": counter, "knock": a.get("knock", 0.0), "lv": 2 if a.get("heavy", false) or a.get("auto", false) else 1}, to)
		if _blade() != "":
			world.fxs.glint(e.at() + Vector3(0, e.height * 0.6, 0), 0.9, ArtFx.EL[_blade()][0])

func killed(_e) -> void:
	st = minf(profile.max_st(), st + perk("kill"))
	mp = minf(100.0, mp + perk("killmp"))
	if perk("hp") > 0.0 and alive() and hp < profile.max_hp():
		hp = minf(profile.max_hp(), hp + perk("hp"))
		_say("+%d" % int(perk("hp")), "g")

# ---------- 挨打 ----------
## 手上正在做的事有哪些標籤
func _doing() -> Array:
	return ["heavy"] if state == "ready" else (ctx.get("tags", []) if art != "" or state == "atk" else [])

func numb() -> bool:
	return buffs.keys().any(func(b): return Arts.BUFF[b].has("numb"))

## 抵抗幾級：核心技能三級，招式與增益照資料寫的，其他時候一級
func resist() -> int:
	if state == "iai" or art != "" and is_core(art):
		return 3
	var v := maxi(super(), int(cur.get("armor", 1)) if art != "" else 1)
	for b in buffs:
		v = maxi(v, int(Arts.BUFF[b].get("tough", 1)))
	return maxi(v, 2 if _sum("tough", _doing()) > 0.0 else 1)

func take_hit(info: Dictionary) -> String:
	if state != "dead" and inv <= 0.0 and art != "" and cur.has("guard"):
		if cur.get("round", false) or facing().dot((info.src.pos - pos).normalized()) > 0.0:
			return _guarded(info)
	var tags := _doing()
	var cut := minf(75.0, perk("cut") + _buff("cut") + _sum("armor", tags) + (perk("halocut") if buffs.has("halo") else 0.0) + (perk("last") if hp < profile.max_hp() * 0.3 else 0.0))
	info = info.duplicate()
	info.dmg = 0.0 if world.sandbox.god else info.dmg * (1.0 - cut / 100.0)
	var r := super(info)
	if r in ["parry", "block"]:
		if perk("read") > 0.0 or _has_read():
			buff("read", 5.0)
		if perk("thorn") > 0.0:
			hurt(info.src, {"dmg": perk("thorn"), "blunt": true}, -info.dir, {"pw": profile.melee_mul(), "tags": ["block"], "core": false, "soak": 0.0, "crit": 0.0, "hid": false})
	if r == "parry":
		_halo()
		if perk("flow") > 0.0:
			buff("flow", 5.0)
	return r

## 月暈：擋得漂亮就回魔力、短時間減傷，點滿還會爆出一圈月光
func _halo() -> void:
	if perk("halo") <= 0.0:
		return
	mp = minf(100.0, mp + perk("halo"))
	buff("halo", 3.0)
	if perk("haloburst") > 0.0:
		world.fx.shock(ground(), 3.4, ArtFx.vec(ArtFx.EL.moon[0]))
		world.fxs.bloom(ground() + Vector3(0, 0.8, 0), 3.4, ArtFx.EL.moon)
		world.fxs.gust(pos, dir, 0.8)
		around(pos, {"r": 3.4, "dmg": 34.0, "knock": 9.0, "heavy": true, "el": "moon"}, null, moonlight(["moon"]))

## 只加有標籤的那幾項
func _sum(key: String, tags: Array) -> float:
	var v := 0.0
	for k in tags:
		v += perk(key, k)
	return v

## 帶著的招式裡有沒有「格擋後變強」的
func _has_read() -> bool:
	return profile.growth.slots().any(func(id): return Arts.art(weapon_id(), id).has("read") and profile.growth.fits(id))

func dodged() -> void:
	_halo()
	if perk("flow") > 0.0:
		buff("flow", 5.0)
	if perk("read") > 0.0:
		buff("read", 5.0)
	_sharp = 3.0

## 架式中被打：反擊、槍尖、吸收，或單純擋下
func _guarded(info: Dictionary) -> String:
	var src = info.src
	var d: Vector2 = info.dir
	var to: Vector2 = (src.pos - pos).normalized()
	recoil = 1.0
	world.fx.sparks(ground() + Vector3(to.x * 0.7, 1.1, to.y * 0.7), 10)
	match cur.guard:
		"counter":
			dir = to
			inv = 0.6
			world.hitstop(cur.get("stop", 0.14))
			world.slow(0.35, 0.3)
			world.add_shake(0.3)
			Sfx.play("parry")
			ctx.soak += info.dmg
			_say(cur.get("cry", "擋下") + (" %d" % roundi(info.dmg) if cur.get("lend", false) else ""), "y")
			gain_ult(12.0)
			_halo()
			if cur.has("reel"):
				src.reel()
			else:
				src.stagger()
			_next(cur.hit_to)
			return "parry"
		"spear":
			dir = to
			inv = 0.35
			Sfx.play("crash", 1.2)
			_say("撞上槍尖", "y")
			hurt(src, res(cur.tip), to)
			return "parry"
		"soak":
			var got: float = info.dmg
			ctx.soak += got
			inv = 0.12
			if not world.sandbox.god:
				hp = maxf(1.0, hp - got * 0.25)
			Sfx.play("block", 0.75)
			world.add_shake(0.25)
			_say("吸收 %d" % roundi(ctx.soak), "y")
			vel = d * 1.0
			return "block"
	Sfx.play("block")
	world.add_shake(0.2)
	vel = d * 1.2
	st = maxf(0.0, st - 4.0)
	_say("擋下", "y")
	gain_ult(5.0)
	if perk("read") > 0.0 or _has_read():
		buff("read", 5.0)
	if cur.has("reflect"):
		hurt(src, res(cur.reflect), to)
	return "block"

# ---------- 抓投 ----------
## 抓住身前 r 公尺內最近的敵人。頭目和別人房間裡的敵人搬不動，但後面的摔一樣算傷害
func seize(r: float) -> bool:
	var e = foe(r)
	if e == null or e.flying and e.hover > 1.6:
		return false
	grip = e
	dir = (e.pos - pos).normalized() if e.pos.distance_to(pos) > 0.05 else dir
	if not e.boss and not e.ghost:
		held = e
		world.ails.hold(e, self, 0.9, 0.2)
	return true

func let_go() -> void:
	if held != null:
		world.ails.release(held)
		held = null

# ---------- 聲音、刀光與姿勢 ----------
## 搖畫面：別人放的招不搖自己的
func quake(k: float) -> void:
	if not remote:
		world.add_shake(k)

func snd(n: String, pitch: float = 1.0, db: float = 0.0) -> void:
	if remote:
		Sfx.at(n, ground(), pitch, db - 3.0)
	else:
		Sfx.play(n, pitch, db)

func _step_trail(dt: float) -> void:
	var id := weapon_id()
	var on: bool = state == "atk" and art != "" and t > atk.get("a0", 0.0) - 0.05 and t < atk.get("a1", 0.0) + 0.06
	var x: Transform3D = body.root.transform * body.T
	if on and Fists.has(atk.get("anim", "")) and (cur.has("glow") or atk.get("heavy", false)):      # 拳腳的光：跟著拳頭或腳掌
		var i: int = 1 if atk.get("left", false) else 0
		var p: Vector3 = body.legs[i].p + Vector3(0, 0.05, 0) if atk.anim in Fists.KICKS else x * body.hand[i].transform * Vector3(0, -0.12, 0)
		var up: Vector3 = (ground() + Vector3(0, 0.9, 0) - p).normalized() * 0.26 if atk.anim in Fists.KICKS else Vector3(0, 0.16, 0)
		trail.add(p + up, p - up * 0.6)
	elif cur.get("pose", "") in ["whirl", "twirl"] and armed or on and cur.has("glow") and atk.get("blunt", false):      # 整把武器都掃出光
		var g: Transform3D = x * body.grip[0].transform
		var l: float = BLADE_LEN.get(id, 1.0)
		trail.add(g * Vector3(0, 0, l * 0.3), g * Vector3(0, 0, l * 1.12))
	else:
		super(dt)
		return
	trail.step(dt)

## 學了哪個極意：1 月牙、2 月輪。別人的畫面上也要看得到
func apex() -> int:
	return far_apex if remote else int(perk("echo") > 0.0) + 2 * int(perk("moons") > 0.0)

## 不屬於哪一招的月光（月暈、繞身月刃）打到人時的倍率
func moonlight(tags: Array) -> Dictionary:
	return {"pw": _attr(tags) * (1.0 + perks("dmg", tags) / 100.0), "tags": tags, "core": false, "id": "", "soak": 0.0, "crit": perks("crit", tags), "hid": false, "echo": true}

## 劍氣類的被動：飛得更遠、更大。c 是放出這道劍氣的那一招
func hone(o: Dictionary, c: Dictionary = ctx) -> Dictionary:
	if remote or not (o.get("edge", false) or c.get("tags", []).has("wave")) or perk("range") + perk("wsize") <= 0.0:
		return o
	var far := 1.0 + perk("range") / 100.0
	return o.merged({"life": o.life * far, "size": o.size * (1.0 + perk("wsize") / 100.0)}, true)

## 原地的大範圍斬擊與砸地不會飛，所以照範圍放大
func widen(o: Dictionary) -> Dictionary:
	return o if remote else o.merged({"r": o.r * (1.0 + (perk("wide") + perk("wsize")) / 100.0)}, true)

## 貼著地面的爪痕：飛得遠是刨得更遠，劍氣變大是每一道更寬、更高
func deepen(o: Dictionary) -> Dictionary:
	if remote:
		return o
	var big := 1.0 + perk("wsize") / 100.0
	return o.merged({"d": o.d * (1.0 + perk("range") / 100.0), "w": o.w * big, "tall": o.tall * big}, true)

## HeroAnim 遇到 art 狀態時來問姿勢
func art_pose(b: Body, g: Pose, sty: String, vf: float, vs: float, time: float, dt: float) -> Dictionary:
	return ArtPoses.pose(self, b, g, sty, vf, vs, time, dt)

# ---------- 連線 ----------
## 播放別人的招式：只有姿勢與畫面，傷害由出招的人自己算
func mimic(id: String, i: int, n: int, tr: int, ad: int) -> void:
	if n == serial or id.begins_with("off:") and not Arts.OFFS.has(id.substr(4)):
		return
	var a := def_of(id)
	if a.is_empty():
		return
	tier = clampi(tr, 1, 4)
	adv = clampi(ad, 0, 5)
	art = id
	seq = a.seq.filter(_uses)
	_i = clampi(i, 0, seq.size() - 1)
	ctx = {"pw": 0.0, "tags": a.get("tag", ["light"]), "core": false, "id": id, "soak": 0.0, "crit": 0.0, "hid": false}
	_enter()
	serial = n

func mimic_step(dt: float) -> void:
	if art == "":
		return
	since_fire += dt
	gloom = 0.0
	if not state in ["art", "atk"]:
		_clean()
	else:
		_tick_events(t, dt)
