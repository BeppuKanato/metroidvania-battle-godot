class_name Boss
extends RefCounted
## 中ボス。いつも同じ部屋にいて、ラウンドごとに復活する。
## 攻撃の前には必ず大きな予告があり、突進の後など、反撃できる隙がある。強さは数字だけでなく、行動で出す。

const HP := 260.0
const WIDE := 1.15      ## 体の幅の半分
const TALL := 2.9
const LANE := 10        ## 動き回れる、平らな床の長さ

## 3体の違い。見た目と、得意な攻撃（選ばれやすい）
const KINDS := {
	&"quake": { name = "地鳴りの番人", color = Color("8d9a6b"), glow = Color(1.4, 2.0, 0.8), favorite = &"slam" },
	&"horn": { name = "角の番人", color = Color("a0675a"), glow = Color(2.4, 1.1, 0.6), favorite = &"charge" },
	&"lamp": { name = "灯火の番人", color = Color("6b7299"), glow = Color(1.2, 1.5, 2.5), favorite = &"volley" },
}

class State:
	var kind := &""
	var left := 0.0        ## 動ける範囲
	var right := 0.0
	var move := &""        ## slam=衝撃波 charge=突進 volley=弾
	var last := &""
	var time := 0
	var rest := 60         ## 次に動くまで
	var tired := false     ## 隙ができている。受けるダメージが増える
	var angry := false     ## 体力が半分を切った
	var king := false      ## イベントで現れる、さらに強いもの
	var awake := false
	var struck: Array[Fighter] = []


## イベントで現れる王。大きくて、体力が倍、攻撃も重い
static func create_king(kind: StringName) -> Fighter:
	var b := create(kind)
	b.name = "番人の王"
	b.boss.king = true
	b.half_w = WIDE * 1.3
	b.tall = TALL * 1.3
	b.max_hp = HP * 2.0
	return b


static func _might(b: Fighter) -> float:
	return 1.25 if b.boss.king else 1.0


static func create(kind: StringName) -> Fighter:
	var b := Fighter.new()
	b.kind = Fighter.Kind.BOSS
	b.boss = State.new()
	b.boss.kind = kind
	b.name = KINDS[kind].name
	b.half_w = WIDE
	b.tall = TALL
	b.can_double = false
	b.max_hp = HP
	return b


static func think(game: Match, b: Fighter) -> void:
	var s := b.boss
	if b.stun > 0: # カウンターされたとき
		s.move = &""
		s.tired = true
		s.rest = maxi(s.rest, 20)
		b.warn = 0
		return
	var target := _target(game, b)
	s.awake = target != null
	if not s.angry and b.hp < b.max_hp / 2.0:
		s.angry = true
		s.move = &""
		s.rest = 45
		b.warn = 0
		game.tell(&"angry", b.x, b.y - 1.5, { body = b })
	match s.move:
		&"slam": _slam(game, b)
		&"charge": _charge(game, b)
		&"volley": _volley(game, b, target)
		_: _pace(game, b, target)


static func _target(game: Match, b: Fighter) -> Fighter:
	var best: Fighter = null
	for o in game.players:
		if o.hp > 0.0 and game.maze.room[game.maze.cell_at(o.x, o.y)] == b.home and (best == null or absf(o.x - b.x) < absf(best.x - b.x)):
			best = o
	return best


## 攻撃と攻撃の間。相手へゆっくり歩き、次の攻撃を選ぶ
static func _pace(game: Match, b: Fighter, target: Fighter) -> void:
	var s := b.boss
	s.rest -= 1
	if s.tired:
		s.tired = s.rest > 0
		return
	if target:
		b.face = 1 if target.x >= b.x else -1
	elif b.x <= s.left + 0.1 or b.x >= s.right - 0.1:
		b.face = 1 if b.x < (s.left + s.right) / 2.0 else -1
	if target == null or absf(target.x - b.x) > 2.2:
		_walk(b, 0.045 if target else 0.03)
		if game.frame % 38 == 0: # 足音。隣の部屋からも分かる
			game.tell(&"stomp", b.x, b.y)
	if target == null or s.rest > 0:
		return
	var list: Array[StringName] = [&"slam", &"slam", &"volley", &"volley", KINDS[s.kind].favorite]
	if absf(target.x - b.x) > 3.0:
		list.append_array([&"charge", &"charge"])
	list.assign(list.filter(func(m: StringName) -> bool: return m != s.last))
	s.move = list[game.random.randi() % list.size()]
	s.last = s.move
	s.time = 0
	s.struck.clear()
	game.tell(&"boss_ready", b.x, b.y - 1.5, { move = s.move, body = b })


static func _walk(b: Fighter, step: float) -> bool:
	var next := b.x + b.face * step
	b.x = clampf(next, b.boss.left, b.boss.right)
	return next == b.x


static func _finish(b: Fighter, rest: int, tired := false) -> void:
	b.boss.move = &""
	b.boss.rest = roundi(rest * (0.65 if b.boss.angry else 1.0))
	b.boss.tired = tired


## 地面を叩いて、左右に衝撃波を走らせる。跳べばかわせる。怒ると2回
static func _slam(game: Match, b: Fighter) -> void:
	var s := b.boss
	var ready := 30 if s.angry else 42
	s.time += 1
	b.warn = maxi(0, ready - s.time)
	if s.time == ready or s.angry and s.time == ready + 28:
		game.strike_area(b, Rect2(b.x - 2.6, b.y - 1.6, 5.2, 2.1), 20 * _might(b), 12)
		for dir: float in [-1.0, 1.0]:
			game.fire_shot(b, &"wave", Vector2(b.x + dir * 1.4, b.y + 0.1), Vector2(dir * 13.0, 0), 15 * _might(b), 70)
		game.tell(&"quake", b.x, b.y + 0.4)
		game.feel(b.x, b.y, 0, 9.0)
	if s.time > ready + (40 if s.angry else 14):
		_finish(b, 60)


## 突進。端まで行くとぶつかって、大きな隙ができる
static func _charge(game: Match, b: Fighter) -> void:
	var s := b.boss
	var ready := 34 if s.angry else 46
	s.time += 1
	b.warn = maxi(0, ready - s.time)
	if s.time < ready:
		if s.time < ready - 12:
			_walk(b, -0.02)
		return
	var free := _walk(b, 0.36)
	game.strike_area(b, b.box().grow(0.15), 24 * _might(b), 18, s.struck)
	if s.time % 5 == 0:
		game.tell(&"stomp", b.x, b.y)
	if not free:
		game.tell(&"crash", b.x + b.face * b.half_w, b.y - 1.0, { body = b })
		game.feel(b.x, b.y, 3, 12.0)
		_finish(b, 110, true)


## 頭上から、相手が今いる場所を次々に撃つ。止まらずに動けば当たらない
static func _volley(game: Match, b: Fighter, target: Fighter) -> void:
	var s := b.boss
	var ready := 28 if s.angry else 38
	var count := 11 if s.angry else 7
	const EVERY := 9
	s.time += 1
	b.warn = maxi(0, ready - s.time)
	var shot := s.time - ready
	if shot >= 0 and shot % EVERY == 0 and shot / EVERY < count:
		var from := b.pos + Vector2(b.face * 0.5, 0.3 - b.tall)
		var way := Vector2(b.face, -0.2) if target == null else from.direction_to(target.pos)
		game.fire_shot(b, &"orb", from, way.normalized() * 10.0, 8 * _might(b), 130)
		game.tell(&"use", b.x, b.y, { skill = &"orb", body = b })
	if shot > count * EVERY + 10:
		_finish(b, 70)
