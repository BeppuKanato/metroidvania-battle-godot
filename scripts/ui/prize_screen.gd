class_name PrizeScreen
extends LifeScreen
## 大会の結果。順位と賞金を見せて、街へ戻る。


func open_prize(now: Life, game: Match, report: Dictionary) -> void:
	life = now
	clear()
	body.custom_minimum_size.x = 720
	add_text("優勝！" if report.place == 0 else "%d位" % (report.place + 1), 44, GOLD if report.place == 0 else Color.WHITE).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	picture(body, Vector2(720, 170), func(on: CanvasItem) -> void: _draw_people(on, game.ranking.map(func(b: Fighter) -> Array: return [b.look, b.points, b == game.me])))
	for line: Array in [["持って帰った宝 %d個" % report.treasures, report.pay[0]], ["%d位の賞金" % (report.place + 1), report.pay[1]], ["今の手持ち", life.money]]:
		picture(body, Vector2(720, 36), func(on: CanvasItem) -> void:
			var font := ThemeDB.fallback_font
			var total: bool = line[0] == "今の手持ち"
			on.draw_string(font, Vector2(150, 26), line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color.WHITE)
			FolkArt.purse(on, Vector2(500, 18), 28.0)
			on.draw_string(font, Vector2(522, 27), ("%d" if total else "+%d") % line[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 23, GOLD if total else Color("a8ecb0")))
	open(add_button("街へ", close, true))
	sounded.emit(&"win" if report.place == 0 else &"round_over")


func can_close() -> bool:
	return true


static func _draw_people(on: CanvasItem, people: Array) -> void:
	for i in people.size():
		var x := 150.0 + i * 140.0
		var tall := 62.0 - i * 17.0
		on.draw_rect(Rect2(x - 52, 166 - tall, 104, tall), [Color("f7cf6a"), Color("cfd6df"), Color("e0a86a"), Color("7d9a94")][i])
		draw_person(on, Vector2(x, 168 - tall), 1.0, people[i][0], {})
		on.draw_string(ThemeDB.fallback_font, Vector2(x - 52, 162), "%d点" % people[i][1], HORIZONTAL_ALIGNMENT_CENTER, 104, 16 if i < 3 else 13, Color("1b1408"))
