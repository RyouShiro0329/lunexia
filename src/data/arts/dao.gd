extends RefCounted
## 刀：拔刀流、縮地流、魔劍士（風）

const INFO := {"name": "刀", "icon": "w-katana", "say": "靜中求快，一刀定勝負。左手要扶刀鞘，副手拿盾就不能拔刀。"}
const COMMON := [
	["grip", "握刀", "p", "普攻傷害 +{0}%。", [["dmg", "light", 2], ["dmg", "heavy", 2]]],
	["iai", "拔刀斬", "a", "吐氣的瞬間拔刀，又快又深的一刀。"],
	["lift", "挑斬", "a", "由下往上挑，把敵人打上半空，接著可以追擊。"],
	["foot", "步法", "p", "翻滾少耗 {0}% 耐力。", [["roll", "", 4]]],
	["breath", "呼吸法", "p", "耐力恢復快 {0}%。", [["regen", "", 4]]],
	["step", "縮地", "a", "蹬地衝出四公尺半，穿過敵人。推著搖桿就往那個方向。"],
	["hard", "強體", "a", "繃緊肌肉站穩：兩秒半內挨打不會被打斷，傷害減半。"],
]
const JOBS := [
	{"names": ["居合士", "拔刀師", "朧刀客", "霞斬刀聖"], "say": "一刀定勝負。蓄勢、借勢、看準再出手，單發傷害最高。", "nodes": [
		["stance", "拔刀架式", "p", "拔刀招式傷害 +{0}%。", [["dmg", "iai", 2]]],
		["noto", "納刀斬", "a", "先一斬，收刀的那一聲才帶出第二段斬擊。"],
		["after", "後之先", "a", "擺好架式等敵人出手，被打中的瞬間拔刀反擊。等不到就露出破綻。"],
		["flash", "一閃", "c", "蓄滿架式，一刀穿過十公尺。收刀那一聲，線上的敵人才同時裂開。"],
		["d-ring", "居合月輪", "a", "沉腰轉身，拔刀畫出一整圈，四周的敵人一起斬到。"],
		["tendon", "斷筋", "a", "斬向腿部，敵人四秒內動作變慢。"],
		["flow", "借勢", "p", "完美格擋或看破後五秒內，下一次拔刀不用蓄勢，傷害 +{0}%。", [["flow", "", 4]]],
		["d-swallow", "燕返", "a", "一刀斬下，刀還沒停就翻腕往上斬回來，兩刀快得像同一刀。"],
		["d-iaix", "拔刀斬・殘光", "x", "刀光過後，同一個地方再裂開一次。", "iai"],
		["calm", "靜心", "p", "核心技能集得快 {0}%；站著不動時傷害 +{1}%。", [["core", "", 3], ["still", "", 1.5]]],
		["d-notox", "納刀斬・殘響", "x", "收刀聲傳得更遠，眼前一大片都被斬到，並且流血。", "noto"],
		["d-mist", "朧", "p", "會心率 +{0}%，核心技能傷害 +{1}%。", [["crit", "", 1], ["dmg", "core", 2]]],
		["rift", "次元斬", "c", "按住蓄力 1.5 秒，蓄滿後放開，斬開四周 15 公尺的空間。沒蓄滿就放開或被打斷，扣一半劍勢。了白的成名技。"]]},
	{"names": ["迅步士", "雷步士", "迅雷客", "神速刀聖"], "say": "縮地連斬，忽前忽後。腳程最快，一個人追著一群打。", "nodes": [
		["d-pace", "連步", "p", "縮地與衝刺招式的冷卻縮短 {0}%，跑速 +{1}%。", [["cd", "dash", 3], ["run", "", 0.8]]],
		["bolt", "迅雷斬", "a", "縮地接拔刀，從八公尺外瞬間殺到。"],
		["d-cross", "交錯斬", "a", "從敵人身旁穿過去，擦身的同時斬出一刀，站定再回身補一刀。"],
		["triple", "三連雷步", "c", "連續三次縮地斬，穿過整群敵人。很耗魔力。"],
		["back", "回身斬", "a", "衝到敵人身後，回頭補一刀。背後傷害更高。"],
		["chase", "追身斬", "a", "跳起來追上半空中的敵人，砍一刀再劈下來。"],
		["d-gust", "殘風", "p", "貼身時傷害 +{0}%；打中一下疊一層，每層再 +{1}%，最多十層。", [["near", "", 1], ["rage", "", 0.15]]],
		["d-chaos", "亂步", "a", "繞著敵人衝五次，每次留下一刀，別人只看得到影子。"],
		["d-stepx", "縮地・殘影", "x", "縮地變成攻擊：路線上的敵人全部被斬到。", "step"],
		["d-linger", "殘身", "p", "看破後三秒內傷害 +{0}%；打倒敵人回復 {1} 點耐力。", [["dodge", "", 2.5], ["kill", "", 2]]],
		["d-boltx", "迅雷斬・落雷", "x", "殺到的瞬間打下一道雷，附近的敵人都會暈眩。", "bolt"],
		["d-speed", "極速", "p", "衝刺招式傷害 +{0}%，耐力少耗 {1}%。", [["dmg", "dash", 2.5], ["st", "dash", 3]]],
		["d-hundred", "百步連斬", "c", "一口氣衝十二次，把場上的敵人輪流斬過一遍，收刀時全部裂開。"]]},
	{"names": ["魔劍士", "風刃士", "嵐刃士", "天嵐劍主"], "mage": true, "say": "刀上帶風。劍氣貫穿整排，旋風把敵人捲在一起。", "nodes": [
		["m-gale", "旋嵐", "a", "捲起一道旋風往前走，把敵人吸進去慢慢割。"],
		["d-void", "真空斬", "a", "拔刀快到把空氣抽空，看不見的刃沿著一直線飛出去。"],
		["d-tail", "順風", "p", "風屬性傷害 +{0}%，跑速 +{1}%。", [["dmg", "wind", 2], ["run", "", 0.8]]],
		["d-wrap", "風鎧", "a", "風刃繞著身體轉十秒，靠近的敵人一直被割。跑得更快，受傷也少一點。"],
		["d-galex", "旋嵐・雙生", "x", "一次捲起兩道旋風。", "m-gale"],
		["d-ride", "乘風", "p", "魔力恢復快 {0}%，增益時間 +{1}%。", [["mp", "", 5], ["buff_t", "", 4]]],
		["d-halfx", "弦月・三重", "x", "弦月變成前後三道，一道比一道大。", "m-half"],
		["d-eye", "嵐眼", "p", "風屬性會心率 +{0}%，對浮空的敵人傷害 +{1}%。", [["crit", "wind", 1.2], ["vs", "lift", 3]]],
		["d-heaven", "天嵐", "c", "把整片敵人捲上半空，在風裡連斬，最後一刀把風壓回地面。"]]},
]
const ARTS := {
	# ---------- 通用 ----------
	"iai": {"cd": 6.0, "st": 14, "tag": "iai", "t3": "刀光更長，打得到四公尺", "seq": [
		{"pose": "stance", "sheathed": true, "dur": 0.2, "ev": [[0.0, "sfx", ["iai_slide", 1.3, -8.0]]]},
		{"anim": "dash", "dur": 0.66, "a0": 0.1, "a1": 0.24, "dmg": 62, "reach": 2.8, "arc": 1.7, "lunge": 10.0, "heavy": true, "x3": {"reach": 4.0},
			"ev": [[0.12, "slash", {"r": 2.6}], [0.36, "cuts", {"r": 3.0, "dmg": 36, "heavy": true}, "x"]]}]},
	"lift": {"cd": 5.0, "st": 14, "tag": "", "t3": "範圍變大，一次挑起一群", "seq": [
		{"anim": "up", "dur": 0.62, "a0": 0.2, "a1": 0.34, "dmg": 34, "reach": 2.2, "arc": 1.0, "lunge": 4.0, "lift": 6.2, "x3": {"arc": 2.6, "reach": 2.8}}]},
	"step": {"cd": 4.0, "st": 10, "tag": "dash", "t3": "衝得更遠：六公尺半", "seq": [
		{"pose": "dash", "dur": 0.24, "cancel": 0.15, "through": true, "inv": [0.0, 0.26], "ev": [
			[0.0, "dash", {"d": 4.6, "T": 0.14, "to": "stick", "x3": {"d": 6.6}, "xx": {"cut": {"dmg": 34}, "el": "steel"}}], [0.06, "slash", {"r": 2.2}, "x"], [0.06, "sfx", ["cut", 1.3, -4.0], "x"]]}]},
	"hard": {"cd": 12.0, "st": 8, "tag": "", "t3": "延長到四秒", "seq": [
		{"pose": "tense", "dur": 0.34, "cancel": 0.2, "ev": [[0.1, "buff", {"k": "hard", "T": 2.6, "x3": {"T": 4.2}}], [0.1, "shock", {"r": 1.4}], [0.1, "sfx", ["block", 0.7]]]}]},
	# ---------- 居合士 ----------
	"noto": {"cd": 5.0, "st": 12, "tag": "iai", "t3": "收刀再多一段斬擊", "seq": [
		{"anim": "l2", "dur": 0.4, "a0": 0.12, "a1": 0.24, "dmg": 26, "reach": 2.2, "arc": 1.3, "lunge": 4.0},
		{"pose": "noto", "dur": 0.7, "cancel": 0.5, "ev": [[0.0, "sfx", ["iai_slide", 1.2, -6.0]], [0.3, "sfx", ["iai_click"]],
			[0.33, "cuts", {"r": 3.2, "dmg": 42, "heavy": true, "xx": {"r": 5.0, "n": 13, "f": 2.4, "bleed": 5.0}}], [0.48, "cuts", {"r": 3.6, "dmg": 28, "heavy": true, "xx": {"r": 5.4, "n": 13, "f": 2.4}}, 3]]}]},
	"after": {"cd": 10.0, "st": 8, "tag": "iai", "t3": "架式撐得更久：一秒半", "seq": [
		{"pose": "stance", "sheathed": true, "dur": 0.95, "guard": "counter", "cry": "後之先", "round": true, "hit_to": 2, "miss_to": 1, "x3": {"dur": 1.5}}, {"pose": "stance", "sheathed": true, "dur": 0.35, "end": true},
		{"anim": "dash", "dur": 0.72, "a0": 0.08, "a1": 0.24, "dmg": 112, "reach": 3.2, "arc": 2.0, "lunge": 8.0, "heavy": true, "stun": 1.8, "counter": true, "inv": [0.0, 0.5], "ev": [[0.0, "sfx", ["iai_go", 1.0, -4.0]], [0.1, "slash", {"r": 3.0}]]}]},
	"flash": {"tag": "iai", "t3": "穿得更遠：十四公尺", "seq": [
		{"pose": "stance", "sheathed": true, "aim": "foe", "dur": 0.7, "gloom": 0.55, "inv": [0.0, 0.7], "ev": [[0.0, "sfx", ["iai_charge"]], [0.55, "gleam"]]},
		{"pose": "dash", "dur": 0.16, "through": true, "gloom": 0.7, "inv": [0.0, 0.2], "ev": [[0.0, "sfx", ["iai_go"]], [0.0, "mark"], [0.0, "dash", {"d": 10.0, "T": 0.1, "x3": {"d": 14.0}}], [0.12, "trace"]]},
		{"pose": "noto", "dur": 1.2, "cancel": 0.85, "gloom": 0.6, "inv": [0.0, 0.8], "ev": [[0.05, "sfx", ["iai_slide"]], [0.55, "sfx", ["iai_click"]], [0.62, "line", {"w": 2.0, "dmg": 330, "heavy": true, "stun": 2.2}], [0.62, "sfx", ["iai_break", 1.0, -3.0]], [0.62, "shake", {"k": 0.9}]]}]},
	"d-ring": {"cd": 8.0, "st": 16, "tag": "iai spin", "t3": "圈更大，並讓敵人流血", "seq": [
		{"pose": "stance", "sheathed": true, "dur": 0.24, "ev": [[0.0, "sfx", ["iai_slide", 1.2, -7.0]]]},
		{"anim": "l3", "dur": 0.72, "a0": 0.1, "a1": 0.28, "dmg": 68, "reach": 3.0, "arc": 3.2, "lunge": 1.0, "heavy": true, "glow": "steel", "x3": {"reach": 4.0, "bleed": 4.0},
			"ev": [[0.1, "slash", {"r": 3.0, "tilt": 0.05, "a": 0.6, "el": "steel"}], [0.14, "slash", {"r": 3.0, "tilt": 0.05, "a": 2.7, "el": "steel"}], [0.18, "slash", {"r": 3.0, "tilt": 0.05, "a": 4.8, "el": "steel"}], [0.12, "sfx", ["iai_go", 1.3, -6.0]]]}]},
	"tendon": {"cd": 9.0, "st": 12, "tag": "", "t3": "緩慢延長到七秒", "seq": [
		{"anim": "sweep", "low": true, "dur": 0.72, "a0": 0.26, "a1": 0.4, "dmg": 58, "reach": 2.4, "arc": 1.6, "lunge": 3.5, "slow": 4.0, "skull": 1.0, "x3": {"slow": 7.0, "reach": 2.9}}]},
	"d-swallow": {"cd": 7.0, "st": 16, "tag": "iai", "t3": "再接第三刀橫斬", "seq": [
		{"anim": "hv", "dur": 0.3, "a0": 0.1, "a1": 0.2, "dmg": 44, "reach": 2.6, "arc": 1.0, "lunge": 7.0, "ev": [[0.12, "slash", {"r": 2.4, "tilt": 1.3}]]},
		{"anim": "up", "dur": 0.58, "a0": 0.05, "a1": 0.18, "dmg": 60, "reach": 2.8, "arc": 1.2, "lunge": 4.0, "heavy": true, "lift": 5.0, "x3": {"dur": 0.3}, "ev": [[0.07, "slash", {"r": 2.7, "tilt": -1.3}], [0.05, "sfx", ["iai_go", 1.3, -6.0]]]},
		{"anim": "dash", "only": 3, "dur": 0.6, "a0": 0.07, "a1": 0.2, "dmg": 58, "reach": 3.0, "arc": 1.9, "lunge": 6.0, "heavy": true, "ev": [[0.1, "slash", {"r": 2.8}]]}]},
	"rift": {"tag": "iai", "t3": "", "seq": []},
	# ---------- 迅步士 ----------
	"bolt": {"cd": 9.0, "st": 16, "tag": "iai dash", "t3": "落刀時敵人會流血五秒", "seq": [
		{"pose": "dash", "dur": 0.2, "through": true, "aim": "foe", "inv": [0.0, 0.25], "ev": [[0.0, "dash", {"d": 8.5, "T": 0.17, "to": "foe", "bolt": true, "el": "bolt"}]]},
		{"anim": "dash", "dur": 0.6, "a0": 0.07, "a1": 0.2, "dmg": 64, "reach": 2.7, "arc": 1.8, "lunge": 4.0, "heavy": true, "glow": "bolt", "x3": {"bleed": 5.0},
			"ev": [[0.08, "slash", {"r": 2.4, "el": "bolt"}], [0.12, "pillar", {"at": "foe", "f": 1.5, "n": 1, "r": 1.8, "T": 0.4, "tick": 0.5, "warn": 0.05, "dmg": 46, "stun": 1.8, "heavy": true, "tall": 6.0, "el": "bolt"}, "x"]]}]},
	"d-cross": {"cd": 7.0, "st": 14, "tag": "dash", "t3": "第二刀把敵人挑上半空", "seq": [
		{"pose": "dash", "dur": 0.2, "through": true, "aim": "foe", "inv": [0.0, 0.3], "ev": [[0.0, "dash", {"d": 6.0, "T": 0.16, "to": "behind", "cut": {"dmg": 36}}], [0.07, "slash", {"r": 2.2}], [0.07, "sfx", ["cut", 1.2, -3.0]]]},
		{"anim": "l2", "aim": "foe", "dur": 0.52, "a0": 0.1, "a1": 0.23, "dmg": 48, "reach": 2.6, "arc": 1.7, "lunge": 4.0, "heavy": true, "x3": {"lift": 5.6}}]},
	"triple": {"mp": 25, "tag": "iai dash", "loop": [3, 4], "t3": "多一次：四連", "seq": [
		{"pose": "dash", "dur": 0.17, "through": true, "aim": "next", "gloom": 0.35, "inv": [0.0, 0.5], "ev": [[0.0, "dash", {"d": 11.0, "T": 0.14, "to": "foe", "bolt": true, "el": "bolt"}]]},
		{"anim": "dash", "dur": 0.34, "a0": 0.05, "a1": 0.18, "dmg": 124, "reach": 2.9, "arc": 2.0, "lunge": 6.0, "heavy": true, "glow": "bolt", "inv": [0.0, 0.34], "ev": [[0.06, "slash", {"r": 2.8, "el": "bolt"}]]}]},
	"back": {"cd": 8.0, "st": 14, "tag": "dash", "t3": "命中會暈眩", "seq": [
		{"pose": "dash", "dur": 0.2, "through": true, "aim": "foe", "inv": [0.0, 0.25], "ev": [[0.0, "dash", {"d": 7.5, "T": 0.16, "to": "behind"}]]},
		{"anim": "dash", "aim": "foe", "dur": 0.6, "a0": 0.12, "a1": 0.26, "dmg": 54, "back": 1.8, "reach": 2.7, "arc": 1.8, "lunge": 3.0, "heavy": true, "x3": {"stun": 1.8}}]},
	"chase": {"cd": 7.0, "st": 16, "tag": "air", "t3": "落地帶震波，把敵人震暈", "seq": [
		{"pose": "leap", "dur": 0.46, "aim": "foe", "inv": [0.0, 0.25], "ev": [[0.0, "leap", {"v": 6.8, "d": 7.0, "T": 0.36}], [0.24, "sfx", ["swing", 1.1]], [0.3, "hit", {"r": 2.6, "arc": 1.7, "dmg": 46, "top": 3.4}], [0.3, "slash", {"r": 2.2, "y": 0.4}]]},
		{"anim": "plunge", "dur": 0.62, "a0": 0.12, "a1": 0.3, "dmg": 74, "reach": 2.3, "arc": 3.2, "heavy": true, "x3": {"stun": 1.6, "reach": 3.2}}]},
	"d-chaos": {"cd": 10.0, "st": 20, "tag": "dash", "t3": "衝七次", "seq": [
		{"pose": "dash", "dur": 0.15, "through": true, "aim": "foe", "inv": [0.0, 0.3], "rep": [5, 7], "ev": [[0.0, "dash", {"d": 7.0, "T": 0.11, "to": "behind", "skew": 1.0, "cut": {"dmg": 24, "skull": 0.8}}], [0.03, "slash", {"r": 2.2}], [0.03, "sfx", ["cut", 1.3, -5.0]]]},
		{"pose": "dash", "dur": 0.16, "cancel": 0.02}]},
	"d-hundred": {"mp": 30, "tag": "iai dash", "t3": "衝十六次", "seq": [
		{"pose": "stance", "sheathed": true, "aim": "foe", "dur": 0.45, "gloom": 0.55, "inv": [0.0, 0.5], "ev": [[0.0, "sfx", ["iai_charge", 1.2]], [0.36, "gleam"]]},
		{"pose": "dash", "dur": 0.115, "through": true, "aim": "next", "gloom": 0.6, "inv": [0.0, 0.4], "rep": [12, 16], "ev": [
			[0.0, "dash", {"d": 12.0, "T": 0.09, "to": "behind", "skew": 0.9, "bolt": true, "el": "bolt", "cut": {"dmg": 28, "skull": 0.9}}], [0.02, "slash", {"r": 2.6, "el": "bolt"}], [0.02, "sfx", ["cut", 1.4, -6.0]]]},
		{"pose": "noto", "dur": 1.05, "cancel": 0.75, "gloom": 0.55, "inv": [0.0, 0.8], "ev": [[0.0, "sfx", ["iai_slide"]], [0.42, "sfx", ["iai_click"]],
			[0.48, "cuts", {"r": 8.0, "f": 0.0, "n": 20, "dmg": 120, "heavy": true, "stun": 2.0, "el": "bolt"}], [0.48, "sfx", ["iai_break", 1.1, -3.0]], [0.48, "shake", {"k": 0.9}]]}]},
	# ---------- 魔劍士・風 ----------
	"m-gale": {"cd": 12.0, "mp": 24, "tag": "wave wind spin", "t3": "旋風會自己追敵人", "seq": [
		{"anim": "l3", "dur": 0.78, "a0": 0.28, "a1": 0.48, "dmg": 20, "reach": 2.4, "arc": 3.2, "lunge": 1.0, "glow": "wind", "ev": [
			[0.44, "gale", {"dmg": 9, "T": 4.0, "r": 2.2, "v": 3.4, "el": "wind", "x3": {"hunt": true, "T": 5.5}, "xx": {"n": 2, "fan": 0.8}}]]}]},
	"d-void": {"cd": 7.0, "mp": 14, "tag": "iai wave wind", "t3": "飛得更遠，並讓敵人流血", "seq": [
		{"pose": "stance", "sheathed": true, "dur": 0.24, "ev": [[0.0, "sfx", ["iai_slide", 1.3, -8.0]]]},
		{"anim": "dash", "dur": 0.62, "a0": 0.08, "a1": 0.2, "dmg": 24, "reach": 2.4, "arc": 1.5, "lunge": 2.0, "glow": "wind", "ev": [
			[0.1, "wave", {"dmg": 66, "size": 1.35, "v": 30.0, "life": 0.42, "roll": 0.0, "skull": 1.0, "heavy": true, "el": "wind", "x3": {"life": 0.62, "bleed": 5.0}}], [0.1, "sfx", ["iai_go", 1.3, -4.0]]]}]},
	"d-wrap": {"cd": 18.0, "mp": 26, "tag": "wave wind", "t3": "風刃變成六道", "seq": [
		{"pose": "cast", "dur": 0.5, "cancel": 0.38, "ev": [[0.0, "sfx", ["eye", 1.1]], [0.3, "buff", {"k": "wrap", "T": 10.0}], [0.3, "orbit", {"n": 4, "r": 1.9, "T": 10.0, "tick": 0.4, "dmg": 13, "el": "wind", "x3": {"n": 6, "dmg": 17}}], [0.3, "shock", {"r": 2.0, "el": "wind"}], [0.3, "sfx", ["swing", 0.6]]]}]},
	"d-heaven": {"mp": 35, "tag": "wave wind air", "t3": "落地再放出三道旋風", "seq": [
		{"pose": "stance", "sheathed": true, "aim": "foe", "dur": 0.5, "gloom": 0.5, "inv": [0.0, 0.6], "ev": [[0.0, "sfx", ["iai_charge", 1.1]], [0.4, "gleam"]]},
		{"anim": "up", "dur": 0.5, "a0": 0.1, "a1": 0.26, "dmg": 40, "reach": 3.2, "arc": 3.2, "lunge": 0.0, "lift": 9.0, "glow": "wind", "gloom": 0.5, "inv": [0.0, 0.6], "ev": [
			[0.12, "sfx", ["iai_go", 0.8]], [0.12, "pillar", {"at": "self", "n": 1, "r": 3.4, "T": 2.5, "tick": 0.25, "warn": 0.0, "dmg": 12, "lift": 4.0, "tall": 6.0, "el": "wind"}], [0.14, "hit", {"r": 6.0, "dmg": 30, "lift": 9.5}]]},
		{"pose": "float", "dur": 1.6, "hover": 3.0, "gloom": 0.55, "inv": [0.0, 1.7], "tick": [0.16, "hit", {"r": 6.0, "dmg": 14, "top": 9.0, "lift": 4.0}], "tick2": [0.11, "slash", {"r": 3.4, "el": "wind", "a": 1.2}]},
		{"anim": "plunge", "dur": 1.1, "a0": 0.12, "a1": 0.3, "dmg": 60, "reach": 3.0, "arc": 3.2, "heavy": true, "gloom": 0.4, "glow": "wind", "inv": [0.0, 0.9], "onland": [
			["burst", {"r": 6.0, "dmg": 135, "stun": 2.4, "heavy": true, "el": "wind"}], ["gale", {"n": 3, "fan": 2.09, "dmg": 9, "r": 1.8, "T": 2.6, "v": 4.0, "el": "wind"}, 3], ["sfx", ["iai_break"]], ["shake", {"k": 1.1}]]}]},
}
