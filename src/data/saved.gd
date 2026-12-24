class_name Saved
## 讀存檔的一個欄位。型別不對（檔案壞了一塊、別的版本寫的）就用預設值，不讓一個壞欄位毀掉整份進度

static func num(d: Dictionary, k: String, other: int) -> int:
	return int(d[k]) if d.has(k) and (d[k] is float or d[k] is int) else other

static func real(d: Dictionary, k: String, other: float) -> float:
	return float(d[k]) if d.has(k) and (d[k] is float or d[k] is int) else other

static func text(d: Dictionary, k: String, other: String = "") -> String:
	return d[k] if d.has(k) and d[k] is String else other

static func flag(d: Dictionary, k: String, other: bool = false) -> bool:
	return d[k] if d.has(k) and d[k] is bool else other

static func list(d: Dictionary, k: String) -> Array:
	return d[k] if d.has(k) and d[k] is Array else []

static func map(d: Dictionary, k: String) -> Dictionary:
	return d[k] if d.has(k) and d[k] is Dictionary else {}
