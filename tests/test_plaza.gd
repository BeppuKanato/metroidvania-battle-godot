extends SceneTree
## 広場の試作の検査。パン屋の前・穴の右・階段の上まで歩けて、壁や穴には入れないか。
## 使い方: godot --headless --fixed-fps 60 --path . --script tests/test_plaza.gd

var plaza: Node3D
var failed := false


func _init() -> void:
	plaza = (load("res://scenes/plaza_trial.tscn") as PackedScene).instantiate()
	root.add_child(plaza)
	_run.call_deferred()


func _go(way: Dictionary, steps: int) -> void:
	for action: StringName in way:
		Input.action_press(action, way[action])
	for i in steps:
		await process_frame
	for action: StringName in way:
		Input.action_release(action)


func check(ok: bool, text: String) -> void:
	if not ok:
		failed = true
		print("失敗 ", text, " 今 ", plaza.hero.position)


func _run() -> void:
	await process_frame
	await _go({ &"right": 1.0 }, 240)
	check(plaza.hero.position.x > 4.0, "穴の手前を通って右へ行けない")
	await _go({ &"up": 1.0 }, 110)
	check(plaza.hero.position.z < 0.0, "穴の右を奥へ行けない")
	plaza.hero.position = Vector3(1.7, 0, -2.0)
	await _go({ &"up": 1.0 }, 150)
	check(plaza.hero.position.y > 1.9, "階段を上れない")
	await _go({ &"down": 1.0 }, 260)
	check(plaza.hero.position.y == 0.0 and Vector2(plaza.hero.position.x - 1.6, plaza.hero.position.z - 1.4).length() > 2.8, "階段を下りられない・穴に入ってしまう")
	plaza.hero.position = Vector3(-1.9, 0, 3.0)
	await _go({ &"up": 1.0, &"left": 1.0 }, 300)
	check(Vector2(plaza.hero.position.x + 4.9, plaza.hero.position.z + 1.2).length() >= 2.5, "パン屋にめり込む")
	print("広場の試作 ", "失敗あり" if failed else "歩く・階段・ぶつかる すべてOK")
	quit(1 if failed else 0)
