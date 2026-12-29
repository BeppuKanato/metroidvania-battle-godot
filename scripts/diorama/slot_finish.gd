class_name SlotFinish
extends Node3D
## 見た目の確認用。スロットの一番の見せ場「とどめの一撃」。
## 斬り結ぶ → 最後の1つがゆっくり止まる → はずれて膝をつく → 立ち上がって逆転 → 斬る → 静けさ → 大当たり。
## 経過秒だけで決まる。音（tools/make_slot_sound.py）も、同じ秒で作っている。

const APART := 1.5           ## 弾かれて離れ、音が消える
const REEL := 2.0            ## 最後の1つが回りだす
const MISS := 5.6            ## はずれて止まる
const WAKE := 7.3            ## 剣にもう一度光がともる
const LOCK := 8.2            ## 絵が動いて、そろう
const DASH := 8.62
const CUT := 8.80            ## 斬った瞬間。ここから静けさ
const BURST := 9.6           ## 大当たり
const END := 14.0
const BOSS := Vector3(2.75, 0, 0)
const HOME := Vector3(-2.75, 0, 0)

var clock := 0.0
var me: Doll
var foe: Doll
var face: SlotFace
var lights: SlotLights
var words: Array[SlotWords] = []
var _party: Array[OmniLight3D] = []
var _camera: Camera3D
var _air: Environment
var _done := {}
var _blade: OmniLight3D       ## 剣の光
var _red: OmniLight3D
var _key: DirectionalLight3D
var _gold: OmniLight3D
var _glow: MeshInstance3D
var _cape: Node3D
var _motes: Array[MeshInstance3D] = []
var _shards: Array[MeshInstance3D] = []
var _coins: Array[MeshInstance3D] = []
var _sparks: Array[MeshInstance3D] = []


func _ready() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_4X
	Kit.night = 0.0
	_make_hall()
	_make_air()
	me = make_me(self)
	_cape = me.get_meta("cape")
	_glow = Kit.put(me._tool, Kit.block(Vector3(0.10, 0.62, 0.10), 0.045), Vector3(0, 0.55, 0), _light_paint(Color("8fd0ff")))
	foe = make_foe(self)
	foe.position = BOSS
	foe.way = Vector2(-1, 0.45)
	for one in [me, foe]:
		(one as Doll).set_process(false) # 時間をゆっくりにするため、こちらで進める
	for i in 26:
		_motes.append(_bit(Kit.ball(0.04), Color("bfe4ff"), 1.4))
	for i in 46:
		var dark := i % 3 != 0
		_shards.append(_bit(Kit.block(Vector3(0.18, 0.26, 0.07), 0.03), Color("3a3350") if dark else Color("ffd76a"), 0.1 if dark else 1.5))
	for i in 90:
		_coins.append(_bit(Kit.lathe([[0.0, 0.0], [0.15, 0.0], [0.15, 0.05], [0.0, 0.05]], 14), Color("f6c945"), 0.35))
	for i in 18:
		_sparks.append(_bit(Kit.block(Vector3(0.03, 0.2, 0.03), 0.01), Color("ffd9a0"), 2.4))
	var layer := CanvasLayer.new()
	add_child(layer)
	lights = SlotLights.new() # 光は、リールや文字の後ろに置く
	layer.add_child(lights)
	face = SlotFace.new()
	layer.add_child(face)
	for i in 2: # 「撃破！」と枚数
		words.append(SlotWords.new())
		words[i].count = i == 1
		layer.add_child(words[i])
	show_at(0.0, 0.0)


static func _light_paint(color: Color, power := 1.6) -> ShaderMaterial:
	return Kit.paint(color, 0, Color.WHITE, 1.0, 0.0, power)


func _bit(mesh: Mesh, color: Color, power: float) -> MeshInstance3D:
	var one := Kit.put(self, mesh, Vector3(0, -50, 0), _light_paint(color, power))
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return one


## 台の主人公。外套は別に動かすので、"cape" の名で覚えておく
static func make_me(parent: Node3D, look := {}, cape_color := "c8404a", blade := "long") -> Doll:
	var one := Doll.new()
	parent.add_child(one)
	var wear := { cloth = "e9e2d0", hat = "", extra = "scarf", skin = "f7f3ea", head = "round", eyes = "sharp" }
	wear.merge(look, true)
	one.dress(wear)
	one.hold("sword", blade)
	one.scale = Vector3.ONE * 1.25
	var cape := Node3D.new()
	one._body.add_child(cape)
	one.set_meta("cape", cape)
	cape.position = Vector3(0, 0.74, -0.16)
	Kit.put(cape, Kit.extrude(PackedVector2Array([Vector2(-0.16, 0), Vector2(0.16, 0), Vector2(0.34, -0.62), Vector2(0.12, -0.56), Vector2(-0.10, -0.66), Vector2(-0.34, -0.58)]), 0.04, 0.012), Vector3(0, 0, -0.06), Kit.paint(Color(cape_color)))
	return one


## 黒い騎士
static func make_foe(parent: Node3D) -> Doll:
	var one := Doll.new()
	parent.add_child(one)
	one.shine = 0.05
	one.dress({ cloth = "3a3350", hat = "", extra = "", skin = "2c2740", head = "horn", eyes = "round" })
	one.hold("sword", "heavy")
	one.scale = Vector3.ONE * 1.75
	for s: float in [-1.0, 1.0]: # 赤い目と、肩当て
		Kit.put(one._head, Kit.ball(1.0), Vector3(s * 0.1, 0.0, 0.275), _light_paint(Color("ff4a3a"), 2.2), Vector3(0, 0, s * 20), Vector3(0.05, 0.026, 0.02))
		Kit.put(one._body, Kit.lathe([[0.17, 0.0], [0.15, 0.08], [0.0, 0.15]], 20), Vector3(s * 0.23, 0.62, 0), Kit.paint(Color("6a607e")), Vector3(0, 0, -s * 30))
	Kit.put(one._body, Kit.lathe([[0.36, 0.1], [0.35, 0.2], [0.33, 0.24]], 32), Vector3.ZERO, Kit.paint(Color("8c2f3c")))
	return one


## 最下層の広間
func _make_hall() -> void:
	var bits := Node3D.new()
	var stone := Kit.paint(Color("7d7596"), 1, Color("4a4366"), 1.1, 0.12)
	Kit.put(bits, Kit.lathe([[9.5, -0.6], [9.5, -0.02], [0.0, 0.0]], 56), Vector3.ZERO, stone)
	for i in 3:
		Kit.put(bits, Kit.lathe([[4.6 + i * 0.1, 0.0], [4.6 + i * 0.1, 0.02], [4.5 + i * 0.1, 0.02]], 64), Vector3.ZERO, Kit.paint(Color("b9a7d8")))
	for i in 11:
		var a := lerpf(-0.08, 1.08, i / 10.0) * PI
		var at := Vector3(cos(a) * 8.0, 0, -sin(a) * 6.6)
		Kit.put(bits, Kit.lathe([[0.85, 0.0], [0.82, 0.4], [0.55, 0.65], [0.48, 5.5], [0.8, 6.2], [0.85, 7.4]], 20), at, Kit.paint(Color("6d6488"), 0, Color.WHITE, 1.0, 0.12))
		if i % 2:
			Kit.put(bits, Kit.lathe([[0.0, 0.0], [0.12, 0.0], [0.26, 0.3], [0.0, 0.26]], 16), at + Vector3(0, 2.0, 0.75), Kit.paint(Color("4a4360")))
			Kit.put(bits, Kit.lathe([[0.0, 0.0], [0.17, 0.12], [0.12, 0.34], [0.0, 0.62]], 14), at + Vector3(0, 2.24, 0.75), _light_paint(Color("7aa8ff"), 1.8))
			var fire := OmniLight3D.new()
			fire.position = at + Vector3(0, 2.6, 1.2)
			fire.light_color = Color("7a9cff")
			fire.light_energy = 1.6
			fire.omni_range = 5.0
			add_child(fire)
	Kit.put(bits, Kit.block(Vector3(26, 12, 0.4), 0.05), Vector3(0, 4, -8.6), Kit.paint(Color("3d3658"), 1, Color("2a2444"), 0.7, 0.1))
	Kit.bake(bits, self)


func _make_air() -> void:
	_air = Environment.new()
	_air.background_mode = Environment.BG_COLOR
	_air.background_color = Color("120e22")
	_air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_air.ambient_light_color = Color("8f88c4")
	_air.ssao_enabled = true
	_air.fog_enabled = true
	_air.fog_mode = Environment.FOG_MODE_DEPTH
	_air.fog_light_color = Color("2c2552")
	_air.fog_depth_begin = 11.0
	_air.fog_depth_end = 24.0
	_air.fog_density = 0.7
	_air.glow_enabled = true
	_air.glow_bloom = 0.08
	_air.adjustment_enabled = true
	var world := WorldEnvironment.new()
	world.environment = _air
	add_child(world)
	_key = DirectionalLight3D.new()
	_key.rotation_degrees = Vector3(-50, -24, 0)
	_key.shadow_enabled = true
	_key.shadow_blur = 1.5
	_key.directional_shadow_max_distance = 32.0
	add_child(_key)
	_blade = _lamp(Color("8fd0ff"), 4.5)
	_red = _lamp(Color("ff4a3a"), 4.5)
	_gold = _lamp(Color("ffcf6a"), 16.0)
	for i in 4: # 大当たりで、柱を虹色に照らす
		_party.append(_lamp(Color.WHITE, 9.0))
		_party[i].position = Vector3(-5.4 + i * 3.6, 2.6, -2.6)
	_camera = Camera3D.new()
	add_child(_camera)
	_camera.make_current()


func _lamp(color: Color, far: float) -> OmniLight3D:
	var one := OmniLight3D.new()
	one.light_color = color
	one.omni_range = far
	add_child(one)
	return one


# ---- リール ----

## 最後の1つの、回った量。5つの絵が 剣・薬・冠・骨・盾 の順に流れ、盾で止まる（次が剣）
static func turned(time: float) -> float:
	if time < REEL:
		return -12.0 + (time - REEL) * 12.5
	if time < MISS:
		var u := (time - REEL) / (MISS - REEL)
		return 4.0 - 16.0 * pow(1.0 - u, 2.8)
	if time < LOCK - 0.28:
		return 4.0 + 0.05 * exp(-(time - MISS) * 9.0) * sin((time - MISS) * 40.0) + 0.06 * smoothstep(WAKE, LOCK - 0.3, time) * sin(time * 34.0)
	var go := clampf((time - LOCK + 0.28) / 0.28, 0.0, 1.0)
	return 4.0 + go * go * (1.0 + 0.0 * go) + (0.06 * exp(-(time - LOCK) * 10.0) * sin((time - LOCK) * 45.0) if time > LOCK else 0.0)


## 剣の光。青 → 緑 → 赤 と期待が上がり、逆転の時だけ金
static func heat(time: float) -> Color:
	if time >= WAKE:
		return Color("8fd0ff").lerp(Color("ffcf4a"), smoothstep(WAKE + 0.3, LOCK, time))
	var out := Color("6fb8ff")
	out = out.lerp(Color("6ff0a0"), smoothstep(3.1, 3.3, time))
	return out.lerp(Color("ff5a48"), smoothstep(4.2, 4.45, time))


static func power(time: float) -> float:
	if time < APART:
		return 0.5
	if time < MISS:
		return 0.5 + 1.1 * smoothstep(REEL, MISS - 0.3, time)
	if time < WAKE:
		return 0.5 * (1.0 - smoothstep(MISS, MISS + 0.15, time))
	if time < CUT:
		return 0.4 * smoothstep(WAKE, WAKE + 0.15, time) + 2.1 * smoothstep(WAKE + 0.4, LOCK, time)
	return 1.6 if time < BURST else 0.45 + 0.6 * exp(-(time - BURST) * 3.0)


## 全体の明るさ。静かな所は暗く、大当たりで一気に明るい
static func bright(time: float) -> float:
	var b := 1.0 - 0.52 * smoothstep(APART, APART + 0.4, time)
	b -= 0.30 * smoothstep(MISS, MISS + 0.3, time) * (1.0 - smoothstep(WAKE + 0.3, LOCK, time))
	b -= 0.34 * smoothstep(CUT + 0.05, CUT + 0.2, time)
	return maxf(b, 0.1) if time < BURST else 1.55


func _cue(at: float, name: String, act: Callable) -> void:
	if clock >= at and not _done.has(name):
		_done[name] = true
		act.call()


func _process(delta: float) -> void:
	show_at(clock + delta, delta)


func show_at(time: float, delta: float) -> void:
	clock = time
	_act(time, delta)
	_shine(time)
	_fly(time)
	_look(time)
	lights.time = time
	lights.queue_redraw()
	for one in words:
		one.show_at(time)
	face.time = time
	face.queue_redraw()


func _act(time: float, delta: float) -> void:
	me.way = Vector2(1, 0.5)
	_cue(0.0, "a", func() -> void:
		me.play(&"slash_a")
		foe.play(&"slash_b"))
	_cue(0.62, "b", func() -> void:
		me.play(&"slash_b")
		foe.play(&"slash_a"))
	_cue(1.05, "c", func() -> void:
		me.play(&"slash_c")
		foe.play(&"slash_c"))
	_cue(APART + 0.1, "charge", func() -> void:
		me.play(&"charge")
		foe.play(&"guard"))
	_cue(MISS + 0.12, "foehit", func() -> void: foe.play(&"slash_c"))
	_cue(MISS + 0.35, "kneel", func() -> void: me.play(&"kneel"))
	_cue(MISS + 1.2, "foeguard", func() -> void: foe.play(&"guard"))
	_cue(WAKE + 0.45, "again", func() -> void: me.play(&"charge"))
	_cue(DASH, "cut", func() -> void: me.play(&"cutthrough"))
	_cue(BURST + 0.55, "raise", func() -> void: me.play(&"raise"))
	# 立つ場所
	var close := Vector3(0.55, 0, 0)
	var back := 1.0 - pow(1.0 - clampf((time - 1.32) / 0.7, 0.0, 1.0), 3.0)
	me.position = close.lerp(HOME, back)
	foe.position = Vector3(1.95, 0, 0).lerp(BOSS, back)
	if time > MISS + 0.3: # 打たれて少し下がる
		me.position.x -= 0.35 * (1.0 - exp(-(time - MISS - 0.3) * 8.0)) * (1.0 - smoothstep(WAKE + 0.4, LOCK, time))
	if time > DASH:
		me.position.x = lerpf(HOME.x, 4.15, 1.0 - pow(1.0 - clampf((time - DASH) / 0.22, 0.0, 1.0), 2.0))
	if time > BURST + 0.5: # こちらを向く
		me.way = Vector2(1, 0.5).lerp(Vector2(-0.25, 1), smoothstep(BURST + 0.5, BURST + 0.9, time))
	foe.visible = time < BURST
	if time > CUT:
		foe.position.x += 0.02 * sin(time * 60.0) * smoothstep(CUT + 0.4, BURST, time)
	var slow := 0.35 if time > APART + 0.6 and time < MISS else 1.0
	if time > CUT + 0.05 and time < BURST: # 斬った後は、時間が止まったよう
		slow = 0.05
	me._process(delta * slow)
	foe._process(delta * slow)
	var wind := 1.0 if time < APART or time > DASH and time < CUT + 0.2 else 0.35 + 0.5 * power(time) * float(time > REEL and time < MISS or time > WAKE)
	_cape.rotation.x = 0.35 + wind * 0.8 + 0.12 * sin(time * 9.0) * wind


func _shine(time: float) -> void:
	var b := bright(time)
	var big := time >= BURST
	var since := time - BURST
	_key.light_energy = 0.62 * (b if not big else 0.62) # 大当たりは部屋を暗くして、色の光を濃く見せる
	_key.light_color = Color("d9d2ff") if not big else Color("ffe6b8")
	_air.ambient_light_energy = 0.42 * b if not big else 0.30
	_air.ambient_light_color = Color("8f88c4") if not big else Color("8f78c8")
	_air.fog_light_color = Color("2c2552") if not big else Color("241a4a")
	_air.glow_intensity = 0.55 if not big else 0.45 + 0.6 * exp(-since * 3.0)
	_air.adjustment_saturation = 1.1 - 0.85 * smoothstep(MISS + 0.05, MISS + 0.4, time) * (1.0 - smoothstep(WAKE + 0.2, LOCK, time)) if not big else 1.2
	var tint := heat(time)
	var p := power(time) * (1.0 + 0.08 * sin(time * 21.0))
	_glow.material_override = _light_paint(Color(snappedf(tint.r, 0.05), snappedf(tint.g, 0.05), snappedf(tint.b, 0.05)), snappedf(0.5 + p * 1.5, 0.1))
	_glow.scale = Vector3(0.6 + p * 0.55, 1.0 + p * 0.14, 0.6 + p * 0.55)
	_blade.light_color = tint
	_blade.light_energy = 2.6 * p
	_blade.position = me.position + Vector3(-0.35 if time < DASH else 0.4, 1.0, 0.75)
	_red.position = foe.position + Vector3(-0.3, 1.6, 1.0)
	_red.light_energy = 1.5 if time < BURST else 0.0
	_gold.position = Vector3(0.6, 3.4, 2.4)
	for i in 4:
		_party[i].light_color = Color.from_hsv(fposmod(time * 0.55 + i * 0.25, 1.0), 0.75, 1.0)
		_party[i].light_energy = 0.0 if not big else 1.5 + 0.5 * sin(since * 4.0 + i * 1.6)
	_gold.light_energy = 0.0 if not big else 0.55 + 3.0 * exp(-since * 3.5) + 0.2 * sin(since * 7.0)


func _fly(time: float) -> void:
	# 剣に集まる光の粒
	var draw_in := time > REEL + 0.3 and time < MISS or time > WAKE + 0.2 and time < DASH
	for i in _motes.size():
		var u := fposmod(time * (0.8 + 0.5 * fposmod(i * 0.37, 1.0)) + i * 0.61, 1.0)
		var a := i * 2.4
		var core := me.position + Vector3(-0.55, 0.95, 0.1)
		_motes[i].visible = draw_in and i < 8 + int(power(time) * 9.0)
		_motes[i].position = core + Vector3(cos(a), sin(a) * 0.9 + 0.2, sin(a * 1.7) * 0.5) * (1.7 * (1.0 - u))
		_motes[i].scale = Vector3.ONE * (0.4 + 0.9 * u)
		if draw_in and i == 0:
			var tint := heat(time)
			var paint := _light_paint(Color(snappedf(tint.r, 0.05), snappedf(tint.g, 0.05), snappedf(tint.b, 0.05)).lightened(0.35), 1.5)
			for one in _motes:
				one.material_override = paint
	# 剣がぶつかる火花
	var hit := 9.0
	for at: float in [0.1, 0.72, 1.32, MISS + 0.38]:
		if time >= at:
			hit = time - at
	var where := Vector3(1.05, 1.15, 0.5) if time < MISS else HOME + Vector3(0.45, 1.0, 0.5)
	for i in _sparks.size():
		var a := i * 2.4
		_sparks[i].visible = hit < 0.32
		_sparks[i].position = where + Vector3(cos(a), sin(a), 0.3 * sin(a * 2.0)) * (0.2 + 2.4 * (0.5 + fposmod(i * 0.618, 1.0)) * hit) + Vector3(0, -4.0 * hit * hit, 0)
		_sparks[i].rotation.z = a - PI / 2.0
		_sparks[i].scale = Vector3.ONE * maxf(0.01, 1.0 - hit / 0.32)
	# 敵がくだけて、光になる
	var t := time - BURST
	for i in _shards.size():
		_shards[i].visible = t > 0.0 and t < 2.4
		var a := i * 2.4
		var out := (0.8 + 2.6 * fposmod(i * 0.618, 1.0)) * (1.0 - exp(-t * 3.2))
		_shards[i].position = BOSS + Vector3(cos(a) * out, 0.3 + 1.9 * fposmod(i * 0.37, 1.0) + sin(a) * out * 0.7 + 0.7 * t, sin(a * 1.3) * out * 0.6)
		_shards[i].rotation = Vector3(t * 5.0 + i, t * 4.0, i)
		_shards[i].scale = Vector3.ONE * maxf(0.01, 1.0 - t / 2.4) * 1.3
	for i in _coins.size(): # 金貨の噴水と雨
		var late := t - 0.1 - 0.028 * i
		_coins[i].visible = late > 0.0
		var a := i * 2.4
		var up := 6.6 + 2.2 * fposmod(i * 0.41, 1.0)
		var loop := fposmod(late, 2.3)
		_coins[i].position = Vector3(1.6 + cos(a) * loop * (0.7 + 1.4 * fposmod(i * 0.618, 1.0)), 0.5 + up * loop - 4.6 * loop * loop, sin(a) * loop * 1.1 - 0.4)
		if _coins[i].position.y < 0.06:
			_coins[i].position.y = 0.06
		_coins[i].rotation = Vector3(loop * 9.0 + i, 0, i * 0.7)


func _look(time: float) -> void:
	var from := Vector3(1.1, 1.9, 8.2)
	var to := Vector3(1.2, 1.15, 0)
	var wide := 31.0
	var apart := smoothstep(1.3, 2.0, time)
	from = from.lerp(Vector3(0, 1.75, 10.2), apart)
	to = to.lerp(Vector3(0, 1.45, 0), apart)
	var push := smoothstep(REEL, MISS, time) * (1.0 - smoothstep(MISS, MISS + 0.3, time)) + smoothstep(WAKE, LOCK, time) * (1.0 - smoothstep(DASH, DASH + 0.1, time))
	from.z -= 1.0 * push
	if time > DASH:
		var go := smoothstep(DASH, DASH + 0.25, time)
		from = from.lerp(Vector3(2.0, 1.5, 9.4), go)
		to = to.lerp(Vector3(2.4, 1.35, 0), go)
	if time > BURST:
		var go := smoothstep(BURST + 0.25, BURST + 1.5, time)
		from = from.lerp(Vector3(2.7, 0.95, 8.0), go)
		to = to.lerp(Vector3(2.6, 1.9, 0), go)
	var shake := 0.0
	for one: Array in [[0.1, 0.06], [0.72, 0.06], [1.32, 0.14], [MISS, 0.05], [MISS + 0.38, 0.13], [LOCK, 0.12], [BURST, 0.32]]:
		if time >= one[0]:
			shake += one[1] * exp(-(time - one[0]) * 6.0)
	var off := Vector3(sin(time * 71.0), sin(time * 83.0 + 1.0), 0) * shake
	_camera.position = from + off
	_camera.look_at(to + off * 0.6)
	_camera.fov = wide
