class_name Contest
extends RefCounted
## モードBの、ラウンドの終わりの試合。3つのルールが1回ずつ、毎回違う順で来る。
## ルールごとに強いビルドが違うので、「いつも攻撃を上げれば勝ち」にならない。
##   乱闘       … 広間で、最後まで残る
##   旗取り競走 … 迷宮に1本ずつ立つ旗へ、誰よりも早く着く。取ると次の旗が別の場所に立つ
##   王冠       … 広間で、王冠を持っていた時間が一番長い人が勝ち

const RULES := {
	&"brawl": { name = "乱闘", text = "最後まで残れば勝ち", tip = "攻撃と体力が生きる", seconds = 60, color = Color("ff7a5c") },
	&"flags": { name = "旗取り競走", text = "迷宮に立つ旗へ早く着くほど勝ち", tip = "足の速さと跳躍が生きる", seconds = 60, color = Color("7fd0ff") },
	&"crown": { name = "王冠の取り合い", text = "王冠を長く持っていれば勝ち", tip = "守りと吹き飛ばしが生きる", seconds = 45, color = Color("ffd84a") },
}
const REVIVE := 150        ## 旗取りと王冠で、倒れてから戻るまで
const CROWN_HOLD := 28.0   ## これだけダメージを受けると、王冠を落とす
const CROWN_BURDEN := 0.88 ## 王冠を持つ人の足の速さ
const FLAG_FAR := 70.0     ## 次の旗まで歩く、目安の距離。7〜8秒くらい


static func enter(game: Hunt) -> void:
	game.flag = {}
	game.crown = {}
	for b in game.players:
		b.tally = 0
		b.burden = 1.0
	match game.rule:
		&"crown": game.crown = { x = game.hall.width / 2.0, y = 8.5, vx = 0.0, vy = 0.0, by = null, hurt = 0.0, lock = 0, last = null }
		&"flags":
			game.maze = game.world
			var room := game.world.starts[game.random.randi() % game.world.starts.size()]
			var cell := game.spot(room) # 公平に、全員が同じ所から走り出す
			for b in game.players:
				b.maze = game.world
				b.reset(game._feet_at(cell))
				b.safe_cell = cell
			place_flag(game, cell)
			game.tell(&"race", 0, 0)


## 次の旗。from（前の旗か、出発点）から歩いて同じくらいかかり、みんなからの遠さの差が小さい部屋に立てる
static func place_flag(game: Hunt, from: int) -> void:
	var walk := game.scout.distances(PackedInt32Array([from]))
	var best := -1
	var score := INF
	for room in game.open_rooms:
		if game.world.spots[room].is_empty() or not walk.has(game.world.spots[room][0]):
			continue
		var near := INF
		var far := 0.0
		for b in game.players:
			var d := game.world.room_middle(room).distance_to(b.pos)
			near = minf(near, d)
			far = maxf(far, d)
		var s := (far - near) * 0.4 + absf(walk[game.world.spots[room][0]] - FLAG_FAR) + game.random.randf_range(0.0, 30.0) + (60.0 if near < 12.0 else 0.0)
		if s < score:
			score = s
			best = room
	var cell := game.spot(best)
	var at := game.world.center(cell)
	game.flag = { x = at.x, y = at.y, cell = cell, room = best, age = 0 }
	for b in game.players:
		if b.mind: # CPUに、行き先を考え直させる
			b.mind.goal = Callable()
			b.mind.path.clear()


static func tick(game: Hunt) -> void:
	match game.rule:
		&"flags": _tick_flags(game)
		&"crown": _tick_crown(game)
	if game.left <= 0:
		game._finish_brawl()


static func _tick_flags(game: Hunt) -> void:
	var f := game.flag
	f.age += 1
	for b in game.players:
		if b.hp <= 0.0:
			continue
		var cell := game.world.cell_at(b.x, b.y)
		if b.on_ground and game.world.can_stand(cell):
			b.safe_cell = cell
		if f.age > 20 and b.flight.is_empty() and b.is_near(Vector2(f.x, f.y), 1.2):
			b.tally += 1
			game.tell(&"flag", f.x, f.y, { body = b })
			place_flag(game, f.cell)
			return


static func _tick_crown(game: Hunt) -> void:
	var c := game.crown
	if c.by:
		c.by.tally += 1
		c.x = c.by.x
		c.y = c.by.y - 1.1
		return
	c.lock = maxi(0, c.lock - 1)
	c.vy = minf(0.5, c.vy + 0.025)
	if not game.maze.is_solid(floori(c.x + c.vx), floori(c.y)):
		c.x += c.vx
	c.y += c.vy
	if game.maze.is_solid(floori(c.x), floori(c.y + 0.5)):
		c.y = floorf(c.y + 0.5) - 0.5
		c.vy = 0.0
		c.vx = 0.0
	for b in game.players:
		if b.hp > 0.0 and b.flight.is_empty() and b.is_near(Vector2(c.x, c.y), 1.2) and c.lock <= (0 if b == c.last else 60):
			c.by = b
			c.hurt = 0.0
			b.burden = CROWN_BURDEN
			game.tell(&"crown", c.x, c.y, { body = b })
			return


## 王冠の持ち主が殴られた
static func hurt(game: Hunt, b: Fighter, damage: float) -> void:
	if game.rule != &"crown" or game.crown.is_empty() or game.crown.by != b:
		return
	game.crown.hurt += damage
	if game.crown.hurt >= CROWN_HOLD:
		drop(game, b)


## 王冠が飛ぶ。落とした本人は、すぐには拾い直せない
static func drop(game: Hunt, b: Fighter) -> void:
	var c := game.crown
	if c.is_empty() or c.by != b:
		return
	c.by = null
	c.last = b
	c.lock = 90
	c.x = b.x
	c.y = b.y - 0.6
	c.vx = game.random.randf_range(0.12, 0.26) * (1.0 if b.x < game.maze.width / 2.0 else -1.0)
	c.vy = -0.42
	b.burden = 1.0
	game.tell(&"crown_off", b.x, b.y, { body = b })


## 倒れても、少し待てば戻れる（旗取りと王冠）
static func down(game: Hunt, b: Fighter, by: Fighter) -> void:
	drop(game, b)
	b.dead = REVIVE
	b.act = &""
	b.flight = {}
	b.dark = 0
	b.armor = 0
	b.mind = Cpu.Mind.new()
	game.tell(&"down", b.x, b.y, { body = b, from = by })


static func revive(game: Hunt, b: Fighter) -> void:
	if game.rule == &"flags":
		b.reset(game._feet_at(b.safe_cell))
	else:
		b.reset(Vector2(7.5 if game.crown.x > game.hall.width / 2.0 else 42.5, 22.55))
	b.invincible = 60


## 順位。同じなら、宝が少ない人が上（逆転の芽を残す）
static func order(game: Hunt) -> Array[Fighter]:
	var out := game.players.duplicate()
	out.sort_custom(func(a: Fighter, b: Fighter) -> bool:
		if a.tally != b.tally:
			return a.tally > b.tally
		return a.treasures < b.treasures or a.treasures == b.treasures and a.id < b.id)
	return out


# ---- CPU ----

## 王冠のルールでの動き。持っていれば逃げ、誰かが持っていれば追う
static func steer(game: Hunt, b: Fighter, k: Mover.Keys) -> void:
	var c := game.crown
	if c.by == b:
		var foe := game.nearest(b)
		if foe == null:
			return
		if b.distance_to(foe) < 2.6:
			Cpu.fight(game, b, foe, k)
			return
		var away := 1 if b.x >= foe.x else -1
		if b.x < 4.0 or b.x > game.hall.width - 4.0: # 壁際では、相手を跳び越える
			away = 1 if b.x < 4.0 else -1
			k.jump = true
			k.pressed = b.on_ground or b.vy > 0.0 and not b.jumped_twice
		k.dir = away
		return
	if c.by:
		Cpu.fight(game, b, c.by, k)
		return
	var gap: float = c.x - b.x
	k.dir = 0 if absf(gap) < 0.3 else int(signf(gap))
	if c.y < b.y - 1.6 and absf(gap) < 4.0 and b.on_ground: # 台や足場の上にある
		k.pressed = true
	k.jump = k.pressed or b.vy < 0.0
