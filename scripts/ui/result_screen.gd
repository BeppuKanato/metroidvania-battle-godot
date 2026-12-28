class_name ResultScreen
extends Screen
## 試合の結果。

signal again
signal quit
signal sounded(sound: StringName)


## report: 探索報酬の中身（Diary.settle）。
func open_result(game: Match, report := {}) -> void:
	clear()
	body.custom_minimum_size.x = 1000
	var place := game.ranking.find(game.me)
	add_text("優勝！" if place == 0 else "%d位。優勝は%s" % [place + 1, game.ranking[0].name], 36, GOLD if place == 0 else Color.WHITE)
	var table := GridContainer.new()
	table.columns = 6
	table.add_theme_constant_override("h_separation", 26)
	table.add_theme_constant_override("v_separation", 10)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 40)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(row)
	table.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(table)
	if not report.is_empty():
		var board := RewardBoard.new()
		board.setup(report)
		board.sounded.connect(func(sound: StringName) -> void: sounded.emit(sound))
		row.add_child(board)
	var hunt := game as Hunt
	for head: String in (["順位", "", "名前", "宝", "試合", "合計"] if hunt else ["順位", "", "名前", "得点", "倒した", "最後の技"]):
		_cell(table, head, DIM)
	for i in game.ranking.size():
		var b := game.ranking[i]
		var color := GOLD if b == game.me else Color.WHITE
		var names := "、".join(b.skills().map(func(s: StringName) -> String: return Skills.title(s, b.star(s))))
		var texts := [str(i + 1), b.name, str(b.points), str(b.kills), names if names else "なし"]
		if hunt:
			texts = [str(i + 1), b.name, "%d個" % b.treasures, "%d点" % b.won, "%d点" % b.points]
		for n in texts.size():
			if n == 1: # 名前の前に、キャラの顔
				var face := TextureRect.new()
				face.texture = CharacterSprite.head(FighterView.look_of(b))
				face.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
				table.add_child(face)
			_cell(table, texts[n], color)
	if hunt:
		var me := game.me
		var parts := PackedStringArray([Arms.LOOKS[me.look].name, hunt.label(me, me.hands[0], me.star(me.hands[0]))])
		for skill in me.skills().slice(1):
			parts.append(hunt.label(me, skill, me.star(skill)))
		for perk in me.perks:
			parts.append(Perks.TABLE[perk].name)
		add_text("自分のビルド: %s" % "・".join(parts), 16, DIM)
	var first := add_button("街へ戻る", _choose.bind(quit), true)
	add_button("すぐにもう1試合（新しい迷宮で）", _choose.bind(again))
	if place == 0:
		sounded.emit(&"win")
	open(first)


func _choose(what: Signal) -> void:
	hide()
	what.emit()


static func _cell(table: GridContainer, text: String, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	table.add_child(label)
