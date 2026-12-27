class_name TreasureIcon
extends RefCounted
## 宝（金の杯）の絵。床の宝、頭の上の数、画面の上の残り、地図で使い回す。

const GOLD := Color("ffd84a")


static func draw(on: CanvasItem, at: Vector2, size: float, color := GOLD, outline := false) -> void:
	var s := size / 2.0
	var cup := PackedVector2Array()
	for p: Vector2 in [Vector2(-0.62, -0.85), Vector2(0.62, -0.85), Vector2(0.52, -0.2), Vector2(0.16, 0.18), Vector2(0.13, 0.52), Vector2(0.48, 0.72), Vector2(0.48, 0.92), Vector2(-0.48, 0.92), Vector2(-0.48, 0.72), Vector2(-0.13, 0.52), Vector2(-0.16, 0.18), Vector2(-0.52, -0.2)]:
		cup.append(at + p * s)
	var thick := maxf(1.2, size * 0.07)
	for side: float in [-1.0, 1.0]: # 取っ手
		on.draw_arc(at + Vector2(side * 0.6, -0.42) * s, s * 0.3, -PI / 2.0, PI / 2.0 if side > 0 else -PI * 1.5, 10, color, thick)
	if outline:
		cup.append(cup[0])
		on.draw_polyline(cup, color, thick)
		return
	on.draw_colored_polygon(cup, color)
	on.draw_line(at + Vector2(-0.34, -0.66) * s, at + Vector2(-0.28, -0.22) * s, Color(1, 1, 1, 0.65 * color.a), thick)
