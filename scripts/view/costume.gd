class_name Costume
extends Node2D
## 着ている物の絵。キャラの絵（CharacterSprite）の子になって、頭の動きに合わせて動く。
## 描き方はキャラと同じで、輪郭線なし・べた塗り。頭の中心を (0, 0)、頭の半径を17として描く。

## 頭のてっぺんの高さ。元の絵（flutter）の6コマずつ
const TOPS := {
	&"idle": [20, 19, 17, 20, 22, 20],
	&"walk": [20, 23, 20, 20, 23, 19],
	&"fall": [17, 17, 17, 17, 17, 17],
}
const HEAD_X := 48.0
const RADIUS := 17.0

const GOLD := Color("f6ce68")
const BONE := Color("e9e2cf")
const STEEL := Color("8ea2b0")
const RED := Color("d9553c")
const WINE := Color("8c2f4c")
const DARK := Color("20282b")

var worn := {}
var behind := false      ## 体より奥に描く物（背中）の係か
var clock := 0.0


## キャラの絵に、手前と奥の2枚を付ける
static func attach(sprite: CharacterSprite, items: Dictionary) -> Array[Costume]:
	var out: Array[Costume] = []
	for back: bool in [true, false]:
		var layer := Costume.new()
		layer.worn = items
		layer.behind = back
		layer.show_behind_parent = back
		sprite.add_child(layer)
		out.append(layer)
	return out


func follow(sprite: CharacterSprite) -> void:
	position = Vector2(0, TOPS[sprite.animation][sprite.frame] + 16.5) - Vector2(0, CharacterSprite.FOOT_ORIGIN.y)
	scale.x = -1.0 if sprite.flip_h else 1.0
	clock += Mover.STEP
	queue_redraw()


func _draw() -> void:
	for place: StringName in [&"back", &"body", &"face", &"head"]:
		if worn.has(place) and (place == &"back") == behind:
			paint(self, worn[place], clock)


## 1つの品を描く。店の棚、壁画、左上の顔でも使う（置き場所は、先に draw_set_transform で決める）
static func paint(on: CanvasItem, item: StringName, time := 0.0) -> void:
	var sway := sin(time * 3.0)
	match item:
		&"straw":
			_poly(on, Color("e3bd6b"), [-13, -9, -12, -20, -5, -25, 5, -25, 12, -20, 13, -9])
			_poly(on, RED, [-13, -14, 13, -14, 13, -9, -13, -9])
			_poly(on, Color("cfa450"), [-27, -8, -18, -11, 18, -11, 27, -8, 18, -5, -18, -5])
		&"flowers":
			for i in 7:
				var turn := PI + PI * (i + 0.5) / 7.0
				var at := Vector2(cos(turn) * 16.5, sin(turn) * 11.0 - 5.0)
				on.draw_circle(at + Vector2(3, 2), 3.2, Color("6fae5c"))
				on.draw_circle(at, 4.4, [Color("f29ab0"), Color("f7e08a"), Color("f4f1e4")][i % 3])
				on.draw_circle(at, 1.7, Color("e08a3c"))
		&"bunny":
			for one: Array in [[-7.0, -0.22], [5.0, 0.12]]:
				var tip := Vector2(one[0] + (one[1] + sway * 0.05) * 30.0, -38.0)
				var root := Vector2(one[0], -13.0)
				on.draw_line(root, tip, Color("f7f3ec"), 9.0)
				on.draw_circle(tip, 4.5, Color("f7f3ec"))
				on.draw_line(root + (tip - root) * 0.25, tip, Color("f0a8b4"), 4.0)
		&"glasses":
			for x: float in [2.8, 11.8]:
				on.draw_circle(Vector2(x, 0.5), 5.0, Color(0.75, 0.92, 1.0, 0.35))
				on.draw_arc(Vector2(x, 0.5), 5.2, 0, TAU, 20, Color("5b3b2a"), 1.8)
			on.draw_line(Vector2(-2.5, 0), Vector2(-15, -2), Color("5b3b2a"), 1.8)
		&"balloon":
			var at := Vector2(-27 + sway * 3.0, -34 + cos(time * 2.0) * 1.5)
			on.draw_polyline(PackedVector2Array([Vector2(-8, 20), Vector2(-20, 2), at + Vector2(0, 13)]), Color("d8d2c0"), 1.4)
			_oval(on, RED, at, Vector2(11.5, 13.5))
			_poly(on, RED, [at.x - 3, at.y + 16, at.x + 3, at.y + 16, at.x, at.y + 11])
			_oval(on, Color(1, 1, 1, 0.45), at + Vector2(-4, -5), Vector2(2.4, 4.0))
		&"fish":
			var flap := sway * 3.0
			_poly(on, Color("4f8fae"), [-24, 40, -34 + flap, 53, -23, 48, -13 + flap, 53])
			_oval(on, Color("6fb3cf"), Vector2(-24, 20), Vector2(11, 23))
			_oval(on, Color("e4eee6"), Vector2(-27.5, 22), Vector2(6.0, 18))
			on.draw_circle(Vector2(-22, 6), 3.6, Color.WHITE)
			on.draw_circle(Vector2(-22, 6), 1.9, DARK)
			on.draw_line(Vector2(-14, 12), Vector2(6, 20), Color("8a6a45"), 3.0)


static func _poly(on: CanvasItem, color: Color, xy: Array) -> void:
	var points := PackedVector2Array()
	for i in range(0, xy.size(), 2):
		points.append(Vector2(xy[i], xy[i + 1]))
	on.draw_colored_polygon(points, color)


static func _oval(on: CanvasItem, color: Color, at: Vector2, half: Vector2) -> void:
	var points := PackedVector2Array()
	for i in 24:
		points.append(at + Vector2.from_angle(TAU * i / 24.0) * half)
	on.draw_colored_polygon(points, color)
