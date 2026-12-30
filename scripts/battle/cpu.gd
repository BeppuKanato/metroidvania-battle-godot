class_name Cpu
extends RefCounted
## CPUの考え方。目標を選ぶ（choose）→ 道をたどる（travel）→ 着いたら何かする（arrive）。
## 近くに敵が見えたら戦う（fight）。道は、地図を作ったときの「行ける場所の表」（Maze.links）で探す。

const PATIENCE := 60 * 25  ## 1つの目標を追いかけるコマ数の上限

## CPU1人の頭の中
class Mind:
	var kind := &""             ## 目標の種類
	var thing: Variant          ## 目標そのもの（玉、敵、扉など）
	var goal: Callable          ## そのマスは目標か
	var until := 0
	var path := PackedInt32Array()
	var skip := []              ## 届かなかったので、もう狙わないもの
	var bad := {}               ## 失敗した動き → 回数
	var wait := 0
	var tries := 0
	# 今している動き
	var move: Array = []
	var move_from := 0
	var move_to := 0
	var move_time := 0
	var move_crawl := false
	var out_at := -1
	var tracing := false        ## 道をたどっているか
	var ahead := 0.0            ## 早回しの端数（hunt.gd の _hurry）
	# 戦い
	var foe: Fighter
	var fought := 0
	var timer := 0
	var back := 0
	var saw := &""


static func think(game: Match, b: Fighter) -> Mover.Keys:
	var k := Mover.Keys.new()
	var a := b.mind
	a.tracing = false
	if b.stun > 0:
		a.move = []
		a.path.clear()
		return k
	if game is Hunt:
		if not b.flight.is_empty() or Hunter.use_special(game, b):
			return k
	b.run = b.run_now()
	b.leap = b.leap_now(b.spring)
	var racing := game is Hunt and game.phase == Match.Phase.BRAWL and (game as Hunt).rule == &"flags"
	if game.phase == Match.Phase.BRAWL and not racing:
		if game is Hunt and (game as Hunt).rule == &"crown":
			Contest.steer(game, b, k)
			return k
		var target := game.nearest(b)
		if target:
			fight(game, b, target, k)
		return k
	if game.frame % 8 == b.id and a.move.is_empty():
		a.foe = _look_for_foe(game, b)
	var cell := game.maze.cell_at(b.x, b.y)
	var can_fight := a.foe != null and a.foe.hp > 0.0 and a.move.is_empty() and game.maze.crawl[cell] == 0 and not b.on_vine
	if can_fight:
		a.fought += 1
		if a.fought < 60 * 12:
			a.path.clear()
			fight(game, b, a.foe, k)
			return k
		if a.fought > 60 * 20: # 長引いたら、しばらく離れてからまた戦う
			a.fought = 0
	elif a.foe == null:
		a.fought = 0
	b.leap = 1.0
	a.tracing = true
	b.run = Mover.RUN # 行ける場所の表は元の速さで作ってあるので、道をたどる間は元の速さに戻す
	_travel(game, b, k)
	return k


static func _look_for_foe(game: Match, b: Fighter) -> Fighter:
	var best: Fighter = null
	var least := INF
	for o in game.bodies:
		if not game.are_enemies(b, o):
			continue
		var reach := 10.0
		if o.is_big(): # 中ボスには、勝てそうなときだけ挑む
			reach = 11.0 if _dares(b, o.boss.king) else 0.0
		elif game is Hunt and o.is_player() and not Hunter.cares(game, b, o):
			continue
		elif not o.is_player() and is_same(o, b.mind.thing):
			reach = 8.0
		elif o.kind == Fighter.Kind.MOB:
			reach = 3.0
		var d := b.distance_to(o)
		if d < reach and d < least and absf(o.y - b.y) < 6.0 and game.maze.sees(b.pos, o.pos):
			least = d
			best = o
	if best and (b.hp > 25.0 or not best.is_player() or best.hp < b.hp):
		return best
	return null


## 賞金がかかっているか、特別なアイテムを持っている人は、狙う価値がある
static func _is_wanted(game: Match, o: Fighter) -> bool:
	return o.gift != &"" or game.happening.get("kind", &"") == &"bounty" and not game.happening.soon and game.happening.who == o


## 中ボスに挑めるくらい育っているか
static func _dares(b: Fighter, king := false) -> bool:
	if b.gear:
		return Hunter._power(b) >= (4.0 if king else 2.0) and b.hp > b.max_hp * (0.3 if b.mind.foe and b.mind.foe.is_big() else 0.7)
	return b.strength() >= (11 if king else 5) and b.hp > (30.0 if b.mind.foe and b.mind.foe.is_big() else b.max_hp * 0.7)


# ---- 目標を選ぶ ----

static func _choose(game: Match, b: Fighter) -> void:
	var a := b.mind
	var w := game.world.width
	a.until = game.frame + PATIENCE
	if game is Hunt:
		Hunter.choose(game, b)
		return
	if b.hp < 40.0:
		a.kind = &"rest"
		a.thing = null
		a.goal = _in_room(game, _nearest_rest(game, b))
		return
	var skill_count := b.skills().size()
	var full := skill_count >= Skills.HANDS.size()
	var offers := [] # [遠さ, 種類, もの]。近いものほど選びやすい
	var offer := func(kind: StringName, thing: Variant, at: Vector2, scale: float, extra := 0.0) -> void:
		offers.append([b.pos.distance_to(at) * scale + extra, kind, thing])

	var random := game.random
	for o in game.orbs:
		var useful: bool = b.star(o.skill) < Skills.MAX_STAR if b.has(o.skill) else b.room_for(o.skill) >= 0 or o.star > 0
		if o.lock <= 0 and useful and game.world.links.has(o.cell) and not _skips(a, o):
			offer.call(&"orb", o, Vector2(o.x, o.y), random.randf_range(0.7, 1.5) * (0.8 if o.star > 0 else 1.0))
	for c in game.coins:
		if game.world.links.has(c.cell) and not _skips(a, c):
			offer.call(&"coin", c, Vector2(c.x, c.y), random.randf_range(1.0, 1.8))
	for c in game.chests:
		if not c.taken and game.world.links.has(c.cell) and not _skips(a, c):
			offer.call(&"chest", c, Vector2(c.x, c.y), random.randf_range(0.5, 1.0))
	for c in game.gifts:
		if b.gift == &"" and game.world.links.has(c.cell) and not _skips(a, c):
			offer.call(&"gift", c, Vector2(c.x, c.y), random.randf_range(0.3, 0.6))
	var h := game.happening
	if h.get("kind", &"") == &"underdog" and not h.soon and h.who == b and game.world.links.has(h.cell):
		offer.call(&"light", h, Vector2(h.x, h.y), 0.2)
	for c in game.shards:
		if game.world.links.has(c.cell) and not _skips(a, c):
			offer.call(&"shard", c, Vector2(c.x, c.y), random.randf_range(0.4, 0.8))
	if skill_count > 0:
		for g in game.mobs:
			if g.hp > 0.0 and (not g.is_big() or _dares(b, g.boss.king)):
				offer.call(&"foe", g, g.pos, (0.6 if g.is_big() else 2.0) * random.randf_range(1.0, 2.0))
	for g in game.gates:
		if not g.open and not b.of_kind(_opener(g.kind)).is_empty() and not _skips(a, g):
			offer.call(&"gate", g, Vector2(g.x, g.y), 0.9)
	if skill_count >= 2:
		for o in game.players:
			if o != b and o.hp > 0.0:
				var few: float = [1.0, 1.0, 1.0, 9.0, 30.0][game.players.size()] # 人が多いほど、わざわざ探しに行かない
				offer.call(&"hunt", o, o.pos, (0.7 if full else 1.5) * (0.4 if _is_wanted(game, o) else few) * random.randf_range(0.8, 1.4), 40.0 if skill_count < o.skills().size() else 0.0)

	var best := [INF, &"roam", null]
	for one: Array in offers:
		if one[0] < best[0]:
			best = one
	a.kind = best[1]
	a.thing = best[2]
	match a.kind:
		&"orb", &"coin", &"chest", &"shard", &"gift", &"light":
			var cell: int = a.thing.cell
			a.goal = func(c: int) -> bool: return c == cell
		&"gate": a.goal = _before_gate(game, a.thing)
		&"foe", &"hunt":
			var at: Vector2 = a.thing.pos
			a.goal = func(c: int) -> bool: return at.distance_to(Vector2(c % w + 0.5, c / w + 0.5)) < 4.0
		_: a.goal = _in_room(game, random.randi() % game.world.rooms.size())


static func _skips(a: Mind, thing: Dictionary) -> bool:
	return a.skip.any(func(t: Variant) -> bool: return is_same(t, thing))


static func _opener(gate_kind: StringName) -> StringName:
	return { Maze.CRACK: Skills.MELEE, Maze.SEAL: Skills.MAGIC, Maze.TARGET: Skills.THROW }[gate_kind]


static func _in_room(game: Match, room: int) -> Callable:
	var rooms := game.world.room
	return func(c: int) -> bool: return rooms[c] == room


static func _nearest_rest(game: Match, b: Fighter) -> int:
	var best := game.world.starts[0]
	for r in game.world.starts:
		if game.world.room_middle(r).distance_to(b.pos) < game.world.room_middle(best).distance_to(b.pos):
			best = r
	return best


## 仕掛けに技が届く場所
static func _before_gate(game: Match, g: Dictionary) -> Callable:
	var world := game.world
	var w := world.width
	var room: int = g.passage.a
	var at := Vector2(g.x, g.y)
	if g.kind == Maze.TARGET:
		return func(c: int) -> bool:
			var from := world.center(c)
			var gap := at - from
			if world.room[c] != room or gap.length() >= 14.0 or absf(gap.y) >= absf(gap.x) * 2.2 + 0.8:
				return false
			return world.sees(from, at - Vector2(signf(gap.x) * 0.9, 0))
	var middle: int = g.passage.middle
	return func(c: int) -> bool:
		return world.room[c] == room and Vector2(c % w - middle % w, c / w - middle / w).length() < 3.6


# ---- 道をたどる ----

static func _travel(game: Match, b: Fighter, k: Mover.Keys) -> void:
	var a := b.mind
	var world := game.world
	var w := world.width
	var c := world.cell_at(b.x, b.y)
	if not a.move.is_empty():
		_keep_moving(game, b, k, c)
		if not a.move.is_empty():
			return
		k.clear()
	if b.on_vine: # つたにつかまったままなら登り切る
		k.jump = true
		return
	var crawl := world.crawl[c] == 1
	if not b.on_ground and not crawl:
		return
	if not crawl and not world.can_stand(c): # 端に引っかかって立っている
		if world.can_stand(c - 1):
			c -= 1
		elif world.can_stand(c + 1):
			c += 1
		else:
			return
	if not world.links.has(c):
		world.links[c] = game.scout.expand(c)
		return
	if not a.goal.is_valid() or game.frame > a.until:
		a.path.clear()
		_choose(game, b)
	var i := a.path.find(c)
	if i < 0:
		a.wait -= 1
		if a.wait > 0 or game.frame % 4 != b.id: # 道を探すのは重いので、CPUごとにコマをずらす
			return
		a.wait = 8
		a.path = _find_path(game, a, c)
		if a.path.is_empty():
			a.goal = Callable()
			if a.thing is Dictionary:
				a.skip.append(a.thing)
			if a.bad.size() > 40:
				a.bad.clear()
			return
		i = 0
	if i >= a.path.size() - 1:
		_arrive(game, b, k)
		return
	if not crawl: # マスの真ん中に立ってから動く
		var middle := c % w + 0.5
		if absf(b.x - middle) > 0.08 or absf(b.vx) > 0.6:
			var gap := middle - b.x - b.vx * 0.031
			k.dir = 0 if absf(gap) < 0.08 else int(signf(gap))
			if k.dir != 0 or absf(b.vx) > 0.6:
				return
	var to := a.path[i + 1]
	var number: int = world.moves.get(c, {}).get(to, -1)
	if number < 0:
		a.path.clear()
		return
	a.move = Scout.MOVES[number]
	a.move_from = c
	a.move_to = to
	a.move_time = 0
	a.move_crawl = crawl
	a.out_at = -1
	_keep_moving(game, b, k, c)


## 選んだ動き（Scout.MOVES の1つ）を、表を作ったときと同じ操作でなぞる
static func _keep_moving(game: Match, b: Fighter, k: Mover.Keys, c: int) -> void:
	var a := b.mind
	var m := a.move
	var f := a.move_time
	a.move_time += 1
	if m[1] == Scout.WHEN_OUT:
		k.dir = m[2] if a.out_at >= 0 and f > a.out_at + 3 else 0
	else:
		k.dir = m[0] if f < m[1] else m[2]
	k.jump = m[3] == 1
	k.pressed = k.jump and f == 0 and not a.move_crawl
	k.down = m[4] == 1 and (a.out_at < 0 if a.move_crawl else f < 12)
	if f == 0:
		return
	var crawl := game.world.crawl[c] == 1
	if not crawl and a.out_at < 0:
		a.out_at = f
	if c != a.move_from if crawl else b.on_ground and (c != a.move_from or f > 20):
		if absi(c - a.move_to) > 1: # 違う場所に着いた。何度も失敗する動きは使わなくなる
			var key := a.move_from * 100000 + a.move_to
			a.bad[key] = a.bad.get(key, 0) + 1
			a.path.clear()
		a.move = []
	elif f > 400:
		a.move = []


## 目標までの一番短い道
static func _find_path(game: Match, a: Mind, from: int) -> PackedInt32Array:
	var links := game.world.links
	var before := { from: -1 }
	var todo := PackedInt32Array([from])
	var i := 0
	while i < todo.size():
		var c := todo[i]
		i += 1
		if a.goal.call(c):
			var path := PackedInt32Array()
			while c >= 0:
				path.append(c)
				c = before[c]
			path.reverse()
			return path
		for n: int in links.get(c, []):
			if not before.has(n) and (a.bad.is_empty() or a.bad.get(c * 100000 + n, 0) <= 2):
				before[n] = c
				todo.append(n)
	return PackedInt32Array()


static func _arrive(game: Match, b: Fighter, k: Mover.Keys) -> void:
	var a := b.mind
	if game is Hunt and Hunter.arrive(game, b):
		return
	match a.kind:
		&"orb":
			if not b.on_orb.is_empty() and is_same(b.on_orb, a.thing): # 弱いほうの技と入れ替える
				var slot := -1
				for i in b.hands.size():
					if b.hands[i] != &"" and Skills.HANDS[i] == Skills.kind(b.on_orb.skill) and b.star(b.hands[i]) < b.on_orb.star:
						slot = i
				if not game.swap(b, slot):
					a.skip.append(a.thing)
			a.goal = Callable()
		&"rest":
			if b.hp > b.max_hp * 0.85:
				a.goal = Callable()
		&"gate":
			var g: Dictionary = a.thing
			if g.open:
				a.goal = Callable()
				return
			b.face = 1 if g.x >= b.x else -1
			for skill in b.of_kind(_opener(g.kind)):
				if b.ready_to(skill) and b.act == &"":
					k.skill = skill
					a.tries += 1
					break
			if a.tries > 4:
				a.tries = 0
				a.skip.append(g)
				a.goal = Callable()
		_: a.goal = Callable()


# ---- 戦う ----

static func fight(game: Match, b: Fighter, t: Fighter, k: Mover.Keys) -> void:
	if b.act != &"":
		return
	var a := b.mind
	var random := game.random
	var in_hall := game.phase == Match.Phase.BRAWL and game.maze == game.hall
	var dx := t.x - b.x
	var dy := t.y - b.y
	var gap := maxf(0.0, absf(dx) - t.half_w + Mover.HALF_W)
	var toward := 1 if dx >= 0.0 else -1
	b.face = toward

	# 相手の振りかぶりや弾が見えたら、弾くか、かわすか、跳ぶ
	var danger := _danger(game, b, t)
	if danger == &"":
		a.saw = &""
	elif a.saw != danger:
		a.saw = danger
		if random.randf() < [0.2, 0.55][game.cpu_level]:
			for guard: StringName in [&"counter", &"shield"]:
				if b.has(guard) and b.ready_to(guard):
					k.skill = Skills.SLOTS[b.hands.find(guard)]
					return
			if b.ready_to(&"dash") and random.randf() < 0.5:
				b.face = -b.face
				k.skill = &"dash"
				return
			k.pressed = true
			k.jump = true

	if in_hall and b.gift in [&"storm", &"giant"] and game.left < 71 * 60 and random.randf() < 0.012 and (b.gift == &"storm" or gap < 4.0):
		k.skill = &"gift"
		return
	a.timer -= 1
	if a.timer > 0:
		if gap > (Hunter.distance(b) if b.gear else 1.7):
			k.dir = toward
		elif b.gear and gap < Hunter.distance(b) - 3.0: # 弓は、間合いを取り直す
			k.dir = -toward
		if a.back > 0:
			a.back -= 1
			k.dir = -toward
	else:
		a.timer = random.randi_range(22, 40) if game.cpu_level == 0 else random.randi_range(9, 20)
		var list := Hunter.options(game, b, t, gap, dy) if b.gear else _options(b, t, gap, dy)
		if not list.is_empty():
			k.skill = list[random.randi() % list.size()]
		elif random.randf() < 0.25:
			a.back = 14
		if dy < -1.6 and b.on_ground and random.randf() < 0.7:
			k.pressed = true
			k.jump = true

	if k.dir != 0 and b.on_ground and not in_hall and not _has_floor(game.maze, b, k.dir):
		k.dir = 0 # 落ちる先が見えない所へは踏み出さない
	if b.vy < 0.0 and not b.on_ground:
		k.jump = true
	if dy > 2.0 and b.on_ground and gap < 5.0 and random.randf() < 0.05:
		k.down = true
	if not b.on_ground and not b.jumped_twice and b.vy > 0.0 and dy < -1.0:
		k.pressed = true
		k.jump = true


static func _danger(game: Match, b: Fighter, t: Fighter) -> StringName:
	if t.act == &"hammer" and t.act_time > 12 and t.act_time < 24:
		return &"hammer"
	if t.act == &"iai" and t.act_time > 6 and t.act_time < 15 and absf(t.y - b.y) < 1.5:
		return &"iai"
	if t.is_big() and (t.warn > 0 and t.warn < 9 or t.boss.move == &"charge" and t.warn == 0 and absf(t.x - b.x) < 5.0):
		return t.boss.move
	for s in game.shots:
		if s.by != b and Vector2(s.x - b.x, s.y - b.y).length() < 2.6 and signf(s.vx) == signf(b.x - s.x):
			return &"shot"
	return &""


## 今の間合いで使える技。何度も入っているものほど選ばれやすい
static func _options(b: Fighter, t: Fighter, gap: float, dy: float) -> Array[StringName]:
	var out: Array[StringName] = []
	var add := func(skill: StringName, count: int) -> void:
		if (b.has(skill) or Skills.kind(skill) == Skills.FREE) and b.ready_to(skill):
			for i in count:
				out.append(skill)
	if t.frost > 6 and gap < 11.0 and b.has(&"thunder") and b.ready_to(&"thunder"): # 凍った相手には雷
		return [&"thunder"]
	if t.stun > 20 and absf(dy) < 1.2: # 止まった相手には、重い一撃
		for skill: StringName in [&"iai", &"hammer"]:
			if b.has(skill) and b.ready_to(skill) and gap < (6.5 if skill == &"iai" else 2.8):
				return [skill]
	if gap < 4.0 and absf(dy) < 0.9:
		add.call(&"spear", 2)
	if gap > 1.5 and gap < 6.0 and absf(dy) < 0.9:
		add.call(&"iai", 1)
	if gap < 1.9 and absf(dy) < 1.1:
		add.call(&"claw", 4 if b.hp < b.max_hp * 0.7 else 2)
	if gap > 1.5 and gap < 6.0 and b.on_ground:
		add.call(&"trap", 1)
	if gap > 2.0 and gap < 9.0:
		add.call(&"boomerang", 2)
		add.call(&"gravity", 1)
		if absf(dy) < 3.0:
			add.call(&"poison", 1)
	if gap < 11.0:
		add.call(&"thunder", 2)
	if gap < 2.9 and absf(dy) < 1.4:
		add.call(&"combo", 2)
		add.call(&"hammer", 3 if t.stun > 10 else 1)
		if gap < 1.8:
			add.call(&"slash", 1)
	var close_range := not b.of_kind(Skills.MELEE).is_empty()
	if gap > 3.0 and gap < 12.0:
		if close_range and gap < 9.0 and absf(dy) < 3.0:
			add.call(&"hook", 1)
		add.call(&"fire", 2)
		add.call(&"ice", 2)
		add.call(&"bow", 2)
		if gap < 8.0 and absf(dy) < 3.0:
			add.call(&"bomb", 1)
		if close_range and gap > 6.0 and gap < 11.0 and absf(dy) < 1.0:
			add.call(&"dash", 1)
	return out


static func _has_floor(maze: Maze, b: Fighter, dir: int) -> bool:
	var c := maze.cell_at(b.x + dir * 0.9, b.y)
	for i in 6:
		if maze.can_stand(c + i * maze.width):
			return true
	return false
