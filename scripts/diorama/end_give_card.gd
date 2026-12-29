class_name EndGiveCard
extends FavorCard
## 貢献のEDの、吹き出しと、ほしいものを選ぶボタン。

var choices: Array = []
var chosen := 0


func _draw() -> void:
	for one: Array in lines:
		var show := smoothstep(one[0], one[0] + 0.14, time) * (1.0 - smoothstep(one[1] - 0.18, one[1], time))
		if show > 0.0:
			_bubble(one[2].call(), one[3], show)
	var up := smoothstep(ask, ask + 0.18, time) * (1.0 - smoothstep(say + 0.12, say + 0.3, time))
	if up > 0.0:
		var top := 720.0 - 118.0 * up
		var press := smoothstep(say - 0.12, say - 0.02, time)
		for i in choices.size():
			var on := i == chosen and time > pick
			var at := Rect2(640.0 - 145.0 * choices.size() + i * 290.0 + 10.0, top + (6.0 * press if on else 0.0), 270, 82)
			_paper(Rect2(at.position + Vector2(0, 7.0 - (6.0 * press if on else 0.0)), at.size), Color("a83e2c") if on else Color("8a7a70"), 26)
			_paper(at, PICK_RED if on else PAPER, 26, Color("fff3d8"), 5 if on else 0)
			_word(choices[i], at.get_center(), 29, Color.WHITE if on else INK)
	_draw_wipe()
