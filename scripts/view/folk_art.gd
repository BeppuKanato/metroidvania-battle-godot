class_name FolkArt
extends RefCounted
## 街の住民の絵。主人公と同じ描き方（輪郭線なし・べた塗り・丸い頭・三角の服）で、頭の物と服の色だけを変える。
## foot は足元の真ん中、size 1.0 で主人公の絵と同じ大きさ（高さ約70）。

const SKIN := Color("f4f1ea")
const FOLK := {
	&"baker": { cloth = Color("e8b45a"), hat = &"chef" },
	&"gardener": { cloth = Color("7fb069"), hat = &"straw" },
	&"band": { cloth = Color("d96b5b"), hat = &"feather" },
	&"dealer": { cloth = Color("3d3a5c"), hat = &"visor" },
	&"keeper": { cloth = Color("7a6ca8"), hat = &"horns" },
	&"agent": { cloth = Color("4f8fae"), hat = &"tall" },
	&"kid1": { cloth = Color("f0a8b4"), hat = &"ears" },
	&"kid2": { cloth = Color("8ecae6"), hat = &"tuft" },
	&"kid3": { cloth = Color("ffd27a"), hat = &"cone" },
}


## mood: calm、glad（笑う）、worry（困る）
static func draw(on: CanvasItem, foot: Vector2, size: float, who: StringName, face := 1.0, mood := &"calm", time := 0.0) -> void:
	var f: Dictionary = FOLK[who]
	var bob := sin(time * (5.0 if mood == &"glad" else 2.2) + who.length()) * (2.4 if mood == &"glad" else 1.0)
	on.draw_set_transform(foot, 0.0, Vector2(size * face, size))
	for x: float in [-6.0, 6.0]:
		Costume._oval(on, Costume.DARK, Vector2(x, -2), Vector2(4.5, 3.0))
	Costume._poly(on, f.cloth, [-6, -38 + bob, 6, -38 + bob, 17, -5, -17, -5])
	if who == &"baker":
		Costume._poly(on, SKIN, [-4, -32 + bob, 6, -32 + bob, 10, -8, -5, -8])
	elif who == &"dealer":
		Costume._poly(on, SKIN, [-3, -37 + bob, 7, -37 + bob, 3, -20 + bob])
		Costume._poly(on, Costume.RED, [-4, -36 + bob, 2, -33 + bob, -4, -30 + bob])
		Costume._poly(on, Costume.RED, [8, -36 + bob, 2, -33 + bob, 8, -30 + bob])
	var head := Vector2(0, -52 + bob)
	on.draw_circle(head, 17.0, SKIN)
	_face(on, head, mood)
	_hat(on, f.hat, head, f.cloth)
	on.draw_set_transform(Vector2.ZERO)


static func _face(on: CanvasItem, head: Vector2, mood: StringName) -> void:
	for x: float in [2.5, 11.0]:
		var at := head + Vector2(x, -1)
		match mood:
			&"glad": on.draw_arc(at + Vector2(0, 2), 3.2, PI, TAU, 10, Costume.DARK, 2.2)
			&"worry":
				on.draw_circle(at + Vector2(0, 1), 1.9, Costume.DARK)
				on.draw_line(at + Vector2(-3, -7 if x > 5.0 else -5), at + Vector2(3, -5 if x > 5.0 else -7), Costume.DARK, 1.6)
			_: on.draw_line(at + Vector2(0, -3.5), at + Vector2(0, 3.5), Costume.DARK, 3.0)
	match mood:
		&"glad": on.draw_arc(head + Vector2(7, 6), 3.4, 0.0, PI, 10, Costume.DARK, 1.8)
		&"worry":
			on.draw_arc(head + Vector2(7, 10), 2.6, PI, TAU, 10, Costume.DARK, 1.8)
			Costume._oval(on, Color("8ecae6"), head + Vector2(-9, -5), Vector2(2.4, 3.8))


static func _hat(on: CanvasItem, hat: StringName, head: Vector2, cloth: Color) -> void:
	var h := head
	match hat:
		&"chef":
			on.draw_rect(Rect2(h.x - 11, h.y - 24, 22, 11), Color.WHITE)
			for x: float in [-9.0, 0.0, 9.0]:
				on.draw_circle(h + Vector2(x, -27), 7.5, Color.WHITE)
		&"straw":
			Costume._oval(on, Color("e3bd6b"), h + Vector2(0, -10), Vector2(25, 5))
			Costume._oval(on, Color("e3bd6b"), h + Vector2(0, -15), Vector2(13, 10))
			on.draw_circle(h + Vector2(10, -13), 4.0, Color("f29ab0"))
		&"feather":
			Costume._oval(on, cloth.darkened(0.2), h + Vector2(0, -13), Vector2(17, 7))
			on.draw_line(h + Vector2(-8, -15), h + Vector2(-19, -31), Color("ffd27a"), 5.0)
		&"visor":
			on.draw_rect(Rect2(h.x - 16, h.y - 12, 31, 4), Color("2f7d5b"))
			Costume._poly(on, Color("3fa277"), [h.x + 1, h.y - 12, h.x + 14, h.y - 12, h.x + 25, h.y - 6, h.x + 4, h.y - 7])
		&"horns":
			for x: float in [-9.0, 9.0]:
				Costume._poly(on, cloth.lightened(0.45), [h.x + x - 4, h.y - 12, h.x + x + 4, h.y - 13, h.x + x * 1.6, h.y - 26])
		&"tall":
			on.draw_rect(Rect2(h.x - 10, h.y - 35, 20, 22), cloth.darkened(0.25))
			on.draw_rect(Rect2(h.x - 17, h.y - 15, 34, 4), cloth.darkened(0.25))
		&"ears":
			for x: float in [-10.0, 9.0]:
				on.draw_circle(h + Vector2(x, -14), 7.0, SKIN)
				on.draw_circle(h + Vector2(x, -14), 3.6, cloth)
		&"tuft":
			for i in 3:
				on.draw_line(h + Vector2(-3 + i * 3, -14), h + Vector2(-9 + i * 9, -25), cloth, 4.0)
		&"cone":
			Costume._poly(on, cloth, [h.x - 13, h.y - 10, h.x + 13, h.y - 11, h.x - 2, h.y - 34])
			on.draw_circle(h + Vector2(-2, -34), 4.0, Color.WHITE)


## 大会のコインと見間違えないように、街のお金は袋の絵にする
static func purse(on: CanvasItem, at: Vector2, size: float) -> void:
	var s := size / 2.0
	Costume._oval(on, Color("c98a4b"), at + Vector2(0, 0.22) * s, Vector2(0.85, 0.75) * s)
	Costume._poly(on, Color("c98a4b"), [at.x - 0.55 * s, at.y - 0.9 * s, at.x + 0.55 * s, at.y - 0.9 * s, at.x + 0.25 * s, at.y - 0.3 * s, at.x - 0.25 * s, at.y - 0.3 * s])
	on.draw_line(at + Vector2(-0.36, -0.42) * s, at + Vector2(0.36, -0.42) * s, Color("8a5a2c"), 0.2 * s)
	on.draw_circle(at + Vector2(0, 0.25) * s, 0.36 * s, Color("f7cf6a"))
