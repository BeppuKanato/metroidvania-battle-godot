class_name BossArt
extends RefCounted
## 中ボスの絵。どの攻撃が来るかを、構えだけで見分けられるようにする。
##   衝撃波=両腕を振り上げる　突進=低く構えて角が光る　弾=頭上に光を集める　隙=膝をついて星が回る

const FOOT := 14.4  ## 体の中心から足元まで


static func draw(on: CanvasItem, b: Fighter, frame: int, tint: Color, flash: bool) -> void:
	var big := b.tall / Boss.TALL
	on.draw_set_transform(Vector2(0, FOOT * (1.0 - big)), 0.0, Vector2.ONE * big) # 番人の王は、足元をそろえて大きく描く
	var s := b.boss
	var kind: Dictionary = Boss.KINDS[s.kind]
	var stone: Color = Color(2.0, 1.9, 1.8) if flash else (kind.color as Color) * tint
	if s.king and not flash:
		stone = Color("b08a3e") * tint
	var dark := stone.darkened(0.35)
	var glow: Color = Color(2.6, 0.7, 0.4) if s.angry else kind.glow
	var f := float(b.face)
	var ready := 1.0 - clampf(b.warn / 40.0, 0.0, 1.0) if b.warn > 0 else 0.0
	var breath := sin(frame * 0.05) * 1.5
	var step := sin(frame * 0.12) * 4.0 if s.move == &"" and not s.tired else 0.0

	# 体の傾きと高さ
	var low := 0.0
	var lean := 0.0
	if s.tired:
		low = 16.0
		lean = f * 9.0
	elif s.move == &"charge":
		low = 12.0
		lean = f * (16.0 if b.warn == 0 else 6.0)
	elif s.move == &"slam" and b.warn == 0:
		low = 9.0
	var hip := Vector2(0, FOOT - 28.0 + low * 0.5)
	var chest := hip + Vector2(lean, -26.0 + low * 0.5 + breath)
	var head := chest + Vector2(f * 9.0 + lean * 0.4, -20.0 + low * 0.15)

	# 足
	for side: float in [-1.0, 1.0]:
		var foot := Vector2(side * 14.0 + step * side, FOOT)
		on.draw_line(hip + Vector2(side * 10.0, 0), foot + Vector2(0, -5), dark, 14.0)
		on.draw_rect(Rect2(foot + Vector2(-11, -8), Vector2(22, 8)), stone.darkened(0.15))
	# 腕（奥 → 体 → 手前）
	var hands := _hands(b, chest, frame)
	_arm(on, chest + Vector2(-f * 20.0, -6), hands[1], dark, stone.darkened(0.25))
	on.draw_colored_polygon(PackedVector2Array([
		hip + Vector2(-17, 4), hip + Vector2(17, 4), chest + Vector2(31, -6), chest + Vector2(22, -21), chest + Vector2(-22, -21), chest + Vector2(-31, -6)]), stone)
	on.draw_colored_polygon(PackedVector2Array([
		chest + Vector2(-31, -6), chest + Vector2(-22, -21), chest + Vector2(22, -21), chest + Vector2(31, -6), chest + Vector2(0, -12)]), stone.lightened(0.14))
	for crack: Array in [[Vector2(-14, 2), Vector2(-4, 14)], [Vector2(12, 0), Vector2(5, 12)], [Vector2(-4, 14), Vector2(5, 12)]]:
		on.draw_line(chest + crack[0], chest + crack[1], glow * (0.5 + 0.5 * ready), 2.0)
	on.draw_circle(chest + Vector2(0, 4), 6.0 + ready * 4.0 + sin(frame * 0.2), glow)
	_head(on, b, head, stone, glow, ready)
	_arm(on, chest + Vector2(f * 20.0, -6), hands[0], stone.darkened(0.1), stone.lightened(0.08))

	if s.move == &"volley": # 頭上に集まる光
		var at := Vector2(f * 16.0, FOOT - Boss.TALL * Maze.PIXELS - 2.0)
		var size := 5.0 + ready * 13.0 if b.warn > 0 else 10.0
		on.draw_circle(at, size, Color(glow, 0.9))
		on.draw_arc(at, size + 8.0 * (1.0 - ready), 0, TAU, 24, glow, 2.0)
	if s.tired: # 隙がある印
		for i in 3:
			var a := frame * 0.08 + TAU * i / 3.0
			on.draw_circle(head + Vector2(cos(a) * 22.0, -18.0 + sin(a) * 5.0), 3.5, Color(2.3, 2.0, 0.8))
	if s.king: # 王冠
		var crown := head + Vector2(0, -12)
		on.draw_colored_polygon(PackedVector2Array([crown + Vector2(-13, 2), crown + Vector2(-15, -14), crown + Vector2(-7, -6), crown + Vector2(0, -18), crown + Vector2(7, -6), crown + Vector2(15, -14), crown + Vector2(13, 2)]), Color(2.2, 1.7, 0.6))
	on.draw_set_transform(Vector2.ZERO)


## [手前の手, 奥の手]
static func _hands(b: Fighter, chest: Vector2, frame: int) -> Array[Vector2]:
	var s := b.boss
	var f := float(b.face)
	var swing := sin(frame * 0.12) * 5.0
	match s.move:
		&"slam":
			if b.warn > 0:
				return [chest + Vector2(f * 20.0, -48.0), chest + Vector2(-f * 10.0, -48.0)]
			return [Vector2(f * 34.0, FOOT - 6.0), Vector2(f * 14.0, FOOT - 6.0)]
		&"charge": return [chest + Vector2(-f * 18.0, 18.0), chest + Vector2(-f * 34.0, 14.0)]
		&"volley": return [Vector2(f * 26.0, FOOT - Boss.TALL * Maze.PIXELS + 12.0), chest + Vector2(-f * 32.0, 16.0)]
	if s.tired:
		return [Vector2(f * 30.0, FOOT - 6.0), Vector2(-f * 20.0, FOOT - 6.0)]
	return [chest + Vector2(f * 30.0, 24.0 + swing), chest + Vector2(-f * 30.0, 24.0 - swing)]


static func _arm(on: CanvasItem, from: Vector2, to: Vector2, color: Color, fist: Color) -> void:
	on.draw_line(from, to, color, 11.0)
	on.draw_circle(from, 9.0, color)
	on.draw_circle(to, 10.0, fist)


static func _head(on: CanvasItem, b: Fighter, at: Vector2, stone: Color, glow: Color, ready: float) -> void:
	var f := float(b.face)
	on.draw_colored_polygon(PackedVector2Array([at + Vector2(-11, 9), at + Vector2(11, 9), at + Vector2(13, -4), at + Vector2(6, -11), at + Vector2(-6, -11), at + Vector2(-13, -4)]), stone.lightened(0.05))
	match b.boss.kind:
		&"horn":
			var hot := glow if b.boss.move == &"charge" else Color("e6d9bd")
			for x: float in [2.0, 10.0]:
				on.draw_colored_polygon(PackedVector2Array([at + Vector2(f * x - 4, -7), at + Vector2(f * x + 4, -7), at + Vector2(f * (x + 13), -25 + x)]), hot)
		&"lamp":
			on.draw_line(at + Vector2(0, -10), at + Vector2(0, -18), stone, 3.0)
			on.draw_circle(at + Vector2(0, -21), 5.0 + ready * 3.0, glow)
		&"quake":
			on.draw_rect(Rect2(at + Vector2(-15, -14), Vector2(30, 7)), stone.darkened(0.3))
	on.draw_line(at + Vector2(f * 1.0, 0), at + Vector2(f * 11.0, 0), glow if not b.boss.tired else stone.darkened(0.5), 4.0)
