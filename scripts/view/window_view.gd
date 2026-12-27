class_name WindowView
extends Node2D
## ガラスの壁と、その向こうに見える部屋の一部（モードB）。
## 手前の部屋に入ると見える。向こうの部屋そのものを見つけたら、のぞき窓の絵は要らないので消す。

var window: Dictionary
var maze: Maze

var _peek: Control
var _light: PointLight2D


func setup(source: Maze, data: Dictionary) -> void:
	maze = source
	window = data
	visible = false
	z_index = 1
	# 向こうの部屋の絵を、宝のまわりだけ切り抜いて見せる
	var area := Rect2(window.area)
	_peek = Control.new()
	_peek.clip_contents = true
	_peek.position = area.position * Maze.PIXELS
	_peek.size = area.size * Maze.PIXELS
	_peek.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_peek.z_index = -1
	var room := RoomView.new()
	room.setup(maze, window.into)
	room.visible = true
	room.modulate = Color(0.62, 0.74, 0.8)
	room.position = -_peek.position
	_peek.add_child(room)
	add_child(_peek)
	_light = Lights.make(Color("ffd98a"), 6.0, 0.9)
	_light.position = maze.center(window.cell) * Maze.PIXELS + Vector2(0, -14)
	add_child(_light)


## 手前か向こうの部屋が見えたら呼ぶ
func refresh(seen_from: bool, seen_into: bool, has_treasure: bool) -> void:
	visible = seen_from or seen_into
	_peek.visible = not seen_into
	_light.visible = has_treasure
	queue_redraw()


func shows(cell: int) -> bool:
	return visible and Rect2i(window.area).has_point(Vector2i(cell % maze.width, cell / maze.width)) and maze.room[cell] == window.into


func _draw() -> void:
	var size := Maze.PIXELS
	var box := Rect2(Vector2(window.cells[0] % maze.width, window.cells[0] / maze.width) * size, Vector2.ZERO)
	for c: int in window.cells:
		box = box.merge(Rect2(Vector2(c % maze.width, c / maze.width) * size, Vector2.ONE * size))
	draw_rect(box, Color(0.36, 0.62, 0.7, 0.42))
	# 斜めの光の筋で、ガラスだと分かるようにする
	for part: Array in [[0.12, 0.10], [0.30, 0.04], [0.68, 0.07]]:
		var wide := box.size.x + box.size.y
		var line := PackedVector2Array([
			box.position + Vector2(wide * part[0], 0), box.position + Vector2(wide * (part[0] + part[1]), 0),
			box.position + Vector2(wide * (part[0] + part[1]) - box.size.y, box.size.y), box.position + Vector2(wide * part[0] - box.size.y, box.size.y)])
		var clipped := Geometry2D.intersect_polygons(line, PackedVector2Array([box.position, box.position + Vector2(box.size.x, 0), box.end, box.position + Vector2(0, box.size.y)]))
		for shape in clipped:
			draw_colored_polygon(shape, Color(1.0, 1.1, 1.15, 0.28))
	# 金具の枠
	draw_rect(box, Color("c9b27a"), false, 4.0)
	for corner: Vector2 in [box.position, box.position + Vector2(box.size.x, 0), box.end, box.position + Vector2(0, box.size.y)]:
		draw_circle(corner, 5.0, Color("e6d19a"))
