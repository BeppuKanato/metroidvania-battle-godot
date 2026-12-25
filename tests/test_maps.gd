extends SceneTree
## 同じ種で、JavaScript版と同じ地図になるかを確かめる。
## 使い方: godot --headless --path . --script tests/test_maps.gd


func _init() -> void:
	var answers: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/maps.json"))
	var bad := 0
	for a: Dictionary in answers:
		var t := Time.get_ticks_msec()
		var plan := Generator.generate(Genes.usual(), int(a.seed))
		var made := Time.get_ticks_msec()
		var wrong := ""
		if (plan == null) != (a.plan == null):
			wrong = "設計図の有無"
		elif plan:
			for i in plan.all.size():
				var r := plan.all[i]
				var line := "%s %d %d %d %d %d" % [r.type, r.x, r.y, r.w, r.h, r.rocks.size()]
				if i >= a.plan.rooms.size() or line != a.plan.rooms[i]:
					wrong = "部屋%d: %s / %s" % [i, line, a.plan.rooms[i]]
					break
			var cells := []
			for e in plan.edges:
				cells.append_array(e.path)
			if wrong == "" and md5(cells) != a.plan.paths:
				wrong = "通路"
			if wrong == "":
				wrong = compare(Finisher.make(Genes.usual(), int(a.seed)), a.map)
		if wrong:
			bad += 1
		print("種%d %s 設計%.1f秒 合計%.1f秒" % [a.seed, "違う: " + wrong if wrong else "同じ", (made - t) / 1000.0, (Time.get_ticks_msec() - made) / 1000.0])
	print("違う地図 %d / %d" % [bad, answers.size()])
	quit(1 if bad else 0)


func compare(maze: Maze, answer: Variant) -> String:
	if (maze == null) != (answer == null):
		return "歩けるかどうか"
	if maze == null:
		return ""
	if md5(maze.tile) != answer.tile:
		return "地形"
	if md5(maze.shut) != answer.shut:
		return "閉じた扉"
	for i in maze.passages.size():
		var p := maze.passages[i]
		var at := "%s/%s" % [p.target.x, p.target.y] if p.kind == Maze.TARGET else ""
		var line := "%s %d %d %d %s" % [p.kind, p.a, p.b, p.cells.size(), at]
		if line != answer.edges[i]:
			return "通路%d: %s / %s" % [i, line, answer.edges[i]]
	var links := 0
	for c: int in maze.links:
		links += maze.links[c].size()
	if maze.links.size() != int(answer.cells) or links != int(answer.links):
		return "行ける場所 %d/%d、つながり %d/%d" % [maze.links.size(), answer.cells, links, answer.links]
	return "" if md5(maze.spots.map(func(s: PackedInt32Array) -> int: return s.size())) == answer.spots else "立てる場所"


static func md5(list: Variant) -> String:
	var text := PackedStringArray()
	for v: int in list:
		text.append(str(v))
	return ",".join(text).md5_text()
