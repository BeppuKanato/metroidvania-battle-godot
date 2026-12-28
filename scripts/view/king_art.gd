class_name KingArt
extends RefCounted
## 骸骨の王様の絵。足元の真ん中を (0, 0) として描く。高さは約130。
## bare: 脱がせた数。1=マント、2=冠、3=鎧、4=片腕、5=頭

const BONE := Costume.BONE
const SHADE := Color("c9bfa6")


static func draw(on: CanvasItem, at: Vector2, size: float, bare: int, mood: StringName, time: float) -> void:
	var hop := absf(sin(time * 9.0)) * 5.0 if mood == &"laugh" else sin(time * 2.0) * 0.8
	var shiver := sin(time * 55.0) * 1.2 if mood == &"shock" else 0.0
	on.draw_set_transform(at + Vector2(shiver, -hop) * size, 0.0, Vector2.ONE * size)
	if bare < 1:
		var out := sin(time * 1.7) * 3.0
		_poly(on, Costume.WINE, [-18, -90, 18, -90, 38 + out, -3, 0, 2, -38 + out, -3])
		_poly(on, Color("f4f1e4"), [38 + out, -3, 0, 2, -38 + out, -3, -37 + out, -10, 0, -5, 37 + out, -10])
	# 足
	for side: float in [-1.0, 1.0]:
		Costume._bone(on, Vector2(side * 7, -36), Vector2(side * 9, -5), 4.0)
		Costume._oval(on, BONE, Vector2(side * 12, -2.5), Vector2(8, 3.5))
	# 背骨とあばら
	on.draw_line(Vector2(0, -50), Vector2(0, -92), SHADE, 5.0)
	for i in 4:
		var wide := 16.0 - absf(i - 1.0) * 2.5
		var y := -84.0 + i * 8.5
		on.draw_polyline(PackedVector2Array([Vector2(-wide, y + 3), Vector2(-wide * 0.6, y - 1), Vector2(0, y), Vector2(wide * 0.6, y - 1), Vector2(wide, y + 3)]), BONE, 3.6)
	# 水玉のパンツ
	_poly(on, Color("f4f1e4"), [-15, -52, 15, -52, 17, -32, 3, -32, 0, -40, -3, -32, -17, -32])
	for dot: Vector2 in [Vector2(-9, -46), Vector2(1, -47), Vector2(10, -45), Vector2(-11, -37), Vector2(11, -37)]:
		on.draw_circle(dot, 2.2, Costume.RED)
	if bare < 3:
		_poly(on, Costume.STEEL, [-20, -92, 20, -92, 17, -52, -17, -52])
		_poly(on, Costume.STEEL.darkened(0.25), [-18, -56, 18, -56, 22, -36, -22, -36])
		_poly(on, Costume.STEEL.lightened(0.25), [-3, -91, 3, -91, 2, -57, -2, -57])
		for side: float in [-1.0, 1.0]:
			on.draw_circle(Vector2(side * 21, -88), 8.0, Costume.STEEL.lightened(0.12))
	# 腕
	for side: float in [-1.0, 1.0]:
		if side < 0.0 and bare >= 4:
			continue
		var hand := Vector2(side * 27, -52)
		var elbow := Vector2(side * 33, -72)
		if mood == &"shock":
			hand = Vector2(side * 24, -112)
			elbow = Vector2(side * 36, -92)
		elif mood == &"roll" and side > 0.0:
			hand = Vector2(30 + sin(time * 26.0) * 6.0, -78 + cos(time * 26.0) * 5.0)
			elbow = Vector2(37, -66)
		elif mood == &"laugh":
			hand = Vector2(side * 12, -66)
		Costume._bone(on, Vector2(side * 19, -88), elbow, 3.4)
		Costume._bone(on, elbow, hand, 3.2)
		on.draw_circle(hand, 5.0, BONE)
	# 頭。脱がせると、足元に転がってもしゃべる
	var head := Vector2(0, -112) if bare < 5 else Vector2(46, -18)
	if bare >= 5:
		on.draw_circle(Vector2(0, -95), 4.0, SHADE)
	var jaw := 3.0
	match mood:
		&"laugh": jaw = 3.0 + absf(sin(time * 9.0)) * 8.0
		&"shock": jaw = 12.0
	_poly(on, SHADE, [head.x - 11, head.y + 10, head.x + 11, head.y + 10, head.x + 9, head.y + 18 + jaw, head.x - 9, head.y + 18 + jaw])
	on.draw_circle(head, 20.0, BONE)
	_poly(on, BONE, [head.x - 12, head.y + 8, head.x + 12, head.y + 8, head.x + 10, head.y + 20, head.x - 10, head.y + 20])
	for x: float in [-6.0, -2.0, 2.0, 6.0]:
		on.draw_line(head + Vector2(x, 14), head + Vector2(x, 20), Color("a99f88"), 1.4)
	for side: float in [-1.0, 1.0]:
		var eye := head + Vector2(side * 8, -1)
		Costume._oval(on, Costume.DARK, eye, Vector2(5.5, 7.0 if mood != &"laugh" else 3.0))
		on.draw_circle(eye, 2.4 if mood == &"shock" else 1.8, Color("ffcf6a"))
	_poly(on, Costume.DARK, [head.x, head.y + 6, head.x + 2.5, head.y + 11, head.x - 2.5, head.y + 11])
	if bare < 2:
		_poly(on, Costume.GOLD, [head.x - 15, head.y - 13, head.x - 19, head.y - 33, head.x - 8, head.y - 23, head.x, head.y - 37, head.x + 8, head.y - 23, head.x + 19, head.y - 33, head.x + 15, head.y - 13])
		on.draw_circle(head + Vector2(0, -20), 3.0, Costume.RED)
	if mood == &"shock":
		for side: float in [-1.0, 1.0]:
			on.draw_line(head + Vector2(side * 24, -14), head + Vector2(side * 31, -20), Color("9fd8ff"), 2.4)
	on.draw_set_transform(Vector2.ZERO)


## サイコロ。turn は転がっている間の傾き
static func die(on: CanvasItem, at: Vector2, size: float, face: int, turn := 0.0, color := Color("f4f1e4")) -> void:
	on.draw_set_transform(at, turn, Vector2.ONE * size / 40.0)
	on.draw_rect(Rect2(-20, -20, 40, 40), color)
	on.draw_rect(Rect2(-20, 14, 40, 6), color.darkened(0.18))
	var far := 10.0
	var spots: Array[Vector2] = []
	if face % 2 == 1:
		spots.append(Vector2.ZERO)
	if face >= 2:
		spots.append_array([Vector2(-far, -far), Vector2(far, far)])
	if face >= 4:
		spots.append_array([Vector2(far, -far), Vector2(-far, far)])
	if face == 6:
		spots.append_array([Vector2(-far, 0), Vector2(far, 0)])
	for spot in spots:
		on.draw_circle(spot, 6.5 if face == 1 else 4.0, Costume.RED if face == 1 else Costume.DARK)
	on.draw_set_transform(Vector2.ZERO)


static func _poly(on: CanvasItem, color: Color, xy: Array) -> void:
	Costume._poly(on, color, xy)
