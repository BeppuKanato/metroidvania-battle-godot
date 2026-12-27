class_name Glory
extends Control
## 大きな手柄をたたえる絵。文字の代わりに、手に入れたものや倒した相手が、光を背負って飛び出す。

const SECONDS := 1.7

var _icons: Array[Callable] = []  ## (描く先, 位置, 大きさ) で描く
var _color := Color.WHITE
var _time := INF


func play(icons: Array, color: Color) -> void:
	_icons.assign(icons)
	_color = color
	_time = 0.0


func is_showing() -> bool:
	return _time < SECONDS


func clear() -> void:
	_time = INF
	queue_redraw()


func _process(delta: float) -> void:
	if not is_showing():
		return
	_time += delta / maxf(0.05, Engine.time_scale) # 時間をゆっくりにしている間も、絵は同じ速さで動かす
	queue_redraw()


func _draw() -> void:
	if not is_showing():
		return
	var grow := 1.0 + 0.9 * pow(1.0 - minf(1.0, _time / 0.22), 2.0)
	var fade := clampf((SECONDS - _time) / 0.35, 0.0, 1.0)
	var middle := Vector2(size.x / 2.0, size.y * 0.27)
	var gap := 92.0
	for i in 12: # 後ろで回る光
		var way := Vector2.from_angle(_time * 0.7 + TAU * i / 12.0)
		var side := way.orthogonal() * 10.0
		var far := 105.0 * grow
		draw_colored_polygon(PackedVector2Array([middle, middle + way * far + side, middle + way * far - side]), Color(_color, 0.2 * fade))
	draw_set_transform(Vector2.ZERO)
	modulate.a = fade
	for i in _icons.size():
		_icons[i].call(self, middle + Vector2((i - (_icons.size() - 1) / 2.0) * gap, 0), (84.0 if i == 0 else 58.0) * grow)
