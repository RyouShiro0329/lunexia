class_name Rig
## 由剛體零件組成的關節人偶。tree 的格式是 [零件名, [子節點...]]

var root := Node3D.new()
var joints: Dictionary = {}      ## 名稱 -> Node3D
var mats: Array
var _rot: Dictionary = {}        ## 名稱 -> 目前角度 Vector3
var _y0: Dictionary = {}

func _init(tree: Array, p_mats: Array, extra_pivots: Dictionary = {}) -> void:
	mats = p_mats
	_build(tree, root, Vector3.ZERO, extra_pivots)

func _build(t: Array, parent: Node3D, parent_piv: Vector3, extra: Dictionary) -> void:
	var name: String = t[0]
	var piv: Vector3 = extra.get(name, ModelLib.pivot(name))
	var j := Node3D.new()
	j.rotation_order = EULER_ORDER_XYZ
	j.position = piv - parent_piv
	parent.add_child(j)
	ModelLib.add_mesh(j, ModelLib.mesh(name), mats)
	joints[name] = j
	_rot[name] = Vector3.ZERO
	_y0[name] = j.position.y
	if t.size() > 1:
		for c in t[1]:
			_build(c, j, piv, extra)

## 加一個不含模型的掛點（例如手上的武器位置）
func add_socket(name: String, parent: String, pos: Vector3) -> Node3D:
	var j := Node3D.new()
	j.rotation_order = EULER_ORDER_XYZ
	j.position = pos
	joints[parent].add_child(j)
	joints[name] = j
	_rot[name] = Vector3.ZERO
	_y0[name] = pos.y
	return j

## 把各關節往目標角度靠近。target 沒列到的關節回到 0。k 是這一格的靠近比例
func pose(target: Dictionary, k: float) -> void:
	for n in joints:
		var t: Vector3 = target.get(n, Vector3.ZERO)
		var r: Vector3 = _rot[n].lerp(t, k)
		_rot[n] = r
		joints[n].rotation = r

func set_rot(name: String, r: Vector3) -> void:
	_rot[name] = r
	joints[name].rotation = r

func get_rot(name: String) -> Vector3:
	return _rot[name]

func rest_y(name: String) -> float:
	return _y0[name]

func set_hit(v: float) -> void:
	mats[0].set_shader_parameter("hit", v)

func set_flag(v: float) -> void:
	mats[1].set_shader_parameter("flag", v)
