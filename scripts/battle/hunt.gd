class_name Hunt
extends Match
## モードB「お宝集め」。店 → 探索（ビルドを作りながら宝を集める）→ 試合、を3回。宝の数と、試合でもらった点の合計で優勝が決まる。
## 迷宮は3回とも同じで、宝・宝箱・かけらはラウンドごとに置き直す。
## 戦いの計算はモードA（match.gd, battle.gd）と共通で、違うところだけをここに書く。
## 武器=arms.gd、パッシブ=perks.gd、店=vendor.gd、試合のルール=contest.gd、スペシャル=special.gd、イベント=hunt_events.gd、CPU=hunter.gd

const SKILL_SLOTS := 2         ## 持てるスキルの数。増やすときは、ここだけ変える（4まで）

# 速さ。地図の検査は Mover.RUN のままなので、ここを変えても地図は変わらない
const TEMPO := 1.5             ## 走る速さの倍率（秒速9マス → 13.5マス）
const HASTE := 1.4             ## 攻撃とスキルの早回し。外したときの隙の長さは変わらない

# 宝
const FIRST := 2               ## ラウンドの始めからある数。残りは、イベントのたびに1つ現れる
const SHOWN_FROM := 3          ## これ以上持つと、居場所が全員の地図に出る
const PRIZES := [2, 1, 0, 0]   ## 試合の順位ごとの点
const LAST_PRIZES := [4, 2, 1, 0]  ## 最後の試合
const SAFE_AFTER := 900        ## 復活してから宝を落とさないコマ
const FROM_START := 120.0      ## 始まりの部屋から、これくらい歩く場所に置く
const HINT := 13.0             ## 地図に出る「この辺り」の輪の大きさ（マス）

# コイン。敵は少なめ、宝箱はそこそこ、中ボスは多め
const COINS_MOB := 4
const COINS_CHEST := 12
const COINS_BOSS := 48
const COINS_KING := 72
const SHARD_CHANCE_MOB := 0.25

const SHIELD := 30.0
const ONE_HIT := 65.0          ## 人が一度に受けるダメージの上限。どんな組み合わせでも、一撃では倒れないように
const WALL_TIME := 300
const DECOY_TIME := 60 * 40
const DECOY_DAMAGE := 26.0

enum At { LATER, FLOOR, HELD, KING }  ## 宝のありか: まだ、床、誰かが持っている、番人の王が持っている
enum From { OTHER, ARM, SKILL }       ## 何で当てたか。パッシブの効き方が変わる

var treasures: Array[Dictionary] = []  ## { at, x, y, cell, room, by, lock, seen={人の番号: true}, open=全員に知らせた, hint=地図に出す輪の中心 }
var rules: Array[StringName] = []      ## 3回の試合のルール
var rule := &"brawl"                   ## 今の（次の）試合のルール
var flag := {}                         ## 旗取り競走の旗 { x, y, cell, room, age }
var crown := {}                        ## 王冠 { x, y, vx, vy, by, hurt, lock, last }
var kinds_left: Array[StringName] = [] ## まだ起きていないイベント
var rains: Array[Dictionary] = []      ## 星降りの場所
var stars: Array[Dictionary] = []      ## 落ちてくる星 { by, x, y, left }
var plan: Array[Dictionary] = []       ## 起きるイベント { at=残りコマ, kind, count=一緒に現れる宝 }
var _opening := false                  ## 試合の前の店にいる
var _choice := {}
var _zone_hit := false                 ## 罠や爆発など、手を離れたスキルが当たっている
var _walk := {}                        ## 始まりの部屋から歩いて行けるマス → 距離
var _strong := false                   ## 今当てているのは、強い一撃か


func _setup(map: Maze, options: Dictionary) -> void:
	_choice = options
	stats.merge({ perks = 0, specials = 0, events = 0 })
	super(map, options.merged({ rounds = options.get("laps", 1 if options.has("bring") else 3) }, true)) # ストーリーの大会は1ラウンド
	_opening = true
	_open_shop()


## 全員で店へ。CPUは一瞬で買い終わる
func _open_shop() -> void:
	phase = Phase.SHOP
	for b in players:
		Vendor.open_for(b, self)
		if b.is_cpu:
			Vendor.shop_as_cpu(self, b)


## 次の試合のルール。店にいる間は、これから始まるラウンドのもの
func next_rule() -> StringName:
	return rules[mini(round_now - 1 if _opening or phase != Phase.SHOP else round_now, rules.size() - 1)]


## 全部のラウンドで現れる宝の数
func total() -> int:
	return rounds * (at_start() + HuntEvents.per_round(self))


## ラウンドの始めに置く宝の数
func at_start() -> int:
	return FIRST


## 起きるイベントの種類
func event_kinds() -> Array:
	return HuntEvents.KINDS.keys()


## モードBには技で開く扉がないので、全部開けておき、行ける場所の表も作り直す
func _make_gates() -> void:
	var cells := PackedInt32Array()
	for p in world.passages:
		if p.kind in [Maze.CRACK, Maze.SEAL, Maze.TARGET]:
			world.set_shut(p.cells, false)
			cells.append_array(p.cells)
	scout.explore(scout.forget_near(cells))


func next_round() -> void:
	if _opening: # 1ラウンド目の迷宮は、店に入る前に作ってある
		_opening = false
		phase = Phase.EXPLORE
		tell(&"round", me.x, me.y)
		return
	if round_now == 0:
		_choose_people()
	_drop_walls()
	rains.clear()
	stars.clear()
	for b in players:
		b.burden = 1.0
	for t in treasures:
		if t.at == At.KING:
			t.at = At.LATER
	for b in mobs:
		if b.is_big() and b.boss.king:
			b.hp = 0.0
	super()
	rule = next_rule()
	plan = HuntEvents.make_plan(self)


func _choose_people() -> void:
	rules.assign(_choice.get("rules", []))
	if rules.is_empty():
		rules.assign(Contest.RULES.keys())
		shuffle(rules)
	var looks := range(Arms.LOOKS.size())
	var mine: int = _choice.get("look", 0)
	looks.erase(mine)
	shuffle(looks)
	looks.push_front(mine)
	var types := Arms.TYPES.keys()
	for b in players:
		b.look = looks[b.id]
		var type: StringName = types[random.randi() % types.size()] if b.id > 0 else StringName(_choice.get("arm", "sword"))
		b.gear = Arms.make(type, &"arm_std", 0)
		b.hands.assign([&"arm_std", &"", &"", &"", &""])
		if _choice.has("bring"): # ストーリーの大会では、全員がスキルを2つ持って始める
			var bring: Array = _choice.bring if b.id == 0 else Skills.HUNT.keys()
			if b.id > 0:
				shuffle(bring)
			for i in SKILL_SLOTS:
				b.hands[i + 1] = bring[i]


## かけらの種類と、1つで上がる割合（体力だけは量）
const SHARDS := { "hp": 6.0, "attack": 0.05, "speed": 0.03, "jump": 0.02, "quick": 0.04 }
const SHARD_MOST := 12


func shard_names() -> Dictionary:
	return { "hp": "体力", "attack": "攻撃", "speed": "速さ", "jump": "跳躍", "quick": "技の速さ" }


func label(b: Fighter, skill: StringName, star := 0) -> String:
	if Skills.kind(skill) == Skills.ARM:
		return Arms.title(b.gear.type, skill, star)
	return Skills.title(skill, star)


func about(skill: StringName) -> String:
	if Skills.kind(skill) == Skills.ARM:
		return Arms.compare(Arms.make(me.gear.type, &"arm_std", 0), skill, 0)
	return Skills.HUNT[skill].text


## 武器の玉は、見る人の武器種の絵になる。軽い武器は小さく、重い武器と長い武器は大きく描く
func icon_of(b: Fighter, skill: StringName) -> Array:
	if Skills.kind(skill) != Skills.ARM or b.gear.type == &"sword":
		return [skill, 1.0]
	return [&"hammer" if b.gear.type == &"mallet" else &"bow", { &"arm_std": 1.0, &"arm_heavy": 1.3, &"arm_light": 0.75, &"arm_long": 1.15 }[skill]]


## スキルは仕事ごとの色、武器は橙
func color_of(skill: StringName) -> Color:
	return Skills.ROLE_COLORS[Skills.HUNT[skill].role] if Skills.HUNT.has(skill) else Skills.color(skill)


## 持ち物とかけらを、実際の強さに反映する。攻撃のかけらは fighter.gd の attack_rate が計算する
func refit(b: Fighter) -> void:
	var l: Dictionary = Arms.LOOKS[b.look]
	var before := b.gear
	b.gear = Arms.make(b.gear.type, b.hands[0], b.star(b.hands[0]))
	b.max_hp = l.hp + SHARDS.hp * b.shards.hp
	b.haste = HASTE
	b.fast = Mover.RUN * TEMPO * l.speed * b.gear.light * (1.0 + SHARDS.speed * b.shards.speed)
	b.spring = l.leap * (1.0 + SHARDS.jump * b.shards.jump)
	b.quick = 1.0 + SHARDS.quick * b.shards.quick
	if before.variant != b.gear.variant:
		b.arrows = b.gear.risk if b.reload <= 0 else 0


func take_shard(b: Fighter, stat: String) -> void:
	if b.shards[stat] < SHARD_MOST:
		super(b, stat)


# ---- 迷宮に物を置く ----

func _fill_maze() -> void:
	var home := PackedInt32Array()
	for r in world.starts:
		home.append(world.spots[r][0])
	_walk = scout.distances(home)
	orbs.clear()
	coins.clear()
	shards.clear()
	chests.clear()
	_place_treasures()
	for r in world.starts: # 始まりの部屋に、スキルを1つ
		_drop_orb(spot(r), _next_gear(true))
	_wake_bosses()
	_add_mobs()
	var rooms := Array(open_rooms) + Array(world.pockets) + Array(world.secrets)
	for r in _spread(rooms, players.size() * 2 + 6, Array(world.starts)):
		_place_chest(r, false)
	for i in players.size() * 5 + 6:
		var r: int = rooms[random.randi() % rooms.size()]
		if not world.spots[r].is_empty():
			_drop_shard(spot(r), shard_names().keys()[random.randi() % 5])


func next_skill() -> StringName:
	return _next_gear()


## 歩いて行けるマスだけから選ぶ
func spot(room: int) -> int:
	var cell := super(room)
	if _walk.has(cell):
		return cell
	for c in world.spots[room]:
		if _walk.has(c) and world.tile[c] != Maze.Tile.VINE:
			return c
	return cell


## 互いに離れた部屋を count 個選ぶ
func _spread(list: Array, count: int, used: Array) -> Array:
	var out := []
	var rest := list.filter(func(r: int) -> bool: return not r in used and Array(world.spots[r]).any(func(c: int) -> bool: return _walk.has(c)))
	var near := used.duplicate()
	while out.size() < count and not rest.is_empty():
		var best := -1
		var score := -1.0
		for r: int in rest:
			var least := 200.0
			for u: int in near:
				least = minf(least, world.room_middle(u).distance_to(world.room_middle(r)))
			least *= random.randf_range(0.7, 1.3)
			if least > score:
				score = least
				best = r
		rest.erase(best)
		near.append(best)
		out.append(best)
	return out


func _place_treasures() -> void:
	var avoid := Array(world.starts)
	for lair in _lairs:
		avoid.append(lair.room)
	while treasures.size() < total():
		treasures.append({ at = At.LATER, x = 0.0, y = 0.0, cell = -1, room = -1, by = null, lock = 0, seen = {}, open = false, hint = Vector2.ZERO })
	var pool := treasures.filter(func(t: Dictionary) -> bool: return t.at != At.HELD)
	for t: Dictionary in pool:
		t.at = At.LATER
	# これからのラウンドとイベントの分を残して、あとは全部置く。前のラウンドで見つからなかった分も、ここに入る
	var later := rounds - round_now
	var count := maxi(0, pool.size() - (later + 1) * HuntEvents.per_round(self) - later * at_start())
	var hidden := Array(world.secrets) + Array(world.pockets)
	var fair := func(r: int) -> bool: return not world.spots[r].is_empty() and _walk.get(world.spots[r][0], 0.0) >= FROM_START
	var rooms := _spread(hidden.filter(fair), count / 2, avoid)
	rooms += _spread(Array(open_rooms).filter(fair), count - rooms.size(), avoid + rooms)
	rooms += _spread(Array(open_rooms), count - rooms.size(), avoid + rooms) # 遠い部屋が足りない地図
	for i in rooms.size():
		var t: Dictionary = pool[i]
		put_treasure(t, spot(rooms[i]))
		t.seen = {}
		t.open = false
		t.hint = Vector2(t.x, t.y) + Vector2.from_angle(random.randf() * TAU) * random.randf_range(2.0, HINT * 0.75)


func put_treasure(t: Dictionary, cell: int, lock := 0) -> void:
	var at := _feet_at(cell)
	t.at = At.FLOOR
	t.by = null
	t.x = at.x
	t.y = at.y
	t.cell = cell
	t.room = world.room[cell]
	t.lock = lock


func _add_mobs() -> void:
	var count := mobs.filter(func(m: Fighter) -> bool: return m.kind == Fighter.Kind.MOB).size()
	for i in open_rooms.size() / 2 - count:
		var r := open_rooms[random.randi() % open_rooms.size()]
		if not players.any(func(p: Fighter) -> bool: return p.pos.distance_to(world.room_middle(r)) < 32.0): # 目の前に湧かないように
			var b := _make_mob(r)
			mobs.append(b)
			bodies.append(b)


# ---- 落とし物 ----

## 袋から引くので、同じものが続きにくい。武器とスキルは、だいたい4対6
func _next_gear(only_skill := false) -> StringName:
	if _bag.is_empty():
		_bag.assign(Skills.HUNT.keys() + [&"arm_heavy", &"arm_light", &"arm_long", &"arm_heavy", &"arm_light", &"arm_long"])
		shuffle(_bag)
	for i in range(_bag.size() - 1, -1, -1):
		if not only_skill or Skills.HUNT.has(_bag[i]):
			return _bag.pop_at(i)
	_bag.clear()
	return _next_gear(only_skill)


## コインを、いくつかに分けてばらまく
func scatter(cell: int, value: int, pieces: int) -> void:
	var near := _cells_beside(cell)
	for i in pieces:
		drop_coin(near[i % near.size()], value / pieces + (value % pieces if i == 0 else 0))


func _open_chest(b: Fighter, c: Dictionary) -> void:
	earn(b, COINS_CHEST)
	_drop_orb(c.cell, c.skill, c.get("star", 0), 45)
	_drop_shard(_cells_beside(c.cell)[0], shard_names().keys()[random.randi() % 5])
	tell(&"chest", c.x, c.y, { body = b, chest = c, value = COINS_CHEST })


func _on_down(b: Fighter, from: Fighter) -> void:
	var by := from if from != null and from.is_player() and from != b else null
	if by and by.has_perk(&"finish"):
		_refresh_skills(by)
		tell(&"perk_on", by.x, by.y, { body = by, perk = &"finish" })
	if phase == Phase.BRAWL and rule != &"brawl" and b.gift != &"double":
		if by:
			by.kills += 1
		Contest.down(self, b, by)
		return
	if phase != Phase.EXPLORE:
		super(b, from)
		return
	tell(&"down", b.x, b.y, { body = b, from = by })
	if b.is_player():
		b.dead = RESPAWN
		b.act = &""
		b.flight = {}
		b.aims.clear()
		b.dark = 0
		b.armor = 0
		b.mind = Cpu.Mind.new()
		if by:
			by.kills += 1
		_lose_gift(b, by)
		_lose_treasure(b, by)
		return
	var cell := _floor_under(b)
	if by and by.hp > 0.0:
		by.hp = minf(by.max_hp, by.hp + 12.0)
	if not b.is_big():
		scatter(cell, COINS_MOB, 1)
		if random.randf() < SHARD_CHANCE_MOB:
			_drop_shard(cell, shard_names().keys()[random.randi() % 5])
		return
	stats.bosses += 1
	stop = maxi(stop, 12)
	tell(&"boss_down", b.x, b.y - 1.2, { body = b, from = from })
	news("%sが%sを倒した" % [by.name if by else "誰か", b.name])
	scatter(cell, COINS_KING if b.boss.king else COINS_BOSS, 6)
	_drop_orb(cell, _next_gear(), 1, 45)
	var beside := _cells_beside(cell)
	for i in 4 if b.boss.king else 2:
		_drop_shard(beside[random.randi() % beside.size()], shard_names().keys()[random.randi() % 5])
	if b.boss.king:
		var near := _cells_beside(cell)
		for t in treasures:
			if t.at == At.KING:
				put_treasure(t, near[random.randi() % near.size()], 50)
				t.open = true
		if happening.get("kind", &"") == &"king":
			happening = {}


## 倒されると、宝を1つ落とす（「欲張り」と「狙われる王者」は、もう1つ）。コインは半分落とす。
## 復活してすぐは宝を落とさない。武器・スキル・パッシブは減らない
func _lose_treasure(b: Fighter, by: Fighter) -> void:
	var cell := _reachable(b.safe_cell)
	var coins_lost := b.coins / 2
	if coins_lost > 0:
		b.coins -= coins_lost
		scatter(cell, coins_lost, mini(5, coins_lost))
	var held := treasures.filter(func(t: Dictionary) -> bool: return t.by == b)
	var count := 1 + (1 if b.has_perk(&"greed") else 0)
	if happening.get("kind", &"") == &"bounty" and not happening.soon and happening.who == b:
		count += 1
		if by:
			earn(by, HuntEvents.BOUNTY)
			tell(&"bounty", b.x, b.y, { from = by, body = b })
		happening = {}
	count = 0 if b.guarded > 0 else mini(count, held.size())
	var near := _cells_beside(cell)
	for i in count:
		put_treasure(held[i], cell if i == 0 else near[random.randi() % near.size()], 40)
		held[i].open = true
	b.treasures -= count
	stats.steals += count
	news("%s。宝が%d個床に落ちた" % ["%sが%sを倒した" % [by.name, b.name] if by else "%sが倒れた" % b.name, count])
	if by or count > 0:
		tell(&"beat", b.x, b.y, { from = by, body = b, dropped = count > 0 })


## 二段ジャンプでしか届かない所には落とさない
func _reachable(cell: int) -> int:
	if world.links.has(cell) and world.tile[cell] != Maze.Tile.ROCK:
		return cell
	var room := world.room[cell]
	var list := Array(world.spots[room]) if room >= 0 else []
	if list.is_empty():
		list = Array(world.links.keys())
	var at := world.center(cell)
	return list.reduce(func(p: int, q: int) -> int: return p if world.center(p).distance_to(at) <= world.center(q).distance_to(at) else q)


func _revive(b: Fighter) -> void:
	super(b)
	b.guarded = SAFE_AFTER


# ---- 拾う。武器とスキルは、見比べて替えるか選ぶ ----

func _take(b: Fighter, o: Dictionary) -> bool:
	var before := b.gear
	if b.has(o.skill): # 同じものは強化になる
		if b.star(o.skill) >= Skills.MAX_STAR:
			return false
		b.add_star(o.skill, maxi(1, o.star))
	elif Skills.kind(o.skill) != Skills.ARM and _free_slot(b) > 0:
		b.hands[_free_slot(b)] = o.skill
		b.stars[o.skill] = o.star
	else:
		return false
	refit(b)
	_say_change(b, before)
	_got(b, o)
	return true


func _free_slot(b: Fighter) -> int:
	for i in range(1, SKILL_SLOTS + 1):
		if b.hands[i] == &"":
			return i
	return -1


## 武器の何が変わったかを、文字で出す
func _say_change(b: Fighter, before: Arms.Gear) -> void:
	var text := Arms.differ(before, b.gear)
	if text != "性能は同じ":
		tell(&"change", b.x, b.y, { body = b, text = text })


func swap(b: Fighter, slot: int) -> bool:
	var o := b.on_orb
	if o.is_empty() or b.act != &"":
		return false
	if Skills.kind(o.skill) == Skills.ARM and slot != 0 or Skills.kind(o.skill) != Skills.ARM and (slot < 1 or slot > SKILL_SLOTS):
		return false
	if not b.is_cpu and players.any(func(p: Fighter) -> bool: return p != b and p.hp > 0.0 and p.distance_to(b) < 5.0): # 戦っている最中は、攻撃を優先する
		return false
	var before := b.gear
	var old := b.hands[slot]
	var star := b.star(old)
	b.stars.erase(old)
	b.hands[slot] = o.skill
	b.stars[o.skill] = o.star
	refit(b)
	_say_change(b, before)
	b.on_orb = {}
	_got(b, o)
	_drop_orb(o.cell, old, star, 60)
	return true


# ---- 技を出す ----

func use(b: Fighter, want: StringName) -> bool:
	match want:
		&"h0": return _use_arm(b)
		&"h1", &"h2":
			var skill := b.hands[1 if want == &"h1" else 2]
			if skill == &"" or not begin(b, skill):
				return false
			_cast(b)
			_used_skill(b)
			return true
		&"h4": Special.press(self, b)
		&"hook", &"dash": return begin(b, want)
	return false


func _use_arm(b: Fighter) -> bool:
	if b.gear.type == &"bow" and (b.reload > 0 or b.arrows <= 0) or not begin(b, b.gear.act):
		return false
	b.sneaking = b.since_attack >= Perks.SNEAK_WAIT
	b.since_attack = 0
	if b.dashed > 0 and b.has_perk(&"gust"):
		b.dashed = 0
		var s := fire_shot(b, &"gust", b.pos + Vector2(b.face * 0.6, 0), Vector2(b.face * 24.0, 0), Perks.GUST_DAMAGE, 24)
		s.strong = true
		tell(&"perk_on", b.x, b.y, { body = b, perk = &"gust" })
	return true


func _used_skill(b: Fighter) -> void:
	if b.has_perk(&"tail"):
		b.tail = Perks.TAIL
	if b.has_perk(&"ward"):
		b.shield = maxf(b.shield, Perks.WARD)
		b.shield_left = maxi(b.shield_left, 180)


## 動きのないスキルは、その場で効く
func _cast(b: Fighter) -> void:
	match b.act:
		&"shield":
			b.shield = SHIELD * (1.0 + 0.2 * b.star(&"shield"))
			b.shield_left = 240
		&"wind": b.wind = roundi(240 * (1.0 + 0.2 * b.star(&"wind")))
		&"wall": _raise_wall(b)
		&"decoy": _place_decoy(b)
		_: return
	b.act = &""


## 目の前に、高さ4マスの石の壁。人や宝のあるマスは避ける
func _raise_wall(b: Fighter) -> void:
	var w := maze.width
	var foot := maze.cell_at(b.x + b.face * 1.6, b.y)
	var cells := PackedInt32Array()
	for up in range(-1, 4):
		var c := foot - up * w
		if c < 0 or c >= maze.solid.size() or maze.solid[c] == 1 or maze.crawl[c] == 1 or maze.room[c] < 0:
			continue
		var area := Rect2(c % w, c / w, 1, 1)
		if not bodies.any(func(o: Fighter) -> bool: return o.hp > 0.0 and o.box().grow(0.1).intersects(area)):
			cells.append(c)
	var z := _add_zone(&"wall", b.x + b.face * 1.6, b.y, b, WALL_TIME)
	z.cells = cells
	for c in cells:
		maze.solid[c] = 1


func _drop_wall(z: Zone) -> void:
	for c in z.cells:
		maze.solid[c] = 1 if maze.tile[c] == Maze.Tile.ROCK or maze.shut[c] == 1 else 0
	z.cells.clear()


func _place_decoy(b: Fighter) -> void:
	var cell := maze.cell_at(b.x, b.y)
	for i in 8:
		if maze.can_stand(cell):
			break
		cell += maze.width
	var at := maze.center(cell)
	for z in zones:
		if z.kind == &"decoy" and z.by == b:
			z.life = 0
	_add_zone(&"decoy", at.x, at.y + 0.05, b, DECOY_TIME)


func _tick_zone(z: Zone) -> void:
	match z.kind:
		&"wall":
			z.life -= 1
			z.age += 1
			if z.life <= 0:
				tell(&"crumble", z.x, z.y)
				_drop_wall(z)
			return
		&"decoy":
			z.life -= 1
			z.age += 1
			if z.life <= 0 or z.age < 30:
				return
			for o in players:
				if o != z.by and o.hp > 0.0 and o.is_near(Vector2(z.x, z.y), 1.0):
					z.life = 0
					var bomb := Lob.new()
					bomb.kind = &"decoy"
					bomb.x = z.x
					bomb.y = z.y
					bomb.by = z.by
					tell(&"fooled", z.x, z.y, { body = o, from = z.by })
					_explode(bomb)
					return
			return
		&"gravity":
			for o in bodies:
				if are_enemies(z.by, o) and not o.is_big() and o.is_near(Vector2(z.x, z.y), PULL_REACH):
					o.caught = 12
					if not o in z.touched:
						z.touched.append(o)
						_skill_landed(z.by, o)
	_zone_hit = true
	super(z)
	_zone_hit = false


## 爆弾は「どかす」スキルなので、威力の代わりに大きく吹き飛ばす。偽の宝は痛い
func _explode(q: Lob) -> void:
	if q.kind != &"decoy":
		_zone_hit = true
		super(q)
		_zone_hit = false
		return
	tell(&"boom", q.x, q.y)
	feel(q.x, q.y, 4, 13.0)
	_zone_hit = true
	for b in bodies.duplicate():
		if are_enemies(q.by, b) and b.is_near(Vector2(q.x, q.y), 2.4):
			hit(q.by, b, DECOY_DAMAGE * q.by.power(&"decoy"), 12.0 if b.x >= q.x else -12.0)
	_zone_hit = false


## 氷。モードBでは動けなくならず、動きが鈍る
func _chill(o: Fighter) -> void:
	o.slow = maxi(o.slow, 150)
	o.thaw = 60
	tell(&"freeze", o.x, o.y)


# ---- 武器の動き。攻める剣、読む槌、離す弓 ----

func _perform(b: Fighter) -> Hold:
	if b.gear == null or not b.act in [&"slash", &"hammer", &"bow", &"special"]:
		return super(b)
	var t := b.act_time
	b.act_time += 1
	match b.act:
		&"slash": return _sword(b, t)
		&"hammer": return _mallet(b, t)
		&"bow": return _bow(b, t)
	Special.fly(self, b)
	return Hold.FLOAT


## 続けて振ると、3振り目が大振りで強い。3振り目を外すと、少しの間動けない
func _sword(b: Fighter, t: int) -> Hold:
	if t == 0:
		b.chain = (b.chain + 1) % 3 if b.chain_left > 0 else 0
		b.struck.clear()
		if b.chain == 2:
			tell(&"windup", b.x, b.y, { body = b })
	if b.chain < 2:
		if t == 3:
			_swing(b, 2.0 * b.gear.reach, 6.0, 3.0, false)
		if t > 11:
			b.act = &""
			b.chain_left = 26
		return Hold.NONE
	if t == 12:
		_swing(b, 2.7 * b.gear.reach, 17.0, 13.0, true)
	if t <= 20:
		return Hold.NONE
	return _recover(b, t, 20)


## ためてから重い一撃。当たればすぐ動け、外すと大きな隙
func _mallet(b: Fighter, t: int) -> Hold:
	if t == 0:
		b.struck.clear()
	if t == 24:
		_swing(b, 3.0 * b.gear.reach, 32.0, 17.0, true)
		tell(&"slam", b.x + b.face * 1.8 * b.gear.reach, b.y + 0.4)
		feel(b.x, b.y, 0, 7.0)
	if t <= 33:
		return Hold.LOCK if b.on_ground else Hold.NONE
	return _recover(b, t, 33)


## 外したときの隙。誰かに当たっていれば（立て直しが効いていれば）すぐ終わる
func _recover(b: Fighter, t: int, from: int) -> Hold:
	if not b.struck.is_empty() or b.steady > 0 or t - from > b.gear.risk * b.pace():
		b.act = &""
		b.chain_left = 0
		return Hold.NONE
	return Hold.LOCK if b.on_ground else Hold.NONE


## 矢には限りがある。最後の1本は強い
func _bow(b: Fighter, t: int) -> Hold:
	if t == 6:
		var last := b.arrows <= 1
		var s := _shoot(b, &"arrow", aim(b, 24.0 * b.gear.reach), 30.0 * b.gear.reach, 10.0 * b.gear.power * (1.8 if last else 1.0), 60)
		s.strong = last
		b.arrows -= 1
		b.lull = 0
		if b.arrows <= 0:
			b.reload = Arms.RELOAD
		_quake(b)
	_end_after(b, t, 13)
	return Hold.NONE


func _swing(b: Fighter, reach: float, damage: float, push: float, strong: bool) -> void:
	var area := Rect2(b.x - 0.3 if b.face > 0 else b.x - reach, b.y - (1.8 if b.act == &"hammer" else 1.1), reach + 0.3, 2.5 if b.act == &"hammer" else 1.8)
	_strong = strong
	strike_area(b, area, damage, push, b.struck)
	_strong = false
	if b.act == &"slash":
		tell(&"arc", b.x, b.y, { face = b.face, reach = reach - 0.2, flip = b.chain == 1, body = b, big = strong })
	_quake(b)


## 光の巨人の間は、振るたびに衝撃波が部屋の端まで走る。跳べばかわせる
func _quake(b: Fighter) -> void:
	if b.armor <= 0 or b.quake_wait > 0:
		return
	b.quake_wait = 26
	for dir: float in [-1.0, 1.0]:
		fire_shot(b, &"quake", Vector2(b.x + dir, b.y + 0.1), Vector2(dir * 26.0, 0), Special.QUAKE_DAMAGE, 90)
	tell(&"quake", b.x, b.y + 0.4)
	feel(b.x, b.y, 0, 9.0)


# ---- 当たったとき。パッシブはここで効く ----

func hit(from: Fighter, to: Fighter, damage: float, push: float, shot: Shot = null) -> Hit:
	if to.invincible > 0 and to.act == &"dash" and to.has_perk(&"dodge") and to.dashed > 0:
		to.dashed = 0 # 1回のステップで1つだけ
		_refresh_one(to)
	if from.gear == null:
		return super(from, to, damage, push, shot)
	var how := _source(from, shot)
	var strong := _strong or shot != null and shot.strong
	if how == From.ARM:
		var rate := 1.0
		if from.has_perk(&"chase") and (to.slow > 0 or to.stun > 12 or to.caught > 0):
			rate *= Perks.CHASE
		if from.riposte > 0:
			rate *= Perks.RIPOSTE
		if from.sneaking and from.has_perk(&"sneak"):
			rate *= Perks.SNEAK
		if from.dark > 0:
			rate *= 1.6
		damage *= minf(rate, 2.2)
	if from.has_perk(&"greed"):
		damage *= 1.0 + Perks.GREED * from.treasures
	if _zone_hit and shot == null and damage < 20.0 and absf(push) >= 14.0: # 爆弾
		push *= 1.9
	var result := super(from, to, damage, push, shot)
	if result != Hit.DONE:
		return result
	if _zone_hit and shot == null and absf(push) > 20.0 and not to.is_big():
		to.vy = -14.0
		to.on_ground = false
		to.stun = maxi(to.stun, 26)
	if how == From.ARM:
		from.riposte = 0
		_arm_landed(from, to)
	elif how == From.SKILL:
		_skill_landed(from, to)
	if strong:
		_strong_landed(from, to)
	return result


## スペシャルのダメージ。パッシブのきっかけにはならない
func strike_special(from: Fighter, to: Fighter, damage: float, push: float) -> void:
	if to.invincible <= 0 and to.hp > 0.0:
		wound(to, damage, push, from)


func _source(from: Fighter, shot: Shot) -> From:
	if shot:
		return From.ARM if shot.kind == &"arrow" else From.SKILL if Skills.HUNT.has(shot.kind) else From.OTHER
	if _zone_hit or from.act == &"thunder":
		return From.SKILL
	return From.ARM if from.act == from.gear.act else From.OTHER


func _arm_landed(from: Fighter, to: Fighter) -> void:
	if not from.has_perk(&"spark"):
		return
	from.embers += Perks.SPARK_BURNING if to.burn > 0 else 1.0
	if from.embers < Perks.SPARK_COUNT:
		return
	from.embers = 0.0
	tell(&"perk_on", to.x, to.y, { body = from, perk = &"spark" })
	tell(&"boom", to.x, to.y, { small = true })
	for o in bodies.duplicate():
		if are_enemies(from, o) and o.is_near(to.pos, 2.2):
			wound(o, Perks.SPARK_DAMAGE, 0.0, from)


func _skill_landed(from: Fighter, to: Fighter) -> void:
	if from.has_perk(&"steady"):
		from.steady = Perks.STEADY
		from.reload = 0
		if from.gear.type == &"bow":
			from.arrows = from.gear.risk
		tell(&"perk_on", from.x, from.y, { body = from, perk = &"steady" })
	if from.has_perk(&"ember"):
		to.burn = maxi(to.burn, 180)
		to.burn_by = from


func _strong_landed(from: Fighter, to: Fighter) -> void:
	if from.has_perk(&"drive"):
		for skill in from.hands.slice(1):
			if skill != &"":
				from.cooldown[skill] = maxi(0, from.cooldown.get(skill, 0) - Perks.DRIVE)
		tell(&"perk_on", from.x, from.y, { body = from, perk = &"drive" })
	if from.has_perk(&"echo"):
		to.slow = maxi(to.slow, Perks.ECHO)


func _refresh_skills(b: Fighter) -> void:
	for skill in b.hands.slice(1):
		b.cooldown[skill] = 0


## 待ち時間が一番長く残っているスキルを、すぐ使えるようにする
func _refresh_one(b: Fighter) -> void:
	var best := &""
	for skill in b.hands.slice(1):
		if skill != &"" and b.cooldown.get(skill, 0) > b.cooldown.get(best, 0):
			best = skill
	if best != &"":
		b.cooldown[best] = 0
		tell(&"perk_on", b.x, b.y, { body = b, perk = &"dodge" })


func wound(b: Fighter, damage: float, push: float, from: Fighter) -> void:
	if b.gear:
		if b.has_perk(&"keeper") and b.treasures > 0:
			damage *= Perks.KEEPER
		if b.armor > 0:
			damage *= 0.5
		if from and from.is_player():
			damage = minf(damage, ONE_HIT / from.attack_rate())
		if b.has_perk(&"riposte") and from:
			b.riposte = 300
	var before := b.hp
	super(b, damage, push, from)
	if b.hp > 0.0:
		Contest.hurt(self, b, before - b.hp)
	if b.armor > 0: # 鎧の間は、何を受けてもひるまない
		b.stun = 0
		b.push = 0.0
	if from and from.gear and b.kind != Fighter.Kind.MOB and phase == Phase.EXPLORE:
		from.gauge = minf(1.0, from.gauge + (before - b.hp) * Special.PER_DAMAGE)


## 暗闇にいるネロは、近づくまで狙えない
func nearest(b: Fighter) -> Fighter:
	var best: Fighter = null
	for o in bodies:
		if are_enemies(b, o) and (o.dark <= 0 or b.distance_to(o) < 3.0) and (best == null or b.distance_to(o) < b.distance_to(best)):
			best = o
	return best


## 今、明かりを消している人
func darkened_by() -> Fighter:
	for b in players:
		if b.dark > 0 and b.hp > 0.0:
			return b
	return null


# ---- 1コマ進める ----

func _tick_body(b: Fighter, keys: Mover.Keys) -> void:
	b.slow = maxi(0, b.slow - 1)
	b.caught = maxi(0, b.caught - 1)
	if b.gear == null or b.hp <= 0.0:
		super(b, keys)
		if b.is_player() and phase == Phase.BRAWL and rule != &"brawl":
			b.dead -= 1
			if b.dead <= 0:
				Contest.revive(self, b)
		return
	_tick_effects(b)
	if not b.aims.is_empty() and not b.is_cpu: # 地図で行き先を選んでいる
		Special.aim(b, keys)
		var pressed := keys.skill
		var dir := keys.dir
		keys.clear()
		if pressed == &"h4":
			Special.press(self, b)
		super(b, keys)
		b.lean = dir
		return
	super(b, keys)
	if b.is_cpu:
		_hurry(b)
	if b.dark > 0:
		Special.rob(self, b)


## 道をたどっているCPUを、人と同じだけ速く進める。
## 行ける場所の表は元の速さ（Mover.RUN）で調べてあり、速く走ると着地する所がずれる。
## そこで走る速さは変えず、同じ動きを早回しする。こうすると、地図も表も作り直さずに済む
func _hurry(b: Fighter) -> void:
	var a := b.mind
	if not a.tracing or b.stun > 0 or b.act != &"" or b.hp <= 0.0 or not b.flight.is_empty() or b.crawling or b.on_vine:
		a.ahead = 0.0
		return
	a.ahead += clampf(b.run_now() / Mover.RUN - 1.0, 0.0, 1.5)
	while a.ahead >= 1.0:
		a.ahead -= 1.0
		var k := Cpu.think(self, b)
		if not a.tracing or k.skill != &"" or b.crawling or b.on_vine:
			return # 戦いや技に移るなら、次のコマから普通に動く
		b.lean = k.dir
		b.low = k.down
		if k.dir != 0:
			b.face = k.dir
		b.step(k)


func _tick_effects(b: Fighter) -> void:
	for one: StringName in [&"guarded", &"chain_left", &"wind", &"steady", &"riposte", &"dashed", &"tail", &"armor", &"quake_wait", &"dark", &"shield_left"]:
		var left: int = b.get(one)
		if left > 0:
			b.set(one, left - 1)
	if b.act == &"dash" and b.act_time == 1:
		b.dashed = 34
	if b.shield_left == 0:
		b.shield = 0.0
	b.since_attack += 1
	if b.gear.type == &"bow":
		_tick_arrows(b)
	if phase == Phase.EXPLORE:
		Special.fill(self, b)
	if not b.is_cpu: # CPUは、道をたどる間だけ元の速さに戻すので、cpu.gd で決める
		b.run = b.run_now()
		b.leap = b.leap_now(b.spring)


## 撃ち切ると、全部戻るまで撃てない。撃つのをやめていると、1本ずつ戻る
func _tick_arrows(b: Fighter) -> void:
	if b.reload > 0:
		b.reload -= 1
		if b.reload == 0:
			b.arrows = b.gear.risk
			tell(&"loaded", b.x, b.y, { body = b })
		return
	b.lull += 1
	if b.arrows < b.gear.risk and b.lull >= Arms.LULL and (b.lull - Arms.LULL) % Arms.REGAIN == 0:
		b.arrows += 1


func _tick_explore() -> void:
	HuntEvents.tick(self)
	Special.tick_rains(self)
	_tick_treasures()
	_collect()
	bodies.assign(bodies.filter(func(b: Fighter) -> bool: return b.is_player() or b.hp > 0.0))
	mobs.assign(mobs.filter(func(b: Fighter) -> bool: return b.hp > 0.0))
	for o in orbs:
		o.lock = maxi(0, o.lock - 1)
	if frame % 30 == 0:
		_count_meets()
	if frame % 480 == 0:
		_add_mobs()
	if left <= 0:
		_to_hall()


func brawl_frames() -> int:
	return Contest.RULES[rule].seconds * 60


func _tick_brawl() -> void:
	Special.tick_rains(self)
	if rule == &"brawl":
		super()
		return
	Happening.tick_storms(self)
	Contest.tick(self)


## 試合へ。最後の試合だけ、スペシャルを全員が使える
func _to_hall() -> void:
	_drop_walls()
	rains.clear()
	stars.clear()
	for b in players:
		b.burden = 1.0
	super()
	if round_now == rounds:
		for b in players:
			b.gauge = 1.0
	Contest.enter(self)


func _drop_walls() -> void:
	for z in zones:
		_drop_wall(z)


func _tick_treasures() -> void:
	for t in treasures:
		if t.at != At.FLOOR:
			continue
		t.lock = maxi(0, t.lock - 1)
		for b in players:
			if t.lock <= 0 and b.hp > 0.0 and b.flight.is_empty() and b.is_near(Vector2(t.x, t.y), 1.0):
				_hold(b, t)
				break
	if frame % 6 == 0:
		for b in players:
			if b.hp > 0.0:
				_look(b)


func _hold(b: Fighter, t: Dictionary) -> void:
	t.at = At.HELD
	t.by = b
	b.treasures += 1
	b.kept = maxi(b.kept, b.treasures)
	news("%sが宝を取った。残り%d個" % [b.name, remaining()])
	tell(&"treasure", t.x, t.y, { body = b, count = b.treasures })
	if b.treasures == SHOWN_FROM:
		news("%sは宝を%d個持っている。居場所が全員に見える" % [b.name, SHOWN_FROM])


## まだ誰も持っていない宝の数（これから現れるものも含む）
func remaining() -> int:
	return treasures.filter(func(t: Dictionary) -> bool: return t.at != At.HELD).size()


## 部屋に入ると、その部屋の宝を「見た」ことになる
func _look(b: Fighter) -> void:
	var room := world.room[world.cell_at(b.x, b.y)]
	if room < 0:
		return
	b.visited[room] = true
	for t in treasures:
		if t.at == At.FLOOR and t.room == room and not t.seen.has(b.id):
			t.seen[b.id] = true
			tell(&"spotted", t.x, t.y, { body = b, treasure = t })


## その人が場所を知っている宝か
func knows(b: Fighter, t: Dictionary) -> bool:
	return t.at == At.FLOOR and (t.open or t.seen.has(b.id))


# ---- 試合と得点 ----

func _brawl_news() -> String:
	return "%s。%s" % [Contest.RULES[rule].name, Contest.RULES[rule].text]


func _finish_brawl() -> void:
	_drop_walls()
	var last := round_now == rounds
	if rule == &"brawl":
		places.assign(players.filter(func(b: Fighter) -> bool: return not b in _fallen) + _fallen)
	else:
		places.assign(Contest.order(self))
	for i in places.size():
		var b := places[i]
		b.gain = (LAST_PRIZES if last else PRIZES)[i]
		if rule != &"brawl" and b.tally == 0: # 旗も王冠も取れなかった
			b.gain = 0
		b.won += b.gain
	for b in players:
		b.points = b.treasures + b.won
	if last:
		ranking.assign(places)
		ranking.sort_custom(func(a: Fighter, b: Fighter) -> bool: # 同点なら、最後の試合で上だった人
			return a.points > b.points or a.points == b.points and places.find(a) < places.find(b))
		phase = Phase.END
	else:
		_open_shop()
	tell(&"over", 0, 0)


func dispose() -> void:
	for t in treasures:
		t.by = null
	rains.clear()
	stars.clear()
	crown.clear()
	for b in players:
		b.robbed.clear()
		b.aims.clear()
		b.flight = {}
	super()
