class_name Body
## 人形：關節節點、雙手反向運動學、腿、布料與表情。姿勢由 HeroAnim 填進 tg，這裡負責平滑與擺放。

const U := 0.045                 ## 一格體素的公尺數，姿勢數值都以格為單位書寫
const K := 1.15                  ## 整隻的放大倍率：模型先縮到和姿勢數值同樣的肩高，再放大。和 tools/art/chars.py 的 K 相同
const HANDS := 0.82              ## 肩膀比姿勢數值窄，手的左右位置跟著收
const HEAD := 0.90               ## 頭的大小
const SIZES := {"X2": 1.02, "X3": 0.98, "Q2": 1.06, "Q3": 1.01, "K2": 1.08, "K3": 1.06}      ## 各種族整隻的大小
## 各族身體有多寬、多厚：從胯下 0.12 公尺到肩膀分九層，每層 [半寬, 前面多厚, 後面多厚]（從模型量的，胸口空間）
const TRUNK := {
	"X2": [-0.12, 0.386, [[0.167, 0.1, 0.20], [0.146, 0.102, 0.15], [0.13, 0.099, 0.081], [0.121, 0.095, 0.069], [0.124, 0.104, 0.077], [0.135, 0.114, 0.106], [0.140, 0.116, 0.130], [0.150, 0.111, 0.13], [0.173, 0.092, 0.13]]],
	"X3": [-0.12, 0.381, [[0.173, 0.104, 0.20], [0.155, 0.103, 0.15], [0.139, 0.1, 0.095], [0.117, 0.095, 0.09], [0.095, 0.09, 0.09], [0.098, 0.099, 0.09], [0.102, 0.118, 0.09], [0.105, 0.113, 0.09], [0.115, 0.073, 0.09]]],
	"Q2": [-0.12, 0.418, [[0.183, 0.14, 0.20], [0.166, 0.15, 0.15], [0.146, 0.154, 0.094], [0.13, 0.154, 0.082], [0.125, 0.154, 0.083], [0.130, 0.157, 0.124], [0.140, 0.153, 0.14], [0.150, 0.146, 0.14], [0.163, 0.123, 0.133]]],
	"Q3": [-0.12, 0.40, [[0.186, 0.103, 0.146], [0.166, 0.104, 0.15], [0.147, 0.103, 0.097], [0.121, 0.093, 0.05], [0.099, 0.092, 0.04], [0.102, 0.1, 0.05], [0.114, 0.122, 0.067], [0.115, 0.121, 0.085], [0.122, 0.077, 0.089]]],
	"K2": [-0.12, 0.419, [[0.294, 0.30, 0.159], [0.278, 0.29, 0.165], [0.259, 0.269, 0.20], [0.24, 0.244, 0.21], [0.225, 0.243, 0.22], [0.234, 0.222, 0.22], [0.240, 0.235, 0.22], [0.251, 0.24, 0.22], [0.27, 0.22, 0.22]]],
	"K3": [-0.12, 0.419, [[0.287, 0.28, 0.105], [0.243, 0.27, 0.096], [0.209, 0.25, 0.08], [0.168, 0.237, 0.05], [0.163, 0.236, 0.05], [0.168, 0.268, 0.057], [0.174, 0.282, 0.062], [0.180, 0.27, 0.09], [0.185, 0.22, 0.084]]],
}

## 嘴巴在頭的哪裡（從模型量的），喝東西時杯口對準這裡
const LIPS := {"X2": Vector3(0, 0.055, 0.195), "X3": Vector3(0, 0.045, 0.19), "Q2": Vector3(0, 0.05, 0.23), "Q3": Vector3(0, 0.05, 0.195), "K2": Vector3(0, 0.06, 0.37), "K3": Vector3(0, 0.055, 0.25)}
## 右邊下巴旁邊，拉弓的手停在這裡
const BROW := {"X2": [Vector3(0, 0.12, 0.01), Vector3(0.14, 0.15, 0.18)], "X3": [Vector3(0, 0.12, 0.01), Vector3(0.14, 0.15, 0.18)], "Q2": [Vector3(0, 0.12, 0.05), Vector3(0.135, 0.15, 0.18)], "Q3": [Vector3(0, 0.12, 0.0), Vector3(0.14, 0.16, 0.19)], "K2": [Vector3(0, 0.19, 0.09), Vector3(0.17, 0.21, 0.28)], "K3": [Vector3(0, 0.18, 0.07), Vector3(0.16, 0.20, 0.24)]}      ## 頭多大（不算角和耳朵）
const JAW := {"fox": Vector3(-0.075, 0.035, 0.05), "wolf": Vector3(-0.085, 0.03, 0.06), "bull": Vector3(-0.14, 0.03, 0.10)}

var root := Node3D.new()
var k := K
var headk := HEAD                ## 這一隻的頭、手放大幾倍（模型工作台會調）
var handk := 1.0
var pre := "h_"
var mats: Array                  ## 武器與刀鞘共用的材質
var rig: RigMesh
var _reg := {}
var near := 0.0                   ## 靠近鏡頭幾公尺內開始變透明
var hips: Node3D
var torso: Node3D
var head: Node3D
var au: Array = [null, null]     ## 0 右、1 左
var al: Array = [null, null]
var hand: Array = [null, null]
var grip: Array = [null, null]   ## 握點，武器掛在這裡
var fing: Array = [null, null]   ## 三根手指（有做分開手指的種族才有）
var thum: Array = [null, null]
var _hole: Array = [Vector3.ZERO, Vector3.ZERO]      ## 握把孔離手腕多遠
var _fold: Array = [0.0, 0.0]    ## 手腕往前臂的哪一邊折（弧度）
var _gr: Array = [0.0, 0.0]      ## 握緊程度：0 放鬆、1 握住
var _on: Array = [Quaternion.IDENTITY, Quaternion.IDENTITY]       ## 上一格手相對武器的方向
var _roll: Array = [Vector3.ZERO, Vector3.ZERO]                   ## 上一格前臂正面朝哪裡
var _rel: Array = [Quaternion.IDENTITY, Quaternion.IDENTITY]      ## 握著的時候手腕相對前臂的轉法；放開武器後從這裡慢慢轉回去
var ears: Array = []
var legs: Array = []
var strands: Array = []
var eyeo: Node3D
var eyec: Node3D
var eyeb: Node3D                 ## 戰鬥狀態的眼睛，只有麥琪有
var fierce := false              ## 戰鬥狀態（拿著武器）
var tg := Pose.new()
var cur := Pose.new()
var ph := 0.0                    ## 步態相位
var lean := Vector2.ZERO         ## 加速與轉彎造成的傾斜（前後、左右）
var imp := Vector3.ZERO          ## 受力搖晃（俯仰、偏轉、側傾），彈簧會拉回來
var impv := Vector3.ZERO
var sq := 0.0                    ## 重心壓縮（落地、重踏）
var sqv := 0.0
var spin := 0.0                  ## 招式帶動的整體轉身
var whirl := 0.0                 ## 正在原地轉圈的程度，轉圈時一腳當軸、一腳提起來
var _spun := 0.0                 ## 上一格轉到哪裡
var shut := 0.0                  ## 閉眼剩餘秒數
var H := Transform3D.IDENTITY    ## 骨盆在根空間
var T := Transform3D.IDENTITY    ## 軀幹在根空間
var _hy := 0.5
var _to := Vector3.ZERO
var _he := Vector3.ZERO
var sh: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _ua := 0.19
var _la := 0.19
var _ha := 0.063
var _hipw := 0.0
var wide := 0.0                   ## 比標準體型寬、厚多少公尺，收起來的武器照這個往外、往後讓
var thick := 0.0
## 手腳長度和標準體型差很多的種族：姿勢的數值照自己的肩寬、手臂、腿長換算，站得開、伸得直，不會縮成一團
const KIN := {"K2": "bull", "K3": "bull", "Q2": "wolf", "Q3": "wolf", "X2": "fox", "X3": "fox"}
const GEAR := {"bull": 1.2, "wolf": 1.05, "fox": 1.0}       ## 手上的東西照體型放大
var kin := ""                     ## 獸人是哪一族
var fit := false
var _slab := PackedFloat32Array()      ## 這一族的 TRUNK 拆成一片三個數：半寬、半厚、中心往前多少。空的就不避開身體
var _low := 0.0                   ## 身體最低、最高到哪裡
var _top := 0.0
var _has: Array[bool] = [false, false]      ## 兩手有沒有拿東西
var _aim: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]      ## 這一格兩隻手要去的地方（胸口空間，已經避開身體）
var _moved: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]     ## 為了避開身體，手現在挪了多少
var _hc := Vector3.ZERO          ## 頭的中心（胸口空間）
var _palm: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]      ## 上一格手腕離握點多遠
var _soft := 1.0
var _quick := 1.0
var blade: Array[float] = [0.0, 0.0]    ## 兩手的刀身有多長（胸口空間）；0 是不用避開身體
var _dodge: Array = [Quaternion.IDENTITY, Quaternion.IDENTITY]      ## 刀身為了避開身體轉了多少
var butt := 0.0                   ## 握點後面還有多長（槍尾、大劍的柄），也不能穿過身體
var _via: Array = [0.0, 0.0]       ## 這次換動作，刀要繞開身體多少
var _vax: Array = [Vector3.UP, Vector3.UP]
var _pl: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]      ## 上一格手肘朝哪裡
var _dt := 0.016
var _sk := 0.0                    ## 收招融回備戰姿勢，融到哪裡
var _sway: Array = [[Vector3.UP, 0.0, 0.0], [Vector3.UP, 0.0, 0.0]]
var was_at := Vector3.ZERO       ## 上一格人在哪裡
var haft := 0.0                   ## 長槍往前挪多少再握：胸膛厚的種族握在槍尾附近，槍桿才不會從肚子穿過去
var tall := 1.95                  ## 頭頂再高一點的地方離地多高，名字寫在這裡
const TAIL_GAP := 0.235           ## 尾巴中線和小腿中線至少離多遠：靴筒半徑加尾巴半徑
var boots := false                ## 穿著皮靴
var cape := false                 ## 背後披著斗篷
var strap := false                ## 左手拿盾
var _strap := 0.0                 ## 盾繞著正中心轉了多少，讓把手和前臂垂直
var _brow := [Vector3(0, 0.12, 0.02), Vector3(0.13, 0.13, 0.13)]      ## 頭當成一顆橢圓球：中心（頭的空間）、三個方向的半徑
var _br := Vector3(0.13, 0.13, 0.13)      ## 上面的半徑，最短的一邊，以及離中心多遠（平方）就不用算了
var _thin := 0.13
var _far2 := 0.1
var _hi := Basis.IDENTITY        ## _hb 反過來
var _hb := Basis.IDENTITY        ## 頭朝哪裡（胸口空間）
var _turn: Array = [0.0, 0.0]    ## 手肘為了不穿過身體，比姿勢寫的多轉了多少
var ar := 1.0                     ## 手臂、腿、肩寬是標準體型的幾倍
var lr := 1.0
var xr := 1.0
var gear := 1.0
var tail := 0.0                   ## 雙手武器的另一隻手最遠握到握點後面多少公尺
var pace := 0.0                   ## 走跑的姿勢用的速度，比真的速度慢一點點跟上，起跑和停下才不會一格就換姿勢
var haul := 0.0                  ## 拿刀的手：備戰 0、走路垂在身側 0.5、跑步拖在身後 1，比腳步慢一點跟上
var close := 0.0                  ## 手伸在身前時不必讓開裙子和腰包的程度：長劍照真實劍術的站姿與招式 1，其他的招式 0
static var front := false          ## 獸人拿劍、打刀走路跑步：持在胸前（開）還是拖在身後（關）
static var real := false          ## 長劍的動作照真實劍術（LongSword），不然照原本的
var _clip := ""
var _bt := 1.0
var _bd := 0.1
var _ov := Pose.new()            ## 切換動作那一瞬間與新姿勢的差，之後衰減到零
var _blink := 2.0
var _time := 0.0
var _nf := -1.0
## 尾巴：一根骨頭加彈簧，尾尖留在空氣裡慢半拍才跟上，碰到地面會自己抬高
var _tn: Node3D
var _to_tail := Vector3.ZERO
var _td := Vector3.DOWN           ## 站著不動時從尾根指到尾尖
var _tlen := 0.0
var _tp := Vector3.INF            ## 尾尖在世界裡的位置
var _tv := Vector3.ZERO

func _init(prefix: String) -> void:
	pre = prefix
	near = 0.0 if prefix == "h_" else 3.3
	mats = ModelLib.make_mats(0.0, near)
	var parts := {}
	_reg = parts
	k = K * float(SIZES.get(prefix, 1.0))
	root.scale = Vector3.ONE * k
	hips = _node(root, "hips")
	torso = _node(hips, "torso")
	head = _node(torso, "head")
	var pv := func(n: String) -> Vector3: return ModelLib.pivot(pre + n)
	_hy = pv.call("hips").y
	_to = pv.call("torso") - pv.call("hips")
	_he = pv.call("head") - pv.call("torso")
	eyeo = _node(head, "eyeo")
	eyec = _node(head, "eyec")
	eyec.visible = false
	if ModelLib.has_part(pre + "eyeb"):
		eyeb = _node(head, "eyeb")
		eyeb.visible = false
	var sc := _node(torso, "scarf")
	if KIN.has(prefix) and ModelLib.has_part(pre + "tail"):      # 麥琪的尾巴另外用布料算（add_strand），不走這裡
		_tn = sc
		_to_tail = pv.call("scarf") - pv.call("hips")
		_td = pv.call("tail") - pv.call("scarf")
		_tlen = _td.length() * k
		_td = _td.normalized()
	for i in 2:
		var s: String = "R" if i == 0 else "L"
		sh[i] = pv.call("armU" + s) - pv.call("torso")
		au[i] = _node(torso, "armU" + s)
		al[i] = _node(torso, "armL" + s)
		hand[i] = _node(torso, "hand" + s)
		if (pre + "fing" + s) in ModelLib.rig_parts(pre):
			fing[i] = _node(torso, "fing" + s)
			thum[i] = _node(torso, "thum" + s)
			_hole[i] = pv.call("grip" + s) - pv.call("hand" + s)
		grip[i] = Node3D.new()
		torso.add_child(grip[i])
		var g := Leg.new()
		g.nu = _node(root, "legU" + s)
		g.nl = _node(root, "legL" + s)
		g.nf = _node(root, "foot" + s)
		g.s = pv.call("legU" + s) - pv.call("hips")
		g.a = pv.call("legU" + s).y - pv.call("legL" + s).y
		g.b = pv.call("legL" + s).y - pv.call("foot" + s).y
		g.h = pv.call("foot" + s).y
		g.off = 0.5 if i == 0 else 0.0
		g.base = Vector2(g.s.x * k, 0.0)
		legs.append(g)
	_ua = pv.call("armUR").y - pv.call("armLR").y
	_la = pv.call("armLR").y - pv.call("handR").y
	_ha = 1.4 * U
	if ModelLib.has_part(pre + "hipw"):
		_hipw = ModelLib.pivot(pre + "hipw").x
	if ModelLib.has_part(pre + "back"):
		wide = ModelLib.pivot(pre + "back").x
		thick = -ModelLib.pivot(pre + "back").z
	kin = KIN.get(prefix, "")
	if kin != "":
		fit = true
		if TRUNK.has(prefix):
			var tr: Array = TRUNK[prefix]
			_low = tr[0]
			_top = tr[1]
			for c: Array in tr[2]:
				_slab.append_array([c[0], (c[1] + c[2]) * 0.5, (c[1] - c[2]) * 0.5])
		_brow = BROW.get(prefix, _brow)
		_br = _brow[1]
		_thin = minf(_br.x, minf(_br.y, _br.z))
		_far2 = pow(maxf(_br.x, maxf(_br.y, _br.z)) * (1.0 + 0.1 / _thin), 2.0)
		gear = GEAR[kin]
		haft = 0.42 if kin == "bull" else 0.0
		ar = (_ua + _la + _ha) / 0.431
		lr = (float(legs[0].a) + float(legs[0].b)) / 0.432
		for g in legs:
			g.soft = true
		xr = absf(sh[1].x - sh[0].x) * 0.5 / 0.212
	if ModelLib.has_part(pre + "earL"):
		ears = [_node(head, "earR"), _node(head, "earL")]
	cur.r = Vector3(-7, -2, 1) * U
	cur.l = Vector3(7, -2, 1) * U
	var l: Array = []
	for n in ModelLib.rig_parts(pre):
		l.append(parts[n.substr(2)])
	rig = RigMesh.new(pre, l, near, 1.7)
	root.add_child(rig)
	if pre == "Q2" and not Gear.list().is_empty():
		if not Gear.bare:
			Gear.dress(rig, Gear.list())
		cape = Gear.cloak
		boots = "boots" in Gear.list()
	if rig.skinned:
		tall = rig.mesh.get_aabb().end.y * k + 0.12

func _node(parent: Node3D, name: String) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	_reg[name] = n
	if name in ["eyeo", "eyec", "eyeb"]:
		n.position = Vector3.ZERO
	elif name.begins_with("ear"):
		n.position = ModelLib.pivot(pre + name) - ModelLib.pivot(pre + "head")
	return n

## 加一條會飄的布料或毛髮。母節是 hips、torso 或 head
func add_strand(name: String, parent: Node3D, pname: String, cfg: Dictionary) -> Strand:
	var s := Strand.new()
	s.node = Node3D.new()
	s.node.position = ModelLib.pivot(pre + name) - ModelLib.pivot(pre + pname)
	parent.add_child(s.node)
	s.length = ModelLib.bend_len(pre + name)
	s.mats = ModelLib.make_bend_mats(s.length, near)
	s.length *= k
	ModelLib.add_part(s.node, pre + name, s.mats)
	for k in cfg:
		s.set(k, cfg[k])
	strands.append(s)
	return s

## 離鏡頭 d 公尺以內開始用網點變透明（外框也要一起）
func set_near(d: float) -> void:
	if absf(d - _nf) < 0.03:
		return
	_nf = d
	var l := [rig.mat, rig.line_mat] + mats
	for s in strands:
		l.append_array(s.mats)
	if rig.top_mat != null:
		l.append(rig.top_mat)
	for m in l:
		m.set_shader_parameter("near_fade", d)

func all_mats() -> Array:
	var l := [rig.mat]
	for i in range(0, mats.size(), 2):
		l.append(mats[i])
	if rig.top_mat != null:
		l.append(rig.top_mat)
	for s in strands:
		l.append(s.mats[0])
	return l

func hit_impulse(dir_local: Vector2, power: float) -> void:
	impv += Vector3(dir_local.y * 9.0, -dir_local.x * 5.0, -dir_local.x * 6.0) * power

func reset_pose(at: Vector3, yaw: float) -> void:
	root.position = at
	root.rotation = Vector3(0, yaw, 0)
	for g in legs:
		var w := at + Basis(Vector3.UP, yaw) * Vector3(g.base.x, 0, g.base.y)
		g.place(w, yaw)
	for s in strands:
		s.reset()
	_clip = ""
	imp = Vector3.ZERO
	impv = Vector3.ZERO
	sq = 0.0
	sqv = 0.0
	spin = 0.0
	whirl = 0.0
	_spun = 0.0

## 招式帶著整個人轉圈：根節點先轉到這一格的方向，兩隻腳跟著轉。回傳轉完朝哪裡
func whirl_feet(yaw: float, dt: float) -> float:
	var d := angle_difference(_spun, spin)
	_spun = spin
	root.rotation.y = yaw + spin
	if absf(d) > 0.0005:
		for g in legs:
			g.ride(root.position, d)
	var fast := smoothstep(4.0, 12.0, absf(d) / maxf(dt, 0.004)) * signf(d)
	whirl = fast if absf(fast) > absf(whirl) else whirl * exp(-16.0 * dt)
	return root.rotation.y

## 手比標準體型長、肩膀比較寬的人：手垂在身體兩側時，照手臂長度與肩寬放遠；兩手往中間握武器時不變
func _reach(i: int, t: Vector3) -> Vector3:
	var r := (_ua + _la + _ha) / 0.504
	var sg := -1.0 if i == 0 else 1.0
	if _hipw > 0.0:      # 穿裙子、掛腰包的人：垂下來的手讓開，不要插進裙子
		var low := smoothstep(sh[i].y - 0.18, sh[i].y - 0.38, t.y) * smoothstep(0.06, 0.13, t.x * sg)
		return Vector3(sg * lerpf(t.x * sg, maxf(t.x * sg, _hipw), low), t.y - 0.03 * low, t.z)
	if not rig.skinned or r < 1.12:
		return t
	var a := Vector3(0.198 * sg, 0.297, 0.0)
	return t.lerp(sh[i] + (t - a) * r + Vector3(0.09 * sg, -0.09, 0.03), smoothstep(0.08, 0.17, t.x * sg))

## 標準體型的胸口座標換成自己的，以及反過來
func _fit(t: Vector3) -> Vector3:
	return Vector3((sh[0].x + sh[1].x) * 0.5 + t.x * HANDS * xr, sh[0].y + (t.y - 0.256) * ar, sh[0].z + t.z * ar)

func _unfit(p: Vector3) -> Vector3:
	return Vector3((p.x - (sh[0].x + sh[1].x) * 0.5) / (HANDS * xr), 0.256 + (p.y - sh[0].y) / ar, (p.z - sh[0].z) / ar)

## 手臂幾乎伸直、朝 dir（胸口的方向）垂著時，手在哪裡
func hang(i: int, dir: Vector3) -> Vector3:
	return _unfit(sh[i] + dir.normalized() * (_ua + _la + _ha) * 0.95)

## 拉弓：弦拉到下巴旁邊，弓往 dir 伸直。回傳兩手在根空間的位置和拉滿有多長
func nock(g: Pose, dir: Vector3, d: float) -> Array:
	var spot: Vector3 = JAW[kin]
	var jaw: Vector3 = T * (_he + Basis(g.ne) * (spot * headk))
	var e: Vector3 = jaw - T * sh[1]
	var far := (_ua + _la + _ha) * 0.95
	var m := -e.dot(dir) + sqrt(maxf(e.dot(dir) * e.dot(dir) - e.length_squared() + far * far, 0.0))
	m *= lerpf(0.62, 1.0, smoothstep(0.0, 0.8, d))      # 搭箭時弓離身體近，一邊推弓一邊拉弦
	return [jaw + dir * m, m]

## 喝東西時手放哪裡，杯口才會對到嘴巴：way 是杯口朝哪邊，cup 是杯口離握點多遠
func sip(g: Pose, way: Quaternion, cup: float) -> Vector3:
	var lip: Vector3 = LIPS[pre]
	return _unfit(_he + Basis(g.ne) * (lip * headk) - way * Vector3(0, 0, cup * gear / k))

## 站立時腳的位置（世界公尺，相對角色中心）、離地時腳的位置（根空間）
func plant(at: Vector2, side: float) -> Vector2:
	if not fit:
		return at
	var g: Leg = legs[0 if side < 0.0 else 1]
	return Vector2(g.s.x + (at.x / K - 0.084 * side) * lr, at.y / K * lr) * k + Vector2(0.0, g.s.z * k * 0.5)

func sole(at: Vector3, side: float) -> Vector3:
	if not fit:
		return at
	return Vector3(legs[0 if side < 0.0 else 1].s.x + (at.x - 0.084 * side) * lr, at.y * lr, at.z * lr)

## 從骨盆量的腳位置（蹲跳、盤坐這類整個人離地的姿勢）
func tuck(at: Vector3) -> Vector3:
	return Transform3D(Basis(tg.hr), Vector3(0, 0.52, 0) + tg.hp) * at if fit else H * at

## 兩手握同一把武器：另一隻手一定落在握把上，不會因為換算體型就離開
func _both(i: int, g: Pose) -> Vector3:
	var o := g.r if i == 1 else g.l
	var m := g.l if i == 1 else g.r
	var w := (g.rq if i == 1 else g.lq) * Vector3(0, 0, 1)
	var t := _fit(m)
	if tail <= 0.0 or _armed(i) or not _armed(1 - i):
		return t
	var d := m - o
	var u := d.dot(w)
	var on := 1.0 - smoothstep(0.03, 0.09, (d - w * u).length())
	if on <= 0.0:
		return t
	var far := -minf(-u * ar, tail / k) if u < 0.0 else u * ar
	return t.lerp(_fit(o) + w * far, on)

## 點在身體裡面多深（公尺，外面是負的）。out 回傳最近往哪裡出去
func deep(q: Vector3) -> float:
	var y := q.y
	var past := _low - y if y < _low else maxf(y - _top, 0.0)      # 超出上下兩端多少
	if past > 0.2:
		return -1.0
	var u := (y - _low) / (_top - _low) * 9.0 - 0.5
	var i := clampi(int(u), 0, 7)
	var f := clampf(u - i, 0.0, 1.0)
	i *= 3
	var hx := _slab[i] + (_slab[i + 3] - _slab[i]) * f
	var rz := _slab[i + 1] + (_slab[i + 4] - _slab[i + 1]) * f
	var x := q.x / hx
	var z := (q.z - _slab[i + 2] - (_slab[i + 5] - _slab[i + 2]) * f) / rz
	return (1.0 - sqrt(x * x + z * z)) * (hx if hx < rz else rz) - past

## 點在頭裡面多深，f 是把頭當成幾倍大。離得遠就只回傳 -1
func brow(q: Vector3, f := 1.0) -> float:
	var d := q - _hc
	if d.length_squared() > _far2:
		return -1.0
	return (1.0 - (_hi * d / (_br * f)).length()) * _thin * f

## 從頭的中心指過來的 r，往哪裡離開頭最快
func _off(r: Vector3) -> Vector3:
	return (_hb * (_hi * r / (_br * _br))).normalized()

## 從身體裡面往外推的方向：在前半邊就往前，在側邊就往旁邊
func _out(q: Vector3) -> Vector3:
	var e := 0.01
	var d := thick_of(q)
	var o := Vector3(d - thick_of(q + Vector3(e, 0, 0)), 0.0, d - thick_of(q + Vector3(0, 0, e)))
	return o.normalized() if o.length() > 1e-5 else Vector3(0, 0, 1)

## 武器要讓開的東西：身體，加上背後的斗篷（披著的時候）。手臂不用讓開斗篷，布蓋在手臂上是對的
func thick_of(q: Vector3) -> float:
	return maxf(deep(q), _cape(q)) if cape else deep(q)

## 點在斗篷和背之間、靠中間的那一塊裡面多深（公尺，外面是負的）
func _cape(q: Vector3) -> float:
	if q.y < -0.13 or q.y > 0.42:
		return -1.0
	var u := clampf((q.y + 0.07) / 0.45, 0.0, 1.0)
	var c := lerpf(-0.135, -0.075, u)      # 布的下襬離背比較遠
	var hx := lerpf(0.19, 0.14, u)      # 比布窄：只擦到布邊的時候武器照原本的走，由 _drape 把布頂開
	var x := q.x / hx
	var z := (q.z - c) / 0.10
	var r := sqrt(x * x + z * z)
	if r < 0.02:
		return 0.10
	return minf((1.0 - r) * r / sqrt(x * x / (hx * hx) + z * z / 0.01), 0.10)

## 兩隻手要去哪裡：手不陷進身體、刀身不穿過身體、手臂繞得到。兩手握同一把武器時整把一起挪，刀身才不會離手
func _plan(g: Pose) -> void:
	for i in 2:
		_aim[i] = _reach_for(i, g)
	if _slab.is_empty():
		return
	_hb = Basis(g.ne)
	_hi = _hb.inverse()
	_hc = _he + _hb * (_brow[0] as Vector3)
	var raw: Array = _aim.duplicate()
	var both := _joined(g)
	var way: Array = [g.rq, g.lq]
	var free := false      # 本來就什麼都沒碰到
	for n in 2:
		var ok := _push(both)
		ok = _shove(way, both) and ok
		ok = _duck(way, both) and ok
		ok = _turn_away(way, both) and ok
		if not _draw_in(g, both) and ok:
			free = n == 0
			break
		if n == 1:      # 手被拉回來之後武器可能又碰到身體，這時只轉武器、不再挪手
			_turn_away(way, both)
	# 挪開的量慢慢加、慢慢收，手才不會一格跳過去
	for i in 2:
		var need: Vector3 = _aim[i] - (raw[i] as Vector3)
		_moved[i] = _moved[i].lerp(need, _quick if need.length() > _moved[i].length() else _soft)
		_aim[i] = (raw[i] as Vector3) + _moved[i]
		var q: Quaternion = g.rq if i == 0 else g.lq
		_dodge[i] = (_dodge[i] as Quaternion).slerp((way[i] as Quaternion) * q.inverse(), _soft).normalized()
		if i == 0:
			g.rq = (_dodge[i] as Quaternion) * q
		else:
			g.lq = (_dodge[i] as Quaternion) * q
	if both:      # 副手留在握把上
		var m := 0 if _armed(0) else 1
		var w: Vector3 = (g.rq if m == 0 else g.lq) * Vector3(0, 0, 1)
		var d: Vector3 = _aim[1 - m] - _aim[m]
		_aim[1 - m] = _aim[m] + w * d.dot(w)
		_within(m, w)
	if free and _moved[0].length_squared() + _moved[1].length_squared() < 1e-6 and (_dodge[0] as Quaternion).get_angle() + (_dodge[1] as Quaternion).get_angle() < 0.004:
		return
	var fin: Array = [g.rq, g.lq]      # 慢慢挪的量還沒跟上時，剩下的一次挪開、轉開
	var late := false
	for n in 2:
		var ok := _push(both, 0.0)
		ok = _shove(fin, both, 0.0) and ok
		ok = _turn_away(fin, both) and ok
		if ok:
			break
		late = true
	if late:
		g.rq = fin[0]
		g.lq = fin[1]
		if both:
			var m := 0 if _armed(0) else 1
			_within(m, (fin[m] as Quaternion) * Vector3(0, 0, 1))

## 揮得快的時候挪動的量跟不上，手臂會被拉長：主手太遠就整把拉近，副手太遠就順著握把滑回來。m 是主手，w 是武器朝哪裡
func _within(m: int, w: Vector3) -> void:
	for i: int in [m, 1 - m]:
		var most := (_ua + (_la if _palm[i].length() > 0.04 else _la + _ha)) * 1.03
		var d: Vector3 = _aim[i] + _palm[i] - sh[i]
		if d.length() <= most:
			continue
		if i == m:
			var back := d.normalized() * (d.length() - most)
			_aim[0] = _aim[0] - back
			_aim[1] = _aim[1] - back
			continue
		var u := d.dot(w)
		var h := u * u - d.length_squared() + most * most
		var x := (_aim[i] - _aim[m]).dot(w)
		var to := x - u + signf(u) * sqrt(maxf(h, 0.0))      # 握把上最近一個搆得到的地方
		if absf(to) < 0.13 or to * x < 0.0:
			to = signf(x) * minf(0.13, absf(x))
		_aim[i] = _aim[m] + w * to

## 武器會穿過身體的話轉開，另一隻手跟著握把走。回傳是不是本來就沒事
func _turn_away(way: Array, both: bool) -> bool:
	var fine := true
	for i in 2:
		if blade[i] <= 0.0 or not _armed(i):
			continue
		var r := _part(_aim[i], way[i], blade[i])
		if r.get_angle() < 0.002:
			continue
		fine = false
		way[i] = r * (way[i] as Quaternion)
		if both:
			_aim[1 - i] = _aim[i] + r * (_aim[1 - i] - _aim[i])
	return fine

## 手（握點和手腕）陷進身體裡就往外推，至少離身體 gap。回傳是不是本來就沒事
func _push(both: bool, gap := 0.045) -> bool:
	for n in 3:
		var none := true
		for i in 2:
			var q: Vector3 = _aim[i]
			var w: Vector3 = q + _palm[i]      # 手腕離握點十幾公分，也要在身體外面
			if deep(w) > deep(q):
				q = w
			var d := deep(q) + gap
			if d <= 0.001:
				continue
			none = false
			var o := _out(q) * d
			_aim[i] = _aim[i] + o
			if both:
				_aim[1 - i] = _aim[1 - i] + o
		if none:
			return n == 0
	return false

## 長槍的槍尾、大劍的柄從身體裡面穿過去時，整把往旁邊挪出來，離身體 gap。回傳是不是本來就沒事
func _shove(way: Array, both: bool, gap := 0.03) -> bool:
	if butt <= 0.0:
		return true
	var fine := true
	for i in 2:
		if blade[i] <= 0.0 or not _armed(i):
			continue
		var d: Vector3 = (way[i] as Quaternion) * Vector3(0, 0, 1)
		var n := Vector3(d.z, 0.0, -d.x)
		if n.length() < 0.2:      # 直立著拿：手推出去就夠了
			continue
		n = n.normalized()
		var o: Vector3 = _aim[i]
		var to := Vector3((-0.6 if i == 0 else 0.6) + o.x * 2.0, 0.0, 0.4 + o.z * 2.0)
		if n.dot(to) < 0.0:
			n = -n
		for m in 5:
			var worst := 0.0
			for l: float in [-butt, -butt * 0.7, -butt * 0.4, 0.15, 0.3, 0.45]:
				if absf(l) > 0.08:
					worst = maxf(worst, thick_of(_aim[i] + d * l) + gap)
			if worst < 0.003:
				break
			fine = false
			_aim[i] = _aim[i] + n * worst
			if both:
				_aim[1 - i] = _aim[1 - i] + n * worst
	return fine

## 舉過頭的武器，握把和手不貼著頭：整把往頭外面挪。回傳是不是本來就沒事
func _duck(way: Array, both: bool) -> bool:
	var fine := true
	for i in 2:
		if blade[i] <= 0.0 or not _armed(i):
			continue
		var d: Vector3 = (way[i] as Quaternion) * Vector3(0, 0, 1)
		for m in 4:
			var worst := 0.0
			var at := Vector3.ZERO
			for l: float in [-butt, -butt * 0.5, 0.0, 0.12]:
				var c: Vector3 = _aim[i] + d * l
				var e := brow(c) + 0.05
				if e > worst:
					worst = e
					at = c - _hc
			if worst < 0.003:
				break
			fine = false
			var o := _off(at).slide(d)
			if o.length() < 0.2:
				o = Vector3(0, 1, 0).slide(d)
			_aim[i] = _aim[i] + o.normalized() * worst
			if both:
				_aim[1 - i] = _aim[1 - i] + o.normalized() * worst
	return fine

## 胸膛厚的人手繞不到身體另一邊：把手（連同武器）往自己肩膀前面拉回來，拉到手臂搆得到、也不穿過身體為止
func _draw_in(g: Pose, both: bool) -> bool:
	var any := false
	for i in 2:
		var t: Vector3 = _aim[i]
		if _can(i, t, g):
			continue
		any = true
		if both and not _armed(i):      # 副手先順著握把滑，滑到最近一個搆得到的地方
			var o: Vector3 = _aim[1 - i]
			var u := (t - o).length()
			var w := (t - o) / maxf(u, 0.001)
			var far := maxf(u, 0.95) if tail > 0.5 else u      # 長槍可以往前握
			var got := false
			for n in range(1, 15):
				for sg: float in [-1.0, 1.0]:
					var x := u + sg * n * 0.05
					if x >= 0.14 and x <= far and _can(i, o + w * x, g):
						t = o + w * x
						got = true
						break
				if got:
					break
			if got:
				_aim[i] = t
				continue
			t = o + w * minf(u, 0.15)
			_aim[i] = t
		var s: Vector3 = sh[i]
		var r := _ua + _la + _ha
		var to := s + Vector3(-s.x * 0.5, clampf(t.y - s.y, -0.25, 0.2), r * 0.84) if both and tail > 0.5 else s + Vector3(0.0, clampf(t.y - s.y, -0.25, 0.25), r * 0.75)
		var lo := 0.0
		var hi := 1.0
		for n in 4:
			var mid := (lo + hi) * 0.5
			if _can(i, t.lerp(to, mid), g):
				hi = mid
			else:
				lo = mid
		_aim[i] = t.lerp(to, hi)
		if both:
			_aim[1 - i] = _aim[1 - i] + (to - t) * hi
	return any

## 手臂搆得到 t，而且至少有一個折法不會穿過身體
const BENDS: Array[float] = [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5, 2.0, -2.0, 2.6, -2.6]
func _can(i: int, at: Vector3, g: Pose) -> bool:
	var s: Vector3 = sh[i]
	var t: Vector3 = at + _palm[i]
	var b := _la if _palm[i].length() > 0.04 else _la + _ha
	if s.distance_to(t) > (_ua + b) * 1.02:
		return false
	_bow_of(s, t, _ua, b, g.rp if i == 0 else g.lp)
	if _arm_in(s, t, _bent(_turn[i]), 0.01) <= 0.01:
		return true
	for a: float in BENDS:
		if _arm_in(s, t, _bent(a), 0.01) <= 0.01:
			return true
	return false

## 刀身會穿過身體或頭時，以握點 o 為軸把刀轉開。回傳要多轉多少
func _part(o: Vector3, q: Quaternion, long: float) -> Quaternion:
	var all := Quaternion.IDENTITY
	long = minf(long, 1.1)      # 再遠就碰不到自己了
	var last := Vector3.ZERO
	for n in 8:
		var d := (all * q) * Vector3(0, 0, 1)
		var worst := 0.0
		var far := 1.0
		var up := false      # 最深的地方在頭裡
		for m in 10:
			var l := lerpf(0.16, long, m / 6.0) if m < 7 else -butt * (m - 6) / 3.0
			if absf(l) < 0.10:
				continue
			var c := o + d * l
			var e := thick_of(c) + 0.02
			if e > worst:
				worst = e
				far = l
				up = false
			e = brow(c)
			if e > worst:
				worst = e
				far = l
				up = true
		if worst < 0.002:
			break
		var at := o + d * far
		var way := _off(at - _hc) if up else _out(at)
		if way.dot(last) < -0.1:      # 一下往前、一下往後推會轉不出去
			way = last
		way = way.slide(d)
		if way.length() < 0.05:
			way = Vector3(0, 0, 1).slide(d)
		last = way
		all = Quaternion(d.cross(way.normalized() * signf(far)).normalized(), minf(atan2(worst, absf(far)) * 1.1, 0.6)) * all
	return all

## 兩隻手是不是握著同一把武器
func _joined(g: Pose) -> bool:
	for i in 2:
		if _armed(i) and not _armed(1 - i):
			var w: Vector3 = (g.rq if i == 0 else g.lq) * Vector3(0, 0, 1)
			var d: Vector3 = _aim[1 - i] - _aim[i]
			var u := d.dot(w)
			return absf(u) < 0.95 and (d - w * u).length() < 0.10
	return false

## 手臂從肩膀 s 到手腕 t，手肘在 e 的時候會不會穿過身體，最深的地方多深。超過 cap 就不再往下算
func _arm_in(s: Vector3, t: Vector3, e: Vector3, cap := 9.0) -> float:
	cap -= 0.035
	var c := s.lerp(e, 0.75)
	var h := (e + t) * 0.5
	var m := maxf(deep(e), deep(c))
	if m > cap:
		return m + 0.035
	# 要伸到身體另一邊就從前面過，不從背後繞
	var sg := signf(s.x)
	var z := s.z * 0.5
	if c.y < s.y:
		m = maxf(m, minf(-c.x * sg, z - c.z))
	if e.y < s.y:
		m = maxf(m, minf(-e.x * sg, z - e.z))
	if h.y < s.y:
		m = maxf(m, minf(-h.x * sg, z - h.z))
	if t.y < s.y:
		m = maxf(m, minf(-t.x * sg, z - t.z))
	if m > cap:
		return m + 0.035
	m = maxf(m, maxf(deep(h), maxf(deep((e + h) * 0.5), deep((h + t) * 0.5))))
	if m <= cap and (e.y > _top or t.y > _top):      # 手舉高時也不要穿過頭和脖子
		var neck := Vector3(0, _he.y, 0.0)
		var a := e.lerp(t, 0.35)
		var b := e.lerp(t, 0.7)
		m = maxf(m, 0.09 - sqrt(minf(minf(c.distance_squared_to(neck), e.distance_squared_to(neck)), minf(a.distance_squared_to(neck), b.distance_squared_to(neck)))))
		m = maxf(m, maxf(maxf(brow(c, 0.85), brow(e, 0.85)), maxf(brow(a, 0.85), brow(b, 0.85))))
	return m + 0.035

## 手肘能在哪個圓圈上：圓心，以及朝 pole 折和朝旁邊九十度折各是多少。a、b 是上臂和前臂長
var _ring: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
func _bow_of(s: Vector3, t: Vector3, a: float, b: float, pole: Vector3) -> void:
	var d := t - s
	var l := clampf(d.length(), 0.02, (a + b) * 0.999)
	var n := d.normalized()
	var h := (a * a + l * l - b * b) / (2.0 * l)
	var p := (pole - n * pole.dot(n)).normalized() * sqrt(maxf(0.0, a * a - h * h))
	_ring[0] = s + n * h
	_ring[1] = p
	_ring[2] = n.cross(p)

func _bent(a: float) -> Vector3:
	return _ring[0] + _ring[1] * cos(a) + _ring[2] * sin(a)

## 手肘往哪邊折才不會讓手臂穿過身體：從姿勢寫的方向開始往兩邊找，找最近的一個
func _elbow(i: int, t: Vector3, pole: Vector3, b: float, dt: float) -> Vector3:
	var s: Vector3 = sh[i]
	var n := (t - s).normalized()
	var p := pole - n * pole.dot(n)
	if p.length_squared() < 1e-5:
		return pole
	var was: float = _turn[i]
	var want := 0.0
	if dt > 0.0:
		_bow_of(s, t, _ua, b, p)
	if dt > 0.0 and _arm_in(s, t, _bent(0.0), 0.0) > 0.0:
		var best := 9.0
		var least := 9.0
		for sg: float in [1.0, -1.0]:
			for k in range(1, 12):
				var a := sg * k * 0.24
				var d := _arm_in(s, t, _bent(a), least)
				if d <= 0.0:      # 在這一步和上一步之間找到剛好不碰到的角度
					var lo := a - sg * 0.24
					var hi := a
					for _j in 3:
						var mid := (lo + hi) * 0.5
						if _arm_in(s, t, _bent(mid), 0.0) > 0.0:
							lo = mid
						else:
							hi = mid
					var c := absf(hi) + absf(hi - was) * 0.5
					if least > 0.0 or c < best:
						best = c
						want = hi
					least = 0.0
					break
				elif d < least and least > 0.0:
					least = d
					want = a
	if dt > 0.0:
		_turn[i] = lerpf(was, want, 1.0 - exp(-(70.0 if absf(want) > absf(was) else 30.0) * dt))
	# 手臂剛好掃過姿勢指定的那個方向時，手肘會一格翻到另一邊：每格最多轉一點點
	var to := p.rotated(n, _turn[i]).normalized()
	var old := _pl[i].slide(n)
	if old.length() > 0.05:
		old = old.normalized()
		to = old.rotated(n, clampf(old.signed_angle_to(to, n), -_dt * 32.0, _dt * 32.0))
	if dt > 0.0:
		_pl[i] = to
	return to

## 手離肩膀太近時，手肘往哪邊折會一格一個樣，看起來就是整條手臂在抖：往身體前面推出去一點
func _clear(i: int, t: Vector3) -> Vector3:
	var d: Vector3 = t - sh[i]
	var least := (_ua + _la + _ha) * 0.40
	var side := Vector2(d.x, d.y).length()
	var front := sqrt(maxf(least * least - side * side, 0.0))
	if d.length() < least and absf(d.z) < front:
		t.z = sh[i].z + front
	return t

func _target(i: int, g: Pose) -> Vector3:
	return _aim[i] if fit else _reach_for(i, g)

func _reach_for(i: int, g: Pose) -> Vector3:
	if fit:
		var t := _clear(i, _both(i, g))
		if _hipw > 0.0 and t.y < sh[i].y - 0.18:      # 穿裙子、掛腰包：垂下的手讓開（伸在身前的不用）
			var sg := -1.0 if i == 0 else 1.0
			if t.x * sg > 0.10:
				t.x = lerpf(sg * maxf(t.x * sg, _hipw * smoothstep(0.18, 0.38, sh[i].y - t.y)), t.x, close if t.z > 0.2 else 0.0)
		return t
	return _reach(i, (g.r if i == 0 else g.l) * Vector3(0.66 if rig.skinned else HANDS, 1.0, 1.0))

func _armed(i: int) -> bool:
	return _has[i]

## 每格開始時看一次兩手有沒有拿東西
func look_hands() -> void:
	for i in 2:
		_has[i] = false
		for n in grip[i].get_children():
			if n is Node3D and n.visible:
				_has[i] = true
				break

## 手握住東西時，那個東西的方向；空手回傳零。另一隻手靠在同一把武器的握把上也算握住
func _held(i: int, g: Pose) -> Vector3:
	var o := 1 - i
	if _armed(i):
		return (g.rq if i == 0 else g.lq) * Vector3(0, 0, 1)
	if _armed(o):
		var w: Vector3 = (g.rq if o == 0 else g.lq) * Vector3(0, 0, 1)
		var d := _target(i, g) - _target(o, g)
		var u := d.dot(w)
		if absf(u) < (0.70 if fit else 0.40) and (d - w * u).length() < 0.10:
			return w
	return Vector3.ZERO

## 手腕轉到讓握把穿過拳心。武器順著前臂時，手腕最多折到 lim。
## 武器愈貼著前臂，往哪一邊折就愈不確定（差一點點就整個翻面），所以記住上一格折的方向，貼得愈近轉得愈慢
func _wrist(i: int, f: Basis, w: Vector3, dt: float) -> Basis:
	const LIM := 0.80
	var d := w.dot(f.y)
	var p := w - f.y * d
	var n := p.length()
	var to := atan2(p.dot(f.x), p.dot(f.z)) if n > 1e-3 else float(_fold[i])
	var z := w
	if absf(d) > LIM:
		var sure := smoothstep(0.08, 0.60, n)
		var step := dt * 60.0 * sure * sure
		_fold[i] = float(_fold[i]) + clampf(angle_difference(_fold[i], to), -step, step) if sure < 1.0 else to
		z = (f.x * sin(_fold[i]) + f.z * cos(_fold[i])) * sqrt(1.0 - LIM * LIM) + f.y * LIM * signf(d)
	else:
		_fold[i] = to
	var y := (f.y - z * f.y.dot(z)).normalized()
	return Basis(y.cross(z), y, z)

## 前臂分攤多少扭轉：平常一半；扭到快半圈時收回來，跨過半圈那一格才不會整條前臂翻面
static func _share(a: float) -> float:
	return a * 0.5 * (1.0 - smoothstep(1.9, PI, absf(a)))

## 手腕現在的方向：握著就照武器轉，剛放開就從原本握的樣子慢慢轉回前臂
func _bend(i: int, f: Basis, w: Vector3, dt: float, u: float) -> Basis:
	var q := f.get_rotation_quaternion()
	if w != Vector3.ZERO:
		_rel[i] = q.inverse() * _wrist(i, f, w, dt).get_rotation_quaternion()
	return Basis(q.slerp(q * (_rel[i] as Quaternion), u))

## 武器順著前臂時，手腕往哪邊折有兩個答案，會在一格之內跳到另一個：每格最多轉 most，跳格就變成很快的轉動
func _calm(i: int, b: Basis, wq: Quaternion, most: float) -> Basis:
	var k := (wq.inverse() * b.get_rotation_quaternion()).normalized()
	var a := (_on[i] as Quaternion).angle_to(k)
	return Basis(wq * (_on[i] as Quaternion).slerp(k, most / a)) if a > most else b

## 揮得太快、上面那個限制跟不上時，手腕會往回折斷：折超過 70 度就放手讓它追上去
func _hinge(f: Basis, slow: Basis, now: Basis) -> Basis:
	var a := slow.y.angle_to(f.y)
	var z := now.y.angle_to(f.y)
	if a < 1.2 or a - z < 0.05:
		return slow
	return Basis(slow.get_rotation_quaternion().slerp(now.get_rotation_quaternion(), clampf((a - 1.2) / (a - z), 0.0, 1.0)))

## 圓盾繞著正中心轉都一樣：轉到把手和前臂垂直，手腕才不會折到背後去
func _buckle(g: Pose, dt: float) -> void:
	IK.solve(sh[1], _target(1, g), _ua, _la + _ha, g.lp, -1.0)
	var q := Basis(g.lq)
	var z := q.x.cross(IK.lo.y)
	if z.length() > 0.2:
		var to := q.z.signed_angle_to(z, q.x)
		var d := angle_difference(_strap, to)
		if absf(d) > PI * 0.5:      # 把手兩頭都能握，選比較近的
			d -= signf(d) * PI
		_strap = wrapf(_strap + d * (1.0 - exp(-24.0 * dt)), -PI, PI)
	g.lq = Quaternion(q.x.normalized(), _strap) * g.lq

## 有手指骨頭的手臂：拿東西時手腕跟著武器、手指握緊；空手時手指放鬆垂著
func _grasp(i: int, g: Pose, dt: float) -> void:
	if i == 1 and strap and _armed(1):
		_buckle(g, dt)
	var w := _held(i, g)
	_gr[i] = move_toward(_gr[i], 0.0 if w == Vector3.ZERO else 1.0, dt * 9.0)
	var u: float = smoothstep(0.0, 1.0, _gr[i])
	var pole: Vector3 = g.rp if i == 0 else g.lp
	var raw := pole
	if not _slab.is_empty():
		pole = _elbow(i, _target(i, g), raw, _la + _ha, dt if u <= 0.0 else 0.0)
	IK.solve(sh[i], _target(i, g), _ua, _la + _ha, pole, -1.0)
	var tip := IK.tip
	var f := IK.lo.orthonormalized()
	var at := IK.mid + IK.lo * Vector3(0, -_la, 0)
	var b := f
	var wq := g.rq if _armed(0) else g.lq
	var most := dt * 60.0 * 0.55 if dt > 0.0 else TAU
	if u > 0.0:
		for n in 2:      # 手腕轉了，前臂也要跟著挪，算兩次就夠近
			b = _bend(i, f, w, dt if n == 0 else 0.0, u)
			if not _slab.is_empty():
				pole = _elbow(i, at.lerp(tip - b * _hole[i], u), raw, _la, dt if n == 1 else 0.0)
			IK.solve(sh[i], at.lerp(tip - b * _hole[i], u), _ua, _la, pole, -1.0)
			f = IK.lo.orthonormalized()
	b = _bend(i, f, w, 0.0, u) if u > 0.0 else f
	b = _hinge(f, _calm(i, b, wq, most), b)      # 只改最後畫出來的樣子，不回頭影響上面的計算，不然會兩邊拉扯、一直抖
	if u > 0.0:      # 手腕最後轉成這樣，手臂要照著再算一次，握把才會剛好在拳心
		IK.solve(sh[i], at.lerp(tip - b * _hole[i], u), _ua, _la, pole, -1.0)
		f = IK.lo.orthonormalized()
	_on[i] = (wq.inverse() * b.get_rotation_quaternion()).normalized()
	var r := f.inverse() * b
	var h := Transform3D(b, IK.tip if u > 0.0 else at)
	_palm[i] = (h.origin - tip) * u
	au[i].transform = Transform3D(IK.up, sh[i])
	var fa := IK.lo * Basis(Vector3.UP, _share(atan2(r.z.x, r.z.z)))      # 前臂分攤一半的扭轉
	var ax := fa.y.normalized()
	var was: Vector3 = (_roll[i] as Vector3).slide(ax)
	if was.length() > 0.1:
		var turn := was.signed_angle_to(fa.z, ax)
		if absf(turn) > most:
			fa = Basis(ax, signf(turn) * most - turn) * fa
	_roll[i] = fa.z.normalized()
	al[i].transform = Transform3D(fa, IK.mid)
	hand[i].transform = h
	var c: String = "R" if i == 0 else "L"
	var o: Vector3 = ModelLib.pivot(pre + "hand" + c)
	var sg: float = (1.0 if i == 0 else -1.0) * (1.0 - float(_gr[i]))
	fing[i].transform = h * Transform3D(Basis(Vector3(0, 0, 1), -0.88 * sg), (ModelLib.pivot(pre + "fing" + c) - o) * handk)
	thum[i].transform = h * Transform3D(Basis(Vector3(0, 0, 1), -0.70 * sg), (ModelLib.pivot(pre + "thum" + c) - o) * handk)
	grip[i].transform = Transform3D(Basis(g.rq if i == 0 else g.lq).scaled(Vector3.ONE * gear / k), tip.lerp(h * _hole[i], u))

## 換動作時，刀從一邊轉到另一邊，最短的路常常從自己身體裡面穿過去：先看路上會不會碰到，會的話繞過去
func _detour(clip: String) -> void:
	for i in 2:
		var w := _way_round(i, cur, tg)
		_vax[i] = w[0]
		_via[i] = w[1]
		if not clip.begins_with("atk"):      # 繞遠路要多一點時間，不然快到看不清
			_bd = maxf(_bd, w[2])

## 收招融回備戰姿勢 r，k 從 0 到 1。刀一樣繞開身體
func settle(g: Pose, r: Pose, k: float) -> void:
	if k <= 0.0:
		return
	if k < _sk or _sk <= 0.0:
		for i in 2:
			_sway[i] = _way_round(i, g, r)
	_sk = k
	g.mix(r, k)
	var arc := sin(PI * k)
	if absf(_sway[0][1]) > 0.0:
		g.rq = Quaternion(_sway[0][0], float(_sway[0][1]) * arc) * g.rq
	if absf(_sway[1][1]) > 0.0:
		g.lq = Quaternion(_sway[1][0], float(_sway[1][1]) * arc) * g.lq

## 從姿勢 g 換到 r，第 i 隻手的刀要繞著哪根軸、多彎多少才不會掃過自己，以及至少要幾秒
func _way_round(i: int, g: Pose, r: Pose) -> Array:
	if blade[i] <= 0.0 or not _armed(i):
		return [Vector3.UP, 0.0, 0.0]
	var a := g.rq if i == 0 else g.lq
	var b := r.rq if i == 0 else r.lq
	var p := _fit(g.r if i == 0 else g.l)
	var q := _fit(r.r if i == 0 else r.l)
	var da := a * Vector3(0, 0, 1)
	var db := b * Vector3(0, 0, 1)
	var far := da.angle_to(db)
	if far < 0.9:
		return [Vector3.UP, 0.0, 0.0]
	var ax := (db - da).normalized()
	var best := 0.0
	var least := 9.0
	for n in 13:      # 少彎一點、從身體前面走比較好，碰到身體最不好
		var th := (n + 1) / 2 * 0.4 * (1.0 if n % 2 == 1 else -1.0)
		var m := 0.0
		var back := 0.0
		for f: float in [0.25, 0.5, 0.75]:
			var o := p.lerp(q, f)
			var d := Quaternion(ax, th * sin(PI * f)) * (a.slerp(b, f) * Vector3(0, 0, 1))
			back = maxf(back, -d.z)
			for l: float in [0.2, 0.4, 0.6, 0.8, -butt * 0.6, -butt]:      # 刀身和柄尾都不要碰到
				var c := o + d * minf(l, blade[i])
				m = maxf(m, maxf(thick_of(c) + 0.03, brow(c)))
		if n == 0 and m <= 0.06:      # 本來只擦到一點點就不繞，手腕比較自然
			break
		m = m * 10.0 + absf(th) * 0.15 + back * 0.5
		if m < least:
			least = m
			best = th
	return [ax, best, minf((far + absf(best)) / 14.0, 0.28)]

## 把根空間的點換到胸口空間（要先呼叫 frame()）
func chest(p: Vector3) -> Vector3:
	return _unfit(T.affine_inverse() * p) if fit else T.affine_inverse() * p

func frame(g: Pose) -> void:
	H = Transform3D(Basis(g.hr), Vector3(0, _hy, 0) + g.hp * lr)
	T = H * Transform3D(Basis(g.tr), _to)

## 每格最後呼叫。clip 換了就用 blend 秒把舊姿勢融進新動作
func apply(dt: float, clip: String, blend: float) -> void:
	_time += dt
	look_hands()
	if clip != _clip:
		_clip = clip
		_bd = maxf(blend, 0.001)
		_bt = 0.0
		_ov.hp = cur.hp - tg.hp
		_ov.r = cur.r - tg.r
		_ov.l = cur.l - tg.l
		_ov.rp = cur.rp - tg.rp
		_ov.lp = cur.lp - tg.lp
		_ov.hr = cur.hr * tg.hr.inverse()
		_ov.tr = cur.tr * tg.tr.inverse()
		_ov.ne = cur.ne * tg.ne.inverse()
		_ov.rq = cur.rq * tg.rq.inverse()
		_ov.lq = cur.lq * tg.lq.inverse()
		if fit:
			_detour(clip)
	_bt += dt
	cur.copy(tg)
	if _bt < _bd:
		var u := _bt / _bd
		var w := 1.0 - u * u * (3.0 - 2.0 * u)
		cur.hp += _ov.hp * w
		cur.r += _ov.r * w
		cur.l += _ov.l * w
		cur.rp += _ov.rp * w
		cur.lp += _ov.lp * w
		var id := Quaternion.IDENTITY
		cur.hr = id.slerp(_ov.hr, w) * tg.hr
		cur.tr = id.slerp(_ov.tr, w) * tg.tr
		cur.ne = id.slerp(_ov.ne, w) * tg.ne
		cur.rq = id.slerp(_ov.rq, w) * tg.rq
		cur.lq = id.slerp(_ov.lq, w) * tg.lq
		if fit:
			var arc := sin(PI * w)
			if _via[0] != 0.0:
				cur.rq = Quaternion(_vax[0], float(_via[0]) * arc) * cur.rq
			if _via[1] != 0.0:
				cur.lq = Quaternion(_vax[1], float(_via[1]) * arc) * cur.lq
	# 彈簧：受力搖晃與重心壓縮
	var h := minf(dt, 0.033)
	impv += (-imp * 190.0 - impv * 15.0) * h
	imp += impv * h
	sqv += (-sq * 260.0 - sqv * 19.0) * h
	sq = clampf(sq + sqv * h, -0.24, 0.08)
	var gp := cur
	var shake := Quaternion.from_euler(imp.clampf(-0.9, 0.9))
	H = Transform3D(Basis(gp.hr * Quaternion.IDENTITY.slerp(shake, 0.35)), Vector3(0, _hy + sq * lr, 0) + gp.hp * lr)
	hips.transform = H
	torso.transform = Transform3D(Basis(gp.tr * Quaternion.IDENTITY.slerp(shake, 0.75)), _to)
	T = H * torso.transform
	head.transform = Transform3D(Basis(gp.ne * Quaternion.IDENTITY.slerp(shake, -0.35)).scaled(Vector3.ONE * headk), _he)
	if fit:
		_soft = 1.0 - exp(-36.0 * dt)
		_quick = 1.0 - exp(-75.0 * dt)
		_dt = dt
		_plan(gp)
	for i in 2:
		if fing[i] != null:
			_grasp(i, gp, dt)
			continue
		IK.solve(sh[i], _target(i, gp), _ua, _la + _ha, gp.rp if i == 0 else gp.lp, -1.0)
		au[i].transform = Transform3D(IK.up, sh[i])
		al[i].transform = Transform3D(IK.lo, IK.mid)
		hand[i].transform = Transform3D(IK.lo, IK.mid + IK.lo * Vector3(0, -_la, 0))
		grip[i].transform = Transform3D(Basis(gp.rq if i == 0 else gp.lq).scaled(Vector3.ONE * gear / k), IK.tip)
	if cape:
		_drape()
	var ry := root.rotation.y
	var inv := root.transform.affine_inverse()
	if fit and H.basis.y.normalized().y > 0.5:
		var z := H.basis.z
		var face := atan2(z.x, z.z)
		var left := Vector3(1, 0, 0).rotated(Vector3.UP, ry + face * 0.6)
		for g in legs:
			g.untwist(root.position, ry + face, 0.95, 0.42)
			if not g._free:
				g.apart(root.position, left, 0.02 * k)
	for g in legs:
		g.solve(inv, H * g.s, ry)
	if _tn != null:      # 排在腿後面，尾巴才知道這一格小腿在哪裡
		_wag(dt)
	# 眨眼
	_blink -= 0.0 if fit else dt      # 獸人沒有閉眼的臉
	if _blink < 0.0:
		_blink = randf_range(1.6, 5.0)
		shut = maxf(shut, 0.11)
	shut -= dt
	eyec.visible = shut > 0.0
	eyeo.visible = not eyec.visible and not (fierce and eyeb != null)
	if eyeb != null:
		eyeb.visible = fierce and not eyec.visible

## 武器從背後的斗篷經過時，布被頂到靠身體的那一邊，不會插在布上。斗篷大約在 z = CLOTH 那個面
const CLOTH := -0.155
func _drape() -> void:
	var l := PackedVector4Array()
	l.resize(8)
	for i in 2:
		if blade[i] <= 0.0 or not _armed(i):
			continue
		var o: Vector3 = grip[i].transform.origin
		var d: Vector3 = grip[i].transform.basis.z.normalized()
		var b := maxf(butt, 0.10)
		var t := clampf((CLOTH - o.z) / (d.z if absf(d.z) > 0.001 else 0.001), -b, blade[i])      # 在握點前後多遠的地方碰到布
		var c := o + d * t
		var u := smoothstep(-0.13, -0.09, c.y) * (1.0 - smoothstep(0.36, 0.44, c.y)) * (1.0 - smoothstep(0.07, 0.12, absf(c.z - CLOTH))) * (1.0 - smoothstep(0.26, 0.32, absf(c.x)))
		if u <= 0.0:
			continue
		var r := 0.026
		if tail > 0.5:      # 長槍的槍尾是一塊比較粗的
			r += 0.036 * (1.0 - smoothstep(0.10, 0.16, t + b))
		var n := Vector3(-signf(c.x), 0.0, 0.3).slide(d).normalized()
		var up := d.cross(n)
		up *= -1.0 if up.y < 0.0 else 1.0
		var a := T * (o - d * b)
		d = T.basis * d
		n = T.basis * n
		up = T.basis * up
		l[i * 4] = Vector4(a.x, a.y, a.z, b + blade[i])
		l[i * 4 + 1] = Vector4(d.x, d.y, d.z, r)
		l[i * 4 + 2] = Vector4(n.x, n.y, n.z, u)
		l[i * 4 + 3] = Vector4(up.x, up.y, up.z, 0.0)
	rig.mat.set_shader_parameter("rod", l)
	rig.line_mat.set_shader_parameter("rod", l)

## 穿皮靴時尾巴不插進小腿：尾巴和小腿太近就往旁邊、稍微往後推開。o 是尾根，d 是尾巴朝哪裡，back 是人的背後，least 是最少離多遠
func _off_legs(o: Vector3, d: Vector3, back: Vector3, least: float) -> Vector3:
	for n in 4:
		var ok := true
		for g in legs:
			var a: Vector3 = g.nl.position
			var b: Vector3 = g.nf.position
			var c: PackedVector3Array = Geometry3D.get_closest_points_between_segments(o + d * _tlen * 0.3, o + d * _tlen, a, b + (b - a) * 0.12)
			var w := c[0] - c[1]
			var gap := w.length()
			if gap >= least:
				continue
			ok = false
			var out := ((w / gap if gap > 0.03 else Vector3.ZERO) + back * 0.15).normalized()
			var u := w.dot(out)
			d = (c[0] + out * (sqrt(maxf(u * u - gap * gap + least * least, 0.0)) - u) - o).normalized()
		if ok:
			break
	return d

## 尾巴甩動
func _wag(dt: float) -> void:
	var g := root.global_transform
	var gb := g.basis.orthonormalized()
	var hq := H.basis.get_rotation_quaternion()
	var o := H * _to_tail
	# 站著時垂在身後；人躺下去就順著骨盆
	var up := smoothstep(0.45, 0.85, H.basis.y.normalized().y)
	var flat := Vector3(H.basis.z.x, 0.0, H.basis.z.z)
	var hang := (Quaternion(Vector3.UP, atan2(flat.x, flat.z)) if flat.length() > 0.05 else hq) * _td
	var want := (hq * _td).lerp(hang, 0.75 * up).normalized()
	var ow := g * o
	var tw := ow + gb * want * _tlen
	if not _tp.is_finite() or _tp.distance_to(ow) > _tlen * 4.0:
		_tp = tw
		_tv = Vector3.ZERO
	var left := minf(dt, 0.1)
	while left > 0.0001:
		var h := minf(left, 0.0125)
		left -= h
		_tv += ((tw - _tp) * 95.0 - _tv * 11.0) * h
		_tp += _tv * h
	var d := (gb.inverse() * (_tp - ow)).normalized()
	# 不往前穿過腿，也不翹過腰
	var back := -(hq * Vector3(0, 0, 1))
	back = Vector3(back.x, 0.0, back.z).normalized() if up > 0.0 and Vector2(back.x, back.z).length() > 0.1 else back
	var f := d.dot(back)
	var least := lerpf(-1.0, _td.dot(Vector3(0, 0, -1)) * 0.7, up)
	if f < least:
		d = (d + back * (least - f)).normalized()
	if boots and up > 0.0:      # 翻滾、躺下時尾巴順著身體，不用讓
		d = _off_legs(o, d, back, TAIL_GAP * up)
	# 尾尖離地
	var low := (0.05 - o.y * k) / _tlen
	low = minf(maxf(low, -0.999), 0.6)
	if d.y < low:
		var s := Vector3(d.x, 0.0, d.z)
		s = s.normalized() if s.length() > 0.02 else back
		d = s * sqrt(1.0 - low * low) + Vector3(0, low, 0)
	d = d.normalized()
	_tp = ow + gb * d * _tlen
	var q := Quaternion((hq * _td).normalized(), d) * hq
	_tn.transform = torso.transform.affine_inverse() * Transform3D(H.basis.inverse() * Basis(q), _to_tail)

func step_strands(dt: float, time: float, wind: Vector3) -> void:
	rig.sync(root.global_transform.affine_inverse())
	var fl := root.position.y + 0.02
	for s in strands:
		s.step(dt, time, wind, fl)
