class_name ReturnCard
extends Control
## 帰ってきた場面の文字と紙。おかえり、宝の値札、稼ぎの数、今日の結果。

const PAPER := Color("fffaf0")
const INK := Color("5a4048")
const SOFT := Color("a08a80")
const PICK := Color("e0604c")
const GOLD := Color("ffd970")
const GREEN := Color("67a88a")

var time := 0.0
var veil := 0.0
var tags: Array[Vector2] = []
var stack_at := Vector2.ZERO
var _font: Font


func _ready() -> void:
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font


func _paper(at: Rect2, fill: Color, r: int, edge := Color.TRANSPARENT, wide := 0) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(r)
	box.border_color = edge
	box.set_border_width_all(wide)
	draw_style_box(box, at)


func _wide(what: String, big: int) -> float:
	return _font.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x


func _word(what: String, at: Vector2, big: int, color: Color, middle := true) -> void:
	draw_string(_font, at + Vector2(-_wide(what, big) / 2.0 if middle else 0.0, big * 0.36), what, HORIZONTAL_ALIGNMENT_LEFT, -1, big, color)


## 弾んで出る、縁どりの大きな文字
func _shout(what: String, at: Vector2, big: int, from: float, to: float, color := GOLD) -> void:
	if time < from or time > to:
		return
	var s := int(big * (1.0 + 0.55 * exp(-(time - from) * 12.0) * cos((time - from) * 16.0)))
	var fade := 1.0 - smoothstep(to - 0.25, to, time)
	var p := at + Vector2(-_wide(what, s) / 2.0, s * 0.36)
	draw_string_outline(_font, p, what, HORIZONTAL_ALIGNMENT_LEFT, -1, s, maxi(8, big / 4), Color(INK, fade))
	draw_string(_font, p, what, HORIZONTAL_ALIGNMENT_LEFT, -1, s, Color(color, fade))


func _coin(at: Vector2, r: float) -> void:
	draw_circle(at, r, Color("d99a3e"), true, -1, true)
	draw_circle(at, r * 0.82, Color("f6c945"), true, -1, true)
	_star(at, r * 0.5, Color("d99a3e"))


func _star(at: Vector2, r: float, color: Color, turn := 0.0) -> void:
	var out := PackedVector2Array()
	for i in 10:
		out.append(at + Vector2.from_angle(-PI / 2.0 + turn + TAU * i / 10.0) * (r if i % 2 == 0 else r * 0.46))
	draw_colored_polygon(out, color)


func _draw() -> void:
	const R := preload("res://scripts/diorama/return_trial.gd")
	_shout("そこまで！", Vector2(640, 190), 78, 0.05, 1.5)
	_shout("カラン カラン", Vector2(925, 70), 40, R.TOWN + 0.35, R.TOWN + 2.2, Color("fff3c8"))
	_shout("おかえり！", Vector2(640, 170), 92, R.TOWN + 1.45, R.GUILD - 0.15)
	if time > R.GUILD and time < R.RESULT - 0.4:
		_draw_counter(R)
	if time > R.RESULT:
		_draw_result(R)
	if veil > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(Color("fff3d8"), veil))


func _draw_counter(R: GDScript) -> void:
	var fade: float = 1.0 - smoothstep(R.RESULT - 0.7, R.RESULT - 0.4, time)
	for i in tags.size(): # 値札
		var born: float = R.GUILD + 0.85 + i * 0.26
		if time < born or fade <= 0.0:
			continue
		var keep: bool = R.LOOT[i][3] and time > R.PICKED
		var k: int = R.sold().find(i)
		if k >= 0 and time > R.SELL + 0.2 + k * 0.58:
			continue
		var at := tags[i] + Vector2(0, 14 * exp(-(time - born) * 10.0))
		if keep:
			_paper(Rect2(at + Vector2(-46, -19), Vector2(92, 38)), Color(GREEN, fade), 12)
			_word("部屋へ", at, 20, Color(Color.WHITE, fade))
		else:
			_paper(Rect2(at + Vector2(-42, -19), Vector2(84, 38)), Color(PAPER, fade), 12, Color(Color("d9c4a6"), fade), 2)
			_coin(at + Vector2(-23, 0), 10)
			_word(str(R.LOOT[i][2]), at + Vector2(12, 0), 20, INK)
	var show: float = smoothstep(R.LINED - 0.1, R.LINED + 0.2, time) * (1.0 - smoothstep(R.SELL + 0.05, R.SELL + 0.25, time))
	if show > 0.0:
		var top := 720 - 128 * show
		_paper(Rect2(290, top + 6, 706, 104), Color(0.3, 0.2, 0.2, 0.25), 24)
		_paper(Rect2(286, top, 706, 104), PAPER, 24, Color("d9c4a6"), 3)
		_word("部屋に飾りたい宝があれば、選んでね", Vector2(316, top + 38), 21, INK, false)
		_word("残りはお金に替わるよ", Vector2(316, top + 70), 17, SOFT, false)
		var push := 4.0 if time > R.SELL - 0.12 else 0.0
		_paper(Rect2(776, top + 18 + push, 190, 68), PICK, 20, INK, 4 if time > R.PICKED + 0.4 else 0)
		_word("換金する", Vector2(871, top + 52 + push), 26, Color.WHITE)
	if time > R.PICKED - 0.45 and time < R.PICKED + 0.35: # 選ぶ印
		var p := tags[3] + Vector2(0, -158 - 8 * absf(sin(time * 9.0)))
		draw_colored_polygon(PackedVector2Array([p + Vector2(-13, -20), p + Vector2(13, -20), p]), PICK)
	for k in R.sold().size(): # 1つ売れるたびに、窓口の人がひとこと褒める
		var i: int = R.sold()[k]
		var last: bool = k == R.sold().size() - 1
		var from: float = R.SELL + 0.32 + k * 0.58
		_shout(["ぴかぴか！", "いい色！", "渋いね！", "", "すごい冠！"][i], tags[i] + Vector2(-40 if last else 0, -185 if last else -150), 54 if last else 36, from, from + (1.1 if last else 0.62), Color("fff3c8"))
	if time > R.SELL + 0.3 and fade > 0.0: # 積み上がる稼ぎ
		var sum: int = R.paid(time)
		var beat := 0.0
		for k in R.sold().size():
			var since: float = time - R.SELL - 0.35 - k * 0.58
			if since > 0.0:
				beat = exp(-since * 7.0)
		var big := int(62 + 20 * beat)
		var text := str(sum)
		var p := Vector2(stack_at.x + 26 - _wide(text, big) / 2.0, 150)
		_coin(p + Vector2(-34, -big * 0.36), 26)
		draw_string_outline(_font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, 16, Color(INK, fade))
		draw_string(_font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, Color(GOLD, fade))


func _draw_result(R: GDScript) -> void:
	var since: float = time - R.RESULT
	var slide := 1.0 - exp(-since * 9.0) * cos(since * 9.0)
	var x := 1280 - 566 * slide
	_paper(Rect2(x + 5, 68, 520, 584), Color(0.3, 0.2, 0.2, 0.28), 30)
	_paper(Rect2(x, 60, 520, 584), PAPER, 30, Color("d9c4a6"), 3)
	var mid := x + 260
	_word("今日の稼ぎ", Vector2(mid, 108), 25, INK)
	var count := int(R.total() * smoothstep(0.25, 1.0, since))
	var big := int(92 + 26 * exp(-maxf(0.0, since - 1.0) * 9.0) * float(since > 1.0))
	var w := _wide(str(count), big)
	_coin(Vector2(mid - w / 2.0 - 26, 188), 32)
	_word(str(count), Vector2(mid + 22, 188), big, PICK)
	draw_line(Vector2(x + 46, 262), Vector2(x + 474, 262), Color("eadcc4"), 3)
	if since > 1.25: # いちばんの活躍
		var t := since - 1.25
		var pop := 1.0 + 0.8 * exp(-t * 11.0) * cos(t * 14.0)
		_word("今日いちばんの活躍", Vector2(mid, 288), 21, SOFT)
		var c := Vector2(mid, 390)
		for i in 12: # 後ろの光
			var a := TAU * i / 12.0 + time * 0.5
			draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a) * 80 * pop, c + Vector2.from_angle(a + 0.24) * 80 * pop]), Color("ffe9b0"))
		draw_circle(c, 55 * pop, Color("d99a3e"), true, -1, true)
		draw_circle(c, 48 * pop, Color("f6c945"), true, -1, true)
		_star(c, 34 * pop, Color("fff6d8"))
		_word("中ボスを1人で倒した！", Vector2(mid, 490), 33, INK)
	if since > 2.1:
		var f := smoothstep(2.1, 2.4, since)
		_paper(Rect2(x + 46, 540, 268, 62), Color(Color("e3f0e6"), f), 18)
		_word("青い玉を部屋に飾る", Vector2(x + 180, 571), 22, Color(Color("3f7a62"), f))
		_paper(Rect2(x + 330, 540, 144, 62), Color(Color("f6ead6"), f), 18)
		_word("4人中 2位", Vector2(x + 402, 571), 20, Color(SOFT.darkened(0.15), f))
