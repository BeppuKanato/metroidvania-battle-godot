class_name PassageView
extends Node2D
## 部屋どうしをつなぐ通路の見た目。種類は次のとおり。
##   door=ふつうの扉  crack=ひびの壁（大槌で壊せる）  crawl=1マスの細い道  sealed=この試作では開かない扉

var maze: Maze
var passage: Dictionary
var opened := false
var middle := Vector2.ZERO    ## 通路の真ん中（画面の座標）

var _dug := {}                ## 細い道のうち、見えているマス
var _glow: PointLight2D


func setup(source: Maze, data: Dictionary) -> void:
	maze = source
	passage = data
	modulate.a = 0.0
	visible = false
	for c: Vector2i in passage.cells:
		middle += (Vector2(c) + Vector2(0.5, 0.5)) * Maze.PIXELS / passage.cells.size()


func reveal(seconds: float) -> void:
	if visible:
		return
	visible = true
	create_tween().tween_property(self, "modulate:a", 1.0, seconds)
	if passage.kind == "crack": # 向こうに何かある、と思わせるために光をもらす
		_glow = Lights.make(Color("ffd27a"), 3.5, 0.7)
		_glow.position = middle
		add_child(_glow)
	if passage.kind == "crawl": # 入口だけ見せる
		_dig(passage.cells[0])
		_dig(passage.cells[-1])


func near(at: Vector2, reach: float) -> bool:
	return visible and (middle / Maze.PIXELS).distance_to(at) < reach


## ひびの壁を壊す
func open() -> void:
	opened = true
	maze.open_cells(passage.cells)
	if _glow:
		create_tween().tween_property(_glow, "energy", 0.0, 1.5)
	queue_redraw()


## 細い道を、近づいた所から見せる。塞がっている所は、内側から触れると開く
func explore(at: Vector2) -> void:
	if passage.kind != "crawl":
		return
	for c: Vector2i in passage.cells:
		var gap := (Vector2(c) + Vector2(0.5, 0.5)).distance_to(at)
		if gap < 3.2 and maze.is_crawl(floori(at.x), floori(at.y)):
			_dig(c)
		if gap < 1.2 and maze.is_shut(c.x, c.y) and maze.is_crawl(floori(at.x), floori(at.y)):
			maze.open_cells([c])
			queue_redraw()


func _dig(c: Vector2i) -> void:
	if not _dug.has(c):
		_dug[c] = true
		queue_redraw()


func _process(_delta: float) -> void:
	if _glow and not opened:
		_glow.energy = 0.7 + 0.25 * sin(Time.get_ticks_msec() * 0.003)


func _draw() -> void:
	var size := Maze.PIXELS
	for c: Vector2i in passage.cells:
		var at := Vector2(c) * size
		var box := Rect2(at, Vector2.ONE * (size + 0.5))
		if passage.kind == "crawl":
			if _dug.has(c):
				draw_rect(box, Color("4d5f63") if maze.is_shut(c.x, c.y) else Color("22383b"))
			continue
		draw_rect(box, Color("8f6f42") if passage.kind == "crack" else Color("3f6263"))
		if maze.tile(c.x, c.y) == Maze.Tile.PLANK:
			draw_rect(Rect2(at, Vector2(size + 0.5, 8)), Color("c69a63"))
		if passage.kind == "sealed":
			draw_rect(box, Color("242d31"))
			for bar: float in [3.0, 13.0, 23.0]:
				draw_rect(Rect2(at + Vector2(bar, 0), Vector2(5, size + 0.5)), Color("7d8a8f"))
		elif passage.kind == "crack" and not opened:
			draw_rect(box, Color("7f6b5c").darkened(0.2 * RoomView._noise(c.x, c.y)))
	if passage.kind == "crack" and not opened:
		_draw_crack()


## 壁を貫くひび。奥の光が漏れている
func _draw_crack() -> void:
	var first := Vector2(passage.cells[0]) * Maze.PIXELS
	var area := Rect2(first, Vector2.ZERO)
	for c: Vector2i in passage.cells:
		area = area.merge(Rect2(Vector2(c) * Maze.PIXELS, Vector2.ONE * Maze.PIXELS))
	var line := PackedVector2Array()
	for i in 8:
		var along := i / 7.0
		var off := 0.5 + (RoomView._noise(i, int(first.x)) - 0.5) * 0.55
		line.append(area.position + area.size * (Vector2(off, along) if passage.side else Vector2(along, off)))
	draw_polyline(line, Color("1d1613"), 7.0)
	draw_polyline(line, Color(2.4, 1.8, 0.8), 2.0)
	for i in [2, 4, 5]:
		var branch := Vector2(16, -9) if i % 2 == 0 else Vector2(-15, 10)
		draw_line(line[i], line[i] + branch, Color("1d1613"), 4.0)
		draw_line(line[i], line[i] + branch * 0.7, Color(1.9, 1.4, 0.6), 1.5)
