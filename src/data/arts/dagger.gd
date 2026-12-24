extends RefCounted
## 短劍：刺客（背刺與潛影）、斥候（投擲與陷阱）、術戰士（殘影與風）

const INFO := {"name": "短劍", "icon": "w-dagger", "say": "快、近、專找破綻，從背後打最痛。副手再拿一把就是雙刃。"}
const COMMON := [
	["k-light", "輕手", "p", "普攻傷害 +{0}%。", [["dmg", "light", 2], ["dmg", "heavy", 2]]],
	["k-flurry", "貼身三連", "a", "貼上去連割三刀。"],
	["k-throw", "擲短劍", "a", "把備用的短劍丟出去，中的敵人會變慢。"],
	["k-foot", "步伐", "p", "跑速 +{0}%，翻滾少耗 {1}% 耐力。", [["run", "", 1], ["roll", "", 3]]],
	["k-bleed", "放血", "p", "命中有 {0}% 機率讓敵人流血三秒。", [["bleed", "", 2]]],
	["k-slide", "滑步斬", "a", "壓低身子從敵人身邊滑過去，順手割一刀。"],
	["k-heel", "割踵", "a", "割腳跟，敵人五秒走不快。"],
]
const JOBS := [
	{"names": ["刺客", "夜刃", "暗影刺客", "無聲之刃"], "say": "不正面打。繞到背後、藏進影子，一刀解決一個。", "nodes": [
		["k-stab", "背刺", "p", "從背後打中時傷害 +{0}%。", [["vs", "back", 3]]],
		["k-behind", "繞背刺", "a", "閃到背後刺一刀，背刺倍率最高的一招。"],
		["k-hide", "潛影", "a", "融進影子裡五秒，敵人看不見。出手的第一刀傷害再加五成。"],
		["k-hundred", "百刺", "c", "貼身連刺十二下，最後迴身一斬。"],
		["k-throat", "封喉", "a", "貼上去割喉。敵人暈眩或浮空時傷害加倍。"],
		["k-drop", "空襲", "a", "跳上半空，對準敵人的背落下。"],
		["k-gap", "破綻", "p", "對暈眩的敵人傷害 +{0}%，會心率 +{1}%。", [["vs", "stun", 2.5], ["crit", "", 0.8]]],
		["k-chain", "影連", "a", "在影子之間跳四次，每次從不同方向刺一刀。"],
		["k-behindx", "繞背刺・雙牙", "x", "繞到背後連刺兩刀，敵人流血。", "k-behind"],
		["k-breath", "屏息", "p", "潛影中出手的傷害再 +{0}%，增益時間 +{1}%。", [["vs", "hide", 4], ["buff_t", "", 4]]],
		["k-hidex", "潛影・假身", "x", "留下一個假身，隨即炸開震暈身邊的敵人。", "k-hide"],
		["k-quiet", "無聲", "p", "打倒敵人回復 {0} 點耐力，所有招式的冷卻縮短 {1}%。", [["kill", "", 2.5], ["cd", "", 1.5]]],
		["k-void", "無聲之刃", "c", "四周的光熄掉。等光回來，每個敵人身上都多了一道致命傷。"]]},
	{"names": ["斥候", "飛刃手", "幻煙客", "千刃"], "say": "身上藏著數不清的短劍。扇擲、火藥、絆索，永遠不讓敵人靠近。", "nodes": [
		["k-aim", "擲準", "p", "投擲招式傷害 +{0}%，八公尺外再 +{1}%。", [["dmg", "throw", 2], ["far", "", 1]]],
		["k-fan", "扇擲", "a", "一把抓出五支短劍，扇形擲出去。"],
		["k-smoke", "煙霧脫身", "a", "丟下煙霧往後翻，煙裡的敵人看不清楚。"],
		["k-rain", "刃雨", "c", "把身上的短劍全部往天上一拋，落下來的時候沒有地方躲。"],
		["k-wire", "絆索", "a", "在腳前拉一條絆索，踩到的敵人摔倒。"],
		["k-bomb", "火藥瓶", "a", "丟出一瓶火藥，落地炸開，留下一片火。"],
		["k-prey", "獵物", "p", "對緩慢、定身或暈眩的敵人傷害 +{0}%。", [["vs", "slow", 2], ["vs", "root", 2], ["vs", "stun", 2]]],
		["k-boom", "迴刃", "a", "兩把刀飛出去再轉回來，來回都割。"],
		["k-throwx", "擲短劍・追", "x", "丟出去的短劍會轉彎追人，還會彈到下一個。", "k-throw"],
		["k-pack", "輕裝", "p", "投擲招式的冷卻縮短 {0}%，耐力少耗 {1}%。", [["cd", "throw", 2.5], ["st", "", 2]]],
		["k-smokex", "煙霧・毒", "x", "煙霧在原地留五秒，裡面的敵人又慢又痛。", "k-smoke"],
		["k-keen", "眼尖", "p", "會心率 +{0}%，核心技能傷害 +{1}%。", [["crit", "", 1], ["dmg", "core", 2]]],
		["k-thousand", "千刃", "c", "上百支短劍繞著身體飛起來，轉滿之後一起射出去。"]]},
	{"names": ["術戰士", "殘影士", "幻刃士", "萬影"], "say": "速度快到留下影子，影子也會殺人。風與殘影的短劍術。", "nodes": [
		["k-echo", "殘響", "p", "影與風的招式傷害 +{0}%，魔力恢復快 {1}%。", [["dmg", "shade", 2], ["mp", "", 4]]],
		["k-image", "殘影", "a", "讓殘影替你出手：兩個影子撲上去各割一刀。"],
		["k-wind", "風刺", "a", "刺出去的風比刀還長，七公尺內的敵人一起貫穿。"],
		["k-dance", "影舞", "c", "影子活過來八秒：你每打中一下，它就跟著補一刀。"],
		["k-swap", "換位", "a", "和敵人互換位置，順手刺一刀。搬不動頭目，就繞到牠背後。"],
		["k-cross", "交影斬", "a", "自己和影子從兩邊交叉斬過去。"],
		["k-breeze", "輕風", "p", "跑速 +{0}%，看破後三秒內傷害 +{1}%。", [["run", "", 1], ["dodge", "", 2.5]]],
		["k-ring", "環影", "a", "六把影刃繞著身體轉八秒，靠近的敵人一直被割。"],
		["k-imagex", "殘影・群", "x", "多三個影子。", "k-image"],
		["k-mirror", "鏡花", "p", "增益時間 +{0}%，魔力少耗 {1}%。", [["buff_t", "", 5], ["mpc", "", 2]]],
		["k-crossx", "交影斬・十字", "x", "再交叉一次，斬完放出兩道風刃。", "k-cross"],
		["k-self", "本我", "p", "影與風的會心率 +{0}%，冷卻縮短 {1}%。", [["crit", "shade", 1.2], ["cd", "shade", 2]]],
		["k-myriad", "萬影", "c", "十幾個影子同時衝上去，把每個敵人都斬過一輪，再回到身上。"]]},
]
const ARTS := {
	# ---------- 通用 ----------
	"k-flurry": {"cd": 4.0, "st": 10, "tag": "", "t3": "最後一刀把敵人打暈", "seq": [
		{"anim": "l1", "dur": 0.2, "a0": 0.06, "a1": 0.14, "dmg": 23, "reach": 1.7, "arc": 1.1, "lunge": 5.0}, {"anim": "l2", "dur": 0.2, "a0": 0.06, "a1": 0.14, "dmg": 23, "reach": 1.7, "arc": 1.1, "lunge": 4.0},
		{"anim": "l3", "dur": 0.46, "a0": 0.12, "a1": 0.26, "dmg": 46, "reach": 1.9, "arc": 2.2, "lunge": 4.0, "heavy": true, "x3": {"stun": 1.6}}]},
	"k-throw": {"cd": 5.0, "st": 8, "tag": "throw", "t3": "一次丟三把", "seq": [
		{"pose": "throw", "aim": "foe", "dur": 0.42, "cancel": 0.3, "ev": [[0.16, "sfx", ["swing", 1.4]],
			[0.18, "fire", {"proj": "dagger", "dmg": 38, "speed": 34.0, "slow": 2.5, "x3": {"n": 3, "fan": 0.2}, "xx": {"home": 5.0, "bounce": 2}}]]}]},
	"k-slide": {"cd": 5.0, "st": 12, "tag": "dash", "t3": "割到的敵人流血六秒", "seq": [
		{"pose": "dash", "aim": "foe", "dur": 0.26, "through": true, "inv": [0.0, 0.26], "ev": [[0.0, "dash", {"d": 5.0, "T": 0.2, "to": "behind", "el": "steel", "cut": {"dmg": 44, "back": 1.6, "x3": {"bleed": 6.0}}}], [0.08, "slash", {"r": 1.6, "y": -0.5}], [0.08, "sfx", ["cut", 1.3, -4.0]]]}]},
	"k-heel": {"cd": 7.0, "st": 10, "tag": "", "t3": "緩慢延長到八秒，並流血", "seq": [
		{"anim": "sweep", "low": true, "dur": 0.5, "a0": 0.14, "a1": 0.26, "dmg": 34, "slow": 5.0, "skull": 1.0, "reach": 1.9, "arc": 1.5, "lunge": 5.0, "x3": {"slow": 8.0, "bleed": 5.0}}]},
	# ---------- 刺客 ----------
	"k-behind": {"cd": 7.0, "st": 14, "tag": "dash thrust", "t3": "刺中會變慢六秒", "seq": [
		{"pose": "dash", "dur": 0.18, "through": true, "aim": "foe", "inv": [0.0, 0.3], "ev": [[0.0, "dash", {"d": 7.0, "T": 0.14, "to": "behind", "el": "dark"}]]},
		{"anim": "stab", "only": "x", "aim": "foe", "dur": 0.26, "a0": 0.08, "a1": 0.17, "dmg": 36, "back": 2.4, "bleed": 6.0, "reach": 2.1, "arc": 0.7, "lunge": 4.0},
		{"anim": "stab", "aim": "foe", "dur": 0.5, "a0": 0.12, "a1": 0.24, "dmg": 48, "back": 2.4, "reach": 2.1, "arc": 0.7, "lunge": 4.0, "heavy": true, "x3": {"slow": 6.0}}]},
	"k-hide": {"cd": 18.0, "st": 10, "tag": "", "t3": "延長到八秒", "seq": [
		{"pose": "crouch", "dur": 0.45, "cancel": 0.3, "inv": [0.0, 0.4], "ev": [[0.0, "smoke"], [0.12, "buff", {"k": "hide", "T": 5.0, "x3": {"T": 8.0}}], [0.12, "glow", {"n": 14, "v": 2.0, "el": "dark"}],
			[0.4, "burst", {"r": 3.4, "dmg": 46, "blunt": true, "stun": 2.2, "el": "dark"}, "x"]]}]},
	"k-hundred": {"tag": "thrust", "t3": "連刺十八下", "seq": [
		{"pose": "dash", "dur": 0.16, "aim": "foe", "gloom": 0.35, "inv": [0.0, 0.4], "ev": [[0.0, "dash", {"d": 8.0, "T": 0.13, "to": "foe"}]]},
		{"anim": "stab", "dur": 0.1, "a0": 0.03, "a1": 0.07, "dmg": 14, "reach": 2.2, "arc": 0.7, "lunge": 2.0, "skull": 0.9, "gloom": 0.35, "inv": [0.0, 0.12], "rep": [12, 18]},
		{"anim": "l3", "dur": 0.6, "a0": 0.18, "a1": 0.34, "dmg": 85, "reach": 2.4, "arc": 3.2, "lunge": 4.0, "heavy": true, "stun": 2.2, "ev": [[0.2, "slash", {"r": 2.2}]]}]},
	"k-throat": {"cd": 8.0, "st": 14, "tag": "", "t3": "割完流血八秒", "seq": [
		{"pose": "dash", "dur": 0.13, "aim": "foe", "ev": [[0.0, "dash", {"d": 4.0, "T": 0.11, "to": "foe", "stop": 0.5, "el": "dark"}]]},
		{"anim": "sweep", "dur": 0.52, "a0": 0.1, "a1": 0.22, "dmg": 62, "vs": 2.0, "skull": 1.0, "reach": 1.9, "arc": 1.0, "lunge": 3.0, "heavy": true, "x3": {"bleed": 8.0}, "ev": [[0.14, "slash", {"r": 1.6, "tilt": 0.0, "y": 0.35, "el": "red"}]]}]},
	"k-drop": {"cd": 9.0, "st": 16, "tag": "air", "t3": "落下時把四周的敵人震暈", "seq": [
		{"pose": "leap", "aim": "foe", "dur": 0.6, "inv": [0.0, 0.6], "ev": [[0.0, "leap", {"v": 9.6, "d": 8.0, "T": 0.6, "to": "over"}]]},
		{"anim": "plunge", "aim": "foe", "dur": 0.62, "a0": 0.08, "a1": 0.28, "dmg": 70, "back": 2.2, "reach": 2.2, "arc": 3.2, "heavy": true, "x3": {"stun": 1.8, "reach": 3.0}}]},
	"k-chain": {"cd": 11.0, "st": 20, "tag": "dash", "t3": "跳六次", "seq": [
		{"pose": "dash", "dur": 0.17, "through": true, "aim": "foe", "inv": [0.0, 0.3], "rep": [4, 6], "ev": [[0.0, "dash", {"d": 7.0, "T": 0.11, "to": "behind", "skew": 1.3, "el": "dark", "cut": {"dmg": 26, "back": 2.2, "skull": 0.8}}], [0.03, "slash", {"r": 1.8, "el": "dark"}], [0.03, "sfx", ["cut", 1.4, -5.0]]]},
		{"pose": "dash", "dur": 0.14, "cancel": 0.02}]},
	"k-void": {"tag": "dash", "t3": "致命傷再加三成", "seq": [
		{"pose": "crouch", "aim": "foe", "dur": 0.55, "gloom": 0.97, "inv": [0.0, 0.7], "ev": [[0.0, "sfx", ["iai_charge", 0.8]], [0.0, "smoke"]]},
		{"pose": "dash", "dur": 0.13, "through": true, "aim": "next", "gloom": 0.97, "inv": [0.0, 0.4], "rep": [8, 8], "ev": [
			[0.0, "dash", {"d": 12.0, "T": 0.09, "to": "behind", "skew": 1.2, "el": "dark", "cut": {"dmg": 24, "back": 1.6, "mark": 3.0}}], [0.02, "slash", {"r": 2.0, "el": "red"}], [0.02, "sfx", ["cut", 1.5, -7.0]]]},
		{"pose": "crouch", "dur": 1.1, "cancel": 0.8, "gloom": 0.7, "inv": [0.0, 0.9], "ev": [[0.4, "sfx", ["iai_break", 1.3, -3.0]], [0.4, "detonate", {"range": 14.0, "dmg": 230, "heavy": true, "stun": 2.4, "skull": 1.2, "el": "red", "x3": {"dmg": 300}}], [0.4, "shake", {"k": 0.8}]]}]},
	# ---------- 斥候 ----------
	"k-fan": {"cd": 6.0, "st": 12, "tag": "throw", "t3": "九支", "seq": [
		{"pose": "throw", "aim": "foe", "dur": 0.48, "cancel": 0.34, "ev": [[0.16, "sfx", ["swing", 1.2]], [0.18, "fire", {"proj": "dagger", "dmg": 22, "speed": 32.0, "n": 5, "fan": 0.16, "x3": {"n": 9, "fan": 0.13}}]]}]},
	"k-smoke": {"cd": 12.0, "st": 10, "tag": "", "t3": "煙裡的敵人暈更久", "seq": [
		{"pose": "flip", "dur": 0.56, "cancel": 0.5, "inv": [0.0, 0.5], "ev": [[0.0, "smoke"], [0.0, "hit", {"r": 3.0, "dmg": 10, "blunt": true, "stun": 1.6, "x3": {"stun": 3.2}}],
			[0.0, "field", {"at": "self", "r": 3.0, "T": 5.0, "tick": 0.5, "dmg": 11, "slow": 1.2, "air": true, "el": "dark"}, "x"], [0.0, "leap", {"v": 5.4, "d": 4.8, "T": 0.5, "to": "back"}]]}]},
	"k-rain": {"tag": "throw", "t3": "落得更密，範圍更大", "seq": [
		{"pose": "wind", "of": "up", "k": 0.7, "aim": "foe", "dur": 0.4, "gloom": 0.45, "inv": [0.0, 0.5], "ev": [[0.0, "sfx", ["iai_charge", 1.4, -5.0]]]},
		{"anim": "up", "dur": 1.0, "cancel": 0.8, "a0": 0.08, "a1": 0.2, "dmg": 20, "reach": 2.0, "arc": 1.4, "lunge": 0.0, "gloom": 0.45, "inv": [0.0, 0.8], "ev": [[0.12, "glow", {"n": 24, "v": 7.0, "el": "steel"}], [0.12, "sfx", ["swing", 0.7]],
			[0.45, "rain", {"at": "foe", "r": 5.0, "n": 26, "T": 1.7, "aim": 0.75, "more": 2, "what": "blade", "size": 1.0, "hit_r": 1.0, "dmg": 25, "skull": 0.9, "el": "steel", "x3": {"n": 38, "r": 6.5}}]]}]},
	"k-wire": {"cd": 6.0, "st": 6, "tag": "trap", "t3": "絆倒後再困住三秒", "seq": [
		{"pose": "plant", "dur": 0.55, "cancel": 0.42, "ev": [[0.36, "trap", {"f": 1.5, "r": 1.5, "dmg": 34, "stun": 3.0, "blunt": true, "x3": {"root": 6.0}}]]}]},
	"k-bomb": {"cd": 9.0, "st": 10, "tag": "throw fire", "t3": "爆炸與火都更大", "seq": [
		{"pose": "throw", "aim": "foe", "dur": 0.5, "cancel": 0.36, "ev": [[0.18, "fire", {"proj": "fireball", "dmg": 10, "speed": 19.0, "size": 0.7, "el": "fire", "boom": {"r": 2.6, "dmg": 62, "stun": 1.4, "heavy": true, "burn": 3.0, "el": "fire"},
			"field": {"r": 2.0, "T": 3.0, "tick": 0.5, "dmg": 8, "burn": 1.0, "el": "fire"}, "x3": {"boom": {"r": 3.8, "dmg": 78, "stun": 1.8, "heavy": true, "burn": 4.0, "el": "fire"}, "field": {"r": 3.0, "T": 5.0, "tick": 0.5, "dmg": 9, "burn": 1.0, "el": "fire"}}}]]}]},
	"k-boom": {"cd": 9.0, "st": 14, "tag": "throw", "t3": "四把", "seq": [
		{"pose": "throw", "aim": "foe", "dur": 0.5, "cancel": 0.36, "ev": [[0.18, "fire", {"proj": "dagger", "dmg": 54, "speed": 21.0, "size": 1.5, "wide": 0.3, "n": 2, "fan": 0.42, "pierce": 9, "back": true, "life": 0.5, "x3": {"n": 4, "fan": 0.3}}], [0.18, "sfx", ["swing", 0.8]]]}]},
	"k-thousand": {"tag": "throw", "t3": "多轉一輪，多射一波", "seq": [
		{"pose": "float", "aim": "foe", "dur": 1.5, "hover": 1.2, "gloom": 0.55, "inv": [0.0, 1.7], "ev": [[0.0, "sfx", ["iai_charge", 1.1]], [0.0, "orbit", {"n": 12, "r": 2.4, "T": 2.4, "v": 9.0, "tick": 0.25, "dmg": 15, "what": "sword", "el": "steel"}]], "tick": [0.14, "sfx", ["swing", 1.4, -8.0]]},
		{"pose": "float", "dur": 0.42, "hover": 1.2, "gloom": 0.55, "inv": [0.0, 0.6], "rep": [3, 5], "ev": [[0.1, "fire", {"proj": "dagger", "dmg": 26, "speed": 34.0, "n": 14, "fan": 0.449, "pierce": 2, "home": 3.0, "skull": 0.9}], [0.1, "sfx", ["cut", 1.2, -3.0]], [0.1, "shake", {"k": 0.35}]]},
		{"anim": "plunge", "dur": 0.8, "a0": 0.12, "a1": 0.3, "dmg": 40, "reach": 2.4, "arc": 3.2, "heavy": true, "inv": [0.0, 0.7], "onland": [["burst", {"r": 5.0, "dmg": 210, "stun": 2.4, "heavy": true, "el": "steel"}], ["sfx", ["iai_break", 1.2, -3.0]]]}]},
	# ---------- 術戰士・影與風 ----------
	"k-image": {"cd": 6.0, "mp": 14, "tag": "shade", "t3": "影子出手更重，敵人變慢", "seq": [
		{"anim": "l1", "aim": "foe", "dur": 0.42, "a0": 0.1, "a1": 0.2, "dmg": 20, "reach": 1.9, "arc": 1.2, "lunge": 4.0, "glow": "dark", "ev": [
			[0.08, "clone", {"n": 2, "gap": 0.16, "r": 7.0, "dmg": 32, "el": "dark", "x3": {"dmg": 42, "slow": 3.0}, "xx": {"n": 5, "gap": 0.1, "dmg": 24}}]]}]},
	"k-wind": {"cd": 5.0, "mp": 12, "tag": "shade wind thrust", "t3": "貫穿更遠，並擊退", "seq": [
		{"anim": "stab", "aim": "foe", "dur": 0.5, "a0": 0.12, "a1": 0.24, "dmg": 20, "reach": 2.2, "arc": 0.6, "lunge": 4.0, "glow": "wind", "ev": [
			[0.14, "fire", {"proj": "air", "dmg": 42, "speed": 38.0, "size": 1.3, "wide": 0.35, "pierce": 9, "life": 0.19, "skull": 0.9, "el": "wind", "x3": {"life": 0.32, "knock": 7.0}}]]}]},
	"k-dance": {"mp": 20, "tag": "shade", "t3": "延長到十二秒", "seq": [
		{"pose": "focus", "dur": 0.7, "cancel": 0.5, "gloom": 0.55, "inv": [0.0, 0.7], "ev": [[0.0, "sfx", ["iai_charge", 1.2, -4.0]], [0.36, "buff", {"k": "shade", "T": 8.0, "x3": {"T": 12.0}}], [0.36, "shock", {"r": 4.0, "el": "dark"}], [0.36, "sfx", ["iai_go", 0.9]],
			[0.36, "clone", {"n": 4, "gap": 0.1, "r": 8.0, "dmg": 40, "el": "dark"}]]}]},
	"k-swap": {"cd": 8.0, "mp": 12, "tag": "shade wind", "t3": "換過去的瞬間把敵人打暈", "seq": [
		{"pose": "dash", "aim": "foe", "dur": 0.16, "inv": [0.0, 0.4], "ev": [[0.06, "swap", {"r": 10.0, "dmg": 30, "el": "wind", "x3": {"stun": 2.0}}]]},
		{"anim": "stab", "aim": "foe", "dur": 0.46, "a0": 0.08, "a1": 0.2, "dmg": 52, "back": 2.2, "reach": 2.3, "arc": 0.9, "lunge": 6.0, "heavy": true, "glow": "wind"}]},
	"k-cross": {"cd": 8.0, "mp": 18, "tag": "shade dash", "t3": "交叉的地方炸開", "seq": [
		{"pose": "dash", "aim": "foe", "dur": 0.2, "through": true, "inv": [0.0, 0.3], "ev": [[0.0, "dash", {"d": 6.0, "T": 0.14, "to": "behind", "el": "dark", "cut": {"dmg": 44}}], [0.04, "clone", {"n": 1, "r": 8.0, "dmg": 44, "el": "dark"}], [0.05, "slash", {"r": 2.4, "tilt": 0.6, "el": "dark"}], [0.05, "slash", {"r": 2.4, "tilt": -0.6, "el": "wind"}], [0.05, "sfx", ["cut", 1.1]]]},
		{"pose": "dash", "only": "x", "aim": "foe", "dur": 0.2, "through": true, "inv": [0.0, 0.3], "ev": [[0.0, "dash", {"d": 6.0, "T": 0.14, "to": "behind", "skew": 1.0, "el": "dark", "cut": {"dmg": 28}}], [0.04, "clone", {"n": 1, "r": 8.0, "dmg": 28, "el": "dark"}], [0.05, "sfx", ["cut", 1.2]]]},
		{"anim": "l3", "aim": "foe", "dur": 0.46, "a0": 0.1, "a1": 0.22, "dmg": 22, "reach": 2.2, "arc": 2.4, "lunge": 2.0, "glow": "dark", "ev": [
			[0.12, "wave", {"n": 2, "fan": 0.5, "dmg": 34, "size": 1.4, "v": 17.0, "life": 0.5, "roll": 0.5, "el": "wind"}, "x"], [0.14, "burst", {"r": 2.8, "f": 1.0, "dmg": 38, "stun": 1.2, "heavy": true, "el": "dark"}, 3]]}]},
	"k-ring": {"cd": 16.0, "mp": 24, "tag": "shade", "t3": "九把影刃", "seq": [
		{"pose": "focus", "dur": 0.46, "cancel": 0.32, "ev": [[0.0, "sfx", ["eye", 0.9]], [0.24, "orbit", {"n": 6, "r": 1.9, "T": 8.0, "tick": 0.36, "dmg": 14, "what": "sword", "el": "dark", "x3": {"n": 9, "dmg": 18}}], [0.24, "shock", {"r": 2.0, "el": "dark"}]]}]},
	"k-myriad": {"mp": 30, "tag": "shade dash", "t3": "影子更多", "seq": [
		{"pose": "focus", "aim": "foe", "dur": 0.55, "gloom": 0.65, "inv": [0.0, 0.7], "ev": [[0.0, "sfx", ["iai_charge", 1.0]], [0.42, "gleam"]]},
		{"pose": "crouch", "dur": 1.15, "gloom": 0.7, "inv": [0.0, 1.3], "ev": [[0.0, "clone", {"n": 16, "gap": 0.065, "r": 12.0, "dmg": 23, "skull": 0.9, "el": "dark", "x3": {"n": 24, "gap": 0.045}}], [0.0, "sfx", ["iai_go", 0.9]]], "tick": [0.12, "sfx", ["cut", 1.4, -6.0]]},
		{"anim": "dash", "aim": "foe", "dur": 1.0, "a0": 0.08, "a1": 0.24, "dmg": 60, "reach": 3.0, "arc": 2.0, "lunge": 12.0, "heavy": true, "glow": "dark", "gloom": 0.5, "inv": [0.0, 0.8], "ev": [[0.12, "cuts", {"r": 7.0, "f": 0.0, "n": 18, "dmg": 180, "heavy": true, "stun": 2.2, "el": "dark"}], [0.12, "sfx", ["iai_break", 1.1, -3.0]], [0.12, "shake", {"k": 0.9}]]}]},
}
