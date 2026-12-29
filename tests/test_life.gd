extends "res://tests/test_play.gd"
## ストーリーの検査。お金と使い道、ポーカーの役と勝ちやすさ、EDの条件と文、街を歩いて大会からEDまで行けるか。
## 使い方: godot --headless --fixed-fps 60 --path . --script tests/test_life.gd
## 画面のある環境で「-- 4 保存先」とすると、画像を残す。

var _reached_end := false


func _run() -> void:
	_check_money()
	_check_ranks()
	_check_poker()
	_check_endings()
	await _check_street()
	check(_reached_end, "途中のエラーで止まった")
	print("ストーリー ", "失敗あり" if failed else "お金・ポーカー・ED・街・大会 すべてOK")
	quit(1 if failed else 0)


func _check_money() -> void:
	var life := Life.create()
	check(not life.buy(&"bow"), "お金が足りないのに買える")
	life.money = 300
	check(life.buy(&"bow") and life.arm == &"bow" and life.money == 220, "武器を買って持てない")
	check(not life.buy(&"bow"), "同じ物を2回買える")
	life.buy(&"ice")
	check(life.skills == [&"shield", &"ice"], "スキルが、古い方と入れ替わらない: %s" % [life.skills])
	life.equip(&"fire")
	check(life.skills == [&"ice", &"fire"], "持っている物を選び直せない")
	check(life.help(&"baker") and life.money == 80 and not life.help(&"baker") and not life.help(&"band"), "住民を助ける計算が違う")
	var report := life.finish_contest(0, 2)
	check(report.pay == [30, 120] and life.wins == 1 and life.contests == 1, "賞金の計算が違う")
	life.save()
	var again := Life.read()
	check(again.goods == life.goods and again.skills == life.skills and again.money == life.money and again.memories == life.memories, "続きから始められない")
	life.end()
	check(Life.read() == null, "終わった暮らしが続きになる")
	# 借金
	var poor := Life.create()
	poor.borrow()
	check(poor.debt == 0, "お金があるのに借りられる")
	for i in 5:
		poor.money = 0
		poor.borrow()
	check(poor.debt == Life.LOAN_MOST and poor.money == 0 and not poor.can_borrow(), "限度を超えて借りられる")
	poor.money = 350
	for i in 4:
		poor.repay()
	check(poor.debt == 0 and poor.money == 50, "返す計算が違う")


func _hand(text: String) -> Array[int]:
	var out: Array[int] = []
	for one in text.split(" "):
		out.append("23456789TJQKA".find(one[0]) + 13 * "hdsc".find(one[1]))
	return out


func _check_ranks() -> void:
	var order := ["2h 4d 6s 8c Th", "2h 4d 6s 8c Ah", "2h 2d 6s 8c Ah", "Ah Ad 6s 8c 2h", "3h 3d 6s 6c 2h", "3h 3d Ks Kc 2h", "4h 4d 4s 8c 2h", "Ah 2d 3s 4c 5h", "2h 3d 4s 5c 6h", "Th Jd Qs Kc Ah", "2h 4h 6h 8h Th", "2h 2d 2s 3c 3h", "5h 5d 5s 5c 2h", "Ah 2h 3h 4h 5h", "Th Jh Qh Kh Ah"]
	for i in order.size() - 1:
		check(Poker.rank(_hand(order[i])) < Poker.rank(_hand(order[i + 1])), "役の強さの順が違う: %s と %s" % [order[i], order[i + 1]])
	check(Poker.title(_hand("Ah 2h 3h 4h 5h")) == "ストレートフラッシュ" and Poker.title(_hand("Kh Ad 2s 3c 4h")) == "役なし", "役の名前が違う")


## 遊び方を変えて何度も勝負させ、必ず勝てる・必ず負けるやり方がないかを見る
func _check_poker() -> void:
	var line := PackedStringArray()
	for style: String in ["考える", "いつも上乗せ", "いつもそのまま"]:
		var g := Poker.new()
		g.random.seed = 3
		var sum := 0
		var wins := 0
		for i in 6000:
			g.begin(10, 1000)
			var all := g.mine + g.his + g._deck
			all.sort()
			if i == 0:
				check(all == range(52), "札が重なっている")
			var swap := []
			for j in 5: # 組になっていない札を替える
				if Poker.rank(g.mine)[0] < 4 and g.mine.filter(func(c: int) -> bool: return Poker.number(c) == Poker.number(g.mine[j])).size() == 1 and (Poker.rank(g.mine)[0] > 0 or Poker.number(g.mine[j]) < 12):
					swap.append(j)
			g.swap(swap)
			var power := Poker.strength(g.mine)
			if style == "いつも上乗せ" or style == "考える" and (power > 0.6 or g.mood == &"worry" and power < 0.3):
				g.raise()
			else:
				g.check()
				if g.step == Poker.Step.ANSWER:
					if style != "考える" or power > 0.55:
						g.accept()
					else:
						g.fold()
			check(g.step == Poker.Step.DONE and 1000 + g.change >= 970 and g.purse + g.paid == 1000, "勝負の計算が合わない")
			sum += g.change
			wins += 1 if g.change > 0 else 0
		var each := sum / 6000.0 / 10.0
		line.append("%s 勝率%d%% 1回%+.2f倍" % [style, wins / 60, each])
		check(absf(each) < 0.6, "ポーカーが、一方的すぎる: %s %+.2f" % [style, each])
	print("ポーカー ", "　".join(line))
	var g := Poker.new() # 手持ちが少ないときは、残り全部まで
	g.random.seed = 1
	g.begin(30, 40)
	g.swap([])
	check(g.raise_size() == 10, "手持ちより多く賭けられる")


func _check_endings() -> void:
	var life := Life.create()
	check(life.open_endings().is_empty(), "始まってすぐEDに入れる")
	life.wins = Life.WINS
	life.helped.assign(Life.NEIGHBORS.keys())
	life.money = Life.HOUSE
	life.contests = Life.CONTESTS
	check(life.open_endings() == [&"growth", &"giving", &"wealth", &"calm"], "EDの条件が違う")
	life.debt = 100
	check(not &"wealth" in life.open_endings(), "借金があるのに屋敷を買える")
	# どの入り口でも、暮らし方が違えば文が変わる
	var kinds := {}
	for kind in Ending.KINDS:
		var seen := {}
		for wins: int in [0, 3]:
			for friends: int in [0, 1, 3]:
				for debt: int in [0, 100]:
					for hands: int in [0, 9]:
						var one := Life.create()
						one.wins = wins
						one.helped.assign(Life.NEIGHBORS.keys().slice(0, friends))
						one.debt = debt
						one.hands_all = hands
						one.poker_sum = hands * 20
						var text := Ending.compose(one, kind)
						check(text.size() == 3 and text.all(func(t: String) -> bool: return t.length() > 8 and not t.contains("%")), "EDの文がおかしい: %s" % [text])
						seen["".join(text)] = true
		kinds[kind] = seen.size()
		check(seen.size() >= 4, "%sのEDが、暮らし方で変わらない" % kind)
	print("EDの文の種類 ", kinds)


func _walk_to(x: float, limit := 1500) -> void:
	var town: Town = game.town
	while absf(town.me.x - x) > 0.4 and limit > 0:
		limit -= 1
		var stuck: bool = town.me.on_ground and absf(town.me.vx) < 1.0
		game.record = { dir = 1 if x > town.me.x else -1, jump = true, pressed = stuck and limit % 20 == 0 }
		await frames(1)
	game.record = { dir = 0 }
	await frames(14)
	check(limit > 0, "x=%.1f まで歩けない（今 %.1f, %.1f）" % [x, town.me.x, town.me.y])


func _use(place: StringName) -> void:
	check(game.town.near().get("key", &"") == place, "%sの前に立てない: %s" % [place, game.town.near()])
	await tap(JOY_BUTTON_Y)
	await frames(6)


func _check_street() -> void:
	DirAccess.remove_absolute(Life.path)
	game.open_title()
	await frames(10)
	await shot("01_最初")
	await tap(JOY_BUTTON_A)
	check(game.town is Village and game._is_strolling(), "暮らしが始まらない")
	await frames(20)
	await shot("02_街")
	var life: Life = game.life
	life.money = 1000
	await _walk_to(29.0)
	await shot("03_道具屋の前")
	await _use(&"shop")
	check(game.goods.visible, "道具屋が開かない")
	await tap(JOY_BUTTON_DPAD_RIGHT)
	await shot("04_道具屋")
	await tap(JOY_BUTTON_A)
	check(life.arm == &"mallet" and life.money == 920, "買えない")
	await tap(JOY_BUTTON_B)
	await _walk_to(18.5)
	await shot("05_パン屋_前")
	await _use(&"baker")
	await shot("06_パン屋_お願い")
	await tap(JOY_BUTTON_A)
	check(&"baker" in life.helped, "助けられない")
	await shot("07_パン屋_お礼")
	await tap(JOY_BUTTON_A)
	await frames(20)
	await shot("08_パン屋_後")
	await _walk_to(8.0)
	await _use(&"home")
	await shot("09_家")
	await tap(JOY_BUTTON_B)
	await _walk_to(77.0)
	await shot("10_カジノの前")
	await _use(&"casino")
	var poker: PokerScreen = game.poker
	await shot("11_カジノ")
	var before := life.money
	await tap(JOY_BUTTON_A)
	check(poker.game.step == Poker.Step.SWAP and life.money == before, "配られない")
	await tap(JOY_BUTTON_A)
	check(poker._marked.size() == 1, "札を選べない")
	await shot("12_取り替える札")
	await tap(JOY_BUTTON_DPAD_DOWN)
	await tap(JOY_BUTTON_A)
	check(poker.game.step == Poker.Step.BET, "取り替えられない")
	await shot("13_賭ける")
	await tap(JOY_BUTTON_B)
	check(poker.visible, "勝負の途中で出られる")
	await tap(JOY_BUTTON_DPAD_RIGHT)
	await tap(JOY_BUTTON_A)
	await frames(90)
	await shot("14_めくる")
	await frames(200)
	await shot("15_結果")
	check(life.hands == 1 and life.money == before + poker.game.change, "結果が手持ちに入らない")
	life.hands = 0
	life.money = 0
	life.debt = 0
	poker.open_table(life)
	await frames(3)
	await tap(JOY_BUTTON_A)
	check(life.debt == 100 and life.money == 100, "借りられない")
	await shot("16_借りた")
	await tap(JOY_BUTTON_B)
	life.debt = 0
	life.money = 1000
	await _walk_to(95.5)
	await shot("17_屋敷の前")
	await _use(&"house")
	await shot("18_屋敷")
	await tap(JOY_BUTTON_B)
	life.help(&"gardener")
	life.help(&"band")
	game.town.refresh()
	await _walk_to(66.0)
	await shot("19_楽隊")

	# 大会に出て、賞金をもらって街へ戻る
	await _walk_to(55.5)
	await shot("20_会場")
	await _use(&"gate")
	var m: Hunt = game.game
	check(m != null and m.rounds == 1 and m.me.gear.type == &"mallet" and m.me.hands[1] == life.skills[0], "大会に、買った物を持って行けない")
	check(m.players.all(func(b: Fighter) -> bool: return b.hands[1] != &"" and b.hands[2] != &""), "全員がスキルを持って始めていない")
	var money := life.money
	var began: int = m.frame
	var limit := 60 * 60 * 6
	while not game.prize.visible and limit > 0:
		limit -= 1
		m.me.is_cpu = true
		if game.hunt_shop.visible:
			await shot("21_大会の店")
			game.hunt_shop._leave()
		await frames(1)
	print("大会1回 %d秒" % ((m.frame - began) / 60))
	check(game.prize.visible and life.contests == 1 and life.money > money, "大会が終わらない・賞金がもらえない")
	await shot("22_賞金")
	await tap(JOY_BUTTON_A)
	check(game.town is Village and game.game == null, "大会から街へ戻れない")

	# EDへの道が、街の中に現れる
	life.wins = Life.WINS
	life.contests = Life.CONTESTS
	game.town.refresh()
	await _walk_to(46.3)
	await shot("23_表彰台")
	check(game.town.near().get("key") == &"podium", "表彰台に上がれない")
	await _walk_to(39.5)
	await shot("24_お祭り")
	await _use(&"festival")
	check(game.ending.visible, "EDに入れない")
	for i in 2:
		await frames(40)
		await tap(JOY_BUTTON_A)
	await frames(60)
	await shot("25_ED")
	await tap(JOY_BUTTON_A)
	await frames(10)
	await shot("26_振り返り")
	await tap(JOY_BUTTON_A)
	check(game.title.visible and Life.read() == null, "EDの後、最初の画面に戻らない")
	# ほかのEDの絵
	for one: Array in [[&"growth", 0, 0], [&"wealth", 1, 0], [&"ruin", 2, 300], [&"calm", 0, 100]]:
		var other := Life.create()
		other.helped.assign(Life.NEIGHBORS.keys().slice(0, one[1]))
		other.debt = one[2]
		game.title.hide()
		game.ending.open_ending(other, one[0])
		for i in 3:
			await frames(40)
			game.ending._go_on() if i < 2 else null
		await shot("27_ED_%s" % one[0])
		game.ending.hide()
	game.open_title()
	# 続きから
	game._on_title(&"fresh")
	game.life.money = 777
	game.life.save()
	game.open_title()
	await frames(5)
	await tap(JOY_BUTTON_A)
	check(game.life != null and game.life.money == 777, "続きから始められない")
	game.record = {}
	_reached_end = true
