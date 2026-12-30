class_name DinerCard
extends FavorCard
## 食堂の、吹き出しと、頼むものを選ぶボタンと、持っているお金。

const MENU := [["ごはん", 20], ["みんなにごちそう", 200]]
var orders: Array = []       ## [出る秒, 合わせる秒, 押す秒, 何番目か]
var shut := 0.0              ## 丸い幕を閉じる秒


func _draw() -> void:
	_draw_purse()
	for one: Array in lines:
		var show := smoothstep(one[0], one[0] + 0.12, time) * (1.0 - smoothstep(one[1] - 0.14, one[1], time))
		if show > 0.0:
			_bubble(one[2].call(), one[3], show)
	for one: Array in orders:
		var up := smoothstep(one[0], one[0] + 0.16, time) * (1.0 - smoothstep(one[2] + 0.12, one[2] + 0.28, time))
		if up > 0.0:
			_draw_menu(one, up)
	# 始めと終わりの、丸い幕
	var r := 1500.0
	if time < 0.7:
		r = 1500.0 * pow(clampf(time / 0.6, 0.0, 1.0), 1.7)
	elif time > shut:
		r = 1500.0 * pow(1.0 - clampf((time - shut) / 0.6, 0.0, 1.0), 1.7)
	if r < 1499.0:
		var c := Vector2(640, 400)
		for i in 48:
			var a := Vector2.from_angle(TAU * i / 48.0)
			var b := Vector2.from_angle(TAU * (i + 1) / 48.0)
			draw_colored_polygon(PackedVector2Array([c + a * r, c + b * r, c + b * 3000.0, c + a * 3000.0]), Color("3a2430"))


func _draw_menu(one: Array, up: float) -> void:
	var press := smoothstep(one[2] - 0.1, one[2] - 0.02, time) * (1.0 - smoothstep(one[2] + 0.05, one[2] + 0.12, time))
	var x := 640.0 - (300 + 430 + 24) / 2.0
	for i in 2:
		var wide: float = [300.0, 430.0][i]
		var on: bool = i == one[3] and time > one[1] or i == 0 and time <= one[1]
		var top := 720.0 - 118.0 * up + (6.0 * press if on else 0.0)
		var at := Rect2(x, top, wide, 82)
		_paper(Rect2(at.position + Vector2(0, 7.0 - (6.0 * press if on else 0.0)), at.size), Color("a83e2c") if on else Color("8a7a70"), 26)
		_paper(at, PICK_RED if on else PAPER, 26, Color("fff3d8"), 5 if on else 0)
		var text: String = MENU[i][0]
		var long := _wide(text, 30)
		_word(text, at.position + Vector2(34, 41), 30, Color.WHITE if on else INK, false)
		_coin(at.position + Vector2(34 + long + 34, 41), 16)
		_word(number(MENU[i][1]), at.position + Vector2(34 + long + 60, 41), 28, Color("fff3d8") if on else INK, false)
		if on and press < 0.5:
			var p := Vector2(at.get_center().x, at.position.y - 14 - 7 * absf(sin(time * 8.0)))
			draw_colored_polygon(PackedVector2Array([p + Vector2(-13, -18), p + Vector2(13, -18), p]), PICK_RED)
		x += wide + 24.0


func _draw_purse() -> void:
	var show := 0.0
	var hit := 0.0
	for one: Array in orders:
		show = maxf(show, smoothstep(one[0] - 0.1, one[0] + 0.12, time) * (1.0 - smoothstep(one[2] + 1.2, one[2] + 1.4, time)))
		hit = maxf(hit, float(time > one[2] + 0.05 and time < one[2] + 0.6))
	if show <= 0.0:
		return
	var y := 55.0 - 90.0 * (1.0 - show)
	_paper(Rect2(1060, y - 29, 194, 58), PAPER, 29)
	_coin(Vector2(1094, y), 19)
	_word(number(purse), Vector2(1176, y), 31, INK.lerp(PICK_RED, hit))
