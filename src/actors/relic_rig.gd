class_name RelicRig
## 魔導具浮在身邊的樣子：平常飄在右肩後面，出招時滑到右手前面，格擋時擋在胸前，留守時停在外面。
## 魔石繞著它轉，亮的有存量、暗的還在回充，正在充的那一顆慢慢變大。只管畫面，存量在 Hero.gems。

const REST := Vector3(-0.66, 1.62, -0.34)      ## 平常在哪裡（角色自己的座標，右手邊是 -x、前面是 +z）
const WIDE := {"bull": Vector3(-0.36, 0.18, 0.0), "wolf": Vector3(-0.18, 0.08, 0.0)}      ## 角寬、耳朵高的種族再往外讓一點，才不會碰到頭
const CAST := Vector3(-0.40, 1.14, 1.02)       ## 出招時
const HOLD := Vector3(0.0, 1.18, 0.82)         ## 格擋時
const RING := 0.42               ## 魔石離中心多遠
const FAR := 9.0                 ## 離本人超過這麼遠就直接回到身邊（重生、傳送）

var by
var at := Vector3.INF            ## 現在在哪裡（世界座標）
var _n: Node3D
var _mm: Array = []              ## [亮的, 暗的]
var _t := 0.0
var _out := 0.0                  ## 0 飄在背後，1 在手前面

func _init(p, node: Node3D) -> void:
	by = p
	_n = node
	for m in ["gemon", "gemoff"]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = ModelLib.mesh(m)
		mm.instance_count = 8
		_mm.append(mm)
		for k in 2:
			var n := MultiMeshInstance3D.new()
			n.multimesh = mm
			n.material_override = p.body.mats[k]
			n.custom_aabb = AABB(Vector3(-0.7, -0.4, -0.7), Vector3(1.4, 0.8, 1.4))
			if k == 1:
				n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(n)
	still()

## 收在腰後：不轉，也看不到魔石
func still() -> void:
	at = Vector3.INF
	for mm in _mm:
		mm.visible_instance_count = 0

func step(dt: float) -> void:
	_t += dt
	var root: Transform3D = by.body.root.transform
	var go: bool = by.state == "atk" and by.t < by.atk.get("dur", 0.5) * 0.8 or by.state == "art"
	_out = move_toward(_out, 1.0 if go else 0.0, dt * (14.0 if go else 3.0))
	var post = by.world.fxs.relics.post_of(by)
	var to: Vector3 = root * (HOLD if by.state == "block" else (REST + WIDE.get(by.body.kin, Vector3.ZERO)).lerp(CAST, smoothstep(0.0, 1.0, _out)))
	if post != null:
		to = post.p
	to.y += 0.05 * sin(_t * 1.9)
	if at == Vector3.INF or at.distance_to(to) > FAR and post == null:
		at = to
	at = at.lerp(to, 1.0 - exp(-(30.0 if go or by.state == "block" else 9.0) * dt))
	var b := Basis(Vector3.UP, by.yaw + 0.35 * sin(_t * 0.7) if post == null else _t * 1.4) * Basis(Vector3.RIGHT, 0.12 * sin(_t * 1.3))
	_n.transform = root.affine_inverse() * Transform3D(b, at)
	var most: int = by.gem_max()
	var full := int(by.gems + 0.001)
	var on := 0
	var off := 0
	for i in most:
		var a := _t * 1.1 + i * TAU / most
		var x := Transform3D(Basis(Vector3.UP, a), Vector3(cos(a) * RING, 0.07 * sin(a * 2.0 + _t), sin(a) * RING))
		if i < full:
			_mm[0].set_instance_transform(on, x)
			on += 1
		else:
			_mm[1].set_instance_transform(off, x.scaled_local(Vector3.ONE * (0.55 + 0.45 * fmod(by.gems, 1.0) if i == full else 0.55)))
			off += 1
	_mm[0].visible_instance_count = on
	_mm[1].visible_instance_count = off
