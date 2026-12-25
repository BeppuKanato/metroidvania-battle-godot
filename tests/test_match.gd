extends SceneTree
## CPUだけで試合を最後まで進めて、決着・得点・通貨・強化・奪い合いを数える。画面は描かない。
## 使い方: godot --headless --path . --script tests/test_match.gd -- 探索の分 試合数 ラウンド数


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var minutes := float(args[0]) if args.size() > 0 else 3.0
	var games := int(args[1]) if args.size() > 1 else 3
	var rounds := int(args[2]) if args.size() > 2 else 3
	var failed := false
	for people: int in [2, 3, 4]:
		var total := { meets = 0.0, steals = 0.0, coins = 0.0, roads = 0.0, skills = 0.0, stars = 0.0, chests = 0.0 }
		var comeback := 0
		var bad := PackedStringArray()
		var spent := 0
		var frames := 0
		var slowest := 0
		for i in games:
			var stock := Stock.random_map(i)
			var game := Match.create(stock, { people = people, minutes = minutes, rounds = rounds, level = 1, seed = i + 1, all_cpu = true })
			var first: Fighter = null
			var limit := int((minutes + 3.0) * 3600 * rounds * 1.6)
			var keys := Mover.Keys.new()
			while game.phase != Match.Phase.END and game.frame < limit:
				if game.phase == Match.Phase.SHOP:
					if game.round_now == 1:
						first = game.places[0]
					for b in game.players:
						if b.coins < 0:
							bad.append("種%d:通貨" % i)
					game.next_round()
				keys.clear()
				game.events.clear()
				var t := Time.get_ticks_usec()
				game.tick(keys)
				t = Time.get_ticks_usec() - t
				spent += t
				slowest = maxi(slowest, t)
			frames += game.frame
			if game.phase != Match.Phase.END or game.ranking.size() != people:
				bad.append("種%d:終わらない" % i)
				continue
			var points := 0
			for b in game.players:
				points += b.points
				total.skills += float(b.skills().size()) / people
				for s: StringName in b.stars:
					total.stars += float(b.stars[s]) / people
			if points != people * (people - 1) / 2 * (rounds + 1 if rounds > 1 else 1):
				bad.append("種%d:得点%d" % [i, points])
			if first and game.ranking[0] != first:
				comeback += 1
			total.meets += game.stats.meets * 2.0 / people
			total.steals += game.stats.steals
			total.coins += float(game.stats.coins) / people
			total.roads += game.stats.roads
			total.chests += game.chests.filter(func(c: Dictionary) -> bool: return c.taken).size()
			game.dispose()
		failed = failed or not bad.is_empty()
		print("%d人 %d試合 異常:%s | 会う間隔 %.1f分 | 奪った技 %.1f | 1人が得た通貨 %.0f | 開いた道 %.1f | 開いた宝箱 %.1f | 最後の技 %.1f ★%.1f | 1回目の勝者以外が優勝 %d | 1コマ 平均%.2f 最大%.0fミリ秒" % [
			people, games, " ".join(bad) if bad else "なし", minutes * rounds * games / maxf(0.01, total.meets), total.steals / games, total.coins / games,
			total.roads / games, total.chests / games, total.skills / games, total.stars / games, comeback, spent / 1000.0 / frames, slowest / 1000.0])
	quit(1 if failed else 0)
