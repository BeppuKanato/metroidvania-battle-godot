class_name Foe
extends RefCounted
## 番人と弱い敵の動き。持ち場の部屋の、床の上だけを動く。

static func think(game: Match, b: Fighter) -> Mover.Keys:
	var k := Mover.Keys.new()
	if b.stun > 0:
		b.warn = 0
		return k
	if b.style == &"walk":
		_walk(game, b, k)
	else:
		_guard(game, b, k)
	return k


static func _can_step(game: Match, b: Fighter, dir: int) -> bool:
	var c := game.maze.cell_at(b.x + dir * 0.8, b.y)
	return game.maze.can_stand(c) and game.maze.room[c] == b.home


## 弱い敵: 行ったり来たりして、触れると痛い
static func _walk(game: Match, b: Fighter, k: Mover.Keys) -> void:
	if b.on_ground and not _can_step(game, b, b.face):
		b.face = -b.face
	if game.frame % 3 and _can_step(game, b, b.face):
		k.dir = b.face
	for o in game.players:
		if o.hp > 0.0 and absf(o.x - b.x) < 0.7 and absf(o.y - b.y) < 0.8 and o.invincible <= 0 and o.guard <= 0:
			game.wound(o, 6.0, signf(o.x - b.x) * 7.0, b)
			o.invincible = 40


## 番人: 近づいて斬るか、離れて撃つ。攻撃の前に予告（warn）を出す
static func _guard(game: Match, b: Fighter, k: Mover.Keys) -> void:
	var target: Fighter = null
	for o in game.players:
		if o.hp > 0.0 and b.distance_to(o) < 13.0 and (target == null or absf(o.x - b.x) < absf(target.x - b.x)):
			target = o
	if target == null or not game.maze.sees(b.pos, target.pos):
		b.warn = 0
		return
	var dx := target.x - b.x
	if b.warn > 0:
		b.warn -= 1
		if b.warn == 0:
			b.plan = 60
			if b.style == &"slash":
				game.strike(b, 2.3, 1.1, 0.7, 12, 9)
				game.tell(&"arc", b.x, b.y, { face = b.face, reach = 2.2, body = b })
			else:
				game.fire_shot(b, &"orb", b.pos + Vector2(0, -0.2), b.pos.direction_to(target.pos) * 13.0, 10, 150)
				game.tell(&"use", b.x, b.y, { skill = &"orb", body = b })
		return
	b.face = 1 if dx >= 0.0 else -1
	b.plan = maxi(0, b.plan - 1)
	if b.style == &"slash":
		if absf(dx) > 1.9:
			if game.frame % 3 and _can_step(game, b, b.face):
				k.dir = b.face
		elif absf(target.y - b.y) < 1.6 and b.plan == 0:
			b.warn = 30
	elif absf(dx) < 6.0 and _can_step(game, b, -b.face):
		k.dir = -b.face
	elif b.plan == 0:
		b.warn = 34
