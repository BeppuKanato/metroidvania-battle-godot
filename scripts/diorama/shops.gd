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
	var n := Kit.house(parent, at, turn, 4.4, 2.7, 3.6, Color("efe0cb"), Color("6d97bd"), 1.55)
	Kit.door(n, Vector3(1.35, 0, 0.02), Color("5f7fa3"))
	Kit.put(n, Kit.lathe([[0.06, 0.0], [0.06, 1.9]], 12), Vector3(0.62, 2.62, 0.22), Kit.paint(Color("a8744a")), Vector3(0, 0, 42))
	Kit.put(n, Kit.block(Vector3(0.95, 0.52, 0.4), 0.09), Vector3(-0.66, 4.0, 0.22), Kit.paint(Color("a9b0c0")), Vector3(0, 0, 42))
	Kit.awning(n, Vector3(-0.72, 2.5, 0.05), 2.7, Color("fff4df"), Color("6d97bd"))
	Kit.put(n, Kit.block(Vector3(2.5, 1.7, 0.16), 0.05), Vector3(-0.72, 1.15, 0.05), Kit.paint(Color("9c6b48")))
	for i in 4:
		_sword(n, Vector3(-1.62 + i * 0.36, 0.72, 0.2), Vector3.ZERO, 0.95)
	for i in 2:
		Kit.put(n, Kit.lathe([[0.0, 0.05], [0.09, 0.045], [0.1, 0.02], [0.26, 0.0], [0.29, -0.03], [0.0, -0.04]], 24), Vector3(0.12, 1.55 - i * 0.68, 0.2), Kit.paint([Color("c4657a"), Color("7fb09a")][i]), Vector3(90, 0, 0))
	Kit.put(n, Kit.block(Vector3(2.6, 0.62, 0.8), 0.07), Vector3(-0.72, 0.31, 0.72), Kit.paint(Color("b98a5c")))
	for i in 3:
		Kit.put(n, Kit.ball(0.17), Vector3(-1.5 + i * 0.75, 0.76, 0.72), Kit.paint([Color("ff8a6a"), Color("7fc8ff"), Color("c08cf0")][i], 0, Color.WHITE, 1.0, 0.03, 0.4))
	Kit.barrel(n, Vector3(2.5, 0, 0.6))
	_sword(n, Vector3(2.42, 0.6, 0.6), Vector3(0, 0, 8))
	_sword(n, Vector3(2.62, 0.55, 0.55), Vector3(0, 40, -10))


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
