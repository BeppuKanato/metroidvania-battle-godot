extends "res://tests/test_play.gd"
## 夜市の検査。お題の判定、報酬、賭けのルール、着替え、街を歩いて全部の場所へ行けるか。
## 使い方: godot --headless --path . --script tests/test_town.gd
## 画面のある環境で「-- 4 保存先」とすると、画像を残す。


var _reached_end := false


func _run() -> void:
	_check_deeds()
	_check_settle()
	_check_gamble()
	_check_wardrobe()
	await _check_street()
	check(_reached_end, "途中のエラーで、街の検査が止まった")
	print("夜市 ", "失敗あり" if failed else "お題・報酬・賭け・着替え・街 すべてOK")
	quit(1 if failed else 0)


func _fresh() -> Locker:
	DirAccess.remove_absolute(Locker.path)
	return Locker.read()


func _check_deeds() -> void:
	check(Deeds.TABLE.size() == Deeds.WIDE * Deeds.TALL, "お題の数が、かけらの数と違う")
	var none: Array[int] = []
	check(Deeds.open_ones(none) == Deeds.FIRST, "始めに見えるお題が違う")
	# 隣をたどれば、全部のお題が開く
	var pieces: Array[int] = []
	while pieces.size() < Deeds.TABLE.size():
		var open := Deeds.open_ones(pieces)
		check(not open.is_empty(), "開かないお題がある")
		if open.is_empty():
			return
		pieces.append(open[0])
	check(Deeds.open_ones(pieces).is_empty() and Deeds.is_complete(pieces), "全部埋めても終わらない")
	# それぞれのお題が、達成した記録でだけ成り立つ
	var locker := _fresh()
	locker.last_arm = "bow"
	var good := func(i: int) -> Diary:
		var d := Diary.new()
		d.arm = "bow"
		d.place = 3
		d.perks = 2
		d.downs = 2
		match i:
			0: d.place = 0; d.perks = 0
			1: d.snatched = true
			2: d.place = 1; d.arm = "sword"
			3: d.place = 0; d.was_last = true
			4: d.count.bosses = 1
			5: d.kept = 3
			6: d.best_flags = 3
			7: d.held_brawl = true
			8: d.skull_boss = true
			9: d.special_beat = true
			10: d.downs = 0
			11: d.place = 0; d.people = 4; d.kept = 6
		return d
	for i in Deeds.TABLE.size():
		var plain := Diary.new()
		plain.arm = "bow"
		plain.place = 3
		plain.perks = 2
		plain.downs = 2
		check(Deeds.TABLE[i].done.call(good.call(i), locker), "達成してもお題%dが成り立たない" % i)
		check(not Deeds.TABLE[i].done.call(plain, locker), "何もしていないのにお題%dが成り立つ" % i)


func _check_settle() -> void:
	var locker := _fresh()
	var d := Diary.new()
	d.is_hunt = true
	d.arm = "sword"
	d.place = 1
	d.kept = 3
	d.count.bosses = 1
	d.count.mobs = 5
	d.downs = 1
	var report := d.settle(locker)
	check(report.deeds == [5], "見えていないお題まで達成になる: %s" % [report.deeds])
	check(report.gems == 5 + 6 + 6 + Diary.DEED_PAY and locker.gems == report.gems, "報酬の計算が違う: %d" % report.gems)
	check(locker.fresh == [5] and locker.last_arm == "sword", "記録が残らない")
	var again := Locker.read()
	check(again.gems == locker.gems and again.pieces == [5] and again.matches == 1, "保存されていない")
	var d2 := Diary.new()
	d2.is_hunt = true
	d2.place = 3
	d2.downs = 1
	d2.count.bosses = 1
	check(d2.settle(again).deeds == [4], "開いた隣のお題が、次の試合で達成できない")
	# 途中の出来事を、自分のものだけ数える
	var game := Hunt.new()
	var me := Fighter.new()
	var foe := Fighter.new()
	var mob := Fighter.new()
	mob.kind = Fighter.Kind.MOB
	game.me = me
	game.players.assign([me, foe])
	game.frame = 100
	game.phase = Match.Phase.EXPLORE
	me.hp = 0.0 # 部屋は数えない
	var d3 := Diary.new()
	game.tell(&"down", 0, 0, { body = mob, from = me })
	game.tell(&"down", 0, 0, { body = mob, from = foe })
	game.tell(&"special", 0, 0, { body = me })
	game.tell(&"down", 5, 5, { body = foe, from = me })
	game.tell(&"beat", 5, 5, { body = foe, from = me, dropped = true })
	game.tell(&"treasure", 6, 5, { body = me, count = 1 })
	game.tell(&"down", 0, 0, { body = me, from = foe })
	d3.watch(game)
	check(d3.count.mobs == 1 and d3.count.beats == 1 and d3.downs == 1 and d3.special_beat and d3.snatched, "出来事の数え方が違う: %s" % d3.count)


func _check_gamble() -> void:
	var locker := _fresh()
	var g := Gamble.new()
	check(not g.start(locker), "宝石がないのに勝負できる")
	locker.gems = 100000
	g.random.seed = 5
	var wins := 0
	var rolls := 0
	var skulls := 0
	for i in 4000:
		g.start(locker)
		while g.playing and not g.is_bare():
			rolls += 1
			wins += 1 if g.roll() else 0
		if g.is_bare():
			skulls += 1
			g.leave(locker)
	var rate := float(wins) / rolls
	print("賭け 1回の勝率 %.1f%%  頭まで届く割合 %.1f%%" % [rate * 100, skulls / 40.0])
	check(rate > 0.56 and rate < 0.61 and skulls > 200 and skulls < 340, "勝ちやすさが想定と違う")
	check(Gamble.PRIZES.all(func(item: StringName) -> bool: return locker.has(item)), "王様の物がもらえない")
	check(locker.gems < 100000, "賭けるほど宝石が増える")
	var poor := _fresh()
	poor.gems = Gamble.COST
	g.start(poor)
	g.won = 2
	var got := g.leave(poor)
	check(got.items == [&"cape", &"crown"] and poor.gems == 0 and not g.playing, "途中でやめたときの中身が違う")


func _check_wardrobe() -> void:
	var locker := _fresh()
	locker.gems = 100
	check(not locker.buy(&"crown") and not locker.buy(&"fish") and locker.buy(&"straw") and not locker.buy(&"straw"), "買える物の判定が違う")
	check(locker.gems == 40, "値段が違う")
	locker.wear(&"straw")
	check(locker.is_wearing(&"straw"), "着られない")
	locker.wear(&"straw")
	check(locker.worn.is_empty(), "脱げない")
	locker.wear(&"crown")
	check(locker.worn.is_empty(), "持っていない物が着られる")


## 街を歩く。x まで進む
func _walk_to(x: float, limit := 600) -> void:
	while absf(game.town.me.x - x) > 0.4 and limit > 0:
		limit -= 1
		game.record = { dir = 1 if x > game.town.me.x else -1 }
		await frames(1)
	game.record = { dir = 0 }
	await frames(12)
	check(limit > 0, "x=%.1f まで歩けない（今 %.1f, %.1f）" % [x, game.town.me.x, game.town.me.y])


func _use() -> void:
	await tap(JOY_BUTTON_Y)
	await frames(6)


func _check_street() -> void:
	game.locker = _fresh()
	game.locker.gems = 200
	game.open_town()
	await frames(30)
	await shot("1_街")
	check(game.town.near().is_empty(), "始まってすぐに印が出ている")
	await _walk_to(37.0)
	await _use()
	check(game.lobby.visible, "門から設定が開かない")
	await shot("2_門")
	await tap(JOY_BUTTON_B)
	check(not game.lobby.visible and game._is_strolling(), "設定から街へ戻れない")

	await _walk_to(53.5)
	await shot("3_仕立て屋の前")
	await _use()
	check(game.tailor.visible, "仕立て屋が開かない")
	await tap(JOY_BUTTON_DPAD_RIGHT)
	await shot("4_仕立て屋")
	await tap(JOY_BUTTON_A)
	check(game.locker.is_wearing(&"straw") and game.locker.gems == 140, "買って着られない: %s" % game.locker.worn)
	await tap(JOY_BUTTON_B)
	check(game.town.me.worn.get(&"head") == &"straw", "街の自分が着替えていない")

	game.locker.pieces.assign([5, 6])
	game.locker.fresh.assign([5, 6])
	await _walk_to(27.0)
	await shot("5_壁画の前")
	await _use()
	check(game.mural.visible, "壁画が開かない")
	await tap(JOY_BUTTON_B)
	check(game.mural.visible, "かけらが入る前に閉じてしまう")
	await frames(60)
	await shot("6_壁画_入る")
	await frames(130)
	check(game.locker.fresh.is_empty(), "かけらが入らない")
	await tap(JOY_BUTTON_DPAD_UP)
	await shot("7_壁画")
	await tap(JOY_BUTTON_B)
	check(game._is_strolling(), "壁画から戻れない")

	# 井戸へ飛び込む
	await _walk_to(12.4)
	await shot("8_井戸")
	game.record = { dir = -1, jump = true, pressed = true }
	await frames(16)
	game.record = { dir = 0 }
	await frames(90)
	check(game.town.is_under() and game.town.me.on_ground, "井戸の底に着かない（%.1f, %.1f）" % [game.town.me.x, game.town.me.y])
	await _walk_to(19.0)
	await shot("9_賭場")
	await _use()
	check(game.dice.visible, "王様と勝負できない")
	var dice: DiceScreen = game.dice
	await shot("10_王様")
	dice.game.random.seed = _lucky_seed(5)
	for i in 5:
		await tap(JOY_BUTTON_A)
		await frames(30)
		if i == 0:
			await shot("11_振る")
			await tap(JOY_BUTTON_B)
			check(dice.visible, "勝負の途中で閉じてしまう")
		await frames(50)
		await shot("12_%d勝" % (i + 1))
		await frames(70)
	check(dice.game.is_bare(), "5回勝てない: %d" % dice.game.won)
	await tap(JOY_BUTTON_A)
	await frames(10)
	await shot("13_もらう")
	check(game.locker.has(&"skull") and not dice.game.playing, "王様の頭がもらえない")
	dice.game.random.seed = _lucky_seed(0)
	await tap(JOY_BUTTON_A)
	await frames(100)
	await shot("14_負け")
	check(not dice.game.playing, "負けても終わらない")
	await frames(60)
	await tap(JOY_BUTTON_B)
	check(game._is_strolling(), "賭場から戻れない")

	# 縄を登って帰る
	await _walk_to(10.5)
	game.record = { dir = 0, jump = true, pressed = true }
	await frames(200)
	game.record = { dir = 1, jump = true }
	await frames(60)
	game.record = { dir = 0 }
	await frames(40)
	check(not game.town.is_under() and game.town.me.on_ground, "井戸から出られない（%.1f, %.1f）" % [game.town.me.x, game.town.me.y])
	for item: StringName in Gamble.PRIZES:
		game.locker.worn[Wardrobe.TABLE[item].place] = item
	game.locker.pieces.assign(range(12))
	game._back_to_street()
	await _walk_to(24.0)
	await shot("15_王様の格好")
	await _use()
	await frames(5)
	await shot("16_壁画_完成")
	await tap(JOY_BUTTON_B)
	game.record = {}
	_reached_end = true


## 続けて wins 回勝つ（0なら、すぐ負ける）乱数の種を探す
func _lucky_seed(wins: int) -> int:
	for s in 3000:
		var g := Gamble.new()
		g.random.seed = s
		g.playing = true
		while g.won < maxi(wins, 1) and g.playing:
			g.roll()
		if g.won == wins:
			return s
	return 0
