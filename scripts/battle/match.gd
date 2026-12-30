class_name Match
extends Battle
## 対戦の1試合。1ラウンド = 探索（技と通貨を集めて奪い合う）→ 乱闘 → 店。これを繰り返して、得点の合計で順位を決める。
## 技、強化、通貨、開いた道は、次のラウンドに持ち越す。

enum Phase { EXPLORE, READY, BRAWL, SHOP, END }

const NAMES := ["自分", "CPU1", "CPU2", "CPU3"]
const RESPAWN := 240          ## 復活までのコマ
const BRAWL_SECONDS := 75
const SHARD_NAMES := { "hp": "体力", "attack": "攻撃", "speed": "速さ" }
const SHARD_CHANCE := 0.15    ## 弱い敵がかけらを落とす割合

# 通貨の額。乱闘の後は、負けた人ほど多くもらえる
const COIN_PILE := 4
const COIN_MOB := 5
const COIN_BOSS := 8          ## 中ボスは、これを6つばらまく
const COIN_CHEST := 30
const COIN_ROAD := 15


static func loser_bonus(place: int) -> int:
	return 15 + 10 * place  # place は 0 が1位


var phase := Phase.EXPLORE
var round_now := 0
var rounds := 3
var minutes := 3.0
var cpu_level := 0            ## 0=よわい 1=ふつう
var left := 0                 ## 今の場面の残りコマ
var players: Array[Fighter] = []
var mobs: Array[Fighter] = []
var orbs: Array[Dictionary] = []    ## 技の玉 { skill, star, x, y, cell, lock }
var coins: Array[Dictionary] = []   ## 落ちている通貨 { value, x, y, cell }
var shards: Array[Dictionary] = []  ## 落ちているかけら { stat, x, y, cell, lock }
var chests: Array[Dictionary] = []  ## 宝箱 { x, y, cell, room, skill, secret, taken }
var places: Array[Fighter] = []     ## 直前の乱闘の順位
var ranking: Array[Fighter] = []    ## 最終順位
var show_all := false               ## 全員の居場所が地図に出るか
var stats := { meets = 0, steals = 0, coins = 0, roads = 0, bosses = 0, shards = 0 }  ## 検査で数えるもの
var random := RandomNumberGenerator.new()
var world: Maze                     ## 探索の地図（maze は、乱闘の間だけ広間に替わる）
var scout: Scout

var hall := Maze.hall()              ## 乱闘の広間
var all_gates: Array[Dictionary] = []  ## まだ開けられないラウンドの分も含めた、技で開く扉
var open_rooms := PackedInt32Array()  ## 物を置いてよい部屋
var _bag: Array[StringName] = []
var _fallen: Array[Fighter] = []       ## 乱闘で脱落した人。新しい順
var gifts: Array[Dictionary] = []   ## 落ちている特別なアイテム { kind, x, y, cell, lock }
var storms: Array[Dictionary] = []  ## 落ちる前の天の雷 { by, left }
var happening := {}                 ## 今のイベント（予告中も含む）。なければ空
var happening_plan := {}            ## ラウンド → 起きるイベントの種類
var _spare_lanes: Array[Dictionary] = []  ## 中ボスのいない、広い床
var _lairs: Array[Dictionary] = []     ## 中ボスの居場所 { room, left, right, y, kind, body }
var _recheck := PackedInt32Array()     ## 道が開いて、行き方を調べ直すマス
var _met := {}
var _keep := &""                       ## 止まっている間に押された技


## options: { people=2〜4, rounds, minutes, level, seed, all_cpu }
static func create(map: Maze, options: Dictionary) -> Match:
	var m: Match = Hunt.new() if options.get("mode", "A") == "B" else Match.new()
	m._setup(map, options)
	return m


func _setup(map: Maze, options: Dictionary) -> void:
	world = map
	maze = map
	rounds = options.get("rounds", 3)
	minutes = options.get("minutes", 3.0)
	cpu_level = options.get("level", 0)
	random.seed = options.get("seed", 1)
	scout = Scout.new(world)
	scout.links = world.links
	scout.moves = world.moves
	for i in world.rooms.size():
		if not (i in world.pockets or i in world.secrets or i in world.starts) and not world.spots[i].is_empty():
			open_rooms.append(i)
	_make_gates()
	_choose_lairs()
	happening_plan = Happening.make_plan(self) if rounds > 1 else {}
	for i: int in options.get("people", 4):
		var b := Fighter.new()
		b.id = i
		b.name = NAMES[i]
		b.is_cpu = i > 0 or options.get("all_cpu", false)
		players.append(b)
	me = players[0]
	next_round()


## 宝の部屋を、開くラウンドごとに分ける。道の種類が偏らないように、種類順に並べてから配る
func _make_gates() -> void:
	for p in world.passages:
		if p.kind in [Maze.CRACK, Maze.SEAL, Maze.TARGET]:
			var at := Vector2.ZERO
			for c: int in p.cells:
				at += world.center(c) / p.cells.size()
			if p.kind == Maze.TARGET:
				at = p.target
			all_gates.append({ kind = p.kind, cells = p.cells, x = at.x, y = at.y, open = false, passage = p, round = 0 })
	all_gates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return [String(a.kind), a.passage.b] < [String(b.kind), b.passage.b])
	for i in all_gates.size():
		all_gates[i].round = i % rounds + 1


## 全員を散らばらせて、次のラウンドの探索を始める
func next_round() -> void:
	round_now += 1
	phase = Phase.EXPLORE
	left = roundi(minutes * 3600)
	maze = world
	show_all = false
	stop = 0
	shots.clear()
	lobs.clear()
	zones.clear()
	_met.clear()
	_clear_happening()
	for b in players: # 使わなかった特別なアイテムは、次へ持ち越さない
		b.gift = &""
	gates.assign(all_gates.filter(func(g: Dictionary) -> bool: return g.round <= round_now))
	var from := Array(world.starts)
	shuffle(from)
	for i in players.size():
		var b := players[i]
		var cell := spot(from[i])
		refit(b)
		b.maze = world
		b.run = b.fast
		b.reset(_feet_at(cell))
		b.invincible = 60
		b.cooldown.clear()
		b.safe_cell = cell
	_fill_maze()
	bodies.assign(players + mobs)
	if round_now > 1:
		news("第%dラウンド。新しい宝の部屋が開けられる" % round_now)
	tell(&"round", me.x, me.y)


# ---- モードB（hunt.gd）が中身を替えるところ ----

## 持ち物を、実際の強さに反映する
func refit(b: Fighter) -> void:
	Shop.apply(b)


func shard_names() -> Dictionary:
	return SHARD_NAMES


## 技の名前と色
func label(_b: Fighter, skill: StringName, star := 0) -> String:
	return Skills.title(skill, star)


## 技の説明
func about(skill: StringName) -> String:
	return Skills.TABLE[skill].text


## 絵に使う技と、その大きさ
func icon_of(_b: Fighter, skill: StringName) -> Array:
	return [skill, 1.0]


func color_of(skill: StringName) -> Color:
	return Skills.color(skill)


func brawl_frames() -> int:
	return BRAWL_SECONDS * 60


func _brawl_news() -> String:
	return "第%dラウンドの乱闘。最後まで残れ" % round_now


func _open_chest(b: Fighter, c: Dictionary) -> void:
	earn(b, COIN_CHEST)
	_drop_orb(c.cell, c.skill, 1, 45)
	tell(&"chest", c.x, c.y, { body = b, chest = c, value = COIN_CHEST })


func news(text: String) -> void:
	tell(&"news", 0, 0, { text = text })


# ---- 迷宮に物を置く ----

func shuffle(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := random.randi_range(0, i)
		var keep: Variant = list[i]
		list[i] = list[j]
		list[j] = keep


## 袋に全種類を入れて引くので、技が偏りにくい
func next_skill() -> StringName:
	if _bag.is_empty():
		_bag = Skills.collectable()
		shuffle(_bag)
	return _bag.pop_back()


func _feet_at(cell: int) -> Vector2:
	return maze.center(cell) + Vector2(0, 0.05)


## 部屋の真ん中あたりの、立てるマス
func spot(room: int) -> int:
	var middle: float = world.rooms[room].x + world.rooms[room].w / 2.0
	var list := []
	for c in world.spots[room]:
		if world.tile[c] != Maze.Tile.VINE:
			list.append([absf(c % world.width - middle), c])
	list.sort()
	return list[mini(list.size() - 1, random.randi_range(0, 3))][1]


func _drop_orb(cell: int, skill: StringName, star := 0, lock := 0) -> void:
	var at := _feet_at(cell)
	orbs.append({ skill = skill, star = star, x = at.x, y = at.y, cell = cell, lock = lock })


func drop_coin(cell: int, value: int) -> void:
	var at := _feet_at(cell)
	coins.append({ value = value, x = at.x, y = at.y, cell = cell })


## 探索の始めに、技・中ボス・弱い敵・通貨・宝箱を置く。2ラウンド目からは、減った分を足す
func _fill_maze() -> void:
	var first := round_now == 1
	var used := Array(world.starts)
	if first:
		for r in world.starts:
			_drop_orb(spot(r), next_skill())
	var people := players.size()
	var plain := orbs.filter(func(o: Dictionary) -> bool: return o.star == 0).size() if not first else 0
	for i in people * 4 - plain:
		var r := _far_room(used)
		if r >= 0:
			_drop_orb(spot(r), next_skill())
	_wake_bosses()
	for i in open_rooms.size() / 3 - mobs.filter(func(m: Fighter) -> bool: return m.kind == Fighter.Kind.MOB).size():
		mobs.append(_make_mob(open_rooms[random.randi() % open_rooms.size()]))
	for r in open_rooms:
		var has_coin := coins.any(func(c: Dictionary) -> bool: return world.room[c.cell] == r)
		if random.randf() < 0.6 and not has_coin:
			drop_coin(world.spots[r][random.randi() % world.spots[r].size()], COIN_PILE)
	# 宝の部屋と秘境には宝箱。中身は通貨と、強化済みの技
	for g in all_gates:
		if g.round == round_now:
			_place_chest(g.passage.b, false)
	if first:
		for r in world.secrets:
			_place_chest(r, true)


func _place_chest(room: int, secret: bool) -> void:
	if world.spots[room].is_empty():
		return
	var cell := spot(room)
	var at := world.center(cell)
	chests.append({ x = at.x, y = at.y + 0.5, cell = cell, room = room, skill = next_skill(), secret = secret, taken = false })


## まだ使っていない部屋のうち、使った部屋から遠いもの
func _far_room(used: Array) -> int:
	var best := -1
	var score := -1.0
	for r in open_rooms:
		if r in used:
			continue
		var least := INF
		for u: int in used:
			least = minf(least, world.room_middle(u).distance_to(world.room_middle(r)))
		least *= random.randf_range(0.7, 1.3)
		if least > score:
			score = least
			best = r
	if best >= 0:
		used.append(best)
	return best


func _make_mob(room: int) -> Fighter:
	var b := Fighter.new()
	b.kind = Fighter.Kind.MOB
	b.maze = world
	b.id = 100 + random.randi() % 100000
	b.home = room
	b.can_double = false
	b.max_hp = 12.0
	b.reset(_feet_at(spot(room)))
	b.face = 1 if random.randf() < 0.5 else -1
	return b


## 中ボスの部屋を、広くて平らな床のある部屋から、互いに離して3つ選ぶ
func _choose_lairs() -> void:
	var list: Array[Dictionary] = []
	for room in open_rooms:
		var lane := _widest_floor(room)
		if lane.right - lane.left + 1 >= Boss.LANE:
			list.append(lane)
	var kinds := Boss.KINDS.keys()
	shuffle(kinds)
	var used := Array(world.starts)
	while not kinds.is_empty() and not list.is_empty():
		var best := {}
		var score := -1.0
		for lane in list:
			var least := INF
			for u: int in used:
				least = minf(least, world.room_middle(u).distance_to(world.room_middle(lane.room)))
			least *= random.randf_range(0.8, 1.2)
			if least > score:
				score = least
				best = lane
		list.erase(best)
		used.append(best.room)
		best.kind = kinds.pop_back()
		_lairs.append(best)
	_spare_lanes = list


func is_lair(room: int) -> bool:
	return _lairs.any(func(l: Dictionary) -> bool: return l.room == room)


## 番人の王が現れる床。中ボスのいない部屋を優先し、なければ中ボスの部屋を使う
func spare_lane() -> Dictionary:
	var list := _spare_lanes if not _spare_lanes.is_empty() else _lairs
	return list[random.randi() % list.size()]


func wake_king(lane: Dictionary) -> Fighter:
	var kinds := Boss.KINDS.keys()
	var b := Boss.create_king(kinds[random.randi() % kinds.size()])
	b.maze = world
	b.id = 100 + random.randi() % 100000
	b.home = lane.room
	b.boss.left = lane.left + b.half_w
	b.boss.right = lane.right + 1 - b.half_w
	b.reset(Vector2((lane.left + lane.right + 1) / 2.0, lane.y + 0.55))
	mobs.append(b)
	bodies.append(b)
	return b


## イベントを終わらせて、残っているものを片付ける
func _clear_happening() -> void:
	happening = {}
	gifts.clear()
	storms.clear()
	mobs.assign(mobs.filter(func(b: Fighter) -> bool: return not (b.is_big() and b.boss.king)))


## 部屋の中で、大きな体が通れる一番長い床
func _widest_floor(room: int) -> Dictionary:
	var w := world.width
	var r := world.rooms[room]
	var known := {}
	for c in world.spots[room]:
		known[c] = true
	var best := { room = room, left = 0, right = -1, y = 0, body = null }
	for y in range(r.y + 4, r.y + r.h):
		var begin := -1
		for x in range(r.x, r.x + r.w + 1):
			var c: int = y * w + x
			var fits: bool = known.has(c) and world.tile[c + w] == Maze.Tile.ROCK
			for up in 4:
				fits = fits and world.solid[c - up * w] == 0 and world.room[c - up * w] == room
			if fits and begin < 0:
				begin = x
			elif not fits and begin >= 0:
				if x - 1 - begin > best.right - best.left:
					best.left = begin
					best.right = x - 1
					best.y = y
				begin = -1
	return best


## ラウンドの始めに、倒された中ボスを復活させ、残っているものは回復させる
func _wake_bosses() -> void:
	for lair in _lairs:
		_wake_one(lair)


func _wake_one(lair: Dictionary) -> void:
	var b: Fighter = lair.body
	if b == null or b.hp <= 0.0:
		b = Boss.create(lair.kind)
		b.maze = world
		b.id = 100 + random.randi() % 100000
		b.home = lair.room
		b.boss.left = lair.left + Boss.WIDE
		b.boss.right = lair.right + 1 - Boss.WIDE
		lair.body = b
		mobs.append(b)
	b.reset(Vector2((lair.left + lair.right + 1) / 2.0, lair.y + 0.55))
	b.boss.angry = false
	b.boss.move = &""


# ---- 拾う・奪う ----

func earn(b: Fighter, value: int) -> void:
	b.coins += value
	stats.coins += value


## 触れた玉を拾う。同じ技なら強化になる。枠が埋まっていて拾えなければ false
func _take(b: Fighter, o: Dictionary) -> bool:
	if b.has(o.skill):
		if b.star(o.skill) >= Skills.MAX_STAR:
			return false
		b.add_star(o.skill, maxi(1, o.star))
	elif not _give(b, o.skill, o.star):
		return false
	_got(b, o)
	return true


func _give(b: Fighter, skill: StringName, star: int) -> bool:
	var slot := b.room_for(skill)
	if slot < 0:
		return false
	b.hands[slot] = skill
	b.stars.erase(skill)
	if star > 0:
		b.add_star(skill, star)
	return true


func _got(b: Fighter, o: Dictionary) -> void:
	orbs.erase(o)
	tell(&"orb", o.x, o.y, { body = b, skill = o.skill, star = b.star(o.skill) })


## 足元の玉と、同じ種類の枠の技を入れ替える
func swap(b: Fighter, slot: int) -> bool:
	var o := b.on_orb
	if o.is_empty() or slot < 0 or Skills.HANDS[slot] != Skills.kind(o.skill) or b.hands[slot] == &"":
		return false
	var old := b.hands[slot]
	var star := b.star(old)
	b.stars.erase(old)
	b.hands[slot] = &""
	_give(b, o.skill, o.star)
	b.on_orb = {}
	_got(b, o)
	_drop_orb(o.cell, old, star, 90)
	return true


func _on_open(g: Dictionary, by: Fighter) -> void:
	stats.roads += 1
	if by:
		by.roads += 1
		earn(by, COIN_ROAD)
	news("%sが道を開いた" % (by.name if by else "誰か"))
	_recheck.append_array(_cells_near(g.cells))


func _on_down(b: Fighter, from: Fighter) -> void:
	if phase == Phase.BRAWL and b in _fallen: # 脱落は1人1回だけ。2回数えると、順位が人数より多くなる
		return
	if phase == Phase.BRAWL and b.gift == &"double": # 身代わり
		b.gift = &""
		b.hp = b.max_hp * 0.5
		b.invincible = 90
		b.burn = 0
		tell(&"revive", b.x, b.y, { body = b })
		news("%sが身代わりで復活した" % b.name)
		return
	tell(&"down", b.x, b.y, { body = b, from = from if from != null and from.is_player() and from != b else null })
	if not b.is_player():
		var cell := _floor_under(b)
		if b.is_big():
			_drop_boss_prize(b, cell, from)
		else:
			drop_coin(cell, COIN_MOB)
			if random.randf() < SHARD_CHANCE:
				_drop_shard(cell, SHARD_NAMES.keys().pick_random())
		if from and from.hp > 0.0 and from.is_player():
			from.hp = minf(from.max_hp, from.hp + 12.0)
		return
	b.dead = RESPAWN
	b.act = &""
	b.mind = Cpu.Mind.new()
	var by_player := from != null and from.is_player() and from != b
	if by_player:
		from.kills += 1
	if phase == Phase.EXPLORE:
		_lose_gift(b, from if by_player else null)
		if by_player and happening.get("kind", &"") == &"bounty" and not happening.soon and happening.who == b:
			earn(from, Happening.BOUNTY)
			tell(&"bounty", b.x, b.y, { from = from, body = b })
			news("%sが賞金%dを手に入れた" % [from.name, Happening.BOUNTY])
			Happening.finish(self)
	if phase == Phase.BRAWL:
		_fallen.push_front(b)
		news("%sが脱落" % b.name)
	elif by_player:
		_steal(from, b)
	else:
		news("%sが倒れた" % b.name)


## 中ボスのごほうび。★2の技、かけら2つ、通貨の山
func _drop_boss_prize(b: Fighter, cell: int, from: Fighter) -> void:
	var king := b.boss.king
	stats.bosses += 1
	stop = maxi(stop, 12)
	tell(&"boss_down", b.x, b.y - 1.2, { body = b, from = from })
	news("%sが%sを倒した" % [from.name if from else "誰か", b.name])
	_drop_orb(cell, next_skill(), 3 if king else 2, 45)
	var kinds := SHARD_NAMES.keys()
	shuffle(kinds)
	var near := _cells_beside(cell)
	for i in 5 if king else 2:
		_drop_shard(near[i * (near.size() - 1) % near.size()], kinds[i % kinds.size()])
	for i in 14 if king else 6:
		drop_coin(near[i % near.size()], COIN_BOSS)


## 物をばらまく、左右の立てるマス
func _cells_beside(cell: int) -> PackedInt32Array:
	var near := PackedInt32Array()
	for x in range(-3, 4):
		if x != 0 and maze.can_stand(cell + x):
			near.append(cell + x)
	if near.is_empty():
		near.append(cell)
	return near


## 特別なアイテムは、倒した人が奪う。もう持っていれば、その場に落ちる
func _lose_gift(b: Fighter, from: Fighter) -> void:
	if b.gift == &"":
		return
	if from and from.gift == &"":
		from.gift = b.gift
		tell(&"gift", from.x, from.y, { body = from, kind = b.gift })
		news("%sが「%s」を奪った" % [from.name, Happening.GIFTS[b.gift].name])
	else:
		var at := world.center(b.safe_cell)
		gifts.append({ kind = b.gift, x = at.x, y = at.y, cell = b.safe_cell, lock = 60 })
	b.gift = &""


func _drop_shard(cell: int, stat: String) -> void:
	var at := _feet_at(cell)
	shards.append({ stat = stat, x = at.x, y = at.y, cell = cell, lock = 30 })


## かけらを拾うと、その場で強くなる
func take_shard(b: Fighter, stat: String) -> void:
	var before := b.max_hp
	b.shards[stat] += 1
	refit(b)
	b.hp += b.max_hp - before
	stats.shards += 1


## 倒した相手の技と通貨を半分奪う。入らない技はその場に落ちる
func _steal(from: Fighter, b: Fighter) -> void:
	var list := b.skills()
	shuffle(list)
	list.sort_custom(func(p: StringName, q: StringName) -> bool: return not from.has(p) and from.has(q)) # 持っていない技を優先
	var count := list.size() / 2
	var taken: Array[StringName] = []
	var names := PackedStringArray()
	for skill: StringName in list.slice(0, count):
		var star := b.star(skill)
		b.hands[b.hands.find(skill)] = &""
		b.stars.erase(skill)
		taken.append(skill)
		names.append(Skills.title(skill, star))
		if from.has(skill) or not _give(from, skill, star):
			_drop_orb(b.safe_cell, skill, star, 90)
	var cash := b.coins / 2
	b.coins -= cash
	if cash > 0:
		earn(from, cash)
		names.append("通貨%d" % cash)
	stats.steals += count
	tell(&"steal", b.x, b.y, { from = from, body = b, skills = taken })
	news("%sが%sから %s を奪った" % [from.name, b.name, "・".join(names)] if names else "%sが%sを倒した" % [from.name, b.name])


func _floor_under(b: Fighter) -> int:
	var c := maze.cell_at(b.x, b.y)
	for i in 40:
		if maze.can_stand(c):
			return c
		c += maze.width
	return b.safe_cell if b.is_player() else world.spots[b.home][0]


func _revive(b: Fighter) -> void:
	var best := -1
	var score := -1.0
	for r in world.starts:
		var least := 999.0
		for o in players:
			if o != b and o.hp > 0.0:
				least = minf(least, o.pos.distance_to(world.room_middle(r)))
		if least > score:
			score = least
			best = r
	var cell := spot(best)
	b.reset(_feet_at(cell))
	b.invincible = 90
	b.safe_cell = cell


# ---- CPUの道しるべ ----

func _cells_near(cells: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	var w := world.width
	for c: int in world.links:
		for q in cells:
			if absi(q % w - c % w) < 9 and absi(q / w - c / w) < 10:
				out.append(c)
				break
	return out


## 道が開いた近くの行き方を、毎コマ少しずつ調べ直す（一度にやると画面が止まるため）
func _update_links() -> void:
	for i in 2:
		if _recheck.is_empty():
			return
		var c := _recheck[-1]
		_recheck.resize(_recheck.size() - 1)
		world.links[c] = scout.expand(c)
		for n: int in world.links[c]:
			if not world.links.has(n):
				world.links[n] = PackedInt32Array() # 調べる予定として印を付ける
				_recheck.append(n)


# ---- 1コマ進める ----

func tick(keys: Mover.Keys) -> void:
	frame += 1
	if phase == Phase.SHOP or phase == Phase.END:
		return
	if stop > 0:
		stop -= 1
		if keys.skill != &"":
			_keep = keys.skill
		return
	left -= 1
	if phase == Phase.READY:
		for b in players:
			move_body(b, idle)
		if left <= 0:
			phase = Phase.BRAWL
			left = brawl_frames()
			tell(&"fight", 0, 0)
		return
	if keys.skill == &"":
		keys.skill = _keep
	_keep = &""
	for b in bodies.duplicate():
		_tick_body(b, keys)
	move_shots()
	if phase == Phase.EXPLORE:
		_tick_explore()
	elif phase == Phase.BRAWL:
		_tick_brawl()


func _tick_body(b: Fighter, keys: Mover.Keys) -> void:
	if b.hp <= 0.0:
		if b.is_player() and phase == Phase.EXPLORE:
			b.dead -= 1
			if b.dead <= 0:
				_revive(b)
		return
	b.calm += 1
	if not b.is_player():
		if _is_watched(b):
			if b.is_big():
				Boss.think(self, b)
				move_body(b, idle)
			else:
				move_body(b, Foe.think(self, b))
		return
	var k := Cpu.think(self, b) if b.is_cpu else keys
	b.lean = k.dir
	b.low = k.down
	if k.skill == &"gift":
		Happening.use_gift(self, b)
		k.skill = &""
	if k.skill != &"":
		var slot := Skills.SLOTS.find(k.skill)
		if phase != Phase.EXPLORE or not swap(b, slot):
			use(b, k.skill)
	move_body(b, k)
	if phase != Phase.EXPLORE or b.hp <= 0.0:
		return
	var cell := maze.cell_at(b.x, b.y)
	if b.on_ground and maze.can_stand(cell):
		b.safe_cell = cell
	_touch(b, cell)


## 遠くの敵は動かさない（見えないし、計算の節約になる）
func _is_watched(b: Fighter) -> bool:
	for p in players:
		if absf(p.x - b.x) < 30.0 and absf(p.y - b.y) < 20.0:
			return true
	return false


## 玉、休憩部屋、近道
func _touch(b: Fighter, cell: int) -> void:
	b.on_orb = {}
	for o in orbs:
		if o.lock <= 0 and absf(o.x - b.x) < 0.9 and absf(o.y - b.y) < 1.1:
			if not _take(b, o) and not b.has(o.skill):
				b.on_orb = o
			break
	var room := world.room[cell]
	if room >= 0 and world.rooms[room].type == "休憩" and b.calm > 120:
		b.hp = minf(b.max_hp, b.hp + 0.12)
	if world.crawl[cell] == 1 or b.on_ground:
		for p in world.passages: # 近道は、奥の側から来ると開く
			if p.kind != Maze.SHORTCUT or world.shut[p.cells[0]] == 0:
				continue
			var door := world.center(p.cells[mini(1, p.cells.size() - 1)])
			var inside: bool = world.crawl[cell] == 1 if p.cells.size() > 1 else room == p.b
			if inside and b.pos.distance_to(door) < 1.3:
				var cells := PackedInt32Array([p.cells[0]])
				world.set_shut(cells, false)
				_on_open({ cells = cells }, b)


func _tick_explore() -> void:
	_update_links()
	Happening.tick(self)
	_collect()
	bodies.assign(bodies.filter(func(b: Fighter) -> bool: return b.is_player() or b.hp > 0.0))
	mobs.assign(mobs.filter(func(b: Fighter) -> bool: return b.hp > 0.0))
	for o in orbs:
		o.lock = maxi(0, o.lock - 1)
	if frame % 30 == 0:
		_count_meets()
	if frame % 2400 == 0 and orbs.size() < players.size() * 2: # 玉が減りすぎたら足す
		_drop_orb(spot(open_rooms[random.randi() % open_rooms.size()]), next_skill())
	if left == roundi(minutes * 1800):
		show_all = true
		news("残り半分。全員の居場所が地図に出る")
	if left == 1800:
		news("あと30秒で乱闘")
	if left <= 0:
		_to_hall()


## 通貨と宝箱。通貨は近づくと吸い寄せられる
func _collect() -> void:
	var rest: Array[Dictionary] = []
	for c in coins:
		var taken := false
		for b in players:
			var gap := Vector2(b.x - c.x, b.y - c.y)
			if b.hp <= 0.0 or gap.length() > 2.4:
				continue
			if gap.length() < 0.7:
				earn(b, c.value)
				tell(&"coin", c.x, c.y, { body = b, value = c.value })
				taken = true
				break
			c.x += gap.normalized().x * 0.22
			c.y += gap.normalized().y * 0.22
		if not taken:
			rest.append(c)
	coins = rest
	for c in shards.duplicate():
		c.lock = maxi(0, c.lock - 1)
		for b in players:
			if c.lock <= 0 and b.hp > 0.0 and b.is_near(Vector2(c.x, c.y), 0.95):
				take_shard(b, c.stat)
				shards.erase(c)
				tell(&"shard", c.x, c.y, { body = b, stat = c.stat })
				break
	for c in gifts.duplicate():
		c.lock = maxi(0, c.lock - 1)
		for b in players:
			if c.lock <= 0 and b.hp > 0.0 and b.gift == &"" and b.is_near(Vector2(c.x, c.y), 1.1):
				b.gift = c.kind
				gifts.erase(c)
				tell(&"gift", c.x, c.y, { body = b, kind = c.kind })
				news("%sが「%s」を手に入れた" % [b.name, Happening.GIFTS[c.kind].name])
				break
	for c in chests:
		if c.taken:
			continue
		for b in players:
			if b.hp > 0.0 and b.pos.distance_to(Vector2(c.x, c.y)) < 1.3:
				c.taken = true
				if b == me: # 開けた手応え
					stop = 5
				_open_chest(b, c)
				break


func _count_meets() -> void:
	for a in players:
		for b in players:
			if a.id < b.id and a.hp > 0.0 and b.hp > 0.0:
				var room := maze.room[maze.cell_at(a.x, a.y)]
				if room >= 0 and room == maze.room[maze.cell_at(b.x, b.y)]:
					var key := a.id * 9 + b.id
					if frame - int(_met.get(key, -9999)) > 1200:
						stats.meets += 1
					_met[key] = frame


# ---- 乱闘と得点 ----

func _to_hall() -> void:
	phase = Phase.READY
	_clear_happening()
	left = 150
	maze = hall
	shots.clear()
	lobs.clear()
	zones.clear()
	gates.clear()
	_fallen.clear()
	bodies.assign(players)
	for i in players.size():
		var b := players[i]
		b.maze = hall
		b.reset(Vector2([7.5, 42.5, 16.5, 33.5][i], 22.55))
		b.cooldown.clear()
		b.run = b.fast
		b.face = -1 if i % 2 else 1
	tell(&"hall", 0, 0)
	news(_brawl_news())


func _tick_brawl() -> void:
	Happening.tick_storms(self)
	if left == 1500:
		news("時間切れが近い。全員の体力が減っていく")
	if left < 1500 and frame % 30 == 0:
		for b in players:
			if b.hp > 0.0:
				b.hp = maxf(0.0, b.hp - 3.0)
				if b.hp <= 0.0:
					_on_down(b, null)
	if players.filter(func(b: Fighter) -> bool: return b.hp > 0.0).size() <= 1:
		_finish_brawl()


## 順位で得点と通貨を配り、店か最終結果へ
func _finish_brawl() -> void:
	var last := round_now == rounds
	places.assign(players.filter(func(b: Fighter) -> bool: return not b in _fallen) + _fallen)
	for i in places.size():
		var b := places[i]
		b.gain = (players.size() - 1 - i) * (2 if last and rounds > 1 else 1) # 最後のラウンドは2倍
		b.points += b.gain
		if not last:
			b.coins += loser_bonus(i)
	if last:
		ranking.assign(places)
		ranking.sort_custom(func(a: Fighter, b: Fighter) -> bool: # 同点なら、最後の乱闘で上だった人
			return a.points > b.points or a.points == b.points and places.find(a) < places.find(b))
		phase = Phase.END
	else:
		phase = Phase.SHOP
		for b in players:
			if b.is_cpu:
				Shop.buy_all(b, random)
	tell(&"over", 0, 0)


## 体どうしが指し合ったままだとメモリが片付かないので、試合を捨てる前にほどく
func dispose() -> void:
	happening = {}
	storms.clear()
	for b in players + mobs:
		b.hook_body = null
		b.burn_by = null
		b.struck.clear()
		b.mind = null
	shots.clear()
	lobs.clear()
	zones.clear()
	bodies.clear()
