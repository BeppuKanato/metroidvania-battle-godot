class_name DinerRoom
extends Node3D
## 食堂の中。奥が台所とカウンター、真ん中に丸テーブル4つ、左に暖炉、右に通りの見える窓。
## 台所は、破産のEDの皿洗いと同じタイルと鍋。手前の壁は作らず、入口の側から見る。

const HALF := 7.2
const BACK := -5.4
const FRONT := 5.2
const WOOD := Color("a8744f")
const DARK := Color("7d5540")
const TABLES := [Vector3(-1.9, 0, -0.7), Vector3(3.7, 0, -0.8), Vector3(-3.7, 0, 2.3), Vector3(2.3, 0, 2.7)]
const TOP := 0.76              ## 机の高さ
const COUNTER_Z := -2.9

var camera: Camera3D
var air: Environment
var _bits := Node3D.new()
var _fire: OmniLight3D
var _flames: Array[MeshInstance3D] = []
var _steam: Array[MeshInstance3D] = []


func _ready() -> void:
	add_child(_bits)
	_make_air()
	_make_shell()
	_make_kitchen()
	_make_hearth()
	_make_window()
	for at: Vector3 in TABLES:
		_table(at)
	Kit.bake(_bits, self)


func _put(mesh: Mesh, at: Vector3, color: Color, turn := Vector3.ZERO, stretch := Vector3.ONE, glow := 0.0) -> void:
	Kit.put(_bits, mesh, at, Kit.paint(color, 0, Color.WHITE, 1.0, 0.1 if glow == 0.0 else 0.02, glow), turn, stretch)


func _light(at: Vector3, color: Color, power: float, far: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = color
	l.light_energy = power
	l.omni_range = far
	l.omni_attenuation = 1.2
	add_child(l)
	return l


func _make_air() -> void:
	var e := Environment.new()
	air = e
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("3a2430")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("ecdcdc")
	e.ambient_light_energy = 0.50
	e.ssao_enabled = true
	e.ssao_radius = 0.9
	e.ssao_intensity = 1.6
	e.glow_enabled = true
	e.glow_intensity = 0.45
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.06
	var world := WorldEnvironment.new()
	world.environment = e
	add_child(world)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-60, 26, 0)
	key.light_color = Color("ffe8cc")
	key.light_energy = 0.42
	key.shadow_enabled = true
	key.shadow_blur = 1.8
	key.shadow_opacity = 0.65
	key.directional_shadow_max_distance = 40.0
	add_child(key)
	camera = Camera3D.new()
	add_child(camera)


func _make_shell() -> void:
	for i in 24: # 床板
		var x := -HALF + (i + 0.5) * HALF / 12.0
		_put(Kit.block(Vector3(HALF / 12.0 - 0.02, 0.2, FRONT - BACK), 0.03), Vector3(x, -0.1, (FRONT + BACK) / 2.0), [Color("b58a6a"), Color("a97e60"), Color("c09674")][i * 5 % 3])
	_put(Kit.lathe([[2.1, 0.0], [2.08, 0.03], [0.0, 0.035]], 44), Vector3(0, 0, 4.1), Color("a8483f"))
	_put(Kit.lathe([[1.8, 0.03], [1.78, 0.045], [0.0, 0.05]], 44), Vector3(0, 0, 4.1), Color("c8685a"))
	var plaster := Color("f0d6ac")
	_put(Kit.block(Vector3(HALF * 2 + 0.6, 4.8, 0.3), 0.05), Vector3(0, 2.4, BACK - 0.15), plaster)
	_put(Kit.block(Vector3(HALF * 2 + 0.8, 0.28, 0.5), 0.06), Vector3(0, 4.85, BACK - 0.05), DARK)
	for s: float in [-1.0, 1.0]:
		_put(Kit.block(Vector3(0.3, 4.8, 7.4), 0.05), Vector3(s * (HALF + 0.15), 2.4, BACK + 3.7), plaster)
		_put(Kit.block(Vector3(0.5, 0.28, 7.6), 0.06), Vector3(s * (HALF + 0.1), 4.85, BACK + 3.7), DARK)
		_put(Kit.block(Vector3(0.14, 0.9, 7.3), 0.03), Vector3(s * (HALF - 0.04), 0.45, BACK + 3.7), WOOD)
		_put(Kit.block(Vector3(0.3, 0.9, 3.0), 0.05), Vector3(s * (HALF + 0.15), 0.45, FRONT - 1.5), WOOD)
	for x: float in [-HALF + 0.1, -2.4, 2.4, HALF - 0.1]:
		_put(Kit.block(Vector3(0.28, 4.8, 0.3), 0.06), Vector3(x, 2.4, BACK + 0.12), DARK)
	for x: float in [-3.6, 3.6]: # 梁につるした灯り
		for z: float in [-1.2, 2.2]:
			_put(Kit.block(Vector3(0.05, 1.5, 0.05), 0.01), Vector3(x, 4.7, z), DARK)
			Shops.lantern(_bits, Vector3(x, 3.6, z), 0.72)
			_light(Vector3(x, 3.3, z), Color("ffcb98"), 1.0, 6.0)
	for i in 21: # 壁ぎわの、三角の旗
		var u := (i + 0.5) / 21.0
		_put(Kit.extrude(PackedVector2Array([Vector2(-0.17, 0), Vector2(0.0, -0.36), Vector2(0.17, 0)]), 0.03, 0.01), Vector3(lerpf(-6.8, 6.8, u), 4.55 - 0.32 * sin(fposmod(u * 3.0, 1.0) * PI), BACK + 0.45), [Color("e58f6f"), Color("ffe3a0"), Color("8fc0a0"), Color("b0a0d8")][i % 4])
	Kit.barrel(_bits, Vector3(-6.5, 0, 3.6))
	Kit.barrel(_bits, Vector3(-5.75, 0, 4.2))
	Kit.crate(_bits, Vector3(6.4, 0, 3.7), -14, Color("e0604c"))
	Kit.pot(_bits, Vector3(6.5, 0, 2.5), 1.3)


# ---- 奥。台所 ----

func _make_kitchen() -> void:
	for i in 29:
		for k in 3:
			_put(Kit.block(Vector3(0.46, 0.46, 0.05), 0.03), Vector3(-7.0 + i * 0.5, 1.15 + k * 0.5, BACK + 0.03), [Color("a8d4cc"), Color("d6ece4")][(i + k) % 2])
	for s: float in [-1.0, 0.0, 1.0]:
		var x := s * 4.8
		_put(Kit.block(Vector3(2.7, 0.1, 0.45), 0.03), Vector3(x, 3.1, BACK + 0.3), DARK)
		for i in 4:
			var px := x - 0.95 + i * 0.63
			_put(Kit.lathe([[0.0, 0.0], [0.17, 0.0], [0.21, 0.23], [0.0, 0.25]], 18), Vector3(px, 3.16, BACK + 0.32), [Color("c8604c"), Color("5f86b0"), Color("e8b860"), Color("7fae78")][(i + int(s) + 4) % 4])
			_put(Kit.lathe([[0.0, -0.03], [0.17, -0.03], [0.19, 0.05], [0.0, 0.03]], 20), Vector3(px, 2.62, BACK + 0.28), Color("c98f5a"), Vector3(90, 0, 0))
			_put(Kit.block(Vector3(0.05, 0.3, 0.04), 0.01), Vector3(px, 2.9, BACK + 0.28), DARK)
	# かまどと、大きななべ
	Kit.put(_bits, Kit.block(Vector3(2.6, 1.15, 1.0), 0.1), Vector3(1.4, 0.58, BACK + 0.65), Kit.paint(Color("c98f74"), 1, Color("a8705a"), 2.4))
	for x: float in [0.8, 2.0]:
		_put(Kit.extrude(Kit.arch(0.62, 0.3, 0.26), 0.1, 0.02), Vector3(x, 0.18, BACK + 1.14), Color("ff9a4a"), Vector3.ZERO, Vector3.ONE, 1.0)
		_put(Kit.lathe([[0.0, 0.0], [0.38, 0.0], [0.46, 0.5], [0.42, 0.5], [0.0, 0.42]], 26), Vector3(x, 1.15, BACK + 0.65), Color("5f86b0") if x < 1.0 else Color("c8604c"))
	_light(Vector3(1.4, 1.0, BACK + 1.7), Color("ff9a50"), 0.8, 3.0)
	for i in 10:
		_steam.append(Kit.put(self, Kit.ball(0.13), Vector3.ZERO, Kit.paint(Color("fff3e4"), 0, Color.WHITE, 1.0, 0.0, 0.25)))
	# 皿洗い場
	_put(Kit.block(Vector3(2.6, 0.95, 0.9), 0.06), Vector3(-4.2, 0.48, BACK + 1.45), WOOD)
	_put(Kit.lathe([[0.0, 0.0], [0.45, 0.0], [0.58, 0.22], [0.54, 0.24], [0.45, 0.12], [0.0, 0.12]], 30), Vector3(-4.2, 0.95, BACK + 1.45), Color("c98f5a"))
	for i in 17:
		_put(Kit.ball(0.13 + 0.05 * (i % 3)), Vector3(-4.2 + cos(i * 2.4) * 0.34, 1.16 + 0.06 * (i % 4), BACK + 1.45 + sin(i * 2.4) * 0.34), Color("f2fbff"), Vector3.ZERO, Vector3.ONE, 0.15)
	for i in 13:
		_put(Kit.lathe([[0.0, 0.0], [0.13, 0.0], [0.26, 0.05], [0.0, 0.03]], 22), Vector3(-3.2 + 0.02 * sin(i * 2.0), 0.96 + i * 0.066, BACK + 1.45), Color("fffaf0"))
	# カウンター
	_put(Kit.block(Vector3(9.0, 1.0, 0.8), 0.07), Vector3(0, 0.5, COUNTER_Z), WOOD)
	_put(Kit.block(Vector3(9.3, 0.13, 1.05), 0.05), Vector3(0, 1.05, COUNTER_Z), Color("dca873"))
	for i in 11:
		_put(Kit.block(Vector3(0.66, 0.66, 0.06), 0.05), Vector3(-4.0 + i * 0.8, 0.5, COUNTER_Z + 0.41), Color("c08b5c"))
	for one: Array in [[-3.2, 0], [-2.2, 3], [2.6, 1], [3.5, 4]]:
		var p := Node3D.new()
		p.position = Vector3(one[0], 1.12, COUNTER_Z)
		_bits.add_child(p)
		dish(p, one[1])
	Kit.pot(_bits, Vector3(4.2, 1.12, COUNTER_Z - 0.05), 0.55, Color("ffd98a"))


# ---- 左。暖炉 ----

func _make_hearth() -> void:
	var at := Vector3(-HALF + 0.35, 0, -0.6)
	var stone := Kit.paint(Color("b7a08e"), 1, Color("8a7468"), 1.9)
	for s: float in [-1.0, 1.0]:
		Kit.put(_bits, Kit.block(Vector3(0.9, 1.5, 0.5), 0.08), at + Vector3(0, 0.75, s * 0.95), stone)
	Kit.put(_bits, Kit.block(Vector3(0.95, 0.5, 2.5), 0.08), at + Vector3(0, 1.7, 0), stone)
	Kit.put(_bits, Kit.block(Vector3(0.75, 3.0, 1.5), 0.1), at + Vector3(-0.08, 3.3, 0), stone)
	_put(Kit.block(Vector3(1.1, 0.12, 2.8), 0.04), at + Vector3(0.05, 2.0, 0), DARK)
	_put(Kit.block(Vector3(0.2, 1.5, 1.5), 0.02), at + Vector3(-0.3, 0.75, 0), Color("4a3038"))
	for i in 3:
		_put(Kit.lathe([[0.0, 0.0], [0.1, 0.0], [0.1, 0.9], [0.0, 0.9]], 12), at + Vector3(0.15 - 0.12 * (i % 2), 0.12 + 0.13 * (i / 2), -0.45), Color("8a5f42"), Vector3(90, 0, 0))
	Kit.pot(_bits, at + Vector3(0.1, 2.06, 0.9), 0.5)
	_put(Kit.lathe([[0.0, 0.0], [0.16, 0.0], [0.1, 0.36], [0.0, 0.36]], 18), at + Vector3(0.1, 2.06, -0.7), Color("5f86b0"))
	for i in 5:
		_flames.append(Kit.put(self, Kit.lathe([[0.0, 0.0], [0.16, 0.12], [0.11, 0.34], [0.0, 0.62]], 12), at + Vector3(0.16, 0.24, -0.34 + i * 0.17), Kit.paint([Color("ff8a3c"), Color("ffc04a"), Color("ffe08a")][i % 3], 0, Color.WHITE, 1.0, 0.0, 1.5)))
	_fire = _light(at + Vector3(1.0, 0.9, 0), Color("ff8a40"), 2.2, 5.5)


# ---- 右。通りの見える窓 ----

func _make_window() -> void:
	var at := Vector3(HALF - 0.02, 1.35, -0.6)
	var turn := Vector3(0, -90, 0)
	_put(Kit.extrude(Kit.arch(3.0, 1.3, 1.0), 0.1, 0.03), at + Vector3(0, -0.12, 0), DARK, turn)
	_put(Kit.extrude(Kit.arch(2.7, 1.2, 0.9), 0.1, 0.01), at + Vector3(-0.03, 0, 0), Color("3c4488"), turn, Vector3.ONE, 0.45)
	for one: Array in [[-0.95, 0.75, "8a6a9c"], [-0.2, 0.95, "6f6aa4"], [0.75, 0.7, "8a6a9c"]]: # 向こうの家と、灯り
		_put(Kit.extrude(Kit.arch(0.72, one[1] * 0.62, 0.3), 0.04, 0.01), at + Vector3(-0.09, 0.0, one[0]), Color(one[2]), turn, Vector3.ONE, 0.25)
		_put(Kit.extrude(Kit.arch(0.17, 0.12, 0.08), 0.03, 0.005), at + Vector3(-0.12, 0.2, one[0]), Color("ffdf8a"), turn, Vector3.ONE, 1.4)
	for i in 6:
		_put(Kit.ball(0.025), at + Vector3(-0.1, 1.35 + 0.2 * (i % 3), -0.9 + i * 0.36), Color("fff6d0"), Vector3.ZERO, Vector3.ONE, 1.5)
	_put(Kit.block(Vector3(0.1, 2.1, 0.09), 0.02), at + Vector3(-0.13, 1.05, 0), DARK)
	_put(Kit.block(Vector3(0.1, 0.09, 2.7), 0.02), at + Vector3(-0.13, 1.1, 0), DARK)
	_put(Kit.block(Vector3(0.45, 0.14, 3.3), 0.04), at + Vector3(-0.16, -0.12, 0), DARK)
	for i in 3:
		Kit.pot(_bits, at + Vector3(-0.2, -0.05, -1.0 + i * 1.0), 0.5, [Color("f0a0a8"), Color("fffaf0"), Color("ffd98a")][i])
	for s: float in [-1.0, 1.0]:
		_put(Kit.block(Vector3(0.12, 2.5, 0.55), 0.05), at + Vector3(-0.2, 1.0, s * 1.65), Color("c8604c"))


# ---- 真ん中。丸テーブル ----

func _table(at: Vector3) -> void:
	_put(Kit.lathe([[0.42, 0.0], [0.13, 0.12], [0.12, 0.62], [0.78, 0.65], [0.82, 0.70], [0.78, TOP], [0.0, TOP]], 40), at, Color("b27a50"))
	_put(Kit.lathe([[0.62, TOP], [0.6, TOP + 0.012], [0.0, TOP + 0.014]], 40), at, Color("f6e6c8"))
	_put(Kit.lathe([[0.0, 0.0], [0.07, 0.0], [0.05, 0.12], [0.06, 0.16], [0.0, 0.16]], 14), at + Vector3(0, TOP, 0), Color("8fc0d8"))
	for i in 3:
		_put(Kit.ball(0.055), at + Vector3(cos(i * 2.1) * 0.05, TOP + 0.22, sin(i * 2.1) * 0.05), [Color("f0a0a8"), Color("ffd98a"), Color("fffaf0")][i])


## 席の場所。a は机のまわりの角度（度）
static func seat(table: int, a: float) -> Vector3:
	return TABLES[table] + Vector3(cos(deg_to_rad(a)), 0, sin(deg_to_rad(a))) * 1.16


func chair(at: Vector3) -> void:
	_put(Kit.lathe([[0.22, 0.0], [0.2, 0.26], [0.29, 0.28], [0.31, 0.33], [0.28, 0.37], [0.0, 0.37]], 22), at, Color("8f5f42"))


# ---- 料理 ----

## 皿と、食べると減る中身（「food」という名の子）
static func dish(n: Node3D, kind: int) -> Node3D:
	Kit.put(n, Kit.lathe([[0.0, 0.0], [0.14, 0.0], [0.24, 0.045], [0.23, 0.06], [0.12, 0.025], [0.0, 0.025]], 24), Vector3.ZERO, Kit.paint(Color("fffaf0")))
	var food := Node3D.new()
	food.name = "food"
	food.position.y = 0.03
	n.add_child(food)
	var bit := func(mesh: Mesh, at: Vector3, color: String, stretch := Vector3.ONE) -> void: Kit.put(food, mesh, at, Kit.paint(Color(color), 0, Color.WHITE, 1.0, 0.08, 0.06), Vector3.ZERO, stretch)
	match kind % 6:
		0: # 赤いシチュー
			bit.call(Kit.lathe([[0.12, 0.0], [0.19, 0.12], [0.17, 0.12], [0.0, 0.1]], 22), Vector3.ZERO, "8fb8d0")
			bit.call(Kit.lathe([[0.165, 0.1], [0.0, 0.115]], 22), Vector3.ZERO, "d8603c")
			for k in 4:
				bit.call(Kit.ball(0.04), Vector3(cos(k * 1.7) * 0.08, 0.12, sin(k * 1.7) * 0.08), ["f0b84a", "8cbf7c", "f3ddb0", "f0b84a"][k])
		1: # 骨つき肉
			bit.call(Kit.ball(0.12), Vector3(-0.02, 0.09, 0), "a85c34", Vector3(1.25, 0.85, 0.95))
			bit.call(Kit.block(Vector3(0.2, 0.045, 0.045), 0.015), Vector3(0.16, 0.1, 0), "fff4df")
			bit.call(Kit.ball(0.04), Vector3(0.27, 0.12, 0), "fff4df")
			bit.call(Kit.ball(0.05), Vector3(-0.1, 0.03, 0.12), "8cbf7c")
		2: # 丸いパン
			for k in 3:
				bit.call(Kit.ball(0.09), Vector3(cos(k * 2.1) * 0.08, 0.06 + 0.07 * float(k == 2), sin(k * 2.1) * 0.07), "e0a35c", Vector3(1.1, 0.8, 1.0))
		3: # 魚
			bit.call(Kit.ball(0.12), Vector3(-0.03, 0.05, 0), "6fa8c8", Vector3(1.35, 0.5, 0.65))
			bit.call(Kit.extrude(PackedVector2Array([Vector2(0, 0), Vector2(0.12, 0.09), Vector2(0.12, -0.09)]), 0.03, 0.01), Vector3(0.1, 0.06, 0), "5f94b8")
			bit.call(Kit.ball(0.05), Vector3(0.0, 0.05, 0.13), "ffe07a")
		4: # いちごのケーキ
			bit.call(Kit.lathe([[0.0, 0.0], [0.13, 0.0], [0.13, 0.07], [0.0, 0.07]], 22), Vector3.ZERO, "f3d08a")
			bit.call(Kit.lathe([[0.135, 0.07], [0.135, 0.13], [0.11, 0.145], [0.0, 0.145]], 22), Vector3.ZERO, "fff6ee")
			bit.call(Kit.ball(0.05), Vector3(0, 0.18, 0), "e0484c")
		5: # オムライス
			bit.call(Kit.ball(0.15), Vector3(0, 0.05, 0), "ffd04a", Vector3(1.15, 0.62, 0.8))
			bit.call(Kit.block(Vector3(0.18, 0.02, 0.05), 0.01), Vector3(0, 0.145, 0), "d8483c")
	return food


static func mug(n: Node3D) -> void:
	Kit.put(n, Kit.lathe([[0.0, 0.0], [0.08, 0.0], [0.085, 0.19], [0.07, 0.19], [0.065, 0.15], [0.0, 0.15]], 18), Vector3.ZERO, Kit.paint(Color("c08b5c")))
	for y: float in [0.04, 0.13]:
		Kit.put(n, Kit.lathe([[0.086, y], [0.09, y + 0.012], [0.086, y + 0.024]], 18), Vector3.ZERO, Kit.paint(Color("f3c757")))
	for i in 5:
		Kit.put(n, Kit.ball(0.04), Vector3(cos(i * 1.26) * 0.045, 0.195, sin(i * 1.26) * 0.045), Kit.paint(Color("fffaf0"), 0, Color.WHITE, 1.0, 0.0, 0.2))


# ---- 動かす ----

func show_at(time: float) -> void:
	for i in _flames.size():
		_flames[i].scale = Vector3(1, 0.8 + 0.3 * sin(time * 9.0 + i * 1.9) + 0.15 * sin(time * 15.0 + i), 1)
	_fire.light_energy = 2.2 + 0.25 * sin(time * 7.0) + 0.15 * sin(time * 12.7)
	for i in _steam.size():
		var t := fposmod(time * 0.45 + i / 10.0, 1.0)
		_steam[i].position = Vector3((0.8 if i % 2 else 2.0) + 0.12 * sin(t * 6.0 + i), 1.65 + 1.1 * t, BACK + 0.65)
		_steam[i].scale = Vector3.ONE * sin(t * PI) * 1.2
