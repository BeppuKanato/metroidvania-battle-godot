class_name PauseScreen
extends Screen
## 中断の画面。

signal quit

var _first: Button


func _ready() -> void:
	add_text("中断中", 32)
	_first = add_button("続ける", hide, true)
	add_button("やめて街へ戻る（報酬はもらえない）", _quit)


func open_pause() -> void:
	open(_first)


func _quit() -> void:
	hide()
	quit.emit()
