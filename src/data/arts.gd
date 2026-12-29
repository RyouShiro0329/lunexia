class_name Arts
## 九種武器的技能樹與招式。資料在 src/data/arts/，一種武器一個檔；這裡讀進來、排位置、回答查詢。
## 名稱、效果、數值都是提案，主人可以改。
##
## 節點：[id, 名稱, 種類, 說明, 其他]。種類 p 被動、a 招式、c 核心、x 進階（把前面學過的某一招改掉）
##   被動的「其他」是效果清單 [[鍵, 標籤, 每級數值], ...]，說明裡的 {0}、{1} 會換成目前等級的數值
##   進階的「其他」是要改的那一招的 id，改了什麼寫在那一招的 xx 裡
## 舊版（2026-12-25 起已經沒有武器在用，讀取的程式還留著）：通用頁固定 7 格、職業頁固定 13 格，順序見 COMMON_AT、JOB_AT，位置與連線由順序決定。
## 新版（主人 2026-12-24 同意的骨架，九種武器與了白都是這種）：一排四格，空格寫 null，一直欄由上往下接。
##   每一排要多少熟練度見 COMMON_ROWS、JOB_ROWS。職業頁左兩欄、右兩欄是兩條路線（side 0、1），名稱寫在職業的 paths。
##   被動上限 5 級，後面再接 [滿級的說明, 滿級的效果]。多出三種：
##   b 動作：1 點，「其他」是效果清單。s 二選一：1 點，「其他」是要改的那一招，再接 [[名稱, 說明], [名稱, 說明]]，改了什麼寫在那一招的 xa、xb 裡。
##   e 覺醒：1 點，「其他」是要改的那個核心，同一條路線要先投 ESSENCE 點，改了什麼寫在那個核心的 xx 與 only "x" 裡
## 兩兩搭配（法杖，主人 2026-12-24）：職業不寫 grid，改寫 half（一排兩格：外欄、內欄）、path（路線名稱與說明）、el（屬性標籤）。
##   選職業是選主屬性，另外再挑第二屬性。每種搭配在程式裡各算一個職業，編號＝主屬性 × span ＋ 第幾個第二屬性；主屬性放左邊，第二屬性左右翻過來放右邊。
##   同一格在不同搭配裡的位置不同，所以要問位置、路線時 node() 要給職業編號。職業的 own 是主屬性的標籤
## INFO 的 rev 是這棵樹改版過幾次，was 是上一版的職業編號現在變成幾號（-1 是收起來了，要重選）
##   核心的前置是同一條路線的左右兩欄，兩邊都要到。職業只有一個名字（name），轉職寫「一轉、二轉、三轉」（主人 2026-12-24）
##
## 招式：cd 冷卻、st 耐力、mp 魔力、tag 標籤（被動照標籤加成）、need 需要什麼、seq 依序做的動作、
##   t2、t3、t4 第 5、10、15 級多了什麼（給人看的說明；沒寫 t2 的，第 5 級是冷卻縮短 15%、核心量表 85% 就能放）、
##   xa、xb、xx 寫在招式最外層時，換掉冷卻、耐力、魔力、recast。recast {buff, at, T}：身上還有這個增益時再按一次，不管冷卻、不花魔力，直接從第 at 個動作開始，stock 是剩下幾成（T 秒算滿），寫 pay 就是每次都再耗一次耐力。
##     親手按鍵時第二段怎麼發動（見 Holds）：how "chain" 按著自動接下一次、"let" 放開的那一刻發動（eager 點一下就是馬上發動，cue 是按著時畫面上的提示），沒寫 how 就是另外再點一下；name 是可以發動時按鍵上換成的字
##   loop 整串重複 [平常幾次, 第 10 級幾次]、read 剛格擋或看破時不管冷卻，傷害乘上這個倍率
## 動作有 anim 就是揮砍（欄位同 Weapons，拳腳的動作在 Fists），有 pose 就是擺姿勢（ArtPoses）。共同欄位：
##   dur 全長、cancel 幾秒後可以接下一招、aim 出手前轉向、inv 無敵 [起, 訖]、armor 這段動作的抵抗是幾級（見 Grit，沒寫是一級；核心技能一律三級）、through 穿過敵人、sheathed 刀在鞘裡、
##   left 用左手（動作左右對調）、rep 重複 [平常, 第 10 級]（四個數字就是每一段各幾次）、again 跳回第幾個動作一起重複 [平常幾輪, 第 10 級幾輪, 第幾個]、ev 事件 [時間, 名稱, 參數, 條件]、tick 每隔幾秒做一次 [間隔, 名稱, 參數]、
##   guard 架式（counter 反擊、wall 擋、soak 吸收、spear 架槍）、hit_to 被打中跳到第幾個、miss_to 沒事發生跳到第幾個、calm 沒被打到也不算露出破綻、end 做完就結束、
##   release 親手按鍵是放開就接下一個動作，電腦與測試是再按一次提早放（見 Holds）、walk 可以走多快（揮砍也能寫，就是邊走邊揮）、hover 浮在多高、hang 在空中慢慢落下、gloom 四周變暗、onland 落地時的事件、
##   chant 詠唱的咒文（長度受詠唱速度影響）、hold 抓著的敵人放在哪裡 [前, 上]、cam 運鏡 [注視高度, 仰角, 距離, 視角, 快慢, 左右, 畫面歪幾度, 往後拉開的快慢, 至少繞到側面幾弧度]（後四個可以不寫；除了快慢與側面都是加減多少）、
##   only 有條件才做的動作（有 hit_to、miss_to 的招式不能用，編號會跑掉）。條件：2、3、4 是強化到第幾段（第 5、10、15 級）、"x" 是學了進階、"-x" 是還沒學、
##   "a"、"b" 是二選一選了哪個、"-a"、"-b" 是沒選那個，寫成陣列就是全部都要成立
##   when 做到這裡才看的條件，不成立就跳過這個動作：hit 這一招打中過人、miss 還沒打中、bounce 撞上比自己重的、clash 打中時對方正在出手、mount 正掛在大型敵人身上，前面加減號是反過來。
##   store 蓄滿要幾秒：這個動作期間 ctx.stock 從 0 慢慢加到 1。後面的動作與事件寫 most {欄位: 蓄滿時的數值}，就照蓄了多少在兩個數字之間取。cap 最多蓄到幾成
##   march 自己一直往前跑多快，推桿每秒只能轉 steer 弧度
##   cling 掛在大型敵人身上（先用事件 mount 抓住）：{b 離牠中心往背後幾個身體半徑, to 走到哪裡, up 站在牠身高的幾成, turn 面向尾巴, st 每秒耗多少耐力, steer 牠會被拉著往推桿的方向走}，耐力見底就被甩下來
##   leave 親手按鍵是放開、電腦與測試是再按一次，就直接跳到最後一個動作、meet [幾秒之後, 幾公尺] 跑到敵人跟前就接下一個動作
##   x2、x3、x4 強化到那一段時換掉的欄位、xx 學了進階時換掉的欄位、xa、xb 二選一換掉的欄位（裡面還可以再寫 x2～x4）
##   meet 不寫 march 也能用：敵人走進幾公尺內就接下一個動作，後面的動作可以寫 when "met"。relay [旗標, 第幾個, 最多幾輪, 回復幾成生命]：這一輪有那個旗標（kill 是打死了人）就補血、跳回去再來一輪。saya 左手抽出刀鞘來用
##   slip 這段無敵的時間裡躲過攻擊，算一次看破（when 用 slipped；fooled 是躲過了，或打中時對方正在出手）
##   aim 還可以寫 stick 照推桿的方向、不看敵人。stale 是 aim "next" 找不到別人、又打回同一隻時，傷害剩下幾成（事件 dash 的 cut 也一樣減）。one 只打得到這一招最先盯上的那一隻
##   upto counter 架式最多撥得開幾級的打斷，超過的與整片的攻擊照樣挨打。braced 這個架式剛擋下攻擊時，下一次出手的傷害乘多少
##   clinch 壓住面前那一隻：{r 多近, T 幾秒（頭目減半）, gap 每隔幾秒割一次, cut 割的那一下}，抵抗三級的壓不住；動作另外寫 walk 就能拖著走
## 明鏡 guard "mirror"：誰出手就還誰一刀 answer（寫 r 就是斬遍四周），full 次算滿，越多次 stock 越高；架式不會散
## counter 架式還可以寫：stop 擋下時頓幾秒、reel 出手的小型敵人站不穩（頭目照樣累積失衡）、lend 喊話帶上挨了多重。挨的那一下會記進 soak，後面的命中欄位寫 soak 就會照倍率加上去
## 姿勢 bury：把劍插進地裡撐著，花 T 秒從 from 走到 to（0～1 插下去、1～2 被打得往後退、3～4 把劍拔出來）。shove 被推著往後退，一開始每秒幾公尺
## 姿勢 charge：of 照哪個揮砍的起手蓄力、still 出手前完全靜止幾秒、coil 四周的光一圈一圈往劍上收、blaze 腳邊的氣焰一陣一陣炸開。揮砍的 keep 斬完停在那個姿勢多久（2.45 是一般的，3 是停到動作做完）。
##   畫面用的事件：sweep 全身橫掃的刀光、gather 光往劍身收、flash 白閃與暗幕（rush 畫面往四周拉開的模糊）、
##   scar 地上的切口或爪痕（crack 沿著外圈多裂幾道）、gust 風壓掃過草地、bloom 一圈月牙往外綻開（以上都只是畫面）；shade 影子留在原地，慢一拍炸開，會傷人
## 原地的大範圍斬擊 reap：欄位見 src/combat/reap.gd。揮砍的動作不寫 dmg 就只有姿勢，傷害由事件算
## 貼著地面往前刨的爪痕 rake：欄位見 src/combat/rake.gd
## 重劍砸地 rubble：拉近、犁地、撩起、直劈、砸裂地面、炸開的光，欄位見 src/combat/rubble.gd。動作寫 ease（大於 1）就是起步慢、愈揮愈快
## 砍中的敵人整隻轟飛 hurl（寫在 reap 裡）、立劍時腳下的一輪月光 pool：欄位見 src/combat/hurl.gd
## 平舉重劍往前衝、捅穿 lunge：欄位見 src/combat/lunge.gd，跟 dash 一起放。dash 的 ease（大於 1）是起步慢、愈衝愈快，plain 不留殘影
## 姿勢 couch：把劍端平收在腰邊，花 T 秒從 from 走到 to（0～1 端平、1～2 整個人往前壓），run 是兩隻腳跑起來
## 劍走過的地方留下的光 wake：欄位見 src/combat/wake.gd。動作寫 plain 就不畫一般的刀光，coil 是蓄滿時亮在劍尖
## 空中的重劈 dive：從最高點連人帶劍掉下來的初速（公尺／秒），sink 是停在最高點時每秒最多沉多少；事件寫在 a1，因為落地那一瞬間劍剛好砸進土裡。fly 揮砍時也帶著起跳往前的力道
## 劍氣 wave：size 大小、v 速度、life 飛多久、roll 斜幾弧度、n 幾道、fan 張開幾弧度、side 平行隔幾公尺、pierce 能不能貫穿、
##   high 打得到天上、gap 隔幾秒再割一次。放出去就不折返；會回到手上的只有丟出去的短劍與盾（shot 的 back）
## 命中欄位：sure 必定會心、blind 看不見（頭目減半）、brink 失去的生命愈多愈痛、lv 打斷幾級（沒寫的：核心三級，招式與重擊二級，連續的小傷害一級）、slam 把浮在半空的敵人往下砸（公尺／秒）、dmg、heavy、blunt、stun 暈眩、knock 擊退（負的是拉近）、lift 浮空、slow 緩慢、root 定身、
##   burn 燃燒、bleed 流血、crack 破甲、mark 標記、wet 濕透、shock 麻痺、freeze 結冰（濕透的定住，沒濕的只變慢）（以上都是秒數）、vswet 打濕透的敵人乘多少（dry 之後就乾了）、solo 破甲同時只留最新的一隻、
##   fell 倒地幾秒（頭目是失衡，二十秒內不會再倒一次）、leg 掃腿：同一隻八秒內中第二次就倒地這麼多秒、trip 正在往前衝的敵人一次就倒、
##   pry 掀甲：只對破甲中的敵人有用，倒地這麼多秒；pryboss 頭目要先被破甲幾次才掀得倒，沒寫就掀不倒、skull 打頭骨的倍率、back 背後的倍率、vs 打暈眩或浮空敵人的倍率
##
## 法杖的雷、冰、水牢、石林見 src/combat/spells.gd。beam 可以寫 n、fan 分成幾股。pillar 可以寫 drift 每秒往前推幾公尺、field 熄了之後留下的地面。
##   field 的 first 是每隻敵人第一次踏進去時多中的欄位。orbit 不寫 dmg 就只是繞著，結束時 boom 炸開
## 魔導具（見 src/combat/relics.gd）：招式最外層的 gem 花幾顆魔石、drain 全部用掉（ctx.gems 記下用掉幾顆，rain 的 per 是每顆多落幾個）、air 接著收尾要在空中才能按。
##   post 留守、prism 折光、invert 反轉、hole 黑星、tether 鎖印、pass 傳印、reclaim 收印、hex 逆咒、charm 護符、dome 結界、cover 合盾。
##   fall 可以寫 wait 先畫圈幾秒再落（shadow 是整片先暗下來）、n 接連落幾個；beam 的 rune 是照到標記時引爆的命中欄位；detonate 的 keep 是引爆後標記還在；tag 的 n 最多刻幾隻；
##   pillar 的 ring 可以寫 turn 一根一根輪流冒；orbit 的 sling 是轉完朝敵人射出去；field 的 bog 是自己踩進去也走不快；gale 的 what "well" 是引力球、pop 碰到人就炸。動作的 pan 是站著每秒最多轉幾弧度。
##   命中欄位 deep：標記的加傷從兩成變四成。fire 的 range 是找多遠的敵人、fly 是飛幾公尺就往下掉（石頭）
## 特殊角色的樹（CAST）：INFO 多寫 base 手上拿的是什麼武器、innate 天生就會的。了白的招式留在場上的東西見 src/combat/fates.gd
## 次元斬 rift 的動作在 PlayerActor，資料只有 hit 命中欄位、full 幾秒蓄滿、fail 沒蓄滿就中斷時扣掉幾成劍勢、left 斬完留下的裂口。hold 是畫面上寫的抵抗幾級（核心沒寫就是三級）
## 單手劍的事件：hound 對方還站不穩就給增益 chase，可以再追（most 最多幾次，ctx.turn 是第幾次）、nail 追到最後一次把人推去撞牆、usher 撥開的那隻往前栽、
##   lend 撥開的力道改打旁邊的敵人、refund 冷卻馬上好、balm 吃下的力道有幾成變回生命、skewer 這一招打過的每一隻再中一次（光往後穿 d 公尺）、
##   taunt 叫陣（ult 每引來一隻多集幾 % 核心，最多算五隻）、rampart 四周翻起 n 面石牆、recall 把盾叫回來
##   fire 的 pinned 是盾卡在第一隻身上時給自己的增益；wall 的 cap 最多同時立幾面、drift 立好之後往前推。盾丟出去時 Hero._out 是真的：不能擋，也放不出要拿盾的招
##   命中欄位 daze：暈很久，同一隻二十秒內只吃得到一次；bind 武器被壓住、taunt 只看得見叫陣的人、rile 激怒（動作變快、受傷多兩成），都是秒數
## 長槍（留在場上的東西見 src/combat/spears.gd）：dash 的 surge 是不割人的突進也算進氣勢；wall 的 at "behind" 插到敵人背後。
##   gaff 刺中一隻挑在槍尖上（ctx.gaffed；頭目挑不動，ctx.bounce）、flail 挑著人掃一圈、fling 甩出去（push 欄位見 src/combat/hurl.gd，to back 往身後）、
##   hop 踩中了就給增益 hop，可以再跳（most 最多幾次）、javelin 擲槍（call 是可以再按一次叫回來的增益）、alight 人往槍插著的地方落、pluck 拔起來、whistle 叫回來、
##   groove 剛才 dash 走過的整條路犁開、banner 插旗、strew 插滿地面、uproot 全部往上再刺一輪、muster 背後站起一排槍影、volley 槍影一起出槍、part 壓槍放開時對那一隻的命中欄位。
##   動作欄位：gaff [從幾度, 到幾度, 離人多遠] 挑著敵人的槍抬到哪裡、whirl 整個人帶著轉幾圈、fresh 附近沒有新的目標就不再重複、reward 打倒一隻多重複一次（最多幾次）、
##   climb 每再跳一次多痛幾成（寫在 leap 裡就是跳得更高）、sated 架槍吸收了多少算滿（換成 stock，後面用 most）、swoop 往下掉的初速、free 擋下攻擊不耗耐力、once 撞上一次就接下一個動作。
##   架式 spear 撞上槍尖的那一下寫 tip；clinch 寫 press 就是把人壓在地上，再寫 flat 會整隻側躺下去。dash 的 to "ahead" 是直直踏出去，路上有人就停在牠面前。
##   命中欄位 hollow 貼身這麼近的打不到（公尺）、ground 會飛的與浮在半空的打不到、floor 一次就倒地幾秒（頭目不吃）、press 壓在地上起不來
## 短劍（留在場上的東西見 src/combat/knives.gd）：fire 的 peg 是釘住這一隻，之後的飛刀都打牠；fuse 黏在敵人身上過幾秒才炸；hang [停幾秒, 每隔幾秒割一次, 傷害幾成] 是迴刃停在盡頭轉；
##   backk 回程多痛幾倍、catch 接回來時回復幾點耐力。field 的 oil 是碰到火之後換成的欄位、scald 自己踩進去每一跳扣幾點血。trap 的 uses 可以絆幾次、cry 踩到時跳的字。
##   bury 把刀藏在地上、rouse 全部彈起來、spark 把自己灑的油點著、relight 灑了油才可以再按、legion 每隻敵人身後站一個影子、encore 還可以再按（most 總共幾次）、clatter 落地的聲音引來敵人。
##   mist 的 murky 是灰煙、blind 裡面的敵人看不見、dim 自己在裡面也看不遠。clone 的 lead 是先撲自己盯著的那隻。dash 的 to "home" 是回到出招的地方，chase 是撲的時候盯著牠，牠退落點就跟著往前（最遠還是 d）。
##   動作欄位：steep 每重複一次多痛幾成、hasten [每次剩下幾成時間, 最快到幾成]。命中欄位：aback 一定算打在背後、rearonly 不是背後時傷害剩下幾成而且沒有附帶效果、
##   gush 流血多痛幾倍、cull 生命低於幾成必定會心、maim 不能撲、不能衝、不能震地（秒，頭目減半）
## 弓（留在場上的東西與打中那一刻的加成見 src/combat/bows.gd）：招式的拉弓（動作的 draw，pose 是 bow、belly 的）照拉弓速度縮短。
##   fire 的 amble 是人在動的時候射出去剩幾成威力。gaze 凝神（k 給哪個增益、r 離開幾公尺就散，0 是不會散）、castnet 往四周撒網、pegline 打一根樁（len 線最長幾公尺）、
##   string 從樁拉線到腳下（uses 能用幾次、range 線旁幾公尺內的夾子一起炸、blaze 整條線炸開的命中欄位、noose 拖到線中間再定住幾秒）、rearm 用掉的夾子重新裝好（big、k 是變大與變重幾倍）、
##   sear 飛過的路線每隔 gap 秒燙一次、scatter 從半空往四面八方射一箭、stumble 踩空了。trap 的 cap 是同時最多放幾個；boom 的 rigged 是引爆的夾子多痛幾倍。
##   動作欄位：sight 看得到多遠、nearby 這麼近的敵人不必在鏡頭前面也瞄得到、swift 這一招的拉弓再快幾倍、ran 連續跑幾秒算滿（換成 stock，後面用 most）、keepran 射完不歸零、waver 每挨一下這一招輕幾成（最多三下）、lain 本來就趴著。
##   命中欄位：swell 每穿過一隻多痛幾成、brow 正對著臉到什麼程度（餘弦）才多中 eyeshot 的欄位、nigh 愈近愈痛 {k 幾倍, from 這麼近算滿, to 到這麼遠就沒有, knock, stun 貼著才有, rebuke 對方正在出手就會心, gain 回復耐力}、
##   wedge 每插著一支箭多痛 more 倍 {most 最多幾支, keep 不用掉, burst 波及幾公尺, bleed}、vital 打中弱點必定會心、brisk 打中弱點時冷卻少幾秒、net 罩住幾公尺內的敵人、reelin 拖過來 d 公尺再定住 root 秒
## 拳（抓著的敵人怎麼擺、留在場上的東西見 src/combat/grapples.gd）：抓到之後 when 用 got 抓到了、big 搬不動（頭目，或別人房間裡的敵人）、walled 推到撞上岩壁、rushing 接招時牠正往前衝。
##   seize 抓空了照樣往下做（後面接 when "-got" 的踉蹌），mount 要寫 soft 才會；seize 的 quiet 是手還沒伸到底、等一下還會再抓。wrench 扭一下不放手、snatch 接住撲過來的那一隻、size 看眼前這一隻壓不壓得住、lob 往上拋（頭目是頂下巴；給增益 falling）、snag 再按一次接住、
##   soar 抓著人跳（旁邊有岩壁會撞到）、inch 寸勁：只打貼在面前 r 公尺的一隻（push 往後飛、bore 等一下從裡面炸開）、beyond 透勁：打中的那一隻背後 d 公尺也打到、chips 甲片崩到旁邊、cavein 前面整片地塌下去、
##   loan 沉肩吃下的力道存起來、keel 附近的頭目一定失衡、say 喊一句話。throw 摔下去：r 是砸出來的震波、more 摔完還抓著、to back 往身後。
##   動作欄位：clasp 抓著的敵人怎麼擺、snap 貼上手的快慢、ramp whirl 愈轉愈快（次方）、mow 甩著的敵人掃到別人時的命中欄位（gap 幾秒一次）、crush 推到撞牆就接下一個動作、
##   strain 掛在背上勒：T 幾秒勒倒、wild 牠掙扎時快幾倍，其他是勒倒那一下的命中欄位。once 接到東西就接下一個動作。
##   架式 weave 搖閃（正面打過來的都閃過，每次拳頭更重：full 幾次算滿、relief 每次回復耐力、answer 每次還手）、brace 沉肩（真的扣血，力道記進 soak：full 吃幾下、soften 少受幾成）。這兩種的 upto 是最多應付幾級的打斷。
##   命中欄位 caught：對方正在出手才多中的欄位、dizzy 被掀上天的摔下來之後還要躺幾秒（沒寫是 1.1）
## 斷因 sever：對方正在出手才蓋上 full 的欄位、回復 mp 魔力、冷卻剩下 again 成，ctx.cutoff 記下有沒有斷成（when 可以用）
##
## 被動的鍵（標籤空白＝不限；light 普攻、heavy 重擊、其他是招式的標籤）。數值是每級加多少，除了另外註明的都是 %：
##   dmg 傷害、crit 會心率、vs 對某種狀態的敵人（stun lift slow root bleed crack burn mark back boss）、rage 每打中一下疊一層（最多十層，三秒沒打中就歸零；ragehold 再多留幾秒）、
##   far 八公尺外、near 貼身、still 站定、dodge 看破後三秒內、read 格擋或看破後的下一招、flow 完美格擋或看破後的下一次拔刀（而且免蓄勢）、
##   cd 冷卻縮短、st 耐力消耗減少、mpc 魔力消耗減少、mp 魔力回復、regen 耐力回復、core 核心集氣、cast 詠唱速度、draw 拉弓速度、run 跑速、reach 普攻距離、
##   roll 翻滾耗耐力減少、guard 格擋耗耐力減少、parry 完美格擋的時間（毫秒）、cut 受傷減少、armor 出這類招式時受傷減少、tough 出這類招式時抵抗升到二級（有就算）、
##   stun 暈眩時間、skull 打頭骨的折減減少、bleed 與 burn 命中時附加的機率、buff_t 增益時間、combo 輕擊多一下而且那一下傷害、
##   kill 擊殺回復耐力（點）、hp 擊殺收回剛失去的生命（點）、thorn 擋下時反傷（點）、
##   critd 會心傷害再加、farat 與 nearat 把「八公尺外」「貼身」放寬幾公尺、chill 命中時變慢的機率、rise 被打倒後爬起來加快、last 生命低於三成時受傷減少、
##   killmp 擊殺回復魔力（點）、coremp 放核心技能回復魔力（點）、range 劍氣飛得遠、wsize 劍氣變大（原地的大範圍斬擊是範圍變大）、wide 原地的大範圍斬擊範圍變大、wavemp 劍氣打中回復魔力（點）、pierce 劍氣每貫穿一個敵人就變強（疊三次，piercen 再多幾次）、
##   halo 擋得漂亮時回復魔力（點）、halocut 之後三秒受傷減少、haloburst 同時爆出一圈月光（有就算）、
##   sweep 一招打中五隻以上，下一招不耗耐力、傷害加多少（sweepn 少幾隻就算）、grudge 重劈招式的重擊沒把敵人打死，下一招傷害加多少（grudgest 同時回復耐力，點）、
##   seam 打破甲中的敵人時頭骨的折減再減少、breakin 這時候打斷升一級（有就算）、high 人在半空或大型敵人背上時的傷害（highcrit 會心率）、
##   thrice 連續刺中同一隻，每第三下多刺一劍（傷害是那一下的幾 %；thricen 再多幾劍）、readcrit 擋下或看破之後下一招的會心率、bashfell 暈著的敵人再挨到盾有多少機率倒地、
##   rear 舉盾時身後五公尺的隊友受傷減少（rearr 範圍加大幾公尺）、
##   grit 忍痛撐幾秒、ward 與 fury 守勢少受多少傷害、攻勢多打多少傷害（有學就能長按副手鍵換架式）、gritcut 忍痛時受傷減少、perchcut 掛在敵人背上時受傷減少、crackon 每打中一次讓破甲多撐幾秒、
##   late 砍中的傷口半秒後再裂一次（傷害是原本的幾 %）、heart 不動心每層傷害（完美格擋、看破、反擊各疊一層，最多五層；hearttough 疊滿時抵抗升到二級）、
##   flowst 借勢時同時回復耐力（點）、resheath 收刀聲之後五秒借勢（有就算）、recd 反擊得手，那一招的冷卻立刻好（有就算）、killcd 打倒敵人時同標籤招式的冷卻少幾秒、
##   sheath 長按副手鍵收刀，下一次輕擊變成拔刀，傷害加多少（sheathcrit 必定會心）、brink 生命每少一成傷害加多少、hitst 打中一下回復耐力（點）、
##   crowd 五公尺內每多一隻敵人傷害加多少（最多五隻；crowdcut 有三隻以上時受傷減少）、third 每第三次放風屬性招式不耗魔力、傷害加多少（thirdcd 那一次冷卻縮短）
##   eye 張著魔眼少耗多少魔力、eyed 張著魔眼時傷害加多少、tear 魔眼用到見底不會流血（有就算）、seer 看破的判定時間（毫秒）、slipcd 看破時同標籤招式的冷卻少幾秒、vs 的 act 是對正在出手的敵人、
##   prime 長按副手鍵把下一個法術先唸好、resume 詠唱時翻滾，滾完再按同一招從唸到的地方接下去（以上有就算）、castprime 看破後五秒內的下一個法術不用唸（有就算）、
##   hitmp 打中一下回復魔力（點，連續的小傷害不算）、scorch 燃燒每一跳多痛幾成、heat 敵人連續燃燒每秒，火屬性傷害加多少（最多算五秒；heatcrack 燒滿五秒就破甲）、
##   spread 燃燒的敵人倒下時把火傳出去（有就算）、soakt 濕透多撐幾秒、shockt 麻痺多撐幾秒、shocksure 打麻痺的敵人有多少機率必定會心（會用掉麻痺；shockjump 用掉時再跳到旁邊幾隻）、
##   conduct 打濕透的敵人時，有幾成傷害導到旁邊一隻（每次出招每隻一次；conductn 多導幾隻）、open 打斷時一定露出破綻（有就算）、behind 打定身、緩慢或暈眩的敵人都算打背後（有就算）、
##   魔導具：gem 魔石回充加快、gemmax 多幾顆魔石、gemhit 普攻打中多回充（百分之幾顆）、gemkill 打倒敵人回充（百分之幾顆）、hitgem 這類招式打中時回充（百分之幾顆，每次出招算一次）、
##   gemdodge 與 gemguard 看破、完美格擋時充好幾顆、gemfree 看破後五秒內下一招不花魔石、pour 長按副手鍵花魔力充魔石（以上兩個有就算）、
##   drop 敵人從半空摔到地上時的傷害（點；dropwave 波及旁邊）、pit 隕石砸進同一個坑多痛多少（pitbig 坑大一號、留得久）、markt 標記多撐幾秒、markjump 有標記的敵人倒下時跳到旁邊的機率（markjumpn 多跳幾隻）、
##   bank 自己的盾擋掉的傷害存幾成給下一次核心技能（bankmax 上限加倍）、wardheal 盾、護符、結界每擋下一次收回幾 % 剛失去的生命
##   長槍：surge 四秒內接著突進每一次多痛多少（最多五次；surgen 再多幾次）、tread 跳躍招式刺中後，五秒內下一次跳躍招式不耗耐力、傷害加多少（treadcd 那一次冷卻縮短）、
##   impale 敵人衝得愈快撞上槍尖愈痛，最快時多多少（impalew 槍陣也算，有就算）、turf 自己佈置的範圍裡敵人受傷多多少（turfslow 踩進來還會變慢，有就算）、stay 佈置的東西多撐多少時間、
##   短劍：backst 從背後打中一下回復耐力（點）、unseen 從背後打倒敵人潛影幾秒、shadecore 影子打中時核心多集多少、fifth 連續丟中同一隻，每第五支多丟一支（傷害是那一支的幾 %；fifthn 再多幾支）、
##   snare 敵人踩中自己佈置的東西累積幾 % 核心（snarecrack 踩中就破甲，有就算）、
##   弓：yard 每離五公尺多痛多少（最多六次；yardst 打中十五公尺外回復耐力，點，每次出手算一次）、weakdraw 打中弱點後下一箭的拉弓時間少多少（weakst 同時回復耐力，點）、
##   trapsure 被夾住、網住的敵人挨到的第一箭必定會心的機率（trapcrit 那一箭的會心傷害）、amble 走動中射出的箭變輕的部分補回幾成（amblex 反而更痛）、snapdraw 翻滾完馬上拉到七成滿（有就算）、
##   拳：tempo 不中斷地打中十、二十、三十下，出拳各快多少、settle 站定一秒以上再出的拳傷害加多少、crater 抓投招式打死的敵人砸出震波（點）、sprain 同一隻每被鎖技打過一次，之後鎖技多痛多少（最多五次）、
##   rush、chain、tech、rising 四種動作：衝刺斬、連翻、受身、起身斬（弓是起身射，拳是起身掃腿）（有就算）、echo 劍氣多帶一道影子（傷害是原本的幾 %）、moons 近身命中留下月刃繞身（最多三輪，傷害是原本的幾 %）

const FILES := {
	"dao": preload("res://src/data/arts/dao.gd"),
	"sword": preload("res://src/data/arts/sword.gd"),
	"greatsword": preload("res://src/data/arts/greatsword.gd"),
	"spear": preload("res://src/data/arts/spear.gd"),
	"dagger": preload("res://src/data/arts/dagger.gd"),
	"bow": preload("res://src/data/arts/bow.gd"),
	"fist": preload("res://src/data/arts/fist.gd"),
	"staff": preload("res://src/data/arts/staff.gd"),
	"relic": preload("res://src/data/arts/relic.gd"),
	"ryohaku": preload("res://src/data/arts/ryohaku.gd"),
}
const ORDER := ["dao", "sword", "greatsword", "spear", "dagger", "bow", "fist", "staff", "relic"]
const CAST := ["ryohaku"]                ## 特殊角色的技能樹：完全獨立，不跟著武器走。要得到那個角色，或拜他為師才有（主人 2026-12-24）
const GATE := [1, 15, 30, 70, 120]       ## 每個階段要多少熟練度（主人 2026-12-23 暫定）
const STAGE := ["通用", "選職業", "一轉", "二轉", "三轉"]
const COL := [Color("9aa07a"), Color("8fa35c"), Color("6ba3c4"), Color("cf6a5d"), Color("a886cf")]
const KIND := {"p": "被動", "a": "招式", "c": "核心技能", "x": "進階", "b": "動作", "s": "二選一", "e": "覺醒"}
## 技能樹每一格貼的標籤，和點開之後的一句話。要裝進格子的只有招式與核心
const BADGE := {"p": "被動", "a": "招式", "c": "核心", "x": "進階", "b": "動作", "s": "變化", "e": "覺醒"}
const USE := {"p": "被動：學會就一直有效，不用裝。", "a": "普通招式：裝進 1～4 格才能用。", "c": "核心技能：裝進核心格，量表集滿才能放。", "x": "進階：直接改掉「%s」，不用裝。",
	"b": "動作：學會就能做，不用裝。", "s": "變化：改掉「%s」的打法，不用裝。", "e": "覺醒：直接改掉核心「%s」，不用裝。"}
const TOP := {"p": 10, "a": 10, "c": 10, "x": 5}
const MAX_LV := 150                      ## 熟練度目前的上限
## 新版技能樹：每一排要多少熟練度、每種格子最多幾級（通用頁的招式是 10 級）
const COMMON_ROWS := [1, 4, 8, 12]
const JOB_ROWS := [15, 20, 25, 30, 45, 70, 90, 120]
const GRID_TOP := {"p": 5, "a": 15, "c": 15, "b": 1, "s": 1, "e": 1}
const LINK := 3                          ## 上一格要練到幾級，才能學下一格
const SPLIT := 10                        ## 二選一：原本那一招要練到幾級
const ESSENCE := 75                      ## 覺醒：同一條路線要投幾點。兩條加起來 150，滿級只有 149 點，所以只有一個核心能覺醒
const SIDE := [Color("8fc3dd"), Color("b9a0e6")]      ## 兩條路線的顏色
## [階段, 橫向 0~4, 該階段第幾列, 前置（學會其中一個就行）]
const COMMON_AT := [[0, 2, 0, []], [0, 1, 1, [0]], [0, 3, 1, [0]], [0, 0, 2, [1]], [0, 4, 2, [2]], [0, 1, 3, [1, 3]], [0, 3, 3, [2, 4]]]
const JOB_AT := [[1, 2, 0, []], [1, 1, 1, [0]], [1, 3, 1, [0]], [1, 2, 2, [1, 2]],
	[2, 1, 0, [1, 3]], [2, 3, 0, [2, 3]], [2, 2, 1, [4, 5]],
	[3, 2, 0, [6]], [3, 1, 1, [7]], [3, 3, 1, [7]],
	[4, 1, 0, [8]], [4, 3, 0, [9]], [4, 2, 1, [10, 11]]]

## 副手。拿在左手，按副手鍵做一個動作就回到主武器
const OFFS := {
	"": {"name": "不拿", "icon": "off-none", "cd": 5.0, "say": "雙手專心用主武器，傷害 +10%。"},
	"shield": {"name": "盾", "icon": "w-shield", "cd": 5.0, "say": "撞暈眼前的敵人。格擋最省力。"},
	"sword": {"name": "單手劍", "icon": "w-sword", "cd": 3.0, "say": "左手補一劍，傷害最高。"},
	"dagger": {"name": "短劍", "icon": "w-dagger", "cd": 4.0, "say": "擲出去，打得到天上的敵人。完美格擋的時間也長一點。"},
}
## 不拿副手（或雙手武器）時，副手鍵的動作
const BUTT := {
	"dao": ["柄擊", "用刀柄尾端撞開眼前的敵人。"], "sword": ["柄擊", "用劍柄尾端撞開眼前的敵人。"], "greatsword": ["柄擊", "用劍柄尾端撞開眼前的敵人。"],
	"spear": ["槍尾掃", "倒轉槍桿，掃開貼上來的敵人。"], "dagger": ["肘擊", "貼上去補一肘。"], "bow": ["踢開", "一腳踢開貼上來的敵人。"],
	"fist": ["蹬腿", "一腳蹬開眼前的敵人。"], "staff": ["杖尾戳", "用杖尾戳開貼上來的敵人。"],
	"relic": ["掌推", "手掌往前一推，把貼上來的敵人震開。"],
}
## 增益：name 顯示的名稱、dmg 傷害 +%、spd 速度 +%、draw 拉弓速度 +%、cut 受傷 -%、tough 這段時間抵抗幾級、numb 這段時間耐力不會自己回來、
##   airy 身體變輕（跳得高、挨打飛得遠）、blade 武器附上的屬性（連段最後一下放出劍氣）、el 身上冒什麼顏色的粒子、
##   held 附在武器上，在村裡換武器就散
const BUFF := {
	"hard": {"name": "強體", "cut": 50, "tough": 2, "el": "gold"},
	"flow": {"name": "借勢：拔刀免蓄勢"},
	"read": {"name": "看穿：下一招加成"},
	"edge": {"name": "附刃", "blade": "moon", "held": true},
	"gust": {"name": "風刃", "blade": "wind", "held": true},
	"flame": {"name": "炎刃", "blade": "fire", "held": true},
	"breeze": {"name": "乘風", "spd": 25, "dmg": 12, "el": "wind"},
	"rock": {"name": "岩鎧", "cut": 45, "tough": 2, "el": "earth"},
	"hide": {"name": "潛影"},
	"cry": {"name": "戰吼", "dmg": 25, "tough": 3, "numb": true, "el": "fire"},
	"hunt": {"name": "狩獵時刻", "spd": 25, "draw": 60, "el": "gold", "held": true},
	"focus": {"name": "凝神", "dmg": 30, "draw": 30, "el": "gold", "held": true},
	"focus2": {"name": "凝神", "dmg": 30, "draw": 60, "el": "gold", "held": true},
	"stroll": {"name": "行氣", "dmg": 15, "draw": 15, "el": "gold", "held": true},
	"stroll2": {"name": "行氣", "dmg": 15, "draw": 30, "el": "gold", "held": true},
	"onebreath": {"name": "一息：下一招射箭必定會心", "el": "gold", "held": true},
	"quick": {"name": "趁隙：下一箭拉得快", "held": true},
	"lying": {"name": "趴著：按住接著射", "held": true},
	"strung": {"name": "樁打好了：再點一下拉線"},
	"hoof": {"name": "落地了：按住接著踩"},
	"shade": {"name": "影舞：影子跟著出手", "el": "dark"},
	"wrap": {"name": "風鎧", "cut": 25, "spd": 15, "el": "wind"},
	"iron": {"name": "鐵身", "cut": 35, "tough": 2, "el": "gold"},
	"veil": {"name": "水幕", "cut": 35, "el": "water"},
	"halo": {"name": "月暈", "el": "moon"},
	"grit": {"name": "忍痛", "tough": 2, "held": true},
	"ward": {"name": "守勢", "dmg": -10, "held": true},
	"fury": {"name": "攻勢", "cut": -10, "held": true},
	"howl": {"name": "怒吼", "dmg": 45, "cut": -20, "tough": 3, "numb": true, "el": "red"},
	"lead": {"name": "號令", "dmg": 25, "el": "gold"},
	"order": {"name": "號令", "dmg": 12, "tough": 3, "numb": true, "el": "gold"},
	"plate": {"name": "甲片", "cut": 20, "dmg": 10},
	"sheath": {"name": "納刀：等著出手", "held": true},
	"heart": {"name": "不動心"},
	"cleft": {"name": "裂風：放開就炸開", "el": "wind"},
	"bare": {"name": "刀鞘不在身上"},
	"wield": {"name": "雙手握刀", "dmg": 15, "held": true},
	"omen": {"name": "預見：躲開下一擊", "el": "red"},
	"owed": {"name": "遲斬：再點一下提早結算"},
	"dart": {"name": "短劍插著：再點一下衝過去拔"},
	"hull": {"name": "厚鎧", "cut": 40, "spd": 10, "el": "wind"},
	"primed": {"name": "備咒：下一個法術不用唸", "held": true},
	"spring": {"name": "淨水：魔力恢復加快", "cut": 35, "mpr": 100, "el": "water"},
	"crust": {"name": "岩鎧", "cut": 45, "tough": 2, "spd": -15, "el": "earth"},
	"shell": {"name": "輕鎧", "cut": 25, "tough": 2, "el": "earth"},
	"gemfree": {"name": "下一招不花魔石"},
	"airy": {"name": "輕身", "spd": 25, "airy": true, "el": "dark"},
	"floaty": {"name": "輕身：空中再跳一次", "spd": 25, "airy": true, "el": "dark"},
	"plummet": {"name": "輕身：空中再點一下砸下", "spd": 25, "airy": true, "el": "dark"},
	"curse": {"name": "逆咒：誰打你就炸誰", "el": "gold"},
	"aegis": {"name": "魔盾", "cut": 30, "dmg": -10, "tough": 2, "el": "gold"},
	"chase": {"name": "追刺：按住接著追"},
	"lodge": {"name": "盾卡在敵人身上：再點一下叫回來"},
	"empty": {"name": "盾還沒回來"},
	"stand": {"name": "站穩", "tough": 2, "el": "steel"},
	"brave": {"name": "叫陣", "cut": 20},
	"tread": {"name": "踏勢：下一跳不耗耐力"},
	"hop": {"name": "踩中了：按住接著跳"},
	"unspear": {"name": "槍不在手上"},
	"javel": {"name": "槍釘在外面：再點一下叫回來"},
	"banner": {"name": "軍旗", "cut": 25},
	"warflag": {"name": "戰旗", "dmg": 20, "el": "red"},
	"march": {"name": "軍陣", "cut": 18},
	"myriad": {"name": "萬槍插著：再點一下全部刺起來", "el": "gold"},
	"night": {"name": "長夜", "spd": -25, "cut": -30},
	"prowl": {"name": "輕步", "spd": 25},
	"fleet": {"name": "脫身", "spd": 30},
	"oiled": {"name": "一地的油：再點一下點火"},
	"buried": {"name": "刀藏在地下：再點一下彈起來"},
	"rained": {"name": "短劍插著：再點一下彈起來"},
	"volley": {"name": "千刃：按住再射一波"},
	"restock": {"name": "正在補短劍"},
	"flying": {"name": "刀還沒飛回來"},
	"paces": {"name": "打中了：按住接著墊"},
	"falling": {"name": "落到手邊的那一刻放開"},
	"loan": {"name": "借勁：下一記重拳更重", "held": true},
}

const PERK_ICON := {"dmg": "atk", "gem": "i-gem", "pour": "r-pour", "gemdodge": "i-dodge", "drop": "i-drop", "pit": "i-pit", "markjump": "i-hop", "surge": "p-surge", "tread": "p-tread", "impale": "p-impale", "turf": "p-turf", "stay": "i-time", "bank": "i-bank", "prime": "w-prime", "resume": "w-resume", "castprime": "w-prime", "hitmp": "i-mp", "scorch": "i-burn", "heat": "i-burn", "shocksure": "w-bolt", "conduct": "w-lance", "spread": "i-burn", "heatcrack": "i-skull", "behind": "i-stun", "crit": "i-crit", "vs": "i-vs", "rage": "i-rage", "far": "i-far", "near": "i-near", "still": "i-still", "dodge": "i-dodge", "read": "s-half", "flow": "flow",
	"cd": "i-cd", "st": "breath", "mpc": "i-mp", "mp": "i-mp", "regen": "breath", "core": "i-core", "cast": "i-cast", "draw": "i-draw", "run": "foot", "reach": "p-reach", "roll": "foot", "guard": "s-guard",
	"parry": "block", "cut": "i-cut", "armor": "i-cut", "tough": "i-cut", "stun": "i-stun", "skull": "i-skull", "bleed": "i-bleed", "burn": "i-burn", "buff_t": "i-time", "combo": "chain",
	"kill": "i-hp", "hp": "i-hp", "thorn": "s-guard", "range": "p-reach", "wide": "p-reach", "pierce": "i-vs", "halo": "i-cut", "chill": "i-ice", "sweep": "t-spin", "grudge": "i-rage", "seam": "i-skull", "high": "i-lift", "grit": "i-cut", "ward": "s-guard", "fury": "i-rage", "echo": "t-wave", "moons": "t-moon", "late": "i-bleed", "heart": "i-still", "brink": "i-rage", "crowd": "t-spin", "third": "t-wind", "sheath": "sheath", "eye": "eye", "eyed": "eye",
	"rush": "g-rush", "chain": "g-chain", "tech": "g-tech", "rising": "g-rising",
	"snapdraw": "b-snap", "yard": "b-yard", "weakdraw": "b-nerve", "trapsure": "b-caught", "amble": "b-gallop",
	"unseen": "k-unseen", "shadecore": "i-core", "fifth": "k-five", "snare": "k-snare", "thrice": "t-thrust", "readcrit": "i-crit", "rear": "w-shield", "bashfell": "i-stun", "seer": "eye",
	"tempo": "f-tempo", "settle": "f-settle", "crater": "f-crater", "sprain": "f-sprain"}
const TAG_ICON := {"plant": "t-plant", "grav": "t-grav", "star": "t-star", "rune": "t-rune", "ward": "t-ward", "iai": "sheath", "core": "i-core", "fire": "i-burn", "water": "t-water", "earth": "t-earth", "wind": "t-wind", "moon": "t-moon", "qi": "t-qi", "grab": "t-grab", "throw": "k-throw",
	"dash": "t-dash", "off": "off-none", "spin": "t-spin", "thrust": "t-thrust", "wave": "t-wave", "chant": "i-cast", "trap": "b-trap", "air": "i-lift", "spirit": "t-spirit", "shade": "t-shade", "veil": "k-hide", "shield": "w-shield", "half": "s-half", "ice": "t-water", "body": "w-fist", "fate": "eye", "fist": "t-fist", "kick": "t-kick", "smash": "t-smash", "lock": "t-lock"}

const ICON_FOR := {"g-mass": "i-rage", "k-stab": "i-back", "k-dark": "i-back", "k-breath": "i-still", "k-gap": "i-crit"}   ## 照效果挑會和旁邊撞圖的，直接指定

static var W := {}                       ## 武器 -> {name, icon, say, jobs, nodes{id}, order[], arts{id}}

static func _static_init() -> void:
	for w in ORDER + CAST:
		var src: Script = FILES[w]
		var o := {"id": w, "jobs": [], "nodes": {}, "order": [], "arts": {}}
		o.merge(src.INFO)
		if src.COMMON[0][0] is Array:
			_grid(o, src.COMMON, COMMON_ROWS, -1)
		else:
			_put(o, src.COMMON, COMMON_AT, -1)
		if src.JOBS[0].has("half"):
			_pairs(o, src.JOBS)
		for j in src.JOBS.size() if not o.has("seats") else 0:
			var job: Dictionary = src.JOBS[j]
			var d := {"name": job.name, "say": job.say, "paths": job.get("paths", [])}
			if job.has("grid"):
				_grid(o, job.grid, JOB_ROWS, j)
				d.gifts = [job.grid[0][0][0], job.grid[0][3][0]] + o.get("innate", [])      # 兩條路線的第一招都送，試過再決定走哪邊；特殊角色天生就會的也算送的
				d.icon = o.order.filter(func(id): return o.nodes[id].job == j and o.nodes[id].kind == "c")[0]
			else:
				_put(o, job.nodes, JOB_AT, j)
				d.gifts = [job.nodes[3][0]]
				d.icon = job.nodes[3][0]
			o.jobs.append(d)
		for id in src.ARTS:
			var a: Dictionary = src.ARTS[id].duplicate(true)
			a.id = id
			a.tag = Array(a.get("tag", "").split(" ", false))
			if o.nodes[id].kind == "c":
				a.tag.append("core")
			o.arts[id] = a
		for id in o.order:
			if o.nodes[id].kind == "s":
				o.arts[o.nodes[id].of].split = id
			elif o.nodes[id].kind == "e":
				o.arts[o.nodes[id].of].wake = id
		W[w] = o

static func _put(o: Dictionary, l: Array, at: Array, job: int) -> void:
	assert(l.size() == at.size(), "%s 第 %d 個職業的節點數不對：%d" % [o.id, job, l.size()])
	for i in l.size():
		var n: Array = l[i]
		var d := {"id": n[0], "name": n[1], "kind": n[2], "say": n[3], "job": job, "stage": at[i][0], "x": at[i][1], "row": at[i][2], "pre": at[i][3].map(func(k): return l[k][0]), "fx": [], "of": "",
			"gate": GATE[at[i][0]], "top": TOP[n[2]], "need": 1, "side": -1}
		if n[2] == "p":
			d.fx = n[4]
		elif n[2] == "x":
			d.of = n[4]
		o.nodes[d.id] = d
		o.order.append(d.id)

## 新版：一排四格，前置就是同一欄的上一格
static func _grid(o: Dictionary, l: Array, gates: Array, job: int) -> void:
	assert(l.size() == gates.size(), "%s 第 %d 個職業的排數不對：%d" % [o.id, job, l.size()])
	var above := ["", "", "", ""]
	for r in l.size():
		for x in 4:
			var n = l[r][x]
			if n == null:
				continue
			var up: String = above[x]
			var d := {"id": n[0], "name": n[1], "kind": n[2], "say": n[3], "job": job, "stage": stage_at(gates[r]), "x": x, "row": r, "pre": [up] if up != "" else [], "fx": [], "of": "",
				"gate": gates[r], "top": 10 if job < 0 and n[2] == "a" else GRID_TOP[n[2]], "need": LINK, "side": x / 2 if job >= 0 else -1, "grid": true}
			if n[2] == "c":
				d.pre = [above[x], above[1 if x == 0 else 2]]
			match n[2]:
				"p":
					d.fx = n[4]
					d.full = {"say": n[5], "fx": n[6]}
				"b":
					d.fx = n[4]
				"e":
					d.of = n[4]
				"s":
					d.of = n[4]
					d.alts = n[5]
			o.nodes[d.id] = d
			o.order.append(d.id)
			above[x] = d.id

## 兩兩搭配的職業頁：l 是每種屬性自己的半頁
static func _pairs(o: Dictionary, l: Array) -> void:
	o.span = l.size() - 1
	o.seats = []      # 職業編號 -> {id: 這種搭配裡的節點}
	var own := []
	for i in l.size():
		var t := {"id": o.id, "nodes": {}, "order": []}
		_grid(t, l[i].half.map(func(r): return [r[0], r[1], null, null]), JOB_ROWS, i * o.span)
		own.append(t.nodes)
		o.nodes.merge(t.nodes)
		o.order.append_array(t.order)
	for i in l.size():
		for s in l.size():
			if s == i:
				continue
			var here := []
			for n in own[i].values():
				here.append(n.merged({"job": o.seats.size()}, true))
			for n in own[s].values():
				here.append(n.merged({"job": o.seats.size(), "x": 3 - n.x, "side": 1}, true))
			here.sort_custom(func(a, b): return a.row * 4 + a.x < b.row * 4 + b.x)
			var seat := {}
			for n in here:
				seat[n.id] = n
			o.seats.append(seat)
			var gifts := [l[i].half[0][0][0], l[s].half[0][0][0]]
			o.jobs.append({"name": l[i].name, "say": l[i].say, "own": l[i].el, "paths": [l[i].path, l[s].path], "gifts": gifts, "icon": l[i].half[3][0][0]})

## 這棵樹手上拿的是什麼武器：一般的就是自己，特殊角色的樹寫在 INFO 的 base
static func base(w: String) -> String:
	return W[w].get("base", w)

static func has_art(w: String, id: String) -> bool:
	return W[w].arts.has(id)

static func art(w: String, id: String) -> Dictionary:
	return W[w].arts.get(id, {})

## 放這一招的時候抵抗幾級（見 Grit），取整串動作裡最高的
static func hold(w: String, id: String) -> int:
	if node(w, id).get("kind", "") == "c":
		return art(w, id).get("hold", 3)      # 次元斬蓄力時會被打斷
	# 二選一與覺醒才有的動作不算，那是另外選的
	var l: Array = art(w, id).get("seq", []).filter(func(a): return not ["a", "b", "x"].any(func(k): return a.get("only", 0) is String and a.only == k or a.get("only", 0) is Array and a.only.has(k)))
	return l.reduce(func(m, a): return maxi(m, int(a.get("armor", 1))), 1)

## j 是職業編號：兩兩搭配的樹，同一格在不同搭配裡的位置與路線不同
static func node(w: String, id: String, j: int = -1) -> Dictionary:
	if j >= 0 and W[w].has("seats") and W[w].seats[j].has(id):
		return W[w].seats[j][id]
	return W[w].nodes.get(id, {})

## 圖示：招式各有各的，進階用原本那一招的，被動照效果共用
static func icon_of(w: String, id: String) -> String:
	var n: Dictionary = W[w].nodes[id]
	if ICON_FOR.has(id):
		return ICON_FOR[id]
	if n.of != "":
		return n.of
	if n.kind != "p" and not (n.kind == "b" and PERK_ICON.has(n.fx[0][0])):
		return id
	var f: Array = n.fx[0]
	if f[0] in ["dmg", "crit"] and TAG_ICON.has(f[1]):
		return TAG_ICON[f[1]]
	return PERK_ICON.get(f[0], "i-vs")

static func name_of(w: String, id: String) -> String:
	return W[w].nodes[id].name if W[w].nodes.has(id) else ""

static var _pages := {}                  ## 技能樹載入後就不會變，每一頁只整理一次。介面每格要查好幾次，手機會慢
static var _kids := {}

## 這一頁的節點。job 是 -1 就是通用頁。大家共用同一份，不能改
static func page(w: String, job: int) -> Array:
	return _page(w, job, false)

## 這一頁的招式與核心
static func moves(w: String, job: int) -> Array:
	return _page(w, job, true)

static func _page(w: String, job: int, own: bool) -> Array:
	var k := [w, job, own]
	if not _pages.has(k):
		var l: Array
		if own:
			l = page(w, job).filter(func(id): return W[w].nodes[id].kind in ["a", "c"])
		elif job >= 0 and W[w].has("seats"):
			l = W[w].seats[job].keys()
		else:
			l = W[w].order.filter(func(id): return W[w].nodes[id].job == job)
		l.make_read_only()
		_pages[k] = l
	return _pages[k]

## 哪些節點是改這一招的（進階、覺醒、二選一），照技能樹的順序
static func kids(w: String, id: String) -> Array:
	if not _kids.has(w):
		var o := {}
		for k in W[w].order:
			o.get_or_add(W[w].nodes[k].of, []).append(k)
		_kids[w] = o
	return _kids[w].get(id, [])

## 熟練度 lv 時走到第幾階段
static func stage_at(lv: int) -> int:
	var s := 0
	for i in GATE.size():
		if lv >= GATE[i]:
			s = i
	return s

## 這個階段叫什麼。特殊角色不用選職業
static func stage_name(w: String, s: int) -> String:
	return "兩條路線" if s == 1 and CAST.has(w) else STAGE[s]

## 職業名稱，還沒選就是空的
static func job_name(w: String, job: int) -> String:
	return W[w].jobs[job].name if job >= 0 else ""

## 這把武器有幾種職業（兩兩搭配的，同一個主屬性算一種）
static func job_count(w: String) -> int:
	return W[w].jobs.size() / W[w].get("span", 1)

## 第二屬性的名稱，沒有搭配的武器是空的
static func second(w: String, job: int) -> String:
	return W[w].jobs[job].paths[1][0] if job >= 0 and W[w].has("seats") else ""

## 新版的頁面（四欄）嗎
static func is_grid(w: String, job: int) -> bool:
	return W[w].nodes[page(w, job)[0]].has("grid")

## 招式強化到第幾段：5 級第二段、10 級第三段、15 級第四段
static func tier(lv: int) -> int:
	return clampi(lv / 5 + 1, 1, 4)

static func power(lv: int) -> float:
	return 1.0 + 0.06 * (lv - 1)

## 說明文字，把 {0} 換成等級 lv 的數值
static func say_at(n: Dictionary, lv: int) -> String:
	var s: String = n.say
	for i in n.fx.size():
		s = s.replace("{%d}" % i, num(n.fx[i][2] * lv))
	return s

static func num(v: float) -> String:
	return str(roundi(v)) if absf(v - roundf(v)) < 0.01 else str(snappedf(v, 0.01))
