extends PlayerProfile
## 試作（可丟棄）：背包與成長都不算，彈藥無限；被動照技能樹決定。

const PASSIVE := {"combo": ["chain", "s-cut"], "guard": ["s-guard"], "light_foot": ["foot"], "parry": ["parry"], "hunter": ["b-hand", "x-crank", "r-stock"]}
var book

func wear() -> void:
	active = 0
	slots = [book.main]
	if book.off != "" and book.off != "shield" and book.off != book.main:
		slots.append(book.off)
	shield_on = book.off == "shield"

func count(id: String) -> int:
	return int(shield_on) if id == "shield" else 99

func add(_id: String, _n: int = 1) -> void:
	pass

func weight() -> int:
	return 0

func over() -> float:
	return 0.0

func gain_xp(_n: int) -> int:
	return 0

func has_skill(id: String) -> bool:
	return PASSIVE.has(id) and PASSIVE[id].any(func(k): return book.level(k) > 0)

func melee_mul() -> float:
	return 1.1 if ["grip", "s-grip", "g-grip", "p-grip", "k-light"].any(func(k): return book.level(k) > 0) else 1.0

func ranged_mul() -> float:
	return 1.1 if book.level("b-eye") + book.level("x-steady") > 0 else 1.0
