class_name Maze
extends RefCounted
## 地図のデータ。1マス単位で「岩か」「どの部屋か」などを答える。
## 見た目は持たない（描くのは maze_view.gd）。

enum Tile { EMPTY, ROCK, PLANK, VINE }

const PIXELS := 32.0  ## 1マスの大きさ（画面の点の数）

var width: int
var height: int
var start: Vector2i
var rooms: Array = []      ## { type, x, y, w, h }
var passages: Array = []   ## { kind, a, b, side, cells: Array[Vector2i] }
var treasures: Array = []  ## { room, cell: Vector2i, secret }

var _tile: PackedByteArray
var _crawl: PackedByteArray
var _shut: PackedByteArray
var _room: PackedInt32Array


static func load_file(path: String) -> Maze:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var maze := Maze.new()
	maze.width = int(data.width)
	maze.height = int(data.height)
	maze.start = _cell(data.start)
	maze._tile = _digits(data.tile)
	maze._crawl = _digits(data.crawl)
	maze._shut = _digits(data.shut)
	for line: String in data.room:
		for number in line.split(","):
			maze._room.append(int(number))
	for r: Dictionary in data.rooms:
		maze.rooms.append({ type = r.type, x = int(r.x), y = int(r.y), w = int(r.w), h = int(r.h) })
	for p: Dictionary in data.passages:
		var cells: Array[Vector2i] = []
		for c: Array in p.cells:
			cells.append(_cell(c))
		maze.passages.append({ kind = p.kind, a = int(p.a), b = int(p.b), side = p.side, cells = cells })
	for t: Dictionary in data.treasures:
		maze.treasures.append({ room = int(t.room), cell = _cell(t.cell), secret = t.secret })
	return maze


func inside(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < width and y < height


func tile(x: int, y: int) -> int:
	return _tile[y * width + x] if inside(x, y) else Tile.ROCK


## 体が通れないマスか（岩、または閉じた扉）
func is_solid(x: int, y: int) -> bool:
	return not inside(x, y) or _tile[y * width + x] == Tile.ROCK or _shut[y * width + x] == 1


## 這って進む1マスの細い道か
func is_crawl(x: int, y: int) -> bool:
	return inside(x, y) and _crawl[y * width + x] == 1


func is_shut(x: int, y: int) -> bool:
	return inside(x, y) and _shut[y * width + x] == 1


func room_at(x: int, y: int) -> int:
	return _room[y * width + x] if inside(x, y) else -1


func open_cells(cells: Array[Vector2i]) -> void:
	for c in cells:
		_shut[c.y * width + c.x] = 0


func room_center(index: int) -> Vector2:
	var r: Dictionary = rooms[index]
	return Vector2(r.x + r.w / 2.0, r.y + r.h / 2.0)


static func _cell(pair: Array) -> Vector2i:
	return Vector2i(int(pair[0]), int(pair[1]))


static func _digits(lines: Array) -> PackedByteArray:
	var out := PackedByteArray()
	for line: String in lines:
		for i in line.length():
			out.append(line.unicode_at(i) - 48)
	return out
