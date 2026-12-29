class_name PokerScreen
extends LifeScreen
## カジノのポーカー。ルールは life/poker.gd。お金を借りる・返すのも、ここ。
## 借りるほど、カジノの人の言い方が変わる。限度まで借りて、さらに借りると破産のEDになる。

signal ended(kind: StringName)

const FLIP := 0.42  ## 勝負のとき、相手の札を1枚ずつめくる間

var game := Poker.new()

var _table: Control
var _cards: Array[Button] = []
var _row: HBoxContainer
var _say: Label
var _marked := {}      ## 取り替える札の場所
var _shown := 5        ## めくった相手の札の数
var _wait := 0.0
var _counted := true   ## 今の勝負を、お金に反映したか


func _ready() -> void:
	game.random.randomize()


func open_table(now: Life) -> void:
	life = now
	clear()
	body.custom_minimum_size.x = 980
	body.add_theme_constant_override("separation", 8)
	add_title("カジノ")
	_table = picture(body, Vector2(980, 262), _draw_table)
	_say = add_text("", 20)
	_say.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_say.custom_minimum_size.y = 58
	var hand := add_row(14)
	_cards.clear()
	for i in 5:
		_cards.append(_card_button(i))
		hand.add_child(_cards[i])
	_row = add_row(12)
	_row.custom_minimum_size.y = 52
	game.mine.clear()
	game.his.clear()
	game.step = Poker.Step.DONE
	game.mood = &"calm"
	_counted = true
	_ask(_greeting())


func can_close() -> bool:
	return game.step == Poker.Step.DONE and _counted


func _process(delta: float) -> void:
	if not visible or _table == null:
		return
	_table.queue_redraw()
	if _counted or game.step != Poker.Step.DONE:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	if _shown < 5 and game.folded == &"":
		_shown += 1
		_wait = FLIP + (0.5 if _shown == 4 else 0.0) # 最後の1枚の前で、少しためる
		sounded.emit(&"cloth")
		return
	_settle()


# ---- 場面ごとのボタン ----

func _set_choices(list: Array) -> void:
	for child in _row.get_children():
		_row.remove_child(child)
		child.queue_free()
	var first: Button = null
	for one: Array in list: # [文字, 押したとき, 使えるか]
		var button := Button.new()
		button.text = one[0]
		button.custom_minimum_size = Vector2(180, 50)
		button.disabled = not one[2]
		button.focus_mode = Control.FOCUS_NONE if button.disabled else Control.FOCUS_ALL
		button.pressed.connect(say.bind(&"ok"))
		button.pressed.connect(one[1])
		_row.add_child(button)
		if first == null and not button.disabled:
			first = button
	for card in _cards:
		card.focus_mode = Control.FOCUS_ALL if game.step == Poker.Step.SWAP else Control.FOCUS_NONE
		card.queue_redraw()
	if first:
		open(_cards[0] if game.step == Poker.Step.SWAP else first)


func _greeting() -> String:
	if life.debt >= Life.LOAN_MOST:
		return "……今日は、返しに来てくれたんだよね？"
	if life.debt > 0:
		return "やあ、おかえり。貸した分、忘れてないからね"
	return "いらっしゃい！ 5枚配って、1回だけ取り替え。役の強い方が勝ちだよ"


func _ask(line: String) -> void:
	_say.text = line
	var left := Life.HANDS - life.hands
	var choices := []
	if life.is_broke():
		if life.can_borrow():
			choices.append(["%d借りる" % Life.LOAN, _borrow, true])
		else:
			_say.text = "これ以上は、さすがに貸せないなあ。\nそれでもって言うなら……台所で皿洗いの人を探してるんだけど"
			choices.append(["それでも借りる", _end, true])
	elif left <= 0:
		_say.text = line + "\n今日はもう店じまい。また次の大会のあとにね"
	else:
		for stake: int in Poker.STAKES:
			choices.append(["%d賭ける" % stake, _begin.bind(stake), life.money >= stake])
	if life.debt > 0 and life.money > 0:
		choices.append(["借金を%d返す" % mini(life.debt, mini(life.money, Life.LOAN)), _repay, true])
	choices.append(["街へ戻る", close, true])
	_set_choices(choices)


func _begin(stake: int) -> void:
	if not game.begin(stake, life.money):
		return
	_marked.clear()
	_shown = 0
	_counted = false
	sounded.emit(&"cloth")
	_say.text = "取り替える札を選んでね。そのままでもいいよ"
	_set_choices([["この札でいく", _swap, true]])


func _swap() -> void:
	game.swap(_marked.keys())
	_marked.clear()
	sounded.emit(&"cloth")
	_say.text = "こっちは%s。さあ、どうする？" % ("%d枚取り替えた" % game.his_swaps if game.his_swaps else "取り替えなかった")
	_set_choices([
		["このまま勝負", _check, true],
		["%d上乗せする" % game.raise_size() if game.can_raise() else "上乗せできない", _raise, game.can_raise()],
		["降りる　−%d" % game.paid, _fold, true]])


func _check() -> void:
	game.check()
	if game.step == Poker.Step.ANSWER:
		sounded.emit(&"danger")
		_say.text = "ふふ。じゃあ、%d上乗せしようかな" % game.raise_size()
		_set_choices([["受ける　あと%d" % game.raise_size(), _accept, true], ["降りる　−%d" % game.paid, _fold, true]])
	else:
		_open_cards("いくよ……")


func _raise() -> void:
	game.raise()
	_open_cards("受けて立つ！" if game.folded == &"" else "むむ……やめておく")


func _accept() -> void:
	game.accept()
	_open_cards("いくよ……")


func _fold() -> void:
	game.fold()
	_open_cards("おや、いいのかい？")


func _open_cards(line: String) -> void:
	_say.text = line
	_wait = 0.7
	_set_choices([])


## 結果を手持ちに反映する
func _settle() -> void:
	_counted = true
	life.money += game.change
	life.note_hand(game.change)
	var line := ""
	if game.folded == &"":
		line = "君は%s、こっちは%s。" % [Poker.title(game.mine), Poker.title(game.his)]
	if game.change > 0:
		sounded.emit(&"buy" if game.change < 90 else &"deed")
		line += "%dの勝ち！" % game.change
		game.mood = &"worry"
	elif game.change < 0:
		sounded.emit(&"no" if game.change > -90 else &"treasure_lost")
		line += "%dの負け" % -game.change
		game.mood = &"glad"
	else:
		line += "引き分け。お金は戻るよ"
	for part in get_children(): # 見出しの手持ちを描き直す
		part.propagate_call(&"queue_redraw")
	_ask(line)


func _borrow() -> void:
	life.borrow()
	sounded.emit(&"coin")
	propagate_call(&"queue_redraw")
	_ask(["はい、100。勝って返してくれればいいからね", "また100。……顔、覚えたよ", "これが最後の100。本当に、最後だからね"][clampi(life.debt / Life.LOAN - 1, 0, 2)])


func _repay() -> void:
	life.repay()
	sounded.emit(&"buy")
	propagate_call(&"queue_redraw")
	_ask("たしかに。これで貸し借りなし！" if life.debt == 0 else "たしかに。残りは%dだね" % life.debt)


func _end() -> void:
	hide()
	ended.emit(&"ruin")


# ---- 絵 ----

func _card_button(i: int) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(112, 156)
	button.pressed.connect(func() -> void:
		if game.step != Poker.Step.SWAP:
			return
		if _marked.has(i):
			_marked.erase(i)
		else:
			_marked[i] = true
		say(&"cursor")
		button.queue_redraw())
	button.draw.connect(func() -> void:
		if i < game.mine.size():
			var down := _marked.has(i)
			draw_card(button, game.mine[i], Rect2(6, 22 if down else 6, 100, 144 if not down else 128), true)
			if down:
				button.draw_rect(Rect2(6, 22, 100, 128), Color(0.03, 0.09, 0.1, 0.55))
				button.draw_string(ThemeDB.fallback_font, Vector2(0, 16), "取り替える", HORIZONTAL_ALIGNMENT_CENTER, 112, 14, GOLD)
			if button.has_focus():
				button.draw_rect(Rect2(3, 3, 106, 150), GOLD, false, 4.0))
	return button


func _draw_table(on: CanvasItem) -> void:
	var time := Time.get_ticks_msec() / 1000.0
	on.draw_rect(Rect2(0, 0, 980, 262), Color("5b2a44"))
	for i in 14:
		on.draw_rect(Rect2(i * 70, 0, 35, 262), Color("6b3350"))
	FolkArt.draw(on, Vector2(170, 232), 2.5, &"dealer", 1.0, game.mood, time)
	Costume._oval(on, Color("2f7d5b"), Vector2(490, 292), Vector2(560, 88))
	for i in game.his.size():
		draw_card(on, game.his[i], Rect2(350 + i * 98, 44, 88, 126), i < _shown and game.folded == &"")
	if game.stake > 0 and not _counted: # 場に出ているお金
		var pot := game.paid * 2 if game.folded == &"" and game.step == Poker.Step.DONE else game.paid + game.stake + (game.raise_size() if game.step == Poker.Step.ANSWER else 0)
		FolkArt.purse(on, Vector2(866, 224), 42.0)
		on.draw_string(ThemeDB.fallback_font, Vector2(894, 234), str(pot), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, GOLD)
	for i in Life.HANDS - life.hands: # 今日あと何回できるか
		on.draw_circle(Vector2(364 + i * 22, 226), 7.0, Color("f7cf6a"))


static func draw_card(on: CanvasItem, card: int, box: Rect2, front: bool) -> void:
	on.draw_rect(box, Color("fbf7ee"))
	if not front:
		on.draw_rect(box.grow(-6), Color("c9566f"))
		for i in 3:
			on.draw_circle(box.position + Vector2(box.size.x / 2.0, box.size.y * (i + 1) / 4.0), 9.0, Color("f0c3cc"))
		return
	var n := Poker.number(card)
	var suit := Poker.suit(card)
	var text: String = { 11: "J", 12: "Q", 13: "K", 14: "A" }.get(n, str(n))
	on.draw_string(ThemeDB.fallback_font, box.position + Vector2(9, 32), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, suit_color(suit))
	draw_suit(on, suit, box.position + Vector2(box.size.x / 2.0, box.size.y * 0.62), box.size.x * 0.5)


static func suit_color(suit: int) -> Color:
	return Color("d9455f") if suit < 2 else Color("2f3550")


## 0ハート 1ダイヤ 2スペード 3クラブ
static func draw_suit(on: CanvasItem, suit: int, at: Vector2, size: float) -> void:
	var s := size / 2.0
	var color := suit_color(suit)
	match suit:
		0:
			for x: float in [-0.45, 0.45]:
				on.draw_circle(at + Vector2(x, -0.3) * s, 0.5 * s, color)
			Costume._poly(on, color, [at.x - 0.91 * s, at.y - 0.1 * s, at.x + 0.91 * s, at.y - 0.1 * s, at.x, at.y + 0.95 * s])
		1: Costume._poly(on, color, [at.x, at.y - s, at.x + 0.72 * s, at.y, at.x, at.y + s, at.x - 0.72 * s, at.y])
		2:
			for x: float in [-0.43, 0.43]:
				on.draw_circle(at + Vector2(x, 0.25) * s, 0.47 * s, color)
			Costume._poly(on, color, [at.x - 0.87 * s, at.y + 0.1 * s, at.x + 0.87 * s, at.y + 0.1 * s, at.x, at.y - s])
			Costume._poly(on, color, [at.x, at.y + 0.2 * s, at.x + 0.32 * s, at.y + s, at.x - 0.32 * s, at.y + s])
		3:
			for p: Vector2 in [Vector2(0, -0.45), Vector2(-0.48, 0.2), Vector2(0.48, 0.2)]:
				on.draw_circle(at + p * s, 0.45 * s, color)
			Costume._poly(on, color, [at.x, at.y - 0.1 * s, at.x + 0.32 * s, at.y + s, at.x - 0.32 * s, at.y + s])
