class_name Effects
extends Node2D
## 揺れ、破片、光、文字、音。何が起きたかは知らず、頼まれたものを出すだけ。

## 続けてコインを拾うと上がっていく音の高さ（半音の数）。曲と同じ音階
const COIN_STEPS := [0, 3, 5, 7, 10, 12, 15, 17]
const COIN_GAP := 1300  ## これより間が空くと、最初の高さに戻る（ミリ秒）
## 大きな手柄の音。鳴る間は曲を下げる（秒）
const GRAND := { &"treasure1": 1.0, &"treasure2": 1.2, &"treasure3": 1.8, &"deed": 2.6, &"win": 3.8, &"win_round": 1.8, &"boss_down": 1.8, &"special": 1.2, &"fallen": 1.2 }
const VARIED: Array[StringName] = [&"foot", &"hit", &"slash", &"sword", &"arrow", &"land", &"heavy"]  ## 毎回少し高さを変える音

var shaking := 0.0
var music: Music
var last_played := &""   ## 検査用
var _coins := 0
var _coin_time := -10000

var _players := {}


func _ready() -> void:
	for file in DirAccess.get_files_at("res://sounds"):
		if not file.ends_with(".wav.import"): # 書き出した後のゲームには .import だけが残る
			continue
		var player := AudioStreamPlayer.new()
		player.stream = load("res://sounds/" + file.trim_suffix(".import"))
		player.volume_db = -8.0
		player.max_polyphony = 4
		player.bus = &"Sound"
		add_child(player)
		_players[StringName(file.get_basename().get_basename())] = player


## loud: 0〜1。遠くの音は小さくする
func play(sound: StringName, loud := 1.0) -> void:
	if _players.has(sound) and loud > 0.02:
		var player: AudioStreamPlayer = _players[sound]
		player.volume_db = -8.0 + linear_to_db(loud)
		player.pitch_scale = _pitch(sound)
		player.play()
		last_played = sound
		if music and GRAND.has(sound) and loud > 0.5:
			music.duck(GRAND[sound])


## 曲に合わせた音は、高さを変えない。打つ音だけ、毎回少し変えて単調さをなくす
func _pitch(sound: StringName) -> float:
	if sound in VARIED:
		return randf_range(0.94, 1.06)
	if sound != &"coin":
		return 1.0
	var now := Time.get_ticks_msec()
	_coins = _coins + 1 if now - _coin_time < COIN_GAP else 0
	_coin_time = now
	return pow(2.0, COIN_STEPS[mini(_coins, COIN_STEPS.size() - 1)] / 12.0)


## 決定的な瞬間だけ、全体をゆっくりにする
func slow(seconds: float, speed := 0.3) -> void:
	Engine.time_scale = speed
	await get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = 1.0


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func shake(power: float) -> void:
	shaking = maxf(shaking, power)
	if power >= 5.0:
		Input.start_joy_vibration(0, minf(1.0, power / 20.0), minf(1.0, power / 14.0), 0.12)


func tick() -> void:
	shaking = move_toward(shaking * 0.9, 0.0, 0.1)


## その場で光って、消える
func flash(at: Vector2, color: Color, reach: float, energy: float, seconds: float) -> void:
	var light := Lights.make(color, reach, energy)
	light.position = at
	add_child(light)
	var tween := create_tween()
	tween.tween_property(light, "energy", 0.0, seconds).set_ease(Tween.EASE_IN)
	tween.tween_callback(light.queue_free)


func arc(at: Vector2, face: int, reach: float, flip: bool, color: Color) -> void:
	var f := _flourish(Flourish.Shape.ARC, at, color, reach * Maze.PIXELS, 0.14)
	f.face = face
	f.flip = flip


func ring(at: Vector2, color: Color, reach: float, seconds := 0.35) -> void:
	_flourish(Flourish.Shape.RING, at, color, reach, seconds)


func ghost(at: Vector2, color: Color) -> void:
	_flourish(Flourish.Shape.GHOST, at, color, 0.0, 0.28)


func bolt(from: Vector2, to: Vector2) -> void:
	_flourish(Flourish.Shape.BOLT, from, Color(2.4, 2.2, 1.0), 0.0, 0.32).to = to - from


func cut(from: Vector2, to: Vector2) -> void:
	_flourish(Flourish.Shape.CUT, from, Color(1.7, 1.9, 2.3), 0.0, 0.28).to = to - from


## 今のポーズそのものを短い残像にする。体への参照は残さない。
func trail(view: FighterView) -> void:
	var source := view.get_node_or_null("CharacterSprite") as AnimatedSprite2D
	if source == null:
		ghost(view.position, Color(0.6, 0.9, 1.0, 0.28))
		return
	var echo := Sprite2D.new()
	echo.texture = source.sprite_frames.get_frame_texture(source.animation, source.frame)
	echo.centered = source.centered
	echo.offset = source.offset
	echo.flip_h = source.flip_h
	echo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	echo.modulate = Color(0.8, 1.1, 1.25, 0.32)
	echo.z_as_relative = false
	echo.z_index = 0
	add_child(echo)
	echo.global_transform = source.global_transform
	var tween := create_tween()
	tween.tween_property(echo, "modulate:a", 0.0, 0.16)
	tween.tween_callback(echo.queue_free)


## 命中の瞬間だけ短く鋭い光。空振りでは呼ばない。
func impact(at: Vector2, direction: float, heavy: bool) -> void:
	var color := Color(2.0, 1.65, 0.95) if heavy else Color(1.6, 1.9, 2.0)
	var f := _flourish(Flourish.Shape.IMPACT, at, color, 27.0 if heavy else 17.0, 0.15 if heavy else 0.10)
	f.face = -1 if direction < 0 else 1
	if heavy:
		ring(at, Color(1.8, 1.5, 0.9, 0.45), 33.0, 0.18)
		flash(at, Color("ffe0a0"), 1.6, 0.6, 0.08)


func landing(at: Vector2, speed: float) -> void:
	_flourish(Flourish.Shape.LANDING, at, Color(0.85, 0.95, 0.85, 0.5), 20.0 + minf(speed, 22.0) * 0.4, 0.22)
	if speed > 12.0:
		shake(minf(2.0, (speed - 10.0) * 0.16))


func _flourish(shape: Flourish.Shape, at: Vector2, color: Color, reach: float, seconds: float) -> Flourish:
	var f := Flourish.new()
	f.shape = shape
	f.position = at
	f.color = color
	f.reach = reach
	f.length = seconds
	add_child(f)
	return f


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


## 当たった方向へ飛ぶ火花
func sparks(at: Vector2, dir: float, color: Color, amount: int) -> void:
	var p := _burst(at, amount, 0.35)
	p.direction = Vector2(dir, -0.3)
	p.spread = 40.0 if dir != 0.0 else 180.0
	p.gravity = Vector2(0, 300)
	p.initial_velocity_min = 80.0
	p.initial_velocity_max = 320.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.5
	p.color = color


## 岩の破片
func rubble(at: Vector2, color := Color("8f7a69")) -> void:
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
	p.color = color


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


## 浮き上がって消える文字
func words(at: Vector2, text: String, color: Color, size := 20) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", 8)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(300, 0)
	label.position = at - Vector2(150, 20)
	label.z_index = 5
	add_child(label)
	var tween := create_tween()
	tween.tween_property(label, "position:y", label.position.y - 40.0, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.3)
	tween.tween_callback(label.queue_free)


## 浮き上がって消える絵。picture は、描く先・位置・大きさを受け取って描く関数
func icon(at: Vector2, picture: Callable, size := 26.0) -> void:
	var node := Node2D.new()
	node.position = at
	node.z_index = 5
	node.draw.connect(func() -> void:
		node.draw_circle(Vector2.ZERO, size * 0.8, Color(0, 0, 0, 0.55))
		picture.call(node, Vector2.ZERO, size))
	add_child(node)
	var tween := create_tween()
	tween.tween_property(node, "position:y", at.y - 40.0, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "modulate:a", 0.0, 0.3)
	tween.tween_callback(node.queue_free)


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
