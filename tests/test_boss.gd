extends SceneTree
## 中ボスの検査。3体がいるか、攻撃がかわせるか、隙があるか、倒すとごほうびが出るか、次のラウンドで復活するか。
## 使い方: godot --headless --path . --script tests/test_boss.gd

var failed := false


func check(ok: bool, text: String) -> void:
	failed = failed or not ok
	print("OK " if ok else "失敗 ", text)


func _init() -> void:
	var few := 0
	for i in Stock.files().size():
		var m := Match.create(Stock.random_map(i), { people = 4, seed = i + 1 })
		if m.mobs.filter(func(b: Fighter) -> bool: return b.is_big()).size() < 3:
			few += 1
		m.dispose()
	check(few == 0, "作り置きの地図すべてに中ボスが3体いる（足りない地図 %d）" % few)

	for move: StringName in [&"slam", &"charge", &"volley"]:
		var stand := _fight(move, false)
		var dodge := _fight(move, true)
		check(stand > 0.0 and dodge < stand, "%s: 立ったまま %.0f、かわすと %.0f" % [move, stand, dodge])

	var game := _with_boss()
	var boss: Fighter = game.get_meta("boss")
	var me := game.me
	var hp := boss.hp
	game.wound(boss, 10, 5, me)
	check(boss.stun == 0 and boss.push == 0.0 and boss.hp == hp - 10.0, "軽い攻撃でひるまない")
	boss.boss.tired = true
	hp = boss.hp
	game.wound(boss, 10, 5, me)
	check(is_equal_approx(boss.hp, hp - 13.0), "隙のある間は、よく効く")
	var orbs := game.orbs.size()
	var shards := game.shards.size()
	game.wound(boss, 9999, 5, me)
	check(game.orbs.size() == orbs + 1 and game.orbs[-1].star == 2 and game.shards.size() == shards + 2, "倒すと★2の技とかけら2つ")
	var strong := me.max_hp + me.attack_rate() * 100.0 + me.fast * 10.0
	me.place(game.shards[-1].x, game.shards[-1].y)
	for i in 60:
		game.stop = 0
		game.tick(Mover.Keys.new())
	check(me.max_hp + me.attack_rate() * 100.0 + me.fast * 10.0 > strong, "かけらを拾うと、その場で強くなる")
	game.next_round()
	check(game.mobs.filter(func(b: Fighter) -> bool: return b.is_big() and b.hp == b.max_hp).size() == 3, "次のラウンドで復活する")
	game.dispose()
	print("中ボスの検査 ", "失敗あり" if failed else "すべてOK")
	quit(1 if failed else 0)


func _with_boss() -> Match:
	var game := Match.create(Stock.random_map(1), { people = 2, minutes = 5, seed = 4 })
	var list := game.mobs.filter(func(b: Fighter) -> bool: return b.is_big())
	list.sort_custom(func(a: Fighter, b: Fighter) -> bool: return a.boss.right - a.boss.left > b.boss.right - b.boss.left)
	var boss: Fighter = list[0] # 一番広い床で試す
	game.set_meta("boss", boss)
	game.players[1].hp = 0
	game.players[1].dead = 99999
	boss.x = boss.boss.left + 0.5
	game.me.place(boss.x + 5.5, boss.y)
	game.me.face = -1
	game.me.safe_cell = game.world.cell_at(boss.x + 5.5, boss.y)
	return game


## その攻撃を1回だけ出させて、受けたダメージを返す
func _fight(move: StringName, dodge: bool) -> float:
	var game := _with_boss()
	var boss: Fighter = game.get_meta("boss")
	var me := game.me
	me.invincible = 0
	boss.face = 1
	boss.boss.move = move
	boss.boss.time = 0
	var keys := Mover.Keys.new()
	for i in 130:
		game.stop = 0
		keys.clear()
		if dodge:
			match move:
				&"slam": keys.pressed = boss.warn == 0 and me.on_ground and game.shots.any(func(s: Battle.Shot) -> bool: return absf(s.x - me.x) < 2.6)
				&"charge": keys.skill = &"dash" if boss.warn == 0 and absf(boss.x - me.x) < 3.2 else &""
				&"volley": # 弾が近づいたら跳び、あとは動き続ける
					keys.dir = -1 if i / 45 % 2 == 0 else 1
					keys.pressed = me.on_ground and game.shots.any(func(s: Battle.Shot) -> bool: return Vector2(s.x - me.x, s.y - me.y).length() < 2.2)
			keys.jump = keys.pressed or me.vy < 0.0
			if move == &"charge":
				keys.dir = -1 if keys.skill != &"" else 0
		boss.boss.rest = 999 if boss.boss.move == &"" else boss.boss.rest
		game.tick(keys)
	var hurt := me.max_hp - me.hp
	game.dispose()
	return hurt
