class_name Flourish
extends Node2D
## 一瞬だけ出る線の絵。斬った跡、広がる輪、体の残像。

enum Shape { ARC, RING, GHOST, IMPACT, LANDING, BOLT, CUT }

var shape: Shape
var color := Color.WHITE
var reach := 40.0
var face := 1
var flip := false
var to := Vector2.ZERO  ## BOLT と CUT の終わり（始まりからの位置）
var length := 0.2  ## 出ている秒数

var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	if _time >= length:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var t := clampf(_time / length, 0.0, 1.0)
	var c := Color(color, color.a * (1.0 - t))
	match shape:
		Shape.ARC: # 三日月形
			var from := -1.5
			var to := lerpf(-0.6, 1.1, minf(1.0, t * 2.5))
			var outer := PackedVector2Array()
			var inner := PackedVector2Array()
			for i in 15:
				var part := i / 14.0
				var a := lerpf(from, to, part)
				var way := Vector2(cos(a) * face, -sin(a) if flip else sin(a))
				outer.append(way * reach)
				inner.append(way * (reach - reach * 0.28 * sin(part * PI) - 0.5))
			inner.reverse()
			draw_colored_polygon(outer + inner, c)
			var edge := PackedVector2Array()
			for i in range(5, 15):
				var a := lerpf(from, to, i / 14.0)
				edge.append(Vector2(cos(a) * face, -sin(a) if flip else sin(a)) * reach * 0.97)
			draw_polyline(edge, Color(1.8, 1.9, 1.8, c.a * 0.8), 1.8)
		Shape.RING:
			draw_arc(Vector2.ZERO, lerpf(reach * 0.2, reach, ease(t, 0.35)), 0, TAU, 40, c, lerpf(7.0, 1.0, t))
		Shape.GHOST:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.4, 0.7))
			draw_circle(Vector2(0, -2), 12.0, c)
		Shape.IMPACT:
			var radius := reach * (0.45 + 0.55 * (1.0 - pow(1.0 - t, 3.0)))
			var points := PackedVector2Array()
			for i in 12:
				points.append(Vector2.from_angle(TAU * i / 12.0) * radius * (1.0 if i % 3 == 0 else 0.18))
			draw_set_transform(Vector2.ZERO, face * -0.25, Vector2(1.25, 0.8))
			draw_colored_polygon(points, c)
			draw_circle(Vector2.ZERO, radius * 0.12, Color(2.0, 2.0, 1.9, c.a))
		Shape.BOLT: # 毎回形の変わる稲妻
			for branch in 2:
				var points := PackedVector2Array()
				var across := to.orthogonal().normalized()
				var steps := maxi(3, int(to.length() / 22.0))
				for i in steps + 1:
					var off := 0.0 if i == 0 or i == steps else randf_range(-9.0, 9.0) * (1.0 + branch)
					points.append(to * i / steps + across * off)
				draw_polyline(points, Color(c, c.a * (0.95 if branch == 0 else 0.4)), 4.0 if branch == 0 else 2.0)
		Shape.CUT: # 駆け抜けた跡。細く消える
			var across := Vector2(0, lerpf(7.0, 0.5, t))
			draw_colored_polygon(PackedVector2Array([Vector2.ZERO, to * 0.6 - across, to, to * 0.6 + across]), c)
		Shape.LANDING:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.18))
			draw_arc(Vector2.ZERO, lerpf(reach * 0.3, reach, 1.0 - pow(1.0 - t, 2.0)), PI, TAU, 24, c, lerpf(3.0, 0.5, t))
