class_name DiveRun
extends Hunt
## 遊べる街から「1回潜る」ときの決まり。店も試合もなく、時間まで宝を集めて帰る。
## 戦い・宝・イベント・CPUの考え方は、モードBの探索（hunt.gd）をそのまま使う。違うのは、
##   ・1ラウンドだけで、時間が来たら終わる
##   ・4人の強さはそろえる（見た目で強さを変えない）。必殺技も、今は全員が光の鎧
##   ・宝には種類と値段がある。換金すると、その額になる

const LENGTHS := [2.0, 2.5, 3.0]      ## 探索の長さ（分）。穴のふちで選ぶ
const LENGTH_NAMES := ["2分", "2分30秒", "3分"]
const AT_START := 5            ## 始めから置いてある宝。あとは、イベントのたびに1つ増える
const SPECIAL := 2             ## Arms.LOOKS の番号。光の鎧
const KINDS := [["cup", "金の杯", 120], ["gem", "赤い宝石", 90], ["vase", "古いつぼ", 60], ["orb", "青い玉", 160], ["crown", "王の冠", 200], ["gem", "赤い宝石", 90], ["cup", "金の杯", 120], ["vase", "古いつぼ", 60]]
const EVENTS: Array[StringName] = [&"king", &"rain", &"bounty", &"underdog", &"refill"] ## 「次の試合で使うアイテム」は、試合がないので出さない

var feats := { bosses = 0, steals = 0, chests = 0, kills = 0, mobs = 0 } ## 自分がやったこと。帰ってから、いちばんの活躍を選ぶ


static func start(map: Maze, number: int, skills: Array) -> DiveRun:
	var one := DiveRun.new()
	one._setup(map, { mode = "B", people = 4, minutes = LENGTHS[-1], seed = number, level = 0, bring = skills, look = SPECIAL, arm = "sword" })
	one.next_round()
	return one


## 潜る直前に、選んだ長さに合わせる。迷宮は街を歩いている間に裏で組み終わっているので、一番長い時間で作っておき、
## 短くした分だけ出来事と、それと一緒に現れる宝を減らす
func set_minutes(much: float) -> void:
	minutes = much
	left = roundi(minutes * 3600.0)
	var count := HuntEvents.per_round(self)
	plan = plan.slice(0, count)
	for i in plan.size():
		plan[i].at = roundi(minutes * 3600.0 * (count - i) / (count + 1.0))
	for t: Dictionary in treasures.filter(func(o: Dictionary) -> bool: return o.at == At.LATER).slice(count):
		treasures.erase(t)


func total() -> int:
	return AT_START + HuntEvents.per_round(self)


func _open_shop() -> void:
	pass


func _choose_people() -> void:
	kinds_left.assign(EVENTS)
	shuffle(kinds_left)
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
		treasures[i].kind = order[i % order.size()]


## 時間が来た。試合へは行かず、ここで終わる
func _to_hall() -> void:
	_drop_walls()
	phase = Phase.END
	tell(&"over", 0, 0)


## 宝の多い順の、自分の順位（1から）。同じ数なら上。1つも持っていなければ 0
func place_of(b: Fighter) -> int:
	if b.treasures == 0:
		return 0
	return 1 + players.filter(func(o: Fighter) -> bool: return o.treasures > b.treasures).size()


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
	if feats.bosses >= 2:
		return "中ボスを%d体たおした！" % feats.bosses
	if feats.bosses == 1:
		return "中ボスをたおした！"
	if mine >= 2 and place_of(me) == 1 and players.filter(func(o: Fighter) -> bool: return o.treasures == mine).size() == 1:
		return "宝をいちばん集めた！"
	if feats.kills > 0:
		return "%d回 うち勝った！" % feats.kills
	if feats.chests >= 2:
		return "宝箱を%d個あけた！" % feats.chests
	if mine > 0:
		return "宝を持って帰った！"
	if feats.mobs > 0:
		return "まものを%d匹たおした！" % feats.mobs
	return "ぶじに帰ってきた！"
