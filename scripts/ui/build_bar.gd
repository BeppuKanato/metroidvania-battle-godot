class_name BuildBar
extends Control
## 画面の右下の、持っているパッシブとコイン（モードB）。地図を開いている間は、効果も文字で読める。

const SIZE := 42.0
const LIST_TALL := 104.0

var game: Match
var detailed := false


func setup(match_game: Match) -> void:
	game = match_game


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if not game is Hunt:
		return
	var me := game.me
	var font := ThemeDB.fallback_font
	var right := size.x - 24.0
	for i in Vendor.LIMIT:
		draw_slot(self, Vector2(right - SIZE / 2.0 - (Vendor.LIMIT - 1 - i) * (SIZE + 6.0), size.y - 92.0), me.perks[i] if i < me.perks.size() else &"")
	var foot := Vector2(right - 5 * (SIZE + 6.0) + 18, size.y - 44.0)
	draw_circle(foot, 10.0, Color("f7cf6a"))
	draw_circle(foot, 6.0, Color("b8842a"))
	_text(font, foot + Vector2(18, 8), str(me.coins), Color("ffe27a"), 23)
	if detailed:
		_draw_list(font, me)


## パッシブの枠1つ。空なら輪郭だけ
static func draw_slot(on: CanvasItem, at: Vector2, perk: StringName) -> void:
	on.draw_circle(at, SIZE * 0.46, Color(0.04, 0.08, 0.1, 0.8 if perk != &"" else 0.45))
	if perk == &"":
		on.draw_arc(at, SIZE * 0.46, 0, TAU, 28, Color(1, 1, 1, 0.18), 1.5)
		return
	PerkIcon.draw(on, perk, at, 26.0)
	on.draw_arc(at, SIZE * 0.46, 0, TAU, 28, Perks.TABLE[perk].color, 2.0)


func _draw_list(font: Font, me: Fighter) -> void:
	if me.aims.is_empty() and me.perks.is_empty():
		return
	var box := Rect2(size.x / 2.0 - 340, size.y - LIST_TALL, 680, 96)
	draw_rect(box, Color(0.03, 0.07, 0.08, 0.94))
	if not me.aims.is_empty(): # スペシャルの行き先を選んでいる
		var text := "← → 行き先を選ぶ　　[ %s ] 発動　　[ %s ] やめる" % [Buttons.label(&"throw2"), Buttons.label(&"jump")]
		_text(font, box.position + Vector2(60, 54), text, Color("ffe27a"), 20)
		return
	for i in me.perks.size():
		var perk: Dictionary = Perks.TABLE[me.perks[i]]
		var at := box.position + Vector2(20, 13 + i * 18)
		PerkIcon.draw(self, me.perks[i], at, 15.0)
		_text(font, at + Vector2(16, 5), "%s　%s" % [perk.name, perk.text], Color.WHITE, 14)


func _text(font: Font, at: Vector2, text: String, color: Color, font_size: int) -> void:
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, Color(0, 0, 0, 0.8))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
