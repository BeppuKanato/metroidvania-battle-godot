class_name MazeView
extends Node2D
## 地図の見た目をまとめる。部屋と通路を1つずつの部品として並べ、入った部屋から見えるようにする。

var maze: Maze
var room_views: Array[RoomView] = []
var passage_views: Array[PassageView] = []


func setup(source: Maze) -> void:
	maze = source
	for i in maze.rooms.size():
		var view := RoomView.new()
		view.setup(maze, i)
		add_child(view)
		room_views.append(view)
	for p: Dictionary in maze.passages:
		var view := PassageView.new()
		view.setup(maze, p)
		add_child(view)
		passage_views.append(view)


func is_seen(room: int) -> bool:
	return room >= 0 and room_views[room].seen


## 部屋を見えるようにする。初めてなら true
func reveal(room: int, seconds := 0.35) -> bool:
	if is_seen(room):
		return false
	room_views[room].reveal(seconds)
	for view in passage_views:
		if view.passage.a == room or view.passage.b == room:
			view.reveal(seconds)
	return true


## 範囲に触れている、ひびの壁
func cracks_in(area: Rect2) -> Array[PassageView]:
	var found: Array[PassageView] = []
	for view in passage_views:
		if view.passage.kind == "crack" and not view.opened:
			for c: Vector2i in view.passage.cells:
				if area.intersects(Rect2(c, Vector2.ONE)):
					found.append(view)
					break
	return found
