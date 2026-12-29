class_name SlotRush
extends Node3D
## 見た目の確認用。スロットの「進撃」。勝った後、走り続けてメダルが増える。
## 始めは1連勝の20回転のうち4回、そのあと 3連勝・5連勝・10連勝（ダンジョン制覇）と、姿と景色が変わる所をつないで見せる。
## 経過秒だけで決まる。音は tools/make_slot_end_sound.py が同じ秒で作る。

const SPINS := [1.3, 2.8, 4.3, 5.8, 9.0, 11.4, 14.3]
const STOPS := [0.40, 0.65, 0.92]
const RESULTS := [[0, 0, 0], [0, 0, 1], [1, 0, 0], [0, 1, 0], [2, 2, 2], [2, 2, 2], [2, 2, 2], [2, 2, 2]]
## 連勝の区切り。[秒, 連勝, その時までの枚数]。枚数は tools/slot_trial/odds.js と同じ決まりの平均
const STAGES := [[0.0, 1, 200], [8.0, 3, 1700], [10.4, 5, 3900], [12.8, 10, 11100]]
const WHOLE := 13.4          ## 10体目を倒して、ダンジョン制覇。その後も負けるまで続く
const BONUS := [75, 113, 150, 225]  ## 冠1回の枚数。連勝で増える
const GAINS := [[2.22, 14], [3.72, 14], [5.22, 14], [6.72, 75]]
const LAST := 12600
const END := 17.0
const RUN := 8.0             ## 1秒に走る長さ
const BEASTS := [9.2, 11.6, 13.25]  ## 出てきたボスを斬る
const LEAPS := [[0.0, 0.55, 1.2, 1.0], [1.75, 2.10, 0.9, 0.0], [3.35, 3.72, 1.0, 1.0], [4.75, 5.10, 0.9, 0.0], [6.50, 7.25, 1.6, 1.0], [8.05, 8.50, 1.0, 1.0], [8.90, 9.26, 1.0, 0.0], [9.80, 10.25, 1.0, 1.0], [10.45, 10.90, 1.0, 1.0], [11.30, 11.66, 1.0, 0.0], [12.20, 12.65, 1.0, 1.0], [12.95, 13.31, 1.0, 0.0], [13.60, 14.25, 1.6, 2.0], [15.25, 16.05, 2.0, 2.0]]
const HUES := [Color("8a6ad8"), Color("4a86e0"), Color("2fae9a"), Color("f0b040")]

var clock := 0.0
var heroes: Array[Doll] = []
var panel: SlotRushPanel
var lights: SlotRushLights
var words: Array[SlotRushWords] = []
var _beasts: Array[Node3D] = []
var _mob: Array[Node3D] = []
var _coins: Array[MeshInstance3D] = []
var _rain: Array[MeshInstance3D] = []
var _party: Array[OmniLight3D] = []
var _camera: Camera3D
var _air: Environment
var _key: DirectionalLight3D
var _fill: OmniLight3D
var _done := {}
var _roll := 0.0


func _ready() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_4X
	Kit.night = 0.0
	_make_road()
	_make_air()
	# 連勝するほど、豪華な姿になる
	heroes.append(SlotFinish.make_me(self))
	heroes.append(SlotFinish.make_me(self, { cloth = "dfe8f4" }, "3f6fd0"))
	heroes.append(SlotFinish.make_me(self, { cloth = "f4ecd8", hat = "crown" }, "7a3fc0"))
	heroes.append(SlotFinish.make_me(self, { cloth = "ffd86a", hat = "crown" }, "e0303c", "heavy"))
	for one in heroes:
		one._heavy = true
		one.set_process(false)
	_beasts = [SlotBeasts.golem(self), SlotBeasts.dragon(self), SlotBeasts.boar(self)]
	for i in hits().size():
		_mob.append(MazeStage.blob(self, Vector3.ZERO, -0.9))
	for i in 170: # 道に並ぶ金貨
		_coins.append(_bit(Kit.lathe([[0.0, 0.0], [0.15, 0.0], [0.15, 0.05], [0.0, 0.05]], 14), Color("f6c945"), 0.5))
	for i in 90: # 吹き出す金貨
		_rain.append(_bit(Kit.lathe([[0.0, 0.0], [0.15, 0.0], [0.15, 0.05], [0.0, 0.05]], 14), Color("f6c945"), 0.45))
	var layer := CanvasLayer.new()
	add_child(layer)
	lights = SlotRushLights.new()
	lights.stage = self
	layer.add_child(lights)
	panel = SlotRushPanel.new()
	panel.stage = self
	layer.add_child(panel)
	for i in 2: # 上の枚数と、真ん中の大きな文字
		words.append(SlotRushWords.new())
		words[i].count = i == 0
		layer.add_child(words[i])
	show_at(0.0, 0.0)


func _bit(mesh: Mesh, color: Color, power: float) -> MeshInstance3D:
	var one := Kit.put(self, mesh, Vector3(0, -90, 0), Kit.paint(color, 0, Color.WHITE, 1.0, 0.0, power))
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return one


## 走る道。連勝の区切りごとに、紫の回廊、青い水晶、緑の遺跡、金の広間
func _make_road() -> void:
	var bits := Node3D.new()
	var walls := [Color("6a5d86"), Color("3f5f9a"), Color("3f7f74"), Color("a8752f")]
	var dark := [Color("453a60"), Color("233a6c"), Color("234f4a"), Color("6a4218")]
	var pale := [Color("9488b0"), Color("8fb8e8"), Color("9fd0b4"), Color("ffd880")]
	for k in 4:
		var from: float = STAGES[k][0] * RUN - (14.0 if k == 0 else 0.0)
		var to: float = STAGES[k + 1][0] * RUN if k < 3 else END * RUN + 18.0
		var mid := (from + to) / 2.0
		Kit.put(bits, Kit.block(Vector3(to - from, 3.0, 5.0), 0.02), Vector3(mid, -1.5, -0.2), Kit.paint(walls[k].lightened(0.25), 1, dark[k].lightened(0.15), 1.0, 0.12))
		Kit.put(bits, Kit.block(Vector3(to - from, 0.14, 0.14), 0.03), Vector3(mid, -0.05, 2.3), Kit.paint(pale[k]))
		Kit.put(bits, Kit.block(Vector3(to - from, 13.0, 0.4), 0.02), Vector3(mid, 5.0, -2.9), Kit.paint(walls[k], 1, dark[k], 0.9, 0.12))
		var x := from + 1.2
		var i := 0
		while x < to - 0.4:
			if i % 2 == 0:
				Kit.put(bits, Kit.lathe([[0.5, 0.0], [0.48, 0.25], [0.32, 0.45], [0.28, 4.2], [0.5, 4.6], [0.52, 7.0]], 16), Vector3(x, 0, -2.2), Kit.paint(pale[k].darkened(0.15)))
				Kit.put(bits, Kit.extrude(PackedVector2Array([Vector2(-0.42, 0), Vector2(0.42, 0), Vector2(0.42, -1.5), Vector2(0, -1.15), Vector2(-0.42, -1.5)]), 0.06, 0.02), Vector3(x + 1.9, 4.0, -2.6), Kit.paint([Color("c8404a"), Color("f0f4ff"), Color("f0c24a"), Color("c8303c")][k]))
			else:
				Kit.put(bits, Kit.extrude(Kit.arch(1.5, 1.5, 0.75), 0.12, 0.03), Vector3(x, 0, -2.68), Kit.paint(dark[k].darkened(0.25)))
			if k == 1 and i % 2: # 水晶
				for j in 3:
					Kit.put(bits, Kit.lathe([[0.0, 0.0], [0.2, 0.0], [0.24, 0.8], [0.0, 1.25]], 6), Vector3(x + 0.7 + j * 0.3, 0, -1.9 + 0.2 * j), Kit.paint(Color("8fe0ff"), 0, Color.WHITE, 1.0, 0.05, 1.1), Vector3(8 * (j - 1), 0, -18 * (j - 1)))
			if k == 3 and i % 2: # 宝の山
				Kit.put(bits, Kit.lathe([[0.95, 0.0], [0.6, 0.35], [0.0, 0.75]], 22), Vector3(x + 0.6, 0, -1.7), Kit.paint(Color("f6c23a"), 1, Color("d8922c"), 6.0, 0.2, 0.25))
			x += 1.9
			i += 1
	Kit.bake(bits, self)


func _make_air() -> void:
	_air = Environment.new()
	_air.background_mode = Environment.BG_COLOR
	_air.background_color = Color("120e22")
	_air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_air.ambient_light_energy = 0.55
	_air.glow_enabled = true
	_air.glow_bloom = 0.05
	_air.glow_intensity = 0.5
	_air.adjustment_enabled = true
	_air.adjustment_saturation = 1.18
	var world := WorldEnvironment.new()
	world.environment = _air
	add_child(world)
	_key = DirectionalLight3D.new()
	_key.rotation_degrees = Vector3(-46, -26, 0)
	_key.light_energy = 0.7
	_key.shadow_enabled = true
	_key.directional_shadow_max_distance = 24.0
	add_child(_key)
	_fill = OmniLight3D.new()
	_fill.omni_range = 6.0
	add_child(_fill)
	for i in 4:
		var one := OmniLight3D.new()
		one.omni_range = 6.0
		add_child(one)
		_party.append(one)
	_camera = Camera3D.new()
	add_child(_camera)
	_camera.make_current()


# ---- 決まり。絵の画面と音も、ここを見る ----

static func stage_of(time: float) -> int:
	var out := 0
	for i in STAGES.size():
		if time >= STAGES[i][0]:
			out = i
	return out


static func stop_at(spin: int, reel: int) -> float:
	return SPINS[spin] + STOPS[reel]


## 斬る秒。絵が止まるたびに1匹
static func hits() -> Array:
	var out := []
	for i in SPINS.size():
		for r in 3:
			if RESULTS[i + 1][0] != 2 or r < 2:
				out.append(stop_at(i, r))
	return out


static func got(time: float) -> int:
	var k := stage_of(time)
	var out: float = STAGES[k][2]
	if k == 0:
		for one: Array in GAINS:
			out += one[1] * clampf((time - one[0]) / 0.3, 0.0, 1.0)
		return int(out)
	var before := 317.0 if k == 1 else float(STAGES[k - 1][2])
	out = lerpf(before, out, smoothstep(0.0, 0.9, time - STAGES[k][0] - (0.45 if k == 3 else 0.0)))
	if k == 3:
		out = lerpf(out, LAST, smoothstep(15.1, 16.6, time))
	return int(out)


static func leap(time: float) -> float:
	for one: Array in LEAPS:
		if time > one[0] and time < one[1]:
			return one[2] * sin((time - one[0]) / (one[1] - one[0]) * PI)
	return 0.0


static func hero_at(time: float) -> Vector3:
	return Vector3(time * RUN, leap(time), 0)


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
	panel.time = time
	panel.queue_redraw()
	for one in words:
		one.show_at(time)


func _act(time: float, delta: float) -> void:
	var who := stage_of(time)
	var list := hits()
	for i in list.size():
		_cue(list[i] - 0.07, "hit%d" % i, func() -> void: heroes[stage_of(list[i])].play([&"slash_a", &"slash_b"][i % 2]))
	for i in 3:
		_cue(BEASTS[i] - 0.27, "beast%d" % i, func() -> void: heroes[i + 1].play(&"slash_c"))
	_cue(6.75, "crown", func() -> void: heroes[0].play(&"raise"))
	for i in 4:
		var one := heroes[i]
		one.visible = i == who
		one.position = hero_at(time)
		one.speed = 3.0
		one.way = Vector2(1, 0.5)
		one._step += delta * 12.0
		one.rotation = Vector3.ZERO
		for jump: Array in LEAPS:
			if time > jump[0] and time < jump[1]:
				one.rotation.z = -TAU * jump[3] * smoothstep(jump[0], jump[1] - 0.05, time)
		one._process(delta)
		(one.get_meta("cape") as Node3D).rotation.x = 1.25 + 0.2 * sin(time * 17.0)
		one.scale = Vector3.ONE * (1.25 + 0.06 * i)


func _shine(time: float) -> void:
	var k := stage_of(time)
	var tint: Color = HUES[k]
	_air.ambient_light_color = tint.lerp(Color.WHITE, 0.45)
	_key.light_color = Color("fff0dc")
	_fill.light_color = tint.lerp(Color("ffe0a0"), 0.6)
	_fill.light_energy = 1.1 - 0.25 * k
	_key.light_energy = 0.7 - 0.06 * k
	_fill.position = hero_at(time) + Vector3(0.3, 1.6, 1.9)
	for i in 4:
		_party[i].position = Vector3(time * RUN - 5.0 + i * 3.6, 2.8, -0.9)
		_party[i].light_color = Color.from_hsv(fposmod(time * 0.7 + i * 0.25, 1.0), 0.7, 1.0)
		_party[i].light_energy = (0.7 + 0.5 * k) * (0.8 + 0.2 * sin(time * 7.0 + i))


func _fly(time: float) -> void:
	var list := hits()
	for i in _mob.size():
		var at: float = list[i]
		var late := time - at
		var home := Vector3(at * RUN + 1.15, hero_at(at).y * 0.8, 0.1)
		_mob[i].visible = late > -1.4 and late < 0.5
		_mob[i].scale = Vector3.ONE * 0.85
		_mob[i].rotation.z = 0.0
		_mob[i].position = home
		if late < 0.0:
			_mob[i].position.y += absf(sin(time * 9.0 + i)) * 0.3
		else: # 前へ、はじき飛ばす
			_mob[i].position += Vector3((RUN + 5.0) * late, 6.0 * late - 8.0 * late * late, -2.0 * late)
			_mob[i].rotation.z = -late * 20.0
			_mob[i].scale *= maxf(0.02, 1.0 - late / 0.5)
	for i in 3: # 次のボスも、走りながら斬る
		var late: float = time - BEASTS[i]
		var one := _beasts[i]
		one.visible = late > -0.55 and late < 0.75
		one.scale = Vector3.ONE * 1.15
		one.rotation.z = 0.0
		one.position = Vector3(BEASTS[i] * RUN + 2.0 + maxf(0.0, -late) * 3.0, 0, 0)
		if i == 1:
			one.position.y = 0.9 + 0.3 * sin(time * 9.0)
			for s in [-1, 1]:
				(one.get_node("Wing%d" % s) as Node3D).rotation.x = 0.6 * sin(time * 14.0) * s
		if late > 0.0:
			one.position += Vector3((RUN + 6.0) * late, 7.5 * late - 6.0 * late * late, -2.5 * late)
			one.rotation.z = -late * 11.0
			one.scale *= maxf(0.02, 1.0 - late / 0.75)
	for i in _coins.size(): # 走ると、金貨が吸いこまれる
		var x := 5.0 + i * 0.8
		var ahead := x - time * RUN
		_coins[i].visible = ahead > 0.35 and ahead < 9.0
		_coins[i].position = Vector3(x, 0.75 + 0.55 * sin(i * 0.55) + 0.4, 0.55)
		_coins[i].rotation = Vector3(PI / 2.0, time * 6.0 + i * 0.4, 0)
	var from := -9.0 # 冠と、ボスを斬った時の、金貨の噴水
	for at: float in [6.75, BEASTS[0], 9.92, BEASTS[1], 12.32, BEASTS[2], 15.22]:
		if time >= at:
			from = at
	var t := time - from
	for i in _rain.size():
		var late := t - 0.006 * i
		_rain[i].visible = late > 0.0 and late < 1.1
		var a := i * 2.4
		var out := 0.8 + 3.0 * fposmod(i * i * 0.271, 1.0)
		_rain[i].position = Vector3(from * RUN + 1.6 + (RUN - 0.6) * late + cos(a) * out * late, 0.9 + (3.4 + 3.4 * fposmod(i * 0.618, 1.0)) * late - 6.0 * late * late, sin(a) * out * late * 0.6 + 0.2)
		_rain[i].rotation = Vector3(late * 10.0 + i, 0, i * 0.7)


func _look(time: float) -> void:
	var x := time * RUN
	var sway := 0.5 * sin(time * 1.3)
	var from := Vector3(x + 1.0 + sway, 1.65, 9.6)
	var to := Vector3(x + 1.3 + sway * 0.4, 1.0, 0)
	var shake := 0.02
	var punch := 0.0
	for at: float in hits() + BEASTS + [6.75, 9.92, 12.32, 15.22]:
		if time >= at:
			var big := 0.16 if at in BEASTS else 0.05
			shake += big * exp(-(time - at) * 7.0)
			punch = maxf(punch, exp(-(time - at) * 7.0) * (1.0 if big > 0.1 else 0.5))
	for one: Array in STAGES: # 場面が変わる時、ぐっと引く
		punch -= 0.9 * exp(-absf(time - one[0]) * 6.0)
	var off := Vector3(sin(time * 71.0), sin(time * 83.0 + 1.0), 0) * shake
	_camera.position = from + off
	_camera.look_at(to + off * 0.6)
	_camera.rotate_object_local(Vector3.FORWARD, deg_to_rad(2.4 * sin(time * 1.7)))
	var tall := 0.2 * tan(deg_to_rad(15.5)) * (1.0 - 0.12 * punch)
	_camera.set_frustum(tall, Vector2(0, -tall * 0.215), 0.1, 80.0)


func on_screen(at: Vector3) -> Vector2:
	return _camera.unproject_position(at) * Vector2(1280, 720) / get_viewport().get_visible_rect().size
