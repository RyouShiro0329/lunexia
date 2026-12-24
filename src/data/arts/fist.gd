extends RefCounted
## 拳：拳鬥士（連打與一拳）、擒拿手（抓投）、術拳士（氣功與腿法）

const INFO := {"name": "拳", "icon": "w-fist", "say": "最快也最近。拳、腳、抓投都算武器，沒有副手。"}
const COMMON := [
	["f-bone", "拳骨", "p", "普攻傷害 +{0}%。", [["dmg", "light", 2], ["dmg", "heavy", 2]]],
	["f-rush", "連打", "a", "左右開弓連打五拳，最後一拳把敵人打退。"],
	["f-upper", "上勾拳", "a", "蹲低再往上打，把敵人打上半空。"],
	["f-foot", "步法", "p", "跑速 +{0}%，翻滾少耗 {1}% 耐力。", [["run", "", 1], ["roll", "", 3]]],
	["f-breath", "呼吸", "p", "耐力恢復快 {0}%，招式少耗 {1}% 耐力。", [["regen", "", 3], ["st", "", 1]]],
	["f-side", "側踢", "a", "側身一腳，把敵人踹飛。"],
	["f-slip", "閃身拳", "a", "側身閃過正面，回一記重勾拳。"],
]
const JOBS := [
	{"names": ["拳鬥士", "破甲拳士", "剛拳師", "拳聖"], "say": "只練拳頭。越打越快，最後只需要一拳。", "nodes": [
		["f-beat", "節奏", "p", "打中一下疊一層，每層傷害 +{0}%，最多十層。", [["rage", "", 0.2]]],
		["f-crack", "破甲拳", "a", "一拳打在甲上，甲裂開六秒，受到的傷害都會增加。"],
		["f-body", "鑽腹", "a", "壓低身子鑽進去，連打肚子三拳。"],
		["f-hundred", "百裂", "c", "一口氣打出二十拳，最後一拳打穿。"],
		["f-step", "墊步直拳", "a", "墊一步衝到面前，一拳打臉。"],
		["f-ground", "震地拳", "a", "一拳打進地面，震波把四周的敵人掀翻。"],
		["f-arm", "鐵臂", "p", "受到的傷害減少 {0}%，完美格擋的時間多 {1} 毫秒。", [["cut", "", 1], ["parry", "", 4]]],
		["f-inch", "寸勁", "a", "拳頭貼著敵人，不收手再發力。看起來沒動，敵人整個飛出去。"],
		["f-upperx", "上勾拳・昇", "x", "整個人跟著拳頭跳起來，在半空再補一拳。", "f-upper"],
		["f-will", "鬥志", "p", "打倒敵人回復 {0} 點生命，對破甲的敵人傷害 +{1}%。", [["hp", "", 0.8], ["vs", "crack", 2.5]]],
		["f-crackx", "破甲拳・透", "x", "拳勁穿過去，後面一直線的敵人也受傷。", "f-crack"],
		["f-soul", "拳意", "p", "會心率 +{0}%，核心技能傷害 +{1}%。", [["crit", "", 1], ["dmg", "core", 2]]],
		["f-one", "一拳", "c", "站定，吸氣，收拳。然後只打一拳。"]]},
	{"names": ["擒拿手", "摔技師", "制壓師", "百鍊宗師"], "say": "抓得住就摔得動。摔一隻，旁邊的一起倒。", "nodes": [
		["f-hold", "擒拿要領", "p", "抓投招式傷害 +{0}%，抓投途中受傷減少 {1}%。", [["dmg", "grab", 2], ["armor", "grab", 4]]],
		["f-throw", "抓投", "a", "抓起敵人往地上摔，落點附近的一起遭殃。頭目抓不動，但一樣會痛。"],
		["f-catch", "接招", "a", "張開雙手等敵人撲上來，接住就反手摔出去。"],
		["f-drop", "天墜投", "c", "抱著敵人跳上半空，頭下腳上砸回地面。"],
		["f-swing", "旋投", "a", "抓住敵人轉三圈，掃開旁邊的，再丟出去。"],
		["f-tackle", "擒抱", "a", "壓低身子撲出去，把敵人撞倒，再往地上補一記重錘。"],
		["f-skin", "皮厚", "p", "受到的傷害減少 {0}%，打倒敵人回復 {1} 點生命。", [["cut", "", 1.2], ["hp", "", 0.8]]],
		["f-lock", "關節鎖", "a", "扣住關節連扭三下，放開後敵人六秒動作遲緩，甲也裂開。"],
		["f-throwx", "抓投・連摔", "x", "摔完不放手，反方向再摔一次。", "f-throw"],
		["f-weight", "體重", "p", "暈眩時間 +{0}%，對暈眩的敵人傷害 +{1}%。", [["stun", "", 3], ["vs", "stun", 2.5]]],
		["f-catchx", "接招・裂地", "x", "接住之後砸得更重，地面裂開一圈，四周的敵人都暈眩。", "f-catch"],
		["f-steel", "鋼骨", "p", "抓投招式的冷卻縮短 {0}%，核心技能傷害 +{1}%。", [["cd", "grab", 2], ["dmg", "core", 2]]],
		["f-forge", "百鍊投", "c", "左摔、右摔、再左摔，最後跳到最高的地方砸下來。"]]},
	{"names": ["術拳士", "氣拳士", "罡風師", "天罡拳聖"], "say": "把氣打出去。近的用腿風，遠的用氣彈。", "nodes": [
		["f-qi", "氣脈", "p", "氣功招式傷害 +{0}%，魔力恢復快 {1}%。", [["dmg", "qi", 2], ["mp", "", 4]]],
		["f-ball", "氣彈", "a", "把氣聚在掌心推出去，打中就炸開。"],
		["f-spin", "旋風腿", "a", "騰空轉三圈，腿風把敵人一起捲進來。"],
		["f-kame", "氣功砲", "c", "兩手在腰側聚氣，一口氣推出去，一直線全部貫穿。"],
		["f-palm", "推山掌", "a", "雙掌推出一面氣牆，把整排敵人推開。"],
		["f-rise", "昇風腿", "a", "往上踢，腿風捲成一道旋風，把敵人捲上半空。"],
		["f-cycle", "行氣", "p", "魔力少耗 {0}%，跑速 +{1}%。", [["mpc", "", 2], ["run", "", 0.8]]],
		["f-guard", "罡氣", "a", "氣裹住身體八秒：受傷少 35%，挨打不會被打斷，靠近的敵人被彈開。"],
		["f-ballx", "氣彈・連", "x", "連續推出三顆。", "f-ball"],
		["f-inner", "內勁", "p", "氣功招式會心率 +{0}%，增益時間 +{1}%。", [["crit", "qi", 1.2], ["buff_t", "", 4]]],
		["f-spinx", "旋風腿・龍捲", "x", "轉完留下一道旋風，繼續往前捲。", "f-spin"],
		["f-gang", "罡風", "p", "對浮空的敵人傷害 +{0}%，核心技能傷害 +{1}%。", [["vs", "lift", 3], ["dmg", "core", 2]]],
		["f-heaven", "天罡", "c", "跺腳震地，身邊七道氣柱輪流衝天，最後一道在自己身上炸開。"]]},
]
const ARTS := {
	# ---------- 通用 ----------
	"f-rush": {"cd": 4.0, "st": 12, "tag": "fist", "t3": "多打四拳", "seq": [
		{"anim": "cross", "left": true, "dur": 0.13, "a0": 0.04, "a1": 0.09, "dmg": 11, "blunt": true, "reach": 1.7, "arc": 0.9, "lunge": 4.0}, {"anim": "cross", "dur": 0.13, "a0": 0.04, "a1": 0.09, "dmg": 11, "blunt": true, "reach": 1.7, "arc": 0.9, "lunge": 3.0},
		{"anim": "hook", "left": true, "dur": 0.15, "a0": 0.05, "a1": 0.1, "dmg": 12, "blunt": true, "reach": 1.7, "arc": 1.1, "lunge": 3.0}, {"anim": "body", "dur": 0.15, "a0": 0.05, "a1": 0.1, "dmg": 12, "blunt": true, "reach": 1.7, "arc": 0.9, "lunge": 3.0},
		{"anim": "cross", "only": 3, "left": true, "dur": 0.13, "a0": 0.04, "a1": 0.09, "dmg": 12, "blunt": true, "reach": 1.7, "arc": 0.9, "lunge": 3.0}, {"anim": "cross", "only": 3, "dur": 0.13, "a0": 0.04, "a1": 0.09, "dmg": 12, "blunt": true, "reach": 1.7, "arc": 0.9, "lunge": 3.0},
		{"anim": "hook", "only": 3, "left": true, "dur": 0.15, "a0": 0.05, "a1": 0.1, "dmg": 12, "blunt": true, "reach": 1.7, "arc": 1.1, "lunge": 3.0}, {"anim": "body", "only": 3, "dur": 0.15, "a0": 0.05, "a1": 0.1, "dmg": 12, "blunt": true, "reach": 1.7, "arc": 0.9, "lunge": 3.0},
		{"anim": "straight", "left": true, "dur": 0.5, "a0": 0.14, "a1": 0.24, "dmg": 28, "blunt": true, "knock": 7.0, "reach": 1.9, "arc": 0.8, "lunge": 7.0, "heavy": true}]},
	"f-upper": {"cd": 5.0, "st": 14, "tag": "fist", "t3": "範圍變大，一次打起一群", "seq": [
		{"anim": "upper", "dur": 0.58, "a0": 0.16, "a1": 0.28, "dmg": 44, "blunt": true, "lift": 6.4, "reach": 1.8, "arc": 0.9, "lunge": 5.0, "heavy": true, "x3": {"arc": 2.4, "reach": 2.3}, "xx": {"dur": 0.34}},
		{"anim": "upper", "only": "x", "left": true, "dur": 0.62, "a0": 0.12, "a1": 0.26, "dmg": 46, "blunt": true, "lift": 7.0, "reach": 2.1, "arc": 1.2, "lunge": 2.0, "heavy": true, "glow": "gold", "ev": [[0.04, "leap", {"v": 7.0, "d": 1.0, "T": 0.5, "to": "front"}], [0.14, "hit", {"r": 2.4, "arc": 1.6, "dmg": 24, "top": 4.0, "blunt": true}]]}]},
	"f-side": {"cd": 5.0, "st": 12, "tag": "kick", "t3": "踹中會暈眩", "seq": [
		{"anim": "skick", "dur": 0.54, "a0": 0.15, "a1": 0.28, "dmg": 50, "blunt": true, "knock": 12.0, "reach": 2.2, "arc": 0.7, "lunge": 7.0, "heavy": true, "x3": {"stun": 2.0}}]},
	"f-slip": {"cd": 6.0, "st": 10, "tag": "fist dash", "t3": "勾拳連著再補一拳", "seq": [
		{"pose": "dash", "dur": 0.16, "inv": [0.0, 0.28], "ev": [[0.0, "dash", {"d": 1.9, "T": 0.13, "to": "side"}]]},
		{"anim": "hook", "aim": "foe", "dur": 0.46, "a0": 0.12, "a1": 0.22, "dmg": 50, "blunt": true, "reach": 1.9, "arc": 1.3, "lunge": 7.0, "heavy": true, "x3": {"dur": 0.28}},
		{"anim": "hook", "only": 3, "left": true, "dur": 0.48, "a0": 0.1, "a1": 0.2, "dmg": 40, "blunt": true, "stun": 1.4, "reach": 1.9, "arc": 1.3, "lunge": 5.0, "heavy": true}]},
	# ---------- 拳鬥士 ----------
	"f-crack": {"cd": 8.0, "st": 16, "tag": "fist", "t3": "破甲延長到十秒", "seq": [
		{"anim": "straight", "dur": 0.7, "a0": 0.24, "a1": 0.36, "dmg": 66, "blunt": true, "crack": 6.0, "reach": 1.9, "arc": 0.7, "lunge": 9.0, "heavy": true, "x3": {"crack": 10.0}, "ev": [[0.28, "glow", {"f": 1.4, "n": 12, "v": 4.0}], [0.28, "beam", {"d": 7.0, "w": 0.7, "dmg": 48, "blunt": true, "el": "gold", "flash": 0.12}, "x"]]}]},
	"f-body": {"cd": 6.0, "st": 14, "tag": "fist", "t3": "最後一拳把敵人打上半空", "seq": [
		{"anim": "body", "aim": "foe", "dur": 0.24, "a0": 0.09, "a1": 0.16, "dmg": 24, "blunt": true, "reach": 1.8, "arc": 0.9, "lunge": 9.0, "inv": [0.0, 0.16]}, {"anim": "body", "left": true, "dur": 0.2, "a0": 0.07, "a1": 0.13, "dmg": 24, "blunt": true, "reach": 1.8, "arc": 0.9, "lunge": 3.0},
		{"anim": "body", "dur": 0.48, "a0": 0.14, "a1": 0.24, "dmg": 38, "blunt": true, "stun": 1.6, "reach": 1.9, "arc": 0.9, "lunge": 4.0, "heavy": true, "x3": {"lift": 6.0}}]},
	"f-hundred": {"tag": "fist", "t3": "三十拳", "seq": [
		{"pose": "dash", "dur": 0.16, "aim": "foe", "gloom": 0.4, "inv": [0.0, 0.3], "ev": [[0.0, "dash", {"d": 7.0, "T": 0.13, "to": "foe"}]]},
		{"anim": "cross", "left": true, "dur": 0.09, "a0": 0.03, "a1": 0.07, "dmg": 9, "blunt": true, "reach": 2.0, "arc": 0.9, "lunge": 1.6, "gloom": 0.4, "inv": [0.0, 0.12]},
		{"anim": "cross", "dur": 0.09, "a0": 0.03, "a1": 0.07, "dmg": 9, "blunt": true, "reach": 2.0, "arc": 0.9, "lunge": 1.6, "gloom": 0.4, "inv": [0.0, 0.12], "again": [10, 15, 1]},
		{"anim": "straight", "dur": 0.85, "a0": 0.2, "a1": 0.34, "dmg": 90, "blunt": true, "stun": 2.4, "knock": 10.0, "reach": 2.2, "arc": 0.9, "lunge": 10.0, "heavy": true, "glow": "gold", "gloom": 0.4, "inv": [0.0, 0.6], "ev": [[0.22, "beam", {"d": 6.0, "w": 0.9, "dmg": 60, "blunt": true, "el": "gold", "flash": 0.3}], [0.22, "shake", {"k": 0.7}]]}]},
	"f-step": {"cd": 5.0, "st": 12, "tag": "fist dash", "t3": "從更遠的地方衝過來", "seq": [
		{"anim": "straight", "aim": "foe", "left": true, "dur": 0.5, "a0": 0.13, "a1": 0.26, "dmg": 54, "blunt": true, "reach": 1.8, "arc": 0.8, "lunge": 4.0, "heavy": true, "stun": 0.8, "inv": [0.0, 0.14], "ev": [[0.0, "dash", {"d": 5.0, "T": 0.13, "to": "foe", "stop": 0.7, "x3": {"d": 8.0}}]]}]},
	"f-ground": {"cd": 8.0, "st": 18, "tag": "fist smash", "t3": "震波更大，暈更久", "seq": [
		{"anim": "ground", "dur": 0.9, "a0": 0.3, "a1": 0.44, "dmg": 30, "blunt": true, "reach": 1.9, "arc": 3.2, "lunge": 2.0, "heavy": true, "ev": [[0.36, "burst", {"r": 3.4, "f": 0.6, "dmg": 52, "blunt": true, "stun": 1.8, "lift": 4.4, "heavy": true, "x3": {"r": 4.8, "stun": 2.8}}]]}]},
	"f-inch": {"cd": 9.0, "st": 18, "tag": "fist", "t3": "後面的敵人也被撞飛", "seq": [
		{"pose": "point", "aim": "foe", "dur": 0.42, "gloom": 0.25, "ev": [[0.0, "dash", {"d": 3.5, "T": 0.14, "to": "foe", "stop": 0.5}], [0.2, "glow", {"f": 0.9, "n": 10, "v": 1.4}], [0.2, "sfx", ["iai_charge", 1.8, -8.0]]]},
		{"anim": "cross", "dur": 0.7, "a0": 0.03, "a1": 0.12, "dmg": 98, "blunt": true, "knock": 16.0, "stun": 1.6, "skull": 1.2, "reach": 1.9, "arc": 0.7, "lunge": 1.0, "heavy": true, "glow": "gold", "ev": [[0.05, "sfx", ["crash", 1.1, 1.0]], [0.05, "shock", {"r": 1.8, "f": 1.0}], [0.05, "shake", {"k": 0.6}], [0.05, "beam", {"d": 5.0, "w": 1.0, "dmg": 50, "blunt": true, "knock": 12.0, "el": "gold", "flash": 0.2}, 3]]}]},
	"f-one": {"tag": "fist", "t3": "拳風貫穿到二十公尺", "seq": [
		{"pose": "focus", "aim": "foe", "dur": 0.8, "gloom": 0.7, "inv": [0.0, 1.0], "ev": [[0.0, "sfx", ["iai_charge", 0.7]], [0.2, "glow", {"n": 14, "v": 2.0}], [0.5, "glow", {"n": 22, "v": 3.0}]]},
		{"pose": "wind", "of": "straight", "k": 0.95, "aim": "foe", "dur": 0.5, "gloom": 0.75, "inv": [0.0, 0.7], "ev": [[0.2, "gleam"], [0.0, "glow", {"n": 24, "v": 3.0}]]},
		{"anim": "straight", "dur": 1.5, "a0": 0.05, "a1": 0.18, "dmg": 470, "blunt": true, "stun": 3.2, "knock": 16.0, "skull": 1.4, "reach": 2.6, "arc": 0.9, "lunge": 12.0, "heavy": true, "glow": "gold", "gloom": 0.7, "inv": [0.0, 1.2], "ev": [
			[0.08, "beam", {"d": 13.0, "w": 1.6, "dmg": 230, "blunt": true, "knock": 12.0, "heavy": true, "el": "gold", "flash": 0.8, "x3": {"d": 20.0}}], [0.08, "sfx", ["iai_break", 0.7, 2.0]], [0.08, "sfx", ["crash", 0.6, 4.0]], [0.08, "shock", {"r": 5.0}], [0.08, "shake", {"k": 1.5}]]}]},
	# ---------- 擒拿手 ----------
	"f-throw": {"cd": 7.0, "st": 16, "tag": "grab", "t3": "砸出的震波更大", "seq": [
		{"pose": "grab", "aim": "foe", "dur": 0.3, "inv": [0.1, 0.4], "ev": [[0.0, "dash", {"d": 3.5, "T": 0.14, "to": "foe", "stop": 0.5}], [0.18, "seize", {"r": 2.4}]]},
		{"pose": "hoist", "hold": [0.4, 1.6], "dur": 0.36, "armor": true, "inv": [0.0, 0.4]},
		{"pose": "slam", "hold": [1.3, 0.0], "dur": 0.52, "cancel": 0.38, "inv": [0.0, 0.3], "ev": [[0.13, "throw", {"dmg": 72, "r": 2.4, "stun": 2.0, "blunt": true, "heavy": true, "skull": 1.0, "x3": {"r": 3.6}, "xx": {"more": true}}]]},
		{"pose": "hoist", "only": "x", "hold": [0.2, 1.7], "dur": 0.34, "armor": true, "inv": [0.0, 0.4], "ev": [[0.0, "turn"]]},
		{"pose": "slam", "only": "x", "hold": [1.3, 0.0], "dur": 0.52, "cancel": 0.38, "inv": [0.0, 0.3], "ev": [[0.13, "throw", {"dmg": 66, "r": 2.6, "stun": 2.4, "blunt": true, "heavy": true, "skull": 1.0}]]}]},
	"f-catch": {"cd": 9.0, "st": 8, "tag": "grab", "t3": "等得更久：兩秒", "seq": [
		{"pose": "grab", "dur": 1.2, "guard": "counter", "cry": "接住了", "round": true, "hit_to": 1, "end": true, "x3": {"dur": 2.0}},
		{"pose": "hoist", "hold": [0.4, 1.7], "dur": 0.34, "armor": true, "inv": [0.0, 0.5], "ev": [[0.0, "seize", {"r": 4.5}]]},
		{"pose": "slam", "hold": [1.3, 0.0], "dur": 0.6, "cancel": 0.44, "inv": [0.0, 0.5], "ev": [[0.13, "throw", {"dmg": 118, "r": 2.6, "stun": 2.4, "blunt": true, "heavy": true, "skull": 1.0, "xx": {"dmg": 135}}], [0.14, "burst", {"r": 5.0, "f": 1.0, "dmg": 60, "blunt": true, "stun": 2.0, "heavy": true}, "x"]]}]},
	"f-drop": {"tag": "grab air", "t3": "落地震波更大", "seq": [
		{"pose": "grab", "aim": "foe", "dur": 0.34, "gloom": 0.4, "inv": [0.0, 0.5], "ev": [[0.0, "sfx", ["iai_charge", 1.4, -6.0]], [0.0, "dash", {"d": 8.0, "T": 0.18, "to": "foe", "stop": 0.4}], [0.22, "seize", {"r": 3.0}]]},
		{"pose": "hoist", "hold": [0.35, 1.3], "dur": 0.26, "gloom": 0.45, "inv": [0.0, 0.5]},
		{"pose": "hoist", "hold": [0.3, 1.5], "spin": 2.0, "dur": 0.85, "gloom": 0.5, "inv": [0.0, 1.0], "ev": [[0.0, "sfx", ["jump", 0.6]], [0.0, "leap", {"v": 12.5, "d": 1.0, "T": 0.85, "to": "front"}]]},
		{"anim": "plunge", "hold": [0.35, -0.2], "dur": 1.2, "a0": 0.05, "a1": 0.16, "dmg": 0, "reach": 0.0, "arc": 0.1, "gloom": 0.45, "inv": [0.0, 1.0], "onland": [["throw", {"dmg": 200, "r": 4.0, "stun": 3.0, "blunt": true, "heavy": true, "skull": 1.3, "x3": {"r": 6.0}}],
			["burst", {"r": 3.0, "dmg": 60, "blunt": true, "stun": 2.0, "heavy": true}], ["sfx", ["crash", 0.6, 4.0]], ["shake", {"k": 1.2}]]}]},
	"f-swing": {"cd": 9.0, "st": 20, "tag": "grab spin", "t3": "多轉兩圈", "seq": [
		{"pose": "grab", "aim": "foe", "dur": 0.28, "inv": [0.1, 0.4], "ev": [[0.0, "dash", {"d": 3.5, "T": 0.14, "to": "foe", "stop": 0.5}], [0.18, "seize", {"r": 2.4}]]},
		{"pose": "hoist", "spin": 3.0, "hold": [1.5, 0.5], "dur": 1.0, "armor": true, "inv": [0.0, 1.0], "x3": {"spin": 5.0, "dur": 1.5}, "tick": [0.17, "hit", {"r": 2.7, "dmg": 13, "blunt": true, "knock": 5.0}], "tick2": [0.17, "sfx", ["swing", 0.7]]},
		{"anim": "palm", "dur": 0.55, "a0": 0.06, "a1": 0.14, "dmg": 0, "reach": 0.0, "arc": 0.1, "lunge": 0.0, "hold": [1.6, 0.6], "ev": [[0.07, "throw", {"dmg": 56, "land": 3.5, "r": 2.6, "knock": 16.0, "stun": 2.0, "blunt": true, "heavy": true}]]}]},
	"f-tackle": {"cd": 8.0, "st": 18, "tag": "grab dash", "t3": "錘下去時四周一起震", "seq": [
		{"pose": "grab", "aim": "foe", "dur": 0.34, "armor": true, "trail": true, "ev": [[0.0, "dash", {"d": 7.0, "T": 0.24, "to": "foe", "stop": 0.4, "cut": {"dmg": 26, "blunt": true, "knock": 3.0}}], [0.26, "seize", {"r": 2.4}]]},
		{"anim": "hammer", "hold": [1.1, 0.0], "dur": 0.75, "a0": 0.26, "a1": 0.38, "dmg": 0, "reach": 0.0, "arc": 0.1, "lunge": 0.0, "armor": true, "ev": [[0.3, "throw", {"dmg": 64, "r": 1.4, "stun": 2.4, "blunt": true, "heavy": true, "skull": 1.0, "x3": {"r": 3.2}}]]}]},
	"f-lock": {"cd": 10.0, "st": 16, "tag": "grab", "t3": "多扭兩下", "seq": [
		{"pose": "grab", "aim": "foe", "dur": 0.28, "inv": [0.1, 0.4], "ev": [[0.0, "dash", {"d": 3.5, "T": 0.14, "to": "foe", "stop": 0.5}], [0.18, "seize", {"r": 2.4}]]},
		{"pose": "hoist", "hold": [0.95, 0.15], "dur": 0.24, "armor": true, "inv": [0.0, 0.3], "rep": [3, 5], "ev": [[0.08, "throw", {"dmg": 26, "more": true, "blunt": true, "skull": 1.0}], [0.08, "sfx", ["parry", 0.6, -6.0]]]},
		{"pose": "slam", "hold": [1.2, 0.0], "dur": 0.5, "cancel": 0.36, "ev": [[0.13, "throw", {"dmg": 34, "slow": 6.0, "crack": 6.0, "stun": 1.4, "blunt": true, "heavy": true}]]}]},
	"f-forge": {"tag": "grab air", "t3": "多摔兩次", "seq": [
		{"pose": "grab", "aim": "foe", "dur": 0.34, "gloom": 0.5, "inv": [0.0, 0.5], "ev": [[0.0, "sfx", ["iai_charge", 1.1]], [0.0, "dash", {"d": 9.0, "T": 0.18, "to": "foe", "stop": 0.4}], [0.22, "seize", {"r": 3.4}]]},
		{"pose": "hoist", "hold": [0.3, 1.6], "dur": 0.24, "gloom": 0.5, "inv": [0.0, 0.4], "ev": [[0.0, "turn"]]},
		{"pose": "slam", "hold": [1.3, 0.0], "dur": 0.28, "gloom": 0.5, "inv": [0.0, 0.4], "again": [3, 5, 1], "ev": [[0.12, "throw", {"dmg": 62, "r": 3.0, "stun": 1.6, "more": true, "blunt": true, "heavy": true, "skull": 1.0}]]},
		{"pose": "hoist", "hold": [0.3, 1.5], "spin": 3.0, "dur": 1.0, "gloom": 0.6, "inv": [0.0, 1.2], "ev": [[0.0, "sfx", ["jump", 0.5]], [0.0, "leap", {"v": 15.0, "d": 1.0, "T": 1.0, "to": "front"}], [0.8, "gleam"]]},
		{"anim": "plunge", "hold": [0.35, -0.2], "dur": 1.4, "a0": 0.05, "a1": 0.16, "dmg": 0, "reach": 0.0, "arc": 0.1, "gloom": 0.5, "inv": [0.0, 1.2], "glow": "gold", "trail": true, "onland": [["spike", {"shape": "ring", "out": true, "n": 8, "r": 2.8, "gap": 0.0, "size": 1.15, "T": 1.0, "show": true, "el": "earth"}], ["rend", {"n": 7, "fan": 0.898, "d": 5.5, "w": 0.9, "T": 1.2, "show": true, "el": "gold"}], ["throw", {"dmg": 250, "r": 6.0, "stun": 3.2, "blunt": true, "heavy": true, "skull": 1.4}],
			["burst", {"r": 4.5, "dmg": 90, "blunt": true, "stun": 2.0, "lift": 5.0, "heavy": true}], ["sfx", ["crash", 0.5, 5.0]], ["sfx", ["iai_break", 0.8]], ["shake", {"k": 1.5}]]}]},
	# ---------- 術拳士・氣 ----------
	"f-ball": {"cd": 5.0, "mp": 14, "tag": "qi", "t3": "爆炸範圍更大，把敵人震退", "seq": [
		{"anim": "palm", "aim": "foe", "dur": 0.52, "a0": 0.15, "a1": 0.24, "dmg": 10, "blunt": true, "reach": 1.8, "arc": 0.9, "lunge": 1.0, "xx": {"dur": 0.72}, "ev": [
			[0.17, "fire", {"proj": "orb", "dmg": 30, "speed": 24.0, "size": 1.5, "home": 2.0, "wide": 0.2, "blunt": true, "el": "gold", "boom": {"r": 2.0, "dmg": 34, "blunt": true, "el": "gold"}, "x3": {"boom": {"r": 3.2, "dmg": 42, "blunt": true, "knock": 7.0, "el": "gold"}}}],
			[0.32, "fire", {"proj": "orb", "dmg": 16, "speed": 24.0, "size": 1.3, "home": 2.0, "wide": 0.2, "blunt": true, "el": "gold", "boom": {"r": 2.0, "dmg": 18, "blunt": true, "el": "gold"}}, "x"], [0.47, "fire", {"proj": "orb", "dmg": 16, "speed": 24.0, "size": 1.3, "home": 2.0, "wide": 0.2, "blunt": true, "el": "gold", "boom": {"r": 2.0, "dmg": 18, "blunt": true, "el": "gold"}}, "x"]]}]},
	"f-spin": {"cd": 8.0, "st": 12, "mp": 8, "tag": "qi kick spin", "t3": "多轉兩圈", "seq": [
		{"anim": "spin", "dur": 0.3, "a0": 0.05, "a1": 0.26, "dmg": 26, "blunt": true, "reach": 2.3, "arc": 3.2, "lunge": 5.0, "knock": -3.0, "glow": "wind", "armor": true, "rep": [3, 5], "ev": [[0.05, "sfx", ["swing", 0.8]]]},
		{"anim": "round", "dur": 0.55, "a0": 0.12, "a1": 0.24, "dmg": 36, "blunt": true, "reach": 2.3, "arc": 2.2, "lunge": 3.0, "knock": 8.0, "heavy": true, "glow": "wind", "ev": [[0.18, "gale", {"dmg": 9, "T": 3.0, "r": 1.8, "v": 5.0, "el": "wind"}, "x"]]}]},
	"f-kame": {"mp": 20, "tag": "qi", "t3": "氣柱更粗", "seq": [
		{"pose": "kame", "go": 0.75, "aim": "foe", "dur": 0.75, "gloom": 0.55, "inv": [0.0, 0.8], "ev": [[0.0, "sfx", ["iai_charge", 1.0]], [0.15, "glow", {"f": -0.2, "n": 12, "v": 1.6}], [0.4, "glow", {"f": -0.2, "n": 16, "v": 2.0}], [0.62, "gleam"]]},
		{"pose": "kame", "go": 0.0, "dur": 1.1, "cancel": 0.85, "gloom": 0.55, "inv": [0.0, 0.8], "ev": [[0.04, "beam", {"d": 18.0, "w": 1.1, "dmg": 170, "blunt": true, "heavy": true, "knock": 6.0, "stun": 2.0, "el": "gold", "x3": {"w": 2.0}}], [0.04, "sfx", ["iai_break", 0.9, -2.0]], [0.04, "shake", {"k": 0.9}], [0.04, "kick", {"k": 5.0}],
			[0.2, "beam", {"d": 18.0, "w": 1.1, "dmg": 55, "blunt": true, "el": "gold", "flash": 0.15, "x3": {"w": 2.0}}], [0.36, "beam", {"d": 18.0, "w": 1.1, "dmg": 55, "blunt": true, "el": "gold", "flash": 0.15, "x3": {"w": 2.0}}]]}]},
	"f-palm": {"cd": 7.0, "mp": 14, "tag": "qi", "t3": "撞到會暈眩", "seq": [
		{"anim": "palm", "dur": 0.66, "a0": 0.2, "a1": 0.32, "dmg": 30, "blunt": true, "reach": 2.0, "arc": 1.0, "lunge": 5.0, "heavy": true, "ev": [
			[0.24, "wave", {"dmg": 44, "size": 2.0, "v": 13.0, "life": 0.6, "roll": 0.0, "knock": 12.0, "blunt": true, "heavy": true, "el": "gold", "x3": {"stun": 1.8}}], [0.24, "shock", {"r": 2.0, "f": 1.0}], [0.24, "sfx", ["crash", 1.2, -5.0]]]}]},
	"f-rise": {"cd": 8.0, "mp": 16, "tag": "qi kick wind", "t3": "旋風更大更久", "seq": [
		{"anim": "axe", "dur": 0.3, "a0": 0.06, "a1": 0.18, "dmg": 26, "blunt": true, "lift": 6.0, "reach": 2.0, "arc": 1.2, "lunge": 5.0, "glow": "wind"},
		{"anim": "round", "left": true, "dur": 0.62, "a0": 0.1, "a1": 0.24, "dmg": 34, "blunt": true, "lift": 6.6, "reach": 2.2, "arc": 2.0, "lunge": 2.0, "heavy": true, "glow": "wind", "ev": [
			[0.14, "pillar", {"at": "front", "f": 1.8, "n": 1, "r": 1.5, "T": 1.4, "tick": 0.25, "warn": 0.0, "dmg": 9, "lift": 4.0, "tall": 3.6, "el": "wind", "x3": {"r": 2.3, "T": 2.2}}]]}]},
	"f-guard": {"cd": 18.0, "mp": 22, "tag": "qi", "t3": "延長到十二秒", "seq": [
		{"pose": "tense", "dur": 0.5, "cancel": 0.34, "ev": [[0.0, "sfx", ["iai_charge", 1.5, -8.0]], [0.2, "buff", {"k": "iron", "T": 8.0, "x3": {"T": 12.0}}], [0.2, "burst", {"r": 3.0, "dmg": 26, "blunt": true, "knock": 9.0, "el": "gold"}],
			[0.2, "orbit", {"n": 3, "r": 1.4, "T": 8.0, "tick": 0.6, "dmg": 9, "blunt": true, "knock": 4.0, "what": "orb", "el": "gold", "x3": {"T": 12.0}}]]}]},
	"f-heaven": {"mp": 35, "tag": "qi smash", "t3": "氣柱變成十道", "seq": [
		{"pose": "focus", "aim": "foe", "dur": 0.6, "gloom": 0.55, "inv": [0.0, 0.7], "ev": [[0.0, "sfx", ["iai_charge", 0.8]], [0.0, "circle", {"r": 3.0, "T": 1.2, "el": "gold"}], [0.3, "glow", {"n": 20, "v": 3.0}]]},
		{"anim": "stomp", "dur": 1.75, "a0": 0.2, "a1": 0.3, "dmg": 40, "blunt": true, "reach": 2.4, "arc": 3.2, "lunge": 0.0, "heavy": true, "gloom": 0.55, "inv": [0.0, 1.7], "ev": [[0.24, "burst", {"r": 4.0, "dmg": 80, "blunt": true, "lift": 6.0, "stun": 1.6, "heavy": true, "el": "gold"}], [0.24, "shake", {"k": 1.0}],
			[0.4, "pillar", {"at": "ring", "n": 7, "ring": 3.4, "r": 1.6, "T": 0.8, "tick": 0.9, "warn": 0.2, "dmg": 100, "blunt": true, "lift": 6.0, "heavy": true, "tall": 5.5, "el": "gold", "x3": {"n": 10, "ring": 4.2}}],
			[1.15, "burst", {"r": 6.0, "dmg": 200, "blunt": true, "stun": 2.8, "heavy": true, "el": "gold"}], [1.15, "sfx", ["iai_break", 0.8, 1.0]], [1.15, "shake", {"k": 1.4}]]}]},
}
