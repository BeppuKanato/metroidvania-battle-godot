extends SceneTree
## CPU同士を、でたらめな技の組み合わせで何度も乱闘させて、勝ちすぎる技・負けすぎる技がないかを見る。
## 2人は1対1、4人は全員の乱闘。勝率は、その技を持っていた人が勝った割合（公平なら2人で50%、4人で25%）。
## 使い方: godot --headless --path . --script tests/test_balance.gd -- 回数


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var games := int(args[0]) if args.size() > 0 else 300
	for people: int in [2, 4]:
		var tried := {}
		var won := {}
		var frames := 0
		var game := Match.create(Stock.random_map(0), { people = people, rounds = 1, minutes = 1, level = 1, seed = people, all_cpu = true })
		var keys := Mover.Keys.new()
		for i in games:
			game.phase = Match.Phase.EXPLORE
			for b in game.players:
				_give_random(game, b)
			game._to_hall()
			while game.phase != Match.Phase.END:
				keys.clear()
				game.events.clear()
				game.tick(keys)
				frames += 1
			for b in game.players:
				for skill in b.skills():
					tried[skill] = tried.get(skill, 0) + 1
					if game.places[0] == b:
						won[skill] = won.get(skill, 0) + 1
		var rows := []
		for skill: StringName in tried:
			rows.append([100.0 * won.get(skill, 0) / tried[skill], skill, tried[skill]])
		rows.sort()
		rows.reverse()
		print("%d人の乱闘 %d回、1回 平均%.0f秒" % [people, games, frames / 60.0 / games])
		for row: Array in rows:
			print("  %s %s　勝率 %.0f%%（%d回）" % [Skills.KIND_NAMES[Skills.kind(row[1])], Skills.title(row[1]), row[0], row[2]])
		game.dispose()
	quit()


func _give_random(game: Match, b: Fighter) -> void:
	var pool := Skills.collectable()
	game._shuffle(pool)
	b.hands.assign([&"", &"", &"", &"", &""])
	b.stars.clear()
	for skill in pool:
		var slot := b.room_for(skill)
		if slot >= 0:
			b.hands[slot] = skill
