class_name Lobby
extends Screen
## 始める前の画面。人数やラウンド数を選ぶ。選んだ内容は次に開いたときも残る。

signal started(options: Dictionary)

const SAVE := "user://lobby.cfg"
const ROWS := [
	["people", "人数（自分とCPU）", [[2, "2人"], [3, "3人"], [4, "4人"]]],
	["rounds", "ラウンド数", [[1, "1回"], [3, "3回"]]],
	["minutes", "1ラウンドの探索の時間", [[2, "2分"], [3, "3分"], [5, "5分"]]],
	["level", "CPUの強さ", [[0, "よわい"], [1, "ふつう"]]],
]

var options := { people = 4, rounds = 3, minutes = 3, level = 0 }

var _start: Button
var _keys: Label
var _was_pad := false


func _ready() -> void:
	var file := ConfigFile.new()
	if file.load(SAVE) == OK:
		for key: String in options:
			options[key] = file.get_value("match", key, options[key])
	add_text("探索ビルド対戦", 34)
	add_text("迷宮でスキルと通貨を集め、時間が来たら全員で乱闘。店で強化して次のラウンドへ。合計得点で優勝が決まる。\n倒すと相手の技と通貨を半分奪える。近接はひびの壁、魔法は封印、投擲は的で道が開き、奥に宝箱がある。", 16, DIM)
	for row: Array in ROWS:
		_add_row(row[0], row[1], row[2])
	_keys = add_text("", 15, DIM)
	_start = add_button("始める", _on_start, true)
	_write_keys()


func _add_row(key: String, title: String, choices: Array) -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	body.add_child(line)
	var label := Label.new()
	label.text = title
	label.custom_minimum_size.x = 230
	line.add_child(label)
	var group := ButtonGroup.new()
	for choice: Array in choices:
		var button := Button.new()
		button.text = choice[1]
		button.toggle_mode = true
		button.button_group = group
		button.custom_minimum_size = Vector2(90, 42)
		button.button_pressed = options[key] == choice[0]
		button.pressed.connect(func() -> void: options[key] = choice[0])
		line.add_child(button)


func open_lobby() -> void:
	open(_start)


func _process(_delta: float) -> void:
	if visible and _was_pad != Buttons.using_pad:
		_write_keys()


func _write_keys() -> void:
	_was_pad = Buttons.using_pad
	var b := func(action: StringName) -> String: return Buttons.label(action)
	_keys.text = "近接 %s　魔法 %s・%s　投擲 %s・%s　ジャンプ %s　鎖 %s　ステップ %s　地図 %s　中断 %s　特別なアイテム %s" % [
		b.call(&"melee"), b.call(&"magic1"), b.call(&"magic2"), b.call(&"throw1"), b.call(&"throw2"), b.call(&"jump"), b.call(&"hook"), b.call(&"dash"), b.call(&"map"), b.call(&"pause"), b.call(&"gift")]


func _on_start() -> void:
	var file := ConfigFile.new()
	for key: String in options:
		file.set_value("match", key, options[key])
	file.save(SAVE)
	hide()
	started.emit(options.duplicate())
