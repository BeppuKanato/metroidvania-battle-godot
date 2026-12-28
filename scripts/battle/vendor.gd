class_name Vendor
extends RefCounted
## パッシブの買い方（モードB）。
## 自分だけの3択が、買うまで固定で出る。どこにいても1つ予約でき、コインを持って自販機に触れた瞬間に買う。
## 店の画面がないのは、対戦中に棒立ちになったり、店に逃げ込めたりしないようにするため。

const LIMIT := 3              ## 持てるパッシブの数
const PRICES := [40, 70, 100]  ## 1つ目、2つ目、3つ目
const REROLL := 8
const CLOSED := 3600          ## 1回売れたら、しばらく閉まる
const SETTLE := 30            ## 選び替えている途中で、うっかり買わないための間
const COUNT := 4              ## 自販機の数


static func open_for(b: Fighter, random: RandomNumberGenerator) -> void:
	b.deck.assign(Perks.TABLE.keys())
	for i in range(b.deck.size() - 1, 0, -1):
		var j := random.randi_range(0, i)
		var keep := b.deck[i]
		b.deck[i] = b.deck[j]
		b.deck[j] = keep
	deal(b)


## 次の3つを出す。前の3つのうち選ばなかったものは、もう出ない（引き直しで足りなくなったときだけ戻る）
static func deal(b: Fighter) -> void:
	b.offers.clear()
	b.want = -1
	if b.perks.size() >= LIMIT:
		return
	if b.deck.size() < 3:
		for perk: StringName in Perks.TABLE:
			if not b.perks.has(perk) and not b.deck.has(perk):
				b.deck.append(perk)
	for i in 3:
		b.offers.append(b.deck.pop_front())


static func price(b: Fighter) -> int:
	return PRICES[mini(b.perks.size(), PRICES.size() - 1)]


## 予約を次へ送る。3つの後ろに「引き直し」がある
static func cycle(b: Fighter) -> void:
	if b.offers.is_empty():
		return
	b.want = (b.want + 1) % (3 if b.free_picks > 0 else 4)
	b.want_age = 0


static func tick(game: Hunt, b: Fighter) -> void:
	b.want_age += 1
	if b.offers.is_empty() or b.want < 0 or b.want_age < SETTLE:
		return
	if b.free_picks > 0 and b.want < 3: # 中ボスのごほうび。その場でもらえる
		b.free_picks -= 1
		_take(game, b, true)
		return
	for m in game.machines:
		if m.closed > 0 or not b.is_near(Vector2(m.x, m.y), 1.3):
			continue
		if b.want == 3:
			if b.coins >= REROLL:
				b.coins -= REROLL
				deal(b)
				game.tell(&"reroll", m.x, m.y, { body = b })
		elif b.coins >= price(b):
			b.coins -= price(b)
			m.closed = CLOSED
			_take(game, b, false)
		return


static func _take(game: Hunt, b: Fighter, free: bool) -> void:
	var perk := b.offers[b.want]
	b.perks.append(perk)
	deal(b)
	if b.perks.size() >= LIMIT:
		b.free_picks = 0
	game.stats.perks += 1
	game.tell(&"perk", b.x, b.y, { body = b, perk = perk, free = free })


## 中ボスを倒した人へ。もういっぱいなら、代わりにコイン
static func give_free(game: Hunt, b: Fighter) -> void:
	if b.perks.size() + b.free_picks >= LIMIT:
		game.earn(b, 40)
		return
	b.free_picks += 1
	b.want = -1 if b.want == 3 else b.want
	b.want_age = 0
