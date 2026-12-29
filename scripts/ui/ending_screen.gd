class_name EndingScreen
extends Screen
## ED。絵の下に文が1つずつ現れ、最後に、この暮らしの出来事を振り返る。
## 上下が付かないように、EDの名前・番号・集めた数は出さない。

signal finished

const AREA := Vector2(1000, 330)

var life: Life
var kind := &"calm"

var _art: Control
var _lines: Array[String] = []
var _labels: Array[Label] = []
var _time := 0.0
var _step := 0
var _next: Button


func open_ending(now: Life, what: StringName) -> void:
	life = now
	kind = what
	_lines = Ending.compose(life, kind)
	_labels.clear()
	_time = 0.0
	_step = 0
	clear()
	body.custom_minimum_size.x = AREA.x
	_art = TownScreen.picture(body, AREA, _draw_scene)
	_art.clip_contents = true
	for text in _lines:
		var label := add_text(text, 21)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.modulate.a = 0.0
		_labels.append(label)
	_next = add_button("続き", _go_on, true)
	_step = 1
	open(_next)


func _process(delta: float) -> void:
	if not visible or _art == null:
		return
	_time += delta
	_art.queue_redraw()
	for i in _labels.size():
		if is_instance_valid(_labels[i]):
			_labels[i].modulate.a = move_toward(_labels[i].modulate.a, 1.0 if i < _step else 0.0, delta * 1.8)


func _go_on() -> void:
	if _step < _lines.size():
		_step += 1
	elif _step == _lines.size():
		_step += 1
		_look_back()
	else:
		hide()
		finished.emit()


## この暮らしで何をしてきたかを、最後にだけ見せる
func _look_back() -> void:
	for child in body.get_children():
		if child != _art and child != _next:
			body.remove_child(child)
			child.queue_free()
	_labels.clear()
	var at := 1
	for text in ["こんなふうに暮らした"] + (life.memories.slice(-7) if life.memories else ["のんびりした"]):
		var label := add_text(text, 26 if at == 1 else 19, GOLD if at == 1 else Color.WHITE)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.move_child(label, at)
		at += 1
	_next.text = "おしまい"


# ---- 絵。場面は入り口で、集まる人と持ち物は暮らし方で決まる ----

func _draw_scene(on: CanvasItem) -> void:
	var ground := AREA.y - 46.0
	var sky: Array = { &"growth": ["8fc7e8", "fbe3cf"], &"giving": ["3a3f78", "e59a78"], &"wealth": ["f2b48c", "fbe8c8"], &"ruin": ["6b4a3f", "a8765a"], &"calm": ["f7c9a0", "f9e6c4"] }[kind]
	for i in 11:
		on.draw_rect(Rect2(0, i * 30, AREA.x, 31), Color(sky[0]).lerp(Color(sky[1]), i / 10.0))
	match kind:
		&"growth":
			for i in 34: # 観客
				var at := Vector2(20 + i % 17 * 60 + i / 17 * 30, 130 + i / 17 * 44 + sin(_time * 5.0 + i) * 4.0)
				on.draw_circle(at, 15, Color("d9b48f").darkened(0.05 * (i % 3)))
			on.draw_rect(Rect2(0, 200, AREA.x, 90), Color("e8cfae"))
			for i in 3:
				on.draw_rect(Rect2(500 - 90 + [0, -170, 170][i], ground - [64, 40, 24][i], 180, [64, 40, 24][i]), [Color("f7cf6a"), Color("cfd6df"), Color("e0a86a")][i])
		&"giving":
			for i in 15:
				var at := Vector2(30 + i * 68, 52 + absf(sin(i * 0.9)) * 26 + sin(_time * 2.0 + i) * 3.0)
				on.draw_line(at + Vector2(-34, -14), at + Vector2(34, -14), Color("2a2848"), 2.0)
				Costume._oval(on, [Color("ffb35c"), Color("ffe08a"), Color("ff8f7a")][i % 3], at, Vector2(15, 19))
		&"wealth":
			on.draw_circle(Vector2(790, 120), 46, Color("fff3d0"))
			on.draw_rect(Rect2(0, 60, 330, 260), Color("fdf3e0"))
			for i in 4:
				on.draw_rect(Rect2(44 + i % 2 * 140, 88 + i / 2 * 96, 76, 62), Color("9fc4dd"))
			for i in 12:
				on.draw_rect(Rect2(700 + i * 26, 250 - i * 7 % 26, 20, 40), Color("d99a7e"))
		&"ruin":
			for i in 5:
				on.draw_rect(Rect2(60 + i * 190, 60, 150, 10), Color("5a3a2e"))
				for j in 4:
					on.draw_circle(Vector2(82 + i * 190 + j * 34, 44), 16, Color("f4efe6"))
		_:
			on.draw_circle(Vector2(760, 130), 50, Color("fff0c8"))
			on.draw_rect(Rect2(150, 200, 340, 100), Color("f3e6cf"))
			on.draw_rect(Rect2(410, 100, 34, 60), Color("a86b55"))
			on.draw_colored_polygon(PackedVector2Array([Vector2(110, 208), Vector2(200, 130), Vector2(440, 130), Vector2(530, 208)]), Color("7fa8c9"))
			on.draw_rect(Rect2(210, 224, 44, 44), Color("9fc4dd"))
			on.draw_rect(Rect2(370, 222, 46, 70), Color("6b8f71"))
	on.draw_rect(Rect2(0, ground, AREA.x, 60), Color("9ccf86") if kind in [&"wealth", &"calm"] else Color("c79b74"))
	var me := { &"growth": Vector2(500, ground - 62), &"giving": Vector2(500, ground + 10), &"wealth": Vector2(500, ground + 10), &"ruin": Vector2(400, ground + 10), &"calm": Vector2(320, 134) }[kind] as Vector2
	TownScreen.draw_person(on, me, 1.5, 0, {}, _time)
	if kind == &"growth": # となりの段のライバル
		TownScreen.draw_person(on, Vector2(330, ground - 38), 1.4, 2, {}, _time)
		TownScreen.draw_person(on, Vector2(670, ground - 22), 1.4, 1, {}, _time)
		TreasureIcon.draw(on, me + Vector2(0, -132 + sin(_time * 4.0) * 5.0), 46.0)
	if kind == &"ruin": # 皿の山と泡
		for i in 7:
			Costume._oval(on, Color("f4efe6"), Vector2(520, ground - 4 - i * 9), Vector2(40, 6))
		for i in 9:
			var up := fposmod(_time * 0.3 + i * 0.11, 1.0)
			on.draw_circle(Vector2(450 + i * 14 + sin(_time * 2.0 + i) * 6.0, ground - 30 - up * 90.0), 5.0 + i % 3 * 3.0, Color(1, 1, 1, 0.65 * (1.0 - up)))
		if life.helped.is_empty():
			FolkArt.draw(on, Vector2(640, ground + 10), 1.4, &"keeper", -1.0, &"glad", _time)
	var x := 130.0
	var guests: Array[StringName] = life.helped.duplicate()
	if kind == &"giving":
		guests.append_array([&"kid1", &"kid2", &"kid3"])
		if life.hands_all >= 5:
			guests.append(&"dealer")
	for i in guests.size():
		var left := i % 2 == 0
		var place := Vector2((x + i / 2 * 100.0) if left else (AREA.x - x - i / 2 * 100.0), ground + 14)
		FolkArt.draw(on, place, 0.95 if String(guests[i]).begins_with("kid") else 1.45, guests[i], 1.0 if left else -1.0, &"glad", _time + i * 0.6)
	if life.debt > 0 and kind != &"ruin":
		FolkArt.draw(on, Vector2(610, ground + 14), 1.4, &"dealer", -1.0, &"glad", _time)
		FolkArt.purse(on, Vector2(566, ground - 26), 34.0)
	if kind in [&"growth", &"giving"]: # 紙吹雪
		for i in 40:
			var fall := fposmod(_time * 0.16 + i * 0.173, 1.0)
			on.draw_rect(Rect2(fposmod(i * 137.0 + sin(_time + i) * 14.0, AREA.x), fall * AREA.y, 8, 5), [Color("ff8f7a"), Color("ffe08a"), Color("8ecae6"), Color.WHITE][i % 4])
