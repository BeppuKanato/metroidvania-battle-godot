class_name Screen
extends PanelContainer
## 始める前・店・結果・中断の画面のもと。真ん中に部品を縦に並べる。
## 選ぶのは、マウス、矢印キーとEnter、コントローラーのどれでもできる（Godotの標準の仕組み）。

const GOLD := Color("f7cf6a")
const DIM := Color("9fb5b1")

static var speaker := Callable()  ## 操作の音を鳴らす先（main.gd が入れる）
static var opened_at := 0         ## 最後に画面を開いた時刻。開いた瞬間の選択では、音を鳴らさない

var body: VBoxContainer


static func say(sound: StringName) -> void:
	if speaker.is_valid():
		speaker.call(sound)


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.03, 0.09, 0.1, 0.93)
	add_theme_stylebox_override("panel", back)
	theme = _make_theme()
	var middle := CenterContainer.new()
	add_child(middle)
	body = VBoxContainer.new()
	body.custom_minimum_size.x = 620
	body.add_theme_constant_override("separation", 10)
	middle.add_child(body)
	hide()


func clear() -> void:
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()


func add_text(text: String, font_size := 17, color := Color.WHITE) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	body.add_child(label)
	return label


func add_button(text: String, pressed: Callable, main := false) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(say.bind(&"ok"))
	button.pressed.connect(pressed)
	button.custom_minimum_size.y = 46
	if main:
		button.theme_type_variation = &"MainButton"
	body.add_child(button)
	return button


## 開いて、最初の部品を選んだ状態にする
func open(first: Control) -> void:
	show()
	opened_at = Time.get_ticks_msec()
	_choose_first.call_deferred(first)


func _choose_first(first: Control) -> void:
	if is_instance_valid(first) and first.is_inside_tree() and visible:
		first.grab_focus()


static func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 17
	t.set_stylebox("normal", "Button", _box(Color("16363a"), Color("3d6466"), 1))
	t.set_stylebox("hover", "Button", _box(Color("1f484c"), Color("5a8a8b"), 1))
	t.set_stylebox("pressed", "Button", _box(Color("d9e8e2"), Color("d9e8e2"), 1))
	t.set_stylebox("disabled", "Button", _box(Color("0e2224"), Color("23393b"), 1))
	t.set_stylebox("focus", "Button", _box(Color.TRANSPARENT, GOLD, 3))
	t.set_color("font_pressed_color", "Button", Color("071416"))
	t.set_color("font_hover_pressed_color", "Button", Color("071416"))
	t.set_font_size("font_size", "MainButton", 20)
	t.set_color("font_disabled_color", "Button", Color("5f7674"))
	t.add_type("MainButton")
	t.set_type_variation("MainButton", "Button")
	t.set_stylebox("normal", "MainButton", _box(GOLD, GOLD, 1))
	t.set_stylebox("hover", "MainButton", _box(GOLD.lightened(0.2), GOLD, 1))
	t.set_stylebox("focus", "MainButton", _box(Color.TRANSPARENT, Color.WHITE, 3))
	t.set_color("font_color", "MainButton", Color("0c0802"))
	t.set_color("font_hover_color", "MainButton", Color("0c0802"))
	t.set_color("font_focus_color", "MainButton", Color("0c0802"))
	return t


static func _box(fill: Color, line: Color, width: int) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = fill
	b.border_color = line
	b.set_border_width_all(width)
	b.set_corner_radius_all(4)
	b.set_content_margin_all(10)
	return b
