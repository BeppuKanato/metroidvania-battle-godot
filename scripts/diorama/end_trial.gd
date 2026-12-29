class_name EndTrial
extends FavorTrial
## EDの場面の共通の道具。吹き出し、カメラ、紙ふぶき、道なりの移動。場面は経過秒だけで決まる。

const HERO_LOOK := { cloth = "eee0c4", hat = "cap", tint = "e0604c", extra = "scarf", head = "round", eyes = "tall" }

var paper := EndGiveCard.new()
var _keys: Array = []        ## [秒, カメラ, 見る所]


func _ready() -> void:
	pass


func _begin(lines: Array, wipe := 999.0, next := 999.0, choices := [], ask := 999.0, pick := 999.0, say := 999.0) -> void:
	paper.lines = lines
	paper.wipe = wipe
	paper.next = next
	paper.choices = choices
	paper.ask = ask
	paper.pick = pick
	paper.say = say
	card = paper
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(paper)
	show_at(0.0, 0.0)


func _hero() -> void:
	me = _doll(HERO_LOOK, 1.15)
	_wide[me] = _add_smile(me)


## その人の頭の上（吹き出しの場所）
func over(one: Doll, up := 1.55, side := 60.0) -> Callable:
	return func() -> Vector2: return on_screen(one.global_position + Vector3(0, up * one.scale.y, 0)) + Vector2(side, -8)


func _confetti(count := 90) -> void:
	for i in count:
		_petals.append(_bit(Kit.block(Vector3(0.09, 0.06, 0.012), 0.004), [Color("ffd26a"), Color("ff9fae"), Color("fff3d0"), Color("9fd8c0")][i % 4], 0.7))


func _burst(time: float, at: float, where: Vector3, wide := 3.6) -> void:
	for i in _petals.size():
		var t := time - at - 0.004 * i
		_petals[i].visible = t > 0.0 and t < 2.8
		var a := i * 2.4
		var out := (0.2 * wide + wide * fposmod(i * i * 0.271, 1.0)) * (1.0 - exp(-t * 2.4))
		_petals[i].position = where + Vector3(cos(a) * out, 1.4 * (1.0 - exp(-t * 3.5)) * fposmod(i * 0.618, 1.0) - 0.42 * t * t + 0.2, sin(a) * out * 0.35)
		_petals[i].rotation = Vector3(t * 5.0 + i, t * 3.0, i)
		_petals[i].scale = Vector3.ONE * (1.0 - smoothstep(2.0, 2.8, t))


## 点の列を、同じ速さでたどる
static func along(points: Array, u: float) -> Vector3:
	var whole := 0.0
	for i in points.size() - 1:
		whole += (points[i] as Vector3).distance_to(points[i + 1])
	var left := clampf(u, 0.0, 1.0) * whole
	for i in points.size() - 1:
		var step := (points[i] as Vector3).distance_to(points[i + 1])
		if left <= step or i == points.size() - 2:
			return (points[i] as Vector3).lerp(points[i + 1], minf(1.0, left / maxf(step, 0.001)))
		left -= step
	return points[-1]


## 道をたどって歩かせる。止まっていれば立つ
func _walk(one: Doll, points: Array, u: float, pace := 1.4) -> void:
	one.position = along(points, u)
	var ahead := along(points, u + 0.02) - along(points, u - 0.02)
	one.speed = pace if u > 0.0 and u < 1.0 else 0.0
	if one.speed > 0.0 and ahead.length() > 0.001:
		one.way = Vector2(ahead.x, ahead.z)


func _look(time: float) -> void:
	for i in _keys.size() - 1:
		if time <= _keys[i + 1][0] or i == _keys.size() - 2:
			var u := smoothstep(_keys[i][0], _keys[i + 1][0], time)
			_camera.position = (_keys[i][1] as Vector3).lerp(_keys[i + 1][1], u)
			_camera.look_at((_keys[i][2] as Vector3).lerp(_keys[i + 1][2], u))
			return


func _end(time: float) -> void:
	paper.time = time
	paper.queue_redraw()
