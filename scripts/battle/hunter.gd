class_name Hunter
extends RefCounted
## モードBのCPUの、目標の選び方と技の選び方。道をたどるのと戦うのは cpu.gd と共通。
## ずるをしないように、宝の場所は、自分で見たものか、全員に知らされたものしか使わない。

const SMELL := 34.0  ## かけらや宝箱に気づく距離
const LOST := [5400, 3000]  ## ガラス越しに見ただけの宝へ、回り道が分かるまでのコマ（よわい、ふつう）


static func choose(game: Hunt, b: Fighter) -> void:
	var a := b.mind
	var world := game.world
	var random := game.random
	if b.hp < b.max_hp * 0.35:
		a.kind = &"rest"
		a.thing = null
		a.goal = Cpu._in_room(game, Cpu._nearest_rest(game, b))
		return
	var offers := [] # [遠さ, 種類, もの]
	var offer := func(kind: StringName, thing: Variant, at: Vector2, scale: float, limit := INF) -> void:
		var d := b.pos.distance_to(at)
		if d < limit:
			offers.append([d * scale * random.randf_range(0.8, 1.3), kind, thing])
	for t in game.treasures:
		if game.knows(b, t) and world.links.has(t.cell) and not Cpu._skips(a, t) and not _is_lost(game, b, t):
			offer.call(&"treasure", t, Vector2(t.x, t.y), 0.35)
	var h := game.happening
	if not h.is_empty() and h.soon and h.kind == &"treasure" and world.links.has(h.cell):
		offer.call(&"wait", h, Vector2(h.x, h.y), 0.45, 110.0)
	for c in game.shards:
		if world.links.has(c.cell) and not Cpu._skips(a, c):
			offer.call(&"shard", c, Vector2(c.x, c.y), 0.6, SMELL)
	for o in game.orbs:
		if o.lock <= 0 and world.links.has(o.cell) and not Cpu._skips(a, o) and wants(b, o):
			offer.call(&"orb", o, Vector2(o.x, o.y), 0.9, SMELL)
	for c in game.chests:
		if not c.taken and world.links.has(c.cell) and not Cpu._skips(a, c):
			offer.call(&"chest", c, Vector2(c.x, c.y), 0.8, SMELL)
	for g in game.mobs:
		if g.hp > 0.0 and (not g.is_big() or Cpu._dares(b, g.boss.king)):
			var king := g.is_big() and g.boss.king # 王は宝を持っているので、遠くからでも行く
			offer.call(&"foe", g, g.pos, 0.5 if king else 0.9 if g.is_big() else 1.6, INF if king else 60.0)
	for o in game.players: # 宝を持っている人を追う。遠くの人は、地図に出るほど持っているときだけ
		if o != b and o.hp > 0.0 and o.treasures > 0 and o.guarded <= 0:
			offer.call(&"hunt", o, o.pos, 0.9 if o.treasures >= Hunt.SHOWN_FROM else 1.3, INF if o.treasures >= Hunt.SHOWN_FROM else 26.0)
	for r in world.rooms.size(): # まだ入っていない部屋を探しに行く
		if not b.visited.has(r) and not world.spots[r].is_empty():
			offer.call(&"look", r, world.room_middle(r), 1.0)
	var best := [INF, &"roam", null]
	for one: Array in offers:
		if one[0] < best[0]:
			best = one
	a.kind = best[1]
	a.thing = best[2]
	match a.kind:
		&"treasure", &"wait", &"shard", &"orb", &"chest":
			var cell: int = a.thing.cell
			a.goal = func(c: int) -> bool: return c == cell
		&"foe", &"hunt":
			var at: Vector2 = a.thing.pos
			a.goal = func(c: int) -> bool: return at.distance_to(world.center(c)) < 4.0
		&"look": a.goal = Cpu._in_room(game, a.thing)
		_: a.goal = Cpu._in_room(game, random.randi() % world.rooms.size())


## ガラス越しに見ただけで、まだ道が分かっていないか。
## CPUは「行ける場所の表」を持っているので、そのままだと見た瞬間に正しい道で直行できてしまう。人と同じように迷う時間を作る
static func _is_lost(game: Hunt, b: Fighter, t: Dictionary) -> bool:
	return not t.open and not b.visited.has(t.room) and game.frame - int(t.seen.get(b.id, 0)) < LOST[game.cpu_level]


## 自分に得な武器や魔法か
static func wants(b: Fighter, o: Dictionary) -> bool:
	if b.has(o.skill):
		return b.star(o.skill) < Skills.MAX_STAR
	if Skills.kind(o.skill) == Skills.ARM:
		return b.hands[0] == &"arm_std" or o.star > b.star(b.hands[0])
	return b.hands[1] == &"" or o.star > b.star(b.hands[1])


## 着いた。モードBだけの目標なら片付けて true
static func arrive(game: Hunt, b: Fighter) -> bool:
	var a := b.mind
	match a.kind:
		&"wait": # 宝が現れるまで、その場で待つ
			if not is_same(game.happening, a.thing):
				a.goal = Callable()
		&"orb":
			if not b.on_orb.is_empty() and is_same(b.on_orb, a.thing):
				game.swap(b, 0 if Skills.kind(b.on_orb.skill) == Skills.ARM else 1)
			a.skip.append(a.thing)
			a.goal = Callable()
		&"look":
			b.visited[a.thing] = true
			a.goal = Callable()
		_: return false
	return true


## 戦うときに保つ間合い
static func distance(b: Fighter) -> float:
	return { &"sword": 1.3, &"mallet": 1.9, &"bow": 6.5 }[b.gear.type]


static func options(game: Hunt, b: Fighter, t: Fighter, gap: float, dy: float) -> Array[StringName]:
	var out: Array[StringName] = []
	var add := func(skill: StringName, count: int) -> void:
		for i in count:
			out.append(skill)
	var reach := b.gear.reach
	if b.ready_to(b.gear.act):
		match b.gear.type:
			&"sword":
				if gap < 2.1 * reach and absf(dy) < 1.3:
					add.call(&"h0", 4)
			&"mallet":
				if gap < 2.7 * reach and absf(dy) < 1.5:
					add.call(&"h0", 3)
			&"bow":
				if gap < 15.0 * reach:
					add.call(&"h0", 4)
	var spell := b.hands[1]
	if spell != &"" and b.ready_to(spell):
		match spell:
			&"fire", &"ice":
				if gap > 1.5 and gap < 13.0:
					add.call(&"h1", 2)
			&"thunder":
				if gap < 11.0:
					add.call(&"h1", 2)
			&"shield":
				if gap < 4.0:
					add.call(&"h1", 1)
			&"wind":
				if gap > 4.0:
					add.call(&"h1", 1)
			&"seek":
				if game.phase == Match.Phase.BRAWL:
					add.call(&"h1", 1)
	if b.gear.type != &"bow" and gap > 4.0 and gap < 10.0:
		if absf(dy) < 3.0 and b.ready_to(&"hook"):
			add.call(&"hook", 1)
		if absf(dy) < 1.0 and b.ready_to(&"dash"):
			add.call(&"dash", 1)
	return out
