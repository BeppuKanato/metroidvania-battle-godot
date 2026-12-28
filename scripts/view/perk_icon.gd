class_name PerkIcon
extends RefCounted
## パッシブ15種と、スペシャル4つの絵。


static func draw(on: CanvasItem, perk: StringName, at: Vector2, size: float, fade := 1.0) -> void:
	var s := size / 2.0
	var base: Color = Perks.TABLE[perk].color
	var color := Color(base.lightened(0.15), fade)
	var thick := maxf(1.5, size * 0.1)
	var line := func(a: Vector2, b: Vector2, w := 1.0) -> void: on.draw_line(at + a * s, at + b * s, color, thick * w)
	match perk:
		&"chase": # 狙いをつけた的
			on.draw_arc(at, s * 0.55, 0, TAU, 20, color, thick)
			on.draw_circle(at, s * 0.2, color)
			for i in 4:
				var way := Vector2.from_angle(TAU * i / 4.0)
				line.call(way * 0.55, way * 0.98, 1.2)
		&"drive": # 前へ進む時計
			on.draw_arc(at, s * 0.8, -PI * 0.4, PI * 1.35, 20, color, thick)
			_tri(on, at + Vector2(0.28, -0.78) * s, s * 0.34, 0.2, color)
			line.call(Vector2(0, -0.4), Vector2.ZERO)
			line.call(Vector2.ZERO, Vector2(0.35, 0.1))
		&"steady": # 戻ってくる矢印
			on.draw_arc(at, s * 0.65, PI * 0.1, PI * 1.6, 18, color, thick * 1.3)
			_tri(on, at + Vector2(0.2, -0.66) * s, s * 0.4, 0.0, color)
		&"gust":
			for i in 3:
				on.draw_arc(at + Vector2(-0.75 + i * 0.42, 0) * s, s * (0.4 + i * 0.2), -0.9, 0.9, 10, color, thick)
		&"greed":
			TreasureIcon.draw(on, at + Vector2(-0.2, 0.1) * s, size * 0.8, color)
			line.call(Vector2(0.65, 0.3), Vector2(0.65, -0.7))
			_tri(on, at + Vector2(0.65, -0.72) * s, s * 0.32, -PI / 2.0, color)
		&"echo": # 広がる重さ
			on.draw_circle(at + Vector2(0, 0.1) * s, s * 0.3, color)
			for r: float in [0.55, 0.85]:
				on.draw_arc(at + Vector2(0, 0.1) * s, s * r, 0.25, PI - 0.25, 14, color, thick)
			line.call(Vector2(0, -0.9), Vector2(0, -0.3), 1.6)
		&"ember": SkillIcon.draw(on, &"fire", at, size, color)
		&"spark":
			for i in 8:
				var way := Vector2.from_angle(TAU * i / 8.0)
				line.call(way * 0.3, way * (0.95 if i % 2 == 0 else 0.6))
		&"dodge":
			_body(on, at + Vector2(0.35, 0) * s, s * 0.8, color)
			_body(on, at + Vector2(-0.35, 0) * s, s * 0.8, Color(color, 0.4 * fade))
		&"riposte":
			line.call(Vector2(-0.8, -0.3), Vector2(0.3, -0.3))
			_tri(on, at + Vector2(-0.75, -0.3) * s, s * 0.35, PI, color)
			line.call(Vector2(-0.3, 0.4), Vector2(0.6, 0.4), 1.8)
			_tri(on, at + Vector2(0.7, 0.4) * s, s * 0.45, 0.0, color)
		&"sneak": # 半月と刃
			on.draw_arc(at + Vector2(-0.1, 0) * s, s * 0.75, PI * 0.35, PI * 1.65, 18, color, thick * 1.6)
			line.call(Vector2(-0.1, 0.1), Vector2(0.8, -0.1), 1.6)
		&"tail": SkillIcon.draw(on, &"wind", at, size, color)
		&"ward":
			SkillIcon.draw(on, &"shield", at, size * 0.75, color)
			on.draw_arc(at, s * 0.95, 0, TAU, 20, Color(color, 0.6 * fade), thick * 0.7)
		&"finish": # どくろ
			on.draw_circle(at + Vector2(0, -0.15) * s, s * 0.65, color)
			on.draw_rect(Rect2(at + Vector2(-0.35, 0.3) * s, Vector2(0.7, 0.5) * s), color)
			for x: float in [-0.27, 0.27]:
				on.draw_circle(at + Vector2(x, -0.15) * s, s * 0.17, Color(0.05, 0.07, 0.1, fade))
		&"keeper":
			SkillIcon.draw(on, &"shield", at, size, Color(color, 0.45 * fade))
			TreasureIcon.draw(on, at, size * 0.6, Color(TreasureIcon.GOLD, fade))


## 引き直しの、回る矢印
static func draw_reroll(on: CanvasItem, at: Vector2, size: float, color: Color) -> void:
	var s := size / 2.0
	for turn: float in [0.0, PI]:
		on.draw_arc(at, s * 0.7, turn + 0.3, turn + PI - 0.3, 12, color, maxf(1.5, size * 0.1))
		_tri(on, at + Vector2.from_angle(turn + PI - 0.25) * s * 0.7, s * 0.36, turn + PI * 1.5 - 0.2, color)


static func draw_special(on: CanvasItem, look: int, at: Vector2, size: float, color: Color) -> void:
	var s := size / 2.0
	match look:
		0: # 尾を引く流星
			for i in 3:
				var side := Vector2(0.3, 0.3) * (i - 1)
				on.draw_line(at + (Vector2(-0.85, 0.85) + side) * s, at + (Vector2(0.2, -0.2) + side * 0.6) * s, Color(color, color.a * 0.6), size * 0.08)
			on.draw_circle(at + Vector2(0.4, -0.4) * s, s * 0.42, color)
		1:
			for one: Array in [[Vector2(0, -0.35), 0.6], [Vector2(-0.6, 0.45), 0.4], [Vector2(0.55, 0.55), 0.45]]:
				_star(on, at + one[0] * s, s * one[1], color)
		2: # 大きな体
			_body(on, at, s * 1.25, color)
			for side: float in [-1.0, 1.0]:
				on.draw_arc(at + Vector2(side * 0.5, 0.6) * s, s * 0.45, -PI * 0.5 - side * 0.1, 0.0 if side > 0 else -PI, 8, Color(color, color.a * 0.7), size * 0.08)
		3: # 消えた月
			on.draw_circle(at, s * 0.85, color)
			on.draw_circle(at + Vector2(0.32, -0.18) * s, s * 0.72, Color(0.05, 0.04, 0.09, color.a))


static func _tri(on: CanvasItem, tip: Vector2, size: float, angle: float, color: Color) -> void:
	var way := Vector2.from_angle(angle)
	on.draw_colored_polygon(PackedVector2Array([tip + way * size, tip - way * size * 0.4 + way.orthogonal() * size * 0.8, tip - way * size * 0.4 - way.orthogonal() * size * 0.8]), color)


static func _body(on: CanvasItem, at: Vector2, s: float, color: Color) -> void:
	on.draw_circle(at + Vector2(0, -0.45) * s, s * 0.3, color)
	on.draw_colored_polygon(PackedVector2Array([at + Vector2(-0.18, -0.2) * s, at + Vector2(0.18, -0.2) * s, at + Vector2(0.42, 0.75) * s, at + Vector2(-0.42, 0.75) * s]), color)


static func _star(on: CanvasItem, at: Vector2, s: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 8:
		points.append(at + Vector2.from_angle(-PI / 2.0 + TAU * i / 8.0) * s * (1.0 if i % 2 == 0 else 0.32))
	on.draw_colored_polygon(points, color)
