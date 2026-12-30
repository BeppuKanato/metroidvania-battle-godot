extends SceneTree
## モードBの速さの検査。人の走り、剣の3回斬り、CPUの移動、地図が変わっていないこと。
## 使い方: godot --headless --path . --script tests/test_tempo.gd

var failed := false


func check(ok: bool, text: String) -> void:
	failed = failed or not ok
	print("OK " if ok else "失敗 ", text)


func _init() -> void:
	var game: Hunt = Match.create(Stock.random_map(2), { mode = "B", people = 3, minutes = 2, seed = 5, look = 0, arm = "sword", rules = [&"brawl", &"flags", &"crown"] })
	game.next_round()
	game.left = 36000
	game.mobs.clear()
	game.bodies.assign([game.me])
	var me := game.me
	var keys := Mover.Keys.new()
	var lane := game._lairs[0]
	me.reset(Vector2(lane.left + 1.0, lane.y + 0.55))
	keys.dir = 1
	var most := 0.0
	for i in 25:
		game.stop = 0
		game.tick(keys)
		most = maxf(most, me.vx)
	check(absf(most - me.fast) < 0.3 and most > 12.0, "人の走り 秒速%.1fマス" % most)
	# 剣。続けて振って、3回目が出るまで
	me.reset(Vector2(lane.left + 3.0, lane.y + 0.55))
	me.cooldown.clear()
	var hits := []
	for i in 80:
		game.events.clear()
		game.stop = 0
		keys.clear()
		keys.skill = &"h0"
		game.tick(keys)
		for e: Dictionary in game.events:
			if e.what == &"arc":
				hits.append(i)
	check(hits.size() >= 3 and hits[2] - hits[0] < 28, "剣の3回斬りが当たるコマ %s" % [hits.slice(0, 3)])
	# CPU。迷宮を1分歩かせて、詰まらずに動けるか。前の速さと比べる
	var went := {}
	for tempo: bool in [false, true]:
		var total := 0.0
		var stuck := 0
		var bad := 0
		for map in 4:
			var g: Hunt = Match.create(Stock.random_map(map), { mode = "B", people = 4, minutes = 2, seed = 7, look = 0, arm = "sword", all_cpu = true, rules = [&"brawl", &"flags", &"crown"] })
			g.next_round()
			g.left = 36000
			var from := {}
			keys.clear()
			for i in 3600:
				g.events.clear()
				g.stop = 0
				for b in g.players:
					if not tempo:
						b.fast = Mover.RUN * 1.0
					var before := b.pos
					from[b.id] = from.get(b.id, before) if i % 600 else before
				var were := g.players.map(func(b: Fighter) -> Vector2: return b.pos)
				g.tick(keys)
				for n in g.players.size():
					var d: float = g.players[n].pos.distance_to(were[n])
					total += d if d < 3.0 else 0.0
					if i % 600 == 599 and g.players[n].pos.distance_to(from[g.players[n].id]) < 0.5 and g.players[n].hp > 0.0:
						stuck += 1
					if g.maze.is_solid(floori(g.players[n].x), floori(g.players[n].y)):
						bad += 1
			for b in g.players:
				for key: int in b.mind.bad:
					stuck += int(b.mind.bad[key] > 2)
			g.dispose()
		went[tempo] = total / 4.0 / 4.0 / 60.0
		print("  CPU %s: 秒速%.1fマス 詰まり%d 壁の中%d" % ["新しい速さ" if tempo else "元の速さ", went[tempo], stuck, bad])
		if tempo:
			check(stuck <= 3 and bad == 0, "CPUが詰まらず、壁にも埋まらない")
	check(went[true] > went[false] * 1.15, "CPUも速くなった（%.2f倍）" % (went[true] / went[false]))
	print("速さの検査 ", "失敗あり" if failed else "すべてOK")
	quit(1 if failed else 0)
