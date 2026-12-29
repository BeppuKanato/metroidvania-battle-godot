class_name Shout
extends RefCounted
## 画面の真ん中に出る、弾む掛け声。「はじめ！」「そこまで！」など、見逃すと困る合図だけに使う。
## 1文字ずつ順に飛び出し、少しずつ傾けて並べる。黄色の文字を、白、こげ茶の順で縁どる。

const FONT := preload("res://art/fonts/keifont.ttf")
const INK := Color("5a4048")
const STEP := 0.055  ## 次の文字が出るまでの秒


## line を渡すと、線のきわをその色にして、画数の多い字の線を見分けやすくする。
## at は真ん中。since は出てからの秒、long は出ている秒
static func draw(on: CanvasItem, what: String, at: Vector2, big: int, since: float, long: float, color := Color("ffd23f"), edge := Color.WHITE, ink := INK, line := Color.TRANSPARENT) -> void:
	if since < 0.0 or since > long:
		return
	var fade := 1.0 - smoothstep(long - 0.2, long, since)
	var spots: Array[float] = []
	var wide := 0.0
	for one in what:
		var w := FONT.get_string_size(one, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x * (0.62 if one == "！" else 0.98)
		spots.append(wide + w / 2.0)
		wide += w
	for layer in 3: # 縁を先に全部描いて、となりの文字にかぶらないようにする
		for i in what.length():
			var t := since - i * STEP
			if t < 0.0:
				continue
			var grow := 1.0 - exp(-t * 13.0) * cos(t * 17.0)
			var tilt := (0.09 if i % 2 else -0.09) + 0.25 * exp(-t * 8.0) * sin(t * 22.0)
			var hop := -10.0 * absf(sin(maxf(0.0, t - 0.45) * 5.0)) * exp(-maxf(0.0, t - 0.45) * 2.5) + (5.0 if i % 2 else -5.0)
			on.draw_set_transform(at + Vector2(spots[i] - wide / 2.0, hop), tilt, Vector2.ONE * maxf(0.01, grow))
			var w := FONT.get_string_size(what[i], HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
			var p := Vector2(-w / 2.0, (FONT.get_ascent(big) - FONT.get_descent(big)) / 2.0)
			if layer == 0:
				on.draw_string_outline(FONT, p + Vector2(0, 5), what[i], HORIZONTAL_ALIGNMENT_LEFT, -1, big, int(big * 0.42), Color(ink, fade))
			elif layer == 1:
				on.draw_string_outline(FONT, p, what[i], HORIZONTAL_ALIGNMENT_LEFT, -1, big, int(big * 0.22), Color(edge, fade))
			else:
				on.draw_string_outline(FONT, p, what[i], HORIZONTAL_ALIGNMENT_LEFT, -1, big, int(big * 0.05), Color(color if line.a == 0.0 else line, fade))
				on.draw_string(FONT, p, what[i], HORIZONTAL_ALIGNMENT_LEFT, -1, big, Color(color, fade))
	on.draw_set_transform(Vector2.ZERO)
