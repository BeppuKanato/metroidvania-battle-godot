class_name MuralArt
extends RefCounted
## 門の壁画。王国が沈んだ夜の絵。1枚の絵を描いてから、まだはまっていない所を石で隠す。
## 絵の大きさは 400 × 300（1枚100）。

const STONE := Color("4a5560")


## glow: 見えているお題のふちを光らせる強さ
static func draw(on: CanvasItem, at: Vector2, size: float, pieces: Array[int], open: Array[int], glow := 1.0) -> void:
	on.draw_set_transform(at, 0.0, Vector2.ONE * size / 100.0)
	_picture(on)
	for i in Deeds.TABLE.size():
		var corner := Vector2(i % Deeds.WIDE, i / Deeds.WIDE) * 100.0
		if i in pieces:
			on.draw_rect(Rect2(corner, Vector2(100, 100)), Color(0, 0, 0, 0.25), false, 1.5)
			continue
		on.draw_rect(Rect2(corner, Vector2(100, 100)), STONE.lightened(0.10) if i in open else STONE.darkened(0.12 + 0.05 * (i * 7 % 3)))
		on.draw_rect(Rect2(corner, Vector2(100, 100)), STONE.darkened(0.45), false, 2.5)
		var crack := PackedVector2Array([corner + Vector2(20 + i * 13 % 50, 0), corner + Vector2(38, 34 + i * 7 % 20), corner + Vector2(66, 52), corner + Vector2(58 + i * 11 % 40, 100)])
		on.draw_polyline(crack, STONE.darkened(0.4), 2.0)
		if i in open:
			on.draw_rect(Rect2(corner + Vector2(5, 5), Vector2(90, 90)), Color(Costume.GOLD, 0.35 + 0.55 * glow), false, 4.0)
	on.draw_rect(Rect2(-6, -6, 412, 312), Color("6d7884"), false, 10.0)
	on.draw_set_transform(Vector2.ZERO)


static func _picture(on: CanvasItem) -> void:
	for i in 6: # 夜空
		on.draw_rect(Rect2(0, i * 50, 400, 51), Color("16224a").lerp(Color("4b4a86"), i / 5.0))
	for star: Vector2 in [Vector2(30, 24), Vector2(72, 60), Vector2(118, 22), Vector2(160, 50), Vector2(205, 18), Vector2(20, 96), Vector2(384, 88), Vector2(262, 32)]:
		on.draw_circle(star, 2.2, Color("f7efcf"))
	on.draw_circle(Vector2(330, 52), 34, Color("f3e3a6"))
	on.draw_circle(Vector2(320, 46), 6, Color("dcc98a"))
	on.draw_circle(Vector2(342, 64), 9, Color("dcc98a"))
	# 傾いて沈む城
	var wall := Color("8d86a8")
	_poly(on, wall.darkened(0.15), [8, 300, 24, 128, 56, 132, 52, 300])
	_poly(on, Color("c4553f"), [18, 130, 46, 88, 64, 134])
	_poly(on, wall, [44, 300, 60, 168, 170, 182, 168, 300])
	_poly(on, wall.darkened(0.2), [58, 172, 172, 186, 170, 196, 56, 182])
	for window: Vector2 in [Vector2(36, 160), Vector2(74, 205), Vector2(104, 209), Vector2(134, 213)]:
		on.draw_rect(Rect2(window, Vector2(10, 16)), Color("ffd873"))
	# 海。大きな手と顔のある波が、賭けの相手
	var sea := Color("2f7f9c")
	_poly(on, sea, [400, 300, 400, 108, 372, 104, 330, 118, 300, 150, 288, 190, 262, 220, 214, 238, 214, 300])
	_poly(on, sea.lightened(0.25), [400, 108, 372, 104, 330, 118, 300, 150, 288, 190, 300, 186, 314, 156, 340, 128, 374, 116, 400, 118])
	Costume._oval(on, Color("eaf6f2"), Vector2(338, 168), Vector2(11, 14))
	Costume._oval(on, Color("eaf6f2"), Vector2(376, 164), Vector2(11, 14))
	on.draw_circle(Vector2(334, 171), 5, Costume.DARK)
	on.draw_circle(Vector2(372, 167), 5, Costume.DARK)
	on.draw_arc(Vector2(356, 192), 22, 0.15, PI - 0.15, 14, Costume.DARK, 5.0)
	# 城の上の王様（まだ骨ではない）
	_poly(on, Costume.WINE, [92, 186, 150, 190, 138, 128, 108, 126])
	_poly(on, Color("f0c9a4"), [108, 98, 140, 100, 138, 128, 110, 126])
	on.draw_circle(Vector2(124, 104), 17, Color("f0c9a4"))
	_poly(on, Costume.GOLD, [106, 96, 102, 74, 114, 84, 125, 68, 134, 85, 147, 76, 142, 97])
	for x: float in [120.0, 133.0]:
		on.draw_line(Vector2(x, 101), Vector2(x, 109), Costume.DARK, 3.5)
	_poly(on, Color("7a5a3a"), [112, 112, 140, 113, 128, 136])
	on.draw_line(Vector2(140, 140), Vector2(176, 116), Costume.WINE, 11.0)
	on.draw_circle(Vector2(178, 114), 7, Color("f0c9a4"))
	# 宙を舞う2つのサイコロ。王様は1、海は6
	for one: Array in [[Vector2(216, 96), 0.4, 1], [Vector2(262, 128), -0.5, 6]]:
		_die(on, one[0], one[1], one[2])
	# 手前の波と、沈んでいく宝
	for i in 3:
		var y := 246.0 + i * 20.0
		var wave := PackedVector2Array([Vector2(0, 300)])
		for x in range(0, 401, 20):
			wave.append(Vector2(x, y + sin(x * 0.045 + i * 1.9) * 7.0))
		wave.append(Vector2(400, 300))
		on.draw_colored_polygon(wave, sea.darkened(0.12 + i * 0.16))
	TreasureIcon.draw(on, Vector2(196, 262), 24.0)
	TreasureIcon.draw(on, Vector2(60, 270), 20.0)
	on.draw_circle(Vector2(268, 276), 7, Costume.GOLD)
	on.draw_circle(Vector2(140, 280), 6, Costume.GOLD)


static func _die(on: CanvasItem, at: Vector2, turn: float, face: int) -> void:
	var box := PackedVector2Array()
	for corner: Vector2 in [Vector2(-13, -13), Vector2(13, -13), Vector2(13, 13), Vector2(-13, 13)]:
		box.append(at + corner.rotated(turn))
	on.draw_colored_polygon(box, Color("f4f1e4"))
	if face == 1:
		on.draw_circle(at, 5.0, Costume.RED)
	else:
		for x: float in [-6.0, 6.0]:
			for y: float in [-7.0, 0.0, 7.0]:
				on.draw_circle(at + Vector2(x, y).rotated(turn), 2.3, Costume.DARK)


static func _poly(on: CanvasItem, color: Color, xy: Array) -> void:
	Costume._poly(on, color, xy)
