class_name Effects
extends Node2D
## 揺れ、一瞬の停止、破片、光、音。何が起きたかは知らず、頼まれたものを出すだけ。

const SOUNDS := [&"jump", &"land", &"swing", &"thud", &"dash", &"hook", &"break", &"found", &"secret", &"take"]

var shaking := 0.0

var _frozen := 0
var _players := {}


func _ready() -> void:
	for sound: StringName in SOUNDS:
		var player := AudioStreamPlayer.new()
		player.stream = load("res://sounds/%s.wav" % sound)
		player.volume_db = -8.0
		player.max_polyphony = 3
		add_child(player)
		_players[sound] = player


func play(sound: StringName) -> void:
	_players[sound].play()


func freeze(frames: int) -> void:
	_frozen = maxi(_frozen, frames)


func shake(power: float) -> void:
	shaking = maxf(shaking, power)
	Input.start_joy_vibration(0, minf(1.0, power / 20.0), minf(1.0, power / 14.0), 0.12)


## 毎コマ1回。止めている間は true
func tick() -> bool:
	shaking = move_toward(shaking * 0.9, 0.0, 0.1)
	if _frozen > 0:
		_frozen -= 1
		return true
	return false


## その場で光って、消える
func flash(at: Vector2, color: Color, reach: float, energy: float, seconds: float) -> void:
	var light := Lights.make(color, reach, energy)
	light.position = at
	add_child(light)
	var tween := create_tween()
	tween.tween_property(light, "energy", 0.0, seconds).set_ease(Tween.EASE_IN)
	tween.tween_callback(light.queue_free)


## 光る粉
func dust(at: Vector2, color: Color, amount: int, speed: float) -> void:
	var p := _burst(at, amount, 1.6)
	p.spread = 180.0
	p.gravity = Vector2(0, 40)
	p.initial_velocity_min = speed * 0.2
	p.initial_velocity_max = speed
	p.damping_min = speed * 0.5
	p.damping_max = speed * 0.8
	p.scale_amount_min = 1.5
	p.scale_amount_max = 4.0
	p.color = color


## 岩の破片
func rubble(at: Vector2) -> void:
	var p := _burst(at, 9, 1.0)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(14, 14)
	p.direction = Vector2.UP
	p.spread = 75.0
	p.gravity = Vector2(0, 900)
	p.initial_velocity_min = 90.0
	p.initial_velocity_max = 380.0
	p.angular_velocity_min = -300.0
	p.angular_velocity_max = 300.0
	p.scale_amount_min = 4.0
	p.scale_amount_max = 12.0
	p.color = Color("8f7a69")


## 足元の煙
func puff(at: Vector2) -> void:
	var p := _burst(at, 8, 0.4)
	p.direction = Vector2.UP
	p.spread = 85.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 20.0
	p.initial_velocity_max = 70.0
	p.scale_amount_min = 3.0
	p.scale_amount_max = 6.0
	p.color = Color(0.8, 0.85, 0.8, 0.5)


func number(at: Vector2, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 26)
	label.add_theme_color_override("font_color", Color(2.0, 1.6, 0.7))
	label.add_theme_color_override("font_outline_color", Color("20160a"))
	label.add_theme_constant_override("outline_size", 8)
	label.position = at - Vector2(24, 20)
	add_child(label)
	var tween := create_tween()
	tween.tween_property(label, "position:y", label.position.y - 46.0, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.4)
	tween.tween_callback(label.queue_free)


func _burst(at: Vector2, amount: int, seconds: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = at
	p.amount = amount
	p.lifetime = seconds
	p.one_shot = true
	p.explosiveness = 0.95
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p
