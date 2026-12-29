class_name MyRoom
extends Node3D
## 見た目の確認用。自分の部屋。lived が偽なら暮らし始めた日、真ならしばらく暮らした後。
## 左=ベッド、奥の真ん中=窓、奥の右=机、右=鏡と服、棚と壁=買った物やもらった物。

static var lived := false
static var evening := false

const HALF := 3.9
const BACK := -2.7
const FRONT := 2.7
const TALL := 3.5
const DARK := Color("8a5f42")
const WOOD := Color("b07c54")
const GOLD := Color("f3c757")

var camera: Camera3D
var me: Doll
var _bits := Node3D.new()


func _ready() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_4X
	Kit.night = 1.0 if evening else 0.0
	_make_air()
	_make_room()
	_make_outside()
	_make_bed()
	_make_desk()
	_make_mirror()
	_make_shelf()
	if lived:
		_make_memories()
	me = Doll.new()
	add_child(me)
	me.position = Vector3(0.1, 0.06, 0.5)
	me.way = Vector2(0.25, 1)
	me.dress(Doll.LOOKS.hero if not lived else { cloth = "7fc0b4", hat = "straw", tint = "e0604c", extra = "scarf" })
	Kit.bake(_bits, self)


func _make_air() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.light_color = Color("fff0d8") if not evening else Color("9a9cff")
	sun.light_energy = 0.85 if not evening else 0.2
	sun.light_angular_distance = 2.0
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.6
	sun.shadow_blur = 1.6
	sun.directional_shadow_max_distance = 30.0
	add_child(sun)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("5a4a5c") if not evening else Color("2f2b50")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("f3e6e0") if not evening else Color("a79ad6")
	e.ambient_light_energy = 0.55 if not evening else 0.42
	e.ssao_enabled = true
	e.ssao_radius = 0.7
	e.ssao_intensity = 1.6
	e.glow_enabled = true
	e.glow_intensity = 0.35
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.06
	var world := WorldEnvironment.new()
	world.environment = e
	add_child(world)
	camera = Camera3D.new()
	add_child(camera)
	camera.make_current()
	view(Vector3(0, 6.5, 9.8), Vector3(0, 1.05, -0.45))
	if evening:
		_glow(Vector3(2.9, 1.7, -1.7), Color("ffb765"), 1.5, 4.5) # 机の灯り
		if lived:
			_glow(Vector3(-0.2, 2.9, 0.2), Color("ffc27e"), 1.6, 6.0)
			_glow(Vector3(-3.0, 1.6, -2.0), Color("ffc27e"), 0.8, 3.0)
	else:
		_glow(Vector3(-0.3, 1.9, -1.8), Color("fff2cf"), 0.9, 4.0) # 窓からの朝日


func view(from: Vector3, to: Vector3, wide := 33.0) -> void:
	camera.position = from
	camera.look_at(to)
	camera.fov = wide


func _glow(at: Vector3, color: Color, power: float, far: float) -> void:
	var one := OmniLight3D.new()
	one.position = at
	one.light_color = color
	one.light_energy = power
	one.omni_range = far
	add_child(one)


func _box(at: Vector3, size: Vector3, color: Color, r := 0.05, turn := Vector3.ZERO) -> void:
	Kit.put(_bits, Kit.block(size, r), at, Kit.paint(color), turn)


# ---- 部屋 ----

func _make_room() -> void:
	for i in 11:
		var wide := HALF * 2.0 / 11.0
		var tones := [Color("d3a274"), Color("c8966a"), Color("dbad80")] if lived else [Color("bf9f80"), Color("b39276"), Color("c8aa8c")]
		_box(Vector3(-HALF + (i + 0.5) * wide, -0.1, 0), Vector3(wide - 0.02, 0.2, FRONT - BACK), tones[i * 5 % 3], 0.03)
	Kit.put(_bits, Kit.block(Vector3(HALF * 2 + 0.6, 0.5, FRONT - BACK + 0.6), 0.1), Vector3(0, -0.44, 0), Kit.paint(Color("bba78b"), 1, Color("9c8a72"), 1.4))
	var plaster := Kit.paint(Color("f3e4cc") if lived else Color("e4d6c2"), 0, Color.WHITE, 1.0, 0.12)
	# 奥の壁は、窓の所だけ開けてある
	var z := BACK - 0.12
	Kit.put(_bits, Kit.block(Vector3(2.75, TALL, 0.24), 0.03), Vector3(-2.675, TALL / 2, z), plaster)
	Kit.put(_bits, Kit.block(Vector3(3.55, TALL, 0.24), 0.03), Vector3(2.275, TALL / 2, z), plaster)
	Kit.put(_bits, Kit.block(Vector3(1.9, 1.25, 0.24), 0.02), Vector3(-0.4, 0.625, z), plaster)
	Kit.put(_bits, Kit.block(Vector3(1.9, 0.7, 0.24), 0.02), Vector3(-0.4, TALL - 0.35, z), plaster)
	for s: float in [-1.0, 1.0]:
		Kit.put(_bits, Kit.block(Vector3(0.24, TALL, 3.2), 0.04), Vector3(s * (HALF + 0.12), TALL / 2, BACK + 1.6), plaster)
		_box(Vector3(s * (HALF + 0.12), TALL + 0.05, BACK + 1.6), Vector3(0.36, 0.2, 3.4), DARK)
		Kit.put(_bits, Kit.block(Vector3(0.24, 0.45, 2.3), 0.05), Vector3(s * (HALF + 0.12), 0.22, FRONT - 1.0), plaster)
		_box(Vector3(s * 2.55, 0.14, FRONT + 0.12), Vector3(2.75, 0.28, 0.24), Color("dccbb2"))
	_box(Vector3(0, TALL + 0.05, z), Vector3(HALF * 2 + 0.6, 0.2, 0.36), DARK)
	for x: float in [-HALF + 0.08, HALF - 0.08]:
		_box(Vector3(x, TALL / 2, BACK + 0.06), Vector3(0.2, TALL, 0.2), DARK)
	_box(Vector3(0, 0.06, BACK + 0.03), Vector3(HALF * 2, 0.18, 0.1), DARK, 0.03)
	# 窓枠
	var w := Vector3(-0.4, 2.02, BACK)
	for s: float in [-1.0, 1.0]:
		_box(w + Vector3(s * 0.95, 0, 0), Vector3(0.14, 1.72, 0.32), DARK, 0.03)
		_box(w + Vector3(0, s * 0.8, 0), Vector3(2.04, 0.14, 0.32), DARK, 0.03)
	_box(w, Vector3(0.08, 1.56, 0.1), DARK, 0.02)
	_box(w, Vector3(1.86, 0.08, 0.1), DARK, 0.02)
	_box(w + Vector3(0, -0.88, 0.14), Vector3(2.3, 0.1, 0.42), WOOD, 0.03)
	if not lived: # 壁のひびと、つぎはぎ
		for one: Array in [[-2.3, 2.75, 18], [-2.18, 2.5, -30], [-2.3, 2.27, 22]]:
			_box(Vector3(one[0], one[1], BACK + 0.012), Vector3(0.03, 0.3, 0.03), Color("b9a88f"), 0.01, Vector3(0, 0, one[2]))
		_box(Vector3(1.0, 2.9, BACK + 0.03), Vector3(0.75, 0.4, 0.07), Color("bf9468"), 0.03, Vector3(0, 0, 6))
		for x: float in [0.72, 1.28]:
			Kit.put(_bits, Kit.ball(0.035), Vector3(x, 2.9 + (x - 1.0) * 0.1, BACK + 0.08), Kit.paint(Color("8f97a6")))


## 窓の外。遠くに王城と、街の屋根
func _make_outside() -> void:
	var z := BACK - 1.6
	var sky := Kit.paint(Color("a9d6ea") if not evening else Color("4c4480"), 0, Color.WHITE, 1.0, 0.03, 0.55 if not evening else 0.25)
	Kit.put(_bits, Kit.block(Vector3(5.2, 3.0, 0.1), 0.02), Vector3(-0.4, 0.75, z - 1.2), sky)
	var pale := Color("f6ead6") if not evening else Color("b9a6c8")
	var glow := 0.25 if not evening else 0.12
	var wall := Kit.paint(pale, 0, Color.WHITE, 1.0, 0.04, glow)
	var roof := Kit.paint(Color("c8687c"), 0, Color.WHITE, 1.0, 0.04, glow)
	var lit := Kit.paint(Color("ffdf9a"), 0, Color.WHITE, 1.0, 0.02, 0.4 + Kit.night)
	Kit.put(_bits, Kit.ball(1.6), Vector3(-0.4, -0.3, z - 0.7), Kit.paint(Color("a5cb8c") if not evening else Color("5a6a80"), 0, Color.WHITE, 1.0, 0.05, glow), Vector3.ZERO, Vector3(2.0, 0.95, 0.3))
	for one: Array in [[-0.55, 0.16, 0.85], [0.05, 0.13, 0.62], [-1.1, 0.13, 0.62], [-0.25, 0.1, 0.55], [-0.82, 0.1, 0.55]]: # 王城
		Kit.put(_bits, Kit.lathe([[one[1], 0.0], [one[1], one[2]], [one[1] * 1.25, one[2] + 0.02], [one[1] * 1.0, one[2] + one[1]], [0.0, one[2] + one[1] * 1.6]], 16), Vector3(one[0], 0.88, z - 0.4), roof)
		Kit.put(_bits, Kit.lathe([[one[1] * 1.03, 0.0], [one[1] * 1.03, one[2] - 0.02]], 16), Vector3(one[0], 0.88, z - 0.4), wall)
		Kit.put(_bits, Kit.ball(0.035), Vector3(one[0], 0.88 + one[2] * 0.7, z - 0.4 + one[1]), lit)
	Kit.put(_bits, Kit.block(Vector3(1.1, 0.36, 0.1), 0.02), Vector3(-0.53, 1.03, z - 0.3), wall)
	for i in 6: # 街の家
		var at := Vector3(-2.0 + i * 0.62, 0.72 - 0.06 * (i % 2), z + 0.1 + 0.12 * (i % 2))
		Kit.put(_bits, Kit.extrude(Kit.arch(0.5, 0.26, 0.2), 0.2, 0.02), at, wall)
		Kit.put(_bits, Kit.extrude(Kit.shell(0.5, 0.24, 0.2, 0.07), 0.26, 0.02), at, Kit.paint([Color("e07a5a"), Color("6fa08f"), Color("e6b25a"), Color("7fa9c4"), Color("8c86c4"), Color("e07a5a")][i], 0, Color.WHITE, 1.0, 0.04, glow))
		Kit.put(_bits, Kit.ball(0.05), at + Vector3(0, 0.24, 0.1), lit)


# ---- ベッド ----

func _make_bed() -> void:
	var at := Vector3(-2.75, 0, -1.15)
	var frame := WOOD if lived else Color("9c826a")
	_box(at + Vector3(0, 0.28, 0), Vector3(1.75, 0.3, 2.7), frame)
	_box(at + Vector3(0, 0.62, -1.34), Vector3(1.85, 1.15, 0.16), frame, 0.12)
	_box(at + Vector3(0, 0.42, 1.34), Vector3(1.85, 0.62, 0.16), frame, 0.1)
	_box(at + Vector3(0, 0.5, 0), Vector3(1.6, 0.24, 2.5), Color("fff6e6"), 0.1)
	Kit.put(_bits, Kit.ball(0.4), at + Vector3(0, 0.72, -0.95), Kit.paint(Color("fffaf0")), Vector3.ZERO, Vector3(1.55, 0.42, 0.72))
	var quilt := Color("c9a08a") if not lived else Color("7fb8d8")
	_box(at + Vector3(0, 0.62, 0.42), Vector3(1.78, 0.24, 1.7), quilt, 0.1)
	_box(at + Vector3(0, 0.68, -0.38), Vector3(1.8, 0.2, 0.34), quilt.lightened(0.35), 0.08)
	if not lived: # つぎはぎの毛布
		for one: Array in [[-0.45, 0.35, "a9b6a0", 12], [0.4, 0.75, "d9b48a", -15], [0.25, 0.05, "b0a0b8", 6]]:
			_box(at + Vector3(one[0], 0.745, one[1]), Vector3(0.44, 0.02, 0.4), Color(one[2]), 0.008, Vector3(0, one[3], 0))
	else:
		for i in 12: # 星の柄
			_box(at + Vector3((i % 4 - 1.5) * 0.4, 0.745, 0.0 + i / 4 * 0.42), Vector3(0.15, 0.02, 0.15), Color("fff0c0"), 0.008, Vector3(0, 45, 0))
		Kit.put(_bits, Kit.ball(0.3), at + Vector3(0.42, 0.86, -0.68), Kit.paint(Color("f0a0a8")), Vector3(-12, 0, 0), Vector3(1.0, 0.85, 0.5))


# ---- 机。お金と日数 ----

func _make_desk() -> void:
	var at := Vector3(2.6, 0, -2.0)
	var wood := WOOD if lived else Color("a98c70")
	_box(at + Vector3(0, 0.86, 0), Vector3(2.0, 0.12, 0.95), wood.lightened(0.12))
	for x: float in [-0.88, 0.88]:
		for z: float in [-0.36, 0.36]:
			_box(at + Vector3(x, 0.4, z), Vector3(0.12, 0.8, 0.12), wood, 0.03)
	_box(at + Vector3(0.45, 0.65, 0.06), Vector3(0.85, 0.3, 0.8), wood)
	Kit.put(_bits, Kit.ball(0.05), at + Vector3(0.45, 0.65, 0.5), Kit.paint(GOLD))
	Kit.put(_bits, Kit.lathe([[0.22, 0.0], [0.19, 0.42], [0.28, 0.45], [0.28, 0.54], [0.0, 0.54]], 20), at + Vector3(-0.35, 0, 0.95), Kit.paint(wood)) # 腰かけ
	for s: float in [-1.0, 1.0]: # 家計の帳面
		_box(at + Vector3(-0.28 + s * 0.17, 0.95, 0.12), Vector3(0.34, 0.04, 0.46), Color("fffaf0"), 0.015, Vector3(0, 0, -s * 4))
		for k in 4:
			_box(at + Vector3(-0.28 + s * 0.17, 0.978, -0.02 + k * 0.09), Vector3(0.24, 0.012, 0.018), Color("b7a08e"), 0.004, Vector3(0, 0, -s * 4))
	# 灯り
	if lived:
		Shops.lantern(_bits, at + Vector3(0.78, 1.18, -0.2), 0.52)
	else:
		Kit.put(_bits, Kit.lathe([[0.0, 0.0], [0.17, 0.0], [0.19, 0.04], [0.06, 0.04], [0.06, 0.24], [0.0, 0.25]], 16), at + Vector3(0.78, 0.92, -0.15), Kit.paint(Color("fff4df")))
		Kit.put(_bits, Kit.lathe([[0.0, 0.0], [0.04, 0.04], [0.0, 0.15]], 10), at + Vector3(0.78, 1.18, -0.15), Kit.paint(Color("ffc36a"), 0, Color.WHITE, 1.0, 0.02, 0.9))
	# お金の瓶。貯まるほど、金貨が増える
	var jar := at + Vector3(0.38, 0.92, 0.05)
	var coins := 34 if lived else 3
	for i in coins:
		var a := i * 2.4
		Kit.put(_bits, Kit.lathe([[0.0, 0.0], [0.075, 0.0], [0.075, 0.03], [0.0, 0.03]], 12), jar + Vector3(cos(a) * 0.1, 0.02 + i / 5 * 0.052, sin(a) * 0.1), Kit.paint(GOLD, 0, Color.WHITE, 1.0, 0.04, 0.15), Vector3(i * 31 % 20 - 10, 0, i * 17 % 20 - 10))
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.82, 0.93, 0.95, 0.26)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.1
	var pane := Kit.put(self, Kit.lathe([[0.0, 0.0], [0.2, 0.0], [0.22, 0.06], [0.22, 0.38], [0.16, 0.46], [0.18, 0.5]], 24), jar, glass)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# 暦。暮らした日に印が付く
	var c := Vector3(3.2, 2.1, BACK + 0.05)
	_box(c, Vector3(0.86, 0.95, 0.05), Color("fffaf0"), 0.03)
	_box(c + Vector3(0, 0.38, 0.02), Vector3(0.86, 0.2, 0.05), Color("e0604c"), 0.03)
	for i in 10:
		var p := c + Vector3((i % 5 - 2) * 0.155, 0.1 - i / 5 * 0.24, 0.035)
		_box(p, Vector3(0.12, 0.16, 0.02), Color("eadfcb"), 0.01)
		if i < (7 if lived else 0):
			Kit.put(_bits, Kit.ball(0.045), p + Vector3(0, 0, 0.015), Kit.paint(Color("e0604c")), Vector3.ZERO, Vector3(1, 1, 0.3))


# ---- 鏡と服 ----

func _make_mirror() -> void:
	var at := Vector3(HALF - 0.35, 0, -0.35)
	if lived:
		var m := Node3D.new()
		m.position = at + Vector3(-0.1, 0, -0.25)
		m.rotation_degrees.y = -62
		_bits.add_child(m)
		Kit.put(m, Kit.extrude(Kit.arch(0.98, 1.35, 0.45), 0.12, 0.04), Vector3(0, 0.15, 0), Kit.paint(GOLD.darkened(0.1)))
		Kit.put(m, Kit.extrude(Kit.arch(0.78, 1.25, 0.36), 0.12, 0.02), Vector3(0, 0.25, 0.03), Kit.paint(Color("cfe6ec"), 0, Color.WHITE, 1.0, 0.04, 0.12))
		for i in 2:
			Kit.put(m, Kit.block(Vector3(0.07, 0.6 - i * 0.2, 0.02), 0.01), Vector3(-0.12 + i * 0.16, 1.1, 0.1), Kit.paint(Color("ffffff")), Vector3(0, 0, -28))
		for x: float in [-0.4, 0.4]:
			Kit.put(m, Kit.block(Vector3(0.12, 0.2, 0.5), 0.04), Vector3(x, 0.1, 0), Kit.paint(DARK))
		# 服かけ
		var r := Vector3(HALF - 0.6, 0, 1.15)
		for z: float in [-0.65, 0.65]:
			Kit.put(_bits, Kit.lathe([[0.2, 0.0], [0.05, 0.07], [0.04, 1.75], [0.0, 1.78]], 14), r + Vector3(0, 0, z), Kit.paint(DARK))
		_box(r + Vector3(0, 1.62, 0), Vector3(0.07, 0.07, 1.4), DARK, 0.02)
		for i in 4:
			var cloth: Color = [Color("eee0c4"), Color("b797d6"), Color("e58f86"), Color("6ea3d6")][i]
			Kit.put(_bits, Kit.lathe([[0.0, 0.0], [0.27, 0.0], [0.3, 0.04], [0.2, 0.45], [0.09, 0.72], [0.0, 0.75]], 20), r + Vector3(0, 0.8, -0.48 + i * 0.32), Kit.paint(cloth), Vector3.ZERO, Vector3(1.0, 1.0, 0.5))
		for i in 2: # 帽子
			var h := r + Vector3(0, 1.72, -0.65 + i * 1.3)
			var tint: Color = [Color("4a7cba"), Color("67a066")][i]
			Kit.put(_bits, Kit.lathe([[0.0, 0.0], [0.33, 0.0], [0.34, 0.03], [0.19, 0.06], [0.13, 0.25], [0.0, 0.42 - i * 0.1]], 24), h, Kit.paint(tint))
	else:
		var side := HALF - 0.02 # 小さな鏡と、釘が2本
		_box(Vector3(side, 1.75, -0.7), Vector3(0.62, 0.78, 0.08), DARK, 0.06, Vector3(0, -90, 0))
		_box(Vector3(side - 0.03, 1.75, -0.7), Vector3(0.48, 0.64, 0.08), Color("cfe0e4"), 0.04, Vector3(0, -90, 0))
		_box(Vector3(side, 1.95, 0.15), Vector3(0.9, 0.12, 0.08), DARK, 0.03, Vector3(0, -90, 0))
		for z: float in [-0.1, 0.4]:
			Kit.put(_bits, Kit.ball(0.05), Vector3(side - 0.08, 1.95, z), Kit.paint(Color("8f97a6")))
		Kit.put(_bits, Kit.lathe([[0.0, 0.0], [0.27, 0.0], [0.3, 0.04], [0.2, 0.45], [0.09, 0.72], [0.0, 0.75]], 20), Vector3(side - 0.16, 1.2, 0.4), Kit.paint(Color("d8ccb4")), Vector3.ZERO, Vector3(0.5, 1.0, 1.0))


# ---- 棚。はじめは空っぽ ----

func _make_shelf() -> void:
	_box(Vector3(1.6, 2.05, BACK + 0.22), Vector3(1.5, 0.09, 0.44), DARK, 0.03)
	for x: float in [1.0, 2.2]:
		_box(Vector3(x, 1.92, BACK + 0.14), Vector3(0.08, 0.2, 0.26), DARK, 0.02)
	if not lived:
		_box(Vector3(-1.45, 0.25, 1.95), Vector3(0.95, 0.5, 0.7), Color("b0906e"), 0.05, Vector3(0, 14, 0)) # 持ってきた荷物
		for y: float in [0.14, 0.36]:
			_box(Vector3(-1.45, y, 1.95), Vector3(1.0, 0.09, 0.75), Color("98795a"), 0.03, Vector3(0, 14, 0))


# ---- 暮らして増えた物 ----

func _make_memories() -> void:
	# 棚の上: 潜って持ち帰った物
	var y := 2.1
	var z := BACK + 0.24
	Kit.put(_bits, Kit.lathe([[0.0, 0.0], [0.15, 0.0], [0.05, 0.08], [0.05, 0.18], [0.17, 0.28], [0.2, 0.46], [0.0, 0.4]], 20), Vector3(1.1, y, z), Kit.paint(GOLD, 0, Color.WHITE, 1.0, 0.04, 0.2))
	Kit.put(_bits, Kit.lathe([[0.0, 0.0], [0.2, 0.2], [0.14, 0.36], [0.0, 0.36]], 6), Vector3(1.6, y, z), Kit.paint(Color("ff7f8f"), 0, Color.WHITE, 1.0, 0.02, 0.35))
	Kit.put(_bits, Kit.ball(0.19), Vector3(2.08, y + 0.19, z), Kit.paint(Color("9fd8ff"), 0, Color.WHITE, 1.0, 0.02, 0.4))
	# 窓辺: 助けた庭師からの花
	for i in 3:
		Kit.pot(_bits, Vector3(-1.05 + i * 0.65, 1.19, BACK + 0.2), 0.62, [Color("f0a0a8"), Color("ffd98a"), Color("c4a4de")][i])
	for s: float in [-1.0, 1.0]: # カーテン
		for k in 3:
			Kit.put(_bits, Kit.lathe([[0.1, 0.0], [0.085, 1.65], [0.0, 1.66]], 10), Vector3(-0.4 + s * (1.02 + k * 0.13), 1.25, BACK + 0.24), Kit.paint([Color("e58f86"), Color("efa59a")][k % 2]))
	_box(Vector3(-0.4, 2.95, BACK + 0.24), Vector3(2.9, 0.07, 0.07), DARK, 0.02)
	# ベッドの上の壁: 子どもが描いた絵と、写し絵
	for i in 3:
		var p := Vector3(-3.42 + i * 0.64, 2.35 + 0.2 * (i % 2), BACK + 0.05)
		_box(p, Vector3(0.58, 0.5, 0.06), [GOLD.darkened(0.12), Color("fffaf0"), DARK][i], 0.03, Vector3(0, 0, [-3, 5, 0][i]))
		_box(p + Vector3(0, 0, 0.02), Vector3(0.44, 0.36, 0.06), [Color("8fc4d8"), Color("fff0c8"), Color("7a6aa0")][i], 0.02, Vector3(0, 0, [-3, 5, 0][i]))
		Kit.put(_bits, Kit.ball(0.08), p + Vector3(0, 0.03, 0.06), Kit.paint(Color("fffaf0")), Vector3.ZERO, Vector3(1, 1, 0.3))
		Kit.put(_bits, Kit.extrude(PackedVector2Array([Vector2(-0.11, -0.13), Vector2(0.11, -0.13), Vector2(0, 0.04)]), 0.03, 0.01), p + Vector3(0, -0.02, 0.055), Kit.paint([Color("e0604c"), Color("5f9f8f"), Color("f3c757")][i]))
	# 真ん中の敷物
	Kit.put(_bits, Kit.lathe([[1.42, 0.0], [1.4, 0.04], [0.0, 0.045]], 40), Vector3(0.1, 0, 0.85), Kit.paint(Color("5fa39c")))
	Kit.put(_bits, Kit.lathe([[1.15, 0.0], [1.13, 0.015], [0.0, 0.02]], 40), Vector3(0.1, 0.04, 0.85), Kit.paint(Color("f3e4c8")))
	# 小さな卓: パン屋からの差し入れと、花束
	var t := Vector3(-2.85, 0, 1.35)
	Kit.put(_bits, Kit.lathe([[0.24, 0.0], [0.07, 0.08], [0.07, 0.5], [0.52, 0.52], [0.54, 0.6], [0.0, 0.6]], 26), t, Kit.paint(WOOD))
	Kit.put(_bits, Kit.lathe([[0.0, 0.0], [0.2, 0.0], [0.28, 0.16], [0.0, 0.14]], 20), t + Vector3(-0.12, 0.6, 0.08), Kit.paint(Color("c79a68")))
	for i in 4:
		Kit.put(_bits, Kit.ball(0.1), t + Vector3(-0.22 + i % 2 * 0.2, 0.78, 0.0 + i / 2 * 0.15), Kit.paint(Color("e0a35c")), Vector3(0, i * 40, 0), Vector3(1.25, 0.8, 0.9))
	Kit.pot(_bits, t + Vector3(0.3, 0.6, -0.12), 0.55, Color("fffaf0"))
	# カジノでもらった、うさぎのぬいぐるみ
	var b := Vector3(-1.35, 0, 2.05)
	var fur := Kit.paint(Color("f3d3dc"))
	Kit.put(_bits, Kit.ball(0.33), b + Vector3(0, 0.3, 0), fur)
	Kit.put(_bits, Kit.ball(0.27), b + Vector3(0, 0.78, 0.03), fur)
	for s: float in [-1.0, 1.0]:
		Kit.put(_bits, Kit.ball(0.1), b + Vector3(s * 0.12, 1.15, 0), fur, Vector3(0, 0, -s * 12), Vector3(0.8, 2.3, 0.6))
		Kit.put(_bits, Kit.ball(0.12), b + Vector3(s * 0.2, 0.09, 0.27), fur)
		Kit.put(_bits, Kit.ball(0.03), b + Vector3(s * 0.09, 0.8, 0.28), Kit.paint(Color("3a303c")))
	# 買い集めた、武器の見た目
	var h := Vector3(-HALF + 0.12, 2.1, -0.6)
	_box(h, Vector3(1.6, 0.9, 0.08), Color("c79a68"), 0.05, Vector3(0, 90, 0))
	for i in 2:
		var n := Node3D.new()
		n.position = h + Vector3(0.12, -0.4, 0.35 - i * 0.7)
		n.rotation_degrees.y = 90
		_bits.add_child(n)
		if i == 0:
			Kit.put(n, Kit.lathe([[0.03, 0.0], [0.03, 0.7]], 10), Vector3.ZERO, Kit.paint(DARK))
			Kit.put(n, Kit.block(Vector3(0.42, 0.26, 0.2), 0.07), Vector3(0, 0.72, 0), Kit.paint(Color("f0a0a8")))
		else:
			Shops._sword(n, Vector3.ZERO, Vector3.ZERO, 0.85)
	# 天井の下の飾り
	for i in 13:
		var u := (i + 0.5) / 13.0
		var p := Vector3(lerpf(-3.7, 3.7, u), 3.32 - sin(u * PI) * 0.22, BACK + 0.3)
		Kit.put(_bits, Kit.extrude(PackedVector2Array([Vector2(-0.14, 0), Vector2(0.0, -0.3), Vector2(0.14, 0)]), 0.03, 0.01), p, Kit.paint([Color("ef8f6f"), Color("ffe3a0"), Color("8fc0b0"), Color("b0a0d8")][i % 4]))
