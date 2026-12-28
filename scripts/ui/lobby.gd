class_name Lobby
extends Screen
## 始める前の画面。モードA・Bを選び、そのモードに必要な項目だけを出す。選んだ内容は次に開いたときも残る。

signal started(options: Dictionary)
signal left

const SAVE := "user://lobby.cfg"
const ABOUT := {
	"A": "迷宮でスキルと通貨を集め、時間が来たら全員で乱闘。店で強化して次のラウンドへ。合計得点で優勝が決まる。\n倒すと相手の技と通貨を半分奪える。近接はひびの壁、魔法は封印、投擲は的で道が開き、奥に宝箱がある。",
	"B": "店 → 探索 → 試合 を3回。迷宮で強くなりながら、宝を奪い合う。\n宝の数＋試合の点で優勝が決まる。倒されると、宝を1つとコインを半分落とす。",
}
## [キー, 見出し, 選択肢, どのモードで出すか]
const ROWS := [
	["mode", "モード", [["A", "A 3ラウンド対戦"], ["B", "B お宝集め"]], "AB"],
	["look", "キャラ", [[0, "ルカ"], [1, "ノエル"], [2, "ガルド"], [3, "ネロ"]], "B"],
	["arm", "武器", [["sword", "剣"], ["mallet", "槌"], ["bow", "弓"]], "B"],
	["people", "人数（自分とCPU）", [[2, "2人"], [3, "3人"], [4, "4人"]], "AB"],
	["rounds", "ラウンド数", [[1, "1回"], [3, "3回"]], "A"],
	["minutes", "1ラウンドの探索の時間", [[2, "2分"], [3, "3分"], [5, "5分"]], "A"],
	["explore", "1ラウンドの探索の時間", [[2.0, "2分"], [2.5, "2分半"], [3.0, "3分"]], "B"],
	["level", "CPUの強さ", [[0, "よわい"], [1, "ふつう"]], "AB"],
]

var options := { mode = "B", look = 0, arm = "sword", people = 4, rounds = 3, minutes = 3, explore = 2.0, level = 0 }

var _start: Button
var _keys: Label
var _about: Label
var _build: Label          ## 選んだキャラと武器の説明
var _lines := {}           ## キー → 行
var _was_pad := false


func _ready() -> void:
	var file := ConfigFile.new()
	if file.load(SAVE) == OK:
		for key: String in options:
			options[key] = file.get_value("match", key, options[key])
	add_text("次の試合", 28)
	body.add_theme_constant_override("separation", 8)
	body.custom_minimum_size.x = 700
	for row: Array in ROWS:
		_add_row(row[0], row[1], row[2])
		if row[0] == "mode":
			_about = add_text("", 16, DIM)
			_about.custom_minimum_size.y = 48
		elif row[0] == "arm":
			_build = add_text("", 16, GOLD)
	_keys = add_text("", 14, DIM)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	body.add_child(foot)
	_start = add_button("始める", _on_start, true)
	var back := add_button("街へ戻る", _on_left)
	for button: Button in [_start, back]:
		button.reparent(foot)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_start.size_flags_stretch_ratio = 2.5
	_refresh()


func _add_row(key: String, title: String, choices: Array) -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	body.add_child(line)
	_lines[key] = line
	var label := Label.new()
	label.text = title
	label.custom_minimum_size.x = 230
	line.add_child(label)
	var group := ButtonGroup.new()
	for choice: Array in choices:
		var button := Button.new()
		button.text = choice[1]
		button.toggle_mode = true
		if key == "look":
			button.icon = CharacterSprite.head(choice[0])
		button.button_group = group
		button.custom_minimum_size = Vector2(90, 42)
		button.button_pressed = options[key] == choice[0]
		button.pressed.connect(func() -> void:
			options[key] = choice[0]
			say(&"ok")
			_refresh())
		line.add_child(button)


## 選んだモードに合わせて、出す行と説明を替える
func _refresh() -> void:
	for row: Array in ROWS:
		_lines[row[0]].visible = (row[3] as String).contains(options.mode)
	_about.text = ABOUT[options.mode]
	_build.visible = options.mode == "B"
	var look: Dictionary = Arms.LOOKS[options.look]
	var arm: Dictionary = Arms.TYPES[StringName(options.arm)]
	_build.text = "%s（%s）　体力%d　速さ%d%%　跳躍%d%%\nスペシャル「%s」: %s\n%s: %s" % [look.name, look.job, look.hp, roundi(look.speed * 100), roundi(look.leap * 100), look.special, look.text, arm.name, arm.text]
	_write_keys()


func _on_left() -> void:
	_keep()
	hide()
	left.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and Buttons.is_back(event):
		get_viewport().set_input_as_handled()
		say(&"back")
		_on_left()


func open_lobby() -> void:
	open(_start)


func _process(_delta: float) -> void:
	if visible and _was_pad != Buttons.using_pad:
		_write_keys()


func _write_keys() -> void:
	_was_pad = Buttons.using_pad
	var b := func(action: StringName) -> String: return Buttons.label(action)
	if options.mode == "B":
		_keys.text = "武器 %s　スキル %s・%s　スペシャル %s\nジャンプ %s（空中でもう1回）　鎖 %s　ステップ %s　地図 %s　中断 %s　特別なアイテム %s" % [
			b.call(&"melee"), b.call(&"magic1"), b.call(&"magic2"), b.call(&"throw2"), b.call(&"jump"), b.call(&"hook"), b.call(&"dash"), b.call(&"map"), b.call(&"pause"), b.call(&"gift")]
		return
	_keys.text = "近接 %s　魔法 %s・%s　投擲 %s・%s　ジャンプ %s　鎖 %s　ステップ %s　地図 %s　中断 %s　特別なアイテム %s" % [
		b.call(&"melee"), b.call(&"magic1"), b.call(&"magic2"), b.call(&"throw1"), b.call(&"throw2"), b.call(&"jump"), b.call(&"hook"), b.call(&"dash"), b.call(&"map"), b.call(&"pause"), b.call(&"gift")]


func _keep() -> void:
	var file := ConfigFile.new()
	for key: String in options:
		file.set_value("match", key, options[key])
	file.save(SAVE)


func _on_start() -> void:
	_keep()
	var chosen := options.duplicate()
	if chosen.mode == "B":
		chosen.minutes = chosen.explore
		_start.text = "迷宮を準備中…"
		await get_tree().process_frame # 文字を出してから、重い準備に入る
		await get_tree().process_frame
		_start.text = "始める"
	hide()
	started.emit(chosen)
