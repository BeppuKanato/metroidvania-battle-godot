class_name Stock
extends RefCounted
## 作り置きの地図。新しい地図は作るのに十数秒かかるので、間に合わないときに使う。
## 足すには: godot --headless --path . --script tools/make_stock.gd -- 最初の種 最後の種

const FOLDER := "res://maps/"


static func files() -> PackedStringArray:
	var out := PackedStringArray()
	for file in DirAccess.get_files_at(FOLDER):
		if file.ends_with(".maze"):
			out.append(FOLDER + file)
	return out


static func random_map(number := randi()) -> Maze:
	var list := files()
	return Maze.load_file(list[number % list.size()]) if not list.is_empty() else null
