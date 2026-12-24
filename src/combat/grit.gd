class_name Grit
## 硬直三級（主人 2026-12-24 定的規則）。出手的一方有「打斷」1～3 級，挨打的一方有「抵抗」1～3 級：
## 打斷比得上抵抗就被打斷；抵抗三級什麼都打不斷。撐住只是動作不中斷，照樣扣血。
##   打斷：一級是普攻、箭、咬；二級是重擊與招式；三級是核心技能、衝撞、重踏
##   抵抗：平常一級；揮重劍、挺槍衝刺、舉盾是二級；核心技能與少數有代價的短時間招式是三級

const WORD := ["", "一級", "二級", "三級"]
const HURT := [0.0, 0.30, 0.52, 1.05]      ## 被一級、二級打中停多久；三級是倒地
const BACK := [0.0, 3.2, 7.5, 9.0]         ## 被打退多快（公尺／秒）

static func breaks(hit: int, hold: int) -> bool:
	return hold < 3 and hit >= hold

## 命中資料裡的打斷等級，沒寫的照輕重推：連線的舊版本、同伴的普攻都走這裡
static func of(info: Dictionary) -> int:
	return clampi(int(info.get("lv", 2 if info.get("heavy", false) else 1)), 1, 3)
