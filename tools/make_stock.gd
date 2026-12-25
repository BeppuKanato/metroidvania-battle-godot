extends SceneTree
## 作り置きの地図を作って maps フォルダに入れる。
## 使い方: godot --headless --path . --script tools/make_stock.gd -- 最初の種 最後の種


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute("res://maps")
	for seed_value in range(int(args[0]), int(args[1]) + 1):
		var maze := Finisher.make(Genes.usual(), seed_value)
		if maze:
			maze.save("res://maps/map_%d.maze" % seed_value)
		print("種%d %s" % [seed_value, "できた" if maze else "歩ける地図にならない"])
	quit()
