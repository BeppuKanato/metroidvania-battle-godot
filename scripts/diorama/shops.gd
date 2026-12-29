class_name Shops
extends RefCounted
## 街の、名前のある建物。どれも前の面の足元の真ん中が原点で、turn 度だけ回して置く。

const CREAM := Color("f7e3bd")
const GOLD := Color("f3c757")


## 煙の玉を返す。動かすのは呼んだ側
static func bakery(parent: Node3D, at: Vector3, turn: float) -> Array[MeshInstance3D]:
	var smoke: Array[MeshInstance3D] = []
	var n := Kit.house(parent, at, turn, 4.3, 2.75, 3.6, Color("f7e3bd"), Color("e07a5a"), 1.55)
	Kit.door(n, Vector3(-1.35, 0, 0.02), Color("a8714a"))
	Kit.window(n, Vector3(0, 3.0, 0.03), 0.72, 0.85, true)
	Kit.window(n, Vector3(2.16, 1.35, -1.8), 0.7, 0.85, true, 90)
	# 売り場。くぼんだ窓に台とひさし
	Kit.put(n, Kit.block(Vector3(2.4, 1.35, 0.2), 0.06), Vector3(0.72, 1.55, 0.02), Kit.paint(Color("a8714a")))
	Kit.put(n, Kit.block(Vector3(2.16, 1.12, 0.2), 0.04), Vector3(0.72, 1.55, 0.05), Kit.paint(Color("7b5240")))
	Kit.awning(n, Vector3(0.72, 2.5, 0.05), 2.75, Color("fff4df"), Color("f0a24e"))
	for i in 3:
		Kit.put(n, Kit.ball(0.17), Vector3(0.1 + i * 0.62, 1.62, 0.17), Kit.paint(Color("e0a35c")), Vector3.ZERO, Vector3(1.35, 0.8, 0.8))
	Kit.put(n, Kit.block(Vector3(1.9, 0.07, 0.24), 0.03), Vector3(0.72, 1.47, 0.18), Kit.paint(Color("c79a68")))
	Kit.put(n, Kit.block(Vector3(2.7, 0.78, 0.95), 0.08), Vector3(0.72, 0.39, 0.62), Kit.paint(Color("c08b5c")))
	Kit.put(n, Kit.block(Vector3(2.9, 0.13, 1.15), 0.05), Vector3(0.72, 0.82, 0.62), Kit.paint(Color("dcae78")))
	for i in 4:
		Kit.put(n, Kit.block(Vector3(0.05, 0.6, 0.05), 0.02), Vector3(-0.3 + i * 0.68, 0.36, 1.1), Kit.paint(Color("9c6b48")))
	for i in 10: # 焼きたてのパン
		var p := Vector3(-0.42 + i % 5 * 0.56, 0.98, 0.42 + i / 5 * 0.44)
		var crust := Color("dc9a52") if i % 3 else Color("edbd78")
		Kit.put(n, Kit.ball(0.2), p, Kit.paint(crust, 0, Color.WHITE, 1.0, 0.16), Vector3(0, i * 37, 0), Vector3(1.25, 0.72, 0.9))
		for k in 2:
			Kit.put(n, Kit.ball(0.05), p + Vector3(-0.07 + k * 0.14, 0.125, 0), Kit.paint(Color("f8dfa8")), Vector3(0, 30, 0), Vector3(0.5, 0.5, 1.7))
	Kit.put(n, Kit.lathe([[0.0, 0.0], [0.28, 0.0], [0.38, 0.62], [0.42, 0.66], [0.36, 0.7], [0.0, 0.6]], 22), Vector3(2.45, 0, 0.75), Kit.paint(Color("c79a68"), 3, Color.WHITE, 7.0))
	for i in 6: # 棒パン
		Kit.put(n, Kit.lathe([[0.0, 0.0], [0.07, 0.04], [0.085, 0.5], [0.06, 0.95], [0.0, 1.0]], 12), Vector3(2.45 + cos(i * 1.05) * 0.14, 0.32, 0.75 + sin(i * 1.05) * 0.14), Kit.paint(Color("e0a35c")), Vector3(sin(i * 1.05) * 14, 0, -cos(i * 1.05) * 14))
	# 丸い看板
	Kit.put(n, Kit.block(Vector3(0.07, 0.07, 0.9), 0.02), Vector3(-2.0, 2.72, 0.5), Kit.paint(Color("8a5f42")))
	Kit.put(n, Kit.lathe([[0.0, -0.05], [0.4, -0.05], [0.44, 0.0], [0.4, 0.05], [0.0, 0.05]], 28), Vector3(-2.0, 2.2, 0.75), Kit.paint(Color("fff4df")), Vector3(90, 20, 0))
	Kit.put(n, Kit.ball(0.2), Vector3(-1.98, 2.2, 0.8), Kit.paint(Color("dc9a52")), Vector3(0, 20, 20), Vector3(1.35, 0.85, 0.3))
	# 煙突と煙
	Kit.put(n, Kit.block(Vector3(0.62, 1.7, 0.62), 0.08), Vector3(1.15, 4.4, -1.7), Kit.paint(Color("d8b896"), 1, Color("b58f70"), 3.0))
	Kit.put(n, Kit.block(Vector3(0.8, 0.2, 0.8), 0.07), Vector3(1.15, 5.22, -1.7), Kit.paint(Color("c99f7e")))
	var puff := StandardMaterial3D.new()
	puff.albedo_color = Color(1, 0.99, 0.96, 0.5)
	puff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff.rim_enabled = true
	for i in 6:
		var one := Kit.put(n, Kit.ball(0.34), Vector3(1.15, 5.4, -1.7), puff)
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		smoke.append(one)
	return smoke


static func _sign(n: Node3D, at: Vector3) -> void:
	Kit.put(n, Kit.block(Vector3(0.07, 0.07, 0.9), 0.02), at + Vector3(0, 0.55, -0.25), Kit.paint(Color("8a5f42")))
	Kit.put(n, Kit.lathe([[0.0, -0.05], [0.46, -0.05], [0.5, 0.0], [0.46, 0.05], [0.0, 0.05]], 28), at, Kit.paint(Color("fff4df")), Vector3(90, 20, 0))


static func _sword(n: Node3D, at: Vector3, turn: Vector3, size := 1.0) -> void:
	var s := Node3D.new()
	s.position = at
	s.rotation_degrees = turn
	s.scale = Vector3.ONE * size
	n.add_child(s)
	Kit.put(s, Kit.extrude(PackedVector2Array([Vector2(-0.07, 0), Vector2(0.07, 0), Vector2(0.07, 0.8), Vector2(0, 0.98), Vector2(-0.07, 0.8)]), 0.05, 0.02), Vector3(0, 0.22, 0), Kit.paint(Color("c3cad6")))
	Kit.put(s, Kit.block(Vector3(0.36, 0.08, 0.1), 0.03), Vector3(0, 0.2, 0), Kit.paint(GOLD))
	Kit.put(s, Kit.block(Vector3(0.08, 0.24, 0.08), 0.03), Vector3(0, 0.07, 0), Kit.paint(Color("8a5f42")))


## 道具屋。屋根の下に大きな槌の看板、店先に武器の棚
static func tools(parent: Node3D, at: Vector3, turn: float) -> void:
	var n := Kit.house(parent, at, turn, 4.7, 3.35, 3.6, Color("efe0cb"), Color("6d97bd"), 1.55)
	# 屋根の下の印。槌と剣
	Kit.put(n, Kit.lathe([[0.06, 0.0], [0.06, 1.5]], 12), Vector3(0.5, 3.6, 0.22), Kit.paint(Color("a8744a")), Vector3(0, 0, 42))
	Kit.put(n, Kit.block(Vector3(0.8, 0.44, 0.36), 0.09), Vector3(-0.42, 4.62, 0.22), Kit.paint(Color("a9b0c0")), Vector3(0, 0, 42))
	Kit.awning(n, Vector3(0, 3.62, 0.05), 4.7, Color("fff4df"), Color("6d97bd"), 0.8)
	# 前の壁いっぱいの棚。武器12と、スキル10が、全部見える
	Kit.put(n, Kit.block(Vector3(4.5, 2.72, 0.16), 0.05), Vector3(0, 1.5, 0.05), Kit.paint(Color("8d6146")))
	for k in 4:
		Kit.put(n, Kit.block(Vector3(4.6, 0.09, 0.5), 0.03), Vector3(0, 0.2 + k * SHELF_TALL, 0.26), Kit.paint(Color("c08b5c")))
	for x: float in [-2.26, 0.0, 2.26]:
		Kit.put(n, Kit.block(Vector3(0.1, 2.75, 0.5), 0.03), Vector3(x, 1.5, 0.26), Kit.paint(Color("a8744f")))
	Kit.put(n, Kit.block(Vector3(4.6, 0.2, 0.62), 0.05), Vector3(0, 0.09, 0.26), Kit.paint(Color("a8744f")))
	if not shelf_empty:
		for i in WARES.size():
			ware(n, WARES[i]).position = slot(i)


# ---- 道具屋の品物 ----

const SHELF_TALL := 0.84
static var shelf_empty := false  ## 品物を別に置くとき（道具屋の場面）は、棚だけにする

## 棚の並び。左の4列が武器（段ごとに剣・槌・弓、列ごとに標準・軽い・長い・重い）、右の4列がスキル
const WARES := ["sword_std", "sword_light", "sword_long", "sword_heavy", "thunder", "fire", "ice", "bomb",
	"mallet_std", "mallet_light", "mallet_long", "mallet_heavy", "gravity", "trap", "wall", "shield",
	"bow_std", "bow_light", "bow_long", "bow_heavy", "wind", "decoy"]
## 変種ごとの [長さ, 太さ]
const SHAPES := { "std": [1.0, 1.0], "light": [0.72, 0.85], "long": [1.28, 0.85], "heavy": [1.12, 1.6] }


## i 番の品物の、棚の上の場所。店の前の面の、足元の真ん中が原点
static func slot(i: int) -> Vector3:
	var column := i % 8
	return Vector3(-1.93 + column * 0.52 + (0.22 if column > 3 else 0.0), 0.25 + (2 - i / 8) * SHELF_TALL, 0.3)


## 武器の形。持ち手が原点で、上へ伸びる
static func weapon(parent: Node3D, kind: String, variant: String) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	var long: float = SHAPES[variant][0]
	var fat: float = SHAPES[variant][1]
	var steel := Kit.paint({ "std": Color("c3cad6"), "light": Color("bfe0d8"), "long": Color("c9c6ea"), "heavy": Color("b3a9b4") }[variant])
	var wood := Kit.paint(Color("a47a56"))
	match kind:
		"sword":
			var w := 0.055 * fat
			Kit.put(n, Kit.extrude(PackedVector2Array([Vector2(-w, 0), Vector2(w, 0), Vector2(w, 0.44 * long), Vector2(0, 0.56 * long), Vector2(-w, 0.44 * long)]), 0.045, 0.015), Vector3(0, 0.12, 0), steel)
			Kit.put(n, Kit.block(Vector3(0.18 + 0.05 * fat, 0.055, 0.08), 0.02), Vector3(0, 0.11, 0), Kit.paint(GOLD))
			Kit.put(n, Kit.block(Vector3(0.055, 0.18, 0.055), 0.02), Vector3(0, 0.02, 0), Kit.paint(Color("8a5f42")))
		"mallet":
			Kit.put(n, Kit.lathe([[0.0, -0.08], [0.028, -0.08], [0.028, 0.5 * long], [0.0, 0.5 * long]], 12), Vector3.ZERO, wood)
			Kit.put(n, Kit.block(Vector3(0.17 * fat, 0.2 * minf(fat, 1.35), 0.32 * minf(fat, 1.2)), 0.05), Vector3(0, 0.5 * long, 0), steel)
			for z: float in [-1.0, 1.0]:
				Kit.put(n, Kit.block(Vector3(0.17 * fat + 0.02, 0.2 * minf(fat, 1.35) + 0.02, 0.05), 0.03), Vector3(0, 0.5 * long, z * 0.14 * minf(fat, 1.2)), Kit.paint(Color("e3b35c")))
		"bow": # 弦を後ろ（-z）、矢の向きを前（+z）に
			for i in 27:
				var a := -1.15 + i * 2.3 / 26.0
				Kit.put(n, Kit.ball(0.03 * fat), Vector3(0, sin(a) * 0.34 * long, cos(a) * 0.2 * long - 0.2 * long), Kit.paint({ "std": Color("a8744a"), "light": Color("7fae8a"), "long": Color("8f86c0"), "heavy": Color("8a4f4a") }[variant]), Vector3.ZERO, Vector3(1, 1.4, 1))
			Kit.put(n, Kit.block(Vector3(0.012, 0.62 * long, 0.012), 0.004), Vector3(0, 0, -0.12 * long), Kit.paint(Color("fff4df")))
	return n


## スキルの形。足元が原点で、高さはだいたい0.45
static func charm(parent: Node3D, kind: String) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	var lit := func(color: String, power := 0.45) -> ShaderMaterial: return Kit.paint(Color(color), 0, Color.WHITE, 1.0, 0.03, power)
	match kind:
		"thunder": Kit.put(n, Kit.extrude(PackedVector2Array([Vector2(-0.02, 0.0), Vector2(0.15, 0.27), Vector2(0.04, 0.27), Vector2(0.11, 0.48), Vector2(-0.13, 0.18), Vector2(-0.02, 0.2)]), 0.09, 0.02), Vector3.ZERO, lit.call("ffd84a"))
		"fire":
			Kit.put(n, Kit.lathe([[0.0, 0.0], [0.13, 0.04], [0.17, 0.14], [0.12, 0.27], [0.05, 0.38], [0.0, 0.48]], 20), Vector3.ZERO, lit.call("ff7a45"))
			Kit.put(n, Kit.lathe([[0.0, 0.0], [0.09, 0.04], [0.06, 0.15], [0.0, 0.24]], 16), Vector3(0, 0.03, 0.1), lit.call("ffd466", 0.8))
		"ice":
			for one: Array in [[0.0, 0.46, 0.0, 0.09], [-0.11, 0.3, 16.0, 0.07], [0.11, 0.33, -16.0, 0.07]]:
				Kit.put(n, Kit.lathe([[0.0, 0.0], [one[3], 0.03], [one[3], float(one[1]) * 0.66], [0.0, one[1]]], 6), Vector3(one[0], 0, 0), lit.call("9fdcff"), Vector3(0, 0, one[2]))
		"bomb":
			Kit.put(n, Kit.ball(0.17), Vector3(0, 0.17, 0), Kit.paint(Color("4a4458")))
			Kit.put(n, Kit.lathe([[0.06, 0.0], [0.06, 0.06], [0.0, 0.06]], 14), Vector3(0, 0.32, 0), Kit.paint(Color("8f97a6")))
			Kit.put(n, Kit.ball(0.045), Vector3(0.05, 0.44, 0), lit.call("ffb04a", 1.0))
		"gravity":
			Kit.put(n, Kit.ball(0.14), Vector3(0, 0.23, 0), lit.call("7a4fc0"))
			var ring := TorusMesh.new()
			ring.inner_radius = 0.18
			ring.outer_radius = 0.22
			Kit.put(n, ring, Vector3(0, 0.23, 0), lit.call("d6a8ff", 0.6), Vector3(24, 0, 18))
		"trap":
			Kit.put(n, Kit.lathe([[0.0, 0.0], [0.2, 0.0], [0.2, 0.05], [0.0, 0.05]], 20), Vector3.ZERO, Kit.paint(Color("7d7488")))
			for i in 8:
				var a := TAU * i / 8.0
				Kit.put(n, Kit.lathe([[0.045, 0.0], [0.0, 0.17]], 8), Vector3(cos(a) * 0.17, 0.04, sin(a) * 0.17), Kit.paint(Color("d5d9e2")))
		"wall":
			for i in 6:
				Kit.put(n, Kit.block(Vector3(0.18, 0.125, 0.14), 0.025), Vector3((i % 2) * 0.19 - 0.095 + (0.03 if i / 2 == 1 else -0.01), 0.065 + i / 2 * 0.135, 0), Kit.paint([Color("c9bfae"), Color("b5aa9a"), Color("d8cfbf")][i % 3]))
		"shield":
			Kit.put(n, Kit.lathe([[0.0, 0.05], [0.07, 0.045], [0.08, 0.02], [0.2, 0.0], [0.22, -0.03], [0.0, -0.04]], 28), Vector3(0, 0.23, 0), Kit.paint(Color("6f9fe0")), Vector3(90, 0, 0))
			Kit.put(n, Kit.ball(0.07), Vector3(0, 0.23, 0.04), Kit.paint(GOLD))
		"wind":
			for i in 3:
				var ring := TorusMesh.new()
				ring.inner_radius = 0.07 + i * 0.045
				ring.outer_radius = 0.105 + i * 0.045
				Kit.put(n, ring, Vector3(0.03 * (i % 2), 0.08 + i * 0.14, 0), lit.call("a6ecc0"), Vector3(12, 0, -10 + i * 9))
		"decoy": # そっくりだけど、舌を出している杯
			Kit.put(n, Kit.lathe([[0.0, 0.0], [0.13, 0.0], [0.035, 0.07], [0.035, 0.14], [0.13, 0.2], [0.18, 0.34], [0.17, 0.42], [0.0, 0.34]], 24), Vector3.ZERO, lit.call("e58cc0", 0.2))
			for x: float in [-0.055, 0.055]:
				Kit.put(n, Kit.ball(0.024), Vector3(x, 0.32, 0.165), Kit.paint(Color("3a303c")))
			Kit.put(n, Kit.ball(0.05), Vector3(0, 0.235, 0.16), Kit.paint(Color("e0604c")), Vector3.ZERO, Vector3(0.7, 0.9, 0.5))
	return n


## 棚に置く形。武器は立てかけ、弓は横向きに見せる
static func ware(parent: Node3D, id: String) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	var part := id.split("_")
	if part.size() == 1:
		charm(n, id)
		return n
	var one := weapon(n, part[0], part[1])
	match part[0]:
		"sword": one.position.y = 0.08
		"mallet":
			one.position.y = 0.08
			one.rotation_degrees.y = 90
			one.scale = Vector3.ONE * 0.86
		"bow":
			one.position.y = 0.34
			one.rotation_degrees.y = 90
			one.scale = Vector3.ONE * 0.8
	return n


## 換金所。大きな金貨の看板と、宝を載せる台
static func exchange(parent: Node3D, at: Vector3, turn: float) -> void:
	var n := Kit.house(parent, at, turn, 4.0, 3.0, 3.4, Color("f3e6cf"), Color("7fae8f"), 1.4)
	Kit.door(n, Vector3(-1.2, 0, 0.02), Color("6d9478"))
	Kit.window(n, Vector3(0, 3.05, 0.03), 0.62, 0.72)
	_sign(n, Vector3(-2.0, 2.4, 0.75))
	Kit.put(n, Kit.lathe([[0.0, -0.04], [0.3, -0.04], [0.33, 0.0], [0.3, 0.04], [0.0, 0.04]], 28), Vector3(-1.97, 2.4, 0.82), Kit.paint(GOLD, 0, Color.WHITE, 1.0, 0.04, 0.2), Vector3(90, 20, 0))
	Kit.awning(n, Vector3(0.72, 2.35, 0.05), 2.3, Color("fff4df"), Color("7fae8f"))
	Kit.put(n, Kit.block(Vector3(2.0, 1.1, 0.2), 0.05), Vector3(0.72, 1.5, 0.04), Kit.paint(Color("6b5240")))
	Kit.put(n, Kit.block(Vector3(2.4, 0.85, 0.85), 0.08), Vector3(0.72, 0.43, 0.6), Kit.paint(Color("c49a6a")))
	Kit.put(n, Kit.block(Vector3(2.6, 0.13, 1.05), 0.05), Vector3(0.72, 0.9, 0.6), Kit.paint(Color("dcb684")))
	for i in 9: # 積んだ金貨
		Kit.put(n, Kit.lathe([[0.0, 0.0], [0.13, 0.0], [0.13, 0.05], [0.0, 0.05]], 16), Vector3(1.45 - i / 4 * 0.3, 0.97 + i % 4 * 0.055, 0.72), Kit.paint(GOLD, 0, Color.WHITE, 1.0, 0.04, 0.15))
	Kit.put(n, Kit.lathe([[0.16, 0.0], [0.15, 0.05], [0.035, 0.08], [0.035, 0.55], [0.0, 0.58]], 16), Vector3(0.2, 0.96, 0.62), Kit.paint(Color("b98a4a"))) # はかり
	Kit.put(n, Kit.block(Vector3(0.8, 0.05, 0.05), 0.02), Vector3(0.2, 1.48, 0.62), Kit.paint(Color("b98a4a")))
	for x: float in [-0.38, 0.38]:
		Kit.put(n, Kit.lathe([[0.0, 0.0], [0.17, 0.05]], 16), Vector3(0.2 + x, 1.22, 0.62), Kit.paint(GOLD))


## 食堂。窓が大きく、外にも席がある
static func diner(parent: Node3D, at: Vector3, turn: float) -> void:
	var n := Kit.house(parent, at, turn, 5.6, 2.6, 4.0, Color("f5d9bd"), Color("d99a4e"), 1.7)
	Kit.door(n, Vector3(0, 0, 0.02), Color("a35d44"), 1.2, 1.8)
	for x: float in [-1.75, 1.75]:
		Kit.window(n, Vector3(x, 0.95, 0.03), 1.15, 1.05, true)
	Kit.window(n, Vector3(0, 2.75, 0.03), 0.8, 0.85)
	_sign(n, Vector3(2.6, 2.55, 0.8))
	Kit.put(n, Kit.lathe([[0.0, 0.0], [0.2, 0.0], [0.27, 0.18], [0.0, 0.18]], 20), Vector3(2.62, 2.42, 0.86), Kit.paint(Color("c4657a")))
	for i in 3: # 看板の、湯気の立つ椀
		Kit.put(n, Kit.ball(0.045), Vector3(2.52 + i * 0.1, 2.7 + 0.05 * (i % 2), 0.88), Kit.paint(Color("d8b896")), Vector3.ZERO, Vector3(0.7, 1.8, 0.7))
	for x: float in [-1.9, 1.9]:
		table(n, Vector3(x, 0, 2.4))


static func table(parent: Node3D, at: Vector3) -> void:
	Kit.put(parent, Kit.lathe([[0.26, 0.0], [0.09, 0.1], [0.09, 0.62], [0.62, 0.64], [0.64, 0.7], [0.62, 0.75], [0.0, 0.75]], 28), at, Kit.paint(Color("c08b5c")))
	for i in 3:
		var a := i * TAU / 3.0 + 0.6
		Kit.put(parent, Kit.lathe([[0.17, 0.0], [0.15, 0.34], [0.23, 0.36], [0.23, 0.44], [0.0, 0.44]], 18), at + Vector3(cos(a) * 1.0, 0, sin(a) * 1.0), Kit.paint(Color("a8714a")))
	Kit.put(parent, Kit.lathe([[0.0, 0.0], [0.12, 0.0], [0.2, 0.1], [0.0, 0.09]], 18), at + Vector3(-0.2, 0.75, 0.1), Kit.paint(Color("fff4df")))
	Kit.put(parent, Kit.lathe([[0.1, 0.0], [0.1, 0.24], [0.0, 0.24]], 14), at + Vector3(0.25, 0.75, -0.08), Kit.paint(Color("e0a35c")))


## カジノ。縞のテントと、電飾、トランプの看板
static func casino(parent: Node3D, at: Vector3, turn: float) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees.y = turn
	parent.add_child(n)
	var middle := Vector3(0, 0, -3.0)
	for i in 16:
		var m := Kit.paint(Color("e06a5a") if i % 2 else Color("ffe9b8"))
		var from := i / 16.0
		var to := (i + 1) / 16.0
		Kit.put(n, Kit.lathe([[2.9, 0.0], [3.0, 2.9]], 5, from, to), middle, m)
		Kit.put(n, Kit.lathe([[3.45, 2.75], [3.3, 3.0], [1.7, 4.3], [0.55, 6.2], [0.0, 6.9]], 5, from, to), middle, m)
		var a := TAU * (i + 0.5) / 16.0
		Kit.put(n, Kit.ball(0.3), middle + Vector3(cos(a) * 3.35, 2.72, sin(a) * 3.35), m, Vector3.ZERO, Vector3(1.6, 0.9, 1.6))
		Kit.put(n, Kit.ball(0.11), middle + Vector3(cos(a) * 3.55, 2.98, sin(a) * 3.55), Kit.paint(Color("fff0b8"), 0, Color.WHITE, 1.0, 0.0, 0.5 + Kit.night * 1.6))
	Kit.put(n, Kit.lathe([[0.05, 0.0], [0.05, 1.3]], 8), middle + Vector3(0, 6.8, 0), Kit.paint(Color("8a5f42")))
	Kit.put(n, Kit.extrude(PackedVector2Array([Vector2(0, 0), Vector2(1.1, -0.3), Vector2(0, -0.62)]), 0.05, 0.015), middle + Vector3(0.04, 8.05, 0), Kit.paint(Color("d9554a")))
	Kit.put(n, Kit.extrude(Kit.arch(2.3, 1.6, 1.0), 0.6, 0.1), Vector3(0, 0, -0.1), Kit.paint(Color("ffd88a")))
	Kit.put(n, Kit.extrude(Kit.arch(1.6, 1.4, 0.75), 0.6, 0.04), Vector3(0, 0, -0.02), Kit.paint(Color("5b2a44"), 0, Color.WHITE, 1.0, 0.1, Kit.night * 0.35))
	for x: float in [-1.0, 1.0]: # 入口の幕
		Kit.put(n, Kit.extrude(PackedVector2Array([Vector2(0, 0), Vector2(x * 0.62, 0), Vector2(x * 0.72, 1.95), Vector2(x * -0.05, 2.05), Vector2(x * 0.36, 0.95)]), 0.1, 0.03), Vector3(x * 0.1, 0, 0.3), Kit.paint(Color("c4506a")))
	for i in 9:
		var a := PI * i / 8.0
		Kit.put(n, Kit.ball(0.085), Vector3(cos(a) * 1.0, 1.65 + sin(a) * 0.86, 0.24), Kit.paint(Color("fff0b8"), 0, Color.WHITE, 1.0, 0.0, 0.5 + Kit.night * 1.6))
	for i in 3:
		var card := Node3D.new()
		card.position = Vector3((i - 1) * 0.86, 3.35 - absf(i - 1) * 0.12, 0.5)
		card.rotation_degrees.z = (1 - i) * 14.0
		n.add_child(card)
		Kit.put(card, Kit.block(Vector3(0.84, 1.16, 0.09), 0.08), Vector3.ZERO, Kit.paint(Color("fffaf0"), 0, Color.WHITE, 1.0, 0.03, Kit.night * 0.3))
		suit(card, i, Vector3(0, 0, 0.07), 0.55)


## 0=ハート 1=スペード 2=ダイヤ
static func suit(n: Node3D, kind: int, at: Vector3, size: float) -> void:
	var m := Kit.paint(Color("d9455f") if kind != 1 else Color("3a3550"))
	var s := size / 2.0
	if kind == 2:
		Kit.put(n, Kit.extrude(PackedVector2Array([Vector2(0, -s), Vector2(s * 0.75, 0), Vector2(0, s), Vector2(-s * 0.75, 0)]), 0.05, 0.015), at, m)
		return
	var up := 1.0 if kind == 0 else -1.0
	for x: float in [-1.0, 1.0]:
		Kit.put(n, Kit.lathe([[0.0, -0.025], [s * 0.5, -0.025], [s * 0.5, 0.025], [0.0, 0.025]], 20), at + Vector3(x * s * 0.44, up * s * 0.28, 0), m, Vector3(90, 0, 0))
	Kit.put(n, Kit.extrude(PackedVector2Array([Vector2(-s * 0.9, up * s * 0.12), Vector2(s * 0.9, up * s * 0.12), Vector2(0, -up * s)]), 0.05, 0.01), at, m)
	if kind == 1:
		Kit.put(n, Kit.extrude(PackedVector2Array([Vector2(0, 0), Vector2(s * 0.34, -s), Vector2(-s * 0.34, -s)]), 0.05, 0.01), at, m)


## 噴水。flow が偽なら、水が止まって枯れている
static func fountain(parent: Node3D, at: Vector3, flow := true) -> void:
	var stone := Kit.paint(Color("e2d8c8"))
	Kit.put(parent, Kit.lathe([[2.5, 0.0], [2.6, 0.62], [2.5, 0.7], [2.25, 0.7], [2.2, 0.3], [0.0, 0.28]], 40), at, stone)
	Kit.put(parent, Kit.lathe([[0.5, 0.2], [0.28, 0.6], [0.26, 1.3], [1.15, 1.62], [1.25, 1.78], [1.1, 1.78], [0.2, 1.6], [0.16, 2.3], [0.55, 2.5], [0.6, 2.62], [0.0, 2.56]], 32), at, stone)
	if not flow:
		return
	var water := Kit.paint(Color("8fd3ea"), 0, Color.WHITE, 1.0, 0.1, 0.18)
	Kit.put(parent, Kit.lathe([[2.24, 0.56], [0.0, 0.58]], 40), at, water)
	Kit.put(parent, Kit.lathe([[1.12, 1.76], [0.0, 1.78]], 30), at, water)
	for ring: Array in [[8, 1.14, 1.76, 1.75, 0.55], [6, 0.55, 2.62, 1.0, 1.78]]:
		for i in ring[0]:
			var a: float = TAU * i / ring[0] + 0.2
			for k in 6: # 落ちる水は、玉をつないで弧にする
				var t := (k + 0.5) / 6.0
				var r := lerpf(ring[1], ring[3], t)
				var y := lerpf(ring[2], ring[4], t * t)
				Kit.put(parent, Kit.ball(0.11), at + Vector3(cos(a) * r, y, sin(a) * r), water, Vector3.ZERO, Vector3(0.8, 1.7, 0.8))
	for k in 5:
		Kit.put(parent, Kit.ball(0.13), at + Vector3(0, 2.7 + k * 0.16, 0), water, Vector3.ZERO, Vector3.ONE * (1.1 - k * 0.16))


## 楽隊の舞台
static func stage(parent: Node3D, at: Vector3, turn: float) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees.y = turn
	parent.add_child(n)
	Kit.put(n, Kit.lathe([[2.5, 0.0], [2.5, 0.5], [2.4, 0.58], [0.0, 0.58]], 8), Vector3.ZERO, Kit.paint(Color("d9c3a0")))
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		if i in [1, 2]: # 正面は開けておく
			continue
		Kit.put(n, Kit.lathe([[0.1, 0.0], [0.08, 2.6]], 12), Vector3(cos(a) * 2.2, 0.55, sin(a) * 2.2), Kit.paint(Color("fff4df")))
	for i in 8:
		Kit.put(n, Kit.lathe([[2.75, 3.05], [2.65, 3.2], [1.3, 4.0], [0.35, 4.7], [0.0, 5.0]], 3, i / 8.0, (i + 1) / 8.0), Vector3.ZERO, Kit.paint(Color("b98fd0") if i % 2 else Color("f7e6f0")))
	Kit.put(n, Kit.ball(0.18), Vector3(0, 5.05, 0), Kit.paint(GOLD))


## 王城。横幅は約26。前の面の足元の真ん中が原点
static func castle(parent: Node3D, at: Vector3) -> void:
	var n := Node3D.new()
	n.position = at
	parent.add_child(n)
	var wall := Kit.paint(Color("f4e8d4"), 1, Color("dccbb0"), 0.7, 0.06)
	var trim := Kit.paint(Color("fff6e4"))
	var roof := Kit.paint(Color("c8687c"), 3, Color.WHITE, 1.2, 0.1)
	var deep := Kit.paint(Color("a9557a"), 3, Color.WHITE, 1.2, 0.1)
	var tower := func(x: float, z: float, r: float, tall: float, tint: ShaderMaterial, flag: bool) -> void:
		Kit.put(n, Kit.lathe([[r * 1.12, 0.0], [r, 0.7], [r * 0.95, tall], [r * 1.2, tall + 0.5], [r * 1.2, tall + 1.0], [0.0, tall + 1.0]], 28), Vector3(x, 0, z), wall)
		Kit.put(n, Kit.lathe([[r * 1.2, tall + 0.72], [r * 1.26, tall + 0.8], [r * 1.26, tall + 1.0], [r * 1.2, tall + 1.06]], 28), Vector3(x, 0, z), trim)
		var dome := []
		for i in 11: # 街の家とそろえた、丸い屋根
			var a := PI / 2.0 * i / 10.0
			dome.append([cos(a) * r * 1.36, tall + 0.95 + sin(a) * r * 1.75])
		Kit.put(n, Kit.lathe(dome, 28), Vector3(x, 0, z), tint)
		Kit.put(n, Kit.ball(0.16), Vector3(x, tall + 0.95 + r * 1.75, z), Kit.paint(GOLD))
		if flag:
			Kit.put(n, Kit.lathe([[0.05, 0.0], [0.05, 1.5]], 8), Vector3(x, tall + 0.95 + r * 1.75, z), Kit.paint(Color("8a5f42")))
			Kit.put(n, Kit.extrude(PackedVector2Array([Vector2(0, 0), Vector2(1.4, -0.36), Vector2(0, -0.75)]), 0.05, 0.015), Vector3(x + 0.05, tall + 2.4 + r * 1.75, z), Kit.paint(Color("f3c757")))
		var count := int(tall / 3.2)
		for i in count:
			Kit.window(n, Vector3(x, 1.8 + i * 3.0, z + r * 0.97), 0.55, 0.85)
	# 前の城壁と門
	for side: float in [-1.0, 1.0]:
		Kit.put(n, Kit.block(Vector3(8.4, 4.4, 1.4), 0.1), Vector3(side * 7.4, 2.2, 0), wall)
		for i in 7:
			Kit.put(n, Kit.block(Vector3(0.75, 0.7, 1.5), 0.08), Vector3(side * (3.9 + i * 1.22), 4.65, 0), trim)
		tower.call(side * 3.1, 0.3, 1.25, 6.2, deep, false)
		tower.call(side * 12.2, 0.0, 1.55, 6.6, roof, true)
	Kit.put(n, Kit.block(Vector3(5.0, 5.4, 1.5), 0.1), Vector3(0, 2.7, 0), wall)
	for i in 4:
		Kit.put(n, Kit.block(Vector3(0.75, 0.7, 1.6), 0.08), Vector3(-1.8 + i * 1.2, 5.65, 0), trim)
	Kit.put(n, Kit.extrude(Kit.arch(3.3, 2.0, 1.6), 0.4, 0.1), Vector3(0, 0, 0.72), trim)
	Kit.put(n, Kit.extrude(Kit.arch(2.6, 1.9, 1.25), 0.4, 0.05), Vector3(0, 0, 0.82), Kit.paint(Color("a8714a")))
	for i in 5:
		Kit.put(n, Kit.block(Vector3(0.06, 2.6, 0.06), 0.02), Vector3(-0.9 + i * 0.45, 1.35, 1.05), Kit.paint(Color("8a5a3a")))
	for x: float in [-1.0, 1.0]:
		Kit.put(n, Kit.ball(0.12), Vector3(x * 0.2, 1.3, 1.08), Kit.paint(GOLD))
	Kit.put(n, Kit.lathe([[0.0, -0.1], [0.62, -0.1], [0.7, 0.0], [0.62, 0.1], [0.0, 0.1]], 30), Vector3(0, 4.55, 0.8), Kit.paint(GOLD, 0, Color.WHITE, 1.0, 0.05, 0.12), Vector3(90, 0, 0)) # 国の紋章は、宝の杯
	Kit.put(n, Kit.lathe([[0.0, -0.3], [0.2, -0.3], [0.06, -0.16], [0.06, -0.04], [0.26, 0.1], [0.3, 0.34], [0.0, 0.34]], 20), Vector3(0, 4.52, 0.95), Kit.paint(Color("e0604c")), Vector3.ZERO, Vector3(1, 1, 0.35))
	for x: float in [-6.4, 6.4]: # 垂れ幕
		Kit.put(n, Kit.extrude(PackedVector2Array([Vector2(-0.75, 0), Vector2(-0.75, -2.9), Vector2(0, -2.3), Vector2(0.75, -2.9), Vector2(0.75, 0)]), 0.1, 0.03), Vector3(x, 4.0, 0.78), Kit.paint(Color("e0604c")))
		Kit.put(n, Kit.lathe([[0.0, -0.03], [0.34, -0.03], [0.34, 0.03], [0.0, 0.03]], 22), Vector3(x, 2.75, 0.86), Kit.paint(GOLD), Vector3(90, 0, 0))
	# 本丸
	Kit.put(n, Kit.block(Vector3(11.5, 9.0, 6.0), 0.12), Vector3(0, 4.5, -7.0), wall)
	Kit.put(n, Kit.extrude(Kit.shell(11.6, 0.0, 2.6, 0.45), 7.0, 0.14), Vector3(0, 8.9, -7.0), roof)
	Kit.put(n, Kit.extrude(Kit.arch(11.4, 0.1, 2.5), 5.9, 0.1), Vector3(0, 8.9, -7.0), wall)
	for i in 5:
		Kit.window(n, Vector3(-4.0 + i * 2.0, 6.6, -3.95), 0.8, 1.25)
	Kit.window(n, Vector3(0, 9.0, -4.02), 1.3, 1.5)
	tower.call(-6.6, -6.5, 1.7, 11.0, deep, true)
	tower.call(6.6, -6.5, 1.7, 11.0, deep, true)
	tower.call(0.0, -10.5, 2.5, 15.0, roof, true)
	tower.call(-3.6, -9.5, 1.15, 13.2, deep, false)
	tower.call(3.6, -9.5, 1.15, 13.2, deep, false)


## 丘の屋敷
static func mansion(parent: Node3D, at: Vector3, turn: float) -> void:
	var n := Kit.house(parent, at, turn, 7.0, 4.2, 4.4, Color("fdf1da"), Color("5c93b4"), 1.9)
	Kit.door(n, Vector3(0, 0, 0.02), Color("8a5a3a"), 1.4, 2.1)
	for x: float in [-2.5, -1.45, 1.45, 2.5]:
		Kit.window(n, Vector3(x, 0.95, 0.03), 0.7, 0.95, true)
	for x: float in [-2.3, -0.75, 0.75, 2.3]:
		Kit.window(n, Vector3(x, 3.1, 0.03), 0.7, 0.9)
	Kit.window(n, Vector3(0, 4.75, 0.03), 0.8, 0.8)
	for x: float in [-1.2, 1.2]:
		Kit.put(n, Kit.lathe([[0.2, 0.0], [0.15, 0.2], [0.13, 2.5], [0.2, 2.65]], 16), Vector3(x, 0, 0.95), Kit.paint(Color("fffaf0")))
	Kit.put(n, Kit.block(Vector3(3.1, 0.22, 1.5), 0.08), Vector3(0, 2.75, 0.55), Kit.paint(Color("fffaf0")))


## 主人公の家。小さくて、屋根につぎはぎがある
static func my_home(parent: Node3D, at: Vector3, turn: float) -> void:
	var n := Kit.house(parent, at, turn, 2.7, 1.7, 2.6, Color("e6d8c2"), Color("b7a08e"), 1.05)
	Kit.door(n, Vector3(-0.5, 0, 0.02), Color("8f7a5e"), 0.85, 1.5)
	Kit.window(n, Vector3(0.65, 0.75, 0.03), 0.55, 0.65)
	for one: Array in [[-0.75, 2.62, -0.9, 32, "c98f7a"], [0.5, 2.98, -1.7, -18, "8fa8b8"]]:
		Kit.put(n, Kit.block(Vector3(0.7, 0.1, 0.62), 0.04), Vector3(one[0], one[1], one[2]), Kit.paint(Color(one[4])), Vector3(0, 12, one[3]))
	Kit.put(n, Kit.block(Vector3(0.32, 0.4, 0.3), 0.05), Vector3(-1.35, 0.95, 0.35), Kit.paint(Color("e0604c"))) # 郵便受け
	Kit.put(n, Kit.block(Vector3(0.08, 0.8, 0.08), 0.02), Vector3(-1.35, 0.4, 0.35), Kit.paint(Color("8a5f42")))


## 桟橋と舟
static func harbor(parent: Node3D, at: Vector3) -> void:
	for i in 9:
		Kit.put(parent, Kit.block(Vector3(2.4, 0.16, 0.72), 0.05), at + Vector3(0, 0.02, i * 0.78), Kit.paint(Color("c79a68") if i % 2 else Color("b98a5c")))
	for i in 4:
		for x: float in [-1.15, 1.15]:
			Kit.put(parent, Kit.lathe([[0.13, -2.0], [0.12, 0.45], [0.0, 0.5]], 12), at + Vector3(x, 0, 0.5 + i * 1.9), Kit.paint(Color("8a5f42")))
	var b := Node3D.new()
	b.position = at + Vector3(4.0, -0.75, 3.6)
	b.rotation_degrees.y = -24
	parent.add_child(b)
	var hull := PackedVector2Array([Vector2(-2.2, 0.75), Vector2(-1.7, -0.25), Vector2(1.5, -0.25), Vector2(2.5, 0.95)])
	Kit.put(b, Kit.extrude(hull, 1.7, 0.4), Vector3(0, 0.25, 0), Kit.paint(Color("c4705a")))
	Kit.put(b, Kit.block(Vector3(3.6, 0.1, 1.2), 0.03), Vector3(-0.1, 0.92, 0), Kit.paint(Color("e0b684")))
	Kit.put(b, Kit.lathe([[0.08, 0.0], [0.06, 3.9]], 10), Vector3(0.2, 0.8, 0), Kit.paint(Color("8a5f42")))
	Kit.put(b, Kit.extrude(PackedVector2Array([Vector2(0, 0), Vector2(0, 2.9), Vector2(-1.8, 0.2)]), 0.08, 0.03), Vector3(0.1, 1.5, 0), Kit.paint(Color("fff4df")))


## ギルドの印。迷宮を照らすランタン
static func lantern(n: Node3D, at: Vector3, size: float, frame := Color("8a5f42")) -> void:
	var g := Node3D.new()
	g.position = at
	g.scale = Vector3.ONE * size
	n.add_child(g)
	var iron := Kit.paint(frame)
	Kit.put(g, Kit.lathe([[0.0, -0.5], [0.34, -0.5], [0.36, -0.4], [0.28, -0.34], [0.0, -0.34]], 20), Vector3.ZERO, iron)
	Kit.put(g, Kit.lathe([[0.22, -0.34], [0.3, -0.1], [0.28, 0.12], [0.2, 0.26]], 20), Vector3.ZERO, Kit.paint(Color("ffd98a"), 0, Color.WHITE, 1.0, 0.02, 0.6 + Kit.night * 1.2))
	Kit.put(g, Kit.lathe([[0.36, 0.24], [0.3, 0.32], [0.1, 0.48], [0.0, 0.5]], 20), Vector3.ZERO, iron)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		Kit.put(g, Kit.block(Vector3(0.05, 0.62, 0.05), 0.02), Vector3(cos(a) * 0.29, -0.05, sin(a) * 0.29), iron)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.09
	ring.outer_radius = 0.14
	Kit.put(g, ring, Vector3(0, 0.6, 0), iron, Vector3(90, 0, 0))


## お願いの貼り紙が並ぶ板。wide と tall は板の大きさ
static func board(n: Node3D, at: Vector3, wide: float, tall: float, turn := 0.0) -> void:
	var b := Node3D.new()
	b.position = at
	b.rotation_degrees.y = turn
	n.add_child(b)
	Kit.put(b, Kit.block(Vector3(wide + 0.22, tall + 0.22, 0.12), 0.06), Vector3.ZERO, Kit.paint(Color("8a5f42")))
	Kit.put(b, Kit.block(Vector3(wide, tall, 0.14), 0.03), Vector3(0, 0, 0.02), Kit.paint(Color("d2a878")))
	var across := maxi(2, int(wide / 0.52))
	var down := maxi(2, int(tall / 0.58))
	for i in across * down:
		if i % 7 == 5: # はがされた跡
			continue
		var p := Vector3((i % across - (across - 1) / 2.0) * wide / across, (i / across - (down - 1) / 2.0) * tall / down, 0.11)
		var tilt := float((i * 37) % 13 - 6)
		Kit.put(b, Kit.block(Vector3(0.36, 0.44, 0.03), 0.02), p, Kit.paint([Color("fffaf0"), Color("ffedc2"), Color("f7dcd4"), Color("dcebe6")][i * 3 % 4]), Vector3(0, 0, tilt))
		for k in 3: # 文字の行
			Kit.put(b, Kit.block(Vector3([0.24, 0.2, 0.13][k], 0.022, 0.02), 0.008), p + Vector3(0, 0.05 - k * 0.075, 0.02), Kit.paint(Color("b7a08e")), Vector3(0, 0, tilt))
		Kit.put(b, Kit.ball(0.04), p + Vector3(0, 0.17, 0.03), Kit.paint([Color("d9554a"), Color("5f8fc0"), Color("67a066")][i % 3]))


## ギルド。冒険者の拠点。2階建てで、扉はいつも開いている
static func guild(parent: Node3D, at: Vector3, turn: float) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees.y = turn
	parent.add_child(n)
	var wide := 6.6
	var deep := 4.4
	var wood := Kit.paint(Color("94664a"))
	var stone := Kit.paint(Color("dccbb2"), 1, Color("bba78b"), 1.5, 0.08)
	var roof := Color("3f8a86")
	# 1階は石、2階は白い壁に木の骨組み
	Kit.put(n, Kit.block(Vector3(wide, 2.9, deep), 0.1), Vector3(0, 1.45, -deep / 2.0), stone)
	Kit.put(n, Kit.extrude(Kit.arch(wide + 0.3, 2.1, 1.9), deep + 0.3, 0.1), Vector3(0, 2.8, -deep / 2.0 + 0.05), Kit.paint(Color("f8ead0"), 0, Color.WHITE, 1.0, 0.1))
	Kit.put(n, Kit.extrude(Kit.shell(wide + 0.36, 2.0, 1.92, 0.36), deep + 1.0, 0.14), Vector3(0, 2.8, -deep / 2.0 + 0.1), Kit.paint(roof, 3, Color.WHITE, 1.5, 0.12))
	Kit.put(n, Kit.extrude(Kit.shell(wide + 0.32, 2.04, 1.88, 0.15), 0.16, 0.05), Vector3(0, 2.8, 0.62), Kit.paint(GOLD))
	Kit.put(n, Kit.block(Vector3(wide + 0.55, 0.3, deep + 0.5), 0.07), Vector3(0, 2.85, -deep / 2.0 + 0.05), wood)
	for x: float in [-3.3, -1.75, 1.75, 3.3]:
		Kit.put(n, Kit.block(Vector3(0.22, 2.1, 0.16), 0.05), Vector3(x, 3.95, 0.24), wood)
	for s: float in [-1.0, 1.0]:
		Kit.put(n, Kit.block(Vector3(0.17, 1.9, 0.12), 0.04), Vector3(s * 2.52, 3.9, 0.22), wood, Vector3(0, 0, s * 40))
	Kit.put(n, Kit.block(Vector3(wide + 0.3, 0.18, 0.16), 0.05), Vector3(0, 4.95, 0.24), wood)
	for x: float in [-0.95, 0.95]:
		Kit.window(n, Vector3(x, 3.4, 0.22), 0.8, 1.1, true)
	# 開いた大扉。中の灯りが見える
	Kit.put(n, Kit.extrude(Kit.arch(2.75, 1.5, 0.95), 0.5, 0.1), Vector3(0, 0, 0.02), Kit.paint(Color("f3e4c8")))
	Kit.put(n, Kit.extrude(Kit.arch(2.25, 1.45, 0.75), 0.5, 0.03), Vector3(0, 0, 0.05), Kit.paint(Color("e8a45c").lerp(Color("ffb765"), Kit.night), 0, Color.WHITE, 1.0, 0.08, 0.1 + Kit.night * 0.55))
	Kit.put(n, Kit.block(Vector3(1.5, 0.5, 0.05), 0.04), Vector3(0, 0.45, 0.31), Kit.paint(Color("b87a48"))) # 奥の受付の影
	Kit.put(n, Kit.ball(0.17), Vector3(0, 0.98, 0.27), Kit.paint(Color("fff4df")), Vector3.ZERO, Vector3(1, 1, 0.4))
	lantern(n, Vector3(0, 1.75, 0.4), 0.42)
	for s: float in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.position = Vector3(s * 1.2, 0, 0.32)
		leaf.rotation_degrees.y = s * 118.0 # 手前へ開いた扉
		leaf.scale.x = -s
		n.add_child(leaf)
		Kit.put(leaf, Kit.block(Vector3(1.05, 1.95, 0.12), 0.05), Vector3(0.52, 0.98, 0), Kit.paint(Color("a35d44")))
		for y: float in [0.45, 1.5]:
			Kit.put(leaf, Kit.block(Vector3(0.95, 0.1, 0.16), 0.03), Vector3(0.52, y, 0), Kit.paint(Color("6f6a78")))
	for i in 2: # 上がり段
		Kit.put(n, Kit.block(Vector3(3.6 - i * 0.5, 0.14, 1.1 - i * 0.4), 0.05), Vector3(0, 0.05 + i * 0.1, 0.75 - i * 0.2), Kit.paint(Color("e6dccd")))
	# 大きな看板。ギルドの印
	Kit.put(n, Kit.lathe([[0.0, -0.07], [0.72, -0.07], [0.8, 0.0], [0.72, 0.07], [0.0, 0.07]], 32), Vector3(0, 5.45, 0.4), Kit.paint(Color("2f6d70")), Vector3(90, 0, 0))
	Kit.put(n, Kit.lathe([[0.7, 0.04], [0.74, 0.1], [0.8, 0.04]], 32), Vector3(0, 5.45, 0.4), Kit.paint(GOLD), Vector3(90, 0, 0))
	lantern(n, Vector3(0, 5.4, 0.55), 0.95, GOLD)
	for s: float in [-1.0, 1.0]: # 垂れ幕と、壁の灯り
		Kit.put(n, Kit.extrude(PackedVector2Array([Vector2(-0.34, 0), Vector2(-0.34, -1.75), Vector2(0, -1.4), Vector2(0.34, -1.75), Vector2(0.34, 0)]), 0.07, 0.02), Vector3(s * 1.78, 2.62, 0.16), Kit.paint(Color("3f8a86")))
		Kit.put(n, Kit.lathe([[0.0, -0.03], [0.18, -0.03], [0.18, 0.03], [0.0, 0.03]], 18), Vector3(s * 1.78, 2.05, 0.21), Kit.paint(GOLD), Vector3(90, 0, 0))
	board(n, Vector3(-2.72, 1.3, 0.12), 0.95, 1.2)
	Kit.window(n, Vector3(2.72, 0.95, 0.04), 0.75, 1.0, true)
	Kit.barrel(n, Vector3(3.0, 0, 0.75))
	_sword(n, Vector3(2.95, 0.6, 0.7), Vector3(0, 0, 10))
	_sword(n, Vector3(3.12, 0.55, 0.78), Vector3(0, 50, -8))
	# 屋根の鐘。誰かが帰ると鳴る
	var top := Vector3(0, 6.95, -1.5)
	Kit.put(n, Kit.block(Vector3(1.7, 0.9, 1.7), 0.08), top + Vector3(0, -0.05, 0), Kit.paint(Color("f8ead0")))
	Kit.put(n, Kit.block(Vector3(1.9, 0.16, 1.9), 0.05), top + Vector3(0, 0.45, 0), wood)
	for x: float in [-0.68, 0.68]:
		for z: float in [-0.68, 0.68]:
			Kit.put(n, Kit.block(Vector3(0.16, 1.35, 0.16), 0.04), top + Vector3(x, 1.15, z), wood)
	Kit.put(n, Kit.lathe([[0.0, 0.0], [0.42, 0.0], [0.44, 0.06], [0.33, 0.22], [0.27, 0.5], [0.14, 0.66], [0.0, 0.68]], 24), top + Vector3(0, 0.75, 0), Kit.paint(GOLD, 0, Color.WHITE, 1.0, 0.05, 0.12))
	Kit.put(n, Kit.ball(0.1), top + Vector3(0, 0.72, 0), wood)
	var cap := []
	for i in 9:
		var a := PI / 2.0 * i / 8.0
		cap.append([cos(a) * 1.28, 1.8 + sin(a) * 1.05])
	Kit.put(n, Kit.lathe(cap, 28), top, Kit.paint(roof, 3, Color.WHITE, 1.5, 0.12))
	Kit.put(n, Kit.lathe([[0.0, 1.8], [1.28, 1.8]], 28), top, wood)
	Kit.put(n, Kit.ball(0.15), top + Vector3(0, 2.92, 0), Kit.paint(GOLD))
