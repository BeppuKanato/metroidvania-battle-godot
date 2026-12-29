class_name HuntShop
extends Screen
## モードBの店。次の試合のルールを見て、パッシブを買う。時間が来たら自動で出る。値段と効き目は vendor.gd と perks.gd。

signal left_shop
signal bought

var _game: Hunt
var _left := 0.0
var _clock: Label
var _go: Button


func open_shop(game: Hunt) -> void:
	_game = game
	_left = Vendor.SECONDS
	body.custom_minimum_size.x = 860
	_build(-1)


func _process(delta: float) -> void:
	if not visible or _game == null:
		return
	_left -= delta
	_clock.text = "%d" % ceili(maxf(0.0, _left))
	_clock.add_theme_color_override("font_color", Color("ff9a76") if _left < 6.0 else Color.WHITE)
	if _left <= 0.0:
		_leave()


## keep: 買った後も、同じ場所の近くを選んだままにする
func _build(keep: int) -> void:
	clear()
	var me := _game.me
	var opening := _game.round_now == 1 and _game._opening
	var number := 1 if opening else _game.round_now + 1
	var rule: Dictionary = Contest.RULES[_game.next_rule()]

	var top := _row(18)
	top.add_child(_picture(Vector2(74, 74), func(on: CanvasItem) -> void: ContestIcon.draw(on, _game.next_rule(), Vector2(37, 37), 60.0, rule.color)))
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(words)
	_label(words, ("ラウンド%dの最後は「%s」" % [number, rule.name]) if _game.rounds > 1 else "今日の大会の種目は「%s」" % rule.name, 26, rule.color.lightened(0.3))
	_label(words, "%s。%s%s" % [rule.text, rule.tip, "。最後なので点が2倍" if number == _game.rounds and _game.rounds > 1 else ""], 17, Color.WHITE)
	_clock = _label(top, "", 40, Color.WHITE)
	_clock.custom_minimum_size.x = 60

	if not opening: # 今の順位。宝の数と、試合でもらった点
		body.add_child(_picture(Vector2(860, 40), _draw_scores))

	var cards := _row(16)
	var first: Control = null
	for i in me.offers.size():
		var perk := me.offers[i]
		var card := PerkCard.new()
		card.setup(perk, Vendor.price(me), Vendor.can_buy(me, i), Perks.fits(me, perk) if perk != &"" else 0, perk in Vendor.FOR_RULE[_game.next_rule()])
		card.pressed.connect(_buy.bind(i))
		cards.add_child(card)
		if not card.disabled and (first == null or i <= keep):
			first = card

	body.add_child(_picture(Vector2(860, 48), _draw_purse))
	var foot := _row(16)
	var again := Button.new()
	again.text = "3つとも引き直す　コイン%d" % Vendor.REROLL
	again.custom_minimum_size = Vector2(300, 48)
	again.disabled = me.coins < Vendor.REROLL or me.perks.size() >= Vendor.LIMIT
	again.focus_mode = Control.FOCUS_NONE if again.disabled else Control.FOCUS_ALL
	again.pressed.connect(_reroll)
	foot.add_child(again)
	_go = Button.new()
	_go.text = "探索へ"
	_go.theme_type_variation = &"MainButton"
	_go.custom_minimum_size = Vector2(300, 48)
	_go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_go.pressed.connect(say.bind(&"ok"))
	_go.pressed.connect(_leave)
	foot.add_child(_go)
	open(first if first else _go)


func _buy(i: int) -> void:
	if Vendor.buy(_game, _game.me, i):
		bought.emit()
		_build(i)


func _reroll() -> void:
	if Vendor.reroll(_game.me):
		bought.emit()
		_build(-1)


func _leave() -> void:
	if not visible:
		return
	hide()
	left_shop.emit()


# ---- 部品 ----

func _row(gap: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", gap)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(row)
	return row


func _label(parent: Control, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _picture(area: Vector2, draw_it: Callable) -> Control:
	var c := Control.new()
	c.custom_minimum_size = area
	c.draw.connect(func() -> void: draw_it.call(c))
	return c


func _draw_scores(on: CanvasItem) -> void:
	var font := ThemeDB.fallback_font
	var order := _game.players.duplicate()
	order.sort_custom(func(a: Fighter, b: Fighter) -> bool: return a.points > b.points or a.points == b.points and a.id < b.id)
	var wide := 860.0 / order.size()
	for i in order.size():
		var b: Fighter = order[i]
		var at := Vector2(i * wide + 20, 20)
		PeopleBar.draw_face(on, at, 30.0, FighterView.look_of(b), false, b.worn)
		if b == _game.me:
			on.draw_arc(at, 19.0, 0, TAU, 28, Color.WHITE, 2.0)
		on.draw_string(font, at + Vector2(24, 8), "%d点" % b.points, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, GOLD if i == 0 else Color.WHITE)
		TreasureIcon.draw(on, at + Vector2(92, 0), 20.0)
		on.draw_string(font, at + Vector2(106, 6), str(b.treasures), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, DIM)
		if b.gain > 0:
			on.draw_string(font, at + Vector2(130, 6), "試合+%d" % b.gain, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("8fff9a"))


func _draw_purse(on: CanvasItem) -> void:
	var me := _game.me
	var font := ThemeDB.fallback_font
	on.draw_circle(Vector2(16, 24), 13.0, Color("f7cf6a"))
	on.draw_circle(Vector2(16, 24), 7.5, Color("b8842a"))
	on.draw_string(font, Vector2(38, 34), str(me.coins), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, GOLD)
	on.draw_string(font, Vector2(470, 30), "持っているパッシブ", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, DIM)
	for i in Vendor.LIMIT:
		BuildBar.draw_slot(on, Vector2(640 + i * 48, 24), me.perks[i] if i < me.perks.size() else &"")
