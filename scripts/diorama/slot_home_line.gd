class_name SlotHomeLine
extends SlotWords
## 帰還の文字の1行。0=題 1=連勝の数 2=枚数

const H := preload("res://scripts/diorama/slot_home.gd")

var kind := 0


## 主人公がやったことを、そのまま題にする。10連勝で最後まで着く。そこまで行った時だけ「制覇」と呼ぶ
static func title() -> String:
	return "ダンジョン制覇！" if H.streak >= H.WHOLE else "ボス%d体撃破！" % H.streak


func _ready() -> void:
	super._ready()
	_shine.set_shader_parameter("top", [14.0, 520.0, 595.0][kind])
	_shine.set_shader_parameter("tall", [110.0, 66.0, 100.0][kind])


func show_at(now: float) -> void:
	time = now
	_shine.set_shader_parameter("time", now)
	_shine.set_shader_parameter("rainbow", smoothstep(H.DONE, H.DONE + 0.15, now) if kind == 2 else 0.0)
	queue_redraw()


func _draw() -> void:
	match kind:
		0:
			Shout.draw(self, title(), Vector2(640, 72), 104, time - H.TITLE, 20.0, FILL, EDGE, INK, LINE)
			_sparks(time - H.TITLE - 0.5, Rect2(330, 15, 620, 110), 6, 0)
		1:
			if H.streak >= H.WHOLE: # 題に数が入らない時だけ、下に添える
				Shout.draw(self, "ボス%d体撃破" % H.streak, Vector2(640, 550), 66, time - H.TALLY, 20.0, FILL, EDGE, INK, LINE)
		2:
			var t := time - H.TALLY - 0.35
			if t < 0.0:
				return
			var u := clampf(t / (H.DONE - H.TALLY - 0.35), 0.0, 1.0)
			var now := int(H.total * (1.0 - pow(1.0 - u, 2.0)))
			var pop := 1.0 + 0.45 * exp(-maxf(0.0, time - H.DONE) * 7.0) * float(time > H.DONE)
			var text := "＋%s枚" % SlotRushWords.comma(now)
			var big := 100
			var w := Shout.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
			draw_set_transform(Vector2(640, 645), 0.0, Vector2.ONE * pop)
			var p := Vector2(-w / 2.0, 37)
			draw_string_outline(Shout.FONT, p + Vector2(0, 4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, 42, INK)
			draw_string_outline(Shout.FONT, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, 21, EDGE)
			draw_string(Shout.FONT, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, FILL)
			draw_set_transform(Vector2.ZERO)
			_sparks(time - H.DONE, Rect2(330, 590, 620, 110), 6, 3)
