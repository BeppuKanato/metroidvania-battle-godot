class_name SlotRushLights
extends SlotLights
## 「進撃」の光。虹の筋、流れる線、斬った弧、メダルが上の枚数へ飛ぶ。

const R := preload("res://scripts/diorama/slot_rush.gd")
const BANK := Vector2(640, 66)

var stage: Node3D


func _draw() -> void:
	var k := R.stage_of(time)
	var c: Vector2 = stage.on_screen(R.hero_at(time) + Vector3(0, 1.0, 0))
	_rays(Vector2(640, 330), time * 0.3, 14, 0.07 + 0.035 * k, time * 0.3)
	for i in 34 + 8 * k: # 流れる線
		var u := fposmod(i * 0.618 - time * (1.6 + fposmod(i * 0.37, 1.0)), 1.0)
		var y := 20.0 + 370.0 * fposmod(i * i * 0.271, 1.0)
		var far := 90.0 + 190.0 * fposmod(i * 0.77, 1.0)
		var tint := _hue(i * 0.09 + time * 0.4, 0.35)
		draw_line(Vector2(-250.0 + 1750.0 * u, y), Vector2(-250.0 + 1750.0 * u + far, y), Color(tint, 0.30), 3.0, true)
	var trail: Color = [Color("ff9a6a"), Color("7fc8ff"), Color("c89aff"), Color("ffd24a")][k]
	for one in 9: # 主人公の後ろの、光の尾
		var fade := 1.0 - one / 9.0
		_glow(c + Vector2(-34.0 * one, 14.0 * sin(time * 16.0 - one * 0.8)), (70.0 + 14.0 * k) * fade + 14.0, trail, (0.42 - 0.09 * k) * fade * (1.0 if k == 0 else smoothstep(0.0, 2.0, float(one))))
	if k > 1:
		_glow(c, 190.0, trail, 0.09 + 0.05 * sin(time * 9.0))
	var list := R.hits()
	for i in list.size():
		var at := Vector3(list[i] * R.RUN + 1.0 + R.RUN * clampf(time - list[i], 0.0, 0.3), 0.7 + R.hero_at(list[i]).y * 0.8, 0.4)
		_impact(time - list[i], stage.on_screen(at), 0.85 if k == 0 else 0.6, trail.lightened(0.2))
		_crescent(time - list[i], c + Vector2(50, 0), [-0.5, 0.6][i % 2], 150.0 + 14.0 * k, trail.lightened(0.3), [1.0, -1.0][i % 2])
		_send(time - list[i] - 0.05, stage.on_screen(at), 5)
	for i in 3:
		var t: float = time - R.BEASTS[i]
		_impact(t, c + Vector2(250, -10), 1.5, Color("ffe09a"))
		_crescent(t, c + Vector2(120, 0), -0.3, 270.0, Color("fff0b0"), 1.0)
		_send(t - 0.08, c + Vector2(140, -10), 22)
	for i in R.SPINS.size():
		if R.RESULTS[i + 1][0] != 2:
			continue
		var t: float = time - R.stop_at(i, 2)
		if t > 0.0 and t < 0.9: # 冠。リールから虹が吹き上がる
			var fade := 1.0 - t / 0.9
			_rays(Vector2(640, 470), time * 0.7, 18, 0.42 * fade, time * 0.5)
			_ring(Vector2(640, 470), 1300.0 * t, 26.0 * fade, Color(1, 0.85, 0.4, 0.8 * fade))
			for j in 22:
				_star(Vector2(640, 440) + Vector2.from_angle(-PI * fposmod(j * 0.618, 1.0)) * (90.0 + 760.0 * t * (0.4 + fposmod(j * 0.37, 1.0))), 36.0 * fade, Color(_hue(j * 0.08, 0.3), fade), j + t * 3.0)
			_send(t - 0.1, Vector2(640, 470), 20)
	var whole: float = time - R.WHOLE # ダンジョン制覇。一番大きな光と花火
	if whole > 0.0 and whole < 2.2:
		var fade := 1.0 - smoothstep(1.2, 2.2, whole)
		_rays(Vector2(640, 225), time * 0.6, 22, 0.40 * fade, time * 0.5)
		for i in 3:
			var late := whole - 0.14 * i
			if late > 0.0 and late < 0.9:
				_ring(Vector2(640, 225), 1300.0 * late, 32.0 * (1.0 - late / 0.9), Color(_hue(i * 0.3, 0.45), 0.8 * (1.0 - late / 0.9)))
		for one: Array in [[0.1, Vector2(170, 130), 0.12], [0.3, Vector2(1110, 120), 0.92], [0.65, Vector2(110, 300), 0.55], [0.85, Vector2(1180, 300), 0.33], [1.15, Vector2(300, 90), 0.8]]:
			_firework(whole - one[0], one[1], one[2], 1.15)
	for i in 3: # 場面が変わる瞬間
		var t: float = time - R.STAGES[i + 1][0]
		if absf(t) < 0.4:
			var on := exp(-absf(t) * 11.0)
			draw_rect(Rect2(Vector2.ZERO, size), Color(trail.lightened(0.5), 0.75 * on))
			for j in 20:
				var y := 720.0 * fposmod(j * 0.618, 1.0)
				draw_line(Vector2(0, y), Vector2(1280, y), Color(1, 1, 1, 0.4 * on), 14.0, true)
	draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.92, 0.75, smoothstep(R.END - 0.4, R.END, time)))
	draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.95, 0.85, 0.9 * (1.0 - smoothstep(0.0, 0.35, time))))


## メダルの光が、上の枚数へ飛ぶ
func _send(t: float, from: Vector2, many: int) -> void:
	if t < 0.0 or t > 0.75:
		return
	for i in many:
		var u := clampf((t - i * 0.012) / 0.45, 0.0, 1.0)
		if u <= 0.0 or u >= 1.0:
			continue
		var side := Vector2.from_angle(i * 2.4) * (60.0 + 90.0 * fposmod(i * 0.618, 1.0))
		var p := from.lerp(from + side, minf(u * 3.0, 1.0)).lerp(BANK, u * u)
		_glow(p, 24.0, Color("ffc23a"), 0.95)
		_glow(p, 9.0, Color.WHITE)
