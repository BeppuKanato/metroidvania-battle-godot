extends SceneTree
## JavaScript版と同じ動きになるかを確かめる。
## 使い方: godot --headless --path . --script tests/test_walk.gd


func _init() -> void:
	var map: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/walk_map.json"))
	var maze := Maze.blank(int(map.width), int(map.height))
	for y in maze.height:
		for x in maze.width:
			var c := y * maze.width + x
			maze.crawl[c] = int(map.crawl[y][x])
			maze.shut[c] = int(map.shut[y][x])
			maze.set_tile(c, int(map.tile[y][x]))
	var runs: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/walk.json"))
	var bad := 0
	var worst := 0.0
	var k := Mover.Keys.new()
	for i in runs.size():
		var run: Dictionary = runs[i]
		var m := Mover.new()
		m.maze = maze
		m.place(run.start[0], run.start[1])
		m.on_ground = run.start[2]
		for f in run.keys.size():
			var code := int(run.keys[f])
			k.dir = code % 3 - 1
			k.jump = code / 3 % 2 == 1
			k.pressed = code / 6 % 2 == 1
			k.down = code / 12 % 2 == 1
			m.step(k)
			if f % 10 == 9:
				var want: Array = run.track[f / 10]
				var gap := m.pos.distance_to(Vector2(want[0], want[1]))
				worst = maxf(worst, gap)
				if gap > 0.02:
					bad += 1
					if bad <= 5:
						print("ずれ %d本目 %dコマ目: Godot %s / JS %s" % [i, f + 1, m.pos, want])
					break
	print("軌跡 %d本、ずれたもの %d本、最大のずれ %.4fマス" % [runs.size(), bad, worst])
	quit(1 if bad else 0)
