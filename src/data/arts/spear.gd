extends RefCounted
## 長槍：突擊兵（衝刺與跳躍）、槍兵（架槍與長刺）、術戰士（土）

const INFO := {"name": "長槍", "icon": "w-spear", "say": "打得比劍遠。架住槍尾，讓衝過來的野獸自己撞上來。沒有副手。"}
const COMMON := [
	["p-grip", "滑把", "p", "普攻傷害 +{0}%。", [["dmg", "light", 2], ["dmg", "heavy", 2]]],
	["p-flurry", "連刺", "a", "槍桿在前手裡滑動，原地連刺五下。"],
	["p-sweep", "槍桿橫掃", "a", "用槍桿橫掃，把靠近的敵人打退、打暈。"],
	["p-reach", "長兵", "p", "普攻打得更遠：距離 +{0}%。", [["reach", "", 1.5]]],
	["p-foot", "步伐", "p", "翻滾少耗 {0}% 耐力，跑速 +{1}%。", [["roll", "", 3], ["run", "", 0.8]]],
	["p-vault", "撐竿跳刺", "a", "撐著槍桿躍起，從上面刺下來。"],
	["p-up", "挑槍", "a", "槍尖從下往上一挑，把敵人挑上半空。"],
]
const JOBS := [
	{"names": ["突擊兵", "破陣兵", "躍龍兵", "天墜龍槍"], "say": "挺槍就衝，跳起來就落在敵人頭上。", "nodes": [
		["p-rush", "衝勢", "p", "衝刺與跳躍招式傷害 +{0}%。", [["dmg", "dash", 2], ["dmg", "air", 2]]],
		["p-dash", "突進刺", "a", "挺槍往前衝，刺穿擋在路上的敵人。"],
		["p-jump", "躍刺", "a", "高高跳起，瞄準敵人直直落下。"],
		["p-drive", "貫穿突進", "c", "挺槍直衝十一公尺，路上的全部貫穿。"],
		["p-turn", "迴旋槍", "a", "握住槍尾大圈橫掃兩圈，把圍上來的敵人全部掃開。"],
		["p-trip", "鉤腿", "a", "槍桿貼地一鉤，敵人整個摔倒。對衝過來的特別有效。"],
		["p-air", "滯空", "p", "對浮空的敵人傷害 +{0}%，跳躍招式的冷卻縮短 {1}%。", [["vs", "lift", 3], ["cd", "air", 3]]],
		["p-three", "三連突", "a", "連續突進三次，每一次都換一個目標。"],
		["p-jumpx", "躍刺・龍落", "x", "落地的瞬間槍氣炸開一圈，把敵人震上半空。", "p-jump"],
		["p-break", "破陣", "p", "打倒敵人回復 {0} 點耐力，會心率 +{1}%。", [["kill", "", 2.5], ["crit", "", 1]]],
		["p-dashx", "突進刺・龍牙", "x", "突進到底再補一記，槍氣往前竄出七公尺。", "p-dash"],
		["p-wing", "龍翼", "p", "核心技能傷害 +{0}%，集得快 {1}%。", [["dmg", "core", 2], ["core", "", 2]]],
		["p-heaven", "天墜", "c", "跳到看不見的高度，帶著槍像流星一樣砸下來。"]]},
	{"names": ["槍兵", "衛槍士", "方陣長", "鐵壁槍聖"], "say": "站穩了不動。衝得越猛的敵人，被刺得越深。", "nodes": [
		["p-tip", "槍尖", "p", "刺擊招式傷害 +{0}%，打中頭骨的折減少 {1}%。", [["dmg", "thrust", 2], ["skull", "", 3]]],
		["p-brace", "架槍", "a", "槍尾抵地。衝過來的敵人會自己撞上槍尖。"],
		["p-long", "長刺", "a", "前手一鬆，讓槍桿整根滑出去，刺到五公尺外。"],
		["p-recoil", "架槍反衝", "c", "架槍硬接一輪，再把力道一口氣刺回去。"],
		["p-wheel", "輪轉", "a", "槍在身前轉成一面盾，正面的攻擊全部撥開，靠近的敵人被打退。"],
		["p-nail", "釘足", "a", "一槍釘住敵人的腳，三秒走不動。"],
		["p-keep", "守距", "p", "對緩慢或定身的敵人傷害 +{0}%，受到的傷害減少 {1}%。", [["vs", "slow|root", 2.5], ["cut", "", 1]]],
		["p-hedge", "槍陣", "a", "在前方插下一排槍，撞上來的敵人被刺傷、擋下。"],
		["p-bracex", "架槍・反擊", "x", "撞上槍尖的敵人會被挑開，並且破甲六秒。", "p-brace"],
		["p-steady", "穩陣", "p", "站著不動時傷害 +{0}%，格擋少耗 {1}% 耐力。", [["still", "", 2], ["guard", "", 3]]],
		["p-longx", "長刺・貫列", "x", "長刺帶出一道槍氣，貫穿十二公尺。", "p-long"],
		["p-iron", "鐵壁", "p", "完美格擋的時間多 {0} 毫秒，擋下時反彈 {1} 點傷害。", [["parry", "", 5], ["thorn", "", 4]]],
		["p-myriad", "萬槍", "c", "一聲令下，幾十把槍從天上落下，插滿整片地面。"]]},
	{"names": ["術戰士", "岩槍士", "地脈槍士", "裂地槍聖"], "say": "槍尾頓地，大地跟著動。石筍、岩鎧、裂地，越打越站得穩。", "nodes": [
		["p-vein", "地脈感應", "p", "土屬性傷害 +{0}%，魔力恢復快 {1}%。", [["dmg", "earth", 2], ["mp", "", 4]]],
		["p-spike", "石筍", "a", "槍尾頓地，一排石筍往前竄出。"],
		["p-rock", "岩鎧", "a", "石片裹住身體八秒：受傷少 45%，抵抗升到二級。"],
		["p-rend", "裂地", "c", "一槍插進地面，大地裂開三道，敵人全被震上半空。"],
		["p-stone", "岩矛", "a", "挑起一塊石頭，用槍打出去，砸中就碎開。"],
		["p-bog", "陷地", "a", "把敵人腳下變成泥沼，走不快也追不上來。"],
		["p-heavy", "沉重", "p", "暈眩時間 +{0}%，對緩慢的敵人傷害 +{1}%。", [["stun", "", 3], ["vs", "slow", 2.5]]],
		["p-column", "石林", "a", "五根大石筍圍著敵人升起來，把牠夾在中間。"],
		["p-spikex", "石筍・三叉", "x", "石筍往三個方向一起竄。", "p-spike"],
		["p-root", "扎根", "p", "受到的傷害減少 {0}%，增益時間 +{1}%。", [["cut", "", 1.2], ["buff_t", "", 4]]],
		["p-rockx", "岩鎧・崩", "x", "裹上身時石片往外炸開，之後繞著身體轉，靠近的敵人一直被砸。", "p-rock"],
		["p-deep", "深根", "p", "土屬性會心率 +{0}%，核心技能傷害 +{1}%。", [["crit", "earth", 1.2], ["dmg", "core", 2]]],
		["p-ruin", "崩岳", "c", "把整座山的重量叫下來。巨石一顆接一顆砸落，最後一顆最大。"]]},
]
const ARTS := {
	# ---------- 通用 ----------
	"p-flurry": {"cd": 5.0, "st": 14, "tag": "thrust", "t3": "連刺八下", "seq": [
		{"anim": "stab", "dur": 0.19, "a0": 0.07, "a1": 0.13, "dmg": 15, "reach": 3.5, "arc": 0.36, "lunge": 2.4, "skull": 0.75, "rep": [4, 7]},
		{"anim": "stab", "dur": 0.5, "a0": 0.16, "a1": 0.26, "dmg": 32, "reach": 3.7, "arc": 0.36, "lunge": 6.0, "skull": 0.75, "heavy": true}]},
	"p-sweep": {"cd": 7.0, "st": 16, "tag": "spin", "t3": "掃過整圈，暈更久", "seq": [
		{"anim": "sweep", "dur": 0.85, "a0": 0.3, "a1": 0.46, "dmg": 44, "blunt": true, "stun": 1.3, "reach": 3.2, "arc": 2.0, "lunge": 2.0, "knock": 6.0, "x3": {"stun": 2.6, "arc": 3.2}}]},
	"p-vault": {"cd": 7.0, "st": 18, "tag": "air thrust", "t3": "跳得更遠，落地震暈四周", "seq": [
		{"pose": "vault", "dur": 0.5, "aim": "foe", "inv": [0.0, 0.35], "ev": [[0.0, "leap", {"v": 8.4, "d": 7.0, "T": 0.5, "x3": {"d": 10.0}}]]},
		{"anim": "plunge", "dur": 0.7, "a0": 0.12, "a1": 0.3, "dmg": 76, "reach": 2.5, "arc": 3.2, "heavy": true, "skull": 1.0, "x3": {"stun": 1.8, "reach": 3.4}}]},
	"p-up": {"cd": 6.0, "st": 14, "tag": "", "t3": "一次挑起一群", "seq": [
		{"anim": "up", "dur": 0.7, "a0": 0.22, "a1": 0.36, "dmg": 42, "reach": 3.4, "arc": 0.7, "lunge": 4.0, "lift": 6.8, "x3": {"arc": 1.8, "lift": 7.6}}]},
	# ---------- 突擊兵 ----------
	"p-dash": {"cd": 7.0, "st": 16, "tag": "dash thrust", "t3": "衝得更遠：十公尺", "seq": [
		{"pose": "lance", "armor": 2, "aim": "foe", "dur": 0.32, "through": true, "inv": [0.0, 0.3], "ev": [[0.0, "sfx", ["iai_go", 1.1, -6.0]], [0.0, "dash", {"d": 7.0, "T": 0.24, "el": "steel", "x3": {"d": 10.0}, "cut": {"dmg": 66, "heavy": true, "skull": 0.9}}]]},
		{"pose": "lance", "armor": 2, "only": "-x", "dur": 0.14, "cancel": 0.04},
		{"anim": "stab", "armor": 2, "only": "x", "dur": 0.6, "a0": 0.1, "a1": 0.22, "dmg": 34, "reach": 3.6, "arc": 0.6, "lunge": 3.0, "heavy": true, "glow": "gold", "ev": [[0.12, "beam", {"d": 7.0, "w": 0.8, "dmg": 44, "skull": 1.0, "el": "gold", "flash": 0.15}]]}]},
	"p-jump": {"cd": 9.0, "st": 18, "tag": "air thrust", "t3": "跳得更高更遠", "seq": [
		{"pose": "vault", "aim": "foe", "dur": 0.78, "inv": [0.1, 0.8], "ev": [[0.0, "sfx", ["jump", 0.7]], [0.0, "leap", {"v": 12.5, "d": 9.0, "T": 0.8, "x3": {"v": 14.5, "d": 13.0, "T": 0.9}}]], "x3": {"dur": 0.92}},
		{"anim": "plunge", "dur": 0.72, "a0": 0.08, "a1": 0.3, "dmg": 98, "reach": 2.4, "arc": 3.2, "heavy": true, "skull": 1.0, "ev": [], "onland": [["shock", {"r": 2.4}], ["burst", {"r": 4.0, "dmg": 44, "lift": 6.0, "heavy": true, "el": "gold"}, "x"]]}]},
	"p-drive": {"tag": "dash thrust", "t3": "衝得更遠：十五公尺", "seq": [
		{"pose": "brace", "aim": "foe", "dur": 0.55, "gloom": 0.5, "inv": [0.0, 0.6], "ev": [[0.0, "sfx", ["iai_charge", 1.2, -6.0]], [0.45, "gleam"]]},
		{"pose": "lance", "dur": 0.42, "through": true, "gloom": 0.4, "inv": [0.0, 0.6], "ev": [[0.0, "sfx", ["iai_go", 0.8]], [0.0, "mark"], [0.0, "dash", {"d": 11.0, "T": 0.32, "x3": {"d": 15.0}, "cut": {"dmg": 260, "heavy": true, "skull": 1.2, "stun": 2.4, "knock": 6.0}}], [0.34, "trace"], [0.36, "shake", {"k": 0.8}]]},
		{"pose": "lance", "dur": 0.3}]},
	"p-turn": {"cd": 8.0, "st": 18, "tag": "spin", "t3": "多掃一圈", "seq": [
		{"anim": "l3", "dur": 0.46, "a0": 0.14, "a1": 0.36, "dmg": 36, "blunt": true, "reach": 3.8, "arc": 3.2, "lunge": 0.0, "knock": 3.0, "rep": [2, 3], "ev": [[0.18, "slash", {"r": 3.4}], [0.26, "slash", {"r": 3.4, "a": 2.6}]]},
		{"anim": "sweep", "dur": 0.6, "a0": 0.12, "a1": 0.26, "dmg": 34, "reach": 3.8, "arc": 2.2, "lunge": 1.0, "knock": 9.0, "heavy": true}]},
	"p-trip": {"cd": 7.0, "st": 12, "tag": "", "t3": "倒地時間加倍", "seq": [
		{"anim": "sweep", "low": true, "dur": 0.74, "a0": 0.24, "a1": 0.4, "dmg": 48, "blunt": true, "stun": 1.6, "reach": 3.4, "arc": 1.7, "lunge": 2.0, "x3": {"stun": 3.2}, "ev": [[0.28, "dust", {"n": 8, "f": 1.8}]]}]},
	"p-three": {"cd": 11.0, "st": 24, "tag": "dash thrust", "t3": "五連突", "seq": [
		{"pose": "lance", "armor": 2, "aim": "next", "dur": 0.24, "through": true, "inv": [0.0, 0.3], "rep": [3, 5], "ev": [[0.0, "sfx", ["iai_go", 1.3, -8.0]], [0.0, "dash", {"d": 8.0, "T": 0.16, "to": "behind", "el": "steel", "cut": {"dmg": 46, "heavy": true, "skull": 0.9}}]]},
		{"pose": "lance", "armor": 2, "dur": 0.16, "cancel": 0.04}]},
	"p-heaven": {"tag": "air thrust", "t3": "餘波再震一次", "seq": [
		{"pose": "vault", "aim": "foe", "dur": 1.15, "gloom": 0.55, "inv": [0.0, 1.3], "ev": [[0.0, "sfx", ["jump", 0.5]], [0.0, "sfx", ["iai_charge", 1.1]], [0.0, "leap", {"v": 17.0, "d": 10.0, "T": 1.1}], [0.0, "burst", {"r": 3.0, "dmg": 30, "knock": 5.0}], [0.85, "gleam"]]},
		{"anim": "plunge", "dur": 1.4, "a0": 0.05, "a1": 0.4, "dmg": 190, "reach": 3.0, "arc": 3.2, "heavy": true, "skull": 1.3, "gloom": 0.5, "glow": "gold", "trail": true, "inv": [0.0, 1.2], "onland": [
			["burst", {"r": 6.0, "dmg": 230, "stun": 2.8, "lift": 6.0, "heavy": true, "el": "gold"}], ["rend", {"n": 6, "fan": 1.047, "d": 6.0, "w": 0.8, "dmg": 40, "el": "gold"}, 3], ["sfx", ["iai_break", 0.8]], ["sfx", ["crash", 0.6, 4.0]], ["shake", {"k": 1.4}]]}]},
	# ---------- 槍兵 ----------
	"p-brace": {"cd": 8.0, "st": 8, "tag": "thrust", "t3": "可以架得更久：三秒半", "seq": [
		{"pose": "brace", "dur": 2.2, "cancel": 0.35, "guard": "spear", "release": true, "end": true, "tip": {"dmg": 96, "heavy": true, "stun": 2.2, "skull": 1.0, "xx": {"dmg": 120, "crack": 6.0, "lift": 5.0}}, "x3": {"dur": 3.5}}]},
	"p-long": {"cd": 5.0, "st": 14, "tag": "thrust", "t3": "刺得穿頭骨，並擊退", "seq": [
		{"anim": "stab", "dur": 0.78, "a0": 0.26, "a1": 0.4, "dmg": 66, "reach": 5.0, "arc": 0.26, "lunge": 4.0, "heavy": true, "skull": 0.85, "x3": {"skull": 1.1, "knock": 7.0}, "ev": [[0.3, "beam", {"d": 12.0, "w": 0.6, "dmg": 46, "skull": 1.0, "el": "steel", "flash": 0.15}, "x"]]}]},
	"p-recoil": {"tag": "thrust", "t3": "可以吸收更久", "seq": [
		{"pose": "brace", "dur": 1.7, "guard": "soak", "round": true, "release": true, "gloom": 0.35, "x3": {"dur": 2.8}},
		{"anim": "stab", "dur": 0.9, "a0": 0.12, "a1": 0.34, "dmg": 180, "soak": 3.0, "reach": 4.2, "arc": 0.7, "lunge": 18.0, "skull": 1.2, "heavy": true, "stun": 2.6, "inv": [0.0, 0.6], "trail": true, "glow": "gold", "ev": [[0.06, "sfx", ["iai_go", 0.9]], [0.14, "shake", {"k": 0.8}]]}]},
	"p-wheel": {"cd": 10.0, "st": 12, "tag": "spin", "t3": "轉得更久：三秒", "seq": [
		{"pose": "twirl", "dur": 1.8, "cancel": 0.4, "guard": "wall", "release": true, "walk": 2.0, "end": true, "x3": {"dur": 3.0}, "tick": [0.24, "hit", {"r": 2.6, "arc": 1.3, "dmg": 20, "blunt": true, "knock": 3.0}], "tick2": [0.22, "sfx", ["swing", 1.1, -6.0]]}]},
	"p-nail": {"cd": 9.0, "st": 12, "tag": "thrust", "t3": "定身延長到五秒", "seq": [
		{"anim": "stab", "low": true, "dur": 0.7, "a0": 0.22, "a1": 0.35, "dmg": 66, "root": 3.0, "slow": 5.0, "skull": 1.0, "reach": 3.5, "arc": 0.45, "lunge": 5.0, "heavy": true, "x3": {"root": 5.0, "slow": 8.0}}]},
	"p-hedge": {"cd": 14.0, "st": 18, "tag": "thrust", "t3": "更寬，撐得更久", "seq": [
		{"pose": "stake", "go": 0.22, "dur": 0.66, "cancel": 0.48, "ev": [[0.26, "sfx", ["thud", 0.9]], [0.26, "wall", {"what": "spear", "f": 2.4, "n": 4, "T": 5.0, "dmg": 58, "knock": 5.0, "bleed": 4.0, "heavy": true, "x3": {"n": 6, "T": 8.0}}]]}]},
	"p-myriad": {"tag": "thrust", "t3": "落得更密", "seq": [
		{"pose": "roar", "aim": "foe", "dur": 0.7, "gloom": 0.55, "inv": [0.0, 0.8], "ev": [[0.0, "sfx", ["iai_charge", 1.0]], [0.24, "sfx", ["roar", 1.6, -4.0]], [0.24, "shock", {"r": 4.0}]]},
		{"pose": "stake", "go": 0.2, "aim": "foe", "dur": 2.6, "cancel": 2.0, "gloom": 0.55, "inv": [0.0, 2.2], "ev": [[0.24, "sfx", ["crash", 0.8]], [0.24, "shake", {"k": 0.7}],
			[0.26, "rain", {"at": "foe", "r": 6.5, "n": 34, "T": 1.9, "aim": 0.55, "more": 1, "what": "blade", "size": 1.4, "hit_r": 1.2, "dmg": 38, "skull": 1.0, "bleed": 4.0, "el": "gold", "x3": {"n": 46}}],
			[2.2, "fall", {"at": "foe", "what": "blade", "size": 4.0, "hit_r": 3.4, "warn": 3.4, "down": 0.24, "dmg": 170, "stun": 2.6, "heavy": true, "skull": 1.2, "el": "gold"}]]}]},
	# ---------- 術戰士・土 ----------
	"p-spike": {"cd": 6.0, "mp": 14, "tag": "earth", "t3": "竄得更遠", "seq": [
		{"pose": "stake", "go": 0.2, "aim": "foe", "dur": 0.62, "cancel": 0.42, "ev": [[0.22, "sfx", ["thud", 0.9]],
			[0.22, "spike", {"shape": "line", "n": 6, "d": 7.0, "gap": 0.05, "dmg": 34, "lift": 4.0, "heavy": true, "most": 2, "el": "earth", "x3": {"n": 9, "d": 11.0}, "xx": {"shape": "fan", "lines": 3, "w": 0.42, "n": 5}}]]}]},
	"p-rock": {"cd": 18.0, "mp": 22, "tag": "earth", "t3": "延長到十二秒", "seq": [
		{"pose": "stake", "go": 0.18, "dur": 0.6, "cancel": 0.42, "ev": [[0.2, "buff", {"k": "rock", "T": 8.0, "x3": {"T": 12.0}}], [0.2, "shock", {"r": 2.0, "el": "earth"}], [0.2, "dust", {"n": 12}], [0.2, "sfx", ["crash", 1.2, -4.0]],
			[0.22, "burst", {"r": 3.2, "dmg": 48, "blunt": true, "stun": 1.4, "knock": 5.0, "heavy": true, "el": "earth"}, "x"], [0.22, "orbit", {"n": 4, "r": 1.6, "T": 8.0, "tick": 0.5, "dmg": 14, "blunt": true, "what": "orb", "el": "earth"}, "x"]]}]},
	"p-rend": {"mp": 20, "tag": "earth", "t3": "裂開五道", "seq": [
		{"pose": "wind", "of": "plunge", "k": 0.8, "aim": "foe", "dur": 0.6, "gloom": 0.45, "inv": [0.0, 0.7], "ev": [[0.0, "sfx", ["iai_charge", 0.8]], [0.0, "circle", {"r": 2.4, "T": 0.9, "el": "earth"}], [0.48, "gleam"]]},
		{"pose": "stake", "go": 0.08, "dur": 1.2, "cancel": 0.9, "gloom": 0.45, "inv": [0.0, 1.0], "ev": [[0.12, "sfx", ["crash", 0.6, 4.0]], [0.12, "shake", {"k": 1.2}], [0.12, "burst", {"r": 3.6, "dmg": 90, "lift": 6.0, "heavy": true, "el": "earth"}],
			[0.14, "rend", {"n": 3, "fan": 0.44, "d": 10.0, "w": 1.3, "T": 1.4, "v": 28.0, "tall": 2.4, "dmg": 150, "lift": 7.0, "stun": 2.0, "heavy": true, "most": 2, "el": "earth", "x3": {"n": 5, "fan": 0.4}}]]}]},
	"p-stone": {"cd": 6.0, "mp": 14, "tag": "earth", "t3": "碎石飛散，砸到一大片", "seq": [
		{"anim": "up", "aim": "foe", "dur": 0.62, "a0": 0.16, "a1": 0.3, "dmg": 20, "reach": 3.0, "arc": 0.8, "lunge": 1.0, "ev": [[0.2, "dust", {"n": 6, "f": 1.2}],
			[0.24, "fire", {"proj": "rock", "dmg": 40, "speed": 24.0, "size": 1.2, "blunt": true, "heavy": true, "wide": 0.3, "el": "earth", "boom": {"r": 2.2, "dmg": 34, "blunt": true, "stun": 1.2, "el": "earth"}, "x3": {"boom": {"r": 3.8, "dmg": 44, "blunt": true, "stun": 1.8, "el": "earth"}}}]]}]},
	"p-bog": {"cd": 12.0, "mp": 18, "tag": "earth water", "t3": "範圍更大，撐得更久", "seq": [
		{"pose": "stake", "go": 0.2, "aim": "foe", "dur": 0.62, "cancel": 0.44, "ev": [[0.22, "sfx", ["thud", 0.6]], [0.22, "field", {"at": "foe", "f": 5.0, "r": 3.0, "T": 6.0, "tick": 0.5, "dmg": 7, "slow": 1.2, "el": "earth", "x3": {"r": 4.2, "T": 9.0}}]]}]},
	"p-column": {"cd": 11.0, "mp": 26, "tag": "earth", "t3": "夾住之後再炸開", "seq": [
		{"pose": "stake", "go": 0.24, "aim": "foe", "dur": 0.75, "cancel": 0.55, "ev": [[0.28, "sfx", ["crash", 0.9]],
			[0.28, "spike", {"shape": "foe", "n": 6, "r": 1.7, "gap": 0.04, "size": 1.7, "T": 1.5, "hit_r": 1.0, "dmg": 48, "stun": 2.0, "root": 2.0, "heavy": true, "most": 2, "el": "earth"}],
			[0.7, "pillar", {"at": "foe", "n": 1, "r": 2.4, "T": 0.5, "tick": 0.6, "warn": 0.3, "delay": 0.5, "dmg": 60, "heavy": true, "tall": 3.0, "el": "earth"}, 3]]}]},
	"p-ruin": {"mp": 35, "tag": "earth", "t3": "石頭更多，範圍更大", "seq": [
		{"pose": "invoke", "aim": "foe", "dur": 0.9, "gloom": 0.55, "inv": [0.0, 1.0], "ev": [[0.0, "sfx", ["iai_charge", 0.7]], [0.0, "circle", {"r": 3.4, "T": 1.2, "el": "earth"}], [0.7, "gleam"]]},
		{"pose": "stake", "go": 0.14, "aim": "foe", "dur": 2.9, "cancel": 2.4, "gloom": 0.55, "inv": [0.0, 2.6], "ev": [[0.18, "sfx", ["crash", 0.6, 3.0]], [0.18, "shake", {"k": 0.9}],
			[0.2, "rain", {"at": "foe", "r": 6.5, "n": 15, "T": 1.9, "aim": 0.6, "what": "rock", "size": 1.7, "hit_r": 1.7, "dmg": 38, "blunt": true, "stun": 1.2, "heavy": true, "el": "earth", "x3": {"n": 22, "r": 8.5}}],
			[2.2, "fall", {"at": "foe", "what": "rock", "size": 4.0, "hit_r": 5.0, "warn": 5.0, "down": 0.5, "dmg": 190, "blunt": true, "stun": 3.0, "heavy": true, "el": "earth"}]]}]},
}
