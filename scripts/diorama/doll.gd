class_name Doll
extends Node3D
## 立体の街を歩く人形。丸い頭と三角の服を、街と同じ塗りで立体にしたもの。進む向きへ体ごと振り向く。

const SKIN := Color("f7f3ea")
const DARK := Color("3a303c")
const LOOKS := {
	"hero": { cloth = "eee0c4", hat = "", extra = "scarf" },
	"baker": { cloth = "eeb06a", hat = "chef", extra = "apron" },
	"blue": { cloth = "6ea3d6", hat = "witch", tint = "4a7cba", extra = "hammer" },
	"green": { cloth = "8cbf7c", hat = "hood", tint = "67a066", extra = "shield" },
	"violet": { cloth = "b797d6", hat = "ears", tint = "8f6fbe", extra = "bow" },
}

var way := Vector2(0, 1)      ## 向き。x=右、y=手前
var speed := 0.0

var _body := Node3D.new()
var _tail: Node3D
var _hat := Node3D.new()      ## 頭の真ん中を中心に傾ける
var _step := 0.0


func setup(who: String) -> void:
	var l: Dictionary = LOOKS[who]
	var cloth := Color(l.cloth)
	var tint := Color(l.get("tint", l.cloth))
	add_child(_body)
	_hat.position.y = 0.98
	_body.add_child(_hat)
	for x: float in [-0.11, 0.11]:
		_ball(Vector3(x, 0.05, 0.03), Vector3(0.09, 0.055, 0.12), DARK)
	Kit.put(_body, Kit.lathe([[0.0, 0.07], [0.3, 0.07], [0.35, 0.1], [0.345, 0.15], [0.28, 0.34], [0.2, 0.56], [0.12, 0.74], [0.0, 0.8]], 32), Vector3.ZERO, Kit.paint(cloth))
	_ball(Vector3(0, 0.98, 0), Vector3(0.3, 0.285, 0.29), SKIN)
	for x: float in [-1.0, 1.0]: # 目とほお
		_ball(Vector3(x * 0.1, 0.97, 0.268), Vector3(0.026, 0.044, 0.02), DARK)
		_ball(Vector3(x * 0.158, 0.9, 0.236), Vector3(0.044, 0.026, 0.02), Color("f3bdb0"))
	match String(l.hat):
		"chef":
			Kit.put(_body, Kit.lathe([[0.2, 1.14], [0.225, 1.3], [0.0, 1.32]], 28), Vector3.ZERO, Kit.paint(Color("fffaf0")))
			for i in 5:
				var a := TAU * i / 5.0
				_ball(Vector3(cos(a) * 0.13, 1.37, sin(a) * 0.13), Vector3(0.15, 0.13, 0.15), Color("fffaf0"))
			_ball(Vector3(0, 1.45, 0), Vector3(0.15, 0.11, 0.15), Color("fffaf0"))
		"witch":
			_hat.rotation_degrees.x = -7
			Kit.put(_hat, Kit.lathe([[0.0, 0.15], [0.41, 0.15], [0.43, 0.175], [0.39, 0.2], [0.24, 0.21], [0.17, 0.4], [0.09, 0.58], [0.0, 0.64]], 36), Vector3.ZERO, Kit.paint(tint))
			Kit.put(_hat, Kit.lathe([[0.248, 0.2], [0.232, 0.26]], 36), Vector3.ZERO, Kit.paint(tint.darkened(0.3)))
			Kit.put(_hat, Kit.lathe([[0.095, 0.0], [0.06, 0.1], [0.0, 0.17]], 18), Vector3(0, 0.55, 0.0), Kit.paint(tint), Vector3(-55, 0, 0))
		"hood":
			_hat.rotation_degrees.x = -24
			Kit.put(_hat, Kit.lathe([[0.3, -0.06], [0.33, -0.04], [0.335, 0.04], [0.305, 0.16], [0.225, 0.26], [0.11, 0.32], [0.0, 0.33]], 36), Vector3.ZERO, Kit.paint(tint))
			Kit.put(_hat, Kit.lathe([[0.11, 0.0], [0.06, 0.13], [0.0, 0.22]], 18), Vector3(0, 0.29, -0.02), Kit.paint(tint), Vector3(-22, 0, 0))
		"ears":
			_hat.rotation_degrees.x = -14
			Kit.put(_hat, Kit.lathe([[0.29, 0.03], [0.322, 0.05], [0.31, 0.14], [0.23, 0.25], [0.11, 0.31], [0.0, 0.32]], 36), Vector3.ZERO, Kit.paint(tint))
			for x: float in [-1.0, 1.0]:
				Kit.put(_hat, Kit.lathe([[0.1, 0.0], [0.055, 0.13], [0.0, 0.24]], 18), Vector3(x * 0.17, 0.22, 0.0), Kit.paint(tint), Vector3(0, 0, -x * 16))
	match String(l.extra):
		"scarf":
			var red := Kit.paint(Color("e0604c"))
			var ring := TorusMesh.new()
			ring.inner_radius = 0.1
			ring.outer_radius = 0.27
			Kit.put(_body, ring, Vector3(0, 0.735, 0), red, Vector3(6, 0, 0), Vector3(1, 0.85, 1))
			_tail = Node3D.new()
			_tail.position = Vector3(-0.1, 0.72, -0.2)
			_body.add_child(_tail)
			Kit.put(_tail, Kit.block(Vector3(0.17, 0.42, 0.06), 0.05), Vector3(0, -0.2, -0.02), red)
		"apron": Kit.put(_body, Kit.lathe([[0.362, 0.17], [0.3, 0.34], [0.22, 0.56], [0.17, 0.66]], 14, 0.14, 0.36), Vector3.ZERO, Kit.paint(Color("fff8ea")))
		"hammer":
			Kit.put(_body, Kit.lathe([[0.028, 0.0], [0.028, 0.85]], 10), Vector3(-0.2, 0.2, -0.26), Kit.paint(Color("a47a56")), Vector3(14, 0, -28))
			Kit.put(_body, Kit.block(Vector3(0.36, 0.2, 0.2), 0.05), Vector3(0.2, 0.92, -0.3), Kit.paint(Color("a3a9b8")), Vector3(0, 0, -28))
		"shield":
			Kit.put(_body, Kit.lathe([[0.0, 0.05], [0.07, 0.045], [0.08, 0.02], [0.19, 0.0], [0.21, -0.03], [0.0, -0.04]], 28), Vector3(0.3, 0.45, 0.12), Kit.paint(Color("c08b5c")), Vector3(90, 58, 0))
		"bow":
			for i in 9:
				var a := -1.15 + i * 0.2875
				_ball(Vector3(-0.02, 0.55 + sin(a) * 0.38, -0.2 - cos(a) * 0.17), Vector3(0.025, 0.07, 0.03), Color("a8744a"))
	look()
	_body.rotation.y = _turn()


func _ball(at: Vector3, half: Vector3, color: Color) -> void:
	Kit.put(_body, Kit.ball(1.0), at, Kit.paint(color, 0, Color.WHITE, 1.0, 0.04), Vector3.ZERO, half)


func look() -> void:
	pass


func _turn() -> float:
	return atan2(way.x, way.y)


func _process(delta: float) -> void:
	_body.rotation.y = lerp_angle(_body.rotation.y, _turn(), 1.0 - exp(-delta * 14.0))
	_step += delta * (11.0 if speed > 0.1 else 2.4)
	var walks := speed > 0.1
	_body.position.y = absf(sin(_step)) * 0.09 if walks else 0.0
	_body.rotation.z = sin(_step) * 0.07 if walks else 0.0 # よちよち歩く
	var squash := 0.03 * cos(_step * 2.0) if walks else -0.01 * sin(_step)
	_body.scale = Vector3(1.0 + squash, 1.0 - squash, 1.0 + squash)
	if _tail:
		_tail.rotation.x = lerpf(_tail.rotation.x, 0.9 + sin(_step) * 0.15 if walks else 0.12 + sin(_step) * 0.04, 1.0 - exp(-delta * 8.0))
