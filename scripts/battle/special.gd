class_name Special
extends RefCounted
## モードBのスペシャル。宝1〜2個を動かせる、一発逆転の切り札。
## ゲージがたまると使える。宝が少ない人ほど早くたまる。決戦では、全員が1回ずつ使える。

const FILL := 60.0 * 330.0      ## 何もしなくても、これだけのコマでたまる
const CATCH_UP := 0.4           ## 1位との宝の差1つごとに、たまる速さが増える割合
const PER_DAMAGE := 0.0015      ## 与えたダメージ1につき
const AIM_TIME := 60 * 6        ## 地図で選んでいられる長さ

const FLY_READY := 45           ## 飛び込む前の予告
const FLY_SPEED := 1.5
const FLY_DAMAGE := 55.0
const FLY_REACH := 3.6
const RAIN_READY := 60
const RAIN_TIME := 360
const RAIN_EVERY := 8
const RAIN_WIDE := Vector2(9, 5)
const STAR_FALL := 32
const STAR_DAMAGE := 20.0
const STAR_REACH := 1.7
const ARMOR_TIME := 480
const QUAKE_DAMAGE := 14.0
const DARK_TIME := 600


static func fill(game: Hunt, b: Fighter) -> void:
	var most := 0
	for o in game.players:
		most = maxi(most, o.treasures)
	b.gauge = minf(1.0, b.gauge + (1.0 + minf(1.2, CATCH_UP * (most - b.treasures))) / FILL)


static func ready_for(game: Hunt, b: Fighter) -> bool:
	return b.gauge >= 1.0 and b.hp > 0.0 and b.stun <= 0 and b.act == &"" and b.armor <= 0 and b.dark <= 0 and not b.crawling and game.phase in [Match.Phase.EXPLORE, Match.Phase.BRAWL]


## スペシャルのボタン。ルカとノエルは、まず地図で行き先を選ぶ
static func press(game: Hunt, b: Fighter) -> void:
	if not b.aims.is_empty():
		var target: Dictionary = b.aims[b.aim_at]
		b.aims.clear()
		fire(game, b, target)
		return
	if not ready_for(game, b):
		return
	if b.look in [0, 1]:
		var list := targets(game, b)
		if list.is_empty():
			return
		if game.phase == Match.Phase.EXPLORE:
			b.aims = list
			b.aim_at = 0
			b.aim_left = AIM_TIME
			game.tell(&"aim", b.x, b.y, { body = b })
			return
		fire(game, b, list[0])
		return
	fire(game, b, {})


## 選べる行き先 { x, y, body か treasure }。近い順。選んでいる間だけ、全員の居場所が分かる
static func targets(game: Hunt, b: Fighter) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if game.phase == Match.Phase.BRAWL and not game.flag.is_empty(): # 競走では、旗へ
		return [{ x = game.flag.x, y = game.flag.y, treasure = {}, body = null }]
	if game.phase == Match.Phase.BRAWL and not game.crown.is_empty() and game.crown.by and game.crown.by != b and game.crown.by.hp > 0.0: # 王冠の持ち主へ
		return [{ x = game.crown.by.x, y = game.crown.by.y, treasure = {}, body = game.crown.by }]
	if game.phase == Match.Phase.EXPLORE:
		for t in game.treasures:
			if t.at == Hunt.At.FLOOR:
				out.append({ x = t.x, y = t.y, treasure = t, body = null })
	for o in game.players:
		if o != b and o.hp > 0.0:
			out.append({ x = o.x, y = o.y, treasure = {}, body = o })
	out.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return b.pos.distance_to(Vector2(p.x, p.y)) < b.pos.distance_to(Vector2(q.x, q.y)))
	return out


static func fire(game: Hunt, b: Fighter, target: Dictionary) -> void:
	if not ready_for(game, b):
		return
	b.gauge = 0.0
	game.stats.specials += 1
	b.mind = Cpu.Mind.new() if b.is_cpu else b.mind
	match b.look:
		0:
			b.flight = { target = target, left = 3 if game.phase == Match.Phase.BRAWL and game.flag.is_empty() else 1, ready = FLY_READY }
			b.act = &"special"
			b.act_time = 0
			b.act_rest = 0.0
		1:
			game.rains.append({ by = b, x = target.x, y = target.y, body = target.body if game.phase == Match.Phase.BRAWL else null, age = 0 })
		2:
			b.armor = ARMOR_TIME if game.phase == Match.Phase.EXPLORE else ARMOR_TIME * 3 / 4
			b.grow(b.armor)
		3:
			b.dark = DARK_TIME
			b.robbed.clear()
	game.tell(&"special", b.x, b.y, { body = b, look = b.look, target = target })
	game.news("%sがスペシャルを使った" % b.name)


## 地図で選んでいる間の操作。動けないので、安全な所で使う
static func aim(b: Fighter, k: Mover.Keys) -> void:
	b.aim_left -= 1
	b.aims.assign(b.aims.filter(func(a: Dictionary) -> bool: return a.treasure.at == Hunt.At.FLOOR if a.body == null else a.body.hp > 0.0))
	for a in b.aims:
		if a.body:
			a.x = a.body.x
			a.y = a.body.y
	if b.aim_left <= 0 or b.stun > 0 or k.pressed: # ジャンプでやめる。ゲージは減らない
		b.aims.clear()
	if b.aims.is_empty():
		return
	b.aim_at = clampi(b.aim_at, 0, b.aims.size() - 1)
	if k.dir != 0 and b.lean == 0:
		b.aim_at = posmod(b.aim_at + k.dir, b.aims.size())


## ルカ。力をためてから、壁を突き抜けて一直線に飛ぶ
static func fly(game: Hunt, b: Fighter) -> void:
	var f := b.flight
	b.invincible = maxi(b.invincible, 3)
	b.vx = 0.0
	b.vy = 0.0
	b.on_ground = false
	var body: Fighter = f.target.body
	if f.ready > 0:
		f.ready -= 1
		if body: # 直前まで狙いを合わせる。最後の瞬間に動けば、かわせる
			if f.ready > 14:
				f.target.x = body.x
				f.target.y = body.y
		return
	var goal := Vector2(f.target.x, f.target.y)
	var way := goal - b.pos
	b.face = 1 if way.x >= 0.0 else -1
	if way.length() > FLY_SPEED:
		b.x += way.normalized().x * FLY_SPEED
		b.y += way.normalized().y * FLY_SPEED
		return
	_land(game, b, goal)
	game.tell(&"meteor", b.x, b.y)
	game.feel(b.x, b.y, 8, 16.0)
	for o in game.bodies.duplicate():
		if game.are_enemies(b, o) and o.is_near(b.pos, FLY_REACH):
			game.hit(b, o, FLY_DAMAGE if f.left == 1 and game.phase == Match.Phase.EXPLORE else FLY_DAMAGE * 0.75, 18.0 if o.x >= b.x else -18.0)
	f.left -= 1
	var next := targets(game, b) if f.left > 0 else ([] as Array[Dictionary])
	if next.is_empty():
		b.act = &""
		b.flight = {}
		b.invincible = 40
		return
	f.target = next[0]
	f.ready = 24


## 飛んだ先で、立てる場所に収める
static func _land(game: Hunt, b: Fighter, at: Vector2) -> void:
	var cell := game.maze.cell_at(at.x, at.y)
	for i in 6: # 相手が空中にいたら、その下の床へ
		if game.maze.can_stand(cell):
			break
		if cell + game.maze.width < game.maze.solid.size() and game.maze.solid[cell + game.maze.width] == 0:
			cell += game.maze.width
	var x := at.x
	var y := at.y
	if game.maze.can_stand(cell):
		y = cell / game.maze.width + 0.55
	for side: float in [-Mover.HALF_W, Mover.HALF_W]:
		if game.maze.is_solid(floori(x + side), floori(y)):
			x = cell % game.maze.width + 0.5
	b.place(x, y)


## 降っている星。敵の足元と、周りのでたらめな場所に交互に落ちる
static func tick_rains(game: Hunt) -> void:
	for r in game.rains:
		r.age += 1
		if r.body and r.body.hp > 0.0: # 決戦では、相手をゆっくり追う
			r.x = move_toward(r.x, r.body.x, 0.05)
		var t: int = r.age - RAIN_READY
		if t < 0 or t % RAIN_EVERY != 0:
			continue
		var at := Vector2(r.x, r.y) + Vector2(game.random.randf_range(-1, 1), game.random.randf_range(-1, 1)) * RAIN_WIDE
		var inside := game.players.filter(func(o: Fighter) -> bool: return o != r.by and o.hp > 0.0 and absf(o.x - r.x) < RAIN_WIDE.x + 1.0 and absf(o.y - r.y) < RAIN_WIDE.y + 2.0)
		if t / RAIN_EVERY % 2 == 0 and not inside.is_empty():
			at = inside[game.random.randi() % inside.size()].pos
		game.stars.append({ by = r.by, x = at.x, y = at.y, left = STAR_FALL })
	game.rains.assign(game.rains.filter(func(r: Dictionary) -> bool: return r.age < RAIN_READY + RAIN_TIME))
	for s in game.stars:
		s.left -= 1
		if s.left > 0:
			continue
		var at := Vector2(s.x, s.y)
		game.tell(&"star", s.x, s.y)
		for o in game.bodies.duplicate():
			if game.are_enemies(s.by, o) and o.invincible <= 0 and o.is_near(at, STAR_REACH):
				game.strike_special(s.by, o, STAR_DAMAGE, 6.0 if o.x >= s.x else -6.0)
				o.invincible = 24 # 続けて当たって、逃げられなくならないように
	game.stars.assign(game.stars.filter(func(s: Dictionary) -> bool: return s.left > 0))


## ネロ。暗い間に触れた相手から、宝を1つずつ盗む
static func rob(game: Hunt, b: Fighter) -> void:
	for o in game.players:
		if o == b or o.hp <= 0.0 or o.treasures <= 0 or o.guarded > 0 or o in b.robbed or not o.is_near(b.pos, 1.3):
			continue
		b.robbed.append(o)
		for t in game.treasures:
			if t.by == o:
				t.by = b
				break
		o.treasures -= 1
		b.treasures += 1
		b.kept = maxi(b.kept, b.treasures)
		game.stats.steals += 1
		game.tell(&"robbed", o.x, o.y, { from = b, body = o })
		game.news("%sが%sの宝を盗んだ" % [b.name, o.name])
