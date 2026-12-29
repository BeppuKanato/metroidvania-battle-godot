class_name SlotLights
extends Control
## スロットの光。足し算で重ねるので、重なるほど明るい。
## ふちのランプ、稲妻、虹色の筋、輪、花火、下からの照明。静かな所では全部消える。
## 画面全体の明るさは速く点滅させない（1秒に3回まで）。ビカビカは、小さい光を動かして作る。

const F := preload("res://scripts/diorama/slot_finish.gd")
const MID := Vector2(640, 338)
const BULBS := 76

## 花火。[秒, 場所, 色相, 大きさ]
const FIREWORKS := [[0.35, Vector2(170, 200), 0.12, 1.1], [0.75, Vector2(1110, 170), 0.92, 1.15], [1.5, Vector2(1140, 420), 0.33, 0.9], [2.3, Vector2(150, 400), 0.80, 1.0], [3.15, Vector2(1120, 200), 0.55, 1.1]]

var time := 0.0
var _dot: GradientTexture2D
var _beats: Array[float] = []


func _ready() -> void:
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.18, 0.5, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.18), Color(1, 1, 1, 0)])
	_dot = GradientTexture2D.new()
	_dot.gradient = fade
	_dot.fill = GradientTexture2D.FILL_RADIAL
	_dot.fill_from = Vector2(0.5, 0.5)
	_dot.fill_to = Vector2(1.0, 0.5)
	var at := 2.1 # 鼓動の秒。tools/make_slot_sound.py と同じ決め方
	var gap := 0.86
	while at < F.MISS - 0.12:
		_beats.append(at)
		at += gap
		gap = maxf(0.34, gap * 0.87)


func _glow(at: Vector2, r: float, color: Color, power := 1.0) -> void:
	if power > 0.01 and r > 0.5:
		draw_texture_rect(_dot, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(color, color.a * minf(power, 1.0)))


func _ring(at: Vector2, r: float, wide: float, color: Color) -> void:
	if r > 1.0 and color.a > 0.01:
		draw_arc(at, r, 0, TAU, 72, Color(color, color.a * 0.35), wide * 2.6, true)
		draw_arc(at, r, 0, TAU, 72, color, wide, true)


func _star(at: Vector2, r: float, color: Color, turn := 0.0) -> void:
	if r < 2.0:
		return
	_glow(at, r * 1.1, color, 0.5)
	for k in 2:
		var a := Vector2.from_angle(turn + k * PI / 2.0)
		var b := a.orthogonal() * r * 0.07
		draw_colored_polygon(PackedVector2Array([at - a * r, at + b, at + a * r, at - b]), color)


func _hue(h: float, soft := 0.75) -> Color:
	return Color.from_hsv(fposmod(h, 1.0), minf(soft + 0.12, 1.0), 1.0)


func _draw() -> void:
	_draw_bulbs()
	if time < F.APART:
		_draw_clash()
	elif time < F.MISS:
		_draw_wait()
	elif time > F.WAKE and time < F.CUT:
		_draw_wake()
	elif time > F.BURST:
		_draw_win(time - F.BURST)


## ふちに並ぶランプ
func _draw_bulbs() -> void:
	var edge := Rect2(17, 17, 1246, 686)
	var around := (edge.size.x + edge.size.y) * 2.0
	for i in BULBS:
		var u := (i + 0.5) / BULBS
		var d := u * around
		var at := edge.position
		if d < edge.size.x:
			at += Vector2(d, 0)
		elif d < edge.size.x + edge.size.y:
			at += Vector2(edge.size.x, d - edge.size.x)
		elif d < edge.size.x * 2.0 + edge.size.y:
			at += Vector2(edge.size.x * 2.0 + edge.size.y - d, edge.size.y)
		else:
			at += Vector2(0, around - d)
		var power := 0.0
		var tint := Color.WHITE
		if time < F.APART: # 青と赤が、押し合う
			tint = Color("5aa8ff") if at.x < 640.0 + 220.0 * sin(time * 5.0) else Color("ff4a3a")
			power = 0.35 + 0.65 * pow(0.5 + 0.5 * sin(u * TAU * 12.0 - time * 16.0), 2.0)
		elif time < F.MISS: # 左右から真ん中へ、光が走りこむ。だんだん速く、明るく
			var go := clampf((time - F.REEL) / (F.MISS - F.REEL), 0.0, 1.0)
			var far := absf(at.x - 640.0) / 640.0 + (0.12 if at.y > 360.0 else 0.0)
			tint = F.heat(time)
			power = smoothstep(F.REEL - 0.2, F.REEL + 0.4, time) * (0.12 + (0.35 + 0.65 * go) * pow(0.5 + 0.5 * sin(far * 11.0 + F.turned(time) * 1.1 + time * (4.0 + 5.0 * go)), 3.0))
		elif time < F.WAKE:
			power = 0.0
		elif time < F.LOCK: # 主人公のいる左下から、1つずつともる
			var far := at.distance_to(Vector2(230, 480)) / 1150.0
			tint = Color("ffe9b0").lerp(Color("ffc23a"), smoothstep(F.WAKE, F.LOCK, time))
			power = smoothstep(far, far + 0.12, (time - F.WAKE) / (F.LOCK - F.WAKE) * 1.1) * 0.75
		elif time < F.CUT:
			tint = _hue(u * 3.0 - time * 1.6, 0.6)
			power = 1.0
		elif time > F.BURST:
			var t: float = time - F.BURST
			tint = _hue(u * 2.0 + t * 0.7, 0.72)
			power = 0.42 + 0.33 * sin(u * TAU * 19.0 - t * 9.0)
		_glow(at, 40, tint, power * 0.75)
		_glow(at, 13, tint.lerp(Color.WHITE, 0.65), power)


func _draw_clash() -> void:
	for one: Array in [[0.1, Vector2(610, 330), 1.0], [0.72, Vector2(610, 330), 1.0], [1.32, Vector2(600, 380), 1.7]]:
		var t: float = time - one[0]
		if t < 0.0 or t > 0.4:
			continue
		var fade := 1.0 - t / 0.4
		_glow(one[1], 260.0 * one[2] * (0.5 + t * 2.0), Color("bcd8ff"), 0.7 * fade)
		_ring(one[1], 700.0 * one[2] * t, 7.0 * fade, Color(0.8, 0.9, 1.0, 0.7 * fade))
		for i in 12:
			var a := i * 2.4
			var from := 40.0 + 500.0 * t
			draw_line(one[1] + Vector2.from_angle(a) * from, one[1] + Vector2.from_angle(a) * (from + 130.0 * one[2] * fade), Color(1, 0.86, 0.6, fade), 4.0, true)


## 最後の1つを待つ間。鼓動に合わせてふくらむ光と、赤でまとう稲妻
func _draw_wait() -> void:
	var on := smoothstep(F.REEL, F.REEL + 0.5, time)
	var tint: Color = F.heat(time)
	var go := clampf((time - F.REEL) / (F.MISS - F.REEL), 0.0, 1.0)
	var beat := 0.0
	for at in _beats:
		if time >= at:
			beat = exp(-(time - at) * 6.5)
			_ring(MID, 150.0 + 520.0 * (time - at), 5.0 * beat, Color(tint, 0.55 * beat * on))
	_glow(MID, 330.0 + 120.0 * go + 60.0 * beat, tint, (0.16 + 0.22 * go + 0.26 * beat) * on)
	# 色が上がる瞬間の、光の輪と星
	for step: float in [2.35, 3.2, 4.3]:
		var t := time - step
		if t > 0.0 and t < 0.7:
			var fade := 1.0 - t / 0.7
			_ring(MID, 120.0 + 900.0 * t, 16.0 * fade, Color(tint, 0.8 * fade))
			for i in 14:
				var a := i * 2.4
				_star(MID + Vector2.from_angle(a) * (150.0 + 560.0 * t * (0.6 + 0.6 * fposmod(i * 0.618, 1.0))), 34.0 * fade, Color(tint.lightened(0.4), fade), t * 2.0 + i)
	# 集中線。両はしから真ん中へ
	for i in 34:
		var u := fposmod(i * 0.618 + time * (0.9 + 1.2 * go), 1.0)
		var a := i * 2.4 + 0.2
		var far := lerpf(820.0, 250.0, u)
		var dir := Vector2.from_angle(a)
		draw_line(MID + dir * far, MID + dir * (far + 70.0 + 120.0 * go), Color(tint, 0.26 * go * sin(u * PI) * on), 3.0, true)
	if time > 4.25:
		_draw_bolts(tint, smoothstep(4.25, 4.6, time), 3)


func _draw_bolts(tint: Color, power: float, count: int) -> void:
	var tick := int(time * 12.0)
	for k in count: # 枠から外へ走る稲妻
		var seed_now := tick * 7 + k * 31
		var a := fposmod(seed_now * 0.618, 1.0) * TAU
		var p := MID + Vector2(clampf(cos(a) * 190.0, -122.0, 122.0), clampf(sin(a) * 220.0, -148.0, 148.0))
		var line := PackedVector2Array([p])
		var dir := (p - MID).normalized()
		for j in 6:
			var bend := (fposmod((seed_now + j * 13) * 0.379, 1.0) - 0.5) * 1.9
			p += dir.rotated(bend) * (20.0 + 16.0 * fposmod((seed_now + j) * 0.77, 1.0))
			line.append(p)
		draw_polyline(line, Color(tint, 0.35 * power), 13.0, true)
		draw_polyline(line, Color(tint.lightened(0.6), 0.95 * power), 3.5, true)
		_glow(p, 26, tint, 0.8 * power)


func _draw_wake() -> void:
	var tint: Color = F.heat(time)
	if time < F.LOCK:
		var go := smoothstep(F.WAKE + 0.2, F.LOCK, time)
		var hero := Vector2(330, 480)
		_glow(hero, 260.0 + 160.0 * go, tint, 0.45 * go)
		for i in 10: # 主人公から立ちのぼる光の柱
			var u := fposmod(i * 0.618 + time * 1.4, 1.0)
			var x := hero.x + (i - 4.5) * 24.0
			draw_line(Vector2(x, 620.0 - 420.0 * u), Vector2(x, 620.0 - 420.0 * u - 90.0), Color(tint, 0.6 * go * sin(u * PI)), 5.0, true)
		_draw_bolts(tint, go * smoothstep(7.8, 8.0, time), 4)
		return
	var t: float = time - F.LOCK
	var fade := 1.0 - smoothstep(0.35, 0.58, t)
	_rays(MID, t * 1.4, 24, 0.24 * fade, 0.0)
	for i in 4:
		var late := t - i * 0.07
		if late > 0.0:
			_ring(MID, 1500.0 * late, 22.0 * fade, Color(_hue(i * 0.22, 0.5), 0.85 * fade))
	_glow(MID, 520, Color("ffc860"), 0.55 * exp(-t * 5.0))
	for i in 26:
		var a := i * 2.4
		var out := (180.0 + 700.0 * fposmod(i * 0.618, 1.0)) * (1.0 - exp(-t * 6.0))
		_star(MID + Vector2.from_angle(a) * out, 46.0 * fade * (0.6 + 0.6 * fposmod(i * 0.37, 1.0)), Color(_hue(i * 0.09, 0.35), fade), t * 3.0 + i)


## 虹色の筋。となりと少しずつ色が違い、ゆっくり回る
func _rays(at: Vector2, turn: float, count: int, power: float, shift: float) -> void:
	for i in count:
		var a := TAU * i / count + turn
		var tint := _hue(float(i) / count * 2.0 + shift, 0.7)
		draw_polygon(PackedVector2Array([at, at + Vector2.from_angle(a) * 1150, at + Vector2.from_angle(a + TAU / count * 0.5) * 1150]), PackedColorArray([Color(tint, power), Color(tint, power * 0.35), Color(tint, power * 0.35)]))


func _draw_win(t: float) -> void:
	var on := smoothstep(0.1, 0.5, t)
	var c := Vector2(640, 330)
	_rays(c, t * 0.25, 14, 0.15 * on, t * 0.35)
	for i in 3: # 爆発の輪
		var late := t - i * 0.12
		if late > 0.0 and late < 0.9:
			_ring(c + Vector2(30, 40), 1300.0 * late, 34.0 * (1.0 - late / 0.9), Color(_hue(0.1 + i * 0.3, 0.45), 0.8 * (1.0 - late / 0.9)))
	for i in 4: # 下から振れる照明
		var x := 130.0 + i * 340.0
		var a := -PI / 2.0 + 0.5 * sin(t * 1.9 + i * 1.3)
		var tint := _hue(i * 0.15 + t * 0.4, 0.65)
		var from := Vector2(x, 735)
		draw_polygon(PackedVector2Array([from, from + Vector2.from_angle(a - 0.09) * 900, from + Vector2.from_angle(a + 0.09) * 900]), PackedColorArray([Color(tint, 0.26 * on), Color(tint, 0.0), Color(tint, 0.0)]))
		_glow(from, 90, tint, 0.5 * on)
	# 音楽の拍に合わせて、真ん中がふくらむ（0.4秒に1回）
	var beat := exp(-fposmod(t - 0.12, 0.4) * 7.0) * float(t > 0.12) * (1.0 - smoothstep(3.6, 4.2, t))
	_glow(c, 620, Color("ff9a3a"), 0.14 * beat)
	for one: Array in FIREWORKS:
		_firework(t - one[0], one[1], one[2], one[3])
	for i in 12: # またたく星
		var phase := fposmod(t * (0.9 + 0.5 * fposmod(i * 0.37, 1.0)) + i * 0.618, 1.0)
		var spot := int(t * (0.9 + 0.5 * fposmod(i * 0.37, 1.0)) + i * 0.618)
		var at := Vector2(fposmod((i * 7 + spot * 13) * 0.618, 1.0) * 1200 + 40, fposmod((i * 3 + spot * 5) * 0.379, 1.0) * 640 + 40)
		_star(at, 38.0 * sin(phase * PI) * (0.5 + 0.7 * fposmod(i * 0.77, 1.0)), Color(_hue(i * 0.11 + t * 0.2, 0.3), sin(phase * PI) * on), i)


func _firework(t: float, at: Vector2, hue: float, big: float) -> void:
	if t < 0.0 or t > 1.3:
		return
	var fade := 1.0 - smoothstep(0.35, 1.3, t)
	_glow(at, 230.0 * big, _hue(hue, 0.5), 0.75 * exp(-t * 7.0))
	for ring in 2:
		for i in 26:
			var a := TAU * i / 26.0 + ring * 0.12
			var out := (210.0 if ring == 0 else 125.0) * big * (1.0 - exp(-t * 4.2))
			var p := at + Vector2.from_angle(a) * out + Vector2(0, 90.0 * t * t)
			var tail := at + Vector2.from_angle(a) * out * (0.80 - 0.1 * fade) + Vector2(0, 80.0 * t * t)
			var tint := _hue(hue + ring * 0.12, 0.6)
			draw_line(tail, p, Color(tint, 0.8 * fade), 4.0, true)
			_glow(p, 15.0 * big, tint.lightened(0.5), fade)


## 三日月の形の、斬った跡
func _crescent(t: float, at: Vector2, turn: float, big: float, tint: Color, side: float) -> void:
	if t < -0.03 or t > 0.32:
		return
	var run := clampf((t + 0.03) / 0.10, 0.0, 1.0)
	var fade := 1.0 - smoothstep(0.08, 0.32, t)
	for one: Array in [[1.0, Color(tint, 0.55 * fade)], [0.5, Color(1, 1, 1, 0.9 * fade)]]:
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for i in 21:
			var u := i / 20.0
			var a := turn + side * (-1.35 + 2.7 * u * run)
			var thick: float = 78.0 * sin(u * PI) * one[0] * fade
			var dir := Vector2.from_angle(a) * Vector2(1.0, 0.62)
			outer.append(at + dir * (big + 40.0 * (1.0 - fade)))
			inner.append(at + dir * (big + 40.0 * (1.0 - fade) - thick - 1.0))
		for i in 20:
			draw_primitive(PackedVector2Array([outer[i], outer[i + 1], inner[i + 1], inner[i]]), PackedColorArray([one[1], one[1], one[1], one[1]]), PackedVector2Array())


## ぶつかった所の、光と火花
func _impact(t: float, at: Vector2, big: float, tint: Color) -> void:
	if t < 0.0 or t > 0.5:
		return
	var fade := 1.0 - t / 0.5
	_glow(at, 300.0 * big * (0.5 + t), tint, 0.85 * fade * fade)
	_glow(at, 90.0 * big, Color.WHITE, exp(-t * 16.0))
	_star(at, 230.0 * big * exp(-t * 11.0), Color.WHITE, 0.4)
	_ring(at, 620.0 * big * t, 16.0 * fade, Color(tint, 0.75 * fade))
	for i in int(16 * big):
		var dir := Vector2.from_angle(i * 2.4 + big)
		var far := 60.0 + (420.0 + 520.0 * fposmod(i * 0.618, 1.0)) * big * (1.0 - exp(-t * 5.0)) * 0.6
		draw_line(at + dir * far + Vector2(0, 240.0 * t * t), at + dir * (far + 90.0 * fade) + Vector2(0, 240.0 * t * t), Color(tint.lightened(0.35), fade), 5.0 * fade + 1.0, true)
