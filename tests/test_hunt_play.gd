extends "res://tests/test_play.gd"
## 本物の画面で、モードBを設定から結果まで通す。自分の操作はCPUの頭に任せる。
## 使い方: godot --headless --path . --script tests/test_hunt_play.gd -- 人数
## 画面のある環境で「-- 人数 保存先」とすると、見せ場の画面を画像で残す。


func _run() -> void:
	await frames(20)
	game.lobby.options.mode = "B"
	game.lobby._refresh()
	await shot("01_設定")
	game.start({ mode = "B", people = people, minutes = 2, level = 1, look = 0, arm = "sword" })
	var m: Hunt = game.game
	var world := m.world
	await _check_shop(m)
	await frames(40)
	await shot("02_開始")
	await _check_hands(m)
	await _check_build(m)
	var limit := 60 * 60 * 16
	while limit > 0 and not game.result.visible:
		limit -= 1
		m.me.is_cpu = true
		if game.hunt_shop.visible:
			await frames(3)
			await shot("店%d" % m.round_now)
			var round_was := m.round_now
			game.hunt_shop._left = 0.05 # 時間が来たら、自動で出る
			await frames(8)
			check(m.round_now == round_was + 1 and m.phase == Match.Phase.EXPLORE, "店から次のラウンドへ進まない")
		await frames(1)
		if game.hud.is_praising() and m.frame % 20 == 0:
			await shot("手柄_%d" % m.frame)
		if not m.happening.is_empty() and m.happening.soon and m.happening.left < 600:
			await shot("予告_" + m.happening.kind)
		if m.phase == Match.Phase.EXPLORE and m.left in [5400, 3000]:
			await shot("探索_%d" % m.left)
			game.hud.toggle_map()
			await frames(3)
			await shot("地図_%d" % m.left)
			game.hud.toggle_map()
		if m.phase == Match.Phase.READY and m.left == 60:
			await shot("試合前_" + m.rule)
		if m.phase == Match.Phase.BRAWL and m.left == 40 * 60:
			await shot("試合_" + m.rule)
	check(game.result.visible, "最後まで終わらない")
	await frames(5)
	await shot("99_結果")
	check(game.diary.place >= 0 and game.locker.matches == 1 and game.locker.gems > 0, "探索報酬がもらえない")
	print("探索報酬 宝石%d  %s" % [game.locker.gems, game.diary.count])
	await tap(JOY_BUTTON_DPAD_DOWN)
	await tap(JOY_BUTTON_A) # もう一度
	await frames(30)
	check(game.game is Hunt and game.game.world != world and game.hunt_shop.visible, "もう一度で、新しい迷宮のモードBが始まらない")
	print("モードBの画面 ", "失敗あり" if failed else "すべてOK")
	quit(1 if failed else 0)


## ボタンで、武器・魔法が出るか。足元の武器を持ち替えられるか
func _check_hands(m: Hunt) -> void:
	var me := m.me
	me.hands[1] = &"fire"
	me.hands[2] = &"thunder"
	for one: Array in [[key(KEY_X), &"slash"], [key(KEY_Z), &"fire"], [key(KEY_C), &"thunder"], [pad(JOY_BUTTON_Y), &"slash"], [pad(JOY_BUTTON_X), &"fire"], [pad(JOY_BUTTON_B), &"thunder"]]:
		me.cooldown.clear()
		me.act = &""
		me.stun = 0
		press(one[0], true)
		await frames(3)
		check(me.act == one[1], "モードBのボタンが効かない: %s" % one[1])
		press(one[0], false)
		await frames(40)
	for b in m.players.slice(1): # 戦いの最中は持ち替えないので、離しておく
		b.is_cpu = false
		b.place(m.world.room_middle(m.world.starts[0]).x + 60, b.y) if b.distance_to(me) < 6.0 else null
	m._drop_orb(me.safe_cell, &"arm_heavy", 1)
	await frames(6)
	await shot("03_見比べる")
	press(key(KEY_X), true)
	await frames(4)
	press(key(KEY_X), false)
	check(me.hands[0] == &"arm_heavy" and me.gear.power > 1.7 and m.orbs[-1].skill == &"arm_std", "武器を持ち替えられない")
	await frames(80)
	for b in m.players.slice(1):
		b.is_cpu = true


## 店の画面で買えるか。コントローラーだけで操作する
func _check_shop(m: Hunt) -> void:
	await frames(6)
	check(game.hunt_shop.visible and m.phase == Match.Phase.SHOP, "試合の前に店が開かない")
	await shot("02_店")
	await tap(JOY_BUTTON_A)
	check(m.me.perks.size() == 1 and m.me.coins == 0, "店で買えない")
	await shot("02_店で買った")
	await tap(JOY_BUTTON_A)
	check(not game.hunt_shop.visible and m.phase == Match.Phase.EXPLORE and m.round_now == 1, "店を出られない")


## ボタンで、スペシャルが使えるか
func _check_build(m: Hunt) -> void:
	var me := m.me
	me.gauge = 1.0
	me.invincible = 400
	await tap(JOY_BUTTON_RIGHT_SHOULDER)
	check(not me.aims.is_empty() and game.hud.is_map_open(), "スペシャルの行き先が選べない")
	await shot("05_行き先")
	await tap(JOY_BUTTON_RIGHT_SHOULDER)
	check(not me.flight.is_empty(), "スペシャルが出ない")
	await frames(20)
	await shot("06_突進")
	await frames(200)
	check(me.flight.is_empty() and me.act == &"", "突進が終わらない")
