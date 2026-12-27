class_name MazeView
extends Node2D
## 地図の見た目をまとめる。部屋と通路を1つずつの部品として並べ、入った部屋から見えるようにする。

var maze: Maze
var room_views: Array[RoomView] = []
var passage_views: Array[PassageView] = []
var window_views: Array[WindowView] = []  ## ガラスの壁（モードB）


func setup(source: Maze) -> void:
	maze = source
	for i in maze.rooms.size():
		var view := RoomView.new()
		view.setup(maze, i)
		add_child(view)
		room_views.append(view)
	for p in maze.passages:
		var view := PassageView.new()
		view.setup(maze, p)
		add_child(view)
		passage_views.append(view)


func is_seen(room: int) -> bool:
	return room >= 0 and room_views[room].seen


## ガラスの壁を並べる（モードB）
func add_windows(windows: Array[Dictionary]) -> void:
	for w in windows:
		var view := WindowView.new()
		view.setup(maze, w)
		add_child(view)
		window_views.append(view)


## そのマスが見えているか（見た部屋か、見た部屋につながる通路、ガラスの向こう）
func is_lit(cell: int) -> bool:
	if cell < 0 or cell >= maze.room.size():
		return false
	if maze.room[cell] >= 0:
		return is_seen(maze.room[cell]) or window_views.any(func(v: WindowView) -> bool: return v.shows(cell))
	return passage_views.any(func(v: PassageView) -> bool: return v.shows(cell))


## 部屋を見えるようにする。初めてなら true
func reveal(room: int, seconds := 0.35) -> bool:
	if is_seen(room):
		return false
	room_views[room].reveal(seconds)
	for view in passage_views:
		if view.passage.a == room or view.passage.b == room:
			view.reveal(seconds)
	return true
