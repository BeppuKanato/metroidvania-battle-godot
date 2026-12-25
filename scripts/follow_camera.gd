class_name FollowCamera
extends Camera2D
## 人を追うカメラ。演出のときだけ、見せたいものへ寄る。

@export var usual_zoom := 1.25
@export var look_ahead := 60.0  ## 向いている側を、少し広く映す

var _at := Vector2.ZERO
var _ahead := 0.0
var _focus := Vector2.ZERO
var _pull := 0.0
var _tween: Tween


func setup(at: Vector2, bounds: Rect2) -> void:
	_at = at
	position = at
	zoom = Vector2.ONE * usual_zoom
	limit_left = int(bounds.position.x)
	limit_top = int(bounds.position.y)
	limit_right = int(bounds.end.x)
	limit_bottom = int(bounds.end.y)
	reset_physics_interpolation()


func focus(target: Vector2, pull: float, size: float, seconds: float) -> void:
	if _tween:
		_tween.kill()
	_focus = target
	_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, "_pull", pull, 0.45)
	_tween.parallel().tween_property(self, "zoom", Vector2.ONE * usual_zoom * size, 0.6)
	_tween.tween_interval(seconds)
	_tween.tween_property(self, "_pull", 0.0, 0.7)
	_tween.parallel().tween_property(self, "zoom", Vector2.ONE * usual_zoom, 0.7)


func tick(player: Player, shaking: float) -> void:
	_ahead = lerpf(_ahead, player.face * look_ahead, 0.04)
	var goal := player.position + Vector2(_ahead, -30)
	_at.x = lerpf(_at.x, goal.x, 0.14)
	_at.y = lerpf(_at.y, goal.y, 0.12)
	position = _at.lerp(_focus, _pull)
	offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shaking
