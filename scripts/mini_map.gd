class_name MiniMap
extends Control
## 見た部屋だけが載る地図。

const MARGIN := 14.0

var large := false

var _view: MazeView
var _treasures: Array[Treasure]
var _player: Player


func setup(view: MazeView, treasures: Array[Treasure], player: Player) -> void:
	_view = view
	_treasures = treasures
	_player = player


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if _view == null:
		return
	var maze := _view.maze
	var screen := get_viewport_rect().size
	var map := Vector2(maze.width, maze.height)
	var room := screen - Vector2.ONE * MARGIN * 2.0
	var s := minf(room.x / map.x, room.y / map.y) if large else 0.8
	var from := (screen - map * s) / 2.0 if large else Vector2(screen.x - map.x * s - MARGIN, MARGIN)
	draw_rect(Rect2(from, map * s), Color(0.03, 0.08, 0.09, 0.94 if large else 0.7))
	draw_set_transform(from, 0.0, Vector2.ONE * s)
	for i in maze.rooms.size():
		if _view.is_seen(i):
			var r: Dictionary = maze.rooms[i]
			draw_rect(Rect2(r.x, r.y, r.w, r.h), (RoomView.WALLS.get(r.type, Color.GRAY) as Color).lightened(0.2))
	for view in _view.passage_views:
		if view.visible and view.passage.kind != "crawl":
			var color := Color("dfe9e6")
			if view.passage.kind == "sealed":
				color = Color("7d8a8f")
			elif view.passage.kind == "crack" and not view.opened:
				color = Color("ffb14a")
			for c: Vector2i in view.passage.cells:
				draw_rect(Rect2(c, Vector2.ONE), color)
	for t in _treasures:
		if t.found:
			draw_circle(t.at, 3.0, Color("6b6b5a") if t.taken else Color("ffe08a"))
	draw_circle(_player.mover.pos, 4.0 if not large else 2.6, Color("e8573a"))
	draw_set_transform(Vector2.ZERO)
