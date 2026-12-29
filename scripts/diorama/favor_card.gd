class_name FavorCard
extends ReturnCard
## お願いの場面の、吹き出しとボタンと、持っているお金。

## 秒と金額。場面が入れる
var ask := 0.0
var pick := 0.0
var say := 0.0
var hide := 0.0             ## 持っているお金を、しまう秒
var wipe := 0.0
var next := 0.0
var price := 0
var purse := 0
## 吹き出し。[出る秒, 消える秒, だれの上か（場所を返す関数）, 言葉]
var lines: Array = []


func _draw() -> void:
	_draw_purse()
	for one: Array in lines:
		var show := smoothstep(one[0], one[0] + 0.18, time) * (1.0 - smoothstep(one[1] - 0.18, one[1], time))
		if show > 0.0:
			_bubble(one[2].call(), one[3], show)
	var up := smoothstep(ask, ask + 0.18, time) * (1.0 - smoothstep(say + 0.12, say + 0.3, time))
	if up > 0.0:
		_draw_ask(up)
	_draw_wipe()


static func number(n: int) -> String:
	return "%d,%03d" % [n / 1000, n % 1000] if n >= 1000 else str(n)


func _draw_ask(show: float) -> void:
	var top := 720.0 - 118.0 * show
	var press := smoothstep(say - 0.12, say - 0.02, time)
	# 「出すよ」。いくらかを、ボタンの中に書く
	var on := smoothstep(pick - 0.1, pick, time)
	var a := Rect2(412, top + 6.0 * press, 300, 82)
	_paper(Rect2(a.position + Vector2(0, 7 - 6 * press), a.size), Color("a83e2c"), 26)
	_paper(a, PICK_RED, 26, Color("fff3d8"), int(5.0 * on))
	_word("出すよ", a.position + Vector2(94, 41), 34, Color.WHITE)
	_coin(a.position + Vector2(178 if price > 999 else 190, 41), 17)
	_word(number(price), a.position + Vector2(246, 41), 31, Color("fff3d8"))
	var b := Rect2(736, top, 170, 82)
	_paper(Rect2(b.position + Vector2(0, 7), b.size), Color("8a7a70"), 26)
	_paper(b, PAPER, 26)
	_word("また今度", b.get_center(), 26, INK)
	if on > 0.0 and press < 1.0:
		var p := Vector2(a.get_center().x, a.position.y - 14 - 7 * absf(sin(time * 8.0)))
		draw_colored_polygon(PackedVector2Array([p + Vector2(-13, -18), p + Vector2(13, -18), p]), PICK_RED)


const PICK_RED := Color("e0604c")


func _draw_purse() -> void:
	var show := smoothstep(ask - 0.1, ask + 0.15, time) * (1.0 - smoothstep(hide, hide + 0.2, time))
	if show <= 0.0:
		return
	var hit := 1.0 if time > say + 0.1 and time < say + 0.7 else 0.0
	_paper(Rect2(1060, 26 - 90 * (1.0 - show), 194, 58), PAPER, 29)
	_coin(Vector2(1094, 55 - 90 * (1.0 - show)), 19)
	_word(number(purse), Vector2(1176, 55 - 90 * (1.0 - show)), 31, INK.lerp(PICK_RED, hit))


## 丸い幕。閉じて、月が空をわたり、つぎの夜にひらく。言葉は使わず、鐘の音と月で伝える
func _draw_wipe() -> void:
	var shut := smoothstep(wipe, wipe + 0.4, time) * (1.0 - smoothstep(next - 0.1, next + 0.45, time))
	if shut <= 0.0:
		return
	var r := 780.0 * (1.0 - shut)
	var c := Vector2(640, 360)
	var u := clampf((time - wipe - 0.3) / (next - wipe - 0.4), 0.0, 1.0)
	var night := Color("2a2450").lerp(Color("4a3a72"), sin(u * PI) * 0.6)
	for i in 48: # 真ん中だけ、丸く残す
		var a := TAU * i / 48.0
		var b := TAU * (i + 1) / 48.0
		draw_colored_polygon(PackedVector2Array([c + Vector2.from_angle(a) * r, c + Vector2.from_angle(b) * r, c + Vector2.from_angle(b) * 1500.0, c + Vector2.from_angle(a) * 1500.0]), night)
	var on := smoothstep(wipe + 0.3, wipe + 0.42, time) * (1.0 - smoothstep(next - 0.14, next - 0.02, time))
	if on > 0.0:
		for i in 26:
			var p := Vector2(90 + 1100 * fposmod(i * 0.618, 1.0), 60 + 470 * fposmod(i * i * 0.271, 1.0))
			_star(p, 5.0 + 4.0 * absf(sin(time * 4.0 + i)), Color(Color("fff3d0"), 0.8 * on))
		var a := PI + PI * lerpf(0.08, 0.92, u)
		var moon := Vector2(640, 560) + Vector2(cos(a) * 470, sin(a) * 330)
		draw_circle(moon, 74, Color(Color("ffe9b0"), 0.18 * on), true, -1, true)
		draw_circle(moon, 52, Color(Color("fff0c0"), on), true, -1, true)
		draw_circle(moon + Vector2(20, -10), 44, Color(night, on), true, -1, true)
