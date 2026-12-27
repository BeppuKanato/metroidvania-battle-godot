class_name RoomView
extends Node2D
## 1つの部屋の見た目。背景、岩、足場、つた、たいまつ。
## 絵は最初に1回だけ描いて使い回すので、部屋が多くても重くならない。

const WALLS := {
	"縦穴": Color("2f6d72"), "通路": Color("48706a"), "アクション": Color("85594a"),
	"休憩": Color("4b7d4d"), "秘境": Color("5a7fb0"), "宝": Color("7a6596"), "乱闘": Color("6d4f7d"),
}
const ROCK := Color("2b3f42")
const MOSS := Color("9cc7a9")

var maze: Maze
var index: int
var seen := false

var _torches: Array[Vector2] = []
var _lights: Array[PointLight2D] = []


func setup(source: Maze, room: int) -> void:
	maze = source
	index = room
	modulate.a = 0.0
	visible = false
	_place_torches()


func reveal(seconds: float) -> void:
	seen = true
	visible = true
	for spot in _torches:
		var light := Lights.make(Color("ffb066"), 6.0, 0.0)
		light.position = spot
		add_child(light)
		_lights.append(light)
	create_tween().tween_property(self, "modulate:a", 1.0, seconds)
	if _lights.is_empty():
		return
	var tween := create_tween().set_parallel()
	for i in _lights.size(): # 奥のたいまつへ順に灯る
		tween.tween_property(_lights[i], "energy", 0.75, 0.5).set_delay(0.15 + i * 0.18)


func _place_torches() -> void:
	var r: Dictionary = maze.rooms[index]
	if r.type == "宝": # 宝の部屋は、宝の光だけで照らす
		return
	var count := clampi(int(r.w) / 14, 1, 3)
	for i in count:
		var x := int(r.x + r.w * (i + 0.5) / count)
		var y := int(r.y + r.h * 0.55)
		if maze.tile_at(x, y) == Maze.Tile.EMPTY and maze.room_at(x, y) == index:
			_torches.append((Vector2(x, y) + Vector2(0.5, 0.5)) * Maze.PIXELS)


func _draw() -> void:
	var r: Dictionary = maze.rooms[index]
	var wall: Color = WALLS.get(r.type, WALLS["通路"])
	for y in range(r.y, r.y + r.h):
		for x in range(r.x, r.x + r.w):
			if maze.room_at(x, y) == index:
				_draw_wall(x, y, wall)
	for y in range(r.y - 2, r.y + r.h + 2): # 部屋を囲む岩は2マス分だけ描く
		for x in range(r.x - 2, r.x + r.w + 2):
			_draw_front(x, y)
	for spot in _torches:
		draw_rect(Rect2(spot + Vector2(-2, 0), Vector2(4, 14)), Color("5a4330"))
		draw_circle(spot, 5.0, Color(2.2, 1.3, 0.5))


## 奥の壁。柱と石積みの線
func _draw_wall(x: int, y: int, color: Color) -> void:
	var size := Maze.PIXELS
	var at := Vector2(x, y) * size
	var pillar := posmod(x + index, 7) == 0
	draw_rect(Rect2(at, Vector2.ONE * (size + 0.5)), color.darkened(0.22 if pillar else 0.05 * _noise(x, y)))
	if pillar:
		draw_rect(Rect2(at + Vector2(size * 0.12, 0), Vector2(size * 0.12, size + 0.5)), color.darkened(0.08))
	elif y % 2 == 0:
		var line := color.darkened(0.13)
		draw_rect(Rect2(at, Vector2(size + 0.5, 1.5)), line)
		if posmod(x + (y / 2) % 2, 2) == 0:
			draw_rect(Rect2(at, Vector2(1.5, size * 2.0 if maze.room_at(x, y + 1) == index else size)), line)


func _draw_front(x: int, y: int) -> void:
	var size := Maze.PIXELS
	var at := Vector2(x, y) * size
	if maze.glass.has(y * maze.width + x): # ガラスは WindowView が描く
		return
	var owner_room := maze.room_at(x, y)
	if owner_room != index and owner_room != -1:
		return
	match maze.tile_at(x, y):
		Maze.Tile.ROCK:
			var far := _distance_from_room(x, y)
			if far > 2:
				return
			draw_rect(Rect2(at, Vector2.ONE * (size + 0.5)), ROCK.darkened(0.25 * _noise(x, y) + (0.35 if far == 2 else 0.0)))
			if owner_room == index or far == 1:
				_draw_edges(x, y, at)
		Maze.Tile.PLANK:
			if owner_room == index:
				draw_rect(Rect2(at, Vector2(size + 0.5, 8)), Color("c69a63"))
				draw_rect(Rect2(at + Vector2(0, 8), Vector2(size + 0.5, 3)), Color("7b5a37"))
				draw_rect(Rect2(at + Vector2(size - 1, 0), Vector2(1.5, 8)), Color("9a7347"))
		Maze.Tile.VINE:
			var sway := 5.0 if y % 2 == 0 else -5.0
			draw_polyline(PackedVector2Array([at + Vector2(16, 0), at + Vector2(16 + sway, 16), at + Vector2(16, 32)]), Color("7fb069"), 4.0)
			draw_circle(at + Vector2(16 + sway * 2, 16), 5.0, Color("a5cf7f"))


## 部屋の空きに面した辺を明るくして、足場と壁の形を読みやすくする
func _draw_edges(x: int, y: int, at: Vector2) -> void:
	var size := Maze.PIXELS
	if _is_open(x, y - 1):
		draw_rect(Rect2(at, Vector2(size + 0.5, 5)), MOSS)
		if _noise(x, y) > 0.5:
			draw_colored_polygon(PackedVector2Array([at + Vector2(8, 5), at + Vector2(20, 5), at + Vector2(14, 12)]), MOSS.darkened(0.15))
	if _is_open(x, y + 1):
		draw_rect(Rect2(at + Vector2(0, size - 3), Vector2(size + 0.5, 3.5)), ROCK.lightened(0.18))
	if _is_open(x - 1, y):
		draw_rect(Rect2(at, Vector2(3, size + 0.5)), ROCK.lightened(0.18))
	if _is_open(x + 1, y):
		draw_rect(Rect2(at + Vector2(size - 3, 0), Vector2(3.5, size + 0.5)), ROCK.lightened(0.18))


func _is_open(x: int, y: int) -> bool:
	return maze.room_at(x, y) == index and maze.tile_at(x, y) != Maze.Tile.ROCK


## この部屋から何マス離れているか（0〜3）
func _distance_from_room(x: int, y: int) -> int:
	for far in 3:
		for dy in range(-far, far + 1):
			for dx in range(-far, far + 1):
				if maze.room_at(x + dx, y + dy) == index:
					return far
	return 3


## 場所ごとに決まった 0〜1 の値。見た目のばらつき用
static func _noise(x: int, y: int) -> float:
	return fposmod(sin(x * 12.9898 + y * 78.233) * 43758.5453, 1.0)
