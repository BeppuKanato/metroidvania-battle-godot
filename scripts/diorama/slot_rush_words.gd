class_name SlotRushWords
extends SlotWords
## 「進撃」の文字。上の枚数と、「進撃！」「○連勝！」。光る塗りは「撃破！」と同じ。

const R := preload("res://scripts/diorama/slot_rush.gd")


func _ready() -> void:
	super._ready()
	_shine.set_shader_parameter("top", 28.0 if count else 110.0)
	_shine.set_shader_parameter("tall", 80.0 if count else 190.0)


func show_at(now: float) -> void:
	time = now
	_shine.set_shader_parameter("time", now)
	_shine.set_shader_parameter("rainbow", smoothstep(8.0, 8.3, now) if count else 1.0)
	queue_redraw()


func _draw() -> void:
	if count:
		_draw_bank()
		return
	Shout.draw(self, "進撃！", Vector2(640, 215), 210, time - 0.12, 1.15, FILL, EDGE, INK, LINE)
	_sparks(time - 0.4 if time < 1.2 else -1.0, Rect2(330, 100, 620, 220), 7, 0)
	Shout.draw(self, "ダンジョン制覇！", Vector2(640, 225), 142, time - R.WHOLE, 1.6, FILL, EDGE, INK, LINE)
	if time > R.WHOLE + 0.3 and time < R.WHOLE + 1.5:
		_sparks(time - R.WHOLE, Rect2(120, 130, 1040, 190), 14, 2)
	for i in 2:
		var t: float = time - R.STAGES[i + 1][0] - 0.02
		Shout.draw(self, "%d連勝！" % R.STAGES[i + 1][1], Vector2(640, 215), 176 + 14 * i, t, 0.95, FILL, EDGE, INK, LINE)
		if t > 0.2 and t < 0.9:
			_sparks(t, Rect2(300, 110, 680, 210), 7 + i * 2, i)


static func comma(n: int) -> String:
	return str(n) if n < 1000 else "%d,%03d" % [n / 1000, n % 1000]


func _draw_bank() -> void:
	if time < 1.15:
		return
	var bump := 0.0
	for one: Array in R.GAINS:
		if time > one[0]:
			bump = exp(-(time - one[0]) * 7.0)
	if time > 8.0:
		bump = 0.25 + 0.15 * sin(time * 20.0)
	var text := "＋%s枚" % comma(R.got(time))
	var big := 78
	var w := Shout.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	draw_set_transform(Vector2(640, 66), 0.0, Vector2.ONE * (1.0 + 0.28 * bump))
	var p := Vector2(-w / 2.0, 29)
	draw_string_outline(Shout.FONT, p + Vector2(0, 4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, 34, INK)
	draw_string_outline(Shout.FONT, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, 17, EDGE)
	draw_string(Shout.FONT, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, FILL)
	draw_set_transform(Vector2.ZERO)
