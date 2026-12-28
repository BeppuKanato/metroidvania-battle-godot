class_name Vendor
extends RefCounted
## パッシブの店（モードB）。試合の前、ラウンド1の後、ラウンド2の後に、全員が同時に入る。
## 探索中に店を置かないのは、買い物中に殴られたり、店に逃げ込めたりしないようにするため。
## 品ぞろえは自分専用のランダムな3つ。コインがあれば何個でも買える。

const LIMIT := 5                      ## 持てるパッシブの数
const PRICES := [30, 40, 50, 65, 80]  ## 1つ買うごとに上がる
const REROLL := 10
const STIPEND := 30                   ## 店のたびに全員へ配る。負けていても1つは買えるように
const SECONDS := 20.0

## 次の試合のルールで役に立つもの
const FOR_RULE := {
	&"brawl": [&"chase", &"drive", &"riposte", &"spark", &"echo"],
	&"flags": [&"tail", &"dodge", &"gust"],
	&"crown": [&"ward", &"riposte", &"dodge", &"tail", &"echo"],
}


static func open_for(b: Fighter, game: Hunt) -> void:
	if b.deck.is_empty() and b.perks.is_empty():
		b.deck.assign(Perks.TABLE.keys())
		game.shuffle(b.deck)
	b.coins += STIPEND
	deal(b)


## 次の3つを出す。足りなくなったら、持っていないものを戻す
static func deal(b: Fighter) -> void:
	b.offers.clear()
	while b.deck.size() < 3:
		var back := Perks.TABLE.keys().filter(func(p: StringName) -> bool: return not b.perks.has(p) and not b.deck.has(p))
		if back.is_empty():
			break
		b.deck.append(back.pick_random())
	for i in mini(3, b.deck.size()):
		b.offers.append(b.deck.pop_front())


static func price(b: Fighter) -> int:
	return PRICES[mini(b.perks.size(), PRICES.size() - 1)]


static func can_buy(b: Fighter, i: int) -> bool:
	return b.perks.size() < LIMIT and i < b.offers.size() and b.offers[i] != &"" and b.coins >= price(b)


## i 番目を買う。売れた場所は空のまま残る
static func buy(game: Hunt, b: Fighter, i: int) -> bool:
	if not can_buy(b, i):
		return false
	b.coins -= price(b)
	b.perks.append(b.offers[i])
	b.offers[i] = &""
	game.stats.perks += 1
	return true


static func reroll(b: Fighter) -> bool:
	if b.coins < REROLL or b.perks.size() >= LIMIT:
		return false
	b.coins -= REROLL
	deal(b)
	return true


## CPUの買い物。今のビルドと次のルールに合うものから買い、合うものがなければ引き直す
static func shop_as_cpu(game: Hunt, b: Fighter) -> void:
	for step in 12:
		var best := -1
		var most := -1.0
		for i in b.offers.size():
			if can_buy(b, i):
				var value := Perks.score(b, b.offers[i]) + game.random.randf()
				if b.offers[i] in FOR_RULE[game.next_rule()]:
					value += 1.0
				if value > most:
					most = value
					best = i
		if best < 0:
			return
		if most < 1.3 and b.coins >= price(b) + REROLL:
			reroll(b)
		else:
			buy(game, b, best)
