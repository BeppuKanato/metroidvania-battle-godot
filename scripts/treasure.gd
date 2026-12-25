class_name Treasure
extends Node2D
## 宝箱。触れると開く。

var room: int
var secret: bool
var coins: int
var found := false   ## 部屋に入って見つけた
var taken := false
var at: Vector2      ## 位置（マス）

var _light: PointLight2D
var _lid := 0.0      ## ふたの開き具合（0〜1）


func setup(data: Dictionary) -> void:
	room = data.room
	secret = data.secret
	coins = 60 if secret else 30
	at = Vector2(data.cell) + Vector2(0.5, 1.0)
	position = at * Maze.PIXELS
	visible = false
	_light = Lights.make(Color("9fd0ff") if secret else Color("ffd27a"), 11.0, 0.0)
	_light.position = Vector2(0, -20)
	add_child(_light)


## 見つけた。光がふくらむ
func shine(seconds: float) -> void:
	found = true
	visible = true
	create_tween().tween_property(_light, "energy", 1.5, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func take() -> void:
	taken = true
	var tween := create_tween()
	tween.tween_method(func(v: float) -> void: _lid = v; queue_redraw(), 0.0, 1.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_light, "energy", 3.0, 0.12)
	tween.tween_property(_light, "energy", 0.8, 0.9)


func _draw() -> void:
	draw_rect(Rect2(-20, -20, 40, 20), Color("8a5a2b"))
	for x: float in [-20.0, -2.0, 16.0]:
		draw_rect(Rect2(x, -20, 4, 20), Color("d9a441"))
	if _lid > 0.0:
		draw_rect(Rect2(-17, -24, 34, 5), Color(2.2, 1.8, 0.9))
	draw_set_transform(Vector2(-20, -20), -1.7 * _lid)
	draw_rect(Rect2(0, -12, 40, 12), Color("b87b3c"))
	draw_rect(Rect2(0, -12, 40, 3), Color("d9a441"))
	draw_rect(Rect2(17, -5, 6, 8), Color(1.5, 1.2, 0.5))
	draw_set_transform(Vector2.ZERO)
