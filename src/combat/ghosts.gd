class_name Ghosts
extends Node3D
## 魔眼的因果殘影：把敵人「正在進行的動作」接下來會經過的位置畫成紅色剪影。
## 只看得到已經起手的動作，不是預言，敵人改變主意就會落空。

const N := 14
var world
var _pool := {}                  ## 種類 -> [{n 節點, m 材質}]
var _used := {}

func _init(w) -> void:
	world = w

func _get_ghost(kind: String) -> Dictionary:
	if not _pool.has(kind):
		_pool[kind] = []
	var i: int = _used.get(kind, 0)
	_used[kind] = i + 1
	if i < _pool[kind].size():
		return _pool[kind][i]
	var n := Node3D.new()
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/ghost.gdshader")
	var pre: String = {"boar": "b_", "wolf": "w_", "bat": "t_", "bear": "e_"}[kind]
	m.set_shader_parameter("bones", RigMesh.rest_bones(pre))
	var q := MeshInstance3D.new()
	q.mesh = ModelLib.mesh("rig_" + pre + "lo")
	q.material_override = m
	q.custom_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 6, 6))
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(q)
	add_child(n)
	var o := {"n": n, "m": m}
	_pool[kind].append(o)
	return o

func step(me) -> void:
	_used.clear()
	if me != null and me.eye_on:
		var c := 0
		for e in world.enemies:
			if not e.alive() or e.pos.distance_to(me.pos) > 22.0:
				continue
			for g in e.foresee():
				if c >= N:
					break
				c += 1
				var o := _get_ghost(e.kind)
				o.n.visible = true
				o.n.position = g.at
				o.n.rotation.y = g.yaw
				o.m.set_shader_parameter("k", g.k)
	for k in _pool:
		for i in range(_used.get(k, 0), _pool[k].size()):
			_pool[k][i].n.visible = false
