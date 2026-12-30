class_name FollowCamera
extends Camera2D
## 人を追うカメラ。演出のときだけ見せたいものへ寄り、乱闘の間は広間の全体を映す。

@export var usual_zoom := 1.25
@export var look_ahead := 110.0  ## 向いている側を、少し広く映す
@export var hall_zoom := 0.84
@export var bar_space := 130.0  ## 画面の下の技の枠に、床が隠れないように空ける高さ
@export_range(0.0, 1.5, 0.05) var impact_shake_scale := 0.85

var _at := Vector2.ZERO
var _ahead := 0.0
var _focus := Vector2.ZERO
var _pull := 0.0
var _tween: Tween
var _fixed := false
var _shake_clock := 0.0


## 迷宮の中で人を追い始める
func follow(at: Vector2, maze: Maze) -> void:
	_stop_focus()
	_fixed = false
	_at = at
	position = at
	zoom = Vector2.ONE * usual_zoom
	limit_left = 0
	limit_top = 0
	limit_right = int(maze.width * Maze.PIXELS)
	limit_bottom = int(maze.height * Maze.PIXELS + bar_space / usual_zoom)
	reset_physics_interpolation()


## 1つの部屋の全体を映す
func hold(center: Vector2) -> void:
	_stop_focus()
	_fixed = true
	_at = center
	position = center
	zoom = Vector2.ONE * hall_zoom
	limit_left = -100000
	limit_top = -100000
	limit_right = 100000
	limit_bottom = 100000
	reset_physics_interpolation()


func _stop_focus() -> void:
	if _tween:
		_tween.kill()
	_pull = 0.0


func focus(target: Vector2, pull: float, size: float, seconds: float) -> void:
	_stop_focus()
	_focus = target
	_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, "_pull", pull, 0.45)
	_tween.parallel().tween_property(self, "zoom", Vector2.ONE * usual_zoom * size, 0.6)
	_tween.tween_interval(seconds)
	_tween.tween_property(self, "_pull", 0.0, 0.7)
	_tween.parallel().tween_property(self, "zoom", Vector2.ONE * usual_zoom, 0.7)


func tick(at: Vector2, face: int, shaking: float) -> void:
	_shake_clock += Mover.STEP
	# 毎コマの乱数ジャンプではなく、短くまとまった振動にする。
	offset = Vector2(sin(_shake_clock * 73.0), cos(_shake_clock * 57.0)) * minf(shaking, 10.0) * impact_shake_scale
	if _fixed:
		return
	if at.distance_to(_at) > 1000.0: # 復活で遠くへ移った
		_at = at
		position = at
		reset_physics_interpolation()
	_ahead = lerpf(_ahead, face * look_ahead, 0.04)
	var goal := at + Vector2(_ahead, 0)
	_at.x = lerpf(_at.x, goal.x, 0.14)
	_at.y = lerpf(_at.y, goal.y, 0.12)
	position = _at.lerp(_focus, _pull)
