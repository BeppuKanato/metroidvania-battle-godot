class_name SlotBossBar
extends SlotFace
## ボス戦の、下の小さなリール。そろった絵が飛び出して、主人公や敵の技になる。

const B := preload("res://scripts/diorama/slot_boss.gd")
const STRIP := [0, 5, 3, 2, 1, 4]
const REELS := [500.0, 640.0, 780.0]
const ROW := 622.0

var stage: Node3D


func _spin(reel: int) -> float:
	var at := float(STRIP.find(B.SHOWN[0][reel]))
	for i in B.TURNS.size():
		var from: float = B.TURNS[i] + 0.04
		if time < from:
			break
		var to: float = B.stop_at(i, reel)
		var goal := at + 6.0 + reel * 6.0
		goal += fposmod(STRIP.find(B.SHOWN[i + 1][reel]) - goal, 6.0)
		if time < to:
			return lerpf(at, goal, (time - from) / (to - from))
		at = goal
		if time - to < 0.4:
			return at + 0.2 * exp(-(time - to) * 13.0) * sin((time - to) * 34.0)
	return at


func _draw() -> void:
	var born := smoothstep(1.5, 1.9, time)
	var sink := 0.0 # 技の間は下へよける
	for one: Array in [[3.75, 6.3], [8.35, 10.5], [12.65, 16.0]]:
		sink = maxf(sink, smoothstep(one[0], one[0] + 0.2, time) * (1.0 - smoothstep(one[1], one[1] + 0.25, time)))
	var drop := 190.0 * maxf(1.0 - born, sink)
	if drop < 185.0:
		draw_set_transform(Vector2(0, drop))
		_draw_bar()
		draw_set_transform(Vector2.ZERO)
	_draw_leap()
	if time > LANDING_NAME and time < 2.1:
		Shout.draw(self, "黒い騎士", Vector2(400, 200), 120, time - LANDING_NAME, 1.1, Color("ff6a5a"), Color("fff0ea"), Color("2a1030"))


const LANDING_NAME := 0.95


func _draw_bar() -> void:
	_paper(Rect2(404, ROW - 82, 472, 210), Color("e9b84a"), 30)
	_paper(Rect2(411, ROW - 75, 458, 210), Color("4a2030"), 25)
	for r in 3:
		var c := Vector2(REELS[r], ROW)
		var half := Vector2(62, 64)
		var done := -1
		for i in 3:
			if time > B.stop_at(i, r):
				done = i
		var near := false # あと1つでそろう
		for i in 3:
			near = near or r == 2 and time > B.stop_at(i, 1) and time < B.stop_at(i, 2)
		if near:
			var beat := 0.5 + 0.5 * sin(time * 20.0)
			_paper(Rect2(c - half - Vector2(12, 12), half * 2.0 + Vector2(24, 24)), Color(Color("ff5a48"), 0.45 + 0.35 * beat), 24)
			_paper(Rect2(c - half - Vector2(6, 6), half * 2.0 + Vector2(12, 12)), Color("ffd23f"), 19)
		_paper(Rect2(c - half, half * 2.0), Color("fdf6e6"), 14)
		var flash := 0.0
		if done >= 0:
			flash = exp(-(time - B.stop_at(done, 2)) * 5.0) if time > B.stop_at(done, 2) else 0.0
		if flash > 0.02:
			_paper(Rect2(c - half, half * 2.0), Color(Color("ffc23a"), flash), 14)
		var turned := _spin(r)
		var gone := false # 飛び出した後は、からになる
		for i in 3:
			gone = gone or time > B.stop_at(i, 2) + 0.16 and (i == 2 or time < B.TURNS[i + 1])
		for k in range(-1, 3):
			var i := floori(turned) + k
			var y := -(i - turned) * 84.0
			var s := minf(42.0, (half.y - 3.0 - absf(y)) / 0.95) if absf(y) > 20.0 else 42.0
			if s > 9.0 and not (gone and absf(y) < 20.0):
				_mark(STRIP[posmod(i, 6)], c + Vector2(0, y), s, 1.0, 1.0 if absf(y) < 40.0 else 0.6)
	# 止めるボタン。3回とも、自分で止める
	var press := 0.0
	var live := false
	for i in 3:
		live = live or time > B.TURNS[i] and time < B.stop_at(i, 2)
		for r in 3:
			var t: float = time - B.stop_at(i, r) + 0.03
			press = maxf(press, smoothstep(-0.08, 0.0, t) * (1.0 - smoothstep(0.06, 0.16, t)))
	var at := Vector2(1010, ROW + 6)
	draw_circle(at + Vector2(0, 10), 66, Color("2a1020"), true, -1, true)
	draw_circle(at + Vector2(0, 6), 60, Color("b8801e"), true, -1, true)
	draw_circle(at + Vector2(0, -6 + 11 * press), 60, Color("ffd23f") if live else Color("a08040"), true, -1, true)
	var text := "止める"
	var w := Shout.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
	draw_string(Shout.FONT, at + Vector2(-w / 2.0, 6 + 11 * press), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color("5a2c10"))


## そろった絵が、リールから飛び出す
func _draw_leap() -> void:
	for i in 3:
		var t: float = time - B.stop_at(i, 2) - 0.16
		if t < 0.0 or t > 0.62:
			continue
		var target: Vector2 = stage.on_screen(stage.foe.position + Vector3(0, 1.4, 0)) if i == 1 else stage.on_screen(stage.me.position + Vector3(0.0, 1.0, 0))
		for r in 3:
			var u := clampf((t - r * 0.05) / 0.42, 0.0, 1.0)
			if u >= 1.0:
				continue
			var from := Vector2(REELS[r], ROW)
			var up := from + Vector2((r - 1) * 130.0, -250.0)
			for k in [2, 1, 0]: # 残像
				var v := maxf(0.0, u - k * 0.05)
				v = v * v * (3.0 - 2.0 * v)
				var p := from.lerp(up, v).lerp(up.lerp(target, v), v)
				draw_set_transform(p, v * TAU * (1.0 if r != 1 else -1.0), Vector2.ONE * (1.0 + 1.5 * sin(v * PI)))
				_mark(B.SHOWN[i + 1][r], Vector2.ZERO, 44.0, 1.0, 1.0 - k * 0.34, 0.35 if i != 1 else 0.0)
		draw_set_transform(Vector2.ZERO)
	# 盾。主人公の前に大きく立ち、受けるたびに光り、はじき返して消える
	if time > 12.95 - 0.35 and time < B.PARRY + 0.25:
		var born := smoothstep(12.6, 12.8, time)
		var gone := smoothstep(B.PARRY, B.PARRY + 0.22, time)
		var hit := 0.0
		for at: float in [B.BLOCKS[0], B.BLOCKS[1], B.BLOCKS[2], B.PARRY]:
			if time >= at:
				hit = exp(-(time - at) * 9.0)
		var p: Vector2 = stage.on_screen(stage.me.position + Vector3(0.85, 1.05, 0.5)) + Vector2(-16.0 * hit, 0)
		_mark(4, p, (118.0 + 26.0 * hit) * born * (1.0 + 1.6 * gone), 1.0, 0.62 * (1.0 - gone), hit * 0.8)
