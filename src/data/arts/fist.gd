extends RefCounted
## 拳：拳鬥士（連打、重拳）、摔角手（抓投、鎖技）。名稱、效果、數值都是提案，主人可以改。
## 拳是最短的武器，每一招都要貼到面前才算數，沒有打出去的氣。換來的是：連打不讓對方喘氣、重拳一下就見真章、抓投直接把敵人當成武器。
## 頭目抓不起來，所以抓投的每一招都有另一套動作（when 的 big）：抱腿撞膝、踩著牠跳上去、左右各砸一拳，看得出來不是把牠舉起來。
## 抓空、撲空、沒接住都會露出破綻。留在場上的東西與抓在手上的敵人怎麼擺，見 src/combat/grapples.gd。

const SMALL := ["got", "-big"]      ## 抓到了，而且搬得動
const BIG := ["got", "big"]         ## 抓到了，但是搬不動（頭目，或別人房間裡的敵人）
const MISS := {"pose": "lurch", "when": "-got", "dur": 0.50, "cancel": 0.50, "end": true}

const INFO := {"name": "拳", "icon": "w-fist", "rev": 1, "was": [0, 1, -1], "say": "最快也最近。拳、腳、抓投都算武器，沒有副手。"}
const COMMON := [
	[["f-rush", "連環拳", "a", "左右開弓連打五拳，最後一拳把敵人打退。要貼得很近才打得到。"],
		["f-upper", "上勾拳", "a", "蹲低再往上打，把敵人打上半空。"],
		["f-side", "側踢", "a", "側身一腳，把敵人踹飛。只踢得到正前方。"],
		["f-breath", "呼吸", "p", "耐力恢復快 {0}%，招式少耗 {1}% 耐力。", [["regen", "", 6], ["st", "", 2]], "打倒敵人回復 12 點耐力。", [["kill", "", 12]]]],
	[["f-dive", "飛膝", "b", "跑起來之後按攻擊，順著衝勢飛出去一記膝撞。", [["rush", "", 1]]],
		["f-slip", "閃身拳", "a", "側身閃過正面，回一記重勾拳。"],
		["f-bone", "拳骨", "p", "普攻與重擊傷害 +{0}%。", [["dmg", "light", 4], ["dmg", "heavy", 4]], "輕擊連段多一下。", [["combo", "", 1]]],
		["f-tumble", "連翻", "b", "翻滾快結束時再按一次翻滾，馬上接第二次，第二次只耗一半耐力。", [["chain", "", 1]]]],
	[["f-ward", "護身", "p", "格擋少耗 {0}% 耐力，完美格擋的時間多 {1} 毫秒。", [["guard", "", 8], ["parry", "", 8]], "擋下或看破之後五秒內，下一招傷害 +25%。", [["read", "", 25]]],
		["f-close", "近身", "p", "貼身時傷害 +{0}%。", [["near", "", 2]], "再遠半公尺也算貼身。", [["nearat", "", 0.5]]],
		["f-tech", "受身", "b", "被打倒的瞬間按翻滾，順勢滾起來。", [["tech", "", 1]]],
		["f-foot", "步法", "p", "跑步快 {0}%，翻滾少耗 {1}% 耐力。", [["run", "", 2], ["roll", "", 5]], "看破之後三秒內傷害 +12%。", [["dodge", "", 12]]]],
	[["f-grit", "忍痛", "p", "長按副手鍵咬牙撐著，一級的攻擊打不斷你，撐 {0} 秒。翻滾多耗五成耐力，換武器就散掉。", [["grit", "", 24]], "撐著的時候，受到的傷害減少 8%。", [["gritcut", "", 8]]],
		["f-temple", "要害", "p", "會心率 +{0}%，會心傷害 +{1}%。", [["crit", "", 1], ["critd", "", 4]], "對暈眩的敵人傷害 +12%。", [["vs", "stun", 12]]],
		["f-trunk", "體幹", "p", "受到的傷害減少 {0}%，被打倒後爬起來快 {1}%。", [["cut", "", 2], ["rise", "", 8]], "生命低於三成時，受到的傷害再減少 15%。", [["last", "", 15]]],
		["f-rising", "起身掃腿", "b", "倒在地上時按攻擊，邊起身邊掃倒四周。", [["rising", "", 1]]]],
]
const JOBS := [
	{"name": "拳鬥士", "say": "站在最前面打。一邊是停不下來的連打，一邊是一拳見真章。",
		"paths": [["連打", "愈打愈快"], ["重拳", "一拳定勝負"]], "grid": [
		[["f-body", "鑽腹", "a", "壓低身子鑽進去，貼在肚子前面連打三拳。鑽的時候打不到你，鑽進去之後就站在最危險的地方。"],
			["f-rhythm", "節奏", "p", "連續打中時，每一下讓傷害 +{0}%，最多疊十下。拳招式少耗 {1}% 耐力。", [["rage", "", 0.6], ["st", "fist", 2]], "停手五秒才會斷，原本是三秒。", [["ragehold", "", 2]]],
			["f-arm", "鐵臂", "p", "重拳招式傷害 +{0}%，出重拳招式時受到的傷害減少 {1}%。", [["dmg", "smash", 4], ["armor", "smash", 3]], "對暈眩的敵人傷害 +12%。", [["vs", "stun", 12]]],
			["f-crack", "破甲拳", "a", "踏一大步，把身體的重量全送進去。打中的敵人甲裂開六秒，這段時間大家打牠都更痛。"]],
		[["f-step", "墊步直拳", "a", "墊一步，補一記直拳。距離短、傷害低，但是很快又能再用。"],
			["f-weave", "搖閃", "a", "站在原地左右搖，正面打過來的都閃得掉。按住搖著，最多兩秒，放開就出最後那一拳；每閃一次，那一拳就更重。整片震過來的、從背後來的躲不掉。"],
			["f-brace", "沉肩", "a", "把肩膀沉下去，硬吃下一擊，力道全加進下一拳。真的會扣血；沒有人打你，就只是一記普通的拳。太重的一擊照樣把你打倒。"],
			["f-ground", "震地拳", "a", "一拳打進地面，四周的敵人全部掀翻。飛著的、浮在半空的打不到。"]],
		[["f-bodyx", "鑽腹變化", "s", "鑽腹換一種打法，隨時可以改選。", "f-body", [["穿襠", "直接從旁邊鑽到背後，打牠的背。"], ["頂肝", "只打一拳，敵人六秒走不快。這一拳是原本全部加起來的七成。"]]],
			["f-glove", "貼身", "p", "貼身時傷害 +{0}%，會心率 +{1}%。", [["near", "", 2.4], ["crit", "", 1]], "拳招式每打中一下，回復 1 點耐力。", [["hitst", "fist", 1]]],
			["f-root", "站樁", "p", "站定時傷害 +{0}%，受到的傷害減少 {1}%。", [["still", "", 3], ["cut", "", 1.2]], "出重拳招式時，抵抗升到二級。", [["tough", "smash", 1]]],
			["f-crackx", "破甲拳變化", "s", "破甲拳換一種打法，隨時可以改選。", "f-crack", [["透勁", "力道穿過去，牠身後三公尺內的敵人也被打到、甲也裂開。"], ["碎骨", "傷害重五成，但是破甲只剩三秒。"]]]],
		[["f-hundred", "百裂", "c", "貼上去連打二十拳，最後一記正拳。只打得到面前，站在旁邊的敵人照樣打得到你。"], null, null,
			["f-one", "一拳", "c", "沉腰坐馬，把力氣一寸一寸收到腰後，三秒後踏出一步，打出最重的一拳。只打得到面前一個，打空了什麼都沒有。"]],
		[["f-stepx", "墊步直拳變化", "s", "墊步直拳換一種打法，隨時可以改選。", "f-step", [["連墊", "打中了按住不放，馬上再墊一步，最多連墊三次。每多墊一次都要再耗耐力。"], ["退步", "打完往後跳三公尺，不跟牠糾纏。"]]],
			["f-weavex", "搖閃變化", "s", "搖閃換一種打法，隨時可以改選。", "f-weave", [["還手", "每閃過一次，馬上回一記短拳。最後那一拳輕四成。"], ["走位", "可以邊搖邊走，但是只搖得了一秒多。"]]],
			["f-bracex", "沉肩變化", "s", "沉肩換一種打法，隨時可以改選。", "f-brace", [["借勁", "吃下來不馬上打，存八秒，加在下一記重拳招式上。"], ["鐵肩", "最多吃三下，再一次打出去。"]]],
			["f-groundx", "震地拳變化", "s", "震地拳換一種打法，隨時可以改選。", "f-ground", [["裂地", "不往四周震，改成往前裂開七公尺。旁邊的打不到。"], ["餘震", "拳頭留在地裡，過半秒同一個地方再震一次。每一次輕三成。"]]]],
		[["f-spin", "旋風腿", "a", "連轉三圈，一腳比一腳重，把四周的敵人往中間帶。轉完站不穩，有半秒的空檔。"],
			["f-eye", "拳眼", "p", "會心傷害 +{0}%，拳招式的冷卻縮短 {1}%。", [["critd", "", 5], ["cd", "fist", 2]], "對正在出手的敵人傷害 +12%。", [["vs", "act", 12]]],
			["f-mind", "拳意", "p", "核心技能傷害 +{0}%，重拳招式會心率 +{1}%。", [["dmg", "core", 3], ["crit", "smash", 1.4]], "會心傷害 +20%。", [["critd", "", 20]]],
			["f-inch", "寸勁", "a", "拳頭貼在牠身上才發力，整隻往後飛出去，撞到別人、撞到岩壁都更痛。要貼到面前，差一步就打空。"]],
		[["f-spinx", "旋風腿變化", "s", "旋風腿換一種打法，隨時可以改選。", "f-spin", [["踢開", "最後一腳把四周的敵人全部踹飛。輕兩成。"], ["下劈", "最後一腳由上往下劈，正面的敵人全砸趴在地上。背後的打不到。"]]],
			["f-tempo", "加速", "p", "不中斷地打中十下，出拳快 {0}%。二十下、三十下再各快一次。", [["tempo", "", 2]], "打倒敵人回復 12 點耐力。", [["kill", "", 12]]],
			["f-settle", "蓄勁", "p", "站定一秒以上再出的拳，傷害 +{0}%。", [["settle", "", 6]], "暈眩的時間 +20%。", [["stun", "", 20]]],
			["f-inchx", "寸勁變化", "s", "寸勁換一種打法，隨時可以改選。", "f-inch", [["透體", "牠不會飛出去，力道留在身體裡，一秒後從裡面炸開。"], ["開門", "先跨一大步貼上去再發力，四公尺外也打得到。輕兩成。"]]]],
		[["f-hundredx", "百裂覺醒", "e", "二十拳之後再二十拳，最後一拳把牠整隻打進岩壁裡。", "f-hundred"], null, null,
			["f-onex", "一拳覺醒", "e", "拳頭停在牠面前，什麼都沒碰到。一秒後，前面整片地面塌下去。飛著的不受影響。", "f-one"]],
	]},
	{"name": "摔角手", "say": "抓住就不放。一邊把敵人當成武器甩，一邊把牠拆到動不了。",
		"paths": [["抓投", "把敵人當成武器"], ["鎖技", "拆到牠動不了"]], "grid": [
		[["f-throw", "抓投", "a", "抓住身前的敵人舉過頭頂，砸在地上。頭目舉不起來，改成抱住牠的腿撞兩下膝蓋，八秒內撞兩次就會倒。抓空會站不穩。"],
			["f-grapple", "擒拿要領", "p", "抓投招式傷害 +{0}%，出抓投招式時受到的傷害減少 {1}%。", [["dmg", "grab", 4], ["armor", "grab", 3]], "對暈眩的敵人傷害 +12%。", [["vs", "stun", 12]]],
			["f-steady", "穩手", "p", "格擋少耗 {0}% 耐力，完美格擋的時間多 {1} 毫秒。", [["guard", "", 8], ["parry", "", 8]], "擋下或看破之後五秒內，下一招傷害 +25%。", [["read", "", 25]]],
			["f-lock", "關節鎖", "a", "抓住一隻腳往反方向連扭三下，最後用力一折，六秒走不快，甲也鬆了。扭的時候自己也不能動。頭目扣不住，牠照樣會打人，但是三秒內不能撲、不能衝。"]],
		[["f-tackle", "擒抱", "a", "撲出去七公尺，把敵人壓在地上再補一錘。撲空會趴在地上快一秒。頭目撞不倒，但是失衡累積得特別快。"],
			["f-swing", "旋投", "a", "抓著腿愈轉愈快，掃開旁邊的敵人，最後整隻丟出去。轉的時候看不到後面，照樣會挨打。頭目轉不動，改成借力甩到牠背後補一腳。"],
			["f-pin", "掃倒", "a", "蹲下去掃腿，順勢把小型的敵人壓在地上兩秒，自己也站不起來。頭目壓不住，改成踩牠一腳，四秒走不快。"],
			["f-catch", "接招", "a", "張開手等一秒多。撲過來、衝過來的都接得住，接住就順勢砸在地上。沒有人撲，就只是露出破綻。頭目正在衝的話，會自己栽倒。"]],
		[["f-throwx", "抓投變化", "s", "抓投換一種打法，隨時可以改選。", "f-throw", [["連摔", "砸完不放手，轉身往反方向再砸一次。每一次輕三成。"], ["過肩", "越過肩膀往身後丟，砸倒後面的敵人。前面的不會受影響。"]]],
			["f-weight", "體重", "p", "暈眩的時間 +{0}%，對暈眩的敵人傷害 +{1}%。", [["stun", "", 6], ["vs", "stun", 3]], "打倒敵人回復 12 點耐力。", [["kill", "", 12]]],
			["f-joint", "熟關節", "p", "鎖技傷害 +{0}%，對緩慢的敵人傷害 +{1}%。", [["dmg", "lock", 4], ["vs", "slow", 3]], "對破甲的敵人傷害 +10%。", [["vs", "crack", 10]]],
			["f-lockx", "關節鎖變化", "s", "關節鎖換一種打法，隨時可以改選。", "f-lock", [["快扣", "只扭一下就折，時間不到一半。少扭的那幾下也沒有傷害。"], ["拖行", "扣著不放，可以拖著牠慢慢走。頭目拖不動。"]]]],
		[["f-drop", "天墜投", "c", "抱著敵人跳上半空，頭下腳上砸下來，落地的範圍很大。旁邊有岩壁會撞到，跳不高也摔得輕。頭目抱不動，改成踩著牠跳上去，雙手砸在頭上。"], null, null,
			["f-forge", "百鍊投", "c", "左摔、右摔、再左摔，最後跳到最高的地方砸下來。從頭到尾都在打同一隻。頭目摔不動，改成左右各砸一拳。"]],
		[["f-tacklex", "擒抱變化", "s", "擒抱換一種打法，隨時可以改選。", "f-tackle", [["推行", "抱著牠一路往前推，撞到岩壁痛一倍。"], ["騎乘", "騎在牠身上連打六拳。這段時間誰都打得斷你。"]]],
			["f-swingx", "旋投變化", "s", "旋投換一種打法，隨時可以改選。", "f-swing", [["鏈球", "可以邊轉邊走，但是轉得比較慢。"], ["掃地", "貼著地面掃，被掃到的全部跌倒。最後丟出去輕三成。"]]],
			["f-pinx", "掃倒變化", "s", "掃倒換一種打法，隨時可以改選。", "f-pin", [["地面連打", "壓著牠一直打。這段時間誰都打得斷你。"], ["連掃", "不壓，起身再掃一大圈，四周全部跌倒。"]]],
			["f-catchx", "接招變化", "s", "接招換一種打法，隨時可以改選。", "f-catch", [["借力拋", "接住就往前丟出去，路上的敵人都被砸到。"], ["反扣", "接住直接扣住關節：八秒走不快、破甲，四秒不能撲、不能衝。輕三成。"]]]],
		[["f-toss", "拋接", "a", "把敵人往上拋。按住不放，等牠落到手邊的那一刻放開，接住重重砸下去。太早太晚都接不住，牠就只是自己摔下來。頭目拋不動，改成頂牠下巴，牠低頭時放開，拉下來撞膝蓋。"],
			["f-hide", "皮厚", "p", "受到的傷害減少 {0}%，打倒敵人收回 {1} 點剛失去的生命。", [["cut", "", 1.4], ["hp", "", 3]], "生命低於三成時，受到的傷害再減少 15%。", [["last", "", 15]]],
			["f-steel", "鋼骨", "p", "鎖技的冷卻縮短 {0}%，核心技能傷害 +{1}%。", [["cd", "lock", 2], ["dmg", "core", 3]], "耐力恢復快 15%。", [["regen", "", 15]]],
			["f-choke", "勒頸", "a", "繞到背後爬上去，勒住大型敵人的脖子。牠掙扎得愈兇，倒得愈快。勒的時候一直耗耐力，耗光就被甩下來。小型的直接從背後勒暈。"]],
		[["f-tossx", "拋接變化", "s", "拋接換一種打法，隨時可以改選。", "f-toss", [["空中接", "跳上去抓住，一起砸下來，什麼時候按都行。輕兩成。"], ["踢飛", "落到手邊時一腳踢出去，砸倒後面的敵人。"]]],
			["f-crater", "墜震", "p", "用抓投招式打死的敵人會砸出一圈震波，四周的敵人受到 {0} 點傷害。", [["crater", "", 16]], "抓投招式的冷卻縮短 10%。", [["cd", "grab", 10]]],
			["f-sprain", "舊傷", "p", "被鎖過的關節不會好：同一隻敵人每被鎖技打過一次，之後鎖技對牠多痛 {0}%，最多疊五次。", [["sprain", "", 2.4]], "鎖技少耗 25% 耐力。", [["st", "lock", 25]]],
			["f-chokex", "勒頸變化", "s", "勒頸換一種打法，隨時可以改選。", "f-choke", [["拽頭", "推桿往哪邊，牠就被拽著往哪邊走。"], ["鎖喉", "不勒暈牠，改成一直扣血，扣到耐力見底為止。"]]]],
		[["f-dropx", "天墜投覺醒", "e", "跳得更高，在半空轉兩圈。落地先把四周的敵人捲進來，坑再整個炸開。", "f-drop"], null, null,
			["f-forgex", "百鍊投覺醒", "e", "最後一摔之前鎖死牠所有的關節。頭目落地的那一刻一定失衡。", "f-forge"]],
	]},
]
const ARTS := {
	# ---------- 通用 ----------
	"f-rush": {"cd": 4.0, "st": 12, "tag": "fist", "t2": "最後一拳踏得更遠，把人推開", "t3": "多打四拳", "seq": [
		{"anim": "cross", "left": true, "dur": 0.13, "a0": 0.04, "a1": 0.09, "dmg": 11, "blunt": true, "reach": 1.7, "arc": 0.9, "lunge": 4.0}, {"anim": "cross", "dur": 0.13, "a0": 0.04, "a1": 0.09, "dmg": 11, "blunt": true, "reach": 1.7, "arc": 0.9, "lunge": 3.0},
		{"anim": "hook", "left": true, "dur": 0.15, "a0": 0.05, "a1": 0.1, "dmg": 12, "blunt": true, "reach": 1.7, "arc": 1.1, "lunge": 3.0}, {"anim": "body", "dur": 0.15, "a0": 0.05, "a1": 0.1, "dmg": 12, "blunt": true, "reach": 1.7, "arc": 0.9, "lunge": 3.0},
		{"anim": "cross", "only": 3, "left": true, "dur": 0.13, "a0": 0.04, "a1": 0.09, "dmg": 12, "blunt": true, "reach": 1.7, "arc": 0.9, "lunge": 3.0}, {"anim": "cross", "only": 3, "dur": 0.13, "a0": 0.04, "a1": 0.09, "dmg": 12, "blunt": true, "reach": 1.7, "arc": 0.9, "lunge": 3.0},
		{"anim": "hook", "only": 3, "left": true, "dur": 0.15, "a0": 0.05, "a1": 0.1, "dmg": 12, "blunt": true, "reach": 1.7, "arc": 1.1, "lunge": 3.0}, {"anim": "body", "only": 3, "dur": 0.15, "a0": 0.05, "a1": 0.1, "dmg": 12, "blunt": true, "reach": 1.7, "arc": 0.9, "lunge": 3.0},
		{"anim": "straight", "left": true, "dur": 0.5, "a0": 0.14, "a1": 0.24, "dmg": 32, "blunt": true, "knock": 7.0, "reach": 1.9, "arc": 0.8, "lunge": 7.0, "heavy": true, "x2": {"lunge": 13.0, "knock": 16.0}}]},
	"f-upper": {"cd": 5.0, "st": 14, "tag": "fist", "t2": "打得更高", "t3": "範圍變大，一次打起一群", "seq": [
		{"anim": "upper", "dur": 0.58, "a0": 0.16, "a1": 0.28, "dmg": 46, "blunt": true, "lift": 6.4, "reach": 1.8, "arc": 0.9, "lunge": 5.0, "heavy": true, "x2": {"lift": 8.4}, "x3": {"arc": 2.4, "reach": 2.3}}]},
	"f-side": {"cd": 5.0, "st": 12, "tag": "kick", "t2": "踹得更遠", "t3": "踹中會暈眩", "seq": [
		{"anim": "skick", "dur": 0.56, "a0": 0.17, "a1": 0.30, "dmg": 50, "blunt": true, "knock": 16.0, "reach": 2.2, "arc": 0.7, "lunge": 7.0, "heavy": true, "x2": {"knock": 26.0}, "x3": {"stun": 2.0}}]},
	"f-slip": {"cd": 6.0, "st": 10, "tag": "fist dash", "t2": "閃得更遠", "t3": "勾拳之後連著再補一拳", "seq": [
		{"pose": "duck", "dur": 0.16, "inv": [0.0, 0.28], "ev": [[0.0, "dash", {"d": 1.9, "T": 0.13, "to": "side", "plain": true, "x2": {"d": 3.0}}]]},
		{"anim": "hook", "aim": "foe", "dur": 0.46, "a0": 0.12, "a1": 0.22, "dmg": 48, "blunt": true, "reach": 1.9, "arc": 1.3, "lunge": 7.0, "heavy": true, "x2": {"lunge": 14.0}, "x3": {"dur": 0.28}},
		{"anim": "hook", "only": 3, "left": true, "dur": 0.48, "a0": 0.1, "a1": 0.2, "dmg": 38, "blunt": true, "stun": 1.4, "reach": 1.9, "arc": 1.3, "lunge": 5.0, "heavy": true}]},
	# ---------- 拳鬥士・連打 ----------
	"f-body": {"cd": 6.0, "st": 14, "tag": "fist dash", "t2": "從更遠的地方鑽進去：五公尺半", "t3": "最後一拳打暈", "t4": "多打兩拳", "seq": [
		{"pose": "duck", "aim": "foe", "dur": 0.20, "inv": [0.0, 0.28], "ev": [[0.0, "sfx", ["dodge", 0.9]], [0.0, "dash", {"d": 4.0, "T": 0.16, "to": "foe", "stop": 0.4, "ease": 1.4, "plain": true, "x2": {"d": 5.5}, "xa": {"to": "behind"}}]]},
		{"anim": "body", "aim": "foe", "only": "-b", "dur": 0.24, "a0": 0.09, "a1": 0.16, "dmg": 26, "blunt": true, "reach": 1.8, "arc": 0.9, "lunge": 4.0}, {"anim": "body", "only": "-b", "left": true, "dur": 0.21, "a0": 0.07, "a1": 0.14, "dmg": 26, "blunt": true, "reach": 1.8, "arc": 0.9, "lunge": 3.0},
		{"anim": "body", "only": [4, "-b"], "dur": 0.21, "a0": 0.07, "a1": 0.14, "dmg": 26, "blunt": true, "reach": 1.8, "arc": 0.9, "lunge": 3.0}, {"anim": "body", "only": [4, "-b"], "left": true, "dur": 0.21, "a0": 0.07, "a1": 0.14, "dmg": 26, "blunt": true, "reach": 1.8, "arc": 0.9, "lunge": 3.0},
		{"anim": "body", "aim": "foe", "dur": 0.52, "a0": 0.17, "a1": 0.28, "dmg": 48, "blunt": true, "reach": 1.9, "arc": 0.9, "lunge": 5.0, "heavy": true, "x3": {"stun": 1.8}, "xb": {"dmg": 70, "slow": 6.0, "x4": {"dmg": 106}}, "ev": [[0.20, "sfx", ["punch_heavy", 1.0]]]}]},
	"f-step": {"cd": 3.5, "st": 8, "tag": "fist dash", "xa": {"recast": {"buff": "paces", "at": 0, "T": 1.2, "pay": true, "how": "chain", "name": "再墊"}}, "t2": "墊得更遠：五公尺", "t3": "打中正在出手的敵人，牠會暈", "t4": "再補一拳", "seq": [
		{"anim": "straight", "aim": "foe", "left": true, "dur": 0.46, "a0": 0.16, "a1": 0.28, "dmg": 48, "blunt": true, "reach": 1.8, "arc": 0.8, "lunge": 4.0, "heavy": true, "x3": {"caught": {"stun": 1.8}}, "ev": [[0.0, "dash", {"d": 3.0, "T": 0.14, "to": "foe", "stop": 0.6, "plain": true, "x2": {"d": 5.0}}], [0.31, "encore", {"k": "paces", "T": 1.2, "most": 3, "landed": true}, "a"]]},
		{"anim": "cross", "only": 4, "dur": 0.30, "a0": 0.10, "a1": 0.18, "dmg": 30, "blunt": true, "reach": 1.8, "arc": 0.9, "lunge": 3.0},
		{"pose": "await", "only": "b", "aim": "keep", "dur": 0.30, "cancel": 0.22, "inv": [0.0, 0.2], "ev": [[0.0, "dash", {"d": 3.0, "T": 0.18, "to": "back", "keep": true, "plain": true}]]}]},
	"f-weave": {"cd": 8.0, "st": 10, "tag": "fist", "t2": "每閃過一次，回復 8 點耐力", "t3": "最後那一拳打暈", "t4": "搖得更久，可以多疊一次", "seq": [
		{"pose": "sway", "aim": "foe", "dur": 2.0, "guard": "weave", "upto": 3, "full": 3, "release": true, "pan": 4.0, "x2": {"relief": 8.0}, "x4": {"full": 4, "dur": 2.6}, "xa": {"answer": {"dmg": 24, "blunt": true, "lv": 2}}, "xb": {"walk": 2.6, "dur": 1.3, "x4": {"dur": 1.8}}},
		{"anim": "hook", "aim": "foe", "dur": 0.62, "a0": 0.18, "a1": 0.30, "dmg": 42, "most": {"dmg": 168}, "blunt": true, "reach": 1.9, "arc": 1.3, "lunge": 8.0, "knock": 4.0, "heavy": true, "x3": {"stun": 1.8}, "x4": {"most": {"dmg": 210}}, "xa": {"dmg": 25, "most": {"dmg": 101}, "x4": {"most": {"dmg": 126}}}, "ev": [[0.14, "sfx", ["swing_fist", 0.9, 1.0]]]}]},
	"f-spin": {"cd": 8.0, "st": 16, "tag": "kick spin", "t2": "腿伸得更遠，捲得更兇", "t3": "多轉兩圈", "t4": "最後一腳把敵人踢倒", "seq": [
		{"anim": "round", "spin": 1.0, "rep": [2, 4], "steep": 0.3, "dur": 0.46, "a0": 0.17, "a1": 0.32, "dmg": 26, "blunt": true, "reach": 2.3, "arc": 3.2, "lunge": 4.0, "knock": -3.5, "armor": 2, "x2": {"reach": 2.9, "knock": -5.5}, "ev": [[0.13, "sfx", ["swing_fist", 1.0]], [0.30, "dust", {"n": 3}]]},
		{"anim": "round", "spin": 1.0, "dur": 0.60, "a0": 0.24, "a1": 0.38, "dmg": 60, "blunt": true, "reach": 2.4, "arc": 3.2, "lunge": 4.0, "knock": 4.0, "armor": 2, "heavy": true, "x4": {"floor": 2.2}, "xa": {"dmg": 48, "knock": 22.0}, "xb": {"anim": "axe", "spin": 0.0, "arc": 1.4, "floor": 2.2, "slam": 14.0, "dmg": 74, "x4": {"floor": 3.4}}, "ev": [[0.18, "sfx", ["swing_fist", 0.8, 2.0]], [0.36, "shake", {"k": 0.35}], [0.36, "rubble", {"k": "crater", "f": 1.3, "w": 1.3, "n": 0}, "b"]]},
		{"pose": "lurch", "dur": 0.50, "cancel": 0.50}]},
	"f-hundred": {"tag": "fist", "t2": "從更遠的地方貼上去：十公尺", "t3": "三十拳", "t4": "最後一拳重五成", "seq": [
		{"pose": "duck", "dur": 0.18, "aim": "foe", "gloom": 0.4, "inv": [0.0, 0.2], "ev": [[0.0, "dash", {"d": 7.0, "T": 0.15, "to": "foe", "stop": 0.5, "x2": {"d": 10.0}}]]},
		{"anim": "cross", "left": true, "dur": 0.09, "a0": 0.03, "a1": 0.07, "dmg": 9, "blunt": true, "reach": 2.0, "arc": 0.9, "lunge": 1.6, "gloom": 0.4},
		{"anim": "cross", "dur": 0.09, "a0": 0.03, "a1": 0.07, "dmg": 9, "blunt": true, "reach": 2.0, "arc": 0.9, "lunge": 1.6, "gloom": 0.4, "again": [10, 15, 1]},
		{"anim": "body", "only": "x", "left": true, "dur": 0.09, "a0": 0.03, "a1": 0.07, "dmg": 11, "blunt": true, "reach": 2.0, "arc": 0.9, "lunge": 1.6, "gloom": 0.5},
		{"anim": "hook", "only": "x", "dur": 0.09, "a0": 0.03, "a1": 0.07, "dmg": 11, "blunt": true, "reach": 2.0, "arc": 0.9, "lunge": 1.6, "gloom": 0.5, "again": [10, 10, 3]},
		{"anim": "straight", "aim": "foe", "dur": 0.95, "a0": 0.28, "a1": 0.40, "dmg": 0, "blunt": true, "reach": 0.0, "arc": 0.1, "lunge": 7.0, "heavy": true, "gloom": 0.4, "ev": [[0.16, "sfx", ["swing_fist", 0.8, 2.0]], [0.34, "inch", {"r": 1.9, "dmg": 92, "blunt": true, "heavy": true, "stun": 2.4, "knock": 9.0, "x4": {"dmg": 138}, "xx": {"push": {"v": 19.0, "ram": {"dmg": 50, "blunt": true, "heavy": true, "knock": 5.0}, "drop": {"dmg": 60, "blunt": true, "heavy": true}, "wall": {"dmg": 130, "blunt": true, "heavy": true, "stun": 3.0}, "lie": 2.4}}}],
			[0.34, "sfx", ["punch_heavy", 1.0, 1.0]], [0.34, "shake", {"k": 0.7}]]}]},
	# ---------- 拳鬥士・重拳 ----------
	"f-crack": {"cd": 8.0, "st": 16, "tag": "fist smash", "t2": "踏得更遠", "t3": "破甲延長到十秒", "t4": "甲片崩開，旁邊兩公尺的敵人也破甲三秒", "seq": [
		{"anim": "straight", "aim": "foe", "dur": 0.80, "a0": 0.32, "a1": 0.44, "dmg": 100, "blunt": true, "crack": 6.0, "reach": 2.0, "arc": 0.7, "lunge": 9.0, "heavy": true, "x2": {"lunge": 15.0}, "x3": {"crack": 10.0}, "xb": {"dmg": 150, "crack": 3.0, "x3": {"crack": 3.0}}, "ev": [[0.24, "sfx", ["stomp", 0.8]], [0.24, "dust", {"n": 6}],
			[0.45, "beyond", {"d": 3.0, "w": 0.6, "dmg": 70, "blunt": true, "heavy": true, "crack": 6.0, "x3": {"crack": 10.0}}, "a"], [0.45, "chips", {"r": 2.0, "dmg": 16, "blunt": true, "crack": 3.0}, 4]]}]},
	"f-ground": {"cd": 8.0, "st": 18, "tag": "fist smash", "t2": "震得更開", "t3": "暈得更久", "t4": "四周的敵人甲也震裂四秒", "seq": [
		{"anim": "ground", "dur": 1.0, "a0": 0.36, "a1": 0.48, "dmg": 0, "blunt": true, "reach": 0.0, "arc": 0.1, "lunge": 2.0, "heavy": true, "keep": 3.0, "xb": {"dur": 1.5}, "ev": [[0.20, "sfx", ["swing_fist", 0.8, 1.0]],
			[0.44, "burst", {"r": 3.2, "f": 0.6, "dmg": 108, "blunt": true, "stun": 1.6, "lift": 4.4, "dizzy": 1.6, "heavy": true, "ground": true, "x2": {"r": 4.4}, "x3": {"stun": 2.8, "dizzy": 2.8}, "x4": {"crack": 4.0}, "xb": {"dmg": 76, "lift": 0.0}}, "-a"], [0.44, "rubble", {"k": "crater", "f": 0.8, "w": 2.0, "n": 7, "ring": 1.3}, "-a"],
			[0.44, "rubble", {"k": "bite", "w": 1.4, "n": 0}, "a"], [0.44, "rubble", {"k": "rift", "f": 0.9, "d": 7.0, "v": 22.0, "w": 0.9, "tall": 0.1, "dmg": 108, "blunt": true, "stun": 1.6, "lift": 4.4, "dizzy": 1.6, "heavy": true, "ground": true, "x2": {"d": 9.6}, "x3": {"stun": 2.8, "dizzy": 2.8}, "x4": {"crack": 4.0}}, "a"], [0.44, "shake", {"k": 0.6}],
			[0.96, "burst", {"r": 3.2, "f": 0.6, "dmg": 76, "blunt": true, "stun": 1.6, "lift": 4.4, "dizzy": 1.6, "heavy": true, "ground": true, "x2": {"r": 4.4}, "x3": {"stun": 2.8, "dizzy": 2.8}, "x4": {"crack": 4.0}}, "b"], [0.96, "rubble", {"k": "crater", "f": 0.8, "w": 1.6, "n": 5, "ring": 1.8}, "b"]]}]},
	"f-brace": {"cd": 9.0, "st": 12, "tag": "fist smash", "t2": "吃下的傷害少兩成", "t3": "還出去的那一拳會打暈", "t4": "撐得更久：多一秒", "seq": [
		{"pose": "shoulder", "aim": "foe", "dur": 1.2, "guard": "brace", "upto": 2, "armor": 2, "full": 1, "pan": 3.0, "x2": {"soften": 0.2}, "x4": {"dur": 2.2}, "xb": {"full": 3, "dur": 2.0, "x4": {"dur": 3.0}}},
		{"anim": "straight", "only": "-a", "aim": "foe", "dur": 0.70, "a0": 0.22, "a1": 0.34, "dmg": 56, "soak": 5.0, "blunt": true, "reach": 2.0, "arc": 0.8, "lunge": 10.0, "knock": 5.0, "heavy": true, "x3": {"stun": 2.2}, "ev": [[0.16, "sfx", ["swing_fist", 0.8, 2.0]], [0.30, "shake", {"k": 0.4}]]},
		{"pose": "tense", "only": "a", "dur": 0.30, "cancel": 0.2, "ev": [[0.0, "loan", {"k": 4.0, "T": 8.0}]]}]},
	"f-inch": {"cd": 8.0, "st": 16, "tag": "fist smash", "t2": "飛得更遠", "t3": "被撞到的敵人也跌倒", "t4": "撞上岩壁會暈三秒", "seq": [
		{"pose": "settle_in", "still": true, "aim": "foe", "dur": 0.36, "gloom": 0.2, "ev": [[0.0, "dash", {"d": 0.8, "T": 0.16, "to": "foe", "stop": 0.35, "plain": true, "xb": {"d": 3.6}}], [0.0, "sfx", ["charge_might", 1.4, -5.0]]]},
		{"anim": "cross", "aim": "foe", "dur": 0.72, "a0": 0.04, "a1": 0.12, "dmg": 0, "blunt": true, "reach": 0.0, "arc": 0.1, "lunge": 1.0, "heavy": true, "ev": [
			[0.06, "inch", {"r": 1.0, "dmg": 156, "blunt": true, "heavy": true, "stun": 1.4, "skull": 1.2, "push": {"v": 13.0, "x2": {"v": 19.0}, "ram": {"dmg": 56, "blunt": true, "heavy": true, "knock": 6.0, "x3": {"floor": 2.0}}, "drop": {"dmg": 44, "blunt": true, "heavy": true}, "wall": {"dmg": 80, "blunt": true, "heavy": true, "stun": 1.6, "x4": {"stun": 3.2}}, "lie": 1.6},
				"xa": {"dmg": 78, "push": {}, "bore": {"dmg": 156, "blunt": true, "heavy": true, "wait": 1.0, "stun": 1.8, "x4": {"dmg": 178, "stun": 2.8}}}, "xb": {"dmg": 125}}],
			[0.06, "sfx", ["punch_heavy", 1.1, 2.0]], [0.06, "shake", {"k": 0.6}]]}]},
	"f-one": {"tag": "fist smash", "t2": "準備的時候受到的傷害減少 35%", "t3": "少準備半秒", "t4": "出拳之前可以一直對準敵人", "seq": [
		{"pose": "settle_in", "aim": "foe", "track": true, "dur": 2.0, "gloom": 0.6, "x3": {"dur": 1.5}, "ev": [[0.0, "sfx", ["charge_might", 0.8, 3.0]], [0.0, "buff", {"k": "iron", "T": 3.0, "x3": {"T": 2.5}}, 2], [0.5, "dust", {"n": 5}], [1.1, "shake", {"k": 0.15}], [1.4, "dust", {"n": 8}]]},
		{"pose": "settle_in", "still": true, "aim": "keep", "dur": 1.0, "gloom": 0.75, "x4": {"track": true, "aim": "foe"}, "ev": [[0.0, "shake", {"k": 0.25}], [0.6, "gleam"]]},
		{"anim": "straight", "aim": "keep", "dur": 1.4, "a0": 0.05, "a1": 0.18, "dmg": 0, "blunt": true, "reach": 0.0, "arc": 0.1, "lunge": 13.0, "heavy": true, "keep": 3.0, "gloom": 0.7, "xx": {"lunge": 0.0, "dur": 1.7}, "ev": [
			[0.0, "dash", {"d": 2.2, "T": 0.10, "to": "ahead", "stop": 0.45, "plain": true}, "-x"], [0.12, "inch", {"r": 1.6, "dmg": 560, "blunt": true, "heavy": true, "stun": 3.2, "skull": 1.4, "push": {"v": 21.0, "ram": {"dmg": 80, "blunt": true, "heavy": true, "knock": 6.0}, "drop": {"dmg": 60, "blunt": true, "heavy": true}, "wall": {"dmg": 100, "blunt": true, "heavy": true, "stun": 3.0}, "lie": 2.6}}, "-x"],
			[0.12, "cavein", {"d": 10.0, "w": 3.0, "wait": 1.0, "dmg": 470, "blunt": true, "heavy": true, "stun": 3.2, "ground": true}, "x"],
			[0.12, "sfx", ["punch_heavy", 0.7, 4.0], "-x"], [0.12, "shake", {"k": 1.5}, "-x"], [0.12, "gust", {"k": 1.6, "n": 8}]]}]},
	# ---------- 摔角手・抓投 ----------
	"f-throw": {"cd": 7.0, "st": 16, "tag": "grab", "t2": "撲得更遠：五公尺半", "t3": "砸出的震波更大", "t4": "摔下去要躺三秒", "seq": [
		{"pose": "grab", "aim": "foe", "dur": 0.30, "inv": [0.1, 0.4], "ev": [[0.0, "dash", {"d": 3.5, "T": 0.15, "to": "foe", "stop": 0.4, "plain": true, "x2": {"d": 5.5}}], [0.13, "seize", {"r": 0.9, "quiet": true}], [0.19, "seize", {"r": 1.1}]]}, MISS,
		{"pose": "carry", "clasp": "over", "hold": [0.3, 1.5], "when": SMALL, "dur": 0.42, "armor": 2, "inv": [0.0, 0.42], "ev": [[0.10, "sfx", ["swing_fist", 0.9]]]},
		{"pose": "carry", "clasp": "slam", "only": "-b", "hold": [1.15, 0.0], "snap": 34.0, "when": SMALL, "dur": 0.55, "cancel": 0.42, "inv": [0.0, 0.3], "ev": [[0.13, "throw", {"dmg": 100, "r": 2.4, "stun": 2.0, "blunt": true, "heavy": true, "skull": 1.0, "x3": {"r": 3.6}, "x4": {"stun": 3.0}, "xa": {"dmg": 70, "more": true}}], [0.13, "rubble", {"k": "crater", "f": 1.0, "w": 1.2, "n": 0}]]},
		{"pose": "carry", "clasp": "over", "only": "a", "hold": [0.3, 1.5], "when": SMALL, "dur": 0.38, "armor": 2, "inv": [0.0, 0.38], "ev": [[0.0, "turn"], [0.08, "sfx", ["swing_fist", 0.9]]]},
		{"pose": "carry", "clasp": "slam", "only": "a", "hold": [1.15, 0.0], "snap": 34.0, "when": SMALL, "dur": 0.55, "cancel": 0.42, "inv": [0.0, 0.3], "ev": [[0.13, "throw", {"dmg": 70, "r": 2.4, "stun": 2.0, "blunt": true, "heavy": true, "skull": 1.0, "x3": {"r": 3.6}, "x4": {"stun": 3.0}}], [0.13, "rubble", {"k": "crater", "f": 1.0, "w": 1.2, "n": 0}]]},
		{"pose": "carry", "clasp": "slam", "only": "b", "aim": "keep", "hold": [0.5, 1.5], "when": SMALL, "dur": 0.55, "cancel": 0.42, "inv": [0.0, 0.3], "ev": [[0.02, "fling", {"to": "back", "dmg": 48, "blunt": true, "heavy": true, "push": {"v": 13.0, "ram": {"dmg": 62, "blunt": true, "heavy": true, "knock": 4.0, "stun": 1.4, "x3": {"stun": 2.6}}, "drop": {"dmg": 60, "blunt": true, "heavy": true}, "lie": 1.6, "x4": {"lie": 3.0}}}]]},
		{"anim": "knee", "when": BIG, "dur": 0.40, "a0": 0.15, "a1": 0.26, "dmg": 40, "blunt": true, "heavy": true, "reach": 1.9, "arc": 1.2, "lunge": 4.0, "armor": 2, "ev": [[0.17, "sfx", ["slam", 1.0, 1.0]]]},
		{"anim": "knee", "left": true, "when": BIG, "dur": 0.55, "a0": 0.17, "a1": 0.28, "dmg": 46, "blunt": true, "heavy": true, "leg": 2.2, "x4": {"leg": 3.0}, "reach": 1.9, "arc": 1.2, "lunge": 4.0, "armor": 2, "ev": [[0.19, "sfx", ["slam", 0.9, 2.0]]]}]},
	"f-tackle": {"cd": 8.0, "st": 18, "tag": "grab dash", "t2": "撲得更遠：九公尺", "t3": "錘下去時四周一起震", "t4": "多錘一下", "seq": [
		{"pose": "plunge_in", "aim": "foe", "once": true, "dur": 0.42, "armor": 2, "ev": [[0.0, "sfx", ["dodge", 0.7]], [0.0, "dash", {"d": 7.0, "T": 0.30, "to": "foe", "chase": true, "stop": 0.3, "ease": 1.3, "plain": true, "x2": {"d": 9.0}}], [0.16, "seize", {"r": 0.6, "quiet": true}], [0.22, "seize", {"r": 0.6, "quiet": true}], [0.28, "seize", {"r": 0.8, "quiet": true}], [0.36, "seize", {"r": 1.2}]]},
		{"pose": "sprawl", "when": "-got", "dur": 0.95, "cancel": 0.95, "end": true},
		{"pose": "plunge_in", "clasp": "hug", "hold": [0.85, 0.1], "dur": 0.08, "armor": 2, "ev": [[0.0, "wrench", {"dmg": 26, "blunt": true, "heavy": true}], [0.0, "sfx", ["slam", 0.95, 1.0]]]},
		{"anim": "hammer", "clasp": "back", "only": [4, "-a", "-b"], "hold": [0.95, 0.0], "when": SMALL, "dur": 0.50, "a0": 0.24, "a1": 0.34, "dmg": 0, "reach": 0.0, "arc": 0.1, "lunge": 0.0, "armor": 2, "ev": [[0.30, "wrench", {"dmg": 56, "blunt": true, "heavy": true}], [0.30, "sfx", ["slam", 0.85, 2.0]]]},
		{"anim": "hammer", "clasp": "back", "only": ["-a", "-b"], "hold": [0.95, 0.0], "when": SMALL, "dur": 0.72, "a0": 0.30, "a1": 0.42, "dmg": 0, "reach": 0.0, "arc": 0.1, "lunge": 0.0, "armor": 2, "ev": [[0.37, "throw", {"dmg": 84, "r": 1.2, "stun": 2.4, "blunt": true, "heavy": true, "skull": 1.0, "x3": {"r": 3.2}}], [0.37, "rubble", {"k": "crater", "f": 0.9, "w": 1.1, "n": 0}]]},
		{"pose": "shovel", "clasp": "hug", "only": "a", "hold": [0.85, 0.1], "when": SMALL, "march": 7.5, "steer": 1.0, "crush": true, "dur": 1.1, "x4": {"dur": 1.6}, "armor": 2, "tick": [0.2, "sfx", ["stomp", 0.9, -4.0]]},
		{"pose": "carry", "clasp": "slam", "only": "a", "aim": "keep", "hold": [1.05, 0.0], "when": ["got", "-big", "-walled"], "dur": 0.55, "cancel": 0.42, "ev": [[0.13, "throw", {"dmg": 84, "r": 1.2, "stun": 2.4, "blunt": true, "heavy": true, "skull": 1.0, "x3": {"r": 3.2}}], [0.13, "rubble", {"k": "crater", "f": 0.9, "w": 1.1, "n": 0}]]},
		{"anim": "lean", "clasp": "hug", "only": "a", "aim": "keep", "hold": [0.75, 0.1], "when": ["got", "-big", "walled"], "dur": 0.60, "a0": 0.08, "a1": 0.18, "dmg": 0, "reach": 0.0, "arc": 0.1, "lunge": 0.0, "ev": [[0.10, "throw", {"dmg": 168, "r": 1.2, "stun": 3.0, "blunt": true, "heavy": true, "skull": 1.0, "x3": {"r": 3.2}}], [0.10, "shake", {"k": 0.8}], [0.10, "rubble", {"k": "crater", "f": 1.0, "w": 1.6, "n": 3}]]},
		{"pose": "straddle", "gnaw": true, "clasp": "back", "only": "b", "hold": [0.45, 0.0], "when": SMALL, "dur": 1.40, "x4": {"dur": 1.90}, "tick": [0.24, "wrench", {"dmg": 22, "blunt": true}]},
		{"anim": "hammer", "clasp": "back", "only": "b", "hold": [0.8, 0.0], "when": SMALL, "dur": 0.60, "a0": 0.24, "a1": 0.34, "dmg": 0, "reach": 0.0, "arc": 0.1, "lunge": 0.0, "ev": [[0.30, "throw", {"dmg": 44, "r": 1.2, "stun": 2.0, "blunt": true, "heavy": true, "skull": 1.0, "x3": {"r": 3.2}}]]},
		{"anim": "lean", "when": BIG, "dur": 0.42, "a0": 0.12, "a1": 0.24, "dmg": 30, "blunt": true, "heavy": true, "poise": 2.6, "reach": 1.9, "arc": 1.3, "lunge": 6.0, "armor": 2, "ev": [[0.14, "sfx", ["slam", 0.85, 2.0]]]},
		{"anim": "hammer", "when": BIG, "dur": 0.72, "a0": 0.28, "a1": 0.40, "dmg": 52, "blunt": true, "heavy": true, "poise": 2.6, "reach": 2.0, "arc": 1.2, "lunge": 3.0, "armor": 2, "x4": {"dmg": 82}, "ev": [[0.34, "shake", {"k": 0.4}]]}]},
	"f-swing": {"cd": 9.0, "st": 20, "tag": "grab spin", "t2": "丟得更遠", "t3": "多轉兩圈", "t4": "被砸中的敵人跌倒", "seq": [
		{"pose": "grab", "aim": "foe", "dur": 0.30, "inv": [0.1, 0.4], "ev": [[0.0, "dash", {"d": 3.5, "T": 0.15, "to": "foe", "stop": 0.4, "plain": true}], [0.13, "seize", {"r": 0.9, "quiet": true}], [0.19, "seize", {"r": 1.1}]]}, MISS,
		{"pose": "carry", "clasp": "swing", "hold": [1.55, 0.3], "when": SMALL, "whirl": 3.0, "ramp": 1.7, "dur": 1.40, "armor": 2, "mow": {"dmg": 30, "blunt": true, "heavy": true, "knock": 7.0, "gap": 0.35, "xb": {"floor": 1.8, "knock": 3.0}}, "x3": {"whirl": 5.0, "dur": 1.90}, "xa": {"walk": 2.8, "dur": 1.90, "x3": {"dur": 2.60}}, "xb": {"clasp": "drag", "hold": [1.5, 0.0]}, "tick": [0.28, "sfx", ["swing_fist", 0.9]]},
		{"anim": "palm", "clasp": "swing", "aim": "keep", "hold": [1.55, 0.4], "when": SMALL, "dur": 0.62, "a0": 0.06, "a1": 0.14, "dmg": 0, "reach": 0.0, "arc": 0.1, "lunge": 0.0, "ev": [[0.07, "fling", {"dmg": 50, "blunt": true, "heavy": true, "xb": {"dmg": 35, "push": {"v": 13.0, "x2": {"v": 18.0}, "ram": {"dmg": 42, "blunt": true, "heavy": true, "knock": 5.0, "x4": {"floor": 2.2}}, "drop": {"dmg": 42, "blunt": true, "heavy": true}, "lie": 1.8}},
			"push": {"v": 13.0, "x2": {"v": 18.0}, "ram": {"dmg": 60, "blunt": true, "heavy": true, "knock": 5.0, "x4": {"floor": 2.2}}, "drop": {"dmg": 60, "blunt": true, "heavy": true}, "lie": 1.8}}]]},
		{"pose": "duck", "when": BIG, "aim": "keep", "through": true, "dur": 0.30, "inv": [0.0, 0.3], "ev": [[0.0, "sfx", ["swing_fist", 1.0]], [0.0, "dash", {"d": 6.0, "T": 0.24, "to": "behind", "plain": true}]]},
		{"anim": "round", "spin": 1.0, "when": BIG, "aim": "foe", "dur": 0.66, "a0": 0.24, "a1": 0.38, "dmg": 86, "blunt": true, "heavy": true, "reach": 2.4, "arc": 1.6, "lunge": 4.0, "armor": 2, "x3": {"dmg": 112}, "ev": [[0.18, "sfx", ["swing_fist", 0.8, 2.0]], [0.34, "shake", {"k": 0.35}]]}]},
	"f-toss": {"cd": 9.0, "st": 18, "tag": "grab", "recast": {"buff": "falling", "at": 4, "T": 1.3, "how": "let", "cue": "看準了放開接住", "name": "接住"}, "t2": "拋得更高，掉下來更痛", "t3": "接住之後砸得更開", "t4": "接得住的時間更長", "seq": [
		{"pose": "grab", "aim": "foe", "dur": 0.30, "inv": [0.1, 0.4], "ev": [[0.0, "dash", {"d": 3.5, "T": 0.15, "to": "foe", "stop": 0.4, "plain": true}], [0.13, "seize", {"r": 0.9, "quiet": true}], [0.19, "seize", {"r": 1.1}]]}, MISS,
		{"pose": "pitch", "clasp": "hug", "hold": [0.7, 0.3], "when": SMALL, "dur": 0.44, "cancel": 0.36, "armor": 2, "end": true, "ev": [[0.24, "lob", {"dmg": 36, "blunt": true, "v": 10.0, "drop": {"dmg": 40, "blunt": true, "heavy": true, "x2": {"dmg": 60}}, "x2": {"v": 12.0}}]]},
		{"anim": "upper", "when": BIG, "dur": 0.46, "cancel": 0.36, "a0": 0.16, "a1": 0.28, "dmg": 0, "reach": 0.0, "arc": 0.1, "lunge": 3.0, "armor": 2, "end": true, "ev": [[0.20, "lob", {"dmg": 56, "blunt": true, "heavy": true, "v": 0.0, "x2": {"dmg": 72}}]]},
		{"pose": "await", "aim": "foe", "dur": 0.32, "once": true, "inv": [0.0, 0.32], "tick": [0.04, "snag", {"high": 2.4, "lo": 0.55, "x4": {"high": 3.6}, "xa": {"air": true}}]},
		{"pose": "lurch", "when": "-got", "dur": 0.50, "cancel": 0.50, "end": true, "ev": [[0.0, "say", "沒接住"]]},
		{"pose": "carry", "clasp": "slam", "only": ["-a", "-b"], "hold": [1.15, 0.0], "snap": 30.0, "when": SMALL, "dur": 0.60, "cancel": 0.46, "inv": [0.0, 0.3], "end": true, "ev": [[0.15, "throw", {"dmg": 130, "r": 2.4, "stun": 2.4, "blunt": true, "heavy": true, "skull": 1.0, "x3": {"r": 3.8}}], [0.15, "rubble", {"k": "crater", "f": 1.0, "w": 1.7, "n": 5, "ring": 1.2}]]},
		{"anim": "plunge", "clasp": "invert", "only": "a", "hold": [0.45, 0.3], "when": SMALL, "swoop": 13.0, "dur": 1.0, "a0": 0.05, "a1": 0.16, "dmg": 0, "reach": 0.0, "arc": 0.1, "inv": [0.0, 1.0], "end": true, "onland": [["throw", {"dmg": 104, "r": 2.4, "stun": 2.4, "blunt": true, "heavy": true, "skull": 1.0, "x3": {"r": 3.8}}], ["rubble", {"k": "crater", "f": 0.6, "w": 1.7, "n": 5, "ring": 1.2}], ["shake", {"k": 0.6}]]},
		{"anim": "round", "clasp": "hug", "only": "b", "hold": [1.0, 0.7], "when": SMALL, "dur": 0.62, "a0": 0.12, "a1": 0.24, "dmg": 0, "reach": 0.0, "arc": 0.1, "lunge": 0.0, "end": true, "ev": [[0.16, "fling", {"dmg": 82, "blunt": true, "heavy": true, "push": {"v": 17.0, "ram": {"dmg": 60, "blunt": true, "heavy": true, "floor": 2.0, "knock": 4.0}, "drop": {"dmg": 48, "blunt": true, "heavy": true, "x3": {"r": 2.4}}, "lie": 2.0}}], [0.16, "sfx", ["slam", 0.8, 3.0]]]},
		{"anim": "knee", "when": BIG, "aim": "foe", "dur": 0.62, "a0": 0.14, "a1": 0.26, "dmg": 110, "blunt": true, "heavy": true, "poise": 1.8, "reach": 2.0, "arc": 1.3, "lunge": 6.0, "armor": 2, "ev": [[0.17, "sfx", ["slam", 0.8, 3.0]], [0.18, "shake", {"k": 0.45}]]}]},
	"f-drop": {"tag": "grab air", "t2": "落地的震波更大", "t3": "跳得更高，摔得更重", "t4": "四周的敵人全部跌倒", "seq": [
		{"pose": "grab", "aim": "foe", "dur": 0.34, "gloom": 0.4, "inv": [0.0, 0.5], "ev": [[0.0, "sfx", ["charge_might", 1.4, -3.0]], [0.0, "dash", {"d": 8.0, "T": 0.20, "to": "foe", "stop": 0.4}], [0.17, "seize", {"r": 0.9, "quiet": true}], [0.24, "seize", {"r": 1.2}]]}, MISS,
		{"pose": "carry", "clasp": "invert", "hold": [0.45, 0.5], "when": SMALL, "dur": 0.34, "gloom": 0.45, "inv": [0.0, 0.5]},
		{"pose": "carry", "clasp": "invert", "hold": [0.45, 0.5], "when": SMALL, "dur": 0.80, "gloom": 0.5, "inv": [0.0, 1.0], "xx": {"spin": 2.0, "dur": 1.0}, "ev": [[0.0, "sfx", ["jump", 0.6]], [0.0, "soar", {"v": 12.5, "d": 1.0, "T": 0.85, "to": "front", "x3": {"v": 14.5}, "xx": {"v": 17.5}}]]},
		{"anim": "plunge", "clasp": "invert", "hold": [0.45, 0.4], "when": SMALL, "swoop": 15.0, "dur": 1.0, "a0": 0.05, "a1": 0.16, "dmg": 0, "reach": 0.0, "arc": 0.1, "gloom": 0.45, "inv": [0.0, 1.2], "onland": [["hit", {"r": 6.5, "dmg": 20, "blunt": true, "knock": -15.0}, "x"], ["throw", {"dmg": 230, "r": 3.8, "stun": 3.0, "blunt": true, "heavy": true, "skull": 1.3, "x2": {"r": 5.4}, "x3": {"dmg": 270}}],
			["hit", {"r": 3.8, "dmg": 30, "blunt": true, "heavy": true, "floor": 2.6, "x2": {"r": 5.4}}, 4], ["rubble", {"k": "crater", "f": 0.5, "w": 2.8, "n": 9, "ring": 1.7}], ["sfx", ["slam", 0.7, 4.0]], ["shake", {"k": 1.2}]]},
		{"pose": "leap", "when": BIG, "dur": 0.70, "gloom": 0.5, "inv": [0.0, 1.0], "ev": [[0.0, "sfx", ["jump", 0.6]], [0.0, "soar", {"v": 11.5, "d": 2.5, "T": 0.80, "to": "foe", "gap": 0.35, "x3": {"v": 13.0}, "xx": {"v": 15.5}}]]},
		{"anim": "hammer", "when": BIG, "swoop": 15.0, "dur": 1.2, "a0": 0.10, "a1": 0.26, "dmg": 0, "reach": 0.0, "arc": 0.1, "lunge": 0.0, "gloom": 0.45, "inv": [0.0, 1.2], "onland": [["hit", {"r": 6.5, "dmg": 20, "blunt": true, "knock": -15.0}, "x"], ["throw", {"dmg": 200, "r": 3.8, "stun": 3.0, "blunt": true, "heavy": true, "skull": 1.3, "x2": {"r": 5.4}, "x3": {"dmg": 235}}],
			["hit", {"r": 3.8, "dmg": 30, "blunt": true, "heavy": true, "floor": 2.6, "x2": {"r": 5.4}}, 4], ["rubble", {"k": "crater", "f": 0.5, "w": 2.8, "n": 9, "ring": 1.7}], ["sfx", ["slam", 0.7, 4.0]], ["shake", {"k": 1.2}]]},
		{"pose": "straddle", "only": "x", "dur": 0.80, "cancel": 0.60, "gloom": 0.45, "inv": [0.0, 0.6], "ev": [[0.30, "burst", {"r": 6.0, "dmg": 170, "blunt": true, "stun": 2.6, "lift": 5.0, "heavy": true}], [0.30, "rubble", {"k": "crater", "f": 0.3, "w": 3.4, "n": 11, "ring": 2.6}], [0.30, "shake", {"k": 1.5}]]}]},
	# ---------- 摔角手・鎖技 ----------
	"f-lock": {"cd": 10.0, "st": 16, "tag": "grab lock", "t2": "緩慢與破甲延長到八秒", "t3": "多扭兩下", "t4": "六秒內不能撲、不能衝", "seq": [
		{"pose": "grab", "aim": "foe", "dur": 0.30, "inv": [0.1, 0.4], "ev": [[0.0, "dash", {"d": 3.5, "T": 0.15, "to": "foe", "stop": 0.4, "plain": true}], [0.13, "seize", {"r": 0.9, "quiet": true}], [0.19, "seize", {"r": 1.1}]]}, MISS,
		{"pose": "twist", "clasp": "side", "hold": [0.80, 0.0], "when": SMALL, "dur": 0.34, "armor": 2, "rep": [3, 5], "xa": {"rep": [1, 1]}, "xb": {"walk": 2.2}, "ev": [[0.10, "wrench", {"dmg": 28, "blunt": true, "heavy": true}]]},
		{"pose": "twist", "clasp": "side", "hold": [0.80, 0.0], "when": SMALL, "dur": 0.46, "cancel": 0.32, "armor": 2, "xb": {"walk": 2.2}, "ev": [[0.12, "throw", {"dmg": 44, "slow": 6.0, "crack": 6.0, "stun": 1.4, "blunt": true, "heavy": true, "x2": {"slow": 8.0, "crack": 8.0}, "x4": {"maim": 6.0}}], [0.12, "sfx", ["bone", 0.9, 3.0]]]},
		{"pose": "twist", "when": BIG, "aim": "foe", "dur": 0.34, "rep": [3, 5], "xa": {"rep": [1, 1]}, "ev": [[0.10, "wrench", {"dmg": 32, "blunt": true, "heavy": true}]]},
		{"pose": "twist", "when": BIG, "aim": "foe", "dur": 0.46, "cancel": 0.32, "ev": [[0.12, "wrench", {"dmg": 54, "slow": 6.0, "crack": 6.0, "maim": 6.0, "blunt": true, "heavy": true, "x2": {"slow": 8.0, "crack": 8.0}, "x4": {"maim": 12.0}}], [0.12, "sfx", ["bone", 0.9, 3.0]]]}]},
	"f-catch": {"cd": 9.0, "st": 8, "tag": "grab lock", "t2": "等得更久：兩秒", "t3": "接住之後砸得更重，地面裂開一圈", "t4": "接住就回復 20 點耐力", "seq": [
		{"pose": "await", "dur": 1.2, "aim": "foe", "guard": "counter", "upto": 3, "cry": "接住了", "hit_to": 1, "miss_to": 6, "pan": 3.0, "x2": {"dur": 2.0}},
		{"pose": "grab", "aim": "keep", "dur": 0.14, "inv": [0.0, 0.5], "ev": [[0.0, "snatch"], [0.0, "gain", {"st": 20.0}, 4]]},
		{"pose": "carry", "clasp": "over", "hold": [0.3, 1.5], "when": SMALL, "dur": 0.36, "armor": 2, "inv": [0.0, 0.5], "ev": [[0.08, "sfx", ["swing_fist", 0.9]]]},
		{"pose": "carry", "clasp": "slam", "hold": [1.15, 0.0], "snap": 34.0, "when": SMALL, "dur": 0.60, "cancel": 0.44, "inv": [0.0, 0.5], "end": true, "ev": [[0.13, "throw", {"dmg": 150, "r": 2.4, "stun": 2.4, "blunt": true, "heavy": true, "skull": 1.0, "x3": {"dmg": 190, "r": 4.0}}], [0.13, "rubble", {"k": "crater", "f": 1.0, "w": 1.3, "n": 0, "x3": {"w": 2.0, "n": 7, "ring": 1.6}}]],
			"xa": {"aim": "keep", "ev": [[0.10, "fling", {"dmg": 70, "blunt": true, "heavy": true, "push": {"v": 16.0, "ram": {"dmg": 90, "blunt": true, "heavy": true, "knock": 5.0, "x3": {"dmg": 120, "floor": 2.0}}, "drop": {"dmg": 80, "blunt": true, "heavy": true, "x3": {"dmg": 110}}, "lie": 2.0}}]]},
			"xb": {"pose": "twist", "clasp": "side", "hold": [0.80, 0.0], "ev": [[0.12, "throw", {"dmg": 105, "slow": 8.0, "crack": 8.0, "maim": 4.0, "stun": 1.4, "blunt": true, "heavy": true, "x3": {"dmg": 133}}], [0.12, "sfx", ["bone", 0.9, 3.0]]]}},
		{"anim": "palm", "when": ["big", "rushing"], "aim": "keep", "dur": 0.66, "a0": 0.08, "a1": 0.18, "dmg": 0, "reach": 0.0, "arc": 0.1, "lunge": 0.0, "inv": [0.0, 0.5], "end": true, "ev": [[0.10, "wrench", {"dmg": 112, "fell": 2.8, "poise": 2.0, "blunt": true, "heavy": true, "x3": {"dmg": 144}, "xb": {"slow": 8.0, "crack": 8.0}}], [0.10, "shake", {"k": 0.6}], [0.10, "sfx", ["punch_heavy", 0.9, 1.0]]]},
		{"anim": "lean", "when": ["big", "-rushing"], "aim": "keep", "dur": 0.60, "a0": 0.10, "a1": 0.22, "dmg": 0, "reach": 0.0, "arc": 0.1, "lunge": 5.0, "inv": [0.0, 0.4], "end": true, "ev": [[0.15, "wrench", {"dmg": 112, "poise": 0.5, "blunt": true, "heavy": true, "x3": {"dmg": 144}, "xb": {"slow": 8.0, "crack": 8.0}}], [0.15, "shake", {"k": 0.45}]]},
		{"pose": "lurch", "dur": 0.60, "cancel": 0.60}]},
	"f-pin": {"cd": 8.0, "st": 14, "tag": "kick lock", "t2": "掃得更寬", "t3": "壓得更久：三秒", "t4": "放開之前補一肘", "seq": [
		{"pose": "kick", "aim": "foe", "dur": 0.60, "ev": [[0.0, "dash", {"d": 1.6, "T": 0.14, "to": "foe", "stop": 0.9, "plain": true}], [0.12, "sfx", ["swing_fist", 0.9]], [0.18, "hit", {"r": 2.0, "dmg": 46, "blunt": true, "heavy": true, "ground": true, "floor": 2.4, "leg": 2.0, "x2": {"r": 2.9}}], [0.19, "size", {"r": 1.6}], [0.20, "dust", {"n": 6}]]},
		{"pose": "kick", "only": "b", "left": true, "dur": 0.66, "ev": [[0.12, "sfx", ["swing_fist", 0.8, 2.0]], [0.18, "hit", {"r": 3.0, "dmg": 62, "blunt": true, "heavy": true, "ground": true, "floor": 2.8, "knock": 5.0, "x2": {"r": 3.9}, "x3": {"floor": 3.6}, "x4": {"dmg": 90}}], [0.20, "dust", {"n": 10}]]},
		{"pose": "straddle", "only": "-b", "aim": "keep", "when": SMALL, "dur": 2.12, "armor": 2, "clinch": {"r": 2.4, "T": 2.0, "flat": true, "x3": {"T": 3.0}, "press": {"dmg": 26, "blunt": true, "heavy": true}, "xa": {"gap": 0.24, "cut": {"dmg": 17, "blunt": true}}}, "x3": {"dur": 3.12}, "xa": {"armor": 1, "gnaw": true}, "ev": [[0.0, "dash", {"d": 2.6, "T": 0.12, "to": "foe", "stop": 0.05, "plain": true}]]},
		{"anim": "elbow", "only": [4, "-b"], "when": SMALL, "dur": 0.50, "a0": 0.16, "a1": 0.26, "dmg": 48, "blunt": true, "heavy": true, "reach": 1.9, "arc": 1.4, "lunge": 0.0},
		{"anim": "stomp", "only": "-b", "when": BIG, "aim": "foe", "dur": 0.62, "a0": 0.22, "a1": 0.34, "dmg": 76, "blunt": true, "heavy": true, "slow": 4.0, "x4": {"dmg": 116}, "reach": 2.0, "arc": 1.2, "lunge": 4.0, "ev": [[0.30, "shake", {"k": 0.35}]]}]},
	"f-choke": {"cd": 12.0, "st": 12, "tag": "grab lock", "t2": "勒的時候少耗三成耐力", "t3": "倒得更久", "t4": "放手之前補一肘", "seq": [
		{"pose": "duck", "aim": "foe", "through": true, "dur": 0.32, "inv": [0.0, 0.32], "ev": [[0.0, "dash", {"d": 5.0, "T": 0.22, "to": "behind", "plain": true}], [0.24, "mount", {"r": 1.6, "soft": true}]]},
		{"pose": "lurch", "when": "-got", "dur": 0.50, "cancel": 0.50, "end": true, "ev": [[0.0, "say", "沒搆到"]]},
		{"pose": "strangle", "clasp": "neck", "hold": [0.60, 0.15], "when": ["got", "-mount"], "dur": 1.40, "armor": 2, "xa": {"walk": 2.2}, "tick": [0.35, "wrench", {"dmg": 14, "blunt": true, "xb": {"dmg": 30}}]},
		{"pose": "strangle", "clasp": "neck", "hold": [0.60, 0.15], "when": ["got", "-mount"], "dur": 0.40, "ev": [[0.12, "throw", {"dmg": 44, "stun": 3.6, "blunt": true, "heavy": true, "x3": {"stun": 5.0}, "xb": {"stun": 1.0}}]]},
		{"pose": "strangle", "when": "mount", "dur": 8.0, "cling": {"b": 0.10, "up": 0.80, "st": 14.0}, "x2": {"cling": {"b": 0.10, "up": 0.80, "st": 9.8}}, "strain": {"T": 5.0, "wild": 2.0, "dmg": 110, "blunt": true, "heavy": true, "fell": 3.0, "x3": {"fell": 4.4}, "xb": {"T": 999.0}},
			"xa": {"cling": {"b": 0.10, "up": 0.80, "st": 14.0, "steer": 2.4}, "x2": {"cling": {"b": 0.10, "up": 0.80, "st": 9.8, "steer": 2.4}}}, "xb": {"tick": [0.5, "wrench", {"dmg": 17, "blunt": true, "heavy": true}]}},
		{"anim": "elbow", "only": 4, "when": "got", "aim": "foe", "dur": 0.50, "a0": 0.14, "a1": 0.26, "dmg": 52, "blunt": true, "heavy": true, "reach": 2.2, "arc": 1.6, "lunge": 3.0}]},
	"f-forge": {"tag": "grab lock", "t2": "每一摔的震波更大", "t3": "多摔兩次", "t4": "最後一摔破甲八秒", "seq": [
		{"pose": "grab", "aim": "foe", "dur": 0.34, "gloom": 0.5, "inv": [0.0, 0.5], "ev": [[0.0, "sfx", ["charge_might", 1.1, 3.0]], [0.0, "dash", {"d": 9.0, "T": 0.20, "to": "foe", "stop": 0.4}], [0.17, "seize", {"r": 0.9, "quiet": true}], [0.24, "seize", {"r": 1.2}]]}, MISS,
		{"pose": "carry", "clasp": "over", "hold": [0.3, 1.5], "when": SMALL, "dur": 0.30, "gloom": 0.5, "inv": [0.0, 0.4], "ev": [[0.0, "turn"], [0.06, "sfx", ["swing_fist", 0.9]]]},
		{"pose": "carry", "clasp": "slam", "hold": [1.15, 0.0], "snap": 38.0, "when": SMALL, "dur": 0.32, "gloom": 0.5, "inv": [0.0, 0.4], "again": [3, 5, 2], "ev": [[0.12, "throw", {"dmg": 60, "r": 2.4, "stun": 1.6, "more": true, "blunt": true, "heavy": true, "skull": 1.0, "x2": {"r": 3.4}}], [0.12, "rubble", {"k": "crater", "f": 1.0, "w": 1.3, "n": 0}]]},
		{"anim": "hook", "left": true, "when": BIG, "dur": 0.32, "a0": 0.12, "a1": 0.22, "dmg": 42, "blunt": true, "heavy": true, "reach": 2.1, "arc": 1.3, "lunge": 3.0, "gloom": 0.5, "x2": {"dmg": 46}},
		{"anim": "hammer", "when": BIG, "dur": 0.38, "a0": 0.15, "a1": 0.26, "dmg": 48, "blunt": true, "heavy": true, "reach": 2.1, "arc": 1.2, "lunge": 3.0, "gloom": 0.5, "again": [2, 3, 4], "x2": {"dmg": 52}, "ev": [[0.2, "shake", {"k": 0.35}]]},
		{"pose": "twist", "only": "x", "clasp": "side", "hold": [0.80, 0.0], "when": "got", "dur": 0.24, "rep": [4, 4], "gloom": 0.55, "inv": [0.0, 0.3], "ev": [[0.08, "wrench", {"dmg": 24, "blunt": true, "heavy": true, "slow": 8.0, "maim": 8.0}]]},
		{"pose": "carry", "clasp": "invert", "hold": [0.45, 0.5], "when": SMALL, "spin": 2.0, "dur": 1.0, "gloom": 0.6, "inv": [0.0, 1.2], "ev": [[0.0, "sfx", ["jump", 0.5]], [0.0, "leap", {"v": 15.5, "d": 1.0, "T": 1.0, "to": "front"}]]},
		{"anim": "plunge", "clasp": "invert", "hold": [0.45, 0.4], "when": SMALL, "swoop": 17.0, "dur": 1.2, "a0": 0.05, "a1": 0.16, "dmg": 0, "reach": 0.0, "arc": 0.1, "gloom": 0.5, "inv": [0.0, 1.3], "onland": [["throw", {"dmg": 230, "r": 4.6, "stun": 3.2, "blunt": true, "heavy": true, "skull": 1.4, "x4": {"crack": 8.0}}], ["rubble", {"k": "crater", "f": 0.5, "w": 3.2, "n": 10, "ring": 2.0}], ["sfx", ["quake", 1.0, 1.0]], ["shake", {"k": 1.5}]]},
		{"pose": "leap", "when": BIG, "dur": 0.80, "gloom": 0.6, "inv": [0.0, 1.0], "ev": [[0.0, "sfx", ["jump", 0.5]], [0.0, "leap", {"v": 13.0, "d": 2.5, "T": 0.90, "to": "foe", "gap": 0.35}]]},
		{"anim": "hammer", "when": BIG, "swoop": 17.0, "dur": 1.2, "a0": 0.10, "a1": 0.26, "dmg": 0, "reach": 0.0, "arc": 0.1, "lunge": 0.0, "gloom": 0.5, "inv": [0.0, 1.3], "onland": [["keel", {"T": 3.0}, "x"], ["throw", {"dmg": 160, "r": 4.6, "stun": 3.2, "blunt": true, "heavy": true, "skull": 1.4, "x4": {"crack": 8.0}}], ["rubble", {"k": "crater", "f": 0.5, "w": 3.2, "n": 10, "ring": 2.0}], ["sfx", ["quake", 1.0, 1.0]], ["shake", {"k": 1.5}]]}]},
}
