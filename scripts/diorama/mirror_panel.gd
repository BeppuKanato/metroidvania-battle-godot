class_name MirrorPanel
extends Control
## 鏡の横の、選ぶ紙。全部を1枚に並べて、画面を行き来しなくていいようにする。
## マウスなら押す。キーやコントローラーなら、上下で段、左右で選ぶ。

signal changed
signal done

const PAPER := Color("fffaf0")
const INK := Color("5a4048")
const SOFT := Color("a08a80")
const EDGE := Color("d9c4a6")
const PICK := Color("e0604c")
const AT := Rect2(668, 40, 566, 640)
const ROWS := ["skin", "head", "eyes", "voice", "end"]
const VOICES := ["ころころ", "ぽこぽこ", "ふわふわ", "きりっと"]

var look := {}
var row := 0
var end := 1                 ## 最後の段で、0=おまかせ 1=決める
var _name := LineEdit.new()
var _font: Font


func _ready() -> void:
	_font = ThemeDB.fallback_font
	size = Vector2(1280, 720)
	_name.text = look.name
	_name.max_length = 8
	_name.position = AT.position + Vector2(112, 28)
	_name.size = Vector2(300, 48)
	_name.focus_mode = Control.FOCUS_CLICK
	_name.add_theme_font_size_override("font_size", 26)
	_name.add_theme_color_override("font_color", INK)
	var box := StyleBoxFlat.new()
	box.bg_color = Color("f6ead6")
	box.set_corner_radius_all(12)
	box.content_margin_left = 16
	for part: String in ["normal", "focus"]:
		_name.add_theme_stylebox_override(part, box)
	_name.text_changed.connect(func(what: String) -> void: look.name = what)
	_name.text_submitted.connect(func(_what: String) -> void: _name.release_focus())
	add_child(_name)


## 段ごとの、選ぶ所の四角
func spots(which: String) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var left := AT.position.x + 112
	match which:
		"skin":
			for i in 12:
				out.append(Rect2(left + i % 6 * 70, AT.position.y + 98 + i / 6 * 62, 54, 54))
		"head", "eyes":
			for i in 6:
				out.append(Rect2(left + i * 70 - 4, AT.position.y + (238 if which == "head" else 338), 64, 76))
		"voice":
			for i in 4:
				out.append(Rect2(left + i * 105 - 4, AT.position.y + 442, 97, 50))
		"end":
			out.append(Rect2(AT.position.x + 28, AT.position.y + 536, 150, 60))
			out.append(Rect2(AT.position.x + 194, AT.position.y + 536, 344, 60))
	return out


func pick(which: String, i: int) -> void:
	row = ROWS.find(which)
	if which == "end":
		end = i
		if i == 1:
			done.emit()
		else:
			for part: String in ["skin", "head", "eyes", "voice"]:
				look[part] = randi() % spots(part).size()
			look.name = MirrorTrial.NAMES.pick_random()
			_name.text = look.name
			changed.emit()
	elif look[which] != i:
		look[which] = i
		changed.emit()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_name.release_focus()
		for which: String in ROWS:
			var all := spots(which)
			for i in all.size():
				if all[i].has_point(event.position):
					pick(which, i)


func _unhandled_input(event: InputEvent) -> void:
	var which: String = ROWS[row]
	var side := int(event.is_action_pressed("ui_right")) - int(event.is_action_pressed("ui_left"))
	var down := int(event.is_action_pressed("ui_down")) - int(event.is_action_pressed("ui_up"))
	if which == "skin" and down != 0 and (look.skin / 6 == 0) == (down > 0):
		pick("skin", look.skin + down * 6)
	elif down != 0:
		row = clampi(row + down, 0, ROWS.size() - 1)
		queue_redraw()
	elif side != 0 and which == "end":
		end = clampi(end + side, 0, 1)
		queue_redraw()
	elif side != 0:
		pick(which, posmod(look[which] + side, spots(which).size()))
	elif event.is_action_pressed("ui_accept") and which == "end":
		pick("end", end)


func _paper(at: Rect2, fill: Color, r: float, edge := Color.TRANSPARENT, wide := 0) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(int(r))
	box.anti_aliasing_size = 0.8
	box.border_color = edge
	box.set_border_width_all(wide)
	draw_style_box(box, at)


func _word(what: String, at: Vector2, big: int, color: Color, middle := false) -> void:
	var wide := _font.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	draw_string(_font, at + Vector2(-wide / 2.0 if middle else 0.0, big * 0.36), what, HORIZONTAL_ALIGNMENT_LEFT, -1, big, color)


func _draw() -> void:
	_paper(Rect2(AT.position + Vector2(5, 8), AT.size), Color(0.35, 0.22, 0.2, 0.22), 26)
	_paper(AT, PAPER, 26, EDGE, 3)
	var x := AT.position.x + 28
	var y := AT.position.y
	for one: Array in [["名前", 52], ["体の色", 156], ["頭の形", 276], ["目", 376], ["声", 467]]:
		_word(one[0], Vector2(x, y + one[1]), 21, INK)
	var skin := Color(Doll.SKINS[look.skin])
	var all := spots("skin")
	for i in all.size():
		var mid := all[i].get_center()
		if i == look.skin:
			draw_circle(mid, 30, PICK, true, -1, true)
			draw_circle(mid, 26, PAPER, true, -1, true)
		draw_circle(mid, 22, Color(Doll.SKINS[i]).darkened(0.14), true, -1, true)
		draw_circle(mid, 20.5, Color(Doll.SKINS[i]), true, -1, true)
	for which: String in ["head", "eyes"]:
		all = spots(which)
		for i in all.size():
			var on: bool = i == look[which]
			_paper(all[i], Color("fdeee2") if on else Color("f6ead6"), 14, PICK if on else Color.TRANSPARENT, 4 if on else 0)
			var mid := all[i].get_center()
			if which == "head":
				_draw_head(mid + Vector2(0, 11), Doll.HEADS[i], skin)
			else:
				for s: float in [-1.0, 1.0]:
					_draw_eye(mid + Vector2(s * 12, 0), Doll.EYES[i], s)
	all = spots("voice")
	for i in all.size():
		var on: bool = i == look.voice
		_paper(all[i], Color("fdeee2") if on else Color("f6ead6"), 14, PICK if on else Color.TRANSPARENT, 4 if on else 0)
		_word(VOICES[i], all[i].get_center(), 18, INK, true)
	all = spots("end")
	_paper(all[0], Color("f6ead6"), 18, INK if row == 4 and end == 0 else EDGE, 4 if row == 4 and end == 0 else 2)
	_word("おまかせ", all[0].get_center(), 21, INK, true)
	_paper(all[1], PICK, 18, INK if row == 4 and end == 1 else PICK, 4)
	_word("この姿で暮らし始める", all[1].get_center(), 23, Color.WHITE, true)
	_word("あとから、この鏡でいつでも変えられるよ", Vector2(AT.get_center().x, y + 616), 15, SOFT, true)
	if row < 4: # 今いる段の印
		var mark: float = y + [156, 276, 376, 467][row]
		draw_colored_polygon(PackedVector2Array([Vector2(x - 17, mark - 8), Vector2(x - 6, mark), Vector2(x - 17, mark + 8)]), PICK)


func _draw_head(at: Vector2, kind: String, skin: Color) -> void:
	var edge := skin.darkened(0.2)
	for turn in 2: # 1回目は縁、2回目は中
		var c := edge if turn == 0 else skin
		var g := 1.6 if turn == 0 else 0.0
		for s: float in [-1.0, 1.0]:
			match kind:
				"cat": draw_colored_polygon(PackedVector2Array([at + Vector2(s * (17.5 + g), -8), at + Vector2(s * (16 + g), -27 - g * 1.4), at + Vector2(s * (3 - g), -15 - g)]), c)
				"bunny":
					draw_set_transform(at + Vector2(s * 8, -26), s * 0.17, Vector2(0.32, 1.0))
					draw_circle(Vector2.ZERO, 17 + g, c, true, -1, true)
					draw_set_transform(Vector2.ZERO)
				"bear": draw_circle(at + Vector2(s * 14, -14), 8 + g, c, true, -1, true)
				"horn":
					for i in 6:
						var t := i / 5.0
						draw_circle(at + Vector2(s * (13 + sin(t * 1.6) * 8), -11 - t * 15), lerpf(4.8, 1.8, t) + g * 0.8, Color("c9995c") if turn == 0 else Color("fbe3b4"), true, -1, true)
		if kind == "drop":
			draw_colored_polygon(PackedVector2Array([at + Vector2(-15.5 - g, -12), at + Vector2(-7 - g, -23), at + Vector2(0, -35 - g * 1.6), at + Vector2(7 + g, -23), at + Vector2(15.5 + g, -12)]), c)
		draw_circle(at, 19 + g, c, true, -1, true)
	for s: float in [-1.0, 1.0]:
		draw_circle(at + Vector2(s * 6.5, 1), 2.4, INK, true, -1, true)


func _draw_eye(at: Vector2, kind: String, s: float) -> void:
	match kind:
		"round": draw_circle(at, 6, INK, true, -1, true)
		"sleepy":
			draw_line(at + Vector2(-7, -1), at + Vector2(7, -1), INK, 3.0, true)
			draw_arc(at + Vector2(0, -1), 3, 0, PI, 12, INK, 5.0, true)
		"smile": draw_arc(at + Vector2(0, 3), 6.5, PI, TAU, 16, INK, 3.2, true)
		"sharp":
			draw_circle(at + Vector2(0, 3), 5, INK, true, -1, true)
			draw_line(at + Vector2(s * 8, -9), at + Vector2(-s * 6, -4), INK, 3.2, true)
		_:
			var big := kind == "shiny"
			draw_set_transform(at, 0, Vector2(0.7, 1.0))
			draw_circle(Vector2.ZERO, 10 if big else 7, INK, true, -1, true)
			draw_set_transform(Vector2.ZERO)
			if big:
				draw_circle(at + Vector2(2, -4), 2.6, Color.WHITE, true, -1, true)
				draw_circle(at + Vector2(-2, 4), 1.4, Color.WHITE, true, -1, true)
