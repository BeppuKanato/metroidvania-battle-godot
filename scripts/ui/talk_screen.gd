class_name TalkScreen
extends LifeScreen
## 住民との会話。お願いを聞く、屋敷を買う、家で休む、で使う。断っても、何も悪いことは起きない。

signal helped
signal ended(kind: StringName)

var _folk: Control


func _process(_delta: float) -> void:
	if visible and _folk:
		_folk.queue_redraw()


func open_neighbor(now: Life, who: StringName) -> void:
	life = now
	var info: Dictionary = Life.NEIGHBORS[who]
	var done := who in life.helped
	var box := _begin(info.name, who, &"glad" if done else &"worry", info.thanks if done else info.ask)
	if done:
		open(_choice(box, "またね", close, true))
		return
	var give := _choice(box, "%s　%d" % [info.button, info.cost], _give.bind(who), true)
	var bye := _choice(box, "今日はやめておく", close)
	if life.money < info.cost:
		give.disabled = true
		give.focus_mode = Control.FOCUS_NONE
	open(bye if give.disabled else give)


func _give(who: StringName) -> void:
	if life.help(who):
		sounded.emit(&"deed")
		helped.emit()
		open_neighbor(life, who)


func open_house(now: Life) -> void:
	life = now
	var enough := life.money >= Life.HOUSE
	var line := "いい眺めでしょう？ このお屋敷、%dでお譲りします" % Life.HOUSE
	if life.debt > 0:
		line += "\n……あ、借金のある方には、お売りできない決まりで"
	var box := _begin("丘の屋敷", &"agent", &"glad" if enough else &"calm", line)
	var buy := _choice(box, "買って、ここに住む　%d" % Life.HOUSE, _end.bind(&"wealth"), true)
	var bye := _choice(box, "眺めだけ見て帰る", close)
	if not &"wealth" in life.open_endings():
		buy.disabled = true
		buy.focus_mode = Control.FOCUS_NONE
	open(bye)


## 自分の家。大会の季節が終わっていれば、眠って暮らしを終えられる
func open_home(now: Life) -> void:
	life = now
	clear()
	body.custom_minimum_size.x = 760
	add_title("自分の家")
	_folk = picture(body, Vector2(760, 210), _draw_room)
	add_text("\n".join(life.memories.slice(-4)) if life.memories else "まだ、がらんとしている", 17)
	var season := life.is_season_over()
	var out := add_button("街へ出る", close, not season)
	if season:
		var sleep := add_button("大会の季節も終わった。ぐっすり眠る", _end.bind(&"calm"), true)
		out = sleep if life.open_endings().size() == 1 else out
	open(out)


func _draw_room(on: CanvasItem) -> void:
	on.draw_rect(Rect2(0, 0, 760, 210), Color("d9c4a3"))
	on.draw_rect(Rect2(0, 180, 760, 30), Color("a9764a"))
	on.draw_rect(Rect2(560, 128, 180, 52), Color("8a5a3a"))
	on.draw_rect(Rect2(568, 118, 164, 30), Color("9fc4dd"))
	Costume._oval(on, Color.WHITE, Vector2(596, 116), Vector2(26, 11))
	for i in life.goods.size(): # 買い集めた物
		SkillIcon.draw(on, VillageBack._icon(life.goods[i]), Vector2(44 + i % 7 * 40, 40 + i / 7 * 42), 28.0, Color("7a5737"))
	for i in life.wins:
		TreasureIcon.draw(on, Vector2(370 + i * 38, 160), 34.0, Color("e3a92e"))
	TownScreen.draw_person(on, Vector2(470, 186), 1.2, 0, {}, Time.get_ticks_msec() / 1000.0)


func _begin(title: String, who: StringName, mood: StringName, line: String) -> VBoxContainer:
	clear()
	body.custom_minimum_size.x = 860
	add_title(title)
	var row := add_row(24)
	_folk = add_folk(row, who, func() -> StringName: return mood)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 12)
	row.add_child(box)
	var label := Label.new()
	label.text = line
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 23)
	label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	label.custom_minimum_size.x = 560
	box.add_child(label)
	return box


func _choice(box: VBoxContainer, text: String, pressed: Callable, main := false) -> Button:
	var button := add_button(text, pressed, main)
	button.reparent(box)
	return button


func _end(kind: StringName) -> void:
	hide()
	ended.emit(kind)
