class_name CasinoRoom
extends Node3D
## カジノのテントの中。丸い部屋の奥に大きな台、その両わきにふつうの台が2つずつ。
## 左=メダルの窓口、右=景品の棚。手前の壁は作らず、入口の側から見る。

const R := 10.0                 ## 部屋の半径
const RED := Color("c9433f")
const CREAM := Color("ffe6b4")
const GOLD := Color("f3c04a")
const WINE := Color("83394a")
## 台。[場所, 向き, 映す絵の番号]。0番が主人公の座る大きな台
const MACHINES := [[Vector3(0, 0.3, -6.4), 0.0, -1], [Vector3(3.7, 0, -5.6), -16.0, 2], [Vector3(-3.7, 0, -5.6), 16.0, 0], [Vector3(-6.7, 0, -3.8), 40.0, 1], [Vector3(6.7, 0, -3.8), -40.0, 4]]
const SCREEN := Vector3(0, 2.5, 0.62)     ## 大きな台の、画面の真ん中（台から見て）
const WIDE := 2.56              ## 大きな台の、画面の横幅（縦は 9/16）
const COUNTER := Vector3(-7.0, 0, 1.6)
const SHELF := Vector3(7.0, 0, 1.6)

var camera: Camera3D
var screen: MeshInstance3D      ## 大きな台の画面。映す絵は、使う側が入れる
var bulbs: Array[Bulbs] = []    ## 台ごとの電球
var stars: Bulbs                ## 天井の電球
var glows: Array[OmniLight3D] = []
var prizes: Array[Node3D] = []
var chairs: Array[Vector3] = []
var _bits := Node3D.new()


func _ready() -> void:
	add_child(_bits)
	_make_air()
	_make_tent()
	for i in MACHINES.size():
		_make_machine(i)
	_make_counter()
	_make_shelf()
	Kit.bake(_bits, self)


func _make_air() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("3a1c30")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("ffe4d4")
	e.ambient_light_energy = 0.55
	e.ssao_enabled = true
	e.ssao_radius = 0.9
	e.ssao_intensity = 1.5
	e.glow_enabled = true
	e.glow_intensity = 0.5
	e.glow_bloom = 0.03
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.08
	var world := WorldEnvironment.new()
	world.environment = e
	add_child(world)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-58, 24, 0)
	key.light_color = Color("ffe4c0")
	key.light_energy = 0.5
	key.shadow_enabled = true
	key.shadow_blur = 1.6
	key.shadow_opacity = 0.6
	key.directional_shadow_max_distance = 45.0
	add_child(key)
	camera = Camera3D.new()
	add_child(camera)
	for one: Array in [[Vector3(0, 4.4, 1.2), "ffd8a8", 2.2, 12.0], [Vector3(-4.6, 2.9, 3.4), "ffc890", 1.0, 6.5], [Vector3(4.4, 2.9, 3.6), "ffd8a8", 1.1, 6.5]]:
		glow(one[0], Color(one[1]), one[2], one[3])


func glow(at: Vector3, color: Color, power: float, far: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = color
	l.light_energy = power
	l.omni_range = far
	l.omni_attenuation = 1.2
	add_child(l)
	return l


# ---- テント ----

func _make_tent() -> void:
	var gold := Kit.paint(GOLD, 0, Color.WHITE, 1.0, 0.05, 0.15)
	Kit.put(_bits, Kit.lathe([[R + 1.5, -0.4], [R + 1.5, 0.0], [0.0, 0.0]], 60), Vector3.ZERO, Kit.paint(Color("a8586a"), 0, Color.WHITE, 1.0, 0.1))
	for one: Array in [[8.4, 0.015, "8f3f55"], [8.15, 0.03, "b05e6c"], [3.7, 0.045, "f3c04a"], [3.5, 0.06, "8f3048"]]: # 敷物の輪
		Kit.put(_bits, Kit.lathe([[one[0], 0.0], [one[0] - 0.02, one[1]], [0.0, one[1]]], 60), Vector3.ZERO, Kit.paint(Color(one[2])))
	var star := PackedVector2Array()
	for i in 16:
		star.append(Vector2.from_angle(TAU * i / 16.0 + PI / 2.0) * (2.7 if i % 2 == 0 else 1.35))
	Kit.put(_bits, Kit.extrude(star, 0.03, 0.01), Vector3(0, 0.075, 0), gold, Vector3(-90, 0, 0))
	# 壁と天井の縞。内側に面を向ける
	var where := PackedVector3Array()
	for i in 32:
		var from := 0.36 + 0.78 * i / 32.0
		var to := 0.36 + 0.78 * (i + 1) / 32.0
		var m := Kit.paint(RED if i % 2 else CREAM, 0, Color.WHITE, 1.0, 0.1)
		Kit.put(_bits, Kit.lathe([[R + 0.3, 4.9], [R, 2.4], [R, 0.0]], 3, from, to), Vector3.ZERO, m)
		Kit.put(_bits, Kit.lathe([[0.3, 10.5], [2.4, 8.0], [5.4, 6.2], [8.2, 5.25], [R + 0.5, 4.8]], 3, from, to), Vector3.ZERO, m)
		var a := TAU * (from + to) / 2.0
		Kit.put(_bits, Kit.ball(0.55), Vector3(cos(a) * (R + 0.1), 4.72, sin(a) * (R + 0.1)), Kit.paint(CREAM if i % 2 else RED), Vector3(0, -rad_to_deg(a), 0), Vector3(0.4, 1.1, 1.45))
		if i % 2 == 0:
			for k in 9:
				var u := (k + 0.5) / 9.0
				var r := lerpf(1.2, R - 0.3, u)
				where.append(Vector3(cos(TAU * from) * r, lerpf(8.2, 4.9, sqrt(u)) - 0.5 * sin(u * PI), sin(TAU * from) * r))
	stars = Bulbs.new(where, 0.1)
	add_child(stars)
	for s: float in [-1.0, 1.0]: # 支えの柱。金と赤のらせん
		var at := Vector3(s * 5.2, 0, -1.3)
		Kit.put(_bits, Kit.lathe([[0.42, 0.0], [0.42, 0.25], [0.2, 0.4], [0.17, 6.4]], 20), at, Kit.paint(CREAM))
		for k in 44:
			var a := k * 0.62
			Kit.put(_bits, Kit.ball(0.075), at + Vector3(cos(a) * 0.17, 0.5 + k * 0.125, sin(a) * 0.17), gold)
	# 真ん中の灯り。輪につるした提灯
	Kit.put(_bits, Kit.lathe([[1.9, 0.0], [2.05, 0.08], [1.9, 0.16], [1.8, 0.08], [1.9, 0.0]], 44), Vector3(0, 5.6, -1.6), gold)
	for i in 8:
		var a := TAU * i / 8.0
		Shops.lantern(_bits, Vector3(cos(a) * 1.95, 5.05, -1.6 + sin(a) * 1.95), 0.62, GOLD)


# ---- 台 ----

func _make_machine(i: int) -> void:
	var one: Array = MACHINES[i]
	var big := i == 0
	var k := 1.0 if big else 0.62
	var n := Node3D.new()
	n.position = one[0]
	n.rotation_degrees.y = one[1]
	_bits.add_child(n)
	var body := Kit.paint([WINE, Color("3f5f9c"), Color("4c7f6a"), Color("6f4a98"), Color("b0662f")][i])
	var gold := Kit.paint(GOLD, 0, Color.WHITE, 1.0, 0.05, 0.15)
	var dark := Kit.paint(Color("3b1a28"))
	var w := (WIDE + 0.75) * k
	Kit.put(n, Kit.extrude(Kit.arch(w + 0.24 * k, 3.55 * k, 1.05 * k), 1.0 * k, 0.1 * k), Vector3(0, 0, 0), gold)
	Kit.put(n, Kit.extrude(Kit.arch(w, 3.45 * k, 0.98 * k), 1.06 * k, 0.08 * k), Vector3(0, 0, 0), body)
	Kit.put(n, Kit.block(Vector3(WIDE + 0.26, WIDE * 9.0 / 16.0 + 0.26, 0.12) * k, 0.07 * k), SCREEN * k + Vector3(0, 0, -0.07 * k), gold)
	Kit.put(n, Kit.block(Vector3(WIDE + 0.06, WIDE * 9.0 / 16.0 + 0.06, 0.12) * k, 0.03 * k), SCREEN * k + Vector3(0, 0, -0.05 * k), dark)
	# 手もとの台と、まわすボタン、メダルの受け皿
	Kit.put(n, Kit.block(Vector3(w + 0.1 * k, 0.22 * k, 0.85 * k), 0.07 * k), Vector3(0, 1.32 * k, 0.78 * k), body, Vector3(14, 0, 0))
	Kit.put(n, Kit.block(Vector3(w + 0.16 * k, 0.07 * k, 0.1 * k), 0.03 * k), Vector3(0, 1.23 * k, 1.2 * k), gold)
	Kit.put(n, Kit.lathe([[0.3, 0.0], [0.3, 0.08], [0.0, 0.09]], 26), Vector3(0, 1.43 * k, 0.86 * k), dark, Vector3(14, 0, 0), Vector3.ONE * k)
	Kit.put(n, Kit.lathe([[0.25, 0.05], [0.24, 0.17], [0.17, 0.22], [0.0, 0.23]], 26), Vector3(0, 1.43 * k, 0.86 * k), Kit.paint(Color("ff7a3c"), 0, Color.WHITE, 1.0, 0.0, 0.6), Vector3(14, 0, 0), Vector3.ONE * k)
	Kit.put(n, Kit.block(Vector3(w * 0.72, 0.62 * k, 0.1 * k), 0.06 * k), Vector3(0, 0.68 * k, 0.53 * k), gold)
	Kit.put(n, Kit.block(Vector3(w * 0.66, 0.54 * k, 0.1 * k), 0.05 * k), Vector3(0, 0.68 * k, 0.55 * k), dark)
	Kit.put(n, Kit.block(Vector3(w * 0.8, 0.12 * k, 0.55 * k), 0.05 * k), Vector3(0, 0.3 * k, 0.8 * k), gold)
	# 上の絵柄
	var crest := Node3D.new()
	crest.position = Vector3(0, 3.98 * k, 0.58 * k)
	crest.scale = Vector3.ONE * k
	n.add_child(crest)
	CasinoTent.icon(crest, [2, 0, 4, 5, 1][i], 0.44, 0.12)
	if big:
		for s: float in [-1.0, 1.0]:
			var side := Node3D.new()
			side.position = Vector3(s * 0.98, 3.76, 0.58)
			n.add_child(side)
			CasinoTent.icon(side, 5, 0.27, 0.15)
		Kit.put(_bits, Kit.lathe([[3.0, 0.0], [2.95, 0.3], [0.0, 0.3]], 50), one[0] + Vector3(0, -0.3, 0.7), Kit.paint(Color("e8b45a")))
		Kit.put(_bits, Kit.lathe([[2.8, 0.3], [2.75, 0.32], [0.0, 0.32]], 50), one[0] + Vector3(0, -0.3, 0.7), Kit.paint(Color("a8324a")))
	# いす
	var seat := Vector3(0, 0, (2.0 if big else 1.5))
	var here: Vector3 = one[0]
	chairs.append(here + seat.rotated(Vector3.UP, deg_to_rad(one[1])))
	Kit.put(n, Kit.lathe([[0.26, 0.0], [0.09, 0.07], [0.09, 0.22], [0.3, 0.24], [0.34, 0.31], [0.3, 0.38], [0.0, 0.39]], 26), seat, Kit.paint(Color("d8574e")))
	# 画面
	var quad := QuadMesh.new()
	quad.size = Vector2(WIDE, WIDE * 9.0 / 16.0) * k
	var skin := StandardMaterial3D.new()
	skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if not big:
		skin.albedo_texture = load("res://art/diorama/slot_still_%d.jpg" % one[2])
	var view := MeshInstance3D.new()
	view.mesh = quad
	view.material_override = skin
	view.position = here + (SCREEN * k + Vector3(0, 0, 0.03)).rotated(Vector3.UP, deg_to_rad(one[1]))
	view.rotation_degrees.y = one[1]
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)
	if big:
		screen = view
	# ふちの電球
	var where := PackedVector3Array()
	var turn := Basis(Vector3.UP, deg_to_rad(one[1]))
	for j in 12:
		for s: float in [-1.0, 1.0]:
			where.append(here + turn * (Vector3(s * (w / 2.0 - 0.09), 0.35 + j * 0.0, 0.56) * Vector3(1, 0, k) + Vector3(0, (0.4 + j * 0.27) * k, 0)))
	for j in 19:
		var a := PI * j / 18.0
		where.append(here + turn * Vector3(cos(a) * (w / 2.0 - 0.09), (3.5 + sin(a) * 0.9) * k, 0.56 * k))
	var row := Bulbs.new(where, 0.062 * (1.0 if big else 0.72))
	add_child(row)
	bulbs.append(row)
	glows.append(glow(here + turn * Vector3(0, 2.2 * k, 1.9 * k), Color("ffd9a0"), 0.9, 4.0 if big else 2.8))


# ---- 左。メダルの窓口 ----

func _make_counter() -> void:
	var n := Node3D.new()
	n.position = COUNTER
	n.rotation_degrees.y = 62
	_bits.add_child(n)
	var gold := Kit.paint(GOLD, 0, Color.WHITE, 1.0, 0.05, 0.12)
	var green := Kit.paint(Color("3f7f74"))
	Kit.put(n, Kit.block(Vector3(3.6, 0.95, 0.95), 0.08), Vector3(0, 0.48, 0), green)
	Kit.put(n, Kit.block(Vector3(3.8, 0.12, 1.15), 0.05), Vector3(0, 0.99, 0), Kit.paint(Color("e6b67a")))
	for i in 4:
		Kit.put(n, Kit.block(Vector3(0.7, 0.6, 0.06), 0.05), Vector3((i - 1.5) * 0.86, 0.48, 0.48), Kit.paint(Color("57988a")))
	for s: float in [-1.0, 1.0]:
		Kit.put(n, Kit.lathe([[0.12, 0.0], [0.09, 0.1], [0.09, 2.0], [0.13, 2.1]], 16), Vector3(s * 1.75, 1.0, 0.2), gold)
	Kit.awning(n, Vector3(0, 3.35, -0.1), 4.0, Color("fff4df"), Color("3f9a88"), 1.0)
	Kit.put(n, Kit.lathe([[0.0, -0.08], [0.62, -0.08], [0.68, 0.0], [0.62, 0.08], [0.0, 0.08]], 34), Vector3(0, 3.75, 0.35), gold, Vector3(90, 0, 0))
	Kit.put(n, Kit.lathe([[0.0, -0.1], [0.46, -0.1], [0.46, 0.1], [0.0, 0.1]], 34), Vector3(0, 3.75, 0.36), Kit.paint(Color("ffdc70"), 0, Color.WHITE, 1.0, 0.0, 0.08), Vector3(90, 0, 0))
	var badge := Node3D.new()
	badge.position = Vector3(0, 3.75, 0.5)
	n.add_child(badge)
	CasinoTent.icon(badge, 2, 0.3, 0.2)
	# 積んだメダルと、カップ
	for i in 7:
		var x := -1.45 + 0.27 * (i % 4) + (0.0 if i < 4 else 0.13)
		var z := -0.12 - 0.26 * (i / 4)
		for j in [6, 9, 5, 7, 11, 8, 10][i]:
			Kit.put(n, Kit.lathe([[0.0, 0.0], [0.115, 0.0], [0.115, 0.034], [0.0, 0.034]], 16), Vector3(x + 0.008 * (j % 3), 1.05 + j * 0.037, z), gold)
	for i in 3:
		cup(n, Vector3(0.75 + i * 0.36, 1.05, -0.2 + 0.1 * (i % 2)), [Color("e0604c"), Color("5f9fd0"), Color("e0604c")][i], i != 1)


static func cup(parent: Node3D, at: Vector3, tint: Color, full := true) -> void:
	Kit.put(parent, Kit.lathe([[0.0, 0.0], [0.11, 0.0], [0.155, 0.27], [0.17, 0.28], [0.17, 0.31], [0.14, 0.31]], 20), at, Kit.paint(tint))
	Kit.put(parent, Kit.lathe([[0.134, 0.11], [0.148, 0.19]], 20), at, Kit.paint(Color("fff4df")), Vector3.ZERO, Vector3(1.03, 1, 1.03))
	if full:
		for i in 9:
			Kit.put(parent, Kit.lathe([[0.0, 0.0], [0.06, 0.0], [0.06, 0.02], [0.0, 0.02]], 12), at + Vector3(cos(i * 2.4) * 0.07, 0.29 + 0.012 * i, sin(i * 2.4) * 0.07), Kit.paint(GOLD, 0, Color.WHITE, 1.0, 0.05, 0.2), Vector3(20 * sin(i), 0, 25 * cos(i * 1.7)))


# ---- 右。景品の棚 ----

func _make_shelf() -> void:
	var n := Node3D.new()
	n.position = SHELF
	n.rotation_degrees.y = -62
	_bits.add_child(n)
	var gold := Kit.paint(GOLD, 0, Color.WHITE, 1.0, 0.05, 0.12)
	Kit.put(n, Kit.block(Vector3(4.1, 3.5, 0.16), 0.08), Vector3(0, 1.75, -0.5), Kit.paint(Color("7a4a8c")))
	for i in 3: # 3段。上ほど奥
		Kit.put(n, Kit.block(Vector3(4.0, 0.14, 0.95 - i * 0.1), 0.05), Vector3(0, 0.5 + i * 1.0, -0.05 - i * 0.05), Kit.paint(Color("e6b67a")))
		Kit.put(n, Kit.block(Vector3(4.06, 0.09, 0.08), 0.03), Vector3(0, 0.5 + i * 1.0, 0.44 - i * 0.1), gold)
	Kit.put(n, Kit.block(Vector3(4.0, 0.46, 0.8), 0.05), Vector3(0, 0.23, -0.05), Kit.paint(Color("6a3f7c")))
	Kit.awning(n, Vector3(0, 4.05, -0.45), 4.4, Color("fff4df"), Color("9a6ac0"), 1.0)
	var spot := func(x: float, row: int) -> Node3D:
		var p := Node3D.new()
		add_child(p)
		p.position = SHELF + Vector3(x, 0.57 + row * 1.0, -0.02 - row * 0.05).rotated(Vector3.UP, deg_to_rad(-62))
		p.rotation_degrees.y = -62
		prizes.append(p)
		return p
	# 上の段: 金の帽子、金の冒険者の像、王冠
	hat(spot.call(-1.3, 2), Color("f6c945"))
	var idol: Node3D = spot.call(0.0, 2)
	Kit.put(idol, Kit.lathe([[0.3, 0.0], [0.27, 0.14], [0.0, 0.14]], 24), Vector3.ZERO, Kit.paint(Color("a8324a")))
	Kit.put(idol, Kit.lathe([[0.22, 0.14], [0.08, 0.55], [0.0, 0.58]], 24), Vector3.ZERO, gold)
	Kit.put(idol, Kit.ball(0.17), Vector3(0, 0.62, 0), gold)
	var crown: Node3D = spot.call(1.3, 2)
	Kit.put(crown, Kit.lathe([[0.3, 0.0], [0.3, 0.1], [0.0, 0.1]], 24), Vector3.ZERO, Kit.paint(Color("c04a68")))
	Kit.put(crown, Kit.lathe([[0.21, 0.1], [0.25, 0.32], [0.22, 0.32], [0.18, 0.1]], 26), Vector3.ZERO, gold)
	for i in 7:
		Kit.put(crown, Kit.ball(0.05), Vector3(cos(i * TAU / 7.0) * 0.24, 0.37, sin(i * TAU / 7.0) * 0.24), gold)
	# 真ん中の段: ぬいぐるみ
	bunny(spot.call(-1.35, 1), Color("f3d3dc"), 1.0)
	bear(spot.call(0.0, 1), Color("d9a266"))
	bunny(spot.call(1.35, 1), Color("bcd6f0"), 1.0)
	# 下の段: 武器の見た目と、灯り
	var blade: Node3D = spot.call(-1.35, 0)
	Shops._sword(blade, Vector3(0, 0.12, 0.1), Vector3(0, 0, 0), 0.8)
	Shops.lantern(spot.call(-0.45, 0), Vector3(0, 0.22, 0), 0.7, GOLD)
	hat(spot.call(0.45, 0), Color("7fc0b4"))
	hat(spot.call(1.35, 0), Color("e58f86"))


static func hat(n: Node3D, tint: Color) -> void:
	Kit.put(n, Kit.lathe([[0.1, 0.0], [0.05, 0.05], [0.05, 0.2]], 14), Vector3.ZERO, Kit.paint(Color("a47a56")))
	Kit.put(n, Kit.lathe([[0.0, 0.18], [0.38, 0.18], [0.4, 0.21], [0.36, 0.24], [0.22, 0.25], [0.15, 0.44], [0.07, 0.62], [0.0, 0.66]], 30), Vector3.ZERO, Kit.paint(tint, 0, Color.WHITE, 1.0, 0.05, 0.12))
	Kit.put(n, Kit.lathe([[0.232, 0.24], [0.212, 0.31]], 30), Vector3.ZERO, Kit.paint(tint.darkened(0.35)))


static func bunny(n: Node3D, color: Color, s: float) -> void:
	var fur := Kit.paint(color)
	Kit.put(n, Kit.ball(0.24 * s), Vector3(0, 0.22, 0) * s, fur)
	Kit.put(n, Kit.ball(0.2 * s), Vector3(0, 0.55, 0.02) * s, fur)
	for x: float in [-1.0, 1.0]:
		Kit.put(n, Kit.ball(0.07 * s), Vector3(x * 0.085, 0.8, 0) * s, fur, Vector3(0, 0, -x * 12), Vector3(0.8, 2.3, 0.6))
		Kit.put(n, Kit.ball(0.09 * s), Vector3(x * 0.15, 0.07, 0.2) * s, fur)
		Kit.put(n, Kit.ball(0.026 * s), Vector3(x * 0.07, 0.57, 0.205) * s, Kit.paint(Color("3a303c")))
	Kit.put(n, Kit.ball(0.022 * s), Vector3(0, 0.52, 0.222) * s, Kit.paint(Color("e07a8a")))


static func bear(n: Node3D, color: Color) -> void:
	var fur := Kit.paint(color)
	var pale := Kit.paint(color.lightened(0.45))
	Kit.put(n, Kit.ball(0.32), Vector3(0, 0.29, 0), fur)
	Kit.put(n, Kit.ball(0.2), Vector3(0, 0.27, 0.16), pale)
	Kit.put(n, Kit.ball(0.27), Vector3(0, 0.7, 0.02), fur)
	Kit.put(n, Kit.ball(0.1), Vector3(0, 0.64, 0.24), pale)
	Kit.put(n, Kit.ball(0.035), Vector3(0, 0.67, 0.33), Kit.paint(Color("3a303c")))
	for x: float in [-1.0, 1.0]:
		Kit.put(n, Kit.ball(0.1), Vector3(x * 0.2, 0.9, 0), fur)
		Kit.put(n, Kit.ball(0.11), Vector3(x * 0.32, 0.4, 0.08), fur)
		Kit.put(n, Kit.ball(0.12), Vector3(x * 0.2, 0.09, 0.26), fur)
		Kit.put(n, Kit.ball(0.03), Vector3(x * 0.1, 0.76, 0.25), Kit.paint(Color("3a303c")))
	for x: float in [-1.0, 1.0]: # 首の赤いリボン
		Kit.put(n, Kit.ball(0.09), Vector3(x * 0.09, 0.47, 0.27), Kit.paint(Color("e0604c")), Vector3(0, 0, x * 20), Vector3(1.2, 0.8, 0.5))


# ---- 動かす ----

## 台の電球。win は、台ごとの当たりの盛り上がり（0〜1）
func shine(time: float, win: Array) -> void:
	for i in stars.spots.size():
		stars.light(i, [Color("ffe0a0"), Color("ffc27a"), Color("ffe9c8")][i % 3], 0.72 + 0.24 * sin(i * 2.3 + time * 1.6))
	for k in bulbs.size():
		var w: float = win[k]
		for i in bulbs[k].spots.size():
			var tint := Color("ffd480").lerp(Color.from_hsv(fposmod(i * 0.045 - time * 0.7, 1.0), 0.6, 1.0), w)
			bulbs[k].light(i, tint, 0.62 + 0.36 * sin(i * 0.9 - time * (4.0 + 1.0 * w) + k))
		glows[k].light_energy = 0.6 + 1.5 * w
		glows[k].light_color = Color("ffd9a0").lerp(Color("ffe36a"), w)
