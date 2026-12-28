class_name Blackout
extends Control
## ネロが明かりを消している間の暗闇。自分のまわりだけが見える。消した本人には、薄い影だけ。

const REACH := 150.0  ## 見える広さ（画面の点）

var game: Match

var _dark := 0.0
var _color := Color("050308")
var _hole: GradientTexture2D


func _ready() -> void:
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color.WHITE)
	fade.add_point(0.45, Color(1, 1, 1, 0.12))
	_hole = GradientTexture2D.new()
	_hole.gradient = fade
	_hole.fill = GradientTexture2D.FILL_RADIAL
	_hole.fill_from = Vector2(0.5, 0.5)
	_hole.fill_to = Vector2(1.0, 0.5)
	_hole.width = 256
	_hole.height = 256


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var hunt := game as Hunt
	if hunt == null:
		return
	var who := hunt.darkened_by()
	var goal := 0.0 if who == null else 0.35 if who == hunt.me else 0.97
	_dark = lerpf(_dark, goal, 0.12)
	if _dark < 0.01:
		return
	var at := get_viewport().get_canvas_transform() * (hunt.me.pos * Maze.PIXELS)
	var hole := Rect2(at - Vector2.ONE * REACH, Vector2.ONE * REACH * 2.0)
	var color := Color(_color, _dark)
	draw_texture_rect(_hole, hole, false, color)
	# 穴のまわりを、4枚の板で埋める
	draw_rect(Rect2(-10, -10, size.x + 20, hole.position.y + 10), color)
	draw_rect(Rect2(-10, hole.end.y, size.x + 20, size.y - hole.end.y + 10), color)
	draw_rect(Rect2(-10, hole.position.y, hole.position.x + 10, hole.size.y), color)
	draw_rect(Rect2(hole.end.x, hole.position.y, size.x - hole.end.x + 10, hole.size.y), color)
