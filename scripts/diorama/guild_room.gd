class_name GuildRoom
extends Node3D
## 見た目の確認用。ギルドの中。手前の壁を外して、箱庭のように斜め上から見る。
## 左=記録の壁と換金、真ん中=受付、右=お願いの掲示板とたまり場。

const HALF := 7.6              ## 部屋の横幅の半分
const BACK := -4.6
const FRONT := 4.6
const WOOD := Color("a8744f")
const DARK := Color("8a5f42")
const GOLD := Color("f3c757")
const TEAL := Color("3f8a86")

static var evening := false
static var counter_free := false   ## 換金の台の上を空けておくか

var camera: Camera3D
var _bits := Node3D.new()


func _ready() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_4X
	Kit.night = 1.0 if evening else 0.0
	_make_air()
	_make_room()
	_make_desk()
	_make_money()
	_make_wishes()
	_make_records()
	_make_lounge()
	_make_people()
	Kit.bake(_bits, self)


func _make_air() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 28, 0)
	sun.light_color = Color("ffe7c4") if not evening else Color("a9a4ff")
	sun.light_energy = 0.72 if not evening else 0.22
	sun.light_angular_distance = 2.0
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.6
	sun.shadow_blur = 1.6
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("5a4a5c") if not evening else Color("2f2b50")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("ffe9d6") if not evening else Color("a79ad6")
	e.ambient_light_energy = 0.5 if not evening else 0.4
	e.ssao_enabled = true
	e.ssao_radius = 0.9
	e.ssao_intensity = 1.6
	e.glow_enabled = true
	e.glow_intensity = 0.4
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.06
	var world := WorldEnvironment.new()
	world.environment = e
	add_child(world)
	camera = Camera3D.new()
	add_child(camera)
	camera.make_current()
	view(Vector3(0, 10.6, 16.4), Vector3(0, 0.95, -0.7), 33.0)
	for one: Array in [[-3.9, 3.0, -2.2, 2.0], [0.0, 3.0, -2.4, 2.2], [3.9, 3.0, -2.2, 2.0], [-4.2, 3.0, 2.2, 1.5], [4.2, 3.0, 2.2, 1.5]]:
		_glow(Vector3(one[0], one[1], one[2]), Color("ffc27e"), one[3], 6.5)
	_glow(Vector3(6.4, 0.9, 1.4), Color("ff8f4a"), 2.8, 5.0)


func view(from: Vector3, to: Vector3, wide := 33.0) -> void:
	camera.position = from
	camera.look_at(to)
	camera.fov = wide


func _glow(at: Vector3, color: Color, power: float, far: float) -> void:
	var one := OmniLight3D.new()
	one.position = at
	one.light_color = color
	one.light_energy = power * (1.0 if evening else 0.5)
	one.omni_range = far
	one.omni_attenuation = 1.3
	add_child(one)


# ---- 部屋 ----

func _make_room() -> void:
	for i in 20: # 床板
		var x := -HALF + (i + 0.5) * HALF / 10.0
		Kit.put(_bits, Kit.block(Vector3(HALF / 10.0 - 0.02, 0.2, FRONT - BACK), 0.03), Vector3(x, -0.1, (FRONT + BACK) / 2.0), Kit.paint([Color("d3a274"), Color("c8966a"), Color("dbad80")][i * 5 % 3]))
	Kit.put(_bits, Kit.block(Vector3(HALF * 2 + 0.8, 0.6, FRONT - BACK + 0.8), 0.1), Vector3(0, -0.5, (FRONT + BACK) / 2.0), Kit.paint(Color("bba78b"), 1, Color("9c8a72"), 1.4))
	var stone := Kit.paint(Color("dccbb2"), 1, Color("bba78b"), 1.4, 0.08)
	var plaster := Kit.paint(Color("f6e6ca"), 0, Color.WHITE, 1.0, 0.1)
	Kit.put(_bits, Kit.block(Vector3(HALF * 2 + 0.6, 4.4, 0.3), 0.05), Vector3(0, 2.2, BACK - 0.15), plaster)
	Kit.put(_bits, Kit.block(Vector3(HALF * 2 + 0.6, 0.9, 0.12), 0.04), Vector3(0, 0.45, BACK + 0.04), stone)
	Kit.put(_bits, Kit.block(Vector3(HALF * 2 + 0.8, 0.24, 0.5), 0.06), Vector3(0, 4.45, BACK - 0.1), Kit.paint(DARK))
	for s: float in [-1.0, 1.0]:
		Kit.put(_bits, Kit.block(Vector3(0.3, 4.4, 6.2), 0.05), Vector3(s * (HALF + 0.15), 2.2, BACK + 3.1), plaster)
		Kit.put(_bits, Kit.block(Vector3(0.5, 0.24, 6.4), 0.06), Vector3(s * (HALF + 0.15), 4.45, BACK + 3.1), Kit.paint(DARK))
		Kit.put(_bits, Kit.block(Vector3(0.3, 0.9, 3.2), 0.05), Vector3(s * (HALF + 0.15), 0.45, FRONT - 1.4), stone) # 手前は低く切って、中を見せる
		Kit.put(_bits, Kit.block(Vector3(5.9, 0.5, 0.3), 0.05), Vector3(s * (HALF - 2.7), 0.25, FRONT + 0.15), stone)
	for x: float in [-HALF, -2.5, 2.5, HALF]:
		Kit.put(_bits, Kit.block(Vector3(0.3, 4.4, 0.3), 0.06), Vector3(x, 2.2, BACK + 0.12), Kit.paint(DARK))
	for x: float in [-2.5, 2.5]:
		_hang(Vector3(x, 3.35, -1.3))
	# 入口からまっすぐ受付へ続く敷物
	Kit.put(_bits, Kit.block(Vector3(2.0, 0.05, 6.3), 0.02), Vector3(0, 0.02, 1.7), Kit.paint(GOLD))
	Kit.put(_bits, Kit.block(Vector3(1.72, 0.06, 6.3), 0.02), Vector3(0, 0.025, 1.7), Kit.paint(TEAL))
	for i in 4:
		Kit.put(_bits, Kit.extrude(PackedVector2Array([Vector2(0, -0.35), Vector2(0.35, 0), Vector2(0, 0.35), Vector2(-0.35, 0)]), 0.03, 0.01), Vector3(0, 0.06, -0.6 + i * 1.5), Kit.paint(GOLD), Vector3(-90, 0, 0))


func _hang(at: Vector3) -> void:
	Kit.put(_bits, Kit.block(Vector3(0.05, 1.6, 0.05), 0.01), at + Vector3(0, 1.1, 0), Kit.paint(DARK))
	Shops.lantern(_bits, at, 0.75)


## 腰までの台。at は足元の真ん中
func _counter(at: Vector3, wide: float, deep := 0.95) -> void:
	Kit.put(_bits, Kit.block(Vector3(wide, 0.86, deep), 0.07), at + Vector3(0, 0.43, 0), Kit.paint(WOOD))
	Kit.put(_bits, Kit.block(Vector3(wide + 0.22, 0.13, deep + 0.22), 0.05), at + Vector3(0, 0.92, 0), Kit.paint(Color("dcae78")))
	var count := int(wide / 0.75)
	for i in count:
		Kit.put(_bits, Kit.block(Vector3(0.56, 0.56, 0.06), 0.05), at + Vector3((i - (count - 1) / 2.0) * wide / count, 0.42, deep / 2.0), Kit.paint(WOOD.lightened(0.14)))


# ---- 受付。潜る前の武器とスキル選び ----

func _make_desk() -> void:
	_counter(Vector3(0, 0, -2.35), 4.1)
	Kit.put(_bits, Kit.lathe([[0.0, -0.06], [0.72, -0.06], [0.8, 0.0], [0.72, 0.06], [0.0, 0.06]], 32), Vector3(0, 3.55, BACK + 0.12), Kit.paint(Color("2f6d70")), Vector3(90, 0, 0))
	Shops.lantern(_bits, Vector3(0, 3.5, BACK + 0.4), 0.9, GOLD)
	# 壁の武器。近接・弓・魔法の3種類
	Kit.put(_bits, Kit.block(Vector3(4.3, 1.35, 0.12), 0.05), Vector3(0, 2.0, BACK + 0.1), Kit.paint(Color("b98a5c")))
	Shops._sword(_bits, Vector3(-1.72, 1.5, BACK + 0.26), Vector3.ZERO, 1.0)
	Kit.put(_bits, Kit.lathe([[0.04, 0.0], [0.04, 1.1]], 10), Vector3(-1.12, 1.4, BACK + 0.26), Kit.paint(Color("a47a56")))
	Kit.put(_bits, Kit.block(Vector3(0.5, 0.32, 0.26), 0.06), Vector3(-1.12, 2.4, BACK + 0.28), Kit.paint(Color("a9b0c0")))
	for i in 11: # 弓
		var a := -1.2 + i * 0.24
		Kit.put(_bits, Kit.ball(0.06), Vector3(-0.25 + cos(a) * 0.34, 2.0 + sin(a) * 0.55, BACK + 0.26), Kit.paint(Color("a8744a")), Vector3.ZERO, Vector3(0.8, 1.3, 0.8))
	Kit.put(_bits, Kit.block(Vector3(0.02, 1.02, 0.02), 0.005), Vector3(-0.13, 2.0, BACK + 0.26), Kit.paint(Color("fff4df")))
	for i in 3:
		Kit.put(_bits, Kit.lathe([[0.025, 0.0], [0.025, 0.85], [0.06, 0.88], [0.0, 1.05]], 8), Vector3(0.42 + i * 0.14, 1.48, BACK + 0.26), Kit.paint([Color("d9b48a"), Color("c79a68"), Color("e4c79c")][i]))
	for i in 2: # 杖
		Kit.put(_bits, Kit.lathe([[0.035, 0.0], [0.03, 0.95]], 10), Vector3(1.2 + i * 0.55, 1.42, BACK + 0.26), Kit.paint(Color("8a6a9c")))
		Kit.put(_bits, Kit.ball(0.14), Vector3(1.2 + i * 0.55, 2.47, BACK + 0.28), Kit.paint([Color("ff8a6a"), Color("7fc8ff")][i], 0, Color.WHITE, 1.0, 0.02, 0.6))
	# 台の上。帳面、呼び鈴、スキルの札
	Kit.put(_bits, Kit.block(Vector3(0.36, 0.06, 0.5), 0.02), Vector3(-0.2, 1.02, -2.2), Kit.paint(Color("fffaf0")), Vector3(0, 0, 4))
	Kit.put(_bits, Kit.block(Vector3(0.36, 0.06, 0.5), 0.02), Vector3(0.16, 1.02, -2.2), Kit.paint(Color("fffaf0")), Vector3(0, 0, -4))
	Kit.put(_bits, Kit.lathe([[0.2, 0.0], [0.18, 0.08], [0.1, 0.17], [0.0, 0.19]], 18), Vector3(0.85, 0.99, -2.15), Kit.paint(GOLD))
	for i in 4:
		Kit.put(_bits, Kit.block(Vector3(0.3, 0.42, 0.04), 0.04), Vector3(-1.75 + i * 0.36, 1.16, -2.2), Kit.paint([Color("e58f86"), Color("7fb8d8"), Color("8cbf7c"), Color("f0cf7a")][i]), Vector3(-28, 0, 0))
		Kit.put(_bits, Kit.ball(0.09), Vector3(-1.75 + i * 0.36, 1.18, -2.16), Kit.paint(Color("fffaf0")), Vector3.ZERO, Vector3(1, 1, 0.4))
	for i in 3:
		Kit.put(_bits, Kit.lathe([[0.0, 0.0], [0.1, 0.0], [0.12, 0.17], [0.05, 0.24], [0.05, 0.33], [0.0, 0.33]], 14), Vector3(1.35 + i * 0.28, 0.99, -2.3), Kit.paint([Color("d9554a"), Color("5f8fc0"), Color("67a066")][i], 0, Color.WHITE, 1.0, 0.03, 0.2))


# ---- 換金。持ち帰った宝をお金に替える ----

func _make_money() -> void:
	var x := -4.95
	_counter(Vector3(x, 0, -2.35), 3.4)
	for i in 6: # 窓口の格子
		Kit.put(_bits, Kit.lathe([[0.035, 0.0], [0.035, 1.25]], 8), Vector3(x - 1.5 + i * 0.22, 0.98, -2.55), Kit.paint(GOLD))
	Kit.put(_bits, Kit.block(Vector3(3.4, 0.16, 0.2), 0.05), Vector3(x, 2.3, -2.55), Kit.paint(DARK))
	for s: float in [-1.68, 1.68]:
		Kit.put(_bits, Kit.block(Vector3(0.14, 1.4, 0.14), 0.04), Vector3(x + s, 1.65, -2.55), Kit.paint(DARK))
	Kit.put(_bits, Kit.lathe([[0.0, -0.05], [0.42, -0.05], [0.47, 0.0], [0.42, 0.05], [0.0, 0.05]], 28), Vector3(x, 2.78, -2.5), Kit.paint(Color("e8ae42")), Vector3(90, 0, 0)) # 金貨の看板
	Kit.put(_bits, Kit.lathe([[0.0, -0.05], [0.33, -0.05], [0.33, 0.08], [0.0, 0.08]], 28), Vector3(x, 2.78, -2.5), Kit.paint(Color("f6d06a")), Vector3(90, 0, 0))
	var star := PackedVector2Array()
	for i in 10:
		star.append(Vector2.from_angle(PI / 2.0 + TAU * i / 10.0) * (0.24 if i % 2 == 0 else 0.11))
	Kit.put(_bits, Kit.extrude(star, 0.06, 0.015), Vector3(x, 2.78, -2.4), Kit.paint(Color("d18f36")))
	Kit.put(_bits, Kit.lathe([[0.18, 0.0], [0.17, 0.05], [0.04, 0.09], [0.04, 0.7], [0.0, 0.74]], 16), Vector3(x + 1.15, 0.98, -2.2), Kit.paint(Color("b98a4a"))) # はかり
	Kit.put(_bits, Kit.block(Vector3(0.95, 0.05, 0.05), 0.02), Vector3(x + 1.15, 1.66, -2.2), Kit.paint(Color("b98a4a")), Vector3(0, 0, -9))
	for s: float in [-1.0, 1.0]:
		Kit.put(_bits, Kit.lathe([[0.0, 0.0], [0.1, 0.0], [0.2, 0.08], [0.0, 0.05]], 16), Vector3(x + 1.15 + s * 0.44, 1.35 - s * 0.07, -2.2), Kit.paint(GOLD))
	for i in (0 if counter_free else 14):
		Kit.put(_bits, Kit.lathe([[0.0, 0.0], [0.14, 0.0], [0.14, 0.055], [0.0, 0.055]], 16), Vector3(x - 0.1 + i / 5 * 0.32, 0.99 + i % 5 * 0.06, -2.1), Kit.paint(GOLD, 0, Color.WHITE, 1.0, 0.04, 0.15))
	for i in (0 if counter_free else 3): # 台に載せた宝石
		Kit.put(_bits, Kit.lathe([[0.0, 0.0], [0.19, 0.16], [0.14, 0.27], [0.0, 0.27]], 6), Vector3(x - 1.35 + i * 0.36, 0.99, -2.0), Kit.paint([Color("ff7f8f"), Color("7fd0ff"), Color("9fe08c")][i], 0, Color.WHITE, 1.0, 0.02, 0.35))
	# 奥の金庫と棚
	Kit.put(_bits, Kit.block(Vector3(1.35, 1.6, 0.8), 0.1), Vector3(x - 1.2, 0.8, BACK + 0.5), Kit.paint(Color("8f97a6")))
	Kit.put(_bits, Kit.block(Vector3(1.05, 1.25, 0.1), 0.07), Vector3(x - 1.2, 0.8, BACK + 0.93), Kit.paint(Color("a9b3c4")))
	Kit.put(_bits, Kit.lathe([[0.0, 0.0], [0.24, 0.0], [0.2, 0.1], [0.0, 0.12]], 20), Vector3(x - 1.2, 0.85, BACK + 0.97), Kit.paint(GOLD), Vector3(90, 0, 0))
	for k in 2:
		Kit.put(_bits, Kit.block(Vector3(1.9, 0.1, 0.5), 0.03), Vector3(x + 0.95, 1.5 + k * 0.85, BACK + 0.35), Kit.paint(DARK))
		for i in 5:
			Kit.put(_bits, Kit.lathe([[0.0, 0.0], [0.13, 0.02], [0.17, 0.14], [0.08, 0.26], [0.11, 0.33], [0.0, 0.31]], 14), Vector3(x + 0.2 + i * 0.37, 1.55 + k * 0.85, BACK + 0.38), Kit.paint([Color("d9b48a"), Color("c98f7a"), Color("b7a08e")][(i + k) % 3]))


# ---- 住民からのお願い ----

func _make_wishes() -> void:
	Shops.board(_bits, Vector3(5.0, 2.15, BACK + 0.14), 3.7, 1.9)
	Kit.put(_bits, Kit.block(Vector3(1.5, 0.36, 0.12), 0.07), Vector3(5.0, 3.42, BACK + 0.2), Kit.paint(Color("e0604c")))
	Shops.suit(_bits, 0, Vector3(5.0, 3.44, BACK + 0.3), 0.32)
	Kit.put(_bits, Kit.block(Vector3(1.7, 0.7, 0.55), 0.06), Vector3(5.0, 0.35, BACK + 0.5), Kit.paint(WOOD)) # お礼の品が載った台
	Kit.pot(_bits, Vector3(4.5, 0.7, BACK + 0.5), 0.75)
	for i in 3:
		Kit.put(_bits, Kit.ball(0.14), Vector3(5.05 + i * 0.24, 0.8, BACK + 0.52), Kit.paint(Color("e0a35c")), Vector3.ZERO, Vector3(1.25, 0.75, 0.9))


# ---- 記録の壁。持ち帰った宝と、潜った結果 ----

func _make_records() -> void:
	var wall := -HALF + 0.05
	for k in 2:
		Kit.put(_bits, Kit.block(Vector3(0.6, 0.1, 4.0), 0.03), Vector3(wall + 0.3, 1.25 + k * 1.15, -0.35 + 0.0), Kit.paint(DARK))
	for i in 8: # 飾った宝。まだの場所は、台だけが残る
		var at := Vector3(wall + 0.32, 1.3 + (i / 4) * 1.15, -1.85 + (i % 4) * 1.0)
		Kit.put(_bits, Kit.lathe([[0.24, 0.0], [0.2, 0.12], [0.0, 0.12]], 18), at, Kit.paint(Color("f3e4c8")))
		match i:
			0: Kit.put(_bits, Kit.lathe([[0.0, 0.0], [0.15, 0.0], [0.05, 0.08], [0.05, 0.18], [0.18, 0.3], [0.22, 0.5], [0.0, 0.42]], 20), at + Vector3(0, 0.12, 0), Kit.paint(GOLD, 0, Color.WHITE, 1.0, 0.04, 0.2))
			1: Kit.put(_bits, Kit.lathe([[0.0, 0.0], [0.24, 0.24], [0.17, 0.42], [0.0, 0.42]], 6), at + Vector3(0, 0.12, 0), Kit.paint(Color("ff7f8f"), 0, Color.WHITE, 1.0, 0.02, 0.35))
			2: Kit.put(_bits, Kit.lathe([[0.2, 0.0], [0.24, 0.26], [0.2, 0.26], [0.17, 0.0]], 8), at + Vector3(0, 0.12, 0), Kit.paint(GOLD))
			4: Kit.put(_bits, Kit.ball(0.24), at + Vector3(0, 0.34, 0), Kit.paint(Color("9fd8ff"), 0, Color.WHITE, 1.0, 0.02, 0.5))
			5: Kit.put(_bits, Kit.lathe([[0.0, 0.0], [0.2, 0.05], [0.26, 0.22], [0.12, 0.4], [0.16, 0.5], [0.0, 0.48]], 18), at + Vector3(0, 0.12, 0), Kit.paint(Color("7fb09a")))
	for i in 4: # 潜った日の絵
		var at := Vector3(wall + 0.06, 3.55, -1.85 + i * 1.0)
		Kit.put(_bits, Kit.block(Vector3(0.82, 0.62, 0.08), 0.04), at, Kit.paint(GOLD.darkened(0.12)), Vector3(0, 90, 0))
		Kit.put(_bits, Kit.block(Vector3(0.66, 0.46, 0.1), 0.02), at + Vector3(0.01, 0, 0), Kit.paint([Color("7a6aa0"), Color("5f8f94"), Color("a0705a"), Color("6a7fa8")][i]), Vector3(0, 90, 0))
		Kit.put(_bits, Kit.ball(0.1), at + Vector3(0.06, -0.06, 0.05), Kit.paint(Color("fff4df")), Vector3.ZERO, Vector3(0.3, 1.2, 1))
	for i in 2: # 下に置いた宝箱
		var at := Vector3(-HALF + 0.55, 0.0, -1.2 + i * 1.7)
		Kit.put(_bits, Kit.block(Vector3(1.0, 0.45, 0.65), 0.05), at + Vector3(0, 0.23, 0), Kit.paint(Color("b0704a")), Vector3(0, 90, 0))
		Kit.put(_bits, Kit.extrude(Kit.arch(0.68, 0.02, 0.3), 1.04, 0.04), at + Vector3(0, 0.45, 0), Kit.paint(Color("c4835a")))
		Kit.put(_bits, Kit.block(Vector3(0.1, 0.24, 0.2), 0.03), at + Vector3(0.36, 0.45, 0), Kit.paint(GOLD))


# ---- たまり場。冒険者の話を聞く ----

func _make_lounge() -> void:
	Shops.table(_bits, Vector3(3.6, 0, 1.0))
	Shops.table(_bits, Vector3(5.2, 0, 3.0))
	# 暖炉
	var at := Vector3(HALF - 0.45, 0, 0.6)
	var brick := Kit.paint(Color("c98f74"), 1, Color("a8705a"), 2.6)
	Kit.put(_bits, Kit.block(Vector3(0.95, 1.7, 2.1), 0.08), at + Vector3(0, 0.85, 0), brick)
	Kit.put(_bits, Kit.block(Vector3(0.7, 2.8, 1.2), 0.08), at + Vector3(0.15, 3.0, 0), brick)
	Kit.put(_bits, Kit.block(Vector3(1.15, 0.16, 2.4), 0.05), at + Vector3(-0.04, 1.74, 0), Kit.paint(DARK))
	Kit.put(_bits, Kit.extrude(Kit.arch(1.3, 0.6, 0.45), 0.2, 0.03), at + Vector3(-0.42, 0.1, 0), Kit.paint(Color("5a3444")), Vector3(0, 90, 0))
	for i in 5:
		Kit.put(_bits, Kit.lathe([[0.0, 0.0], [0.15, 0.12], [0.1, 0.34], [0.0, 0.62]], 12), at + Vector3(-0.56, 0.18, (i - 2) * 0.17), Kit.paint([Color("ff9a4a"), Color("ffd070")][i % 2], 0, Color.WHITE, 1.0, 0.02, 1.2), Vector3.ZERO, Vector3.ONE * (1.05 - absf(i - 2) * 0.2))
	Kit.put(_bits, Kit.lathe([[1.75, 0.0], [1.72, 0.05], [0.0, 0.06]], 36), Vector3(3.6, 0, 1.0), Kit.paint(Color("d98a78")))
	Kit.put(_bits, Kit.lathe([[1.45, 0.0], [1.42, 0.02], [0.0, 0.03]], 36), Vector3(3.6, 0.05, 1.0), Kit.paint(Color("f3d9b0")))
	Kit.barrel(_bits, Vector3(6.9, 0, 3.4))
	Kit.barrel(_bits, Vector3(6.9, 0, 4.2))
	# 荷物置き場と、待つための長いす
	Kit.put(_bits, Kit.block(Vector3(2.4, 0.14, 0.6), 0.05), Vector3(-4.6, 0.46, 2.9), Kit.paint(Color("c08b5c")))
	for x: float in [-0.9, 0.9]:
		Kit.put(_bits, Kit.block(Vector3(0.16, 0.42, 0.5), 0.04), Vector3(-4.6 + x, 0.21, 2.9), Kit.paint(DARK))
	Kit.pot(_bits, Vector3(-6.9, 0, 3.8), 1.4, Color("ffd98a"))
	Kit.pot(_bits, Vector3(-1.7, 0, 4.1), 1.1)
	Kit.pot(_bits, Vector3(1.7, 0, 4.1), 1.1)
	Kit.crate(_bits, Vector3(-2.75, 0, 3.6), 14, Color("8fbf6a"))


func _folk(at: Vector3, way: Vector2, cloth: String, hat: String, tint: String, extra := "") -> Doll:
	var one := Doll.new()
	add_child(one)
	one.position = at
	one.way = way
	one.dress({ cloth = cloth, hat = hat, tint = tint, extra = extra })
	return one


func _make_people() -> void:
	_folk(Vector3(0.1, 0.35, -3.25), Vector2(0, 1), "5fa39c", "cap", "2f6d70", "apron") # 受付
	_folk(Vector3(-4.9, 0.35, -3.3), Vector2(0.1, 1), "f0cf7a", "ears", "c98f4a", "apron") # 換金
	var me := Doll.new() # 主人公
	add_child(me)
	me.position = Vector3(0, 0.06, -0.9)
	me.way = Vector2(0.35, -1)
	me.setup("hero")
	var lucky := _folk(Vector3(-4.6, 0, -1.05), Vector2(0.5, 1), "e58f86", "helm", "d9554a")
	lucky.hold("cup")
	lucky.play(&"cheer")
	lucky._process(0.55)
	lucky.set_process(false)
	_folk(Vector3(4.4, 0, -3.0), Vector2(0.1, -1), "b797d6", "hood", "8f6fbe", "bow")
	_folk(Vector3(5.7, 0, -2.8), Vector2(-0.2, -1), "8cbf7c", "straw", "67a066", "basket")
	_folk(Vector3(2.7, 0.36, 1.4), Vector2(1, 0.0), "6ea3d6", "witch", "4a7cba")
	_folk(Vector3(4.4, 0.36, 1.5), Vector2(-1, 0.1), "c9a08a", "helm", "f0cf7a")
	_folk(Vector3(4.3, 0.33, 3.4), Vector2(1, 0.1), "7fc0b4", "ears", "4f8f8a")
	_folk(Vector3(6.0, 0.33, 3.5), Vector2(-1, 0.1), "a9b6d8", "", "a9b6d8")
	_folk(Vector3(-6.1, 0, 0.6), Vector2(-1, -0.2), "eeb06a", "hood", "c98a4a", "shield")
	_folk(Vector3(-4.6, 0.42, 2.95), Vector2(0.4, 1), "c4a4de", "cap", "7a5fa8")
