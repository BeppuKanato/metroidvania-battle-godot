class_name ResultScreen
extends Screen
## 試合の結果。

signal again
signal quit


func open_result(game: Match) -> void:
	clear()
	var place := game.ranking.find(game.me)
	add_text("優勝！" if place == 0 else "%d位。優勝は%s" % [place + 1, game.ranking[0].name], 36, GOLD if place == 0 else Color.WHITE)
	var table := GridContainer.new()
	table.columns = 5
	table.add_theme_constant_override("h_separation", 26)
	table.add_theme_constant_override("v_separation", 10)
	body.add_child(table)
	var hunt := game as Hunt
	for head: String in (["順位", "名前", "宝", "決戦", "合計"] if hunt else ["順位", "名前", "得点", "倒した", "最後の技"]):
		_cell(table, head, DIM)
	for i in game.ranking.size():
		var b := game.ranking[i]
		var color := GOLD if b == game.me else Color.WHITE
		var names := "、".join(b.skills().map(func(s: StringName) -> String: return Skills.title(s, b.star(s))))
		var texts := [str(i + 1), b.name, str(b.points), str(b.kills), names if names else "なし"]
		if hunt:
			texts = [str(i + 1), b.name, "%d個" % b.treasures, "%d位 +%d点" % [game.places.find(b) + 1, b.gain], "%d点" % b.points]
		for text: String in texts:
			_cell(table, text, color)
	if hunt:
		add_text("自分のビルド: %s・%s・%s　かけら%d個　倒した人数%d" % [Arms.LOOKS[game.me.look].name, hunt.label(game.me, game.me.hands[0], game.me.star(game.me.hands[0])), hunt.label(game.me, game.me.hands[1], game.me.star(game.me.hands[1])) if game.me.hands[1] else "魔法なし", game.me.shards.values().reduce(func(p: int, q: int) -> int: return p + q), game.me.kills], 16, DIM)
	var first := add_button("もう一度（新しい迷宮で）", _choose.bind(again), true)
	add_button("設定に戻る", _choose.bind(quit))
	open(first)


func _choose(what: Signal) -> void:
	hide()
	what.emit()


static func _cell(table: GridContainer, text: String, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	table.add_child(label)
