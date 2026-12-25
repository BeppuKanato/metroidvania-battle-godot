class_name Player
extends Node2D
## 操作する人。動きは Mover に任せ、ここでは技（大槌・鎖・ステップ）と見た目を扱う。
## main.gd が毎コマ tick() を呼ぶ。1コマは1/60秒。

signal hammer_hit(area: Rect2)  ## 大槌が当たる範囲（マス）
signal did(what: StringName)    ## 音や煙を出すための合図: jump, land, dash, hook, swing

const HAMMER_WAIT := 96
const HOOK_WAIT := 60
const DASH_WAIT := 54

const HAMMER_HIT_AT := 26  ## 振りかぶりの長さ
const HAMMER_END := 44
const HOOK_THROW := 7      ## 鎖が先へ届くまで
const DASH_LENGTH := 13

const CLOTH := Color("f4f1e4")
const SCARF := Color("e8573a")

var mover: Mover
var face := 1
var act := &""             ## 出している技。空なら何もしていない
var act_time := 0
var wait := { hammer = 0, hook = 0, dash = 0 }

var _hook_end := Vector2.ZERO
var _hook_caught := false
var _squash := 0.0         ## 着地で潰れ、跳ぶと伸びる見た目
var _run := 0.0
var _scarf: PackedVector2Array
var _idle := Mover.Keys.new()


func setup(maze: Maze, at: Vector2) -> void:
	mover = Mover.new(maze, at)
	_scarf.resize(7)
	_scarf.fill(at * Maze.PIXELS)
	position = at * Maze.PIXELS
	reset_physics_interpolation()


func tick(keys: Mover.Keys, want: StringName) -> void:
	for name: String in wait:
		wait[name] = maxi(0, wait[name] - 1)
	if want and act == &"" and wait[want] == 0:
		_begin(want, keys)
	if keys.dir != 0 and act == &"":
		face = keys.dir

	var was_ground := mover.on_ground
	var was_fall := mover.vel.y
	match act:
		&"hammer": _hammer(keys)
		&"hook": _hook(keys)
		&"dash": _dash()
		_: mover.step(keys)
	if mover.on_ground and not was_ground and was_fall > 6.0:
		_squash = -0.3
		did.emit(&"land")
	elif keys.pressed and mover.vel.y < -15.0 and not mover.crawling:
		_squash = 0.25
		did.emit(&"jump")
	_look(keys)


func _begin(what: StringName, keys: Mover.Keys) -> void:
	act = what
	act_time = 0
	match what:
		&"hammer":
			wait.hammer = HAMMER_WAIT
			did.emit(&"swing")
		&"dash":
			wait.dash = DASH_WAIT
			did.emit(&"dash")
		&"hook":
			_aim_hook(keys)
			wait.hook = HOOK_WAIT if _hook_caught else 20
			did.emit(&"hook")


func _hammer(keys: Mover.Keys) -> void:
	act_time += 1
	if act_time == HAMMER_HIT_AT:
		var left := mover.pos.x - 0.6 if face > 0 else mover.pos.x - 3.3
		hammer_hit.emit(Rect2(left, mover.pos.y - 1.8, 3.9, 2.5))
	mover.step(_idle if mover.on_ground else keys)
	if act_time > HAMMER_END:
		act = &""


func _dash() -> void:
	act_time += 1
	mover.slide(face * 0.62)
	mover.vel = Vector2(face * Mover.RUN, 0)
	if act_time > DASH_LENGTH:
		act = &""


## 真上、または横を押していれば斜め上へ、鎖が掛かる所を探す
func _aim_hook(keys: Mover.Keys) -> void:
	var toward := Vector2(face * 0.7, -0.7) if keys.dir != 0 else Vector2.UP
	_hook_end = mover.pos
	_hook_caught = false
	for i in 64:
		var next := _hook_end + toward * 0.25
		var x := floori(next.x)
		var y := floori(next.y)
		if mover.maze.is_solid(x, y) or mover.maze.tile(x, y) == Maze.Tile.PLANK:
			_hook_caught = i > 5
			return
		_hook_end = next


func _hook(keys: Mover.Keys) -> void:
	act_time += 1
	if act_time <= HOOK_THROW:
		return
	if not _hook_caught:
		act = &""
		mover.step(keys)
		return
	var to := _hook_end - mover.pos
	if to.length() < 0.7 or act_time > 45:
		_leave_hook(keys, -17.0) # 着いたら少し跳ね上がる。足場なら下から抜けて乗れる
		return
	var move := to.normalized() * minf(0.62, to.length())
	var top := floori(mover.pos.y + move.y - 0.45)
	var blocked := absf(to.x) > 0.1 and not mover.slide(move.x)
	for side: float in [-0.3, 0.3]:
		blocked = blocked or mover.maze.is_solid(floori(mover.pos.x + side), top)
	if blocked:
		_leave_hook(keys, -8.0)
		return
	mover.pos.y += move.y
	mover.on_ground = false


func _leave_hook(keys: Mover.Keys, rise: float) -> void:
	act = &""
	mover.vel = Vector2(keys.dir * Mover.RUN, rise)
	mover.jumped_twice = false


# ---- 見た目 ----

func _look(keys: Mover.Keys) -> void:
	position = mover.pos * Maze.PIXELS
	_squash = lerpf(_squash, 0.0, 0.18)
	_run = _run + 0.32 if keys.dir != 0 and mover.on_ground and act == &"" else 0.0
	# 首巻き。首の後ろから、前の点を追いかける
	_scarf[0] = position + Vector2(-face * 3, -7)
	for i in range(1, _scarf.size()):
		var rest := _scarf[i] + Vector2(-face * 0.6, 0.5 + sin(Engine.get_physics_frames() * 0.13 + i) * 0.5)
		_scarf[i] = _scarf[i - 1] + (rest - _scarf[i - 1]).limit_length(6.0)
	queue_redraw()


func _draw() -> void:
	if mover == null:
		return
	if act == &"hook":
		var reach := minf(1.0, act_time / float(HOOK_THROW))
		var tip := (_hook_end - mover.pos) * Maze.PIXELS * reach
		draw_dashed_line(Vector2.ZERO, tip, Color("d9c27a"), 3.0, 6.0)
		draw_circle(tip, 4.0, Color("ffe9a8"))
	var tail := PackedVector2Array()
	for p in _scarf:
		tail.append(p - position)
	draw_polyline(tail, SCARF, 5.0)

	var size := Vector2(1.0 - _squash * 0.6, 1.0 + _squash)
	var tilt := clampf(mover.vel.x * 0.012, -0.12, 0.12)
	if act == &"dash":
		size = Vector2(1.5, 0.65)
	elif mover.crawling:
		size = Vector2(0.95, 0.75)
	draw_set_transform(Vector2(0, 14.0 * (1.0 - size.y)), tilt, size)
	var step := sin(_run) * 5.0
	for foot: float in [step, -step]:
		draw_line(Vector2(foot * 0.4, 6), Vector2(foot, 14), Color("6d5a4b"), 4.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-5, -7), Vector2(5, -7), Vector2(9, 9), Vector2(-9, 9)]), CLOTH)
	draw_circle(Vector2(0, -10), 7.5, CLOTH)
	for eye: float in [1.0, 5.0]:
		draw_line(Vector2(face * eye, -12), Vector2(face * eye, -8.5), Color("20282b"), 2.0)
	draw_line(Vector2(-5, -4), Vector2(5, -4), SCARF, 4.0)
	draw_set_transform(Vector2.ZERO)
	if act == &"hammer":
		_draw_hammer()


func _draw_hammer() -> void:
	var angle := -2.3 # 振りかぶった角度。0が正面、マイナスが上と後ろ
	if act_time > HAMMER_HIT_AT - 5:
		angle = lerpf(-2.3, 0.35, minf(1.0, (act_time - HAMMER_HIT_AT + 5) / 5.0))
	else:
		angle = lerpf(-0.6, -2.3, ease(act_time / float(HAMMER_HIT_AT - 5), 0.4))
	var along := Vector2(cos(angle) * face, sin(angle))
	var across := along.orthogonal()
	var head := along * 62.0
	draw_line(Vector2.ZERO, head, Color("7b5a37"), 5.0)
	draw_colored_polygon(PackedVector2Array([
		head - along * 11 - across * 18, head + along * 11 - across * 18,
		head + along * 11 + across * 18, head - along * 11 + across * 18]), Color("9aa6ab"))
	if act_time >= HAMMER_HIT_AT - 5 and act_time < HAMMER_HIT_AT + 5: # 振り抜いた跡
		var from := -2.3
		var arc := PackedVector2Array()
		for i in 13:
			var a := lerpf(from, angle, i / 12.0)
			arc.append(Vector2(cos(a) * face, sin(a)) * 66.0)
		draw_polyline(arc, Color(1.3, 1.25, 1.1, 0.55), 12.0)
