class_name PlayCard
extends ReturnCard
## 遊べる街の、手前の表示。持っているお金、店の名前と決定ボタン、吹き出し、選ぶボタン、場面が替わる丸い幕。

const RED := Color("e0604c")

var money := 0
var money_beat := 0.0        ## お金が動いた直後だけ、赤くする
var place := ""              ## 近くの店の名前
var place_at := Vector2.ZERO
var enter := false           ## 今、入れる（決定が効く）か
var verb := ""               ## 「入る」「すわる」「話す」
var bubbles: Array = []      ## [画面の点, 言葉の行, 出方 0〜1]
var menu: Array = []         ## [言葉, 値段（-1なら無し）, 選べるか]
var cursor := 0
var menu_up := 0.0
var push := 0.0              ## 決定を押した直後の、へこみ
var iris := 1.0              ## 丸い幕。0=閉じている
var iris_at := Vector2(640, 400)
var wide_now := 1280.0
var help := 0.0              ## 操作の案内
var help_y := 642.0
var help_text := ""          ## 空なら、街を歩く操作
var purse := 1.0             ## お金の表示。0=隠れている


static func number(n: int) -> String:
	return "%d,%03d" % [n / 1000, n % 1000] if n >= 1000 else str(n)


func _draw() -> void:
	wide_now = get_viewport_rect().size.x # 横長の画面では、右端と真ん中がずれる
	if purse > 0.0:
		var top := -90.0 * (1.0 - purse)
		_paper(Rect2(wide_now - 218, 24 + top, 194, 56), PAPER, 28)
		_coin(Vector2(wide_now - 184, 52 + top), 18)
		_word(number(money), Vector2(wide_now - 104, 52 + top), 30, INK.lerp(RED, money_beat))
	for one: Array in bubbles:
		if one[2] > 0.0:
			var long := 0.0
			for text: String in one[1]:
				long = maxf(long, _wide(text, 27))
			var at: Vector2 = one[0]
			at.x = clampf(at.x, long / 2.0 + 50.0, wide_now - 50.0 - long / 2.0)
			at.y = clampf(at.y, 60.0 + 38.0 * one[1].size(), 640.0)
			_bubble(at, one[1], one[2])
	if place != "" or verb != "":
		_draw_place()
	if menu_up > 0.0:
		_draw_menu()
	if help > 0.0:
		var text := help_text if help_text != "" else "矢印キーで歩く　Shiftで走る　スペースで決定" if not Buttons.using_pad else "スティックで歩く　%sで走る　%sで決定" % [Buttons.label(&"dash"), Buttons.label(&"jump")]
		var wide := _wide(text, 24) + 60.0
		_paper(Rect2(wide_now / 2.0 - wide / 2.0, help_y + (720.0 - help_y) * (1.0 - help), wide, 52), Color(PAPER, 0.94), 26)
		_word(text, Vector2(wide_now / 2.0, help_y + 26 + (720.0 - help_y) * (1.0 - help)), 24, INK)
	if iris < 1.0:
		var r := 1500.0 * pow(maxf(iris, 0.0), 1.7)
		for i in 48:
			var a := Vector2.from_angle(TAU * i / 48.0)
			var b := Vector2.from_angle(TAU * (i + 1) / 48.0)
			draw_colored_polygon(PackedVector2Array([iris_at + a * r, iris_at + b * r, iris_at + b * 3200.0, iris_at + a * 3200.0]), Color("3a2430"))


## 店の名前。入れる所だけ、決定ボタンの名前を付ける
func _draw_place() -> void:
	var key := Buttons.label(&"jump")
	var text := place + ("　" if place != "" and verb != "" else "") + verb
	var long := _wide(text, 28)
	var tag := _wide(key, 20) + 24.0 if enter else 0.0
	var wide := long + 52.0 + (tag + 12.0 if enter else 0.0)
	var at := Vector2(clampf(place_at.x, wide / 2.0 + 20.0, wide_now - 20.0 - wide / 2.0), clampf(place_at.y, 60.0, 660.0))
	var box := Rect2(at - Vector2(wide / 2.0, 27), Vector2(wide, 54))
	_paper(Rect2(box.position + Vector2(2, 5), box.size), Color(0.2, 0.1, 0.2, 0.25), 27)
	_paper(box, PAPER, 27)
	var x := box.position.x + 26.0
	if enter:
		_paper(Rect2(x - 6.0, at.y - 16.0, tag, 32), RED, 10)
		_word(key, Vector2(x - 6.0 + tag / 2.0, at.y), 20, Color.WHITE)
		x += tag + 6.0
	_word(text, Vector2(x, at.y), 28, INK, false)


func _draw_menu() -> void:
	var sizes := []
	var whole := 0.0
	for one: Array in menu:
		var w := _wide(one[0], 30) + 68.0 + (62.0 + _wide(number(one[1]), 28) if one[1] >= 0 else 0.0)
		sizes.append(w)
		whole += w + 22.0
	var x := wide_now / 2.0 - (whole - 22.0) / 2.0
	for i in menu.size():
		var one: Array = menu[i]
		var on := i == cursor
		var press := push if on else 0.0
		var at := Rect2(x, 720.0 - 118.0 * menu_up + 6.0 * press, sizes[i], 82)
		var ink := Color.WHITE if on else INK
		if not one[2]:
			ink = Color("b8a8a0") if not on else Color("f3c4b8")
		_paper(Rect2(at.position + Vector2(0, 7.0 - 6.0 * press), at.size), Color("a83e2c") if on else Color("8a7a70"), 26)
		_paper(at, RED if on else PAPER, 26, Color("fff3d8"), 5 if on else 0)
		_word(one[0], at.position + Vector2(34, 41), 30, ink, false)
		if one[1] >= 0:
			var c := at.position.x + 34.0 + _wide(one[0], 30) + 32.0
			_coin(Vector2(c, at.position.y + 41), 16)
			_word(number(one[1]), Vector2(c + 26, at.position.y + 41), 28, ink, false)
		x += sizes[i] + 22.0
