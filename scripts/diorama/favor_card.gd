class_name FavorCard
extends ReturnCard
## お願いの場面の、吹き出しとボタンと、持っているお金。

const F := preload("res://scripts/diorama/favor_trial.gd")

var stage: Node3D


func _draw() -> void:
	_draw_purse()
	var show := smoothstep(F.ASK, F.ASK + 0.18, time) * (1.0 - smoothstep(F.SAY + 0.12, F.SAY + 0.3, time))
	if show > 0.0:
		_bubble(stage.on_screen(stage.kid.position + Vector3(0.0, 1.42, 0.2)) + Vector2(150, -34), ["橋をなおして、", "むこうの子と遊びたいんだ"], show)
		_draw_ask(show)
	var yell := time - F.JOY - 0.06
	if yell > 0.0 and yell < 1.15:
		var at: Vector2 = stage.on_screen(Vector3(-2.75, 2.55, 0.4)) + Vector2(20, -70)
		at.y = maxf(at.y, 78.0) # 画面の上に切れないように
		Shout.draw(self, "ほんとに！？", at, 84, yell, 1.15, Color("ff9a5c"))
	var tell := smoothstep(F.SHOUT + 0.35, F.SHOUT + 0.5, time) * (1.0 - smoothstep(F.WIPE - 0.35, F.WIPE - 0.15, time))
	if tell > 0.0:
		_bubble(stage.on_screen(stage.kid.position * Vector3(1, 0, 1) + Vector3(0.1, 1.75, 0.2)) + Vector2(20, -60), ["橋、なおるって！"], tell)
	_draw_wipe()


func _bubble(at: Vector2, lines: Array, show: float) -> void:
	var big := 27
	var wide := 0.0
	for one: String in lines:
		wide = maxf(wide, _wide(one, big))
	var box := Vector2(wide + 56, 34 + 38 * lines.size()) * (0.85 + 0.15 * show)
	var place := Rect2(at - box / 2.0 - Vector2(0, box.y / 2.0), box)
	_paper(Rect2(place.position + Vector2(3, 6), box), Color(0.2, 0.1, 0.2, 0.25 * show), 24)
	_paper(place, Color(PAPER, show), 24)
	var foot := Vector2(at.x - box.x * 0.22, place.end.y - 2)
	draw_colored_polygon(PackedVector2Array([foot + Vector2(-13, 0), foot + Vector2(15, 0), foot + Vector2(-16, 24)]), Color(PAPER, show))
	for i in lines.size():
		_word(lines[i], Vector2(place.get_center().x, place.position.y + 36 + 38 * i), big, Color(INK, show))


func _draw_ask(show: float) -> void:
	var top := 720.0 - 118.0 * show
	var press := smoothstep(F.SAY - 0.12, F.SAY - 0.02, time)
	# 「出すよ」。いくらかを、ボタンの中に書く
	var pick := smoothstep(F.PICK - 0.1, F.PICK, time)
	var a := Rect2(412, top + 6.0 * press, 300, 82)
	_paper(Rect2(a.position + Vector2(0, 7 - 6 * press), a.size), Color("a83e2c"), 26)
	_paper(a, PICK_RED, 26, Color("fff3d8"), int(5.0 * pick))
	_word("出すよ", a.position + Vector2(94, 41), 34, Color.WHITE)
	_coin(a.position + Vector2(190, 41), 17)
	_word("%d" % F.PRICE, a.position + Vector2(246, 41), 31, Color("fff3d8"))
	var b := Rect2(736, top, 170, 82)
	_paper(Rect2(b.position + Vector2(0, 7), b.size), Color("8a7a70"), 26)
	_paper(b, PAPER, 26)
	_word("また今度", b.get_center(), 26, INK)
	if pick > 0.0 and press < 1.0:
		var p := Vector2(a.get_center().x, a.position.y - 14 - 7 * absf(sin(time * 8.0)))
		draw_colored_polygon(PackedVector2Array([p + Vector2(-13, -18), p + Vector2(13, -18), p]), PICK_RED)


const PICK_RED := Color("e0604c")


func _draw_purse() -> void:
	var show := smoothstep(F.ASK - 0.1, F.ASK + 0.15, time) * (1.0 - smoothstep(F.STUN + 0.25, F.STUN + 0.45, time))
	if show <= 0.0:
		return
	var now: int = F.purse(time)
	var hit := 1.0 if time > F.SAY + 0.1 and time < F.SAY + 0.7 else 0.0
	_paper(Rect2(1060, 26 - 90 * (1.0 - show), 194, 58), PAPER, 29)
	_coin(Vector2(1094, 55 - 90 * (1.0 - show)), 19)
	_word("%d,%03d" % [now / 1000, now % 1000] if now >= 1000 else str(now), Vector2(1176, 55 - 90 * (1.0 - show)), 31, INK.lerp(PICK_RED, hit))


## 丸い幕。閉じて、つぎの夜にひらく
func _draw_wipe() -> void:
	var shut := smoothstep(F.WIPE, F.WIPE + 0.4, time) * (1.0 - smoothstep(F.NEXT - 0.1, F.NEXT + 0.45, time))
	if shut <= 0.0:
		return
	var r := 780.0 * (1.0 - shut)
	var c := Vector2(640, 360)
	var night := Color("2a2450")
	for i in 48: # 真ん中だけ、丸く残す
		var a := TAU * i / 48.0
		var b := TAU * (i + 1) / 48.0
		draw_colored_polygon(PackedVector2Array([c + Vector2.from_angle(a) * r, c + Vector2.from_angle(b) * r, c + Vector2.from_angle(b) * 1500.0, c + Vector2.from_angle(a) * 1500.0]), night)
	var word := smoothstep(F.WIPE + 0.35, F.WIPE + 0.45, time) * (1.0 - smoothstep(F.NEXT - 0.12, F.NEXT, time))
	if word > 0.0:
		_word("つぎの夜", c, 40, Color(Color("fff3d8"), word))
