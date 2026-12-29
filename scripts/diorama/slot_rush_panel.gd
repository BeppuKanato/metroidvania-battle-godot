class_name SlotRushPanel
extends SlotPanel
## 「進撃」の台。リールの後ろが光り、そろった冠が飛び出す。

const R := preload("res://scripts/diorama/slot_rush.gd")

var stage: Node3D


func _spin(reel: int) -> float:
	var at := float(STRIP.find(R.RESULTS[0][reel]))
	for i in R.SPINS.size():
		var from: float = R.SPINS[i]
		if time < from:
			break
		var to: float = R.stop_at(i, reel)
		var goal := at + 6.0 + reel * 3.0
		goal += fposmod(STRIP.find(R.RESULTS[i + 1][reel]) - goal, 6.0)
		if time < to:
			return lerpf(at, goal, (time - from) / (to - from))
		at = goal
		if time - to < 0.3:
			return at + 0.18 * exp(-(time - to) * 14.0) * sin((time - to) * 34.0)
	return at


func _draw() -> void:
	var rise := 380.0 * pow(1.0 - clampf((time - 0.55) / 0.35, 0.0, 1.0), 2.0) # 下からせり上がる
	draw_set_transform(Vector2(0, rise))
	_draw_glow_body()
	for r in 3:
		_draw_reel(r)
	_draw_marks()
	_draw_button()
	draw_set_transform(Vector2.ZERO)
	_draw_leap()


func _draw_glow_body() -> void:
	var k := R.stage_of(time)
	var tint: Color = R.HUES[k]
	_paper(Rect2(-20, TOP - 4, 1320, 420), GOLD, 28)
	_paper(Rect2(-20, TOP + 6, 1320, 420), tint.darkened(0.62), 24)
	_paper(Rect2(0, TOP + 16, 1280, 420), tint.darkened(0.48), 20)
	for i in 40: # ふちのランプ。虹色で走る
		var on := 0.35 + 0.65 * maxf(0.0, sin(i * 0.8 - time * 8.0))
		var one := Color.from_hsv(fposmod(i / 40.0 * 2.0 - time * 0.8, 1.0), 0.6, 1.0)
		var at := Vector2(16.0 + i * 32.0, TOP + 1.0)
		draw_circle(at, 10.0, Color(one, 0.4 * on), true, -1, true)
		draw_circle(at, 5.5, Color("8a5a24").lerp(one.lightened(0.4), on), true, -1, true)
	# 残りの回数
	var left := 20
	for i in 4:
		left -= int(time > R.SPINS[i])
	if k > 0:
		left = 20 - int((time - R.STAGES[k][0]) * 7.5)
	_paper(Rect2(452, TOP + 14, 376, 46), tint.darkened(0.75), 23)
	_text("進撃　残り%d回" % maxi(left, 1), Vector2(640, TOP + 49), 30, Color("fff3d8"))
	# 台のまわりを、虹の枠が回る
	for i in 48:
		var u := i / 48.0
		var edge := Rect2(370, 464, 540, 250)
		var around := (edge.size.x + edge.size.y) * 2.0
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
		draw_circle(at, 13.0, Color(Color.from_hsv(fposmod(u * 2.0 - time * 0.9, 1.0), 0.65, 1.0), 0.75), true, -1, true)
	_paper(Rect2(376, 470, 528, 238), GOLD, 26)
	_paper(Rect2(383, 477, 514, 224), tint.darkened(0.7), 20)


func _draw_marks() -> void:
	for i in R.SPINS.size():
		var crown: bool = R.RESULTS[i + 1][0] == 2
		for r in 3:
			var t: float = time - (R.stop_at(i, 2) if crown else R.stop_at(i, r))
			if t < 0.0 or t > 0.6 or not (crown or R.RESULTS[i + 1][r] == 0):
				continue
			var fade := 1.0 - t / 0.6
			_paper(Rect2(Vector2(REELS[r] - 78, 530), Vector2(156, 118)), Color(Color("ffc23a"), 0.55 * fade), 16)
			_mark(R.RESULTS[i + 1][r], Vector2(REELS[r], 589 - 26.0 * sin(minf(t / 0.3, 1.0) * PI)), 47.0 * (1.0 + 0.45 * sin(minf(t / 0.3, 1.0) * PI)), 1.0, 1.0, 0.35 * fade)
		if crown and time > R.stop_at(i, 1) and time < R.stop_at(i, 2): # あと1つ
			var box := StyleBoxFlat.new()
			box.draw_center = false
			box.set_corner_radius_all(18)
			box.set_border_width_all(9)
			box.border_color = Color("ff5a48").lerp(Color("ffd23f"), 0.5 + 0.5 * sin(time * 24.0))
			draw_style_box(box, Rect2(Vector2(REELS[2] - 86, 477), Vector2(172, 224)))


func _draw_button() -> void:
	var press := 0.0
	var stopping := false
	for i in R.SPINS.size():
		stopping = stopping or time > R.SPINS[i] + 0.05 and time < R.stop_at(i, 2)
		for at: float in [R.SPINS[i], R.stop_at(i, 0), R.stop_at(i, 1), R.stop_at(i, 2)]:
			press = maxf(press, smoothstep(-0.08, 0.0, time - at) * (1.0 - smoothstep(0.05, 0.14, time - at)))
	var c := Vector2(1080, 575)
	draw_circle(c + Vector2(0, 12), 84, Color(0, 0, 0, 0.35), true, -1, true)
	draw_circle(c + Vector2(0, 8), 76, Color("b04a2c"), true, -1, true)
	draw_circle(c + Vector2(0, -6 + 12 * press), 76, Color("ffd23f") if stopping else Color("ff8a4a"), true, -1, true)
	_text("止める" if stopping else "まわす", c + Vector2(0, 9 + 12 * press), 44, Color.WHITE, 12, Color("a8401e"))
	for i in R.GAINS.size(): # 左に、この1回で増えた枚数
		var t: float = time - R.GAINS[i][0]
		if t > 0.0 and t < 1.1:
			var big: bool = R.GAINS[i][1] > 20
			var pop := 1.0 + 0.8 * exp(-t * 9.0)
			_text("＋%d" % R.GAINS[i][1], Vector2(200, 600 - 20.0 * t), int((92 if big else 60) * pop), Color("ffd23f"), 18, INK)
	if R.stage_of(time) > 0:
		_text("＋%d" % R.BONUS[R.stage_of(time)], Vector2(200, 600), int(92 + 10 * sin(time * 16.0)), Color("ffd23f"), 18, INK)


## 冠3つが飛び出し、主人公の頭の上で1つになる
func _draw_leap() -> void:
	for i in R.SPINS.size():
		if R.RESULTS[i + 1][0] != 2:
			continue
		var t: float = time - R.stop_at(i, 2)
		if t < 0.0 or t > 0.75:
			continue
		var goal: Vector2 = stage.on_screen(R.hero_at(time) + Vector3(0.1, 2.5, 0))
		for r in 3:
			for k in [2, 1, 0]:
				var u := clampf(t / 0.26 - k * 0.1, 0.0, 1.0)
				if u < 1.0:
					_mark(2, Vector2(REELS[r], 589).lerp(goal, u * u) - Vector2(0, 60.0 * sin(u * PI)), 47.0 * (1.0 + 0.6 * sin(u * PI)), 1.0, 1.0 - 0.3 * k, 0.3)
		var pop := smoothstep(0.24, 0.32, t) * (1.0 - smoothstep(0.55, 0.75, t))
		if pop > 0.0:
			_mark(2, goal, 74.0 * (pop + 0.4 * exp(-(t - 0.26) * 10.0)), 1.0, pop, 0.3)
