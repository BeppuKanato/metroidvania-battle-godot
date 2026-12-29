class_name SlotWords
extends Control
## 大当たりの主役の文字。「撃破！」と枚数を、光る塗り（shine.gdshader）で描く。
## 文字ごとに塗りを変えるため、1つの文字に1つずつ置く。

const F := preload("res://scripts/diorama/slot_finish.gd")
const FILL := Color(1, 0, 1)
const LINE := Color(1, 1, 0)
const EDGE := Color(0, 1, 1)
const INK := Color("4a2f4a")
const FULL := 2.65 ## 数え終わる秒（大当たりから）

var time := 0.0
var count := false
var _shine: ShaderMaterial


func _ready() -> void:
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shine = ShaderMaterial.new()
	_shine.shader = preload("res://scripts/diorama/shine.gdshader")
	_shine.set_shader_parameter("top", 565.0 if count else 90.0)
	_shine.set_shader_parameter("tall", 85.0 if count else 165.0)
	material = _shine


func show_at(now: float) -> void:
	time = now
	var t: float = now - F.BURST
	_shine.set_shader_parameter("time", t)
	# 撃破は最初から虹。枚数は金で数え、そろったら虹になる
	_shine.set_shader_parameter("rainbow", smoothstep(FULL, FULL + 0.12, t) if count else 1.0)
	queue_redraw()


func _draw() -> void:
	var t: float = time - F.BURST
	if t < 0.0:
		return
	if count:
		_draw_count(t)
	else:
		Shout.draw(self, "撃破！", Vector2(560, 175), int(188 * _beat(t, 0.05)), t - 0.45, 9.0, FILL, EDGE, INK, LINE)
		_sparks(t - 0.8, Rect2(285, 75, 520, 195), 6, 0)


## 音楽の拍（0.4秒に1回）で、ほんの少しふくらむ
func _beat(t: float, much: float) -> float:
	return 1.0 + much * exp(-fposmod(t - 0.12, 0.4) * 8.0) * float(t > 1.0)


func _draw_count(t: float) -> void:
	if t < 1.15:
		return
	var now := int(1280 * (1.0 - pow(1.0 - clampf((t - 1.15) / 1.5, 0.0, 1.0), 2.0)))
	var pop := 1.0 + 0.4 * exp(-maxf(0.0, t - FULL) * 7.0) * float(t > FULL)
	var text := "＋%d枚" % now
	var big := 92
	var w := Shout.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	draw_set_transform(Vector2(520, 612), 0.0, Vector2.ONE * pop * _beat(t, 0.04))
	var p := Vector2(-w / 2.0, 34)
	draw_string_outline(Shout.FONT, p + Vector2(0, 4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, 38, INK)
	draw_string_outline(Shout.FONT, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, 19, EDGE)
	draw_string(Shout.FONT, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, FILL)
	draw_set_transform(Vector2.ZERO)
	_sparks(t - FULL, Rect2(290, 560, 460, 105), 4, 3)


## 文字のふちで、またたく星
func _sparks(t: float, area: Rect2, many: int, shift: int) -> void:
	if t < 0.0:
		return
	for i in many:
		var u := t * 1.3 + (i + shift) * 0.618
		var phase := fposmod(u, 1.0)
		# 字に重ならないよう、まわりだけに置く
		var go := fposmod((int(u) * many + i) * 0.618, 1.0) * (area.size.x + area.size.y) * 2.0
		var at := area.position
		if go < area.size.x:
			at += Vector2(go, 0)
		elif go < area.size.x + area.size.y:
			at += Vector2(area.size.x, go - area.size.x)
		elif go < area.size.x * 2.0 + area.size.y:
			at += Vector2(go - area.size.x - area.size.y, area.size.y)
		else:
			at += Vector2(0, go - area.size.x * 2.0 - area.size.y)
		var r := 40.0 * sin(phase * PI)
		if r < 4.0:
			continue
		for k in 2:
			var a := Vector2.from_angle(k * PI / 2.0 + phase * 0.5)
			var b := a.orthogonal() * r * 0.13
			draw_colored_polygon(PackedVector2Array([at - a * r, at + b, at + a * r, at - b]), Color.WHITE)
