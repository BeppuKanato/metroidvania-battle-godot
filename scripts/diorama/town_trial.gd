class_name TownTrial
extends Node3D
## 見た目の確認用。街の全体。手前の海から、広場、高台、王城へと奥に向かって高くなる。
## evening を真にしてから作ると、灯りのともった夜の街になる。

static var evening := false
static var theater := false     ## 真なら、穴のまわりを観戦のシアターのために空ける

const HOLE_R := 3.0
const SHORE := 23.0            ## ここから手前は海
const UPPER_Z := -16.0         ## 高台の始まり
const UPPER_Y := 3.0
const CASTLE_Z := -36.0        ## 王城の丘の始まり
const CASTLE_Y := 6.0

const STONE := Color("dccdb8")
const JOINT := Color("c2ad94")
const PALE := Color("e6dccd")
const LEAF := [Color("86b873"), Color("74a981"), Color("9cbf72")]

## 家。[x, y, z, 向き, 幅, 壁の高さ, 弓なりの高さ]
const HOUSES := [
	[-6.5, 3.0, -21.5, 10, 3.8, 2.6, 1.4], [-11.6, 3.0, -23.0, 6, 3.4, 3.4, 1.3], [-17.0, 3.0, -21.5, 18, 4.2, 2.5, 1.6], [-22.5, 3.0, -23.5, 12, 3.6, 3.1, 1.3], [-28.5, 3.0, -21.5, 20, 4.0, 2.6, 1.5],
	[-8.8, 3.0, -30.0, 4, 3.8, 3.0, 1.4], [-15.0, 3.0, -30.8, 8, 3.6, 2.6, 1.5], [-21.5, 3.0, -31.0, 6, 4.2, 3.2, 1.4], [-29.0, 3.0, -30.0, 14, 3.8, 2.6, 1.4],
	[7.6, 3.0, -29.6, -6, 3.8, 2.8, 1.4], [13.6, 3.0, -30.4, -4, 3.4, 3.4, 1.3], [19.8, 3.0, -29.6, -12, 4.0, 2.6, 1.5], [26.5, 3.0, -30.0, -10, 3.6, 3.2, 1.4], [21.5, 3.0, -21.5, -18, 4.0, 2.6, 1.5], [28.0, 3.0, -22.5, -16, 3.6, 3.0, 1.4],
	[-24.0, 0.0, -2.0, 52, 3.8, 3.0, 1.4], [-27.5, 0.0, 8.0, 66, 4.0, 2.6, 1.5], [-22.0, 0.0, -10.5, 30, 3.8, 2.7, 1.4], [-29.5, 0.0, 17.0, 60, 3.8, 3.0, 1.4],
	[24.0, 0.0, -2.0, -52, 3.8, 2.8, 1.4], [26.5, 0.0, 7.6, -66, 4.0, 3.2, 1.4], [22.0, 0.0, -10.5, -30, 3.8, 2.6, 1.5], [29.0, 0.0, 17.0, -62, 3.8, 2.8, 1.4], [16.0, 0.0, 5.4, -60, 4.0, 2.8, 1.4]]
## 木。[x, y, z, 大きさ, 形]
const TREES := [
	[-8.2, 0, -9.4, 1.2, 1], [-18.5, 0, -8.4, 1.3, 0], [18.5, 0, -8.6, 1.35, 0], [-22.5, 0, 3.6, 1.3, 0], [21.6, 0, 1.8, 1.2, 1],
	[-14.6, 0, 19.0, 1.25, 0], [-23.6, 0, 19.5, 1.3, 1], [-15.6, 0, 11.6, 1.1, 1], [23.0, 0, 11.4, 1.35, 0], [24.0, 0, 19.0, 1.2, 1], [16.4, 0, 21.0, 1.1, 0], [-4.4, 0, 20.4, 1.05, 1],
	[4.6, 3, -23.0, 1.2, 1], [-3.4, 3, -26.5, 1.1, 0], [17.8, 3, -24.6, 1.25, 0], [4.4, 3, -31.0, 1.2, 0], [-14.4, 3, -26.6, 1.2, 1], [-25.6, 3, -26.8, 1.35, 0], [23.8, 3, -26.2, 1.2, 1], [-33.0, 3, -25.0, 1.5, 0], [33.0, 3, -25.0, 1.5, 0],
	[-17.5, 6, -39.0, 1.5, 0], [-21.5, 6, -43.0, 1.7, 1], [-26.0, 6, -39.5, 1.6, 0], [17.2, 6, -41.5, 1.5, 1], [31.0, 6, -39.5, 1.5, 0], [35.0, 6, -45.0, 1.8, 1], [-31.0, 6, -46.0, 1.9, 1], [-6.5, 6, -39.4, 0.95, 1], [6.5, 6, -39.4, 0.95, 1], [18.5, 6, -47.0, 1.7, 0]]
## 花の鉢
const POTS := [[-3.6, 0, -10.6], [-10.2, 0, -2.6], [10.2, 0, -2.6], [-13.4, 0, 9.4], [12.8, 0, 9.6], [-18.4, 0, 20.3], [2.6, 0, 21.4], [-2.8, 3, -17.2], [2.8, 3, -17.2], [-3.7, 3, -31.2], [3.7, 3, -31.2], [-4.2, 6, -45.0], [4.2, 6, -45.0]]
## 街灯
const LAMPS := [[-5.6, 0, 5.4], [5.6, 0, 5.4], [-5.4, 0, -6.0], [4.0, 0, -7.4], [-13.6, 0, 1.0], [17.4, 0, -4.4], [-13.0, 0, 17.0], [10.6, 0, 14.0], [2.2, 0, 21.6], [-16.6, 0, 20.6], [-4.0, 3, -18.0], [4.0, 3, -18.0], [-13.0, 3, -19.0], [15.6, 3, -17.6], [-20.0, 3, -27.0], [-4.4, 6, -38.0], [4.4, 6, -38.0], [18.4, 6, -36.8]]

var camera: Camera3D
var air: Environment
var hero: Doll
var casino: CasinoTent

var _bits := Node3D.new()
var _smoke: Array[MeshInstance3D] = []
var _clock := 0.0


func _ready() -> void:
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	Kit.night = 1.0 if evening else 0.0
	Kit.lamps.clear()
	_make_air()
	_make_ground()
	_make_hole()
	_make_stairs(0.0, 5.0, UPPER_Z + 4.4, UPPER_Z, 0.0, UPPER_Y, 12)
	_make_stairs(0.0, 6.5, CASTLE_Z + 4.4, CASTLE_Z, UPPER_Y, CASTLE_Y, 12)
	_make_places()
	_make_houses()
	_make_green()
	_make_gardens()
	_make_people()
	Kit.bake(_bits, self)
	if evening:
		_light_up()


func _make_air() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, 40, 0) if not evening else Vector3(-38, -52, 0)
	sun.light_color = Color("ffedd0") if not evening else Color("93a6ff")
	sun.light_energy = 1.34 if not evening else 0.42
	sun.light_angular_distance = 2.0
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.shadow_opacity = 0.78
	sun.directional_shadow_max_distance = 130.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	add_child(sun)
	var e := Environment.new()
	air = e
	var tone := ProceduralSkyMaterial.new()
	tone.sky_top_color = Color("8fc9e6") if not evening else Color("2c2f66")
	tone.sky_horizon_color = Color("e6eff0") if not evening else Color("d98f8a")
	tone.sky_curve = 0.12 if not evening else 0.09
	tone.ground_horizon_color = tone.sky_horizon_color
	tone.ground_bottom_color = Color("bcdcec") if not evening else Color("5a4a86")
	tone.sun_angle_max = 1.0
	var sky := Sky.new()
	sky.sky_material = tone
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("d3d3ee") if not evening else Color("8f8ad6")
	e.ambient_light_energy = 0.5 if not evening else 0.42
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	e.tonemap_exposure = 0.93 if not evening else 1.0
	e.ssao_enabled = true
	e.ssao_radius = 1.1
	e.ssao_intensity = 1.5
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = Color("dfe9ef") if not evening else Color("8d6fa8")
	e.fog_depth_begin = 38.0
	e.fog_depth_end = 150.0
	e.fog_density = 0.8 if not evening else 0.7
	e.fog_sky_affect = 0.1
	e.glow_enabled = true
	e.glow_intensity = 0.35 if not evening else 0.6
	e.glow_bloom = 0.05
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.06
	var world := WorldEnvironment.new()
	world.environment = e
	add_child(world)
	camera = Camera3D.new()
	camera.fov = 34.0
	add_child(camera)
	camera.make_current()


## どこから、どこを見るか
func view(from: Vector3, to: Vector3, wide := 34.0, focus := 0.0) -> void:
	camera.position = from
	camera.look_at(to)
	camera.fov = wide
	air.fog_depth_begin = from.distance_to(to) * 1.35 # 見ている所より奥だけかすませる
	air.fog_depth_end = from.distance_to(to) * 1.35 + 105.0
	camera.attributes = null
	if focus > 0.0:
		var lens := CameraAttributesPractical.new()
		lens.dof_blur_far_enabled = true
		lens.dof_blur_far_distance = focus * 1.55
		lens.dof_blur_far_transition = focus * 1.4
		lens.dof_blur_near_enabled = true
		lens.dof_blur_near_distance = focus * 0.5
		lens.dof_blur_near_transition = focus * 0.25
		lens.dof_blur_amount = 0.055
		camera.attributes = lens


# ---- 土地 ----

func _stone() -> ShaderMaterial:
	return Kit.paint(STONE, 1, JOINT, 0.95, 0.07)


func _make_ground() -> void:
	# 広場のある低い土地。真ん中に穴、手前は海岸で終わる
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var out := func(a: Vector2) -> Vector2: # その向きの、土地の端
		var t := 60.0 / maxf(0.01, absf(a.x))
		t = minf(t, (SHORE if a.y > 0.0 else 30.0) / maxf(0.01, absf(a.y)))
		return a * t
	for i in 96:
		var a := Vector2.from_angle(TAU * i / 96.0)
		var b := Vector2.from_angle(TAU * (i + 1) / 96.0)
		var ring := [[a * (HOLE_R - 0.05), b * (HOLE_R - 0.05)], [a * 6.0, b * 6.0], [a * 14.0, b * 14.0], [out.call(a), out.call(b)]]
		for k in 3:
			var quad := [ring[k][0], ring[k][1], ring[k + 1][1], ring[k + 1][0]]
			for q: int in [0, 2, 1, 0, 3, 2]:
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(quad[q].x, 0, quad[q].y))
	Kit.put(self, st.commit(), Vector3.ZERO, _stone())
	var bank := Kit.paint(Color("d6c5a6"), 1, Color("b9a585"), 1.1, 0.08)
	Kit.put(self, Kit.block(Vector3(120, 3.0, 1.0), 0.1), Vector3(0, -1.52, SHORE - 0.45), bank)
	for i in 40: # 岸のふちの石
		Kit.put(_bits, Kit.block(Vector3(2.0, 0.34, 0.9), 0.1), Vector3(-40 + i * 2.04, 0.08, SHORE - 0.4), Kit.paint(PALE.lightened(0.1) if i % 2 else PALE))
	var sea := Kit.paint(Color("7cc3dc") if not evening else Color("4a5fa8"), 4, Color("a5dbe6") if not evening else Color("7a74c0"), 0.35, 0.05, 0.06)
	Kit.put(self, Kit.block(Vector3(220, 0.2, 90), 0.01), Vector3(0, -1.15, SHORE + 44), sea)
	for i in 34: # 波の光
		Kit.put(_bits, Kit.block(Vector3(1.0 + i % 3 * 0.6, 0.03, 0.09), 0.01), Vector3(fposmod(i * 17.3, 80.0) - 40.0, -1.03, SHORE + 1.5 + fposmod(i * 5.7, 24.0)), Kit.paint(Color("e6f8fa"), 0, Color.WHITE, 1.0, 0.0, 0.2))
	# 高台と、王城の丘
	for one: Array in [[UPPER_Z, 0.0, UPPER_Y, 5.0], [CASTLE_Z, UPPER_Y, CASTLE_Y, 6.5]]:
		var tall: float = one[2] - one[1]
		for side: float in [-1.0, 1.0]:
			var inner: float = one[3] / 2.0 + 0.42
			Kit.put(self, Kit.block(Vector3(60, tall, 1.0), 0.1), Vector3(side * (inner + 30.0), one[1] + tall / 2.0 - 0.02, one[0] + 0.5), bank)
			for i in 20:
				Kit.put(_bits, Kit.block(Vector3(1.96, 0.22, 0.7), 0.08), Vector3(side * (inner + 1.0 + i * 2.0), one[2] + 0.08, one[0] + 0.75), Kit.paint(PALE.lightened(0.25)))
				Kit.put(_bits, Kit.lathe([[0.09, 0.0], [0.13, 0.25], [0.08, 0.5]], 10), Vector3(side * (inner + 1.0 + i * 2.0), one[2] + 0.18, one[0] + 0.75), Kit.paint(PALE.lightened(0.25)))
				Kit.put(_bits, Kit.block(Vector3(2.0, 0.14, 0.34), 0.05), Vector3(side * (inner + 1.0 + i * 2.0), one[2] + 0.74, one[0] + 0.75), Kit.paint(PALE.lightened(0.3)))
	Kit.put(self, Kit.block(Vector3(130, 0.4, -CASTLE_Z + UPPER_Z + 1.0), 0.02), Vector3(0, UPPER_Y - 0.2, (UPPER_Z + CASTLE_Z) / 2.0), _stone())
	Kit.put(self, Kit.block(Vector3(130, 0.4, 40), 0.02), Vector3(0, CASTLE_Y - 0.2, CASTLE_Z - 20), Kit.paint(Color("a9cb92"), 4, Color("bcd8a0"), 1.0, 0.08))
	Kit.put(self, Kit.block(Vector3(6.5, 0.1, 9), 0.02), Vector3(0, CASTLE_Y + 0.03, CASTLE_Z - 4.4), _stone())
	for i in 11: # 遠くの山
		Kit.put(self, Kit.ball(18.0), Vector3(-100 + i * 20.0, -6.0, -110 - i % 3 * 8), Kit.paint([Color("a9cba0"), Color("9cc3ac"), Color("bcd3a0")][i % 3]), Vector3.ZERO, Vector3(1.2, 1.25 + 0.3 * (i * 5 % 3), 0.5))
	if evening:
		for i in 60:
			Kit.put(_bits, Kit.ball(0.16 + 0.1 * (i % 3)), Vector3(fposmod(i * 41.7, 200.0) - 100.0, 34.0 + fposmod(i * 13.3, 42.0), -120), Kit.paint(Color("fff6d8"), 0, Color.WHITE, 1.0, 0.0, 2.0))
		Kit.put(self, Kit.ball(4.2), Vector3(-34, 44, -118), Kit.paint(Color("fff2cf"), 0, Color.WHITE, 1.0, 0.03, 1.4))
	else:
		for i in 9:
			for k in 4:
				var puff := Kit.put(self, Kit.ball(3.4), Vector3(-90 + i * 23.0 + k * 3.8, 36 + i * 7 % 5 * 2.4 + (1.4 if k in [1, 2] else 0.0), -120), Kit.paint(Color("fffaf2"), 0, Color.WHITE, 1.0, 0.0, 0.3), Vector3.ZERO, Vector3(1.0, 0.75 + 0.2 * (k % 2), 0.6))
				puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _make_hole() -> void:
	for i in 7:
		var tone := Color("b7a08e").lerp(Color("1e1838"), minf(1.0, i / 2.6))
		Kit.put(self, Kit.lathe([[HOLE_R - 0.12, 0.1 - i * 1.05], [HOLE_R - 0.12, -0.95 - i * 1.05]], 48), Vector3.ZERO, Kit.paint(tone, 1, tone.darkened(0.3), 1.4, 0.12))
	Kit.put(self, Kit.lathe([[HOLE_R, -7.2], [0.0, -7.2]], 32), Vector3.ZERO, Kit.paint(Color("150f2b")))
	for i in 18:
		Kit.put(_bits, Kit.wedge(HOLE_R - 0.16, HOLE_R + 0.48, TAU / 18.0 - 0.03, 0.4, 0.08), Vector3(0, 0.16, 0), Kit.paint(PALE.lightened(0.04 * (i % 3)) if i % 2 else PALE.darkened(0.05)), Vector3(-90, 20.0 * i, 0))
	for i in 28: # 内側を回って下りる階段
		Kit.put(_bits, Kit.wedge(1.6, HOLE_R - 0.1, 0.28, 0.42, 0.04), Vector3(0, -0.16 - i * 0.22, 0), Kit.paint(Color("e2d3ba").lerp(Color("4a3c68"), minf(1.0, i / 11.0))), Vector3(-90, 250.0 - i * 14.0, 0))
	for one: Array in [[Vector3(0, -4.6, 0), "7f8cff", 1.2, 4.6], [Vector3(-1.9, -1.4, -1.6), "ffb765", 0.9, 2.6], [Vector3(1.8, -2.6, -1.4), "ffb765", 0.9, 2.6]]:
		_lamp(one[0], Color(one[1]), one[2], one[3])
		if one[2] < 1.0:
			Kit.put(_bits, Kit.ball(0.14), one[0] * 1.12, Kit.paint(Color("ffdf94"), 0, Color.WHITE, 1.0, 0.0, 1.6))


func _lamp(at: Vector3, color: Color, power: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = color
	light.light_energy = power
	light.omni_range = reach
	add_child(light)


func _make_stairs(x: float, wide: float, from: float, to: float, low: float, high: float, steps: int) -> void:
	var run := (from - to) / steps
	for i in steps:
		var top := (high - low) * (i + 1) / steps
		Kit.put(_bits, Kit.block(Vector3(wide, top + 0.4, run + 0.1), 0.05), Vector3(x, low + top / 2.0 - 0.2, from - run * (i + 0.5)), Kit.paint(PALE.lightened(0.05) if i % 2 == 0 else PALE))
	for s: float in [-1.0, 1.0]:
		for i in 4:
			var tall := 0.8 + (high - low) * (i + 0.8) / 4.0
			var at := Vector3(x + s * (wide / 2.0 + 0.22), low + tall / 2.0, from - (i + 0.5) * (from - to) / 4.0)
			Kit.put(_bits, Kit.block(Vector3(0.46, tall, (from - to) / 4.0 + 0.04), 0.09), at, Kit.paint(Color("dcccb0")))
			Kit.put(_bits, Kit.block(Vector3(0.62, 0.15, (from - to) / 4.0 - 0.04), 0.06), at + Vector3(0, tall / 2.0, 0), Kit.paint(PALE.lightened(0.25)))
		Kit.put(_bits, Kit.ball(0.3), Vector3(x + s * (wide / 2.0 + 0.22), low + 1.55, from + 0.05), Kit.paint(PALE.lightened(0.2)))


# ---- 名前のある場所 ----

func _make_places() -> void:
	_smoke = Shops.bakery(self, Vector3(-13.0, 0, -4.6), 34)
	Shops.tools(_bits, Vector3(13.0, 0, -4.6), -34)
	Shops.diner(_bits, Vector3(-17.0, 0, 6.4), 62)
	Shops.guild(_bits, Vector3(7.9, 0, -8.3), -12)
	casino = CasinoTent.new()
	casino.position = Vector3(16.5, 0, 15.4)
	casino.rotation_degrees.y = -52
	add_child(casino)
	Shops.fountain(_bits, Vector3(-9.6, 0, 14.6))
	Shops.my_home(_bits, Vector3(-19.4, 0, 17.6), 40)
	Shops.harbor(_bits, Vector3(5.6, 0, SHORE))
	Shops.stage(_bits, Vector3(12.5, UPPER_Y, -20.5), 0)
	Shops.mansion(_bits, Vector3(25.0, CASTLE_Y, CASTLE_Z - 3.5), -16)
	Shops.castle(_bits, Vector3(0, CASTLE_Y, CASTLE_Z - 11.0))
	for i in 5: # 見晴らし台の長いす
		if i != 2:
			Kit.put(_bits, Kit.block(Vector3(1.7, 0.14, 0.5), 0.05), Vector3(8.0 + i * 2.3, UPPER_Y + 0.45, -16.9), Kit.paint(Color("c08b5c")))
			for x: float in [-0.6, 0.6]:
				Kit.put(_bits, Kit.block(Vector3(0.14, 0.42, 0.42), 0.04), Vector3(8.0 + i * 2.3 + x, UPPER_Y + 0.21, -16.9), Kit.paint(Color("9c6b48")))


func _make_houses() -> void:
	var walls := ["f3e2c6", "efd9c4", "f0d2bd", "e8dcc8", "f6e8d6", "ead2c8"]
	var roofs := ["e07a5a", "6fa08f", "8c86c4", "e6b25a", "7fa9c4", "c78f8a", "7fb09a"]
	for i in HOUSES.size():
		var h: Array = HOUSES[i]
		var n := Kit.house(_bits, Vector3(h[0], h[1], h[2]), h[3], h[4], h[5], 3.2, Color(walls[i * 5 % 6]), Color(roofs[i * 3 % 7]), h[6])
		var flip := 1.0 if i % 2 else -1.0
		match i % 4: # 窓と戸の並べ方を変えて、同じ家に見えないように
			0:
				Kit.door(n, Vector3(0.75 * flip, 0, 0.02), Color("7f9f7a"))
				Kit.window(n, Vector3(-0.8 * flip, 1.0, 0.03), 0.7, 0.85, true)
				Kit.window(n, Vector3(0, h[5] - 0.1, 0.03), 0.6, 0.7)
			1:
				Kit.door(n, Vector3(0, 0, 0.02), Color("b06a5c"))
				for x: float in [-1.05, 1.05]:
					Kit.window(n, Vector3(x, 0.95, 0.03), 0.5, 0.75)
				Kit.window(n, Vector3(0, h[5] - 0.25, 0.03), 0.8, 0.85, true)
			2:
				Kit.door(n, Vector3(-0.85 * flip, 0, 0.02), Color("6d87a8"))
				Kit.window(n, Vector3(0.75 * flip, 0.95, 0.03), 0.95, 0.85, true)
				for x: float in [-0.65, 0.65]:
					Kit.window(n, Vector3(x, h[5] - 0.2, 0.03), 0.55, 0.7)
			3:
				Kit.door(n, Vector3(0.8 * flip, 0, 0.02), Color("a8714a"))
				Kit.window(n, Vector3(-0.75 * flip, 0.95, 0.03), 0.7, 0.85)
				Kit.awning(n, Vector3(-0.75 * flip, 2.35, 0.03), 1.5, Color("fff4df"), Color(roofs[i * 3 % 7]).lightened(0.15), 0.7)
		if i % 3 == 0:
			Kit.put(n, Kit.block(Vector3(0.55, 1.5, 0.55), 0.07), Vector3(-0.9 * flip, h[5] + 1.5, -1.7), Kit.paint(Color("d8b896"), 1, Color("b58f70"), 3.0))
	_rope(Vector3(-9.0, 5.7, -19.6), Vector3(-14.8, 5.8, -19.9), true)
	_rope(Vector3(-19.4, 5.6, -19.9), Vector3(-26.5, 5.7, -19.9), true)
	# 広場の上に渡した旗
	_rope(Vector3(-10.5, 5.0, -5.5), Vector3(-2.7, 4.8, -11.6), false)
	_rope(Vector3(-14.0, 4.4, 5.0), Vector3(-10.8, 4.6, -2.6), false)
	_rope(Vector3(10.8, 4.6, -2.6), Vector3(13.4, 4.5, 4.6), false)


## 綱。wash が真なら洗濯物、偽なら旗を下げる
func _rope(from: Vector3, to: Vector3, wash: bool) -> void:
	var at := func(t: float) -> Vector3: return from.lerp(to, t) - Vector3(0, sin(t * PI) * (0.45 if wash else 0.9), 0)
	var turn := rad_to_deg(-atan2(to.z - from.z, to.x - from.x))
	for i in 14:
		var a: Vector3 = at.call(i / 14.0)
		var b: Vector3 = at.call((i + 1) / 14.0)
		var rope := Kit.put(_bits, Kit.block(Vector3(0.035, 0.035, a.distance_to(b) + 0.02), 0.01), (a + b) / 2.0, Kit.paint(Color("8a7a68")))
		rope.basis = Basis.looking_at(b - a)
	var count := 6 if wash else int(from.distance_to(to) / 0.62)
	for i in count:
		var p: Vector3 = at.call((i + 0.6) / count)
		if wash:
			var shirt := PackedVector2Array([Vector2(-0.3, 0), Vector2(-0.52, -0.2), Vector2(-0.4, -0.36), Vector2(-0.28, -0.26), Vector2(-0.3, -0.85), Vector2(0.3, -0.85), Vector2(0.28, -0.26), Vector2(0.4, -0.36), Vector2(0.52, -0.2), Vector2(0.3, 0)])
			var sheet := PackedVector2Array([Vector2(-0.38, 0), Vector2(-0.38, -0.95), Vector2(0.38, -0.95), Vector2(0.38, 0)])
			Kit.put(_bits, Kit.extrude(sheet if i % 2 else shirt, 0.05, 0.02), p, Kit.paint([Color("fff6e6"), Color("f2b6a0"), Color("a9cbe0"), Color("f7dc9a"), Color("c4b4de"), Color("b5d3a8")][i]), Vector3(0, turn, 0))
		else:
			Kit.put(_bits, Kit.extrude(PackedVector2Array([Vector2(-0.18, 0), Vector2(0.0, -0.42), Vector2(0.18, 0)]), 0.04, 0.012), p, Kit.paint([Color("ef8f6f"), Color("ffe3a0"), Color("8fc0b0"), Color("fff6e6"), Color("b0a0d8")][i % 5]), Vector3(0, turn, 0))


func _grass(at: Vector3, r: float) -> void:
	Kit.put(_bits, Kit.lathe([[r, 0.0], [r * 0.97, 0.09], [0.0, 0.11]], 28), at, Kit.paint(Color("a5cb8c"), 4, Color("b9d89c"), 1.0, 0.08), Vector3(0, at.x * 9.0, 0), Vector3(1.0, 1.0, 0.8))


func _make_green() -> void:
	for one: Array in TREES:
		var at := Vector3(one[0], one[1], one[2])
		_grass(at, 1.75 * one[3])
		Kit.tree(_bits, at, one[3], one[4], LEAF[int(absf(one[0])) % 3])
	for one: Array in POTS:
		Kit.pot(_bits, Vector3(one[0], one[1], one[2]), 1.15, [Color("f0a0a8"), Color("ffd98a"), Color("fffaf0"), Color("c4a4de")][int(absf(one[2])) % 4])
	for one: Array in LAMPS:
		if theater and one[1] == 0 and Vector2(one[0], one[2]).length() < 8.2:
			continue
		Kit.lamp(_bits, Vector3(one[0], one[1], one[2]))
	Kit.barrel(_bits, Vector3(9.4, 0, 20.8))
	Kit.barrel(_bits, Vector3(8.6, 0, 21.4))
	Kit.crate(_bits, Vector3(3.5, 0, 20.9), 12, Color("ee9a4d"))
	Kit.crate(_bits, Vector3(3.6, 0.42, 20.9), -8, Color("8fbf6a"))
	for i in 18: # 噴水のまわりの花
		var a := TAU * i / 18.0
		var p := Vector3(-9.6 + cos(a) * 3.25, 0, 14.6 + sin(a) * 3.25)
		if absf(sin(a)) < 0.35 and cos(a) > 0.0:
			continue
		Kit.put(_bits, Kit.ball(0.24), p + Vector3(0, 0.12, 0), Kit.paint(Color("83b26c")))
		Kit.put(_bits, Kit.ball(0.12), p + Vector3(0, 0.36, 0.05), Kit.paint([Color("f0a0a8"), Color("fffaf0"), Color("ffd98a"), Color("c4a4de")][i % 4]))


## 芝生、垣根、露店。石だたみだけで、がらんとしないように
func _make_gardens() -> void:
	# [x, y, z, 幅, 奥行き]
	for one: Array in [[-24.0, 0, -11.6, 34, 5.6], [24.0, 0, -11.6, 34, 5.6], [-31.5, 0, 4.5, 14, 27], [31.5, 0, 4.5, 14, 27], [-24.5, 0, 20.2, 13, 4.4], [24.5, 0, 20.2, 13, 4.4],
		[-20.0, 3, -26.2, 32, 4.6], [21.0, 3, -25.8, 30, 4.2], [-20.0, 3, -34.0, 32, 3.4], [21.0, 3, -34.0, 32, 3.4], [-36.0, 3, -23.0, 10, 13], [36.0, 3, -23.0, 10, 13]]:
		Kit.put(_bits, Kit.extrude(Kit.rounded(one[3], one[4], 1.6), 0.12, 0.05), Vector3(one[0], one[1] + 0.03, one[2]), Kit.paint(Color("a5cb8c"), 4, Color("b9d89c"), 1.0, 0.08), Vector3(-90, 0, 0))
	for i in 44: # 壁ぎわの垣根
		var x := 4.6 + i / 2 * 1.32
		Kit.put(_bits, Kit.ball(0.7), Vector3(x if i % 2 else -x, 0.45, -14.7 + 0.16 * (i % 3)), Kit.paint([Color("83b26c"), Color("76a874"), Color("93bd72")][i % 3], 4, Color("a4cc86"), 1.4, 0.1), Vector3.ZERO, Vector3(1.05, 0.95, 0.75))
		if i % 3 == 0:
			for k in 4:
				Kit.put(_bits, Kit.ball(0.09), Vector3((x if i % 2 else -x) + 0.3 * (k - 1.5), 0.75 + 0.2 * (k % 2), -14.2), Kit.paint([Color("f0a0a8"), Color("fffaf0"), Color("ffd98a")][k % 3]))
	for i in 30: # 芝生の花
		var side := 1.0 if i % 2 else -1.0
		var p := Vector3(side * (25.6 + fposmod(i * 3.7, 9.0)), 0.1, -7.0 + fposmod(i * 5.3, 26.0))
		for k in 3:
			Kit.put(_bits, Kit.ball(0.12), p + Vector3(k * 0.34 - 0.3, 0.16 + 0.05 * (k % 2), 0.2 * (k % 2)), Kit.paint([Color("f0a0a8"), Color("fffaf0"), Color("ffd98a"), Color("c4a4de")][(i + k) % 4]))
	for i in 24: # 穴を囲む、明るい石の輪
		Kit.put(_bits, Kit.wedge(6.6, 7.7, TAU / 24.0 - 0.012, 0.1, 0.03), Vector3(0, 0.0, 0), Kit.paint(Color("efe3cf") if i % 2 else Color("cfd8d2")), Vector3(-90, 15.0 * i, 0))
	# 露店。[場所, 向き, 縞の色, 品物の色]
	for one: Array in [[Vector3(-7.4, 0, -7.4), 28, "8fc0b0", ["ee9a4d", "d9554a", "8fbf6a"]], [Vector3(8.4, 0, 10.2), -14, "f0c060", ["7fb8d8", "a9c4d8", "6f9fc4"]], [Vector3(-3.0, 0, 17.6), 8, "b797d6", ["e0a35c", "edbd78", "c98a5e"]]]:
		_stall(one[0], one[1], Color(one[2]), one[3])


func _stall(at: Vector3, turn: float, tint: Color, goods: Array) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees.y = turn
	_bits.add_child(n)
	for x: float in [-1.25, 1.25]:
		for z: float in [-0.55, 0.55]:
			Kit.put(n, Kit.block(Vector3(0.11, 2.2 if z < 0.0 else 1.85, 0.11), 0.03), Vector3(x, 1.1 if z < 0.0 else 0.92, z), Kit.paint(Color("9c6b48")))
	Kit.awning(n, Vector3(0, 2.42, -0.65), 2.9, Color("fff4df"), tint, 1.5)
	Kit.put(n, Kit.block(Vector3(2.6, 0.72, 0.95), 0.07), Vector3(0, 0.36, 0.1), Kit.paint(Color("c08b5c")))
	for i in 3:
		Kit.put(n, Kit.block(Vector3(0.78, 0.2, 0.8), 0.05), Vector3((i - 1) * 0.84, 0.8, 0.14), Kit.paint(Color("dcae78")), Vector3(12, 0, 0))
		for k in 9:
			Kit.put(n, Kit.ball(0.12), Vector3((i - 1) * 0.84 + (k % 3 - 1) * 0.23, 0.96 - (k / 3) * 0.05, -0.08 + (k / 3) * 0.24), Kit.paint(Color(goods[i])))


# ---- 人 ----

const CLOTHS := ["6ea3d6", "8cbf7c", "b797d6", "eeb06a", "e58f86", "7fc0b4", "f0cf7a", "c9a08a", "a9b6d8"]

func _folk(at: Vector3, way: Vector2, look: Dictionary, small := 1.0) -> Doll:
	var one := Doll.new()
	add_child(one)
	one.position = at
	one.scale = Vector3.ONE * small
	one.way = way
	one.dress(look)
	return one


func _anyone(i: int) -> Dictionary:
	var hats := ["cap", "", "straw", "hood", "ears", "", "witch"]
	return { cloth = CLOTHS[i * 4 % 9], hat = hats[i * 3 % 7], tint = Color(CLOTHS[(i * 4 + 5) % 9]).darkened(0.15).to_html(false), extra = "" }


func _make_people() -> void:
	var u := UPPER_Y
	var c := CASTLE_Y
	var adventurer := func(cloth: String, hat: String, tint: String, extra: String) -> Dictionary: return { cloth = cloth, hat = hat, tint = tint, extra = extra }
	# 穴のまわり。並ぶ人、覗く人、宝を抱えて上がってきた人
	_folk(Vector3(-3.9, 0, 0.6), Vector2(1, 0), adventurer.call("6ea3d6", "witch", "4a7cba", "")).hold("hammer")
	_folk(Vector3(-5.1, 0, 1.1), Vector2(1, -0.2), adventurer.call("8cbf7c", "hood", "67a066", "shield"))
	_folk(Vector3(-6.3, 0, 1.4), Vector2(1, 0.1), adventurer.call("b797d6", "ears", "8f6fbe", "bow"))
	_folk(Vector3(-7.4, 0, 2.2), Vector2(1, -0.4), adventurer.call("e58f86", "helm", "d9554a", "spear"))
	var lucky := _folk(Vector3(3.9, 0, 2.6), Vector2(0.6, 1), adventurer.call("f0cf7a", "cap", "c4705a", ""))
	lucky.hold("cup")
	lucky.play(&"cheer")
	lucky._process(0.55)
	lucky.set_process(false)
	_folk(Vector3(5.2, 0, 1.7), Vector2(-1, 0.4), _anyone(3))
	_folk(Vector3(5.0, 0, 3.6), Vector2(-1, -0.3), _anyone(8), 0.72)
	_folk(Vector3(1.6, 0, -4.4), Vector2(-0.2, 1), _anyone(1))
	# 店の人と客
	_folk(Vector3(-13.3, 0, -1.9), Vector2(0.6, 1), Doll.LOOKS.baker)
	_folk(Vector3(-10.3, 0, -1.0), Vector2(-1, -0.7), { cloth = "7fc0b4", hat = "straw", tint = "e58f86", extra = "basket" })
	_folk(Vector3(-9.3, 0, -0.2), Vector2(-1, -0.6), _anyone(5), 0.7)
	_folk(Vector3(14.9, 0, -2.6), Vector2(-0.5, 1), { cloth = "a9b6d8", hat = "ears", tint = "6d7fb0", extra = "apron" })
	_folk(Vector3(9.8, 0, -1.2), Vector2(1, -0.7), adventurer.call("c9a08a", "helm", "6fa08f", ""))
	_folk(Vector3(13.4, 0, 6.6), Vector2(-1, 0.3), _anyone(17))
	# ギルドの前。貼り紙を読む人と、出てくる人
	_folk(Vector3(5.5, 0, -7.0), Vector2(-0.1, -1), adventurer.call("7fc0b4", "hood", "4f8f8a", "bow"))
	_folk(Vector3(7.4, 0.1, -6.5), Vector2(-0.4, 1), adventurer.call("c9a08a", "helm", "f0cf7a", "shield"))
	_folk(Vector3(8.6, 0, -5.6), Vector2(-0.8, 0.5), adventurer.call("e58f86", "cap", "c4506a", "")).hold("hammer")
	_folk(Vector3(11.4, 0, 6.2), Vector2(1, 0.1), _anyone(4))
	_folk(Vector3(12.9, 0, 13.6), Vector2(-1, 0.6), { cloth = "4a4668", hat = "witch", tint = "35314f", extra = "" })
	_folk(Vector3(11.0, 0, 15.8), Vector2(1, -0.3), _anyone(6))
	for one: Array in [[-13.6, 4.6, 1.0, 0.3, 0], [-12.4, 6.4, -1.0, 0.2, 2], [-14.6, 9.2, 1.0, -0.2, 7]]:
		_folk(Vector3(one[0], 0, one[1]), Vector2(one[2], one[3]), _anyone(one[4]))
	# 噴水と、岸
	_folk(Vector3(-6.4, 0, 15.6), Vector2(-1, -0.3), { cloth = "8cbf7c", hat = "straw", tint = "67a066", extra = "basket" })
	_folk(Vector3(-7.2, 0, 11.2), Vector2(0.8, 0.6), _anyone(9), 0.68)
	_folk(Vector3(-5.6, 0, 11.8), Vector2(-1, 0.2), _anyone(10), 0.68)
	_folk(Vector3(5.2, 0.1, 28.6), Vector2(0.3, 1), { cloth = "6ea3d6", hat = "straw", tint = "4a7cba", extra = "" })
	_folk(Vector3(6.4, 0, 21.6), Vector2(-0.6, 1), _anyone(11))
	# 高台
	for one: Array in [[-1.0, -18.4, 0.3, 1.0, 12], [1.4, -22.0, -0.2, 1.0, 13], [-9.2, -18.2, 1.0, 0.4, 14], [9.0, -18.0, 0.5, -1.0, 15]]:
		_folk(Vector3(one[0], u, one[1]), Vector2(one[2], one[3]), _anyone(one[4]))
	_folk(Vector3(-17.4, u, -18.7), Vector2(0.2, 1), _anyone(16), 0.7)
	for i in 3:
		_folk(Vector3(11.4 + i * 1.1, u + 0.58, -20.0 - (i % 2) * 0.6), Vector2((1 - i) * 0.3, 1), { cloth = ["e58f86", "f0cf7a", "7fc0b4"][i], hat = "cap", tint = "c4506a", extra = "" })
	# 王城の門番と、王様
	for s: float in [-1.0, 1.0]:
		_folk(Vector3(s * 2.4, c, CASTLE_Z - 8.8), Vector2(0, 1), { cloth = "c8687c", hat = "helm", tint = "f3c757", extra = "spear" })
	hero = _folk(Vector3(-17.0, 0, 18.6), Vector2(1, 0.4), Doll.LOOKS.hero)


# ---- 夜 ----

func _light_up() -> void:
	for at in Kit.lamps:
		_lamp(at + Vector3(0, 2.7, 0.4), Color("ffbd78"), 3.4, 8.0)
	# 店先は、窓からこぼれる光で明るい
	for one: Array in [[-11.2, 1.8, -1.6, "ffb765", 3.4, 7.0], [11.2, 1.8, -1.6, "ffb765", 3.0, 7.0], [-13.2, 2.0, 7.8, "ffa95a", 4.6, 9.0], [7.2, 1.3, -5.6, "ffb765", 1.9, 6.0], [7.4, 6.2, -4.4, "ffc58c", 1.0, 6.0], [-17.6, 1.4, 19.2, "ffb765", 1.8, 5.0], [12.5, 6.0, -19.0, "ffc58c", 4.0, 8.0], [0.0, 9.5, -44.5, "ffc58c", 5.0, 13.0], [-7.0, 9.0, -44.0, "ffc58c", 3.5, 12.0], [7.0, 9.0, -44.0, "ffc58c", 3.5, 12.0], [0.0, 18.0, -48.0, "ffc58c", 5.0, 16.0], [23.5, 9.0, -36.0, "ffc58c", 3.2, 9.0], [-9.6, 2.2, 14.6, "8fd0ff", 2.6, 6.0]]:
		_lamp(Vector3(one[0], one[1], one[2]), Color(one[3]), one[4], one[5])


func _process(delta: float) -> void:
	_clock += delta
	for i in _smoke.size():
		var t := fposmod(_clock * 0.13 + i / 6.0, 1.0)
		_smoke[i].position = Vector3(1.15 + sin(t * 5.0 + i) * 0.22 * t + t * 0.7, 5.35 + t * 2.4, -1.7)
		_smoke[i].scale = Vector3.ONE * (0.55 + t * 1.5)
		_smoke[i].transparency = smoothstep(0.35, 1.0, t)
