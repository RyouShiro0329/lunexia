
## 試作（可丟棄）：每種武器的技能樹與招式資料。名稱、數值、效果都是提案，還沒定案。
##
## 節點：[id, 名稱, 階段 0 初學 1 熟練 2 精通 3 大師, 橫向位置 0~4, 該階段的第幾列, 種類, 前置（學會其中一個就行）, 說明, 方向]
## 種類：a 主動、p 被動、c 核心。方向 L／R 是二選一，空的是共通。
##
## 招式：cd 冷卻、st 耐力、mp 魔力、need 需要什麼、t3 強化到第三段多了什麼、seq 依序做的動作、loop 整串重複 [一二段次數, 第三段次數]
## 動作有 anim 就是揮砍（欄位同 Weapons），有 pose 就是擺姿勢。共同欄位：
##   dur 全長、cancel 幾秒後可以接下一招、aim 出手前轉向、inv 無敵 [起, 訖]、armor 挨打不中斷、through 穿過敵人、sheathed 刀在鞘裡、
##   rep 這個動作重複 [一二段, 第三段]、ev 事件 [時間, 名稱, 參數, 最低段數]、tick 每隔幾秒做一次 [間隔, 名稱, 參數]、
##   guard 架式（counter 反擊、wall 擋、soak 吸收、spear 架槍）、hit_to 被打中跳到第幾個、miss_to 沒事發生跳到第幾個、end 做完就結束、
##   release 再按一次提早放、walk 可以走多快、gloom 四周變暗、onland 落地時的事件、x3 強化到第三段時換掉的欄位

const WEAPONS := {
	"dao": {"name": "打刀", "school": "拔刀流", "icon": "w-katana", "trees": ["dao", "mage"], "offs": ["bow", "crossbow", "dagger"], "say": "靜中求快，一刀定勝負。左手要扶刀鞘，不能拿盾。",
		"slots": ["lift", "chase", "step", "iai"], "core": "flash", "off": "bow"},
	"sword": {"name": "單手劍", "school": "盾劍流／半劍流", "icon": "w-sword", "trees": ["sword", "mage"], "offs": ["shield", "bow", "crossbow", "dagger"], "say": "拿盾就擋下再反擊，盾還能當鈍器。副手換掉盾，盾的招式就不能用。",
		"slots": ["s-bash", "s-thrust", "s-charge", "s-edge"], "core": "s-ultl", "off": "shield"},
	"greatsword": {"name": "雙手劍", "school": "雙手大劍流", "icon": "w-great", "trees": ["greatsword", "mage"], "offs": ["bow", "crossbow", "dagger"], "say": "靠重量和慣性，一劍掃一片，起手慢。",
		"slots": ["g-sweep", "g-up", "g-guard", "g-quake"], "core": "g-fall", "off": "crossbow"},
	"spear": {"name": "長槍", "school": "長槍流", "icon": "w-spear", "trees": ["spear"], "offs": ["dagger", "crossbow", "bow"], "say": "打得比劍遠。架住槍尾，讓衝過來的野獸自己撞上來。",
		"slots": ["p-flurry", "p-sweep", "p-brace", "p-vault"], "core": "p-drive", "off": "dagger"},
	"dagger": {"name": "短劍", "school": "輕劍", "icon": "w-dagger", "trees": ["dagger"], "offs": ["bow", "crossbow"], "say": "快、近、專找破綻。從背後打最痛。",
		"slots": ["k-flurry", "k-behind", "k-throw", "k-smoke"], "core": "k-hundred", "off": "bow"},
	"bow": {"name": "短弓", "school": "弓術流", "icon": "w-bow", "trees": ["bow"], "offs": ["dagger", "crossbow"], "say": "打弱點，打亂敵人的節奏。",
		"slots": ["b-charge", "b-back", "b-three", "b-bind"], "core": "b-snipe", "off": "dagger"},
	"crossbow": {"name": "輕弩", "school": "流派未定", "icon": "w-xbow", "trees": ["crossbow"], "offs": ["dagger", "bow"], "say": "一發很重，裝填慢，要先想好位置。",
		"slots": ["x-pierce", "x-burst", "x-trap", "x-load"], "core": "x-heavy", "off": "dagger"},
	"musket": {"name": "魔石步槍", "school": "隱藏武器", "icon": "w-rifle", "trees": ["musket"], "offs": ["dagger"], "say": "射程和威力都最高，後座力也大。",
		"slots": ["r-aim", "r-butt", "r-over", "r-quick"], "core": "r-snipe", "off": "dagger"},
}
const OFFS := {      # 副手鍵：只做一個基本動作就回到主武器
	"shield": {"name": "盾", "icon": "w-shield", "cd": 5.0, "say": "用盾緣撞暈眼前的敵人"},
	"bow": {"name": "短弓", "icon": "w-bow", "cd": 2.0, "say": "射一箭就收弓"},
	"crossbow": {"name": "輕弩", "icon": "w-xbow", "cd": 6.0, "say": "射一發重矢就收弩"},
	"dagger": {"name": "短劍", "icon": "w-dagger", "cd": 4.0, "say": "貼身刺一下，退開"},
}
const TIER := ["初學", "熟練", "精通", "大師"]
const TIER_COL := [Color("8fa35c"), Color("6ba3c4"), Color("cf6a5d"), Color("a886cf")]

const TREES := {
	"dao": {"name": "打刀", "sides": ["一閃：一刀定勝負", "迅雷：縮地連斬"], "gate": 3, "nodes": [
		["grip", "握刀", 0, 2, 0, "p", [], "刀握得穩，普攻傷害 +10%。", ""],
		["foot", "步法", 0, 0, 1, "p", ["grip"], "翻滾少耗三成耐力。", ""],
		["chain", "連斬", 0, 2, 1, "p", ["grip"], "普攻連段多一擊，最後一擊更重。", ""],
		["breath", "呼吸法", 0, 4, 1, "p", ["grip"], "耐力恢復快四成。", ""],
		["sweep", "掃腿", 0, 0, 2, "a", ["foot"], "低身掃一腿，把四周的敵人絆倒。", ""],
		["lift", "挑斬", 0, 2, 2, "a", ["chain"], "由下往上挑，把敵人打上半空，接著可以追擊。", ""],
		["hard", "強體", 0, 4, 2, "a", ["breath"], "繃緊肌肉站穩，兩秒半內挨打不會被打斷，傷害減半。", ""],
		["step", "縮地", 0, 1, 3, "a", ["sweep", "lift"], "蹬地衝出四公尺半，穿過敵人。推著搖桿就往那個方向。", ""],
		["parry", "見切", 0, 3, 3, "p", ["lift", "hard"], "完美格擋的時間變長。", ""],
		["stance", "拔刀架式", 1, 2, 0, "p", [], "手扶刀柄、側身蓄勢。拔刀招式傷害 +15%。", ""],
		["sheath", "快拔鞘", 1, 0, 1, "p", ["stance"], "拔刀招式的冷卻少兩成。", ""],
		["iai", "拔刀斬", 1, 2, 1, "a", ["stance"], "吐氣的瞬間拔刀，又快又深的一刀。", ""],
		["flow", "借勢", 1, 4, 1, "p", ["stance"], "完美格擋或看破之後五秒內，下一次拔刀斬不用蓄勢，傷害 +40%。", ""],
		["noto", "納刀斬", 1, 1, 2, "a", ["sheath", "iai"], "先一斬，收刀的那一聲才帶出第二段斬擊。", ""],
		["chase", "追身斬", 1, 3, 2, "a", ["iai", "flow"], "跳起來追上半空中的敵人，砍一刀再劈下來。", ""],
		["calm", "靜心", 2, 0.5, 0, "p", [], "核心技能集得快三成。", "L"],
		["tendon", "斷筋", 2, 0, 1, "a", ["calm"], "斬向腿部，敵人四秒內動作變慢。", "L"],
		["after", "後之先", 2, 1, 1, "a", ["calm"], "擺好架式等敵人出手，被打中的瞬間拔刀反擊。等不到就露出破綻。", "L"],
		["bolt", "迅雷斬", 2, 3.5, 0, "a", [], "縮地接拔刀，從八公尺外瞬間殺到。", "R"],
		["back", "回身斬", 2, 3, 1, "a", ["bolt"], "衝到敵人身後，回頭補一刀。背後傷害更高。", "R"],
		["twin", "連步", 2, 4, 1, "p", ["bolt"], "縮地的冷卻減半。", "R"],
		["flash", "一閃", 3, 0.5, 0, "c", ["tendon", "after"], "蓄滿架式，一刀穿過十公尺。收刀那一聲，線上的敵人才同時裂開。", "L"],
		["triple", "三連雷步", 3, 3.5, 0, "c", ["back", "twin"], "連續三次縮地斬，穿過整群敵人。很耗魔力。", "R"],
		["rift", "次元斬", 3, 2, 0, "c", ["stance"], "了白的核心技能，原本遊戲裡的那一招。按住蓄力，放開斬開整片範圍。", ""],
	]},
	"sword": {"name": "單手劍", "sides": ["盾劍流：攻守一體", "半劍流：放下盾破甲"], "gate": 2, "nodes": [
		["s-grip", "握劍", 0, 2, 0, "p", [], "單手也握得穩，普攻傷害 +10%。", ""],
		["s-cut", "連斬", 0, 1, 1, "p", ["s-grip"], "普攻連段多一擊。", ""],
		["s-guard", "架盾", 0, 3, 1, "p", ["s-grip"], "格擋少耗三成耐力。", ""],
		["s-thrust", "直刺", 0, 0.4, 2, "a", ["s-cut"], "踏一步，把劍筆直送出去。距離比揮砍遠。", ""],
		["s-low", "撩腿斬", 0, 1.6, 2, "a", ["s-cut"], "低身斬腿，把敵人絆倒。", ""],
		["s-bash", "盾擊", 0, 2.8, 2, "a", ["s-guard"], "用盾面猛撞，把敵人撞暈。鈍擊，頭骨再硬也沒用。", ""],
		["s-wall", "盾牆", 0, 4, 2, "a", ["s-guard"], "蹲穩立盾，三秒內正面的攻擊全部擋下。再按一次提早收。", ""],
		["s-read", "看破反擊", 1, 2, 0, "p", [], "擋下攻擊後五秒內，反擊斬馬上能用，傷害加倍。", ""],
		["s-ripo", "反擊斬", 1, 1, 1, "a", ["s-read"], "架開攻擊的瞬間回一劍，出手很快。", ""],
		["s-charge", "盾衝", 1, 3, 1, "a", ["s-read"], "舉著盾往前衝，撞開擋路的敵人，途中不會被打斷。", ""],
		["s-lunge", "踏步連刺", 1, 1, 2, "a", ["s-ripo"], "往前踏步，連刺三劍。", ""],
		["s-edge", "盾緣下砸", 1, 3, 2, "a", ["s-charge"], "用盾的邊緣砸下去，打倒地或暈眩的敵人更痛。", ""],
		["s-hold", "穩盾", 2, 0.5, 0, "p", [], "用盾的招式時不會被打斷。", "L"],
		["s-shove", "推盾斬", 2, 0, 1, "a", ["s-hold"], "用盾推開對方，露出空檔就砍。", "L"],
		["s-cover", "掩護", 2, 1, 1, "p", ["s-hold"], "隊友在身後時兩個人都少受傷。試玩版沒有隊友，先不作用。", "L"],
		["s-half", "半劍架式", 2, 3.5, 0, "p", [], "左手握住劍刃中段，把長劍當短槍用。半劍招式傷害 +15%，用的時候盾會先背到背上。", "R"],
		["s-pierce", "精準刺擊", 2, 3, 1, "a", ["s-half"], "屏住呼吸，刺進盔甲的縫隙。打正面的頭骨也不打折。", "R"],
		["s-hook", "劍柄重擊", 2, 4, 1, "a", ["s-half"], "倒過來握，拿劍柄當棍子砸。鈍擊，敵人會暈。", "R"],
		["s-ultl", "盾牆反擊", 3, 0.5, 0, "c", ["s-shove", "s-cover"], "硬吃一輪攻擊，把力道全部還回去。挨得越多，還得越重。", "L"],
		["s-ultr", "破甲穿擊", 3, 3.5, 0, "c", ["s-pierce", "s-hook"], "全身的重量壓上劍尖，連厚甲一起刺穿。", "R"],
	]},
	"greatsword": {"name": "雙手劍", "nodes": [
		["g-grip", "長柄握法", 0, 2, 0, "p", [], "兩手分得開，普攻傷害 +10%。", ""],
		["g-sweep", "迴身橫掃", 0, 1, 1, "a", ["g-grip"], "轉一整圈，把四周的敵人掃開。", ""],
		["g-up", "上撩", 0, 3, 1, "a", ["g-grip"], "從地面往上撩，把敵人整隻挑起來。", ""],
		["g-mass", "沉腰", 1, 2, 0, "p", ["g-sweep", "g-up"], "揮劍途中挨打不會被打斷。", ""],
		["g-guard", "劍身格擋", 1, 1, 1, "a", ["g-mass"], "把劍身立在身前，擋下攻擊的瞬間重劈回去。", ""],
		["g-quake", "踏地劈", 1, 3, 1, "a", ["g-mass"], "踏步劈進地面，震暈四周。", ""],
		["g-fall", "崩山", 3, 1, 0, "c", ["g-guard", "g-quake"], "高高躍起，連人帶劍砸下來。", ""],
		["g-whirl", "旋風斬", 3, 3, 0, "c", ["g-guard", "g-quake"], "帶著劍轉三秒，邊轉邊走。", ""],
	]},
	"spear": {"name": "長槍", "nodes": [
		["p-grip", "滑把", 0, 2, 0, "p", [], "槍桿在前手裡滑動，普攻傷害 +10%。", ""],
		["p-flurry", "連刺", 0, 1, 1, "a", ["p-grip"], "原地連刺五下。", ""],
		["p-sweep", "槍桿橫掃", 0, 3, 1, "a", ["p-grip"], "用槍桿橫掃，把靠近的敵人打退、打暈。", ""],
		["p-reach", "長兵", 1, 2, 0, "p", ["p-flurry", "p-sweep"], "普攻打得更遠。", ""],
		["p-brace", "架槍", 1, 1, 1, "a", ["p-reach"], "槍尾抵地。衝過來的敵人會自己撞上槍尖。", ""],
		["p-vault", "撐竿跳刺", 1, 3, 1, "a", ["p-reach"], "撐著槍桿躍起，從上面刺下來。", ""],
		["p-drive", "貫穿突進", 3, 1, 0, "c", ["p-brace", "p-vault"], "挺槍直衝十一公尺，路上的全部貫穿。", ""],
		["p-recoil", "架槍反衝", 3, 3, 0, "c", ["p-brace", "p-vault"], "架槍硬接一輪，再把力道一口氣刺回去。", ""],
	]},
	"dagger": {"name": "短劍", "nodes": [
		["k-light", "輕手", 0, 2, 0, "p", [], "普攻傷害 +10%。", ""],
		["k-flurry", "貼身三連", 0, 1, 1, "a", ["k-light"], "貼上去連割三刀。", ""],
		["k-throw", "擲短劍", 0, 3, 1, "a", ["k-light"], "把備用的短劍丟出去，中的敵人會變慢。", ""],
		["k-behind", "繞背刺", 1, 1, 0, "a", ["k-flurry"], "閃到背後刺一刀，背刺倍率最高的一招。", ""],
		["k-smoke", "煙霧脫身", 1, 3, 0, "a", ["k-throw"], "丟下煙霧往後翻，煙裡的敵人看不清楚。", ""],
		["k-hundred", "百刺", 3, 2, 0, "c", ["k-behind", "k-smoke"], "貼身連刺十二下，最後迴身一斬。", ""],
	]},
	"bow": {"name": "短弓", "nodes": [
		["b-hand", "穩弓", 0, 2, 0, "p", [], "拉弓快四分之一。", ""],
		["b-charge", "蓄力箭", 0, 1, 1, "a", ["b-hand"], "拉滿再放，會貫穿敵人，頭骨也擋不住。", ""],
		["b-back", "後躍射", 0, 3, 1, "a", ["b-hand"], "往後跳開，半空中射一箭。", ""],
		["b-eye", "鷹眼", 1, 2, 0, "p", ["b-charge", "b-back"], "箭的傷害 +10%。", ""],
		["b-three", "三連箭", 1, 1, 1, "a", ["b-eye"], "連放三箭。", ""],
		["b-bind", "束縛箭", 1, 3, 1, "a", ["b-eye"], "把敵人釘在原地三秒半。", ""],
		["b-snipe", "弱點狙擊", 3, 1, 0, "c", ["b-three", "b-bind"], "屏息瞄準，一箭射穿弱點。", ""],
		["b-rain", "連珠箭", 3, 3, 0, "c", ["b-three", "b-bind"], "兩秒內連射十五箭，可以邊走邊射。", ""],
	]},
	"crossbow": {"name": "輕弩", "nodes": [
		["x-crank", "快絞盤", 0, 2, 0, "p", [], "上弦快四分之一。", ""],
		["x-pierce", "穿甲矢", 0, 1, 1, "a", ["x-crank"], "貫穿兩隻，頭骨也擋不住。不用裝填。", ""],
		["x-trap", "絆索", 0, 3, 1, "a", ["x-crank"], "在腳前拉一條絆索，踩到的敵人摔倒。", ""],
		["x-steady", "穩固架射", 1, 2, 0, "p", ["x-pierce", "x-trap"], "弩矢的傷害 +10%。", ""],
		["x-burst", "爆裂矢", 1, 1, 1, "a", ["x-steady"], "命中後爆開，震暈附近的敵人。", ""],
		["x-load", "快速上弦", 1, 3, 1, "a", ["x-steady"], "立刻上好弦，接下來三發都不用裝填。", ""],
		["x-heavy", "重矢貫穿", 3, 1, 0, "c", ["x-burst", "x-load"], "換上最重的弩矢，一整排貫穿。", ""],
		["x-chain", "連環陷阱", 3, 3, 0, "c", ["x-burst", "x-load"], "在敵人四周布下六個爆裂陷阱，一個接一個引爆。", ""],
	]},
	"musket": {"name": "魔石步槍", "nodes": [
		["r-stock", "抵肩", 0, 2, 0, "p", [], "裝填快四分之一。", ""],
		["r-aim", "架槍射擊", 0, 1, 1, "a", ["r-stock"], "跪姿瞄準，威力是一般射擊的一倍半以上。", ""],
		["r-butt", "槍托擊", 0, 3, 1, "a", ["r-stock"], "倒轉槍身，用槍托把靠近的敵人砸暈。", ""],
		["r-quick", "快速裝填", 1, 1, 0, "a", ["r-aim"], "立刻裝好，接下來兩發都不用裝填。", ""],
		["r-over", "過載彈", 1, 3, 0, "a", ["r-butt"], "魔石過載，命中後炸開。後座力會把自己推退。", ""],
		["r-snipe", "過載狙擊", 3, 2, 0, "c", ["r-quick", "r-over"], "把魔石催到極限，一道光貫穿三十公尺。", ""],
	]},
	"mage": {"name": "魔劍士", "nodes": [
		["m-sense", "感應", 0, 2, 0, "p", [], "魔力恢復快五成。", ""],
		["m-edge", "附刃", 0, 2, 1, "a", ["m-sense"], "魔力附在刃上八秒，每刀多帶魔法傷害，連段最後一刀放出劍氣。", ""],
		["m-half", "弦月", 1, 1, 0, "a", ["m-edge"], "橫斬放出一道大月牙，貫穿整排敵人。", ""],
		["m-claw", "爪月", 1, 3, 0, "a", ["m-edge"], "劈出三道直立的月牙，像爪痕一樣張開。", ""],
		["m-flow", "聚魔", 1, 2, 1, "p", ["m-half", "m-claw"], "劍氣傷害 +15%。", ""],
		["m-gale", "旋嵐", 2, 1, 0, "a", ["m-flow"], "捲起一道旋風往前走，把敵人吸進去慢慢割。", ""],
		["m-leap", "躍月", 2, 3, 0, "a", ["m-flow"], "躍上半空，交叉斬出兩道月牙，再劈落地面。", ""],
		["m-moon", "月下", 3, 2, 0, "c", ["m-gale", "m-leap"], "浮上半空，月亮升起，劍氣如雨落下，最後一斬收尾。", ""],
	]},
}

const ARTS := {
	# ---------- 打刀 ----------
	"sweep": {"cd": 6.0, "st": 10, "t3": "倒地時間加倍", "seq": [{"pose": "kick", "dur": 0.62, "cancel": 0.46, "ev": [[0.12, "sfx", ["swing", 0.75]], [0.2, "hit", {"r": 2.2, "dmg": 22, "blunt": true, "stun": 1.4, "top": 1.2, "x3": {"stun": 2.8}}], [0.2, "dust", {"n": 8}]]}]},
	"lift": {"cd": 5.0, "st": 14, "t3": "範圍變大，一次挑起一群", "seq": [{"anim": "up", "dur": 0.62, "a0": 0.2, "a1": 0.34, "dmg": 32, "reach": 2.2, "arc": 1.0, "lunge": 4.0, "lift": 6.2, "x3": {"arc": 2.6, "reach": 2.8}}]},
	"hard": {"cd": 12.0, "st": 8, "t3": "延長到四秒", "seq": [{"pose": "tense", "dur": 0.34, "cancel": 0.2, "ev": [[0.1, "buff", {"k": "hard", "T": 2.6, "x3": {"T": 4.2}}], [0.1, "shock", {"r": 1.4}], [0.1, "sfx", ["block", 0.7]]]}]},
	"step": {"cd": 4.0, "st": 10, "t3": "衝得更遠：六公尺半", "seq": [{"pose": "dash", "dur": 0.24, "cancel": 0.15, "through": true, "inv": [0.0, 0.26], "ev": [[0.0, "dash", {"d": 4.6, "T": 0.14, "to": "stick", "x3": {"d": 6.6}}]]}]},
	"iai": {"cd": 6.0, "st": 14, "iai": true, "t3": "刀光更長，打得到四公尺", "seq": [{"pose": "stance", "sheathed": true, "dur": 0.2, "ev": [[0.0, "sfx", ["iai_slide", 1.3, -8.0]]]},
		{"anim": "dash", "dur": 0.66, "a0": 0.1, "a1": 0.24, "dmg": 62, "reach": 2.8, "arc": 1.7, "lunge": 10.0, "heavy": true, "ev": [[0.12, "slash", {"r": 2.6}]], "x3": {"reach": 4.0}}]},
	"noto": {"cd": 5.0, "st": 12, "iai": true, "t3": "收刀再多一段斬擊", "seq": [{"anim": "l2", "dur": 0.4, "a0": 0.12, "a1": 0.24, "dmg": 24, "reach": 2.2, "arc": 1.3, "lunge": 4.0},
		{"pose": "noto", "dur": 0.7, "cancel": 0.5, "ev": [[0.0, "sfx", ["iai_slide", 1.2, -6.0]], [0.3, "sfx", ["iai_click"]], [0.33, "cuts", {"r": 3.2, "dmg": 40, "heavy": true}], [0.48, "cuts", {"r": 3.6, "dmg": 34, "heavy": true}, 3]]}]},
	"chase": {"cd": 7.0, "st": 16, "t3": "落地帶震波，把敵人震暈", "seq": [{"pose": "leap", "dur": 0.46, "aim": "foe", "inv": [0.0, 0.25], "ev": [[0.0, "leap", {"v": 6.8, "d": 7.0, "T": 0.36}], [0.24, "sfx", ["swing", 1.1]], [0.3, "hit", {"r": 2.6, "arc": 1.7, "dmg": 30, "top": 3.4}], [0.3, "slash", {"r": 2.2, "y": 0.4}]]},
		{"anim": "plunge", "dur": 0.62, "a0": 0.12, "a1": 0.3, "dmg": 44, "reach": 2.3, "arc": 3.2, "heavy": true, "x3": {"stun": 1.6, "reach": 3.2}}]},
	"tendon": {"cd": 9.0, "st": 12, "t3": "緩慢延長到七秒", "seq": [{"anim": "sweep", "low": true, "dur": 0.72, "a0": 0.26, "a1": 0.4, "dmg": 32, "reach": 2.4, "arc": 1.6, "lunge": 3.5, "slow": 4.0, "skull": 1.0, "x3": {"slow": 7.0, "reach": 2.9}}]},
	"after": {"cd": 10.0, "st": 8, "iai": true, "t3": "架式撐得更久：一秒半", "seq": [{"pose": "stance", "sheathed": true, "dur": 0.95, "guard": "counter", "round": true, "hit_to": 2, "miss_to": 1, "x3": {"dur": 1.5}}, {"pose": "stance", "sheathed": true, "dur": 0.35, "end": true},
		{"anim": "dash", "dur": 0.72, "a0": 0.08, "a1": 0.24, "dmg": 110, "reach": 3.2, "arc": 2.0, "lunge": 8.0, "heavy": true, "stun": 1.8, "counter": true, "inv": [0.0, 0.5], "ev": [[0.0, "sfx", ["iai_go", 1.0, -4.0]], [0.1, "slash", {"r": 3.0}]]}]},
	"bolt": {"cd": 9.0, "cd3": 5.5, "st": 16, "iai": true, "t3": "冷卻縮短到五秒半", "seq": [{"pose": "dash", "dur": 0.2, "through": true, "aim": "foe", "inv": [0.0, 0.25], "ev": [[0.0, "dash", {"d": 8.5, "T": 0.17, "to": "foe", "bolt": true}]]},
		{"anim": "dash", "dur": 0.6, "a0": 0.07, "a1": 0.2, "dmg": 58, "reach": 2.7, "arc": 1.8, "lunge": 4.0, "heavy": true, "ev": [[0.08, "slash", {"r": 2.4}]]}]},
	"back": {"cd": 8.0, "st": 14, "t3": "命中會暈眩", "seq": [{"pose": "dash", "dur": 0.2, "through": true, "aim": "foe", "inv": [0.0, 0.25], "ev": [[0.0, "dash", {"d": 7.5, "T": 0.16, "to": "behind"}]]},
		{"anim": "dash", "aim": "foe", "dur": 0.6, "a0": 0.12, "a1": 0.26, "dmg": 52, "back": 1.8, "reach": 2.7, "arc": 1.8, "lunge": 3.0, "heavy": true, "x3": {"stun": 1.8}}]},
	"flash": {"core": true, "iai": true, "t3": "穿得更遠：十四公尺", "seq": [{"pose": "stance", "sheathed": true, "aim": "foe", "dur": 0.7, "gloom": 0.55, "inv": [0.0, 0.7], "ev": [[0.0, "sfx", ["iai_charge", 1.0]], [0.55, "gleam"]]},
		{"pose": "dash", "dur": 0.16, "through": true, "gloom": 0.7, "inv": [0.0, 0.2], "ev": [[0.0, "sfx", ["iai_go"]], [0.0, "mark"], [0.0, "dash", {"d": 10.0, "T": 0.1, "to": "line", "x3": {"d": 14.0}}], [0.12, "trace"]]},
		{"pose": "noto", "dur": 1.2, "cancel": 0.85, "gloom": 0.6, "inv": [0.0, 0.8], "ev": [[0.05, "sfx", ["iai_slide"]], [0.55, "sfx", ["iai_click"]], [0.62, "line", {"w": 2.0, "dmg": 240, "heavy": true, "stun": 2.2, "cool": true}], [0.62, "sfx", ["iai_break", 1.0, -3.0]], [0.62, "shake", {"k": 0.9}]]}]},
	"triple": {"core": true, "mp": 30, "loop": [3, 4], "t3": "多一次：四連", "seq": [{"pose": "dash", "dur": 0.17, "through": true, "aim": "next", "gloom": 0.35, "inv": [0.0, 0.5], "ev": [[0.0, "dash", {"d": 11.0, "T": 0.14, "to": "foe", "bolt": true}]]},
		{"anim": "dash", "dur": 0.34, "a0": 0.05, "a1": 0.18, "dmg": 82, "reach": 2.9, "arc": 2.0, "lunge": 6.0, "heavy": true, "inv": [0.0, 0.34], "ev": [[0.06, "slash", {"r": 2.8}]]}]},
	"rift": {"core": true, "rift": true, "t3": "", "seq": []},
	# ---------- 單手劍（need shield 是盾的招式，都算鈍擊） ----------
	"s-thrust": {"cd": 4.0, "st": 12, "t3": "刺得穿頭骨，並打斷敵人", "seq": [{"anim": "stab", "dur": 0.62, "a0": 0.2, "a1": 0.32, "dmg": 42, "reach": 2.9, "arc": 0.36, "lunge": 7.0, "x3": {"skull": 1.0, "heavy": true}}]},
	"s-low": {"cd": 6.0, "st": 12, "t3": "倒地時間加倍", "seq": [{"anim": "sweep", "low": true, "dur": 0.7, "a0": 0.26, "a1": 0.4, "dmg": 28, "reach": 2.2, "arc": 1.7, "lunge": 3.0, "skull": 1.0, "stun": 1.3, "x3": {"stun": 2.6}}]},
	"s-bash": {"cd": 7.0, "st": 12, "need": "shield", "t3": "橫掃一片，並把敵人撞退", "seq": [{"anim": "bash", "dur": 0.55, "a0": 0.14, "a1": 0.28, "dmg": 26, "blunt": true, "stun": 2.2, "reach": 2.1, "arc": 1.2, "lunge": 7.0, "x3": {"arc": 2.6, "reach": 2.6, "knock": 5.0}}]},
	"s-wall": {"cd": 10.0, "st": 6, "need": "shield", "t3": "擋下時把敵人彈開並反傷", "seq": [{"pose": "wall", "dur": 3.0, "cancel": 0.3, "guard": "wall", "release": true, "walk": 1.2, "end": true, "x3": {"reflect": 26.0}}]},
	"s-ripo": {"cd": 5.0, "st": 8, "t3": "接在格擋後面會把敵人打暈", "seq": [{"anim": "l2", "dur": 0.44, "a0": 0.1, "a1": 0.22, "dmg": 38, "reach": 2.3, "arc": 1.3, "lunge": 4.5, "ripo": true, "x3": {"ripo_stun": 1.8}}]},
	"s-charge": {"cd": 8.0, "st": 16, "need": "shield", "t3": "撞到會長時間暈眩", "seq": [{"anim": "bash", "dur": 0.9, "a0": 0.12, "a1": 0.62, "dmg": 30, "blunt": true, "stun": 1.0, "reach": 1.8, "arc": 1.3, "lunge": 15.0, "knock": 8.0, "armor": true, "trail": true, "x3": {"stun": 2.8}}]},
	"s-lunge": {"cd": 6.0, "st": 14, "t3": "連刺五劍", "seq": [{"anim": "stab", "dur": 0.29, "a0": 0.1, "a1": 0.18, "dmg": 20, "reach": 2.7, "arc": 0.42, "lunge": 6.0, "skull": 0.8, "rep": [2, 4]}, {"anim": "stab", "dur": 0.55, "a0": 0.15, "a1": 0.26, "dmg": 34, "reach": 2.9, "arc": 0.42, "lunge": 8.0, "skull": 0.8, "heavy": true}]},
	"s-edge": {"cd": 7.0, "st": 14, "need": "shield", "t3": "砸出震波，四周一起暈", "seq": [{"anim": "edge", "dur": 0.72, "a0": 0.28, "a1": 0.4, "dmg": 46, "blunt": true, "reach": 1.9, "arc": 0.9, "lunge": 4.0, "heavy": true, "vs": 1.6, "ev": [[0.3, "dust", {"n": 8, "f": 1.2}]], "x3": {"quake": true, "stun": 1.4, "reach": 2.8, "arc": 3.2}}]},
	"s-shove": {"cd": 6.0, "st": 14, "need": "shield", "t3": "第二劍把敵人挑上半空", "seq": [{"anim": "bash", "dur": 0.36, "a0": 0.1, "a1": 0.2, "dmg": 14, "blunt": true, "stun": 1.2, "reach": 2.0, "arc": 1.3, "lunge": 7.0}, {"anim": "l1", "dur": 0.6, "a0": 0.16, "a1": 0.3, "dmg": 52, "heavy": true, "reach": 2.3, "arc": 1.2, "lunge": 3.0, "x3": {"lift": 6.0}}]},
	"s-pierce": {"cd": 8.0, "st": 16, "half": true, "t3": "刺中會暈眩", "seq": [{"pose": "half", "half": true, "dur": 0.3}, {"anim": "half", "half": true, "dur": 0.7, "a0": 0.14, "a1": 0.26, "dmg": 80, "reach": 2.6, "arc": 0.32, "lunge": 8.0, "skull": 1.2, "heavy": true, "x3": {"stun": 1.6}}]},
	"s-hook": {"cd": 9.0, "st": 16, "half": true, "t3": "砸出震波，打到一片", "seq": [{"anim": "hv", "flip": true, "half": true, "dur": 0.85, "a0": 0.36, "a1": 0.5, "dmg": 50, "blunt": true, "stun": 2.6, "reach": 2.0, "arc": 0.8, "lunge": 4.0, "heavy": true, "x3": {"quake": true, "reach": 2.8, "arc": 2.4}}]},
	"s-ultl": {"core": true, "need": "shield", "t3": "可以吸收更久：將近三秒", "seq": [{"pose": "wall", "dur": 1.8, "guard": "soak", "round": true, "release": true, "gloom": 0.35, "x3": {"dur": 2.8}},
		{"anim": "bash", "dur": 0.95, "a0": 0.12, "a1": 0.3, "dmg": 30, "blunt": true, "reach": 2.2, "arc": 1.4, "lunge": 8.0, "inv": [0.0, 0.7], "ev": [[0.14, "burst", {"r": 5.5, "dmg": 200, "soak": 2.5, "blunt": true, "stun": 2.8, "knock": 9.0, "heavy": true}]]}]},
	"s-ultr": {"core": true, "half": true, "t3": "衝得更遠，整排貫穿", "seq": [{"pose": "half", "half": true, "aim": "foe", "dur": 0.6, "gloom": 0.5, "inv": [0.0, 0.6], "ev": [[0.0, "sfx", ["iai_charge", 1.2, -6.0]], [0.5, "gleam"]]},
		{"anim": "half", "half": true, "through": true, "dur": 1.0, "a0": 0.1, "a1": 0.42, "dmg": 250, "reach": 2.8, "arc": 0.6, "lunge": 28.0, "skull": 1.3, "heavy": true, "stun": 2.4, "inv": [0.0, 0.6], "trail": true, "ev": [[0.05, "sfx", ["iai_go", 0.9]], [0.1, "shake", {"k": 0.7}]], "x3": {"lunge": 42.0}}]},
	# ---------- 雙手劍 ----------
	"g-sweep": {"cd": 7.0, "st": 20, "t3": "多轉一圈", "seq": [{"anim": "l3", "dur": 0.92, "a0": 0.3, "a1": 0.56, "dmg": 64, "reach": 3.1, "arc": 3.2, "lunge": 3.0, "heavy": true, "knock": 5.0, "rep": [1, 2], "ev": [[0.34, "slash", {"r": 3.0}]]}]},
	"g-up": {"cd": 6.0, "st": 18, "t3": "範圍變大，一次挑起一群", "seq": [{"anim": "up", "dur": 0.85, "a0": 0.3, "a1": 0.46, "dmg": 58, "reach": 2.9, "arc": 1.1, "lunge": 4.5, "lift": 7.4, "heavy": true, "x3": {"arc": 2.6}}]},
	"g-guard": {"cd": 9.0, "st": 10, "t3": "架式撐得更久：兩秒", "seq": [{"pose": "guard", "dur": 1.3, "guard": "counter", "hit_to": 1, "end": true, "walk": 1.4, "x3": {"dur": 2.0}}, {"anim": "hv", "dur": 0.9, "a0": 0.18, "a1": 0.34, "dmg": 125, "reach": 3.0, "arc": 0.9, "lunge": 6.0, "heavy": true, "stun": 1.8, "counter": true, "inv": [0.0, 0.5]}]},
	"g-quake": {"cd": 8.0, "st": 22, "t3": "裂痕往前竄，連震三次", "seq": [{"anim": "hv", "dur": 1.1, "a0": 0.46, "a1": 0.62, "dmg": 84, "reach": 2.9, "arc": 1.9, "lunge": 4.5, "heavy": true, "stun": 1.8, "quake": true, "ev": [[0.5, "shock", {"r": 3.4}], [0.62, "burst", {"f": 3.6, "r": 2.2, "dmg": 44, "stun": 1.6, "heavy": true}, 3], [0.76, "burst", {"f": 6.2, "r": 2.2, "dmg": 44, "stun": 1.6, "heavy": true}, 3]]}]},
	"g-fall": {"core": true, "t3": "震波更大：七公尺半", "seq": [{"pose": "leap", "dur": 0.66, "aim": "foe", "gloom": 0.4, "inv": [0.0, 0.7], "ev": [[0.0, "leap", {"v": 10.0, "d": 9.0, "T": 0.62}], [0.0, "sfx", ["jump", 0.6]]]},
		{"anim": "plunge", "dur": 1.25, "a0": 0.12, "a1": 0.3, "dmg": 120, "reach": 3.0, "arc": 3.2, "heavy": true, "inv": [0.0, 0.8], "onland": [["burst", {"r": 5.5, "dmg": 150, "stun": 2.8, "lift": 5.0, "heavy": true, "x3": {"r": 7.5}}], ["sfx", ["crash", 0.7, 3.0]], ["shake", {"k": 1.2}]]}]},
	"g-whirl": {"core": true, "t3": "會把敵人往裡面吸", "seq": [{"pose": "whirl", "dur": 3.2, "walk": 4.4, "armor": true, "tick": [0.2, "hit", {"r": 3.2, "dmg": 28, "x3": {"knock": -4.0}}], "tick2": [0.24, "sfx", ["swing", 0.7]]}]},
	# ---------- 長槍 ----------
	"p-flurry": {"cd": 5.0, "st": 14, "t3": "連刺八下", "seq": [{"anim": "stab", "dur": 0.19, "a0": 0.07, "a1": 0.13, "dmg": 15, "reach": 3.5, "arc": 0.36, "lunge": 2.4, "skull": 0.75, "rep": [4, 7]}, {"anim": "stab", "dur": 0.5, "a0": 0.16, "a1": 0.26, "dmg": 30, "reach": 3.7, "arc": 0.36, "lunge": 6.0, "skull": 0.75, "heavy": true}]},
	"p-sweep": {"cd": 7.0, "st": 16, "t3": "掃過整圈，暈更久", "seq": [{"anim": "sweep", "dur": 0.85, "a0": 0.3, "a1": 0.46, "dmg": 38, "blunt": true, "stun": 1.3, "reach": 3.2, "arc": 2.0, "lunge": 2.0, "knock": 6.0, "x3": {"stun": 2.6, "arc": 3.2}}]},
	"p-brace": {"cd": 8.0, "st": 8, "t3": "可以架得更久：三秒半", "seq": [{"pose": "brace", "dur": 2.2, "cancel": 0.35, "guard": "spear", "release": true, "end": true, "x3": {"dur": 3.5}}]},
	"p-vault": {"cd": 7.0, "st": 18, "t3": "跳得更遠，落地震暈四周", "seq": [{"pose": "vault", "dur": 0.5, "aim": "foe", "inv": [0.0, 0.35], "ev": [[0.0, "leap", {"v": 8.4, "d": 7.0, "T": 0.5, "x3": {"d": 10.0}}]]}, {"anim": "plunge", "dur": 0.7, "a0": 0.12, "a1": 0.3, "dmg": 74, "reach": 2.5, "arc": 3.2, "heavy": true, "skull": 1.0, "x3": {"stun": 1.8, "reach": 3.4}}]},
	"p-drive": {"core": true, "t3": "衝得更遠：十五公尺", "seq": [{"pose": "brace", "aim": "foe", "dur": 0.55, "gloom": 0.5, "inv": [0.0, 0.6], "ev": [[0.0, "sfx", ["iai_charge", 1.2, -6.0]], [0.45, "gleam"]]},
		{"pose": "lance", "dur": 0.42, "through": true, "gloom": 0.4, "inv": [0.0, 0.6], "ev": [[0.0, "sfx", ["iai_go", 0.8]], [0.0, "mark"], [0.0, "dash", {"d": 11.0, "T": 0.32, "to": "line", "x3": {"d": 15.0}, "cut": {"dmg": 250, "heavy": true, "skull": 1.2, "stun": 2.4, "knock": 6.0}}], [0.34, "trace"], [0.36, "shake", {"k": 0.8}]]}, {"pose": "lance", "dur": 0.3}]},
	"p-recoil": {"core": true, "t3": "可以吸收更久", "seq": [{"pose": "brace", "dur": 1.7, "guard": "soak", "round": true, "release": true, "gloom": 0.35, "x3": {"dur": 2.8}}, {"anim": "stab", "dur": 0.9, "a0": 0.12, "a1": 0.34, "dmg": 160, "soak": 3.0, "reach": 4.2, "arc": 0.7, "lunge": 18.0, "skull": 1.2, "heavy": true, "stun": 2.6, "inv": [0.0, 0.6], "trail": true, "ev": [[0.06, "sfx", ["iai_go", 0.9]], [0.14, "shake", {"k": 0.8}]]}]},
	# ---------- 短劍 ----------
	"k-flurry": {"cd": 4.0, "st": 10, "t3": "最後一刀把敵人打暈", "seq": [{"anim": "l1", "dur": 0.2, "a0": 0.06, "a1": 0.14, "dmg": 16, "reach": 1.7, "arc": 1.1, "lunge": 5.0}, {"anim": "l2", "dur": 0.2, "a0": 0.06, "a1": 0.14, "dmg": 16, "reach": 1.7, "arc": 1.1, "lunge": 4.0}, {"anim": "l3", "dur": 0.46, "a0": 0.12, "a1": 0.26, "dmg": 30, "reach": 1.9, "arc": 2.2, "lunge": 4.0, "heavy": true, "x3": {"stun": 1.6}}]},
	"k-behind": {"cd": 7.0, "st": 14, "t3": "刺中會變慢六秒", "seq": [{"pose": "dash", "dur": 0.18, "through": true, "aim": "foe", "inv": [0.0, 0.3], "ev": [[0.0, "dash", {"d": 7.0, "T": 0.14, "to": "behind"}]]}, {"anim": "stab", "aim": "foe", "dur": 0.5, "a0": 0.12, "a1": 0.24, "dmg": 48, "back": 2.4, "reach": 2.1, "arc": 0.7, "lunge": 4.0, "heavy": true, "x3": {"slow": 6.0}}]},
	"k-throw": {"cd": 5.0, "st": 8, "t3": "一次丟三把", "seq": [{"pose": "throw", "aim": "foe", "dur": 0.42, "cancel": 0.3, "ev": [[0.16, "sfx", ["swing", 1.4]], [0.18, "fire", {"proj": "dagger", "dmg": 32, "speed": 34.0, "slow": 2.5, "x3": {"n": 3, "fan": 0.2}}]]}]},
	"k-smoke": {"cd": 12.0, "st": 10, "t3": "煙裡的敵人暈更久", "seq": [{"pose": "flip", "dur": 0.56, "cancel": 0.5, "inv": [0.0, 0.5], "ev": [[0.0, "smoke"], [0.0, "hit", {"r": 3.0, "dmg": 6, "blunt": true, "stun": 1.6, "x3": {"stun": 3.2}}], [0.0, "leap", {"v": 5.4, "d": 4.8, "T": 0.5, "to": "back"}]]}]},
	"k-hundred": {"core": true, "t3": "連刺十八下", "seq": [{"pose": "dash", "dur": 0.16, "aim": "foe", "gloom": 0.35, "inv": [0.0, 0.4], "ev": [[0.0, "dash", {"d": 8.0, "T": 0.13, "to": "foe"}]]}, {"anim": "stab", "dur": 0.1, "a0": 0.03, "a1": 0.07, "dmg": 14, "reach": 2.2, "arc": 0.7, "lunge": 2.0, "skull": 0.9, "inv": [0.0, 0.12], "rep": [12, 18]}, {"anim": "l3", "dur": 0.6, "a0": 0.18, "a1": 0.34, "dmg": 80, "reach": 2.4, "arc": 3.2, "lunge": 4.0, "heavy": true, "stun": 2.2, "ev": [[0.2, "slash", {"r": 2.2}]]}]},
	# ---------- 短弓 ----------
	"b-charge": {"cd": 6.0, "st": 12, "t3": "貫穿更多，傷害更高", "seq": [{"pose": "bow", "dur": 0.74, "draw": 0.5, "ev": [[0.0, "sfx", ["bow_draw", 1.3]], [0.58, "fire", {"dmg": 95, "speed": 56.0, "pierce": 2, "skull": 1.0, "glow": "gold", "heavy": true, "x3": {"pierce": 8, "dmg": 120}}]]}]},
	"b-back": {"cd": 7.0, "st": 12, "t3": "一次射三箭", "seq": [{"pose": "hop", "draw": 0.24, "dur": 0.56, "cancel": 0.44, "inv": [0.0, 0.4], "ev": [[0.0, "leap", {"v": 5.6, "d": 5.0, "T": 0.5, "to": "back"}], [0.3, "fire", {"dmg": 36, "speed": 44.0, "x3": {"n": 3, "fan": 0.14}}]]}]},
	"b-three": {"cd": 6.0, "st": 14, "t3": "連放五箭", "seq": [{"pose": "bow", "draw": 0.1, "dur": 0.6, "walk": 1.4, "ev": [[0.16, "fire", {"dmg": 28, "speed": 46.0}], [0.3, "fire", {"dmg": 28, "speed": 46.0}], [0.44, "fire", {"dmg": 28, "speed": 46.0}], [0.58, "fire", {"dmg": 28, "speed": 46.0}, 3], [0.72, "fire", {"dmg": 28, "speed": 46.0}, 3]], "x3": {"dur": 0.88}}]},
	"b-bind": {"cd": 10.0, "st": 10, "t3": "附近的敵人一起被困住", "seq": [{"pose": "bow", "draw": 0.24, "dur": 0.44, "ev": [[0.32, "fire", {"dmg": 18, "speed": 46.0, "root": 3.6, "glow": "green", "x3": {"spread": 3.0}}]]}]},
	"b-snipe": {"core": true, "t3": "貫穿一整排", "seq": [{"pose": "bow", "draw": 0.95, "dur": 1.3, "gloom": 0.6, "inv": [0.0, 1.3], "ev": [[0.0, "sfx", ["iai_charge", 1.2, -8.0]], [1.0, "gleam"], [1.12, "fire", {"dmg": 280, "speed": 110.0, "pierce": 1, "skull": 1.3, "glow": "gold", "heavy": true, "stun": 2.4, "x3": {"pierce": 9}}], [1.12, "sfx", ["iai_go", 1.2, -4.0]], [1.12, "shake", {"k": 0.7}]]}]},
	"b-rain": {"core": true, "t3": "射得更久：三秒", "seq": [{"pose": "bow", "draw": 0.08, "dur": 2.1, "walk": 2.6, "armor": true, "x3": {"dur": 3.1}, "tick": [0.135, "fire", {"dmg": 20, "speed": 48.0, "jit": 0.035, "glow": "gold"}]}]},
	# ---------- 輕弩 ----------
	"x-pierce": {"cd": 6.0, "st": 8, "t3": "貫穿六隻", "seq": [{"pose": "gun", "dur": 0.34, "ev": [[0.16, "fire", {"dmg": 84, "speed": 62.0, "pierce": 1, "skull": 1.0, "heavy": true, "x3": {"pierce": 5}}]]}]},
	"x-burst": {"cd": 8.0, "st": 8, "t3": "爆炸範圍更大", "seq": [{"pose": "gun", "dur": 0.4, "ev": [[0.18, "fire", {"dmg": 24, "speed": 46.0, "glow": "fire", "boom": {"r": 3.0, "dmg": 64, "stun": 1.6, "heavy": true, "fire": true}, "x3": {"boom": {"r": 4.4, "dmg": 80, "stun": 2.0, "heavy": true, "fire": true}}}]]}]},
	"x-trap": {"cd": 5.0, "st": 6, "t3": "絆倒後再困住三秒", "seq": [{"pose": "plant", "dur": 0.6, "ev": [[0.4, "trap", {"f": 1.5, "r": 1.3, "dmg": 24, "stun": 3.0, "x3": {"root": 6.0}}]]}]},
	"x-load": {"cd": 14.0, "st": 4, "t3": "六發都不用裝填", "seq": [{"pose": "gun", "dur": 0.26, "cancel": 0.12, "ev": [[0.06, "buff", {"k": "quick", "T": 3.0, "x3": {"T": 6.0}}], [0.06, "sfx", ["xbow_lock"]]]}]},
	"x-heavy": {"core": true, "t3": "傷害再加三成", "seq": [{"pose": "gun", "kneel": true, "dur": 1.2, "gloom": 0.5, "inv": [0.0, 1.0], "ev": [[0.0, "sfx", ["xbow_load", 1.4]], [0.75, "gleam"], [0.85, "fire", {"dmg": 260, "speed": 100.0, "pierce": 12, "skull": 1.2, "heavy": true, "stun": 2.4, "knock": 9.0, "glow": "gold", "x3": {"dmg": 340}}], [0.85, "kick", {"k": 6.0}], [0.85, "shake", {"k": 0.7}]]}]},
	"x-chain": {"core": true, "t3": "八個陷阱", "seq": [{"pose": "plant", "aim": "foe", "dur": 0.7, "inv": [0.0, 0.6], "ev": [[0.3, "mines", {"n": 6, "ring": 2.6, "r": 2.6, "dmg": 50, "stun": 2.0, "heavy": true, "fire": true, "x3": {"n": 8}}]]}]},
	# ---------- 魔石步槍 ----------
	"r-aim": {"cd": 9.0, "st": 10, "t3": "貫穿五隻", "seq": [{"pose": "gun", "kneel": true, "dur": 0.95, "ev": [[0.7, "fire", {"dmg": 155, "speed": 160.0, "pierce": 1, "heavy": true, "x3": {"pierce": 4}}], [0.7, "kick", {"k": 3.0}]]}]},
	"r-butt": {"cd": 6.0, "st": 12, "t3": "砸出震波，打到一片", "seq": [{"anim": "hv", "flip": true, "dur": 0.72, "a0": 0.26, "a1": 0.38, "dmg": 32, "blunt": true, "stun": 2.4, "reach": 2.0, "arc": 0.9, "lunge": 6.0, "knock": 4.0, "x3": {"quake": true, "reach": 2.8, "arc": 2.6}}]},
	"r-quick": {"cd": 14.0, "st": 4, "t3": "四發都不用裝填", "seq": [{"pose": "gun", "dur": 0.26, "cancel": 0.12, "ev": [[0.06, "buff", {"k": "quick", "T": 2.0, "x3": {"T": 4.0}}], [0.06, "sfx", ["reload"]]]}]},
	"r-over": {"cd": 10.0, "st": 12, "t3": "爆炸範圍更大", "seq": [{"pose": "gun", "dur": 0.5, "ev": [[0.22, "fire", {"dmg": 70, "speed": 130.0, "heavy": true, "glow": "blue", "boom": {"r": 2.8, "dmg": 80, "stun": 1.8, "heavy": true}, "x3": {"boom": {"r": 4.2, "dmg": 95, "stun": 2.2, "heavy": true}}}], [0.22, "kick", {"k": 7.0}]]}]},
	"r-snipe": {"core": true, "t3": "光束更粗", "seq": [{"pose": "gun", "kneel": true, "dur": 1.8, "gloom": 0.65, "inv": [0.0, 1.6], "ev": [[0.0, "sfx", ["iai_charge"]], [1.05, "gleam"], [1.25, "beam", {"d": 30.0, "w": 0.9, "dmg": 330, "heavy": true, "skull": 1.3, "stun": 2.6, "x3": {"w": 2.0}}], [1.25, "kick", {"k": 9.0}], [1.25, "shake", {"k": 1.0}]]}]},
	# ---------- 魔劍士 ----------
	"m-edge": {"cd": 14.0, "mp": 18, "t3": "延長到十二秒，每一刀都放劍氣", "seq": [{"pose": "cast", "dur": 0.55, "cancel": 0.44, "ev": [[0.0, "sfx", ["eye", 1.2]], [0.36, "buff", {"k": "edge", "T": 8.0, "x3": {"T": 12.0}}], [0.36, "shock", {"r": 1.6, "moon": true}], [0.36, "gleam"]]}]},
	"m-half": {"cd": 4.0, "mp": 12, "t3": "月牙會飛回來，再割一次", "seq": [{"anim": "l2", "dur": 0.5, "a0": 0.16, "a1": 0.28, "dmg": 20, "reach": 2.0, "arc": 1.2, "lunge": 2.0, "moon": true, "ev": [[0.2, "wave", {"dmg": 46, "size": 1.7, "v": 15.0, "life": 0.7, "roll": 0.12, "x3": {"back": true}}]]}]},
	"m-claw": {"cd": 6.0, "mp": 15, "t3": "五道月牙", "seq": [{"anim": "hv", "dur": 0.68, "a0": 0.28, "a1": 0.4, "dmg": 20, "reach": 2.0, "arc": 0.8, "lunge": 2.0, "moon": true, "ev": [[0.33, "wave", {"dmg": 28, "size": 1.35, "v": 17.0, "life": 0.6, "n": 3, "fan": 0.28, "roll": 1.35, "x3": {"n": 5, "fan": 0.24}}]]}]},
	"m-gale": {"cd": 12.0, "mp": 24, "t3": "旋風會自己追敵人", "seq": [{"anim": "l3", "dur": 0.78, "a0": 0.28, "a1": 0.48, "dmg": 18, "reach": 2.2, "arc": 3.2, "lunge": 1.0, "moon": true, "ev": [[0.44, "gale", {"dmg": 7, "T": 4.0, "r": 2.2, "v": 3.4, "x3": {"hunt": true, "T": 5.5}}]]}]},
	"m-leap": {"cd": 8.0, "mp": 18, "t3": "落地再放出一圈月牙", "seq": [{"pose": "leap", "dur": 0.5, "inv": [0.0, 0.35], "ev": [[0.0, "leap", {"v": 8.6, "d": 1.6, "T": 0.5, "to": "fwd"}], [0.36, "sfx", ["swing", 0.8]], [0.38, "wave", {"dmg": 36, "size": 1.8, "v": 16.0, "life": 0.7, "roll": 0.8}], [0.46, "wave", {"dmg": 36, "size": 1.8, "v": 16.0, "life": 0.7, "roll": -0.8}]]},
		{"anim": "plunge", "dur": 0.66, "a0": 0.12, "a1": 0.3, "dmg": 36, "reach": 2.4, "arc": 3.2, "heavy": true, "moon": true, "onland": [["wave", {"dmg": 24, "size": 1.1, "v": 12.0, "life": 0.5, "n": 8, "fan": 0.785, "roll": 0.1}, 3]]}]},
	"m-moon": {"core": true, "mp": 30, "t3": "劍氣更密，範圍更大", "seq": [{"pose": "float", "dur": 0.75, "aim": "foe", "gloom": 0.62, "hover": 2.2, "inv": [0.0, 1.0], "ev": [[0.0, "sfx", ["iai_charge", 1.0]], [0.0, "moon", {"T": 3.6}]]},
		{"pose": "float", "dur": 1.7, "gloom": 0.62, "hover": 2.4, "inv": [0.0, 2.0], "tick": [0.11, "fall", {"r": 9.0, "dmg": 22, "x3": {"r": 12.0, "dmg": 27}}], "tick2": [0.17, "sfx", ["cut", 1.3, -6.0]]},
		{"anim": "plunge", "dur": 1.1, "a0": 0.12, "a1": 0.3, "dmg": 60, "reach": 3.0, "arc": 3.2, "heavy": true, "gloom": 0.4, "inv": [0.0, 0.9], "moon": true, "onland": [["burst", {"r": 5.0, "dmg": 110, "stun": 2.4, "heavy": true, "cool": true, "moon": true}], ["wave", {"dmg": 40, "size": 2.0, "v": 14.0, "life": 0.6, "n": 6, "fan": 1.047, "roll": 0.1}], ["sfx", ["iai_break"]], ["shake", {"k": 1.1}]]}]},
}

static func node(id: String) -> Array:
	for t in TREES.values():
		for n in t.nodes:
			if n[0] == id:
				return n
	return []

static func name_of(id: String) -> String:
	var n := node(id)
	return n[1] if not n.is_empty() else ""

## 這棵樹裡的主動與核心
static func moves(tree: String) -> Array:
	return TREES[tree].nodes.filter(func(n): return n[5] != "p").map(func(n): return n[0])
