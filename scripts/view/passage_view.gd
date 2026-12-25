class_name PassageView
extends Node2D
## 部屋どうしをつなぐ通路の見た目。種類は maze.gd の定数のとおり。
## 技で開く扉（gate）は、まだ開けられないラウンドでは鉄格子になる。

const CRACK_GLOW := Color("ffd27a")
const SEAL_GLOW := Color("b18cff")
const TARGET_GLOW := Color("a8f07e")

var maze: Maze
var passage: Dictionary
var middle := Vector2.ZERO    ## 通路の真ん中（画面の座標）
var gate := {}                ## 技で開く扉の情報。ふつうの通路なら空
var barred := false           ## まだ開けられないラウンドか

var _dug := {}                ## 細い道のうち、見えているマス
var _glow: PointLight2D
var _was_shut := false


func setup(source: Maze, data: Dictionary) -> void:
	maze = source
	passage = data
	modulate.a = 0.0
	visible = false
	for c: int in passage.cells:
		middle += maze.center(c) * Maze.PIXELS / passage.cells.size()


func _is_narrow() -> bool:
	return maze.crawl[passage.cells[0]] == 1


func shows(cell: int) -> bool:
	return visible and (_dug.has(cell) if _is_narrow() else passage.cells.has(cell))


func reveal(seconds: float) -> void:
	if visible:
		return
	visible = true
	create_tween().tween_property(self, "modulate:a", 1.0, seconds)
	if _is_narrow(): # 入口だけ見せる
		_dig(passage.cells[0])
		_dig(passage.cells[-1])
	if passage.kind == Maze.SECRET: # 秘境の入口は、かすかに光がもれる
		_glow = Lights.make(Color("9fd0ff"), 3.0, 0.45)
		_glow.position = maze.center(passage.cells[0]) * Maze.PIXELS
		add_child(_glow)
	refresh()


## 扉の状態が変わったら呼ぶ
func refresh() -> void:
	queue_redraw()
	if gate.is_empty() or not visible:
		return
	if _glow == null and not barred and not gate.open: # 向こうに何かある、と思わせるために光をもらす
		_glow = Lights.make({ Maze.CRACK: CRACK_GLOW, Maze.SEAL: SEAL_GLOW, Maze.TARGET: TARGET_GLOW }[gate.kind], 3.5, 0.7)
		_glow.position = Vector2(gate.x, gate.y) * Maze.PIXELS
		add_child(_glow)
	elif _glow and gate.open:
		var light := _glow
		_glow = null
		var tween := create_tween()
		tween.tween_property(light, "energy", 0.0, 1.5)
		tween.tween_callback(light.queue_free)


## 細い道を、近づいた所から見せる
func explore(at: Vector2, crawling: bool) -> void:
	if not visible or not _is_narrow():
		return
	if crawling:
		for c: int in passage.cells:
			if maze.center(c).distance_to(at) < 3.2:
				_dig(c)
	var shut := maze.shut[passage.cells[0]] == 1
	if shut != _was_shut:
		_was_shut = shut
		queue_redraw()


func _dig(c: int) -> void:
	if not _dug.has(c):
		_dug[c] = true
		queue_redraw()


func _process(_delta: float) -> void:
	if _glow and not gate.is_empty():
		_glow.energy = 0.7 + 0.25 * sin(Time.get_ticks_msec() * 0.003)


func _draw() -> void:
	var closed: bool = not gate.is_empty() and not gate.open
	for c: int in passage.cells:
		var at := Vector2(c % maze.width, c / maze.width) * Maze.PIXELS
		var box := Rect2(at, Vector2.ONE * (Maze.PIXELS + 0.5))
		if _is_narrow():
			if _dug.has(c):
				draw_rect(box, Color("4d5f63") if maze.shut[c] == 1 else Color("22383b"))
			continue
		draw_rect(box, Color("3f6263") if gate.is_empty() else Color("8f6f42"))
		if maze.tile[c] == Maze.Tile.PLANK:
			draw_rect(Rect2(at, Vector2(Maze.PIXELS + 0.5, 8)), Color("c69a63"))
		if not closed:
			continue
		if barred:
			draw_rect(box, Color("242d31"))
			for bar: float in [3.0, 13.0, 23.0]:
				draw_rect(Rect2(at + Vector2(bar, 0), Vector2(5, Maze.PIXELS + 0.5)), Color("7d8a8f"))
		else:
			var stone: Color = { Maze.CRACK: Color("7f6b5c"), Maze.SEAL: Color("3a2d5c"), Maze.TARGET: Color("4c6152") }[gate.kind]
			draw_rect(box, stone.darkened(0.2 * RoomView._noise(c % maze.width, c / maze.width)))
	if closed and not barred:
		match gate.kind:
			Maze.CRACK: _draw_crack()
			Maze.SEAL: _draw_seal()
			Maze.TARGET: _draw_bolt()
	if not gate.is_empty() and gate.kind == Maze.TARGET and not barred:
		_draw_target(Vector2(gate.x, gate.y) * Maze.PIXELS, gate.open)


func _area() -> Rect2:
	var first: int = passage.cells[0]
	var area := Rect2(Vector2(first % maze.width, first / maze.width) * Maze.PIXELS, Vector2.ZERO)
	for c: int in passage.cells:
		area = area.merge(Rect2(Vector2(c % maze.width, c / maze.width) * Maze.PIXELS, Vector2.ONE * Maze.PIXELS))
	return area


## 壁を貫くひび。奥の光がもれている
func _draw_crack() -> void:
	var area := _area()
	var line := PackedVector2Array()
	for i in 8:
		var along := i / 7.0
		var off := 0.5 + (RoomView._noise(i, int(area.position.x)) - 0.5) * 0.55
		line.append(area.position + area.size * (Vector2(off, along) if passage.side else Vector2(along, off)))
	draw_polyline(line, Color("1d1613"), 7.0)
	draw_polyline(line, Color(2.4, 1.8, 0.8), 2.0)
	for i: int in [2, 4, 5]:
		var branch := Vector2(16, -9) if i % 2 == 0 else Vector2(-15, 10)
		draw_line(line[i], line[i] + branch, Color("1d1613"), 4.0)
		draw_line(line[i], line[i] + branch * 0.7, Color(1.9, 1.4, 0.6), 1.5)


## 封印。光る輪と印
func _draw_seal() -> void:
	var light := Color(1.5, 1.0, 2.4)
	draw_arc(middle, 25.0, 0, TAU, 32, light, 2.5)
	draw_arc(middle, 17.0, 0, TAU, 24, light, 1.5)
	for i in 3:
		var a := TAU * i / 3.0 - PI / 2.0
		var b := a + TAU / 3.0
		draw_line(middle + Vector2.from_angle(a) * 17.0, middle + Vector2.from_angle(b) * 17.0, light, 1.5)
	for i in 6:
		draw_circle(middle + Vector2.from_angle(TAU * i / 6.0) * 25.0, 3.0, light)


## 的で開く扉。的と同じ印を付けて、つながりを示す
func _draw_bolt() -> void:
	var area := _area()
	draw_rect(area.grow(-3.0), Color("2c3a30"), false, 3.0)
	draw_arc(middle, 14.0, 0, TAU, 24, Color(0.9, 1.7, 0.7), 2.5)
	draw_circle(middle, 4.0, Color(0.9, 1.7, 0.7))


func _draw_target(at: Vector2, hit: bool) -> void:
	var ring := Color("5d6b60") if hit else Color(0.9, 1.9, 0.7)
	draw_circle(at, 21.0, Color("26332b"))
	draw_arc(at, 19.0, 0, TAU, 32, ring, 3.0)
	draw_arc(at, 11.0, 0, TAU, 24, ring, 2.5)
	draw_circle(at, 4.5, Color("3b453e") if hit else Color(2.2, 2.2, 1.2))
