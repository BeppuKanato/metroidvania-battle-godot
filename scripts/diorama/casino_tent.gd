class_name CasinoTent
extends Node3D
## カジノのテントの外側。赤と金の縞の大きな屋根、両わきの小さな塔、入口の上で回る3つの絵。
## 遠くからでも「あそこが楽しそう」と分かるように、屋根のてっぺんから空へ光を伸ばす。
## 入口の足元の真ん中が原点。放っておいても電球が流れる。場面で動かすときは show_at を呼ぶ。

const RED := Color("d8483f")
const CREAM := Color("ffe9b8")
const GOLD := Color("f3c04a")
const MIDDLE := Vector3(0, 0, -3.4)
const TOP := 8.6                 ## 屋根の先の高さ
const ROOF := [[3.95, 2.95], [3.75, 3.25], [2.75, 4.15], [1.75, 5.2], [1.15, 6.2]]
## 絵柄の順番。スロットの台と同じ。0=剣 1=薬 2=冠 3=骨 4=盾 5=灯り
const STRIP := [2, 0, 5, 4, 1, 3]

var lit := 1.0                   ## 0=昼のあいだ 1=全部ともった。途中は、上から順にともる
var open := 0.0                  ## 入口の幕の開き具合
var reels := [0.0, 0.0, 0.0]     ## 看板の絵の、回った量（1で次の絵）
var win := 0.0                   ## 絵がそろった光
var _bulbs: Bulbs
var _drums: Array[Node3D] = []
var _curtains: Array[Node3D] = []
var _beams: Array[Node3D] = []
var _cloth: Array[ShaderMaterial] = []
var _lights: Array[OmniLight3D] = []
var _orders := PackedFloat32Array()
var _kinds := PackedInt32Array()


func _ready() -> void:
	var bits := Node3D.new()
	add_child(bits)
	for color: Color in [RED, CREAM]:
		_cloth.append(Kit.paint(color, 0, Color.WHITE, 1.0, 0.08, 0.001).duplicate())
	var gold := Kit.paint(GOLD, 0, Color.WHITE, 1.0, 0.05, 0.04)
	var wood := Kit.paint(Color("8a5f42"))
	var where := PackedVector3Array()
	# 大きなテント
	for i in 20:
		var m := _cloth[i % 2]
		var from := i / 20.0
		var to := (i + 1) / 20.0
		Kit.put(bits, Kit.lathe([[3.35, 0.0], [3.45, 3.0]], 4, from, to), MIDDLE, m)
		Kit.put(bits, Kit.lathe(ROOF, 4, from, to), MIDDLE, m)
		var a := TAU * (i + 0.5) / 20.0
		Kit.put(bits, Kit.ball(0.32), MIDDLE + Vector3(cos(a) * 3.85, 2.92, sin(a) * 3.85), m, Vector3(0, -rad_to_deg(a), 0), Vector3(0.6, 1.15, 1.9))
		if i % 2 == 0: # 屋根の折り目に、電球の列
			var b := TAU * i / 20.0
			for k in 11:
				var p := _on_roof(k / 10.0)
				where.append(MIDDLE + Vector3(cos(b) * (p.x + 0.07), p.y + 0.06, sin(b) * (p.x + 0.07)))
				_kinds.append(0)
	for i in 36:
		var a := TAU * i / 36.0
		where.append(MIDDLE + Vector3(cos(a) * 4.02, 3.16, sin(a) * 4.02))
		_kinds.append(1)
	# 屋根の上の小さな塔と、旗
	Kit.put(bits, Kit.lathe([[1.2, 6.1], [1.3, 6.2], [1.3, 6.32], [0.0, 6.32]], 30), MIDDLE, gold)
	for i in 10:
		Kit.put(bits, Kit.lathe([[0.85, 6.3], [0.85, 7.0]], 4, i / 10.0, (i + 1) / 10.0), MIDDLE, _cloth[i % 2])
		Kit.put(bits, Kit.lathe([[1.15, 6.92], [0.75, 7.45], [0.32, 8.1], [0.0, TOP]], 4, i / 10.0, (i + 1) / 10.0), MIDDLE, _cloth[(i + 1) % 2])
		var a := TAU * i / 10.0
		where.append(MIDDLE + Vector3(cos(a) * 1.2, 6.94, sin(a) * 1.2))
		_kinds.append(1)
	Kit.put(bits, Kit.ball(0.2), MIDDLE + Vector3(0, TOP + 0.05, 0), gold)
	Kit.put(bits, Kit.lathe([[0.045, 0.0], [0.045, 1.4]], 8), MIDDLE + Vector3(0, TOP + 0.1, 0), wood)
	Kit.put(bits, Kit.extrude(PackedVector2Array([Vector2(0, 0), Vector2(1.3, -0.35), Vector2(0, -0.72)]), 0.05, 0.015), MIDDLE + Vector3(0.04, TOP + 1.5, 0), Kit.paint(RED))
	# 入口の両わきの塔
	for s: float in [-1.0, 1.0]:
		var c := Vector3(s * 2.35, 0, 0.1)
		for i in 10:
			Kit.put(bits, Kit.lathe([[0.62, 0.0], [0.6, 3.3]], 4, i / 10.0, (i + 1) / 10.0), c, _cloth[i % 2])
			Kit.put(bits, Kit.lathe([[0.86, 3.2], [0.6, 3.6], [0.24, 4.3], [0.0, 4.75]], 4, i / 10.0, (i + 1) / 10.0), c, _cloth[(i + 1) % 2])
			var a := TAU * i / 10.0
			where.append(c + Vector3(cos(a) * 0.9, 3.22, sin(a) * 0.9))
			_kinds.append(1)
		Kit.put(bits, Kit.lathe([[0.72, 0.0], [0.72, 0.3], [0.64, 0.36]], 24), c, gold)
		Kit.put(bits, Kit.ball(0.15), c + Vector3(0, 4.78, 0), gold)
		var pole := Vector3(s * 4.6, 0, 3.0) # 手前の柱へ渡した電球
		Kit.put(bits, Kit.lathe([[0.18, 0.0], [0.08, 0.16], [0.07, 3.1], [0.0, 3.14]], 14), pole, wood)
		Kit.put(bits, Kit.ball(0.13), pole + Vector3(0, 3.18, 0), gold)
		for k in 14:
			var u := (k + 0.5) / 14.0
			where.append((c + Vector3(0, 4.6, 0)).lerp(pole + Vector3(0, 3.1, 0), u) - Vector3(0, sin(u * PI) * 0.75, 0))
			_kinds.append(2)
	# 入口
	Kit.put(bits, Kit.extrude(Kit.arch(3.3, 2.0, 1.0), 0.7, 0.12), Vector3(0, 0, -0.1), gold)
	Kit.put(bits, Kit.extrude(Kit.arch(2.5, 1.75, 0.85), 0.72, 0.04), Vector3(0, 0, -0.05), Kit.paint(Color("ffcf80"), 0, Color.WHITE, 1.0, 0.0, 0.1 + 0.45 * Kit.night))
	for i in 17:
		var a := PI * i / 16.0
		where.append(Vector3(cos(a) * 1.46, 1.85 + sin(a) * 0.93, 0.32))
		_kinds.append(3)
	for i in 5:
		for s: float in [-1.0, 1.0]:
			where.append(Vector3(s * 1.46, 0.3 + i * 0.33, 0.32))
			_kinds.append(3)
	for s: float in [-1.0, 1.0]:
		var one := Node3D.new()
		one.position = Vector3(s * 1.25, 0, 0.36)
		add_child(one)
		for k in 5: # 幕のひだ
			Kit.put(one, Kit.lathe([[0.17, 0.0], [0.15, 1.3], [0.13, 2.45 - k * 0.0]], 12), Vector3(-s * (0.14 + k * 0.26), 0.0, 0), Kit.paint(Color("a8324a") if k % 2 else Color("bf3f55")))
		_curtains.append(one)
	Kit.put(bits, Kit.block(Vector3(2.9, 0.34, 0.5), 0.12), Vector3(0, 2.62, 0.34), Kit.paint(Color("a8324a")))
	# 敷物
	Kit.put(bits, Kit.block(Vector3(2.0, 0.05, 4.2), 0.02), Vector3(0, 0.04, 2.3), Kit.paint(Color("c23b48")))
	for s: float in [-1.0, 1.0]:
		Kit.put(bits, Kit.block(Vector3(0.12, 0.06, 4.2), 0.02), Vector3(s * 1.02, 0.045, 2.3), gold)
	_make_sign(bits, where, gold)
	_balloons(bits, Vector3(3.5, 0, 1.4))
	Kit.bake(bits, self)
	_bulbs = Bulbs.new(where, 0.085)
	add_child(_bulbs)
	for p in where:
		_orders.append(clampf(1.0 - p.y / TOP, 0.0, 1.0))
	for one: Array in [[Vector3(0, 1.5, 1.9), "ffb860", 7.0], [Vector3(0, 4.6, 3.6), "ffd27a", 7.0], [MIDDLE + Vector3(0, 1.8, 0), "ff9a50", 6.0]]:
		var l := OmniLight3D.new()
		l.position = one[0]
		l.light_color = Color(one[1])
		l.omni_range = one[2]
		add_child(l)
		_lights.append(l)
	for i in 2: # 空へ伸びる光
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/diorama/beam.gdshader")
		m.set_shader_parameter("color", Color("ffe2a0"))
		m.set_shader_parameter("power", 0.0)
		var shape := CylinderMesh.new()
		shape.top_radius = 0.16
		shape.bottom_radius = 1.9
		shape.height = 17.0
		shape.cap_top = false
		shape.cap_bottom = false
		var hinge := Node3D.new()
		hinge.position = MIDDLE + Vector3(0, 7.6, 0)
		add_child(hinge)
		var beam := Kit.put(hinge, shape, Vector3(0, 8.5, 0), m, Vector3(180, 0, 0))
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_beams.append(hinge)
	lit = Kit.night
	show_at(0.0)


static func _on_roof(u: float) -> Vector2:
	var k := u * (ROOF.size() - 1)
	var i := mini(int(k), ROOF.size() - 2)
	return Vector2(ROOF[i][0], ROOF[i][1]).lerp(Vector2(ROOF[i + 1][0], ROOF[i + 1][1]), k - i)


## 入口の上の看板。3つの筒が回り、絵がそろう
func _make_sign(bits: Node3D, where: PackedVector3Array, gold: ShaderMaterial) -> void:
	var at := Vector3(0, 4.05, 0.5)
	var red := Kit.paint(Color("8f2a3c"))
	for s: float in [-1.0, 1.0]: # 筒をかくす、上と下の箱
		Kit.put(bits, Kit.block(Vector3(3.3, 0.42, 1.5), 0.1), at + Vector3(0, s * 0.72, -0.05), red)
		Kit.put(bits, Kit.block(Vector3(3.5, 0.16, 0.24), 0.06), at + Vector3(0, s * 0.52, 0.72), gold)
		Kit.put(bits, Kit.block(Vector3(0.22, 1.86, 1.5), 0.08), at + Vector3(s * 1.62, 0, -0.05), red)
		Kit.put(bits, Kit.block(Vector3(0.14, 1.1, 0.26), 0.05), at + Vector3(s * 0.52, 0, 0.66), gold)
		Kit.put(bits, Kit.block(Vector3(0.16, 1.2, 0.24), 0.06), at + Vector3(s * 1.6, 0, 0.72), gold)
	for i in 14:
		for s: float in [-1.0, 1.0]:
			where.append(at + Vector3(-1.62 + i * 0.249, s * 0.76, 0.74))
			_kinds.append(3)
	for r in 3:
		var drum := Node3D.new()
		drum.position = at + Vector3((r - 1) * 1.04, 0, -0.02)
		add_child(drum)
		Kit.put(drum, Kit.lathe([[0.0, -0.47], [0.66, -0.47], [0.66, 0.47], [0.0, 0.47]], 30), Vector3.ZERO, Kit.paint(Color("fff6e2"), 0, Color.WHITE, 1.0, 0.0, 0.02 + 0.12 * Kit.night), Vector3(0, 0, 90))
		for i in 6:
			var a := TAU * i / 6.0
			var face := Node3D.new()
			face.position = Vector3(0, sin(a), cos(a)) * 0.67
			face.rotation.x = -a
			drum.add_child(face)
			icon(face, STRIP[i], 0.33, 0.05 + 0.20 * Kit.night)
		_drums.append(drum)


## スロットと同じ絵柄を、立体にしたもの
static func icon(parent: Node3D, kind: int, s: float, glow := 0.2) -> void:
	var shape := func(points: Array, tint: String, z := 0.0, tilt := 0.0) -> void:
		var out := PackedVector2Array()
		for p: Vector2 in points:
			var q := p.rotated(tilt) * s
			out.append(Vector2(q.x, -q.y))
		Kit.put(parent, Kit.extrude(out, 0.09, 0.02), Vector3(0, 0, z), Kit.paint(Color(tint), 0, Color.WHITE, 1.0, 0.0, glow))
	match kind:
		0:
			shape.call([Vector2(0, -1.0), Vector2(0.19, -0.76), Vector2(0.19, 0.36), Vector2(-0.19, 0.36), Vector2(-0.19, -0.76)], "9fc4e8", 0.0, 0.62)
			shape.call([Vector2(-0.46, 0.32), Vector2(0.46, 0.32), Vector2(0.46, 0.54), Vector2(-0.46, 0.54)], "f3b83a", 0.02, 0.62)
			shape.call([Vector2(-0.1, 0.52), Vector2(0.1, 0.52), Vector2(0.1, 0.98), Vector2(-0.1, 0.98)], "a2543c", 0.0, 0.62)
		1:
			shape.call([Vector2(-0.2, -0.9), Vector2(0.2, -0.9), Vector2(0.2, -0.3), Vector2(0.62, 0.3), Vector2(0.56, 0.78), Vector2(0.3, 0.92), Vector2(-0.3, 0.92), Vector2(-0.56, 0.78), Vector2(-0.62, 0.3), Vector2(-0.2, -0.3)], "bfe6da")
			shape.call([Vector2(-0.5, 0.18), Vector2(0.5, 0.18), Vector2(0.56, 0.36), Vector2(0.5, 0.7), Vector2(0.28, 0.84), Vector2(-0.28, 0.84), Vector2(-0.5, 0.7), Vector2(-0.56, 0.36)], "3fae7c", 0.03)
		2:
			shape.call([Vector2(-0.8, 0.62), Vector2(-0.9, -0.5), Vector2(-0.42, 0.0), Vector2(0, -0.76), Vector2(0.42, 0.0), Vector2(0.9, -0.5), Vector2(0.8, 0.62)], "f5b820")
			shape.call([Vector2(-0.78, 0.36), Vector2(0.78, 0.36), Vector2(0.76, 0.6), Vector2(-0.76, 0.6)], "d07a20", 0.03)
		3:
			shape.call([Vector2(-0.58, 0.34), Vector2(0.34, -0.58), Vector2(0.58, -0.34), Vector2(-0.34, 0.58)], "bfa98c")
			for p: Vector2 in [Vector2(-0.62, 0.36), Vector2(-0.36, 0.62), Vector2(0.62, -0.36), Vector2(0.36, -0.62)]:
				Kit.put(parent, Kit.ball(0.25 * s), Vector3(p.x * s, -p.y * s, 0), Kit.paint(Color("bfa98c"), 0, Color.WHITE, 1.0, 0.0, glow), Vector3.ZERO, Vector3(1, 1, 0.5))
		4:
			shape.call([Vector2(-0.72, -0.76), Vector2(0, -0.92), Vector2(0.72, -0.76), Vector2(0.68, 0.14), Vector2(0, 0.94), Vector2(-0.68, 0.14)], "4f78c0")
			shape.call([Vector2(-0.13, -0.6), Vector2(0.13, -0.6), Vector2(0.13, 0.5), Vector2(-0.13, 0.5)], "f0d48a", 0.03)
		5:
			shape.call([Vector2(-0.4, -0.7), Vector2(0.4, -0.7), Vector2(0.72, -0.34), Vector2(0.72, 0.36), Vector2(0.4, 0.72), Vector2(-0.4, 0.72), Vector2(-0.72, 0.36), Vector2(-0.72, -0.34)], "f08a2e")
			shape.call([Vector2(0, -0.45), Vector2(0.28, 0.06), Vector2(0.18, 0.4), Vector2(-0.18, 0.4), Vector2(-0.28, 0.06)], "fff3a8", 0.04)
			for y: float in [-0.86, 0.72]:
				shape.call([Vector2(-0.42, y), Vector2(0.42, y), Vector2(0.42, y + 0.17), Vector2(-0.42, y + 0.17)], "8a5a34", 0.01)


func _balloons(bits: Node3D, at: Vector3) -> void:
	Kit.put(bits, Kit.block(Vector3(0.5, 0.5, 0.5), 0.08), at + Vector3(0, 0.25, 0), Kit.paint(Color("6b4aa0")))
	for i in 7:
		var a := i * 2.4
		var p := at + Vector3(cos(a) * 0.36, 2.0 + 0.24 * (i % 4), sin(a) * 0.36)
		Kit.put(bits, Kit.ball(0.3), p, Kit.paint([Color("ff7f7a"), Color("ffd04a"), Color("7fc8f0"), Color("9fdc8a"), Color("d09af0")][i % 5], 0, Color.WHITE, 1.0, 0.03, 0.22), Vector3.ZERO, Vector3(1, 1.15, 1))
		var rope := Kit.put(bits, Kit.block(Vector3(0.016, 0.016, p.distance_to(at + Vector3(0, 0.5, 0))), 0.005), (p + at + Vector3(0, 0.5, 0)) / 2.0, Kit.paint(Color("fff4df")))
		rope.basis = Basis.looking_at(p - at - Vector3(0, 0.5, 0), Vector3.RIGHT)


# ---- 動かす ----

var _clock := 0.0


func _process(delta: float) -> void:
	_clock += delta
	show_at(_clock)


func show_at(time: float) -> void:
	for i in _bulbs.spots.size():
		var p := _bulbs.spots[i]
		var on := smoothstep(_orders[i] * 0.9, _orders[i] * 0.9 + 0.1, lit)
		var pop := 1.2 * exp(-pow((lit - _orders[i] * 0.9 - 0.08) * 14.0, 2.0)) if lit < 1.0 else 0.0
		var tint := Color("ffd884")
		var wave := 0.0
		match _kinds[i]:
			0: wave = sin(p.y * 2.4 - time * 5.0) # 屋根を、下から上へ流れる
			1: wave = sin(i * 1.05 + time * 4.0)
			2:
				wave = 0.4
				tint = [Color("ff9a7a"), Color("ffe08a"), Color("8ad0ff"), Color("a8f09a")][i % 4]
			3:
				wave = sin(i * 1.3 - time * 7.0)
				if win > 0.0:
					tint = tint.lerp(Color.from_hsv(fposmod(i * 0.07 - time * 0.8, 1.0), 0.55, 1.0), win)
		_bulbs.light(i, tint, on * (0.72 + 0.28 * wave) + pop)
	for i in 2:
		_cloth[i].set_shader_parameter("glow", 0.22 * smoothstep(0.3, 1.0, lit))
		_beams[i].rotation = Vector3(0.10 + 0.20 * sin(time * 0.7 + i * 2.6), 0, (0.42 if i else -0.42) + 0.20 * sin(time * 0.55 + i * 1.7))
		(_beams[i].get_child(0) as MeshInstance3D).material_override.set_shader_parameter("power", 0.34 * smoothstep(0.75, 1.0, lit))
	for i in 3:
		_lights[i].light_energy = [1.5, 0.7, 0.5][i] * smoothstep(0.4, 1.0, lit) * (1.0 + 0.5 * win)
		_drums[i].rotation.x = TAU * reels[i] / 6.0
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_curtains[i].scale = Vector3(lerpf(0.98, 0.26, open), 1, 1)
		_curtains[i].position.x = side * 1.25
