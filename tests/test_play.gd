extends SceneTree
## 本物の画面で、設定 → 3ラウンド → 店 → 結果 → もう一度、を最後まで通す。自分の操作はCPUの頭に任せる。
## 使い方: godot --headless --path . --script tests/test_play.gd -- 人数
## 画面のある環境で「-- 人数 保存先」とすると、見せ場の画面を画像で残す。

var game: Node
var people := 4
var shots := ""
var taken := {}
var failed := false


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	people = int(args[0]) if args.size() > 0 else 4
	shots = args[1] if args.size() > 1 else ""
	seed(people * 7)
	Locker.path = "user://test_town.cfg"
	DirAccess.remove_absolute(Locker.path)
	Life.path = "user://test_life.cfg"
	DirAccess.remove_absolute(Life.path)
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	_run.call_deferred()


func _run() -> void:
	await frames(20)
	await shot("01_設定")
	await _check_buttons()
	game.start({ people = people, rounds = 3, minutes = 2, level = 1 })
	var world: Maze = game.game.world
	var seen := {}
	var limit := 60 * 60 * 14
	while limit > 0 and not game.result.visible:
		limit -= 1
		var m: Match = game.game
		m.me.is_cpu = true
		for b in m.players:
			if b.act != &"":
				seen[b.act] = true
				if b == m.me and b.act_time == 5:
					await shot("技_" + b.act)
		if game.shop.visible:
			await frames(3)
			await shot("店%d" % m.round_now)
			var before := m.me.coins
			var could := Shop.wares(m.me).any(func(w: Dictionary) -> bool: return w.can)
			await tap(JOY_BUTTON_A) # コントローラーで1つ買う
			if could:
				check(m.me.coins < before and m.me.coins >= 0, "店で買えない")
			if game.shop.visible:
				game.shop._leave()
			check(game._is_playing() and m.phase == Match.Phase.EXPLORE, "店から次のラウンドへ進まない")
		await frames(1)
		if m.phase == Match.Phase.BRAWL and m.left < 70 * 60:
			await shot("乱闘%d" % m.round_now)
		if game.hud.is_praising() and m.frame % 20 == 0:
			await shot("手柄_%d" % m.frame)
		if m.phase == Match.Phase.EXPLORE and m.left in [6000, 4000, 2500]:
			await shot("探索_%d_%d" % [m.round_now, m.left])
	check(game.result.visible, "最後まで終わらない")
	await frames(5)
	await shot("99_結果")
	print("%d人: 使われた技 %s" % [people, " ".join(seen.keys())])
	print("地図 種%d、新しい地図 %s" % [world.seed_used, "できている" if game.maker.is_ready() else "まだ"])
	check(game.diary.place >= 0 and game.locker.matches == 1 and game.locker.gems > 0, "探索報酬がもらえない")
	print("探索報酬 宝石%d  %s" % [game.locker.gems, game.diary.count])
	await tap(JOY_BUTTON_DPAD_DOWN)
	await tap(JOY_BUTTON_A) # もう一度
	await frames(30)
	check(game.game != null and game.game.phase == Match.Phase.EXPLORE and game.game.round_now == 1, "もう一度で始まらない")
	check(not game.game.world == world, "同じ地図のまま")
	await tap(JOY_BUTTON_BACK)
	check(game.pause.visible, "中断できない")
	print("結果 ", "失敗あり" if failed else "すべてOK")
	quit(1 if failed else 0)


## キーボードとコントローラーの割り当て
func _check_buttons() -> void:
	game.start({ people = 2, rounds = 1, minutes = 3, level = 0 })
	var me: Fighter = game.game.me
	me.hands.assign([&"hammer", &"fire", &"ice", &"bow", &"bomb"])
	await frames(90)
	var bad := PackedStringArray()
	for one: Array in [
		[key(KEY_X), &"hammer"], [key(KEY_Z), &"fire"], [key(KEY_C), &"ice"], [key(KEY_A), &"bow"], [key(KEY_S), &"bomb"], [key(KEY_D), &"hook"], [key(KEY_SHIFT), &"dash"], [key(KEY_SPACE), &"jump"],
		[pad(JOY_BUTTON_Y), &"hammer"], [pad(JOY_BUTTON_X), &"fire"], [pad(JOY_BUTTON_B), &"ice"], [pad(JOY_BUTTON_LEFT_SHOULDER), &"bow"], [pad(JOY_BUTTON_RIGHT_SHOULDER), &"bomb"], [trigger(JOY_AXIS_TRIGGER_LEFT), &"hook"], [trigger(JOY_AXIS_TRIGGER_RIGHT), &"dash"], [pad(JOY_BUTTON_A), &"jump"]]:
		me.cooldown.clear()
		me.act = &""
		me.stun = 0
		press(one[0], true)
		await frames(3)
		var works: bool = me.vy < -5.0 if one[1] == &"jump" else me.act == one[1]
		press(one[0], false)
		if not works:
			bad.append("%s→%s" % [one[0].as_text().left(20), one[1]])
		await frames(70)
	check(bad.is_empty(), "ボタンが効かない: " + "、".join(bad))
	print("ボタン 16個 ", "OK" if bad.is_empty() else "失敗")


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		print("失敗 ", message)


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	return e


func pad(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	return e


func trigger(axis: JoyAxis) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	return e


func press(event: InputEvent, down: bool) -> void:
	if event is InputEventJoypadMotion:
		event.axis_value = 1.0 if down else 0.0
	else:
		event.pressed = down
	Input.parse_input_event(event.duplicate())


func tap(button: JoyButton) -> void:
	press(pad(button), true)
	await frames(4)
	press(pad(button), false)
	await frames(4)


func shot(name: String) -> void:
	if shots == "" or taken.has(name):
		return
	taken[name] = true
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await process_frame
	var image := root.get_texture().get_image()
	image.convert(Image.FORMAT_RGBAF)
	image.resize(960, 540, Image.INTERPOLATE_BILINEAR)
	var plain := RenderingServer.get_current_rendering_method() == "gl_compatibility" # こちらは、そのまま見た目の色
	for y in 0 if plain else image.get_height(): # HDRの画面は明るさがそのままの値なので、見た目どおりに直す
		for x in image.get_width():
			image.set_pixel(x, y, image.get_pixel(x, y).linear_to_srgb())
	image.convert(Image.FORMAT_RGB8)
	image.save_png(shots.path_join(name + ".png"))
	if RenderingServer.get_current_rendering_method() == "gl_compatibility": # 撮らない間は描かない（--fixed-fps 60 が必要）
		RenderingServer.render_loop_enabled = false
