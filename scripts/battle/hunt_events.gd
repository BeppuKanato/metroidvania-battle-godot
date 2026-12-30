class_name HuntEvents
extends RefCounted
## モードBのイベント。探索1分につき1回くらい起きる。6種類を使い切るまで、同じものは出ない。
## どのイベントでも一緒に宝が1つ現れるので、人が集まる。10秒前に、場所が全員に知らされる。

const LASTS := 60 * 30            ## 狙われる王者と逆転の光が続く長さ
const NOTICE := 600
const BOUNTY := 40

const KINDS := {
	&"refill": { name = "宝箱の復活", soon = "開いた宝箱が、全部元に戻る", color = Color("ffd27a") },
	&"king": { name = "番人の王", soon = "宝を持った番人の王が現れる", color = Color("ff7a4a") },
	&"rain": { name = "宝の雨", soon = "宝とコインが降ってくる", color = Color("ffd84a") },
	&"bounty": { name = "狙われる王者", soon = "1位の居場所が見える。倒すと宝を1つ多く落とす", color = Color("ff9ad0") },
	&"underdog": { name = "逆転の光", soon = "最下位だけが取れる光。スペシャルがすぐたまり、コインも入る", color = Color("9fe8ff") },
	&"gift": { name = "特別なアイテム", soon = "次の試合で使えるアイテムが落ちてくる", color = Color("ffe08a") },
}


static func per_round(game: Hunt) -> int:
	return maxi(2, roundi(game.minutes))


static func make_plan(game: Hunt) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var count := per_round(game)
	for i in count:
		if game.kinds_left.is_empty():
			game.kinds_left.assign(game.event_kinds())
			game.shuffle(game.kinds_left)
		var pick := 0
		if game.round_now == 1 and i == 0: # まだ誰も宝を持たず、宝箱も開いていないうちは、意味のないもの
			while game.kinds_left[pick] in [&"bounty", &"refill"]:
				pick += 1
		out.append({ at = roundi(game.minutes * 3600.0 * (count - i) / (count + 1.0)), kind = game.kinds_left.pop_at(pick), count = 1 })
	return out


static func notice(game: Hunt) -> int:
	return mini(NOTICE, roundi(game.minutes * 300.0))


static func tick(game: Hunt) -> void:
	for one in game.plan:
		if game.left == one.at + notice(game):
			_announce(game, one)
	var h := game.happening
	if h.is_empty():
		return
	h.left -= 1
	if h.soon:
		if h.kind == &"bounty":
			_follow(h, _leader(game, true))
		elif h.kind == &"underdog":
			h.who = _leader(game, false)
		if h.left <= 0:
			_start(game)
		return
	match h.kind:
		&"bounty": _follow(h, h.who)
		&"underdog":
			var who: Fighter = h.who
			if who.hp > 0.0 and who.is_near(Vector2(h.x, h.y), 1.4):
				who.gauge = 1.0
				game.earn(who, BOUNTY)
				game.tell(&"underdog", h.x, h.y, { body = who })
				game.happening = {}
				return
	if h.kind != &"king" and h.left <= 0:
		game.happening = {}


static func _follow(h: Dictionary, who: Fighter) -> void:
	h.who = who
	h.x = who.x
	h.y = who.y


## 宝が一番多い（少ない）人。同じなら、ゲージが少ない（多い）人
static func _leader(game: Hunt, top: bool) -> Fighter:
	var best := game.players[0]
	for b in game.players:
		if b != best and ([b.treasures, -b.gauge] > [best.treasures, -best.gauge]) == top:
			best = b
	return best


static func _announce(game: Hunt, one: Dictionary) -> void:
	var kind: StringName = one.kind
	if kind == &"bounty" and _leader(game, true).treasures == 0: # まだ誰も宝を持っていない
		kind = &"rain"
	elif kind == &"refill" and not game.chests.any(func(c: Dictionary) -> bool: return c.taken):
		kind = &"rain"
	var h := { kind = kind, soon = true, left = notice(game), count = one.count, room = -1, cell = -1, x = 0.0, y = 0.0, who = null }
	if kind == &"king":
		h.lane = game.spare_lane()
		h.room = h.lane.room
		h.x = (h.lane.left + h.lane.right + 1) / 2.0
		h.y = h.lane.y + 0.5
	else:
		h.room = Happening._fair_room(game)
		h.cell = game.spot(h.room)
		var at := game.world.center(h.cell)
		h.x = at.x
		h.y = at.y
	game.happening = h
	game.stats.events += 1
	game.news("予告: " + KINDS[kind].soon)
	game.tell(&"happening", h.x, h.y, { soon = true, kind = kind })


static func _start(game: Hunt) -> void:
	var h := game.happening
	h.soon = false
	h.left = LASTS
	game.news(KINDS[h.kind].name)
	game.tell(&"happening", h.x, h.y, { soon = false, kind = h.kind })
	var later := game.treasures.filter(func(t: Dictionary) -> bool: return t.at == Hunt.At.LATER).slice(0, h.count)
	if h.kind == &"king":
		h.body = game.wake_king(h.lane)
		for t: Dictionary in later:
			t.at = Hunt.At.KING
		return
	var spots: PackedInt32Array = game.world.spots[h.room]
	for i in later.size(): # 雨は部屋じゅうに、ほかは1か所に
		var cell: int = h.cell if h.kind != &"rain" and i == 0 else spots[game.random.randi() % spots.size()]
		game.put_treasure(later[i], cell, 45)
		later[i].open = true
	match h.kind:
		&"rain":
			for i in 12:
				game.drop_coin(spots[game.random.randi() % spots.size()], 5)
			for i in 5:
				game._drop_shard(spots[game.random.randi() % spots.size()], game.shard_names().keys()[i])
		&"gift":
			var kinds := Happening.GIFTS.keys()
			var near := game._cells_beside(h.cell)
			var at := game.world.center(near[0])
			game.gifts.append({ kind = kinds[game.random.randi() % kinds.size()], x = at.x, y = at.y, cell = near[0], lock = 20 })
		&"refill":
			for c in game.chests:
				if c.taken:
					c.taken = false
					c.skill = game._next_gear()
					c.star = 1
					game.tell(&"refill", c.x, c.y, { chest = c })
		&"bounty", &"underdog": return # 終わるまで、印を出し続ける
	game.happening = {}
