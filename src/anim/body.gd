class_name Body
## 人形：關節節點、雙手反向運動學、腿、布料與表情。姿勢由 HeroAnim 填進 tg，這裡負責平滑與擺放。

const U := 0.045                 ## 一格體素的公尺數，姿勢數值都以格為單位書寫
var root := Node3D.new()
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
var shut := 0.0                  ## 閉眼剩餘秒數
var H := Transform3D.IDENTITY    ## 骨盆在根空間
var T := Transform3D.IDENTITY    ## 軀幹在根空間
var _hy := 0.5
var _to := Vector3.ZERO
var _he := Vector3.ZERO
var sh: Array = [Vector3.ZERO, Vector3.ZERO]
var _ua := 0.19
var _la := 0.19
var _ha := 0.063
var _clip := ""
var _bt := 1.0
var _bd := 0.1
var _ov := Pose.new()            ## 切換動作那一瞬間與新姿勢的差，之後衰減到零
var _blink := 2.0
var _time := 0.0
var _nf := -1.0
var _k := 1.0                    ## 寫實骨架的整體放大倍率（姿勢數值是照方塊人寫的）
var _hx := 1.0                   ## 寫實骨架的肩膀比較窄，手的左右位置跟著收
var _hs := 1.0
var _ns := 1.0

func _init(prefix: String) -> void:
	pre = prefix
	near = 0.0 if prefix == "h_" else 3.3
	mats = ModelLib.make_mats(0.0, near)
	var parts := {}
	_reg = parts
	var real := Look.rig(prefix)
	if not real.is_empty():
		_k = real.k * (Look.FIVE.k if Look.level == 2 else 1.0)
		_hs = Look.FIVE.head if Look.level == 2 else 1.0
		_ns = Look.FIVE.hand if Look.level == 2 else 1.0
		_hx = 0.62
		root.scale = Vector3.ONE * _k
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
	_node(torso, "scarf")
	for i in 2:
		var s: String = "R" if i == 0 else "L"
		sh[i] = pv.call("armU" + s) - pv.call("torso")
		au[i] = _node(torso, "armU" + s)
		al[i] = _node(torso, "armL" + s)
		hand[i] = _node(torso, "hand" + s)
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
		g.base = Vector2(g.s.x * _k, 0.0)
		legs.append(g)
	_ua = pv.call("armUR").y - pv.call("armLR").y
	_la = pv.call("armLR").y - pv.call("handR").y
	_ha = 1.4 * U
	if ModelLib.has_part(pre + "earL"):
		ears = [_node(head, "earR"), _node(head, "earL")]
	cur.r = Vector3(-7, -2, 1) * U
	cur.l = Vector3(7, -2, 1) * U
	var l: Array = []
	for n in ModelLib.rig_parts(pre):
		l.append(parts[n.substr(2)])
	rig = RigMesh.new(pre, l, near, 1.7)
	root.add_child(rig)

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
	if _k != 1.0:
		for i in s.mats.size():
			s.mats[i] = Look.skin("hero", false)
			s.mats[i].set_shader_parameter("bend", s.length)
			s.mats[i].set_shader_parameter("near_fade", near)
		s.length *= _k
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
	var l := [rig.mat, rig.line_mat, mats[0], mats[1]]
	for s in strands:
		l.append_array(s.mats)
	for m in l:
		m.set_shader_parameter("near_fade", d)

func all_mats() -> Array:
	var l := [rig.mat, mats[0]]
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

## 把根空間的點換到胸口空間（要先呼叫 frame()）
func chest(p: Vector3) -> Vector3:
	return T.affine_inverse() * p

func frame(g: Pose) -> void:
	H = Transform3D(Basis(g.hr), Vector3(0, _hy, 0) + g.hp)
	T = H * Transform3D(Basis(g.tr), _to)

## 每格最後呼叫。clip 換了就用 blend 秒把舊姿勢融進新動作
func apply(dt: float, clip: String, blend: float) -> void:
	_time += dt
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
	# 彈簧：受力搖晃與重心壓縮
	var h := minf(dt, 0.033)
	impv += (-imp * 190.0 - impv * 15.0) * h
	imp += impv * h
	sqv += (-sq * 260.0 - sqv * 19.0) * h
	sq = clampf(sq + sqv * h, -0.24, 0.08)
	var gp := cur
	var shake := Quaternion.from_euler(imp.clampf(-0.9, 0.9))
	H = Transform3D(Basis(gp.hr * Quaternion.IDENTITY.slerp(shake, 0.35)), Vector3(0, _hy + sq, 0) + gp.hp)
	hips.transform = H
	torso.transform = Transform3D(Basis(gp.tr * Quaternion.IDENTITY.slerp(shake, 0.75)), _to)
	T = H * torso.transform
	head.transform = Transform3D(Basis(gp.ne * Quaternion.IDENTITY.slerp(shake, -0.35)).scaled(Vector3.ONE * _hs), _he)
	var hx := Vector3(_hx, 1.0, 1.0)
	for i in 2:
		IK.solve(sh[i], (gp.r if i == 0 else gp.l) * hx, _ua, _la + _ha, gp.rp if i == 0 else gp.lp, -1.0)
		au[i].transform = Transform3D(IK.up, sh[i])
		al[i].transform = Transform3D(IK.lo, IK.mid)
		hand[i].transform = Transform3D(IK.lo.scaled(Vector3.ONE * _ns), IK.mid + IK.lo * Vector3(0, -_la, 0))
		grip[i].transform = Transform3D(Basis(gp.rq if i == 0 else gp.lq).scaled(Vector3.ONE / _k), IK.tip)
	var ry := root.rotation.y
	var inv := root.transform.affine_inverse()
	for g in legs:
		g.solve(inv, H * g.s, ry)
	# 眨眼
	_blink -= dt
	if _blink < 0.0:
		_blink = randf_range(1.6, 5.0)
		shut = maxf(shut, 0.11)
	shut -= dt
	eyec.visible = shut > 0.0
	eyeo.visible = not eyec.visible and not (fierce and eyeb != null)
	if eyeb != null:
		eyeb.visible = fierce and not eyec.visible

func step_strands(dt: float, time: float, wind: Vector3) -> void:
	rig.sync(root.global_transform.affine_inverse())
	var fl := root.position.y + 0.02
	for s in strands:
		s.step(dt, time, wind, fl)
