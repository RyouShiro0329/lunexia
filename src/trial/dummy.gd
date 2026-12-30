extends Boar
## 試作（可丟棄）：站著不動、打不死的靶子。

const COAT := {"soft": ["毛皮靶子", Vector3(1.75, 1.45, 0.85)], "tough": ["厚皮靶子", Vector3(1.25, 0.8, 0.6)], "hard": ["硬殼靶子", Vector3(0.95, 1.15, 1.5)]}

var layer := ""                  ## 整隻都是這一種，空的就和真的野豬一樣（正面硬、身體韌）

func _init(w, p: Vector2, index: int, coat: String = "") -> void:
	super(w, p, index)
	layer = coat
	name = COAT[coat][0] if coat != "" else "稻草野豬"
	yaw = PI
	max_hp = 4000.0
	hp = max_hp
	for m in q.all_mats():
		m.set_shader_parameter("tint", COAT[coat][1] if coat != "" else Vector3(1.75, 1.45, 0.85))

func flesh(front: float) -> String:
	return layer if layer != "" else super(front)

func weak(info: Dictionary, front: float) -> Array:
	if layer == "":
		return super(info, front)
	return super(info, 1.0) if layer == "hard" else [1.0, "", ""]

func warning() -> bool:
	return false

func cry() -> void:
	pass

func on_hurt(lv: int, info: Dictionary) -> void:
	_flinch(lv, info)

func apply_hit(dmg: int, info: Dictionary) -> void:
	if hp - dmg < 1.0:
		hp = max_hp
	super(dmg, info)

func think(dt: float) -> void:
	hp = minf(max_hp, hp + (900.0 if t > 2.0 and state == "roam" else 0.0) * dt)
	if state == "stun" and t > 2.7 or state == "flinch" and t > 0.42:
		set_state("roam")
	if state == "roam":
		face(PI, 3.0, dt)
		var v := home - pos
		if v.length() > 0.2:
			pos = pos.move_toward(home, dt * 1.6)
