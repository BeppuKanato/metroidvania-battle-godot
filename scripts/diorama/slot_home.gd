class_name SlotHome
extends Node3D
## 見た目の確認用。スロットの「英雄の帰還」。負けた所で連勝が終わり、夕焼けの城下を、歓声の中で帰る。
## 経過秒だけで決まる。音は tools/make_slot_end_sound.py が同じ秒で作る。

const WALK := 0.0           ## 歩きだす
const STAND := 4.6          ## 立ち止まる
const TITLE := 4.9          ## 「英雄の帰還」
const RAISE := 5.1          ## 剣を掲げる
const TALLY := 6.3          ## 何連勝、何枚
const DONE := 7.7           ## 数え終わる
const END := 10.5
const WHOLE := 10         ## 最後の階。ここまで勝つとダンジョン制覇
static var streak := 8
static var total := 9100

var clock := 0.0
var me: Doll
var lights: SlotHomeLights
var words: SlotHomeWords
var _cape: Node3D
var _crowd: Array[Doll] = []
var _homes: Array[Vector3] = []
var _bits3: Array[MeshInstance3D] = []
var _birds: Array[MeshInstance3D] = []
var _camera: Camera3D
var _done := {}


func _ready() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_4X
	Kit.night = 0.0
	_make_town()
	_make_air()
	me = SlotFinish.make_me(self, { cloth = "ffd86a", hat = "crown", eyes = "smile" }, "e0303c", "heavy")
	me._heavy = true
	me.set_process(false)
	me.scale = Vector3.ONE * 1.45
	_cape = me.get_meta("cape")
	var random := RandomNumberGenerator.new()
	random.seed = 8
	var hats := ["", "", "cap", "witch", "chef", "straw", "hood", "ears"]
	var cloths := ["eeb06a", "6ea3d6", "8cbf7c", "b797d6", "f0a0a8", "f2d27a", "7fc8c0", "e88a6a"]
	for i in 30: # 道の両がわの人たち
		var one := Doll.new()
		add_child(one)
		var hat: String = hats[random.randi() % hats.size()]
		one.dress({ cloth = cloths[random.randi() % 8], hat = hat, tint = cloths[random.randi() % 8], extra = "", skin = Doll.SKINS[random.randi() % 12], head = Doll.HEADS[random.randi() % 6], eyes = ["smile", "smile", "shiny", "tall", "round"][random.randi() % 5] })
		var side := -1.0 if i % 2 else 1.0
		var row := i / 2
		var at := Vector3(side * (2.35 + 0.95 * float(row % 2) + random.randf_range(-0.12, 0.12)), 0, 2.9 - row * 1.02)
		one.position = at
		one.scale = Vector3.ONE * random.randf_range(1.0, 1.25)
		one.way = Vector2(-side, 0.55)
		one._step = random.randf() * 6.0
		one.set_process(false)
		_crowd.append(one)
		_homes.append(at)
	for i in 170: # 紙ふぶき
		_bits3.append(_bit(Kit.block(Vector3(0.11, 0.07, 0.015), 0.004), Color.from_hsv(fposmod(i * 0.13, 1.0), 0.62, 1.0), 0.5))
	for i in 9: # 鳩
		_birds.append(_bit(Kit.extrude(PackedVector2Array([Vector2(-0.5, 0.18), Vector2(0, 0), Vector2(0.5, 0.18), Vector2(0, -0.1)]), 0.05, 0.01), Color("fffaf0"), 0.4))
	var layer := CanvasLayer.new()
	add_child(layer)
	lights = SlotHomeLights.new()
	lights.stage = self
	layer.add_child(lights)
	words = SlotHomeWords.new()
	layer.add_child(words)
	show_at(0.0, 0.0)


func _bit(mesh: Mesh, color: Color, power: float) -> MeshInstance3D:
	var one := Kit.put(self, mesh, Vector3(0, -90, 0), Kit.paint(color, 0, Color.WHITE, 1.0, 0.0, power))
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return one


func _make_town() -> void:
	var bits := Node3D.new()
	Kit.put(bits, Kit.block(Vector3(60, 0.4, 70), 0.05), Vector3(0, -0.22, -24), Kit.paint(Color("a8b878"), 4, Color("8fa868")))
	Kit.put(bits, Kit.block(Vector3(3.9, 0.4, 44), 0.05), Vector3(0, -0.19, -12), Kit.paint(Color("e6cfae"), 1, Color("b89a80"), 1.3, 0.1))
	Kit.put(bits, Kit.block(Vector3(1.7, 0.4, 44), 0.05), Vector3(0, -0.17, -12), Kit.paint(Color("c8404a"))) # 赤いじゅうたん
	for s: float in [-1.0, 1.0]:
		Kit.put(bits, Kit.block(Vector3(0.12, 0.42, 44), 0.03), Vector3(s * 0.86, -0.17, -12), Kit.paint(Color("f2c24a")))
	var faces := [Color("f6e2c0"), Color("f2cdb0"), Color("e6dcc8"), Color("f0d8a8")]
	var roofs := [Color("d8705a"), Color("5f8fc0"), Color("7fae78"), Color("c8688a")]
	for i in 10:
		var s := -1.0 if i % 2 else 1.0
		var z := 1.5 - (i / 2) * 4.0
		var home := Kit.house(bits, Vector3(s * 5.9, 0, z), -s * 62.0, 3.0, 2.3, 2.6, faces[i % 4], roofs[(i * 3 + i / 4) % 4], 1.4)
		Kit.door(home, Vector3(-0.6, 0, 0.0), Color("9a6a48"))
		Kit.window(home, Vector3(0.7, 1.2, 0.05), 0.7, 0.8, true)
	for i in 4: # 道をまたぐ旗
		var z := -3.0 - i * 5.0
		for j in 13:
			var u := j / 12.0
			var y := 4.3 - 0.9 * sin(u * PI)
			Kit.put(bits, Kit.extrude(PackedVector2Array([Vector2(-0.2, 0), Vector2(0.2, 0), Vector2(0, -0.42)]), 0.03, 0.008), Vector3(-4.6 + 9.2 * u, y, z), Kit.paint([Color("f0c24a"), Color("e0604c"), Color("6ea3d6"), Color("8cbf7c")][(i + j) % 4]))
	Kit.put(bits, Kit.lathe([[16.0, 0.0], [11.0, 1.6], [0.0, 2.2]], 40), Vector3(0, -0.2, -36), Kit.paint(Color("9ab070"), 4, Color("86a062")))
	Shops.castle(bits, Vector3(0, 1.7, -37))
	Kit.bake(bits, self)


func _make_air() -> void:
	var sky := ProceduralSkyMaterial.new() # 夕焼け
	sky.sky_top_color = Color("5a5aa8")
	sky.sky_horizon_color = Color("ffb070")
	sky.sky_curve = 0.22
	sky.ground_horizon_color = Color("ffb070")
	sky.ground_bottom_color = Color("a87058")
	sky.sun_angle_max = 0.0
	var air := Environment.new()
	air.background_mode = Environment.BG_SKY
	air.sky = Sky.new()
	air.sky.sky_material = sky
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color("d8a8b8")
	air.ambient_light_energy = 0.62
	air.ssao_enabled = true
	air.fog_enabled = true
	air.fog_mode = Environment.FOG_MODE_DEPTH
	air.fog_light_color = Color("ffb484")
	air.fog_depth_begin = 16.0
	air.fog_depth_end = 70.0
	air.fog_density = 0.55
	air.fog_sky_affect = 0.0
	air.glow_enabled = true
	air.glow_bloom = 0.05
	air.glow_intensity = 0.5
	air.adjustment_enabled = true
	air.adjustment_saturation = 1.14
	var world := WorldEnvironment.new()
	world.environment = air
	add_child(world)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-34, 38, 0)
	key.light_color = Color("ffd0a0")
	key.light_energy = 1.0
	key.shadow_enabled = true
	key.shadow_blur = 1.6
	key.directional_shadow_max_distance = 34.0
	add_child(key)
	var fill := OmniLight3D.new()
	fill.position = Vector3(0, 2.6, 5.4)
	fill.omni_range = 9.0
	fill.light_color = Color("ffe2c0")
	fill.light_energy = 0.9
	add_child(fill)
	_camera = Camera3D.new()
	_camera.fov = 34.0
	add_child(_camera)
	_camera.make_current()


static func place(time: float) -> float:
	return lerpf(-9.0, 1.6, 1.0 - pow(1.0 - clampf((time - WALK) / (STAND - WALK), 0.0, 1.0), 1.35))


func _cue(at: float, name: String, act: Callable) -> void:
	if clock >= at and not _done.has(name):
		_done[name] = true
		act.call()


func _process(delta: float) -> void:
	show_at(clock + delta, delta)


func show_at(time: float, delta: float) -> void:
	clock = time
	me.position = Vector3(0, 0, place(time))
	me.speed = 3.0 if time < STAND else 0.0
	me.way = Vector2(0.45 * sin(time * 1.9), 1.0) if time < STAND - 0.3 else Vector2(0.0, 1.0)
	_cue(RAISE, "raise", func() -> void:
		me._heavy = false
		me.play(&"raise"))
	me._process(delta)
	_cape.rotation.x = 0.35 + 0.22 * sin(time * 5.0) + 0.25 * float(time < STAND)
	for i in _crowd.size(): # 主人公が近いほど、高く跳ぶ
		var near := 1.0 - clampf(absf(_homes[i].z - me.position.z) / 6.0, 0.0, 1.0)
		if time > RAISE + 0.1:
			near = 1.0
		var hop := absf(sin(time * (6.2 + 0.25 * (i % 5)) + i * 1.7))
		_crowd[i].position = _homes[i] + Vector3(0, hop * (0.10 + 0.42 * near), 0)
		_crowd[i].way = Vector2(-signf(_homes[i].x), clampf((me.position.z - _homes[i].z) * 0.35, -0.6, 1.2))
		if int(time * 1.3 + i * 0.37) != int((time - delta) * 1.3 + i * 0.37) and i % 3:
			_crowd[i].play(&"clap")
		_crowd[i]._process(delta)
	for i in _bits3.size(): # 紙ふぶき。剣を掲げてから一気に増える
		var speed := 0.7 + 0.5 * fposmod(i * 0.37, 1.0)
		var fall := fposmod(time * speed + i * 0.618 * 7.0, 7.0)
		_bits3[i].visible = i % 3 == 0 or time > RAISE + 0.25 + 0.004 * i
		_bits3[i].position = Vector3(-5.0 + 10.0 * fposmod(i * i * 0.271, 1.0) + 0.4 * sin(time * 2.0 + i), 6.2 - fall, -6.0 + 11.5 * fposmod(i * 0.618, 1.0))
		_bits3[i].rotation = Vector3(time * 5.0 + i, time * 3.0 + i * 2.0, i)
	for i in _birds.size():
		var t := time * 0.9 + i * 0.35
		_birds[i].position = Vector3(-13.0 + 2.6 * t + (i % 3) * 1.3, 7.6 + 0.35 * i + 0.4 * sin(t * 2.0), -15.0 - i % 4)
		_birds[i].scale = Vector3(1.0, 1.0 + 1.8 * sin(time * 11.0 + i), 1.0) * 0.8
	_look(time)
	lights.time = time
	lights.queue_redraw()
	words.show_at(time)


func _look(time: float) -> void:
	# 城の空から降りて、歩く主人公を迎え、最後は下から見上げる
	var a := smoothstep(0.0, 3.0, time)
	var b := smoothstep(3.2, 5.2, time)
	var from := Vector3(3.6, 7.6, 11.5).lerp(Vector3(-1.5, 2.1, 9.4), a).lerp(Vector3(0, 1.0, 9.9), b)
	var to := Vector3(0, 5.2, -14.0).lerp(Vector3(0, 1.35, me.position.z), a).lerp(Vector3(0, 1.95, 1.0), b)
	from.z -= 0.35 * smoothstep(5.2, END, time)
	var shake := 0.10 * exp(-(time - RAISE - 0.25) * 6.0) if time > RAISE + 0.25 else 0.0
	shake += 0.12 * exp(-(time - DONE) * 6.0) if time > DONE else 0.0
	from += Vector3(sin(time * 71.0), sin(time * 83.0), 0) * shake
	_camera.position = from
	_camera.look_at(to)


func on_screen(at: Vector3) -> Vector2:
	return _camera.unproject_position(at) * Vector2(1280, 720) / get_viewport().get_visible_rect().size
