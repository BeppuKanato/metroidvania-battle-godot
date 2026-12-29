class_name DiveCard
extends Control
## 穴のふちで出る、持っていく物の紙と、飛び込むボタン。暗くなる幕と、着地の合図もここで描く。

const PAPER := Color("fffaf0")
const INK := Color("5a4048")
const PICK := Color("e0604c")

var time := 0.0
var black := 0.0
var landed := 0.0
var arm := &"mallet"
var skills: Array[StringName] = [&"dash", &"fire"]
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
	if black > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(Color("150f2b"), black))
	if time > DiveTrial.DARK + 0.3 and landed == 0.0:
		_paper(Rect2(1112, 656, 136, 40), Color(PAPER, 0.88), 20)
		_word("とばす", Vector2(1168, 676), 19, INK)
		for i in 2:
			draw_colored_polygon(PackedVector2Array([Vector2(1206 + i * 12, 667), Vector2(1218 + i * 12, 676), Vector2(1206 + i * 12, 685)]), INK)
	if landed > 0.12 and landed < 1.2:
		var pop := 1.0 + 0.5 * exp(-(landed - 0.12) * 14.0)
		var fade := 1.0 - smoothstep(0.95, 1.2, landed)
		var big := int(76 * pop)
		var wide := _font.get_string_size("はじめ！", HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
		var at := Vector2(640 - wide / 2.0, 250)
		draw_string_outline(_font, at, "はじめ！", HORIZONTAL_ALIGNMENT_LEFT, -1, big, 22, Color(INK, fade))
		draw_string(_font, at, "はじめ！", HORIZONTAL_ALIGNMENT_LEFT, -1, big, Color(Color("ffd970"), fade))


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
	var bring: Array = [[Arms.TYPES[arm].name, arm]]
	for one in skills:
		bring.append([Skills.TABLE[one].name, one])
	for i in bring.size():
		var x := at.x - 330 + i * 104
		_paper(Rect2(x - 42, at.y + 20, 84, 78), Color("5b4a63") if i == 0 else Color("6f5f86"), 16)
		SkillIcon.draw(self, &"hammer" if bring[i][1] == &"mallet" else bring[i][1], Vector2(x, at.y + 59), 48, Color("fff4df"))
		_word(bring[i][0], Vector2(x, at.y + 118), 18, INK)
	# 集まった人数
	for i in 4:
		var mid := at + Vector2(20 + i * 34, 47)
		var on := i < here
		draw_circle(mid, 13, Color("e8d9c2") if not on else Color("67a88a"), true, -1, true)
		if on:
			draw_polyline(PackedVector2Array([mid + Vector2(-5, 0), mid + Vector2(-1, 5), mid + Vector2(6, -5)]), Color.WHITE, 3.0, true)
	_word("みんな集まった" if full else "仲間を待っている", at + Vector2(71, 92), 19, INK)
	var push := 1.0 if time > DiveTrial.PRESS - 0.12 else 0.0
	_paper(Rect2(at + Vector2(176, 30 + push * 5), Vector2(194, 88)), PICK if full else Color("d8c8b4"), 22, INK if full else Color.TRANSPARENT, 4 if full else 0)
	_word("飛び込む", at + Vector2(273, 74 + push * 5), 29, Color.WHITE)
