class_name ShopScreen
extends Screen
## ラウンドの合間の店。値段と効き目は battle/shop.gd にある。

signal left_shop
signal bought

var _game: Match


func open_shop(game: Match) -> void:
	_game = game
	_draw_wares("")


func _draw_wares(keep: String) -> void:
	clear()
	var me := _game.me
	add_text("%d位（+%d点）" % [_game.places.find(me) + 1, me.gain], 30)
	var order := _game.players.duplicate()
	order.sort_custom(func(a: Fighter, b: Fighter) -> bool: return a.points > b.points or a.points == b.points and a.id < b.id)
	add_text("　".join(order.map(func(b: Fighter) -> String: return "%s %d点" % [b.name, b.points])), 17, DIM)
	add_text("通貨 %d" % me.coins, 24, GOLD)
	var first: Button = null
	for w in Shop.wares(me):
		var level := "■".repeat(w.level) + "□".repeat(w.most - w.level)
		var price := str(w.price) if w.level < w.most else "最大"
		var button := add_button("%s  %s　　%s" % [w.name, level, w.text], _buy.bind(w.key))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.disabled = not w.can
		button.focus_mode = Control.FOCUS_NONE if button.disabled else Control.FOCUS_ALL
		var tag := Label.new()
		tag.text = price
		tag.add_theme_color_override("font_color", GOLD if w.can else DIM)
		tag.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
		button.add_child(tag)
		if w.can and (first == null or w.key == keep):
			first = button
	var next := "最終ラウンドへ（得点2倍）" if _game.round_now + 1 == _game.rounds else "第%dラウンドへ" % (_game.round_now + 1)
	var go := add_button(next, _leave, true)
	open(first if first else go)


func _buy(key: String) -> void:
	if Shop.buy(_game.me, key):
		bought.emit()
		_draw_wares(key)


func _leave() -> void:
	hide()
	left_shop.emit()
