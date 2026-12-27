class_name Battle
extends RefCounted
## 戦いのルール。技の動き、当たり、飛び道具、道を開く仕掛け。
## 画面のことは知らない。見せたいことは events に書き、view 側が読んで絵と音にする。

enum Hold { NONE, LOCK, FLOAT }  ## 技を出している間の動き: ふつうに動ける、操作できない、宙に浮く
enum Hit { MISS, DONE, BOUNCED }  ## 当たりの結果: 当たらない、当たった、弾き返された

const HITSTOP_LIGHT := 3  ## 手応えの仮調整。単位は60Hzのコマ
const HITSTOP_HEAVY := 7

class Shot:
	var kind: StringName  ## arrow, fire, ice, orb（中ボスの弾）, wave（地面を走る衝撃波）…
	var x: float
	var y: float
	var vx: float
	var vy: float
	var by: Fighter
	var damage: float
	var life: int
	var chase: Fighter    ## 弾き返されて、この相手を追っている
	var returning := false           ## ブーメランが戻っている
	var struck: Array[Fighter] = []  ## ブーメランが、この行き（帰り）でもう当たった相手

## 放り投げて、山なりに飛ぶもの
class Lob:
	var kind: StringName  ## bomb, trap, poison
	var x: float
	var y: float
	var vx: float
	var vy: float
	var by: Fighter
	var time := 60

## その場に残るもの
class Zone:
	var kind: StringName  ## gravity, trap, poison
	var x: float
	var y: float
	var by: Fighter
	var age := 0
	var life := 0

const TRAP_LIMIT := 3     ## 1人が同時に置ける罠の数
const TRAP_READY := 30    ## 置いてから効くまでのコマ
const PULL_REACH := 5.0
const POISON_REACH := 2.1

var maze: Maze
var me: Fighter                    ## 画面に映す人
var bodies: Array[Fighter] = []
var shots: Array[Shot] = []
var lobs: Array[Lob] = []
var zones: Array[Zone] = []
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
		if are_enemies(b, o) and d < least and _in_front(b, o.core()) and maze.sees(b.pos, o.core()):
			least = d
			best = { body = o, to = o.core() }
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
		damage *= from.attack_rate()
	if b.shield > 0.0: # 盾が受け止める。受けきれた分は、ひるまない
		var kept := minf(b.shield, damage)
		b.shield -= kept
		damage -= kept
		tell(&"block", b.x, b.y, { body = b, broken = b.shield <= 0.0 })
		if damage <= 0.0:
			return
	if b.is_big() and b.boss.tired: # 隙のある間は、よく効く
		damage *= 1.3
	var heavy := damage >= 20.0
	b.hp = maxf(0.0, b.hp - damage)
	b.hurt = 10
	if not b.is_big() and (heavy or not _is_steady(b)): # 中ボスはひるまない
		b.push = push
		b.stun = maxi(b.stun, 24 if heavy else 10)
	if heavy and not b.is_big():
		b.vy = -11.0
		b.on_ground = false
	if from and from.is_big(): # 中ボスの攻撃で、続けて何度も当たって動けなくならないように
		b.invincible = maxi(b.invincible, 32)
	tell(&"hurt", b.x, b.y, { damage = roundi(damage), body = b, heavy = heavy, dir = signf(push) })
	var mine := b == me or from == me
	feel(b.x, b.y, 0 if not mine else HITSTOP_HEAVY if heavy else HITSTOP_LIGHT, 8.0 if heavy else 2.5)
	if alive and b.hp <= 0.0:
		_on_down(b, from)


## 大槌を振りかぶっている間と巨大化の間は、軽い攻撃ではひるまない
static func _is_steady(b: Fighter) -> bool:
	return b.act == &"hammer" and b.act_time <= 27 or b.giant > 0


## 前の四角い範囲に当てる。当てた範囲を返す
func strike(b: Fighter, reach: float, up: float, down: float, damage: float, push: float) -> Rect2:
	var left := b.x - 0.3 if b.face > 0 else b.x - reach
	var area := Rect2(left, b.y - up, reach + 0.3, up + down)
	strike_area(b, area, damage, push)
	return area


## 四角い範囲の敵に当てる。当たった人数を返す
func strike_area(b: Fighter, area: Rect2, damage: float, push: float, skip: Array[Fighter] = []) -> int:
	var count := 0
	var power := b.power(b.act)
	for o in bodies.duplicate():
		if o in skip or not are_enemies(b, o) or not area.intersects(o.box()):
			continue
		if hit(b, o, damage * power, b.face * push) == Hit.DONE:
			count += 1
			skip.append(o)
	return count


## 前の壁を壊す範囲。間合いの短い近接でも、壁の前に立てば壊せる
func smash_front(b: Fighter, reach := 3.0) -> void:
	var left := b.x - 0.3 if b.face > 0 else b.x - reach
	smash(Rect2(left, b.y - 1.8, reach + 0.3, 2.5), b)


## のけぞらせずに、じわじわ削る（毒）
func seep(b: Fighter, damage: float, from: Fighter) -> void:
	if b.hp <= 0.0:
		return
	damage *= from.attack_rate()
	b.hp = maxf(0.0, b.hp - damage)
	b.calm = 0
	tell(&"poison", b.x, b.y, { damage = maxi(1, roundi(damage)) })
	if b.hp <= 0.0:
		_on_down(b, from)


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
	return begin(b, skill)


## 技を出し始める。ひるんでいる間や、待ち時間の間は出せない
func begin(b: Fighter, skill: StringName) -> bool:
	if b.stun > 0 or b.act != &"" or not b.ready_to(skill) or b.hp <= 0.0:
		return false
	b.act = skill
	b.act_time = 0
	b.cooldown[skill] = roundi(b.wait_of(skill))
	match skill:
		&"counter": b.guard = 17
		&"dash": b.invincible = 15
		&"spear": b.diving = b.low and not b.on_ground and not b.on_vine and not b.crawling
		&"iai": b.struck.clear()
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


## 技を、その人の速さに合わせて進める（モードAでは、いつも1コマに1コマ分）
func _advance(b: Fighter) -> Hold:
	if b.act == &"":
		b.act_rest = 0.0
		return Hold.NONE
	b.act_rest += b.pace()
	while b.act_rest >= 1.0 and b.act != &"":
		b.act_rest -= 1.0
		b.act_hold = _perform(b)
	return b.act_hold as Hold


## 氷が当たったとき。少しの間、凍って動けない
func _chill(o: Fighter) -> void:
	if not o.is_big(): # 中ボスは凍っても動ける（雷はよく効く）
		o.stun = 50
		o.warn = 0
	o.frost = 50
	o.thaw = 200
	o.act = &""
	tell(&"freeze", o.x, o.y)


## 出している技を1コマ分だけ進める
func _perform(b: Fighter) -> Hold:
	var t := b.act_time
	b.act_time += 1
	match b.act:
		&"slash" when b.gear != null: return _sword(b, t)
		&"slash":
			if t == 3:
				strike(b, 1.7, 0.9, 0.6, 4, 4)
				tell(&"arc", b.x, b.y, { face = b.face, reach = 1.6, body = b })
			_end_after(b, t, 11)
			return Hold.NONE
		&"hammer":
			if t == 26:
				var area := strike(b, 3.0 * b.reach_of(&"hammer"), 1.8, 0.7, 30, 17)
				tell(&"slam", b.x + b.face * 1.8 * b.reach_of(&"hammer"), b.y + 0.4)
				feel(b.x, b.y, 0, 7.0)
				smash(area.grow_individual(0.3, 0, 0.3, 0), b)
			_end_after(b, t, 44)
			return Hold.LOCK if b.on_ground else Hold.NONE
		&"combo": return _combo(b, t)
		&"spear": return _spear(b, t)
		&"claw": return _claw(b, t)
		&"iai": return _iai(b, t)
		&"bow":
			if t == 6:
				var far := b.reach_of(&"bow")
				_shoot(b, &"arrow", aim(b, 24.0 * far, Maze.TARGET), 30.0 * far, 9.0 * b.power(&"bow"), 60)
			_end_after(b, t, 13)
			return Hold.NONE
		&"fire", &"ice":
			if t == 9:
				var ice := b.act == &"ice"
				_shoot(b, b.act, aim(b, 20.0, Maze.SEAL), 14.0 if ice else 19.0, (8.0 if ice else 12.0) * b.power(b.act), 90)
			_end_after(b, t, 18)
			return Hold.NONE
		&"thunder":
			if t == 10:
				_strike_bolt(b)
			_end_after(b, t, 20)
			return Hold.NONE
		&"gravity":
			if t == 9:
				_shoot(b, &"gravity", aim(b, 12.0, Maze.SEAL), 16.0, 0.0, 36)
			_end_after(b, t, 20)
			return Hold.NONE
		&"boomerang":
			if t == 6:
				_shoot(b, &"boomerang", aim(b, 12.0, Maze.TARGET), 26.0, 8.0 * b.power(&"boomerang"), 150)
			_end_after(b, t, 14)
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
		&"bomb", &"trap", &"poison":
			if t == 5:
				_throw_lob(b, b.act)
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


## モードBの剣。続けて振ると、3振り目が大きく強い
func _sword(b: Fighter, t: int) -> Hold:
	if t == 0:
		b.chain = (b.chain + 1) % 3 if b.chain_left > 0 else 0
	if t == 3:
		var last := b.chain == 2
		var reach := (2.6 if last else 2.0) * b.reach_of(&"slash")
		strike(b, reach, 1.1, 0.7, 11 if last else 6, 13 if last else 3)
		tell(&"arc", b.x, b.y, { face = b.face, reach = reach - 0.2, flip = b.chain == 1, body = b })
	if t > 11:
		b.act = &""
		b.chain_left = 22
	return Hold.NONE


func _combo(b: Fighter, t: int) -> Hold:
	if t % 8 == 3 and t < 32:
		var last := t > 26
		var area := strike(b, 3.0 if last else 2.2, 1.0, 0.7, 11 if last else 5, 13 if last else 1)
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


## 槍。空中で下を押しながら出すと、真下へ突き降りて、当たると跳ね上がる
func _spear(b: Fighter, t: int) -> Hold:
	if not b.diving:
		if t == 7:
			strike(b, 4.0, 0.7, 0.5, 18, 10)
			tell(&"thrust", b.x, b.y, { face = b.face })
			smash_front(b, 4.0)
		_end_after(b, t, 17)
		return Hold.LOCK if b.on_ground else Hold.NONE
	if t < 5:
		b.vy = minf(b.vy, 0.0)
		return Hold.NONE
	if strike_area(b, Rect2(b.x - 0.75, b.y, 1.5, 1.7), 17, 3) > 0:
		b.act = &""
		b.vy = -18.0
		b.on_ground = false
		b.jumped_twice = false
		return Hold.NONE
	if b.on_ground or b.on_vine or b.crawling or t > 70:
		b.act = &""
		if b.on_ground:
			tell(&"slam", b.x, b.y + 0.4)
			smash(Rect2(b.x - 1.0, b.y, 2.0, 1.6), b)
		return Hold.NONE
	b.vy = 20.0
	return Hold.NONE


func _claw(b: Fighter, t: int) -> Hold:
	if t in [4, 10, 16]:
		var area := strike_area(b, Rect2(b.x - 0.3 if b.face > 0 else b.x - 1.8, b.y - 0.95, 2.1, 1.6), 5, 2)
		tell(&"arc", b.x, b.y, { face = b.face, reach = 1.7, flip = t == 10, body = b })
		smash_front(b)
		if area > 0:
			var heal := 2.0 * area * b.power(&"claw")
			b.hp = minf(b.max_hp, b.hp + heal)
			tell(&"heal", b.x, b.y, { amount = roundi(heal), body = b })
	_end_after(b, t, 22)
	return Hold.NONE


## 居合。溜め（15コマ）→ 駆け抜け（8コマ）→ 残心。外すと残心が長い
func _iai(b: Fighter, t: int) -> Hold:
	const START := 15
	const FINISH := 23
	if t < START:
		return Hold.LOCK if b.on_ground else Hold.NONE
	if t < FINISH:
		if t == START:
			b.invincible = maxi(b.invincible, FINISH - START)
			b.cut_from = b.x
		var from := b.x
		slide(b, b.face * 0.85)
		b.vy = 0.0
		var area := Rect2(minf(from, b.x) - 0.8, b.y - 1.0, absf(b.x - from) + 1.6, 1.7)
		strike_area(b, area, 32, 12, b.struck)
		smash_front(b, 1.5)
		if t == FINISH - 1:
			tell(&"cut", b.cut_from, b.y, { to = b.x })
		return Hold.FLOAT
	_end_after(b, t, 36 if not b.struck.is_empty() else 44)
	return Hold.LOCK


## 雷。狙った相手か封印に、すぐ届く
func _strike_bolt(b: Fighter) -> void:
	const REACH := 12.0
	var at := aim(b, REACH, Maze.SEAL)
	var to := b.pos
	if at.is_empty(): # 狙うものがなければ、正面の壁まで
		while absf(to.x - b.x) < REACH and not maze.is_solid(floori(to.x + b.face * 0.5), floori(to.y)):
			to.x += b.face * 0.5
	else:
		to = at.to
	tell(&"bolt", b.x, b.y - 0.1, { to = to, body = b })
	if at.has("gate"):
		open_gate(at.gate, b)
	elif at.has("body"):
		var o: Fighter = at.body
		var damage := 11.0 * b.power(&"thunder")
		if o.frost > 0:
			damage *= 2.5
			o.frost = 0
			tell(&"shatter", o.x, o.y)
		hit(b, o, damage, b.face * 5.0)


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


func _throw_lob(b: Fighter, kind: StringName) -> void:
	var q := Lob.new()
	q.kind = kind
	q.x = b.x + b.face * 0.4
	q.y = b.y - 0.3
	q.vx = b.face * (4.0 if kind == &"trap" else 9.0) + b.vx * 0.3
	q.vy = -4.0 if kind == &"trap" else -8.0
	q.time = 60 if kind == &"bomb" else 240
	q.by = b
	var at := aim(b, 17.0, Maze.TARGET)
	if at.has("gate"): # 的が狙えるなら、0.7秒で届くように投げ上げる
		const FLY := 0.7
		q.vx = (at.to.x - q.x) / FLY
		q.vy = (at.to.y - q.y - 22.5 * FLY * FLY) / FLY
	lobs.append(q)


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
		if o.is_big(): # 重くて引き寄せられないので、自分が飛びつく
			if absf(o.x - b.x) < o.half_w + 0.9 or t > 34 or not slide(b, signf(o.x - b.x) * 0.6):
				b.act = &""
			return Hold.FLOAT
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
	if b.giant > 0:
		b.giant -= 1
		if b.giant == 0:
			b.shrink()
			tell(&"shrink", b.x, b.y, { body = b })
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
	var hold := _advance(b)
	if hold == Hold.FLOAT:
		return
	b.step(idle if stunned or hold == Hold.LOCK or b.hp <= 0.0 else k)


func move_shots() -> void:
	for s in shots:
		if s.chase: # 弾き返した弾は、相手が動いても追いかける
			var toward := Vector2(s.x, s.y).direction_to(s.chase.pos) * 26.0
			s.vx = toward.x
			s.vy = toward.y
		if s.kind == &"boomerang" and not s.chase:
			_steer_boomerang(s)
		for i in 2:
			if s.life > 0:
				s.x += s.vx * Mover.STEP / 2.0
				s.y += s.vy * Mover.STEP / 2.0
				_check_shot(s)
		s.life -= 1
		if s.kind == &"gravity" and s.life <= 0:
			_add_zone(&"gravity", s.x - s.vx * Mover.STEP, s.y - s.vy * Mover.STEP, s.by, 85)
	shots.assign(shots.filter(func(s: Shot) -> bool: return s.life > 0))
	for q in lobs:
		if q.kind == &"bomb":
			_move_bomb(q)
		else:
			_move_jar(q)
	lobs.assign(lobs.filter(func(q: Lob) -> bool: return q.time > 0))
	for z in zones:
		_tick_zone(z)
	zones.assign(zones.filter(func(z: Zone) -> bool: return z.life > 0))


## 飛び始めてしばらくするか壁に当たると、投げた人へ戻る。戻りは壁を抜ける
func _steer_boomerang(s: Shot) -> void:
	if not s.returning and s.life < 128:
		s.returning = true
		s.struck.clear()
	if s.returning:
		var home := s.by.pos - Vector2(s.x, s.y)
		if home.length() < 0.8 or s.by.hp <= 0.0:
			s.life = 0
			return
		s.vx = home.normalized().x * 26.0
		s.vy = home.normalized().y * 26.0


func _check_shot(s: Shot) -> void:
	var at := Vector2(s.x, s.y)
	if s.kind in [&"arrow", &"boomerang"] and s.by.is_player():
		for g in gates:
			if g.kind == Maze.TARGET and not g.open and at.distance_to(Vector2(g.x, g.y)) < 1.0:
				open_gate(g, s.by)
				if s.kind == &"arrow":
					s.life = 0
				return
	for o in bodies:
		if s.kind == &"gravity" or o in s.struck: # 引力の玉は、敵を通り抜けてから止まる
			continue
		if not are_enemies(s.by, o) or not o.box().grow_individual(0.25, 0.3, 0.25, 0.3).has_point(at):
			continue
		var result := hit(s.by, o, s.damage, signf(s.vx) * 5.0, s)
		if result == Hit.DONE and s.kind == &"boomerang" and not s.chase:
			s.struck.append(o)
			continue
		if result == Hit.DONE:
			s.life = 0
			if s.kind == &"fire":
				o.burn = 180
				o.burn_by = s.by
			elif s.kind == &"ice" and o.thaw <= 0:
				_chill(o)
		if result != Hit.MISS:
			break
	var cell := maze.cell_at(s.x, s.y)
	if s.life > 0 and not s.chase and maze.is_solid(floori(s.x), floori(s.y)):
		if s.kind == &"boomerang":
			if not s.returning:
				s.returning = true
				s.struck.clear()
			return
		if s.kind in [&"fire", &"ice", &"gravity"] and s.by.is_player():
			for g in gates:
				if g.kind == Maze.SEAL and not g.open and g.cells.has(cell):
					open_gate(g, s.by)
		s.life = 0
		tell(&"spark", s.x, s.y, { kind = s.kind })


func _is_near_target(at: Vector2, reach: float) -> Dictionary:
	for g in gates:
		if g.kind == Maze.TARGET and not g.open and at.distance_to(Vector2(g.x, g.y)) < reach:
			return g
	return {}


## 罠と毒の瓶。罠は床に落ちて残り、瓶は当たった所で割れる
func _move_jar(q: Lob) -> void:
	q.time -= 1
	q.vy += 45.0 * Mover.STEP
	var target := _is_near_target(Vector2(q.x, q.y), 1.3)
	if not target.is_empty() and q.by.is_player():
		open_gate(target, q.by)
		q.time = 0
		return
	var nx := q.x + q.vx * Mover.STEP
	var ny := q.y + q.vy * Mover.STEP
	var breaks := false
	if maze.is_solid(floori(nx), floori(q.y)):
		q.vx *= -0.3
		breaks = true
	else:
		q.x = nx
	var row := floori(ny + 0.35)
	var on_plank := maze.tile_at(floori(q.x), row) == Maze.Tile.PLANK and q.y + 0.35 <= row + 0.01
	if q.vy > 0.0 and (maze.is_solid(floori(q.x), row) or on_plank):
		q.time = 0
		_add_zone(q.kind, q.x, row - 0.45, q.by, 1500 if q.kind == &"trap" else 250)
		return
	if maze.is_solid(floori(q.x), floori(ny - 0.2)):
		q.vy = maxf(q.vy, 0.0)
	else:
		q.y = ny
	if q.kind == &"poison":
		breaks = breaks or bodies.any(func(o: Fighter) -> bool: return are_enemies(q.by, o) and o.is_near(Vector2(q.x, q.y), 0.9))
		if breaks:
			q.time = 0
			_add_zone(&"poison", q.x, q.y, q.by, 250)


func _add_zone(kind: StringName, x: float, y: float, by: Fighter, life: int) -> void:
	var z := Zone.new()
	z.kind = kind
	z.x = x
	z.y = y
	z.by = by
	z.life = life
	if kind == &"trap": # 多すぎたら、古いものから消える
		var mine := zones.filter(func(o: Zone) -> bool: return o.kind == &"trap" and o.by == by and o.life > 0)
		if mine.size() >= TRAP_LIMIT:
			mine[0].life = 0
	zones.append(z)
	tell(&"settle", x, y, { kind = kind })


func _tick_zone(z: Zone) -> void:
	z.age += 1
	z.life -= 1
	for o in bodies.duplicate():
		if not are_enemies(z.by, o):
			continue
		var dx: float = z.x - o.x
		var dy: float = z.y - o.y
		match z.kind:
			&"gravity":
				if not o.is_big() and Vector2(dx, dy).length() < PULL_REACH and o.invincible <= 0:
					if absf(dx) > 0.4:
						slide(o, signf(dx) * 0.12)
					if dy < -0.8:
						o.vy -= 0.7
			&"trap":
				if z.age > TRAP_READY and absf(dx) < o.half_w + 0.45 and absf(dy) < 0.9 and o.invincible <= 0:
					z.life = 0
					tell(&"snap", z.x, z.y)
					if hit(z.by, o, 8.0 * z.by.power(&"trap"), 0.0) == Hit.DONE and o.thaw <= 0 and not o.is_big():
						o.stun = 70
						o.thaw = 200 # 止まり続けないように、凍りと同じ間は続けて止まらない
						o.act = &""
					return
			&"poison":
				if z.age % 20 == 0 and absf(dx) < POISON_REACH + o.half_w - Mover.HALF_W and dy > -1.0 and dy < 1.6 and o.invincible <= 0:
					seep(o, 3.0 * z.by.power(&"poison"), z.by)


func _move_bomb(q: Lob) -> void:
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
	var touches := bodies.any(func(o: Fighter) -> bool: return are_enemies(q.by, o) and o.is_near(at, 1.15))
	touches = touches or not _is_near_target(at, 1.3).is_empty()
	if q.time <= 0 or touches:
		q.time = 0
		_explode(q)


func _explode(q: Lob) -> void:
	var at := Vector2(q.x, q.y)
	tell(&"boom", q.x, q.y)
	feel(q.x, q.y, 4, 13.0)
	for g in gates:
		if g.kind == Maze.TARGET and not g.open and at.distance_to(Vector2(g.x, g.y)) < 3.0:
			open_gate(g, q.by)
	for b in bodies.duplicate():
		if b.hp <= 0.0 or not b.is_near(at, 3.0):
			continue
		if b == q.by: # 自分は傷つかず、爆風で浮く
			b.vy = -21.0
			b.on_ground = false
			b.push = signf(b.x - q.x) * 7.0
		elif are_enemies(q.by, b):
			hit(q.by, b, 24.0 * q.by.power(&"bomb"), (14.0 if b.x >= q.x else -14.0))
