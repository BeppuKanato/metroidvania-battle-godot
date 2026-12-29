class_name SlotWalk
extends Node3D
## 見た目の確認用。スロットの「ふだん」と「扉の前」。
## 1回まわすごとに、冒険者が1階おりる。灯りが10個たまると、台がしずかになって、大きな扉の前へ。
## 経過秒だけで決まる。音は tools/make_slot_walk_sound.py が同じ秒で作る。終わりは slot_finish.gd の始まりにつながる。

const SPINS := [0.8, 4.4, 8.0, 11.6]  ## 押した秒
const STOPS := [1.0, 1.5, 2.0]        ## 押してから、左・中・右が止まるまで
## 止まる絵。0=剣 1=薬 2=冠 3=骨 4=盾 5=灯り
const RESULTS := [[3, 4, 1], [5, 3, 2], [2, 2, 2], [4, 5, 3], [1, 0, 5]]
## 走りながら斬る敵。[秒, 大きさ]。絵が止まる瞬間に合わせる
const HITS := [[1.8, 0.8], [2.3, 0.8], [5.4, 0.8], [5.9, 0.8], [9.0, 0.75], [9.25, 0.75], [9.5, 0.85], [10.26, 1.7]]
const LEAPS := [[1.35, 1.80, 0.7, 0.0], [2.45, 2.80, 0.9, 1.0], [5.0, 5.40, 0.8, 0.0], [6.0, 6.40, 0.9, -1.0], [9.85, 10.26, 1.5, 1.0], [13.05, 13.60, 1.9, 1.0]] ## 跳ぶ。[初め, 終わり, 高さ, 回転]
const BOULDER := 13.6        ## 追ってきた岩を斬る
const FLY := 0.55            ## 灯りの絵が、上の列へ飛ぶ秒
const HAD := 7               ## 始めにともっている灯り
const FULL := 14.15          ## 10個そろう
const HUSH := 15.1           ## 台がさがり、暗くなる
const CIRCLE := 16.0         ## 灯りが1つずつ、扉のまわりにともる（0.12秒おき）
const PUSH := [18.0, 19.2, 20.5] ## 扉が中から押される。青、緑、赤
const OPEN := 21.9           ## 扉が開く
const GAZE := 22.7           ## 敵の目が光る
const END := 24.2
const FLOOR := 5.0           ## 1階分の長さ
const DROP := 1.4            ## 1階分の深さ
const GATE := Vector3(22.5, -5.6, -2.2)

var clock := 0.0
var me: Doll
var foe: Doll
var panel: SlotPanel
var lights: SlotDoorLights
var _cape: Node3D
var _camera: Camera3D
var _air: Environment
var _key: DirectionalLight3D
var _torch: OmniLight3D
var _spill: OmniLight3D
var _torches: Array[OmniLight3D] = []
var _leaves: Array[Node3D] = []
var _behind: MeshInstance3D
var _ring: Array[MeshInstance3D] = []
var _lid: Node3D
var _roll := 0.0
var _coins: Array[MeshInstance3D] = []
var _puffs: Array[MeshInstance3D] = []
var _dust: Array[MeshInstance3D] = []
var _mob: Array[Node3D] = []
var _boulder: MeshInstance3D
var _chunks: Array[MeshInstance3D] = []
var _done := {}


func _ready() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_4X
	Kit.night = 0.0
	_make_stairs()
	_make_gate()
	_make_air()
	me = SlotFinish.make_me(self)
	me._heavy = true # 剣は肩にかつぐ。横から見て、顔に重ならないように
	_cape = me.get_meta("cape")
	foe = SlotFinish.make_foe(self)
	foe.position = GATE + Vector3(0, 0, -2.6)
	foe.way = Vector2(0, 1)
	foe._heavy = true
	foe.scale = Vector3.ONE * 2.3
	for one: Doll in [me, foe]:
		one.set_process(false)
	for i in 60:
		_coins.append(_bit(Kit.lathe([[0.0, 0.0], [0.11, 0.0], [0.11, 0.04], [0.0, 0.04]], 14), Color("f6c945"), 0.35))
	for i in HITS.size(): # 敵。最後の1匹は、群れの親玉
		_mob.append(MazeStage.blob(self, Vector3.ZERO, -0.9))
	_boulder = Kit.put(self, Kit.ball(1.05), Vector3.ZERO, Kit.paint(Color("9a8cae"), 1, Color("5f5278"), 1.4, 0.2))
	for i in 44:
		_chunks.append(_bit(Kit.block(Vector3(0.30, 0.24, 0.26), 0.05), Color("9a8cae"), 0.1))
	for i in 14:
		_puffs.append(_bit(Kit.ball(0.12), Color("9b7bd0"), 0.3))
	for i in 24:
		_dust.append(_bit(Kit.block(Vector3(0.12, 0.1, 0.1), 0.03), Color("8d84a6"), 0.1))
	var layer := CanvasLayer.new()
	add_child(layer)
	lights = SlotDoorLights.new()
	lights.stage = self
	layer.add_child(lights)
	panel = SlotPanel.new()
	layer.add_child(panel)
	show_at(0.0, 0.0)


func _bit(mesh: Mesh, color: Color, power: float) -> MeshInstance3D:
	var one := Kit.put(self, mesh, Vector3(0, -90, 0), Kit.paint(color, 0, Color.WHITE, 1.0, 0.0, power))
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return one


## 5段おりるごとに、踊り場
func _make_stairs() -> void:
	var bits := Node3D.new()
	var stone := Kit.paint(Color("a596b4"), 1, Color("6d6088"), 1.0, 0.12)
	var edge := Kit.paint(Color("cbbdd2"))
	for k in 5:
		var y := -DROP * k
		var last := k == 4
		var wide := 9.0 if last else 2.0
		var mid := FLOOR * k + (3.5 if last else 0.0)
		Kit.put(bits, Kit.block(Vector3(wide, 4.0, 4.4), 0.05), Vector3(mid, y - 2.0, -0.2), stone)
		Kit.put(bits, Kit.block(Vector3(wide, 0.12, 0.12), 0.03), Vector3(mid, y - 0.05, 2.0), edge)
		if last:
			break
		for j in 4:
			var at := Vector3(FLOOR * k + 1.3 + 0.6 * j, y - 0.28 * (j + 1), 0)
			Kit.put(bits, Kit.block(Vector3(0.6, 4.0, 4.4), 0.04), at + Vector3(0, -2.0, -0.2), stone)
			Kit.put(bits, Kit.block(Vector3(0.6, 0.1, 0.12), 0.03), at + Vector3(0, -0.04, 2.0), edge)
		Kit.put(bits, Kit.block(Vector3(0.6, 4.0, 4.4), 0.04), Vector3(FLOOR * k + 3.7, y - DROP - 2.0, -0.2), stone)
	for k in 4: # 奥の壁。踊り場ごとに、くぼみと灯り
		var y := -DROP * k
		var from := FLOOR * k - (6.0 if k == 0 else 1.0)
		var to := minf(FLOOR * k + 4.0, 17.0)
		Kit.put(bits, Kit.block(Vector3(to - from, 14.0, 0.4), 0.03), Vector3((from + to) / 2.0, y + 1.5, -2.45), Kit.paint(Color("6a5d86"), 1, Color("4a4068"), 0.9, 0.12))
		Kit.put(bits, Kit.extrude(Kit.arch(1.7, 1.7, 0.85), 0.12, 0.04), Vector3(FLOOR * k, y, -2.2), Kit.paint(Color("8c7ea6")))
		Kit.put(bits, Kit.extrude(Kit.arch(1.35, 1.6, 0.68), 0.12, 0.03), Vector3(FLOOR * k, y, -2.14), Kit.paint(Color("453a60")))
		for s: float in [1.35, 3.6]:
			if FLOOR * k + s > 17.0:
				continue
			Kit.put(bits, Kit.lathe([[0.32, -3.0], [0.32, 0.1], [0.24, 0.3], [0.22, 4.4], [0.34, 4.7], [0.36, 6.0]], 18), Vector3(FLOOR * k + s, y - 0.4, -2.05), Kit.paint(Color("8478a0")))
		_flame(bits, Vector3(FLOOR * k + 2.45, y + 1.15, -2.0))
	var chest := Node3D.new() # 地下3つ目の踊り場の宝箱
	chest.position = Vector3(FLOOR * 2 + 0.75, -DROP * 2, -0.35)
	chest.rotation_degrees.y = -22
	add_child(chest)
	Kit.put(chest, Kit.block(Vector3(0.78, 0.42, 0.52), 0.05), Vector3(0, 0.21, 0), Kit.paint(Color("b5793f")))
	for x: float in [-0.27, 0.27]:
		Kit.put(chest, Kit.block(Vector3(0.09, 0.44, 0.56), 0.02), Vector3(x, 0.21, 0), Kit.paint(Color("f0c24a")))
	_lid = Node3D.new()
	_lid.position = Vector3(0, 0.42, -0.26)
	chest.add_child(_lid)
	Kit.put(_lid, Kit.block(Vector3(0.82, 0.2, 0.56), 0.06), Vector3(0, 0.1, 0.27), Kit.paint(Color("c98a4c")))
	for x: float in [-0.27, 0.27]:
		Kit.put(_lid, Kit.block(Vector3(0.1, 0.22, 0.6), 0.02), Vector3(x, 0.1, 0.27), Kit.paint(Color("f0c24a")))
	Kit.put(_lid, Kit.block(Vector3(0.15, 0.18, 0.06), 0.03), Vector3(0, 0.03, 0.56), Kit.paint(Color("ffe08a")))
	Kit.bake(bits, self)


func _flame(bits: Node3D, at: Vector3) -> void:
	Kit.put(bits, Kit.lathe([[0.0, 0.0], [0.08, 0.0], [0.17, 0.2], [0.0, 0.18]], 14), at, Kit.paint(Color("4a4360")))
	Kit.put(bits, Kit.lathe([[0.0, 0.0], [0.11, 0.09], [0.08, 0.23], [0.0, 0.42]], 12), at + Vector3(0, 0.16, 0), Kit.paint(Color("ffb454"), 0, Color.WHITE, 1.0, 0.0, 1.7))
	var fire := OmniLight3D.new()
	fire.position = at + Vector3(0, 0.5, 0.8)
	fire.light_color = Color("ffa860")
	fire.omni_range = 4.6
	add_child(fire)
	_torches.append(fire)


## 突き当たりの、大きな扉
func _make_gate() -> void:
	var bits := Node3D.new()
	var hole := PackedVector2Array([Vector2(-5.5, 0), Vector2(-2.1, 0)])
	for i in 25:
		var a := PI - PI * i / 24.0
		hole.append(Vector2(cos(a) * 2.1, 2.8 + sin(a) * 1.9))
	hole.append_array([Vector2(2.1, 0), Vector2(6.5, 0), Vector2(6.5, 13), Vector2(-5.5, 13)])
	Kit.put(bits, Kit.extrude(hole, 0.5, 0.02), GATE, Kit.paint(Color("5d5279"), 1, Color("40365c"), 0.9, 0.12))
	Kit.put(bits, Kit.extrude(Kit.shell(4.2, 2.8, 1.9, 0.5), 0.5, 0.06), GATE + Vector3(0, 0, 0.3), Kit.paint(Color("9488b0"), 0, Color.WHITE, 1.0, 0.14))
	for s: float in [-1.0, 1.0]:
		Kit.put(bits, Kit.block(Vector3(0.5, 2.8, 0.5), 0.05), GATE + Vector3(s * 2.35, 1.4, 0.3), Kit.paint(Color("9488b0"), 0, Color.WHITE, 1.0, 0.14))
		Kit.put(bits, Kit.lathe([[0.6, 0.0], [0.58, 0.35], [0.4, 0.55], [0.36, 5.4], [0.6, 5.9], [0.62, 8.0]], 20), GATE + Vector3(s * 3.75, 0, 0.55), Kit.paint(Color("7a6e98")))
	Kit.put(bits, Kit.block(Vector3(7, 0.1, 6), 0.02), GATE + Vector3(0, -0.06, -3.2), Kit.paint(Color("6d6088")))
	Kit.bake(bits, self)
	for s: float in [-1.0, 1.0]: # 扉。ちょうつがいは外側
		var leaf := Node3D.new()
		leaf.position = GATE + Vector3(s * 2.1, 0, -0.1)
		add_child(leaf)
		_leaves.append(leaf)
		var shape := PackedVector2Array([Vector2(0, 0)])
		for i in 13:
			var a := PI / 2.0 * i / 12.0
			shape.append(Vector2(s * (cos(a) * 2.09 - 2.1), 2.8 + sin(a) * 1.88))
		shape.append(Vector2(-s * 2.09, 0))
		Kit.put(leaf, Kit.extrude(shape, 0.22, 0.03), Vector3.ZERO, Kit.paint(Color("54476e"), 0, Color.WHITE, 1.0, 0.16))
		for y: float in [0.5, 1.7, 2.9]:
			Kit.put(leaf, Kit.block(Vector3(1.95, 0.2, 0.1), 0.04), Vector3(-s * 1.02, y, 0.14), Kit.paint(Color("c79a4a")))
			for i in 4:
				Kit.put(leaf, Kit.ball(0.06), Vector3(-s * (0.25 + 0.5 * i), y, 0.2), Kit.paint(Color("f0cd7a")))
		Kit.put(leaf, Kit.lathe([[0.17, -0.03], [0.21, 0.0], [0.17, 0.03], [0.17, -0.03]], 24), Vector3(-s * 1.75, 2.28, 0.2), Kit.paint(Color("f0cd7a")), Vector3(90, 0, 0))
	_behind = Kit.put(self, Kit.block(Vector3(12, 9, 0.1), 0.01), GATE + Vector3(0, 3.5, -5.2), Kit.paint(Color.BLACK))
	_behind.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 10:
		_ring.append(_bit(Kit.ball(0.13), Color("ffcf6a"), 2.0))
		_ring[i].position = ring_at(i)
		_ring[i].visible = false


## 扉のまわりの、灯りの場所
static func ring_at(i: int) -> Vector3:
	var a := PI - PI * (i + 0.5) / 10.0
	return GATE + Vector3(cos(a) * 2.35, 2.75 + sin(a) * 2.15, 0.7)


func _make_air() -> void:
	_air = Environment.new()
	_air.background_mode = Environment.BG_COLOR
	_air.background_color = Color("120e22")
	_air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_air.ssao_enabled = true
	_air.glow_enabled = true
	_air.glow_bloom = 0.06
	_air.glow_intensity = 0.5
	_air.adjustment_enabled = true
	_air.adjustment_saturation = 1.1
	var world := WorldEnvironment.new()
	world.environment = _air
	add_child(world)
	_key = DirectionalLight3D.new()
	_key.rotation_degrees = Vector3(-48, -26, 0)
	_key.shadow_enabled = true
	_key.shadow_blur = 1.5
	_key.directional_shadow_max_distance = 26.0
	add_child(_key)
	_torch = OmniLight3D.new()
	_torch.omni_range = 5.0
	_torch.light_color = Color("ffd9a8")
	add_child(_torch)
	_spill = OmniLight3D.new()
	_spill.omni_range = 9.0
	_spill.position = GATE + Vector3(0, 1.8, 1.6)
	add_child(_spill)
	_camera = Camera3D.new()
	add_child(_camera)
	_camera.make_current()


# ---- 台の決まり。絵の画面と音も、ここを見る ----

static func stop_at(spin: int, reel: int) -> float:
	return SPINS[spin] + STOPS[reel]


## 灯りの絵が止まった [秒, どの列, 何個目]
static func lamps() -> Array:
	var out := []
	for i in SPINS.size():
		for r in 3:
			if RESULTS[i + 1][r] == 5:
				out.append([stop_at(i, r), r, HAD + out.size()])
	return out


static func heat(time: float) -> Color:
	var out := Color("6fb8ff")
	out = out.lerp(Color("6ff0a0"), smoothstep(PUSH[1], PUSH[1] + 0.12, time))
	return out.lerp(Color("ff5a48"), smoothstep(PUSH[2], PUSH[2] + 0.12, time))


## 扉の開き具合（度）。押されるたびに少し開き、最後に一気に開く
static func opened(time: float) -> float:
	var out := 0.0
	for i in 3:
		var t: float = time - PUSH[i]
		if t > 0.0:
			out += [1.2, 2.2, 4.0][i] * (1.0 - exp(-t * 16.0)) + 2.2 * exp(-t * 6.0) * sin(minf(t * 11.0, PI))
	return out + 88.0 * (1.0 - pow(1.0 - clampf((time - OPEN) / 1.1, 0.0, 1.0), 2.6))


static func ground(x: float) -> float:
	var k := floorf((x + 1.0) / FLOOR)
	if k >= 4.0:
		return -DROP * 4.0
	var along := (x - k * FLOOR - 1.0) / 0.6
	if along <= 0.0:
		return -DROP * k
	return -DROP * k - 0.28 * minf(5.0, floorf(along) + smoothstep(0.0, 0.6, fposmod(along, 1.0)))


## 跳んでいる高さ
static func leap(time: float) -> float:
	for one: Array in LEAPS:
		if time > one[0] and time < one[1]:
			return one[2] * sin((time - one[0]) / (one[1] - one[0]) * PI)
	return 0.0


## 敵のいる場所
static func mob_at(i: int) -> Vector3:
	var x: float = place(HITS[i][0]) + (1.25 if HITS[i][1] > 1.0 else 0.95)
	return Vector3(x, ground(x), 0.1)


static func rock_at(time: float) -> Vector3:
	var x := place(minf(time, BOULDER)) - lerpf(5.2, 1.75, smoothstep(SPINS[3] + 0.1, BOULDER, time))
	return Vector3(x, ground(x) + 1.05 + 0.18 * absf(sin(time * 13.0)), -0.1)


static func place(time: float) -> float:
	var x := -0.4
	for s: float in SPINS:
		var u := clampf((time - s - 0.1) / 1.85, 0.0, 1.0)
		x += FLOOR * lerpf(u, smoothstep(0.0, 1.0, u), 0.35)
	return x + 1.35 * smoothstep(HUSH + 0.2, HUSH + 1.7, time)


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


func _act(time: float, delta: float) -> void:
	var x := place(time)
	me.position = Vector3(x, ground(x) + leap(time), 0.55 * smoothstep(HUSH + 0.2, HUSH + 1.7, time))
	me.speed = 3.0 if place(time + 0.02) - x > 0.008 else 0.0
	me.way = Vector2(1, 0.55) if time < HUSH + 1.6 else Vector2(0.55, -1)
	for i in HITS.size():
		var move: StringName = &"slash_c" if HITS[i][1] > 1.0 else ([&"slash_a", &"slash_b"][i % 2])
		_cue(HITS[i][0] - (0.25 if HITS[i][1] > 1.0 else 0.07), "hit%d" % i, func() -> void: me.play(move))
	_cue(SPINS[0] + 2.1, "hop1", func() -> void: me.play(&"hop"))
	_cue(SPINS[1] + 2.15, "hop2", func() -> void: me.play(&"raise"))
	_cue(SPINS[1] + 3.0, "hop2b", func() -> void: me.play(&"hop"))
	_cue(BOULDER - 0.27, "rock", func() -> void: me.play(&"slash_c"))
	if time > 13.2 and time < BOULDER + 0.35:
		me.way = Vector2(-1, 0.55)
	me.rotation = Vector3.ZERO
	for one: Array in LEAPS:
		if time > one[0] and time < one[1]:
			me.rotation.z = -TAU * one[3] * smoothstep(one[0], one[1] - 0.06, time)
	me._step += delta * 7.0 * float(me.speed > 0.1) # 小走り
	_cue(FULL + 0.05, "hop3", func() -> void: me.play(&"hop"))
	_cue(PUSH[2] + 0.1, "ready", func() -> void: me.play(&"guard"))
	me._process(delta)
	foe._process(delta * 0.4)
	_cape.rotation.x = 0.35 + (0.7 if me.speed > 0.1 else 0.1) + 0.1 * sin(time * 9.0) + 0.9 * smoothstep(OPEN, OPEN + 0.3, time) * float(time > OPEN)
	_lid.rotation.x = -1.9 * smoothstep(SPINS[1] + 2.1, SPINS[1] + 2.3, time)
	var a := deg_to_rad(opened(time))
	_leaves[0].rotation.y = a
	_leaves[1].rotation.y = -a


func _shine(time: float) -> void:
	var dark := smoothstep(HUSH, HUSH + 0.7, time)
	_key.light_energy = lerpf(0.75, 0.16, dark)
	_key.light_color = Color("ffeed8").lerp(Color("a9b4ff"), dark)
	_air.ambient_light_color = Color("a294c4").lerp(Color("6a68b0"), dark)
	_air.ambient_light_energy = lerpf(0.62, 0.30, dark)
	for i in _torches.size():
		_torches[i].light_energy = (1.7 + 0.2 * sin(time * 9.0 + i * 2.0)) * (1.0 - 0.9 * dark)
	_torch.position = me.position + Vector3(0.2, 1.7, 1.6)
	_torch.light_energy = lerpf(0.55, 0.35, dark)
	var tint := heat(time)
	var open := smoothstep(0.0, 9.0, opened(time))
	var strong := float(time > PUSH[0]) * (0.5 + 1.0 * open) + 1.6 * smoothstep(OPEN, OPEN + 0.5, time)
	_behind.material_override = Kit.paint(Color(snappedf(tint.r, 0.05), snappedf(tint.g, 0.05), snappedf(tint.b, 0.05)).darkened(0.45), 0, Color.WHITE, 1.0, 0.0, snappedf(0.2 + minf(strong, 1.6) * 0.35, 0.1)) if time > PUSH[0] else Kit.paint(Color.BLACK)
	var ringed := 0
	for i in 10:
		_ring[i].visible = time > CIRCLE + i * 0.12 + 0.35
		ringed += int(_ring[i].visible)
	_spill.light_color = Color("ffcf8a").lerp(tint, float(time > PUSH[0]))
	_spill.light_energy = ringed * 0.07 + strong * 1.7


func _fly(time: float) -> void:
	var t: float = time - SPINS[1] - 2.2 # 宝箱の金貨
	for i in _coins.size():
		var late := t - i * 0.012
		_coins[i].visible = late > 0.0 and late < 1.35
		var a := i * 2.4
		_coins[i].position = Vector3(10.75 + cos(a) * late * (0.6 + 2.2 * fposmod(i * 0.37, 1.0)), -DROP * 2 + 0.5 + (4.0 + 2.2 * fposmod(i * 0.618, 1.0)) * late - 5.0 * late * late, -0.3 + sin(a) * late * 1.4)
		_coins[i].rotation = Vector3(late * 11.0 + i, 0, i)
	for i in _mob.size(): # 待ちかまえ、斬られると飛んでいく
		var late: float = time - HITS[i][0]
		var home := mob_at(i)
		_mob[i].visible = late > -2.6 and late < 0.55
		_mob[i].scale = Vector3.ONE * HITS[i][1]
		_mob[i].rotation.z = 0.0
		if late < 0.0:
			var big: bool = HITS[i][1] > 1.0
			_mob[i].position = home + Vector3(0, absf(sin(time * (5.0 if big else 8.0) + i)) * 0.28, 0)
			_mob[i].scale.y *= 1.0 + 0.10 * sin(time * 10.0 + i)
			if late > -0.3: # 飛びかかる
				_mob[i].position += Vector3(0.5 - 0.5 * (1.0 + late / 0.3), 0.45 * sin((1.0 + late / 0.3) * PI), 0)
		else:
			_mob[i].position = home + Vector3((4.0 + i % 3) * late * (1 if i % 2 else 1), 5.5 * late - 7.0 * late * late, -1.6 * late)
			_mob[i].rotation.z = -late * 16.0
			_mob[i].scale *= maxf(0.02, 1.0 - late / 0.55)
	_boulder.visible = time > SPINS[3] and time < BOULDER
	_boulder.position = rock_at(time)
	_boulder.rotation.z = -_boulder.position.x / 1.05
	t = time - BOULDER
	for i in _chunks.size():
		_chunks[i].visible = t > 0.0 and t < 1.2
		var a := i * 2.4
		var fast := 1.0 + 3.8 * fposmod(i * i * 0.271, 1.0)
		_chunks[i].position = rock_at(BOULDER) + Vector3(cos(a) * fast * t, sin(a) * fast * t + 2.6 * t - 5.5 * t * t, (0.4 + 0.6 * fposmod(i * 0.37, 1.0)) * fast * t * 0.6)
		_chunks[i].rotation = Vector3(t * 8.0 + i, t * 6.0, i)
		_chunks[i].scale = Vector3.ONE * (0.7 + 1.3 * fposmod(i * 0.77, 1.0)) * maxf(0.01, 1.0 - t / 1.2)
	t = time - SPINS[2] - 2.26 # とげとげが、はじける
	for i in _puffs.size():
		_puffs[i].visible = t > 0.0 and t < 0.5
		var a := i * 2.4
		_puffs[i].position = (mob_at(7) + Vector3(0, 0.7, 0)) + Vector3(cos(a), sin(a), 0.5 * sin(a * 2.0)) * (1.6 * (1.0 - exp(-t * 7.0)))
		_puffs[i].scale = Vector3.ONE * maxf(0.01, 1.4 - t * 2.8)
	for i in _dust.size(): # 押されるたびに、扉の上から石のかけら
		var from: float = PUSH[i % 3] if i < 15 else OPEN
		var late := time - from - 0.02 * i
		_dust[i].visible = late > 0.0 and late < 0.95
		_dust[i].position = GATE + Vector3(-2.0 + 4.0 * fposmod(i * 0.618, 1.0), 4.6 - 5.0 * late * late, 0.8 + 0.5 * fposmod(i * 0.37, 1.0))
		_dust[i].rotation = Vector3(late * 7.0 + i, late * 5.0, i)


func _look(time: float) -> void:
	var x := 0.5 * (place(time - 0.12) + place(time - 0.25)) + 1.1
	var from := Vector3(x, 0.5 * (ground(place(time - 0.1)) + ground(place(time - 0.3))) + 1.75, 9.8)
	var to := from + Vector3(0, -0.75, -9.8)
	var go := smoothstep(HUSH + 0.1, CIRCLE + 0.5, time)
	from = from.lerp(GATE + Vector3(0, 2.0, 12.0), go)
	to = to.lerp(GATE + Vector3(0, 2.35, 0), go)
	var push := smoothstep(PUSH[0], OPEN, time)
	from.z -= 1.6 * push + 4.2 * pow(smoothstep(OPEN + 0.2, END, time), 2.0)
	to.y -= 0.35 * smoothstep(OPEN, END, time)
	var shake := 0.0
	for one: Array in [[1.8, 0.05], [2.3, 0.05], [5.4, 0.05], [5.9, 0.05], [6.6, 0.10], [9.0, 0.05], [9.25, 0.05], [9.5, 0.06], [10.26, 0.18], [BOULDER, 0.24], [FULL, 0.10], [PUSH[0], 0.06], [PUSH[1], 0.10], [PUSH[2], 0.17], [OPEN, 0.16], [GAZE, 0.12]]:
		if time >= one[0]:
			shake += one[1] * exp(-(time - one[0]) * 5.0)
	shake += 0.035 * smoothstep(SPINS[3] + 0.2, BOULDER, time) * float(time < BOULDER) # 岩の地ひびき
	var off := Vector3(sin(time * 71.0), sin(time * 83.0 + 1.0), 0) * shake
	_camera.position = from + off
	_camera.look_at(to + off * 0.6)
	var run := 1.0 if me.speed > 0.1 else 0.0
	_roll = lerpf(_roll, run * 2.6 * (1.0 if int(time / 3.6) % 2 else -1.0), 0.14)
	_camera.rotate_object_local(Vector3.FORWARD, deg_to_rad(_roll * (1.0 - go)))
	var punch := 0.0 # 当たった瞬間、ぐっと寄る
	for at: float in [1.8, 2.3, 5.4, 5.9, 6.6, 9.0, 9.25, 9.5, 10.26, BOULDER, FULL]:
		if time >= at:
			punch = maxf(punch, exp(-(time - at) * 6.0))
	# ふだんは台が下にあるので、見る真ん中を上へずらす
	var tall := 0.2 * tan(deg_to_rad(15.5)) * (1.0 - 0.11 * punch * (1.0 - go))
	_camera.set_frustum(tall, Vector2(0, -tall * lerpf(0.215, 0.0, go)), 0.1, 80.0)


func on_screen(at: Vector3) -> Vector2:
	return _camera.unproject_position(at) * Vector2(1280, 720) / get_viewport().get_visible_rect().size
