extends SceneTree
## モードB（お宝集め）のルールの検査。
## 使い方: godot --headless --path . --script tests/test_hunt.gd

var failed := false
var keys := Mover.Keys.new()


func check(ok: bool, text: String) -> void:
	failed = failed or not ok
	print("OK " if ok else "失敗 ", text)


func make(map := 2, arm := "sword", look := 0) -> Hunt:
	var game: Hunt = Match.create(Stock.random_map(map), { mode = "B", people = 3, minutes = 10, seed = 5, look = look, arm = arm })
	for b in game.players:
		b.is_cpu = false
	game.mobs.clear()
	game.bodies.assign(game.players)
	game.orbs.clear()
	game.plan.clear()
	return game


func run(game: Hunt, frames: int, skill := &"", dir := 0) -> void:
	for i in frames:
		game.stop = 0
		keys.clear()
		keys.dir = dir
		keys.skill = skill if i == 0 else &""
		game.tick(keys)


## 2人を、広い床で向かい合わせる
func face(game: Hunt, gap: float) -> Array[Fighter]:
	var lane := game._lairs[0]
	var a := game.players[0]
	var b := game.players[1]
	for one: Fighter in [a, b]:
		one.cooldown.clear()
		one.perks.clear()
		one.max_hp = 1000.0
	a.reset(Vector2(lane.left + 1.5, lane.y + 0.55))
	b.reset(Vector2(lane.left + 1.5 + gap, lane.y + 0.55))
	b.since_attack = 0
	game.shots.clear()
	game.zones.clear()
	a.face = 1
	return [a, b]


func lost(b: Fighter) -> float:
	return b.max_hp - b.hp


func _init() -> void:
	_place()
	_treasures()
	_arms()
	_skills()
	_perks()
	_vendor()
	_specials()
	_events()
	print("モードBのルール ", "失敗あり" if failed else "すべてOK")
	quit(1 if failed else 0)


func _place() -> void:
	var wrong := PackedStringArray()
	for i in Stock.files().size():
		var game := make(i)
		var reach := game.scout.reach(PackedInt32Array([game.world.spots[game.world.starts[0]][0]]))
		var floor_ones := game.treasures.filter(func(t: Dictionary) -> bool: return t.at == Hunt.At.FLOOR)
		if floor_ones.size() != 6 or game.machines.size() != 4 or game.chests.size() < 12:
			wrong.append("地図%d:数%d/%d/%d" % [i, floor_ones.size(), game.machines.size(), game.chests.size()])
		for thing: Dictionary in floor_ones + game.machines + game.chests:
			if not reach.has(thing.cell):
				wrong.append("地図%d:行けない" % i)
		for t: Dictionary in floor_ones:
			if (t.hint as Vector2).distance_to(Vector2(t.x, t.y)) > Hunt.HINT:
				wrong.append("地図%d:輪の外" % i)
		game.dispose()
	check(wrong.is_empty(), "どの地図でも、宝6・自販機4・宝箱があって全部行ける。宝は地図の輪の中 %s" % " ".join(wrong))


func _treasures() -> void:
	var game := make()
	var a := game.players[0]
	var b := game.players[1]
	for n in 3:
		var t := game.treasures[n]
		a.reset(Vector2(t.x, t.y))
		run(game, 2)
	check(a.treasures == 3 and game.remaining() == 7, "触れると宝が手に入り、残りが減る")
	a.coins = 40
	a.perks.assign([&"chase"])
	a.safe_cell = game.spot(game.world.starts[0])
	b.reset(game.world.center(game.spot(game.world.starts[1])))
	a.invincible = 0
	game._on_down(a, b)
	a.hp = 0.0
	var dropped := game.treasures.filter(func(t: Dictionary) -> bool: return t.at == Hunt.At.FLOOR and t.open)
	check(a.treasures == 2 and dropped.size() == 1, "倒されると、宝が1つだけ床に落ちる")
	check(a.coins == 20 and game.coins.reduce(func(s: int, c: Dictionary) -> int: return s + c.value, 0) == 20 and a.perks.size() == 1, "コインは半分落とし、パッシブは減らない")
	b.reset(Vector2(dropped[0].x, dropped[0].y))
	run(game, 60)
	check(b.treasures == 1, "落ちた宝は、誰でも拾える")
	run(game, Match.RESPAWN)
	check(a.hp > 0.0 and a.guarded > 0, "復活する")
	game._on_down(a, b)
	check(a.treasures == 2, "復活してすぐは、宝を落とさない")
	a.guarded = 0
	a.perks.assign([&"greed"])
	game._on_down(a, b)
	check(a.treasures == 0, "欲張りなら、2つ落とす")
	a.reset(game.world.center(a.safe_cell))
	game._to_hall()
	run(game, 160)
	for o: Fighter in [game.players[2], b]:
		o.hp = 0.0
		game._on_down(o, a)
	run(game, 2)
	check(game.phase == Match.Phase.END and a.points == a.treasures + 4 and b.points == b.treasures + 2 and game.players[2].points == 1, "得点 = 宝の数 + 決戦の順位（4・2・1点）")
	game.dispose()


func _arms() -> void:
	for type: StringName in Arms.TYPES:
		var game := make(2, type)
		var out := {}
		for variant: StringName in Arms.VARIANTS:
			var two := face(game, 1.3 if type != &"bow" else 5.0)
			two[0].hands[0] = variant
			game.refit(two[0])
			two[0].max_hp = 1000.0
			var most := 0.0
			for i in 60 * 8: # 8秒間、当て続ける
				var before := two[1].hp
				two[1].invincible = 0
				two[1].x = two[0].x + (1.3 if type != &"bow" else 5.0)
				two[1].push = 0.0
				run(game, 1, &"h0")
				most = maxf(most, before - two[1].hp)
			out[variant] = [roundi(most), roundi(lost(two[1]) / 8.0)]
		check(out.arm_heavy[0] > out.arm_std[0] and out.arm_std[0] > out.arm_light[0], "%s: 重い武器ほど一撃が強い [一撃, 1秒あたり] %s" % [Arms.TYPES[type].name, out])
		game.dispose()
	var game := make()
	var me := face(game, 30.0)[0]
	var free := []
	for near in [true, false]:
		me.act = &""
		me.chain_left = 0
		for swing in 3:
			game.players[1].x = me.x + (1.3 if near else 30.0)
			game.players[1].invincible = 0
			me.cooldown.clear()
			run(game, 1, &"h0")
			var time := 0
			while me.act != &"" and time < 200:
				run(game, 1)
				time += 1
			if swing == 2:
				free.append(time)
	check(free[1] - free[0] >= 28, "剣の3振り目は、外すと隙ができる %s" % [free])
	game._drop_orb(game.world.cell_at(me.x, me.y), &"arm_long", 0)
	game.players[1].x = me.x + 20.0
	run(game, 4)
	check(me.hands[0] == &"arm_std" and not me.on_orb.is_empty(), "違う武器は、勝手には持ち替えない")
	game.events.clear()
	run(game, 1, &"h0")
	check(me.hands[0] == &"arm_long" and me.gear.reach > 1.3 and game.orbs[-1].skill == &"arm_std", "武器のボタンで持ち替え、前の武器は足元に残る")
	check(game.events.any(func(e: Dictionary) -> bool: return e.what == &"change" and "射程+40%" in e.text), "何が変わったかを、文字で伝える")
	game.dispose()
	game = make(2, "bow")
	me = face(game, 20.0)[0]
	var shots := 0
	for i in 300:
		if me.reload > 0:
			break
		var had := me.arrows
		run(game, 1, &"h0")
		shots += 1 if me.arrows < had else 0
	check(shots == 5 and me.reload > 0 and not game.use(me, &"h0"), "弓は5本撃ち切ると、しばらく撃てない")
	run(game, 121)
	check(me.arrows == 5, "矢が全部戻る")
	run(game, 1, &"h0")
	run(game, 20)
	check(me.arrows == 4, "1本撃つと減る")
	run(game, 70)
	check(me.arrows == 5, "撃つのをやめていると、少しずつ戻る")
	game.dispose()


func _skills() -> void:
	var game := make()
	for skill: StringName in Skills.HUNT:
		var two := face(game, 4.0)
		var a := two[0]
		var b := two[1]
		a.hands[2] = skill
		run(game, 1, &"h2")
		check(a.cooldown.get(skill, 0) >= 470, "%s: 待ち時間は8秒以上" % Skills.title(skill))
		match skill:
			&"fire":
				run(game, 40)
				check(lost(b) >= 24 and b.burn > 0, "火の玉は痛くて燃える %d" % lost(b))
			&"ice":
				run(game, 40)
				check(b.slow > 0 and b.stun < 15, "氷は動きを鈍らせるが、動けなくはしない")
			&"thunder":
				run(game, 20)
				check(lost(b) >= 20, "雷 %d" % lost(b))
			&"bomb":
				var from := b.x
				run(game, 70)
				check(lost(b) > 5 and lost(b) < 15 and absf(b.x - from) > 3.0, "爆弾は弱いが、大きく吹き飛ばす %.1fマス" % absf(b.x - from))
			&"gravity":
				b.x = a.x + 7.0
				run(game, 70)
				check(b.caught > 0, "引力につかまる")
			&"trap":
				run(game, 60)
				b.x = game.zones[-1].x
				run(game, 2)
				check(b.stun > 60, "罠で止まる")
			&"wall":
				var cells := game.zones[-1].cells.duplicate()
				check(cells.size() >= 3 and Array(cells).all(func(c: int) -> bool: return game.maze.solid[c] == 1), "石の壁が道をふさぐ")
				run(game, 301)
				check(Array(cells).all(func(c: int) -> bool: return game.maze.solid[c] == 0), "石の壁は5秒で消える")
			&"shield":
				var hp := a.hp
				game.wound(a, 25, 9, b)
				check(a.hp == hp and a.stun == 0, "盾がダメージを受け止める")
				game.wound(a, 30, 9, b)
				check(a.hp == hp - 25, "受け止める量には限りがある")
			&"wind":
				run(game, 1)
				check(a.run > a.fast * 1.2 and a.leap > a.spring, "風で速く、高く跳べる")
			&"decoy":
				run(game, 40)
				a.x += 6.0
				b.reset(Vector2(game.zones[-1].x, game.zones[-1].y))
				run(game, 2)
				check(lost(b) > 20, "偽の宝に触ると爆発する")
	game.dispose()


## 武器で1回殴ったときのダメージ
func poke(game: Hunt, a: Fighter, b: Fighter) -> float:
	b.invincible = 0
	b.x = a.x + 1.3
	a.cooldown.erase(&"slash")
	a.act = &""
	a.chain_left = 0
	var before := b.hp
	run(game, 1, &"h0")
	run(game, 5)
	return before - b.hp


func _perks() -> void:
	var game := make()
	var plain := 0.0
	var works := {}
	for perk: StringName in [&""] + Perks.TABLE.keys():
		var two := face(game, 1.3)
		var a := two[0]
		var b := two[1]
		a.hands[1] = &"thunder"
		a.hands[2] = &"ice"
		if perk != &"":
			a.perks.append(perk)
		match perk:
			&"": plain = poke(game, a, b)
			&"chase":
				b.slow = 100
				works[perk] = is_equal_approx(poke(game, a, b), plain * 1.5)
			&"drive", &"echo":
				a.cooldown[&"ice"] = 400
				for i in 3:
					b.x = a.x + 1.3
					a.cooldown.erase(&"slash")
					run(game, 1, &"h0")
					run(game, 13)
				works[perk] = a.cooldown[&"ice"] < 260 if perk == &"drive" else b.slow > 0
			&"steady", &"ember":
				run(game, 1, &"h1")
				run(game, 14)
				works[perk] = a.steady > 0 if perk == &"steady" else b.burn > 0
			&"gust":
				b.x = a.x + 14.0
				run(game, 1, &"dash")
				run(game, 14)
				a.x = b.x - 10.0
				run(game, 1, &"h0")
				works[perk] = game.shots.any(func(s: Battle.Shot) -> bool: return s.kind == &"gust" and s.strong)
			&"greed":
				a.treasures = 2
				works[perk] = is_equal_approx(poke(game, a, b), plain * 1.16)
				a.treasures = 0
			&"spark":
				var sum := 0.0
				for i in 5:
					sum += poke(game, a, b)
				works[perk] = sum > plain * 5 + 10
			&"dodge":
				a.cooldown[&"ice"] = 400
				run(game, 1, &"dash")
				run(game, 3)
				game.hit(b, a, 5, 0)
				works[perk] = a.cooldown[&"ice"] == 0 and lost(a) == 0
			&"riposte":
				game.wound(a, 5, 0, b)
				run(game, 14)
				works[perk] = is_equal_approx(poke(game, a, b), plain * 1.4)
			&"sneak":
				run(game, 181)
				works[perk] = is_equal_approx(poke(game, a, b), plain * 1.6) and is_equal_approx(poke(game, a, b), plain)
			&"tail", &"ward":
				run(game, 1, &"h1")
				run(game, 1)
				works[perk] = a.run > a.fast * 1.2 if perk == &"tail" else a.shield >= 10.0
			&"finish":
				a.cooldown[&"ice"] = 400
				b.dead = 0
				game._on_down(b, a)
				works[perk] = a.cooldown[&"ice"] == 0
			&"keeper":
				a.treasures = 1
				game.wound(a, 20, 0, b)
				works[perk] = is_equal_approx(lost(a), 15.0)
				a.treasures = 0
	check(works.size() == 15 and works.values().all(func(ok: bool) -> bool: return ok), "パッシブ15種が効く %s" % [works.keys().filter(func(p: StringName) -> bool: return not works[p]).map(func(p: StringName) -> String: return Perks.TABLE[p].name)])
	var two := face(game, 1.3)
	two[0].perks.assign([&"chase", &"sneak", &"riposte"])
	game.wound(two[1], 500, 0, two[0])
	check(lost(two[1]) <= Hunt.ONE_HIT + 0.01, "どんな組み合わせでも、一撃では倒れない")
	game.dispose()


func _vendor() -> void:
	var game := make()
	var me := game.me
	var first := me.offers.duplicate()
	run(game, 200)
	check(me.offers == first and first.size() == 3, "3択は、買うまで変わらない")
	var m := game.machines[0]
	me.coins = 20
	me.reset(Vector2(m.x, m.y))
	run(game, 1, &"h3")
	run(game, 40)
	check(me.want == 0 and me.perks.is_empty(), "コインが足りないと買えない")
	me.coins = 200
	run(game, 1, &"h3")
	check(me.perks.is_empty(), "選び替えた瞬間には買わない")
	run(game, 40)
	check(me.perks == [first[1]] and me.coins == 160 and m.closed > 0, "予約して触れると買える。自販機は閉まる")
	check(me.offers.size() == 3 and not me.offers.any(func(p: StringName) -> bool: return p in first), "次の3択に、前の3つは出ない")
	run(game, 1, &"h3")
	run(game, 40)
	check(me.perks.size() == 1, "閉まっている自販機では買えない")
	me.want = 3
	me.want_age = 0
	me.reset(Vector2(game.machines[1].x, game.machines[1].y))
	var before := me.offers.duplicate()
	run(game, 40)
	check(me.offers != before and me.coins == 160 - Vendor.REROLL and game.machines[1].closed == 0, "引き直しができる")
	Vendor.give_free(game, me)
	var had := me.coins
	me.want = 0
	run(game, 40)
	check(me.perks.size() == 2 and me.coins == had, "中ボスのごほうびは、その場でタダ")
	me.want = 0
	me.coins = 200
	run(game, 40)
	check(me.perks.size() == 3 and me.offers.is_empty(), "3つ持ったら終わり")
	game.dispose()


func _specials() -> void:
	for look in 4:
		var game := make(2, "sword", look)
		var two := face(game, 5.0)
		var a := two[0]
		var b := two[1]
		game.use(a, &"h4")
		check(a.flight.is_empty() and a.armor == 0 and a.dark == 0 and game.rains.is_empty(), "%s: たまっていないと使えない" % Arms.LOOKS[look].name)
		a.gauge = 1.0
		match look:
			0:
				var t := game.treasures[3]
				run(game, 1, &"h4")
				check(a.aims.size() > 2 and a.gauge == 1.0, "ルカ: まず行き先を選ぶ")
				for i in 40:
					if a.aims[a.aim_at].body == null and is_same(a.aims[a.aim_at].treasure, t):
						break
					run(game, 1, &"", 1)
					run(game, 1)
				run(game, 1, &"h4")
				for i in 400:
					run(game, 1)
					if a.flight.is_empty():
						break
				run(game, 3)
				check(t.by == a and a.gauge < 0.1, "ルカ: 壁を抜けて宝へ飛び込む")
				run(game, 60)
				check(a.on_ground or a.on_vine, "ルカ: 着いた後、ふつうに立てる")
				two = face(game, 5.0)
				a.gauge = 1.0
				Special.fire(game, a, { x = b.x, y = b.y, body = b, treasure = {} })
				run(game, 90)
				check(lost(b) >= 50, "ルカ: 人への突進 %d" % lost(b))
			1:
				Special.fire(game, a, { x = b.x, y = b.y, body = b, treasure = {} })
				run(game, 430)
				check(lost(b) >= 70 and lost(a) == 0, "ノエル: 星の下に居続けると大ダメージ %d" % lost(b))
			2:
				b.x = a.x + 8.0
				run(game, 1, &"h4")
				run(game, 1, &"h0")
				run(game, 40)
				check(lost(b) >= 12 and a.giant > 0, "ガルド: 離れた相手にも衝撃波が届く %d" % lost(b))
				game.wound(a, 40, 9, b)
				check(lost(a) <= 20.1 and a.stun == 0, "ガルド: ひるまない")
				run(game, 500)
				check(a.armor == 0 and a.giant == 0, "ガルド: 8秒で終わる")
			3:
				for i in 2:
					game._hold(b, game.treasures[i])
				run(game, 1, &"h4")
				check(game.nearest(b) != a and game.darkened_by() == a, "ネロ: 離れていると狙われない")
				a.x = b.x - 0.5
				run(game, 5)
				check(a.treasures == 1 and b.treasures == 1, "ネロ: 触れると1つだけ盗む")
		game.dispose()
	var game := make()
	game.players[0].treasures = 3
	run(game, 600)
	check(game.players[1].gauge > game.players[0].gauge * 1.8, "負けている人ほど、早くたまる")
	game.dispose()


func _events() -> void:
	var seen := {}
	var bad := PackedStringArray()
	for kind: StringName in HuntEvents.KINDS:
		var game := make(2)
		game.plan.assign([{ at = 36000 - 1300, kind = kind, count = 2 }])
		game._hold(game.players[1], game.treasures[0])
		game.chests[0].taken = true
		var soon := 0
		for i in 1400:
			run(game, 1)
			if not game.happening.is_empty() and game.happening.soon:
				soon += 1
			for e in game.events:
				if e.what == &"happening":
					seen[e.kind] = true
			game.events.clear()
		if soon < 1150:
			bad.append("%s:予告%d" % [kind, soon])
		var out := game.treasures.filter(func(t: Dictionary) -> bool: return t.at == Hunt.At.LATER).size()
		if out != 2:
			bad.append("%s:宝%d" % [kind, out])
		match kind:
			&"king":
				var king: Fighter = game.happening.body
				king.hp = 0.0
				game._on_down(king, game.players[0])
				if game.treasures.filter(func(t: Dictionary) -> bool: return t.at == Hunt.At.FLOOR and t.open).size() != 2 or game.players[0].free_picks != 1:
					bad.append("王のごほうび")
			&"bounty":
				game._hold(game.players[1], game.treasures[1])
				if game.happening.who != game.players[1]:
					bad.append("王者")
				game._on_down(game.players[1], game.players[0])
				if game.players[1].treasures != 0 or game.players[0].coins != HuntEvents.BOUNTY:
					bad.append("王者を倒した")
			&"underdog":
				var who: Fighter = game.happening.who
				who.reset(Vector2(game.happening.x, game.happening.y))
				run(game, 2)
				if who == game.players[1] or who.gauge < 1.0 or not game.happening.is_empty():
					bad.append("逆転の光")
			&"gift": if game.gifts.size() != 1: bad.append("アイテム")
			&"refill": if game.chests[0].taken: bad.append("宝箱")
			&"rain": if game.coins.size() < 12: bad.append("コイン")
		game.dispose()
	check(bad.is_empty() and seen.size() == 6, "イベント6種。予告があり、宝が一緒に現れる %s" % " ".join(bad))
	var counts := {}
	for i in 30:
		var game := Hunt.new()
		game.random.seed = i
		game.minutes = 10.0
		var plan := HuntEvents.make_plan(game)
		counts[plan.reduce(func(s: int, p: Dictionary) -> int: return s + p.count, 0)] = true
	check(counts.keys() == [4], "途中で現れる宝は、いつも合わせて4つ")
