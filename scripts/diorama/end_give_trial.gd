class_name EndGiveTrial
extends FavorTrial
## 見た目の確認用。「貢献」のED。帰ってくると街が真っ暗で、だれもいない。
## 灯りがともると、助けてきた人たちが待っている。「なにがほしい？」に答えると、今度はみんなが「出すよ」と言う。
## 経過秒だけで決まる。音は tools/make_end_give_sound.py。

const E_STOP := 4.0          ## 立ち止まる
const E_SPARK := 5.0         ## 小さな灯りが1つ
const E_LIGHTS := 6.4        ## 街の灯りがともる
const E_TALK := 8.6          ## 「こんどは、きみの番だよ」
const E_ASK := 10.4          ## 選ぶ
const E_PICK := 11.9
const E_SAY := 12.8
const E_GIVE := 14.0         ## みんなが「出すよ！」
const E_STUN := 15.9         ## 主人公が目を丸くする
const E_JOY := 17.1
const E_WIPE := 19.0
const E_FEAST := 20.3
const E_TOAST := 24.6
const E_RISE := 27.0         ## 空へ、灯りが上がる
const E_END := 34.0
const HERO := Vector3(-5.6, 0.05, 1.3)
## 住民。[服, 帽子, 帽子の色, 体の色, 頭, 目, 大きさ, 待っている場所, 食卓の席(x, 奥なら1)]
const FOLK := [
	["f2b84a", "", "", "f4b8a8", "cat", "smile", 0.86, Vector3(-3.95, 0.05, 1.45), Vector2(-6.2, 1)],
	["7fb8e0", "", "", "b9d98a", "bunny", "smile", 0.86, Vector3(-3.35, 0.05, 0.75), Vector2(-8.6, 1)],
	["8f7fb8", "hood", "b8a8d8", "f6d9c0", "round", "smile", 1.0, Vector3(-7.35, 0.05, 1.0), Vector2(-9.7, 1)],
	["4f78a8", "cap", "f2ead8", "e8a45c", "bear", "smile", 1.18, Vector3(-8.05, 0.05, 0.35), Vector2(-10.8, 1)],
	["eeb06a", "chef", "", "f7f3ea", "round", "smile", 1.2, Vector3(-6.6, 0.05, -0.55), Vector2(-5.0, 1)],
	["b797d6", "straw", "8f6fbe", "f6d9c0", "bear", "smile", 1.12, Vector3(-4.75, 0.05, -0.45), Vector2(-3.8, 1)],
	["8cbf7c", "hood", "67a066", "8fd0dc", "drop", "smile", 1.05, Vector3(-3.2, 0.05, -0.35), Vector2(-9.2, -1)],
	["e58f86", "", "", "f3d274", "horn", "smile", 1.05, Vector3(-8.9, 0.05, 1.25), Vector2(-10.3, -1)],
	["7a8fb0", "helm", "f0cf7a", "f2a0b4", "round", "smile", 1.12, Vector3(-7.7, 0.05, -0.95), Vector2(-4.4, -1)],
	["f0a0a8", "ears", "e07f94", "86c9a0", "round", "smile", 0.98, Vector3(-5.75, 0.05, -1.25), Vector2(-5.5, -1)],
	["6fb0a8", "witch", "3f7f7a", "b9a0e0", "cat", "smile", 1.08, Vector3(-9.3, 0.05, -0.2), Vector2(-2.9, 1)]]

var town: Array[Doll] = []
var _night := Node3D.new()   ## 灯りが消えた街
var _bright := Node3D.new()
var _feast := Node3D.new()
var _basket: Node3D
var _hand: Node3D
var _hand_light: OmniLight3D
var _strings: Array[OmniLight3D] = []
var _sky_lamps: Array[MeshInstance3D] = []
var _steam: Array[MeshInstance3D] = []
var _cups: Array[Node3D] = []
var _env: Environment
var _moon2: DirectionalLight3D
var _beam: Node3D


func _ready() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_4X
	for one in [_night, _bright, _feast]:
		add_child(one)
	Kit.night = -0.25 # 窓も消えている
	_into = _night
	_make_place()
	for one in _night.get_children():
		if one is OmniLight3D:
			one.visible = false
	Kit.night = 1.0
	_into = _bright
	_make_place()
	_into = self
	_make_bridge()
	_make_far_light()
	_make_feast()
	_make_air()
	me = _doll({ cloth = "eee0c4", hat = "cap", tint = "e0604c", extra = "scarf", head = "round", eyes = "tall" }, 1.15)
	_wide[me] = _add_smile(me)
	for one: Array in FOLK:
		var look := { cloth = one[0], hat = one[1], extra = "apron" if one[1] == "chef" else "", skin = one[3], head = one[4], eyes = one[5] }
		if one[2] != "":
			look.tint = one[2]
		town.append(_doll(look, one[6]))
	for i in 90:
		_petals.append(_bit(Kit.block(Vector3(0.09, 0.06, 0.012), 0.004), [Color("ffd26a"), Color("ff9fae"), Color("fff3d0"), Color("9fd8c0")][i % 4], 0.7))
	for i in 88:
		_coins.append(_bit(Kit.lathe([[0.0, 0.0], [0.1, 0.0], [0.1, 0.035], [0.0, 0.035]], 14), Color("f6c945"), 0.6))
	for i in 26:
		_shine.append(_bit(Kit.block(Vector3(0.34, 0.012, 0.03), 0.004), Color("ffd9a8"), 0.9))
	for i in 46:
		_sky_lamps.append(_bit(Kit.lathe([[0.0, 0.0], [0.13, 0.0], [0.19, 0.18], [0.14, 0.36], [0.0, 0.4]], 14), Color("ffb860"), 1.5))
	_basket = Node3D.new() # お金を集める、かご
	add_child(_basket)
	Kit.put(_basket, Kit.lathe([[0.0, 0.0], [0.2, 0.0], [0.28, 0.24], [0.25, 0.25], [0.18, 0.04], [0.0, 0.04]], 22), Vector3.ZERO, Kit.paint(Color("c79a68"), 2, Color("a87c50"), 9.0))
	Kit.put(_basket, Kit.lathe([[0.24, 0.17], [0.12, 0.26], [0.0, 0.29]], 18), Vector3.ZERO, Kit.paint(Color("f6c23a"), 1, Color("d8922c"), 9.0, 0.2, 0.3))
	_hand = Node3D.new()
	add_child(_hand)
	Kit.put(_hand, Kit.ball(0.12), Vector3.ZERO, Kit.paint(Color("ffb454"), 0, Color.WHITE, 1.0, 0.0, 1.7))
	_hand_light = OmniLight3D.new()
	_hand_light.light_color = Color("ffb870")
	_hand_light.omni_range = 4.5
	_hand.add_child(_hand_light)
	var layer := CanvasLayer.new()
	add_child(layer)
	var paper := EndGiveCard.new()
	card = paper
	paper.ask = E_ASK
	paper.pick = E_PICK
	paper.say = E_SAY
	paper.wipe = E_WIPE
	paper.next = E_FEAST
	paper.choices = ["みんなでごはん", "あたらしい家", "旅に出る船"]
	var over := func(i: int, up := 1.55, side := 60.0) -> Callable:
		return func() -> Vector2: return on_screen(town[i].position * Vector3(1, 0, 1) + Vector3(0, up * FOLK[i][6], 0)) + Vector2(side, -8)
	paper.lines = [[E_TALK, E_SAY + 0.3, over.call(0, 1.9, 120.0), ["こんどは、きみの番だよ。", "なにがほしい？"]],
		[E_GIVE, E_GIVE + 1.1, over.call(0, 1.75, 40.0), ["出すよ！"]], [E_GIVE + 0.42, E_GIVE + 1.45, over.call(2, 1.75, -30.0), ["出すよ"]], [E_GIVE + 0.7, E_GIVE + 1.75, over.call(4, 1.75, 0.0), ["出すよ！"]], [E_GIVE + 0.95, E_GIVE + 1.9, over.call(6, 1.75, 50.0), ["出すよ！"]]]
	layer.add_child(paper)
	show_at(0.0, 0.0)


## 川の先に見える灯台
func _make_far_light() -> void:
	var bits := Node3D.new()
	var at := Vector3(1.6, 0, -40)
	Kit.put(bits, Kit.lathe([[5.0, -1.4], [3.6, 0.2], [0.0, 0.7]], 18), at, Kit.paint(Color("6f8a6c")))
	for i in 6:
		var a := 1.45 - i * 0.11
		Kit.put(bits, Kit.lathe([[a, i * 1.15], [a - 0.11, (i + 1) * 1.15]], 24), at, Kit.paint([Color("f4ecdc"), Color("d8604c")][i % 2]))
	Kit.put(bits, Kit.lathe([[0.0, 6.9], [1.25, 6.9], [1.25, 7.15], [0.0, 7.15]], 24), at, Kit.paint(Color("5a5470")))
	Kit.put(bits, Kit.lathe([[0.0, 8.4], [1.0, 8.4], [0.3, 9.2], [0.0, 9.6]], 24), at, Kit.paint(Color("c8504a")))
	Kit.put(bits, Kit.ball(0.7), at + Vector3(0, 7.8, 0), Kit.paint(Color("ffe9a8"), 0, Color.WHITE, 1.0, 0.0, 2.6))
	Kit.bake(bits, self)
	_beam = Node3D.new()
	_beam.position = at + Vector3(0, 7.8, 0)
	add_child(_beam)
	var m := ShaderMaterial.new()
	var code := Shader.new()
	code.code = "shader_type spatial;\nrender_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;\nvarying float far;\nvoid vertex() { far = clamp(abs(VERTEX.x) / 40.0, 0.0, 1.0); }\nvoid fragment() { float rim = pow(max(abs(dot(NORMAL, VIEW)), 0.001), 1.4); ALBEDO = vec3(1.0, 0.9, 0.62); ALPHA = 0.36 * rim * pow(max(1.0 - far, 0.001), 1.3); }"
	m.shader = code
	for s: float in [-1.0, 1.0]:
		var cone := CylinderMesh.new()
		cone.top_radius = 4.0
		cone.bottom_radius = 0.4
		cone.height = 40.0
		cone.cap_top = false
		cone.cap_bottom = false
		var st := SurfaceTool.new()
		st.append_from(cone, 0, Transform3D(Basis(Vector3(0, 0, 1), -s * PI / 2.0), Vector3(s * 20.0, 0, 0)))
		Kit.put(_beam, st.commit(), Vector3.ZERO, m).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


const TABLE_Z := 2.1


## 川べりの、長い食卓
func _make_feast() -> void:
	var bits := Node3D.new()
	Kit.put(bits, Kit.block(Vector3(9.4, 0.12, 1.15), 0.05), Vector3(-6.9, 0.62, TABLE_Z), Kit.paint(Color("a87850"), 0, Color.WHITE, 1.0, 0.2))
	Kit.put(bits, Kit.block(Vector3(9.6, 0.05, 0.62), 0.02), Vector3(-6.9, 0.70, TABLE_Z), Kit.paint(Color("fff3dc")))
	for i in 5:
		Kit.put(bits, Kit.block(Vector3(0.16, 0.6, 0.8), 0.04), Vector3(-11.0 + i * 2.05, 0.3, TABLE_Z), Kit.paint(Color("8a6040")))
	for i in 15: # 皿とごちそう
		if i == 5: # 鍋の場所
			continue
		var at := Vector3(-11.1 + i * 0.6, 0.73, TABLE_Z + 0.22 * (1 if i % 2 else -1))
		Kit.put(bits, Kit.lathe([[0.0, 0.0], [0.13, 0.0], [0.2, 0.035], [0.0, 0.03]], 20), at, Kit.paint(Color("fffaf0")))
		match i % 5:
			0: for k in 3: Kit.put(bits, Kit.ball(0.09), at + Vector3(0.09 * (k - 1), 0.09, 0.03 * (k % 2)), Kit.paint(Color("d99a50")), Vector3.ZERO, Vector3(1.0, 0.7, 0.8))
			1: Kit.put(bits, Kit.lathe([[0.13, 0.02], [0.12, 0.13], [0.0, 0.16]], 18), at, Kit.paint(Color("e07a5a")))
			2: for k in 4: Kit.put(bits, Kit.ball(0.06), at + Vector3(cos(k * 1.6) * 0.07, 0.08 + 0.05 * float(k == 3), sin(k * 1.6) * 0.07), Kit.paint([Color("e0604c"), Color("f0c24a"), Color("8cbf7c"), Color("b06fc0")][k]))
			3: Kit.put(bits, Kit.block(Vector3(0.2, 0.1, 0.14), 0.03), at + Vector3(0, 0.07, 0), Kit.paint(Color("f6dc9a")))
			4: Kit.put(bits, Kit.lathe([[0.0, 0.02], [0.13, 0.02], [0.14, 0.1], [0.04, 0.13], [0.0, 0.22]], 18), at, Kit.paint(Color("fff0f0")))
	Kit.put(bits, Kit.lathe([[0.0, 0.0], [0.24, 0.0], [0.32, 0.16], [0.28, 0.34], [0.24, 0.34], [0.0, 0.3]], 24), Vector3(-8.03, 0.73, TABLE_Z), Kit.paint(Color("5f86b0")), Vector3.ZERO, Vector3(0.85, 0.62, 0.85)) # 大きなスープ
	for s: float in [-12.0, -1.9]:
		Kit.put(bits, Kit.lathe([[0.0, 0.0], [0.07, 0.0], [0.05, 3.5], [0.0, 3.5]], 10), Vector3(s, 0, 1.0), Kit.paint(Color("8a6040")))
	for i in 19: # つるした灯り
		var u := i / 18.0
		Kit.put(bits, Kit.ball(0.10), Vector3(-12.0 + 10.1 * u, 3.4 - 0.75 * sin(fposmod(u * 3.0, 1.0) * PI), 1.0), Kit.paint([Color("ffb454"), Color("ffd98a"), Color("ff9a6a")][i % 3], 0, Color.WHITE, 1.0, 0.0, 1.7))
	Kit.bake(bits, _feast)
	for i in 4:
		var one := OmniLight3D.new()
		one.position = Vector3(-10.8 + i * 2.7, 2.7, 2.6)
		one.light_color = Color("ffc080")
		one.omni_range = 5.0
		one.light_energy = 1.35
		_feast.add_child(one)
		_strings.append(one)
	for i in 14:
		_steam.append(Kit.put(_feast, Kit.ball(0.07), Vector3.ZERO, Kit.paint(Color("fff3e4"), 0, Color.WHITE, 1.0, 0.0, 0.5)))
	for i in FOLK.size() + 1: # 乾杯のコップ
		var cup := Node3D.new()
		_feast.add_child(cup)
		Kit.put(cup, Kit.lathe([[0.0, 0.0], [0.07, 0.0], [0.09, 0.17], [0.075, 0.17], [0.06, 0.03], [0.0, 0.03]], 16), Vector3.ZERO, Kit.paint(Color("e8b860")))
		_cups.append(cup)


func _make_air() -> void:
	super._make_air()
	for one in get_children():
		if one is WorldEnvironment:
			_env = one.environment
		elif one is DirectionalLight3D:
			_moon2 = one


# ---- 動き ----

func show_at(time: float, delta: float) -> void:
	clock = time
	var feast := time >= E_WIPE + 0.6
	var lit := time >= E_LIGHTS
	_night.visible = not lit
	_bright.visible = lit
	_broken.visible = false
	_built.visible = true
	_feast.visible = feast
	if feast:
		_dine(time)
	else:
		_meet(time)
	for one: Doll in [me] + town:
		one._process(delta if not (one == me and time > E_STUN and time < E_JOY - 0.1) else delta * 0.05)
	_light(time, lit, feast)
	_float(time, feast)
	_view(time)
	card.time = time
	card.queue_redraw()


func _meet(time: float) -> void:
	var walk := clampf(time / E_STOP, 0.0, 1.0)
	me.position = Vector3(lerpf(-13.5, HERO.x, 1.0 - pow(1.0 - walk, 1.25)), 0.05, HERO.z)
	me.speed = 2.0 if walk < 0.97 else 0.0
	me.way = Vector2(1, 0.5)
	if time > E_STOP + 0.2 and time < E_SPARK: # あれ、とあたりを見まわす
		me.way = Vector2(cos((time - E_STOP) * 5.0), 0.7)
	if time > E_LIGHTS + 0.8 and time < E_TALK - 0.3:
		me.way = Vector2(sin((time - E_LIGHTS) * 3.2), 0.75)
	if time > E_STUN - 0.7 and time < E_JOY:
		me.way = Vector2(0.45, 1.0)
	_cue(E_LIGHTS + 0.12, "start", func() -> void: me.play(&"hop"))
	var joy := time > E_JOY
	_smile(me, joy)
	if time > E_STUN and not joy:
		for eye: Node3D in me._eyes:
			eye.scale = Vector3.ONE * (1.0 + 0.6 * go(time, E_STUN, E_STUN + 0.14))
	if joy: # 今度は、自分が飛び上がる番
		var t := time - E_JOY
		var u := fposmod(t, 0.46) / 0.46
		me.position.y += (1.2 if t < 0.46 else 0.5) * sin(u * PI)
		me.rotation.y = TAU * smoothstep(0.0, 0.46, t) if t < 0.46 else 0.0
	for i in town.size():
		var one := town[i]
		var home: Vector3 = FOLK[i][7]
		one.visible = i == 0 and time > E_SPARK - 0.7 or time >= E_LIGHTS - 0.05
		one.position = home
		one.speed = 0.0
		one.way = Vector2(HERO.x - home.x, 0.9 + (HERO.z - home.z) * 0.5)
		if i == 0: # 小さな灯りを持った子が、先に出てくる
			var u := go(time, E_SPARK - 0.7, E_SPARK + 0.5)
			one.position = Vector3(-2.2, _step(-2.2), 0.6).lerp(home, u)
			one.speed = 1.6 if u > 0.01 and u < 0.98 else 0.0
		if time > E_LIGHTS and time < E_LIGHTS + 1.7: # わっ、と迎える
			one.position.y += 0.42 * absf(sin((time - E_LIGHTS) * 7.0 + i * 0.7))
		_cue(E_LIGHTS + 0.05 + 0.03 * i, "wow%d" % i, func() -> void: one.play(&"cheer"))
		if time > E_SAY and time < E_GIVE and i > 0: # 顔を見合わせて、うなずく
			one.way = Vector2(1.0 if i % 2 else -1.0, 0.6)
		_cue(E_SAY + 0.55 + 0.04 * i, "nod%d" % i, func() -> void: one.play(&"hop"))
		_cue(E_GIVE + 0.12 * i, "give%d" % i, func() -> void: one.play(&"cast"))
		if joy:
			one.position.y += 0.40 * absf(sin((time - E_JOY) * 6.6 + i * 0.9))
			_cue(E_JOY + 0.1 + 0.05 * i, "clap%d" % i, func() -> void: one.play(&"clap" if i % 3 else &"cheer"))
			_cue(E_JOY + 1.0 + 0.05 * i, "clap2%d" % i, func() -> void: one.play(&"clap"))


## 食卓の席
static func seat(i: int) -> Vector3:
	var at: Vector2 = FOLK[i][8]
	return Vector3(at.x, 0.05, TABLE_Z + (-0.95 if at.y > 0.0 else 0.98))


func _dine(time: float) -> void:
	_smile(me, true)
	me.rotation = Vector3.ZERO
	me.position = Vector3(-7.4, 0.05, TABLE_Z - 0.98)
	me.speed = 0.0
	me.way = Vector2(0.35 * sin(time * 0.9), 1.0)
	var up := go(time, E_TOAST, E_TOAST + 0.3) * (1.0 - go(time, E_TOAST + 1.5, E_TOAST + 1.9))
	for i in town.size() + 1:
		var one: Doll = me if i == town.size() else town[i]
		if i < town.size():
			one.visible = true
			one.speed = 0.0
			one.position = seat(i)
			var side: float = 1.0 if FOLK[i][8].y > 0.0 else -1.0
			var talk := sin(time * 0.8 + i * 1.9)
			one.way = Vector2(talk * 0.9, side)
			if time > E_RISE + 0.6: # 空を見上げる
				one.way = Vector2(0.6 + 0.2 * talk, -0.8)
			one.position.y += 0.10 * absf(sin(time * 5.0 + i * 1.3)) * float(int(time * 0.7 + i * 0.6) % 3 == 0)
		elif time > E_RISE + 0.6:
			me.way = Vector2(0.6, -0.8)
		_cue(E_TOAST + 0.02 * i, "toast%d" % i, func() -> void: one.play(&"cheer"))
		_cue(E_FEAST + 1.2 + 0.7 * (i % 5), "chat%d" % i, func() -> void: one.play(&"hop" if i % 2 else &"clap"))
		var base := one.position * Vector3(1, 0, 1)
		var front := 0.42 if one.way.y > 0.0 or i == town.size() else -0.42
		_cups[i].position = Vector3(base.x + 0.24, 0.73, TABLE_Z + (-0.42 if base.z < TABLE_Z else 0.42)).lerp(base + Vector3(0.46, 1.4 * one.scale.y, front * 0.8), up)
		_cups[i].rotation.z = 0.25 * up * sin(time * 14.0)


func _light(time: float, lit: bool, feast: bool) -> void:
	var on := go(time, E_LIGHTS, E_LIGHTS + 0.5) if lit else 0.0
	_env.ambient_light_energy = lerpf(0.22, 0.60, on)
	_env.ambient_light_color = Color("7f80c8").lerp(Color("b8a4d8"), on)
	_env.fog_light_color = Color("3a3a70").lerp(Color("a87aa8"), on)
	var sky: ProceduralSkyMaterial = _env.sky.sky_material
	sky.sky_top_color = Color("1c1f4a").lerp(Color("2c2f66"), on)
	sky.sky_horizon_color = Color("4a4478").lerp(Color("c88490"), on)
	sky.ground_horizon_color = sky.sky_horizon_color
	_moon2.light_energy = lerpf(0.34, 0.5, on)
	for one in _built.get_children():
		if one is OmniLight3D:
			one.light_energy = 1.3 * on
	var joy := 0.0
	if time > E_JOY and not feast:
		joy = 0.5 + 0.7 * exp(-(time - E_JOY) * 1.6)
	_warm.position = (me.position if not feast else Vector3(-7.2, 0, 2.6)) + Vector3(0.2, 2.0, 2.2)
	_warm.light_energy = (0.15 + 0.75 * on + joy) if not feast else 0.8
	_warm.omni_range = 8.0
	_hand.visible = time > E_SPARK - 0.7 and not feast
	_hand.position = town[0].position + Vector3(-0.32, 0.72, 0.28)
	_hand_light.light_energy = (1.7 + 0.15 * sin(time * 9.0)) * go(time, E_SPARK - 0.7, E_SPARK)
	_beam.rotation.y = 0.5 + time * 0.42


func _float(time: float, feast: bool) -> void:
	# かごと、みんなから集まるお金
	_basket.visible = time > E_GIVE - 0.5 and not feast
	_basket.position = town[0].position * Vector3(1, 0, 1) + Vector3(-0.42, 0.42, 0.42)
	_hand.position.x += 0.62 * float(time > E_GIVE - 0.5)
	for i in _coins.size():
		var who := i % 11
		var u := clampf((time - E_GIVE - 0.12 - 0.12 * who - 0.035 * (i / 11)) / 0.6, 0.0, 1.0)
		_coins[i].visible = u > 0.0 and u < 1.0 and not feast
		var from := town[who].position + Vector3(0.0, 0.85, 0.25)
		_coins[i].position = from.lerp(_basket.position + Vector3(0, 0.25, 0), u) + Vector3(0, (0.9 + 0.08 * who) * sin(u * PI), 0.1 * sin(i * 2.4))
		_coins[i].rotation = Vector3(u * 9.0 + i, u * 6.0, i)
	var at := E_LIGHTS + 0.05
	var where := Vector3(-5.6, 1.9, 0.4)
	if time > E_JOY:
		at = E_JOY
	if time > E_TOAST:
		at = E_TOAST + 0.25
		where = Vector3(-7.2, 2.0, 1.8)
	for i in _petals.size():
		var t := time - at - 0.004 * i
		_petals[i].visible = t > 0.0 and t < 2.8
		var a := i * 2.4
		var out := (0.8 + 3.6 * fposmod(i * i * 0.271, 1.0)) * (1.0 - exp(-t * 2.4))
		_petals[i].position = where + Vector3(cos(a) * out, 1.4 * (1.0 - exp(-t * 3.5)) * fposmod(i * 0.618, 1.0) - 0.42 * t * t + 0.2, sin(a) * out * 0.35)
		_petals[i].rotation = Vector3(t * 5.0 + i, t * 3.0, i)
		_petals[i].scale = Vector3.ONE * (1.0 - smoothstep(2.0, 2.8, t))
	for i in _shine.size():
		var z := fposmod(i * 0.618 * 18.0 + time * 0.8, 18.0) - 10.0
		_shine[i].position = Vector3(-1.5 + 3.0 * fposmod(i * i * 0.271, 1.0), -0.63, z)
		_shine[i].scale = Vector3(0.5 + absf(sin(time * 1.8 + i)), 1, 1)
	for i in _steam.size():
		var u := fposmod(time * 0.45 + i * 0.37, 1.0)
		_steam[i].position = Vector3(-8.03 + 0.08 * sin(i * 2.4 + u * 4.0), 0.98 + 0.55 * u, TABLE_Z)
		_steam[i].scale = Vector3.ONE * (0.3 + 0.8 * u) * (1.0 - u)
	for i in _sky_lamps.size(): # 願いの灯りが、空へ上がる
		var t := time - E_RISE - 0.11 * i
		_sky_lamps[i].visible = t > 0.0
		var x := -13.0 + 23.0 * fposmod(i * 0.618, 1.0)
		var z := -2.5 - 15.0 * fposmod(i * i * 0.271, 1.0)
		_sky_lamps[i].position = Vector3(x + 0.35 * sin(time * 0.7 + i), 0.9 + 1.25 * t + 0.05 * t * t, z)
		_sky_lamps[i].scale = Vector3.ONE * (1.0 + 0.4 * fposmod(i * 0.77, 1.0)) * minf(1.0, t * 3.0)


func _view(time: float) -> void:
	var keys := [[0.0, Vector3(-7.6, 2.3, 11.8), Vector3(-7.4, 1.0, 0)], [3.8, Vector3(-5.6, 1.9, 8.8), Vector3(-5.2, 0.95, 0)], [6.3, Vector3(-5.2, 1.7, 7.4), Vector3(-4.9, 0.95, 0.6)], [6.75, Vector3(-5.9, 2.1, 10.6), Vector3(-5.9, 1.05, 0)],
		[8.4, Vector3(-5.8, 1.9, 9.6), Vector3(-5.8, 1.0, 0)], [9.6, Vector3(-4.9, 1.6, 7.0), Vector3(-4.9, 0.95, 0.8)], [12.9, Vector3(-4.9, 1.6, 6.8), Vector3(-4.9, 0.95, 0.8)], [14.1, Vector3(-5.9, 2.1, 10.0), Vector3(-5.9, 1.15, 0)], [15.7, Vector3(-5.8, 1.9, 8.8), Vector3(-5.7, 1.05, 0.4)],
		[16.4, Vector3(-5.4, 1.35, 4.9), Vector3(-5.45, 0.95, 1.2)], [17.05, Vector3(-5.4, 1.3, 4.5), Vector3(-5.5, 0.95, 1.2)], [17.4, Vector3(-5.8, 2.0, 9.4), Vector3(-5.8, 1.35, 0)], [19.6, Vector3(-5.8, 2.1, 10.0), Vector3(-5.8, 1.2, 0)],
		[19.65, Vector3(-10.6, 1.75, 6.6), Vector3(-9.6, 0.95, 1.6)], [23.9, Vector3(-5.2, 1.75, 6.6), Vector3(-5.6, 0.95, 1.6)], [25.0, Vector3(-7.2, 1.9, 7.9), Vector3(-7.2, 1.15, 1.6)], [26.6, Vector3(-7.0, 2.0, 8.6), Vector3(-6.9, 1.2, 1.4)], [34.0, Vector3(-3.6, 6.2, 19.5), Vector3(-2.6, 3.7, -8)]]
	for i in keys.size() - 1:
		if time <= keys[i + 1][0]:
			var u := smoothstep(keys[i][0], keys[i + 1][0], time)
			_camera.position = (keys[i][1] as Vector3).lerp(keys[i + 1][1], u)
			_camera.look_at((keys[i][2] as Vector3).lerp(keys[i + 1][2], u))
			break
	_camera.fov = 34.0
