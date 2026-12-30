class_name ArenaStage
extends Node3D
## 合間の試合をする、迷宮の底の丸い闘技場。まわりの客席に街の人がいる。
## 乗れる所は Maze.hall() と同じ。床は石、宙の足場は風船で吊った木の舞台。
## 客席の人は形を使い回して並べるので、300人いても軽い。

const FLOOR := -23.0
const LEFT := 3.0
const RIGHT := 47.0
const MIDDLE := 25.0
const ROWS := 6
const TEAM := ["e0604c", "f0c04a", "5f9fd8", "7fb874"] ## 垂れ幕の色

var clock := 0.0
var cheer := 0.3             ## 盛り上がり。当たったときや、王冠が動いたときに上げる
var _bits := Node3D.new()
var _paints: Array[ShaderMaterial] = []
var _balloons: Array[Node3D] = []
var _birds: Array[Node3D] = []
var _bulbs: Bulbs


func _ready() -> void:
	_make_floor()
	_make_decks()
	_make_seats()
	_make_ring()
	Kit.bake(_bits, self)
	_make_crowd()
	_make_lights()
	for i in 2: # 街のシアターへ映している、目の光る鳥
		_birds.append(WatchTrial._bird(self, 1.3))


## 客席の、a の向き（0=右 PI=左）、row 段目の場所
static func seat(a: float, row: float) -> Vector3:
	return Vector3(MIDDLE + cos(a) * (25.0 + 2.0 * row), FLOOR + 5.2 + 1.95 * row, -7.0 - sin(a) * (9.0 + 2.3 * row))


func _make_floor() -> void:
	var stone := func(wide := 0.06) -> ShaderMaterial: return Kit.paint(MazeStage.FLOOR.darkened(wide * (randi() % 3)))
	seed(4)
	var x := LEFT - 6.0
	while x < RIGHT + 6.0: # 切り口に並ぶ石
		var long: float = [2.1, 2.6, 3.0][randi() % 3]
		Kit.put(_bits, Kit.block(Vector3(long - 0.06, 0.62, 5.2), 0.1), Vector3(x + long / 2.0, FLOOR - 0.31, -0.6), stone.call())
		x += long
	for row in 3:
		x = LEFT - 6.0 - row * 0.9
		while x < RIGHT + 6.0:
			Kit.put(_bits, Kit.block(Vector3(2.64, 0.9, 4.6), 0.12), Vector3(x + 1.35, FLOOR - 1.1 - row * 0.95, -0.8), Kit.paint(Color("8d7f9c").darkened(0.05 * ((row + int(x)) % 3) + 0.12 * row)))
			x += 2.7
	# 舞台の奥へ続く、丸い砂の床
	Kit.put(_bits, Kit.lathe([[0.0, -0.4], [34.0, -0.4], [34.0, 0.0], [0.0, 0.0]], 64), Vector3(MIDDLE, FLOOR - 0.06, -3.0), Kit.paint(Color("dcc3a0"), 1, Color("c9ab88"), 0.5, 0.12), Vector3.ZERO, Vector3(1, 1, 0.5))
	for s: float in [-1.0, 1.0]: # 左右の端の塔。ここが見える壁になる
		var at := Vector3(MIDDLE + s * (RIGHT - MIDDLE + 2.6), FLOOR, 0)
		for k in 9:
			Kit.put(_bits, Kit.block(Vector3(5.0, 2.3, 5.4), 0.16), at + Vector3(0.12 * s * (k % 2), 1.15 + k * 2.32, -0.4), Kit.paint(Color("bfaec0").darkened(0.05 * (k % 3))))
		Kit.put(_bits, Kit.block(Vector3(5.8, 0.8, 6.0), 0.16), at + Vector3(0, 21.2, -0.4), Kit.paint(Color("efe0cc")))
		Kit.put(_bits, Kit.lathe([[3.3, 0.0], [2.6, 1.6], [1.0, 3.6], [0.0, 4.6]], 28), at + Vector3(0, 21.5, -0.4), Kit.paint(Color(TEAM[0] if s < 0.0 else TEAM[2])))
		Kit.put(_bits, Kit.extrude(PackedVector2Array([Vector2(-1.3, 0), Vector2(-1.3, -6.4), Vector2(0, -7.6), Vector2(1.3, -6.4), Vector2(1.3, 0)]), 0.16, 0.04), at + Vector3(0, 18.0, 2.42), Kit.paint(Color(TEAM[1] if s < 0.0 else TEAM[3])))
		Kit.put(_bits, Kit.ball(0.7), at + Vector3(0, 14.4, 2.5), Kit.paint(Color("fff0cf")), Vector3.ZERO, Vector3(1, 1, 0.25))
		Kit.put(_bits, Kit.extrude(Kit.arch(2.4, 2.8, 1.2), 0.3, 0.05), at + Vector3(0, 0.1, 2.3), Kit.paint(Color("ffc071"), 0, Color.WHITE, 1.0, 0.1, 0.6))
	# 真ん中の石の台
	for i in 2:
		Kit.put(_bits, Kit.block(Vector3(4.2 - 0.3 * i, 1.0, 3.2 - 0.3 * i), 0.14), Vector3(MIDDLE, FLOOR + 0.5 + i, -0.2), Kit.paint(Color("e9dccb") if i else Color("cdbdb0")))
	Kit.put(_bits, Kit.lathe([[0.0, 0.0], [0.62, 0.0], [0.62, 0.1], [0.0, 0.1]], 24), Vector3(MIDDLE, FLOOR + 1.0, 1.28), Kit.paint(Color("f3c757"), 0, Color.WHITE, 1.0, 0.05, 0.3), Vector3(90, 0, 0))


## 宙の足場。布の垂れた木の舞台を、両端の風船が持ち上げている
func _make_decks() -> void:
	for one: Array in [[9, 16, 19, 0], [34, 41, 19, 2], [20, 30, 15, 1], [7, 14, 11, 3], [36, 43, 11, 0]]:
		var wide: float = one[1] - one[0]
		var at := Vector3((one[0] + one[1]) / 2.0, -one[2], 0)
		var tint := Color(TEAM[one[3]])
		for i in 4:
			Kit.put(_bits, Kit.block(Vector3(wide - 0.06, 0.2, 0.62), 0.05), at + Vector3(0, -0.11, -1.0 + i * 0.66), Kit.paint(MazeStage.WOOD.lightened(0.22 if i % 2 else 0.12)))
		Kit.put(_bits, Kit.block(Vector3(wide + 0.1, 0.16, 0.14), 0.05), at + Vector3(0, -0.24, 1.32), Kit.paint(Color("f3c757")))
		var flaps := int(wide / 0.9)
		for i in flaps: # 三角の布
			var u := (i + 0.5) / flaps - 0.5
			Kit.put(_bits, Kit.extrude(PackedVector2Array([Vector2(-0.44, 0), Vector2(0, -0.8), Vector2(0.44, 0)]), 0.06, 0.02), at + Vector3(u * wide, -0.3, 1.3), Kit.paint(tint if i % 2 else Color("fff3dc")))
		for s: float in [-1.0, 1.0]:
			var bunch := Node3D.new()
			bunch.position = at + Vector3(s * (wide / 2.0 - 0.3), 0, -1.7)
			add_child(bunch)
			_balloons.append(bunch)
			for i in 3:
				var tip := Vector3((i - 1) * 0.75 + s * 0.3, 2.5 + 0.6 * (i % 2), -0.3 * (i % 2))
				Kit.put(bunch, Kit.ball(0.62), tip, Kit.paint([tint, Color("fff3dc"), tint.lightened(0.3)][i], 0, Color.WHITE, 1.0, 0.05, 0.12), Vector3.ZERO, Vector3(1, 1.16, 1))
				Kit.put(bunch, Kit.lathe([[0.1, 0.0], [0.0, 0.14]], 8), tip + Vector3(0, -0.8, 0), Kit.paint(tint))
				var low := Vector3(0, -0.1, 0.4)
				var way := tip + Vector3(0, -0.75, 0) - low
				var rope := Kit.put(bunch, Kit.lathe([[0.03, 0.0], [0.03, 1.0]], 6), low, Kit.paint(Color("e9dccb")))
				rope.basis = Basis(Quaternion(Vector3.UP, way.normalized())).scaled_local(Vector3(1, way.length(), 1))


## 弓なりに何段も重なる客席と、その下の壁
func _make_seats() -> void:
	const PARTS := 44
	for i in range(-5, PARTS + 5): # 画面の端の外まで続ける
		var a := PI * (i + 0.5) / PARTS
		var turn := 90.0 - rad_to_deg(a)
		for row in ROWS:
			var p := seat(a, row)
			var next := seat(a + PI / PARTS, row)
			var long := p.distance_to(next) + 0.12
			var face := rad_to_deg(atan2(-(next - p).z, (next - p).x))
			Kit.put(_bits, Kit.block(Vector3(long, 1.95, 2.5), 0.1), p + Vector3(0, -0.98, -0.5), Kit.paint(Color("b7a4b8").darkened(0.05 * ((i + row) % 3))), Vector3(0, face, 0))
			if row == 0: # 客席の下の壁と、手すり
				Kit.put(_bits, Kit.block(Vector3(long, 4.4, 0.9), 0.1), p + Vector3(0, -3.6, 0.6), Kit.paint(Color("94829f").darkened(0.05 * (i % 2))), Vector3(0, face, 0))
				Kit.put(_bits, Kit.block(Vector3(long, 0.36, 1.2), 0.1), p + Vector3(0, -0.02, 0.95), Kit.paint(Color("efe0cc")), Vector3(0, face, 0))
				if posmod(i, 4) == 2:
					var tint := Color(TEAM[posmod(i / 4, 4)])
					Kit.put(_bits, Kit.extrude(PackedVector2Array([Vector2(-1.0, 0), Vector2(-1.0, -3.0), Vector2(0, -3.7), Vector2(1.0, -3.0), Vector2(1.0, 0)]), 0.14, 0.04), p + Vector3(0, -0.25, 1.45), Kit.paint(tint), Vector3(0, face, 0))
					Kit.put(_bits, Kit.ball(0.42), p + Vector3(0, -1.65, 1.55), Kit.paint(Color("fff0cf")), Vector3(0, face, 0), Vector3(1, 1, 0.25))
				elif posmod(i, 4) == 0: # 選手の出てくる口
					Kit.put(_bits, Kit.extrude(Kit.arch(1.7, 1.7, 0.85), 0.5, 0.05), p + Vector3(0, -5.2, 1.0), Kit.paint(Color("4a3f68"), 0, Color.WHITE, 1.0, 0.1, 0.1), Vector3(0, face, 0))


## 客席の上をぐるりと囲む、灯りのともったアーチと、三角旗のひも
func _make_ring() -> void:
	const PARTS := 22
	var lamps := PackedVector3Array()
	for i in range(-2, PARTS + 3):
		var a := PI * i / PARTS
		var p := seat(a, ROWS + 0.4) + Vector3(0, -0.4, 0)
		Kit.put(_bits, Kit.lathe([[0.75, 0.0], [0.7, 0.4], [0.48, 0.6], [0.44, 5.4], [0.72, 5.9], [0.74, 6.3]], 16), p, Kit.paint(Color("c4b2c4")))
		if i == PARTS + 2:
			break
		var b := seat(a + PI / PARTS, ROWS + 0.4) + Vector3(0, -0.4, 0)
		var face := rad_to_deg(atan2(-(b - p).z, (b - p).x))
		var long := p.distance_to(b)
		var mid := (p + b) / 2.0
		Kit.put(_bits, Kit.extrude(Kit.arch(long - 0.9, 3.2, 1.7), 0.4, 0.04), mid + Vector3(0, 0.1, -0.7), Kit.paint(Color("ffb867") if i % 2 else Color("6a5aa0"), 0, Color.WHITE, 1.0, 0.1, 0.5 if i % 2 else 0.12), Vector3(0, face, 0))
		Kit.put(_bits, Kit.block(Vector3(long + 0.1, 0.9, 1.5), 0.12), mid + Vector3(0, 6.5, 0), Kit.paint(Color("efe0cc")), Vector3(0, face, 0))
		for k in 5:
			lamps.append(p.lerp(b, (k + 0.5) / 5.0) + Vector3(0, 6.05, 0.95))
	for one: Array in [[0.86, 0.5], [0.5, 0.14]]: # 左右の高い所から、たるんだひもに旗
		var from := seat(PI * one[0], ROWS) + Vector3(0, 5.5, 2)
		var to := seat(PI * one[1], ROWS) + Vector3(0, 5.5, 2)
		for k in 26:
			var u := (k + 0.5) / 26.0
			var at := from.lerp(to, u) + Vector3(0, -3.2 * 4.0 * u * (1.0 - u), 5.0 * sin(u * PI))
			Kit.put(_bits, Kit.extrude(PackedVector2Array([Vector2(-0.38, 0), Vector2(0, -0.85), Vector2(0.38, 0)]), 0.05, 0.02), at, Kit.paint(Color([TEAM[0], "fff3dc", TEAM[1], TEAM[2], TEAM[3]][k % 5])))
	_bulbs = Bulbs.new(lamps, 0.17)
	add_child(_bulbs)
	for i in lamps.size():
		_bulbs.light(i, Color("ffdf9a"), 1.2)


# ---- 客席の人 ----

func _crowd_paint(own: float, pale := Color.WHITE) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/play/arena_crowd.gdshader")
	m.set_shader_parameter("own", own)
	m.set_shader_parameter("pale", pale)
	_paints.append(m)
	return m


func _many(mesh: Mesh, paint: ShaderMaterial, who: Array, at: Vector3, colors: Callable) -> void:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.use_custom_data = true
	m.mesh = mesh
	m.instance_count = who.size()
	for i in who.size():
		var one: Dictionary = who[i]
		m.set_instance_transform(i, (one.place as Transform3D).translated_local(at))
		m.set_instance_color(i, colors.call(one))
		m.set_instance_custom_data(i, one.beat)
	var node := MultiMeshInstance3D.new()
	node.multimesh = m
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _make_crowd() -> void:
	var who := []
	const CLOTHS := ["e8968a", "eeb06a", "f0cf7a", "8fc4a0", "7fb0e0", "a9b6d8", "c4a0d8", "e07f94", "7fc0b4", "c9a08a"]
	for row in ROWS:
		var count := 38 + row * 3
		for i in count:
			var a := lerpf(-0.22, PI + 0.22, (i + 0.5 * (row % 2)) / count)
			if randf() < 0.07: # 空席も少し
				continue
			var p := seat(a, row) + Vector3(randf_range(-0.18, 0.18), 0, 0.15)
			var big := (1.05 if randf() < 0.22 else 1.42) * randf_range(0.95, 1.05)
			var turn := atan2(MIDDLE - p.x, 6.0 - p.z) * 0.8
			who.append({ place = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * big), p), cloth = Color(CLOTHS[randi() % CLOTHS.size()]), skin = Color(Doll.SKINS[randi() % 11]), hat = Color(["e0604c", "4a7cba", "67a066", "8f6fbe", "f0cf7a", "d98a5a"][randi() % 6]), top = randi() % 7, beat = Color(randf(), randf(), randf()) })
	for i in 34: # 手前の列。頭の後ろだけが、画面の下に見える
		var p := Vector3(4.0 + i * 1.27 + randf_range(-0.2, 0.2), FLOOR - 1.75 + randf_range(-0.15, 0.15), 17.0)
		who.append({ place = Transform3D(Basis(Vector3.UP, PI + randf_range(-0.3, 0.3)).scaled(Vector3.ONE * randf_range(1.35, 1.6)), p), cloth = Color(CLOTHS[randi() % CLOTHS.size()]).darkened(0.35), skin = Color(Doll.SKINS[randi() % 11]).darkened(0.35), hat = Color("8f6fbe").darkened(0.2), top = randi() % 7, beat = Color(randf(), randf(), randf()) })
	var cloth := _crowd_paint(1.0)
	_many(Kit.lathe([[0.0, 0.05], [0.35, 0.08], [0.28, 0.34], [0.2, 0.56], [0.1, 0.78]], 16), cloth, who, Vector3.ZERO, func(o: Dictionary) -> Color: return o.cloth)
	var head := Kit.lathe([[0.0, 0.70], [0.17, 0.75], [0.28, 0.9], [0.29, 1.03], [0.22, 1.19], [0.1, 1.26], [0.0, 1.27]], 16)
	_many(head, cloth, who, Vector3.ZERO, func(o: Dictionary) -> Color: return o.skin)
	var dark := _crowd_paint(0.0, Doll.DARK)
	for x: float in [-0.1, 0.1]:
		_many(Kit.lathe([[0.0, 0.92], [0.035, 0.95], [0.035, 1.02], [0.0, 1.05]], 8), dark, who, Vector3(x, 0, 0.27), func(o: Dictionary) -> Color: return o.skin)
		_many(Kit.lathe([[0.0, 0.42], [0.08, 0.47], [0.08, 0.55], [0.0, 0.6]], 8), cloth, who, Vector3(x * 3.5, 0.25, 0.12), func(o: Dictionary) -> Color: return o.skin)
	var pick := func(kinds: Array) -> Array: return who.filter(func(o: Dictionary) -> bool: return o.top in kinds)
	for x: float in [-1.0, 1.0]: # ねこの耳、うさぎの耳、くまの耳
		_many(Kit.lathe([[0.11, 1.1], [0.05, 1.3], [0.0, 1.42]], 8), cloth, pick.call([0, 1]), Vector3(x * 0.17, 0, 0), func(o: Dictionary) -> Color: return o.skin)
		_many(Kit.lathe([[0.05, 1.1], [0.09, 1.35], [0.07, 1.6], [0.0, 1.72]], 8), cloth, pick.call([2]), Vector3(x * 0.12, 0, 0), func(o: Dictionary) -> Color: return o.skin)
		_many(Kit.lathe([[0.0, 1.06], [0.11, 1.12], [0.11, 1.24], [0.0, 1.3]], 8), cloth, pick.call([3]), Vector3(x * 0.22, 0, 0), func(o: Dictionary) -> Color: return o.skin)
	_many(Kit.lathe([[0.315, 1.06], [0.29, 1.15], [0.18, 1.28], [0.0, 1.32]], 16), cloth, pick.call([1, 4]), Vector3.ZERO, func(o: Dictionary) -> Color: return o.hat)
	_many(Kit.lathe([[0.44, 1.1], [0.44, 1.14], [0.2, 1.17], [0.1, 1.45], [0.0, 1.6]], 16), cloth, pick.call([5]), Vector3.ZERO, func(o: Dictionary) -> Color: return o.hat)


func _make_lights() -> void:
	var sun := SpotLight3D.new() # 街の穴から、まっすぐ落ちてくる光
	sun.position = Vector3(MIDDLE, 14, 6)
	sun.rotation_degrees = Vector3(-80, 0, 0)
	sun.light_color = Color("fff0d0")
	sun.light_energy = 4.2
	sun.spot_range = 60.0
	sun.spot_angle = 34.0
	sun.spot_attenuation = 0.35
	sun.shadow_enabled = true
	sun.shadow_blur = 2.0
	add_child(sun)
	for one: Array in [[0.12, "ff9a7a"], [0.32, "ffc27a"], [0.5, "ffd08a"], [0.68, "ffc27a"], [0.88, "9ab0ff"]]:
		var glow := OmniLight3D.new()
		glow.position = seat(PI * one[0], 2.5) + Vector3(0, 5.5, 7.0)
		glow.light_color = Color(one[1])
		glow.light_energy = 5.0
		glow.omni_range = 19.0
		glow.omni_attenuation = 0.9
		add_child(glow)
	for one: Array in [[MIDDLE, 7.0, 30.0, 0.10]]:
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/diorama/beam.gdshader")
		m.set_shader_parameter("color", Color("fff0d0"))
		m.set_shader_parameter("power", one[3])
		var shape := CylinderMesh.new()
		shape.top_radius = one[1] * 0.7
		shape.bottom_radius = one[1] * 1.5
		shape.height = one[2]
		shape.cap_top = false
		shape.cap_bottom = false
		var beam := Kit.put(self, shape, Vector3(one[0], FLOOR + one[2] / 2.0, -5.0), m)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func tick(delta: float) -> void:
	clock += delta
	cheer = move_toward(cheer, 0.25, delta * 0.35)
	for m in _paints:
		m.set_shader_parameter("clock", clock)
		m.set_shader_parameter("cheer", cheer)
	for i in _balloons.size():
		_balloons[i].rotation.z = 0.05 * sin(clock * 1.3 + i * 1.7)
	for i in _birds.size():
		var a := clock * 0.5 + i * PI
		_birds[i].position = Vector3(MIDDLE + cos(a) * 15.0, -5.2 + 0.8 * sin(clock * 1.1 + i * 2.0), -5.0 + 1.5 * sin(a))
		_birds[i].rotation.y = 0.5 * -cos(a)
		WatchTrial._flap(_birds[i], 0.9, clock + i, 14.0)
