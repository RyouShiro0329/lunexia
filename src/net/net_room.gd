class_name NetRoom
extends Node
## 多人連線。原則：
## 1. 每個人只決定自己的角色；自己有沒有被打中由自己的畫面判斷，網路慢也不會覺得冤枉。
## 2. 敵人由房主推進，其他人播放收到的狀態。房主離開才換人接手，由剩下的人裡最早進房的當。
## 3. 委託安排的 NPC 由房主推進，跟著房主的狀態一起送，其他人只播放。
## 4. 砍中敵人、完美格擋等事件放進狀態裡的短清單（帶編號），對方依編號處理一次。
## 5. 委託階段聽房主的。報酬只在親眼看到「打完」的那一刻付一次；「再來一次」誰都可以按，由房主帶大家一起重來。

const RATE := 15.0
const LAG := 0.13                ## 其他人的畫面晚這麼久播放，換取平順
const EVENT_KEEP := 1.6
const ROOM := 2600               ## 一份狀態最多幾個字元，超過就丟掉最舊的事件（平台的上限是 4 KiB）
const PST := ["idle", "run", "air", "atk", "ready", "block", "draw", "reload", "shot", "roll", "climb", "mantle", "hurt", "down", "dead", "heal", "iai", "carve", "art", "tend"]
const EST := ["roam", "stalk", "tele", "charge", "skid", "gore", "stun", "flinch", "dead", "howl", "circle", "crouch", "leap", "bite", "back", "screech", "dive", "sleep", "roar", "walk", "swipe", "slam", "spikes", "rain", "rest", "stagger"]
const KINDS := ["boar", "wolf", "bat", "bear"]
const AIL := {"stun": 6.0, "dot": 400.0, "slow": 12.0, "root": 8.0, "burn": 12.0, "bleed": 12.0, "crack": 15.0, "mark": 15.0, "knock": 30.0, "lift": 12.0, "dizzy": 5.0, "slam": 30.0, "fell": 5.0, "leg": 5.0, "trip": 5.0, "pry": 5.0, "pryboss": 5.0, "solo": 1.0, "wet": 20.0, "shock": 20.0, "ice": 8.0, "jail": 6.0, "thin": 1.0, "dry": 1.0, "unshock": 1.0, "deep": 15.0,
	"blind": 8.0, "bind": 1.0, "taunt": 12.0, "rile": 12.0, "daze": 8.0, "floor": 5.0, "press": 1.0, "maim": 10.0}      ## 收得下的異常狀態與上限
const WAYS := ["", "cut", "stab", "bash", "burn"]      ## 這一下是砍、刺、砸還是燒，跟輕重放在同一個數字裡送

var main
var world
var link := NetTransport.new()
var code := ""
var joined := 0.0                ## 進房時間，房主離開時最早進房的接手
var peers := {}                  ## 對方 -> {j, since 從什麼時候開始當房主（沒在當是 INF）, actor, buf, ev, name, off, gear, crew：同伴編號 -> {actor, buf}}
var clock := 0.0
var _send := 0.0
var _ev: Array = []              ## 自己最近的事件：[編號, 時刻, 內容…]
var _en := 0
var _sent := 0                   ## 送出過的最後一個事件編號，還沒送的傷害可以併成一筆
var _host := true
var _since := 0.0                ## 自己從什麼時候開始當房主
var _lead := ""                  ## 現在的房主，空的就是自己
var _redo := false               ## 房主重新開始了，這一格收完資料就跟著重來
var _snap := {}                  ## 房主送來的敵人：編號 -> [{t, d}]
var _status := ""
var _quest_seen := -1

func _init(m) -> void:
	main = m

func is_host() -> bool:
	return _host

func active() -> bool:
	return code != ""

func count() -> int:
	return peers.size() + 1

func host() -> void:
	join(str(randi_range(1000, 9999)))

func join(c: String) -> void:
	leave()
	world = main.world
	code = c
	joined = link.now()
	clock = 0.0
	_host = true
	_since = 0.0
	_lead = ""
	_redo = false
	_ev.clear()
	_snap.clear()
	_quest_seen = -1
	link.open(c)

func leave() -> void:
	if code == "":
		return
	for k in peers.keys():
		_drop(k)
	link.close()
	code = ""
	_status = ""

func _drop(k: String) -> void:
	if peers.has(k):
		var a = peers[k].actor
		if a != null:
			world.remove_player(a)
		for c in peers[k].crew.values():
			world.remove_player(c.actor)
		peers.erase(k)
		if _host and code != "":      # 空出位子，NPC 可以回來
			world.sync_allies()

func label() -> String:
	match _status:
		"on":
			return "房間 %s　%d 人%s" % [code, count(), "　房主" if _host else ""]
		"joining":
			return "連線中…"
		"fail":
			return "無法連線（%s）" % {"unavailable": "這個頁面目前不能連線", "not_granted": "要登入並受邀的人才能連線", "not_permitted": "沒有連線權限"}.get(link.reason(), link.reason())
	return ""

# ---------- 每格 ----------
func step(dt: float) -> void:
	if code == "":
		return
	clock += dt
	_status = link.status()
	if _status != "on":
		_since = clock      # 還在等連線（或斷線重連）的時間不算當過房主，不然會搶走別人的
		return
	for m in link.poll():
		var k: String = str(m[0])
		if m[1] == null:
			var who: String = peers[k].name if peers.has(k) else ""
			_drop(k)
			if who != "":
				main.hud.banner("%s 離開了" % who, 2.0)
		else:
			var d = JSON.parse_string(m[1])
			if d is Dictionary:
				_receive(k, d)
	_elect()
	_send -= dt
	if _send <= 0.0:
		_send = 1.0 / RATE
		link.send(JSON.stringify(_state()))
	if not _host:
		_play_enemies(dt)
	if _redo:
		_redo = false
		_quest_seen = -1
		_snap.clear()
		main._start(true)

## 「再來一次」：由房主重新開始，其他人看到了就一起重來
func again() -> void:
	if _host:
		main._start(true)
	else:
		_event(["a"])

## 現在的房主是誰，空的是自己。已經在當的人繼續當；一個都沒有（房主離開了）才由最早進房的接手。
## 剛進房的人還沒聽到別人之前也以為自己是房主，所以兩個人都在當時，當得久的留下。
## 不能只比誰早進房：那是各人手機自己的時鐘，不準的人晚進來會把房主和進度搶走
func _leader() -> String:
	var all := {"": {"since": _since if _host else INF, "j": joined, "id": link.me()}}
	for k in peers:
		all[k] = {"since": peers[k].since, "j": peers[k].j, "id": k}
	var on: Array = all.keys().filter(func(k): return not is_inf(all[k].since))
	var l: Array = all.keys() if on.is_empty() else on
	return l.reduce(func(a, b): return a if _before(all[a], all[b]) else b)

func _before(a: Dictionary, b: Dictionary) -> bool:
	if not is_inf(a.since) and absf(a.since - b.since) > 1.0:
		return a.since < b.since
	return a.j < b.j or (a.j == b.j and a.id < b.id)

func _elect() -> void:
	var was := _host
	_lead = _leader()
	_host = _lead == ""
	if _host and not was:      # 接手當房主：從目前看到的敵人繼續推進
		_since = clock
		for e in world.enemies:
			e.ghost = false
		if world.enemies.is_empty():
			world.spawn_all()
		_snap.clear()
		main.hud.banner("你現在是房主", 2.0)
		world.sync_allies()
	elif was and not _host:
		world.remove_buddies()
		for e in world.enemies:
			e.ghost = true

# ---------- 送出 ----------
func _state() -> Dictionary:
	var p: Hero = world.players[0]
	var g := p.profile.growth
	while _ev.size() > 0 and clock - _ev[0][1] > EVENT_KEEP:
		_ev.pop_front()
	var d := {
		"j": joined, "c": snappedf(clock, 0.001), "n": p.profile.name.left(12), "w": Heroes.index(p.who),
		"p": _pose(p),
		"s": [g.main, g.off(), g.job()],
	}
	_sent = _en
	if p.art != "":      # 招式的動作與特效兩邊都有資料，只要說是哪一招的第幾個動作
		d["r"] = [p.art, p._i, p.serial, p.tier, p.adv, p.apex()]
	elif p.state == "atk":
		d["a"] = _swing(p)
	if _host:
		d["h"] = snappedf(clock - _since, 0.1)
		if not world.buddies.is_empty():
			d["b"] = world.buddies.map(func(b): return [b.me.cid, _pose(b.me), b.me.profile.active, _swing(b.me) if b.me.state == "atk" else null])
		d["e"] = _enemies()
		var q: Quest = world.quest
		d["q"] = [q.stage, q.count, world.kills]
		var mask := 0
		for e in world.enemies:
			if e.alive() and e.id < 40:
				mask |= 1 << e.id
		d["k"] = mask
	d["v"] = _recent(ROOM - JSON.stringify(d).length())
	return d

## 最近的事件，從新的開始放，放到 room 個字元為止。網路卡住時對方只看得到最新一份狀態，所以留得越多越不會漏
func _recent(room: int) -> Array:
	var l: Array = []
	for i in range(_ev.size() - 1, -1, -1):
		var e: Array = [_ev[i][0]] + _ev[i].slice(2)
		room -= JSON.stringify(e).length() + 1
		if room < 0:
			_ev = _ev.slice(i + 1)
			break
		l.push_front(e)
	return l

func _pose(p: PlayerActor) -> Array:
	return [int(p.pos.x * 100), int(p.pos.y * 100), int(p.y * 100), int(p.yaw * 100), PST.find(p.state), int(p.t * 100), int(p.hp), int(p.profile.max_hp()), int(p.vnow.x * 10), int(p.vnow.y * 10), p.combo_n, int(p.armed) + 2 * int(p.hidden()) + 4 * int(p.eye_on) + (8 * p.moons.size() + 32 * p.rear() if p is Hero else 0), p.charge_stage, int(p.draw_t * 100), int(p.aid * 100), int(p.cph * 100)]

func _swing(p: PlayerActor) -> Array:
	var a := p.atk
	return [a.anim, a.dur, a.a0, a.a1, int(a.get("heavy", false)), int(a.get("blunt", false))]

func _enemies() -> Array:
	var l: Array = []
	for e in world.enemies:
		if e.gone or (not e.alive() and e.t > 6.0):      # 屍體留在各人自己的畫面上，不用一直傳
			continue
		var near := 1e9
		for p in world.players:
			if (p.pos.x > Cave.X0) == (e.pos.x > Cave.X0):
				near = minf(near, p.pos.distance_to(e.pos))
		if near < 42.0:
			l.append([near, e])
	l.sort_custom(func(a, b): return a[0] < b[0])
	var o: Array = []
	for q in l.slice(0, 16):
		var e = q[1]
		var x := 0
		if e.kind == "bear":
			x = (1 if e.phase == 2 else 0) + (2 if e.woke else 0) + (4 if e.sw > 0.0 else 0) + 8 * e.combo
		else:
			x = int(e.firm)
		o.append([e.id, KINDS.find(e.kind), int(e.pos.x * 100), int(e.pos.y * 100), int(e.y * 100), int(e.hover * 100), int(e.yaw * 100), EST.find(e.state), int(e.t * 100), int(ceilf(e.hp)), x])
	return o

func _event(a: Array) -> void:
	_en += 1
	_ev.append([_en, clock] + a)

## 自己砍中房主管的敵人：[h, 編號, 傷害, 方向幾度, 1 重擊＋2 不是連續的小傷害, 異常狀態, 打斷幾級]。
## 旋風、火牆這種連續傷害一秒幾十下，還沒送出去的就併進同一筆
func send_hit(e, info: Dictionary) -> void:
	var how := int(info.get("heavy", false)) + 2 * int(not info.get("soft", false))
	var way: int = maxi(0, WAYS.find("burn" if info.get("el", "") == "fire" else info.get("way", ""))) << 2      # 最後一下是什麼，房主剝皮時要用
	var got: Dictionary = info.get("ail", {"stun": info.get("stun", 0.0)})
	var ail := {}
	for k in got:
		if absf(got[k]) >= 0.05 and (k != "dot" or got.has("burn") or got.has("bleed")):
			ail[k] = snappedf(got[k], 0.1)
	for v in _ev:
		if v[0] > _sent and v[2] == "h" and v[3] == e.id:
			v[4] += int(info.dmg)
			v[6] = (v[6] | how) & 3 | (way if info.dmg > 0 else v[6] & ~3)      # 只上狀態、不傷人的不算最後一下
			v[8] = maxi(v[8], Grit.of(info))
			for k in ail:      # 短的不能蓋掉長的
				if absf(ail[k]) > absf(v[7].get(k, 0.0)):
					v[7][k] = ail[k]
			return
	_event(["h", e.id, int(info.dmg), roundi(rad_to_deg(info.dir.angle())), how | way, ail, Grit.of(info)])

## 自己格擋的結果影響敵人：parry 失衡、block 衝鋒被擋下
func send_react(e, what: String) -> void:
	_event(["r", e.id, what])

func send_hazard(a: Array) -> void:
	if _host:
		_event(["z"] + a)

func dirty_quest() -> void:
	if not _host:
		_event(["q", world.quest.stage])

# ---------- 收到 ----------
func _receive(k: String, d: Dictionary) -> void:
	if peers.has(k) and d.has("w") and peers[k].actor.who != Heroes.at(int(d.w)):      # 退出去換了角色，還沒被當成離開就又進來
		_drop(k)
	var fresh: bool = not peers.has(k)
	if fresh:
		if peers.size() + 1 >= Game.MAX_PLAYERS:
			return
		world.make_room()
		var pf := PlayerProfile.hero()
		pf.name = str(d.get("n", "旅人")).left(12)
		var a: PlayerActor = world.add_player(pf, PlayerInput.new(), Heroes.at(int(d.get("w", 0))))
		a.remote = true
		a.tag = pf.name
		peers[k] = {"j": 0.0, "since": INF, "actor": a, "buf": [], "ev": -1, "name": pf.name, "off": 0.0, "gear": "", "crew": {}}
		main.hud.banner("%s 加入了" % pf.name, 2.0)
	var o: Dictionary = peers[k]
	o.j = float(d.get("j", 0.0))
	o.since = clock - float(d.h) if d.has("h") else INF
	var c := float(d.get("c", 0.0))
	# 對方時鐘換算成自己的：取延遲最小的那次，慢慢跟
	var off := clock - c
	o.off = off if fresh or absf(off - o.off) > 1.0 else (off if off < o.off else lerpf(o.off, off, 0.02))
	if d.get("p") is Array and d.p.size() >= 16:
		_push(o, c + o.off, d.p, d.get("a"), d.get("r"))
	_sync_crew(o, d.get("b", []) if k == _lead else [], c + o.off)
	var sl := JSON.stringify(d.get("s", []))
	if sl != o.gear and d.get("s") is Array and d.s.size() == 3 and Arts.W.has(d.s[0]) and Arts.OFFS.has(d.s[1]):
		o.gear = sl
		o.actor.profile.growth.puppet(d.s[0], d.s[1], int(d.s[2]))
	if d.get("v") is Array:
		for e in d.v:
			if e is Array and e.size() > 1 and int(e[0]) > o.ev:
				if not fresh:
					_handle(o, e)
				o.ev = maxi(o.ev, int(e[0]))
	# 房主附帶的敵人與任務
	if k == _lead and d.get("e") is Array:
		for e in d.e:
			if e is Array and e.size() >= 11:
				var id := int(e[0])
				if not _snap.has(id):
					_snap[id] = []
				_snap[id].append([c + o.off, e])
				if _snap[id].size() > 10:
					_snap[id].pop_front()
		if d.has("k"):      # 房主那邊已經死掉的，自己這邊也收掉
			var mask := int(d.k)
			for e in world.enemies:
				if e.alive() and e.id < 40 and not (mask & (1 << e.id)) and not _snap.has(e.id):
					e.state = "dead"
					e.t = 99.0
					e.gone = true
					e.root().visible = false
		if d.get("q") is Array:
			_sync_quest(d.q)

## 收下一筆姿勢。第一筆直接站到那裡
func _push(o: Dictionary, t: float, p: Array, a, r = null) -> void:
	if o.buf.is_empty():
		o.actor.pos = Vector2(p[0], p[1]) * 0.01
		o.actor.warp()
	o.buf.append({"t": t, "p": p, "a": a, "r": r})
	if o.buf.size() > 12:
		o.buf.pop_front()

## 房主那邊的 NPC：有新的就加，名單上沒有的就收掉
func _sync_crew(o: Dictionary, l, t: float) -> void:
	var seen := {}
	if l is Array:
		for b in l:
			if not (b is Array and b.size() >= 4 and Companions.DEFS.has(b[0]) and b[1] is Array and b[1].size() >= 16):
				continue
			seen[b[0]] = true
			if not o.crew.has(b[0]):
				var n: PlayerActor = world.make_companion(b[0])
				n.remote = true
				o.crew[b[0]] = {"actor": n, "buf": []}
			var c: Dictionary = o.crew[b[0]]
			_push(c, t, b[1], b[3])
			var pf: PlayerProfile = c.actor.profile
			if pf.active != clampi(int(b[2]), 0, 1):
				pf.active = clampi(int(b[2]), 0, 1)
				pf.changed.emit()
	for id in o.crew.keys():
		if not seen.has(id):
			world.remove_player(o.crew[id].actor)
			o.crew.erase(id)

func _handle(o: Dictionary, e: Array) -> void:
	match str(e[1]):
		"h":
			if _host:
				var x = world.enemy_by_id(int(e[2]))
				if x != null and x.alive() and e.size() >= 7 and e[6] is Dictionary:
					var how := int(e[5])
					var ail := {}
					for k in AIL:
						if e[6].has(k):
							ail[k] = clampf(float(e[6][k]), -AIL[k], AIL[k])
					var info := {"dir": Vector2.from_angle(deg_to_rad(float(e[4]))), "heavy": how & 1 == 1, "soft": how & 2 == 0, "stun": ail.get("stun", 0.0), "src": o.actor, "dmg": float(e[3]), "remote": true, "way": WAYS[clampi(how >> 2, 0, WAYS.size() - 1)]}
					if e.size() > 7:
						info.lv = int(e[7])
					if not ail.is_empty():
						info.ail = ail
					x.apply_hit(clampi(int(e[3]), 0, 9999), info)
		"r":
			if _host:
				var x = world.enemy_by_id(int(e[2]))
				if x != null and x.alive():
					x.react(str(e[3]))
		"z":
			world.hazards.from_net(e.slice(2))
		"q":
			if _host and int(e[2]) > world.quest.stage and int(e[2]) <= 5:
				if int(e[2]) == 5:
					world.quest._turn_in()
				else:
					world.quest._advance(int(e[2]))
		"a":
			if _host and world.quest.stage == 5:
				_redo = true

func _sync_quest(q: Array) -> void:
	var s := int(q[0])
	var was := _quest_seen
	_quest_seen = s
	world.quest.count = int(q[1])
	if was < 0:      # 剛進房：直接接上現在的階段。已經打完的只看結算，不補報酬
		world.quest.stage = s
		if s == 5:
			world.finished.emit(true)
	elif was == 5 and s < 5:
		_redo = true
	elif s < was:
		world.quest.stage = s
	elif world.quest.sync(s):
		world.banner(world.quest.title(), 3.0)
		if s == 5:
			world.finished.emit(true)
	if world.quest.stage >= 4:
		world.cave.set_gate(false)
		world.cave.set_seal(false)

## 其他玩家：在兩份狀態之間內插
func puppet(p: PlayerActor, dt: float) -> void:
	var o = null
	for k in peers:
		if peers[k].actor == p:
			o = peers[k]
		elif p.bot and peers[k].crew.has(p.cid) and peers[k].crew[p.cid].actor == p:
			o = peers[k].crew[p.cid]
	if o == null or o.buf.is_empty():
		return
	var at := clock - LAG
	var b: Array = o.buf
	while b.size() > 2 and b[1].t <= at:
		b.pop_front()
	var s0: Dictionary = b[0]
	var s1: Dictionary = b[mini(1, b.size() - 1)]
	var u := clampf((at - s0.t) / maxf(0.001, s1.t - s0.t), 0.0, 1.0) if s1 != s0 else 1.0
	var a: Array = s0.p
	var c: Array = s1.p
	var far := Vector2(a[0] - c[0], a[1] - c[1]).length() > 500.0
	if far:
		u = 1.0
	p.pos = Vector2(lerpf(a[0], c[0], u), lerpf(a[1], c[1], u)) * 0.01
	p.y = lerpf(a[2], c[2], u) * 0.01
	p.yaw = lerp_angle(a[3] * 0.01, c[3] * 0.01, u)
	p.dir = p.facing()
	var now: Dictionary = s1 if u > 0.5 else s0
	var n: Array = now.p
	var h: Hero = p as Hero
	if h != null:
		if now.r is Array and now.r.size() >= 5:
			h.far_apex = int(now.r[5]) if now.r.size() > 5 else 0
			h.mimic(str(now.r[0]), int(now.r[1]), int(now.r[2]), int(now.r[3]), int(now.r[4]))
		elif h.art != "":
			h._clean()
	var st: String = PST[clampi(int(n[4]), 0, PST.size() - 1)]
	if st == "art" and (h == null or h.art == ""):
		st = "idle"
	var tt: float = n[5] * 0.01
	if st != p.state or int(n[10]) != p.combo_n:
		p.state = st
		p.t = tt
		p.stomp = false
		p.combo_n = int(n[10])
	else:
		p.t = p.t + dt if absf(p.t + dt - tt) < 0.25 else tt
	p.hp = n[6]
	p.vnow = Vector2(lerpf(a[8], c[8], u), lerpf(a[9], c[9], u)) * 0.1
	p.spd = p.vnow.length()
	p.on_ground = not st in ["air", "climb", "mantle"]
	var fl := int(n[11])
	if (fl & 1 == 1) != p.armed:
		p.armed = fl & 1 == 1
		p._place_weapons()
	p.eye_on = fl & 4 == 4
	if h != null:
		h.sneak = fl & 2 == 2
		h.far_rear = (fl >> 5) & 63
		h.moons.resize((fl >> 3) & 3)
		h.moons.fill(1.0)
	p.charge_stage = int(n[12])
	p.draw_t = n[13] * 0.01
	p.aid = n[14] * 0.01
	p.cph = n[15] * 0.01
	var at2 = now.a
	if h != null and h.art != "":
		h.mimic_step(dt)
	elif at2 is Array and at2.size() >= 6:
		p.atk = {"anim": str(at2[0]), "dur": at2[1], "a0": at2[2], "a1": at2[3], "heavy": int(at2[4]) == 1, "blunt": int(at2[5]) == 1}
	elif st == "atk" and p.atk.is_empty():
		p.state = "idle"
	if far:
		p.body.reset_pose(p.ground(), p.yaw)

func _play_enemies(dt: float) -> void:
	var at := clock - LAG
	for id in _snap:
		var b: Array = _snap[id]
		while b.size() > 2 and b[1][0] <= at:
			b.pop_front()
		var s0: Array = b[0]
		var s1: Array = b[mini(1, b.size() - 1)]
		var a: Array = s0[1]
		var c: Array = s1[1]
		var u := clampf((at - s0[0]) / maxf(0.001, s1[0] - s0[0]), 0.0, 1.0) if s1 != s0 else 1.0
		var e = world.enemy_by_id(id)
		if e == null:
			if EST[clampi(int(c[7]), 0, EST.size() - 1)] == "dead":
				continue
			e = world.add_enemy(world.make_enemy(KINDS[clampi(int(c[1]), 0, 3)], Vector2(c[2], c[3]) * 0.01, id), id)
			e.ghost = true
		e.ghost = true
		if not e.alive():
			continue
		e.pos = Vector2(lerpf(a[2], c[2], u), lerpf(a[3], c[3], u)) * 0.01
		e.y = lerpf(a[4], c[4], u) * 0.01
		e.hover = lerpf(a[5], c[5], u) * 0.01
		e.yaw = lerp_angle(a[6] * 0.01, c[6] * 0.01, u)
		var n: Array = c if u > 0.5 else a
		var st: String = EST[clampi(int(n[7]), 0, EST.size() - 1)]
		var tt: float = n[8] * 0.01
		if e.kind == "bear":
			var x := int(n[10])
			e.phase = 2 if x & 1 else 1
			e.sw = 1.0 if x & 4 else -1.0
			e.combo = x >> 3
			if x & 2 and not e.woke:
				e.woke = true
				world.boss_start(e)
		e.hp = minf(e.hp, n[9]) if n[9] < e.max_hp else float(n[9])
		if st == "dead":
			e.hp = 0.0
			e.die({"dir": -e.facing()})
			world.on_enemy_killed(e, e.last_by if world.time - e.last_at < 1.5 else null)      # 剛剛是自己打的就算自己收掉的
		elif st != e.state or tt < e.t - 0.3:
			e.set_state(st)
			e.t = tt
			e.on_ghost_state()
		elif absf(e.t - tt) > 0.25:
			e.t = tt
		if e.kind != "bear":
			e.firm = int(n[10]) != 0
		if e.target == null or not e.target.alive() or randf() < dt:
			e.target = world.nearest_player(e.pos)
