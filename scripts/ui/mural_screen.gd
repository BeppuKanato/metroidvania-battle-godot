class_name MuralScreen
extends TownScreen
## 門の壁画。はまったかけらと、見えているお題を見る。新しくはまったかけらは、ここへ来たときに1枚ずつ入る。

const CELL := 130.0

var _art: Control
var _head: Label
var _hint: Label
var _time := 0.0
var _hidden: Array[int] = []   ## これから入るかけら
var _wait := 0.0
var _flash := {}               ## かけら → 光っている残り秒


func open_mural(profile: Locker) -> void:
	locker = profile
	_hidden = locker.fresh.duplicate()
	_wait = 0.7
	_flash.clear()
	body.custom_minimum_size.x = 700
	_build()


func can_close() -> bool:
	return _hidden.is_empty()


func _build() -> void:
	clear()
	var row := add_row()
	_art = Control.new()
	_art.custom_minimum_size = Vector2(CELL * Deeds.WIDE, CELL * Deeds.TALL)
	_art.draw.connect(_draw_art)
	row.add_child(_art)
	body.add_spacer(false).custom_minimum_size.y = 6
	_head = add_text("", 22)
	_hint = add_text("", 16, DIM)
	for label: Label in [_head, _hint]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_head.custom_minimum_size.y = 34
	_hint.custom_minimum_size.y = 24
	var open_now := Deeds.open_ones(locker.pieces)
	var first: Control = null
	for i in Deeds.TABLE.size():
		if not (i in locker.pieces or i in open_now):
			continue
		var button := Button.new()
		button.flat = true
		button.position = Vector2(i % Deeds.WIDE, i / Deeds.WIDE) * CELL
		button.size = Vector2.ONE * CELL
		button.focus_entered.connect(_tell_about.bind(i))
		button.mouse_entered.connect(button.grab_focus)
		_art.add_child(button)
		if first == null and i in open_now:
			first = button
	var out := add_button("街へ戻る", func() -> void:
		if can_close():
			close(), true)
	open(first if first else out)
	if not _hidden.is_empty():
		_head.text = "かけらが、はまる場所を見つけた"
	elif Deeds.is_complete(locker.pieces):
		_tell_story()


func _tell_about(i: int) -> void:
	if not _hidden.is_empty():
		return
	var deed: Dictionary = Deeds.TABLE[i]
	var done := i in locker.pieces
	_head.text = ("達成　" if done else "") + deed.text
	_head.add_theme_color_override("font_color", GOLD if done else Color.WHITE)
	_hint.text = "" if done else deed.hint


func _tell_story() -> void:
	_head.text = "王様は海とサイコロ勝負をして、国ごと負けた"
	_head.add_theme_color_override("font_color", GOLD)
	_hint.text = "骨になった今も、井戸の底で相手を待っている"


func _process(delta: float) -> void:
	if not visible or _art == null:
		return
	_time += delta
	for i: int in _flash.keys():
		_flash[i] -= delta
		if _flash[i] <= 0.0:
			_flash.erase(i)
	if not _hidden.is_empty():
		_wait -= delta
		if _wait <= 0.0:
			_wait = 0.9
			var i: int = _hidden.pop_front()
			_flash[i] = 0.7
			sounded.emit(&"piece")
			if _hidden.is_empty() and not Deeds.is_complete(locker.pieces):
				sounded.emit(&"deed")
			_head.text = Deeds.TABLE[i].text
			_head.add_theme_color_override("font_color", GOLD)
			if _hidden.is_empty():
				locker.fresh.clear()
				locker.save()
				if Deeds.is_complete(locker.pieces):
					_tell_story()
					sounded.emit(&"win")
	_art.queue_redraw()


func _draw_art() -> void:
	# 入る前のかけらに頼って開くお題は、入ってから見せる
	var placed: Array[int] = []
	placed.assign(locker.pieces.filter(func(i: int) -> bool: return not i in _hidden))
	MuralArt.draw(_art, Vector2.ZERO, CELL, placed, Deeds.open_ones(placed), 0.5 + 0.5 * sin(_time * 3.0))
	var font := ThemeDB.fallback_font
	for i in Deeds.open_ones(placed):
		var middle := (Vector2(i % Deeds.WIDE, i / Deeds.WIDE) + Vector2(0.5, 0.5)) * CELL
		_art.draw_string(font, middle + Vector2(-CELL / 2.0, 18), "？", HORIZONTAL_ALIGNMENT_CENTER, CELL, 48, Color(GOLD, 0.8))
	for i: int in _flash:
		_art.draw_rect(Rect2(Vector2(i % Deeds.WIDE, i / Deeds.WIDE) * CELL, Vector2.ONE * CELL), Color(1.6, 1.4, 0.9, _flash[i]))
