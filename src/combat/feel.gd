class_name Feel
extends RefCounted
## 打中的感覺（主人 2026-12-29：「我們的攻擊軟綿綿的」，先放在斜俯視試玩）。on 關著時，命中的時機與回饋都照正式版。
## 開著時，武器真的碰到敵人那一刻才算打中，畫面停在那一格：鏡頭順著揮的方向被推一下、敵人發抖、血往刀的方向噴，最後一擊放慢。

const HEFT := {"dagger": 0.72, "fist": 0.88, "relic": 0.75, "staff": 0.95, "greatsword": 1.3}      ## 武器多重，沒寫的是 1
const STOP := 0.065            ## 輕輕一下停幾秒，重擊是兩倍
const PUSH := 3.2              ## 輕輕一下把人推多快（公尺/秒）
const KICK := 3.6              ## 輕輕一下把鏡頭推幾個像素
const STIFF := 520.0           ## 推開的鏡頭彈回來的力道
const DRAG := 26.0
const PIXEL := 1.0 / 27.0      ## 斜俯視一個像素是幾公尺
const RATE := 44.5             ## 推一下的初速換算：彈出去最遠時剛好是要的距離
const PAST := 1.6              ## 刀尖搆不到、但招式的距離算得到的，把武器當成最多長這麼多倍
const LATE := 0.035            ## 收招前還沒碰到，就在結束前這麼多秒算打中，不會落空

static var on := false

var world
var off := Vector3.ZERO        ## 鏡頭現在被推開多少（公尺）
var sweep := Vector3.ZERO      ## 這一格武器往哪裡掃
var _vel := Vector3.ZERO
var _now := []                 ## 武器現在的兩端
var _was := []                 ## 上一格的兩端
var _at := -1.0                ## 上一格是什麼時候
var _drops := []               ## 還沒落地的血：[幾秒後, 位置, 大小]
var _shiver := []              ## 頓格時發抖的敵人

func _init(w) -> void:
	world = w

func clear() -> void:
	off = Vector3.ZERO
	_vel = Vector3.ZERO
	_shiver.clear()
	_drops.clear()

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
	return clampf(gap / maxf(0.05, lerpf(a.a0, a.a1, 0.4) - p.t), 0.0, 5.5)

## 出招時每格記一次武器在哪裡
func track(p) -> void:
	var g := edge(p)
	_was = _now if not _now.is_empty() and world.time - _at < 0.06 else g
	_now = g
	_at = world.time
	sweep = _now[1] - _was[1]

## 武器這一格有沒有掃過 e。畫面慢的時候一格轉很多，中間分段看
func touch(p, e, a: Dictionary) -> bool:
	if _now.is_empty() or p.t >= a.a1 - LATE:
		return true
	var foot: Vector3 = e.at()
	var top := foot + Vector3(0, e.height * 0.75, 0)      # 從上往下劈的，要劈進身體才停，不是停在頭頂
	for j in 5:
		var u := j / 4.0
		var from: Vector3 = _was[0].lerp(_now[0], u)
		var to: Vector3 = _was[1].lerp(_now[1], u)
		var far := Vector2(foot.x - from.x, foot.z - from.z).length()
		to = from + (to - from) * clampf(far / maxf(0.2, from.distance_to(to)), 1.0, PAST)
		var c := Geometry3D.get_closest_points_between_segments(from, to, foot, top)
		if c[0].distance_to(c[1]) < e.radius + 0.12:
			return true
	return false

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
	e.push += d * PUSH * k * (0.15 if e.boss else (1.4 if dead else 1.0))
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

## 命中的聲音：原本的刀聲放大在前面，底下墊一聲打在肉上的悶響
func _ring(e, info: Dictionary, k: float, dead: bool) -> void:
	var s := Tones.hit(info)
	var p: Vector3 = e.at()
	var blunt: bool = info.get("blunt", false)
	Sfx.at(s[0], p, 1.0, s[1] + (2.0 if blunt else 5.0))
	if info.get("ranged", false):
		return
	if k > 1.6:
		Sfx.at("slam" if blunt else "punch_heavy", p, 1.1, -2.0)
	else:
		Sfx.at("thud" if blunt else "punch", p, lerpf(1.3, 0.95, clampf(k - 0.7, 0.0, 1.0)), -1.0 if k > 1.2 else -3.0)
	if dead:
		Sfx.at("bone", p, 0.95, -1.0)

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
