class_name TitleScreen
extends Screen
## 最初の画面。ストーリー（暮らし）と、対戦を選ぶ。

signal chosen(what: StringName)  ## go_on（続き）、fresh（新しく）、versus（対戦）

const LINE := 700.0

var _art: Control
var _time := 0.0


func open_title(has_life: bool) -> void:
	clear()
	body.custom_minimum_size.x = LINE
	_art = TownScreen.picture(body, Vector2(LINE, 250), _draw_art)
	var head := add_text("君はどう暮らす？", 40, GOLD)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var first: Button = null
	if has_life:
		first = add_button("続きから暮らす", _choose.bind(&"go_on"), true)
	var fresh := add_button("新しく暮らし始める", _choose.bind(&"fresh"), not has_life)
	add_button("対戦する", _choose.bind(&"versus"))
	open(first if first else fresh)


func _process(delta: float) -> void:
	if visible and _art:
		_time += delta
		_art.queue_redraw()


func _choose(what: StringName) -> void:
	hide()
	chosen.emit(what)


func _draw_art(on: CanvasItem) -> void:
	Costume._oval(on, Color("1c4043"), Vector2(LINE / 2.0, 226), Vector2(310, 20))
	var crowd: Array[StringName] = [&"baker", &"gardener", &"band", &"dealer", &"agent", &"keeper"]
	for i in crowd.size():
		var x := LINE / 2.0 + (i - 2.5) * 92.0 + (62.0 if i > 2 else -62.0)
		FolkArt.draw(on, Vector2(x, 222), 1.35, crowd[i], 1.0 if i < 3 else -1.0, &"glad", _time + i)
	TownScreen.draw_person(on, Vector2(LINE / 2.0, 230), 2.1, 0, {}, _time)
