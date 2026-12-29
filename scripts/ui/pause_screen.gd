class_name PauseScreen
extends Screen
## 中断の画面。曲と効果音の大きさも、ここで変える。

signal quit

var _first: Button
var _quit_button: Button


func _ready() -> void:
	add_text("中断中", 32)
	_first = add_button("続ける", hide, true)
	for one: Array in [[&"Music", "曲の大きさ"], [&"Sound", "効果音の大きさ"]]:
		_add_volume(one[0], one[1])
	_quit_button = add_button("やめて街へ戻る（報酬はもらえない）", _quit)


func _add_volume(bus: StringName, title: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	body.add_child(row)
	var label := Label.new()
	label.text = title
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var bars := Control.new()
	bars.custom_minimum_size = Vector2(Music.STEPS * 26, 40)
	bars.draw.connect(func() -> void:
		for i in Music.STEPS:
			var tall := 12.0 + i * 5.0
			bars.draw_rect(Rect2(i * 26, 36 - tall, 18, tall), GOLD if i < Music.volume[bus] else Color("2a4a4c")))
	for step: int in [-1, 1]:
		var button := Button.new()
		button.text = "−" if step < 0 else "＋"
		button.custom_minimum_size = Vector2(56, 42)
		button.pressed.connect(func() -> void:
			Music.turn(bus, step)
			bars.queue_redraw()
			say(&"ok"))
		row.add_child(button)
		if step < 0:
			row.add_child(bars)


## leave: やめるボタンの文字
func open_pause(leave := "やめて街へ戻る（報酬はもらえない）") -> void:
	_quit_button.text = leave
	open(_first)


func _quit() -> void:
	hide()
	quit.emit()
