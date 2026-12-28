class_name TownScreen
extends Screen
## 街の店などの画面のもと。Esc・Bで閉じて、街へ戻る。

signal closed
signal sounded(sound: StringName)

var locker: Locker


func _unhandled_input(event: InputEvent) -> void:
	if visible and Buttons.is_back(event) and can_close():
		get_viewport().set_input_as_handled()
		say(&"back")
		close()


func can_close() -> bool:
	return true


func close() -> void:
	hide()
	closed.emit()


func add_row(gap := 16) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", gap)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(row)
	return row


static func picture(parent: Control, area: Vector2, draw_it: Callable) -> Control:
	var c := Control.new()
	c.custom_minimum_size = area
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void: draw_it.call(c))
	parent.add_child(c)
	return c


## 見出しと、右端に持っている宝石
func add_title(text: String) -> void:
	var row := add_row()
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 28)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	picture(row, Vector2(130, 36), func(on: CanvasItem) -> void:
		GemIcon.draw(on, Vector2(20, 18), 26.0)
		on.draw_string(ThemeDB.fallback_font, Vector2(42, 28), str(locker.gems), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color.WHITE))


## 着ている姿を大きく描く
static func draw_person(on: CanvasItem, foot: Vector2, size: float, look: int, worn: Dictionary, time := 0.0) -> void:
	var frame: AtlasTexture = (CharacterSprite.BARE if worn.has(&"head") else CharacterSprite.LIBRARIES)[look].get_frame_texture(&"idle", 0)
	var middle := foot + Vector2(0, 20 + 16.5 - 88) * size # 頭の中心
	var paint := func(places: Array) -> void:
		on.draw_set_transform(middle, 0.0, Vector2.ONE * size)
		for place: StringName in places:
			if worn.has(place):
				Costume.paint(on, worn[place], time)
		on.draw_set_transform(Vector2.ZERO)
	paint.call([&"back"])
	on.draw_texture_rect(frame, Rect2(foot - Vector2(48, 88) * size, Vector2(96, 96) * size), false)
	paint.call([&"body", &"face", &"head"])
