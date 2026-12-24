extends RefCounted
## 單手劍：決鬥者（反擊與刺擊）、盾劍士（要拿盾）、魔劍士（火）

const INFO := {"name": "單手劍", "icon": "w-sword", "say": "最均衡。拿盾就擋下再反擊，盾還能當鈍器；拿短劍就是雙手開弓。"}
const COMMON := [
	["s-grip", "握劍", "p", "普攻傷害 +{0}%。", [["dmg", "light", 2], ["dmg", "heavy", 2]]],
	["s-thrust", "直刺", "a", "踏一步，把劍筆直送出去。距離比揮砍遠。"],
	["s-low", "撩腿斬", "a", "低身斬腿，把敵人絆倒。"],
	["s-guard", "架勢", "p", "格擋少耗 {0}% 耐力，完美格擋的時間多 {1} 毫秒。", [["guard", "", 3], ["parry", "", 4]]],
	["s-cut", "連斬", "p", "輕擊連段多一下，那一下傷害 +{0}%。", [["combo", "", 3]]],
	["s-cross", "十字斬", "a", "一直一橫，兩劍交叉在同一個地方。"],
	["s-side", "側身斬", "a", "閃到旁邊躲開正面，順勢斬一劍。"],
]
const JOBS := [
	{"names": ["決鬥者", "反擊劍士", "宮廷劍豪", "劍術宗師"], "say": "看準對手出手的那一刻還擊。刺得準，收得快。", "nodes": [
		["s-read", "看破反擊", "p", "格擋或看破後五秒內，下一招傷害 +{0}%。", [["read", "", 4]]],
		["s-ripo", "反擊斬", "a", "架開攻擊的瞬間回一劍。剛擋下攻擊時不管冷卻都能用，傷害加倍。"],
		["s-lunge", "踏步連刺", "a", "往前踏步，連刺三劍。"],
		["s-final", "終幕", "c", "八道劍光刺在同一點上，最後一劍貫穿。"],
		["s-stance", "招架架式", "a", "劍尖斜指等對手出手，被打中的瞬間撥開，再還一劍。"],
		["s-fly", "飛刺", "a", "整個人跟著劍飛出去，刺穿路上的敵人。"],
		["s-beat", "節奏", "p", "打中一下疊一層，每層傷害 +{0}%，最多十層。", [["rage", "", 0.2]]],
		["s-feint", "虛招", "a", "假裝出劍再抽身，騙出破綻就補上一刺。"],
		["s-lungex", "踏步連刺・星落", "x", "收尾那一劍帶出一束劍光，刺到八公尺外。", "s-lunge"],
		["s-vital", "要害", "p", "會心率 +{0}%，打中頭骨的折減少 {1}%。", [["crit", "", 1], ["skull", "", 4]]],
		["s-ripox", "反擊斬・雙影", "x", "多回一劍，而且把敵人打暈。", "s-ripo"],
		["s-calm", "從容", "p", "耐力少耗 {0}%，核心技能集得快 {1}%。", [["st", "", 1.5], ["core", "", 3]]],
		["s-thousand", "劍舞千刺", "c", "踩著舞步在敵人之間穿梭，一步一刺。行禮的瞬間，所有傷口同時裂開。"]]},
	{"names": ["盾劍士", "重盾士", "壁壘士", "不落城壁"], "say": "拿盾站在最前面，撞、擋、砸。打不倒的那一個。", "nodes": [
		["s-hold", "穩盾", "p", "盾的招式傷害 +{0}%，用的時候不會被打斷。格擋少耗 {2}% 耐力。", [["dmg", "shield", 3], ["tough", "shield", 1], ["guard", "", 3]]],
		["s-bash", "盾擊", "a", "用盾面猛撞，把敵人撞暈。鈍擊，頭骨再硬也沒用。剛擋下攻擊時不管冷卻都能用，傷害 +50%。"],
		["s-wall", "盾牆", "a", "蹲穩立盾，三秒內正面的攻擊全部擋下。再按一次提早收。"],
		["s-ultl", "盾牆反擊", "c", "硬吃一輪攻擊，再把力道全部還回去。挨得越多，還得越重。"],
		["s-charge", "盾衝", "a", "舉著盾往前衝，撞開擋路的敵人，途中不會被打斷。"],
		["s-edge", "盾緣下砸", "a", "用盾的邊緣砸下去，打倒地或暈眩的敵人更痛。"],
		["s-cover", "厚甲", "p", "受到的傷害減少 {0}%。", [["cut", "", 2]]],
		["s-disc", "擲盾", "a", "把盾擲出去，在敵人之間彈三次，再飛回手上。"],
		["s-wallx", "盾牆・反震", "x", "擋得住整圈，每擋一下就把敵人震暈。", "s-wall"],
		["s-thorn", "以牙還牙", "p", "擋下攻擊時反彈 {0} 點傷害，暈眩時間 +{1}%。", [["thorn", "", 4], ["stun", "", 3]]],
		["s-chargex", "盾衝・破城", "x", "衝到盡頭再砸出一圈衝擊，把敵人撞上半空。", "s-charge"],
		["s-last", "不落", "p", "打倒敵人回復 {0} 點生命，格擋少耗 {1}% 耐力。", [["hp", "", 1.2], ["guard", "", 2]]],
		["s-fort", "落城", "c", "躍起來，把全身的重量壓在盾上砸進地面。震波一圈比一圈大。"]]},
	{"names": ["魔劍士", "焰刃士", "熾焰劍士", "炎獄劍主"], "mage": true, "say": "劍上帶火。月牙劍氣所到之處都燒起來。", "nodes": [
		["s-flame", "焰斬", "a", "拖著火橫掃，劃過的地面燒三秒。"],
		["s-blast", "爆步", "a", "腳下炸開往前衝，衝過的敵人燒起來。"],
		["s-ember", "餘燼", "p", "火屬性傷害 +{0}%，命中有 {1}% 機率燃燒。", [["dmg", "fire", 2], ["burn", "", 2]]],
		["s-pillar", "炎柱斬", "a", "把劍插進地面，三道火柱沿著地面一路衝上來。"],
		["s-halfx", "弦月・爆", "x", "弦月每打中一隻就爆炸，一路炸過去。", "m-half"],
		["s-vein", "熱脈", "p", "對燃燒中的敵人傷害 +{0}%，魔力少耗 {1}%。", [["vs", "burn", 2.5], ["mpc", "", 2]]],
		["s-blastx", "爆步・連爆", "x", "落點再炸一次，敵人暈眩。", "s-blast"],
		["s-heart", "熾心", "p", "火屬性會心率 +{0}%，核心技能傷害 +{1}%。", [["crit", "fire", 1.2], ["dmg", "core", 2]]],
		["s-hell", "炎獄", "c", "劍往地上一插，三圈火柱從腳下往外噴，一圈比一圈遠。"]]},
]
const ARTS := {
	# ---------- 通用 ----------
	"s-thrust": {"cd": 4.0, "st": 12, "tag": "thrust", "t3": "刺得穿頭骨，並打斷敵人", "seq": [
		{"anim": "stab", "dur": 0.62, "a0": 0.2, "a1": 0.32, "dmg": 46, "reach": 2.9, "arc": 0.36, "lunge": 7.0, "x3": {"skull": 1.0, "heavy": true}}]},
	"s-low": {"cd": 6.0, "st": 12, "tag": "", "t3": "倒地時間加倍", "seq": [
		{"anim": "sweep", "low": true, "dur": 0.7, "a0": 0.26, "a1": 0.4, "dmg": 32, "reach": 2.2, "arc": 1.7, "lunge": 3.0, "skull": 1.0, "stun": 1.3, "x3": {"stun": 2.6}}]},
	"s-cross": {"cd": 5.0, "st": 14, "tag": "", "t3": "交叉的劍光往前飛出去", "seq": [
		{"anim": "hv", "dur": 0.36, "a0": 0.13, "a1": 0.24, "dmg": 26, "reach": 2.2, "arc": 0.9, "lunge": 5.0, "ev": [[0.17, "slash", {"r": 2.0, "tilt": 1.4}], [0.2, "wave", {"dmg": 18, "size": 1.4, "v": 16.0, "life": 0.45, "roll": 1.4, "el": "steel"}, 3]]},
		{"anim": "sweep", "dur": 0.58, "a0": 0.12, "a1": 0.26, "dmg": 38, "reach": 2.3, "arc": 1.7, "lunge": 3.0, "heavy": true, "ev": [[0.16, "slash", {"r": 2.1, "tilt": 0.0}], [0.18, "wave", {"dmg": 24, "size": 1.6, "v": 16.0, "life": 0.45, "roll": 0.0, "el": "steel"}, 3]]}]},
	"s-side": {"cd": 6.0, "st": 10, "tag": "dash", "t3": "命中會流血五秒", "seq": [
		{"pose": "dash", "dur": 0.18, "inv": [0.0, 0.28], "ev": [[0.0, "dash", {"d": 2.4, "T": 0.15, "to": "side"}]]},
		{"anim": "l2", "aim": "foe", "dur": 0.5, "a0": 0.1, "a1": 0.22, "dmg": 46, "reach": 2.5, "arc": 1.4, "lunge": 6.0, "heavy": true, "x3": {"bleed": 5.0}}]},
	# ---------- 決鬥者 ----------
	"s-ripo": {"cd": 6.0, "st": 8, "tag": "", "read": 2.0, "t3": "範圍變大，掃到旁邊的敵人", "seq": [
		{"anim": "l2", "dur": 0.44, "a0": 0.1, "a1": 0.22, "dmg": 42, "reach": 2.4, "arc": 1.3, "lunge": 5.0, "heavy": true, "x3": {"arc": 2.4, "reach": 2.8}, "ev": [[0.12, "slash", {"r": 2.1}]]},
		{"anim": "l1", "only": "x", "dur": 0.5, "a0": 0.08, "a1": 0.2, "dmg": 36, "reach": 2.5, "arc": 1.6, "lunge": 4.0, "stun": 1.8, "heavy": true, "ev": [[0.1, "slash", {"r": 2.3}]]}]},
	"s-lunge": {"cd": 6.0, "st": 14, "tag": "thrust", "t3": "連刺五劍", "seq": [
		{"anim": "stab", "dur": 0.29, "a0": 0.1, "a1": 0.18, "dmg": 20, "reach": 2.7, "arc": 0.42, "lunge": 6.0, "skull": 0.8, "rep": [2, 4]},
		{"anim": "stab", "dur": 0.55, "a0": 0.15, "a1": 0.26, "dmg": 38, "reach": 2.9, "arc": 0.42, "lunge": 8.0, "skull": 0.8, "heavy": true, "ev": [[0.18, "beam", {"d": 8.0, "w": 0.5, "dmg": 40, "skull": 1.0, "el": "gold", "flash": 0.15}, "x"]]}]},
	"s-final": {"tag": "thrust", "t3": "連刺十二劍", "seq": [
		{"pose": "wind", "of": "stab", "k": 0.7, "aim": "foe", "dur": 0.45, "gloom": 0.5, "inv": [0.0, 0.5], "ev": [[0.0, "sfx", ["iai_charge", 1.3, -6.0]], [0.34, "gleam"]]},
		{"anim": "stab", "dur": 0.1, "a0": 0.03, "a1": 0.07, "dmg": 17, "reach": 3.0, "arc": 0.55, "lunge": 4.0, "skull": 0.9, "gloom": 0.45, "inv": [0.0, 0.14], "rep": [8, 12], "ev": [[0.03, "slash", {"r": 1.6, "y": 0.1}]]},
		{"anim": "stab", "dur": 0.85, "a0": 0.18, "a1": 0.36, "dmg": 120, "reach": 3.2, "arc": 0.6, "lunge": 18.0, "through": true, "heavy": true, "stun": 2.2, "skull": 1.2, "gloom": 0.4, "inv": [0.0, 0.6], "trail": true, "glow": "gold", "ev": [[0.14, "sfx", ["iai_go", 1.1]], [0.18, "shake", {"k": 0.7}]]}]},
	"s-stance": {"cd": 9.0, "st": 8, "tag": "", "t3": "架式撐得更久：兩秒", "seq": [
		{"pose": "guard", "dur": 1.2, "guard": "counter", "cry": "撥開", "hit_to": 1, "end": true, "walk": 1.6, "x3": {"dur": 2.0}},
		{"anim": "stab", "dur": 0.72, "a0": 0.1, "a1": 0.24, "dmg": 105, "reach": 3.0, "arc": 0.7, "lunge": 9.0, "heavy": true, "stun": 1.8, "counter": true, "inv": [0.0, 0.5], "ev": [[0.08, "sfx", ["iai_go", 1.2, -5.0]]]}]},
	"s-fly": {"cd": 8.0, "st": 18, "tag": "thrust dash", "t3": "飛得更遠", "seq": [
		{"anim": "stab", "aim": "foe", "through": true, "dur": 0.72, "a0": 0.14, "a1": 0.42, "dmg": 122, "reach": 2.4, "arc": 0.7, "lunge": 20.0, "heavy": true, "skull": 1.0, "trail": true, "inv": [0.1, 0.42], "x3": {"lunge": 29.0}, "ev": [[0.1, "sfx", ["iai_go", 1.3, -5.0]]]}]},
	"s-feint": {"cd": 8.0, "st": 12, "tag": "thrust", "t3": "對暈眩的敵人再加五成", "seq": [
		{"pose": "wind", "of": "l1", "k": 0.95, "aim": "foe", "dur": 0.2, "ev": [[0.1, "sfx", ["swing", 1.3]]]},
		{"pose": "hop", "dur": 0.24, "inv": [0.0, 0.3], "ev": [[0.0, "hit", {"r": 3.0, "arc": 1.2, "dmg": 6, "stun": 1.2, "blunt": true}], [0.0, "dash", {"d": 2.8, "T": 0.18, "to": "back"}]]},
		{"anim": "stab", "aim": "foe", "dur": 0.64, "a0": 0.12, "a1": 0.28, "dmg": 76, "reach": 3.2, "arc": 0.5, "lunge": 14.0, "heavy": true, "x3": {"vs": 1.5}}]},
	"s-thousand": {"tag": "thrust dash", "t3": "多刺四步", "seq": [
		{"pose": "focus", "aim": "foe", "dur": 0.5, "gloom": 0.55, "inv": [0.0, 0.6], "ev": [[0.0, "sfx", ["iai_charge", 1.4, -4.0]], [0.4, "gleam"]]},
		{"anim": "stab", "aim": "next", "through": true, "dur": 0.19, "a0": 0.05, "a1": 0.15, "dmg": 28, "reach": 2.8, "arc": 1.0, "lunge": 0.0, "skull": 0.9, "gloom": 0.55, "inv": [0.0, 0.3], "rep": [10, 14], "glow": "gold", "ev": [
			[0.0, "dash", {"d": 10.0, "T": 0.11, "to": "foe", "stop": 0.7}], [0.09, "slash", {"r": 1.8, "el": "gold"}]]},
		{"pose": "focus", "dur": 1.2, "cancel": 0.85, "gloom": 0.55, "inv": [0.0, 0.9], "ev": [[0.44, "sfx", ["iai_break", 1.2, -3.0]], [0.44, "cuts", {"r": 8.0, "f": 0.0, "n": 20, "dmg": 210, "heavy": true, "stun": 2.2, "el": "gold"}], [0.44, "shake", {"k": 0.9}]]}]},
	# ---------- 盾劍士 ----------
	"s-bash": {"cd": 6.0, "st": 8, "read": 1.5, "need": "shield", "tag": "shield", "t3": "橫掃一片，並把敵人撞退", "seq": [
		{"anim": "bash", "dur": 0.55, "a0": 0.14, "a1": 0.28, "dmg": 34, "blunt": true, "stun": 2.2, "reach": 2.1, "arc": 1.2, "lunge": 7.0, "x3": {"arc": 2.6, "reach": 2.6, "knock": 5.0}}]},
	"s-wall": {"cd": 10.0, "st": 6, "need": "shield", "tag": "shield", "t3": "擋下時把敵人彈開並反傷", "seq": [
		{"pose": "wall", "dur": 3.0, "cancel": 0.3, "guard": "wall", "release": true, "walk": 1.2, "end": true, "x3": {"reflect": {"dmg": 26, "blunt": true, "knock": 7.0}}, "xx": {"round": true, "reflect": {"dmg": 34, "blunt": true, "stun": 1.4, "knock": 5.0}}}]},
	"s-ultl": {"need": "shield", "tag": "shield", "t3": "可以吸收更久：將近三秒", "seq": [
		{"pose": "wall", "dur": 1.8, "guard": "soak", "round": true, "release": true, "gloom": 0.35, "x3": {"dur": 2.8}},
		{"anim": "bash", "dur": 0.95, "a0": 0.12, "a1": 0.3, "dmg": 30, "blunt": true, "reach": 2.2, "arc": 1.4, "lunge": 8.0, "inv": [0.0, 0.7], "ev": [[0.14, "burst", {"r": 5.5, "dmg": 205, "soak": 2.5, "blunt": true, "stun": 2.8, "knock": 9.0, "heavy": true}]]}]},
	"s-charge": {"cd": 8.0, "st": 16, "need": "shield", "tag": "shield dash", "t3": "撞到會長時間暈眩", "seq": [
		{"anim": "bash", "dur": 0.9, "a0": 0.12, "a1": 0.62, "dmg": 48, "blunt": true, "stun": 1.0, "reach": 1.8, "arc": 1.3, "lunge": 15.0, "knock": 8.0, "armor": true, "trail": true, "x3": {"stun": 2.8}, "xx": {"dur": 0.62}},
		{"anim": "edge", "only": "x", "dur": 0.7, "a0": 0.2, "a1": 0.32, "dmg": 20, "blunt": true, "reach": 2.0, "arc": 1.2, "lunge": 3.0, "armor": true, "ev": [[0.24, "burst", {"f": 1.0, "r": 3.4, "dmg": 46, "blunt": true, "lift": 6.0, "heavy": true}]]}]},
	"s-edge": {"cd": 7.0, "st": 14, "need": "shield", "tag": "shield smash", "t3": "砸出震波，四周一起暈", "seq": [
		{"anim": "edge", "dur": 0.72, "a0": 0.28, "a1": 0.4, "dmg": 74, "blunt": true, "reach": 1.9, "arc": 0.9, "lunge": 4.0, "heavy": true, "vs": 1.6, "ev": [[0.3, "dust", {"n": 8, "f": 1.2}]], "x3": {"quake": true, "stun": 1.4, "reach": 2.8, "arc": 3.2}}]},
	"s-disc": {"cd": 10.0, "st": 14, "need": "shield", "tag": "shield throw", "t3": "彈六次", "seq": [
		{"pose": "throw", "left": true, "aim": "foe", "dur": 0.55, "cancel": 0.4, "ev": [[0.17, "fire", {"proj": "shield", "dmg": 78, "speed": 24.0, "blunt": true, "stun": 1.4, "bounce": 3, "back": true, "life": 0.55, "wide": 0.25, "x3": {"bounce": 6}}], [0.17, "sfx", ["swing", 0.6]]]}]},
	"s-fort": {"need": "shield", "tag": "shield smash air", "t3": "最外圈把敵人震上半空", "seq": [
		{"pose": "leap", "aim": "foe", "dur": 0.62, "gloom": 0.45, "inv": [0.0, 0.7], "ev": [[0.0, "leap", {"v": 10.0, "d": 8.0, "T": 0.58}], [0.0, "sfx", ["jump", 0.6]]]},
		{"anim": "plunge", "dur": 0.2, "a0": 0.05, "a1": 0.16, "dmg": 30, "blunt": true, "reach": 2.4, "arc": 3.2, "gloom": 0.45, "inv": [0.0, 1.0]},
		{"anim": "edge", "dur": 1.3, "a0": 0.05, "a1": 0.18, "dmg": 60, "blunt": true, "reach": 2.6, "arc": 3.2, "heavy": true, "gloom": 0.45, "inv": [0.0, 1.0], "ev": [
			[0.06, "burst", {"r": 4.0, "dmg": 148, "blunt": true, "stun": 2.6, "heavy": true}], [0.08, "spike", {"shape": "ring", "out": true, "n": 6, "r": 2.4, "gap": 0.0, "size": 0.8, "T": 0.8, "show": true, "el": "earth"}], [0.36, "spike", {"shape": "ring", "out": true, "n": 10, "r": 4.6, "gap": 0.0, "size": 1.2, "T": 0.8, "show": true, "el": "earth"}], [0.06, "sfx", ["crash", 0.6, 4.0]], [0.06, "shake", {"k": 1.2}],
			[0.34, "burst", {"r": 6.5, "dmg": 148, "blunt": true, "stun": 2.0, "heavy": true, "pitch": 0.85}], [0.62, "burst", {"r": 9.0, "dmg": 148, "blunt": true, "stun": 2.0, "heavy": true, "pitch": 0.7, "x3": {"lift": 7.0}}]]}]},
	# ---------- 魔劍士・火 ----------
	"s-flame": {"cd": 7.0, "mp": 14, "tag": "wave fire", "t3": "火燒得更遠更久", "seq": [
		{"anim": "sweep", "dur": 0.66, "a0": 0.2, "a1": 0.36, "dmg": 58, "reach": 2.7, "arc": 1.9, "lunge": 4.0, "heavy": true, "burn": 3.0, "glow": "fire", "ev": [
			[0.24, "field", {"at": "front", "f": 1.9, "r": 1.6, "T": 3.0, "tick": 0.5, "dmg": 8, "burn": 1.0, "el": "fire", "x3": {"r": 2.3, "T": 5.0, "f": 2.4}}], [0.22, "sfx", ["gun", 1.5, -8.0]]]}]},
	"s-blast": {"cd": 7.0, "mp": 16, "tag": "wave fire dash", "t3": "路線上留下火", "seq": [
		{"pose": "dash", "dur": 0.22, "through": true, "inv": [0.0, 0.3], "ev": [[0.0, "burst", {"r": 2.4, "dmg": 34, "knock": 5.0, "burn": 3.0, "heavy": true, "el": "fire"}], [0.0, "dash", {"d": 6.0, "T": 0.17, "to": "stick", "el": "fire", "cut": {"dmg": 40, "burn": 4.0}}],
			[0.02, "field", {"at": "self", "r": 1.2, "T": 3.0, "dmg": 4, "burn": 1.0, "el": "fire"}, 3], [0.12, "field", {"at": "self", "r": 1.2, "T": 3.0, "dmg": 4, "burn": 1.0, "el": "fire"}, 3]]},
		{"pose": "dash", "dur": 0.14, "cancel": 0.04, "ev": [[0.0, "burst", {"r": 3.0, "dmg": 34, "stun": 1.8, "burn": 4.0, "heavy": true, "el": "fire"}, "x"]]}]},
	"s-pillar": {"cd": 9.0, "mp": 22, "tag": "wave fire", "t3": "五道火柱", "seq": [
		{"pose": "stake", "go": 0.26, "aim": "foe", "dur": 0.75, "cancel": 0.55, "ev": [[0.3, "sfx", ["thud", 0.8]], [0.3, "shock", {"r": 1.6, "el": "fire"}],
			[0.3, "pillar", {"at": "line", "n": 3, "step": 2.0, "gap": 0.13, "r": 1.1, "T": 0.7, "tick": 0.8, "warn": 0.1, "dmg": 72, "lift": 4.0, "burn": 4.0, "heavy": true, "el": "fire", "x3": {"n": 5}}]]}]},
	"s-hell": {"mp": 35, "tag": "wave fire", "t3": "多一圈：四圈火柱", "seq": [
		{"pose": "float", "aim": "foe", "dur": 0.7, "gloom": 0.55, "inv": [0.0, 0.8], "ev": [[0.0, "sfx", ["iai_charge", 0.9]], [0.0, "circle", {"r": 3.0, "T": 1.0, "el": "fire"}], [0.5, "gleam"]]},
		{"pose": "stake", "go": 0.12, "dur": 1.5, "cancel": 1.15, "gloom": 0.55, "inv": [0.0, 1.3], "ev": [[0.16, "sfx", ["crash", 0.7, 2.0]], [0.16, "shake", {"k": 1.0}], [0.16, "burst", {"r": 4.0, "dmg": 150, "stun": 2.0, "burn": 5.0, "heavy": true, "el": "fire"}],
			[0.16, "pillar", {"at": "ring", "n": 6, "rings": 3, "more": 4, "ring": 2.4, "step": 2.3, "gap": 0.22, "r": 1.15, "T": 0.9, "tick": 1.0, "warn": 0.1, "dmg": 120, "lift": 5.0, "burn": 5.0, "heavy": true, "tall": 5.0, "el": "fire", "x3": {"rings": 4}}],
			[0.5, "field", {"at": "self", "r": 5.0, "T": 4.0, "tick": 0.5, "dmg": 10, "burn": 1.0, "el": "fire"}]]}]},
}
