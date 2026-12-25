class_name KeyMap
## 鍵盤的按鍵對照。玩家改過的記在設定的 keys（動作 -> 按鍵代碼），沒改過的用這裡的預設。

const DEFS := {
	"up": ["往前", KEY_W], "down": ["往後", KEY_S], "left": ["往左", KEY_A], "right": ["往右", KEY_D],
	"attack": ["攻擊", KEY_J], "block": ["格擋", KEY_K], "roll": ["翻滾", KEY_SHIFT], "jump": ["跳躍", KEY_SPACE],
	"s1": ["招式一", KEY_1], "s2": ["招式二", KEY_2], "s3": ["招式三", KEY_3], "s4": ["招式四", KEY_4],
	"core": ["核心技能", KEY_R], "off": ["副手", KEY_Q], "swap": ["換武器", KEY_V], "eye": ["魔眼", KEY_E], "item": ["繃帶", KEY_H],
	"use": ["剝取", KEY_F], "follow": ["同伴跟緊", KEY_Z], "advance": ["同伴進攻", KEY_X], "hold": ["同伴守住", KEY_C], "menu": ["選單", KEY_TAB],
}

static func code(id: String) -> int:
	var v = Game.settings["keys"].get(id)      # 存檔壞掉就用預設
	return int(v) if (v is float or v is int) and v > 0 else int(DEFS[id][1])

## 這個按鍵是哪個動作，沒有就是空字串
static func find(c: int) -> String:
	for id in DEFS:
		if code(id) == c:
			return id
	return ""

## 換按鍵。新的按鍵本來有別的用途時，兩個動作互換，才不會有動作按不到
static func bind(id: String, c: int) -> void:
	var d: Dictionary = Game.settings["keys"].duplicate()
	var other := find(c)
	if other != "" and other != id:
		d[other] = code(id)
	d[id] = c
	Game.set_setting("keys", d)

static func label(c: int) -> String:
	return "空白鍵" if c == KEY_SPACE else OS.get_keycode_string(c)
