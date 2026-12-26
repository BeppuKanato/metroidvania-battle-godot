extends SceneTree
## イベントと特別なアイテムの検査。
## 使い方: godot --headless --path . --script tests/test_events.gd

var failed := false
var keys := Mover.Keys.new()


func check(ok: bool, text: String) -> void:
	failed = failed or not ok
	print("OK " if ok else "失敗 ", text)


func _init() -> void:
	var wrong := 0
	for i in 300: # 予定の作り方
		var m := Match.new()
		m.random.seed = i
		var plan := Happening.make_plan(m)
		var all: Array = plan[2] + plan[3]
		if plan[2].size() != 1 or plan[3].size() != 2 or not &"gift" in all or all[0] == all[1] or all[1] == all[2] or all[0] == all[2]:
			wrong += 1
		if &"bounty" in plan[3] and &"underdog" in plan[3]:
			wrong += 1
	check(wrong == 0, "2ラウンド目に1つ、3ラウンド目に2つ。特別なアイテムは必ず出る")
	for kind: StringName in Happening.KINDS:
		_play(kind)
	_gifts()
	print("イベントの検査 ", "失敗あり" if failed else "すべてOK")
	quit(1 if failed else 0)


func _make(people := 3) -> Match:
	var game := Match.create(Stock.random_map(2), { people = people, minutes = 3, seed = 5 })
	for b in game.players:
		b.is_cpu = false
	return game


func run(game: Match, frames: int) -> void:
	for i in frames:
		game.stop = 0
		keys.clear()
		for b in game.players: # 途中で倒れないように
			if game.phase == Match.Phase.EXPLORE:
				b.hp = b.max_hp
		game.tick(keys)


func _play(kind: StringName) -> void:
	var game := _make()
	game.players[0].points = 4
	game.players[1].points = 2
	for c in game.chests.slice(0, 1):
		c.taken = true
	Happening._announce(game, kind)
	check(game.happening.kind == kind and game.happening.soon, Happening.KINDS[kind].soon + "（予告）")
	run(game, int(game.happening.left) + 2)
	match kind:
		&"gift": check(game.gifts.size() == 1, "アイテムが落ちている")
		&"refill": check(not game.chests[0].taken, "宝箱が閉じて、また取れる")
		&"rush":
			var before := game.coins.size()
			run(game, 600)
			check(game.coins.size() > before + 20, "通貨が出続ける")
			run(game, 1000)
			check(game.happening.is_empty(), "時間が来たら終わる")
		&"bounty":
			var coins := game.players[1].coins
			game.wound(game.players[0], 9999, 0, game.players[1])
			check(game.players[1].coins >= coins + Happening.BOUNTY and game.happening.is_empty(), "1位を倒すと賞金が入る")
		&"underdog":
			var h := game.happening
			check(h.who == game.players[2], "最下位の人が選ばれる")
			game.players[0].place(h.x, h.y)
			run(game, 3)
			check(not game.happening.is_empty(), "ほかの人は取れない")
			game.players[2].place(h.x, h.y)
			run(game, 3)
			check(game.players[2].shards.hp == 1 and game.happening.is_empty(), "最下位の人は、3種のかけらが手に入る")
		&"king":
			var king: Fighter = game.happening.body
			check(king.max_hp == Boss.HP * 2.0 and king in game.bodies, "体力が倍の王が現れる")
			game.wound(king, 9999, 0, game.players[0])
			run(game, 2)
			check(game.orbs[-1].star == 3 or game.orbs.any(func(o: Dictionary) -> bool: return o.star == 3), "倒すと★3の技が出る")
	game.dispose()


func _gifts() -> void:
	var game := _make()
	game.players[1].gift = &"giant"
	game.wound(game.players[1], 9999, 0, game.players[0])
	check(game.players[0].gift == &"giant" and game.players[1].gift == &"", "倒すと、特別なアイテムを奪える")
	Happening.use_gift(game, game.players[0])
	check(game.players[0].gift == &"giant", "探索中は使えない")
	game._to_hall()
	run(game, 160)
	var me := game.players[0]
	var foe := game.players[2]
	keys.clear()
	keys.skill = &"gift"
	game.tick(keys)
	check(me.giant > 0 and me.box().size.y > 1.5, "乱闘で使うと、大きくなる")
	run(game, Happening.GIANT_TIME + 5)
	check(me.giant == 0 and me.box().size.y < 1.0, "時間が来たら元に戻る")
	foe.invincible = 0
	var hp := foe.hp
	me.gift = &"storm"
	Happening.use_gift(game, me)
	run(game, Happening.STORM_WARN + 1)
	check(foe.hp < hp and me.gift == &"", "天の雷は相手に当たる")
	foe.gift = &"double"
	foe.invincible = 0
	game.wound(foe, 9999, 0, me)
	check(foe.hp == foe.max_hp * 0.5 and foe.gift == &"", "身代わりで1回だけ復活する")
	game.wound(foe, 9999, 0, me)
	check(foe.hp <= 0.0, "2回目は復活しない")
	game.dispose()
