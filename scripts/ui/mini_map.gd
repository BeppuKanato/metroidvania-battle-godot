class_name MiniMap
extends Control
## 見た部屋だけが載る地図。大きくすると画面いっぱいになる。

const MARGIN := 14.0
const SCALE := 0.8

var large := false

var _game: Match
var _view: MazeView


func setup(game: Match, view: MazeView) -> void:
	_game = game
	_view = view
	large = false


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	if _view == null or not is_instance_valid(_view):
		return
	var maze := _view.maze
	var map := Vector2(maze.width, maze.height)
	var space := size - Vector2.ONE * MARGIN * 2.0
	var s := minf(space.x / map.x, space.y / map.y) if large else SCALE
	var from := (size - map * s) / 2.0 if large else Vector2(size.x - map.x * s - MARGIN, MARGIN)
	draw_rect(Rect2(from, map * s), Color(0.03, 0.08, 0.09, 0.94 if large else 0.7))
	draw_set_transform(from, 0.0, Vector2.ONE * s)
	for i in maze.rooms.size():
		if _view.is_seen(i):
			var r := maze.rooms[i]
			draw_rect(Rect2(r.x, r.y, r.w, r.h), (RoomView.WALLS.get(r.type, Color.GRAY) as Color).lightened(0.2))
	for view in _view.passage_views:
		if view.visible and maze.crawl[view.passage.cells[0]] == 0:
			for c: int in view.passage.cells:
				draw_rect(Rect2(c % maze.width, c / maze.width, 1, 1), _door_color(view))
	for c in _game.chests:
		if _view.is_seen(c.room):
			draw_circle(Vector2(c.x, c.y), 3.0, Color("6b6b5a") if c.taken else Color("ffe08a"))
	for b in _game.mobs: # 見つけた中ボスは、居場所が残る
		if b.is_big() and _view.is_seen(b.home):
			var at := maze.room_middle(b.home)
			var half := 4.5 if not large else 3.2
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, -half), at + Vector2(half, 0), at + Vector2(0, half), at + Vector2(-half, 0)]), Color("e0523a"))
	var marks: Array = _game.gifts.duplicate() # イベントの場所は、まだ見ていない部屋でも載る
	if not _game.happening.is_empty():
		marks.append(_game.happening)
	for m: Dictionary in marks:
		var color: Color = Happening.look(_game, m.kind).color if m.has("soon") else Happening.GIFTS[m.kind].color
		var pulse := fposmod(_game.frame / 40.0, 1.0)
		draw_arc(Vector2(m.x, m.y), 3.0 + pulse * 11.0, 0, TAU, 24, Color(color, 1.0 - pulse), 2.0)
		draw_circle(Vector2(m.x, m.y), 3.6, color)
	if _game is Hunt: # 自分が見た宝と、全員に知らされた宝。取られたら消える
		for t in (_game as Hunt).treasures:
			if (_game as Hunt).knows(_game.me, t):
				draw_circle(Vector2(t.x, t.y), 5.4 if not large else 4.0, Color(0.05, 0.08, 0.1, 0.9))
				TreasureIcon.draw(self, Vector2(t.x, t.y), 9.0 if not large else 6.5)
	var here := maze.room[maze.cell_at(_game.me.x, _game.me.y)]
	for b in _game.players:
		var near := here >= 0 and maze.room[maze.cell_at(b.x, b.y)] == here
		if b.hp > 0.0 and (b == _game.me or _game.show_all or near or _game is Hunt and b.treasures >= Hunt.SHOWN_FROM):
			draw_circle(b.pos, (4.8 if not large else 3.2) if b == _game.me else 4.0 if not large else 2.6, Color.WHITE)
			draw_circle(b.pos, (3.8 if not large else 2.5) if b == _game.me else 3.0 if not large else 2.0, FighterView.COLORS[b.id][1])
	draw_set_transform(Vector2.ZERO)


static func _door_color(view: PassageView) -> Color:
	if view.gate.is_empty() or view.gate.open:
		return Color("dfe9e6")
	if view.barred:
		return Color("7d8a8f")
	return { Maze.CRACK: Color("ffb14a"), Maze.SEAL: Color("c79bff"), Maze.TARGET: Color("a8f07e") }[view.gate.kind]
