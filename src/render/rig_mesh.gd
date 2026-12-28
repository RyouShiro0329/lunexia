class_name RigMesh
extends MeshInstance3D
## 把一隻角色的所有硬零件併成一個網格。關節節點照常擺姿勢，這裡每格把它們的位置整理成矩陣陣列交給著色器，
## 原本要畫幾十次的角色只要畫一到三次。遠處自動換成粗版並省略外框。

static var _res := {}
var pre := ""
var nodes: Array = []            ## 和 pivots.json 的 rig 順序相同
var mat: ShaderMaterial
var line_mat: ShaderMaterial
var line := MeshInstance3D.new()
var shade := MeshInstance3D.new()
var tier := 0
var skinned := false
var top_mat: ShaderMaterial
var _b := PackedVector4Array()
var _roll := PackedVector4Array([Vector4.ZERO, Vector4.ZERO])

static func part_names(prefix: String) -> Array:
	return ModelLib.rig_parts(prefix)

func _init(prefix: String, p_nodes: Array, near_fade: float, size: float) -> void:
	pre = prefix
	nodes = p_nodes
	mat = ShaderMaterial.new()
	mat.shader = preload("res://shaders/char_rig.gdshader")
	line_mat = ShaderMaterial.new()
	line_mat.shader = preload("res://shaders/outline_rig.gdshader")
	for m in [mat, line_mat]:
		m.set_shader_parameter("near_fade", near_fade)
	_b.resize(66)
	mesh = ModelLib.mesh("rig_" + pre)
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	line.mesh = mesh
	line.material_override = line_mat
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(line)
	var at_name: String = "res://assets/tex/atlas_%s.res" % pre
	skinned = ResourceLoader.exists(at_name)
	shade.mesh = ModelLib.mesh("rig_" + pre + ("sh" if skinned else "lo"))
	shade.material_override = mat
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(shade)
	if skinned:
		var at: Texture2D = load(at_name)
		mat.shader = load("res://shaders/skin.gdshader")
		line_mat.shader = load("res://shaders/skin_line.gdshader")
		top_mat = ShaderMaterial.new()
		top_mat.shader = load("res://shaders/skin_top.gdshader")
		top_mat.render_priority = 1
		var long := ModelLib.pivot(pre + "armUL").y - ModelLib.pivot(pre + "armLL").y
		for m in [mat, line_mat, top_mat]:
			m.set_shader_parameter("atlas", at)
			m.set_shader_parameter("upper", long)
		var top := MeshInstance3D.new()
		top.mesh = ModelLib.mesh("rig_" + pre + "top")
		top.material_override = top_mat
		top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		top.custom_aabb = AABB(Vector3(-size, -size * 0.5, -size), Vector3(size * 2.0, size * 2.2, size * 2.0))
		add_child(top)
	var bb := AABB(Vector3(-size, -size * 0.5, -size), Vector3(size * 2.0, size * 2.2, size * 2.0))
	for m in [self, line, shade]:
		m.custom_aabb = bb

## 依與鏡頭的距離換細緻度：0 近、1 中（粗版加外框）、2 遠（粗版）、3 不畫
func set_tier(k: int) -> void:
	if skinned:
		return
	if k == tier:
		return
	tier = k
	visible = k < 3
	var m: Mesh = ModelLib.mesh("rig_" + pre + ("" if k == 0 else "lo"))
	mesh = m
	line.mesh = m
	line.visible = k < 2
	shade.visible = k < 2

## 每格呼叫：inv 是根節點全域矩陣的反矩陣
func sync(inv: Transform3D) -> void:
	if tier > 2:
		return
	var i := 0
	for n in nodes:
		if n.visible:
			var x: Transform3D = inv * n.global_transform
			var b := x.basis
			var o := x.origin
			if skinned:
				o = x * (-ModelLib.pivot(pre + String(ModelLib.rig_parts(pre)[i / 3]).substr(2)))
			_b[i] = Vector4(b.x.x, b.y.x, b.z.x, o.x)
			_b[i + 1] = Vector4(b.x.y, b.y.y, b.z.y, o.y)
			_b[i + 2] = Vector4(b.x.z, b.y.z, b.z.z, o.z)
		else:
			_b[i] = Vector4.ZERO
			_b[i + 1] = Vector4.ZERO
			_b[i + 2] = Vector4.ZERO
		i += 3
	mat.set_shader_parameter("bones", _b)
	if skinned:
		var chest: Basis = nodes[7].global_basis.orthonormalized().transposed()
		for j in 2:
			var o := ModelLib.pivot(pre + ("armUL" if j == 0 else "armUR"))
			var q := (chest * (nodes[9 + 3 * j] as Node3D).global_basis.orthonormalized()).get_rotation_quaternion()
			var a := wrapf(2.0 * atan2(q.y, q.w), -PI, PI)
			_roll[j] = Vector4(o.x, o.y, o.z, a * (1.0 - smoothstep(2.1, 3.0, absf(a))))      # 快轉到半圈時慢慢放掉，才不會一格翻面
		top_mat.set_shader_parameter("bones", _b)
		for m in [mat, line_mat, top_mat]:
			m.set_shader_parameter("roll", _roll)
	if tier < 2:
		line_mat.set_shader_parameter("bones", _b)

## 目前姿勢的複本（殘影用）
func snapshot(m: ShaderMaterial) -> MeshInstance3D:
	var c := MeshInstance3D.new()
	c.mesh = shade.mesh if skinned else ModelLib.mesh("rig_" + pre + "lo")      # 換了裝備，殘影也要是現在的樣子
	if skinned:
		m.shader = load("res://shaders/after_skin.gdshader")
	c.material_override = m
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.custom_aabb = custom_aabb
	c.transform = get_parent().global_transform
	m.set_shader_parameter("bones", _b.duplicate())
	if skinned:
		m.set_shader_parameter("roll", _roll.duplicate())
		m.set_shader_parameter("upper", mat.get_shader_parameter("upper"))
	return c

## 靜止姿勢的矩陣（魔眼的剪影用）
static func rest_bones(prefix: String) -> PackedVector4Array:
	var o := PackedVector4Array()
	o.resize(66)
	var i := 0
	for n in ModelLib.rig_parts(prefix):
		var p := ModelLib.pivot(n)
		o[i] = Vector4(1, 0, 0, p.x)
		o[i + 1] = Vector4(0, 1, 0, p.y)
		o[i + 2] = Vector4(0, 0, 1, p.z)
		i += 3
	return o
