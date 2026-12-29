class_name Feel
extends RefCounted
## 打中的感覺（主人 2026-12-29：「我們的攻擊軟綿綿的」，先放在斜俯視試玩）。on 關著時，命中的時機與回饋都照正式版。
## 開著時，武器真的碰到敵人那一刻才算打中，畫面停在那一格：鏡頭順著揮的方向被推一下、敵人發抖、血往刀的方向噴，最後一擊放慢。

const HEFT := {"dagger": 0.72, "fist": 0.88, "relic": 0.75, "staff": 0.95, "greatsword": 1.3}      ## 武器多重，沒寫的是 1
const STOP := 0.065            ## 輕輕一下停幾秒，重擊是兩倍
const PUSH := 2.7              ## 輕輕一下把人推多快（公尺/秒）
const KICK := 3.6              ## 輕輕一下把鏡頭推幾個像素
const STIFF := 520.0           ## 推開的鏡頭彈回來的力道
const DRAG := 26.0
const PIXEL := 1.0 / 27.0      ## 斜俯視一個像素是幾公尺
const RATE := 44.5             ## 推一下的初速換算：彈出去最遠時剛好是要的距離
const PAST := 1.6              ## 刀尖搆不到、但招式的距離算得到的，把武器當成最多長這麼多倍
const STICK := 0.05            ## 輕輕一下砍進去再卡住幾秒：畫面已經在動，武器還嵌在身上，重擊是四倍。輕攻擊卡太久，連段就慢了
const CREEP := 0.07            ## 卡住時武器動得多慢
const PRESS := 0.12            ## 往下劈時，武器跟著人一起壓下去的快慢，重擊是兩倍
const DEEP := 0.036            ## 往下劈擦到頭之後，最多再劈進去幾秒才停，重擊是一倍半
## 揮一刀的四段時間，比例參考真人：劍道的面打，舉起來 0.5 到 0.8 秒，砍下去只有 0.08 到 0.14 秒（Murase 等 2017，20 名大學生）。
## 舉起來那一段照實做的話按了沒反應，所以縮短；砍下去的時間照真人，不能更快。
const TOP := 0.7               ## 舉到最高點是在 a0 的幾成
const RAISE := 0.85            ## 舉起來花 a0 的幾倍時間
const FLOW := 0.78             ## 連段的第二刀起，順著上一刀的去勢回來，舉起來少花一點
const SLOW := 0.55             ## 剛從最高點往下時走得多慢
const FAST := 1.7              ## 揮到底時走得多快：武器有重量，愈揮愈快
const DRIVE := 0.19            ## 砍中之後帶過去、收住要幾秒，之後才接得上下一刀（a0 是 0.17 秒的武器）
const REST := 0.2              ## 連段最後一下砍完，多停幾秒才站穩
const SETTLE := 0.65           ## 沒有接下一刀時，慢慢收回來的快慢
const WEIGHTS := [["輕快", 0.65], ["沉穩", 1.0], ["厚重", 1.3]]      ## 面板上可以選的揮擊速度
const LEAN := 0.42             ## 輕輕一下把人打歪多少（弧度）
const FINE := 0.012            ## 揮下去那一段一格最多走幾秒，太粗的話刀會直接跳過身體
const MOST := 4                ## 一格最多切幾次。愈慢的手機切愈多次會愈來愈慢，中間沒切到的由 _near 分段補看
const LATE := 0.035            ## 收招前還沒碰到，就在結束前這麼多秒算打中，不會落空

const FLESH := ["g_hit", "g_hit2", "g_hith"]      ## 輕、連段最後一下、重
const CRY := ["g_pain", "g_yelp", "g_death"]
const THIN := 0.52             ## 試玩的魔物只留幾成血：刀數和節奏要一起看，砍十幾刀不倒，每一刀都顯得沒有力氣
const FIRM := 1.5              ## 小怪要被打多久才會站不穩：太快站不穩就整場不能還手
const HASTE := 0.6             ## 小怪出手的間隔縮成幾成
const BITE := 1.3              ## 小怪打人多痛

static var on := false
static var weight := 1.0       ## 揮擊多沉，見 WEIGHTS

var world
var off := Vector3.ZERO        ## 鏡頭現在被推開多少（公尺）
var sweep := Vector3.ZERO      ## 這一格武器往哪裡掃
var _vel := Vector3.ZERO
var _now := []                 ## 武器現在的兩端
var _was := []                 ## 上一格的兩端
var _at := -1.0                ## 上一格是什麼時候
var _pose := 0.0               ## 現在畫面上的姿勢是招式的第幾秒
var _t := [0.0, 0.0]           ## _was、_now 各是招式的第幾秒
var _graze := {}               ## 往下劈時刀已經擦到、還沒劈進去的敵人：敵人 -> 什麼時候擦到的
var _met := -1.0               ## 剛好碰到的那一刻是招式的第幾秒，-1 是沒真的碰到
var _drops := []               ## 還沒落地的血：[幾秒後, 位置, 大小]
var _shiver := []              ## 頓格時發抖的敵人
var _bent := []                ## 被打彎的敵人：{e, 往哪裡歪, 歪多少, 壓扁多少, 撐多久, t}
var _lag := {}                 ## 砍中（或揮空）之後，還要幾秒才接得上下一刀
var _stuck := {}               ## 武器還嵌在身上的人：人 -> [還要卡幾秒, 之後要補回來幾秒, 卡住時動得多慢]

func _init(w) -> void:
	world = w

func clear() -> void:
	off = Vector3.ZERO
	_vel = Vector3.ZERO
	_shiver.clear()
	_drops.clear()
	_stuck.clear()
	_lag.clear()
	for o in _bent:
		_sag(o, 0.0)
	_bent.clear()

## 每格都走，頓格時也走：鏡頭彈回來、敵人發抖、閃白退掉
func step(dt: float, held: bool) -> void:
	var n := ceili(dt * 120.0)
	for i in n:      # 畫面慢的手機也要彈得一樣，切細了算
		_vel += (-off * STIFF - _vel * DRAG) * dt / n
		off += _vel * dt / n
	for i in range(_shiver.size() - 1, -1, -1):
		var o: Dictionary = _shiver[i]
		if not is_instance_valid(o.root):
			_shiver.remove_at(i)
			continue
		if not held:
			o.root.position = o.rest
			_shiver.remove_at(i)
			continue
		o.t += dt
		var k := maxf(0.25, 1.0 - o.t / 0.16)
		o.root.position = o.rest + o.dir * o.amp * k * (1.0 if int(o.t * 40.0) % 2 == 0 else -1.0)
		if o.e is PlayerActor:
			o.e.rig_flash = maxf(0.0, o.e.rig_flash - dt * 14.0)
		else:
			o.e.flash = maxf(0.0, o.e.flash - dt * 12.0)
		o.e.lit()

	for i in range(_bent.size() - 1, -1, -1):
		var o: Dictionary = _bent[i]
		o.t += dt
		if not _sag(o, _curl(o.t, o.hold)):
			_bent.remove_at(i)

	if not held:
		for i in range(_drops.size() - 1, -1, -1):
			_drops[i][0] -= dt
			if _drops[i][0] <= 0.0:
				world.fx.stain(_drops[i][1], _drops[i][2])
				_drops.remove_at(i)

## 把鏡頭往 d 推 px 個像素，自己彈回來
func kick(d: Vector2, px: float) -> void:
	var v := Vector3(d.x, 0, d.y).normalized() + Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2))
	_vel += v * px * PIXEL * RATE * Game.ratio("shake")

# ---------- 揮下去、砍進去 ----------
## 出招時這一格要走多久，照真人揮砍分四段：蓄勢、愈揮愈快、砍進去卡住再帶過去、慢慢收回來
func pace(p, dt: float) -> float:
	if p.state != "atk" or not p.on_ground or not p.atk.has("a0"):
		_stuck.erase(p)
		_lag.erase(p)
		return dt
	var a: Dictionary = p.atk
	_pose = p.t
	var o: Array = _stuck.get(p, [0.0, 0.0, CREEP])
	if p.t <= 0.0:
		_stuck.erase(p)
		_lag.erase(p)
		_graze.clear()
		o = [0.0, 0.0, CREEP]
	var done: bool = not p._hitset.is_empty() or p.t >= a.a1
	if done:
		_lag[p] = _lag.get(p, drive(p, a)) - dt
	if o[0] > 0.0:
		o[0] -= dt
		return dt * o[2]
	if done:      # 帶過去、收住：剛好在 _lag 用完的時候走到可以接下一刀的地方
		var open := maxf(a.dur - 0.3, a.a1 + 0.04) + 0.003
		return dt * SETTLE / weight if p.t >= open else clampf((open - p.t) / maxf(_lag[p] + dt, dt), 0.02, 2.6) * dt
	if p.own and p.t >= a.a0 * TOP:      # 還按著：舉著等，放開就砍、按夠久就變成蓄力
		return 0.0
	var go := dt * _speed(p, a)
	return go if p.t + go < a.a1 else maxf(0.001, a.a1 - p.t - 0.001)      # 再慢的手機也至少有一格落在打得中的時間裡

## 舉起來、揮下去的快慢：舉到頂慢下來，往下愈揮愈快
func _speed(p, a: Dictionary) -> float:
	var top: float = a.a0 * TOP
	if p.t < top:
		return TOP / (RAISE * (FLOW if p.combo_i > 1 and not a.get("heavy", false) else 1.0)) / weight
	return lerpf(SLOW, FAST, clampf((p.t - top) / maxf(0.01, a.a1 - top), 0.0, 1.0)) / weight

## 大約還要幾秒才會碰到人
func _left(p, a: Dictionary) -> float:
	var top: float = a.a0 * TOP
	var hit := lerpf(a.a0, a.a1, 0.4)
	return maxf(0.0, top - p.t) / _speed(p, a) + maxf(0.0, hit - maxf(p.t, top)) * weight if p.t < top else maxf(0.0, hit - p.t) * weight

## 砍中之後要多久才接得上下一刀：愈重的武器愈久，連段最後一下再多停一下
func drive(p, a: Dictionary) -> float:
	var heft := pow(a.a0 / 0.17, 0.7)
	var last: bool = p.combo_i > 0 and p.combo_i % p.combo_len(p.wdef()) == 0
	return (DRIVE * heft + (REST * heft if last and not a.get("heavy", false) else 0.0)) * weight

## 這一格要切成幾小格來走：只有武器正揮下去、還沒打中的時候要切
func cuts(p, dt: float) -> int:
	if p.state != "atk" or not p.on_ground or not p._hitset.is_empty() or not p.atk.has("a0") or p.t + dt * 2.0 < p.atk.a0 * TOP or p.t >= p.atk.a1:
		return 1
	return clampi(ceili(dt * FAST / minf(weight, 1.0) / FINE), 1, MOST)

## 武器還嵌在身上嗎
func stuck(p) -> bool:
	return _stuck.has(p) and _stuck[p][0] > 0.0

# ---------- 打彎 ----------
## 打中那一格就已經歪了一半，撐住一下，再彈回來多一點點
static func _curl(t: float, hold: float) -> float:
	if t < 0.035:
		return 0.55 + 0.45 * t / 0.035
	if t < hold:
		return 1.0
	var u := (t - hold) / 0.22
	return exp(-3.0 * u) * cos(u * 4.0) if u < 1.6 else 0.0

func _bend(e, d: Vector2, k: float) -> void:
	var s := sweep.normalized() if sweep.length() > 0.02 else Vector3.ZERO
	var b := sqrt(k) * (0.25 if e.boss else 1.0)
	for o in _bent:
		if o.e == e:
			_bent.erase(o)
			break
	_bent.append({"e": e, "way": Vector3(d.x, 0, d.y), "lean": minf(0.55, LEAN * b), "crush": minf(0.2, clampf(0.09 - s.y * 0.15, 0.0, 0.24) * b), "hold": 0.13 + 0.07 * k, "t": 0.0})

## 把彎的樣子套上去；已經彈回來或敵人不在了就回 false
func _sag(o: Dictionary, k: float) -> bool:
	if not is_instance_valid(o.e.root()):
		return false
	o.e.sag(o.way, o.lean * k, o.crush * maxf(0.0, k))
	return k != 0.0

# ---------- 碰到了沒 ----------
## 武器現在的兩端：握把到刀尖，拳腳是身體到拳頭或腳掌
static func edge(p) -> Array:
	var x: Transform3D = p.body.root.transform * p.body.T
	var id: String = p.weapon_id()
	var anim: String = p.atk.get("anim", "")
	if Fists.has(anim) or id == "fist" or not PlayerActor.BLADE_LEN.has(id):
		var i := 1 if p.atk.get("left", false) else 0
		if anim in Fists.KICKS:
			return [p.ground() + Vector3(0, 0.9, 0), p.body.legs[i].p]
		return [p.ground() + Vector3(0, 1.15, 0), x * p.body.hand[i].transform * Vector3(0, -0.12, 0)]
	var g: Transform3D = x * p.body.grip[0].transform
	return [g.origin, g * Vector3(0, 0, PlayerActor.BLADE_LEN[id])]

## 差一小步才碰得到的，腳步自己跟上去，拳頭要落在身上而不是停在半空。回傳要走多快
func stride(p, a: Dictionary) -> float:
	var id: String = p.weapon_id()
	var arm: float = 0.45 + PlayerActor.BLADE_LEN[id] * 0.85 if PlayerActor.BLADE_LEN.has(id) and not Fists.has(a.get("anim", "")) else (0.85 if a.get("anim", "") in Fists.KICKS else 0.62)
	var gap := 0.0
	var best := 1e9
	for e in world.enemies:
		var v: Vector2 = e.pos - p.pos
		var d := v.length()
		if not e.alive() or d >= best or d - e.radius > a.get("reach", 0.0) + 0.6 or d > 0.1 and absf(p.dir.angle_to(v)) > 0.6:
			continue
		best = d
		gap = d - e.radius * 0.5 - arm
	return clampf(gap / maxf(0.05, _left(p, a)), 0.0, 6.0)

## 出招時每格記一次武器在哪裡
func track(p) -> void:
	var g := edge(p)
	var on: bool = not _now.is_empty() and world.time - _at < 0.06
	_was = _now if on else g
	_t = [_t[1] if on else _pose, _pose]
	_now = g
	_at = world.time
	sweep = _now[1] - _was[1]

## 武器這一格有沒有掃過 e。畫面慢的時候一格轉很多，中間分段看
func touch(p, e, a: Dictionary) -> bool:
	_met = -1.0
	if _now.is_empty():
		return true
	var u := _near(e, 0.75)
	if u >= 0.0 and sweep.normalized().y < -0.35:      # 從上往下劈的，要再劈進身體一點才停，不是停在頭頂
		var low := _near(e, 0.45)
		var since: float = _graze.get_or_add(e, _t[0])
		if low < 0.0 and _t[1] - since < DEEP * (1.5 if a.get("heavy", false) else 1.0):
			return false
		u = maxf(u, low)
	elif u < 0.0 and _graze.has(e):      # 剛才擦到、現在已經過頭了
		u = 0.0
	if u >= 0.0:
		_met = lerpf(_t[0], _t[1], u)
		return true
	return p.t >= a.a1 - LATE

## 武器這一格掃到 e 的哪一刻（0 到 1），沒掃到是 -1。k 是身體算到多高
func _near(e, k: float) -> float:
	var foot: Vector3 = e.at()
	var top := foot + Vector3(0, e.height * k, 0)
	for j in 5:
		var u := j / 4.0
		var from: Vector3 = _was[0].lerp(_now[0], u)
		var to: Vector3 = _was[1].lerp(_now[1], u)
		var far := Vector2(foot.x - from.x, foot.z - from.z).length()
		to = from + (to - from) * clampf(far / maxf(0.2, from.distance_to(to)), 1.0, PAST)
		var c := Geometry3D.get_closest_points_between_segments(from, to, foot, top)
		if c[0].distance_to(c[1]) < e.radius + 0.12:
			return u
	return -1.0

# ---------- 打中 ----------
## 這一下多重：輕輕一下是 1，連段最後一下 1.35，重擊 2
static func power(info: Dictionary) -> float:
	var src = info.get("src")
	if not src is PlayerActor:
		return 1.0
	if info.get("ranged", false):
		return 1.5 if info.get("heavy", false) else 0.8
	var k: float = HEFT.get(src.weapon_id(), 1.0)
	if info.get("heavy", false):
		return 2.0 * k
	var l: Array = src.wdef().get("light", [])
	return k * (1.35 if not l.is_empty() and src.atk.get("anim", "") == l[-1].get("anim", "-") else 1.0)

## 敵人被打中的全部回饋。c 是打在身上的哪一點
func land(e, info: Dictionary, c: Vector3) -> void:
	var d: Vector2 = info.dir
	var k := power(info)
	var src = info.get("src")
	var dead: bool = e.hp <= 0.0
	var quiet: bool = e._hushed(info)
	var near: bool = not info.get("ranged", false) and src is PlayerActor
	if near and info.get("blunt", false) and not _now.is_empty():      # 鈍的打在拳頭或杖頭碰到的地方
		c = c.lerp(_now[1], 0.7)
	e.flash = 1.0
	if near:
		if _met >= 0.0 and src.state == "atk":      # 姿勢退回剛好碰到的那一刻，武器才會停在身上
			src.t = minf(src.t, _met + FINE)
		_stuck[src] = [minf(0.2, STICK * k * k) * (0.4 if dead else 1.0), 0.0, PRESS * (2.0 if k > 1.6 else 1.0) if sweep.normalized().y < -0.35 else CREEP]
		src.trail.age(0.09)      # 刀光讓開，才看得到打在哪裡
	if not quiet:
		_bend(e, _way(d, near), k)
	e.push += d * PUSH * pow(k, 1.6) * (0.15 if e.boss else (1.3 if dead else 1.0))
	if not info.get("remote", false):
		var again: bool = near and src._hitset.size() > 1      # 同一刀掃到的第二隻，不再停一整下
		world.hitstop(info.get("stop", (STOP * k + (0.04 if dead else 0.0)) * (0.5 if again else 1.0)))
		if not quiet:
			_shake(e, e.root(), d, (0.075 if e.boss else 0.10) * sqrt(k))
			kick(_way(d, near), (KICK * pow(k, 1.2) + (1.5 if dead else 0.0)) * (0.5 if again else 1.0) * (1.0 if info.get("stop", 1.0) > 0.0 else 0.3))
			world.add_shake(0.3 if k > 1.6 else 0.12)
			Game.buzz(48 if dead or k > 1.6 else (26 if k > 1.2 else 14))
			if dead and world.rift.quiet <= 0.0:
				world.slow(0.9 if e.boss else (0.3 if k > 1.2 else 0.15), 0.28)
	if not quiet:
		_ring(e, info, k, dead)
	if info.has("gash"):
		world.fxs.gash(e.at() + Vector3(0, e.height * 0.55, 0), info.gash, e.radius + 0.75, ArtFx.EL[info.el][0] if ArtFx.EL.has(info.get("el", "")) else Color.WHITE)
	else:
		world.fx.flare.bite(c, sweep if near else Vector3(d.x, 0, d.y), k, near and not info.get("blunt", false), info.get("rift", false), info.get("el", ""))
	if not info.get("blunt", false):
		_drops.append_array(world.fx.gore(c, _way(d, near), k, dead))
	elif near:
		world.fx.dust(e.pos.x, e.pos.y, int(3 * k), 0.35)
		if k > 1.6 or dead:      # 重拳打得見血
			_drops.append_array(world.fx.gore(c, _way(d, near), 0.6, dead))

## 血與鏡頭的方向：一半往外，一半順著揮的方向
func _way(d: Vector2, near: bool) -> Vector2:
	var s := Vector2(sweep.x, sweep.z)
	return (d + s.normalized() * 0.9).normalized() if near and s.length() > 0.02 else d

## 命中的聲音：打在肉上短促的「啪」在最前面，和畫面停住同一刻最大聲；刀聲墊在後面，拖太長會把那一下蓋掉
func _ring(e, info: Dictionary, k: float, dead: bool) -> void:
	var s := Tones.hit(info)
	var p: Vector3 = e.at()
	var blunt: bool = info.get("blunt", false)
	if info.get("ranged", false):
		Sfx.at(s[0], p, 1.0, s[1] + (2.0 if blunt else 5.0))
		return
	var big := k > 1.6
	if Sfx.more:
		_thump(e, p, k, dead, blunt, s)
		return
	var low := lerpf(1.1, 0.75, clampf((k - 0.7) / 1.3, 0.0, 1.0))      # 越重越低沉
	Sfx.at(s[0], p, 1.0, s[1] + (1.0 if blunt else -1.0))
	if s[0] != "punch":
		Sfx.at("punch", p, low, 2.0 if big else (0.5 if k > 1.2 else -1.0))
	Sfx.at("arrow_hit", p, low, 2.0 if big else 0.0)
	if big:
		Sfx.at("slam", p, 1.1, -6.0)
	if dead:
		Sfx.at("bone", p, 0.95, -1.0)

## 試玩另外帶來的聲音：打在肉上又重又短，還會痛得叫出來
func _thump(e, p: Vector3, k: float, dead: bool, blunt: bool, s: Array) -> void:
	Sfx.at(FLESH[0 if k < 1.2 else (1 if k <= 1.6 else 2)], p, 1.0, 6.0, 0.15)      # 放在正中間，手機兩邊喇叭一起響才重
	Sfx.at(s[0], p, 1.0, s[1] + (-2.0 if blunt else -7.0))
	if e is Haunt:
		var beast: bool = e.kind == "bone"
		if dead:
			Sfx.at(CRY[2] if not beast else CRY[1], p, 1.0, 3.0)
		elif not e.boss or randf() < 0.3:
			Sfx.at(CRY[1] if beast else CRY[0], p, 0.62 if e.boss else 1.0, 1.0)

## 頓格時 e 在原地左右抖，不是真的移動
func _shake(e, root: Node3D, d: Vector2, amp: float) -> void:
	_shiver = _shiver.filter(func(o): return o.e != e)
	_shiver.append({"e": e, "root": root, "rest": root.position, "dir": Vector3(d.x, 0, d.y), "amp": amp, "t": 0.0})

# ---------- 自己被打、擋下來 ----------
func hurt(p, d: Vector2, down: bool) -> void:
	world.hitstop(0.12 if down else 0.08)
	_shake(p, p.body.root, d, 0.12)
	_drops.append_array(world.fx.gore(p.ground() + Vector3(0, 1.1, 0), d, 1.2 if down else 0.7, false))
	kick(d, 9.0 if down else 5.0)
	Game.buzz(60 if down else 45)

func guard(p, d: Vector2, big: bool) -> void:
	world.hitstop(0.09 if big else 0.05)
	_clang(p, d, 1.4 if big else 0.9)
	kick(d, 6.0 if big else 3.0)
	Game.buzz(26)

func parry(p, d: Vector2) -> void:
	_clang(p, -d, 2.2)
	world.fx.flare.ring(p.ground() - Vector3(d.x, 0, d.y) * 0.6, 1.3, Color(1.0, 0.86, 0.55))
	world.slow(0.22, 0.28)
	kick(-d, 3.5)
	Game.buzz(40)

## 兩把武器相撞：火星從兩人中間噴開
func _clang(p, d: Vector2, k: float) -> void:
	var at: Vector3 = p.ground() + Vector3(p.dir.x * 0.75, 1.25, p.dir.y * 0.75)
	world.fx.flare.bite(at, Vector3(d.x, 0.5, d.y), k, false, true, "steel")
	for i in int(8 * k):
		var a := randf() * TAU
		world.fx.flare.spark(at, Vector3(cos(a) * 4.0, randf_range(0.5, 5.0), sin(a) * 4.0) * randf_range(0.5, 1.2), randf_range(0.15, 0.4), 0.03, Color(1.0, randf_range(0.7, 0.95), 0.45))
