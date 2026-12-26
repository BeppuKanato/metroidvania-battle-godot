class_name Foe
extends RefCounted
## 弱い敵の動き。持ち場の部屋の床を行ったり来たりして、触れると痛い。

static func think(game: Match, b: Fighter) -> Mover.Keys:
	var k := Mover.Keys.new()
	if b.stun > 0:
		return k
	if b.on_ground and not _can_step(game, b, b.face):
		b.face = -b.face
	if game.frame % 3 and _can_step(game, b, b.face):
		k.dir = b.face
	for o in game.players:
		if o.hp > 0.0 and absf(o.x - b.x) < 0.7 and absf(o.y - b.y) < 0.8 and o.invincible <= 0 and o.guard <= 0:
			game.wound(o, 6.0, signf(o.x - b.x) * 7.0, b)
			o.invincible = 40
	return k


static func _can_step(game: Match, b: Fighter, dir: int) -> bool:
	var c := game.maze.cell_at(b.x + dir * 0.8, b.y)
	return game.maze.can_stand(c) and game.maze.room[c] == b.home
