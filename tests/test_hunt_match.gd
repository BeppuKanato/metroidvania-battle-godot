extends SceneTree
## モードB（お宝集め）を、CPUだけで最後まで通して数える。画面は描かない。
## 使い方: godot --headless --path . --script tests/test_hunt_match.gd -- 探索の分 試合数 人数（なければ2・3・4人）


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var minutes := float(args[0]) if args.size() > 0 else 10.0
	var games := int(args[1]) if args.size() > 1 else 3
	var failed := false
	for people: int in ([int(args[2])] if args.size() > 2 else [2, 3, 4]):
		var bad := PackedStringArray()
		var sum := { meets = 0.0, drops = 0.0, held = 0.0, shards = 0.0, bosses = 0.0, kills = 0.0, chests = 0.0, setup = 0.0, sword = 0, mallet = 0, bow = 0 }
		var used := { sword = 0, mallet = 0, bow = 0 }
		var glass := []      # ガラス越しの宝が取られた時刻（分）
		var first := []      # 全部の宝の取られた時刻（分）
		var brawl_decides := 0
		var spread := []
		var spent := 0
		var frames := 0
		for i in games:
			var t0 := Time.get_ticks_msec()
			var game: Hunt = Match.create(Stock.random_map(i), { mode = "B", people = people, minutes = minutes, level = 1, seed = i + 1, all_cpu = true, look = i % 3, arm = ["sword", "mallet", "bow"][i % 3] })
			sum.setup += Time.get_ticks_msec() - t0
			if game.windows.size() < Hunt.BEHIND_GLASS:
				bad.append("種%d:窓%d" % [i, game.windows.size()])
			if game.treasures.filter(func(t: Dictionary) -> bool: return t.at == Hunt.At.FLOOR).size() != 6:
				bad.append("種%d:最初の宝" % i)
			var keys := Mover.Keys.new()
			var taken := {}
			while game.phase != Match.Phase.END and game.frame < (minutes + 3.0) * 3600 * 1.6:
				keys.clear()
				game.events.clear()
				var t := Time.get_ticks_usec()
				game.tick(keys)
				spent += Time.get_ticks_usec() - t
				for n in game.treasures.size():
					if game.treasures[n].at == Hunt.At.HELD and not taken.has(n):
						taken[n] = game.frame / 3600.0
						first.append(taken[n])
						if not game.treasures[n].window.is_empty():
							glass.append(taken[n])
			frames += game.frame
			if game.phase != Match.Phase.END:
				bad.append("種%d:終わらない" % i)
				continue
			var held := 0
			for b in game.players:
				held += b.treasures
				sum.kills += b.kills
				for s: String in b.shards:
					sum.shards += float(b.shards[s]) / people
				used[b.gear.type] += 1
				if b.points != b.treasures + b.gain:
					bad.append("種%d:得点" % i)
			if held + game.remaining() != Hunt.TOTAL:
				bad.append("種%d:宝の数%d" % [i, held])
			sum[String(game.places[0].gear.type)] += 1
			var most := game.players.map(func(b: Fighter) -> int: return b.treasures)
			most.sort()
			spread.append("%s" % "-".join(most.map(func(n: int) -> String: return str(n))))
			if game.ranking[0].treasures < most[-1]:
				brawl_decides += 1
			sum.held += held
			sum.drops += game.stats.steals
			sum.meets += game.stats.meets * 2.0 / people
			sum.bosses += game.stats.bosses
			sum.chests += game.chests.filter(func(c: Dictionary) -> bool: return c.taken).size()
			game.dispose()
		failed = failed or not bad.is_empty()
		glass.sort()
		print("%d人 %d試合 異常:%s | 準備 %.1f秒 | 会う間隔 %.1f分 | 倒した %.1f 宝を落とした %.1f | 取られた宝 %.1f/10 | 1人のかけら %.1f | 中ボス %.1f 宝箱 %.1f | 宝が最多でない人の優勝 %d | 1コマ %.2fミリ秒" % [
			people, games, " ".join(bad) if bad else "なし", sum.setup / games / 1000.0, minutes * games / maxf(0.01, sum.meets), sum.kills / games, sum.drops / games, sum.held / games,
			sum.shards / games, sum.bosses / games, sum.chests / games, brawl_decides, spent / 1000.0 / frames])
		print("  ガラス越しの宝が取られた時刻（分） ", glass.map(func(m: float) -> float: return snappedf(m, 0.1)))
		print("  宝の分かれ方 ", spread, "  決戦の勝ち 剣%d/%d 槌%d/%d 弓%d/%d" % [sum.sword, used.sword, sum.mallet, used.mallet, sum.bow, used.bow])
	quit(1 if failed else 0)
