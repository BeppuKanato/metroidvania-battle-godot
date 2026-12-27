extends SceneTree
## モードB（お宝集め）のルールの検査。
## 使い方: godot --headless --path . --script tests/test_hunt.gd

var failed := false
var keys := Mover.Keys.new()


func check(ok: bool, text: String) -> void:
	failed = failed or not ok
	print("OK " if ok else "失敗 ", text)


func make(map := 2, arm := "sword") -> Hunt:
	var game: Hunt = Match.create(Stock.random_map(map), { mode = "B", people = 3, minutes = 10, seed = 5, look = 1, arm = arm })
	for b in game.players:
		b.is_cpu = false
	game.mobs.clear()
	game.bodies.assign(game.players)
	game.orbs.clear()
	return game


func run(game: Hunt, frames: int, skill := &"") -> void:
	for i in frames:
		game.stop = 0
		keys.clear()
		keys.skill = skill if i == 0 else &""
		game.tick(keys)


## 2人を、広い床で向かい合わせる
func face(game: Hunt, gap: float) -> Array[Fighter]:
	var lane := game._lairs[0]
	var a := game.players[0]
	var b := game.players[1]
	a.reset(Vector2(lane.left + 1.5, lane.y + 0.55))
	b.reset(Vector2(lane.left + 1.5 + gap, lane.y + 0.55))
	a.cooldown.clear()
	a.face = 1
	return [a, b]


func _init() -> void:
	_windows()
	_treasures()
	_later()
	_gear()
	_magic()
	print("モードBのルール ", "失敗あり" if failed else "すべてOK")
	quit(1 if failed else 0)


func _windows() -> void:
	var wrong := PackedStringArray()
	for i in Stock.files().size():
		var game := make(i)
		if game.windows.size() != 4:
			wrong.append("地図%d:%d個" % [i, game.windows.size()])
		var reach := game.scout.reach(PackedInt32Array([game.world.spots[game.world.starts[0]][0]]))
		for t in game.treasures:
			if t.at == Hunt.At.FLOOR and not reach.has(t.cell):
				wrong.append("地図%d:行けない宝" % i)
		for w in game.windows:
			if w.walk < Windows.FAR or w.cells.size() < 3 or Array(w.cells).any(func(c: int) -> bool: return game.world.solid[c] == 0 or not game.world.glass.has(c)):
				wrong.append("地図%d:窓" % i)
		game.dispose()
	check(wrong.is_empty(), "どの地図でも、ガラス越しの宝が4個あり、遠回りすれば必ず行ける %s" % " ".join(wrong))


func _treasures() -> void:
	var game := make()
	var a := game.players[0]
	var b := game.players[1]
	for n in 2:
		var t := game.treasures[n]
		a.reset(Vector2(t.x, t.y))
		run(game, 2)
	check(a.treasures == 2 and game.remaining() == 8, "触れると宝が手に入り、残りが減る")
	a.shards.attack = 3
	a.safe_cell = game.spot(game.world.starts[0])
	b.reset(game.world.center(game.spot(game.world.starts[1])))
	a.invincible = 0
	game.wound(a, 9999, 0, b)
	var dropped := game.treasures.filter(func(t: Dictionary) -> bool: return t.at == Hunt.At.FLOOR and t.open)
	check(a.treasures == 1 and b.treasures == 0 and dropped.size() == 1, "倒されると、宝が1つだけ床に落ちる")
	check(a.shards.attack == 3, "倒されても、かけらは減らない")
	b.reset(Vector2(dropped[0].x, dropped[0].y))
	run(game, 60)
	check(b.treasures == 1, "落ちた宝は、誰でも拾える")
	run(game, Match.RESPAWN)
	a.invincible = 0
	check(a.hp > 0.0 and a.guarded > 0, "復活する")
	game.wound(a, 9999, 0, b)
	check(a.treasures == 1, "復活してすぐは、宝を落とさない")
	game._to_hall()
	run(game, 160)
	for o: Fighter in [game.players[2], b]:
		o.invincible = 0
		game.wound(o, 9999, 0, a)
	run(game, 2)
	check(game.phase == Match.Phase.END and a.points == a.treasures + 4 and b.points == b.treasures + 2 and game.players[2].points == 1, "得点 = 宝の数 + 決戦の順位（4・2・1点）")
	game.dispose()


func _later() -> void:
	var game := make()
	var seen := []
	for i in 36000:
		game.stop = 0
		keys.clear()
		for b in game.players:
			b.invincible = 9
		game.tick(keys)
		for e in game.events:
			if e.what == &"happening":
				seen.append([e.soon, e.kind])
		game.events.clear()
		if game.phase != Match.Phase.EXPLORE:
			break
	check(seen.size() == 8 and seen.filter(func(s: Array) -> bool: return s[1] == &"king").size() == 2, "途中の宝は4回。予告してから現れ、1回は番人の王")
	check(game.treasures.all(func(t: Dictionary) -> bool: return t.at != Hunt.At.LATER), "10個すべてが現れる")
	game.dispose()
	game = make()
	game.left = roundi(36000 * 0.42) + 1
	game.happening = { kind = &"king", soon = true, left = 1, room = 0, cell = -1, x = 0.0, y = 0.0, lane = game.spare_lane() }
	run(game, 1)
	var king: Fighter = game.happening.body
	game.wound(king, 9999, 0, game.players[0])
	check(game.treasures.any(func(t: Dictionary) -> bool: return t.at == Hunt.At.FLOOR and t.open), "番人の王を倒すと、宝が落ちる")
	game.dispose()


func _gear() -> void:
	for type: StringName in Arms.TYPES:
		var game := make(2, type)
		var hits := {}
		for variant: StringName in Arms.VARIANTS:
			var two := face(game, 2.0 if type != &"bow" else 5.0)
			two[0].hands[0] = variant
			game.refit(two[0])
			two[1].max_hp = 500
			two[1].hp = 500
			var ready := 0
			run(game, 1, &"h0")
			while two[1].hp == 500 and ready < 90:
				run(game, 1)
				ready += 1
			hits[variant] = [500 - two[1].hp, ready]
		check(hits.arm_heavy[0] > hits.arm_std[0] and hits.arm_std[0] > hits.arm_light[0] and hits.arm_heavy[1] > hits.arm_light[1], "%s: 重い武器ほど強くて遅い %s" % [Arms.TYPES[type].name, hits])
		game.dispose()
	var game := make()
	var me := face(game, 8.0)[0]
	run(game, 20)
	game._drop_orb(game.world.cell_at(me.x, me.y), &"arm_long", 0)
	run(game, 2)
	check(me.hands[0] == &"arm_std" and not me.on_orb.is_empty(), "違う武器は、勝手には持ち替えない")
	run(game, 1, &"h0")
	check(me.hands[0] == &"arm_long" and me.gear.reach > 1.3 and game.orbs[-1].skill == &"arm_std", "武器のボタンで持ち替え、前の武器は足元に残る")
	game._drop_orb(game.world.cell_at(me.x, me.y), &"arm_long", 0)
	run(game, 70)
	check(me.star(&"arm_long") == 1, "同じ武器を拾うと強化になる")
	var hp := me.max_hp
	for stat: String in Hunt.HUNT_SHARDS:
		game.take_shard(me, stat)
	check(me.max_hp > hp and me.quick > 1.0 and me.spring > Arms.LOOKS[1].leap, "かけら5種で、それぞれ強くなる")
	game.dispose()


func _magic() -> void:
	var game := make()
	for spell: StringName in Hunt.SPELLS:
		var two := face(game, 4.0)
		var a := two[0]
		var b := two[1]
		a.hands[1] = spell
		run(game, 1, &"h1")
		match spell:
			&"fire":
				run(game, 40)
				check(b.hp < b.max_hp and b.burn > 0, "炎は燃える")
			&"ice":
				run(game, 40)
				check(b.hp < b.max_hp and b.slow > 0 and b.stun < 15, "氷は動きを鈍らせるが、動けなくはしない")
			&"thunder":
				run(game, 20)
				check(b.max_hp - b.hp > 15, "雷は威力が高い")
			&"shield":
				var hp := a.hp
				game.wound(a, 25, 9, b)
				check(a.hp == hp and a.stun == 0, "盾がダメージを受け止める")
				game.wound(a, 30, 9, b)
				check(a.hp == hp - 15, "受け止める量には限りがある")
			&"counter": check(a.guard > 0, "反射の構え")
			&"wind":
				run(game, 1)
				check(a.run > a.fast * 1.2 and a.leap > a.spring, "風で速く、高く跳べる")
			&"seek": check(not game.sought(a).is_empty(), "探知で宝の方向が分かる")
	game.dispose()
