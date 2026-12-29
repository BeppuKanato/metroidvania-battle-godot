class_name VillageBack
extends Node2D
## ストーリーの街の景色。動かないものは1回だけ描き、住民・水・旗など動くものは別の部品で毎コマ描く。

const S := Maze.PIXELS
const FLOOR := Town.GROUND * Maze.PIXELS
const GRASS := Color("9ccf86")
const WALL := Color("f3e6cf")
const WOOD := Color("a9764a")
const STONE := Color("b9bcc9")

var village: Village
var _living := Node2D.new()
var _clock := 0.0


func _ready() -> void:
	_living.draw.connect(_draw_living)
	add_child(_living)


func refresh() -> void:
	queue_redraw()


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_clock += delta
		_living.queue_redraw()


func _has(who: StringName) -> bool:
	return who in village.life.helped


# ---- 動かないもの ----

func _draw() -> void:
	_draw_sky()
	_draw_arena()
	_draw_hill()
	_draw_home()
	_draw_bakery()
	_draw_shop()
	_draw_plaza()
	_draw_stage()
	_draw_casino()
	_draw_ground()


func _draw_sky() -> void:
	var wide := Village.WIDE * S
	for i in 10:
		draw_rect(Rect2(0, i * 52, wide, 53), Color("8fc7e8").lerp(Color("fbe3cf"), i / 9.0))
	for i in 16: # 雲
		var at := Vector2(fposmod(i * 731.0, wide), 70 + fposmod(i * 83.0, 170.0))
		for j in 4:
			Costume._oval(self, Color(1, 1, 1, 0.75), at + Vector2(j * 26 - 40, -8 if j in [1, 2] else 0), Vector2(28, 17 + j % 2 * 5))
	for i in 14: # 遠くの丘と、小さな家々
		Costume._oval(self, Color("b7d9c0").lerp(Color("9cc9b4"), i % 2), Vector2(i * 260.0 + 40, FLOOR + 30), Vector2(230, 120 + i % 3 * 34))
	for i in 22:
		var at := Vector2(i * 158.0 + 60, FLOOR - 78 - i * 37 % 44)
		draw_rect(Rect2(at, Vector2(30, 40)), Color("e9dccb"))
		draw_colored_polygon(PackedVector2Array([at + Vector2(-6, 0), at + Vector2(15, -18), at + Vector2(36, 0)]), Color("d8a08e"))


func _house(x: float, wide: float, tall: float, wall: Color, roof: Color) -> Rect2:
	var box := Rect2(x * S, FLOOR - tall * S, wide * S, tall * S)
	draw_rect(box, wall)
	draw_colored_polygon(PackedVector2Array([box.position + Vector2(-22, 6), box.position + Vector2(box.size.x * 0.24, -56), box.position + Vector2(box.size.x * 0.76, -56), box.position + Vector2(box.size.x + 22, 6)]), roof)
	return box


func _door(at: Vector2, color: Color) -> void:
	draw_circle(at + Vector2(0, -62), 22, color)
	draw_rect(Rect2(at.x - 22, at.y - 62, 44, 62), color)
	draw_circle(at + Vector2(12, -34), 3.5, Color("f7cf6a"))


func _window(at: Vector2, lit: bool) -> void:
	draw_rect(Rect2(at - Vector2(23, 23), Vector2(46, 46)), WOOD)
	draw_rect(Rect2(at - Vector2(18, 18), Vector2(36, 36)), Color("ffe59a") if lit else Color("9fb4c4"))
	draw_line(at - Vector2(0, 18), at + Vector2(0, 18), WOOD, 4.0)
	draw_line(at - Vector2(18, 0), at + Vector2(18, 0), WOOD, 4.0)


func _draw_home() -> void:
	var box := _house(5, 6, 4.2, WALL, Color("7fa8c9"))
	_door(Vector2(box.position.x + 50, FLOOR), Color("6b8f71"))
	_window(Vector2(box.position.x + 130, FLOOR - 76), true)
	var y := FLOOR - 22.0 # 持っている武器とスキルを、軒先に並べる
	for i in village.life.goods.size():
		var item := village.life.goods[i]
		var at := Vector2(box.position.x + 92 + i % 5 * 24, y - i / 5 * 24)
		SkillIcon.draw(self, _icon(item), at, 18.0, Color("6a5a4a"))


static func _icon(item: StringName) -> StringName:
	return { &"sword": &"arm_std", &"mallet": &"hammer", &"bow": &"bow" }.get(item, item)


func _draw_bakery() -> void:
	var fixed := _has(&"baker")
	var box := _house(15, 7, 4.4, Color("f7d9b0") if fixed else Color("d8cdbd"), Color("d9805b") if fixed else Color("ad8f80"))
	_door(Vector2(box.position.x + 176, FLOOR), Color("8a5a3a"))
	draw_rect(Rect2(box.position.x + 26, FLOOR - 104, 104, 62), WOOD)
	draw_rect(Rect2(box.position.x + 32, FLOOR - 98, 92, 50), Color("ffe9b0") if fixed else Color("8d99a3"))
	if fixed:
		for i in 6: # 焼きたてのパン
			Costume._oval(self, Color("d99a4e"), Vector2(box.position.x + 48 + i % 3 * 30, FLOOR - 58 - i / 3 * 22), Vector2(12, 7))
	draw_rect(Rect2(box.position.x + 150, box.position.y - 84, 26, 52), Color("a86b55"))


func _draw_shop() -> void:
	var box := _house(26, 6, 4.2, Color("dcd3ea"), Color("8f7fbf"))
	_door(Vector2(box.position.x + 146, FLOOR), Color("5d4f8a"))
	draw_rect(Rect2(box.position.x + 16, FLOOR - 106, 96, 60), WOOD)
	draw_rect(Rect2(box.position.x + 21, FLOOR - 101, 86, 50), Color("fff3d6"))
	for i in 3:
		SkillIcon.draw(self, [&"arm_heavy", &"hammer", &"bow"][i], Vector2(box.position.x + 38 + i * 27, FLOOR - 76), 26.0, Color("5d4f8a"))


func _draw_plaza() -> void:
	var x := 39.5 * S
	for one: Array in [[96.0, 26.0, 0.0], [20.0, 62.0, -26.0], [54.0, 16.0, -84.0]]: # 噴水の石
		draw_rect(Rect2(x - one[0], FLOOR - one[1] + one[2], one[0] * 2.0, one[1]), STONE)
		draw_rect(Rect2(x - one[0] - 5, FLOOR - one[1] + one[2], one[0] * 2.0 + 10, 7), STONE.lightened(0.3))
	var fixed := _has(&"gardener")
	for i in 44 if fixed else 9: # 花。直ると街じゅうに咲く
		var at := Vector2(fposmod(i * 419.0, 82.0 * S) + 60.0, FLOOR) if fixed else Vector2(x - 210 + i * 52, FLOOR)
		var color: Color = [Color("f29ab0"), Color("ffd27a"), Color("ffffff"), Color("b9a3e3")][i % 4]
		var tip := at + (Vector2(0, -20 - i % 3 * 5) if fixed else Vector2(9, -8))
		draw_line(at, tip, Color("6fae5c") if fixed else Color("a59a6a"), 3.0)
		if fixed:
			for j in 5:
				draw_circle(tip + Vector2.from_angle(TAU * j / 5.0) * 4.5, 3.6, color)
		draw_circle(tip, 3.2, Color("e8a33c") if fixed else Color("8d8058"))
	# 表彰台。優勝するたびに1段ずつ積み上がる
	var stand := 46.3 * S
	for i in village.life.wins:
		if i < Life.WINS:
			draw_rect(Rect2(stand - 50 + i * 14, FLOOR - 16 * (i + 1), 100 - i * 28, 16), [Color("e0a86a"), Color("cfd6df"), Color("f7cf6a")][i])


## 大会の会場。コロシアムの形で、観客の頭が見える
func _draw_arena() -> void:
	var left := 50.0 * S
	var wide := 11.0 * S
	for row in 3:
		var y := FLOOR - 126.0 - row * 72.0
		draw_rect(Rect2(left - 10 + row * 12, y, wide + 20 - row * 24, 72 if row else 126), Color("e8cfae").darkened(0.05 * row))
		draw_rect(Rect2(left - 18 + row * 12, y - 6, wide + 36 - row * 24, 12), Color("f6e6cc"))
		if row > 0:
			for i in 8:
				var at := Vector2(left + 34 + i * 41, y + 66)
				draw_circle(at + Vector2(0, -28), 13, Color("b88d6a"))
				draw_rect(Rect2(at.x - 13, at.y - 28, 26, 28), Color("b88d6a"))
	var middle := Vector2(55.5 * S, FLOOR)
	draw_circle(middle + Vector2(0, -74), 58, Color("c79b74"))
	draw_rect(Rect2(middle.x - 58, FLOOR - 74, 116, 74), Color("c79b74"))
	var shut := village.life.is_season_over()
	draw_circle(middle + Vector2(0, -74), 46, Color("8a6a52") if shut else Color("3c3350"))
	draw_rect(Rect2(middle.x - 46, FLOOR - 74, 92, 74), Color("8a6a52") if shut else Color("3c3350"))
	if shut: # 季節が終わると、門が閉まる
		draw_line(middle, middle + Vector2(0, -118), Color("6a4d3a"), 4.0)
	TreasureIcon.draw(self, middle + Vector2(0, -160), 40.0, Color("f7cf6a"))


func _draw_stage() -> void:
	var x := 66.0 * S
	draw_rect(Rect2(x - 100, FLOOR - 22, 200, 22), WOOD)
	draw_rect(Rect2(x - 106, FLOOR - 26, 212, 8), WOOD.lightened(0.25))
	for side: float in [-94.0, 88.0]:
		draw_rect(Rect2(x + side, FLOOR - 160, 7, 136), WOOD.darkened(0.15))
	for i in 7:
		var color := (Color("d96b5b") if i % 2 == 0 else Color("fff3d6")) if _has(&"band") else (Color("b59a94") if i % 2 == 0 else Color("d5cdbf"))
		draw_rect(Rect2(x - 105 + i * 30, FLOOR - 182, 30, 26), color)
		draw_circle(Vector2(x - 90 + i * 30, FLOOR - 156), 15, color)


func _draw_casino() -> void:
	var box := _house(73, 8, 5.2, Color("e9b7c4"), Color("a8486b"))
	draw_circle(Vector2(77 * S, FLOOR - 64), 34, Color("7a2f4c"))
	draw_rect(Rect2(77 * S - 34, FLOOR - 64, 68, 64), Color("7a2f4c"))
	for i in 4:
		var at := box.position + Vector2(38 + i * 60, 34)
		draw_rect(Rect2(at - Vector2(17, 23), Vector2(34, 46)), Color.WHITE)
		PokerScreen.draw_suit(self, i, at, 26.0)
	for x: float in [42.0, box.size.x - 42.0]:
		_window(Vector2(box.position.x + x, FLOOR - 62), true)


func _draw_hill() -> void:
	for one: Array in [[84, 15], [86, 14], [88, 13]]:
		draw_rect(Rect2(one[0] * S, one[1] * S, (Village.WIDE - one[0]) * S, FLOOR - one[1] * S + 4), Color("8f7359"))
		draw_rect(Rect2(one[0] * S, one[1] * S, (Village.WIDE - one[0]) * S, 11), GRASS)
	var top := 13.0 * S
	var box := Rect2(91 * S, top - 172, 9 * S, 172)
	draw_rect(box, Color("fdf3e0"))
	draw_colored_polygon(PackedVector2Array([box.position + Vector2(-24, 6), box.position + Vector2(70, -62), box.position + Vector2(218, -62), box.position + Vector2(312, 6)]), Color("5c8fb0"))
	draw_circle(Vector2(95.5 * S, top - 62), 26, Color("8a5a3a"))
	draw_rect(Rect2(95.5 * S - 26, top - 62, 52, 62), Color("8a5a3a"))
	for i in 6:
		_window(Vector2(box.position.x + [38, 88, 200, 250, 88, 200][i], top - (132 if i < 4 else 58)), false)


func _draw_ground() -> void:
	draw_rect(Rect2(0, FLOOR, Village.WIDE * S, 700), Color("8f7359"))
	for x in Village.WIDE:
		draw_rect(Rect2(x * S, FLOOR, S + 1, 15), Color("efd9b4") if x < 83 else GRASS)
		draw_rect(Rect2(x * S + 2, FLOOR + 15, S - 4, 8), Color("d3b78d").darkened(0.05 * (x * 7 % 3)))
	for i in 90:
		draw_circle(Vector2(fposmod(i * 283.0, Village.WIDE * S), FLOOR + 50 + fposmod(i * 97.0, 280.0)), 4.0 + i % 4 * 2.0, Color("84694f"))


# ---- 動くもの ----

func _draw_living() -> void:
	var t := _clock
	var on := _living
	var baker := _has(&"baker")
	var gardener := _has(&"gardener")
	var band := _has(&"band")
	for i in 9: # 会場の旗
		var at := Vector2((50.4 + i * 1.26) * S, FLOOR - 276)
		on.draw_line(at, at + Vector2(0, -44), WOOD, 3.0)
		var wave := sin(t * 3.0 + i) * 4.0
		Costume._poly(on, [Color("d96b5b"), Color("ffd27a"), Color("7fb069")][i % 3], [at.x, at.y - 44, at.x + 27, at.y - 34 + wave, at.x, at.y - 22])
	if baker:
		for i in 4: # 煙突の湯気
			var rise := fposmod(t * 0.35 + i * 0.25, 1.0)
			on.draw_circle(Vector2(15 * S + 163 + sin(t + i) * 7.0, FLOOR - 230 - rise * 90.0), 8.0 + rise * 14.0, Color(1, 1, 1, 0.7 * (1.0 - rise)))
		FolkArt.draw(on, Vector2(15.4 * S, FLOOR), 0.42, &"kid1", 1.0, &"glad", t)
		FolkArt.draw(on, Vector2(16.4 * S, FLOOR), 0.42, &"kid2", 1.0, &"glad", t + 1.0)
	FolkArt.draw(on, Vector2(19.3 * S, FLOOR), 0.5, &"baker", _toward(19.3), &"glad" if baker else &"worry", t)
	FolkArt.draw(on, Vector2(28.2 * S, FLOOR), 0.5, &"keeper", _toward(28.2), &"calm", t)
	if gardener:
		var x := 39.5 * S
		for i in 9: # 噴水
			var turn := (i - 4) / 4.0
			var line := PackedVector2Array()
			for j in 11:
				var far := j / 10.0
				line.append(Vector2(x + turn * 76.0 * far, FLOOR - 104 - 128.0 * far * (1.0 - far) - 24.0 * (1.0 - far) + 78.0 * far * far))
			on.draw_polyline(line, Color(0.62, 0.87, 1.0, 0.75 + 0.2 * sin(t * 6.0 + i)), 4.0)
		on.draw_rect(Rect2(x - 90, FLOOR - 25, 180, 9), Color("9fdcf5"))
	FolkArt.draw(on, Vector2(37.0 * S, FLOOR), 0.5, &"gardener", _toward(37.0), &"glad" if gardener else &"worry", t)
	for i in 3:
		var at := Vector2((64.4 + i * 1.6) * S, FLOOR - 24)
		FolkArt.draw(on, at, 0.5, [&"kid3", &"band", &"kid2"][i], 1.0, &"glad" if band else &"worry", t + i * 0.7)
		if band:
			var rise := fposmod(t * 0.5 + i * 0.33, 1.0)
			_note(on, at + Vector2(14 + sin(t * 2.0 + i) * 8.0, -50 - rise * 70.0), Color(0.36, 0.3, 0.5, 1.0 - rise))
	if &"giving" in village.life.open_endings(): # 広場の、お祭りの飾り
		for i in 12:
			var at := Vector2((34.6 + i * 0.9) * S, FLOOR - 190 + absf(5.5 - i) * -5.0 + sin(t * 2.0 + i) * 3.0)
			Costume._oval(on, [Color("ff9a6a"), Color("ffd27a"), Color("f29ab0")][i % 3], at, Vector2(10, 13))
		FolkArt.draw(on, Vector2(41.8 * S, FLOOR), 0.5, &"band", -1.0, &"glad", t)
		FolkArt.draw(on, Vector2(42.8 * S, FLOOR), 0.5, &"baker", -1.0, &"glad", t + 0.5)
	if &"growth" in village.life.open_endings():
		for i in 8:
			var fall := fposmod(t * 0.3 + i * 0.125, 1.0)
			on.draw_rect(Rect2(46.3 * S - 50 + i * 14, FLOOR - 170 + fall * 120, 6, 8), [Color("ff9a6a"), Color("ffd27a"), Color("8ecae6")][i % 3])
	FolkArt.draw(on, Vector2(75.3 * S, FLOOR), 0.5, &"dealer", _toward(75.3), &"glad" if village.life.debt == 0 else &"calm", t)
	FolkArt.draw(on, Vector2(92.6 * S, 13 * S), 0.5, &"agent", _toward(92.6), &"calm", t)


## 主人公のいる方を向く
func _toward(x: float) -> float:
	return 1.0 if village.me.x >= x else -1.0


static func _note(on: CanvasItem, at: Vector2, color: Color) -> void:
	on.draw_circle(at, 5.0, color)
	on.draw_line(at + Vector2(4, 0), at + Vector2(4, -17), color, 2.5)
	on.draw_line(at + Vector2(4, -17), at + Vector2(12, -13), color, 3.0)
