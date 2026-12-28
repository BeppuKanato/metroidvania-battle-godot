class_name Hunter
extends RefCounted
## モードBのCPUの考え方。勝つために「得られる点 × 成功しそうな度合い ÷ かかる時間」が一番大きいものを選ぶ。
## ビルドの強化も、決戦と奪い合いで役に立つ分を点に直して比べる。残り時間が少ないほど、強化の価値は下がる。
## ずるをしないように、人の画面にも出ている情報（見た宝、地図の輪、入った部屋の宝箱、宝3つ以上の人）しか使わない。
## 道をたどるのと戦うのは cpu.gd と共通。

const SPEED := 4.5   ## 迷宮を進む速さの目安（直線距離、1秒に何マスか）
const SIGHT := 26.0  ## 近くの人に気づく距離

## 武器種ごとの、欲しいスキル。武器に足りない仕事を補うものほど高い
const TASTE := {
	&"sword": { &"ice": 3.0, &"gravity": 3.0, &"wind": 2.2, &"trap": 2.0, &"fire": 2.0, &"thunder": 2.0, &"shield": 1.8, &"bomb": 1.2, &"wall": 1.2, &"decoy": 1.0 },
	&"mallet": { &"gravity": 3.2, &"trap": 3.0, &"ice": 2.8, &"shield": 2.2, &"thunder": 1.6, &"wind": 1.6, &"wall": 1.4, &"fire": 1.4, &"decoy": 1.0, &"bomb": 1.0 },
	&"bow": { &"bomb": 2.8, &"wall": 2.4, &"ice": 2.6, &"trap": 2.4, &"wind": 2.2, &"fire": 2.2, &"thunder": 2.2, &"shield": 1.6, &"gravity": 1.2, &"decoy": 1.2 },
}


# ---- どこへ行くか ----

static func choose(game: Hunt, b: Fighter) -> void:
	var a := b.mind
	var world := game.world
	var random := game.random
	if game.phase == Match.Phase.BRAWL: # 旗取り競走
		var goal: int = game.flag.cell
		a.kind = &"flag"
		a.thing = null
		a.goal = func(c: int) -> bool: return c == goal
		return
	if b.hp < b.max_hp * 0.35:
		a.kind = &"rest"
		a.thing = null
		a.goal = Cpu._in_room(game, Cpu._nearest_rest(game, b))
		return
	var part := (game.rounds - game.round_now + game.left / (game.minutes * 3600.0)) / game.rounds
	var build := 0.25 + 0.45 * part                 # 強化1つの価値（点）
	var ahead := _ahead(game, b)
	var noise: float = [0.45, 0.15][game.cpu_level] # よわいCPUは、選び方にむらがある
	var best := [0.0, &"roam", null]
	var offers := [best] # 関数の中から書き換えるので、配列に入れておく
	var offer := func(kind: StringName, thing: Variant, at: Vector2, value: float, extra := 0.0) -> void:
		var seconds := b.pos.distance_to(at) / SPEED + extra + 1.5
		if seconds > game.left / 60.0 + 4.0: # もう間に合わない
			return
		var rate := value / seconds * random.randf_range(1.0 - noise, 1.0 + noise)
		if rate > offers[0][0]:
			offers[0] = [rate, kind, thing]
	var fits := func(thing: Dictionary) -> bool: return world.links.has(thing.cell) and not Cpu._skips(a, thing)

	for t in game.treasures:
		if game.knows(b, t) and fits.call(t):
			offer.call(&"treasure", t, Vector2(t.x, t.y), 1.0 if not t.open else 0.8) # 全員が知っている宝は、先を越されやすい
	for z in game.zones: # 偽の宝は、CPUも時々だまされる
		if z.kind == &"decoy" and z.by != b and z.by.id * 7 % 3 != b.id and game.world.room[game.world.cell_at(z.x, z.y)] == game.world.room[game.world.cell_at(b.x, b.y)]:
			var fake := { cell = game.world.cell_at(z.x, z.y), x = z.x, y = z.y }
			if fits.call(fake):
				offer.call(&"coin", fake, Vector2(z.x, z.y), 0.8)
	_look_around(game, b, offer)
	_think_events(game, b, offer, build)
	for c in game.chests:
		if not c.taken and fits.call(c) and b.visited.has(c.room):
			offer.call(&"chest", c, Vector2(c.x, c.y), 0.06 + (build * _need(b, c.skill) if wants(b, c) else 0.0))
	for o in game.orbs:
		if o.lock <= 0 and fits.call(o) and b.pos.distance_to(Vector2(o.x, o.y)) < SIGHT and wants(b, o):
			offer.call(&"orb", o, Vector2(o.x, o.y), build * _need(b, o.skill))
	for c in game.shards:
		if b.pos.distance_to(Vector2(c.x, c.y)) < SIGHT and fits.call(c):
			offer.call(&"coin", c, Vector2(c.x, c.y), build * 0.35)
	var cash := build / Vendor.price(b) if b.perks.size() < Vendor.LIMIT and game.round_now < game.rounds else 0.0 # コイン1枚の価値
	for c in game.coins:
		if cash > 0.0 and b.pos.distance_to(Vector2(c.x, c.y)) < SIGHT and fits.call(c):
			offer.call(&"coin", c, Vector2(c.x, c.y), cash * c.value)
	for g in game.mobs:
		if g.hp <= 0.0:
			continue
		if not g.is_big():
			if b.pos.distance_to(g.pos) < 18.0:
				offer.call(&"foe", g, g.pos, 0.04 + cash * Hunt.COINS_MOB, 1.0)
		elif b.hp > b.max_hp * 0.7 and (g.boss.king or b.visited.has(g.home)):
			var win := clampf(0.25 + 0.12 * _power(b), 0.1, 0.95) * (0.7 if g.boss.king else 1.0)
			var prize: float = build * 1.2 + cash * Hunt.COINS_BOSS + (float(game.treasures.filter(func(t: Dictionary) -> bool: return t.at == Hunt.At.KING).size()) if g.boss.king else 0.0)
			offer.call(&"foe", g, g.pos, prize * win, 34.0 if g.boss.king else 18.0)
	for o in game.players:
		if o == b or o.hp <= 0.0 or o.treasures <= 0 or o.guarded > 0 or o.dark > 0:
			continue
		if o.treasures >= Hunt.SHOWN_FROM or b.pos.distance_to(o.pos) < SIGHT or _is_marked(game, o):
			offer.call(&"hunt", o, o.pos, _worth(game, b, o) * _chance(b, o) * (0.45 if ahead >= 2 else 1.0), 7.0)

	best = offers[0]
	a.kind = best[1]
	a.thing = best[2]
	match a.kind:
		&"treasure", &"wait", &"orb", &"chest", &"coin", &"light", &"gift":
			var cell: int = a.thing.cell
			a.goal = func(c: int) -> bool: return c == cell
		&"foe", &"hunt":
			var at: Vector2 = a.thing.pos
			a.goal = func(c: int) -> bool: return at.distance_to(world.center(c)) < 4.0
		&"look": a.goal = Cpu._in_room(game, a.thing)
		_: a.goal = Cpu._in_room(game, random.randi() % world.rooms.size())
	if a.kind == &"hunt": # 相手は動くので、こまめに考え直す
		a.until = game.frame + 60 * 6


## まだ見ていない部屋。地図の「この辺り」の輪にかかる部屋ほど、宝がありそう
static func _look_around(game: Hunt, b: Fighter, offer: Callable) -> void:
	var world := game.world
	var hope := {}
	for t in game.treasures:
		if t.at != Hunt.At.FLOOR or game.knows(b, t):
			continue
		var rooms := []
		for r in world.rooms.size():
			if not b.visited.has(r) and not world.spots[r].is_empty() and world.room_middle(r).distance_to(t.hint) < Hunt.HINT + 3.0:
				rooms.append(r)
		for r: int in rooms:
			hope[r] = hope.get(r, 0.0) + 0.85 / rooms.size()
	for r in world.rooms.size():
		if not b.visited.has(r) and not world.spots[r].is_empty():
			offer.call(&"look", r, world.room_middle(r), 0.03 + hope.get(r, 0.0), 1.0)


static func _think_events(game: Hunt, b: Fighter, offer: Callable, build: float) -> void:
	for c in game.gifts:
		if b.gift == &"" and game.world.links.has(c.cell):
			offer.call(&"gift", c, Vector2(c.x, c.y), 0.7)
	var h := game.happening
	if h.is_empty():
		return
	if h.soon:
		if h.cell >= 0 and game.world.links.has(h.cell) and b.pos.distance_to(Vector2(h.x, h.y)) / SPEED + 2.0 < h.left / 60.0 + 12.0:
			offer.call(&"wait", h, game.world.center(h.cell), 0.6 * h.count, h.left / 60.0 * 0.5)
	elif h.kind == &"underdog" and h.who == b and game.world.links.has(h.cell):
		offer.call(&"light", h, Vector2(h.x, h.y), 0.6 + build)


## 倒すと動く宝の数。1位から奪うと差が2つ縮むので、その分も数える
static func _worth(game: Hunt, b: Fighter, o: Fighter) -> float:
	var drop := 1.0 + (1.0 if o.has_perk(&"greed") and o.treasures > 1 else 0.0) + (1.0 if _is_marked(game, o) else 0.0)
	var value := minf(drop, o.treasures)
	if o.treasures > b.treasures:
		value *= 1.35
	if game.left < 3600 and _ahead(game, b) < 0: # 終わりが近くて負けている
		value *= 1.6
	return value


static func _is_marked(game: Hunt, o: Fighter) -> bool:
	return game.happening.get("kind", &"") == &"bounty" and not game.happening.soon and game.happening.who == o


## 倒せそうな度合い。体力と、育ち方の差で見る
static func _chance(b: Fighter, o: Fighter) -> float:
	return clampf(0.45 + 0.35 * (b.hp / b.max_hp - o.hp / o.max_hp) + 0.06 * (_power(b) - _power(o)) + (0.2 if b.gauge >= 1.0 else 0.0) - (0.4 if o.armor > 0 else 0.0), 0.05, 0.95)


static func _power(b: Fighter) -> float:
	return b.perks.size() + b.hands.slice(1).filter(func(s: StringName) -> bool: return s != &"").size() + (1.0 if b.hands[0] != &"arm_std" else 0.0) + 0.5 * b.star(b.hands[0])


## 自分の宝が、ほかで一番多い人よりいくつ多いか
static func _ahead(game: Hunt, b: Fighter) -> int:
	var most := 0
	for o in game.players:
		if o != b:
			most = maxi(most, o.treasures)
	return b.treasures - most


# ---- ビルド ----

static func _need(b: Fighter, skill: StringName) -> float:
	if Skills.kind(skill) == Skills.ARM:
		return 1.0
	return TASTE[b.gear.type][skill] / 2.5


## 自分に得な武器やスキルか
static func wants(b: Fighter, o: Dictionary) -> bool:
	var star: int = o.get("star", 0)
	if b.has(o.skill):
		return b.star(o.skill) < Skills.MAX_STAR
	if Skills.kind(o.skill) == Skills.ARM:
		return b.hands[0] == &"arm_std" or star > b.star(b.hands[0])
	return slot_for(b, o.skill, star) > 0


## スキルを入れる枠。空きがなければ、今より欲しいときだけ、弱いほうと替える
static func slot_for(b: Fighter, skill: StringName, star: int) -> int:
	var worst := -1
	var least := INF
	for i in range(1, Hunt.SKILL_SLOTS + 1):
		if b.hands[i] == &"":
			return i
		var value: float = TASTE[b.gear.type][b.hands[i]] + 0.5 * b.star(b.hands[i])
		if value < least:
			least = value
			worst = i
	return worst if TASTE[b.gear.type][skill] + 0.5 * star > least + 0.4 else -1


## 着いた。モードBだけの目標なら片付けて true
static func arrive(game: Hunt, b: Fighter) -> bool:
	var a := b.mind
	match a.kind:
		&"wait": # 宝が現れるまで、その場で待つ
			if not is_same(game.happening, a.thing) or not game.happening.soon:
				a.goal = Callable()
		&"orb":
			if not b.on_orb.is_empty() and is_same(b.on_orb, a.thing):
				game.swap(b, 0 if Skills.kind(b.on_orb.skill) == Skills.ARM else slot_for(b, b.on_orb.skill, b.on_orb.star))
			a.skip.append(a.thing)
			a.goal = Callable()
		&"look":
			b.visited[a.thing] = true
			a.goal = Callable()
		_: return false
	return true


# ---- 戦い ----

## 近くの人と戦うか。宝を持っていない相手は、近づかれたときだけ相手をする
static func cares(game: Hunt, b: Fighter, o: Fighter) -> bool:
	var d := b.distance_to(o)
	if game.phase == Match.Phase.BRAWL: # 競走中は、時々だけ横やりを入れる
		return d < 3.0 and (game.frame / 90 + b.id) % 4 == 0
	if o.dark > 0:
		return d < 3.0
	if b.hp < b.max_hp * 0.35:
		return d < 3.0
	if b.calm < 90 or d < 4.0:
		return true
	if o.treasures > 0 and o.guarded <= 0:
		return _worth(game, b, o) * _chance(b, o) > (0.7 if _ahead(game, b) >= 2 else 0.4)
	return false


## スペシャルを使う場面か。使うなら true
static func use_special(game: Hunt, b: Fighter) -> bool:
	if game.frame % 20 != b.id * 5 or not Special.ready_for(game, b):
		return false
	if game.phase == Match.Phase.BRAWL:
		if game.left > game.brawl_frames() - 240 or game.random.randf() > 0.12:
			return false
		var foes := Special.targets(game, b)
		if foes.is_empty():
			return false
		var gap := b.pos.distance_to(Vector2(foes[0].x, foes[0].y))
		if b.look == 2 and gap > 14.0 or game.rule == &"flags" and b.look < 2 and gap < 14.0:
			return false
		Special.fire(game, b, foes[0] if b.look in [0, 1] else {})
		return true
	if game.random.randf() > [0.15, 0.4][game.cpu_level]:
		return false
	match b.look:
		0, 1: # 宝を2つ以上持っている人か、全員が知っている宝へ
			for t in Special.targets(game, b):
				var good: bool = t.body.treasures >= 2 and t.body.guarded <= 0 if t.body else t.treasure.open or t.treasure.seen.has(b.id)
				if good and (t.body or b.look == 0) and b.pos.distance_to(Vector2(t.x, t.y)) > (12.0 if b.look == 0 else 0.0):
					Special.fire(game, b, t)
					return true
		2:
			for o in game.players:
				if o != b and o.hp > 0.0 and o.treasures > 0 and o.guarded <= 0 and b.distance_to(o) < 12.0:
					Special.fire(game, b, {})
					return true
		3:
			for o in game.players:
				if o != b and o.hp > 0.0 and o.treasures > 0 and o.guarded <= 0 and b.distance_to(o) < 30.0:
					Special.fire(game, b, {})
					return true
	return false


## 戦うときに保つ間合い
static func distance(b: Fighter) -> float:
	var reach := b.gear.reach
	if b.gear.type == &"bow":
		return 6.5 * reach if b.reload <= 0 else 9.0
	return 1.3 * reach if b.gear.type == &"sword" else 1.9 * reach


static func options(_game: Hunt, b: Fighter, t: Fighter, gap: float, dy: float) -> Array[StringName]:
	var out: Array[StringName] = []
	var add := func(skill: StringName, count: int) -> void:
		for i in count:
			out.append(skill)
	var reach := b.gear.reach
	if b.ready_to(b.gear.act):
		match b.gear.type:
			&"sword":
				if gap < 2.0 * reach and absf(dy) < 1.3:
					add.call(&"h0", 4)
			&"mallet":
				if gap < 2.7 * reach and absf(dy) < 1.5:
					add.call(&"h0", 2 + (3 if t.slow > 0 or t.stun > 12 or t.caught > 0 or t.act != &"" else 0))
			&"bow":
				if gap < 15.0 * reach and b.reload <= 0:
					add.call(&"h0", 4)
	for i in range(1, Hunt.SKILL_SLOTS + 1):
		var skill := b.hands[i]
		if skill != &"" and b.ready_to(skill) and _fits_now(b, skill, gap, dy, t):
			add.call(Skills.SLOTS[i], 3)
	if b.gear.type != &"bow" and gap > 4.0 and gap < 10.0:
		if absf(dy) < 3.0 and b.ready_to(&"hook"):
			add.call(&"hook", 1)
		if absf(dy) < 1.0 and b.ready_to(&"dash"):
			add.call(&"dash", 1)
	return out


static func _fits_now(b: Fighter, skill: StringName, gap: float, dy: float, t: Fighter) -> bool:
	match skill:
		&"thunder": return gap < 11.0
		&"fire": return gap > 1.5 and gap < 13.0
		&"ice": return gap > 1.5 and gap < 13.0 and t.slow <= 0
		&"gravity": return gap > 2.0 and gap < 9.0
		&"bomb": return gap < 7.0 and absf(dy) < 3.0 and (b.gear.type != &"bow" or gap < 4.5)
		&"trap": return gap > 1.5 and gap < 6.0 and b.on_ground
		&"shield": return gap < 4.0
		&"wall": return gap > 2.5 and gap < 6.0 and (b.gear.type == &"bow" and b.reload > 0 or b.hp < b.max_hp * 0.4)
		&"wind": return gap > 4.0
		&"decoy": return gap > 3.0
	return false
