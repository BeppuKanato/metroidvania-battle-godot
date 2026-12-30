class_name GuildCard
extends ReturnCard
## ギルドの換金の、値札・稼ぎの数・今日の結果の紙。見た目は ReturnCard と同じで、中身は本当に持ち帰った物（PlayGuild）から描く。

var desk: PlayGuild


func _draw() -> void:
	if desk == null:
		return
	if desk.state < PlayGuild.RESULT:
		_draw_desk()
	else:
		_draw_paper()


func _key(at: Vector2, color := PICK) -> void:
	var key := Buttons.label(&"jump")
	var wide := _wide(key, 20) + 24.0
	_paper(Rect2(at - Vector2(wide / 2.0, 16), Vector2(wide, 32)), color, 10)
	_word(key, at, 20, Color.WHITE)


func _draw_desk() -> void:
	var many := desk.loot.size()
	for i in many:
		var one := desk.loot[i]
		if one.age < 0.34 or one.gone > 0.0:
			continue
		var at: Vector2 = one.tag + Vector2(0, 14 * exp(-(one.age - 0.34) * 10.0))
		var on := desk.state == PlayGuild.CHOOSE and desk.cursor == i
		if one.keep:
			_paper(Rect2(at + Vector2(-46, -19), Vector2(92, 38)), GREEN, 12, INK, 4 if on else 0)
			_word("部屋へ", at, 20, Color.WHITE)
		else:
			_paper(Rect2(at + Vector2(-42, -19), Vector2(84, 38)), PAPER, 12, PICK if on else Color("d9c4a6"), 4 if on else 2)
			_coin(at + Vector2(-23, 0), 10)
			_word(str(one.worth), at + Vector2(12, 0), 20, INK)
		if on:
			var p := at + Vector2(0, -158 - 8 * absf(sin(desk.clock * 6.0)))
			draw_colored_polygon(PackedVector2Array([p + Vector2(-13, -20), p + Vector2(13, -20), p]), PICK)
			_key(at + Vector2(0, 42))
	var show := desk.ask
	if show > 0.0:
		_bubble(Vector2(clerk_at.x + 40, maxf(clerk_at.y, 92)), ["部屋に飾るのは、どれにする？"] if many > 0 else ["コインだけでも、りっぱな稼ぎだよ"], show)
		var at := Vector2(size.x / 2.0, 720 - 128 * show + 52)
		var on := desk.cursor == many
		var wide := 330.0
		_paper(Rect2(at + Vector2(-wide / 2.0, -34 + 6), Vector2(wide, 72)), Color("a83e2c") if on else Color("8a7a70"), 22)
		_paper(Rect2(at + Vector2(-wide / 2.0, -36), Vector2(wide, 72)), PICK if on else PAPER, 22, Color("fff3d8"), 5 if on else 0)
		_word("換金する", at + Vector2(-46, 0), 29, Color.WHITE if on else INK)
		_coin(at + Vector2(50, 0), 14)
		_word(str(desk.worth()), at + Vector2(98, 0), 27, Color.WHITE if on else INK)
	if desk.state == PlayGuild.SELL and desk.since > 0.3:
		var beat := exp(-desk.beat * 7.0)
		var big := int(62 + 20 * beat)
		var text := str(int(desk.paid))
		var p := Vector2(stack_at.x + 26 - _wide(text, big) / 2.0, 150)
		_coin(p + Vector2(-34, -big * 0.36), 26)
		draw_string_outline(_font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, 16, INK)
		draw_string(_font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, GOLD)


func _draw_paper() -> void:
	var since := desk.since
	var slide := 1.0 - exp(-since * 9.0) * cos(since * 9.0)
	var x := size.x - 566 * slide
	_paper(Rect2(x + 5, 68, 520, 584), Color(0.3, 0.2, 0.2, 0.28), 30)
	_paper(Rect2(x, 60, 520, 584), PAPER, 30, Color("d9c4a6"), 3)
	var mid := x + 260
	_word("今日の稼ぎ", Vector2(mid, 108), 25, INK)
	var count := int(desk.sum * smoothstep(0.25, 1.0, since))
	var big := int(92 + 26 * exp(-maxf(0.0, since - 1.0) * 9.0) * float(since > 1.0))
	var w := _wide(str(count), big)
	_coin(Vector2(mid - w / 2.0 - 26, 188), 32)
	_word(str(count), Vector2(mid + 22, 188), big, PICK)
	if since > 1.0:
		var f := smoothstep(1.0, 1.25, since)
		var from_loot: int = desk.sum - PlayState.haul.coins
		_word("宝 %d　　賞金とコイン %d" % [from_loot, PlayState.haul.coins], Vector2(mid, 242), 20, Color(SOFT, f))
	draw_line(Vector2(x + 46, 262), Vector2(x + 474, 262), Color("eadcc4"), 3)
	if since > 1.25: # いちばんの活躍
		var t := since - 1.25
		var pop := 1.0 + 0.8 * exp(-t * 11.0) * cos(t * 14.0)
		_word("今日いちばんの活躍", Vector2(mid, 288), 21, SOFT)
		var c := Vector2(mid, 390)
		for i in 12:
			var a := TAU * i / 12.0 + desk.clock * 0.5
			draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a) * 80 * pop, c + Vector2.from_angle(a + 0.24) * 80 * pop]), Color("ffe9b0"))
		draw_circle(c, 55 * pop, Color("d99a3e"), true, -1, true)
		draw_circle(c, 48 * pop, Color("f6c945"), true, -1, true)
		_star(c, 34 * pop, Color("fff6d8"))
		_word(PlayState.haul.feat, Vector2(mid, 490), 33, INK)
	if since > 2.1:
		var f := smoothstep(2.1, 2.4, since)
		var kept := desk.loot.filter(func(o: Dictionary) -> bool: return o.keep)
		var left := x + 46
		if not kept.is_empty():
			var text: String = "%sを部屋に飾る" % kept[0].name if kept.size() == 1 else "宝を%dつ 部屋に飾る" % kept.size()
			_paper(Rect2(left, 534, 268, 52), Color(Color("e3f0e6"), f), 18)
			_word(text, Vector2(left + 134, 560), 21, Color(Color("3f7a62"), f))
			left += 284
		if PlayState.haul.place > 0:
			_paper(Rect2(left, 534, 144, 52), Color(Color("f6ead6"), f), 18)
			_word("4人中 %d位" % PlayState.haul.place, Vector2(left + 72, 560), 20, Color(SOFT.darkened(0.15), f))
		if desk.done():
			_key(Vector2(mid - 46, 616))
			_word("街へ", Vector2(mid + 36, 616), 24, INK)
