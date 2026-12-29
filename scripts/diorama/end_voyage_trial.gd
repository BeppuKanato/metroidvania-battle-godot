class_name EndVoyageTrial
extends EndTrial
## 見た目の確認用。「資産」のED（街の人を助けてきた場合）。船長に誘われて、大きな船で街を出る。
## 港いっぱいの見送り、灯台の光。夜の海をこえて、朝日と、まだ知らない島が見えてくる。音は tools/make_end_voyage_sound.py。

const STOP := 3.4
const TALK := 4.0
const ASK_AT := 5.8
const PICK_AT := 7.3
const YES := 8.2
const BOARD := 9.3           ## 渡り板をのぼる
const SAIL := 11.6           ## 帆がひらく
const HORN := 12.8
const CAST := 13.4           ## 船が動きだす
const STERN := 17.6          ## 船の上から、街をふり返る
const BEAM := 21.0           ## 灯台の光が、船を照らす
const NIGHT := 24.6          ## 星の海
const DAWN := 28.6           ## 朝日
const ISLES := 31.0
const V_END := 39.5
const DECK := 1.5            ## 甲板の高さ
const SHIP_Z := -2.6
const FOLK := [["f2b84a", "", "", "f4b8a8", "cat", 0.86], ["7fb8e0", "", "", "b9d98a", "bunny", 0.86], ["8f7fb8", "hood", "b8a8d8", "f6d9c0", "round", 1.0], ["4f78a8", "cap", "f2ead8", "e8a45c", "bear", 1.18], ["eeb06a", "chef", "", "f7f3ea", "round", 1.2], ["b797d6", "straw", "8f6fbe", "f6d9c0", "bear", 1.12], ["8cbf7c", "hood", "67a066", "8fd0dc", "drop", 1.05], ["e58f86", "", "", "f3d274", "horn", 1.05], ["7a8fb0", "helm", "f0cf7a", "f2a0b4", "round", 1.12], ["f0a0a8", "ears", "e07f94", "86c9a0", "round", 0.98]]

var captain: Doll
var ship := Node3D.new()
var _sails: Array[Node3D] = []
var _folk2: Array[Doll] = []
var _ribbons: Array[MeshInstance3D] = []
var _knots: Array[MeshInstance3D] = []
var _glints: Array[MeshInstance3D] = []
var _stars: Array[MeshInstance3D] = []
var _wake: Array[MeshInstance3D] = []
var _hubs: Array[Node3D] = []
var _beam_paint: ShaderMaterial
var _isles := Node3D.new()
var _port := Node3D.new()
var _sun_ball: MeshInstance3D
var _env: Environment
var _sky: ProceduralSkyMaterial
var _light: DirectionalLight3D
var _birds: Array[Node3D] = []
var _flare: MeshInstance3D
var _lamps: Array[OmniLight3D] = []


func _ready() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_4X
	Kit.night = 1.0
	add_child(_port)
	add_child(ship)
	add_child(_isles)
	_make_port()
	_make_ship()
	_make_isles()
	_make_air()
	_hero()
	me.hold("sack")
	captain = _doll({ cloth = "3f5f94", hat = "helm", tint = "f0cf7a", extra = "", skin = "d9b48a", head = "bear", eyes = "smile" }, 1.38)
	captain._hat.visible = false
	var hat := Node3D.new() # 船長の帽子
	captain._head.add_child(hat)
	hat.rotation_degrees.x = -8
	Kit.put(hat, Kit.lathe([[0.3, 0.12], [0.31, 0.2], [0.42, 0.34], [0.36, 0.42], [0.0, 0.44]], 30), Vector3.ZERO, Kit.paint(Color("fffaf0")))
	Kit.put(hat, Kit.lathe([[0.31, 0.11], [0.32, 0.21]], 30), Vector3.ZERO, Kit.paint(Color("2f4a7a")))
	Kit.put(hat, Kit.ball(1.0), Vector3(0, 0.12, 0.28), Kit.paint(Color("2f3a5a")), Vector3.ZERO, Vector3(0.22, 0.03, 0.14))
	Kit.put(hat, Kit.ball(0.06), Vector3(0, 0.27, 0.37), Kit.paint(Color("f6c945"), 0, Color.WHITE, 1.0, 0.0, 0.3))
	Kit.put(captain._head, Kit.ball(1.0), Vector3(0, -0.17, 0.2), Kit.paint(Color("fffaf0")), Vector3.ZERO, Vector3(0.2, 0.12, 0.12)) # ひげ
	for one: Array in FOLK:
		var look := { cloth = one[0], hat = one[1], extra = "apron" if one[1] == "chef" else "", skin = one[3], head = one[4], eyes = "smile" }
		if one[2] != "":
			look.tint = one[2]
		_folk2.append(_doll(look, one[5]))
	_confetti()
	for i in 126: # 紙テープ。船と岸をつなぐ
		_ribbons.append(_bit(Kit.block(Vector3(0.46, 0.05, 0.012), 0.004), [Color("ff8fa0"), Color("ffd26a"), Color("8fd8c8"), Color("fff3d0"), Color("a8b8ff"), Color("ffb078"), Color("d8a8f0")][i / 18], 0.8))
	for i in 150:
		_glints.append(_bit(Kit.block(Vector3(0.6, 0.012, 0.05), 0.004), Color("ffe0a8"), 1.0))
	for i in 170:
		_stars.append(_bit(Kit.ball(0.16), Color("fff6dc"), 1.8))
	for i in 34:
		_wake.append(_bit(Kit.ball(0.3), Color("e8f4ff"), 0.35))
	_begin([[TALK, YES + 0.2, over(captain, 1.62, 215.0), ["それだけあれば、どこへでも行けるよ。", "乗っていくかい？"]],
		[CAST + 0.5, CAST + 2.0, over(_folk2[2], 1.55, -20.0), ["いってらっしゃい！"]], [CAST + 1.2, CAST + 2.9, over(_folk2[7], 1.6, 60.0), ["また帰っておいで！"]],
		[ISLES + 1.0, V_END - 2.6, over(captain, 1.6, 60.0), ["さあ、どこへ行く？"]]], 999.0, 999.0, ["乗る", "また今度"], ASK_AT, PICK_AT, YES)


func _make_port() -> void:
	var bits := Node3D.new()
	Kit.put(bits, Kit.block(Vector3(40, 3.0, 12), 0.1), Vector3(-26.6, -1.5, 3.4), Kit.paint(Color("86a878"), 4, Color("6f9468")))
	Kit.put(bits, Kit.block(Vector3(16, 0.1, 2.4), 0.04), Vector3(-14.0, 0.0, 1.4), Kit.paint(Color("d8c4a4"), 1, Color("a89880"), 1.3, 0.1))
	var wood := Kit.paint(Color("a07a58"), 0, Color.WHITE, 1.0, 0.2)
	for i in 38: # 桟橋
		Kit.put(bits, Kit.block(Vector3(0.36, 0.12, 2.9), 0.03), Vector3(-7.0 + i * 0.39, 0.02, 1.3), wood)
	for i in 8:
		Kit.put(bits, Kit.lathe([[0.0, -2.0], [0.14, -2.0], [0.14, 0.36], [0.0, 0.4]], 12), Vector3(-6.4 + i * 1.95, 0, -0.12), Kit.paint(Color("7a5a44")))
	for i in 4:
		Kit.put(bits, Kit.block(Vector3(0.12, 2.5, 0.12), 0.03), Vector3(-6.6 + i * 4.6, 1.2, 2.65), Kit.paint(Color("7a5a44")))
		Kit.put(bits, Kit.ball(0.19), Vector3(-6.6 + i * 4.6, 2.5, 2.65), Kit.paint(Color("ffb454"), 0, Color.WHITE, 1.0, 0.0, 1.7))
	Kit.barrel(bits, Vector3(-7.6, 0.02, 0.0))
	Kit.barrel(bits, Vector3(-8.3, 0.02, 0.2))
	Kit.crate(bits, Vector3(6.9, 0.08, 2.0), 20, Color("e0a35c"))
	var faces := [Color("f6e2c0"), Color("f2cdb0"), Color("e6dcc8"), Color("f0d8a8")]
	var roofs := [Color("5f8fc0"), Color("d8705a"), Color("7fae78"), Color("c8688a")]
	for i in 7:
		var home := Kit.house(bits, Vector3(-11.0 - i * 3.7, 0.0 if i < 4 else 0.0, -1.0 + 0.4 * (i % 3)), 18 - i * 2, 2.9, 2.2, 2.6, faces[i % 4], roofs[(i * 3) % 4], 1.4)
		Kit.door(home, Vector3(-0.55, 0, 0.0), Color("9a6a48"))
		Kit.window(home, Vector3(0.7, 1.2, 0.05), 0.7, 0.8, true)
	Kit.lamp(bits, Vector3(-9.2, 0, 0.0))
	# 丘と王城
	Kit.put(bits, Kit.ball(1.0), Vector3(-30, -3, -16), Kit.paint(Color("6f9468"), 4, Color("5a7a58")), Vector3.ZERO, Vector3(20, 9.5, 12))
	for one: Array in [[0, 0, 1.6, 6.5], [-3.2, 0.6, 1.2, 4.8], [3.2, 0.6, 1.2, 4.8], [-1.6, -1.5, 1.0, 7.6], [1.8, -1.5, 1.0, 8.4]]:
		var at := Vector3(-28 + one[0], 5.6, -15 + one[1])
		Kit.put(bits, Kit.lathe([[one[2], 0.0], [one[2], one[3]], [one[2] * 1.2, one[3] + 0.15]], 20), at, Kit.paint(Color("f0e0c8")))
		Kit.put(bits, Kit.lathe([[one[2] * 1.3, one[3]], [one[2] * 0.9, one[3] + one[2]], [0.0, one[3] + one[2] * 2.2]], 20), at, Kit.paint(Color("c8687c")))
		Kit.put(bits, Kit.ball(0.26), at + Vector3(0, one[3] * 0.65, one[2]), Kit.paint(Color("ffd890"), 0, Color.WHITE, 1.0, 0.0, 1.8))
	# 灯台
	var t := Vector3(-13.5, 0.2, -17)
	Kit.put(bits, Kit.lathe([[4.6, -1.6], [3.4, 0.2], [0.0, 0.7]], 18), t, Kit.paint(Color("6f8a6c")))
	for i in 6:
		var a := 1.45 - i * 0.11
		Kit.put(bits, Kit.lathe([[a, i * 1.15], [a - 0.11, (i + 1) * 1.15]], 24), t, Kit.paint([Color("f4ecdc"), Color("d8604c")][i % 2]))
	Kit.put(bits, Kit.lathe([[0.0, 6.9], [1.25, 6.9], [1.25, 7.15], [0.0, 7.15]], 24), t, Kit.paint(Color("5a5470")))
	Kit.put(bits, Kit.lathe([[0.0, 8.4], [1.0, 8.4], [0.3, 9.2], [0.0, 9.6]], 24), t, Kit.paint(Color("c8504a")))
	Kit.put(bits, Kit.ball(0.7), t + Vector3(0, 7.8, 0), Kit.paint(Color("ffe9a8"), 0, Color.WHITE, 1.0, 0.0, 2.6))
	Kit.bake(bits, _port)
	for x: float in [-9.2, -2.0, 2.6, 7.2]:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(x, 2.3, 3.0)
		lamp.light_color = Color("ffc070")
		lamp.light_energy = 1.2
		lamp.omni_range = 5.5
		_port.add_child(lamp)
		_lamps.append(lamp)
	_beam_paint = ShaderMaterial.new()
	var code := Shader.new()
	code.code = "shader_type spatial;\nrender_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;\nuniform float power = 0.36;\nvarying float far;\nvoid vertex() { far = clamp(VERTEX.x / 60.0, 0.0, 1.0); }\nvoid fragment() { float rim = pow(max(abs(dot(NORMAL, VIEW)), 0.001), 1.4); ALBEDO = vec3(1.0, 0.9, 0.62); ALPHA = power * rim * pow(max(1.0 - far, 0.001), 1.2); }"
	_beam_paint.shader = code
	var hub := Node3D.new()
	hub.position = t + Vector3(0, 7.8, 0)
	_port.add_child(hub)
	_hubs.append(hub)
	for s: float in [0.0, PI]:
		var cone := CylinderMesh.new()
		cone.top_radius = 5.0
		cone.bottom_radius = 0.42
		cone.height = 60.0
		cone.cap_top = false
		cone.cap_bottom = false
		var st := SurfaceTool.new()
		st.append_from(cone, 0, Transform3D(Basis(Vector3(0, 0, 1), -PI / 2.0), Vector3(30, 0, 0)))
		var one := Kit.put(hub, st.commit(), Vector3.ZERO, _beam_paint, Vector3(0, rad_to_deg(s), 0))
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## 大きな帆船。船の真ん中の水面が原点。へさきは +x
func _make_ship() -> void:
	var bits := Node3D.new()
	var hull := Kit.paint(Color("a8683f"), 2, Color("8f5636"), 2.0, 0.12)
	Kit.put(bits, Kit.extrude(PackedVector2Array([Vector2(-5.2, 2.6), Vector2(-4.7, 0.3), Vector2(-3.9, -0.5), Vector2(3.6, -0.5), Vector2(4.9, 0.6), Vector2(5.9, 2.3), Vector2(3.6, DECK), Vector2(-3.2, DECK), Vector2(-3.4, 2.5)]), 2.6, 0.3), Vector3(0, 0, -1.3), hull)
	for z: float in [-1.42, 1.42]: # 白い帯と、丸窓
		Kit.put(bits, Kit.block(Vector3(8.6, 0.2, 0.08), 0.03), Vector3(-0.2, 1.12, z), Kit.paint(Color("fff3dc")))
		for i in 7:
			Kit.put(bits, Kit.lathe([[0.0, -0.05], [0.2, -0.05], [0.2, 0.05], [0.0, 0.05]], 18), Vector3(-3.3 + i * 1.05, 0.52, z), Kit.paint(Color("f0cf7a")), Vector3(90, 0, 0))
			Kit.put(bits, Kit.lathe([[0.0, -0.06], [0.13, -0.06], [0.13, 0.06], [0.0, 0.06]], 18), Vector3(-3.3 + i * 1.05, 0.52, z), Kit.paint(Color("ffe0a0"), 0, Color.WHITE, 1.0, 0.0, 0.9), Vector3(90, 0, 0))
	Kit.put(bits, Kit.block(Vector3(8.0, 0.1, 2.5), 0.03), Vector3(0.1, DECK, 0), Kit.paint(Color("e0b888"), 2, Color("c89c70"), 2.0))
	# 船尾の一段高い所。とも綱と手すり
	Kit.put(bits, Kit.block(Vector3(1.9, 0.12, 2.6), 0.03), Vector3(-4.25, 2.55, 0), Kit.paint(Color("e0b888")))
	for one: Array in [[-3.4, 3.8, DECK]]:
		for z: float in [-1.32, 1.32]:
			for i in 9:
				var x := lerpf(one[0] + 0.2, one[1], i / 8.0)
				if z > 0.0 and i in [4, 5]: # 乗り口
					continue
				Kit.put(bits, Kit.block(Vector3(0.1, 0.5, 0.1), 0.03), Vector3(x, one[2] + 0.26, z), Kit.paint(Color("fff3dc")))
			for part: Array in ([[-3.2, -0.2], [1.7, 3.8]] if z > 0.0 else [[-3.2, 3.8]]):
				Kit.put(bits, Kit.block(Vector3(part[1] - part[0], 0.1, 0.13), 0.03), Vector3((part[0] + part[1]) / 2.0, one[2] + 0.54, z), Kit.paint(Color("d8604c")))
	for i in 5:
		Kit.put(bits, Kit.block(Vector3(0.1, 0.5, 0.1), 0.03), Vector3(-5.1, 2.85, -1.2 + i * 0.6), Kit.paint(Color("fff3dc")))
	Kit.put(bits, Kit.block(Vector3(0.13, 0.1, 2.6), 0.03), Vector3(-5.1, 3.13, 0), Kit.paint(Color("d8604c")))
	# 舵輪
	Kit.put(bits, Kit.block(Vector3(0.2, 0.7, 0.2), 0.05), Vector3(-3.75, 2.9, 0), Kit.paint(Color("8a5f42")))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.26
	ring.outer_radius = 0.34
	Kit.put(bits, ring, Vector3(-3.6, 3.35, 0), Kit.paint(Color("c08b5c")), Vector3(0, 0, 90))
	for i in 4:
		Kit.put(bits, Kit.block(Vector3(0.05, 0.86, 0.05), 0.02), Vector3(-3.6, 3.35, 0), Kit.paint(Color("c08b5c")), Vector3(i * 45, 0, 0))
	# へさきの飾りと灯り
	Kit.put(bits, Kit.lathe([[0.1, 0.0], [0.05, 1.9], [0.0, 1.95]], 12), Vector3(5.3, 2.1, 0), Kit.paint(Color("8a5f42")), Vector3(0, 0, -62))
	Kit.put(bits, Kit.ball(0.2), Vector3(-5.25, 3.5, 0), Kit.paint(Color("ffb454"), 0, Color.WHITE, 1.0, 0.0, 1.9))
	for one: Array in [[1.9, 7.4, 2.25], [-1.6, 8.2, 2.7]]: # マスト。帆は、人の頭より高く
		Kit.put(bits, Kit.lathe([[0.13, DECK], [0.08, one[1]], [0.0, one[1] + 0.05]], 14), Vector3(one[0], 0, 0), Kit.paint(Color("8a5f42")))
		Kit.put(bits, Kit.ball(0.12), Vector3(one[0], one[1] + 0.05, 0), Kit.paint(Color("f6c945")))
		for y: float in [one[1] - 0.5, one[1] - 0.55 - one[2]]:
			Kit.put(bits, Kit.lathe([[0.0, -1.7], [0.06, -1.65], [0.06, 1.65], [0.0, 1.7]], 10), Vector3(one[0], y, 0), Kit.paint(Color("8a5f42")), Vector3(90, 0, 0))
	for i in 12: # 万国旗
		var u := i / 11.0
		Kit.put(bits, Kit.extrude(PackedVector2Array([Vector2(-0.15, 0), Vector2(0.15, 0), Vector2(0, -0.3)]), 0.02, 0.005), Vector3(lerpf(-1.6, 1.9, u), lerpf(8.1, 7.3, u) - 0.5 * sin(u * PI), 0), Kit.paint([Color("f0c24a"), Color("e0604c"), Color("6ea3d6"), Color("8cbf7c")][i % 4]))
	Kit.bake(bits, ship)
	for one: Array in [[1.9, 6.9, 2.25], [-1.6, 7.7, 2.7]]: # 風をはらんだ帆
		var pivot := Node3D.new()
		pivot.position = Vector3(one[0], one[1], 0)
		ship.add_child(pivot)
		for k in 6:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for a in 6:
				for b in 4:
					for corner: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
						var y: float = (k + (b + corner[1]) / 4.0) / 6.0
						var z: float = (a + corner[0]) / 6.0
						st.set_smooth_group(0)
						st.add_vertex(Vector3(0.75 * sin(y * PI) * sin(z * PI) + 0.12, -y * one[2], (z - 0.5) * 3.2))
			st.generate_normals()
			var cloth := StandardMaterial3D.new()
			cloth.albedo_color = Color("fff3dc") if k % 2 == 0 else Color("ef8f7f")
			cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
			cloth.roughness = 1.0
			cloth.emission_enabled = true
			cloth.emission = cloth.albedo_color
			cloth.emission_energy_multiplier = 0.10
			Kit.put(pivot, st.commit(), Vector3.ZERO, cloth)
		_sails.append(pivot)
	for x: float in [-3.6, 2.6]:
		var glow := OmniLight3D.new()
		glow.position = Vector3(x, 3.6, 1.4)
		glow.light_color = Color("ffc484")
		glow.light_energy = 1.3
		glow.omni_range = 5.5
		ship.add_child(glow)
		_lamps.append(glow)


## 朝日の向こうに見えてくる、まだ知らない島
func _make_isles() -> void:
	var bits := Node3D.new()
	var green := Kit.paint(Color("7fb088"), 4, Color("6a9a78"))
	for one: Array in [[0, 0, 9.0, 5.0], [-17, 9, 5.5, 2.6], [15, 14, 6.0, 3.0], [32, -10, 11.0, 6.5]]:
		Kit.put(bits, Kit.ball(1.0), Vector3(one[1], -1.4, one[0]), green, Vector3.ZERO, Vector3(one[2] * 0.7, one[3] + 1.4, one[2]))
		Kit.put(bits, Kit.ball(1.0), Vector3(one[1] - 1.0, -1.2, one[0]), Kit.paint(Color("f0dcb0")), Vector3.ZERO, Vector3(one[2] * 0.8, 1.0, one[2] * 1.15))
	for i in 7: # 1つ目の島: 水晶の塔
		var h := 3.0 + 2.6 * fposmod(i * 0.618, 1.0)
		Kit.put(bits, Kit.lathe([[0.7, 0.0], [0.9, h * 0.7], [0.0, h + 0.8]], 6), Vector3(-2.0 + 0.6 * (i % 3), 2.6, -4.5 + i * 1.5), Kit.paint([Color("8fd8ff"), Color("c8a8ff"), Color("ffb0d0")][i % 3], 0, Color.WHITE, 1.0, 0.0, 0.8), Vector3(8 * sin(i * 2.0), 0, 6 * cos(i)))
	for i in 5: # 2つ目: 大きなきのこ
		var at := Vector3(8.0 + (i % 2), 0.4, -20.5 + i * 1.8)
		Kit.put(bits, Kit.lathe([[0.4, 0.0], [0.3, 2.4 + i % 3]], 14), at, Kit.paint(Color("fff0d8")))
		Kit.put(bits, Kit.lathe([[0.0, -0.1], [1.7, -0.1], [1.4, 0.7], [0.7, 1.2], [0.0, 1.3]], 22), at + Vector3(0, 2.4 + i % 3, 0), Kit.paint([Color("e8705c"), Color("f0b04a")][i % 2]))
	for i in 9: # 3つ目: 風車の町
		var at := Vector3(12.0 + 1.0 * (i % 2), 1.6 + 0.5 * (i % 3), 10.6 + i * 1.05)
		Kit.put(bits, Kit.extrude(Kit.arch(1.0, 0.8, 0.5), 1.0, 0.04), at, Kit.paint(Color("fbe8c8")), Vector3(0, -90, 0))
		Kit.put(bits, Kit.extrude(Kit.shell(1.0, 0.8, 0.5, 0.16), 1.2, 0.04), at, Kit.paint([Color("6ea3d6"), Color("e0705c"), Color("8cbf7c")][i % 3]), Vector3(0, -90, 0))
	for z: float in [12.5, 17.5]:
		Kit.put(bits, Kit.lathe([[0.7, 0.0], [0.45, 3.2], [0.0, 3.9]], 18), Vector3(12.5, 2.4, z), Kit.paint(Color("fff4e0")))
		for k in 4:
			Kit.put(bits, Kit.block(Vector3(0.08, 2.4, 0.5), 0.02), Vector3(11.8, 5.6, z) + Vector3(0, cos(k * PI / 2.0 + 0.5) * 1.25, sin(k * PI / 2.0 + 0.5) * 1.25), Kit.paint(Color("ef8f7f")), Vector3(rad_to_deg(k * PI / 2.0 + 0.5), 0, 0))
	Kit.bake(bits, _isles)
	_flare = _bit(Kit.ball(0.72), Color("fff0b8"), 3.0)
	_sun_ball = _bit(Kit.ball(9.0), Color("fff0c0"), 2.6)
	for i in 6:
		var bird := Node3D.new()
		add_child(bird)
		for s: float in [-1.0, 1.0]:
			var wing := Node3D.new()
			bird.add_child(wing)
			Kit.put(wing, Kit.block(Vector3(0.14, 0.04, 0.55), 0.02), Vector3(0, 0, s * 0.28), Kit.paint(Color("fffaf0"), 0, Color.WHITE, 1.0, 0.0, 0.3))
		Kit.put(bird, Kit.ball(1.0), Vector3.ZERO, Kit.paint(Color("fffaf0"), 0, Color.WHITE, 1.0, 0.0, 0.3), Vector3.ZERO, Vector3(0.24, 0.09, 0.09))
		_birds.append(bird)


func _make_air() -> void:
	super._make_air()
	for one in get_children():
		if one is WorldEnvironment:
			_env = one.environment
			_sky = _env.sky.sky_material
		elif one is DirectionalLight3D:
			_light = one
	Kit.put(self, Kit.block(Vector3(900, 0.2, 700), 0.01), Vector3(120, -0.95, 0), Kit.paint(Color("3a5a9c"), 4, Color("4f74b4"), 0.35, 0.05, 0.05))


# ---- 動き ----

static func ship_x(time: float) -> float:
	var t := maxf(0.0, time - CAST)
	return 1.4 + 0.42 * t * t if t < 4.0 else 1.4 + 6.72 + 3.36 * (t - 4.0)


## 甲板の上の場所を、世界の場所へ
func _aboard(at: Vector3) -> Vector3:
	return ship.transform * at


func show_at(time: float, delta: float) -> void:
	clock = time
	var rock := 0.35 + 0.65 * go(time, CAST, CAST + 3.0)
	ship.position = Vector3(ship_x(time), 0.10 * sin(time * 1.3) * rock - 0.1, SHIP_Z)
	ship.rotation = Vector3(0.022 * sin(time * 1.0) * rock, 0, 0.022 * sin(time * 1.5 + 1.0) * rock)
	_people(time)
	for one: Doll in [me, captain] + _folk2:
		one._process(delta)
	_hands(time)
	_float(time)
	_weather(time)
	_view(time)
	_end(time)


const GANG := Vector3(0.7, 0, 0)     ## 乗り口（船の上のx）


func _people(time: float) -> void:
	me.visible = true
	me.rotation = Vector3.ZERO
	me.speed = 0.0
	captain.speed = 0.0
	var on_pier := Vector3(-0.9, 0.09, 0.9)
	var gate := Vector3(2.1, 0.09, 0.2)
	if time < BOARD:
		_walk(me, [Vector3(-9.6, 0.05, 1.5), on_pier], time / STOP, 1.3)
		if time >= STOP:
			me.way = Vector2(1, 0.5)
		captain.position = Vector3(1.0, 0.09, 0.75)
		captain.way = Vector2(-1, 0.7)
		_cue(STOP - 0.1, "greet", func() -> void: captain.play(&"hop"))
		_cue(YES + 0.05, "yes", func() -> void: me.play(&"cheer"))
		_cue(YES + 0.25, "yes2", func() -> void: captain.play(&"clap"))
	else:
		var u := (time - BOARD) / 1.5
		var deck := _aboard(Vector3(0.2, DECK + 0.05, 0.6))
		var seat := _aboard(Vector3(-0.9, DECK + 0.05, 0.95))
		if time < SAIL:
			_walk(me, [on_pier, Vector3(1.6, 0.09, 0.4), Vector3(2.1, 1.5, -1.3), deck, seat], u, 1.5)
			_walk(captain, [Vector3(1.0, 0.09, 0.75), Vector3(2.1, 0.09, 0.2), Vector3(2.1, 1.5, -1.3), _aboard(Vector3(-2.2, DECK + 0.05, 0.4)), _aboard(Vector3(-4.2, 2.62, 0.0))], u, 1.5)
		elif time < STERN:
			me.position = seat
			me.way = Vector2(0.1, 1)
			captain.position = _aboard(Vector3(-4.2, 2.62, 0.0))
			captain.way = Vector2(1, 0.6)
			_cue(CAST + 0.4, "bye", func() -> void: me.play(&"cheer"))
			_cue(CAST + 2.2, "bye2", func() -> void: me.play(&"cheer"))
		elif time < NIGHT: # 船尾で、街へ手をふる
			me.position = _aboard(Vector3(-4.6, 2.62, 0.35))
			me.way = Vector2(-1, 0.12)
			captain.position = _aboard(Vector3(-4.75, 2.62, -0.95))
			captain.way = Vector2(-1, 0.5)
			_cue(STERN + 0.5, "wave", func() -> void: me.play(&"cheer"))
			_cue(BEAM + 0.5, "wave2", func() -> void: me.play(&"cheer"))
			if time > BEAM + 2.2:
				me.way = Vector2(-1, 0.12).lerp(Vector2(1, 0.5), go(time, BEAM + 2.4, BEAM + 2.9))
		else: # へさきで、先を見る
			var bow := _aboard(Vector3(3.3, DECK + 0.1, 0.35))
			me.position = bow
			me.way = Vector2(1, 0.25)
			if time < DAWN: # 星を見上げる
				me.way = Vector2(1, 0.8 * sin(time * 0.8))
			captain.position = _aboard(Vector3(2.55, DECK + 0.1, -0.7))
			captain.way = Vector2(1, 0.4)
			_cue(DAWN + 1.0, "sun", func() -> void: me.play(&"hop"))
			_cue(ISLES, "isle", func() -> void: me.play(&"cheer"))
			_cue(V_END - 2.2, "go", func() -> void: me.play(&"raise"))
	if time > STERN:
		me.hold("") if me._tool else null
	_smile(me, time > YES and time < BOARD or time > CAST and time < BEAM or time > DAWN + 1.0)
	for i in _folk2.size():
		var one := _folk2[i]
		var stand := Vector3(-5.4 + i * 1.12, 0.09, 0.75 + 0.75 * (i % 2))
		if i >= 5:
			stand.x += 0.5
		var u2 := (time - YES - 0.5 - 0.13 * i) / 1.9
		one.visible = u2 > 0.0 and time < NIGHT
		_walk(one, [Vector3(-13.0 - 0.8 * i, 0.05, 1.4), stand], u2, 1.6)
		if u2 >= 1.0:
			one.way = Vector2(clampf((ship.position.x - stand.x) * 0.3, -1.0, 1.2), -0.75 if i % 2 else 0.35)
			one.position.y += 0.24 * absf(sin(time * 5.6 + i * 0.9)) * float(time > SAIL)
			for k in 5:
				_cue(SAIL + 0.3 + 1.5 * k + 0.09 * i, "f%d_%d" % [i, k], func() -> void: one.play(&"cheer" if (i + k) % 3 else &"clap"))


func _hands(time: float) -> void:
	if me._tool and time < BOARD:
		pass
	if time > STERN + 1.8 and time < BEAM + 0.4: # 大きく手をふる
		me._right.position = Vector3(-0.42 + 0.2 * sin(time * 9.0), 1.32, 0.1)
	if time > V_END - 2.0:
		me._right.position = Vector3(-0.05, 1.0, 0.62) # 先を指さす


func _float(time: float) -> void:
	var open := go(time, SAIL, SAIL + 0.6)
	for i in _sails.size():
		var u := clampf((time - SAIL - 0.22 * i) / 0.5, 0.0, 1.0)
		var over := 1.0 + 0.12 * sin(u * PI) + 0.02 * sin(time * 2.2 + i)
		_sails[i].scale = Vector3(maxf(0.1, u * over), maxf(0.09, u * over), 1.0)
	_burst(time, YES + 0.1 if time < SAIL else CAST + 0.1, Vector3(-0.2, 1.9, 0.7) if time < SAIL else Vector3(-0.5, 2.2, 0.6), 2.4 if time < SAIL else 5.0)
	for i in _ribbons.size(): # 船と岸の間にのびて、最後に切れて落ちる
		var line := i / 18
		var k := (i % 18 + 0.5) / 18.0
		var a := _aboard(Vector3(-2.8 + line * 1.0, DECK + 0.6, 1.35))
		var b := Vector3(-4.6 + line * 1.35, 1.0, 0.8)
		var shot := clampf((time - CAST + 0.7 - 0.07 * line) / 0.5, 0.0, 1.0)
		var snap := maxf(0.0, time - CAST - 3.1 - 0.12 * line)
		var here := a.lerp(b, k * shot)
		var next := a.lerp(b, (k + 0.02) * shot)
		var sag := 0.9 / (1.0 + 0.10 * a.distance_to(b))
		here.y -= sag * sin(k * PI) * shot + 1.4 * snap * snap
		next.y -= sag * sin((k + 0.02) * PI) * shot + 1.4 * snap * snap
		_ribbons[i].visible = shot > 0.02 and here.y > -0.8 and time < STERN + 1.0
		_ribbons[i].position = here
		if here.distance_to(next) > 0.0001 and absf((next - here).normalized().y) < 0.99:
			_ribbons[i].basis = Basis.looking_at((next - here).normalized(), Vector3.UP) * Basis(Vector3.UP, PI / 2.0)
			_ribbons[i].scale = Vector3(maxf(0.1, a.distance_to(b) * shot / 18.0 / 0.44), 1, 1)
	var focus := ship.position.x
	for i in _glints.size():
		var x := focus - 26.0 + 60.0 * fposmod(i * 0.618 - focus / 60.0, 1.0)
		var z := -34.0 + 44.0 * fposmod(i * i * 0.271, 1.0)
		_glints[i].visible = z < -5.5 or time > STERN
		_glints[i].position = Vector3(x, -0.83, z)
		_glints[i].scale = Vector3(0.4 + absf(sin(time * 1.6 + i)), 1, 1)
	for i in _wake.size(): # 白い波
		var u := fposmod(time * 0.55 + i / 34.0, 1.0)
		var s := -1.0 if i % 2 else 1.0
		_wake[i].visible = time > CAST + 0.6
		_wake[i].position = Vector3(ship.position.x + 4.0 - 16.0 * u, -0.82, SHIP_Z + s * (0.9 + 2.8 * u))
		_wake[i].scale = Vector3(1.6, 0.34, 1.0) * (1.0 - u) * (0.7 + 0.5 * fposmod(i * 0.618, 1.0))
	for i in _birds.size():
		var b := _birds[i]
		b.visible = time > DAWN + 1.4
		var u := (time - DAWN - 1.4) * 2.2
		b.position = Vector3(ship.position.x - 3.0 + u + i * 1.3, 5.0 + 0.7 * sin(i * 2.0) + 0.3 * sin(time * 2.0 + i), SHIP_Z - 2.0 + 1.3 * (i % 3))
		for k in 2:
			b.get_child(k).rotation.x = (1.0 if k else -1.0) * 0.55 * sin(time * 9.0 + i)


func _weather(time: float) -> void:
	var dark := go(time, STERN + 1.0, NIGHT + 0.6)
	var day := go(time, DAWN - 0.4, DAWN + 3.6)
	var mix := func(a: Color, b: Color, c: Color) -> Color: return a.lerp(b, dark).lerp(c, day)
	_sky.sky_top_color = mix.call(Color("4a4a8c"), Color("131640"), Color("6fb4e8"))
	_sky.sky_horizon_color = mix.call(Color("f0a080"), Color("3a3f7c"), Color("ffe0b0"))
	_sky.ground_horizon_color = _sky.sky_horizon_color
	_sky.ground_bottom_color = mix.call(Color("5a4a86"), Color("20244e"), Color("7fb4d8"))
	_env.ambient_light_color = mix.call(Color("d0a8c8"), Color("7f84d0"), Color("f4e4e4"))
	_env.ambient_light_energy = lerpf(lerpf(0.58, 0.46, dark), 0.62, day)
	_env.fog_light_color = mix.call(Color("d89a98"), Color("343a78"), Color("ffe4c0"))
	_env.fog_depth_begin = 24.0
	_env.fog_depth_end = 120.0
	_env.fog_density = 0.62
	_light.light_color = mix.call(Color("ffc8a0"), Color("9aa4ff"), Color("ffe8c0"))
	_light.light_energy = lerpf(lerpf(0.62, 0.34, dark), 0.85, day)
	_light.rotation_degrees = Vector3(-40, -40, 0) if time < NIGHT else Vector3(-36, 62, 0).lerp(Vector3(-32, 40, 0), day)
	for one in _lamps:
		one.visible = day < 0.6
	_warm.position = me.position + Vector3(0.6, 1.9, 1.9)
	_warm.light_energy = lerpf(0.6, 0.35, dark)
	# 灯台の光。船を見つけて、しばらく照らす
	var hub := _hubs[0]
	var to := ship.position - hub.position
	var aim := atan2(-to.z, to.x)
	var lock := go(time, BEAM - 0.6, BEAM) * (1.0 - go(time, BEAM + 1.7, BEAM + 2.6))
	hub.rotation = Vector3(0, lerp_angle(time * 0.42 + 0.6, aim, lock), 0)
	hub.rotation.z = -0.10 * lock
	_beam_paint.set_shader_parameter("power", 0.34)
	_warm.light_energy += 1.6 * lock
	_flare.visible = _port.visible
	_flare.position = hub.position
	_flare.scale = Vector3.ONE * (1.0 + 1.5 * lock)
	# 星と朝日と島
	for i in _stars.size():
		var a := TAU * fposmod(i * 0.618, 1.0)
		var h := 6.0 + 70.0 * fposmod(i * i * 0.271, 1.0)
		var power := dark * (1.0 - go(time, DAWN - 0.2, DAWN + 1.4)) * (0.7 + 0.5 * absf(sin(time * 1.7 + i)))
		_stars[i].visible = power > 0.03
		_stars[i].position = Vector3(ship.position.x + cos(a) * 105.0, h, sin(a) * 105.0)
		_stars[i].scale = Vector3.ONE * power * 1.7 * (1.0 + 1.2 * float(i % 7 == 0))
	_sun_ball.visible = time > DAWN - 0.6
	_sun_ball.position = Vector3(ship.position.x + 190.0, -10.5 + 24.0 * go(time, DAWN - 0.4, V_END), -96.0)
	_isles.visible = time > NIGHT
	_isles.position = Vector3(ship_x(V_END) + 30.0, 0, -8.0)
	_port.visible = time < NIGHT


func _view(time: float) -> void:
	var x := ship.position.x
	var s := ship.position
	if time < STERN:
		_camera.fov = 36.0
		_keys = [[0.0, Vector3(-6.4, 2.6, 11.4), Vector3(-5.0, 1.9, 0)], [3.4, Vector3(-0.6, 2.2, 9.6), Vector3(-0.2, 1.7, 0)], [4.4, Vector3(0.4, 2.0, 7.6), Vector3(0.5, 1.45, 0)], [8.1, Vector3(0.4, 1.95, 7.2), Vector3(0.5, 1.4, 0)], [9.3, Vector3(0.3, 2.2, 8.8), Vector3(0.3, 1.5, 0)], [11.4, Vector3(0.0, 2.6, 13.0), Vector3(0.4, 2.7, 0)], [13.2, Vector3(0.0, 2.8, 14.0), Vector3(0.6, 3.0, 0)], [17.6, Vector3(1.6, 3.0, 15.0), Vector3(3.6, 2.6, 0)]]
	elif time < NIGHT: # 船の上から、街をふり返る
		_camera.fov = 42.0
		_keys = [[STERN, s + Vector3(-1.55, 4.3, 1.5), s + Vector3(-6.0, 3.35, 0.1)], [NIGHT, s + Vector3(-1.75, 4.1, 1.3), s + Vector3(-6.0, 3.6, 0.0)]]
	else: # へさき
		_camera.fov = 42.0
		_keys = [[NIGHT, s + Vector3(3.6, 2.7, 6.0), s + Vector3(3.8, 3.8, 0)], [DAWN - 0.8, s + Vector3(2.4, 3.0, 5.4), s + Vector3(4.2, 3.5, 0)], [DAWN + 1.8, s + Vector3(0.75, 3.5, 2.6), s + Vector3(6.5, 2.7, -0.9)], [V_END - 2.8, s + Vector3(0.65, 3.6, 2.4), s + Vector3(6.5, 2.75, -0.9)], [V_END - 1.0, s + Vector3(-9.0, 6.4, 11.0), s + Vector3(7.0, 3.4, -3.0)], [V_END, s + Vector3(-9.4, 6.8, 11.4), s + Vector3(7.0, 3.5, -3.0)]]
	_look(time)
