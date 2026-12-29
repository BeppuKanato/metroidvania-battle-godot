extends Node3D
## 見た目の確認用。広場の一角（パン屋、ダンジョンの穴、奥へ上る階段）だけを組んだもの。
## 矢印キーか左スティックで、上下左右に歩ける。ゲーム本体とはまだつながっていない。

const HOLE := Vector3(1.6, 0, 1.4)
const HOLE_R := 2.35
const UPPER := 2.0             ## 奥の高い通りの高さ
const STEPS := 9
const STAIR_X := 1.7
const STAIR_WIDE := 3.0
const STAIR_FROM := -4.0       ## 階段の始まりと終わり（奥行き）
const STAIR_TO := -7.4
const WALK := 3.4

const STONE := Color("dccdb8")
const JOINT := Color("c2ad94")
const PALE := Color("e6dccd")

## 歩けない所 [x, z, 半径]
const BLOCKS := [[-4.9, -1.2, 2.5], [-4.2, 1.35, 1.0], [-1.7, -3.7, 0.7], [4.2, -3.6, 0.6], [6.2, -1.6, 1.3], [-6.6, 4.2, 1.1]]

var hero: Doll
var camera: Camera3D
var _smoke: Array[MeshInstance3D] = []
var _cloths: Array[MeshInstance3D] = []
var _clock := 0.0
var _seen := Vector3.ZERO


func _ready() -> void:
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH) # 影のざらつきを消す
	get_viewport().msaa_3d = Viewport.MSAA_4X
	_make_air()
	_make_ground()
	_make_hole()
	_make_stairs()
	_make_bakery()
	_make_upper_street()
	_make_things()
	_make_people()
	_seen = hero.position
	_place_camera()


func _make_air() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 42, 0)
	sun.light_color = Color("ffedd0")
	sun.light_energy = 1.22
	sun.light_angular_distance = 2.2
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6
	sun.shadow_opacity = 0.78
	sun.directional_shadow_max_distance = 60.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	add_child(sun)
	var e := Environment.new()
	var sky := Sky.new()
	var tone := ProceduralSkyMaterial.new()
	tone.sky_top_color = Color("8fc9e6")
	tone.sky_horizon_color = Color("e6eff0")
	tone.ground_horizon_color = Color("e2edf0")
	tone.ground_bottom_color = Color("bcdcec")
	tone.sun_angle_max = 1.0
	sky.sky_material = tone
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("d3d3ee")
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	e.tonemap_exposure = 0.93
	e.ssao_enabled = true
	e.ssao_radius = 1.1
	e.ssao_intensity = 1.5
	e.ssao_light_affect = 0.25
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = Color("dfe9ef")
	e.fog_depth_begin = 20.0
	e.fog_depth_end = 66.0
	e.fog_depth_curve = 0.85
	e.fog_density = 0.85
	e.fog_sky_affect = 0.12
	e.glow_enabled = true
	e.glow_intensity = 0.35
	e.glow_bloom = 0.06
	e.glow_hdr_threshold = 1.0
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.06
	var world := WorldEnvironment.new()
	world.environment = e
	add_child(world)
	camera = Camera3D.new()
	camera.fov = 36.0
	var lens := CameraAttributesPractical.new()
	lens.dof_blur_far_enabled = true
	lens.dof_blur_far_distance = 26.0
	lens.dof_blur_far_transition = 26.0
	lens.dof_blur_near_enabled = true
	lens.dof_blur_near_distance = 9.0
	lens.dof_blur_near_transition = 5.0
	lens.dof_blur_amount = 0.07
	camera.attributes = lens
	add_child(camera)
	camera.make_current()


func _paint_stone() -> ShaderMaterial:
	return Kit.paint(STONE, 1, JOINT, 1.05, 0.07)


func _make_ground() -> void:
	# 真ん中に丸い穴のあいた地面
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := [HOLE_R - 0.05, 4.0, 8.0, 40.0]
	for k in 3:
		for i in 48:
			var a := Vector2.from_angle(TAU * i / 48.0)
			var b := Vector2.from_angle(TAU * (i + 1) / 48.0)
			var quad := [a * rings[k], b * rings[k], b * rings[k + 1], a * rings[k + 1]]
			for q: int in [0, 2, 1, 0, 3, 2]:
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(quad[q].x, 0, quad[q].y))
	Kit.put(self, st.commit(), HOLE, _paint_stone())


## ダンジョンの入口。壁の内側を、らせん階段が下りていく
func _make_hole() -> void:
	for i in 7: # 深いほど暗い紫になる
		var tone := Color("cdb9a0").lerp(Color("2f2750"), minf(1.0, i / 4.5))
		Kit.put(self, Kit.lathe([[HOLE_R - 0.12, 0.1 - i * 0.95], [HOLE_R - 0.12, -0.85 - i * 0.95]], 48), HOLE, Kit.paint(tone, 1, tone.darkened(0.3), 1.5, 0.12))
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("201a3a")
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	Kit.put(self, Kit.lathe([[HOLE_R, -6.5], [0.0, -6.5]], 32), HOLE, dark)
	for i in 14: # ふちの石
		var tone := PALE.lightened(0.04 * (i % 3)) if i % 2 == 0 else PALE.darkened(0.05)
		Kit.put(self, Kit.wedge(HOLE_R - 0.16, HOLE_R + 0.42, TAU / 14.0 - 0.035, 0.36, 0.08), HOLE + Vector3(0, 0.14, 0), Kit.paint(tone), Vector3(-90, 360.0 / 14.0 * i, 0))
	for i in 24: # 壁に沿って下りる段。深いほど暗い
		var deep := minf(1.0, i / 15.0)
		var tone := Color("e2d3ba").lerp(Color("5a4a78"), deep)
		Kit.put(self, Kit.wedge(1.15, HOLE_R - 0.1, 0.33, 0.42, 0.04), HOLE + Vector3(0, -0.2 - i * 0.24, 0), Kit.paint(tone), Vector3(-90, 200.0 - i * 16.0, 0))
	var glow := OmniLight3D.new() # 下から漏れる、迷宮の青い光
	glow.position = HOLE + Vector3(0, -3.4, 0)
	glow.light_color = Color("7f8cff")
	glow.light_energy = 2.4
	glow.omni_range = 5.0
	add_child(glow)
	var lantern := OmniLight3D.new()
	lantern.position = HOLE + Vector3(-1.5, -1.3, -1.2)
	lantern.light_color = Color("ffb765")
	lantern.light_energy = 1.5
	lantern.omni_range = 2.6
	add_child(lantern)
	Kit.put(self, Kit.ball(0.13), HOLE + Vector3(-1.75, -1.2, -1.1), Kit.paint(Color("ffdf94"), 0, Color.WHITE, 1.0, 0.0, 1.6))


func _make_stairs() -> void:
	var run := (STAIR_FROM - STAIR_TO) / STEPS
	for i in STEPS:
		var top := UPPER * (i + 1) / STEPS
		Kit.put(self, Kit.block(Vector3(STAIR_WIDE, top + 0.4, run + 0.1), 0.05), Vector3(STAIR_X, top / 2.0 - 0.2, STAIR_FROM - run * (i + 0.5)), Kit.paint(PALE.lightened(0.05) if i % 2 == 0 else PALE))
	for s: float in [-1.0, 1.0]: # 手すりの低い壁。段々に上がる
		for i in 3:
			var z := STAIR_FROM + 0.1 - (i + 0.5) * 1.18
			var tall := 0.75 + UPPER * (i + 0.8) / 3.0
			Kit.put(self, Kit.block(Vector3(0.42, tall, 1.22), 0.09), Vector3(STAIR_X + s * (STAIR_WIDE / 2.0 + 0.2), tall / 2.0, z), Kit.paint(Color("dcccb0")))
			Kit.put(self, Kit.block(Vector3(0.56, 0.14, 1.14), 0.06), Vector3(STAIR_X + s * (STAIR_WIDE / 2.0 + 0.2), tall, z), Kit.paint(PALE.lightened(0.25)))
	# 高い通りと、その前の壁
	for one: Array in [[-13.0, STAIR_X - 1.95], [STAIR_X + 1.95, 18.0]]:
		var wide: float = one[1] - one[0]
		var middle: float = (one[0] + one[1]) / 2.0
		Kit.put(self, Kit.block(Vector3(wide, UPPER, 3.2), 0.1), Vector3(middle, UPPER / 2.0 - 0.02, -6.9), Kit.paint(Color("d6c5a6"), 1, Color("b9a585"), 1.2, 0.08))
		Kit.put(self, Kit.block(Vector3(wide, 0.2, 0.5), 0.08), Vector3(middle, UPPER + 0.06, -5.4), Kit.paint(PALE.lightened(0.25)))
	Kit.put(self, Kit.block(Vector3(70, 0.4, 18), 0.05), Vector3(2, UPPER - 0.2, -16.3), _paint_stone())


func _make_bakery() -> void:
	var n := Kit.house(self, Vector3(-5.2, 0, 0.1), 26, 4.3, 2.75, 3.6, Color("f7e3bd"), Color("e07a5a"), 1.55)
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
		_smoke.append(one)


## 階段の上に続く、奥の街並み
func _make_upper_street() -> void:
	var u := UPPER
	var a := Kit.house(self, Vector3(-4.0, u, -9.3), 8, 3.6, 2.6, 3.0, Color("efd9c4"), Color("6fa08f"), 1.4)
	Kit.window(a, Vector3(-0.8, 1.4, 0.03), 0.65, 0.8, true)
	Kit.window(a, Vector3(0.0, 2.75, 0.03), 0.6, 0.7)
	Kit.door(a, Vector3(0.8, 0, 0.02), Color("7f9f7a"))
	var b := Kit.house(self, Vector3(6.6, u, -9.0), -14, 3.4, 2.5, 3.0, Color("f3e2c6"), Color("8c86c4"), 1.35)
	Kit.window(b, Vector3(0.75, 1.35, 0.03), 0.65, 0.8, true)
	Kit.window(b, Vector3(0.0, 2.65, 0.03), 0.6, 0.7)
	Kit.door(b, Vector3(-0.8, 0, 0.02), Color("b06a5c"))
	var c := Kit.house(self, Vector3(1.0, u, -14.6), 0, 3.4, 3.3, 3.0, Color("f0d2bd"), Color("e6b25a"), 1.4)
	Kit.window(c, Vector3(-0.7, 1.7, 0.03), 0.65, 0.8, true)
	Kit.window(c, Vector3(0.7, 1.7, 0.03), 0.65, 0.8, true)
	Kit.window(c, Vector3(0.0, 3.3, 0.03), 0.6, 0.7)
	for one: Array in [[-9.0, -13.0, 12, "e8dcc8", "d98c74"], [11.6, -13.4, -10, "e6dccb", "7fa9c4"], [-4.6, -18.5, 6, "e9d6c6", "9a92c8"], [6.4, -19.0, -6, "efe0c8", "7fb09a"], [13.5, -20.0, 0, "e8dcc8", "d9a066"]]:
		var h := Kit.house(self, Vector3(one[0], u, one[1]), one[2], 3.6, 3.0, 3.0, Color(one[3]), Color(one[4]), 1.5)
		Kit.window(h, Vector3(-0.7, 1.5, 0.03), 0.65, 0.8)
		Kit.window(h, Vector3(0.7, 1.5, 0.03), 0.65, 0.8)
	for one: Array in [[-7.5, -27.0, 1.2, 1.6, "7d9fc6"], [5.0, -31.0, 1.4, 2.4, "c78f8a"], [14.0, -29.0, 1.1, 1.8, "88b0a0"], [-16.0, -32.0, 1.3, 2.4, "b79ac8"], [-1.0, -36.0, 1.2, 3.0, "e0b26a"], [22.0, -34.0, 1.3, 2.4, "7d9fc6"]]: # 遠くの塔
		var r: float = one[2]
		var tall: float = one[3]
		Kit.put(self, Kit.lathe([[r, 0.0], [r * 0.9, tall], [r * 1.12, tall + 0.1], [r * 1.12, tall + 0.4]], 24), Vector3(one[0], u, one[1]), Kit.paint(Color("ecdcc6")))
		Kit.put(self, Kit.lathe([[r * 1.35, tall + 0.35], [r * 0.6, tall + 2.2], [0.0, tall + 4.4]], 24), Vector3(one[0], u, one[1]), Kit.paint(Color(one[4])))
	for one: Array in [[-6.6, -7.6, 1.0, 0], [4.3, -11.6, 1.1, 0], [-1.6, -11.8, 0.95, 1], [9.4, -8.0, 1.1, 1], [-8.6, -9.4, 1.2, 1], [-1.5, -16.5, 1.3, 0], [9.0, -16.0, 1.4, 0], [-11.5, -17.0, 1.6, 0], [16.0, -14.0, 1.6, 0]]:
		Kit.tree(self, Vector3(one[0], u, one[1]), one[2], one[3], [Color("86b873"), Color("74a981"), Color("9cbf72")][int(absf(one[0])) % 3])
	for i in 9: # 遠くの丘と雲
		Kit.put(self, Kit.ball(9.0), Vector3(-44 + i * 11.0, -5.6, -46 - i % 3 * 5), Kit.paint([Color("a9cba0"), Color("9cc3ac"), Color("bcd3a0")][i % 3]), Vector3.ZERO, Vector3(1.3, 1.0 + 0.16 * (i * 5 % 3), 0.5))
	for i in 7:
		for k in 4:
			var cloud := Kit.put(self, Kit.ball(2.0), Vector3(-42 + i * 14.0 + k * 2.2, 6.6 + i * 7 % 3 + (0.8 if k in [1, 2] else 0.0), -62), Kit.paint(Color("fffaf2"), 0, Color.WHITE, 1.0, 0.0, 0.35), Vector3.ZERO, Vector3(1.0, 0.75 + 0.2 * (k % 2), 0.6))
			cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 22: # 壁のつた
		var x := [-3.6, -2.9, 5.2, 7.6, 9.8][i % 5] as float
		Kit.put(self, Kit.ball(0.2), Vector3(x + sin(i * 2.1) * 0.5, UPPER - 0.05 - (i / 5) * 0.27, -5.26), Kit.paint(Color("8dba76") if i % 2 else Color("78aa70")), Vector3.ZERO, Vector3(1.15, 0.9, 0.6))
	_laundry(Vector3(-2.3, u + 2.5, -8.4), Vector3(5.0, u + 2.5, -8.6))


## 建物の間の洗濯物
func _laundry(from: Vector3, to: Vector3) -> void:
	var line := []
	for i in 13:
		var t := i / 12.0
		line.append(from.lerp(to, t) - Vector3(0, sin(t * PI) * 0.4, 0))
	for i in 12:
		var a: Vector3 = line[i]
		var b: Vector3 = line[i + 1]
		var rope := Kit.put(self, Kit.block(Vector3(a.distance_to(b) + 0.02, 0.035, 0.035), 0.01), (a + b) / 2.0, Kit.paint(Color("8a7a68")))
		rope.rotation.z = atan2(b.y - a.y, b.x - a.x)
	for i in 6:
		var p: Vector3 = line[2 + int(i * 1.7)]
		var shirt := PackedVector2Array([Vector2(-0.3, 0), Vector2(-0.52, -0.2), Vector2(-0.4, -0.36), Vector2(-0.28, -0.26), Vector2(-0.3, -0.85), Vector2(0.3, -0.85), Vector2(0.28, -0.26), Vector2(0.4, -0.36), Vector2(0.52, -0.2), Vector2(0.3, 0)])
		var sheet := Kit.rounded(0.72, 0.85, 0.05)
		if i % 2:
			for k in sheet.size():
				sheet[k].y -= 0.43
		_cloths.append(Kit.put(self, Kit.extrude(sheet if i % 2 else shirt, 0.05, 0.02), p, Kit.paint([Color("fff6e6"), Color("f2b6a0"), Color("a9cbe0"), Color("f7dc9a"), Color("c4b4de"), Color("b5d3a8")][i])))


func _make_things() -> void:
	Kit.lamp(self, Vector3(-1.7, 0, -3.8))
	Kit.barrel(self, Vector3(4.05, 0, -4.7))
	Kit.barrel(self, Vector3(4.75, 0, -4.35))
	Kit.crate(self, Vector3(4.3, 0, -3.6), 14, Color("ee9a4d"))
	for one: Array in [[-0.65, -4.4, 1.15, "f0a0a8"], [-2.5, -4.7, 1.0, "ffd98a"], [-7.9, 2.6, 1.1, "f6f0e6"], [-3.1, 2.35, 0.95, "c4a4de"]]:
		Kit.pot(self, Vector3(one[0], 0, one[1]), one[2], Color(one[3]))
	Kit.tree(self, Vector3(6.9, 0, -3.6), 1.15, 1, Color("7db07c"))
	Kit.tree(self, Vector3(8.6, 0, -2.0), 1.3, 0)
	Kit.tree(self, Vector3(-9.4, 0, 2.4), 1.35, 0, Color("8fbd74"))
	# 花壇
	Kit.put(self, Kit.lathe([[1.15, 0.0], [1.2, 0.34], [1.0, 0.36], [0.98, 0.2], [0.0, 0.26]], 30), Vector3(6.2, 0, -0.9), Kit.paint(PALE))
	for i in 16:
		var p := Vector3(6.2, 0.38, -0.9) + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * sqrt(i / 16.0) * 0.85
		Kit.put(self, Kit.ball(0.2), p, Kit.paint(Color("83b26c")))
		Kit.put(self, Kit.ball(0.1), p + Vector3(0, 0.2, 0.05), Kit.paint([Color("f0a0a8"), Color("fff6e6"), Color("ffd98a"), Color("c4a4de")][i % 4]))
	# ひもに並ぶ旗
	for one: Array in [[Vector3(-3.2, 4.5, -1.2), Vector3(4.0, 4.6, -5.4)]]:
		for i in 15:
			var t := (i + 0.5) / 15.0
			var p: Vector3 = one[0].lerp(one[1], t) - Vector3(0, sin(t * PI) * 0.7, 0)
			_cloths.append(Kit.put(self, Kit.extrude(PackedVector2Array([Vector2(-0.17, 0), Vector2(0.0, -0.4), Vector2(0.17, 0)]), 0.04, 0.012), p, Kit.paint([Color("ef8f6f"), Color("ffe3a0"), Color("8fc0b0"), Color("fff6e6"), Color("b0a0d8")][i % 5]), Vector3(0, 30, 0)))
			var next: Vector3 = one[0].lerp(one[1], t + 1.0 / 15.0) - Vector3(0, sin(minf(1.0, t + 1.0 / 15.0) * PI) * 0.7, 0)
			if i < 14:
				var rope := Kit.put(self, Kit.block(Vector3(0.03, 0.03, p.distance_to(next) + 0.02), 0.01), (p + next) / 2.0, Kit.paint(Color("8a7a68")))
				rope.look_at_from_position((p + next) / 2.0, next)


func _add(who: String, at: Vector3, way: Vector2) -> Doll:
	var one := Doll.new()
	add_child(one)
	one.position = at
	one.way = way
	one.setup(who)
	return one


func _make_people() -> void:
	hero = _add("hero", Vector3(-1.2, 0, 3.9), Vector2(0.6, 1))
	_add("baker", Vector3(-5.05, 0, 1.75), Vector2(0.3, 1))
	# 穴に並ぶ3人
	_add("violet", Vector3(-1.45, 0, 1.75), Vector2(1, 0.25))
	_add("green", Vector3(-2.35, 0, 2.15), Vector2(1, -0.1))
	_add("blue", Vector3(-3.2, 0, 2.7), Vector2(0.4, 1))


# ---- 動きを試す ----

## X=槌を振る、スペース=跳ぶ、Z=やられる、C=喜ぶ
func _unhandled_input(event: InputEvent) -> void:
	for one: Array in [[&"melee", &"swing", "hammer"], [&"jump", &"jump", ""], [&"magic1", &"hurt", ""], [&"magic2", &"cheer", "cup"]]:
		if event.is_action_pressed(one[0]) and hero.move == &"":
			hero.hold(one[2])
			hero.play(one[1])


# ---- 歩く ----

func _process(delta: float) -> void:
	_clock += delta
	for i in _smoke.size():
		var t := fposmod(_clock * 0.13 + i / 6.0, 1.0)
		_smoke[i].position = Vector3(1.15 + sin(t * 5.0 + i) * 0.22 * t + t * 0.7, 5.35 + t * 2.4, -1.7)
		_smoke[i].scale = Vector3.ONE * (0.55 + t * 1.5)
		_smoke[i].transparency = smoothstep(0.35, 1.0, t)
	for i in _cloths.size():
		_cloths[i].rotation.x = sin(_clock * 1.7 + i * 0.8) * 0.13
	var move := Input.get_vector(&"left", &"right", &"up", &"down")
	hero.speed = move.length()
	if hero.speed > 0.1:
		walk(move * WALK * delta)
		hero.way = move
		hero.look()
	_seen = _seen.lerp(hero.position, 1.0 - exp(-delta * 4.0))
	_place_camera()


## 縦と横を別々に動かし、丸い物には沿ってすべるので、ぶつかっても引っかからない
func walk(step: Vector2) -> void:
	for one: Vector3 in [Vector3(step.x, 0, 0), Vector3(0, 0, step.y)]:
		var next := _slide(hero.position + one)
		if can_stand(next):
			hero.position = next
	hero.position.y = height_at(hero.position)


## 丸い物の中に入っていたら、ふちまで押し出す
func _slide(p: Vector3) -> Vector3:
	var rounds := [[HOLE.x, HOLE.z, HOLE_R + 0.62]]
	if p.y < 0.5:
		rounds.append_array(BLOCKS)
	for one: Array in rounds:
		var away := Vector2(p.x - one[0], p.z - one[1])
		if away.length() < one[2] + 0.01:
			away = away.normalized() * (one[2] + 0.02)
			p = Vector3(one[0] + away.x, p.y, one[1] + away.y)
	return p


func height_at(p: Vector3) -> float:
	return UPPER * clampf((STAIR_FROM - p.z) / (STAIR_FROM - STAIR_TO), 0.0, 1.0) if absf(p.x - STAIR_X) < STAIR_WIDE / 2.0 or p.z < STAIR_TO else 0.0


func can_stand(p: Vector3) -> bool:
	if p.x < -8.5 or p.x > 9.0 or p.z > 8.0 or p.z < -8.3:
		return false
	if Vector2(p.x - HOLE.x, p.z - HOLE.z).length() < HOLE_R + 0.6:
		return false
	if p.z < STAIR_FROM - 0.9 and p.z > STAIR_TO and absf(p.x - STAIR_X) > STAIR_WIDE / 2.0 - 0.3:
		return false
	for one: Array in BLOCKS:
		if p.y < 0.5 and Vector2(p.x - one[0], p.z - one[1]).length() < one[2]:
			return false
	return true


func _place_camera() -> void:
	var aim := Vector3(clampf(_seen.x * 0.75 + 1.3, -4.0, 5.0), 3.3 + _seen.y * 0.8, clampf(_seen.z - 4.2, -8.5, 2.0))
	camera.position = aim + Vector3(0, 5.7, 16.6)
	camera.look_at(aim)
