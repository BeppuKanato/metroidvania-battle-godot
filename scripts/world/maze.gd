class_name Maze
extends RefCounted
## 地図1枚のデータ。マスは「y × 横幅 + x」の番号で表す。
## 見た目は持たない（描くのは view フォルダ）。

enum Tile { EMPTY, ROCK, PLANK, VINE }  ## 空き、岩、下から抜けられる足場、つた

const PIXELS := 32.0  ## 1マスの大きさ（画面の点の数）

## 通路の種類
const DOOR := &"door"          ## ふつうの扉
const CRACK := &"crack"        ## 近接で壊す、ひびの壁
const SEAL := &"seal"          ## 魔法で解く封印
const TARGET := &"target"      ## 投擲で的を撃つと開く扉
const SHORTCUT := &"shortcut"  ## 1マスの近道。奥の側から開く
const SECRET := &"secret"      ## 秘境へ続く細い道

var width: int
var height: int
var seed_used: int

var tile: PackedByteArray
var crawl: PackedByteArray  ## 1マスの細い道か
var shut: PackedByteArray   ## 閉じた扉か
var solid: PackedByteArray  ## 体が通れないか（岩か、閉じた扉）。動きの計算が何百万回も読むので、まとめておく
var room: PackedInt32Array  ## どの部屋か。部屋でなければ -1

var rooms: Array[Dictionary] = []     ## { type, x, y, w, h }
var passages: Array[Dictionary] = []  ## { kind, a, b, side, cells, middle, clue, target }
var starts := PackedInt32Array()      ## 開始する部屋
var pockets := PackedInt32Array()     ## 宝の部屋
var secrets := PackedInt32Array()     ## 秘境
var spots: Array[PackedInt32Array] = []  ## 部屋ごとの、立てて行き来できるマス
var links := {}  ## マス → そこから行けるマスの一覧
var moves := {}  ## マス → { 行き先: 動き方の番号 }（番号は Scout の表）
var glass := {}  ## ガラスの壁のマス。通れないのは岩と同じ（モードBで、地図を読み込んだ後に決める）


static func blank(w: int, h: int) -> Maze:
	var maze := Maze.new()
	maze.width = w
	maze.height = h
	maze.tile.resize(w * h)
	maze.tile.fill(Tile.ROCK)
	maze.crawl.resize(w * h)
	maze.shut.resize(w * h)
	maze.solid.resize(w * h)
	maze.solid.fill(1)
	maze.room.resize(w * h)
	maze.room.fill(-1)
	return maze


## 乱闘の広間
static func hall() -> Maze:
	var maze := Maze.blank(50, 28)
	maze.rooms.append({ type = "乱闘", x = 3, y = 3, w = 44, h = 20 })
	maze.box(3, 3, 46, 22, Tile.EMPTY, 0)
	maze.box(9, 19, 15, 19, Tile.PLANK, 0)
	maze.box(34, 19, 40, 19, Tile.PLANK, 0)
	maze.box(20, 15, 29, 15, Tile.PLANK, 0)
	maze.box(7, 11, 13, 11, Tile.PLANK, 0)
	maze.box(36, 11, 42, 11, Tile.PLANK, 0)
	maze.box(23, 21, 26, 22, Tile.ROCK, 0)
	return maze


func box(x1: int, y1: int, x2: int, y2: int, what: Tile, room_index: int) -> void:
	for y in range(y1, y2 + 1):
		for x in range(x1, x2 + 1):
			set_tile(y * width + x, what)
			room[y * width + x] = room_index


func set_tile(cell: int, what: int) -> void:
	tile[cell] = what
	solid[cell] = 1 if what == Tile.ROCK or shut[cell] == 1 else 0


func set_shut(cells: PackedInt32Array, closed: bool) -> void:
	for c in cells:
		shut[c] = 1 if closed else 0
		solid[c] = 1 if closed or tile[c] == Tile.ROCK else 0


func cell_at(x: float, y: float) -> int:
	return floori(y) * width + floori(x)


func center(cell: int) -> Vector2:
	return Vector2(cell % width + 0.5, cell / width + 0.5)


func inside(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < width and y < height


func is_solid(x: int, y: int) -> bool:
	return not inside(x, y) or solid[y * width + x] == 1


func tile_at(x: int, y: int) -> int:
	return tile[y * width + x] if inside(x, y) else Tile.ROCK


func room_at(x: int, y: int) -> int:
	return room[y * width + x] if inside(x, y) else -1


func room_middle(index: int) -> Vector2:
	var r := rooms[index]
	return Vector2(r.x + r.w / 2.0, r.y + r.h / 2.0)


## そのマスに立てるか（足元が岩・足場・閉じた扉）
func can_stand(cell: int) -> bool:
	if cell < 0 or cell + width >= solid.size(): # 地図の外
		return false
	return solid[cell] == 0 and (solid[cell + width] == 1 or tile[cell + width] == Tile.PLANK)


## 2点の間に、岩や閉じた扉がないか
func sees(from: Vector2, to: Vector2, fine := 3.0) -> bool:
	var n := ceili(from.distance_to(to) * fine)
	for i in range(1, n):
		var p := from.lerp(to, float(i) / n)
		if is_solid(floori(p.x), floori(p.y)):
			return false
	return true


# ---- 保存と読み込み ----

const FIELDS := ["width", "height", "seed_used", "tile", "crawl", "shut", "room", "rooms", "passages", "starts", "pockets", "secrets", "spots", "links", "moves"]


func save(path: String) -> void:
	var data := {}
	for field: String in FIELDS:
		data[field] = get(field)
	var file := FileAccess.open_compressed(path, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	file.store_var(data)


static func load_file(path: String) -> Maze:
	var file := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if file == null:
		return null
	var data: Dictionary = file.get_var()
	var maze := Maze.new()
	for field: String in FIELDS:
		var value: Variant = data[field]
		if value is Array: # 型つきの配列に入れ直す
			(maze.get(field) as Array).assign(value)
		else:
			maze.set(field, value)
	maze.solid.resize(maze.tile.size())
	for c in maze.tile.size():
		maze.solid[c] = 1 if maze.tile[c] == Tile.ROCK or maze.shut[c] == 1 else 0
	return maze
