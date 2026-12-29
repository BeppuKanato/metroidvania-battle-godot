class_name SlotBossLights
extends SlotLights
## ボス戦の光。斬った弧、走った跡、ぶつかった火花、敵の赤い気。

const B := preload("res://scripts/diorama/slot_boss.gd")
## 斬った弧。[秒, 敵からのずれ, 向き, 大きさ, 色, 回る向き]
const CUTS := [
	[4.25, Vector2(0, 0), -0.4, 210.0, "8fd8ff", 1.0], [4.57, Vector2(0, -20), 2.6, 220.0, "8fd8ff", -1.0], [4.87, Vector2(0, 10), 0.5, 240.0, "a8e8ff", 1.0],
	[5.17, Vector2(-10, 0), -1.4, 260.0, "c8f4ff", -1.0], [5.95, Vector2(0, -30), 1.2, 300.0, "ffe9a0", 1.0], [14.70, Vector2(0, 0), 0.0, 320.0, "ffe08a", 1.0]]

var stage: Node3D


func _draw() -> void:
	_draw_sides()
	_draw_trail()
	_draw_rage()
	_draw_moment()
	for one: Array in CUTS:
		_crescent(time - one[0], stage.on_screen(stage.foe.position + Vector3(0, 1.3, 0.3)) + one[1], one[2], one[3], Color(one[4]), one[5])
	for at: float in [B.CHAIN[0], B.CHAIN[1], B.CHAIN[2], B.CHAIN[3]]:
		_impact(time - at, stage.on_screen(stage.foe.position + Vector3(-0.2, 1.3, 0.4)), 1.0, Color("9fdcff"))
	for i in 6: # 絵を止めるたびの、つばぜり合い
		var at: Vector2 = stage.on_screen(Vector3(0.15 if i % 2 == 0 else 0.4, 1.25, 0.5))
		_impact(time - B.CLASHES[i], at, 1.0 + 0.35 * (i % 2), Color("ffe2b0"))
		_crescent(time - B.CLASHES[i], at + Vector2(-60, 0), -0.5 if i % 2 == 0 else 0.5, 170.0, Color("8fd8ff"), 1.0 if i % 2 == 0 else -1.0)
		_crescent(time - B.CLASHES[i], at + Vector2(60, 0), 2.7 if i % 2 == 0 else 3.6, 190.0, Color("ff7a6a"), -1.0 if i % 2 == 0 else 1.0)
	_impact(time - B.SLAM, stage.on_screen(Vector3(3.0, 0.4, 0.4)), 1.9, Color("ffd890"))
	_impact(time - B.LANDING, stage.on_screen(Vector3(2.75, 0.2, 0.4)), 1.7, Color("ff9a7a"))
	_impact(time - B.QUAKE, stage.on_screen(Vector3(1.2, 0.2, 0.4)), 1.9, Color("ff6a5a"))
	_impact(time - B.BLOWN, stage.on_screen(Vector3(-2.6, 1.0, 0.4)), 1.3, Color("ff8a6a"))
	_impact(time - B.WALL, stage.on_screen(Vector3(-5.8, 1.9, -0.8)), 1.2, Color("d8c8ff"))
	for at: float in B.BLOCKS:
		_impact(time - at, stage.on_screen(stage.me.position + Vector3(0.95, 1.1, 0.5)), 1.1, Color("8fb8ff"))
	_impact(time - B.PARRY, stage.on_screen(Vector3(-2.6, 1.35, 0.5)), 2.6, Color("ffe08a"))
	_impact(time - B.STAB, stage.on_screen(stage.foe.position + Vector3(0, 1.3, 0.4)), 2.1, Color("ffd76a"))
	for i in 3: # そろった瞬間、リールからの光
		var t: float = time - B.stop_at(i, 2) - 0.02
		if t > 0.0 and t < 0.6:
			var tint: Color = [Color("8fd8ff"), Color("ff5a48"), Color("ffd76a")][i]
			var fade := 1.0 - t / 0.6
			for k in 14:
				var a := -PI * (k + 0.5) / 14.0
				draw_polygon(PackedVector2Array([Vector2(640, 640), Vector2(640, 640) + Vector2.from_angle(a - 0.05) * 900.0, Vector2(640, 640) + Vector2.from_angle(a + 0.05) * 900.0]), PackedColorArray([Color(tint, 0.6 * fade), Color(tint, 0.0), Color(tint, 0.0)]))
			_ring(Vector2(640, 622), 160.0 + 900.0 * t, 14.0 * fade, Color(tint, 0.7 * fade))
			for k in 18:
				_star(Vector2(640, 610) + Vector2.from_angle(-PI * fposmod(k * 0.618, 1.0)) * (120.0 + 620.0 * t), 30.0 * fade, Color(tint.lightened(0.5), fade), k + t)
	var end := smoothstep(B.FINAL - 0.16, B.FINAL, time)
	draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.5 * end))


## ふちのランプ。ふだんより速く、期待の色で走る
func _draw_sides() -> void:
	var tint: Color = B.warmth(time)
	var hot := 0.6 + 0.4 * smoothstep(3.6, 4.2, time)
	for s: float in [17.0, 1263.0]:
		for i in 15:
			var y := 30.0 + 660.0 * i / 14.0
			var on := hot * (0.45 + 0.55 * sin(i * 1.1 - time * 9.0))
			_glow(Vector2(s, y), 42.0, tint, on * 0.8)
			_glow(Vector2(s, y), 13.0, tint.lerp(Color.WHITE, 0.65), on)


## 主人公が走った跡
func _draw_trail() -> void:
	var tint := Color("7fd0ff") if time < 12.0 else Color("ffc84a")
	if time > B.BLOWN and time < 10.3:
		tint = Color("ff7a6a")
	var before := Vector2.ZERO
	for k in 14:
		var p: Vector2 = stage.on_screen(B.along(B.ME_AT, time - k * 0.014) + Vector3(0, 0.85, 0.1))
		if k > 0 and p.distance_to(before) > 9.0:
			var fade := 1.0 - k / 14.0
			var wide := 62.0 * fade
			draw_line(before, p, Color(tint, 0.34 * fade), wide, true)
			draw_line(before, p, Color(1, 1, 1, 0.45 * fade), wide * 0.28, true)
		before = p


## 敵が力をためる、赤い気
func _draw_rage() -> void:
	var on := smoothstep(8.15, 8.45, time) * (1.0 - smoothstep(B.QUAKE, B.QUAKE + 0.3, time))
	if on > 0.01:
		var c: Vector2 = stage.on_screen(stage.foe.position + Vector3(0, 1.3, 0.2))
		_glow(c, 330.0, Color("ff3a2a"), 0.5 * on)
		for i in 26: # まわりから吸いこむ
			var u := fposmod(i * 0.618 + time * 1.9, 1.0)
			var dir := Vector2.from_angle(i * 2.4)
			draw_line(c + dir * lerpf(520.0, 90.0, u), c + dir * (lerpf(520.0, 90.0, u) + 90.0), Color(1.0, 0.35, 0.25, 0.7 * on * sin(u * PI)), 5.0, true)
		for s: float in [-1.0, 1.0]:
			var eye: Vector2 = stage.on_screen(stage.foe._head.global_transform * Vector3(s * 0.1, 0.0, 0.3))
			_star(eye, 95.0 * on, Color("ffb0a0"), time * 2.0)
	var dash := time - 12.62 # 敵が突っこんでくる
	if dash > 0.0 and dash < 0.9:
		var from: Vector2 = stage.on_screen(B.along(B.FOE_AT, time - 0.10) + Vector3(0, 1.2, 0))
		var to: Vector2 = stage.on_screen(stage.foe.position + Vector3(0, 1.2, 0))
		if from.distance_to(to) > 30.0:
			for i in 7:
				draw_line(from + Vector2(0, (i - 3) * 30.0), to + Vector2(0, (i - 3) * 30.0), Color(1.0, 0.35, 0.3, 0.4), 9.0, true)
	for i in 3: # 敵の剣の、赤い弧
		_crescent(time - B.BLOCKS[i], stage.on_screen(stage.foe.position + Vector3(-0.7, 1.2, 0.4)), [2.6, 3.6, 2.9][i], 230.0, Color("ff6a5a"), [1.0, -1.0, 1.0][i])
	_crescent(time - B.QUAKE, stage.on_screen(Vector3(1.2, 1.4, 0.4)), 2.2, 330.0, Color("ff5a48"), -1.0)


## 目立つ瞬間の、集中線。ためている時と、はじき返した時
func _draw_moment() -> void:
	var wait := smoothstep(3.6, 3.8, time) * (1.0 - smoothstep(4.08, 4.16, time))
	var parry := smoothstep(B.PARRY, B.PARRY + 0.05, time) * (1.0 - smoothstep(B.PARRY + 0.35, B.PARRY + 0.5, time))
	var power := maxf(wait, parry)
	if power > 0.01:
		var c: Vector2 = stage.on_screen(stage.me.position + Vector3(0.1, 1.0, 0.2))
		var tint := Color("8fd8ff") if wait > parry else Color("ffd76a")
		for i in 44:
			var a := i * 2.4 + floorf(time * 14.0) * 0.7
			var near := 260.0 + 130.0 * fposmod(i * 0.618, 1.0)
			var dir := Vector2.from_angle(a)
			var side := dir.orthogonal() * (4.0 + 12.0 * fposmod(i * 0.37, 1.0))
			draw_colored_polygon(PackedVector2Array([c + dir * near, c + dir * 1200.0 + side, c + dir * 1200.0 - side]), Color(tint, 0.34 * power))
		_glow(c, 260.0, tint, 0.5 * power)
