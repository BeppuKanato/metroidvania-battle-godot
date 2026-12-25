extends SceneTree
## キーボードとコントローラーの割り当てを確かめたあと、でたらめに操作して落ちないかを見る。
## 使い方: godot --headless --path . --script tests/test_buttons.gd

var game: Node
var failed := false


func _init() -> void:
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	_run.call_deferred()


func _run() -> void:
	await frames(30)
	for button: Array in [
		["スペース", key(KEY_SPACE), "jump"], ["X", key(KEY_X), "hammer"], ["D", key(KEY_D), "hook"], ["Shift", key(KEY_SHIFT), "dash"],
		["パッド下", pad(JOY_BUTTON_A), "jump"], ["パッド上", pad(JOY_BUTTON_Y), "hammer"],
		["左トリガー", trigger(JOY_AXIS_TRIGGER_LEFT), "hook"], ["右トリガー", trigger(JOY_AXIS_TRIGGER_RIGHT), "dash"]]:
		var player: Player = game.player
		press(button[1], true)
		await frames(3)
		var works: bool = player.mover.vel.y < -5.0 if button[2] == "jump" else player.act == StringName(button[2])
		press(button[1], false)
		if not works:
			failed = true
		print(button[0], " ", "OK" if works else "効かない")
		await frames(110)

	seed(3)
	var rooms := {}
	for i in 60 * 60 * 5: # 5分ぶん
		if i % 600 == 0: # 時々、別の部屋へ移して、広い範囲を試す
			var r: Dictionary = game.maze.rooms[randi() % game.maze.rooms.size()]
			game.player.mover.pos = Vector2(r.x + r.w / 2.0, r.y + r.h / 2.0)
		if i % 8 == 0:
			game.record = { dir = randi_range(-1, 1), jump = randf() < 0.5, pressed = randf() < 0.3, down = randf() < 0.15 }
			game._want = [&"", &"", &"hammer", &"hook", &"dash"].pick_random()
		await physics_frame
		rooms[game._room] = true
		var p: Vector2 = game.player.mover.pos
		if not is_finite(p.x) or not game.maze.inside(floori(p.x), floori(p.y)):
			failed = true
			print("地図の外へ出た ", p)
			break
	print("でたらめ操作 5分、入った部屋 %d、異常 %s" % [rooms.size(), "あり" if failed else "なし"])
	quit(1 if failed else 0)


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


func frames(count: int) -> void:
	for i in count:
		await physics_frame
