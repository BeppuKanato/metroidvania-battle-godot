class_name TailorScreen
extends TownScreen
## 仕立て屋。見た目を買って、その場で着替える。選んでいる物は、買う前でも左の自分が試着する。
## 王様からしか手に入らない物は、棚に影だけ見える。

signal dressed

var look := 0

var _trying := &""
var _time := 0.0
var _me: Control
var _note: Label


func open_shop(profile: Locker, character: int) -> void:
	locker = profile
	look = character
	body.custom_minimum_size.x = 960
	_build(&"")


func _process(delta: float) -> void:
	if visible and _me:
		_time += delta
		_me.queue_redraw()


func _build(keep: StringName) -> void:
	clear()
	add_title("仕立て屋")
	var row := add_row(24)
	_me = picture(row, Vector2(250, 400), func(on: CanvasItem) -> void:
		on.draw_rect(Rect2(0, 0, 250, 400), Color("10282b"))
		Costume._oval(on, Color("1d4346"), Vector2(125, 352), Vector2(88, 16))
		draw_person(on, Vector2(125, 350), 2.7, look, _tried(), _time))
	var shelf := GridContainer.new()
	shelf.columns = 4
	shelf.add_theme_constant_override("h_separation", 12)
	shelf.add_theme_constant_override("v_separation", 12)
	row.add_child(shelf)
	var first: Control = null
	for item: StringName in Wardrobe.TABLE:
		var button := _item_button(item)
		shelf.add_child(button)
		if first == null or item == keep:
			first = button
	_note = add_text("", 17, GOLD)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.custom_minimum_size.y = 26
	var out := add_button("街へ戻る", close, true)
	if keep == &"":
		_trying = &""
	open(first if first else out)


func _item_button(item: StringName) -> Button:
	var info: Dictionary = Wardrobe.TABLE[item]
	var secret: bool = info.price == 0 and not locker.has(item)
	var button := Button.new()
	button.custom_minimum_size = Vector2(160, 125)
	button.focus_entered.connect(func() -> void:
		_trying = &"" if secret else item
		_note.text = _about(item, secret))
	button.pressed.connect(_press.bind(item))
	button.draw.connect(func() -> void:
		var font := ThemeDB.fallback_font
		if locker.is_wearing(item):
			button.draw_rect(Rect2(3, 3, 154, 119), Color(GOLD, 0.16))
			button.draw_string(font, Vector2(0, 22), "着ている", HORIZONTAL_ALIGNMENT_CENTER, 152, 13, GOLD)
		var middle: Vector2 = { &"head": Vector2(80, 72), &"face": Vector2(73, 52), &"body": Vector2(80, 28), &"back": Vector2(98, 42) }[info.place]
		button.draw_set_transform(middle, 0.0, Vector2.ONE * (1.05 if info.place != &"face" else 1.7))
		Costume.paint(button, item)
		button.draw_set_transform(Vector2.ZERO)
		if secret: # 影だけ
			button.draw_rect(Rect2(4, 4, 152, 117), Color(0.045, 0.12, 0.13, 0.94))
			button.draw_string(font, Vector2(0, 74), "？", HORIZONTAL_ALIGNMENT_CENTER, 160, 40, Color("4d7072"))
			return
		if locker.has(item):
			button.draw_string(font, Vector2(0, 116), info.name, HORIZONTAL_ALIGNMENT_CENTER, 160, 14, Color.WHITE)
		else:
			var enough: bool = locker.gems >= info.price
			GemIcon.draw(button, Vector2(60, 108), 16.0)
			button.draw_string(font, Vector2(74, 114), str(info.price), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE if enough else Color("ff9a76")))
	return button


func _about(item: StringName, secret: bool) -> String:
	var info: Dictionary = Wardrobe.TABLE[item]
	if secret:
		return "ここでは売っていない。どこかの誰かが、着ているらしい"
	if locker.has(item):
		return "%s（%s）　押すと%s" % [info.name, Wardrobe.PLACES[info.place], "脱ぐ" if locker.is_wearing(item) else "着る"]
	return "%s（%s）　宝石 %d%s" % [info.name, Wardrobe.PLACES[info.place], info.price, "" if locker.gems >= info.price else "　あと%d足りない" % (info.price - locker.gems)]


func _tried() -> Dictionary:
	var worn := locker.worn.duplicate()
	if _trying != &"" and not locker.has(_trying):
		worn[Wardrobe.TABLE[_trying].place] = _trying
	return worn


func _press(item: StringName) -> void:
	if locker.has(item):
		locker.wear(item)
		sounded.emit(&"cloth")
	elif locker.buy(item):
		locker.wear(item) # 買ったら、そのまま着る
		sounded.emit(&"buy")
	else:
		sounded.emit(&"unlock")
		return
	dressed.emit()
	_build(item)
