class_name SlotDoorLights
extends SlotLights
## 「ふだん」と「扉の前」の光。ふだんはほとんど光らせず、扉の光を強く感じさせる。

const W := preload("res://scripts/diorama/slot_walk.gd")

var stage: Node3D


func _draw() -> void:
	for one: Array in W.lamps(): # 灯りが着いた所の、小さな光
		var t: float = time - one[0] - W.FLY
		if t > 0.0 and t < 0.5:
			_glow(SlotPanel.seat(one[2]), 110.0, Color("ffc05a"), 0.8 * (1.0 - t / 0.5))
	var won: float = time - W.stop_at(1, 2) - 0.2
	if won > 0.0 and won < 0.9:
		for i in 9:
			var a := i * 2.4
			_star(stage.on_screen(Vector3(10.75, -2.2, 0)) + Vector2.from_angle(a) * (40.0 + 130.0 * won), 24.0 * (1.0 - won / 0.9), Color("ffe9a0"), i)
	_draw_ring()
	if time > W.PUSH[0]:
		_draw_crack()
	_draw_edge()


## 灯り10個が台から飛び立ち、扉のまわりに1つずつともる
func _draw_ring() -> void:
	for i in 10:
		var at: float = W.CIRCLE + i * 0.12
		var home: Vector2 = stage.on_screen(W.ring_at(i))
		var u := clampf((time - W.HUSH - 0.05 * i) / (at + 0.35 - W.HUSH - 0.05 * i), 0.0, 1.0)
		if u <= 0.0:
			continue
		if u < 1.0:
			var go := u * u * (3.0 - 2.0 * u)
			for k in 7:
				var late := maxf(0.0, go - k * 0.018)
				var p := SlotPanel.seat(i).lerp(home, late) + Vector2(sin(late * 7.0 + i) * 70.0 * sin(late * PI), -60.0 * sin(late * PI))
				_glow(p, 44.0 - k * 5.0, Color("ffc860"), 0.8 - k * 0.11)
			_glow(SlotPanel.seat(i).lerp(home, go) + Vector2(sin(go * 7.0 + i) * 70.0 * sin(go * PI), -60.0 * sin(go * PI)), 15.0, Color.WHITE)
			continue
		var t := time - at - 0.35
		_glow(home, 46.0 + 70.0 * exp(-t * 6.0), Color("ffb84a"), 0.65 + 0.3 * exp(-t * 6.0))
		_ring(home, 90.0 * (1.0 - exp(-t * 6.0)), 3.0, Color(1.0, 0.8, 0.4, 0.6 * exp(-t * 6.0)))


## すき間からもれる光。押されるたびに、太く、色が変わる
func _draw_crack() -> void:
	var tint: Color = W.heat(time)
	var top: Vector2 = stage.on_screen(W.GATE + Vector3(0, 4.5, 0.1))
	var foot: Vector2 = stage.on_screen(W.GATE + Vector3(0, 0.05, 0.1))
	var mid := (top + foot) / 2.0
	var open := smoothstep(0.0, 9.0, W.opened(time))
	var go := smoothstep(W.OPEN, W.OPEN + 0.7, time)
	var hit := 0.0
	for at: float in W.PUSH:
		if time >= at:
			hit = exp(-(time - at) * 3.5)
	# 床と手前へ伸びる光の筋
	for i in 13:
		var a := (i - 6) * 0.23 + 0.05 * sin(time * 1.7 + i)
		var wide := 0.035 + 0.05 * fposmod(i * 0.618, 1.0)
		var power := (0.10 + 0.20 * open + 0.24 * hit) * (1.0 - 0.5 * go)
		for s: float in [-1.0, 1.0]:
			var from := mid + Vector2(s * (5.0 + 130.0 * go), (i - 6) * 28.0)
			var dir := a if s > 0.0 else PI - a
			draw_polygon(PackedVector2Array([from, from + Vector2.from_angle(dir - wide) * 760.0, from + Vector2.from_angle(dir + wide) * 760.0]), PackedColorArray([Color(tint, power), Color(tint, 0.0), Color(tint, 0.0)]))
	if go < 1.0: # すき間そのもの
		for one: Array in [[3.2, Color(tint, 0.45 * (1.0 - go))], [1.0, Color(tint.lerp(Color.WHITE, 0.75), 1.0 - go)]]:
			var wide: float = (2.0 + 9.0 * open + 9.0 * hit) * one[0]
			draw_colored_polygon(PackedVector2Array([top, mid + Vector2(wide, 0), foot + Vector2(wide * 0.8, 0), foot - Vector2(wide * 0.8, 0), mid - Vector2(wide, 0)]), one[1])
	for i in 9: # すき間に沿った、強い光
		_glow(top.lerp(foot, i / 8.0), 46.0 + 80.0 * open + 80.0 * hit, tint, (0.28 + 0.35 * hit) * (1.0 - go))
	for at: float in W.PUSH:
		var t := time - at
		if t > 0.0 and t < 0.7:
			var fade := 1.0 - t / 0.7
			_ring(mid, 100.0 + 900.0 * t, 14.0 * fade, Color(tint, 0.7 * fade))
			for i in 16:
				var a := i * 2.4
				_star(mid + Vector2.from_angle(a) * (90.0 + 620.0 * t * (0.5 + 0.7 * fposmod(i * 0.618, 1.0))), 32.0 * fade, Color(tint.lightened(0.5), fade), i + t)
	_glow(mid + Vector2(0, 40), 330.0, tint.lerp(Color("ffc070"), 0.5), 0.55 * go)
	_glow(mid, 640.0, tint, 0.22 * go)
	var gaze := time - W.GAZE # 敵の目
	if gaze > 0.0:
		for s: float in [-1.0, 1.0]:
			var eye: Vector2 = stage.on_screen(stage.foe._head.global_transform * Vector3(s * 0.1, 0.0, 0.3))
			_glow(eye, 60.0 + 90.0 * exp(-gaze * 5.0), Color("ff4a3a"), 0.9)
			_star(eye, 110.0 * exp(-gaze * 4.0), Color("ffd0c0"), 0.2)
	# 最後は光にのまれて、戦いへ
	var gone := smoothstep(W.END - 0.45, W.END, time)
	draw_rect(Rect2(Vector2.ZERO, size), Color(Color("ffe8dc"), gone))


## ふちのランプ。扉が押されてから、下から順にともる
func _draw_edge() -> void:
	var level := 0.0
	for i in 3:
		level += 0.3 * smoothstep(W.PUSH[i], W.PUSH[i] + 0.25, time)
	level += 0.3 * smoothstep(W.OPEN, W.OPEN + 0.4, time)
	if level <= 0.0:
		return
	var tint: Color = W.heat(time)
	for s: float in [17.0, 1263.0]:
		for i in 15:
			var up := i / 14.0
			var on := smoothstep(up - 0.05, up + 0.05, level) * (0.6 + 0.4 * sin(up * 16.0 - time * 7.0))
			var at := Vector2(s, 690.0 - 660.0 * up)
			_glow(at, 42.0, tint, on * 0.8)
			_glow(at, 13.0, tint.lerp(Color.WHITE, 0.65), on)
