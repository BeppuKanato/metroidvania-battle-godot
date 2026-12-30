class_name DiveCard
extends Control
## 穴のふちで出る、持っていく物の紙と、飛び込むボタン。暗くなる幕と、着地の合図もここで描く。

const PAPER := Color("fffaf0")
const INK := Color("5a4048")
const PICK := Color("e0604c")

var time := 0.0
var black := 0.0
var landed := 0.0
var key := ""                ## 決定ボタンの名前。遊べる街でだけ出す
var lengths: Array = []      ## 探索の長さの名前。空なら出さない
var length := 0
var length_key := ""         ## 長さを替えるボタンの名前
var arm := &"mallet"
var skills: Array[StringName] = [&"dash", &"fire"]
var arm_name := ""           ## 空なら、武器の種類の名前
var _font: Font


func _ready() -> void:
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font


func _paper(at: Rect2, fill: Color, r: int, edge := Color.TRANSPARENT, wide := 0) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(r)
	box.border_color = edge
	box.set_border_width_all(wide)
	draw_style_box(box, at)


func _word(what: String, at: Vector2, big: int, color: Color) -> void:
	var wide := _font.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	draw_string(_font, at + Vector2(-wide / 2.0, big * 0.36), what, HORIZONTAL_ALIGNMENT_LEFT, -1, big, color)


func _draw() -> void:
	var rise := smoothstep(DiveTrial.WALK - 0.1, DiveTrial.WALK + 0.2, time) * (1.0 - smoothstep(DiveTrial.PRESS + 0.05, DiveTrial.PRESS + 0.25, time))
	if rise > 0.0:
		_draw_ready(Vector2(640, 720 - 176 * rise))
	if rise > 0.0 and not lengths.is_empty():
		_draw_lengths(Vector2(640, 720 - 214 * rise))
	if black > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(Color("150f2b"), black))
	if time > DiveTrial.DARK + 0.3 and landed == 0.0:
		_paper(Rect2(1112, 656, 136, 40), Color(PAPER, 0.88), 20)
		_word("とばす", Vector2(1168, 676), 19, INK)
		for i in 2:
			draw_colored_polygon(PackedVector2Array([Vector2(1206 + i * 12, 667), Vector2(1218 + i * 12, 676), Vector2(1206 + i * 12, 685)]), INK)
	Shout.draw(self, "はじめ！", Vector2(640, 220), 128, landed - 0.12 if landed > 0.0 else -1.0, 1.15)


## 探索の長さ。ボタンを押すたびに、次の長さへ移る
func _draw_lengths(at: Vector2) -> void:
	_paper(Rect2(at + Vector2(-268, -24), Vector2(536, 54)), Color(0.3, 0.2, 0.2, 0.25), 27)
	_paper(Rect2(at + Vector2(-270, -28), Vector2(540, 54)), PAPER, 27, Color("d9c4a6"), 3)
	var wide := _font.get_string_size(length_key, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 22
	_paper(Rect2(at + Vector2(-240 - wide / 2.0 + 8, -17), Vector2(wide, 32)), INK, 10)
	_word(length_key, at + Vector2(-232, -1), 20, Color.WHITE)
	_word("探索", at + Vector2(-172, -1), 23, INK)
	for i in lengths.size():
		var mid := at + Vector2(-60 + i * 130, -1)
		var on := i == length
		if on:
			_paper(Rect2(mid - Vector2(61, 20), Vector2(122, 40)), PICK, 20)
		_word(lengths[i], mid, 23, Color.WHITE if on else Color("a08a80"))


## at は紙の上の真ん中
func _draw_ready(at: Vector2) -> void:
	var here := 1
	for i in 4:
		if i != DiveTrial.MINE and time > DiveTrial.RIM[i][2] + 1.2:
			here += 1
	var full := here == 4
	_paper(Rect2(at + Vector2(-392, 6), Vector2(792, 148)), Color(0.3, 0.2, 0.2, 0.25), 26)
	_paper(Rect2(at + Vector2(-396, 0), Vector2(792, 148)), PAPER, 26, Color("d9c4a6"), 3)
	# 持っていく物
	var bring: Array = [[arm_name if arm_name != "" else str(Arms.TYPES[arm].name), arm]]
	for one in skills:
		bring.append([Skills.TABLE[one].name, one])
	for i in bring.size():
		var x := at.x - 330 + i * 104
		_paper(Rect2(x - 42, at.y + 20, 84, 78), Color("5b4a63") if i == 0 else Color("6f5f86"), 16)
		SkillIcon.draw(self, { &"mallet": &"hammer", &"sword": &"combo" }.get(bring[i][1], bring[i][1]), Vector2(x, at.y + 59), 48, Color("fff4df"))
		_word(bring[i][0], Vector2(x, at.y + 118), 18, INK)
	# 集まった人数
	for i in 4:
		var mid := at + Vector2(20 + i * 34, 74)
		var on := i < here
		draw_circle(mid, 13, Color("e8d9c2") if not on else Color("67a88a"), true, -1, true)
		if on:
			draw_polyline(PackedVector2Array([mid + Vector2(-5, 0), mid + Vector2(-1, 5), mid + Vector2(6, -5)]), Color.WHITE, 3.0, true)
	var push := 1.0 if time > DiveTrial.PRESS - 0.12 else 0.0
	_paper(Rect2(at + Vector2(176, 30 + push * 5), Vector2(194, 88)), PICK if full else Color("d8c8b4"), 22, INK if full else Color.TRANSPARENT, 4 if full else 0)
	_word("飛び込む", at + Vector2(273, 74 + push * 5), 29, Color.WHITE)
	if key != "":
		var wide := _font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 26
		_paper(Rect2(at + Vector2(273 - wide / 2.0, 12), Vector2(wide, 32)), INK, 10)
		_word(key, at + Vector2(273, 28), 20, Color.WHITE)
