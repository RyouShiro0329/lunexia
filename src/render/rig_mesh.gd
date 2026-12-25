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
var _b := PackedVector4Array()
var _rest: Array = []            ## 寫實網格的頂點存在根空間，要先減掉關節位置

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
	if not Look.rig(pre).is_empty():
		mat = Look.skin({"h_": "hero", "w_": "wolf"}[pre], true)
		mat.set_shader_parameter("near_fade", near_fade)
		mesh = Look.mesh("rig_" + pre)
		for n in part_names(pre):
			_rest.append(ModelLib.pivot(n))
		line.visible = false
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	line.mesh = mesh
	line.material_override = line_mat
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(line)
	shade.mesh = ModelLib.mesh("rig_" + pre + "lo") if _rest.is_empty() else Look.mesh("rig_" + pre + "lo")
	shade.material_override = mat
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(shade)
	var bb := AABB(Vector3(-size, -size * 0.5, -size), Vector3(size * 2.0, size * 2.2, size * 2.0))
	for m in [self, line, shade]:
		m.custom_aabb = bb

## 依與鏡頭的距離換細緻度：0 近、1 中（粗版加外框）、2 遠（粗版）、3 不畫
func set_tier(k: int) -> void:
	if k == tier:
		return
	tier = k
	visible = k < 3
	if not _rest.is_empty():
		mesh = Look.mesh("rig_" + pre + ("" if k == 0 else "lo"))
		shade.visible = k < 2
		return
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
			if not _rest.is_empty():
				o -= b * _rest[i / 3]
			_b[i] = Vector4(b.x.x, b.y.x, b.z.x, o.x)
			_b[i + 1] = Vector4(b.x.y, b.y.y, b.z.y, o.y)
			_b[i + 2] = Vector4(b.x.z, b.y.z, b.z.z, o.z)
		else:
			_b[i] = Vector4.ZERO
			_b[i + 1] = Vector4.ZERO
			_b[i + 2] = Vector4.ZERO
		i += 3
	mat.set_shader_parameter("bones", _b)
	if tier < 2:
		line_mat.set_shader_parameter("bones", _b)

## 目前姿勢的複本（殘影用）
func snapshot(m: ShaderMaterial) -> MeshInstance3D:
	var c := MeshInstance3D.new()
	c.mesh = ModelLib.mesh("rig_" + pre + "lo") if _rest.is_empty() else Look.mesh("rig_" + pre + "lo")
	c.material_override = m
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.custom_aabb = custom_aabb
	c.transform = get_parent().global_transform
	m.set_shader_parameter("bones", _b.duplicate())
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
