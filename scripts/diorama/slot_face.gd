class_name SlotFace
extends Control
## とどめの一撃の、手前の絵。最後のリール、斬った線、大当たりの光と文字。

const F := preload("res://scripts/diorama/slot_finish.gd")
const INK := Color("5a4048")
const MID := Vector2(640, 338)

var time := 0.0
var _font: Font


func _ready() -> void:
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_font = ThemeDB.fallback_font


func _paper(at: Rect2, fill: Color, r: int, edge := Color.TRANSPARENT, wide := 0) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(r)
	box.border_color = edge
	box.set_border_width_all(wide)
	draw_style_box(box, at)


func _poly(at: Vector2, s: float, flat: float, points: Array, color: Color) -> void:
	var out := PackedVector2Array()
	for p: Vector2 in points:
		out.append(at + Vector2(p.x, p.y * flat) * s)
	draw_colored_polygon(out, color)


## 絵柄。0=剣 1=薬 2=冠 3=骨 4=盾。s は半分の大きさ、flat は縦のつぶれ
func _mark(which: int, at: Vector2, s: float, flat := 1.0, fade := 1.0, lit := 0.0) -> void:
	var c := func(color: String) -> Color: return Color(Color(color).lerp(Color("fff3b0"), lit), fade)
	match which:
		0:
			var tilt := func(points: Array) -> Array:
				var out := []
				for p: Vector2 in points:
					out.append(p.rotated(0.62))
				return out
			_poly(at, s, flat, tilt.call([Vector2(0, -1.0), Vector2(0.17, -0.76), Vector2(0.17, 0.36), Vector2(-0.17, 0.36), Vector2(-0.17, -0.76)]), c.call("cfe3f5"))
			_poly(at, s, flat, tilt.call([Vector2(0, -1.0), Vector2(0.17, -0.76), Vector2(0.17, 0.36), Vector2(0, 0.36)]), c.call("93b4d6"))
			_poly(at, s, flat, tilt.call([Vector2(-0.44, 0.34), Vector2(0.44, 0.34), Vector2(0.44, 0.52), Vector2(-0.44, 0.52)]), c.call("f3b83a"))
			_poly(at, s, flat, tilt.call([Vector2(-0.09, 0.52), Vector2(0.09, 0.52), Vector2(0.09, 0.96), Vector2(-0.09, 0.96)]), c.call("a2543c"))
		1:
			_poly(at, s, flat, [Vector2(-0.2, -0.9), Vector2(0.2, -0.9), Vector2(0.2, -0.3), Vector2(0.62, 0.3), Vector2(0.56, 0.78), Vector2(0.3, 0.92), Vector2(-0.3, 0.92), Vector2(-0.56, 0.78), Vector2(-0.62, 0.3), Vector2(-0.2, -0.3)], c.call("cfeee4"))
			_poly(at, s, flat, [Vector2(-0.5, 0.18), Vector2(0.5, 0.18), Vector2(0.6, 0.36), Vector2(0.54, 0.74), Vector2(0.28, 0.86), Vector2(-0.28, 0.86), Vector2(-0.54, 0.74), Vector2(-0.6, 0.36)], c.call("4fb88a"))
		2:
			_poly(at, s, flat, [Vector2(-0.8, 0.62), Vector2(-0.9, -0.5), Vector2(-0.42, 0.0), Vector2(0, -0.76), Vector2(0.42, 0.0), Vector2(0.9, -0.5), Vector2(0.8, 0.62)], c.call("f6c23a"))
			_poly(at, s, flat, [Vector2(-0.8, 0.38), Vector2(0.8, 0.38), Vector2(0.78, 0.62), Vector2(-0.78, 0.62)], c.call("d8902c"))
		3:
			_poly(at, s, flat, [Vector2(-0.58, 0.34), Vector2(0.34, -0.58), Vector2(0.58, -0.34), Vector2(-0.34, 0.58)], c.call("b9a58a"))
			_poly(at, s * 0.86, flat, [Vector2(-0.58, 0.34), Vector2(0.34, -0.58), Vector2(0.58, -0.34), Vector2(-0.34, 0.58)], c.call("d9c8ae"))
			for p: Vector2 in [Vector2(-0.62, 0.36), Vector2(-0.36, 0.62), Vector2(0.62, -0.36), Vector2(0.36, -0.62)]:
				draw_circle(at + Vector2(p.x, p.y * flat) * s, 0.25 * s, c.call("b9a58a"), true, -1, true)
				draw_circle(at + Vector2(p.x, p.y * flat) * s, 0.18 * s, c.call("d9c8ae"), true, -1, true)
		4:
			_poly(at, s, flat, [Vector2(-0.72, -0.76), Vector2(0, -0.92), Vector2(0.72, -0.76), Vector2(0.68, 0.14), Vector2(0, 0.94), Vector2(-0.68, 0.14)], c.call("5f86c8"))
			_poly(at, s, flat, [Vector2(0, -0.92), Vector2(0.72, -0.76), Vector2(0.68, 0.14), Vector2(0, 0.94)], c.call("4568a8"))
			_poly(at, s, flat, [Vector2(-0.12, -0.6), Vector2(0.12, -0.6), Vector2(0.12, 0.5), Vector2(-0.12, 0.5)], c.call("f0d48a"))


func _draw() -> void:
	# 上下の帯。静かになる所で、画面を細くして集中させる
	var bar := 58.0 * smoothstep(F.APART, F.APART + 0.4, time) * (1.0 - smoothstep(F.BURST, F.BURST + 0.12, time))
	for y: float in [0.0, 720.0 - bar]:
		draw_rect(Rect2(0, y, 1280, bar), Color("08060f"))
	if time > F.LOCK:
		_draw_lock()
	_draw_reels()
	_draw_cut()
	if time > F.BURST:
		_draw_burst(time - F.BURST)


func _draw_reels() -> void:
	var born := smoothstep(F.APART + 0.05, F.APART + 0.5, time)
	var gone := smoothstep(F.LOCK + 0.18, F.DASH, time)
	var fade := born * (1.0 - gone)
	if fade <= 0.0:
		return
	var won := time >= F.LOCK
	var pop := 1.0 + (0.22 * exp(-(time - F.LOCK) * 9.0) if won else 0.0) + gone * 0.5
	var dull := smoothstep(F.MISS, F.MISS + 0.3, time) * (1.0 - smoothstep(F.WAKE + 0.2, F.LOCK, time))
	var tint: Color = F.heat(time)
	var edge := Color(tint.lerp(Color("6a6478"), dull), fade)
	if won:
		edge = Color(Color("ffd23f"), fade)
	for s: float in [-1.0, 1.0]: # もう止まっている、左右の剣
		var at := MID + Vector2(s * 186 * lerpf(0.8, 1.0, born) * pop, 0)
		_paper(Rect2(at - Vector2(54, 62) * pop, Vector2(108, 124) * pop), Color(Color("fdf6e6").darkened(0.45 * dull), fade), 16, edge, 5)
		_mark(0, at, 42 * pop, 1.0, fade, 0.7 * float(won) * (1.0 - gone))
	var half := Vector2(112, 138) * pop * lerpf(0.7, 1.0, born)
	_paper(Rect2(MID - half - Vector2(9, 9), half * 2.0 + Vector2(18, 18)), edge, 30)
	_paper(Rect2(MID - half, half * 2.0), Color(Color("fdf6e6").darkened(0.45 * dull), fade), 22)
	var turned: float = F.turned(time)
	var base := floori(turned)
	for k in range(-1, 3): # 円筒のように、端ほどつぶして暗くする
		var i := base + k
		var away := i - turned
		var a := away * 0.98
		if absf(a) > 1.45:
			continue
		var y := -sin(a) * half.y * 1.02
		var flat := cos(a)
		var size_now := 88.0 * pop * lerpf(0.75, 1.0, flat)
		if absf(y) + size_now * flat > half.y - 4:
			size_now = maxf(0.0, (half.y - 4 - absf(y)) / maxf(flat, 0.1))
		if size_now > 12.0:
			_mark(posmod(i, 5), MID + Vector2(0, y), size_now, flat, fade * smoothstep(0.05, 0.6, flat), 0.7 * float(won) * (1.0 - gone))
	for s: float in [-1.0, 1.0]: # 狙いの印
		var p := MID + Vector2(s * (half.x + 2), 0)
		draw_colored_polygon(PackedVector2Array([p + Vector2(s * 20, -17), p + Vector2(s * 20, 17), p + Vector2(-s * 10, 0)]), edge.lightened(0.3))


## そろった瞬間。金の光が、真ん中から広がる
func _draw_lock() -> void:
	var t: float = time - F.LOCK
	var fade := (1.0 - smoothstep(0.25, 0.5, t)) * smoothstep(0.0, 0.05, t)
	if fade <= 0.0:
		return
	for i in 20:
		var a := TAU * i / 20.0 + t * 0.5
		draw_colored_polygon(PackedVector2Array([MID, MID + Vector2.from_angle(a) * 900, MID + Vector2.from_angle(a + 0.13) * 900]), Color(Color("ffd76a"), 0.42 * fade))


## 斬った線。走って、細くなって消える
func _draw_cut() -> void:
	var t: float = time - F.CUT + 0.04
	if t < 0.0 or time > F.BURST:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(Color("05030a"), 0.62 * smoothstep(0.02, 0.12, t)))
	var run := 1.0 - pow(1.0 - clampf(t / 0.12, 0.0, 1.0), 3.0)
	var from := Vector2(120, 520)
	var to := from.lerp(Vector2(1230, 190), run)
	var wide := 20.0 * (1.0 - smoothstep(0.1, 0.75, t)) + 1.5
	var side := (Vector2(1230, 190) - from).normalized().orthogonal()
	var middle := from.lerp(to, 0.62)
	for one: Array in [[2.6, Color(1, 0.82, 0.35, 0.35)], [1.0, Color(1, 0.98, 0.9)]]:
		draw_colored_polygon(PackedVector2Array([from, middle + side * wide * one[0], to, middle - side * wide * one[0]]), one[1])


func _draw_burst(t: float) -> void:
	var c := Vector2(640, 330)
	var ray := smoothstep(0.0, 0.3, t)
	for i in 16: # ゆっくり回る光の筋
		var a := TAU * i / 16.0 + t * 0.22
		draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a) * 1100, c + Vector2.from_angle(a + 0.17) * 1100]), Color(Color("ffe08a"), 0.16 * ray))
	draw_rect(Rect2(Vector2.ZERO, size), Color(Color("fff6d8"), 0.95 * (1.0 - smoothstep(0.05, 0.75, t)))) # 1回だけの、やわらかく引く光
	Shout.draw(self, "撃破！", Vector2(560, 170), 176, t - 0.45, 9.0, Color("ffc02e"))
	if t > 1.15:
		var count := int(1280 * (1.0 - pow(1.0 - clampf((t - 1.15) / 1.5, 0.0, 1.0), 2.0)))
		var beat := 1.0 + 0.35 * exp(-maxf(0.0, t - 2.65) * 7.0) * float(t > 2.65)
		var big := int(76 * beat)
		var text := "＋%d枚" % count
		var w := Shout.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
		var p := Vector2(500 - w / 2.0, 640)
		draw_string_outline(Shout.FONT, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, 30, INK)
		draw_string_outline(Shout.FONT, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, 14, Color.WHITE)
		draw_string(Shout.FONT, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, Color("f08a1e"))
