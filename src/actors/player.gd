class_name PlayerActor
## 一名角色。只讀自己的 PlayerInput 與 PlayerProfile，所以本機、連線玩家、同伴都用同一套。
## 真人玩家用繼承它的 Hero（多了招式、核心技能、副手與被動）；同伴與村民直接用這個。

const BLADE_LEN := {"sword": 1.05, "dagger": 0.42, "dao": 1.08, "greatsword": 1.5, "spear": 2.2, "staff": 1.0, "relic": 0.4}
const RUN_SPEED := 4.8
const ROLL_T := 0.55
## 米諾陶斯沒有翻滾，換成鐵山靠（主人 2026-12-27）：沒有無敵時間，整段打不斷、受傷少三成，靠過去的時候把敵人撞開
const KAO_T := 0.64
const KAO_HIT := 0.26             ## 肩膀撞到最深的那一刻
const KAO_CUT := 0.30
const KAO := {"dmg": 16.0, "blunt": true, "heavy": true, "push": {"slide": true, "v": 9.0}}
## 米諾陶斯的速度（公尺／秒）：走路、剛起跑、跑開之後
const BULL_WALK := 1.9
const BULL_RUN := 4.3
const BULL_RUSH := 5.5
const MANTLE_T := 0.55
const SHEATH_T := 0.42
const CARVE_T := 1.8             ## 剝取一刀要幾秒
const SIP_SPEED := 1.8           ## 喝蜜鹽角時走多快
const JUMP_V := 7.4
const GRAV := 21.0
# 次元斬（居合）
const IAI_CHARGE := 1.5          ## 蓄滿的秒數。沒蓄滿就鬆手、翻滾或被打斷都算施放失敗，扣一半劍勢（iai_fail）
const IAI_CUT := 1.20            ## 斬擊演出
const IAI_CLICK := 1.18          ## 收刀到結算（斬光碎裂）
const IAI_SEAT := 1.05           ## 刀入鞘的「喀」；之後空一拍，IAI_CLICK 才全部爆開
const IAI_END := 1.95
const IAI_R := 15.0              ## 範圍（公尺）
const IAI_DMG := 180.0

var world
var profile: PlayerProfile
var input: PlayerInput
var index := 0
var who := "ryohaku"             ## 造型：ryohaku 了白、maggie 麥琪，其他是模型前綴（例如 o_ 老獵人）
var body: Body
var trail: Trail
var pos := Vector2.ZERO          ## 世界座標的 (x, z)
var y := 0.0                     ## 腳底高度
var vy := 0.0
var on_ground := true
var yaw := 0.0
var dir := Vector2(0, 1):         ## 面向。剛好和敵人站在同一點時算不出方向，就維持原來的
	set(v):
		if v != Vector2.ZERO:
			dir = v
var move_dir := Vector2(0, 1)
var hp := 100.0
var hot := 0.0                   ## 蜜鹽角還會慢慢補回多少生命，挨打也不會停
var st := 100.0
var st_t := 0.0
var hurt_lv := 1                 ## 這次是被幾級的攻擊打斷的
var mp := 100.0                  ## 魔力，魔眼用
var state := "idle"
var t := 0.0
var spd := 0.0
var vcur := Vector2.ZERO         ## 自己走動的速度（平滑過）
var vel := Vector2.ZERO          ## 被擊退的速度
var vnow := Vector2.ZERO         ## 兩者相加，動作系統用
var vprev := Vector2.ZERO
var turn := 0.0                  ## 轉身速度，跑步傾斜用
var inv := 0.0                   ## 無敵時間
var radius := 0.38
var atk := {}                    ## 目前的招式
var combo_i := 0
var combo_n := 0                 ## 出招流水號，讓動作系統知道換招了
var combo_t := 0.0
var stomp := false
var block_t := 0.0
var broke := false               ## 被打到破防，耐力回來之前舉不起武器（Guard）
var recoil := 0.0
var draw_t := 0.0                ## 拉弓程度 0~1
var aim_pitch := 0.0
var body_at = null               ## 正在剝取的屍體，或正在撿的倒木、樹樁（Forage）
var charge := 0.0                ## 給介面畫蓄力圈：0~1
var charge_stage := 0            ## 重擊蓄到第幾段
var charge_max := 0              ## 這把武器的重擊共幾段
var armed := false               ## 武器拿在手上；平時收在腰間或背上
var sheath_t := 0.0
var holster_side := "hip"
var look_at := Vector3.ZERO
var lk := Vector2.ZERO
var wall = null                  ## 正在攀爬的藤蔓牆
var cu := 0.0
var cph := 0.0
var bot := false                 ## 由電腦操作的同伴
var cid := ""                    ## 同伴在 Companions 的編號，真人是空的
var mark = null                  ## 同伴鎖定的敵人，射箭時瞄牠
var down_t := 0.0                ## 同伴倒地後自行爬起的倒數
var aid := 0.0                   ## 有人蹲在旁邊扶起的進度 0~1
var dodge_t := 0.0
var lead := 0.0                  ## 同伴被戰吼・號令帶起來，傷害加兩成的時間還剩幾秒
var ult := 100.0                 ## 次元斬的劍勢，滿 100 才能用；靠命中、格擋、看破、討伐累積
var iai_p := 0                   ## 次元斬階段：0 蓄力、1 斬、2 收刀
var iai_c := 0.0                 ## 蓄力程度
var iai_d := 0.0                 ## 刀拔出刀鞘多少（公尺）
var _clicked := false
var _seated := false
var _ult_prev := false
var _ult_buf := 0.0
var eye_on := false              ## 魔眼開啟中
var eye_lock := 0.0              ## 用過頭，暫時張不開
var remote := false              ## 連線中的其他玩家，只播放收到的狀態
var id := 0                      ## 連線用的編號
var tag := ""                    ## 頭上的名字
var _peace := 9.0
var _toggle := false
var _hitset: Array = []
var _hold := 0.0
var _atk_prev := false
var _buf_light := 0.0
var _buf_heavy := 0.0
var _mute := false
var own := false                  ## 這一刀就是現在還按著的那一下按出來的（斜俯視試玩）：先停在舉起來的姿勢，按夠久就變成蓄力
var _buf_stage := 1
var rig_flash := 0.0
var _quaked := false
var _wn := {}                    ## 武器 -> 模型（用到才做）
var _hol := {}                   ## 武器 -> 收納的位置
var _left := {}                  ## 左手的武器 -> [模型, 收納的位置]
var _fists: Array = []           ## 兩手的拳套
var _shield: Node3D
var _shield_back: Node3D
var _saya: Node3D
var _arrow: Node3D
var _horn: Node3D                ## 喝蜜鹽角時手上的角
var _str: Array = []             ## 弓弦上下兩段
var _rig: RelicRig               ## 浮在身邊的魔導具
var cover := 0.0                 ## 被隊友的盾罩著，還剩幾秒
var cover_by := 0.0              ## 那面盾擋掉幾成
var veil := 0.0                  ## 擋住鏡頭而變淡的程度
var _str_k := -1.0
var _push_t := 0.0
var _ghost_t := -9.0

const HOLSTER := {      # 收納位置：母節、握把位置（格）、刃尖方向、刀背方向
	"dao": ["hips", [5.9, 2.4, 3.4], [0.16, -0.34, -0.93], [0.0, -0.94, 0.34]],
	"sword": ["torso", [-5.6, 9.6, -4.9], [0.55, -0.83, 0.05], [0, 0.06, -1]],
	"greatsword": ["torso", [-7.0, 12.0, -5.2], [0.55, -0.83, 0.05], [0, 0.06, -1]],
	"dagger": ["hips", [-4.8, 1.6, -4.4], [0.95, -0.25, -0.1], [0, 0, -1]],
	"bow": ["torso", [0.6, 1.6, -5.6], [0.62, -0.78, 0], [0, 0.0, -1]],
	"spear": ["torso", [-3.0, -12.0, -5.4], [0.24, 0.97, 0.0], [0, 0, -1]],
	"staff": ["torso", [-1.0, 2.6, -5.4], [0.30, 0.95, 0.0], [0, 0, -1]],
	"relic": ["hips", [-3.4, 1.8, -5.6], [0.0, 0.0, -1.0], [0, 1, 0]],
}

func _init(w, p_profile: PlayerProfile, p_input: PlayerInput, p_index: int, p_who: String = "ryohaku") -> void:
	world = w
	profile = p_profile
	input = p_input
	index = p_index
	who = p_who
	body = Body.new({"maggie": "m_", "ryohaku": "h_"}.get(who, who))
	if who == "maggie":
		body.add_strand("hairB", body.head, "head", {"rest": Vector3(0, -1, -0.12), "stiff": 9.0, "grav": 10.0, "back": -0.19, "drag": 0.88})
		body.add_strand("cape", body.torso, "torso", {"rest": Vector3(0, -1, -0.22), "stiff": 7.0, "grav": 10.0, "back": -0.16, "drag": 0.86})
		body.add_strand("tail", body.hips, "hips", {"rest": Vector3(0, -0.35, -1.0), "stiff": 9.0, "grav": 1.0, "back": -0.1, "drag": 0.84, "sway": 0.35})
	elif who == "ryohaku":
		body.add_strand("scA", body.torso, "torso", {"rest": Vector3(0.10, -1, -0.45), "stiff": 4.2, "grav": 7.0, "back": -0.24, "drag": 0.90})
		body.add_strand("scB", body.torso, "torso", {"rest": Vector3(-0.05, -1, -0.45), "stiff": 4.8, "grav": 7.0, "back": -0.24, "drag": 0.89})
		body.add_strand("skL", body.hips, "hips", {"rest": Vector3(0.10, -1, -0.14), "stiff": 9.0, "grav": 9.0, "back": -0.14, "drag": 0.84})
		body.add_strand("skR", body.hips, "hips", {"rest": Vector3(-0.10, -1, -0.14), "stiff": 9.0, "grav": 9.0, "back": -0.14, "drag": 0.84})
	_wnode("dao")
	_shield = Node3D.new()
	body.grip[1].add_child(_shield)
	ModelLib.add_part(_shield, "shield", body.mats)
	_shield_back = Node3D.new()
	_shield_back.position = Vector3(0, 2.4, -5.0) * Body.U - Vector3(0, 0, body.thick)
	_shield_back.quaternion = HeroAnim._shield(Vector3(0, 0.05, -1))
	body.torso.add_child(_shield_back)
	ModelLib.add_part(_shield_back, "shield", body.mats)
	_arrow = Node3D.new()
	_arrow.position = Vector3(0, 0, 0.34)
	body.grip[0].add_child(_arrow)
	ModelLib.add_part(_arrow, "arrow", body.mats)
	trail = Trail.new()
	profile.changed.connect(refresh_equipment)
	refresh_equipment()

## 收納的位置。mirror 是左手那把，掛在另一邊
func _holster(id: String, mirror: bool = false) -> Node3D:
	var hs: Array = HOLSTER[id]
	var x := -1.0 if mirror else 1.0
	var hn := Node3D.new()
	hn.position = Vector3(hs[1][0] * x * Body.HANDS, hs[1][1], hs[1][2] * Body.HANDS) * Body.U
	hn.scale = Vector3.ONE / Body.K
	var to := Vector3(hs[2][0] * x, hs[2][1], hs[2][2])
	if id == "spear" and body.kin in ["fox", "wolf"]:      # 大尾巴的種族：槍直著背在右肩後，不然槍桿會穿過尾巴
		hn.position.x = -7.4 * Body.U
		to.x = 0.05
	elif id == "dagger" and body.kin in ["fox", "wolf"]:      # 短劍掛在腰的兩側，不然橫在腰後會穿過尾巴和斗篷
		hn.position = Vector3(-5.6 * x * Body.HANDS, 1.0, 1.6) * Body.U
		to = Vector3(-0.10 * x, -0.50, -0.86)
	if hs[0] == "hips":      # 腰寬、背厚的種族：掛在腰側的往外，背在背上的往後並順著背的斜度
		hn.position.x += body.wide * signf(hn.position.x)
	elif body.thick > 0.0:
		hn.position.z -= body.thick + 0.38 * (hn.position.y - 0.25) + (0.012 if Gear.cloak else 0.0)
		to.z -= to.y * (0.10 if Gear.cloak else 0.38)      # 披著斗篷時布是直直垂下的，武器不能再順著背往前收
	hn.quaternion = IK.aim(to.normalized(), Vector3(hs[3][0] * x, hs[3][1], hs[3][2]))
	(body.hips if hs[0] == "hips" else body.torso).add_child(hn)
	return hn

## 武器的模型，第一次用到才做
func _wnode(id: String) -> Node3D:
	if _wn.has(id):
		return _wn[id]
	var holder := Node3D.new()
	var hn := _holster(id)
	hn.add_child(holder)
	ModelLib.add_part(holder, Weapons.DEFS[id].model, body.mats)
	_hol[id] = hn
	_wn[id] = holder
	if id == "bow":
		for i in 2:
			var s := Node3D.new()
			holder.add_child(s)
			ModelLib.add_part(s, "bowstr", body.mats, false)
			_str.append(s)
		_bend_string(BOW_MID)
	elif id == "dao":
		_saya = Node3D.new()
		_saya.position = Vector3(0, 0, 5 * 0.036)
		hn.add_child(_saya)
		ModelLib.add_part(_saya, "h_saya", body.mats)
	elif id == "relic":
		_rig = RelicRig.new(self, holder)
	return holder

func _lnode(id: String) -> Array:
	if not _left.has(id):
		var holder := Node3D.new()
		var hn := _holster(id, true)
		hn.add_child(holder)
		ModelLib.add_part(holder, Weapons.DEFS[id].model, body.mats)
		_left[id] = [holder, hn]
	return _left[id]

# ---------- 查詢 ----------
func alive() -> bool:
	return state != "dead"

## 被動的加總。同伴沒有技能，一律是 0
func perk(_key: String, _tag: String = "") -> float:
	return 0.0

## 藏起來了，敵人看不到
## 這個動作要怎麼運鏡：[注視高度, 仰角偏移, 距離偏移, 視角偏移, 快慢]，空的就照平常
func cine() -> Array:
	return []

func hidden() -> bool:
	return false

## 看破（翻滾閃過）、打倒敵人時的額外效果，Hero 用
func dodged() -> void:
	pass

func killed(_e) -> void:
	pass

func weapon_id() -> String:
	return profile.weapon()

func wdef() -> Dictionary:
	return Weapons.get_def(profile.weapon())

## 左手拿的東西：shield 盾、sword 單手劍、dagger 短劍，空的是沒有
func off_id() -> String:
	return profile.off()

## 現在擋得了嗎（盾丟出去的時候不行）
func can_guard() -> bool:
	return not broke

## 隊友的盾罩過來，擋掉 k 成。兩面盾一起罩就算比較厚的那一面
func shelter(k: float) -> void:
	cover_by = maxf(k, cover_by) if cover > 0.0 else k
	cover = 0.2

func has_shield() -> bool:
	return off_id() == "shield"

## 兩手各拿一把
## 手上拿的是直劍：劍身扁、刃在左右兩側
func flat_blade() -> bool:
	return weapon_id() in ["sword", "greatsword", "dagger"]

func dual() -> bool:
	return off_id() in ["sword", "dagger"]

func ammo() -> int:
	var w := wdef()
	return profile.count(w.ammo) if w.has("ammo") else -1

const BOW_MID := Vector3(0, 0.216, 0)      ## 弓弦中點，弓臂末端在前後各 0.612 公尺

## 弦從兩端弓臂拉到 nock（弓的座標）
func _bend_string(nock: Vector3) -> void:
	for i in 2:
		var tip := Vector3(0, 0.216, 0.612 if i == 0 else -0.612)
		var d := nock - tip
		_str[i].transform = Transform3D(Basis(IK.aim(d, Vector3.RIGHT)) * Basis.from_scale(Vector3(1, 1, d.length())), tip)

## 箭搭在弦上、正拉著弓嗎
func nocked() -> bool:
	return weapon_id() == "bow" and state == "draw"

func _step_string() -> void:
	if _str.is_empty():      # 沒帶過弓
		return
	var k := 0.0
	if armed and weapon_id() == "bow":
		k = 1.0 if nocked() else (2.0 + t if state == "shot" and t < 0.5 else 0.0)
	if k == 0.0 and _str_k == 0.0:
		return
	_str_k = k
	if k == 1.0:
		var n: Vector3 = (body.grip[1].transform.affine_inverse() * body.grip[0].transform).origin
		_bend_string(Vector3(0, maxf(BOW_MID.y, n.y), n.z))
	else:
		_bend_string(BOW_MID + Vector3(0, sin(t * 95.0) * 0.045 * exp(-t * 9.0), 0) if k > 0.0 else BOW_MID)

func facing() -> Vector2:
	return Vector2(sin(yaw), cos(yaw))

## 腳底的實際位置
func ground() -> Vector3:
	return Vector3(pos.x, y, pos.y)

func in_cave() -> bool:
	return pos.x > Cave.X0

## 背的東西超過負重上限了（同伴自己會打理，不算）
func heavy() -> bool:
	return not bot and not remote and profile.over() > 0.0

## 動作系統用的持武方式
func style() -> String:
	if not armed:
		return "none"
	var id := weapon_id()
	match id:
		"dao", "sword":
			return "2h" if off_id() == "" else "1h"
		"greatsword":
			return "gs"
		"dagger":
			return "dg"
		"spear":
			return "sp"
		"fist":
			return "fs"
		"staff":
			return "st"
		"relic":
			return "rl"
	return "bow"

func busy() -> bool:
	return state in ["roll", "hurt", "down", "dead", "heal", "tend", "carve", "atk", "climb", "mantle"]

func refresh_equipment() -> void:
	if state in ["draw", "shot", "block", "ready"]:
		set_state("idle")
	_place_weapons()

static func _move_to(n: Node3D, to: Node3D) -> void:
	if n.get_parent() != to:
		n.get_parent().remove_child(n)
		to.add_child(n)

## 帶在身上的武器都看得到：拿在手上，或收在腰間、背上
func _place_weapons() -> void:
	var act := weapon_id()
	var off := off_id()
	holster_side = "hip" if act == "dao" or act == "dagger" else "back"
	for id in _wn:
		_wn[id].visible = false
	for id in _left:
		_left[id][0].visible = false
	for id in profile.carried():
		if id == "fist":
			continue
		var n := _wnode(id)
		n.visible = true
		n.transform = Transform3D.IDENTITY
		var hand: Node3D = body.root if id == "relic" else body.grip[1 if Weapons.DEFS[id].hand == "l" else 0]      # 魔導具不用手拿
		_move_to(n, hand if id == act and armed else _hol[id])
		if id == "spear" and id == act and armed:
			n.position.z = body.haft
		if id == "relic" and not (id == act and armed):
			_rig.still()
	if off in ["sword", "dagger"] and (armed or profile.carried().size() == 1):      # 同伴的第二把短劍收起來就不畫了
		var l := _lnode(off)
		l[0].visible = true
		_move_to(l[0], body.grip[1] if armed else l[1])
	if act == "fist" and _fists.is_empty():
		for i in 2:
			var n := Node3D.new()
			body.hand[i].add_child(n)
			ModelLib.add_part(n, "fist", body.mats)
			_fists.append(n)
	for n in _fists:
		n.visible = act == "fist"
	_saya.visible = "dao" in profile.carried()
	_shield.visible = off == "shield" and armed
	_shield_back.visible = off == "shield" and not armed
	_arrow.visible = false

## 喝蜜鹽角：空著的那隻手拿角，左手的盾或副手武器先放下
func _step_horn() -> void:
	var on := state == "heal"
	if on and _horn == null:
		_horn = Node3D.new()
		body.grip[1].add_child(_horn)
		ModelLib.add_part(_horn, "horn", body.mats)
		_horn.visible = false
	if on:
		_move_to(_horn, body.grip[0 if style() == "bow" else 1])
	if _horn == null or _horn.visible == on:
		return
	_horn.visible = on
	if not on:
		_place_weapons()
		return
	_shield.visible = false
	if _left.has(off_id()):
		_left[off_id()][0].visible = false

## 村民用：什麼都不帶
func hide_weapons() -> void:
	for n in _wn.values() + [_saya, _shield, _shield_back, _arrow]:
		n.visible = false
	for l in _left.values():
		l[0].visible = false

func arm(on: bool, instant: bool = false) -> void:
	if armed == on:
		return
	if instant or weapon_id() == "fist":      # 拳套一直戴著，不用拔
		armed = on
		sheath_t = 0.0
		_place_weapons()
	elif sheath_t <= 0.0:
		sheath_t = SHEATH_T
		_toggle = false
		if world.rift.quiet <= 0.0:
			Sfx.play("draw" if on else "sheath", 1.0, -6.0)

## 核心技能的集氣：靠命中、格擋、看破、討伐累積
func gain_ult(v: float) -> void:
	if not bot:
		var full := ult >= 100.0
		ult = minf(100.0, ult + v)
		if ult >= 100.0 and not full:
			_say("核心技能可以用了", "y")
			Sfx.play("iai_ready", 1.0, -4.0)

## 按下核心鍵。Hero 才有核心技能。key 是玩家親手按的（見 Holds）
func use_core(_key: bool = false) -> void:
	pass

# ---------- 次元斬 ----------
func begin_iai() -> void:
	input.attack = false
	_buf_light = 0.0
	_buf_heavy = 0.0
	arm(false, true)
	set_state("iai")
	iai_p = 0
	iai_c = 0.0
	iai_d = 0.0
	_clicked = false
	_seated = false
	eye_on = false
	vcur = Vector2.ZERO
	world.rift.begin(self)
	Sfx.play("iai_charge", 1.15 / iai_time())      # 錄音的頂點在 1.15 秒，放慢到剛好蓄滿
	Sfx.duck(0.35)

func _step_iai() -> void:
	match iai_p:
		0:
			iai_c = clampf(t / iai_time(), 0.0, 1.0)
			iai_d = 0.03 * smoothstep(0.75, 1.0, iai_c)      # 蓄滿時拇指把刀推出一點
			charge = iai_c
			var c := Vector2.ZERO
			for e in world.enemies:      # 面向敵人最多的方向
				if e.alive() and e.pos.distance_to(pos) < IAI_R and absf(e.y - y) < 6.0:
					c += (e.pos - pos) / maxf(1.0, e.pos.distance_to(pos))
			if c.length() > 0.2:
				dir = c.normalized()
			if input.roll > 0.0 or not input.ult and t < iai_time():      # 翻滾取消或沒蓄滿就鬆手：施放失敗，見 set_state
				input.roll = 0.0
				set_state("idle")
			elif not input.ult:
				iai_p = 1
				t = 0.0
				ult = maxf(0.0, ult - core_cost())
				iai_d = 0.0
				world.rift.slash(self, IAI_R)
				world.add_shake(0.5)
				world.player_event.emit(self, "iai")
				body.root.visible = false
				Sfx.duck(0.0)
				Sfx.stop("iai_charge", 0.06)
				Sfx.play("iai_go")
				Sfx.play("iai_cuts")
		1:
			inv = 0.3
			if t >= IAI_CUT:
				iai_p = 2
				t = 0.0
				dir = -dir      # 斬完背對敵人收刀
				yaw = atan2(dir.x, dir.y)
				body.root.visible = true
				body.reset_pose(ground(), yaw)
				arm(true, true)
				Sfx.play("iai_slide")
		2:
			inv = 0.3
			if t > 0.40 and armed:
				arm(false, true)
			iai_d = lerpf(0.30, 0.05, smoothstep(0.42, IAI_SEAT - 0.03, t)) if t < IAI_SEAT else 0.0
			if t >= IAI_SEAT and not _seated:
				_seated = true
				Sfx.play("iai_click")
			if t >= IAI_CLICK and not _clicked:
				_clicked = true
				_iai_hit()
				_iai_left()
			if t >= IAI_END:
				set_state("idle")
	_wn["dao"].position = Vector3(0, 0, -iai_d if not armed else 0.0)

func core_cost() -> float:
	return 100.0

## 次元斬的傷害倍率
func iai_mul() -> float:
	return profile.melee_mul()

## 刀柄在世界中的位置
func hilt() -> Vector3:
	return _hol["dao"].global_position

## 次元斬蓄滿要幾秒
func iai_time() -> float:
	return IAI_CHARGE

## 次元斬施放失敗，劍勢扣掉幾成
func iai_fail() -> float:
	return 0.5

## 次元斬打在這個敵人身上的那一擊
func iai_info(e) -> Dictionary:
	return {"dmg": IAI_DMG * iai_mul(), "dir": (e.pos - pos).normalized(), "heavy": true, "src": self, "skull": 1.0, "back": 1.0, "stun": 2.2, "rift": true, "lv": 3}

## 收刀那一聲：範圍內同時結算
func _iai_hit() -> void:
	world.rift.shatter(self)
	world.add_shake(1.1)
	Sfx.play("iai_break")
	Sfx.duck(1.0)
	if world.net == null:
		world.combo.release(self, IAI_R)      # 連打 12 下
	else:      # 連線時傷害一次送出
		for e in IaiCombo.within(world, self, IAI_R):
			e.take_hit(iai_info(e))
	world.slow(0.55, 0.30)

## 次元斬斬完還留下什麼。Hero 覺醒後才有
func _iai_left() -> void:
	pass

func set_state(s: String) -> void:
	if state == "iai" and s != "iai":
		_wn["dao"].position = Vector3.ZERO
		body.root.visible = true
		world.rift.stop()
		if iai_p == 0 and not bot and not remote:      # 還沒出手就中斷：扣一半劍勢
			ult *= 1.0 - iai_fail()
			_say("施放失敗", "d")
		if iai_p < 2:
			Sfx.duck(1.0)
			Sfx.stop("iai_charge", 0.12)
	if not bot and not remote and state == "draw" and s != "draw":      # 放箭、翻滾或被打斷時，拉弓的聲音跟著停
		Sfx.stop("bow_draw", 0.03)
	state = s
	t = 0.0
	_hitset.clear()

func respawn(p: Vector2, face: float = 0.0) -> void:
	pos = p
	y = Land.height(p.x, p.y)
	yaw = face
	dir = facing()
	hp = top()
	hot = 0.0
	st = profile.max_st()
	mp = 100.0
	eye_on = false
	eye_lock = 0.0
	aid = 0.0
	combo_i = 0
	warp()

## 瞬間移動後重設所有連續狀態
func warp() -> void:
	y = Land.height(pos.x, pos.y)
	vel = Vector2.ZERO
	vcur = Vector2.ZERO
	vnow = Vector2.ZERO
	vy = 0.0
	on_ground = true
	wall = null
	inv = 0.0
	set_state("idle")
	body.reset_pose(ground(), yaw)
	trail.clear()

func _place() -> void:
	body.root.position = ground()
	body.root.rotation.y = yaw + body.spin

func _say(text: String, kind: String = "") -> void:
	world.say(ground() + Vector3(0, 2.0, 0), text, kind)

# ---------- 每格推進 ----------
func step(dt: float) -> void:
	t += world.feel.pace(self, dt) if Feel.on else dt
	inv = maxf(0.0, inv - dt)
	dodge_t = maxf(0.0, dodge_t - dt)
	lead = maxf(0.0, lead - dt)
	cover = maxf(0.0, cover - dt)
	if remote:
		t -= dt
		world.net.puppet(self, dt)
		present(dt)
		return
	_step_eye(dt)
	_step_down(dt)
	_step_hot(dt)
	var w := wdef()
	var melee: bool = w.type == "melee"
	var pressed := input.attack and not _atk_prev or Feel.on and input.tapped
	input.tapped = false
	var released := not input.attack and _atk_prev
	_atk_prev = input.attack
	if pressed:
		_hold = 0.0
	if input.attack:
		_hold += dt
	_buf_light = maxf(0.0, _buf_light - dt)
	_buf_heavy = maxf(0.0, _buf_heavy - dt)
	charge = 0.0
	var prev_stage := charge_stage
	charge_stage = 0
	charge_max = w.heavy.size() if melee else 0
	var stage := Weapons.heavy_stage(w, _hold) if melee else 0
	if melee and alive():
		# 放開時才出手：按得短是輕擊，按滿蓄力時間是重擊。斜俯視試玩改成按下去就出手，一直按著才接成蓄力
		if Feel.on:
			if pressed:
				_buf_light = 0.3
			elif input.attack and stage > 0:
				_buf_light = 0.0
			own = own and input.attack
		if released:
			if stage == 0 and Feel.on:
				pass
			elif stage == 0:
				_buf_light = 0.3
			else:
				_buf_heavy = 0.35
				_buf_stage = stage
		if input.attack:
			charge = Weapons.heavy_progress(w, _hold)
			charge_stage = stage
			if stage > prev_stage and stage > 1 and state == "ready":      # 蓄到下一段的提示
				Sfx.play("tick", 0.9 + 0.25 * stage)
				rig_flash = 0.7
				_say(w.heavy[stage - 1].name, "y")
	rig_flash = maxf(0.0, rig_flash - dt * 4.0)
	recoil = maxf(0.0, recoil - dt * 5.0)
	var mv := input.world_move()
	var m := minf(1.0, input.move.length())
	var mvn := mv.normalized() if m > 0.15 else Vector2.ZERO
	st_t -= dt
	if st_t <= 0.0 and st < profile.max_st() and alive() and not numb():
		st = minf(profile.max_st(), st + ((0.0 if Guard.on and state == "block" else 10.0) if state == "block" or state == "draw" else (12.0 if state == "heal" else (44.0 if Feel.on else 30.0))) * st_rate() * dt)
	if broke and st >= Guard.BACK:
		broke = false
	combo_t -= dt
	if combo_t <= 0.0:
		combo_i = 0
	var sp := 0.0
	move_dir = dir
	var fast_turn := false
	if input.ult and not _ult_prev:      # 只認「按下去」那一刻，取消或被打斷後要放開重按
		_ult_buf = 0.3
	_ult_prev = input.ult
	if not input.ult:      # 還按著就一直算數：受擊或收招時按下去，恢復後馬上出招
		_ult_buf = maxf(0.0, _ult_buf - dt)
	if _ult_buf > 0.0 and state in ["idle", "run", "block", "ready", "draw"] and on_ground and not bot:
		_ult_buf = 0.0
		use_core(true)
	match state:
		"iai":
			_step_iai()
		"idle", "run":
			if m > 0.15:
				dir = mvn
				move_dir = dir
				sp = _pace(m, dt)
				state = "run"
			else:
				state = "idle"
				rush = 0.0
			if input.swap > 0.0:      # 只有同伴會用到；玩家的這顆鍵是副手，由 Hero 處理
				input.swap = 0.0
				profile.active = 1 - profile.active
				profile.changed.emit()
				Sfx.play("tick", 0.8)
				_say(wdef().name)
			elif input.jump > 0.0 and on_ground:
				_jump()
			elif input.roll > 0.0 and st > 0.0:
				_roll(mvn)
			elif input.item > 0.0:
				input.item = 0.0
				_drink()
			elif _tends():
				_tend()
			elif input.use > 0.0 and world.hand_near(self) != null:
				input.use = 0.0
				body_at = world.hand_near(self)
				var to: Vector2 = body_at.pos - pos
				if to.length() > 0.1:
					dir = to.normalized()
				arm(false, true)
				set_state("carve")
				Sfx.play("cut", 0.7, -10.0)
			elif melee:
				if input.block and st > 0.0 and can_guard():
					set_state("block")
					block_t = 0.0
				elif _buf_heavy > 0.0:
					_melee(Weapons.heavy_attack(w, _buf_stage))
				elif _buf_light > 0.0:
					_melee(_light(w))
				elif input.attack and stage > 0 and st > 0.0:
					set_state("ready")
			elif w.type == "bow":
				if pressed and ammo() <= 0:
					_say("沒有箭", "d")
				elif input.attack and ammo() > 0:
					if st > 0.0:
						set_state("draw")
						draw_t = 0.0
						_bow_sound("bow_draw")
		"atk":
			fast_turn = true
			var a := atk
			if a.anim == "plunge" and not on_ground:      # 還在空中：停在下劈的姿勢直到落地
				t = minf(t, 0.17)
				vy = minf(vy, -9.0)
				sp = 1.5
			if t < a.a1:
				sp = maxf(sp, a.lunge * smoothstep(a.a0 - 0.14, a.a0, t) * (1.0 - smoothstep(a.a0, a.a1 + 0.05, t)))
				if Feel.on and on_ground:
					sp = maxf(sp, world.feel.stride(self, a))
			if a.anim == "dash" and t > a.a0 - 0.08 and t < a.a1 and world.time - _ghost_t > 0.055:
				_ghost_t = world.time
				world.fx.after_image(self, Color(1.0, 0.45, 0.35))
			if own and stage > 0 and _hitset.is_empty() and t < a.a0:      # 按著不放：這一刀不揮了，改成蓄力
				own = false
				st = minf(profile.max_st(), st + a.st * (1.0 - perk("st") / 100.0))
				combo_i = maxi(0, combo_i - 1)
				set_state("ready")
				return
			if Feel.on:
				if _mute and t >= a.a0 * 0.7:
					_mute = false
					_swish(a)
				world.feel.track(self)
			if t >= a.a0 and t <= a.a1 and on_ground:
				_melee_hits(a, w)
				if a.get("quake", false) and not _quaked:      # 崩擊砸地
					_quaked = true
					var hp3 := pos + dir * 1.6
					world.fx.dust(hp3.x, hp3.y, 14, 0.7)
					world.add_shake(0.6)
					Sfx.play("crash")
			var window: float = a.dur - 0.3
			if t > window and t > a.a1 + 0.04 and not a.get("auto", false):
				if input.roll > 0.0 and st > 0.0:
					_roll(mvn)
				elif input.jump > 0.0 and on_ground:
					_jump()
				elif input.block and st > 0.0 and melee and can_guard():
					set_state("block")
					block_t = 0.0
				elif _buf_heavy > 0.0 and melee:
					_melee(Weapons.heavy_attack(w, _buf_stage))
				elif _buf_light > 0.0 and melee:
					_melee(_light(w))
				elif melee and input.attack and stage > 0 and st > 0.0:
					set_state("ready")
			if state == "atk" and t >= a.dur:
				set_state("idle")
		"ready":       # 蓄力中：舉著武器慢慢走，放開就砍
			charge = 1.0
			var e = world.nearest_enemy(pos, 6.0)
			if e != null:
				dir = (e.pos - pos).normalized()
			elif m > 0.15:
				dir = mvn
			if m > 0.15:
				move_dir = mvn
				sp = w.get("charge_speed", 1.6) * m
			if input.roll > 0.0 and st > 0.0:
				_roll(mvn)
			elif input.block and st > 0.0 and can_guard():
				set_state("block")
				block_t = 0.0
			elif not input.attack:
				_melee(Weapons.heavy_attack(w, maxi(1, _buf_stage)), true)
				if state == "ready":
					set_state("idle")
		"block":
			block_t += dt
			var e = world.nearest_enemy(pos, 9.0)
			if e != null:
				dir = (e.pos - pos).normalized()
			elif m > 0.15:
				dir = mvn
			if m > 0.15:
				move_dir = mvn
				sp = 1.8 * m
			if input.roll > 0.0 and st > 0.0:
				_roll(mvn)
			elif _buf_heavy > 0.0:
				_melee(Weapons.heavy_attack(w, _buf_stage))
			elif _buf_light > 0.0:
				_melee(_light(w))
			elif not input.block or st <= 0.0 or not melee or not can_guard():
				set_state("idle")
		"draw":
			draw_t = minf(1.0, draw_t + dt * draw_rate() / w.draw)
			charge = draw_t
			dir = _aim_dir()
			fast_turn = true
			if m > 0.15:
				move_dir = mvn
				sp = 1.7 * m
			if input.roll > 0.0 and st > 0.0:
				_roll(mvn)
			elif not input.attack:
				if draw_t > 0.25:
					_fire(w, draw_t)
				else:
					set_state("idle")
		"shot":
			if t > 0.4 / draw_rate():
				set_state("idle")
		"roll":
			fast_turn = true
			if kao():
				sp = _step_kao()
			else:
				sp = 8.6 * (1.0 - smoothstep(0.3, ROLL_T, t))
			if t >= (KAO_T if kao() else ROLL_T):
				set_state("idle")
		"air":
			if m > 0.15:
				dir = mvn
				move_dir = dir
				sp = _pace(m, dt)
			if melee and (_buf_light > 0.0 or _buf_heavy > 0.0) and y - Land.height(pos.x, pos.y) > 0.5 and st > 0.0:
				arm(true, true)
				_melee(Weapons.PLUNGE)
			elif t > 0.1:
				_try_climb(mvn, m, dt)
			if state == "air" and on_ground:
				set_state("idle")
		"climb":
			_step_climb(dt)
		"mantle":
			var u := clampf(t / MANTLE_T, 0.0, 1.0)
			y = lerpf(cu, wall.y1, smoothstep(0.0, 0.7, u))
			pos = _mfrom.lerp(_mfrom - wall.n * 1.15, smoothstep(0.35, 1.0, u))
			if t >= MANTLE_T:
				wall = null
				y = Land.height(pos.x, pos.y)
				set_state("idle")
		"hurt":
			if t > Grit.HURT[hurt_lv]:
				set_state("idle")
		"down":
			if t > 1.05:
				set_state("idle")
		"heal":
			charge = clampf(t / use_t("tonic"), 0.0, 1.0)
			if m > 0.15:
				dir = mvn
				move_dir = mvn
				sp = SIP_SPEED * m
			if input.roll > 0.0 and st > 0.0:
				_roll(mvn)
			elif t > use_t("tonic"):
				_swallow()
				set_state("idle")
		"tend":
			_step_tend(mvn)
		"carve":      # 剝取：兩秒內不能打也不能擋，推搖桿或翻滾就放棄這一刀
			charge = clampf(t / CARVE_T, 0.0, 1.0)
			if input.roll > 0.0 and st > 0.0:
				_roll(mvn)
			elif m > 0.5 and t > 0.25 or body_at.next_cut().is_empty():
				set_state("idle")
			elif t > CARVE_T:
				world.carve(self, body_at)
				set_state("idle")
	if world.wading(pos, y) and state != "roll":
		sp *= 0.72
	if heavy() and state in ["idle", "run", "air", "roll"]:      # 超重：剛超過就慢一點，愈重愈慢
		sp *= lerpf(0.88, 0.6, profile.over())
	spd = sp
	vel *= exp(-7.0 * dt)
	var goal := move_dir * sp
	if state in ["atk", "roll", "hurt", "down"]:
		vcur = goal
	else:
		var grip := 0.55 if body.kin == "bull" and state != "air" else 1.0      # 塊頭大，起步和煞車都慢一點
		vcur = vcur.move_toward(goal, (16.0 if state == "air" else (40.0 if sp > 0.1 else 34.0)) * grip * dt)
	if state != "climb" and state != "mantle":
		_move(dt)
	else:
		vnow = Vector2.ZERO
	if state in ["idle", "run"] and m > 0.4 and on_ground:
		_try_climb(mvn, m, dt)
	var y0 := yaw
	yaw += angle_difference(yaw, atan2(dir.x, dir.y)) * (1.0 - exp(-(30.0 if fast_turn else 12.0) * dt))
	turn = lerpf(turn, angle_difference(y0, yaw) / maxf(dt, 0.004), 1.0 - exp(-10.0 * dt))
	_step_arm(dt)
	present(dt)

## 把被打的閃白畫上去
func lit() -> void:
	for mt in body.all_mats():
		mt.set_shader_parameter("hit", rig_flash)

## 只更新外觀：姿勢、布料、刀光。連線的其他玩家也走這裡
func present(dt: float) -> void:
	body.fierce = armed
	body.root.position = ground()
	body.root.rotation.y = yaw + body.spin
	HeroAnim.apply(self, dt)
	body.root.rotation.y = yaw + body.spin
	lit()
	var mts := body.all_mats()
	mats_glow(mts)
	world.light_actor(mts, pos)
	_arrow.visible = armed and nocked()
	_step_string()
	_step_horn()
	if armed and _rig != null and weapon_id() == "relic":
		_rig.step(dt)
	body.step_strands(dt, world.time, world.wind_at(self) + (Vector3(0, 7.0 * iai_c, 0) if state == "iai" and iai_p == 0 else Vector3.ZERO))
	_step_trail(dt)

## 這一隻不算擋路
func _clear_of(_e) -> bool:
	return false

func _move(dt: float) -> void:
	vnow = vcur + vel
	var r: Array = world.walk(pos, pos + vnow * dt, y, radius)
	pos = r[0]
	if state != "roll" or kao() and not slip_by:
		for e in world.enemies:
			if not e.alive() or absf(e.y - y) > 1.2 or e.flying or _clear_of(e):
				continue
			var dv: Vector2 = pos - e.pos
			var d := dv.length()
			var lim: float = e.radius + 0.45
			if d < lim and d > 0.01:
				pos = world.walk(pos, e.pos + dv / d * lim, y, radius)[0]
		for o in world.players:
			if o == self or not o.alive() or absf(o.y - y) > 1.0:
				continue
			var dv: Vector2 = pos - o.pos
			if dv.length() < 0.6 and dv.length() > 0.01:
				pos = world.walk(pos, o.pos + dv.normalized() * 0.6, y, radius)[0]
	var gy := Land.height(pos.x, pos.y)
	if on_ground:
		if gy < y - 0.5:      # 走下斷崖
			on_ground = false
			vy = 0.0
			if state in ["idle", "run", "block", "ready"]:
				set_state("air")
		else:
			y = gy
	else:
		vy -= GRAV * dt
		y += vy * dt
		if y <= gy and vy <= 0.0:
			_land(gy)
		elif state in ["idle", "run"]:
			set_state("air")

func _land(gy: float) -> void:
	y = gy
	on_ground = true
	var hard := -vy
	vy = 0.0
	body.sqv -= clampf(hard * 0.22, 0.5, 2.6)
	Sfx.at(world.surface(pos), ground(), 0.85, clampf(hard * 0.8 - 8.0, -6.0, 2.0))
	if hard > 6.0:
		world.fx.dust(pos.x, pos.y, 4 if hard < 11.0 else 9, 0.4)
	if state == "air":
		set_state("idle")
	elif state == "atk" and atk.get("anim", "") == "plunge":
		t = atk.a0 + 0.1
		world.fx.shock(ground(), 2.4)
		world.add_shake(0.5)

## 張得開魔眼嗎
func can_eye() -> bool:
	return who == "ryohaku"

## 張著魔眼要花幾成魔力
func eye_cost() -> float:
	return 1.0

## 魔眼用到見底也不會流血
func dry_eye() -> bool:
	return false

## 魔眼：右眼發亮。開著的時候耗魔力，用到見底會流血淚並暫時張不開
func mats_glow(mts: Array) -> void:
	if can_eye():
		mts[0].set_shader_parameter("glow", 2.2 if eye_on or state == "iai" else 1.0)

func _step_eye(dt: float) -> void:
	eye_lock = maxf(0.0, eye_lock - dt)
	if input.eye > 0.0 and state != "iai" and alive() and can_eye():
		input.eye = 0.0
		if eye_on:
			eye_on = false
			Sfx.play("eyeoff", 1.0, -6.0)
		elif eye_lock > 0.0 or mp < 12.0:
			_say("魔力不足", "d")
		else:
			eye_on = true
			Sfx.play("eye")
	if eye_on:
		mp -= 13.0 * eye_cost() * dt
		if mp <= 0.0:
			mp = 0.0
			eye_on = false
			eye_lock = 6.0 if not dry_eye() else 3.0
			if not dry_eye():
				hp = maxf(1.0, hp - 12.0)
			_say("右眼滲血", "d")
			Sfx.play("eyeoff", 0.7)
			world.fx.blood(ground() + Vector3(dir.x * 0.3, 1.25, dir.y * 0.3), 3, dir * 0.2)
			world.player_event.emit(self, "hurt")
		elif not alive():
			eye_on = false
	elif eye_lock <= 0.0:
		mp = minf(100.0, mp + 4.5 * mp_rate() * dt)

## 倒下以後：同伴會自己爬起來，或由其他人靠近扶起
func _step_down(dt: float) -> void:
	if state != "dead" or not (bot or world.net != null):
		return
	var helper := false
	for o in world.players:
		if o != self and o.alive() and o.pos.distance_to(pos) < 1.7 and absf(o.y - y) < 1.2 and o.state in ["idle", "run", "block"]:
			helper = true
	aid = clampf(aid + dt * (0.55 if helper else -0.4), 0.0, 1.0)
	if bot:
		down_t -= dt
	if aid >= 1.0 or (bot and down_t <= 0.0):
		revive(0.5)
	elif not bot:      # 連線時沒人來扶，過一陣子從重生點回來
		down_t -= dt
		if down_t <= 0.0:
			respawn(world.quest.checkpoint, world.quest.check_yaw)

func revive(k: float) -> void:
	aid = 0.0
	hp = minf(profile.max_hp() * k, top())
	st = profile.max_st()
	inv = 1.5
	set_state("down")
	t = 0.55      # 從倒地的後半段接起身
	Sfx.at("heal", ground())
	_say("站起來了", "g")
	for b in world.buddies:
		if b.me == self:
			b.say("up")

# ---------- 補生命 ----------
## 現在的生命上限。身上有傷會被吃掉一塊，見 Wounds
func top() -> float:
	return profile.max_hp()

## 補血物品剩幾成效果
func drink_mul() -> float:
	return 1.0

## 用這件物品要花幾秒
func use_t(id: String) -> float:
	return Items.CARE[id].t

func _drink() -> void:
	if profile.count("tonic") <= 0:
		_say("沒有蜜鹽角", "d")
	elif hp + hot < top() - 0.5:
		set_state("heal")
		if not bot:
			Sfx.play("step_water", 1.7, -8.0)
	elif top() < profile.max_hp():
		_say("先處理傷口", "d")

## 喝下去了：先回一小截，剩下的慢慢補
func _swallow() -> void:
	profile.use("tonic")
	var k := drink_mul()
	hp = minf(top(), hp + Items.SIP * k)
	hot += Items.SLOW * k
	Sfx.play("heal")
	_say("+%d" % roundi((Items.SIP + Items.SLOW) * k), "g")

func _step_hot(dt: float) -> void:
	if not alive():
		hot = 0.0
	if hot <= 0.0:
		return
	var v := minf(hot, Items.SLOW / Items.SLOW_T * dt)
	hot -= v
	hp = maxf(hp, minf(top(), hp + v))

## 按住藥品鍵，要處理傷口。只有真人玩家會受傷，由 Hero 處理
func _tends() -> bool:
	return false

func _tend() -> void:
	pass

func _step_tend(_mvn: Vector2) -> void:
	set_state("idle")

## 腳踩下去：腳步聲與揚塵
func on_step(p: Vector3) -> void:
	if world.wading(pos, y):
		world.fx.splash(Vector3(p.x, Land.water(p.x, p.z) + 0.05, p.z), 4)
	Sfx.at(world.surface(Vector2(p.x, p.z)), p, 1.0, -9.0 if spd > 3.0 else -14.0)
	if spd > 3.5 and randf() < 0.5:
		world.fx.dust(p.x, p.z, 1, 0.16)

## 刀故意收在鞘裡等著出手，附近有敵人也不要自動拔出來
func _kept() -> bool:
	return false

func _step_arm(dt: float) -> void:
	var e = world.nearest_enemy(pos, 11.0)
	look_at = Vector3.ZERO
	if e != null and e.state != "roam" and absf(e.y - y) < 4.0:
		look_at = e.head_pos()
	var need: bool = look_at != Vector3.ZERO
	if state == "iai":
		return
	if state in ["atk", "ready", "block", "draw", "shot"]:
		_peace = 0.0
		if not armed:
			arm(true, true)
	elif state in ["idle", "run"]:
		if need and not _kept():
			_peace = 0.0
			arm(true)
		else:
			_peace += dt
			if _peace > 4.0:
				arm(false)
	if sheath_t > 0.0:
		sheath_t -= dt
		if sheath_t < SHEATH_T * 0.5 and not _toggle:
			_toggle = true
			armed = not armed
			_place_weapons()

# ---------- 跳躍與攀爬 ----------
## 起跳的力道是平常的幾倍
func spring() -> float:
	return 1.0

func _jump() -> void:
	input.jump = 0.0
	on_ground = false
	vy = JUMP_V * spring()
	st = maxf(0.0, st - 6.0)
	st_t = maxf(st_t, 0.4)
	set_state("air")
	body.sqv += 0.8
	Sfx.play("jump", 1.0, -6.0)
	world.fx.dust(pos.x, pos.y, 3, 0.25)

func _try_climb(mvn: Vector2, m: float, dt: float) -> void:
	if m < 0.4 or st < 5.0:
		_push_t = 0.0
		return
	var w = Land.climb_at(pos, y)
	if w == null or mvn.dot(-w.n) < 0.55:
		_push_t = 0.0
		return
	_push_t += dt
	if _push_t < 0.08:
		return
	_push_t = 0.0
	arm(false, true)
	wall = w
	var tv := Vector2(w.n.y, -w.n.x)
	cu = (pos - w.c).dot(tv)
	y = maxf(y, w.y0 + 0.1)
	vy = 0.0
	on_ground = false
	vcur = Vector2.ZERO
	vel = Vector2.ZERO
	dir = -w.n
	set_state("climb")
	Sfx.play("leaf", 1.0, -6.0)

var _mfrom := Vector2.ZERO

func _step_climb(dt: float) -> void:
	dir = -wall.n
	var tv := Vector2(wall.n.y, -wall.n.x)      # 面對牆時的右手邊
	var up := input.move.y
	var side := input.move.x
	var v := Vector2(side * 1.5, up * (2.1 if up > 0.0 else 2.8))
	st -= (7.0 * minf(1.0, v.length()) + 2.0) * dt
	st_t = 0.5
	cu = clampf(cu + v.x * dt, -wall.w + 0.35, wall.w - 0.35)
	y += v.y * dt
	var k0 := sin(cph)
	cph += (absf(v.y) * 3.6 + absf(v.x) * 3.2) * dt * (1.0 if v.y >= -0.1 else -1.0)
	if signf(k0) != signf(sin(cph)):
		Sfx.at("leaf", ground(), 1.0, -8.0)
		if randf() < 0.6:
			world.fx.leaf_puff(ground() + Vector3(0, 1.4, 0) - Vector3(wall.n.x, 0, wall.n.y) * 0.2, 2)
	pos = wall.c + tv * cu + wall.n * 0.40
	if input.jump > 0.0 or input.roll > 0.0:      # 往後蹬離牆面
		input.jump = 0.0
		input.roll = 0.0
		dir = wall.n
		vel = wall.n * 6.0
		vy = 5.0
		wall = null
		set_state("air")
	elif st <= 0.0:
		st = 0.0
		_say("耐力耗盡", "d")
		vel = wall.n * 2.0
		wall = null
		vy = 0.0
		set_state("air")
	elif y > wall.y1 - 1.05 and up > 0.2:
		_mfrom = pos
		cu = y
		set_state("mantle")
		Sfx.play("grab", 1.0, -4.0)
	elif y <= Land.height(pos.x, pos.y) + 0.02 and up < 0.0:
		y = Land.height(pos.x, pos.y)
		wall = null
		on_ground = true
		set_state("idle")

# ---------- 動作 ----------
func _light(w: Dictionary) -> Dictionary:
	var list: Array = w.light
	var i := combo_i % combo_len(w)
	if i < list.size():
		return list[i]
	var a: Dictionary = list[0].duplicate()
	a.dmg = a.dmg * (1.0 + perk("combo") / 100.0)
	return a

## 輕擊連段有幾下
func combo_len(w: Dictionary) -> int:
	return w.light.size() + (1 if perk("combo") > 0.0 else 0)

func draw_rate() -> float:
	return 1.0 + perk("draw") / 100.0

func run_speed() -> float:
	return RUN_SPEED * (1.0 + perk("run") / 100.0)

var slip_by := false              ## 正在用穿過敵人的走法（借用翻滾的）
var kao_hits: Array = []            ## 這一次鐵山靠撞過誰；null 是已經踏地了
var rush := 0.0                   ## 米諾陶斯跑開了多少（0 剛起跑、1 全速）

## 推搖桿 m 的時候跑多快。米諾陶斯推一半是走路，推到底先慢後快，急轉彎會掉回來
func _pace(m: float, dt: float) -> float:
	if body.kin != "bull":
		return run_speed() * m
	var on := m > 0.9 and on_ground
	rush = clampf(rush + (dt / 1.3 if on else -dt / 0.35) - absf(turn) * dt * 0.35, 0.0, 1.0)
	var top := lerpf(BULL_RUN, BULL_RUSH, rush) * run_speed() / RUN_SPEED
	return BULL_WALK * m / 0.6 if m < 0.6 else lerpf(BULL_WALK, top, (m - 0.6) / 0.4)

## 耐力自然恢復的倍率
func st_rate() -> float:
	return (0.75 if heavy() else 1.0) * (1.0 + perk("regen") / 100.0)

## 魔力自然恢復的倍率
func mp_rate() -> float:
	return 1.0

func roll_cost() -> float:
	return 22.0 * (1.0 - perk("roll") / 100.0) * (1.5 if heavy() else 1.0)

func _roll(mvn: Vector2) -> void:
	st = maxf(0.0, st - roll_cost())
	st_t = 0.75
	if mvn != Vector2.ZERO:
		dir = mvn
	input.roll = 0.0
	set_state("roll")
	world.fx.dust(pos.x, pos.y, 3, 0.3)
	if kao():
		kao_hits = []
		Sfx.play("roll", 0.75)
		return
	inv = 0.36
	Sfx.play("roll")

## 正在用鐵山靠
func kao() -> bool:
	return state == "roll" and body.kin == "bull"

## 鐵山靠的每一格：蹬出去、撞到人、踏地煞住。回傳這一格的速度
func _step_kao() -> float:
	if t >= 0.08 and t < KAO_HIT + 0.08:
		for e in world.enemies:
			if not e.alive() or kao_hits.has(e) or absf(e.y - y) > 1.4:
				continue
			var to: Vector2 = e.pos - pos
			if to.length() < e.radius + 1.05 and (to.length() < 0.2 or absf(dir.angle_to(to)) < 1.1):
				kao_hits.append(e)
				_bump(e, to.normalized() if to.length() > 0.2 else dir)
				if t < KAO_HIT:      # 提早碰到就在這一格撞上去
					t = KAO_HIT
	if t >= KAO_HIT and not kao_hits.has(null):      # 左腳踏地的那一下
		kao_hits.append(null)
		var f := pos + dir * 0.6
		world.fx.dust(f.x, f.y, 9, 0.6)
		world.add_shake(0.45 if kao_hits.size() > 1 else 0.22)
		Sfx.play("slam", 1.0 if kao_hits.size() > 1 else 1.25, 0.0 if kao_hits.size() > 1 else -7.0)
		body.sqv -= 1.6
	if t < 0.07:
		return 1.6
	if t < KAO_HIT:
		return 12.5
	return (2.0 if kao_hits.size() > 1 else 7.5) * (1.0 - smoothstep(KAO_HIT, KAO_HIT + 0.16, t))

## 鐵山靠撞到一隻
func _bump(e, to: Vector2) -> void:
	world.hitstop(0.06)
	world.fx.sparks(Vector3(e.pos.x, y + 1.0, e.pos.y), 5)
	e.take_hit(KAO.merged({"dir": to, "src": self}))

## charged：已經蓄好力，跳過舉起武器的前段。回傳有沒有真的出手（沒耐力就揮不動）
func _melee(a: Dictionary, charged: bool = false) -> bool:
	if st <= 0.0:
		return false
	st = maxf(0.0, st - a.st * (1.0 - perk("st") / 100.0))
	st_t = 0.5 if Feel.on else 0.75
	atk = a
	combo_n += 1
	stomp = false
	arm(true, true)
	set_state("atk")
	_quaked = false
	if charged:
		t = maxf(0.0, a.a0 - 0.1)
	_buf_light = 0.0
	_buf_heavy = 0.0
	combo_i += 1
	combo_t = a.dur + 0.45
	var want := dir
	if input.move.length() > 0.25:
		want = input.world_move().normalized()
	var e = world.nearest_enemy(pos, 5.0, want, 0.1)
	if e == null:
		e = world.nearest_enemy(pos, 3.2)
	dir = (e.pos - pos).normalized() if e != null else want
	own = Feel.on and input.attack and not charged and not a.get("heavy", false)
	_mute = own      # 還不知道是揮一刀還是要蓄力，真的揮下去才出聲
	if not own:
		_swish(a)
	return true

## 完美格擋後的自動反擊
func _auto(a: Dictionary, enemy) -> void:
	atk = a
	combo_n += 1
	stomp = false
	set_state("atk")
	dir = (enemy.pos - pos).normalized()
	_swish(a)

func _swish(a: Dictionary) -> void:
	var s := Tones.swing(self, a)
	Sfx.play(s[0], s[1], s[2] - (3.0 if Feel.on else 0.0))      # 揮空的聲音讓給打中的聲音

func _melee_hits(a: Dictionary, w: Dictionary) -> void:
	for e in world.enemies:
		if not e.alive() or _hitset.has(e) or absf(e.y + e.hover - y) > 1.7 + e.height * 0.5:
			continue
		var ev: Vector2 = e.pos - pos
		var d := ev.length()
		if d - e.radius - 0.05 > a.reach:
			continue
		if d > 0.7 and acos(clampf(ev.dot(dir) / d, -1.0, 1.0)) > a.arc:
			continue
		if Feel.on and not world.feel.touch(self, e, a):
			continue
		_hitset.append(e)
		var counter: bool = a.get("auto", false) and not a.get("blunt", false)
		e.take_hit({"dmg": a.dmg * profile.melee_mul() * (1.2 if lead > 0.0 else 1.0), "dir": ev / maxf(d, 0.001), "heavy": a.get("heavy", false) or counter, "src": self,
			"skull": 1.0 if a.get("auto", false) else 0.6, "back": w.get("back", 1.25), "stun": a.get("stun", 0.0), "blunt": a.get("blunt", false), "counter": counter, "lv": 2 if a.get("heavy", false) or a.get("auto", false) else 1})

func _aim_target():
	if bot and mark != null and mark.alive():
		return mark
	var f := input.ahead()
	return world.nearest_enemy(pos, 34.0, f, 0.72)

func _aim_dir() -> Vector2:
	var e = _aim_target()
	if e != null:
		return (e.pos - pos).normalized()
	return input.ahead()

## 拉弓的聲音，長度跟著動作的快慢走。只給玩家自己，同伴的不出聲
func _bow_sound(n: String) -> void:
	if not bot:
		Sfx.play(n, draw_rate())

func _fire(w: Dictionary, power: float) -> void:
	profile.add(w.ammo, -1)
	st = maxf(0.0, st - w.st)
	st_t = 0.6
	dir = _aim_dir()
	var speed: float = lerpf(w.speed[0], w.speed[1], power)
	var dmg: float = lerpf(w.dmg[0], w.dmg[1], power) * profile.ranged_mul()
	var from := ground() + Vector3(dir.x * 0.7, 1.05, dir.y * 0.7)
	var aim := from + Vector3(dir.x, 0, dir.y) * 20.0
	var e = _aim_target()
	if e != null:
		var tt: float = pos.distance_to(e.pos) / speed
		var ep: Vector2 = e.pos + e.velocity() * tt * 0.5
		aim = Vector3(ep.x, e.y + e.hover + e.height * 0.6 + 0.5 * w.get("gravity", 0.0) * tt * tt, ep.y)
	var lob: Array = []
	if e != null:
		lob = world.projectiles.arc(from, Vector3(aim.x, e.y + e.hover + e.height * 0.6, aim.z), speed)
	if lob.is_empty():
		_loose(w, from, (aim - from).normalized() * speed, dmg, w.gravity, power)
	else:
		_loose(w, from, lob[0], dmg, lob[1], power)
	if bot:      # 同伴放箭依距離變小聲
		Sfx.at("bow", ground(), 1.0, -4.0)
	else:
		Sfx.play("bow")
	vel -= dir * 0.5
	set_state("shot")

## 箭離弦。Hero 改成走 ArtFx，被動才會生效
func _loose(w: Dictionary, from: Vector3, v: Vector3, dmg: float, grav: float, _power: float) -> void:
	world.projectiles.fire(self, w, from, v, dmg * (1.2 if lead > 0.0 else 1.0), grav)

## 戰吼・號令：被隊友的氣勢帶起來
func cheer(secs: float) -> void:
	lead = secs
	_say("號令", "y")

# ---------- 受擊 ----------
## 耐力是不是暫時不會自己回來
func numb() -> bool:
	return false

## 現在的抵抗是幾級（見 Grit）
func resist() -> int:
	if kao():
		return 3
	return 2 if state == "block" and has_shield() else 1

## 挨了這一下但沒有被打斷：扣血、頓一下，動作照做
func _endure(info: Dictionary) -> String:
	hp -= info.dmg
	rig_flash = 0.8
	vel = info.dir * 1.5
	inv = 0.3
	Sfx.play("block", 0.8)
	world.add_shake(0.2)
	_say("撐住", "y")
	return "hit"

## info：dmg、dir（攻擊行進方向）、lv 打斷幾級（三級會倒地）、src 攻擊者、kind。回傳 miss / hit / block / parry
## 看破的判定時間多幾秒
func seer() -> float:
	return 0.0

func take_hit(info: Dictionary) -> String:
	if state == "dead" or inv > 0.0 or state == "mantle":
		if state == "roll" and not kao() and t < 0.26 + seer() and not info.get("area", false):
			world.on_dodge(self)
		return "miss"
	var ward: String = world.fxs.relics.guards(self, info)      # 結界與護符
	if ward != "":
		return ward
	if cover > 0.0:
		info = info.merged({"dmg": info.dmg * (1.0 - cover_by)}, true)
	if kao():
		info = info.merged({"dmg": info.dmg * (1.0 - KAO_CUT)}, true)
	var d: Vector2 = info.dir
	var src = info.src
	var lv := Grit.of(info)
	var down := lv >= 3
	var w := wdef()
	var shut: bool = Guard.on and info.get("hard", false)      # 擋不住的招式
	if shut and state == "block":
		if has_shield() and not info.get("area", false) and st > 0.0:
			info = info.merged({"mass": Guard.MASS}, true)
			shut = false
		else:
			_say("擋不住", "r")
			return _damage(info.dmg, d, lv)
	if state == "block" and facing().dot((src.pos - pos).normalized()) > 0.2:
		var shield := has_shield()
		var window: float = w.parry + perk("parry") / 1000.0 + (0.05 if off_id() == "dagger" and weapon_id() != "dagger" else 0.0)
		if block_t <= window:
			world.hitstop(0.12)
			world.add_shake(0.25)
			Sfx.play("parry")
			world.fx.sparks(ground() + Vector3(dir.x * 0.6, 1.2, dir.y * 0.6), 10)
			_say("完美格擋", "y")
			gain_ult(14.0)
			st = minf(profile.max_st(), st + 15.0)
			mp = minf(100.0, mp + 12.0)
			recoil = 1.0
			if Feel.on:
				world.feel.parry(self, d)
			inv = 0.6
			src.stagger()
			if shield:
				_auto(Weapons.BASH, src)
			elif w.riposte > 0.0:
				var r: Dictionary = Weapons.RIPOSTE.duplicate()
				r.dmg = w.light[0].dmg * w.riposte
				r.anim = w.get("rip", r.anim)
				_auto(r, src)
			world.player_event.emit(self, "parry")
			return "parry"
		var k: float = (Weapons.SHIELD.block if shield else w.block) * (1.0 - perk("guard") / 100.0)
		var red: float = (0.8 if down else 1.0) if shield else (0.4 if down else 0.75)
		if Guard.on:
			k *= Guard.COST * info.get("mass", 1.0)
			red = 1.0 if shield else 1.0 - Guard.CHIP
		st -= info.dmg * k
		st_t = Guard.LATE if Guard.on else 0.9
		if st <= 0.0:
			st = 0.0
			_say("破防", "r" if Guard.on else "d")
			if Guard.on:
				broke = true
				st_t = Guard.BREAK
				Sfx.play("crash", 1.4, -4.0)
				world.hitstop(0.1)
			return _damage(info.dmg * 0.6, d, 2)
		hp -= info.dmg * (1.0 - red)
		vel = d * (6.0 if down else 2.5)
		recoil = 1.0
		body.hit_impulse(_local(d), 0.5)
		Sfx.play("block")
		world.add_shake(0.2)
		if Feel.on:
			world.feel.guard(self, d, info.dmg >= 30.0)
		world.fx.sparks(ground() + Vector3(dir.x * 0.6, 1.2, dir.y * 0.6), 4)
		_say("格擋")
		if hp <= 0.0:
			return _damage(0.0, d, 1)
		return "block"
	if hp > info.dmg and not Grit.breaks(lv, resist()):
		return _endure(info)
	return _damage(info.dmg, d, lv)

func _damage(dmg: float, d: Vector2, lv: int) -> String:
	var down := lv >= 3
	hp -= dmg
	if state == "climb":
		wall = null
		on_ground = false
		vy = 2.0
	vel = d * Grit.BACK[lv]
	body.hit_impulse(_local(d), 1.4 if down else 1.0)
	rig_flash = 1.0
	world.add_shake(0.5 if down else 0.3)
	world.hitstop(0.07)
	if Feel.on:
		world.feel.hurt(self, d, down)
		Sfx.play("punch_heavy" if down else "punch", 0.9, -1.0)
	else:
		world.fx.blood(ground() + Vector3(0, 1.1, 0), 10 if down else 6, d)
	Sfx.play("hurt")
	world.player_event.emit(self, "hurt")
	if hp <= 0.0:
		hp = 0.0
		set_state("dead")
		world.on_player_dead(self)
	else:
		hurt_lv = lv
		set_state("down" if down else "hurt")
		inv = 1.3 if down else Grit.HURT[lv] + 0.2
	return "hit"

func _local(d: Vector2) -> Vector2:
	return Vector2(d.x * cos(yaw) - d.y * sin(yaw), d.x * sin(yaw) + d.y * cos(yaw))

# ---------- 刀光 ----------
func _step_trail(dt: float) -> void:
	var id := weapon_id()
	trail.plain = Flare.SILVER if id == "dao" else Reap.GLOW      # 刀是銀白，其他武器是月色的藍（主人 2026-12-24 定的）
	if state == "atk" and BLADE_LEN.has(id) and not atk.get("blunt", false) and not atk.get("plain", false) and t > atk.a0 - 0.05 and t < atk.a1 + 0.06 and (not Feel.on or _hitset.is_empty()):      # 砍進身體之後就不再有刀光
		var x: Transform3D = body.root.transform * body.T * body.grip[0].transform
		var l: float = BLADE_LEN[id]
		var big := 1.22 if atk.get("heavy", false) else 1.08
		trail.add(x * Vector3(0, 0, l * (0.68 if id == "spear" else 0.30)), x * Vector3(0, 0, l * big))
	trail.step(dt * (2.2 if Feel.on and world.feel.stuck(self) else 1.0))
