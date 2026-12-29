class_name LifeScreen
extends TownScreen
## ストーリーの街の画面のもと。見出しの右に、持っているお金を出す。

var life: Life


func add_title(text: String) -> void:
	var row := add_row()
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 28)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	picture(row, Vector2(270, 40), func(on: CanvasItem) -> void:
		var font := ThemeDB.fallback_font
		if life.debt > 0:
			on.draw_string(font, Vector2(0, 29), "借金 %d" % life.debt, HORIZONTAL_ALIGNMENT_RIGHT, 120, 19, Color("ff9a76"))
		FolkArt.purse(on, Vector2(158, 20), 36.0)
		on.draw_string(font, Vector2(184, 30), str(life.money), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color.WHITE))


## 住民を大きく描く
func add_folk(parent: Control, who: StringName, mood: Callable, area := Vector2(240, 270)) -> Control:
	return picture(parent, area, func(on: CanvasItem) -> void:
		on.draw_rect(Rect2(Vector2.ZERO, area), Color("23474a"))
		Costume._oval(on, Color("1a383b"), Vector2(area.x / 2.0, area.y - 26), Vector2(82, 13))
		FolkArt.draw(on, Vector2(area.x / 2.0, area.y - 26), 2.3, who, 1.0, mood.call(), Time.get_ticks_msec() / 1000.0))
