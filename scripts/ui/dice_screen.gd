class_name DiceScreen
extends TownScreen
## 井戸の底の、骸骨の王様とのサイコロ勝負。ルールは town/gamble.gd。
## 勝つたびに王様が脱ぐので、今どこまで勝っているかが、王様の姿で分かる。

enum Step { ASK, ROLLING, SHOWN, PRIZE }  ## 決めるのを待つ、振っている、目が出た、もらった物を見せる

const ROLL_TIME := 1.1
const SHOW_TIME := 1.0

var game := Gamble.new()
var look := 0

var _step := Step.ASK
var _time := 0.0
var _left := 0.0
var _mood := &"calm"
var _line := ""
var _table: Control
var _again: Button
var _out: Button
var _won := false
var _faces := [6, 1]
var _bare := 0          ## 絵の上で脱いでいる数
var _fly := 1.0         ## 脱げた物が、手元へ飛ぶ進み具合
var _got := {}


func _ready() -> void:
	game.random.randomize()


func open_table(profile: Locker, character: int) -> void:
	locker = profile
	look = character
	_step = Step.ASK
	_bare = 0
	_fly = 1.0
	_mood = &"laugh"
	_got = {}
	_faces = [6, 1]
	if Deeds.is_complete(locker.pieces):
		_line = "あの壁画、見たか。そうだ、海との賭けで国ごと負けた"
	elif locker.owned.has(&"skull"):
		_line = "わしの頭、似合っとるな。返せとは言わん。勝負しろ"
	else:
		_line = "ひまだ。わしの着ている物、全部賭けてやる"
	_build()


func can_close() -> bool:
	return _step in [Step.ASK, Step.PRIZE] and not game.playing


func _build() -> void:
	clear()
	body.custom_minimum_size.x = 960
	add_title("骸骨の王様")
	_table = picture(body, Vector2(960, 430), _draw_table)
	var note := add_text("大きい目が勝ち。同じ目なら自分の勝ち。負けると、この回に脱がせた物は全部取り返される", 15, DIM)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := add_row(16)
	_again = _button(row, _roll)
	_again.theme_type_variation = &"MainButton"
	_out = _button(row, _leave)
	_label_buttons()
	open(_again if not _again.disabled else _out)


func _button(row: HBoxContainer, pressed: Callable) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(420, 50)
	button.pressed.connect(pressed)
	row.add_child(button)
	return button


func _label_buttons() -> void:
	var waiting := _step in [Step.ASK, Step.PRIZE]
	if not waiting: # 目が出る前に、ボタンの文字で結果が分からないように
		_again.text = "…"
		_out.text = "…"
		_again.disabled = true
		_out.disabled = true
	elif game.playing:
		_again.text = "もう1勝負（勝てば %s）" % Wardrobe.TABLE[Gamble.PRIZES[mini(game.won, 4)]].name
		_again.disabled = not waiting or game.is_bare()
		_out.text = "やめて、脱がせた%dつをもらう" % game.won
		_out.disabled = not waiting
	else:
		_again.text = "勝負する　宝石%d" % Gamble.COST
		_again.disabled = not waiting or not Gamble.can_start(locker)
		_out.text = "帰る"
		_out.disabled = not waiting


func _refocus() -> void:
	_label_buttons()
	_choose_first(_again if not _again.disabled else _out)


func _roll() -> void:
	if not _step in [Step.ASK, Step.PRIZE]:
		return
	if not game.playing:
		if not game.start(locker):
			return
		_bare = 0
		_got = {}
	_won = game.roll()
	_step = Step.ROLLING
	_left = ROLL_TIME
	_mood = &"roll"
	_line = ""
	_label_buttons()
	sounded.emit(&"dice")


func _leave() -> void:
	if not game.playing:
		close()
		return
	_got = game.leave(locker)
	_step = Step.PRIZE
	_mood = &"shock"
	_line = "ま、待て。寒い。それは返せ"
	sounded.emit(&"win_round" if _got.items.size() + _bare >= 5 else &"flag")
	_build()


func _process(delta: float) -> void:
	if not visible or _table == null:
		return
	_time += delta
	_fly = minf(1.0, _fly + delta * 1.6)
	if _step == Step.ROLLING:
		_left -= delta
		_faces = [randi_range(1, 6), randi_range(1, 6)] if _left > 0.0 else [game.his, game.mine]
		if _left <= 0.0:
			_step = Step.SHOWN
			_left = SHOW_TIME
			_show_result()
	elif _step == Step.SHOWN:
		_left -= delta
		if _left <= 0.0:
			_step = Step.ASK
			_refocus()
	_table.queue_redraw()


func _show_result() -> void:
	if _won:
		_bare = game.won
		_fly = 0.0
		_mood = &"shock"
		_line = ["ぬっ。…マントぐらい、くれてやる", "か、冠はやめろ！", "鎧の下を見るな！", "腕が！ わしの腕が！", "頭まで取るやつがあるか！"][game.won - 1]
		sounded.emit(&"cloth" if game.won < 4 else &"rattle")
	else:
		_mood = &"laugh"
		_line = "はっはっは！ 全部返してもらうぞ" if _bare > 0 else "はっはっは！ 出直してこい"
		_bare = 0
		sounded.emit(&"flag_lost")
		sounded.emit(&"laugh")


# ---- 絵 ----

func _draw_table(on: CanvasItem) -> void:
	var font := ThemeDB.fallback_font
	on.draw_rect(Rect2(0, 0, 960, 430), Color("5a1f30"))
	for i in 16:
		on.draw_rect(Rect2(i * 60, 0, 30, 430), Color("6e2739"))
	on.draw_rect(Rect2(0, 372, 960, 58), Color("a87342"))
	on.draw_rect(Rect2(0, 372, 960, 6), Color("c99058"))
	for x: float in [40.0, 920.0]:
		on.draw_rect(Rect2(x - 6, 190, 12, 40), Color("e9e2cf"))
		Costume._oval(on, Color("ffd27a"), Vector2(x, 176 + sin(_time * 9.0 + x) * 1.5), Vector2(6, 13))
	KingArt.draw(on, Vector2(560, 384), 2.0, _bare, _mood, _time)
	draw_person(on, Vector2(170, 388), 1.9, look, locker.worn, _time)
	var shaking := _step == Step.ROLLING
	var lift := absf(sin(_time * 15.0)) * 34.0 if shaking else 0.0
	KingArt.die(on, Vector2(420, 338 - lift), 58.0, _faces[0], _time * 13.0 if shaking else 0.08, Color("e9e2cf"))
	KingArt.die(on, Vector2(310, 338 - lift * 0.8), 58.0, _faces[1], -_time * 12.0 if shaking else -0.06)
	if _step == Step.SHOWN or game.playing and _step == Step.ASK: # 勝った方のサイコロを光らせる
		on.draw_rect(Rect2((310 if _won else 420) - 36, 302, 72, 72), GOLD, false, 4.0)
	_draw_prizes(on, font)
	if _fly < 1.0 and _bare > 0 and _bare < 5: # 頭だけは飛ばずに、足元へ転がる
		var t := ease(_fly, 0.4)
		var at := Vector2(560, 200).lerp(Vector2(170, 200), t) + Vector2(0, -sin(t * PI) * 90.0)
		on.draw_set_transform(at, t * TAU, Vector2.ONE * 1.5)
		Costume.paint(on, Gamble.PRIZES[_bare - 1], _time)
		on.draw_set_transform(Vector2.ZERO)
	if _line != "":
		var wide := font.get_string_size(_line, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 36.0
		var left := minf(560.0 - wide / 2.0, 780.0 - wide)
		on.draw_rect(Rect2(left, 22, wide, 44), Color("f4f1e4"))
		on.draw_colored_polygon(PackedVector2Array([Vector2(540, 66), Vector2(566, 66), Vector2(556, 84)]), Color("f4f1e4"))
		on.draw_string(font, Vector2(left + 18, 51), _line, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("20282b"))
	if _step == Step.PRIZE:
		var parts := PackedStringArray()
		for item: StringName in _got.items:
			parts.append(Wardrobe.TABLE[item].name)
		var text := "手に入れた: %s" % "・".join(parts) if not parts.is_empty() else ""
		if _got.gems > 0:
			text += ("　" if text != "" else "") + "持っていた物は宝石%dになった" % _got.gems
		on.draw_rect(Rect2(0, 386, 960, 44), Color(0.03, 0.09, 0.1, 0.88))
		on.draw_string_outline(font, Vector2(0, 412), text, HORIZONTAL_ALIGNMENT_CENTER, 960, 20, 6, Color(0, 0, 0, 0.8))
		on.draw_string(font, Vector2(0, 412), text, HORIZONTAL_ALIGNMENT_CENTER, 960, 20, GOLD)


## 右に、脱がせる順番。脱がせた物は光り、次の物は枠がつく
func _draw_prizes(on: CanvasItem, font: Font) -> void:
	for i in Gamble.PRIZES.size():
		var item := Gamble.PRIZES[i]
		var box := Rect2(806, 14 + i * 71, 140, 65)
		var got := i < _bare
		on.draw_rect(box, Color(GOLD, 0.28) if got else Color(0, 0, 0, 0.35))
		if i == _bare and game.playing or i == 0 and _bare == 0:
			on.draw_rect(box, Color.WHITE, false, 2.5)
		var info: Dictionary = Wardrobe.TABLE[item]
		var middle: Vector2 = { &"head": Vector2(36, 44), &"body": Vector2(36, 16), &"back": Vector2(46, 18) }[info.place]
		on.draw_set_transform(box.position + middle, 0.0, Vector2.ONE * (0.62 if item != &"skull" else 0.8))
		if item == &"skull":
			on.draw_set_transform(box.position + Vector2(33, 28), 0.0, Vector2.ONE * 0.85)
		Costume.paint(on, item, _time)
		on.draw_set_transform(Vector2.ZERO)
		on.draw_string(font, box.position + Vector2(64, 30), (info.name as String).trim_prefix("王様の"), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GOLD if got else Color.WHITE)
		if locker.has(item): # もう持っている
			GemIcon.draw(on, box.position + Vector2(71, 47), 13.0)
			on.draw_string(font, box.position + Vector2(82, 52), str(info.spare), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, DIM)
