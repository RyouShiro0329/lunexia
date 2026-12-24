extends RefCounted
## 弓：弓術士（遠距離一箭）、獵人（邊跑邊射與陷阱）、附魔弓手（火、風、冰、土）

const INFO := {"name": "弓", "icon": "w-bow", "say": "打弱點，打亂敵人的節奏。兩手都要用，沒有副手。箭要自己帶。"}
const COMMON := [
	["b-hand", "穩弓", "p", "普通射擊的傷害 +{0}%。", [["dmg", "light", 2], ["dmg", "heavy", 2]]],
	["b-charge", "蓄力箭", "a", "拉滿再放，會貫穿敵人，頭骨也擋不住。"],
	["b-back", "後躍射", "a", "往後跳開，半空中射一箭。"],
	["b-eye", "鷹眼", "p", "拉弓快 {0}%，八公尺外傷害 +{1}%。", [["draw", "", 2.5], ["far", "", 1]]],
	["b-foot", "步伐", "p", "跑速 +{0}%，翻滾少耗 {1}% 耐力。", [["run", "", 0.8], ["roll", "", 3]]],
	["b-three", "三連箭", "a", "連放三箭，可以邊走邊射。"],
	["b-fan", "散射", "a", "一次搭五支箭，扇形射出去。"],
]
const JOBS := [
	{"names": ["弓術士", "鷹眼", "穿楊手", "神射手"], "say": "站遠一點，一箭一個。蓄得越久，打得越穿。", "nodes": [
		["b-breath", "屏息", "p", "站著不動時傷害 +{0}%，拉弓再快 {1}%。", [["still", "", 2], ["draw", "", 1.5]]],
		["b-pierce", "貫通箭", "a", "加重的箭桿，整排貫穿，頭骨也擋不住。"],
		["b-break", "破眼箭", "a", "射眼睛：敵人暈眩，而且破甲六秒。"],
		["b-snipe", "弱點狙擊", "c", "屏息瞄準，一箭射穿弱點。"],
		["b-twin", "雙矢", "a", "兩支箭同時離弦，打在同一點上。"],
		["b-lob", "曲射", "a", "往天上射，箭從頭頂落下，躲在後面也打得到。"],
		["b-far", "遠矢", "p", "八公尺外傷害 +{0}%，箭的招式少耗 {1}% 耐力。", [["far", "", 2.5], ["st", "shot", 2]]],
		["b-gaze", "凝神", "a", "閉氣瞄準：八秒內傷害 +40%，拉弓更快。"],
		["b-chargex", "蓄力箭・爆", "x", "命中後炸開，把附近的敵人震退。", "b-charge"],
		["b-vital", "要害", "p", "會心率 +{0}%，打中頭骨的折減少 {1}%。", [["crit", "", 1], ["skull", "", 4]]],
		["b-piercex", "貫通箭・三聯", "x", "三支貫通箭並排射出。", "b-pierce"],
		["b-mind", "心眼", "p", "核心技能集得快 {0}%，傷害 +{1}%。", [["core", "", 3], ["dmg", "core", 2]]],
		["b-sun", "貫日", "c", "拉滿到弓身發出聲音，一箭像一道光，打穿三十公尺。"]]},
	{"names": ["獵人", "追獵者", "魔獸獵師", "荒野獵王"], "say": "先布置再開打。陷阱、火藥、獵網，把野獸趕進自己的場子。", "nodes": [
		["b-track", "追蹤", "p", "對緩慢或定身的敵人傷害 +{0}%，跑速 +{2}%。", [["vs", "slow", 2.5], ["vs", "root", 2.5], ["run", "", 0.8]]],
		["b-bind", "束縛箭", "a", "把敵人釘在原地三秒半。"],
		["b-trap", "捕獸夾", "a", "在腳前放一個捕獸夾，踩到的敵人動彈不得。"],
		["b-rain", "連珠箭", "c", "兩秒內連射十五箭，可以邊走邊射。"],
		["b-slide", "滑射", "a", "貼著地滑出去，一邊滑一邊射三箭。"],
		["b-fire", "火藥箭", "a", "箭頭綁著火藥，命中就炸開。"],
		["b-roam", "遊射", "p", "貼身時傷害 +{0}%，打倒敵人回復 {1} 點耐力。", [["near", "", 2], ["kill", "", 2]]],
		["b-net", "獵網", "a", "射出一張網，罩住一群敵人。"],
		["b-trapx", "捕獸夾・連環", "x", "一次放三個，夾住之後還會爆開。", "b-trap"],
		["b-beast", "獵獸", "p", "對流血或燃燒的敵人傷害 +{0}%，對頭目 +{2}%。", [["vs", "bleed", 2], ["vs", "burn", 2], ["vs", "boss", 1]]],
		["b-slidex", "滑射・掃", "x", "多射兩箭，最後一箭會爆開。", "b-slide"],
		["b-king", "獵王", "p", "打倒敵人回復 {0} 點生命，增益時間 +{1}%。", [["hp", "", 1], ["buff_t", "", 4]]],
		["b-hour", "狩獵時刻", "c", "長嘯一聲，箭雨先落；接下來十二秒跑得更快、拉弓更快，每支箭貫穿兩隻。"]]},
	{"names": ["附魔弓手", "元素弓手", "靈弓使", "星隕"], "say": "把元素綁在箭上。燒、追、凍、刺，每一種箭都不一樣。", "nodes": [
		["b-spirit", "元素親和", "p", "普通的箭輪流帶上火、風、冰，傷害 +{0}%；魔力恢復快 {1}%。", [["affinity", "", 2], ["mp", "", 3]]],
		["b-flame", "炎矢", "a", "射中就炸開燒起來，在地上留下一片火。"],
		["b-wind", "風矢", "a", "三支會轉彎的箭，追著敵人跑。"],
		["b-storm", "元素風暴", "c", "朝天空射一箭，火、風、冰輪流落下來。"],
		["b-frost", "霜矢", "a", "凍住落點四周的地面，範圍內的敵人動不快。"],
		["b-rock", "岩矢", "a", "箭落地長出一圈石筍。"],
		["b-stream", "靈流", "p", "元素箭傷害 +{0}%，魔力恢復再快 {1}%。", [["dmg", "spirit", 2], ["mp", "", 3]]],
		["b-tri", "三相箭", "a", "火、風、冰三支箭一起射出去，各炸各的。"],
		["b-windx", "風矢・旋", "x", "風矢命中的地方捲起一道小旋風。", "b-wind"],
		["b-cycle", "相生", "p", "對燃燒或緩慢的敵人傷害 +{0}%，魔力少耗 {2}%。", [["vs", "burn", 2], ["vs", "slow", 2], ["mpc", "", 2]]],
		["b-flamex", "炎矢・爆燃", "x", "爆炸範圍變大，火燒得更久。", "b-flame"],
		["b-soul", "靈弦", "p", "元素箭會心率 +{0}%，核心技能傷害 +{1}%。", [["crit", "spirit", 1.2], ["dmg", "core", 2]]],
		["b-star", "星隕", "c", "把一支箭射進天空，十幾顆星拖著尾巴落下來。"]]},
]
const ARTS := {
	# ---------- 通用 ----------
	"b-charge": {"cd": 6.0, "st": 12, "need": "arrow", "tag": "shot", "t3": "貫穿更多，傷害更高", "seq": [
		{"pose": "bow", "dur": 0.74, "draw": 0.5, "ev": [[0.0, "sfx", ["bow_draw", 1.3]], [0.58, "fire", {"dmg": 95, "speed": 56.0, "pierce": 2, "skull": 1.0, "el": "gold", "heavy": true, "x3": {"pierce": 8, "dmg": 120}, "xx": {"pierce": 0, "boom": {"r": 3.0, "dmg": 40, "knock": 7.0, "heavy": true, "el": "gold"}}}]]}]},
	"b-back": {"cd": 7.0, "st": 12, "need": "arrow", "tag": "shot air", "t3": "一次射三箭", "seq": [
		{"pose": "hop", "draw": 0.24, "dur": 0.56, "cancel": 0.44, "inv": [0.0, 0.4], "ev": [[0.0, "leap", {"v": 5.6, "d": 5.0, "T": 0.5, "to": "back"}], [0.3, "fire", {"dmg": 40, "speed": 44.0, "x3": {"n": 3, "fan": 0.14}}]]}]},
	"b-three": {"cd": 6.0, "st": 14, "need": "arrow", "tag": "shot", "t3": "連放五箭", "seq": [
		{"pose": "bow", "draw": 0.1, "dur": 0.6, "walk": 1.8, "x3": {"dur": 0.88}, "ev": [[0.16, "fire", {"dmg": 28, "speed": 46.0}], [0.3, "fire", {"dmg": 28, "speed": 46.0}], [0.44, "fire", {"dmg": 28, "speed": 46.0}],
			[0.58, "fire", {"dmg": 28, "speed": 46.0}, 3], [0.72, "fire", {"dmg": 28, "speed": 46.0}, 3]]}]},
	"b-fan": {"cd": 7.0, "st": 14, "need": "arrow", "tag": "shot", "t3": "一次九支", "seq": [
		{"pose": "bow", "draw": 0.28, "dur": 0.54, "ev": [[0.0, "sfx", ["bow_draw", 1.4]], [0.36, "fire", {"dmg": 26, "speed": 42.0, "n": 5, "fan": 0.14, "x3": {"n": 9, "fan": 0.11}}]]}]},
	# ---------- 弓術士 ----------
	"b-pierce": {"cd": 7.0, "st": 14, "need": "arrow", "tag": "shot", "t3": "箭尾帶著風壓，擦過也算", "seq": [
		{"pose": "bow", "draw": 0.42, "dur": 0.72, "ev": [[0.0, "sfx", ["bow_draw", 1.1]], [0.5, "fire", {"dmg": 88, "speed": 62.0, "pierce": 12, "skull": 1.1, "size": 1.3, "el": "steel", "heavy": true, "x3": {"wide": 0.6}, "xx": {"n": 3, "fan": 0.09, "dmg": 50}}]]}]},
	"b-break": {"cd": 10.0, "st": 12, "need": "arrow", "tag": "shot", "t3": "破甲延長到十秒", "seq": [
		{"pose": "bow", "draw": 0.36, "dur": 0.62, "ev": [[0.0, "sfx", ["bow_draw", 1.3]], [0.44, "fire", {"dmg": 86, "speed": 58.0, "crack": 6.0, "stun": 2.0, "skull": 1.2, "el": "red", "x3": {"crack": 10.0, "stun": 2.8}}]]}]},
	"b-snipe": {"need": "arrow", "tag": "shot", "t3": "貫穿一整排", "seq": [
		{"pose": "bow", "draw": 0.95, "dur": 1.3, "gloom": 0.6, "inv": [0.0, 1.3], "ev": [[0.0, "sfx", ["iai_charge", 1.2, -8.0]], [1.0, "gleam"], [1.12, "fire", {"push": 1.6, "dmg": 285, "speed": 110.0, "pierce": 1, "skull": 1.3, "el": "gold", "heavy": true, "stun": 2.4, "x3": {"pierce": 9}}], [1.12, "sfx", ["iai_go", 1.2, -4.0]], [1.12, "shake", {"k": 0.7}]]}]},
	"b-twin": {"cd": 5.0, "st": 12, "need": "arrow", "tag": "shot", "t3": "第三支箭跟著補上", "seq": [
		{"pose": "bow", "draw": 0.26, "dur": 0.56, "ev": [[0.0, "sfx", ["bow_draw", 1.5]], [0.34, "fire", {"dmg": 40, "speed": 52.0, "n": 2, "fan": 0.012, "skull": 0.8}], [0.44, "fire", {"dmg": 40, "speed": 52.0, "skull": 0.8}, 3]]}]},
	"b-lob": {"cd": 9.0, "st": 16, "need": "arrow", "tag": "shot", "t3": "落下的箭多一倍", "seq": [
		{"pose": "bow", "draw": 0.36, "dur": 0.66, "ev": [[0.0, "sfx", ["bow_draw", 1.2]], [0.42, "sfx", ["bow", 0.9]], [0.42, "glow", {"y": 1.6, "n": 6, "v": 5.0}],
			[0.5, "rain", {"at": "foe", "f": 8.0, "r": 2.8, "n": 9, "T": 0.9, "aim": 0.8, "what": "arrow", "hit_r": 0.9, "dmg": 26, "skull": 1.0, "back": 1.6, "el": "gold", "x3": {"n": 18, "T": 1.3, "dmg": 17}}]]}]},
	"b-gaze": {"cd": 22.0, "st": 6, "tag": "", "t3": "延長到十二秒", "seq": [
		{"pose": "focus", "dur": 0.6, "cancel": 0.42, "ev": [[0.0, "sfx", ["eye", 1.0]], [0.3, "buff", {"k": "focus", "T": 8.0, "x3": {"T": 12.0}}], [0.3, "shock", {"r": 1.8, "el": "gold"}], [0.3, "gleam"]]}]},
	"b-sun": {"need": "arrow", "tag": "shot", "t3": "光束更粗，打完再炸一次", "seq": [
		{"pose": "bow", "draw": 1.5, "aim": "foe", "dur": 2.1, "gloom": 0.7, "inv": [0.0, 1.9], "ev": [[0.0, "sfx", ["iai_charge", 0.8]], [0.3, "glow", {"f": 0.6, "y": 1.2, "n": 14, "v": 2.5}], [0.7, "glow", {"f": 0.6, "y": 1.2, "n": 18, "v": 3.0}], [1.1, "glow", {"f": 0.6, "y": 1.2, "n": 22, "v": 3.5}], [1.4, "gleam"],
			[1.6, "beam", {"d": 32.0, "w": 1.2, "dmg": 430, "skull": 1.4, "heavy": true, "stun": 2.8, "knock": 7.0, "el": "gold", "x3": {"w": 2.4}}], [1.6, "sfx", ["iai_break", 1.0]], [1.6, "shake", {"k": 1.2}], [1.6, "kick", {"k": 8.0}],
			[1.9, "rend", {"d": 20.0, "w": 1.4, "v": 60.0, "T": 0.8, "dmg": 90, "heavy": true, "el": "gold"}, 3]]}]},
	# ---------- 獵人 ----------
	"b-bind": {"cd": 9.0, "st": 10, "need": "arrow", "tag": "shot", "t3": "附近的敵人一起被困住", "seq": [
		{"pose": "bow", "draw": 0.24, "dur": 0.44, "ev": [[0.32, "fire", {"dmg": 34, "speed": 46.0, "root": 3.6, "slow": 5.0, "el": "wind", "x3": {"net": 3.0}}]]}]},
	"b-trap": {"cd": 8.0, "st": 8, "tag": "trap", "t3": "夾住更久，並流血", "seq": [
		{"pose": "plant", "dur": 0.55, "cancel": 0.42, "ev": [[0.34, "sfx", ["parry", 0.6, -8.0]],
			[0.36, "trap", {"what": "jaw", "f": 1.4, "r": 0.7, "dmg": 64, "root": 3.0, "stun": 1.6, "heavy": true, "x3": {"root": 5.0, "stun": 2.4, "bleed": 6.0}, "xx": {"boom": {"r": 2.4, "dmg": 48, "stun": 1.4, "heavy": true, "el": "fire"}}}],
			[0.4, "trap", {"what": "jaw", "f": 2.8, "r": 0.7, "dmg": 40, "root": 3.0, "stun": 1.6, "heavy": true, "x3": {"root": 5.0, "stun": 2.4, "bleed": 6.0}, "boom": {"r": 2.4, "dmg": 26, "stun": 1.4, "heavy": true, "el": "fire"}}, "x"],
			[0.44, "trap", {"what": "jaw", "f": 4.2, "r": 0.7, "dmg": 40, "root": 3.0, "stun": 1.6, "heavy": true, "x3": {"root": 5.0, "stun": 2.4, "bleed": 6.0}, "boom": {"r": 2.4, "dmg": 26, "stun": 1.4, "heavy": true, "el": "fire"}}, "x"]]}]},
	"b-rain": {"need": "arrow", "tag": "shot", "t3": "射得更久：三秒", "seq": [
		{"pose": "bow", "draw": 0.08, "dur": 2.1, "walk": 2.6, "armor": true, "x3": {"dur": 3.1}, "tick": [0.135, "fire", {"dmg": 20, "speed": 48.0, "jit": 0.035, "el": "gold"}]}]},
	"b-slide": {"cd": 7.0, "st": 14, "need": "arrow", "tag": "shot dash", "t3": "滑得更遠，途中打不到", "seq": [
		{"pose": "slide", "draw": 0.1, "dur": 0.62, "cancel": 0.5, "inv": [0.0, 0.3], "x3": {"inv": [0.0, 0.62]}, "ev": [[0.0, "dash", {"d": 5.0, "T": 0.5, "to": "stick", "el": "steel", "x3": {"d": 7.0}}], [0.0, "dust", {"n": 8}],
			[0.14, "fire", {"dmg": 38, "speed": 46.0}], [0.28, "fire", {"dmg": 38, "speed": 46.0}], [0.42, "fire", {"dmg": 38, "speed": 46.0}, "-x"],
			[0.36, "fire", {"dmg": 38, "speed": 46.0}, "x"], [0.44, "fire", {"dmg": 38, "speed": 46.0}, "x"], [0.52, "fire", {"dmg": 34, "speed": 46.0, "el": "fire", "boom": {"r": 2.8, "dmg": 56, "stun": 1.4, "heavy": true, "el": "fire"}}, "x"]]}]},
	"b-fire": {"cd": 8.0, "st": 12, "need": "arrow", "tag": "shot fire", "t3": "爆炸範圍更大，留下一片火", "seq": [
		{"pose": "bow", "draw": 0.3, "dur": 0.56, "ev": [[0.0, "sfx", ["bow_draw", 1.3]], [0.38, "fire", {"dmg": 24, "speed": 44.0, "el": "fire", "boom": {"r": 3.0, "dmg": 66, "stun": 1.6, "heavy": true, "burn": 3.0, "el": "fire"},
			"x3": {"boom": {"r": 4.4, "dmg": 80, "stun": 2.0, "heavy": true, "burn": 4.0, "el": "fire"}, "field": {"r": 2.6, "T": 4.0, "tick": 0.5, "dmg": 8, "burn": 1.0, "el": "fire"}}}]]}]},
	"b-net": {"cd": 13.0, "st": 12, "need": "arrow", "tag": "shot trap", "t3": "網更大，困得更久", "seq": [
		{"pose": "bow", "draw": 0.32, "dur": 0.58, "ev": [[0.0, "sfx", ["bow_draw", 1.0]], [0.4, "fire", {"dmg": 30, "speed": 36.0, "root": 4.0, "slow": 6.0, "net": 3.6, "blunt": true, "x3": {"net": 5.0, "root": 5.5}}]]}]},
	"b-hour": {"need": "arrow", "tag": "shot", "t3": "延長到十八秒", "seq": [
		{"pose": "roar", "dur": 0.8, "cancel": 0.6, "gloom": 0.4, "inv": [0.0, 0.8], "ev": [[0.22, "sfx", ["roar", 1.7, -3.0]], [0.24, "buff", {"k": "hunt", "T": 12.0, "x3": {"T": 18.0}}], [0.24, "shock", {"r": 5.0, "el": "gold"}], [0.24, "shake", {"k": 0.7}],
			[0.24, "hit", {"r": 5.0, "dmg": 20, "blunt": true, "stun": 1.6, "knock": 5.0}], [0.4, "rain", {"at": "self", "r": 9.0, "n": 30, "T": 2.4, "aim": 0.85, "more": 2, "what": "arrow", "hit_r": 1.0, "dmg": 25, "skull": 0.9, "bleed": 3.0, "el": "gold"}]]}]},
	# ---------- 附魔弓手 ----------
	"b-flame": {"cd": 6.0, "mp": 14, "need": "arrow", "tag": "shot spirit fire", "t3": "一次兩支", "seq": [
		{"pose": "bow", "draw": 0.28, "dur": 0.54, "ev": [[0.0, "sfx", ["bow_draw", 1.4]], [0.36, "fire", {"dmg": 32, "speed": 44.0, "burn": 4.0, "el": "fire", "boom": {"r": 2.2, "dmg": 38, "burn": 3.0, "heavy": true, "el": "fire"},
			"field": {"r": 1.8, "T": 3.0, "tick": 0.5, "dmg": 8, "burn": 1.0, "el": "fire"}, "x3": {"n": 2, "fan": 0.16}, "xx": {"boom": {"r": 3.6, "dmg": 40, "burn": 5.0, "stun": 1.2, "heavy": true, "el": "fire"}, "field": {"r": 3.0, "T": 4.0, "tick": 0.5, "dmg": 5, "burn": 1.0, "el": "fire"}}}]]}]},
	"b-wind": {"cd": 5.0, "mp": 12, "need": "arrow", "tag": "shot spirit wind", "t3": "五支", "seq": [
		{"pose": "bow", "draw": 0.24, "dur": 0.5, "ev": [[0.0, "sfx", ["bow_draw", 1.5]], [0.32, "fire", {"dmg": 26, "speed": 34.0, "home": 7.0, "n": 3, "fan": 0.5, "el": "wind", "x3": {"n": 5, "fan": 0.4}}],
			[0.55, "gale", {"f": 5.0, "dmg": 9, "T": 2.6, "r": 1.7, "v": 2.0, "hunt": true, "el": "wind"}, "x"]], "xx": {"dur": 0.62}}]},
	"b-storm": {"mp": 20, "need": "arrow", "tag": "shot spirit fire wind ice", "t3": "落得更密", "seq": [
		{"pose": "bow", "draw": 0.6, "aim": "foe", "dur": 1.1, "gloom": 0.5, "inv": [0.0, 1.1], "ev": [[0.0, "sfx", ["iai_charge", 1.2, -5.0]], [0.7, "sfx", ["bow", 0.7]], [0.7, "glow", {"y": 1.8, "n": 20, "v": 7.0}], [0.7, "circle", {"r": 2.4, "T": 0.8, "el": "gold"}],
			[0.95, "rain", {"at": "foe", "r": 5.0, "n": 7, "T": 1.9, "aim": 0.8, "more": 1, "what": "fire", "size": 1.1, "hit_r": 1.5, "dmg": 17, "burn": 4.0, "heavy": true, "el": "fire", "x3": {"n": 11}}],
			[1.02, "rain", {"at": "foe", "r": 5.0, "n": 9, "T": 1.9, "aim": 0.8, "more": 1, "what": "blade", "size": 1.1, "hit_r": 1.2, "dmg": 13, "slow": 3.0, "el": "ice", "x3": {"n": 14}}],
			[0.95, "gale", {"f": 5.0, "dmg": 8, "T": 3.2, "r": 2.4, "v": 1.6, "hunt": true, "el": "wind"}]]}]},
	"b-frost": {"cd": 9.0, "mp": 16, "need": "arrow", "tag": "shot spirit ice", "t3": "直接凍住三秒", "seq": [
		{"pose": "bow", "draw": 0.28, "dur": 0.54, "ev": [[0.0, "sfx", ["bow_draw", 1.4]], [0.36, "fire", {"dmg": 40, "speed": 44.0, "slow": 5.0, "el": "ice", "boom": {"r": 2.6, "dmg": 28, "slow": 5.0, "el": "ice"},
			"field": {"r": 2.6, "T": 4.0, "tick": 0.5, "dmg": 6, "slow": 1.0, "el": "ice"}, "x3": {"boom": {"r": 3.0, "dmg": 34, "slow": 6.0, "root": 3.0, "el": "ice"}}}]]}]},
	"b-rock": {"cd": 8.0, "mp": 16, "need": "arrow", "tag": "shot spirit earth", "t3": "石筍更多，敵人被頂上半空", "seq": [
		{"pose": "bow", "draw": 0.3, "aim": "foe", "dur": 0.58, "ev": [[0.0, "sfx", ["bow_draw", 1.1]], [0.38, "fire", {"dmg": 30, "speed": 50.0, "blunt": true, "el": "earth"}],
			[0.55, "spike", {"shape": "foe", "n": 6, "r": 1.4, "gap": 0.03, "dmg": 30, "heavy": true, "most": 2, "stun": 1.0, "el": "earth", "x3": {"n": 9, "lift": 6.0}}]]}]},
	"b-tri": {"cd": 10.0, "mp": 24, "need": "arrow", "tag": "shot spirit fire wind ice", "t3": "每一支都會追人", "seq": [
		{"pose": "bow", "draw": 0.4, "dur": 0.76, "ev": [[0.0, "sfx", ["bow_draw", 1.2]],
			[0.5, "fire", {"dmg": 30, "speed": 44.0, "burn": 4.0, "el": "fire", "boom": {"r": 2.0, "dmg": 30, "heavy": true, "el": "fire"}, "x3": {"home": 5.0}}],
			[0.54, "fire", {"dmg": 30, "speed": 44.0, "slow": 4.0, "el": "ice", "boom": {"r": 2.0, "dmg": 30, "slow": 4.0, "el": "ice"}, "x3": {"home": 5.0}}],
			[0.58, "fire", {"dmg": 30, "speed": 44.0, "el": "wind", "boom": {"r": 2.0, "dmg": 30, "lift": 5.0, "el": "wind"}, "x3": {"home": 5.0}}]]}]},
	"b-star": {"mp": 35, "need": "arrow", "tag": "shot spirit", "t3": "星星更多，最後一顆更大", "seq": [
		{"pose": "bow", "draw": 0.9, "aim": "foe", "dur": 1.4, "gloom": 0.7, "inv": [0.0, 1.4], "ev": [[0.0, "sfx", ["iai_charge", 0.9]], [0.0, "circle", {"r": 3.0, "T": 1.4, "el": "gold"}], [0.9, "gleam"], [1.0, "sfx", ["bow", 0.6]], [1.0, "glow", {"y": 1.8, "n": 26, "v": 9.0}]]},
		{"pose": "bow", "draw": 0.3, "dur": 2.7, "cancel": 2.1, "gloom": 0.7, "inv": [0.0, 2.4], "ev": [
			[0.1, "rain", {"at": "foe", "r": 7.0, "n": 13, "T": 1.9, "aim": 0.65, "more": 1, "what": "star", "size": 1.3, "down": 0.42, "hit_r": 2.0, "dmg": 44, "stun": 1.0, "heavy": true, "el": "gold", "x3": {"n": 19}}],
			[2.1, "fall", {"at": "foe", "what": "star", "size": 3.0, "down": 0.55, "hit_r": 4.5, "warn": 4.5, "dmg": 190, "stun": 2.8, "heavy": true, "el": "moon", "x3": {"size": 4.0, "hit_r": 6.0, "warn": 6.0}}]]}]},
}
