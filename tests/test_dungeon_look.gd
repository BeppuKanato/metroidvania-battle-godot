extends SceneTree
## 立体のダンジョンの試作の検査。落ちて着地できるか、宝・宝箱・左右の出口まで行けるか、自動生成の迷宮も組めるか。
## 使い方: godot --headless --fixed-fps 60 --path . --script tests/test_dungeon_look.gd

var failed := false


func _init() -> void:
	_run.call_deferred()


func check(ok: bool, text: String) -> void:
	if not ok:
		failed = true
		print("失敗 ", text)


func _run() -> void:
	var trial := (load("res://scenes/dungeon_trial.tscn") as PackedScene).instantiate()
	root.add_child(trial)
	for i in 120:
		await physics_frame
	check(trial.body.on_ground and trial.body.y > 14.0, "穴から落ちて着地しない（%.1f, %.1f）" % [trial.body.x, trial.body.y])
	var m: Maze = trial.maze
	var scout := Scout.new(m)
	scout.explore(PackedInt32Array([m.cell_at(22.5, 18.5)]))
	for one: Array in [["宝", 26, 11], ["宝箱", 12, 9], ["左の出口", 3, 14], ["右の出口", 42, 15]]:
		check(scout.links.has(one[2] * m.width + one[1]), "%sまで行けない" % one[0])
	for i in 3:
		var began := Time.get_ticks_msec()
		trial.show_maze(i)
		check(trial.stage.lanterns.size() > 3 and trial.stage.get_child_count() > 10, "自動生成の迷宮%dが組めない" % i)
		print("迷宮%d 組むのに %d ミリ秒、ランタン %d" % [i, Time.get_ticks_msec() - began, trial.stage.lanterns.size()])
		await physics_frame
	print("立体のダンジョン ", "失敗あり" if failed else "着地・行き先・自動生成 すべてOK")
	quit(1 if failed else 0)
