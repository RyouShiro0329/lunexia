extends Quest
## 試作（可丟棄）：試招場沒有委託，全部關掉。

func reset() -> void:
	contract = ""
	checkpoint = Vector2.ZERO

func title() -> String:
	return "試招場：" + world.FIELDS[world.field][0]

func marker() -> Variant:
	return null

func no_camp() -> String:
	return "試招場裡不用紮營。"

func step(_dt: float) -> void:
	pass

func on_kill(_e) -> void:
	pass

func on_wiped() -> void:
	pass

func save() -> void:
	pass
