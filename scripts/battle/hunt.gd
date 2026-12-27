class_name Hunt
extends Match
## モードB「お宝集め」。探索1本（宝を探し、キャラを育てる）→ 決戦1回。宝の数と決戦の順位の合計で優勝が決まる。
## 戦いの計算はモードA（match.gd, battle.gd）と共通で、違うところだけをここに書く。

const MAGIC_SLOT := &"h1"
const ATTACK_SPELLS := [&"fire", &"ice", &"thunder"]
const SPELLS := [&"fire", &"ice", &"thunder", &"shield", &"counter", &"wind", &"seek"]
const HUNT_SHARDS := { "hp": "体力", "attack": "攻撃", "speed": "速さ", "jump": "跳躍", "quick": "技の早さ" }

# 宝
const TOTAL := 10
const BEHIND_GLASS := 4
const HIDDEN := 2
const LATER := [[0.78, &"treasure"], [0.60, &"treasure"], [0.42, &"king"], [0.24, &"treasure"]]  ## 途中で現れる宝 [残り時間の割合, 種類]
const SHOWN_FROM := 3          ## これ以上持つと、居場所が全員の地図に出る
const PRIZES := [4, 2, 1, 0]   ## 決戦の順位ごとの点
const SAFE_AFTER := 900        ## 復活してから宝を落とさないコマ

# 落とし物
const GEAR_CHANCE := 0.28      ## かけらでなく、武器か魔法が出る割合
const LOOT_MOB := 1
const LOOT_CHEST := 3
const LOOT_BOSS := 6
const LOOT_KING := 8
const BOSS_SLEEP := 60 * 150   ## 中ボスが復活するまでのコマ
const SHIELD := 40.0

enum At { LATER, FLOOR, HELD, KING }  ## 宝のありか: まだ、床、誰かが持っている、番人の王が持っている

var treasures: Array[Dictionary] = []  ## { at, x, y, cell, room, by, lock, seen={人の番号: 見た時刻}, open=全員に知らせた, window }
var windows: Array[Dictionary] = []    ## ガラス越しの場所（Windows の戻り値）
var _boss_wait := {}                   ## 中ボスの居場所の番号 → 復活までのコマ
var _choice := {}


func _setup(map: Maze, options: Dictionary) -> void:
	_choice = options
	super(map, options.merged({ rounds = 1 }, true))


## モードBには技で開く扉がないので、全部開けておき、行ける場所の表も作り直す
func _make_gates() -> void:
	var cells := PackedInt32Array()
	for p in world.passages:
		if p.kind in [Maze.CRACK, Maze.SEAL, Maze.TARGET]:
			world.set_shut(p.cells, false)
			cells.append_array(p.cells)
	scout.explore(scout.forget_near(cells))


func next_round() -> void:
	var looks := [0, 1, 2]
	var mine: int = _choice.get("look", 0)
	looks.erase(mine)
	shuffle(looks)
	looks.push_front(mine)
	looks.append(3)
	var types := Arms.TYPES.keys()
	for b in players:
		b.look = looks[b.id]
		var type: StringName = types[random.randi() % types.size()] if b.id > 0 else StringName(_choice.get("arm", "sword"))
		b.gear = Arms.make(type, &"arm_std", 0)
		b.hands.assign([&"arm_std", &"", &"", &"", &""])
	super()


func shard_names() -> Dictionary:
	return HUNT_SHARDS


func label(b: Fighter, skill: StringName, star := 0) -> String:
	if Skills.kind(skill) == Skills.ARM:
		return Arms.title(b.gear.type, skill, star)
	return Skills.title(skill, star)


## 武器の玉は、見る人の武器種の絵になる。軽い武器は小さく、重い武器と長い武器は大きく描く
func icon_of(b: Fighter, skill: StringName) -> Array:
	if Skills.kind(skill) != Skills.ARM or b.gear.type == &"sword":
		return [skill, 1.0]
	return [&"hammer" if b.gear.type == &"mallet" else &"bow", { &"arm_std": 1.0, &"arm_heavy": 1.3, &"arm_light": 0.75, &"arm_long": 1.15 }[skill]]


## 攻撃の魔法=赤、防御=青、支援=緑、武器=橙
func color_of(skill: StringName) -> Color:
	if skill in ATTACK_SPELLS:
		return Color("ff7a5c")
	return Skills.KIND_COLORS[Skills.GUARD] if skill == &"counter" else Skills.color(skill)


static func kind_name(skill: StringName) -> String:
	return "攻撃の魔法" if skill in ATTACK_SPELLS else "支援の魔法" if skill in [&"wind", &"seek"] else "武器" if Skills.kind(skill) == Skills.ARM else "防御の魔法"


func refit(b: Fighter) -> void:
	var l: Dictionary = Arms.LOOKS[b.look]
	b.gear = Arms.make(b.gear.type, b.hands[0], b.star(b.hands[0]))
	b.max_hp = l.hp + 8.0 * b.shards.hp
	b.fast = Mover.RUN * minf(1.5, l.speed * b.gear.light * (1.0 + 0.025 * b.shards.speed))
	b.spring = minf(1.25, l.leap * b.gear.leap * (1.0 + 0.02 * b.shards.jump))
	b.quick = minf(1.5, 1.0 + 0.04 * b.shards.quick)


# ---- 迷宮に物を置く ----

func _fill_maze() -> void:
	_place_treasures()
	for r in world.starts: # 始まりの部屋に、最初の魔法
		_drop_orb(spot(r), SPELLS[random.randi() % SPELLS.size()])
	_wake_bosses()
	_add_mobs()
	var taken := treasures.map(func(t: Dictionary) -> int: return t.room)
	var used := Array(world.starts) + taken
	var rooms := Array(world.pockets).filter(func(r: int) -> bool: return not r in taken)
	for i in players.size() * 3 + 2:
		var r := _far_room(used)
		if r >= 0:
			rooms.append(r)
	for r: int in rooms:
		_place_chest(r, false)


func _place_treasures() -> void:
	var avoid := Array(world.starts)
	for lair in _lairs:
		avoid.append(lair.room)
	windows = Windows.choose(world, BEHIND_GLASS, avoid, random)
	for w in windows:
		_new_treasure(w.cell).window = w
	# 隠す場所は、秘境、行き止まりの宝の部屋、ふつうの部屋の順に選ぶ
	var pockets := Array(world.pockets)
	shuffle(pockets)
	var rooms := Array(world.secrets) + pockets
	var ordinary := Array(open_rooms)
	var home := PackedInt32Array()
	for r in world.starts:
		home.append(world.spots[r][0])
	var far := Windows.distances(world, home)
	shuffle(ordinary)
	for r: int in rooms + ordinary:
		if treasures.size() >= BEHIND_GLASS + HIDDEN:
			break
		var near := treasures.any(func(t: Dictionary) -> bool: return t.room == r or world.room_middle(r).distance_to(world.center(t.cell)) < 25.0)
		var watched := windows.any(func(w: Dictionary) -> bool: return w.from == r)
		if near or watched or r in avoid or world.spots[r].is_empty() or far.get(world.spots[r][0], 0.0) < Windows.FROM_START:
			continue
		_new_treasure(spot(r))
	while treasures.size() < TOTAL:
		treasures.append({ at = At.LATER, x = 0.0, y = 0.0, cell = -1, room = -1, by = null, lock = 0, seen = {}, open = false, window = {} })


func _new_treasure(cell: int) -> Dictionary:
	var t := { at = At.FLOOR, by = null, lock = 0, seen = {}, open = false, window = {} }
	_put(t, cell)
	treasures.append(t)
	return t


func _put(t: Dictionary, cell: int) -> void:
	var at := _feet_at(cell)
	t.at = At.FLOOR
	t.by = null
	t.x = at.x
	t.y = at.y
	t.cell = cell
	t.room = world.room[cell]


func _add_mobs() -> void:
	var count := mobs.filter(func(m: Fighter) -> bool: return m.kind == Fighter.Kind.MOB).size()
	for i in open_rooms.size() / 2 - count:
		var r := open_rooms[random.randi() % open_rooms.size()]
		if not players.any(func(p: Fighter) -> bool: return p.pos.distance_to(world.room_middle(r)) < 32.0): # 目の前に湧かないように
			var b := _make_mob(r)
			mobs.append(b)
			bodies.append(b)


# ---- 落とし物。敵、宝箱、中ボスで中身は同じ。違うのは量だけ ----

func _drop_loot(cell: int, count: int, gears: int, star := 0) -> void:
	var near := _cells_beside(cell)
	var kinds := HUNT_SHARDS.keys()
	shuffle(kinds)
	for i in count:
		var at := near[i * (near.size() - 1) % near.size()] if count > 1 else cell
		if i < gears or count == 1 and random.randf() < GEAR_CHANCE:
			_drop_orb(at, _next_gear(), star, 45)
		else:
			_drop_shard(at, kinds[i % kinds.size()])


## 武器と魔法を半分ずつ。袋から引くので、同じものが続きにくい
func _next_gear() -> StringName:
	if _bag.is_empty():
		_bag.assign(SPELLS + [&"arm_heavy", &"arm_light", &"arm_long", &"arm_heavy", &"arm_light", &"arm_long"])
		shuffle(_bag)
	return _bag.pop_back()


func _open_chest(b: Fighter, c: Dictionary) -> void:
	_drop_loot(c.cell, LOOT_CHEST, 1)
	tell(&"chest", c.x, c.y, { body = b, chest = c, value = 0 })


func _on_down(b: Fighter, from: Fighter) -> void:
	if phase != Phase.EXPLORE:
		super(b, from)
		return
	tell(&"down", b.x, b.y, { body = b })
	var by := from if from != null and from.is_player() and from != b else null
	if b.is_player():
		b.dead = RESPAWN
		b.act = &""
		b.mind = Cpu.Mind.new()
		if by:
			by.kills += 1
		_lose_treasure(b, by)
		return
	var cell := _floor_under(b)
	if by and by.hp > 0.0:
		by.hp = minf(by.max_hp, by.hp + 12.0)
	if not b.is_big():
		_drop_loot(cell, LOOT_MOB, 0)
		return
	stats.bosses += 1
	stop = maxi(stop, 12)
	tell(&"boss_down", b.x, b.y - 1.2, { body = b, from = from })
	news("%sが%sを倒した" % [by.name if by else "誰か", b.name])
	if b.boss.king:
		for t in treasures:
			if t.at == At.KING:
				_put(t, cell)
				t.open = true
				t.lock = 50
		happening = {}
		_drop_loot(cell, LOOT_KING, 2, 1)
	else:
		_drop_loot(cell, LOOT_BOSS, 1, 1)


## 倒されると、宝を1つだけ床に落とす。復活してすぐは落とさない。かけらや武器は減らない
func _lose_treasure(b: Fighter, by: Fighter) -> void:
	var held := treasures.filter(func(t: Dictionary) -> bool: return t.by == b)
	var how := "%sが%sを倒した" % [by.name, b.name] if by else "%sが倒れた" % b.name
	if held.is_empty() or b.guarded > 0:
		news(how)
		if by:
			tell(&"beat", b.x, b.y, { from = by, body = b, dropped = false })
		return
	var cell := b.safe_cell
	if not world.links.has(cell): # 二段ジャンプでしか届かない所には落とさない
		var room := world.room[cell]
		var list := Array(world.spots[room]) if room >= 0 else []
		if list.is_empty():
			list = Array(world.links.keys())
		var at := world.center(cell)
		cell = list.reduce(func(p: int, q: int) -> int: return p if world.center(p).distance_to(at) <= world.center(q).distance_to(at) else q)
	var t: Dictionary = held[0]
	_put(t, cell)
	t.lock = 40
	t.open = true
	b.treasures -= 1
	stats.steals += 1
	news(how + "。宝が1つ床に落ちた")
	tell(&"beat", b.x, b.y, { from = by, body = b, dropped = true })


func _revive(b: Fighter) -> void:
	super(b)
	b.guarded = SAFE_AFTER


# ---- 拾う。武器と魔法は、見比べて替えるか選ぶ ----

func _take(b: Fighter, o: Dictionary) -> bool:
	if b.has(o.skill): # 同じものは強化になる
		if b.star(o.skill) >= Skills.MAX_STAR:
			return false
		b.add_star(o.skill, maxi(1, o.star))
	elif Skills.kind(o.skill) != Skills.ARM and b.hands[1] == &"":
		b.hands[1] = o.skill
		b.stars[o.skill] = o.star
	else:
		return false
	refit(b)
	_got(b, o)
	return true


func swap(b: Fighter, slot: int) -> bool:
	var o := b.on_orb
	if o.is_empty() or slot != (0 if Skills.kind(o.skill) == Skills.ARM else 1) or b.act != &"":
		return false
	if not b.is_cpu and players.any(func(p: Fighter) -> bool: return p != b and p.hp > 0.0 and p.distance_to(b) < 5.0): # 戦っている最中は、攻撃を優先する
		return false
	var old := b.hands[slot]
	var star := b.star(old)
	b.stars.erase(old)
	b.hands[slot] = o.skill
	b.stars[o.skill] = o.star
	refit(b)
	b.on_orb = {}
	_got(b, o)
	_drop_orb(o.cell, old, star, 60)
	return true


# ---- 技 ----

func use(b: Fighter, want: StringName) -> bool:
	match want:
		&"h0": return begin(b, b.gear.act)
		&"h1":
			if b.hands[1] == &"" or not begin(b, b.hands[1]):
				return false
			_cast(b)
			return true
		&"hook", &"dash": return begin(b, want)
	return false


## 動きのない魔法は、その場で効く
func _cast(b: Fighter) -> void:
	match b.act:
		&"shield":
			b.shield = SHIELD * b.power(&"shield")
			b.shield_left = 240
		&"wind": b.wind = roundi(360 * b.power(&"wind"))
		&"seek": b.focus = roundi(480 * b.power(&"seek"))
		_: return
	b.act = &""


## 氷。モードBでは動けなくならず、動きが鈍る
func _chill(o: Fighter) -> void:
	o.slow = 150
	o.thaw = 60
	tell(&"freeze", o.x, o.y)


## 雷は、モードAでは氷と組み合わせて使う技なので、単体で強くする
func hit(from: Fighter, to: Fighter, damage: float, push: float, shot: Shot = null) -> Hit:
	if from.act == &"thunder" and shot == null:
		damage *= 1.6
	return super(from, to, damage, push, shot)


## 探知した人が分かる、一番近い宝
func sought(b: Fighter) -> Dictionary:
	var best := {}
	if b.focus <= 0 or phase != Phase.EXPLORE:
		return best
	var least := INF
	for t in treasures:
		var d := b.pos.distance_to(Vector2(t.x, t.y))
		if t.at == At.FLOOR and d < least:
			least = d
			best = t
	return best


# ---- 1コマ進める ----

func _tick_body(b: Fighter, keys: Mover.Keys) -> void:
	if b.gear:
		b.guarded = maxi(0, b.guarded - 1)
		b.chain_left = maxi(0, b.chain_left - 1)
		b.wind = maxi(0, b.wind - 1)
		b.focus = maxi(0, b.focus - 1)
		b.shield_left = maxi(0, b.shield_left - 1)
		if b.shield_left == 0:
			b.shield = 0.0
		if not b.is_cpu: # CPUは、道をたどる間だけ元の速さに戻すので、cpu.gd で決める
			b.run = b.run_now()
			b.leap = b.leap_now(b.spring)
	b.slow = maxi(0, b.slow - 1)
	super(b, keys)


func _tick_explore() -> void:
	_tick_later()
	_tick_treasures()
	_collect()
	bodies.assign(bodies.filter(func(b: Fighter) -> bool: return b.is_player() or b.hp > 0.0))
	mobs.assign(mobs.filter(func(b: Fighter) -> bool: return b.hp > 0.0))
	for o in orbs:
		o.lock = maxi(0, o.lock - 1)
	if frame % 30 == 0:
		_count_meets()
	if frame % 600 == 0:
		_add_mobs()
	_tick_sleep()
	if left == 3600:
		news("あと1分で決戦")
	if left <= 0:
		_to_hall()


## 倒した中ボスは、しばらくすると復活する
func _tick_sleep() -> void:
	for i in _lairs.size():
		var lair := _lairs[i]
		if lair.body == null or lair.body.hp > 0.0:
			continue
		_boss_wait[i] = _boss_wait.get(i, BOSS_SLEEP) - 1
		if _boss_wait[i] <= 0 and not players.any(func(p: Fighter) -> bool: return world.room[world.cell_at(p.x, p.y)] == lair.room):
			_boss_wait.erase(i)
			_wake_one(lair)
			bodies.append(lair.body)


## 途中で現れる宝。20秒前に、場所を全員に知らせる
func _tick_later() -> void:
	var notice := mini(Happening.NOTICE, roundi(minutes * 400.0))
	for one: Array in LATER:
		if left == roundi(minutes * 3600.0 * one[0]) + notice:
			_announce(one[1], notice)
	if happening.is_empty() or not happening.soon:
		return
	happening.left -= 1
	if happening.left > 0:
		return
	happening.soon = false
	news(Happening.look(self, happening.kind).start)
	tell(&"happening", happening.x, happening.y, { soon = false, kind = happening.kind })
	var t: Dictionary = treasures.filter(func(o: Dictionary) -> bool: return o.at == At.LATER)[0]
	if happening.kind == &"king":
		happening.body = wake_king(happening.lane)
		t.at = At.KING
	else:
		_put(t, happening.cell)
		t.open = true
		happening = {}


func _announce(kind: StringName, notice: int) -> void:
	var h := { kind = kind, soon = true, left = notice, room = -1, cell = -1, x = 0.0, y = 0.0 }
	if kind == &"king":
		h.lane = spare_lane()
		h.room = h.lane.room
		h.x = (h.lane.left + h.lane.right + 1) / 2.0
		h.y = h.lane.y + 0.5
	else:
		h.room = Happening._fair_room(self)
		h.cell = spot(h.room)
		var at := world.center(h.cell)
		h.x = at.x
		h.y = at.y
	happening = h
	news("予告: " + Happening.look(self, kind).soon)
	tell(&"happening", h.x, h.y, { soon = true, kind = kind })


func _tick_treasures() -> void:
	for t in treasures:
		if t.at != At.FLOOR:
			continue
		t.lock = maxi(0, t.lock - 1)
		for b in players:
			if t.lock <= 0 and b.hp > 0.0 and b.is_near(Vector2(t.x, t.y), 1.0):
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


## 部屋に入るか、ガラスの前に来ると、その宝を「見た」ことになる
func _look(b: Fighter) -> void:
	var room := world.room[world.cell_at(b.x, b.y)]
	if room < 0:
		return
	b.visited[room] = true
	for t in treasures:
		if t.at != At.FLOOR or t.seen.has(b.id):
			continue
		var glass: bool = not t.window.is_empty() and t.window.cell == t.cell and t.window.from == room and b.pos.distance_to(Vector2(t.x, t.y)) < 13.0
		if t.room == room or glass:
			t.seen[b.id] = frame
			tell(&"spotted", t.x, t.y, { body = b, glass = glass and t.room != room, treasure = t })


## その人が場所を知っている宝か
func knows(b: Fighter, t: Dictionary) -> bool:
	return t.at == At.FLOOR and (t.open or t.seen.has(b.id))


# ---- 決戦と得点 ----

func _brawl_news() -> String:
	return "決戦。最後まで残れ"


func _finish_brawl() -> void:
	places.assign(players.filter(func(b: Fighter) -> bool: return b.hp > 0.0) + _fallen)
	for i in places.size():
		places[i].gain = PRIZES[i]
		places[i].points = places[i].treasures + PRIZES[i]
	ranking.assign(places)
	ranking.sort_custom(func(a: Fighter, b: Fighter) -> bool: # 同点なら、決戦で上だった人
		return a.points > b.points or a.points == b.points and places.find(a) < places.find(b))
	phase = Phase.END
	tell(&"over", 0, 0)


func dispose() -> void:
	for t in treasures:
		t.by = null
	super()
