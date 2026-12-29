class_name LighthouseTrial
extends FavorTrial
## 見た目の確認用。「住民のお願い」の灯台。霧の海で迷っている船を、桟橋で待つおばあさん。
## 橋の子とは逆に、静かに喜ぶ。声が出ず、手提げの灯りを落として、その場にすわりこむ。
## つぎの夜、灯台がともり、光が海をなでて船を見つけ、待っていた人が帰ってくる。

const L_TURN := 3.7
const L_ASK := 4.1
const L_PICK := 6.0
const L_SAY := 6.8
const L_STUN := 7.4
const DROP := 8.0           ## 灯りを落とす
const SIT := 8.7            ## すわりこむ
const KNEEL := 10.0         ## 主人公が、そばへ寄る
const HANDS := 11.2         ## 手を取って、頭を下げる
const L_WIPE := 13.4
const L_NEXT := 14.9
const LIT := 16.0           ## 灯台がともる
const FOUND := 18.3         ## 光が船を見つける
const DOCK := 22.6          ## 船が着く
const DOWN := 23.2
const EMBRACE := 25.0
const L_END := 28.5
const L_PRICE := 2000
const L_HAVE := 2310
const TOWER := Vector3(10.5, 0.6, -17.0)

var gran: Doll
var gramp: Doll
var ship: Node3D
var _hand: Node3D            ## 手提げの灯り
var _hand_light: OmniLight3D
var _lamp: MeshInstance3D
var _beams: Array[Node3D] = []
var _beam_paint: ShaderMaterial
var _boards: Node3D
var _ship_light: OmniLight3D
var _glints: Array[MeshInstance3D] = []
var _tears: Array[MeshInstance3D] = []
var _fogs: Array[MeshInstance3D] = []
var _air2: Environment
var _moon: DirectionalLight3D


func _ready() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_4X
	Kit.night = 1.0
	_make_place()
	_make_tower()
	_make_ship()
	_make_air()
	me = _doll({ cloth = "eee0c4", hat = "cap", tint = "e0604c", extra = "scarf", head = "round", eyes = "tall" }, 1.15)
	gran = _doll({ cloth = "8f7fb8", hat = "hood", tint = "b8a8d8", extra = "", skin = "f6d9c0", head = "round", eyes = "tall" }, 1.0)
	gramp = _doll({ cloth = "4f78a8", hat = "cap", tint = "f2ead8", extra = "", skin = "e8a45c", head = "bear", eyes = "smile" }, 1.18)
	_wide[gran] = _add_smile(gran)
	for i in 3:
		_folk.append(_doll([{ cloth = "eeb06a", hat = "chef", extra = "apron", head = "round", eyes = "smile" }, { cloth = "f2b84a", hat = "", extra = "", skin = "f4b8a8", head = "cat", eyes = "smile" }, { cloth = "8cbf7c", hat = "straw", tint = "67a066", extra = "", skin = "8fd0dc", head = "drop", eyes = "smile" }][i], [1.2, 0.86, 1.1][i]))
	_hand = Node3D.new()
	add_child(_hand)
	Kit.put(_hand, Kit.ball(0.13), Vector3(0, -0.2, 0), Kit.paint(Color("ffb454"), 0, Color.WHITE, 1.0, 0.0, 1.6))
	for y: float in [-0.34, -0.07]:
		Kit.put(_hand, Kit.lathe([[0.0, 0.0], [0.11, 0.0], [0.11, 0.04], [0.0, 0.04]], 14), Vector3(0, y, 0), Kit.paint(Color("7a5a44")))
	_hand_light = OmniLight3D.new()
	_hand_light.light_color = Color("ffb870")
	_hand_light.omni_range = 5.0
	_hand.add_child(_hand_light)
	for i in 34:
		_coins.append(_bit(Kit.lathe([[0.0, 0.0], [0.1, 0.0], [0.1, 0.035], [0.0, 0.035]], 14), Color("f6c945"), 0.6))
	for i in 130: # 波のきらめき
		_glints.append(_bit(Kit.block(Vector3(0.6, 0.012, 0.05), 0.004), Color("ffe0a8"), 1.2))
	for i in 6:
		_tears.append(_bit(Kit.ball(0.027), Color("bfe4ff"), 1.0))
	var layer := CanvasLayer.new()
	add_child(layer)
	card = FavorCard.new()
	card.ask = L_ASK
	card.pick = L_PICK
	card.say = L_SAY
	card.hide = L_STUN + 0.2
	card.wipe = L_WIPE
	card.next = L_NEXT
	card.price = L_PRICE
	card.lines = [[L_ASK, L_SAY + 0.3, func() -> Vector2: return on_screen(gran.position + Vector3(0.0, 1.6, 0.2)) + Vector2(130, -26), ["灯台がついたら、", "あの船も帰ってこられるのにねえ"]]]
	layer.add_child(card)
	show_at(0.0, 0.0)


func _make_place() -> void:
	var bits := Node3D.new()
	Kit.put(bits, Kit.block(Vector3(140, 0.2, 120), 0.01), Vector3(0, -1.1, -46), Kit.paint(Color("2f4a86"), 4, Color("43609c"), 0.35, 0.05, 0.05))
	Kit.put(bits, Kit.block(Vector3(40, 3.0, 12), 0.1), Vector3(-24.6, -1.5, 5.4), Kit.paint(Color("86a878"), 4, Color("6f9468")))
	Kit.put(bits, Kit.block(Vector3(40, 1.4, 1.0), 0.2), Vector3(-24.6, -0.68, -0.5), Kit.paint(Color("9a92a8"), 1, Color("6f6880"), 1.2, 0.1))
	Kit.put(bits, Kit.block(Vector3(9, 0.1, 2.4), 0.04), Vector3(-8.2, 0.0, 1.2), Kit.paint(Color("d8c4a4"), 1, Color("a89880"), 1.3, 0.1))
	var wood := Kit.paint(Color("a07a58"), 0, Color.WHITE, 1.0, 0.2)
	for i in 26: # 桟橋
		Kit.put(bits, Kit.block(Vector3(0.36, 0.12, 2.6), 0.03), Vector3(-4.2 + i * 0.39, 0.02, 1.0), wood)
	for i in 6:
		for z: float in [-0.25, 2.25]:
			if z > 0.0 and i in [2, 3]: # 顔の前をあける
				continue
			Kit.put(bits, Kit.lathe([[0.0, -2.0], [0.14, -2.0], [0.14, 0.36], [0.0, 0.4]], 12), Vector3(-3.6 + i * 1.85, 0, z), Kit.paint(Color("7a5a44")))
	Kit.put(bits, Kit.block(Vector3(0.7, 0.5, 0.6), 0.06), Vector3(-3.2, 0.32, 2.0), Kit.paint(Color("b98a5c")))
	Kit.barrel(bits, Vector3(-4.9, 0.02, -0.1))
	var faces := [Color("f6e2c0"), Color("f2cdb0"), Color("e6dcc8")]
	var roofs := [Color("5f8fc0"), Color("d8705a"), Color("7fae78")]
	for i in 3:
		var home := Kit.house(bits, Vector3(-8.6 - i * 3.9, 0, -0.9 + 0.5 * i), 16, 2.9, 2.2, 2.6, faces[i], roofs[i], 1.4)
		Kit.door(home, Vector3(-0.55, 0, 0.0), Color("9a6a48"))
		Kit.window(home, Vector3(0.7, 1.2, 0.05), 0.7, 0.8, true)
	Kit.lamp(bits, Vector3(-6.3, 0, -0.2))
	for i in 9: # 岬の岩
		var a := i * 0.7
		Kit.put(bits, Kit.ball(1.5 + 0.5 * (i % 3)), Vector3(TOWER.x + cos(a) * (1.2 + 0.35 * i), -1.0, TOWER.z + sin(a) * (1.0 + 0.25 * i)), Kit.paint(Color("5f5878"), 1, Color("453f5c"), 0.8, 0.14), Vector3(0, i * 40, 0), Vector3(1.2, 1.0, 1.1))
	Kit.put(bits, Kit.lathe([[4.0, -1.4], [3.2, 0.2], [2.2, 0.62], [0.0, 0.66]], 18), Vector3(TOWER.x, 0, TOWER.z), Kit.paint(Color("6f8a6c"), 4, Color("5a7460")))
	Kit.bake(bits, self)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(-6.3, 2.5, 0.4)
	lamp.light_color = Color("ffc070")
	lamp.light_energy = 1.7
	lamp.omni_range = 6.0
	add_child(lamp)


func _make_tower() -> void:
	var bits := Node3D.new()
	var tones := [Color("f4ecdc"), Color("d8604c")]
	for i in 6: # 赤と白のしま
		var a := 1.45 - i * 0.11
		Kit.put(bits, Kit.lathe([[a, i * 1.15], [a - 0.11, (i + 1) * 1.15]], 28), TOWER, Kit.paint(tones[i % 2]))
	Kit.put(bits, Kit.lathe([[0.0, 6.9], [1.25, 6.9], [1.3, 7.05], [1.25, 7.15], [0.0, 7.15]], 28), TOWER, Kit.paint(Color("5a5470")))
	for i in 10:
		var a := TAU * i / 10.0
		Kit.put(bits, Kit.block(Vector3(0.06, 0.5, 0.06), 0.02), TOWER + Vector3(cos(a) * 1.18, 7.4, sin(a) * 1.18), Kit.paint(Color("f4ecdc")))
	for i in 6:
		var a := TAU * i / 6.0
		Kit.put(bits, Kit.block(Vector3(0.09, 1.3, 0.09), 0.02), TOWER + Vector3(cos(a) * 0.72, 7.8, sin(a) * 0.72), Kit.paint(Color("5a5470")))
	Kit.put(bits, Kit.lathe([[0.0, 8.4], [1.0, 8.4], [0.95, 8.55], [0.3, 9.2], [0.0, 9.6]], 28), TOWER, Kit.paint(Color("c8504a")))
	Kit.door(bits, TOWER + Vector3(0, 0.05, 1.42), Color("7a4a38"))
	Kit.bake(bits, self)
	_boards = Node3D.new() # 使われていない間、灯りの部屋に打ちつけた板
	add_child(_boards)
	for i in 5:
		Kit.put(_boards, Kit.block(Vector3(1.5, 0.2, 0.08), 0.03), TOWER + Vector3(0.05 * (i % 2), 7.45 + i * 0.2, 0.78), Kit.paint(Color("8a6a54")), Vector3(0, 0, [6, -9, 4, -5, 11][i]))
	_lamp = Kit.put(self, Kit.ball(0.55), TOWER + Vector3(0, 7.8, 0), Kit.paint(Color("3a3654")))
	_beam_paint = ShaderMaterial.new()
	var code := Shader.new()
	code.code = "shader_type spatial;\nrender_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;\nuniform float power = 0.0;\nvarying float far;\nvoid vertex() { far = clamp(VERTEX.x / 46.0, 0.0, 1.0); }\nvoid fragment() { float rim = pow(max(abs(dot(NORMAL, VIEW)), 0.001), 1.4); ALBEDO = vec3(1.0, 0.9, 0.62); ALPHA = power * rim * pow(max(1.0 - far, 0.001), 1.3); }"
	_beam_paint.shader = code
	for i in 2: # 前と後ろへ、1本ずつ
		var hub := Node3D.new()
		hub.position = TOWER + Vector3(0, 7.8, 0)
		add_child(hub)
		var cone := CylinderMesh.new()
		cone.top_radius = 4.6
		cone.bottom_radius = 0.42
		cone.height = 46.0
		cone.cap_top = false
		cone.cap_bottom = false
		cone.radial_segments = 40
		var st := SurfaceTool.new() # x の向きに寝かせた形にしておく
		st.append_from(cone, 0, Transform3D(Basis(Vector3(0, 0, 1), -PI / 2.0), Vector3(23, 0, 0)))
		var one := Kit.put(hub, st.commit(), Vector3.ZERO, _beam_paint)
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_beams.append(hub)


func _make_ship() -> void:
	ship = Node3D.new()
	add_child(ship)
	Kit.put(ship, Kit.extrude(PackedVector2Array([Vector2(-1.9, 0.75), Vector2(-1.45, -0.2), Vector2(1.3, -0.2), Vector2(1.75, 0.62)]), 1.3, 0.16), Vector3(0, 0, -0.65), Kit.paint(Color("9a6a48"), 2, Color("8a5c3e"), 2.2, 0.12))
	Kit.put(ship, Kit.block(Vector3(3.5, 0.13, 1.5), 0.05), Vector3(-0.05, 0.66, 0), Kit.paint(Color("f2e2c4")))
	Kit.put(ship, Kit.block(Vector3(0.95, 0.7, 0.9), 0.08), Vector3(0.75, 1.05, 0), Kit.paint(Color("f6ead0")))
	Kit.put(ship, Kit.block(Vector3(1.15, 0.14, 1.1), 0.05), Vector3(0.75, 1.46, 0), Kit.paint(Color("5f8fc0")))
	Kit.put(ship, Kit.lathe([[0.0, 0.6], [0.06, 0.6], [0.05, 3.6], [0.0, 3.6]], 12), Vector3(-0.35, 0, 0), Kit.paint(Color("8a6a54")))
	Kit.put(ship, Kit.extrude(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.0, 2.3), Vector2(-1.25, 0.1)]), 0.05, 0.02), Vector3(-0.44, 1.15, 0), Kit.paint(Color("fff3dc")))
	Kit.put(ship, Kit.ball(0.17), Vector3(-1.72, 1.05, 0), Kit.paint(Color("ffb454"), 0, Color.WHITE, 1.0, 0.0, 1.9))
	_ship_light = OmniLight3D.new()
	_ship_light.position = Vector3(-1.4, 1.4, 1.0)
	_ship_light.light_color = Color("ffb870")
	_ship_light.omni_range = 5.0
	ship.add_child(_ship_light)


func _make_air() -> void:
	var tone := ProceduralSkyMaterial.new()
	tone.sky_top_color = Color("20244e")
	tone.sky_horizon_color = Color("6a5a92")
	tone.sky_curve = 0.14
	tone.ground_horizon_color = Color("6a5a92")
	tone.ground_bottom_color = Color("3a3a6a")
	_air2 = Environment.new()
	_air2.background_mode = Environment.BG_SKY
	_air2.sky = Sky.new()
	_air2.sky.sky_material = tone
	_air2.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_air2.ambient_light_color = Color("9a94d4")
	_air2.ssao_enabled = true
	_air2.fog_enabled = true
	_air2.fog_mode = Environment.FOG_MODE_DEPTH
	_air2.fog_light_color = Color("5f5a92")
	_air2.fog_depth_begin = 14.0
	_air2.fog_sky_affect = 0.25
	_air2.glow_enabled = true
	_air2.glow_intensity = 0.6
	_air2.glow_bloom = 0.05
	_air2.adjustment_enabled = true
	_air2.adjustment_saturation = 1.08
	var world := WorldEnvironment.new()
	world.environment = _air2
	add_child(world)
	_moon = DirectionalLight3D.new()
	_moon.rotation_degrees = Vector3(-38, -36, 0)
	_moon.light_color = Color("b0b4ff")
	_moon.shadow_enabled = true
	_moon.shadow_blur = 1.6
	_moon.directional_shadow_max_distance = 40.0
	add_child(_moon)
	_warm = OmniLight3D.new()
	_warm.light_color = Color("ffd8a0")
	_warm.omni_range = 8.0
	add_child(_warm)
	_camera = Camera3D.new()
	add_child(_camera)
	_camera.make_current()


# ---- 動き ----

func show_at(time: float, delta: float) -> void:
	clock = time
	var later := time >= L_WIPE + 0.6
	if later:
		_after(time)
	else:
		_before(time)
	for one: Doll in [me, gran, gramp] + _folk:
		one._process(delta if not (one == gran and time > L_STUN and time < SIT) else delta * 0.04)
	_sea(time, later)
	_film(time)
	card.time = time
	card.purse = L_HAVE - int(L_PRICE * clampf((time - L_SAY - 0.1) / 0.8, 0.0, 1.0))
	card.queue_redraw()


const SEAT := Vector3(1.6, 0.08, 1.0) ## おばあさんの立つ場所


func _before(time: float) -> void:
	for one: Doll in [gramp] + _folk:
		one.visible = false
	var walk := clampf(time / 3.4, 0.0, 1.0)
	var near := go(time, KNEEL, KNEEL + 0.6)
	me.position = Vector3(lerpf(-6.6, 0.1, 1.0 - pow(1.0 - walk, 1.25)), 0.08, 1.1).lerp(Vector3(0.62, 0.08, 1.05), near)
	me.speed = 2.0 if walk < 0.97 or near > 0.02 and near < 0.98 else 0.0
	me.way = Vector2(1, 0.4)
	_cue(L_SAY, "say", func() -> void: me.play(&"cast"))
	_cue(HANDS, "hands", func() -> void: me.play(&"tend"))
	# おばあさん。海を見つめ、灯りをかかげる
	gran.position = SEAT
	gran.way = Vector2(0.35, -1.0) if time < L_TURN else Vector2(-1, 0.75)
	if time > SIT:
		var u := go(time, SIT, SIT + 0.9)
		gran.scale = Vector3(1.0 + 0.08 * u, 1.0 - 0.17 * u, 1.0 + 0.08 * u) # ひざから力がぬける
		gran.way = Vector2(-0.35, 1.0)
		if time < HANDS:
			gran.position.x += 0.012 * sin(time * 42.0) * go(time, SIT + 0.6, SIT + 1.0) # 肩がふるえる
	_cue(SIT, "sit", func() -> void: gran.play(&"weep"))
	for eye: Node3D in gran._eyes:
		eye.scale = Vector3.ONE * (1.0 + 0.5 * go(time, L_STUN, L_STUN + 0.14) * float(time < SIT + 0.4))
	_smile(gran, time > SIT + 0.5)
	# 手提げの灯り。手からはなれて、転がる
	var held := gran.position + Vector3(0.28, 0.72 + 0.10 * sin(time * 1.7) * float(time < L_TURN), -0.12 if time < L_TURN else 0.42)
	if time < L_TURN:
		held.y += 0.55 # 船に見えるように、高く
	var t := time - DROP
	if t > 0.0:
		var from := gran.position * Vector3(1, 0, 1) + Vector3(0.28, 0.80, 0.42)
		var fall := minf(t, 0.34)
		held = from + Vector3(0, -5.0 * fall * fall, 0)
		if t > 0.34:
			var roll := 1.0 - exp(-(t - 0.34) * 2.6)
			held = Vector3(from.x + 0.62 * roll, 0.32 + 0.16 * exp(-(t - 0.34) * 6.0) * absf(sin((t - 0.34) * 13.0)), from.z + 0.25 * roll)
			_hand.rotation.z = -1.5 - 3.0 * roll
	else:
		_hand.rotation.z = 0.08 * sin(time * 2.3)
	_hand.position = held
	_hand_light.light_energy = 1.7 + 0.15 * sin(time * 9.0)
	for i in _coins.size():
		var u := clampf((time - L_SAY - 0.12 - i * 0.02) / 0.46, 0.0, 1.0)
		_coins[i].visible = u > 0.0 and u < 1.0
		_coins[i].position = (me.position + Vector3(0.35, 0.95, 0.3)).lerp(gran.position + Vector3(-0.2, 0.6, 0.35), u) + Vector3(0, 0.8 * sin(u * PI), 0.14 * sin(i * 2.4))
		_coins[i].rotation = Vector3(u * 9.0 + i, u * 6.0, i)
	for i in _tears.size(): # 涙がこぼれる
		var u := fposmod((time - SIT - 0.9) * 0.8 + i * 0.37, 1.0)
		_tears[i].visible = time > SIT + 0.9 and time < L_WIPE
		var face := gran._head.global_position + Vector3(-0.08, 0, 0)
		_tears[i].position = face + Vector3(-0.13 + 0.2 * (i % 2), -0.05 - 0.75 * u * u, 0.32 + 0.12 * u)
		_tears[i].scale = Vector3.ONE * (1.0 - 0.5 * u)
	# 船。遠くの霧の中で、明かりだけが迷っている
	ship.position = Vector3(-7.0 + 5.0 * sin(time * 0.33), -0.9 + 0.12 * sin(time * 1.3), -33.0 + 2.0 * cos(time * 0.5))
	ship.scale = Vector3.ONE * 1.3
	ship.rotation = Vector3(0, 0.5 * sin(time * 0.4), 0.06 * sin(time * 1.1))
	_ship_light.light_energy = 1.0


func _after(time: float) -> void:
	_cue(L_WIPE + 0.6, "rest", func() -> void:
		me.move = &""
		gran.move = &""
		gran.scale = Vector3.ONE)
	for one in _tears + _coins:
		one.visible = false
	_smile(gran, time > DOCK - 0.4)
	for eye: Node3D in gran._eyes:
		eye.scale = Vector3.ONE * (1.0 + 0.4 * go(time, FOUND, FOUND + 0.2))
	# 船が光をたどって、帰ってくる
	var u := go(time, FOUND + 0.2, DOCK)
	var far := Vector3(-9.0, -0.9, -30.0)
	var bend := Vector3(-4.0, -0.9, -8.0)
	var home := Vector3(4.2, -0.9, -1.55)
	var p := far.lerp(bend, u).lerp(bend.lerp(home, u), u)
	ship.position = p + Vector3(0, 0.10 * sin(time * 1.6) * (1.0 - 0.5 * u), 0)
	ship.scale = Vector3.ONE * 1.3
	ship.rotation = Vector3(0, lerpf(1.25, PI - 0.05, smoothstep(0.35, 1.0, u)) + PI, 0.045 * sin(time * 1.4))
	_ship_light.light_energy = 1.8
	gramp.visible = time > FOUND
	var deck := ship.position + Vector3(-0.9, 1.02, 0.3)
	var pier := Vector3(3.3, 0.08, 0.9)
	var meet := Vector3(2.35, 0.08, 1.0)
	gramp.speed = 0.0
	if time < DOWN:
		gramp.position = deck
		gramp.way = Vector2(-0.6, 0.8)
		_cue(DOCK - 1.6, "wave", func() -> void: gramp.play(&"cheer"))
		_cue(DOCK - 0.5, "wave2", func() -> void: gramp.play(&"cheer"))
	else: # 桟橋へ、とび下りる
		var j := clampf((time - DOWN) / 0.5, 0.0, 1.0)
		var w := go(time, DOWN + 0.75, EMBRACE)
		gramp.position = deck.lerp(pier, j) + Vector3(0, 0.55 * sin(j * PI), 0)
		if j >= 1.0:
			gramp.position = pier.lerp(meet + Vector3(0.27, 0, -0.2), w)
			gramp.speed = 1.6 if w > 0.02 and w < 0.98 else 0.0
		gramp.way = Vector2(-1, 0.35)
	# おばあさん。はじめは信じられず、それから、ゆっくり歩みよる
	var step := go(time, DOWN + 0.9, EMBRACE)
	gran.position = SEAT.lerp(meet - Vector3(0.24, 0, -0.18), step)
	gran.speed = 1.2 if step > 0.02 and step < 0.98 else 0.0
	gran.way = Vector2(0.5, -1.0) if time < DOCK - 0.6 else Vector2(1, 0.35)
	if time > EMBRACE: # 寄りそって、静かにゆれる
		var sway := 0.05 * sin((time - EMBRACE) * 2.4)
		gran.rotation.z = -0.13 + sway * 0.6
		gramp.rotation.z = 0.13 + sway * 0.6
		_cue(EMBRACE, "hold1", func() -> void: gran.play(&"cast"))
		_cue(EMBRACE, "hold2", func() -> void: gramp.play(&"cast"))
	_hand.position = gran.position + Vector3(-0.34, 0.72, 0.2)
	_hand.rotation.z = 0.08 * sin(time * 2.3)
	_hand_light.light_energy = 1.5
	me.position = Vector3(-0.9, 0.08, 1.5)
	me.speed = 0.0
	me.way = Vector2(0.6, -0.9) if time < DOCK else Vector2(1, 0.5)
	_cue(LIT + 0.5, "me hop", func() -> void: me.play(&"hop"))
	_cue(EMBRACE + 0.7, "me clap", func() -> void: me.play(&"clap"))
	for i in 3: # 光に気づいて、街の人も出てくる
		var from: Vector3 = [Vector3(-9.5, 0.05, 1.6), Vector3(-8.2, 0.05, 0.9), Vector3(-10.5, 0.05, 1.0)][i]
		var to: Vector3 = [Vector3(-2.3, 0.08, 1.35), Vector3(-1.75, 0.08, 0.5), Vector3(-3.1, 0.08, 0.7)][i]
		var w := go(time, LIT + 0.8 + i * 0.25, LIT + 3.6 + i * 0.25)
		_folk[i].visible = true
		_folk[i].position = from.lerp(to, w)
		_folk[i].speed = 2.0 if w > 0.01 and w < 0.99 else 0.0
		_folk[i].way = Vector2(1, 0.5) if time > DOCK or w < 1.0 else Vector2(0.4, -1.0)
		if time > EMBRACE + 0.6:
			_folk[i].position.y += 0.12 * absf(sin(time * 5.5 + i))
			_cue(EMBRACE + 0.7 + i * 0.12, "fclap%d" % i, func() -> void: _folk[i].play(&"clap"))
			_cue(EMBRACE + 1.8 + i * 0.12, "fclap2%d" % i, func() -> void: _folk[i].play(&"clap"))


## 灯台の光の向き。手前の海をなでて、船を見つけると、船を追う
func beam_turn(time: float) -> float:
	var free := 2.2 + (time - LIT) * 1.05
	var to := ship.position + Vector3(0, 1.0, 0) - (TOWER + Vector3(0, 7.8, 0))
	var aim := atan2(-to.z, to.x)
	return lerp_angle(free, aim, go(time, FOUND - 0.5, FOUND + 0.1)) if time < DOCK + 0.6 else aim + (time - DOCK - 0.6) * 0.5 * go(time, DOCK + 0.6, DOCK + 1.6)


func _sea(time: float, later: bool) -> void:
	var lit := go(time, LIT, LIT + 0.25) if later else 0.0
	_boards.visible = not later
	_lamp.material_override = Kit.paint(Color("ffe9a8"), 0, Color.WHITE, 1.0, 0.0, 2.6) if lit > 0.5 else Kit.paint(Color("3a3654"))
	var turn := beam_turn(time) if later else 0.0
	var to := ship.position + Vector3(0, 1.0, 0) - (TOWER + Vector3(0, 7.8, 0))
	var dip := -atan2(-to.y, Vector2(to.x, to.z).length()) * (go(time, FOUND - 0.5, FOUND + 0.1) * (1.0 - go(time, DOCK + 0.6, DOCK + 1.6))) if later else 0.0
	for i in 2:
		_beams[i].visible = lit > 0.01
		_beams[i].rotation = Vector3(0, turn + PI * i, 0)
		_beams[i].rotate_object_local(Vector3(0, 0, 1), dip if i == 0 else -0.04)
	_beam_paint.set_shader_parameter("power", 0.62 * lit * (1.0 + 0.8 * exp(-maxf(0.0, time - LIT) * 2.0)))
	# 霧。ともると、晴れていく
	var clear := go(time, LIT, LIT + 2.5) if later else 0.0
	_air2.fog_density = lerpf(0.92, 0.5, clear)
	_air2.fog_depth_end = lerpf(46.0, 110.0, clear)
	_air2.fog_light_color = Color("5f5a92").lerp(Color("8a76a8"), clear)
	_air2.ambient_light_energy = lerpf(0.5, 0.66, clear)
	_moon.light_energy = lerpf(0.42, 0.6, clear)
	_warm.position = (gran.position if time < DOCK else Vector3(2.4, 0, 1.0)) + Vector3(-0.2, 2.0, 1.9)
	_warm.light_energy = 0.55 + (0.9 * go(time, EMBRACE - 0.5, EMBRACE + 0.5) if later else 0.0) + 0.5 * lit
	for i in _glints.size(): # 光の道だけ、波がきらめく
		var x := -26.0 + 48.0 * fposmod(i * 0.618, 1.0)
		var z := -2.6 - 40.0 * fposmod(i * i * 0.271, 1.0)
		var a := atan2(-(z - TOWER.z), x - TOWER.x)
		var hit := 0.0
		for k in 2:
			hit = maxf(hit, exp(-pow(angle_difference(a, turn + PI * k) / 0.17, 2.0)))
		var size := (0.18 + 1.3 * hit * lit) * (0.55 + 0.45 * sin(time * 2.4 + i * 1.7))
		if absf(x + 4.0) < 9.0 and z > -1.2:
			size = 0.0
		_glints[i].position = Vector3(x + 0.2 * sin(time + i), -0.97, z)
		_glints[i].scale = Vector3(maxf(0.01, size), 1.0, 1.0 + hit * lit)


func _film(time: float) -> void:
	var keys := [[0.0, Vector3(-2.6, 3.0, 13.6), Vector3(1.4, 1.5, -6)], [2.6, Vector3(-1.2, 2.5, 11.6), Vector3(1.6, 1.3, -4)], [4.0, Vector3(0.7, 1.65, 7.6), Vector3(0.95, 0.95, 0.9)], [6.9, Vector3(0.75, 1.6, 7.2), Vector3(0.95, 0.95, 0.9)],
		[7.7, Vector3(1.3, 1.25, 4.9), Vector3(1.5, 0.80, 1.0)], [8.6, Vector3(1.35, 1.15, 4.7), Vector3(1.55, 0.70, 1.0)], [9.8, Vector3(1.0, 1.1, 5.0), Vector3(1.4, 0.55, 1.0)], [11.4, Vector3(0.9, 1.15, 5.3), Vector3(1.15, 0.65, 1.0)], [13.9, Vector3(1.0, 1.7, 7.4), Vector3(1.15, 0.9, 1.0)],
		[13.95, Vector3(0.2, 1.9, 9.6), Vector3(4.2, 2.8, -8)], [16.2, Vector3(0.0, 1.9, 9.6), Vector3(4.4, 3.0, -8)], [17.6, Vector3(-0.6, 2.3, 11.6), Vector3(1.8, 1.9, -8)], [18.6, Vector3(-0.8, 2.3, 11.0), Vector3(-0.6, 1.2, -8)], [21.2, Vector3(0.6, 2.4, 11.4), Vector3(1.4, 1.1, -3)],
		[23.0, Vector3(2.4, 1.9, 8.8), Vector3(2.7, 1.0, 0.6)], [25.0, Vector3(2.4, 1.45, 5.9), Vector3(2.4, 0.9, 1.0)], [26.4, Vector3(2.3, 1.5, 6.1), Vector3(2.35, 0.95, 1.0)], [28.5, Vector3(-1.4, 4.4, 15.5), Vector3(2.6, 2.4, -5)]]
	for i in keys.size() - 1:
		if time <= keys[i + 1][0]:
			var u := smoothstep(keys[i][0], keys[i + 1][0], time)
			_camera.position = (keys[i][1] as Vector3).lerp(keys[i + 1][1], u)
			_camera.look_at((keys[i][2] as Vector3).lerp(keys[i + 1][2], u))
			break
	_camera.fov = 34.0
