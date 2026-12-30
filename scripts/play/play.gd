class_name Play
extends Node3D
## 遊べる街の入口。このファイルの場面（scenes/play.tscn）を開いて F6 で動く。
## 街と食堂を始めに両方作っておき、丸い幕を閉じている間に入れ替える。

var town := PlayTown.new()
var diner := PlayDiner.new()
var card := PlayCard.new()
var sound := PlaySound.new()
var now: PlayPlace
var _to: StringName = &""    ## 幕が閉じたら行く場所
var _was_hdr := false


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF # 1コマごとに自分で動かすので、補間はしない
	_was_hdr = get_viewport().use_hdr_2d
	get_viewport().use_hdr_2d = false # 動画で見せた色と同じにする
	PlayState.reset()
	add_child(sound)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(card)
	for one: PlayPlace in [diner, town]:
		one.card = card
		one.sound = sound
		one.leave.connect(func(where: StringName) -> void: _to = where)
		add_child(one)
		remove_child(one)
	_open(town)
	card.iris = 0.0


func _exit_tree() -> void:
	get_viewport().use_hdr_2d = _was_hdr
	for one: PlayPlace in [diner, town]:
		if one != now:
			one.free()


func _input(event: InputEvent) -> void:
	Buttons.notice(event)


func _open(which: PlayPlace) -> void:
	if now:
		remove_child(now)
	now = which
	add_child(now)
	now.eye().make_current()


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	card.iris = move_toward(card.iris, 0.0 if _to != &"" else 1.0, delta * 2.6)
	if _to != &"":
		card.iris_at = now.on_screen(now.me.position + Vector3(0, 0.7, 0))
		if card.iris <= 0.0:
			if _to == &"diner":
				_open(diner)
				diner.come_in()
			else:
				_open(town)
				town.stand_at(&"diner")
			_to = &""
	now.busy = _to != &"" or card.iris < 0.55
	now.tick(delta)
	if card.iris < 1.0 and _to == &"":
		card.iris_at = now.on_screen(now.me.position + Vector3(0, 0.7, 0))
	card.money_beat = maxf(0.0, card.money_beat - delta * 1.6)
	card.money = int(move_toward(card.money, PlayState.money, maxf(1.0, delta * 420.0))) if card.money != 0 else PlayState.money
	card.queue_redraw()
