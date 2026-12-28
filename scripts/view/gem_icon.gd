class_name GemIcon
extends RefCounted
## 宝石（探索報酬）の絵。試合中の丸い金のコインと見間違えないよう、青緑の角ばった形にする。

const COLOR := Color("5fe0c8")


static func draw(on: CanvasItem, at: Vector2, size: float) -> void:
	var s := size / 2.0
	var p := func(x: float, y: float) -> Vector2: return at + Vector2(x, y) * s
	on.draw_colored_polygon(PackedVector2Array([p.call(-0.6, -0.75), p.call(0.6, -0.75), p.call(1.0, -0.2), p.call(0, 1.0), p.call(-1.0, -0.2)]), COLOR)
	on.draw_colored_polygon(PackedVector2Array([p.call(-1.0, -0.2), p.call(-0.4, -0.2), p.call(0, 1.0)]), COLOR.darkened(0.25))
	on.draw_colored_polygon(PackedVector2Array([p.call(0.4, -0.2), p.call(1.0, -0.2), p.call(0, 1.0)]), COLOR.darkened(0.4))
	on.draw_colored_polygon(PackedVector2Array([p.call(-0.6, -0.75), p.call(0.6, -0.75), p.call(0.4, -0.2), p.call(-0.4, -0.2)]), COLOR.lightened(0.45))
