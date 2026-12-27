extends "res://tests/test_play.gd"
## 本物の画面で、モードBを設定から結果まで通す。自分の操作はCPUの頭に任せる。
## 使い方: godot --headless --path . --script tests/test_hunt_play.gd -- 人数
## 画面のある環境で「-- 人数 保存先」とすると、見せ場の画面を画像で残す。


func _run() -> void:
	await frames(20)
	game.lobby.options.mode = "B"
	game.lobby._refresh()
	await shot("01_設定")
	game.start({ mode = "B", people = people, minutes = 3, level = 1, look = 0, arm = "sword" })
	var m: Hunt = game.game
	var world := m.world
	await frames(40)
	await shot("02_開始")
	await _check_hands(m)
	await _show_window(m)
	var limit := 60 * 60 * 6
	while limit > 0 and not game.result.visible:
		limit -= 1
		m.me.is_cpu = true
		await frames(1)
		var title: String = game.hud._title.text
		if game.hud._title.modulate.a > 0.95 and title in ["宝を見つけた", "宝箱を見つけた", "先を越された…", "番人の王が宝を持って現れた"]:
			await shot("見つけた_" + title.left(4))
		if game.hud._praise.modulate.a > 0.95:
			await shot("手柄_" + (game.hud._praise.text as String).left(5))
		if not m.happening.is_empty() and m.happening.soon and m.happening.left < 600:
			await shot("予告_" + m.happening.kind)
		if m.phase == Match.Phase.EXPLORE and m.left in [5400, 3000]:
			await shot("探索_%d" % m.left)
			game.hud.toggle_map()
			await frames(3)
			await shot("地図_%d" % m.left)
			game.hud.toggle_map()
		if m.phase == Match.Phase.BRAWL and m.left < 70 * 60:
			await shot("決戦")
	check(game.result.visible, "最後まで終わらない")
	await frames(5)
	await shot("99_結果")
	await tap(JOY_BUTTON_A) # もう一度
	await frames(30)
	check(game.game is Hunt and game.game.world != world, "もう一度で、新しい迷宮のモードBが始まらない")
	print("モードBの画面 ", "失敗あり" if failed else "すべてOK")
	quit(1 if failed else 0)


## ボタンで、武器・魔法が出るか。足元の武器を持ち替えられるか
func _check_hands(m: Hunt) -> void:
	var me := m.me
	me.hands[1] = &"fire"
	for one: Array in [[key(KEY_X), &"slash"], [key(KEY_Z), &"fire"], [pad(JOY_BUTTON_Y), &"slash"], [pad(JOY_BUTTON_X), &"fire"]]:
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
	check(me.hands[0] == &"arm_heavy" and me.gear.power > 1.4 and m.orbs[-1].skill == &"arm_std", "武器を持ち替えられない")
	await frames(80)
	for b in m.players.slice(1):
		b.is_cpu = true


## ガラスの前に立つと、宝は見えるが、取れない
func _show_window(m: Hunt) -> void:
	var me := m.me
	for i in m.windows.size():
		var w := m.windows[i]
		var at := m.world.center(w.view)
		me.place(at.x, at.y + 0.05)
		me.face = 1 if m.world.center(w.cell).x > at.x else -1
		me.invincible = 200
		await frames(70)
		await shot("窓%d_a" % i)
		check(game.view.maze_view.is_lit(w.cell), "ガラスの向こうが見えない")
		check(m.treasures[i].seen.has(0) and me.treasures == 0, "ガラス越しに見つけた扱いにならない")
		await frames(110)
		await shot("窓%d_b" % i)
