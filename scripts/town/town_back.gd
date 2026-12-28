class_name TownBack
extends Node2D
## 夜市と、地下の賭場の景色。動かないものは1回だけ描き、壁画・王様・井戸の光は別の部品にする。

const SIZE := Maze.PIXELS
const STONE := Color("5b6472")
const SOIL := Color("33293a")
const WOOD := Color("7a5737")
const MURAL_AT := Vector2(752, 292)
const MURAL_SIZE := 56.0

var town: Town

var _mural := Node2D.new()
var _king := Node2D.new()
var _clock := 0.0


func _ready() -> void:
	_mural.draw.connect(_draw_mural)
	_king.draw.connect(_draw_king)
	add_child(_mural)
	add_child(_king)
	for one: Array in [[20.0, 9.0], [26.0, 6.4], [33.0, 9.0], [41.0, 9.0], [48.5, 9.0], [58.5, 9.0], [14.0, 9.5], [4.5, 9.5]]: # 提灯
		_light(Color("ffb25e"), 7.5, 0.85, Vector2(one[0], one[1] + 0.6))
	_light(Color("8fb4ff"), 14.0, 0.5, Vector2(12.0, 5.0))      # 月
	_light(Color("ff9a4a"), 5.0, 1.5, Vector2(10.0, 15.2))      # 井戸から漏れる明かり
	for x: float in [7.0, 14.5, 20.5, 26.0]:
		_light(Color("ff9d52"), 7.5, 1.0, Vector2(x, 30.0))


## まだ壁画の前で見ていないかけらは、はまる前の姿で描く
func _draw_mural() -> void:
	var placed: Array[int] = []
	placed.assign(town.locker.pieces.filter(func(i: int) -> bool: return not i in town.locker.fresh))
	MuralArt.draw(_mural, MURAL_AT, MURAL_SIZE, placed, Deeds.open_ones(placed), 0.5 + 0.5 * sin(_clock * 3.0))


func _light(color: Color, reach: float, energy: float, at: Vector2) -> void:
	var light := Lights.make(color, reach, energy)
	light.position = at * SIZE
	add_child(light)


func refresh() -> void:
	_mural.queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_clock += delta
	if town.is_under():
		_king.queue_redraw()
	else:
		_mural.queue_redraw()


func _draw() -> void:
	_draw_sky()
	_draw_vault()
	_draw_garland()
	_draw_tailor()
	_draw_props()
	_draw_soil()
	_draw_den()


func _draw_sky() -> void:
	for i in 8:
		draw_rect(Rect2(0, i * SIZE * 2.0, Town.WIDTH * SIZE, SIZE * 2.0 + 1), Color("141a3c").lerp(Color("4a3f72"), i / 7.0))
	for i in 70:
		var at := Vector2(fposmod(i * 397.0, Town.WIDTH * SIZE), fposmod(i * 151.0, 330.0))
		draw_circle(at, 1.0 + i % 3 * 0.5, Color(1.3, 1.3, 1.1, 0.8))
	draw_circle(Vector2(400, 190), 46, Color(1.35, 1.25, 0.95))
	draw_circle(Vector2(386, 180), 9, Color(1.15, 1.05, 0.78))
	draw_circle(Vector2(416, 206), 12, Color(1.15, 1.05, 0.78))
	# 遠くの、傾いた塔。沈んだ王国の名残
	for one: Array in [[90, 250, 60, 0.06], [560, 210, 74, -0.05], [1560, 230, 66, 0.07], [1930, 180, 80, -0.04]]:
		draw_set_transform(Vector2(one[0], 512), one[3])
		var dim := Color("2a2a52")
		draw_rect(Rect2(-one[2] / 2.0, -one[1], one[2], one[1] + 40), dim)
		draw_colored_polygon(PackedVector2Array([Vector2(-one[2] * 0.65, -one[1]), Vector2(0, -one[1] - one[2]), Vector2(one[2] * 0.65, -one[1])]), dim.darkened(0.15))
		draw_rect(Rect2(-6, -one[1] + 26, 12, 20), Color("6a5f8a"))
	draw_set_transform(Vector2.ZERO)


## 宝物庫の門と、壁画のある壁
func _draw_vault() -> void:
	draw_rect(Rect2(690, 236, 660, 276), STONE.darkened(0.12))
	for row in 9:
		for i in 11:
			var x := 690.0 + i * 64.0 - (32.0 if row % 2 == 1 else 0.0)
			var left := maxf(690.0, x)
			var right := minf(1350.0, x + 62.0)
			if right > left:
				draw_rect(Rect2(left, 236.0 + row * 31.0, right - left, 29.0), STONE.darkened(0.04 + 0.05 * ((i * 5 + row * 3) % 4)))
	for i in 11: # 上のぎざぎざ
		draw_rect(Rect2(690 + i * 62, 210, 38, 27), STONE.darkened(0.08))
	var middle := Vector2(1184, 512)
	draw_circle(middle + Vector2(0, -104), 74, STONE.lightened(0.16))
	draw_rect(Rect2(middle.x - 74, middle.y - 104, 148, 104), STONE.lightened(0.16))
	draw_circle(middle + Vector2(0, -104), 58, Color("0b0a18"))
	draw_rect(Rect2(middle.x - 58, middle.y - 104, 116, 104), Color("0b0a18"))
	for i in 14: # 奥へ続く光
		draw_circle(middle + Vector2(0, -58), 54.0 - i * 3.8, Color(1.0, 0.72, 0.32, 0.06))
	TreasureIcon.draw(self, middle + Vector2(0, -190), 34.0, Color(1.3, 1.05, 0.4))


## 提灯をつないだ綱
func _draw_garland() -> void:
	var posts := [80.0, 448.0, 660.0, 1380.0, 1560.0, 1880.0, 2040.0]
	for x: float in posts:
		if x < 690.0 or x > 1350.0:
			draw_rect(Rect2(x - 3, 280, 6, 232), WOOD.darkened(0.3))
	for i in posts.size() - 1:
		var from := Vector2(posts[i], 286)
		var to := Vector2(posts[i + 1], 286)
		if i == 2: # 壁の前は、上の縁に沿わせる
			from.y = 200
			to.y = 200
		var line := PackedVector2Array()
		for j in 21:
			var t := j / 20.0
			line.append(from.lerp(to, t) + Vector2(0, sin(t * PI) * 34.0))
		draw_polyline(line, Color("1c1626"), 2.0)
		var count := maxi(2, int((to.x - from.x) / 90.0))
		for j in count:
			var t := (j + 0.5) / count
			var at := from.lerp(to, t) + Vector2(0, sin(t * PI) * 34.0 + 15.0)
			var color: Color = [Color(1.7, 0.75, 0.35), Color(1.7, 1.2, 0.5), Color(1.6, 0.55, 0.5)][(i + j) % 3]
			Costume._oval(self, color, at, Vector2(9, 11))
			draw_rect(Rect2(at.x - 5, at.y - 13, 10, 3), Color("2a2030"))
			draw_rect(Rect2(at.x - 5, at.y + 10, 10, 3), Color("2a2030"))


func _draw_tailor() -> void:
	var left := 50.0 * SIZE
	var wide := 7.0 * SIZE
	draw_rect(Rect2(left + 8, 11 * SIZE, wide - 16, 5 * SIZE), Color("5a3350"))
	for i in 4: # 掛けてある服
		var at := Vector2(left + 42 + i * 47, 12.7 * SIZE)
		draw_line(at + Vector2(0, -26), at + Vector2(0, -8), Color("d8d2c0"), 1.5)
		Costume._poly(self, [Color("d9553c"), Color("4f8fae"), Color("e3bd6b"), Color("6fae5c")][i], [at.x - 7, at.y - 8, at.x + 7, at.y - 8, at.x + 15, at.y + 26, at.x - 15, at.y + 26])
	draw_rect(Rect2(left + 4, 14.6 * SIZE, wide - 8, 1.4 * SIZE), WOOD)
	draw_rect(Rect2(left, 14.4 * SIZE, wide, 8), WOOD.lightened(0.2))
	for i in 7: # 縞の屋根
		var x := left + i * SIZE
		var color := Color("e9e2cf") if i % 2 == 0 else Color("c9483a")
		draw_rect(Rect2(x, 11 * SIZE, SIZE, 20), color)
		draw_circle(Vector2(x + SIZE / 2.0, 11 * SIZE + 20), SIZE / 2.0, color)
	draw_rect(Rect2(left - 4, 11 * SIZE - 4, wide + 8, 7), WOOD.lightened(0.1))
	# 店主。大きなまち針を背負った、小さなお化け
	var at := Vector2(53.5 * SIZE, 14.4 * SIZE)
	draw_circle(at + Vector2(0, -26), 19, Color("dfe9f4"))
	draw_rect(Rect2(at.x - 19, at.y - 26, 38, 26), Color("dfe9f4"))
	for x: float in [-7.0, 5.0]:
		draw_line(at + Vector2(x, -31), at + Vector2(x, -23), Costume.DARK, 4.0)
	draw_line(at + Vector2(22, 0), at + Vector2(30, -54), Color("b9c4cf"), 3.0)
	draw_circle(at + Vector2(30, -56), 6.0, Costume.RED)


func _draw_props() -> void:
	# 井戸。看板はないが、底が明るい
	for x: float in [8.0, 11.0]:
		draw_rect(Rect2(x * SIZE, 15 * SIZE, SIZE, SIZE), STONE.lightened(0.05))
		draw_rect(Rect2(x * SIZE - 2, 15 * SIZE, SIZE + 4, 7), STONE.lightened(0.22))
	draw_rect(Rect2(8 * SIZE + 4, 12 * SIZE, 6, 3 * SIZE), WOOD)
	draw_rect(Rect2(12 * SIZE - 10, 12 * SIZE, 6, 3 * SIZE), WOOD)
	draw_colored_polygon(PackedVector2Array([Vector2(7.6, 12) * SIZE, Vector2(10, 10.7) * SIZE, Vector2(12.4, 12) * SIZE]), Color("6b3b45"))
	draw_colored_polygon(PackedVector2Array([Vector2(9, 15.9) * SIZE, Vector2(11, 15.9) * SIZE, Vector2(11.7, 12.2) * SIZE, Vector2(8.3, 12.2) * SIZE]), Color(1.3, 0.7, 0.3, 0.16))
	# 幌の荷車
	draw_rect(Rect2(15 * SIZE, 12 * SIZE, 4 * SIZE, 8), Color("d8c79a"))
	draw_rect(Rect2(15 * SIZE + 6, 12 * SIZE + 8, 4 * SIZE - 12, 56), Color("b7a478").darkened(0.35))
	draw_rect(Rect2(15 * SIZE, 14.1 * SIZE, 4 * SIZE, 1.1 * SIZE), WOOD)
	for x: float in [15.8, 18.2]:
		draw_circle(Vector2(x, 15.3) * SIZE, 21, WOOD.darkened(0.35))
		draw_circle(Vector2(x, 15.3) * SIZE, 7, WOOD.lightened(0.2))
	# 木箱と果物
	for one: Array in [[43.0, 13.0, 3.0], [43.4, 14.5, 1.5], [45.0, 14.5, 1.5]]:
		var box := Rect2(Vector2(one[0], one[1]) * SIZE, Vector2(one[2] if one[1] > 14.0 else 3.0, 1.5) * SIZE)
		draw_rect(box, WOOD.darkened(0.08))
		draw_rect(box, WOOD.darkened(0.4), false, 3.0)
		draw_line(box.position, box.end, WOOD.darkened(0.3), 3.0)
	for i in 5:
		draw_circle(Vector2(43.6 + i * 0.5, 12.85) * SIZE, 7, [Color("e08a3c"), Color("d9553c")][i % 2])


func _draw_soil() -> void:
	draw_rect(Rect2(0, Town.GROUND * SIZE, Town.WIDTH * SIZE, (Town.HEIGHT - Town.GROUND) * SIZE + 200), SOIL.darkened(0.35))
	for x in Town.WIDTH: # 石畳
		if x in [9, 10]:
			continue
		var tone := STONE.lightened(0.10 + 0.05 * (x * 7 % 3))
		draw_rect(Rect2(x * SIZE + 1, Town.GROUND * SIZE, SIZE - 2, 14), tone)
		draw_rect(Rect2(x * SIZE + 1, Town.GROUND * SIZE + 14, SIZE - 2, 12), STONE.darkened(0.25 + 0.06 * (x * 5 % 3)))
	for i in 60: # 土の中の石と骨
		var at := Vector2(fposmod(i * 283.0, Town.WIDTH * SIZE), Town.GROUND * SIZE + 50 + fposmod(i * 97.0, 280.0))
		if absf(at.x - 320) > 60:
			draw_circle(at, 4.0 + i % 4 * 2.0, SOIL.lightened(0.02 + 0.02 * (i % 3)))


## 井戸の底の賭場。上の静かな夜とは反対に、赤くて明るい
func _draw_den() -> void:
	draw_rect(Rect2(9 * SIZE, 15 * SIZE, 2 * SIZE, 13 * SIZE + 2), Color("2c1c2c"))
	for y in range(17, 28):
		draw_line(Vector2(9 * SIZE, y * SIZE), Vector2(11 * SIZE, y * SIZE), Color("3d2a3a"), 2.0)
	var top := Town.DEN_TOP * SIZE
	var floor_y := Town.DEN_FLOOR * SIZE
	draw_rect(Rect2(4 * SIZE, top, 24 * SIZE, floor_y - top), Color("5e2233"))
	for i in 24: # 垂れ幕のひだ
		draw_rect(Rect2((4 + i) * SIZE, top, SIZE * 0.5, floor_y - top), Color("742b3e"))
	for i in 12: # 金の房
		draw_circle(Vector2(5 + i * 2, Town.DEN_TOP) * SIZE, SIZE, Color("c99a3f"))
		draw_circle(Vector2(5 + i * 2, Town.DEN_TOP) * SIZE + Vector2(0, -5), SIZE - 4, Color("8f3346"))
	draw_rect(Rect2(9 * SIZE, top - 4, 2 * SIZE, 40), Color("2c1c2c"))
	draw_rect(Rect2(4 * SIZE, floor_y, 24 * SIZE, 12), Color("c08b4f"))
	for i in 12:
		draw_rect(Rect2((4 + i * 2) * SIZE, floor_y, SIZE, 12), Color("9a6a3a"))
	# 帰りの縄
	draw_line(Vector2(10.5, 15.0) * SIZE, Vector2(10.5, 33.0) * SIZE, Color("c9a86a"), 4.0)
	for y in range(16, 33):
		draw_circle(Vector2(10.5, y) * SIZE, 5.0, Color("b08c50"))
	# 見物のお化けと、積まれた金貨
	for one: Array in [[6.2, 0.0], [13.6, 1.0], [25.4, 2.0]]:
		var at := Vector2(one[0], Town.DEN_FLOOR) * SIZE
		var pale := Color("cfd9ea").darkened(0.1 * one[1])
		draw_circle(at + Vector2(0, -34), 17, pale)
		draw_rect(Rect2(at.x - 17, at.y - 34, 34, 34), pale)
		for x: float in [-4.0, 6.0]:
			draw_line(at + Vector2(x, -39), at + Vector2(x, -31), Costume.DARK, 3.5)
		draw_circle(at + Vector2(1, -23), 4.0, Costume.DARK)
	for i in 9:
		draw_circle(Vector2(16.0 + i % 5 * 0.4, Town.DEN_FLOOR - 0.15 - i / 5 * 0.28) * SIZE, 6.5, Costume.GOLD.darkened(0.08 * (i % 3)))
	for x: float in [7.0, 14.5, 26.0]:
		var at := Vector2(x, 30.2) * SIZE
		draw_rect(Rect2(at.x - 4, at.y, 8, 20), Color("e9e2cf"))
		Costume._oval(self, Color(2.2, 1.4, 0.5), at + Vector2(0, -7), Vector2(4, 8))


func _draw_king() -> void:
	var floor_y := Town.DEN_FLOOR * SIZE
	var bored: StringName = &"laugh" if fposmod(_clock, 7.0) < 1.4 else &"calm"
	KingArt.draw(_king, Vector2(20.5 * SIZE, floor_y), 1.0, 0, bored, _clock)
	_king.draw_rect(Rect2(21.7 * SIZE, floor_y - 34, 78, 8), WOOD.lightened(0.15))
	_king.draw_rect(Rect2(21.7 * SIZE + 8, floor_y - 26, 8, 26), WOOD)
	_king.draw_rect(Rect2(21.7 * SIZE + 62, floor_y - 26, 8, 26), WOOD)
	KingArt.die(_king, Vector2(22.4 * SIZE, floor_y - 44), 19.0, 6, 0.1)
	KingArt.die(_king, Vector2(23.4 * SIZE, floor_y - 43), 19.0, 1, -0.15)
