class_name DiveRun
extends Hunt
## 遊べる街から「1回潜る」ときの決まり。探索 → 試合 → 買い物 を3回。3回目は、試合のあとそのまま街へ帰る。
## 戦い・宝・イベント・試合のルール・CPUの考え方は、モードB（hunt.gd）をそのまま使う。違うのは、
##   ・4人の強さはそろえる（見た目で強さを変えない）。必殺技も、今は全員が光の鎧
##   ・宝には種類と値段がある。試合の賞金はコインでもらい、買い物に使わなかった分は持って帰れる
##   ・旗取りは、探索とは別の、誰も知らない迷宮で走る
##   ・買い物は、パッシブを3つの中から1つだけ

const LENGTHS := [2.0, 2.5, 3.0]      ## 1回の探索の長さ（分）。穴のふちで選ぶ
const LENGTH_NAMES := ["2分", "2分30秒", "3分"]
const AT_START := 5            ## 探索の始めに置く宝。あとは、イベントのたびに1つ増える
const SPECIAL := 2             ## Arms.LOOKS の番号。光の鎧
const KINDS := [["cup", "金の杯", 80], ["gem", "赤い宝石", 60], ["vase", "古いつぼ", 40], ["orb", "青い玉", 100], ["crown", "王の冠", 130], ["gem", "赤い宝石", 60], ["cup", "金の杯", 80], ["vase", "古いつぼ", 40]]
const EVENTS: Array[StringName] = [&"king", &"rain", &"bounty", &"underdog", &"refill"] ## 「次の試合で使うアイテム」は、まだ出さない
const PRIZE_COINS := [40, 30, 20, 10]  ## 試合の賞金。最後の試合は2倍

var feats := { bosses = 0, steals = 0, chests = 0, kills = 0, mobs = 0, wins = 0 } ## 自分がやったこと。帰ってから、いちばんの活躍を選ぶ
var prizes := {}               ## 人の番号 → 直前の試合の賞金
var _other := {}               ## 使っていない方の迷宮 { world, scout, open_rooms, walk, visited }
var _paid := 0                 ## 賞金を払い終わったラウンド


## side は、旗取りで走る別の迷宮
static func start(map: Maze, number: int, skills: Array, side: Maze) -> DiveRun:
	var one := DiveRun.new()
	one._setup(map, { mode = "B", people = 4, minutes = LENGTHS[-1], seed = number, level = 0, bring = skills, laps = 3, look = SPECIAL, arm = "sword" })
	one._add_side(side)
	one.next_round()
	return one


## 旗取り用の迷宮も、本番の迷宮と同じように、行ける場所の表まで用意しておく
func _add_side(side: Maze) -> void:
	_other = { world = side, scout = Scout.new(side), open_rooms = PackedInt32Array(), walk = {}, visited = [{}, {}, {}, {}] }
	_other.scout.links = side.links
	_other.scout.moves = side.moves
	for i in side.rooms.size():
		if not (i in side.pockets or i in side.secrets or i in side.starts) and not side.spots[i].is_empty():
			_other.open_rooms.append(i)
	_change_world()
	_make_gates()
	_change_world()


## 今の迷宮と、もう片方を入れ替える
func _change_world() -> void:
	var now := { world = world, scout = scout, open_rooms = open_rooms, walk = _walk, visited = players.map(func(b: Fighter) -> Dictionary: return b.visited) }
	world = _other.world
	scout = _other.scout
	open_rooms = _other.open_rooms
	_walk = _other.walk
	for i in players.size():
		players[i].visited = _other.visited[i]
	_other = now


## 潜る直前に、選んだ長さに合わせる。迷宮は街を歩いている間に裏で組み終わっているので、一番長い時間で作っておき、
## 短くした分だけ出来事と、それと一緒に現れる宝を減らす
func set_minutes(much: float) -> void:
	minutes = much
	left = roundi(minutes * 3600.0)
	var count := HuntEvents.per_round(self)
	plan = plan.slice(0, count)
	for i in plan.size():
		plan[i].at = roundi(minutes * 3600.0 * (count - i) / (count + 1.0))
	var spare := treasures.size() - total()
	for t: Dictionary in treasures.filter(func(o: Dictionary) -> bool: return o.at == At.LATER).slice(0, spare):
		treasures.erase(t)


## 潜る直前に、街で選んだ武器とスキルを持つ。arm は「sword_std」のような、道具屋の名前
func set_kit(arm: String, skills: Array[StringName]) -> void:
	var part := arm.split("_")
	me.gear = Arms.make(StringName(part[0]), &"arm_std", 0)
	me.hands.assign([StringName("arm_" + part[1]), skills[0], skills[1], &"", &""])
	refit(me)
	me.hp = me.max_hp
	me.reload = 0
	me.arrows = me.gear.risk
	me.run = me.fast


func at_start() -> int:
	return AT_START


func event_kinds() -> Array:
	return EVENTS


func _choose_people() -> void:
	super()
	for b in players:
		b.look = SPECIAL


func refit(b: Fighter) -> void:
	super(b)
	var l: Dictionary = Arms.LOOKS[b.look]
	b.max_hp += 100.0 - l.hp
	b.fast /= l.speed
	b.spring /= l.leap


func _place_treasures() -> void:
	super()
	var order := range(KINDS.size())
	shuffle(order)
	for i in treasures.size():
		if not treasures[i].has("kind"): # 種類は最初に決めたまま。持っている宝が途中で変わらないように
			treasures[i].kind = order[i % order.size()]


# ---- 試合 ----

func _to_hall() -> void:
	_drop_walls()
	if next_rule() == &"flags":
		_change_world()
	super()


func _tick_brawl() -> void:
	super()
	if rule == &"flags" and phase == Phase.BRAWL and frame % 6 == 0: # 通った部屋を、地図に載せる
		for b in players:
			var room := world.room[world.cell_at(b.x, b.y)]
			if room >= 0:
				b.visited[room] = true


func _finish_brawl() -> void:
	super()
	_pay()
	if rule == &"flags":
		_change_world()


## 順位の賞金。買い物に使えるように、店が開く前に払う
func _pay() -> void:
	if _paid == round_now:
		return
	_paid = round_now
	prizes.clear()
	for i in places.size():
		var b := places[i]
		prizes[b.id] = PRIZE_COINS[i] * (2 if round_now == rounds else 1)
		b.coins += prizes[b.id]
	if places[0] == me:
		feats.wins += 1


## 店。自分には3つ並べ、CPUは一番合うものを1つだけ、その場で買う
func _open_shop() -> void:
	if _opening:
		return
	_pay()
	phase = Phase.SHOP
	for b in players:
		if b.deck.is_empty() and b.perks.is_empty():
			b.deck.assign(Perks.TABLE.keys())
			shuffle(b.deck)
		Vendor.deal(b)
		if b == me:
			continue
		var best := -1
		var most := 0.8 # あまり合わないものは、買わずにお金を残す
		for i in b.offers.size():
			var value := Perks.score(b, b.offers[i]) + random.randf() + (1.0 if b.offers[i] in Vendor.FOR_RULE[next_rule()] else 0.0)
			if Vendor.can_buy(b, i) and value > most:
				most = value
				best = i
		if best >= 0:
			Vendor.buy(self, b, best)


# ---- 持ち帰り ----

## 今帰ったら、いくらになるか
func worth_of(b: Fighter) -> int:
	return loot_of(b).reduce(func(sum: int, t: Dictionary) -> int: return sum + KINDS[t.kind][2], b.coins)


## 稼ぎの順位（1から）
func place_of(b: Fighter) -> int:
	return 1 + players.filter(func(o: Fighter) -> bool: return worth_of(o) > worth_of(b)).size()


func loot_of(b: Fighter) -> Array[Dictionary]:
	return treasures.filter(func(t: Dictionary) -> bool: return t.at == At.HELD and t.by == b)


func _on_down(b: Fighter, from: Fighter) -> void:
	if from == me and b != me:
		feats["bosses" if b.is_big() else "kills" if b.is_player() else "mobs"] += 1
	super(b, from)


func _open_chest(b: Fighter, c: Dictionary) -> void:
	if b == me:
		feats.chests += 1
	super(b, c)


## いちばんの活躍を1つ。むずかしいものから順に見る
func best_feat() -> String:
	var mine := me.treasures
	if feats.wins == 3:
		return "試合で3連勝！"
	if feats.bosses >= 2:
		return "中ボスを%d体たおした！" % feats.bosses
	if feats.wins == 2:
		return "試合で2回 1位！"
	if feats.bosses == 1:
		return "中ボスをたおした！"
	if mine >= 2 and players.all(func(o: Fighter) -> bool: return o == me or o.treasures < mine):
		return "宝をいちばん集めた！"
	if feats.wins == 1:
		return "試合で1位！"
	if feats.kills > 0:
		return "%d回 うち勝った！" % feats.kills
	if feats.chests >= 2:
		return "宝箱を%d個あけた！" % feats.chests
	if mine > 0:
		return "宝を持って帰った！"
	if feats.mobs > 0:
		return "まものを%d匹たおした！" % feats.mobs
	return "ぶじに帰ってきた！"
