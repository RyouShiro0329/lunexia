extends RefCounted
## 法杖：炎術士（火）、陣術士（水與土）、戰法師（杖法配短咒）
## 詠唱長短：小型半秒、中型一秒、大型一秒半（不能走）、儀式級三秒（不能動，但不會被打斷）。

const INFO := {"name": "法杖", "icon": "w-staff", "say": "先唸咒再出手，唸到一半被打中就會中斷。副手拿劍可以自保，拿盾就站得穩。"}
const COMMON := [
	["w-focus", "專注", "p", "魔力彈與普攻傷害 +{0}%。", [["dmg", "light", 2], ["dmg", "heavy", 2]]],
	["w-fire", "火球", "a", "短咒。丟出一顆火球，打中就炸開。"],
	["w-water", "水刃", "a", "短咒。水壓成薄刃，貫穿一直線。"],
	["w-mana", "瑪納容量", "p", "魔力恢復快 {0}%，法術少耗 {1}% 魔力。", [["mp", "", 4], ["mpc", "", 1]]],
	["w-cast", "熟練詠唱", "p", "詠唱快 {0}%。", [["cast", "", 3]]],
	["w-wind", "風推", "a", "只有一句的咒。一陣風把靠近的敵人推開。"],
	["w-wall", "土壁", "a", "短咒。在面前升起一道土牆，衝鋒撞上去的敵人會暈。"],
]
const JOBS := [
	{"names": ["炎術士", "焰法師", "熾炎導師", "焚原大法師"], "say": "火系專精。範圍大、傷害高，唸咒的時候要有人擋著。", "nodes": [
		["w-hot", "灼熱", "p", "火法術傷害 +{0}%，命中有 {1}% 機率燃燒。", [["dmg", "fire", 2], ["burn", "fire", 3]]],
		["w-pillar", "火柱", "a", "敵人腳下噴出一道火柱，燒上半空。"],
		["w-fwall", "火牆", "a", "在前方拉出一道火牆，穿過去的敵人都會燒起來。"],
		["w-meteor", "隕火", "c", "唸完長咒，一顆火隕石從天上砸下來。"],
		["w-wave", "熱浪", "a", "以自己為中心推出一圈熱浪，把圍上來的敵人燒退。"],
		["w-rain", "火雨", "a", "火球一顆一顆落在前方一大片。"],
		["w-spread", "延燒", "p", "對燃燒中的敵人傷害 +{0}%。", [["vs", "burn", 3]]],
		["w-snake", "火蛇", "a", "一條火蛇貼著地追敵人，經過的地方都在燒。"],
		["w-firex", "火球・連彈", "x", "一次三顆，會自己找目標。", "w-fire"],
		["w-over", "過熱", "p", "火法術會心率 +{0}%，冷卻縮短 {1}%。", [["crit", "fire", 1.2], ["cd", "fire", 1.5]]],
		["w-pillarx", "火柱・三連", "x", "三道火柱接連噴出來。", "w-pillar"],
		["w-heart", "焚心", "p", "核心技能傷害 +{0}%，集得快 {1}%。", [["dmg", "core", 2], ["core", "", 2]]],
		["w-judge", "焰之審判", "c", "儀式級的長咒。敵人四周的地面裂開，火從裂縫裡一圈一圈衝上來。"]]},
	{"names": ["陣術士", "潮岩法師", "築界師", "山海大法師"], "say": "水與土。泥沼、水幕、土牆，把整個戰場變成自己的形狀。", "nodes": [
		["w-tide", "潮汐", "p", "水與土的法術傷害 +{0}%，魔力恢復快 {2}%。", [["dmg", "water", 2], ["dmg", "earth", 2], ["mp", "", 3]]],
		["w-bog", "泥沼", "a", "水加上土，把一大片地面變成泥沼，敵人走不快。"],
		["w-lance", "水矛", "a", "三支水矛從身邊射出去。"],
		["w-flood", "洪流", "c", "大水從身後湧上來，把整排敵人沖走。"],
		["w-spikes", "石筍陣", "a", "敵人腳下冒出一圈石筍。"],
		["w-veil", "水幕", "a", "水繞著身體轉十秒：受傷少 35%，靠近的敵人被沖開。"],
		["w-control", "制御", "p", "對緩慢或定身的敵人傷害 +{0}%，暈眩時間 +{2}%。", [["vs", "slow", 2], ["vs", "root", 2], ["stun", "", 3]]],
		["w-press", "重壓", "a", "讓一塊地面變重，裡面的敵人被往中間拖，幾乎動不了。"],
		["w-wallx", "土壁・崩", "x", "土牆更寬，時間到會往四周炸開。", "w-wall"],
		["w-build", "築界", "p", "增益時間 +{0}%，法術少耗 {1}% 魔力。", [["buff_t", "", 4], ["mpc", "", 2]]],
		["w-bogx", "泥沼・陷", "x", "泥沼把敵人往中間拖，而且傷害加倍。", "w-bog"],
		["w-mount", "山海", "p", "水與土的會心率 +{0}%，核心技能傷害 +{2}%。", [["crit", "water", 1.2], ["crit", "earth", 1.2], ["dmg", "core", 2]]],
		["w-quake", "地崩", "c", "儀式級的長咒。大地裂開，巨石翻起，最後整片塌下去。"]]},
	{"names": ["戰法師", "咒杖士", "破陣法師", "武賢者"], "say": "不躲在後面的法師。杖當棍子打，咒邊打邊唸。", "nodes": [
		["w-brawl", "武杖", "p", "輕擊改成拿杖打人；貼身時傷害 +{1}%。", [["brawl", "", 1], ["near", "", 2]]],
		["w-combo", "連杖", "a", "杖頭、杖尾連打四下，最後一下爆出魔力。"],
		["w-blink", "風步", "a", "只有一句的咒。順著風滑到敵人身邊，推開四周。"],
		["w-burst", "咒印爆發", "c", "替四周的敵人刻上咒印，一杖頓地，全部引爆。"],
		["w-spin", "旋杖", "a", "杖在身前轉成一面盾，撥開攻擊，也打退敵人。"],
		["w-sigil", "咒印", "a", "在敵人身上刻下咒印，受到的傷害增加。再頓一次杖就引爆。"],
		["w-weave", "編織", "p", "打中一下疊一層，每層傷害 +{0}%；魔力恢復快 {1}%。", [["rage", "", 0.15], ["mp", "", 3]]],
		["w-double", "雙咒", "a", "一口氣唸兩句：先放火，再放風，風把火吹得更遠。"],
		["w-combox", "連杖・流", "x", "多打兩下，每一下都帶出一顆魔力彈。", "w-combo"],
		["w-ward", "護咒", "p", "受到的傷害減少 {0}%，看破後三秒內傷害 +{1}%。", [["cut", "", 1], ["dodge", "", 2.5]]],
		["w-sigilx", "咒印・連鎖", "x", "引爆的範圍變大，旁邊的敵人一起炸。", "w-sigil"],
		["w-sage", "賢者", "p", "會心率 +{0}%，所有招式的冷卻縮短 {1}%。", [["crit", "", 1], ["cd", "", 1.5]]],
		["w-four", "四象歸一", "c", "火、水、風、土輪流從杖上打出去，最後四種一起炸開。"]]},
]
const ARTS := {
	# ---------- 通用 ----------
	"w-fire": {"cd": 3.0, "mp": 12, "tag": "chant fire", "t3": "爆炸範圍更大", "seq": [
		{"pose": "chant", "chant": "火之精靈啊／借汝之火／火球！", "el": "fire", "aim": "foe", "dur": 0.5, "walk": 1.8},
		{"pose": "point", "aim": "foe", "dur": 0.4, "cancel": 0.26, "ev": [[0.08, "fire", {"proj": "fireball", "dmg": 34, "speed": 25.0, "size": 1.3, "home": 1.5, "burn": 3.0, "heavy": true, "el": "fire", "boom": {"r": 2.2, "dmg": 30, "burn": 3.0, "el": "fire"},
			"x3": {"boom": {"r": 3.6, "dmg": 40, "burn": 4.0, "heavy": true, "el": "fire"}}, "xx": {"n": 3, "fan": 0.3, "home": 6.0, "dmg": 13, "boom": {"r": 2.8, "dmg": 12, "burn": 4.0, "heavy": true, "el": "fire"}}}]]}]},
	"w-water": {"cd": 4.0, "mp": 12, "tag": "chant water", "t3": "水刃更寬，並讓敵人流血", "seq": [
		{"pose": "chant", "chant": "水之精靈啊／凝為薄刃／水刃！", "el": "water", "aim": "foe", "dur": 0.5, "walk": 1.8},
		{"anim": "l2", "aim": "foe", "dur": 0.46, "a0": 0.1, "a1": 0.2, "dmg": 8, "blunt": true, "reach": 1.8, "arc": 1.2, "lunge": 0.5, "glow": "water", "ev": [
			[0.12, "wave", {"dmg": 58, "size": 1.4, "v": 22.0, "life": 0.6, "roll": 0.05, "skull": 0.9, "el": "water", "x3": {"size": 2.1, "bleed": 5.0}}]]}]},
	"w-wind": {"cd": 6.0, "mp": 10, "tag": "chant wind", "t3": "推得更遠，並把敵人吹上半空", "seq": [
		{"pose": "chant", "chant": "風啊！", "el": "wind", "dur": 0.22, "walk": 2.4},
		{"pose": "point", "dur": 0.42, "cancel": 0.26, "ev": [[0.06, "hit", {"r": 4.0, "dmg": 26, "knock": 13.0, "stun": 0.8, "heavy": true, "x3": {"r": 5.0, "lift": 6.0}}], [0.06, "wave", {"n": 5, "fan": 1.257, "dmg": 0, "size": 1.6, "v": 13.0, "life": 0.3, "el": "wind"}], [0.06, "shock", {"r": 4.0, "el": "wind"}], [0.06, "sfx", ["swing", 0.5]]]}]},
	"w-wall": {"cd": 12.0, "mp": 18, "tag": "chant earth", "t3": "撐得更久：九秒", "seq": [
		{"pose": "chant", "chant": "土之精靈啊／立於吾前／土壁！", "el": "earth", "dur": 0.5, "walk": 1.8},
		{"pose": "stake", "go": 0.14, "dur": 0.5, "cancel": 0.32, "ev": [[0.18, "wall", {"f": 2.0, "n": 3, "T": 6.0, "dmg": 26, "blunt": true, "knock": 5.0, "x3": {"T": 9.0}, "xx": {"n": 5, "boom": {"r": 3.6, "dmg": 64, "blunt": true, "stun": 1.6, "heavy": true, "el": "earth"}}}]]}]},
	# ---------- 炎術士 ----------
	"w-pillar": {"cd": 7.0, "mp": 22, "tag": "chant fire", "t3": "火柱更粗，敵人暈眩", "seq": [
		{"pose": "chant", "chant": "火之精靈啊／自地脈升起／燒穿敵影／火柱！", "el": "fire", "aim": "foe", "dur": 0.9, "walk": 1.2, "r": 1.4},
		{"pose": "stake", "go": 0.12, "aim": "foe", "dur": 0.55, "cancel": 0.36, "ev": [[0.16, "pillar", {"at": "foe", "n": 1, "r": 1.6, "T": 1.0, "tick": 0.3, "warn": 0.14, "dmg": 34, "lift": 5.6, "burn": 4.0, "heavy": true, "tall": 5.0, "el": "fire", "x3": {"r": 2.4, "stun": 1.6}}],
			[0.42, "pillar", {"at": "foe", "n": 1, "r": 1.6, "T": 1.0, "tick": 0.3, "warn": 0.14, "dmg": 13, "lift": 5.6, "burn": 4.0, "heavy": true, "tall": 5.0, "el": "fire", "x3": {"r": 2.4, "stun": 1.6}}, "x"], [0.5, "pillar", {"at": "foe", "n": 1, "r": 1.6, "T": 1.0, "delay": 0.2, "tick": 0.3, "warn": 0.14, "dmg": 13, "lift": 5.6, "burn": 4.0, "heavy": true, "tall": 5.0, "el": "fire", "x3": {"r": 2.4, "stun": 1.6}}, "x"]]}]},
	"w-fwall": {"cd": 12.0, "mp": 24, "tag": "chant fire", "t3": "更寬，燒得更久", "seq": [
		{"pose": "chant", "chant": "火之精靈啊／列於陣前／火牆！", "el": "fire", "dur": 0.7, "walk": 1.4, "r": 1.3},
		{"pose": "stake", "go": 0.12, "dur": 0.5, "cancel": 0.32, "ev": [[0.16, "pillar", {"at": "row", "f": 3.0, "n": 5, "step": 1.3, "gap": 0.06, "r": 0.9, "T": 5.0, "tick": 0.4, "warn": 0.1, "dmg": 13, "burn": 2.0, "tall": 2.0, "el": "fire", "x3": {"n": 7, "T": 8.0}}]]}]},
	"w-meteor": {"mp": 25, "tag": "chant fire", "t3": "落地後燒成一片火海", "seq": [
		{"pose": "invoke", "chant": "火之精靈啊／匯聚於天穹／借汝之重／墜於此地／隕火！", "el": "fire", "aim": "foe", "dur": 1.4, "gloom": 0.5, "r": 2.2, "inv": [0.0, 0.3], "ev": [[0.0, "sfx", ["iai_charge", 0.8]]]},
		{"pose": "stake", "go": 0.1, "aim": "foe", "dur": 1.2, "cancel": 0.8, "gloom": 0.5, "inv": [0.0, 0.9], "ev": [[0.12, "fall", {"at": "foe", "f": 6.0, "what": "meteor", "size": 2.6, "down": 0.85, "warn": 4.2, "hit_r": 4.2, "dmg": 265, "stun": 2.6, "burn": 5.0, "lift": 5.0, "heavy": true, "el": "fire", "x3": {"field": {"r": 4.0, "T": 5.0, "tick": 0.5, "dmg": 12, "burn": 1.0, "el": "fire"}}}]]}]},
	"w-wave": {"cd": 9.0, "mp": 20, "tag": "chant fire", "t3": "推得更遠", "seq": [
		{"pose": "chant", "chant": "熱啊／向外！", "el": "fire", "dur": 0.4, "walk": 1.8},
		{"pose": "stake", "go": 0.1, "dur": 0.55, "cancel": 0.36, "ev": [[0.13, "burst", {"r": 4.4, "dmg": 62, "knock": 9.0, "burn": 4.0, "heavy": true, "el": "fire", "x3": {"r": 6.0}}], [0.13, "pillar", {"at": "ring", "n": 8, "ring": 2.6, "r": 0.8, "T": 0.45, "tick": 1.0, "warn": 0.0, "dmg": 10, "burn": 2.0, "tall": 1.8, "el": "fire"}]]}]},
	"w-rain": {"cd": 12.0, "mp": 34, "tag": "chant fire", "t3": "多落八顆", "seq": [
		{"pose": "chant", "chant": "火之精靈啊／散作千點／自天而降／燃盡此地／火雨！", "el": "fire", "aim": "foe", "dur": 1.1, "walk": 1.0, "r": 1.6},
		{"pose": "point", "aim": "foe", "dur": 0.5, "cancel": 0.32, "ev": [[0.08, "rain", {"at": "foe", "f": 6.0, "r": 4.2, "n": 12, "T": 2.2, "aim": 0.7, "what": "fire", "size": 1.1, "hit_r": 1.5, "dmg": 30, "burn": 3.0, "heavy": true, "el": "fire", "x3": {"n": 20}}]]}]},
	"w-snake": {"cd": 11.0, "mp": 28, "tag": "chant fire", "t3": "游得更久更快", "seq": [
		{"pose": "chant", "chant": "火之精靈啊／化為長蛇／噬敵之影！", "el": "fire", "aim": "foe", "dur": 0.8, "walk": 1.4, "r": 1.3},
		{"pose": "point", "aim": "foe", "dur": 0.45, "cancel": 0.28, "ev": [[0.08, "gale", {"snake": true, "hunt": true, "dmg": 17, "gap": 0.25, "T": 5.0, "r": 1.2, "v": 6.0, "pull": 0.0, "burn": 3.0, "el": "fire", "drop": {"gap": 0.28, "r": 0.9, "T": 2.2, "tick": 0.5, "dmg": 6, "burn": 1.0, "el": "fire"}, "x3": {"T": 7.5, "v": 7.5, "dmg": 20}}], [0.08, "sfx", ["gun", 1.4, -6.0]]]}]},
	"w-judge": {"mp": 45, "tag": "chant fire", "t3": "多一圈，最後再落一顆隕火", "seq": [
		{"pose": "invoke", "chant": "火之精靈啊／聽吾之名／以吾之血為約／以此地為爐／善惡在此分明／燃盡罪業／焰之審判！", "el": "fire", "aim": "foe", "dur": 2.8, "armor": true, "gloom": 0.72, "r": 3.4, "ev": [[0.0, "sfx", ["iai_charge", 0.6]], [1.4, "sfx", ["iai_charge", 0.8]], [2.4, "gleam"]]},
		{"pose": "stake", "go": 0.12, "aim": "foe", "dur": 2.2, "cancel": 1.6, "gloom": 0.7, "inv": [0.0, 1.6], "ev": [[0.16, "sfx", ["crash", 0.5, 5.0]], [0.16, "shake", {"k": 1.3}], [0.16, "field", {"at": "foe", "f": 6.0, "r": 7.0, "T": 5.0, "tick": 0.4, "dmg": 8, "burn": 2.0, "el": "fire"}],
			[0.2, "pillar", {"at": "foe", "f": 6.0, "n": 1, "r": 2.6, "T": 1.4, "tick": 0.5, "warn": 0.2, "dmg": 80, "lift": 6.0, "stun": 2.0, "burn": 6.0, "heavy": true, "tall": 7.0, "el": "fire"}],
			[0.2, "pillar", {"at": "ring", "c": "foe", "f": 6.0, "n": 6, "rings": 2, "more": 5, "ring": 3.2, "step": 2.6, "gap": 0.3, "r": 1.4, "T": 1.1, "tick": 0.6, "warn": 0.25, "delay": 0.3, "dmg": 66, "lift": 5.0, "burn": 5.0, "heavy": true, "tall": 5.5, "el": "fire", "x3": {"rings": 3}}],
			[1.5, "fall", {"at": "foe", "f": 6.0, "what": "meteor", "size": 3.0, "down": 0.7, "warn": 4.5, "hit_r": 4.5, "dmg": 170, "stun": 2.4, "heavy": true, "el": "fire"}, 3]]}]},
	# ---------- 陣術士 ----------
	"w-bog": {"cd": 11.0, "mp": 20, "tag": "chant water earth", "t3": "範圍更大，撐得更久", "seq": [
		{"pose": "chant", "chant": "水與土啊／交融於此／泥沼！", "el": "earth", "aim": "foe", "dur": 0.6, "walk": 1.6, "r": 1.3},
		{"pose": "stake", "go": 0.12, "aim": "foe", "dur": 0.5, "cancel": 0.32, "ev": [[0.16, "field", {"at": "foe", "f": 6.0, "r": 3.8, "T": 7.0, "tick": 0.5, "dmg": 8, "slow": 1.4, "el": "earth", "x3": {"r": 5.0, "T": 10.0}, "xx": {"pull": 1.8, "dmg": 16}}]]}]},
	"w-lance": {"cd": 5.0, "mp": 16, "tag": "chant water", "t3": "五支", "seq": [
		{"pose": "chant", "chant": "水之精靈啊／銳如長矛／貫穿！", "el": "water", "aim": "foe", "dur": 0.6, "walk": 1.6},
		{"pose": "point", "aim": "foe", "dur": 0.55, "cancel": 0.4, "ev": [[0.06, "fire", {"proj": "water", "dmg": 32, "speed": 34.0, "size": 1.2, "pierce": 1, "home": 1.5, "skull": 0.9, "el": "water"}], [0.16, "fire", {"proj": "water", "dmg": 32, "speed": 34.0, "size": 1.2, "pierce": 1, "home": 1.5, "skull": 0.9, "fan": 0.2, "n": 1, "jit": 0.05, "el": "water"}],
			[0.26, "fire", {"proj": "water", "dmg": 32, "speed": 34.0, "size": 1.2, "pierce": 1, "home": 1.5, "skull": 0.9, "jit": 0.05, "el": "water"}], [0.34, "fire", {"proj": "water", "dmg": 32, "speed": 34.0, "size": 1.2, "pierce": 1, "home": 1.5, "skull": 0.9, "jit": 0.05, "el": "water"}, 3], [0.42, "fire", {"proj": "water", "dmg": 32, "speed": 34.0, "size": 1.2, "pierce": 1, "home": 1.5, "skull": 0.9, "jit": 0.05, "el": "water"}, 3]]}]},
	"w-flood": {"mp": 25, "tag": "chant water", "t3": "多一波大水", "seq": [
		{"pose": "invoke", "chant": "水之精靈啊／自深淵湧起／匯為大河／淹沒前路／洪流！", "el": "water", "aim": "foe", "dur": 1.4, "gloom": 0.45, "r": 2.2, "inv": [0.0, 0.3], "ev": [[0.0, "sfx", ["iai_charge", 0.7]]]},
		{"pose": "point", "aim": "foe", "dur": 1.5, "cancel": 1.1, "gloom": 0.45, "inv": [0.0, 1.0], "ev": [[0.08, "sfx", ["splash", 0.6, 4.0]], [0.08, "shake", {"k": 0.8}],
			[0.08, "wave", {"tide": true, "dmg": 170, "size": 3.4, "tall": 2.8, "v": 11.0, "life": 1.3, "knock": 13.0, "stun": 1.6, "slow": 4.0, "blunt": true, "heavy": true, "el": "water"}], [0.4, "wave", {"tide": true, "dmg": 80, "size": 3.0, "tall": 2.0, "v": 12.0, "life": 1.2, "knock": 9.0, "blunt": true, "heavy": true, "el": "water"}],
			[0.75, "wave", {"tide": true, "dmg": 90, "size": 3.8, "tall": 3.2, "v": 12.0, "life": 1.2, "knock": 11.0, "stun": 1.6, "blunt": true, "heavy": true, "el": "water"}, 3]]}]},
	"w-spikes": {"cd": 8.0, "mp": 20, "tag": "chant earth", "t3": "石筍更多，敵人被頂上半空", "seq": [
		{"pose": "chant", "chant": "土之精靈啊／自下而上／石筍！", "el": "earth", "aim": "foe", "dur": 0.7, "walk": 1.4, "r": 1.3},
		{"pose": "stake", "go": 0.12, "aim": "foe", "dur": 0.55, "cancel": 0.36, "ev": [[0.16, "spike", {"shape": "foe", "n": 7, "r": 1.7, "gap": 0.04, "size": 1.2, "dmg": 46, "stun": 1.0, "heavy": true, "most": 2, "el": "earth", "x3": {"n": 11, "r": 2.3, "lift": 6.0}}]]}]},
	"w-veil": {"cd": 18.0, "mp": 24, "tag": "chant water", "t3": "水刃更多，衝得更開", "seq": [
		{"pose": "chant", "chant": "水之精靈啊／環繞吾身／水幕！", "el": "water", "dur": 0.6, "walk": 1.6, "r": 1.3},
		{"pose": "focus", "dur": 0.4, "cancel": 0.24, "ev": [[0.08, "buff", {"k": "veil", "T": 10.0}], [0.08, "orbit", {"n": 5, "r": 1.8, "T": 10.0, "tick": 0.45, "dmg": 11, "knock": 3.0, "el": "water", "x3": {"n": 8, "dmg": 15, "knock": 5.0}}], [0.08, "shock", {"r": 2.2, "el": "water"}], [0.08, "sfx", ["splash", 1.0, -2.0]]]}]},
	"w-press": {"cd": 13.0, "mp": 30, "tag": "chant earth", "t3": "時間到再往內塌一次", "seq": [
		{"pose": "chant", "chant": "土之精靈啊／借汝之重／壓於此地／不得動彈／重壓！", "el": "dark", "aim": "foe", "dur": 1.0, "walk": 1.0, "r": 1.5},
		{"pose": "stake", "go": 0.12, "aim": "foe", "dur": 0.55, "cancel": 0.36, "ev": [[0.16, "sfx", ["crash", 0.5, -1.0]], [0.16, "field", {"at": "foe", "f": 6.0, "r": 4.0, "T": 4.0, "tick": 0.4, "dmg": 16, "slow": 1.4, "pull": 4.4, "air": true, "blunt": true, "el": "dark", "x3": {"boom": {"r": 4.2, "dmg": 80, "blunt": true, "stun": 2.0, "heavy": true, "el": "dark"}}}]]}]},
	"w-quake": {"mp": 45, "tag": "chant earth", "t3": "塌陷的範圍更大", "seq": [
		{"pose": "invoke", "chant": "土之精靈啊／沉睡於地底者／聽吾之令／翻覆山川／撕裂大地／令萬物歸於塵／地崩！", "el": "earth", "aim": "foe", "dur": 2.8, "armor": true, "gloom": 0.65, "r": 3.4, "ev": [[0.0, "sfx", ["iai_charge", 0.5]], [1.2, "shake", {"k": 0.4}], [1.8, "shake", {"k": 0.5}], [2.4, "gleam"]]},
		{"pose": "stake", "go": 0.12, "aim": "foe", "dur": 2.6, "cancel": 2.0, "gloom": 0.62, "inv": [0.0, 2.0], "ev": [[0.16, "sfx", ["crash", 0.4, 6.0]], [0.16, "shake", {"k": 1.4}], [0.16, "rend", {"n": 5, "fan": 0.36, "d": 14.0, "w": 1.3, "T": 2.0, "v": 26.0, "tall": 2.4, "dmg": 120, "lift": 6.0, "heavy": true, "most": 2, "el": "earth"}],
			[0.4, "spike", {"shape": "foe", "n": 10, "r": 3.0, "gap": 0.05, "size": 1.6, "T": 1.4, "hit_r": 1.0, "dmg": 45, "stun": 1.6, "heavy": true, "most": 2, "el": "earth"}], [0.6, "rain", {"at": "foe", "f": 6.0, "r": 6.0, "n": 9, "T": 1.1, "aim": 0.6, "what": "rock", "size": 1.4, "hit_r": 1.8, "dmg": 32, "blunt": true, "heavy": true, "el": "earth"}],
			[1.8, "pillar", {"at": "foe", "f": 6.0, "n": 1, "r": 6.0, "T": 0.6, "tick": 0.7, "warn": 0.3, "dmg": 170, "blunt": true, "stun": 3.0, "heavy": true, "tall": 3.0, "el": "earth", "x3": {"r": 8.5}}], [1.8, "sfx", ["iai_break", 0.6]], [1.8, "shake", {"k": 1.5}]]}]},
	# ---------- 戰法師 ----------
	"w-combo": {"cd": 5.0, "st": 14, "tag": "smash", "t3": "最後一下的爆炸更大", "seq": [
		{"anim": "l1", "dur": 0.26, "a0": 0.08, "a1": 0.18, "dmg": 18, "blunt": true, "reach": 2.2, "arc": 1.2, "lunge": 5.0, "ev": [[0.1, "fire", {"proj": "orb", "dmg": 6, "speed": 26.0, "home": 4.0, "el": "moon"}, "x"]]},
		{"anim": "stab", "flip": true, "dur": 0.24, "a0": 0.07, "a1": 0.15, "dmg": 18, "blunt": true, "reach": 2.4, "arc": 0.7, "lunge": 4.0, "ev": [[0.1, "fire", {"proj": "orb", "dmg": 6, "speed": 26.0, "home": 4.0, "el": "moon"}, "x"]]},
		{"anim": "l2", "dur": 0.26, "a0": 0.08, "a1": 0.18, "dmg": 20, "blunt": true, "reach": 2.2, "arc": 1.2, "lunge": 4.0, "ev": [[0.1, "fire", {"proj": "orb", "dmg": 6, "speed": 26.0, "home": 4.0, "el": "moon"}, "x"]]},
		{"anim": "up", "only": "x", "dur": 0.3, "a0": 0.1, "a1": 0.2, "dmg": 16, "blunt": true, "lift": 5.0, "reach": 2.3, "arc": 1.0, "lunge": 3.0, "ev": [[0.12, "fire", {"proj": "orb", "dmg": 6, "speed": 26.0, "home": 4.0, "el": "moon"}]]},
		{"anim": "sweep", "only": "x", "flip": true, "dur": 0.28, "a0": 0.08, "a1": 0.18, "dmg": 16, "blunt": true, "reach": 2.4, "arc": 1.6, "lunge": 3.0, "ev": [[0.12, "fire", {"proj": "orb", "dmg": 6, "speed": 26.0, "home": 4.0, "el": "moon"}]]},
		{"anim": "hv", "dur": 0.62, "a0": 0.18, "a1": 0.3, "dmg": 30, "blunt": true, "reach": 2.3, "arc": 1.0, "lunge": 4.0, "heavy": true, "glow": "moon", "ev": [[0.24, "burst", {"f": 1.5, "r": 2.2, "dmg": 30, "stun": 1.2, "heavy": true, "el": "moon", "x3": {"r": 3.6}}]]}]},
	"w-blink": {"cd": 6.0, "mp": 10, "tag": "wind dash", "t3": "滑得更遠，落點把敵人吹起來", "seq": [
		{"pose": "dash", "aim": "foe", "dur": 0.2, "through": true, "inv": [0.0, 0.34], "ev": [[0.0, "dash", {"d": 6.0, "T": 0.17, "to": "stick", "el": "wind", "x3": {"d": 8.5}}], [0.0, "sfx", ["swing", 1.2]]]},
		{"pose": "stake", "go": 0.05, "dur": 0.34, "cancel": 0.16, "ev": [[0.07, "burst", {"r": 2.8, "dmg": 40, "blunt": true, "knock": 6.0, "heavy": true, "el": "wind", "shake": 0.3, "x3": {"lift": 6.0}}]]}]},
	"w-burst": {"mp": 15, "tag": "moon smash", "t3": "爆炸波及旁邊的敵人", "seq": [
		{"pose": "invoke", "chant": "以吾之杖／刻汝之名／解！", "el": "moon", "dur": 0.75, "armor": true, "gloom": 0.5, "r": 2.6, "inv": [0.0, 0.7], "ev": [[0.0, "sfx", ["iai_charge", 1.1]], [0.1, "tag", {"r": 9.0, "dmg": 12, "mark": 4.0, "el": "moon"}], [0.6, "gleam"]]},
		{"pose": "stake", "go": 0.1, "dur": 1.0, "cancel": 0.7, "gloom": 0.5, "inv": [0.0, 0.8], "ev": [[0.13, "burst", {"r": 4.0, "dmg": 60, "blunt": true, "stun": 1.6, "heavy": true, "el": "moon"}], [0.16, "detonate", {"range": 12.0, "dmg": 170, "stun": 2.4, "lift": 5.0, "heavy": true, "el": "moon", "x3": {"r": 3.0}}], [0.16, "sfx", ["iai_break", 1.0, -1.0]], [0.16, "shake", {"k": 1.0}]]}]},
	"w-spin": {"cd": 9.0, "st": 12, "tag": "spin", "t3": "轉得更久，最後放出一圈魔力", "seq": [
		{"pose": "twirl", "dur": 1.6, "cancel": 0.4, "guard": "wall", "release": true, "walk": 2.4, "end": true, "x3": {"dur": 2.4}, "tick": [0.22, "hit", {"r": 2.4, "arc": 1.4, "dmg": 13, "blunt": true, "knock": 2.5}], "tick2": [0.2, "sfx", ["swing", 1.2, -6.0]], "ev": [[2.2, "burst", {"r": 3.6, "dmg": 48, "knock": 6.0, "stun": 1.2, "heavy": true, "el": "moon"}, 3]]}]},
	"w-sigil": {"cd": 9.0, "mp": 16, "tag": "moon", "t3": "刻印的範圍更大，引爆後暈眩", "seq": [
		{"pose": "point", "dur": 0.4, "ev": [[0.08, "tag", {"r": 6.0, "dmg": 16, "mark": 8.0, "el": "moon", "x3": {"r": 9.0}}], [0.08, "shock", {"r": 3.0, "el": "moon"}], [0.08, "sfx", ["eye", 1.3]]]},
		{"pose": "stake", "go": 0.22, "dur": 0.75, "cancel": 0.55, "ev": [[0.27, "detonate", {"range": 9.0, "dmg": 74, "heavy": true, "el": "moon", "x3": {"stun": 1.8, "range": 11.0}, "xx": {"r": 3.0}}], [0.27, "sfx", ["thud", 0.8]]]}]},
	"w-double": {"cd": 9.0, "mp": 26, "tag": "chant fire wind", "t3": "火風變成三道", "seq": [
		{"pose": "chant", "chant": "火啊／風啊／去！", "el": "fire", "aim": "foe", "dur": 0.45, "walk": 2.0, "r": 1.3},
		{"pose": "point", "aim": "foe", "dur": 0.62, "cancel": 0.46, "ev": [[0.06, "fire", {"proj": "fireball", "dmg": 30, "speed": 26.0, "size": 1.3, "home": 3.0, "burn": 4.0, "el": "fire", "boom": {"r": 2.4, "dmg": 34, "burn": 4.0, "heavy": true, "el": "fire"}}],
			[0.26, "gale", {"dmg": 12, "T": 2.6, "r": 1.9, "v": 6.5, "burn": 3.0, "hunt": true, "el": "fire", "x3": {"n": 3, "fan": 0.6, "dmg": 7}}], [0.26, "sfx", ["swing", 0.5]]]}]},
	"w-four": {"mp": 35, "tag": "chant fire water wind earth smash", "t3": "最後一擊範圍更大", "seq": [
		{"pose": "invoke", "chant": "四方之靈／聽吾調遣！", "el": "gold", "aim": "foe", "dur": 0.8, "armor": true, "gloom": 0.55, "r": 2.8, "inv": [0.0, 0.8], "ev": [[0.0, "sfx", ["iai_charge", 1.0]]]},
		{"anim": "l1", "aim": "foe", "dur": 0.34, "a0": 0.1, "a1": 0.22, "dmg": 26, "blunt": true, "reach": 2.4, "arc": 1.4, "lunge": 5.0, "glow": "fire", "gloom": 0.5, "inv": [0.0, 0.4], "ev": [[0.12, "pillar", {"at": "line", "n": 3, "step": 1.8, "gap": 0.06, "r": 1.1, "T": 0.6, "tick": 0.7, "warn": 0.0, "dmg": 46, "burn": 4.0, "heavy": true, "el": "fire"}]]},
		{"anim": "l2", "aim": "foe", "dur": 0.34, "a0": 0.1, "a1": 0.22, "dmg": 26, "blunt": true, "reach": 2.4, "arc": 1.4, "lunge": 4.0, "glow": "water", "gloom": 0.5, "inv": [0.0, 0.4], "ev": [[0.12, "wave", {"n": 3, "fan": 0.35, "dmg": 44, "size": 1.8, "v": 18.0, "life": 0.6, "roll": 0.1, "slow": 3.0, "el": "water"}]]},
		{"anim": "up", "aim": "foe", "dur": 0.36, "a0": 0.1, "a1": 0.22, "dmg": 26, "blunt": true, "lift": 7.0, "reach": 2.4, "arc": 1.8, "lunge": 3.0, "glow": "wind", "gloom": 0.5, "inv": [0.0, 0.4], "ev": [[0.12, "pillar", {"at": "foe", "n": 1, "r": 2.2, "T": 1.2, "tick": 0.25, "warn": 0.0, "dmg": 14, "lift": 4.0, "tall": 5.0, "el": "wind"}]]},
		{"pose": "stake", "go": 0.1, "aim": "foe", "dur": 0.42, "gloom": 0.5, "inv": [0.0, 0.5], "ev": [[0.14, "spike", {"shape": "foe", "n": 7, "r": 1.6, "gap": 0.02, "size": 1.3, "dmg": 34, "heavy": true, "most": 2, "el": "earth"}]]},
		{"anim": "hv", "aim": "foe", "dur": 1.2, "a0": 0.24, "a1": 0.38, "dmg": 60, "blunt": true, "reach": 2.8, "arc": 1.4, "lunge": 5.0, "heavy": true, "glow": "gold", "gloom": 0.6, "inv": [0.0, 1.0], "ev": [[0.3, "burst", {"f": 1.5, "r": 5.0, "dmg": 150, "stun": 2.8, "heavy": true, "el": "gold", "x3": {"r": 7.0}}], [0.3, "shock", {"r": 3.0, "el": "fire"}], [0.36, "shock", {"r": 4.0, "el": "water"}], [0.42, "shock", {"r": 5.0, "el": "wind"}], [0.48, "shock", {"r": 6.0, "el": "earth"}], [0.3, "sfx", ["iai_break", 0.8, 1.0]], [0.3, "shake", {"k": 1.3}]]}]},
}
