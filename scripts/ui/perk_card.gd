class_name PerkCard
extends Button
## 店に並ぶ、パッシブ1つの大きなカード。絵、名前、効果、値段。今のビルドと噛み合うものには印を出す。

var perk := &""
var price := 0
var fits := 0      ## 今のビルドと噛み合う数
var helps := false ## 次の試合で役に立つか


func setup(what: StringName, cost: int, can: bool, count: int, good: bool) -> void:
	perk = what
	price = cost
	fits = count
	helps = good
	custom_minimum_size = Vector2(270, 262)
	disabled = not can or perk == &""
	focus_mode = Control.FOCUS_NONE if disabled else Control.FOCUS_ALL
	if perk == &"":
		return
	var info: Dictionary = Perks.TABLE[perk]
	_add_label(info.name, 24, (info.color as Color).lightened(0.35), Rect2(0, 100, 270, 34), HORIZONTAL_ALIGNMENT_CENTER)
	_add_label(info.text, 17, Color.WHITE, Rect2(16, 138, 238, 58), HORIZONTAL_ALIGNMENT_CENTER)
	modulate = Color.WHITE if can else Color(1, 1, 1, 0.5)


func _add_label(text_now: String, font_size: int, color: Color, where: Rect2, side: HorizontalAlignment) -> void:
	var label := Label.new()
	label.text = text_now
	label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	label.horizontal_alignment = side
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	add_child(label)
	label.custom_minimum_size.x = where.size.x # 幅を決めてからでないと、折り返さずにはみ出す
	label.position = where.position
	label.size = where.size


func _draw() -> void:
	var font := ThemeDB.fallback_font
	if perk == &"":
		draw_string(font, Vector2(0, size.y / 2.0), "売り切れ", HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Color("5f7674"))
		return
	var middle := Vector2(size.x / 2.0, 54)
	var color: Color = Perks.TABLE[perk].color
	draw_circle(middle, 39.0, Color(color, 0.16))
	draw_arc(middle, 39.0, 0, TAU, 40, color, 2.5)
	PerkIcon.draw(self, perk, middle, 50.0)
	var notes := PackedStringArray()
	if fits > 0:
		notes.append("今のビルドと合う")
	if helps:
		notes.append("次の試合で役立つ")
	draw_string(font, Vector2(0, 216), "　".join(notes), HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Color("8fff9a"))
	var foot := Vector2(size.x / 2.0 - 26, 243)
	draw_circle(foot, 9.0, Color("f7cf6a"))
	draw_circle(foot, 5.0, Color("b8842a"))
	draw_string(font, foot + Vector2(16, 7), str(price), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("ffe27a"))
