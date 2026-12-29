class_name GoodsScreen
extends LifeScreen
## 道具屋。最初から全部の武器とスキルが並び、値段は全部同じ。買った物は、そのまま大会に持って行く。
## 強さの順番を作らないため、「おすすめ」や「上位」は見せない。

var _note: Label


func open_goods(now: Life) -> void:
	life = now
	body.custom_minimum_size.x = 980
	_build(life.arm)


func _build(keep: StringName) -> void:
	clear()
	add_title("道具屋　どれでも %d" % Life.PRICE)
	add_text("大会に持って行けるのは、武器1つとスキル2つ。スキルを選ぶと、古い方と入れ替わる", 16, DIM)
	var first: Control = null
	for list: Array in [Life.ARMS, Skills.HUNT.keys()]:
		var shelf := GridContainer.new()
		shelf.columns = 5
		shelf.add_theme_constant_override("h_separation", 12)
		shelf.add_theme_constant_override("v_separation", 12)
		shelf.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		body.add_child(shelf)
		for item: StringName in list:
			var button := _item_button(item)
			shelf.add_child(button)
			if first == null or item == keep:
				first = button
	_note = add_text("", 17, GOLD)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.custom_minimum_size.y = 50
	add_button("街へ戻る", close, true)
	open(first)


func _item_button(item: StringName) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(176, 112)
	button.focus_entered.connect(func() -> void: _note.text = _about(item))
	button.mouse_entered.connect(button.grab_focus)
	button.pressed.connect(_press.bind(item))
	button.draw.connect(func() -> void:
		var font := ThemeDB.fallback_font
		var has := item in life.goods
		if life.is_equipped(item):
			button.draw_rect(Rect2(3, 3, 170, 106), Color(GOLD, 0.18))
			button.draw_string(font, Vector2(8, 21), "持って行く", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, GOLD)
		var color: Color = Color("ffe9b0") if item in Life.ARMS else Skills.ROLE_COLORS[Skills.HUNT[item].role]
		SkillIcon.draw(button, VillageBack._icon(item), Vector2(88, 48), 44.0, color)
		button.draw_string(font, Vector2(0, 98), Life.title_of(item), HORIZONTAL_ALIGNMENT_CENTER, 176 if has else 108, 16, Color.WHITE)
		if not has:
			FolkArt.purse(button, Vector2(116, 91), 22.0)
			button.draw_string(font, Vector2(130, 98), str(Life.PRICE), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE if life.money >= Life.PRICE else Color("ff9a76")))
	return button


func _about(item: StringName) -> String:
	var text: String = Arms.TYPES[item].text if item in Life.ARMS else Skills.HUNT[item].text
	if life.is_equipped(item):
		return "%s: %s" % [Life.title_of(item), text]
	if item in life.goods:
		return "%s: %s\n押すと、大会に持って行く" % [Life.title_of(item), text]
	return "%s: %s%s" % [Life.title_of(item), text, "" if life.money >= Life.PRICE else "\nあと%d足りない" % (Life.PRICE - life.money)]


func _press(item: StringName) -> void:
	if life.is_equipped(item):
		return
	if item in life.goods:
		life.equip(item)
		sounded.emit(&"equip")
	elif life.buy(item):
		sounded.emit(&"buy")
	else:
		sounded.emit(&"no")
		return
	_build(item)
