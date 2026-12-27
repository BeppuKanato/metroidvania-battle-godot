class_name Happening
extends RefCounted
## 探索中に起きるイベント。2ラウンド目に1回、3ラウンド目に2回。
## 始まる前に予告が出て、場所は全員に知らせる。人が集まって、奪い合いが起きるように。

const NOTICE := 1200      ## 予告の長さ（コマ）
const PLAN := { 2: [0.62], 3: [0.72, 0.38] }  ## ラウンド → 起きる時刻（残り時間の割合）

const KINDS := {
	&"gift": { name = "特別なアイテム", soon = "特別なアイテムが落ちてくる", start = "特別なアイテムが落ちた", length = 0, color = Color("ffe08a") },
	&"king": { name = "番人の王", soon = "番人の王が目を覚ます", start = "番人の王が現れた", length = 0, color = Color("ff7a4a") },
	&"rush": { name = "ボーナス部屋", soon = "ボーナス部屋が開く", start = "ボーナス部屋が開いた", length = 1500, color = Color("f7cf6a") },
	&"refill": { name = "宝の復活", soon = "開けた宝箱に、宝が戻る", start = "宝が戻った", length = 0, color = Color("ffd27a") },
	&"bounty": { name = "賞金", soon = "1位に賞金がかかる", start = "1位に賞金がかかった", length = 0, color = Color("ff9ad0") },
	&"underdog": { name = "逆転の光", soon = "最下位だけが取れる光が現れる", start = "逆転の光が現れた", length = 0, color = Color("9fe8ff") },
}

## モードBで、途中から現れる宝
const HUNT_KINDS := {
	&"treasure": { name = "新しい宝", soon = "新しい宝が現れる", start = "新しい宝が現れた", length = 0, color = Color("ffd84a") },
	&"king": { name = "番人の王", soon = "宝を持った番人の王が目を覚ます", start = "番人の王が宝を持って現れた", length = 0, color = Color("ff7a4a") },
}

## 特別なアイテム。ラウンドの最後の乱闘で、1回だけ使える
const GIFTS := {
	&"storm": { name = "天の雷", text = "相手全員に雷を落とす。ステップでかわせる", color = Color("ffe96b") },
	&"giant": { name = "巨大化", text = "8秒のあいだ大きくなって、威力が上がり、ひるまない", color = Color("ff9a5c") },
	&"double": { name = "身代わり", text = "倒れても、1回だけ自動で復活する", color = Color("9fe8ff") },
}
const BOUNTY := 60

const STORM_DAMAGE := 24.0
const STORM_WARN := 48
const GIANT_TIME := 480


## 今のモードでの、イベントの名前や色
static func look(game: Match, kind: StringName) -> Dictionary:
	return HUNT_KINDS[kind] if game is Hunt else KINDS[kind]


## 1試合に起きる3つを決める。特別なアイテムは必ず入れる。賞金と逆転の光は、逆転が重なりすぎないように同じラウンドにしない
static func make_plan(game: Match) -> Dictionary:
	var others: Array = KINDS.keys().filter(func(k: StringName) -> bool: return k != &"gift")
	game.shuffle(others)
	var list := [&"gift", others[0], others[1]]
	game.shuffle(list)
	if &"bounty" in list.slice(1) and &"underdog" in list.slice(1):
		var keep: StringName = list[0]
		list[0] = list[1]
		list[1] = keep
	return { 2: [list[0]], 3: [list[1], list[2]] }


static func tick(game: Match) -> void:
	_check_schedule(game) # 前のイベントが続いていても、時刻が来たら次へ移る
	var h := game.happening
	if h.is_empty():
		return
	h.left -= 1
	if h.soon:
		if h.left <= 0:
			_start(game)
		return
	match h.kind:
		&"rush":
			if h.left % 14 == 0 and h.left > 120:
				var spots: PackedInt32Array = game.world.spots[h.room]
				game.drop_coin(spots[game.random.randi() % spots.size()], 5)
			if h.left <= 0:
				finish(game)
		&"bounty": # 賞金首の居場所を追いかける
			var who: Fighter = h.who
			h.x = who.x
			h.y = who.y
		&"underdog":
			var who: Fighter = h.who
			if who.hp > 0.0 and who.pos.distance_to(Vector2(h.x, h.y)) < 1.4:
				for stat: String in Match.SHARD_NAMES:
					game.take_shard(who, stat)
				game.tell(&"underdog", h.x, h.y, { body = who })
				game.news("%sが逆転の光を手に入れた" % who.name)
				finish(game)
		&"king":
			if h.body.hp <= 0.0:
				finish(game)


## 予定の時刻が来たら、予告を出す
static func _check_schedule(game: Match) -> void:
	var times: Array = PLAN.get(game.round_now, [])
	var kinds: Array = game.happening_plan.get(game.round_now, [])
	for i in mini(times.size(), kinds.size()):
		if game.left == roundi(game.minutes * 3600.0 * times[i]) + mini(NOTICE, roundi(game.minutes * 400.0)):
			_announce(game, kinds[i])


static func _announce(game: Match, kind: StringName) -> void:
	if kind == &"refill" and _opened(game).is_empty(): # まだ誰も宝箱を開けていない
		kind = &"rush"
	var h := { kind = kind, soon = true, left = mini(NOTICE, roundi(game.minutes * 400.0)), room = -1, cell = -1, x = 0.0, y = 0.0 }
	match kind:
		&"king":
			var lane := game.spare_lane()
			h.lane = lane
			h.room = lane.room
			h.x = (lane.left + lane.right + 1) / 2.0
			h.y = lane.y + 0.5
		&"refill":
			h.chests = _opened(game).slice(0, 2)
			h.x = h.chests[0].x
			h.y = h.chests[0].y
			h.room = h.chests[0].room
		&"bounty", &"underdog":
			h.who = _by_rank(game, kind == &"bounty")
	if kind in [&"gift", &"rush", &"underdog"]:
		h.room = _fair_room(game)
		h.cell = game.spot(h.room)
		var at := game.world.center(h.cell)
		h.x = at.x
		h.y = at.y
	if kind == &"bounty":
		h.x = h.who.x
		h.y = h.who.y
	game.happening = h
	game.news("予告: " + KINDS[kind].soon)
	game.tell(&"happening", h.x, h.y, { soon = true, kind = kind })


static func _start(game: Match) -> void:
	var h := game.happening
	var kind: StringName = h.kind
	h.soon = false
	h.left = KINDS[kind].length
	game.news(KINDS[kind].start)
	game.tell(&"happening", h.x, h.y, { soon = false, kind = kind })
	match kind:
		&"gift":
			var kinds := GIFTS.keys()
			game.gifts.append({ kind = kinds[game.random.randi() % kinds.size()], x = h.x, y = h.y, cell = h.cell, lock = 20 })
			game.happening = {}
		&"king":
			h.body = game.wake_king(h.lane)
		&"refill":
			for c: Dictionary in h.chests:
				c.taken = false
				c.skill = game.next_skill()
				game.tell(&"refill", c.x, c.y, { chest = c })
			game.happening = {}


static func finish(game: Match) -> void:
	game.happening = {}


## 1位（または最下位）の人。同点なら、技と強化が多い（少ない）ほう
static func _by_rank(game: Match, top: bool) -> Fighter:
	var best := game.players[0]
	for b in game.players:
		var ahead := [b.points, b.strength()] > [best.points, best.strength()]
		if ahead == top and b != best:
			best = b
	return best


static func _opened(game: Match) -> Array:
	return game.chests.filter(func(c: Dictionary) -> bool: return c.taken)


## みんなからの遠さが、なるべく同じになる部屋
static func _fair_room(game: Match) -> int:
	var best := -1
	var score := INF
	for room in game.open_rooms:
		if game.is_lair(room):
			continue
		var near := INF
		var far := 0.0
		for b in game.players:
			var d := game.world.room_middle(room).distance_to(b.pos)
			near = minf(near, d)
			far = maxf(far, d)
		var s := far - near + game.random.randf_range(0.0, 45.0) + (60.0 if near < 25.0 else 0.0)
		if s < score:
			score = s
			best = room
	return best


# ---- 特別なアイテムを使う（乱闘） ----

static func use_gift(game: Match, b: Fighter) -> void:
	if game.phase != Match.Phase.BRAWL or b.hp <= 0.0 or b.stun > 0:
		return
	match b.gift:
		&"storm":
			game.storms.append({ by = b, left = STORM_WARN })
			game.tell(&"storm_soon", b.x, b.y, { body = b })
		&"giant":
			b.grow(GIANT_TIME)
			game.tell(&"giant", b.x, b.y, { body = b })
		_: return
	game.news("%sが「%s」を使った" % [b.name, GIFTS[b.gift].name])
	b.gift = &""


static func tick_storms(game: Match) -> void:
	for s in game.storms:
		s.left -= 1
		if s.left > 0:
			continue
		for o in game.players:
			if o != s.by and o.hp > 0.0:
				game.tell(&"storm", o.x, o.y)
				game.hit(s.by, o, STORM_DAMAGE, 0.0)
		game.feel(game.me.x, game.me.y, 4, 14.0)
	game.storms.assign(game.storms.filter(func(s: Dictionary) -> bool: return s.left > 0))
