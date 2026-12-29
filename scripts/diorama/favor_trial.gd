class_name FavorTrial
extends Node3D
## 見た目の確認用。「住民のお願い」の1つ目。橋が壊れて、川の向こうの友達に会えない子ども。
## 近づく → 困りごとが分かる → 「出すよ」→ 一瞬止まる → 大喜び → 人が集まる → つぎの夜、橋がかかっている。
## 一番の見せ場は、完成ではなく「出すよ」と言った時。経過秒だけで決まり、音は tools/make_favor_sound.py。

const ARRIVE := 2.7
const TURN := 2.9          ## 子どもがこちらを向く
const ASK := 3.3
const PICK := 5.3          ## 「出すよ」を選ぶ
const SAY := 6.1           ## 押す。お金を全額わたす
const STUN := 6.6          ## 目を丸くして、止まる
const JOY := 7.7           ## 飛び上がる
const HUG := 9.0
const SHOUT := 10.2        ## 友達に知らせる
const WIPE := 12.0
const NEXT := 13.5         ## つぎの夜
const MEET := 14.9         ## 橋の真ん中で会う
const END := 18.6
const PRICE := 800
const HAVE := 1240

var clock := 0.0
var me: Doll
var kid: Doll
var pal: Doll
var card: FavorCard
var lights: FavorLights
var _folk: Array[Doll] = []
var _wide := {}             ## 目を丸くした時と、笑った時の目
var _broken := Node3D.new()
var _built := Node3D.new()
var _petals: Array[MeshInstance3D] = []
var _coins: Array[MeshInstance3D] = []
var _shine: Array[MeshInstance3D] = []
var _warm: OmniLight3D
var _camera: Camera3D
var _done := {}
var _into: Node3D = self      ## 街を組み付ける所


func _ready() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_4X
	Kit.night = 1.0
	_make_place()
	_make_bridge()
	_make_air()
	me = _doll({ cloth = "eee0c4", hat = "cap", tint = "e0604c", extra = "scarf", head = "round", eyes = "tall" }, 1.15)
	kid = _doll({ cloth = "f2b84a", hat = "", extra = "", skin = "f4b8a8", head = "cat", eyes = "shiny" }, 0.86)
	pal = _doll({ cloth = "7fb8e0", hat = "", extra = "", skin = "b9d98a", head = "bunny", eyes = "shiny" }, 0.86)
	_folk.append(_doll({ cloth = "eeb06a", hat = "chef", extra = "apron", head = "round", eyes = "smile" }, 1.2))
	_folk.append(_doll({ cloth = "b797d6", hat = "straw", tint = "8f6fbe", extra = "", skin = "f6d9c0", head = "bear", eyes = "smile" }, 1.15))
	_folk.append(_doll({ cloth = "8cbf7c", hat = "hood", tint = "67a066", extra = "", skin = "8fd0dc", head = "drop", eyes = "smile" }, 1.05))
	for one: Doll in [kid, pal]:
		_wide[one] = _add_smile(one)
	for i in 60:
		_petals.append(_bit(Kit.block(Vector3(0.09, 0.06, 0.012), 0.004), [Color("ffd26a"), Color("ff9fae"), Color("fff3d0"), Color("9fd8c0")][i % 4], 0.7))
	for i in 24:
		_coins.append(_bit(Kit.lathe([[0.0, 0.0], [0.1, 0.0], [0.1, 0.035], [0.0, 0.035]], 14), Color("f6c945"), 0.6))
	for i in 26: # 川のきらめき
		_shine.append(_bit(Kit.block(Vector3(0.34, 0.012, 0.03), 0.004), Color("ffd9a8"), 0.9))
	var layer := CanvasLayer.new()
	add_child(layer)
	lights = FavorLights.new()
	lights.stage = self
	layer.add_child(lights)
	card = FavorCard.new()
	card.ask = ASK
	card.pick = PICK
	card.say = SAY
	card.hide = STUN + 0.25
	card.wipe = WIPE
	card.next = NEXT
	card.price = PRICE
	card.lines = [
		[ASK, SAY + 0.3, func() -> Vector2: return on_screen(kid.position + Vector3(0.0, 1.42, 0.2)) + Vector2(150, -34), ["橋をなおして、", "むこうの子と遊びたいんだ"]],
		[SHOUT + 0.35, WIPE - 0.15, func() -> Vector2: return on_screen(kid.position * Vector3(1, 0, 1) + Vector3(0.1, 1.75, 0.2)) + Vector2(20, -60), ["橋、なおるって！"]]]
	layer.add_child(card)
	show_at(0.0, 0.0)


func _doll(look: Dictionary, big: float) -> Doll:
	var one := Doll.new()
	add_child(one)
	one.dress(look)
	one.scale = Vector3.ONE * big
	one.set_process(false)
	return one


func _add_smile(one: Doll) -> Array:
	var out := []
	for x: float in [-1.0, 1.0]:
		var eye := one._make_eye(x, "smile")
		eye.visible = false
		out.append(eye)
	return out


func _smile(one: Doll, on: bool, size := 1.0) -> void:
	for eye: Node3D in _wide[one]:
		eye.visible = on
	for eye: Node3D in one._eyes:
		eye.visible = not on
		eye.scale *= size


func _bit(mesh: Mesh, color: Color, power: float) -> MeshInstance3D:
	var one := Kit.put(self, mesh, Vector3(0, -90, 0), Kit.paint(color, 0, Color.WHITE, 1.0, 0.0, power))
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return one


func _make_place() -> void:
	var bits := Node3D.new()
	var grass := Kit.paint(Color("86a878"), 4, Color("6f9468"))
	var path := Kit.paint(Color("d8c4a4"), 1, Color("a89880"), 1.3, 0.1)
	for s: float in [-1.0, 1.0]:
		Kit.put(bits, Kit.block(Vector3(24, 3.0, 44), 0.1), Vector3(s * 14.0, -1.5, -10), grass)
		Kit.put(bits, Kit.block(Vector3(12, 0.1, 2.0), 0.04), Vector3(s * 8.2, 0.0, 0.2), path)
		for i in 26: # 岸の石
			var z := 7.0 - i * 0.72
			Kit.put(bits, Kit.ball(0.3 + 0.08 * (i % 3)), Vector3(s * (2.05 + 0.08 * (i % 2)), -0.12, z), Kit.paint(Color("a8a0b0").darkened(0.05 * (i % 3))), Vector3(0, i * 40, 0), Vector3(1.0, 0.7, 1.1))
	var water := Kit.paint(Color("4a6fb8"), 4, Color("6f8fd0"), 0.35, 0.05, 0.12)
	Kit.put(bits, Kit.block(Vector3(5.4, 0.2, 60), 0.01), Vector3(0, -0.75, -12), water)
	var faces := [Color("f6e2c0"), Color("f2cdb0"), Color("e6dcc8"), Color("f0d8a8")]
	var roofs := [Color("d8705a"), Color("5f8fc0"), Color("7fae78"), Color("c8688a")]
	for i in 6:
		var x: float = [-11.5, -7.4, -4.0, 4.4, 8.0, 12.0][i]
		var home := Kit.house(bits, Vector3(x, 0, -5.0 - 1.4 * (i % 2)), [14, 6, 10, -10, -6, -14][i], 2.9, 2.2, 2.6, faces[i % 4], roofs[(i * 3) % 4], 1.4)
		Kit.door(home, Vector3(-0.55, 0, 0.0), Color("9a6a48"))
		Kit.window(home, Vector3(0.7, 1.2, 0.05), 0.7, 0.8, true)
	for one: Array in [[-9.6, -3.0, 1.0], [-2.9, -9.0, 1.3], [3.2, -8.6, 1.2], [10.0, -3.2, 1.05], [6.2, -10.0, 1.4], [-6.0, -10.5, 1.4]]:
		Kit.tree(bits, Vector3(one[0], 0, one[1]), one[2], int(absf(one[0])) % 2, Color("7fa878"))
	for x: float in [-6.4, 6.0]:
		Kit.lamp(bits, Vector3(x, 0, -1.5))
	for x: float in [-7.8, -3.4, 4.9, 7.6]:
		Kit.pot(bits, Vector3(x, 0, -2.6), 0.9, [Color("f0a0a8"), Color("ffd26a")][int(absf(x)) % 2])
	Kit.bake(bits, _into)
	for x: float in [-6.4, 6.0]:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(x, 2.5, -0.9)
		lamp.light_color = Color("ffc070")
		lamp.light_energy = 2.0
		lamp.omni_range = 6.5
		_into.add_child(lamp)


static func arch_at(x: float) -> float:
	return 0.08 + 0.72 * maxf(0.0, cos(clampf(x / 2.75, -1.0, 1.0) * PI / 2.0))


func _make_bridge() -> void:
	add_child(_broken)
	add_child(_built)
	var wood := Kit.paint(Color("a87850"), 0, Color.WHITE, 1.0, 0.2)
	var old := Kit.paint(Color("8a6a54"), 0, Color.WHITE, 1.0, 0.24)
	var bits := Node3D.new()
	for s: float in [-1.0, 1.0]: # 壊れた橋。両はしだけが残り、板が折れている
		for i in 2:
			Kit.put(bits, Kit.block(Vector3(0.34, 0.1, 1.5), 0.03), Vector3(s * (2.3 - i * 0.38), 0.05 - 0.07 * i, 0.2), old, Vector3(0, 0, -s * 8.0 * i))
		Kit.put(bits, Kit.block(Vector3(0.36, 0.1, 0.8), 0.03), Vector3(s * 1.5, -0.16, 0.45), old, Vector3(10, 16 * s, -s * 32))
		for z: float in [-0.55, 0.95]:
			Kit.put(bits, Kit.block(Vector3(0.14, 1.0 if z < 0.0 else 0.62, 0.14), 0.04), Vector3(s * 2.3, 0.4 if z < 0.0 else 0.24, z), old, Vector3(0, 0, s * (4 if z < 0.0 else -12)))
	Kit.put(bits, Kit.block(Vector3(1.3, 0.09, 0.3), 0.03), Vector3(0.5, -0.62, 1.7), old, Vector3(0, 24, 4))
	Kit.put(bits, Kit.block(Vector3(0.9, 0.09, 0.26), 0.03), Vector3(-0.7, -0.62, -1.2), old, Vector3(0, -38, -3))
	Kit.bake(bits, _broken)
	bits = Node3D.new()
	for i in 17: # 新しい橋。丸くふくらんだ木の橋
		var x := -2.72 + i * 0.34
		Kit.put(bits, Kit.block(Vector3(0.32, 0.12, 1.7), 0.04), Vector3(x, arch_at(x) - 0.06, 0.2), wood, Vector3(0, 0, rad_to_deg(atan((arch_at(x + 0.1) - arch_at(x - 0.1)) / 0.2))))
	for z: float in [-0.62, 1.02]:
		for i in 7:
			var x := -2.55 + i * 0.85
			Kit.put(bits, Kit.block(Vector3(0.12, 0.72, 0.12), 0.04), Vector3(x, arch_at(x) + 0.34, z), Kit.paint(Color("f2e2c4")))
		for i in 16:
			var x := -2.55 + (i + 0.5) * 0.319
			Kit.put(bits, Kit.block(Vector3(0.36, 0.11, 0.13), 0.04), Vector3(x, arch_at(x) + 0.70, z), Kit.paint(Color("d8604c")), Vector3(0, 0, rad_to_deg(atan((arch_at(x + 0.1) - arch_at(x - 0.1)) / 0.2))))
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.62, 1.02]: # ちょうちん
			Kit.put(bits, Kit.block(Vector3(0.13, 1.7, 0.13), 0.04), Vector3(s * 2.72, 0.85, z), Kit.paint(Color("f2e2c4")))
			Kit.put(bits, Kit.ball(0.19), Vector3(s * 2.72, 1.78, z), Kit.paint(Color("ffb454"), 0, Color.WHITE, 1.0, 0.0, 1.7))
	for i in 9: # 開通のお祝いの旗
		var u := i / 8.0
		Kit.put(bits, Kit.extrude(PackedVector2Array([Vector2(-0.14, 0), Vector2(0.14, 0), Vector2(0, -0.3)]), 0.02, 0.005), Vector3(-2.6 + 5.2 * u, 1.72 - 0.0 * u + 0.35 * sin(u * PI), -0.62), Kit.paint([Color("f0c24a"), Color("e0604c"), Color("6ea3d6"), Color("8cbf7c")][i % 4]))
	Kit.bake(bits, _built)
	for s: float in [-1.0, 1.0]:
		var glow := OmniLight3D.new()
		glow.position = Vector3(s * 2.4, 1.7, 1.2)
		glow.light_color = Color("ffb870")
		glow.light_energy = 1.3
		glow.omni_range = 4.0
		_built.add_child(glow)


func _make_air() -> void:
	var tone := ProceduralSkyMaterial.new()
	tone.sky_top_color = Color("2c2f66")
	tone.sky_horizon_color = Color("d98f8a")
	tone.sky_curve = 0.12
	tone.ground_horizon_color = Color("d98f8a")
	tone.ground_bottom_color = Color("5a4a86")
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.sky_material = tone
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("a8a0dc")
	e.ambient_light_energy = 0.55
	e.ssao_enabled = true
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = Color("a87aa8")
	e.fog_depth_begin = 15.0
	e.fog_depth_end = 60.0
	e.fog_density = 0.6
	e.fog_sky_affect = 0.1
	e.glow_enabled = true
	e.glow_intensity = 0.55
	e.glow_bloom = 0.05
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.1
	var world := WorldEnvironment.new()
	world.environment = e
	add_child(world)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-40, -40, 0)
	moon.light_color = Color("b8b4ff")
	moon.light_energy = 0.5
	moon.shadow_enabled = true
	moon.shadow_blur = 1.6
	moon.directional_shadow_max_distance = 34.0
	add_child(moon)
	_warm = OmniLight3D.new()
	_warm.light_color = Color("ffc890")
	_warm.omni_range = 7.0
	add_child(_warm)
	_camera = Camera3D.new()
	add_child(_camera)
	_camera.make_current()


# ---- 動き ----

static func go(time: float, from: float, to: float) -> float:
	return smoothstep(0.0, 1.0, clampf((time - from) / (to - from), 0.0, 1.0))


static func purse(time: float) -> int:
	return HAVE - int(PRICE * clampf((time - SAY - 0.1) / 0.6, 0.0, 1.0))


func _cue(at: float, name: String, act: Callable) -> void:
	if clock >= at and not _done.has(name):
		_done[name] = true
		act.call()


func _process(delta: float) -> void:
	show_at(clock + delta, delta)


func show_at(time: float, delta: float) -> void:
	clock = time
	var later := time >= WIPE + 0.6 # 幕がおりている間に、つぎの夜へ
	_broken.visible = not later
	_built.visible = later
	if later:
		_act_next(time)
	else:
		_act(time)
	for one: Doll in [me, kid, pal] + _folk:
		one._process(delta if not (one == kid and time > STUN and time < JOY - 0.12) else delta * 0.05)
	_fly(time)
	_look(time)
	lights.time = time
	lights.queue_redraw()
	card.time = time
	card.purse = purse(time)
	card.queue_redraw()


func _act(time: float) -> void:
	# 主人公。歩いてきて、子どもの前で止まる
	var walk := clampf(time / ARRIVE, 0.0, 1.0)
	me.position = Vector3(lerpf(-9.5, -4.35, 1.0 - pow(1.0 - walk, 1.3)), 0.05, 0.5)
	me.speed = 2.0 if walk < 0.97 else 0.0
	me.way = Vector2(1, 0.45)
	_cue(SAY, "say", func() -> void: me.play(&"cast"))
	_cue(HUG + 0.12, "hugged", func() -> void: me.play(&"hop"))
	_cue(10.6, "me clap", func() -> void: me.play(&"clap"))
	# 子ども
	var home := Vector3(-2.75, 0.05, 0.55)
	kid.position = home
	kid.speed = 0.0
	kid.way = Vector2(1, 0.25) if time < TURN else Vector2(-1, 0.55)
	for i in 4: # 向こう岸へ手を振る。返事も来る
		_cue(0.3 + i * 0.72, "wave%d" % i, func() -> void: kid.play(&"clap" if i % 2 else &"hop"))
		_cue(0.62 + i * 0.72, "reply%d" % i, func() -> void: pal.play(&"hop" if i % 2 else &"clap"))
	var happy := time > JOY
	_smile(kid, happy)
	if time > STUN and time < JOY: # 目を丸くする
		for eye: Node3D in kid._eyes:
			eye.scale = Vector3.ONE * (1.0 + 0.55 * go(time, STUN, STUN + 0.12))
		kid.position.y += 0.10 * exp(-(time - STUN) * 9.0) * sin((time - STUN) * 30.0)
	if happy:
		var t := time - JOY
		if time < HUG - 0.45: # 高く飛んで、くるっと回る
			var u := fposmod(t, 0.42) / 0.42
			kid.position.y += (1.25 if t < 0.42 else 0.55) * sin(u * PI)
			kid.rotation.y = TAU * smoothstep(0.0, 0.42, t) if t < 0.42 else 0.0
		elif time < SHOUT: # 主人公に飛びつく
			kid.rotation.y = 0.0
			var u := go(time, HUG - 0.45, HUG)
			kid.position = home.lerp(Vector3(-3.72, 0.05, 0.72), u) + Vector3(0, 0.5 * sin(u * PI), 0)
			kid.speed = 3.0 if u < 1.0 else 0.0
			if u >= 1.0:
				kid.position.y += 0.07 * absf(sin(time * 13.0))
		else: # 岸へ走って、友達に知らせる
			var u := go(time, SHOUT, SHOUT + 0.5)
			kid.position = Vector3(-3.72, 0.05, 0.72).lerp(home + Vector3(0.1, 0, 0), u)
			kid.way = Vector2(1, 0.3)
			kid.speed = 3.0 if u < 1.0 else 0.0
			if u >= 1.0:
				kid.position.y += 0.5 * absf(sin((time - SHOUT) * 7.5))
	if time > HUG and time < SHOUT:
		me.position.x += 0.12 * exp(-(time - HUG) * 5.0) * sin((time - HUG) * 20.0)
	# 友達。知らせを聞いて、大喜び
	pal.position = Vector3(2.85, 0.05, 0.5)
	pal.way = Vector2(-1, 0.3)
	pal.speed = 0.0
	var told := time > SHOUT + 0.75
	_smile(pal, told)
	if told:
		pal.position.y += 0.75 * absf(sin((time - SHOUT - 0.75) * 7.0))
	elif time > JOY and time < JOY + 1.2: # 何かあったのかと、背伸びする
		pal.position.y += 0.10 * absf(sin(time * 8.0))
	# 声を聞いて、近所の人が集まる
	for i in 3:
		var from: Vector3 = [Vector3(-10.5, 0.05, -1.2), Vector3(-6.0, 0.05, -4.4), Vector3(-10.0, 0.05, 2.0)][i]
		var to: Vector3 = [Vector3(-5.75, 0.05, -0.75), Vector3(-4.1, 0.05, -1.25), Vector3(-6.1, 0.05, 1.35)][i]
		var u := go(time, JOY + 0.55 + i * 0.2, JOY + 1.9 + i * 0.2)
		_folk[i].position = from.lerp(to, u)
		_folk[i].speed = 3.0 if u > 0.0 and u < 1.0 else 0.0
		_folk[i].visible = time > JOY + 0.3
		_folk[i].way = Vector2(1, 0.5)
		if u >= 1.0:
			_folk[i].position.y += 0.16 * absf(sin(time * 6.5 + i * 1.3))
			_cue(JOY + 2.15 + i * 0.2, "folk%d" % i, func() -> void: _folk[i].play(&"clap"))
			_cue(JOY + 3.2 + i * 0.2, "folk2%d" % i, func() -> void: _folk[i].play(&"clap"))


func _act_next(time: float) -> void:
	_smile(kid, true)
	_smile(pal, true)
	kid.rotation.y = 0.0
	var t := time - NEXT
	# 両側から走ってきて、真ん中で会う
	var u := clampf(t / (MEET - NEXT), 0.0, 1.0)
	var x := lerpf(6.0, 0.36, 1.0 - pow(1.0 - u, 1.15))
	kid.position = Vector3(-x, _step(-x), 0.3)
	pal.position = Vector3(x, _step(x), 0.1)
	kid.way = Vector2(1, 0.4)
	pal.way = Vector2(-1, 0.4)
	for one: Doll in [kid, pal]:
		one.speed = 3.0 if u < 1.0 else 0.0
	if time > MEET: # 手を取って、くるくる回る
		var a := (time - MEET) * 4.2
		var on := go(time, MEET + 0.15, MEET + 0.6)
		var spin := a * on
		for i in 2:
			var one: Doll = [kid, pal][i]
			var side := Vector2.from_angle(spin + (PI if i == 0 else 0.0)) * 0.40
			one.position = Vector3(side.x, _step(side.x) + 0.32 * absf(sin((time - MEET) * 6.4)), 0.2 + side.y * 0.8)
			one.way = Vector2(-side.x, -side.y + 0.1)
	# 主人公と近所の人は、見守る
	me.position = Vector3(lerpf(-8.0, -4.2, go(t, 0.3, 2.4)), 0.05, 1.1)
	me.speed = 2.0 if t > 0.3 and t < 2.25 else 0.0
	me.way = Vector2(1, 0.4)
	_cue(MEET + 1.3, "end clap", func() -> void: me.play(&"clap"))
	for i in 3: # 街の人も、さっそく使っている
		var from: float = [7.5, -7.4, 9.0][i]
		var dir: float = [-1.0, 1.0, -1.0][i]
		var px := from + dir * 0.75 * maxf(0.0, t)
		if i == 1:
			px = minf(px, -5.6)
		else:
			px = maxf(px, 3.5 + 0.9 * i)
		_folk[i].visible = true
		_folk[i].position = Vector3(px, _step(px), [-0.35, -0.6, 1.2][i])
		_folk[i].way = Vector2(dir, 0.5)
		_folk[i].speed = 1.5 if absf(px - (-5.6 if i == 1 else 3.5 + 0.9 * i)) > 0.01 else 0.0
	pal.visible = true


static func _step(x: float) -> float:
	return maxf(0.05, arch_at(x)) if absf(x) < 2.75 else 0.05


func _fly(time: float) -> void:
	for i in _coins.size(): # お金を全額、手わたす
		var u := clampf((time - SAY - 0.12 - i * 0.02) / 0.42, 0.0, 1.0)
		_coins[i].visible = u > 0.0 and u < 1.0
		var from := me.position + Vector3(0.35, 0.95, 0.3)
		var to := kid.position + Vector3(-0.25, 0.55, 0.3)
		_coins[i].position = from.lerp(to, u) + Vector3(0, 0.75 * sin(u * PI), 0.12 * sin(i * 2.4))
		_coins[i].rotation = Vector3(u * 9.0 + i, u * 6.0, i)
	var at := JOY if time < WIPE else MEET + 0.1
	var where := Vector3(-2.75, 1.1, 0.6) if time < WIPE else Vector3(0, 1.6, 0.3)
	for i in _petals.size():
		var t := time - at - 0.004 * i
		_petals[i].visible = t > 0.0 and t < 2.6
		var a := i * 2.4
		var out := (0.6 + 2.0 * fposmod(i * i * 0.271, 1.0)) * (1.0 - exp(-t * 2.6))
		_petals[i].position = where + Vector3(cos(a) * out, 1.5 * (1.0 - exp(-t * 3.5)) * fposmod(i * 0.618, 1.0) - 0.42 * t * t + 0.3, sin(a) * out * 0.6)
		_petals[i].rotation = Vector3(t * 5.0 + i, t * 3.0, i)
		_petals[i].scale = Vector3.ONE * (1.0 - smoothstep(1.8, 2.6, t))
	for i in _shine.size():
		var z := fposmod(i * 0.618 * 18.0 + time * 0.8, 18.0) - 10.0
		_shine[i].position = Vector3(-1.5 + 3.0 * fposmod(i * i * 0.271, 1.0), -0.63, z)
		_shine[i].scale = Vector3(0.5 + absf(sin(time * 1.8 + i)), 1, 1)
	var joy := 0.0
	if time > JOY and time < WIPE:
		joy = 0.6 + 0.8 * exp(-(time - JOY) * 1.6)
	elif time > MEET:
		joy = 0.5 + 0.7 * exp(-(time - MEET) * 1.6)
	_warm.position = (kid.position if time < WIPE else Vector3(0, 0.6, 0)) + Vector3(0.0, 1.8, 1.8)
	_warm.light_energy = 0.55 + joy


func _look(time: float) -> void:
	# [秒, カメラ, 見る所]
	var keys := [[0.0, Vector3(-0.8, 2.3, 11.8), Vector3(-0.8, 0.9, 0)], [2.4, Vector3(-0.9, 2.1, 10.4), Vector3(-0.9, 0.95, 0)], [3.4, Vector3(-3.3, 1.7, 7.6), Vector3(-3.35, 0.95, 0)], [6.2, Vector3(-3.3, 1.65, 7.2), Vector3(-3.35, 0.95, 0)],
		[6.9, Vector3(-3.0, 1.15, 4.3), Vector3(-2.85, 0.82, 0.3)], [7.66, Vector3(-2.95, 1.1, 3.9), Vector3(-2.8, 0.82, 0.3)], [7.95, Vector3(-3.1, 1.6, 7.4), Vector3(-3.0, 1.25, 0)], [9.2, Vector3(-3.9, 1.6, 7.0), Vector3(-3.9, 1.0, 0)],
		[10.3, Vector3(-3.4, 1.7, 7.8), Vector3(-3.5, 1.0, 0)], [11.2, Vector3(-1.4, 2.2, 11.6), Vector3(-1.4, 1.0, 0)], [12.5, Vector3(-1.4, 2.3, 12.0), Vector3(-1.4, 1.0, 0)],
		[12.55, Vector3(0.0, 2.5, 13.0), Vector3(0, 1.0, 0)], [14.9, Vector3(0.0, 2.0, 9.0), Vector3(0, 1.15, 0)], [16.2, Vector3(0.0, 1.9, 8.2), Vector3(0, 1.2, 0)], [18.6, Vector3(-0.6, 3.0, 13.6), Vector3(-0.2, 1.1, 0)]]
	for i in keys.size() - 1:
		if time <= keys[i + 1][0]:
			var u := smoothstep(keys[i][0], keys[i + 1][0], time)
			_camera.position = (keys[i][1] as Vector3).lerp(keys[i + 1][1], u)
			_camera.look_at((keys[i][2] as Vector3).lerp(keys[i + 1][2], u))
			break
	_camera.fov = 34.0


func on_screen(at: Vector3) -> Vector2:
	return _camera.unproject_position(at) * Vector2(1280, 720) / get_viewport().get_visible_rect().size
