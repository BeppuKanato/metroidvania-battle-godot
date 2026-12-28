extends SceneTree
## モードB（お宝集め）を、CPUだけで最後まで通して数える。画面は描かない。
## 使い方: godot --headless --path . --script tests/test_hunt_match.gd -- 探索の分 試合数 人数（なければ2・3・4人）


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var minutes := float(args[0]) if args.size() > 0 else 2.0
	var games := int(args[1]) if args.size() > 1 else 3
	var failed := false
	for people: int in ([int(args[2])] if args.size() > 2 else [2, 3, 4]):
		var bad := PackedStringArray()
		var sum := { meets = 0.0, drops = 0.0, held = 0.0, bosses = 0.0, kills = 0.0, chests = 0.0, perks = 0.0, specials = 0.0, events = 0.0, coins = 0.0, skills = 0.0, arms = 0.0 }
		var used := {}   # 武器やキャラ → [使った数, 決戦の勝ち, 優勝, 宝]
		var chosen := {} # パッシブ → 数
		var when := []   # パッシブを手に入れた時刻（分）
		var taken_at := []
		var spread := []
		var comeback := 0
		var spent := 0
		var worst := 0
		var rule_row := {}
		var wins := {}
		var purse := []
		var frames := 0
		for i in games:
			var game: Hunt = Match.create(Stock.random_map(i), { mode = "B", people = people, minutes = minutes, level = 1, seed = i + 1, all_cpu = true, look = i % 4, arm = ["sword", "mallet", "bow"][i % 3] })
			var keys := Mover.Keys.new()
			var taken := {}
			while game.phase != Match.Phase.END and game.frame < (minutes + 3.0) * 3600 * 5:
				keys.clear()
				if game.phase == Match.Phase.SHOP:
					if game.round_now > 0 and not game._opening:
						var name: String = Contest.RULES[game.rule].name
						var row: Array = rule_row.get_or_add(name, [0, 0, []])
						row[0] += 1
						row[2].append("-".join(game.places.map(func(b: Fighter) -> String: return str(b.tally))))
						for b in game.players:
							wins.get_or_add(name, {}).get_or_add(Arms.LOOKS[b.look].name, [0, 0])[0] += 1
						wins[name][Arms.LOOKS[game.places[0].look].name][1] += 1
					for b in game.players:
						when.append(b.perks.size())
						purse.append(b.coins)
					game.next_round()
				game.events.clear()
				var t := Time.get_ticks_usec()
				game.tick(keys)
				t = Time.get_ticks_usec() - t
				spent += t
				worst = maxi(worst, t)
				for n in game.treasures.size():
					if game.treasures[n].at == Hunt.At.HELD and not taken.has(n):
						taken[n] = true
						taken_at.append(snappedf(game.frame / 3600.0, 0.1))
			frames += game.frame
			if game.phase != Match.Phase.END:
				bad.append("種%d:終わらない" % i)
				continue
			var held := 0
			for b in game.players:
				held += b.treasures
				sum.kills += b.kills
				sum.skills += float(b.hands.slice(1).filter(func(s: StringName) -> bool: return s != &"").size()) / people
				sum.arms += (1.0 if b.hands[0] != &"arm_std" else 0.0) / people
				for perk in b.perks:
					chosen[perk] = chosen.get(perk, 0) + 1
				for key: String in [Arms.TYPES[b.gear.type].name, Arms.LOOKS[b.look].name]:
					var row: Array = used.get_or_add(key, [0, 0, 0, 0])
					row[0] += 1
					row[1] += 1 if game.places[0] == b else 0
					row[2] += 1 if game.ranking[0] == b else 0
					row[3] += b.treasures
				if b.points != b.treasures + b.won:
					bad.append("種%d:得点" % i)
			if held + game.remaining() != game.total() or game.treasures.size() != game.total():
				bad.append("種%d:宝の数%d" % [i, held])
			var most := game.players.map(func(b: Fighter) -> int: return b.treasures)
			most.sort()
			spread.append("-".join(most.map(func(n: int) -> String: return str(n))))
			if game.ranking[0].treasures < most[-1]:
				comeback += 1
			sum.held += held
			sum.drops += game.stats.steals
			sum.meets += game.stats.meets * 2.0 / people
			sum.coins += float(game.stats.coins) / people
			for key: String in ["bosses", "perks", "specials", "events"]:
				sum[key] += game.stats[key]
			sum.chests += game.chests.filter(func(c: Dictionary) -> bool: return c.taken).size()
			game.dispose()
		failed = failed or not bad.is_empty()
		when.sort()
		taken_at.sort()
		print("%d人 %d試合 異常:%s | 会う間隔 %.1f分 | 倒した %.1f 宝が動いた %.1f | 取られた宝 %.1f/12 | 1人あたり: パッシブ %.1f スキル %.1f 武器を替えた %.0f%% コイン %.0f スペシャル %.1f | 中ボス %.1f 宝箱 %.1f イベント %.1f | 宝が最多でない人の優勝 %d | 1コマ %.2f（最長 %.0f）ミリ秒" % [
			people, games, " ".join(bad) if bad else "なし", minutes * 3 * games / maxf(0.01, sum.meets), sum.kills / games, sum.drops / games, sum.held / games,
			sum.perks / games / people, sum.skills / games, sum.arms / games * 100, sum.coins / games, sum.specials / games / people, sum.bosses / games, sum.chests / games, sum.events / games, comeback, spent / 1000.0 / frames, worst / 1000.0])
		print("  宝の分かれ方 ", spread)
		print("  宝の時刻（分） ", taken_at.slice(0, 200))
		print("  ルールごとの成績 ", rule_row)
		print("  ルールごとの、キャラの [出た, 勝った] ", wins)
		print("  店を出るときのパッシブの数 ", when.slice(0, 60), " 残ったコイン ", purse.slice(0, 60))
		print("  [使った, 決戦の勝ち, 優勝, 宝の合計] ", used)
		print("  パッシブ ", chosen)
	quit(1 if failed else 0)
