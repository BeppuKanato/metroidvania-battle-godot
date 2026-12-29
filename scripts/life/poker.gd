class_name Poker
extends RefCounted
## カジノのポーカー。5枚配り、1回だけ好きな枚数を取り替えて、相手と役を比べる。
## 上乗せで相手を降ろせるので、弱い手でも勝てる。相手の表情と、取り替えた枚数が手がかりになる。

const STAKES := [10, 30, 100]
const RAISE := 2           ## 上乗せは、賭け金の2倍
const NAMES := ["役なし", "ワンペア", "ツーペア", "スリーカード", "ストレート", "フラッシュ", "フルハウス", "フォーカード", "ストレートフラッシュ"]

enum Step { SWAP, BET, ANSWER, DONE }  ## 取り替え、自分が決める、相手の上乗せに答える、終わり

var random := RandomNumberGenerator.new()
var step := Step.DONE
var stake := 0
var paid := 0              ## 自分が場に出した額
var purse := 0             ## 残りの手持ち
var mine: Array[int] = []
var his: Array[int] = []
var his_swaps := 0
var mood := &"calm"        ## 相手の表情。4回に1回はうそをつく
var raised := &""          ## 誰が上乗せしたか
var folded := &""          ## 誰が降りたか
var change := 0            ## 終わったとき、手持ちが増えた分（負けはマイナス）
var _deck: Array[int] = []


static func number(card: int) -> int:
	return card % 13 + 2


static func suit(card: int) -> int:
	return card / 13


## 役の強さ。[役, 比べる数字…]。配列のまま大小を比べられる
static func rank(cards: Array[int]) -> Array[int]:
	var count := {}
	for c in cards:
		count[number(c)] = count.get(number(c), 0) + 1
	var groups := []
	for n: int in count:
		groups.append([count[n], n])
	groups.sort()
	groups.reverse()
	var flush: bool = cards.all(func(c: int) -> bool: return suit(c) == suit(cards[0]))
	var numbers := groups.map(func(g: Array) -> int: return g[1])
	var straight: bool = groups.size() == 5 and (numbers[0] - numbers[4] == 4 or numbers == [14, 5, 4, 3, 2])
	if straight and numbers[0] == 14 and numbers[1] == 5: # A2345 は、5が一番上
		numbers = [5, 4, 3, 2, 1]
	var kind := 0
	if straight and flush:
		kind = 8
	elif groups[0][0] == 4:
		kind = 7
	elif groups[0][0] == 3 and groups[1][0] == 2:
		kind = 6
	elif flush:
		kind = 5
	elif straight:
		kind = 4
	elif groups[0][0] == 3:
		kind = 3
	elif groups[0][0] == 2:
		kind = 2 if groups[1][0] == 2 else 1
	var out: Array[int] = [kind]
	out.append_array(numbers)
	return out


static func title(cards: Array[int]) -> String:
	return NAMES[rank(cards)[0]]


## 0〜1の、だいたいの強さ
static func strength(cards: Array[int]) -> float:
	var r := rank(cards)
	var high := (r[1] - 2) / 12.0
	match r[0]:
		0: return 0.05 + high * 0.25
		1: return 0.36 + high * 0.30
		2: return 0.72 + high * 0.12
		3: return 0.88
	return 0.96


## 配る。money は今の手持ち
func begin(bet: int, money: int) -> bool:
	if step != Step.DONE or money < bet:
		return false
	stake = bet
	paid = bet
	purse = money - bet
	raised = &""
	folded = &""
	change = 0
	_deck.assign(range(52))
	for i in range(51, 0, -1):
		var j := random.randi_range(0, i)
		var keep := _deck[i]
		_deck[i] = _deck[j]
		_deck[j] = keep
	mine = _draw(5)
	his = _draw(5)
	mine.sort_custom(func(a: int, b: int) -> bool: return number(a) < number(b))
	mood = &"calm"
	his_swaps = 0
	step = Step.SWAP
	return true


func _draw(count: int) -> Array[int]:
	var out: Array[int] = []
	for i in count:
		out.append(_deck.pop_back())
	return out


## places: 取り替える札の場所
func swap(places: Array) -> void:
	if step != Step.SWAP:
		return
	for i: int in places:
		mine[i] = _deck.pop_back()
	var drop := _his_drop()
	his_swaps = drop.size()
	for i: int in drop:
		his[i] = _deck.pop_back()
	var power := strength(his)
	mood = &"glad" if power > 0.66 else &"worry" if power < 0.38 else &"calm"
	if random.randf() < 0.25:
		mood = [&"glad", &"worry", &"calm"][random.randi() % 3]
	step = Step.BET


## 相手が捨てる札。組になっているものを残し、なければ、あと1枚でそろう柄か、高い2枚を残す
func _his_drop() -> Array[int]:
	var out: Array[int] = []
	var r := rank(his)
	if r[0] >= 4 and r[0] != 7:
		return out
	if r[0] > 0:
		for i in 5:
			var same := his.filter(func(c: int) -> bool: return number(c) == number(his[i])).size()
			if same == 1:
				out.append(i)
		return out
	for s in 4:
		if his.filter(func(c: int) -> bool: return suit(c) == s).size() == 4:
			out.append(his.find_custom(func(c: int) -> bool: return suit(c) != s))
			return out
	for i in 5:
		if number(his[i]) < r[2]:
			out.append(i)
	return out


## 上乗せの額。手持ちが足りなければ、残り全部
func raise_size() -> int:
	return mini(stake * RAISE, purse)


func can_raise() -> bool:
	return step == Step.BET and purse > 0


## このまま勝負。相手が上乗せしてくることがある
func check() -> void:
	if step != Step.BET:
		return
	var power := strength(his)
	if purse > 0 and (power > 0.68 and random.randf() < 0.8 or power < 0.3 and random.randf() < 0.22):
		raised = &"his"
		step = Step.ANSWER
	else:
		_show()


## 上乗せ。相手は受けるか、降りる
func raise() -> void:
	if not can_raise():
		return
	raised = &"mine"
	_pay(raise_size())
	if strength(his) > random.randf_range(0.34, 0.62):
		_show()
	else:
		folded = &"his"
		_finish(stake)


## 相手の上乗せを受ける
func accept() -> void:
	if step == Step.ANSWER:
		_pay(raise_size())
		_show()


func fold() -> void:
	if step == Step.BET or step == Step.ANSWER:
		folded = &"mine"
		_finish(-paid)


func _pay(value: int) -> void:
	paid += value
	purse -= value


func _show() -> void:
	var a := rank(mine)
	var b := rank(his)
	_finish(0 if a == b else paid if a > b else -paid)


func _finish(value: int) -> void:
	change = value
	step = Step.DONE
