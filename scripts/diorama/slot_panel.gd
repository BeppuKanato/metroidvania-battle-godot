class_name SlotPanel
extends SlotFace
## スロットの台（画面の下）。リール3本、たまる灯り10個、持っている枚数、まわすボタン。

const W := preload("res://scripts/diorama/slot_walk.gd")
const STRIP := [0, 5, 3, 2, 1, 4]
const REELS := [470.0, 640.0, 810.0]
const TOP := 398.0
const GOLD := Color("e9b84a")

var _shift := 0.0


## 灯りの列の、i 個目の場所
static func seat(i: int) -> Vector2:
	return Vector2(640.0 + (i - 4.5) * 50.0, 434.0)


func _spin(reel: int) -> float:
	var at := float(STRIP.find(W.RESULTS[0][reel]))
	for i in W.SPINS.size():
		var from: float = W.SPINS[i] + 0.05
		if time < from:
			break
		var to: float = W.stop_at(i, reel)
		var goal := at + 12.0 + reel * 6.0
		goal += fposmod(STRIP.find(W.RESULTS[i + 1][reel]) - goal, 6.0)
		if time < to:
			var u := (time - from) / (to - from)
			return lerpf(at, goal, u * u * (1.35 - 0.35 * u) if u < 0.25 else lerpf(0.0789, 1.0, (u - 0.25) / 0.75))
		at = goal
		if time - to < 0.4:
			return at + 0.16 * exp(-(time - to) * 14.0) * sin((time - to) * 32.0)
	return at


func _draw() -> void:
	# 上下の帯
	var bar := 58.0 * smoothstep(W.HUSH + 0.4, W.HUSH + 0.9, time)
	for y: float in [0.0, 720.0 - bar]:
		draw_rect(Rect2(0, y, 1280, bar), Color("08060f"))
	_shift = 380.0 * pow(clampf((time - W.HUSH) / 0.7, 0.0, 1.0), 2.0)
	if _shift < 370.0:
		draw_set_transform(Vector2(0, _shift))
		_draw_body()
		for r in 3:
			_draw_reel(r)
		_draw_win()
		_draw_sides()
		_draw_seats()
		draw_set_transform(Vector2.ZERO)
	_draw_flying()


func _draw_body() -> void:
	_paper(Rect2(-20, TOP - 8, 1320, 420), Color("a8742c"), 30)
	_paper(Rect2(-20, TOP - 4, 1320, 420), GOLD, 28)
	_paper(Rect2(-20, TOP + 6, 1320, 420), Color("6b2f3e"), 24)
	_paper(Rect2(0, TOP + 16, 1280, 420), Color("83394a"), 20)
	_paper(Rect2(372, TOP + 10, 536, 52), Color("4a2030"), 26)
	_paper(Rect2(376, 470, 528, 238), GOLD, 26)
	_paper(Rect2(383, 477, 514, 224), Color("4a2030"), 20)


func _draw_reel(r: int) -> void:
	var c := Vector2(REELS[r], 589)
	var half := Vector2(78, 104)
	_paper(Rect2(c - half, half * 2.0), Color("fdf6e6"), 14)
	var turned := _spin(r)
	var base := floori(turned)
	var fast := absf(_spin(r) - turned)
	for k in range(-1, 3):
		var i := base + k
		var a := (i - turned) * 0.92
		if absf(a) > 1.35:
			continue
		var flat := cos(a)
		var y := -sin(a) * 100.0
		var s := 47.0 * lerpf(0.8, 1.0, flat)
		s = minf(s, (half.y - 4.0 - absf(y)) / maxf(flat, 0.1))
		if s > 9.0:
			_mark(STRIP[posmod(i, 6)], c + Vector2(0, y), s, flat, smoothstep(0.1, 0.7, flat) * (1.0 if absf(a) < 0.4 else 0.55) + fast)
	for s: float in [-1.0, 1.0]: # 円筒の、上と下の影
		for i in 16:
			draw_rect(Rect2(c.x - half.x + 2, c.y + s * (half.y - 4 - i * 3) - 1.5, half.x * 2 - 4, 3), Color(Color("7a5a4a"), 0.30 * (1.0 - i / 16.0)))


## 真ん中の列の印と、当たりの光
func _draw_win() -> void:
	for s: float in [-1.0, 1.0]:
		var p := Vector2(640 + s * 262, 589)
		draw_colored_polygon(PackedVector2Array([p + Vector2(s * 8, -15), p + Vector2(s * 8, 15), p + Vector2(-s * 14, 0)]), Color("ffe08a"))
	for i in W.SPINS.size():
		for r in 3:
			var t: float = time - W.stop_at(i, r)
			var lamp: bool = W.RESULTS[i + 1][r] == 5
			var won: bool = i == 1
			if won:
				t = time - W.stop_at(i, 2) - 0.05
			if t < 0.0 or t > 1.2 or not (lamp or won):
				continue
			var fade := 1.0 - smoothstep(0.7, 1.2, t)
			var box := StyleBoxFlat.new()
			box.draw_center = false
			box.set_corner_radius_all(16)
			box.set_border_width_all(7)
			box.border_color = Color(Color("ffb52e"), fade * (0.7 + 0.3 * cos(t * 12.0)))
			draw_style_box(box, Rect2(Vector2(REELS[r] - 70, 534), Vector2(140, 110)))


func _text(text: String, at: Vector2, big: int, color: Color, edge := 0, rim := INK) -> void:
	var w := Shout.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	if edge > 0:
		draw_string_outline(Shout.FONT, at - Vector2(w / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, edge, rim)
	draw_string(Shout.FONT, at - Vector2(w / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, color)


func _draw_sides() -> void:
	# 左。持っている枚数
	var have := 120
	var bump := 0.0
	for i in W.SPINS.size():
		if time > W.SPINS[i]:
			have -= 3
	var won: float = time - W.stop_at(1, 2) - 0.25
	if won > 0.0:
		have += int(30 * clampf(won / 0.6, 0.0, 1.0))
		bump = exp(-maxf(0.0, won - 0.6) * 6.0) * float(won < 1.6)
	_paper(Rect2(92, 520, 214, 96), Color("4a2030"), 22)
	draw_circle(Vector2(136, 568), 25, Color("c98a2a"), true, -1, true)
	draw_circle(Vector2(136, 566), 23, Color("ffd04a"), true, -1, true)
	draw_circle(Vector2(136, 566), 14, Color("f0b030"), true, -1, true)
	_text(str(have), Vector2(228, 588), 56 + int(10 * bump), Color("fff3d8").lerp(Color("ffd23f"), bump))
	if won > 0.0 and won < 1.5:
		_text("＋30", Vector2(228, 500 - 14 * smoothstep(0.0, 0.3, won)), 46, Color(Color("ffd23f"), 1.0 - smoothstep(1.1, 1.5, won)), 14, Color(INK, 1.0 - smoothstep(1.1, 1.5, won)))
	# 右。まわすボタン。操作はこれ1つ
	var press := 0.0
	var ready := time < W.SPINS[0]
	for i in W.SPINS.size():
		var t: float = time - W.SPINS[i]
		press = maxf(press, smoothstep(-0.10, 0.0, t) * (1.0 - smoothstep(0.08, 0.22, t)))
		ready = ready or t > 3.0 and (i + 1 < W.SPINS.size() and time < W.SPINS[i + 1])
	var c := Vector2(1080, 562)
	draw_circle(c + Vector2(0, 12), 84, Color("4a2030"), true, -1, true)
	draw_circle(c + Vector2(0, 8), 76, Color("b04a2c"), true, -1, true)
	draw_circle(c + Vector2(0, -6 + 12 * press), 76, Color("ff8a4a") if ready or press > 0.0 else Color("d9764a"), true, -1, true)
	_text("まわす", c + Vector2(0, 9 + 12 * press), 44, Color.WHITE, 12, Color("a8401e"))
	_text("止まる絵は、まわした瞬間に決まります", Vector2(1080, 690), 17, Color("e8b8b0"))


func lit(i: int) -> float:
	if i < W.HAD:
		return 9.0
	for one: Array in W.lamps():
		if one[2] == i:
			return time - one[0] - W.FLY
	return -1.0


func _draw_seats() -> void:
	for i in 10:
		var on := lit(i)
		var p := seat(i)
		if on < 0.0:
			_lantern(p, 19.0, Color("7a4a56"), Color("5a2c3c"))
		elif time < W.HUSH + 0.05:
			var pop := 1.0 + 0.7 * exp(-on * 7.0)
			var full := smoothstep(W.FULL, W.FULL + 0.1, time)
			var wave := full * maxf(0.0, sin((time - W.FULL) * 9.0 - i * 0.7)) * 5.0
			draw_circle(p - Vector2(0, wave), 23.0 * pop, Color(Color("ffb84a"), 0.28), true, -1, true)
			_lantern(p - Vector2(0, wave), 19.0 * pop, Color("fff0a8"), Color("ffb030"))


func _lantern(at: Vector2, r: float, core: Color, rim: Color) -> void:
	draw_circle(at, r, rim, true, -1, true)
	draw_circle(at, r * 0.72, core, true, -1, true)
	for s: float in [-1.0, 1.0]:
		draw_rect(Rect2(at + Vector2(-r * 0.5, s * r * 0.98 - r * 0.16), Vector2(r, r * 0.32)), Color("c99038"))


## 灯りの絵が、上の列へ飛ぶ
func _draw_flying() -> void:
	for one: Array in W.lamps():
		var u: float = (time - one[0] - 0.12) / (W.FLY - 0.12)
		if u < 0.0 or u > 1.0:
			continue
		var from := Vector2(REELS[one[1]], 589)
		var p := from.lerp(seat(one[2]), u * u * (3.0 - 2.0 * u)) - Vector2(0, 70.0 * sin(u * PI))
		draw_circle(p, 36, Color(Color("ffb84a"), 0.3), true, -1, true)
		_lantern(p, 25, Color("fff3b8"), Color("ffb030"))
