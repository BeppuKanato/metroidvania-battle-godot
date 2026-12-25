class_name Battle
extends RefCounted
## 戦いのルール。技の動き、当たり、飛び道具、道を開く仕掛け。
## 画面のことは知らない。見せたいことは events に書き、view 側が読んで絵と音にする。

enum Hold { NONE, LOCK, FLOAT }  ## 技を出している間の動き: ふつうに動ける、操作できない、宙に浮く
enum Hit { MISS, DONE, BOUNCED }  ## 当たりの結果: 当たらない、当たった、弾き返された

const HITSTOP_LIGHT := 3  ## 手応えの仮調整。単位は60Hzのコマ
const HITSTOP_HEAVY := 7

class Shot:
	var kind: StringName  ## arrow, fire, ice, orb（番人の弾）
	var x: float
	var y: float
	var vx: float
	var vy: float
	var by: Fighter
	var damage: float
	var life: int
	var chase: Fighter    ## 弾き返されて、この相手を追っている

class Bomb:
	var x: float
	var y: float
	var vx: float
	var vy: float
	var by: Fighter
	var time := 60

var maze: Maze
var me: Fighter                    ## 画面に映す人
var bodies: Array[Fighter] = []
var shots: Array[Shot] = []
var bombs: Array[Bomb] = []
var gates: Array[Dictionary] = []  ## 技で開く道。{ kind, cells, x, y, open, passage }
var events: Array[Dictionary] = [] ## このコマに起きたこと
var frame := 0
var stop := 0                      ## 当たった瞬間に止める残りコマ

var idle := Mover.Keys.new()


## 道が開いたとき、体力がなくなったとき。試合側（match.gd）で中身を決める
func _on_open(_gate: Dictionary, _by: Fighter) -> void:
	pass


func _on_down(_b: Fighter, _from: Fighter) -> void:
	pass


func tell(what: StringName, x: float, y: float, more := {}) -> void:
	more.what = what
	more.x = x
	more.y = y
	events.append(more)


## 止める・揺らすのは、自分の近くで起きたときだけ
func feel(x: float, y: float, freeze: int, shake: float) -> void:
	if Vector2(me.x - x, me.y - y).length() > 14.0:
		return
	stop = maxi(stop, freeze)
	tell(&"shake", x, y, { power = shake })


# ---- 相手を探す ----

func are_enemies(a: Fighter, b: Fighter) -> bool:
	return a != b and b.hp > 0.0 and (a.is_player() or b.is_player())


func nearest(b: Fighter) -> Fighter:
	var best: Fighter = null
	var least := INF
	for o in bodies:
		if are_enemies(b, o) and b.distance_to(o) < least:
			least = b.distance_to(o)
			best = o
	return best


## 向いている側で、一番近い狙えるもの。gate_kind を渡すと、その種類の仕掛けも狙う
## 戻り値は { body か gate, to: 狙う場所 }。なければ空
func aim(b: Fighter, reach: float, gate_kind := &"") -> Dictionary:
	var best := {}
	var least := reach
	for o in bodies:
		var d := b.distance_to(o)
		if are_enemies(b, o) and d < least and _in_front(b, o.pos) and maze.sees(b.pos, o.pos):
			least = d
			best = { body = o, to = o.pos }
	if gate_kind != &"" and b.is_player():
		for g in gates:
			var to := Vector2(g.x, g.y)
			var d := b.pos.distance_to(to)
			if g.open or g.kind != gate_kind or d >= least or d < 0.01:
				continue
			if not _in_front(b, to) and absf(to.x - b.x) >= 2.5:
				continue
			# 的や封印は壁の中にあるので、少し手前まで見えればよい
			var short := minf(d, 1.0 if gate_kind == Maze.TARGET else 2.0)
			if maze.sees(b.pos, to.move_toward(b.pos, short)):
				least = d
				best = { gate = g, to = to }
	return best


static func _in_front(b: Fighter, at: Vector2) -> bool:
	var dx := at.x - b.x
	return dx * b.face > 0.2 and absf(at.y - b.y) < absf(dx) * 2.4 + 1.0


# ---- 当てる ----

func hit(from: Fighter, to: Fighter, damage: float, push: float, shot: Shot = null) -> Hit:
	if to.invincible > 0 or to.hp <= 0.0:
		return Hit.MISS
	if to.guard > 0:
		_bounce(from, to, shot)
		return Hit.BOUNCED
	wound(to, damage, push, from)
	return Hit.DONE


## カウンター。押したのが当たる直前であるほど強く弾く
func _bounce(from: Fighter, to: Fighter, shot: Shot) -> void:
	var late := 17 - to.guard
	var rank := 0 if late <= 6 else 1 if late <= 11 else 2
	to.guard = 0
	to.act = &""
	to.invincible = 18
	to.cooldown[&"counter"] = 6
	tell(&"bounce", to.x, to.y, { rank = rank })
	feel(to.x, to.y, [11, 7, 4][rank], [10, 5, 2][rank])
	if shot:
		shot.chase = shot.by
		shot.by = to
		shot.damage *= [3.0, 2.0, 1.5][rank] * to.power(&"counter")
		shot.life = 200
	else:
		wound(from, [30, 20, 12][rank] * to.power(&"counter"), signf(from.x - to.x) * 16.0, to)
		from.stun = [70, 45, 25][rank]
		from.act = &""
		from.warn = 0


func wound(b: Fighter, damage: float, push: float, from: Fighter) -> void:
	var alive := b.hp > 0.0
	b.calm = 0
	if from:
		damage *= 1.0 + 0.1 * from.levels.attack # 店で上げた攻撃
	var heavy := damage >= 20.0
	b.hp = maxf(0.0, b.hp - damage)
	b.hurt = 10
	b.push = push
	b.stun = maxi(b.stun, 24 if heavy else 10)
	if heavy:
		b.vy = -11.0
		b.on_ground = false
	tell(&"hurt", b.x, b.y, { damage = roundi(damage), body = b, heavy = heavy, dir = signf(push) })
	var mine := b == me or from == me
	feel(b.x, b.y, 0 if not mine else HITSTOP_HEAVY if heavy else HITSTOP_LIGHT, 8.0 if heavy else 2.5)
	if alive and b.hp <= 0.0:
		_on_down(b, from)


## 前の四角い範囲に当てる。当てた範囲を返す
func strike(b: Fighter, reach: float, up: float, down: float, damage: float, push: float) -> Rect2:
	var left := b.x - 0.3 if b.face > 0 else b.x - reach
	var area := Rect2(left, b.y - up, reach + 0.3, up + down)
	var by := b.act
	for o in bodies.duplicate():
		if are_enemies(b, o) and area.intersects(Rect2(o.x - 0.35, o.y - 0.45, 0.7, 0.9)):
			hit(b, o, damage * b.power(by), b.face * push)
	return area


# ---- 道を開く ----

## 近接: 範囲がひびの壁に触れたら壊す
func smash(area: Rect2, by: Fighter) -> void:
	for g in gates:
		if g.kind == Maze.CRACK and not g.open:
			for c: int in g.cells:
				if area.intersects(Rect2(c % maze.width, c / maze.width, 1, 1)):
					feel(g.x, g.y, 7, 16.0)
					open_gate(g, by)
					break


func open_gate(g: Dictionary, by: Fighter) -> void:
	if g.open:
		return
	g.open = true
	maze.set_shut(g.cells, false)
	tell(&"open", g.x, g.y, { gate = g })
	_on_open(g, by)


# ---- 技 ----

## 技を出す。want は技の名前か、枠の番号（"h0"〜"h4"）
func use(b: Fighter, want: StringName) -> bool:
	var skill := want
	var slot := Skills.SLOTS.find(want)
	if slot >= 0:
		skill = b.hands[slot]
		if slot == 0 and (skill == &"" or not b.ready_to(skill)): # 近接が空か待ち時間なら、弱い基本攻撃
			skill = &"slash"
	if skill == &"" or Skills.kind(skill) != Skills.FREE and not b.has(skill):
		return false
	if b.stun > 0 or b.act != &"" or not b.ready_to(skill) or b.hp <= 0.0:
		return false
	b.act = skill
	b.act_time = 0
	b.cooldown[skill] = roundi(b.wait_of(skill))
	match skill:
		&"counter": b.guard = 17
		&"dash": b.invincible = 15
		&"hook":
			_throw_hook(b)
			if b.hook_hold == &"":
				b.cooldown[&"hook"] = 20
	tell(&"use", b.x, b.y, { skill = skill, body = b })
	return true


## 正面の近い敵がいれば引き寄せる。いなければ、横を押していれば斜め上、押していなければ真上に掛ける
func _throw_hook(b: Fighter) -> void:
	b.hook_hold = &""
	b.hook_body = null
	b.hook_end = b.pos
	var enemy := aim(b, 9.0)
	if not enemy.is_empty() and absf(enemy.to.y - b.y) <= 3.0:
		b.hook_hold = &"body"
		b.hook_body = enemy.body
		return
	var toward := Vector2(b.face * 0.7, -0.7) if b.lean != 0 else Vector2.UP
	for i in 64:
		var next := b.hook_end + toward * 0.25
		var x := floori(next.x)
		var y := floori(next.y)
		if maze.is_solid(x, y) or maze.tile_at(x, y) == Maze.Tile.PLANK:
			if i > 5:
				b.hook_hold = &"wall"
			return
		b.hook_end = next


## 出している技を1コマ進める
func _perform(b: Fighter) -> Hold:
	var t := b.act_time
	b.act_time += 1
	match b.act:
		&"slash":
			if t == 3:
				strike(b, 1.7, 0.9, 0.6, 4, 4)
				tell(&"arc", b.x, b.y, { face = b.face, reach = 1.6, body = b })
			_end_after(b, t, 11)
			return Hold.NONE
		&"hammer":
			if t == 26:
				var area := strike(b, 3.0, 1.8, 0.7, 30, 17)
				tell(&"slam", b.x + b.face * 1.8, b.y + 0.4)
				feel(b.x, b.y, 0, 7.0)
				smash(area.grow_individual(0.3, 0, 0.3, 0), b)
			_end_after(b, t, 44)
			return Hold.LOCK if b.on_ground else Hold.NONE
		&"combo": return _combo(b, t)
		&"bow":
			if t == 6:
				_shoot(b, &"arrow", aim(b, 24.0, Maze.TARGET), 30.0, 9.0 * b.power(&"bow"), 60)
			_end_after(b, t, 13)
			return Hold.NONE
		&"fire", &"ice":
			if t == 9:
				var ice := b.act == &"ice"
				_shoot(b, b.act, aim(b, 20.0, Maze.SEAL), 14.0 if ice else 19.0, (8.0 if ice else 12.0) * b.power(b.act), 90)
			_end_after(b, t, 18)
			return Hold.NONE
		&"counter":
			if t == 1: # 封印の近くで構えると、封印も解ける
				for g in gates:
					if g.kind == Maze.SEAL and not g.open and Array(g.cells).any(func(c: int) -> bool: return maze.center(c).distance_to(b.pos) < 3.0):
						open_gate(g, b)
			if t >= 17:
				b.guard = 0
			_end_after(b, t, 34)
			return Hold.LOCK if b.on_ground else Hold.NONE
		&"bomb":
			if t == 5:
				_throw_bomb(b)
			_end_after(b, t, 12)
			return Hold.NONE
		&"dash":
			slide(b, b.face * 0.62)
			b.vy = 0.0
			if t >= 13:
				b.act = &""
				b.vx = b.face * Mover.RUN
			return Hold.FLOAT
		&"hook": return _pull_hook(b, t)
	b.act = &""
	return Hold.NONE


static func _end_after(b: Fighter, t: int, last: int) -> void:
	if t > last:
		b.act = &""


func _combo(b: Fighter, t: int) -> Hold:
	if t % 8 == 3 and t < 32:
		var last := t > 26
		var area := strike(b, 3.0 if last else 2.2, 1.0, 0.7, 14 if last else 7, 13 if last else 1)
		tell(&"arc", b.x, b.y, { face = b.face, reach = 2.3 if last else 1.9, flip = t % 16 > 8, body = b })
		smash(area.grow_individual(0.3, 0, 0.3, 0), b)
	var o := nearest(b)
	var gap := (o.x - b.x) * b.face if o else 9.0
	var beside := o != null and gap > -0.3 and gap < 1.1 and absf(o.y - b.y) < 1.5
	if t < 30 and not beside: # 相手を追い越さない
		slide(b, b.face * 0.1)
	b.vy = minf(b.vy, 2.0)
	_end_after(b, t, 38)
	return Hold.LOCK


func _shoot(b: Fighter, kind: StringName, at: Dictionary, speed: float, damage: float, life: int) -> void:
	var toward := Vector2(b.face, 0) if at.is_empty() else b.pos.direction_to(at.to)
	fire_shot(b, kind, b.pos + Vector2(0, -0.1), toward * speed, damage, life)


func fire_shot(by: Fighter, kind: StringName, from: Vector2, speed: Vector2, damage: float, life: int) -> void:
	var s := Shot.new()
	s.kind = kind
	s.x = from.x
	s.y = from.y
	s.vx = speed.x
	s.vy = speed.y
	s.by = by
	s.damage = damage
	s.life = life
	shots.append(s)


func _throw_bomb(b: Fighter) -> void:
	var q := Bomb.new()
	q.x = b.x + b.face * 0.4
	q.y = b.y - 0.3
	q.vx = b.face * 9.0 + b.vx * 0.3
	q.vy = -8.0
	q.by = b
	var at := aim(b, 17.0, Maze.TARGET)
	if at.has("gate"): # 的が狙えるなら、0.7秒で届くように投げ上げる
		const FLY := 0.7
		q.vx = (at.to.x - q.x) / FLY
		q.vy = (at.to.y - q.y - 22.5 * FLY * FLY) / FLY
	bombs.append(q)


func _pull_hook(b: Fighter, t: int) -> Hold:
	if t < 7:
		return Hold.FLOAT
	if b.hook_hold == &"":
		b.act = &""
		return Hold.NONE
	if b.hook_hold == &"body":
		var o := b.hook_body
		if o.hp <= 0.0 or o.invincible > 0 or o.guard > 0:
			if o.guard > 0:
				hit(b, o, 0, 0)
			b.act = &""
			return Hold.NONE
		o.stun = maxi(o.stun, 20)
		o.push = 0.0
		slide(o, signf(b.x - o.x) * 0.6)
		if absf(o.x - b.x) < 1.5 or t > 34:
			b.act = &""
		return Hold.LOCK
	var to := b.hook_end - b.pos
	var d := to.length()
	if d < 0.7 or t > 45:
		return _leave_hook(b, -17.0) # 着いたら少し跳ね上がる。足場なら下から抜けて乗れる
	var move := to / d * minf(0.62, d)
	var blocked := absf(to.x) > 0.1 and not slide(b, move.x)
	for side: float in [-0.3, 0.3]:
		blocked = blocked or maze.is_solid(floori(b.x + side), floori(b.y + move.y - 0.45))
	if blocked:
		return _leave_hook(b, -8.0)
	b.y += move.y
	b.on_ground = false
	return Hold.FLOAT


func _leave_hook(b: Fighter, rise: float) -> Hold:
	b.act = &""
	b.vy = rise
	b.vx = b.face * Mover.RUN if b.lean != 0 else 0.0
	b.jumped_twice = false
	return Hold.NONE


## 壁で止まる横移動。動ききれたら true
func slide(b: Fighter, dx: float) -> bool:
	var f := signf(dx)
	var left := absf(dx)
	while left > 0.0:
		var s := minf(0.2, left)
		var column := floori(b.x + f * (s + 0.35))
		for o: float in [-0.4, 0.0, 0.4]:
			if maze.is_solid(column, floori(b.y + o)):
				return false
		b.x += f * s
		left -= 0.2
	return true


# ---- 1コマ進める ----

func move_body(b: Fighter, k: Mover.Keys) -> void:
	b.thaw = maxi(0, b.thaw - 1)
	b.frost = maxi(0, b.frost - 1)
	if b.burn > 0:
		b.burn -= 1
		if b.burn % 60 == 0 and b.hp > 0.0:
			b.hp = maxf(0.0, b.hp - 3.0)
			tell(&"burn", b.x, b.y, { damage = 3 })
			if b.hp <= 0.0:
				_on_down(b, b.burn_by)
	for skill: StringName in b.cooldown:
		if b.cooldown[skill] > 0:
			b.cooldown[skill] -= 1
	b.invincible = maxi(0, b.invincible - 1)
	b.hurt = maxi(0, b.hurt - 1)
	if absf(b.push) > 0.3:
		slide(b, b.push * Mover.STEP)
		b.push *= 0.88
	else:
		b.push = 0.0
	var stunned := b.stun > 0
	if stunned:
		b.stun -= 1
		b.guard = 0
		if b.act != &"dash":
			b.act = &""
	if k.dir != 0 and b.act == &"" and not stunned:
		b.face = k.dir
	var hold := _perform(b) if b.act != &"" else Hold.NONE
	if hold == Hold.FLOAT:
		return
	b.step(idle if stunned or hold == Hold.LOCK or b.hp <= 0.0 else k)


func move_shots() -> void:
	for s in shots:
		if s.chase: # 弾き返した弾は、相手が動いても追いかける
			var toward := Vector2(s.x, s.y).direction_to(s.chase.pos) * 26.0
			s.vx = toward.x
			s.vy = toward.y
		for i in 2:
			if s.life > 0:
				s.x += s.vx * Mover.STEP / 2.0
				s.y += s.vy * Mover.STEP / 2.0
				_check_shot(s)
		s.life -= 1
	shots.assign(shots.filter(func(s: Shot) -> bool: return s.life > 0))
	for q in bombs:
		_move_bomb(q)
	bombs.assign(bombs.filter(func(q: Bomb) -> bool: return q.time > 0))


func _check_shot(s: Shot) -> void:
	var at := Vector2(s.x, s.y)
	if s.kind == &"arrow" and s.by.is_player():
		for g in gates:
			if g.kind == Maze.TARGET and not g.open and at.distance_to(Vector2(g.x, g.y)) < 1.0:
				open_gate(g, s.by)
				s.life = 0
				return
	for o in bodies:
		if not are_enemies(s.by, o) or absf(o.x - s.x) >= 0.6 or absf(o.y - s.y) >= 0.75:
			continue
		var result := hit(s.by, o, s.damage, signf(s.vx) * 5.0, s)
		if result == Hit.DONE:
			s.life = 0
			if s.kind == &"fire":
				o.burn = 180
				o.burn_by = s.by
			elif s.kind == &"ice" and o.thaw <= 0:
				o.stun = 50
				o.frost = 50
				o.thaw = 200
				o.act = &""
				o.warn = 0
				tell(&"freeze", o.x, o.y)
		if result != Hit.MISS:
			break
	var cell := maze.cell_at(s.x, s.y)
	if s.life > 0 and not s.chase and maze.is_solid(floori(s.x), floori(s.y)):
		if (s.kind == &"fire" or s.kind == &"ice") and s.by.is_player():
			for g in gates:
				if g.kind == Maze.SEAL and not g.open and g.cells.has(cell):
					open_gate(g, s.by)
		s.life = 0
		tell(&"spark", s.x, s.y, { kind = s.kind })


func _move_bomb(q: Bomb) -> void:
	q.time -= 1
	q.vy += 45.0 * Mover.STEP
	var nx := q.x + q.vx * Mover.STEP
	var ny := q.y + q.vy * Mover.STEP
	if maze.is_solid(floori(nx), floori(q.y)):
		q.vx *= -0.3
	else:
		q.x = nx
	if maze.is_solid(floori(q.x), floori(ny + 0.3)):
		q.vy *= -0.3
		q.vx *= 0.8
	else:
		q.y = ny
	var at := Vector2(q.x, q.y)
	var touches := bodies.any(func(o: Fighter) -> bool: return are_enemies(q.by, o) and o.pos.distance_to(at) < 1.15)
	touches = touches or gates.any(func(g: Dictionary) -> bool: return g.kind == Maze.TARGET and not g.open and at.distance_to(Vector2(g.x, g.y)) < 1.3)
	if q.time <= 0 or touches:
		q.time = 0
		_explode(q)


func _explode(q: Bomb) -> void:
	var at := Vector2(q.x, q.y)
	tell(&"boom", q.x, q.y)
	feel(q.x, q.y, 4, 13.0)
	for g in gates:
		if g.kind == Maze.TARGET and not g.open and at.distance_to(Vector2(g.x, g.y)) < 3.0:
			open_gate(g, q.by)
	for b in bodies.duplicate():
		if b.hp <= 0.0 or b.pos.distance_to(at) > 3.0:
			continue
		if b == q.by: # 自分は傷つかず、爆風で浮く
			b.vy = -21.0
			b.on_ground = false
			b.push = signf(b.x - q.x) * 7.0
		elif are_enemies(q.by, b):
			hit(q.by, b, 24.0 * q.by.power(&"bomb"), (14.0 if b.x >= q.x else -14.0))
