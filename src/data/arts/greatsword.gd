extends RefCounted
## 雙手劍：傭兵（大範圍劈砍）、破甲士（半劍與獵大型魔獸）、魔劍士（月）

const INFO := {"name": "雙手劍", "icon": "w-great", "say": "靠重量和慣性，一劍掃一片，起手慢。兩手都在劍上，沒有副手。"}
const COMMON := [
	["g-grip", "長柄握法", "p", "普攻傷害 +{0}%。", [["dmg", "light", 2], ["dmg", "heavy", 2]]],
	["g-sweep", "迴身橫掃", "a", "轉一整圈，把四周的敵人掃開。"],
	["g-up", "上撩", "a", "從地面往上撩，把敵人整隻挑起來。"],
	["g-mass", "沉腰", "p", "重擊傷害 +{0}%，蓄力與重擊途中受傷減少 {1}%。", [["dmg", "heavy", 2], ["armor", "heavy", 3]]],
	["g-breath", "耐力", "p", "耐力恢復快 {0}%，招式少耗 {1}% 耐力。", [["regen", "", 3], ["st", "", 1]]],
	["g-guard", "劍身格擋", "a", "把劍身立在身前，擋下攻擊的瞬間重劈回去。"],
	["g-step", "墊步重斬", "a", "墊一步拉近距離，順著衝勢橫斬。"],
]
const JOBS := [
	{"names": ["傭兵", "劍鬥士", "劍豪", "劍聖"], "say": "純粹的力量。大開大闔，一劍掃倒一片。", "nodes": [
		["g-mom", "慣勢", "p", "打中一下疊一層，每層傷害 +{0}%，最多十層。", [["rage", "", 0.2]]],
		["g-quake", "踏地劈", "a", "踏步劈進地面，震暈四周。"],
		["g-cry", "戰吼", "a", "吼出氣勢：八秒內傷害 +25%，挨打不會被打斷。貼近的敵人被吼聲震退。"],
		["g-whirl", "旋風斬", "c", "帶著劍轉三秒，邊轉邊走。"],
		["g-leap", "躍斬", "a", "跳起來，連人帶劍劈進敵人堆裡。"],
		["g-air", "斷空", "a", "用力橫揮，劍壓飛出去推開一整排。"],
		["g-blood", "戰血", "p", "打倒敵人回復 {0} 點耐力和 {1} 點生命。", [["kill", "", 2.5], ["hp", "", 0.8]]],
		["g-three", "三段斬", "a", "橫、撩、劈，一劍比一劍重。"],
		["g-quakex", "踏地劈・裂地", "x", "裂痕往前竄出九公尺，沿線的敵人一起被震飛。", "g-quake"],
		["g-bone", "鐵骨", "p", "受到的傷害減少 {0}%，出重招時再少 {1}%。", [["cut", "", 1], ["armor", "smash", 2]]],
		["g-whirlx", "旋風斬・劍壓", "x", "邊轉邊往四面八方甩出劍壓。", "g-whirl"],
		["g-heart", "劍心", "p", "會心率 +{0}%，核心技能傷害 +{1}%。", [["crit", "", 1], ["dmg", "core", 2]]],
		["g-cleave", "斷岳", "c", "舉劍蓄滿力氣，一劍劈開前方十四公尺的大地。"]]},
	{"names": ["破甲士", "碎殼士", "屠獸者", "屠龍者"], "say": "專打又大又硬的。左手握住劍刃，把大劍當短槍捅進甲縫。", "nodes": [
		["g-half", "半劍架式", "p", "半劍招式傷害 +{0}%，打中頭骨的折減少 {1}%。", [["dmg", "half", 2], ["skull", "", 3]]],
		["g-pierce", "精準刺擊", "a", "左手握住劍刃中段，刺進盔甲的縫隙。打正面的頭骨也不打折。"],
		["g-hook", "劍柄重擊", "a", "倒過來握，拿劍柄當錘子砸。鈍擊，敵人會暈。"],
		["g-drill", "破甲穿擊", "c", "全身的重量壓上劍尖，連厚甲一起刺穿。"],
		["g-crack", "碎甲", "a", "用劍脊砸下去，敵人的甲裂開六秒，受到的傷害都會增加。"],
		["g-stepon", "踏背斬", "a", "踩上敵人的背跳起來，落下時往下劈。"],
		["g-seam", "找縫", "p", "對破甲的敵人傷害 +{0}%，對頭目 +{1}%。", [["vs", "crack", 2.5], ["vs", "boss", 1]]],
		["g-saw", "鋸斬", "a", "劍刃壓在敵人身上來回拉，拉一次割一次，流血不止。"],
		["g-hookx", "劍柄重擊・碎顱", "x", "再補一記上撩的柄擊，把敵人打上半空。", "g-hook"],
		["g-hunt", "獵獸", "p", "對流血或暈眩的敵人傷害 +{0}%。", [["vs", "bleed|stun", 2]]],
		["g-piercex", "精準刺擊・貫通", "x", "刺穿整排，並讓敵人破甲。", "g-pierce"],
		["g-fang", "屠獸", "p", "會心率 +{0}%，對頭目傷害 +{1}%。", [["crit", "", 1], ["vs", "boss", 2]]],
		["g-dragon", "屠龍", "c", "高高躍起，劍尖朝下，像釘子一樣把自己釘進去，再從裡面炸開。"]]},
	{"names": ["魔劍士", "月光騎士", "蒼月騎士", "月蝕騎士"], "mage": true, "say": "劍上映著月光。月牙劍氣又大又慢，擋在前面的全部斬開。", "nodes": [
		["m-claw", "爪月", "a", "劈出三道直立的月牙，像爪痕一樣張開。"],
		["m-leap", "躍月", "a", "躍上半空，交叉斬出兩道月牙，再劈落地面。"],
		["g-full", "滿盈", "p", "月屬性傷害 +{0}%，魔力恢復快 {1}%。", [["dmg", "moon", 2], ["mp", "", 3]]],
		["g-wheel", "月輪", "a", "甩出一整圈的月刃，飛到盡頭再轉回手上，來回都割。"],
		["g-halfx", "弦月・雙交", "x", "弦月變成交叉的兩道，連天上的敵人也打得到。", "m-half"],
		["g-tide", "潮汐", "p", "魔力少耗 {0}%，增益時間 +{1}%。", [["mpc", "", 2], ["buff_t", "", 4]]],
		["g-clawx", "爪月・七痕", "x", "爪月再多四道，往兩側張開。", "m-claw"],
		["g-eclipse", "月蝕", "p", "月屬性會心率 +{0}%，核心技能傷害 +{1}%。", [["crit", "moon", 1.2], ["dmg", "core", 2]]],
		["m-moon", "月下", "c", "浮上半空，月亮升起，劍氣如雨落下，最後一斬收尾。"]]},
]
const ARTS := {
	# ---------- 通用 ----------
	"g-sweep": {"cd": 7.0, "st": 20, "tag": "spin", "t3": "多轉一圈", "seq": [
		{"anim": "l3", "dur": 0.92, "a0": 0.3, "a1": 0.56, "dmg": 64, "reach": 3.1, "arc": 3.2, "lunge": 3.0, "heavy": true, "knock": 5.0, "rep": [1, 2], "ev": [[0.34, "slash", {"r": 3.0}], [0.42, "slash", {"r": 3.0, "a": 2.6}]]}]},
	"g-up": {"cd": 6.0, "st": 18, "tag": "", "t3": "範圍變大，一次挑起一群", "seq": [
		{"anim": "up", "dur": 0.85, "a0": 0.3, "a1": 0.46, "dmg": 60, "reach": 2.9, "arc": 1.1, "lunge": 4.5, "lift": 7.4, "heavy": true, "x3": {"arc": 2.6}}]},
	"g-guard": {"cd": 9.0, "st": 10, "tag": "", "t3": "架式撐得更久：兩秒", "seq": [
		{"pose": "guard", "dur": 1.3, "guard": "counter", "cry": "擋下", "hit_to": 1, "end": true, "walk": 1.4, "x3": {"dur": 2.0}},
		{"anim": "hv", "dur": 0.9, "a0": 0.18, "a1": 0.34, "dmg": 128, "reach": 3.0, "arc": 0.9, "lunge": 6.0, "heavy": true, "stun": 1.8, "counter": true, "inv": [0.0, 0.5]}]},
	"g-step": {"cd": 6.0, "st": 18, "tag": "dash", "t3": "掃過整圈", "seq": [
		{"pose": "dash", "aim": "foe", "dur": 0.2, "ev": [[0.0, "dash", {"d": 4.2, "T": 0.17, "to": "foe", "el": "steel"}]]},
		{"anim": "dash", "dur": 0.78, "a0": 0.14, "a1": 0.3, "dmg": 98, "reach": 3.1, "arc": 1.7, "lunge": 7.0, "heavy": true, "x3": {"arc": 3.2, "reach": 3.4}, "ev": [[0.17, "slash", {"r": 2.9}]]}]},
	# ---------- 傭兵 ----------
	"g-quake": {"cd": 8.0, "st": 22, "tag": "smash", "t3": "暈眩更久，震波更大", "seq": [
		{"anim": "hv", "dur": 1.1, "a0": 0.46, "a1": 0.62, "dmg": 88, "reach": 2.9, "arc": 1.9, "lunge": 4.5, "heavy": true, "stun": 1.8, "quake": true, "x3": {"stun": 3.0, "reach": 3.8, "arc": 3.2}, "ev": [
			[0.5, "shock", {"r": 3.4}], [0.52, "rend", {"d": 9.0, "w": 1.1, "T": 1.1, "v": 24.0, "dmg": 58, "knock": 6.0, "lift": 5.0, "heavy": true, "el": "gold"}, "x"]]}]},
	"g-cry": {"cd": 20.0, "st": 10, "tag": "", "t3": "延長到十二秒", "seq": [
		{"pose": "roar", "dur": 0.75, "cancel": 0.55, "armor": true, "ev": [[0.22, "sfx", ["roar", 1.5, -2.0]], [0.24, "buff", {"k": "cry", "T": 8.0, "x3": {"T": 12.0}}], [0.24, "shock", {"r": 4.0, "el": "fire"}], [0.36, "shock", {"r": 5.5, "el": "fire"}],
			[0.24, "hit", {"r": 4.5, "dmg": 12, "blunt": true, "stun": 1.0, "knock": 8.0}], [0.24, "shake", {"k": 0.6}]]}]},
	"g-whirl": {"tag": "spin smash", "t3": "會把敵人往裡面吸", "seq": [
		{"pose": "whirl", "dur": 3.2, "walk": 4.4, "armor": true, "tick": [0.2, "hit", {"r": 3.2, "dmg": 26, "x3": {"knock": -4.0, "dmg": 19}}], "tick2": [0.24, "sfx", ["swing", 0.7]], "ev": [
			[0.5, "wave", {"n": 4, "fan": 1.571, "dmg": 24, "size": 1.8, "v": 14.0, "life": 0.6, "roll": 0.05, "el": "steel"}, "x"], [1.2, "wave", {"n": 4, "fan": 1.571, "dmg": 24, "size": 1.8, "v": 14.0, "life": 0.6, "roll": 0.05, "el": "steel"}, "x"],
			[1.9, "wave", {"n": 4, "fan": 1.571, "dmg": 24, "size": 1.8, "v": 14.0, "life": 0.6, "roll": 0.05, "el": "steel"}, "x"], [2.6, "wave", {"n": 4, "fan": 1.571, "dmg": 24, "size": 1.8, "v": 14.0, "life": 0.6, "roll": 0.05, "el": "steel"}, "x"]]}]},
	"g-leap": {"cd": 9.0, "st": 22, "tag": "air smash", "t3": "落地震波更大，敵人會暈", "seq": [
		{"pose": "leap", "aim": "foe", "dur": 0.56, "inv": [0.0, 0.4], "ev": [[0.0, "leap", {"v": 8.4, "d": 8.0, "T": 0.5}], [0.0, "sfx", ["jump", 0.7]]]},
		{"anim": "plunge", "dur": 0.85, "a0": 0.12, "a1": 0.3, "dmg": 56, "reach": 2.8, "arc": 3.2, "heavy": true, "onland": [["burst", {"r": 3.2, "dmg": 48, "knock": 5.0, "heavy": true, "x3": {"r": 4.4, "stun": 2.0}}]]}]},
	"g-air": {"cd": 6.0, "st": 20, "tag": "", "t3": "劍壓變成兩道", "seq": [
		{"anim": "sweep", "dur": 0.85, "a0": 0.3, "a1": 0.46, "dmg": 40, "reach": 3.0, "arc": 1.7, "lunge": 3.0, "heavy": true, "ev": [
			[0.36, "wave", {"dmg": 48, "size": 2.3, "v": 15.0, "life": 0.7, "roll": 0.0, "knock": 9.0, "heavy": true, "el": "steel"}], [0.5, "wave", {"dmg": 48, "size": 2.3, "v": 15.0, "life": 0.7, "roll": 0.2, "knock": 9.0, "heavy": true, "el": "steel"}, 3], [0.36, "sfx", ["swing", 0.5]]]}]},
	"g-three": {"cd": 10.0, "st": 26, "tag": "smash", "t3": "最後一劍裂開地面", "seq": [
		{"anim": "l1", "dur": 0.5, "a0": 0.2, "a1": 0.34, "dmg": 36, "reach": 2.8, "arc": 1.5, "lunge": 4.0, "armor": true},
		{"anim": "up", "dur": 0.55, "a0": 0.18, "a1": 0.32, "dmg": 46, "reach": 2.9, "arc": 1.2, "lunge": 4.0, "lift": 5.4, "armor": true},
		{"anim": "hv", "dur": 0.95, "a0": 0.26, "a1": 0.42, "dmg": 78, "reach": 3.0, "arc": 1.1, "lunge": 5.0, "heavy": true, "stun": 1.6, "quake": true, "armor": true, "ev": [[0.36, "rend", {"d": 5.0, "w": 1.0, "dmg": 34, "heavy": true, "el": "gold"}, 3]]}]},
	"g-cleave": {"tag": "smash", "t3": "裂縫兩側再炸開一次", "seq": [
		{"pose": "wind", "of": "hv", "k": 0.85, "aim": "foe", "dur": 1.0, "gloom": 0.6, "inv": [0.0, 1.0], "ev": [[0.0, "sfx", ["iai_charge", 0.7]], [0.2, "glow", {"n": 14, "v": 2.5}], [0.45, "glow", {"n": 16, "v": 3.0}], [0.7, "glow", {"n": 20, "v": 3.5}], [0.8, "gleam"]]},
		{"anim": "hv", "dur": 1.5, "a0": 0.1, "a1": 0.24, "dmg": 180, "reach": 3.6, "arc": 1.0, "lunge": 6.0, "heavy": true, "stun": 2.8, "quake": true, "glow": "gold", "gloom": 0.6, "inv": [0.0, 1.1], "ev": [
			[0.14, "sfx", ["iai_break", 0.7]], [0.15, "spike", {"shape": "rift", "n": 10, "d": 13.0, "side": 1.7, "gap": 0.07, "size": 1.35, "T": 1.1, "show": true, "el": "earth"}], [0.15, "rend", {"d": 14.0, "w": 1.9, "T": 1.7, "v": 40.0, "tall": 5.0, "dmg": 250, "heavy": true, "stun": 2.8, "knock": 6.0, "el": "gold"}], [0.15, "shake", {"k": 1.4}],
			[0.5, "rend", {"n": 2, "fan": 0.34, "d": 12.0, "w": 1.4, "T": 1.2, "v": 40.0, "tall": 2.2, "dmg": 80, "heavy": true, "el": "gold"}, 3]]}]},
	# ---------- 破甲士 ----------
	"g-pierce": {"cd": 7.0, "st": 16, "tag": "half thrust", "t3": "刺中會暈眩", "seq": [
		{"pose": "half", "half": true, "aim": "foe", "dur": 0.3},
		{"anim": "half", "half": true, "dur": 0.7, "a0": 0.14, "a1": 0.26, "dmg": 88, "reach": 2.9, "arc": 0.34, "lunge": 9.0, "skull": 1.2, "heavy": true, "x3": {"stun": 1.6}, "xx": {"crack": 6.0, "through": true, "lunge": 20.0, "a1": 0.36, "trail": true}}]},
	"g-hook": {"cd": 9.0, "st": 16, "tag": "half smash", "t3": "砸出震波，打到一片", "seq": [
		{"anim": "hv", "flip": true, "half": true, "dur": 0.85, "a0": 0.36, "a1": 0.5, "dmg": 62, "blunt": true, "stun": 2.6, "reach": 2.1, "arc": 0.9, "lunge": 4.0, "heavy": true, "x3": {"quake": true, "reach": 2.9, "arc": 2.4}, "xx": {"dur": 0.62}},
		{"anim": "up", "only": "x", "flip": true, "half": true, "dur": 0.7, "a0": 0.16, "a1": 0.3, "dmg": 48, "blunt": true, "lift": 6.6, "reach": 2.3, "arc": 1.3, "lunge": 4.0, "heavy": true}]},
	"g-drill": {"tag": "half thrust", "t3": "衝得更遠，整排貫穿", "seq": [
		{"pose": "half", "half": true, "aim": "foe", "dur": 0.6, "gloom": 0.5, "inv": [0.0, 0.6], "ev": [[0.0, "sfx", ["iai_charge", 1.2, -6.0]], [0.5, "gleam"]]},
		{"anim": "half", "half": true, "through": true, "dur": 1.0, "a0": 0.1, "a1": 0.42, "dmg": 260, "reach": 2.8, "arc": 0.6, "lunge": 28.0, "skull": 1.3, "heavy": true, "stun": 2.4, "crack": 5.0, "inv": [0.0, 0.6], "trail": true, "glow": "gold", "ev": [[0.05, "sfx", ["iai_go", 0.9]], [0.1, "shake", {"k": 0.7}]], "x3": {"lunge": 42.0}}]},
	"g-crack": {"cd": 9.0, "st": 18, "tag": "smash", "t3": "範圍變大，一次破一群的甲", "seq": [
		{"anim": "hv", "dur": 0.95, "a0": 0.36, "a1": 0.52, "dmg": 84, "blunt": true, "crack": 6.0, "stun": 1.0, "reach": 2.8, "arc": 0.9, "lunge": 4.5, "heavy": true, "x3": {"arc": 2.4, "crack": 9.0}, "ev": [[0.44, "glow", {"f": 2.0, "y": 0.6, "n": 16, "v": 4.0}]]}]},
	"g-stepon": {"cd": 9.0, "st": 20, "tag": "air", "t3": "落點附近的敵人一起暈", "seq": [
		{"pose": "dash", "aim": "foe", "dur": 0.16, "ev": [[0.0, "dash", {"d": 6.0, "T": 0.14, "to": "foe", "stop": 0.5}]]},
		{"pose": "leap", "dur": 0.46, "inv": [0.0, 0.5], "ev": [[0.0, "hit", {"r": 2.0, "arc": 1.0, "dmg": 26, "blunt": true, "stun": 1.6}], [0.0, "leap", {"v": 8.2, "d": 0.6, "T": 0.46, "to": "front"}]]},
		{"anim": "plunge", "dur": 0.85, "a0": 0.1, "a1": 0.3, "dmg": 84, "reach": 2.6, "arc": 3.2, "heavy": true, "skull": 1.0, "x3": {"stun": 2.0, "reach": 3.4}}]},
	"g-saw": {"cd": 10.0, "st": 20, "tag": "half", "t3": "多拉兩次", "seq": [
		{"anim": "half", "half": true, "aim": "foe", "dur": 0.34, "a0": 0.1, "a1": 0.2, "dmg": 30, "reach": 2.6, "arc": 0.6, "lunge": 8.0, "stun": 1.6},
		{"anim": "half", "half": true, "dur": 0.19, "a0": 0.06, "a1": 0.13, "dmg": 20, "bleed": 6.0, "skull": 1.0, "reach": 2.7, "arc": 0.8, "lunge": 1.5, "rep": [4, 6], "ev": [[0.06, "sfx", ["cut", 0.8, -5.0]], [0.07, "glow", {"f": 1.6, "n": 5, "v": 3.0, "el": "red"}]]},
		{"anim": "dash", "dur": 0.66, "a0": 0.1, "a1": 0.24, "dmg": 52, "bleed": 8.0, "reach": 2.9, "arc": 1.6, "lunge": 2.0, "heavy": true}]},
	"g-dragon": {"tag": "half thrust air", "t3": "炸開的範圍更大", "seq": [
		{"pose": "leap", "half": true, "aim": "foe", "dur": 0.8, "gloom": 0.5, "inv": [0.0, 0.9], "ev": [[0.0, "sfx", ["iai_charge", 1.0]], [0.0, "leap", {"v": 13.0, "d": 9.0, "T": 0.8}], [0.6, "gleam"]]},
		{"anim": "plunge", "dur": 0.36, "a0": 0.05, "a1": 0.3, "dmg": 190, "reach": 2.6, "arc": 3.2, "heavy": true, "skull": 1.4, "crack": 8.0, "stun": 3.0, "gloom": 0.5, "glow": "gold", "inv": [0.0, 1.2], "onland": [["sfx", ["crash", 0.6, 4.0]], ["shake", {"k": 1.2}], ["shock", {"r": 4.0}], ["rend", {"n": 6, "fan": 1.047, "d": 5.0, "w": 0.7, "T": 1.0, "show": true, "el": "fire"}]]},
		{"pose": "stake", "go": 0.02, "dur": 1.2, "cancel": 0.95, "gloom": 0.5, "inv": [0.0, 1.0], "ev": [[0.15, "glow", {"n": 16, "v": 3.0, "el": "fire"}], [0.35, "glow", {"n": 20, "v": 4.0, "el": "fire"}],
			[0.55, "burst", {"r": 5.0, "dmg": 240, "stun": 2.6, "lift": 7.0, "skull": 1.4, "heavy": true, "el": "gold", "x3": {"r": 7.5}}], [0.55, "spike", {"shape": "ring", "out": true, "n": 8, "r": 2.8, "gap": 0.0, "size": 1.2, "T": 0.6, "show": true, "el": "earth"}], [0.55, "sfx", ["iai_break", 0.8]], [0.55, "shake", {"k": 1.3}]]}]},
	# ---------- 魔劍士・月 ----------
	"m-half": {"cd": 6.5, "mp": 14, "tag": "wave moon", "t3": "月牙會飛回來，再割一次", "seq": [
		{"pose": "charge", "of": "moon", "still": 0.09, "aim": "foe", "track": true, "dur": 0.50, "armor": true, "gloom": 0.5, "glow": "moon", "cam": [1.02, -0.05, -1.2, -4.0, 7.0], "tick": [0.04, "gather", {"n": 3, "el": "moon"}], "ev": [
			[0.0, "sfx", ["iai_charge", 1.0, -3.0]], [0.40, "gleam"]]},
		{"anim": "moon", "dur": 1.1, "a0": 0.09, "a1": 0.19, "dmg": 50, "reach": 3.8, "arc": 2.3, "lunge": 8.0, "heavy": true, "knock": 6.0, "armor": true, "cancel": 0.58, "glow": "moon", "gloom": 0.35, "cam": [1.5, 0.09, 1.7, 9.0, 18.0], "ev": [
			[0.03, "sweep", {"r": 3.3, "roll": 0.20}], [0.03, "sfx", ["iai_go", 0.75, 0.0]], [0.03, "sfx", ["swing", 0.45, 3.0]],
			[0.06, "wave", {"dmg": 90, "size": 4.6, "v": 17.0, "life": 0.72, "roll": 0.14, "heavy": true, "knock": 9.0, "el": "moon", "x3": {"back": true}}], [0.03, "flash", {"k": 0.2}], [0.06, "flash", {"k": 0.0, "dark": 0.88, "hold": 0.05}], [0.06, "shake", {"k": 0.85}], [0.06, "sfx", ["crash", 0.75, -4.0]],
			[0.06, "gust", {"k": 1.0, "n": 16}], [0.08, "scar", {"arc": [[3.0, 1.05, 0.20], [4.9, 0.72, 0.13], [7.0, 0.46, 0.08]]}], [0.06, "dust", {"n": 12, "f": 1.6}]]}]},
	"m-claw": {"cd": 6.0, "mp": 15, "tag": "wave moon", "t3": "再多兩道", "seq": [
		{"anim": "hv", "dur": 0.72, "a0": 0.28, "a1": 0.42, "dmg": 24, "reach": 2.6, "arc": 0.9, "lunge": 2.0, "glow": "moon", "ev": [
			[0.33, "wave", {"dmg": 30, "size": 1.35, "v": 17.0, "life": 0.6, "n": 3, "fan": 0.28, "roll": 1.35, "el": "moon", "x3": {"n": 5, "fan": 0.24}, "xx": {"n": 7, "fan": 0.22}}]]}]},
	"m-leap": {"cd": 8.0, "mp": 18, "tag": "wave moon air", "t3": "落地再放出一圈月牙", "seq": [
		{"pose": "leap", "dur": 0.5, "inv": [0.0, 0.35], "ev": [[0.0, "leap", {"v": 8.6, "d": 1.6, "T": 0.5, "to": "front"}], [0.36, "sfx", ["swing", 0.8]],
			[0.38, "wave", {"dmg": 38, "size": 1.8, "v": 16.0, "life": 0.7, "roll": 0.8, "el": "moon"}], [0.46, "wave", {"dmg": 38, "size": 1.8, "v": 16.0, "life": 0.7, "roll": -0.8, "el": "moon"}]]},
		{"anim": "plunge", "dur": 0.66, "a0": 0.12, "a1": 0.3, "dmg": 40, "reach": 2.6, "arc": 3.2, "heavy": true, "glow": "moon", "onland": [["wave", {"dmg": 26, "size": 1.1, "v": 12.0, "life": 0.5, "n": 8, "fan": 0.785, "roll": 0.1, "el": "moon"}, 3]]}]},
	"g-wheel": {"cd": 9.0, "mp": 22, "tag": "wave moon spin", "t3": "一次甩出兩輪", "seq": [
		{"anim": "l3", "dur": 0.85, "a0": 0.26, "a1": 0.46, "dmg": 30, "reach": 2.8, "arc": 3.2, "lunge": 1.0, "glow": "moon", "ev": [
			[0.38, "wave", {"dmg": 48, "size": 1.8, "v": 11.0, "life": 0.85, "wheel": true, "back": true, "el": "moon", "x3": {"n": 2, "fan": 0.5}}], [0.38, "sfx", ["iai_go", 0.8, -6.0]]]}]},
	"m-moon": {"mp": 30, "tag": "wave moon air", "t3": "劍氣更密，範圍更大", "seq": [
		{"pose": "float", "dur": 0.75, "aim": "foe", "gloom": 0.62, "hover": 2.2, "inv": [0.0, 1.0], "ev": [[0.0, "sfx", ["iai_charge"]], [0.0, "moon", {"T": 3.6}]]},
		{"pose": "float", "dur": 1.7, "gloom": 0.62, "hover": 2.4, "inv": [0.0, 2.0], "tick2": [0.17, "sfx", ["cut", 1.3, -6.0]], "ev": [[1.4, "fall", {"at": "front", "f": 2.0, "what": "moon", "size": 4.5, "down": 0.5, "show": true, "el": "moon"}], [0.0, "rain", {"at": "self", "r": 9.0, "n": 16, "T": 1.6, "dmg": 30, "aim": 0.85, "size": 1.5, "down": 0.26, "more": 2, "what": "moon", "el": "moon", "x3": {"r": 12.0, "n": 22, "dmg": 32}}]]},
		{"anim": "plunge", "dur": 1.1, "a0": 0.12, "a1": 0.3, "dmg": 70, "reach": 3.0, "arc": 3.2, "heavy": true, "gloom": 0.4, "glow": "moon", "inv": [0.0, 0.9], "onland": [
			["burst", {"r": 5.0, "dmg": 190, "stun": 2.4, "heavy": true, "el": "moon"}], ["wave", {"dmg": 48, "size": 2.6, "v": 14.0, "life": 0.6, "n": 6, "fan": 1.047, "roll": 0.7, "el": "moon"}], ["sfx", ["iai_break"]], ["shake", {"k": 1.1}]]}]},
}
