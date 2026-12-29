class_name EndGrowTrial
extends EndTrial
## 見た目の確認用。「成長」のED。ギルドで新人に「その戦い方、教えて！」と頼まれる。一緒に潜り、最後は2人の動きがぴったりそろう。
## 後日、その新人が、もっと小さい子に同じ言葉で頼まれる。音は tools/make_end_grow_sound.py。

const G_STOP := 2.5
const G_TALK := 3.6
const G_ASK := 5.0
const G_PICK := 6.3
const G_SAY := 7.1
const G_WIPE := 8.8
const G_NEXT := 10.0
const SHOW := 11.0           ## お手本の3回斬り
const TRY := 13.7            ## 新人が、まねして空ぶり
const COPY := 15.6           ## 構えを教わる
const HIT := 17.0            ## 新人が当てる
const BOSS := 19.6           ## 石の巨人が落ちてくる
const READY := 21.0
const DASH := 22.2           ## 2人でそろって
const LOAD := 24.0           ## ためる
const CROSS := 25.4          ## 左右から駆け抜ける
const BREAK := 26.3
const POSE := 27.0
const WIPE2 := 29.0
const NEXT2 := 30.2
const RUN2 := 30.9
const TALK2 := 31.8
const LOOK2 := 33.2
const YES2 := 34.4
const LEAVE := 35.6
const G_END := 38.6

var pupil: Doll
var pupil2: Doll             ## おそろいのマフラーを巻いた後
var small: Doll
var guild: GuildRoom
var cave := Node3D.new()
var _blobs: Array[Node3D] = []
var _golem: Node3D
var _arcs: Array[MeshInstance3D] = []
var _rocks: Array[MeshInstance3D] = []
var _puffs: Array[MeshInstance3D] = []
var _sparks: Array[MeshInstance3D] = []
var _flash: OmniLight3D
var _cave_eye: Camera3D
var _phase := -1


func _ready() -> void:
	GuildRoom.evening = false
	guild = GuildRoom.new()
	add_child(guild)
	for one in guild.get_children(): # 入口のまわりの人は外す
		if one is Doll and absf(one.position.x) < 1.2 and one.position.z > -2.0:
			one.queue_free()
	_camera = guild.camera
	_hero()
	me.hold("sword", "long")
	var look := { cloth = "f0d49a", hat = "", extra = "", skin = "b9a0e0", head = "horn", eyes = "shiny" }
	pupil = _doll(look, 1.0)
	look = look.duplicate()
	look.extra = "scarf"
	pupil2 = _doll(look, 1.0)
	for one: Doll in [pupil, pupil2]:
		one.hold("sword", "long")
		_wide[one] = _add_smile(one)
	small = _doll({ cloth = "7fc0b4", hat = "", extra = "", skin = "8fd0dc", head = "drop", eyes = "shiny" }, 0.8)
	_make_cave()
	remove_child(cave)
	_confetti(70)
	for k in 6: # 剣の軌跡
		var outer := PackedVector2Array()
		for i in 15:
			outer.append(Vector2.from_angle(lerpf(-1.25, 1.25, i / 14.0)) * 1.35)
		for i in range(1, 14): # 両はしは、外側の点と重なるので除く
			var u := 1.0 - i / 14.0
			outer.append(Vector2.from_angle(lerpf(-1.25, 1.25, u)) * (1.35 - 0.55 * sin(u * PI)))
		_arcs.append(_bit(Kit.extrude(outer, 0.02, 0.004), Color("fff0b0") if k < 3 else Color("e4d0ff"), 1.5))
	for i in 46:
		_rocks.append(_bit(Kit.block(Vector3.ONE * (0.16 + 0.11 * (i % 3)), 0.06), [Color("9a94ac"), Color("7f7896"), Color("6fe0ff")][2 if i % 7 == 0 else i % 2], 1.6 if i % 7 == 0 else 0.1))
	for i in 24:
		_puffs.append(_bit(Kit.ball(0.2), Color("efe4f4"), 0.25))
	for i in 30:
		_sparks.append(_bit(Kit.block(Vector3(0.34, 0.05, 0.03), 0.01), Color("ffe48a"), 2.0))
	_flash = OmniLight3D.new()
	_flash.light_color = Color("d8f4ff")
	_flash.omni_range = 11.0
	add_child(_flash)
	_begin([[G_TALK, G_SAY + 0.2, over(pupil, 1.75, -60.0), ["その戦い方、教えて！"]],
		[TALK2, LOOK2 + 0.5, over(small, 1.8, 90.0), ["その戦い方、教えて！"]], [YES2, LEAVE + 0.6, over(pupil2, 1.75, -60.0), ["いいよ！"]]], G_WIPE, G_NEXT, ["いいよ", "また今度"], G_ASK, G_PICK, G_SAY)


func _make_cave() -> void:
	add_child(cave)
	var m := Maze.blank(40, 20)
	m.box(3, 4, 36, 13, Maze.Tile.EMPTY, 0)
	m.rooms.append({ type = "通路", x = 3, y = 4, w = 34, h = 10 })
	for one: Array in [[3, 11, 8, 13], [31, 11, 36, 13], [3, 4, 6, 6], [33, 4, 36, 6]]:
		m.box(one[0], one[1], one[2], one[3], Maze.Tile.ROCK, -1)
	var stage := MazeStage.new()
	cave.add_child(stage)
	stage.position = Vector3(-20, 14, 0)
	stage.build(m, Rect2i(0, 0, 40, 20), 7)
	for i in 2:
		_blobs.append(MazeStage.blob(cave, Vector3.ZERO, -1.0))
	_golem = SlotBeasts.golem(cave)
	_golem.scale = Vector3.ONE * 1.55
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("1d1836")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("a89ed2")
	e.ambient_light_energy = 0.52
	e.ssao_enabled = true
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.1
	e.glow_enabled = true
	e.glow_intensity = 0.55
	e.glow_bloom = 0.05
	var world := WorldEnvironment.new()
	world.environment = e
	cave.add_child(world)
	var front := DirectionalLight3D.new()
	front.rotation_degrees = Vector3(-48, -26, 0)
	front.light_color = Color("fff0e4")
	front.light_energy = 0.75
	front.shadow_enabled = true
	front.shadow_blur = 1.5
	front.directional_shadow_max_distance = 40.0
	cave.add_child(front)
	_cave_eye = Camera3D.new()
	_cave_eye.fov = 32.0
	cave.add_child(_cave_eye)


# ---- 動き ----

func show_at(time: float, delta: float) -> void:
	clock = time
	var phase := 0 if time < G_NEXT - 0.35 else (1 if time < NEXT2 - 0.35 else 2)
	if phase != _phase:
		_phase = phase
		if phase == 1:
			remove_child(guild)
			add_child(cave)
			_camera = _cave_eye
		else:
			if cave.get_parent():
				remove_child(cave)
			if not guild.get_parent():
				add_child(guild)
			_camera = guild.camera
		_camera.make_current()
		_camera.fov = 32.0
	for one in _arcs + _rocks + _puffs + _sparks:
		one.visible = false
	_flash.light_energy = 0.0
	small.visible = phase == 2
	pupil.visible = phase != 2
	pupil2.visible = phase == 2
	for one: Doll in [me, pupil, pupil2]:
		one.rotation = Vector3.ZERO
		one.speed = 0.0
	match phase:
		0: _ask_scene(time)
		1: _fight(time)
		2: _pass_on(time)
	for one: Doll in [me, pupil, pupil2, small]:
		if one.visible:
			one._process(delta)
	_burst(time, G_SAY + 0.15 if phase == 0 else (POSE + 0.25 if phase == 1 else YES2 + 0.2), Vector3(-0.4 if phase != 1 else 2.1, 1.9, 0.6), 2.6)
	_view(time)
	paper.wipe = G_WIPE if time < SHOW else WIPE2 # 幕は2回
	paper.next = G_NEXT if time < SHOW else NEXT2
	_end(time)


func _ask_scene(time: float) -> void:
	_walk(me, [Vector3(0.2, 0.06, 5.6), Vector3(0.55, 0.06, 0.9)], time / G_STOP, 1.3)
	if time >= G_STOP:
		me.way = Vector2(0.2, 1) if time < G_TALK - 0.5 else Vector2(-1, 0.7)
	var u := (time - G_STOP + 0.1) / 0.95
	_walk(pupil, [Vector3(-4.4, 0.06, 1.7), Vector3(-0.85, 0.06, 1.0)], u, 1.9)
	if u >= 1.0:
		pupil.way = Vector2(1, 0.7)
	elif u <= 0.0:
		pupil.way = Vector2(1, 0.2)
	_cue(G_TALK, "ask", func() -> void: pupil.play(&"hop"))
	_cue(G_TALK + 0.9, "ask2", func() -> void: pupil.play(&"hop"))
	_cue(G_TALK + 0.25, "me", func() -> void: me.play(&"hop"))
	_cue(G_SAY, "yes", func() -> void: me.play(&"hop"))
	_cue(G_SAY + 0.2, "yay", func() -> void: pupil.play(&"cheer"))
	_smile(pupil, time > G_SAY + 0.1)
	_smile(me, time > G_SAY)


## 3回斬り。軌跡をつけて、当たった所に火花
func _combo(one: Doll, at: float, face: float, time: float, set_of: int, tag: String) -> void:
	_cue(at, tag + "a", func() -> void: one.play(&"slash_a"))
	_cue(at + 0.24, tag + "b", func() -> void: one.play(&"slash_b"))
	_cue(at + 0.50, tag + "c", func() -> void: one.play(&"slash_c"))
	for k in 3:
		var t: float = time - at - [0.03, 0.27, 0.70][k]
		if t < 0.0 or t > 0.2:
			continue
		var arc := _arcs[set_of * 3 + k]
		arc.visible = true
		arc.position = one.position + Vector3(face * 0.25, 0.78, 0.25)
		arc.scale = Vector3(face * (0.9 + 0.35 * float(k == 2)), 0.9 + 0.35 * float(k == 2), 1.0) * (1.0 - 0.5 * t / 0.2)
		arc.rotation.z = [-0.5, 0.5, 0.0][k] * face + face * (0.5 - t * 5.0) * (-1.0 if k == 1 else 1.0)


func _spark(time: float, at: float, where: Vector3, first := 0, count := 10) -> void:
	var t := time - at
	if t < 0.0 or t > 0.28:
		return
	for i in count:
		var one := _sparks[first + i]
		var a := i * TAU / count + first
		one.visible = true
		one.position = where + Vector3(cos(a), sin(a), 0.2) * (0.3 + 4.0 * t)
		one.rotation.z = a
		one.scale = Vector3.ONE * (1.0 - t / 0.28)


func _poof(time: float, at: float, where: Vector3, wide := 1.0) -> void:
	var t := time - at
	if t < 0.0 or t > 0.6:
		return
	for i in _puffs.size():
		var a := i * 2.4
		_puffs[i].visible = true
		_puffs[i].position = where + Vector3(cos(a) * (0.3 + 2.2 * sqrt(t)) * wide, 0.3 + absf(sin(a)) * 1.3 * sqrt(t) * wide, 0.2 + 0.3 * sin(a * 3.0))
		_puffs[i].scale = Vector3.ONE * wide * (1.0 - t / 0.6) * (0.7 + 0.5 * (i % 3))


func _fight(time: float) -> void:
	me.position = Vector3(-1.5, 0.02, 0.1)
	me.way = Vector2(1, 0.55)
	pupil.position = Vector3(-3.3, 0.02, 0.5)
	pupil.way = Vector2(1, 0.55)
	_smile(me, false)
	_smile(pupil, false)
	for one in _blobs:
		one.visible = false
	_golem.visible = false
	# お手本
	var a := _blobs[0]
	var gone := SHOW + 0.74
	a.visible = time < gone + 0.5
	a.position = Vector3(1.0 + 1.2 * (1.0 - go(time, G_NEXT, SHOW - 0.2)), 0.28 * absf(sin(time * 6.0)), 0.1)
	if time > SHOW - 0.25 and time < TRY - 1.0:
		me.position.x = lerpf(-1.5, 0.0, go(time, SHOW - 0.25, SHOW))
		me.speed = 1.6 if time < SHOW else 0.0
	_combo(me, SHOW, 1.0, time, 0, "demo")
	for k in 3:
		_spark(time, SHOW + [0.05, 0.3, 0.72][k], Vector3(0.9, 0.7, 0.4), k * 10)
	if time > gone:
		a.position += Vector3(9.0 * (time - gone), 5.0 * (time - gone), 0)
		a.rotation.z = -14.0 * (time - gone)
	else:
		a.rotation.z = 0.0
	_cue(gone + 0.15, "clap", func() -> void: pupil.play(&"clap"))
	# 新人の番。思いきり振って、ぐるぐる回って、しりもち
	var b := _blobs[1]
	var end := HIT + 0.74
	if time > TRY - 1.0 and time < BOSS:
		var back := go(time, TRY - 1.0, TRY - 0.4)
		me.position.x = lerpf(0.0, -2.4, back)
		me.speed = 1.2 if back < 1.0 else 0.0
		me.position.z = -0.2
		b.visible = time < end + 0.5
		b.position = Vector3(1.0 + 3.0 * (1.0 - go(time, TRY - 1.1, TRY - 0.2)), 0.30 * absf(sin(time * 6.0)), 0.1)
		if time > TRY + 0.3 and time < COPY: # けらけら笑う
			b.position.y = 0.42 * absf(sin(time * 11.0))
		b.rotation.z = 0.0
		var run := go(time, TRY - 0.35, TRY)
		pupil.position = Vector3(lerpf(-3.3, -0.25, run), 0.02, 0.4)
		pupil.speed = 1.8 if run > 0.0 and run < 1.0 else 0.0
		_cue(TRY, "miss", func() -> void: pupil.play(&"slash_c"))
		var whirl := clampf((time - TRY - 0.25) / 0.8, 0.0, 1.0)
		pupil.rotation.y = -TAU * 3.0 * (1.0 - pow(1.0 - whirl, 2.0))
		if whirl > 0.0 and time < COPY - 0.3:
			pupil.position.x -= 0.9 * whirl
			pupil.position.y += 0.35 * sin(clampf((time - TRY - 0.9) / 0.35, 0.0, 1.0) * PI)
			var flat := go(time, TRY + 0.95, TRY + 1.2) * (1.0 - go(time, COPY - 0.6, COPY - 0.3))
			pupil.rotation.x = -1.15 * flat
			pupil.position.y += 0.22 * flat
		elif time >= COPY - 0.3:
			pupil.position.x = -1.15
		# 並んで、同じ構えをする
		if time > COPY - 0.7:
			var near := go(time, COPY - 0.7, COPY - 0.2)
			me.position = Vector3(lerpf(-2.4, -2.5, near), 0.02, 0.15)
			_cue(COPY - 0.1, "pose", func() -> void: me.play(&"charge"))
			_cue(COPY + 0.3, "copy", func() -> void: pupil.play(&"charge"))
			if time < HIT - 0.4:
				pupil.way = Vector2(1, 0.55) if time > COPY + 0.3 else Vector2(-1, 0.6)
			_cue(HIT, "me rest", func() -> void: me.play(&""))
			var step := go(time, HIT - 0.2, HIT)
			pupil.position.x = lerpf(-1.15, 0.0, step)
			_combo(pupil, HIT, 1.0, time, 1, "first")
			for k in 3:
				_spark(time, HIT + [0.05, 0.3, 0.72][k], Vector3(0.9, 0.7, 0.4), k * 10)
			if time > end:
				b.position += Vector3(9.0 * (time - end), 5.0 * (time - end), 0)
				b.rotation.z = -14.0 * (time - end)
			_cue(end + 0.5, "did", func() -> void: pupil.play(&"cheer"))
			_cue(end + 0.4, "good", func() -> void: me.play(&"clap"))
			_smile(pupil, time > end + 0.3)
			_smile(me, time > end + 0.2)
	# 石の巨人
	if time > BOSS - 0.5:
		_golem.visible = time < BREAK
		var fall := clampf((time - BOSS + 0.35) / 0.35, 0.0, 1.0)
		_golem.position = Vector3(2.2, 9.0 * (1.0 - fall * fall), -0.3)
		_golem.rotation.z = 0.03 * sin(time * 2.0)
		_golem.rotation.y = -0.45
		_poof(time, BOSS, Vector3(2.2, 0, 0.2), 1.6)
	if time > BOSS:
		var hop := go(time, BOSS, BOSS + 0.3)
		me.position = Vector3(lerpf(-2.5, -1.6, go(time, BOSS + 0.4, READY)), 0.02 + 0.3 * sin(hop * PI), -0.25)
		pupil.position = Vector3(lerpf(0.0, -2.9, go(time, BOSS, READY - 0.2)), 0.02 + 0.3 * sin(hop * PI), 0.5)
		if time < READY:
			for one: Doll in [me, pupil]:
				for eye: Node3D in one._eyes:
					eye.scale = Vector3.ONE * 1.5
		_smile(pupil, false)
		_smile(me, false)
		_cue(READY, "g1", func() -> void: me.play(&"guard"))
		_cue(READY + 0.0, "g2", func() -> void: pupil.play(&"guard"))
		if time > READY + 0.45 and time < DASH - 0.3: # 目を合わせて、うなずく
			me.way = Vector2(-0.9, 0.9)
			pupil.way = Vector2(1.0, 0.3)
	if time > DASH - 0.2 and time < POSE:
		var rush := go(time, DASH - 0.2, DASH)
		me.position = Vector3(lerpf(-1.6, 0.75, rush), 0.02, -0.35)
		pupil.position = Vector3(lerpf(-2.9, -0.65, rush), 0.02, 0.55)
		_combo(me, DASH, 1.0, time, 0, "duo1")
		_combo(pupil, DASH, 1.0, time, 1, "duo2")
		for k in 3:
			_spark(time, DASH + [0.05, 0.3, 0.72][k], Vector3(1.5, 1.2 + 0.3 * k, 0.8), k * 10)
			var hit: float = time - DASH - [0.05, 0.3, 0.72][k]
			if hit > 0.0 and hit < 0.2:
				_golem.position.x += 0.14 * sin(hit / 0.2 * PI)
		if time > DASH + 1.0: # 左右に分かれて、ためる
			var part := go(time, DASH + 1.0, LOAD)
			me.position = Vector3(lerpf(0.75, -1.7, part), 0.02 + 0.9 * sin(part * PI), 0.0)
			pupil.position = Vector3(lerpf(-0.65, 5.9, part), 0.02 + 2.6 * sin(part * PI), 0.7)
			pupil.rotation.z = -TAU * part
			pupil.way = Vector2(-1, 0.55) if part > 0.6 else Vector2(1, 0.5)
			_cue(LOAD, "l1", func() -> void: me.play(&"charge"))
			_cue(LOAD, "l2", func() -> void: pupil.play(&"charge"))
		_golem.rotation.x = 0.16 * go(time, DASH + 0.8, LOAD)
		if time > CROSS:
			var cut := go(time, CROSS, CROSS + 0.16)
			me.position = Vector3(lerpf(-1.7, 5.4, cut), 0.02, 0.9)
			pupil.position = Vector3(lerpf(5.9, -1.4, cut), 0.02, 1.3)
			me.way = Vector2(1, 0.55)
			pupil.way = Vector2(-1, 0.55)
			_cue(CROSS, "x1", func() -> void: me.play(&"cutthrough"))
			_cue(CROSS, "x2", func() -> void: pupil.play(&"cutthrough"))
			var t := time - CROSS - 0.08
			if t > 0.0 and t < 0.5: # 交わる2本の線
				for k in 2:
					var arc := _arcs[k * 3 + 2]
					arc.visible = true
					arc.position = Vector3(2.1, 1.8, 1.5)
					arc.rotation.z = [0.6, PI - 0.6][k]
					arc.scale = Vector3(0.5, 2.2, 1.0) * (1.0 + 0.2 * t) * (1.0 - smoothstep(0.3, 0.5, t))
	var b2 := time - BREAK
	if b2 > 0.0 and b2 < 2.6:
		_poof(time, BREAK, Vector3(2.2, 0.6, 0.4), 2.2)
		_flash.position = cave.position + Vector3(2.2, 1.9, 2.4)
		_flash.light_energy = 4.5 * exp(-b2 * 3.5)
		for i in _rocks.size():
			var a2 := i * 2.4
			var v := Vector3(cos(a2) * (1.6 + 2.2 * fposmod(i * 0.618, 1.0)), 3.5 + 3.5 * fposmod(i * 0.37, 1.0), -0.3 + 0.9 * sin(a2))
			var y := 1.6 + v.y * b2 - 6.5 * b2 * b2
			_rocks[i].visible = true
			_rocks[i].position = Vector3(2.2 + v.x * minf(b2, 1.3), maxf(0.12, y), 0.2 + v.z * minf(b2, 1.3))
			_rocks[i].rotation = Vector3(a2, a2, a2) * (1.0 + minf(b2, 1.2))
			_rocks[i].scale = Vector3.ONE * (1.0 - smoothstep(1.0, 1.7, b2))
	if time > POSE - 0.4: # 同じ形で、剣をかかげる
		var u := go(time, POSE - 0.4, POSE)
		me.position = Vector3(lerpf(5.4, 3.0, u), 0.02, 0.9)
		pupil.position = Vector3(lerpf(-1.4, 1.2, u), 0.02, 0.9)
		me.way = Vector2(-0.25, 1)
		pupil.way = Vector2(0.25, 1) if time < POSE + 1.0 else Vector2(1.0, 0.7)
		_cue(POSE, "r1", func() -> void: me.play(&"raise"))
		_cue(POSE, "r2", func() -> void: pupil.play(&"raise"))
		_smile(me, true)
		_smile(pupil, true)


func _pass_on(time: float) -> void:
	if time < WIPE2 + 2.0:
		me.play(&"") if me.move == &"raise" else null
	me.position = Vector3(1.45, 0.06, 1.7)
	me.way = Vector2(-0.7, 1) if time < TALK2 else Vector2(-1, 0.45)
	pupil2.position = Vector3(-0.5, 0.06, 0.9)
	pupil2.way = Vector2(0.4, 1) if time < RUN2 + 0.7 else Vector2(-1, 0.7)
	var u := (time - RUN2) / 0.85
	_walk(small, [Vector3(-5.0, 0.06, 1.9), Vector3(-1.75, 0.06, 1.15)], u, 1.9)
	if u >= 1.0:
		small.way = Vector2(1, 0.7)
	_cue(TALK2, "s1", func() -> void: small.play(&"hop"))
	_cue(TALK2 + 0.8, "s2", func() -> void: small.play(&"hop"))
	_cue(TALK2 + 0.3, "p1", func() -> void: pupil2.play(&"hop"))
	if time > TALK2 + 0.3 and time < LOOK2 + 0.9:
		for eye: Node3D in pupil2._eyes:
			eye.scale = Vector3.ONE * 1.35
	if time > LOOK2 and time < YES2 - 0.2: # こちらを、ちらっと見る
		pupil2.way = Vector2(1, 0.6)
	_cue(LOOK2 + 0.45, "nod", func() -> void: me.play(&"hop"))
	_cue(YES2, "p2", func() -> void: pupil2.play(&"raise"))
	_cue(YES2 + 0.25, "s3", func() -> void: small.play(&"cheer"))
	_cue(YES2 + 1.7, "s4", func() -> void: small.play(&"cheer"))
	_smile(pupil2, time > YES2)
	_smile(me, time > LOOK2 + 0.3)
	if time > LEAVE: # そっと、つぎの冒険へ
		_walk(me, [Vector3(1.45, 0.06, 1.7), Vector3(1.0, 0.06, 3.2), Vector3(0.9, 0.06, 7.5)], (time - LEAVE) / 2.9, 1.2)


func _view(time: float) -> void:
	match _phase:
		0:
			_keys = [[0.0, Vector3(0.0, 5.0, 12.2), Vector3(0, 1.1, -0.6)], [2.5, Vector3(0.0, 3.0, 9.0), Vector3(0, 1.25, 0)], [3.7, Vector3(-0.2, 2.1, 6.8), Vector3(-0.2, 1.3, 0.4)], [7.0, Vector3(-0.2, 2.0, 6.4), Vector3(-0.2, 1.3, 0.4)], [9.4, Vector3(-0.2, 2.5, 7.8), Vector3(-0.2, 1.3, 0.4)]]
		1:
			_keys = [[9.6, Vector3(-1.0, 2.1, 9.4), Vector3(-1.0, 1.2, 0)], [11.0, Vector3(-0.5, 1.9, 8.2), Vector3(-0.6, 1.1, 0)], [13.4, Vector3(-0.9, 1.9, 8.4), Vector3(-0.9, 1.1, 0)], [15.4, Vector3(-1.3, 1.7, 7.0), Vector3(-1.4, 1.0, 0)], [16.8, Vector3(-1.2, 1.7, 7.0), Vector3(-1.3, 1.0, 0)], [17.6, Vector3(-0.5, 1.9, 8.0), Vector3(-0.6, 1.1, 0)], [19.2, Vector3(-0.8, 1.9, 8.0), Vector3(-0.8, 1.1, 0)], [19.8, Vector3(0.2, 2.2, 11.4), Vector3(0.2, 1.8, 0)], [21.2, Vector3(-1.2, 1.9, 8.6), Vector3(-1.0, 1.5, 0)], [22.2, Vector3(0.4, 2.0, 9.6), Vector3(0.5, 1.6, 0)], [23.4, Vector3(1.0, 2.0, 9.6), Vector3(1.1, 1.6, 0)], [24.2, Vector3(2.1, 2.0, 11.2), Vector3(2.1, 1.7, 0)], [25.4, Vector3(2.1, 1.8, 10.2), Vector3(2.1, 1.6, 0)], [26.2, Vector3(2.1, 1.9, 11.0), Vector3(2.1, 1.6, 0)], [27.0, Vector3(2.1, 1.6, 8.6), Vector3(2.1, 1.4, 0)], [29.6, Vector3(2.1, 1.5, 7.4), Vector3(2.1, 1.35, 0)]]
		2:
			_keys = [[29.8, Vector3(0.2, 2.6, 8.8), Vector3(0.1, 1.25, 0.4)], [31.8, Vector3(-0.9, 2.0, 6.4), Vector3(-0.9, 1.2, 0.6)], [33.0, Vector3(-0.8, 2.0, 6.4), Vector3(-0.8, 1.2, 0.6)], [33.7, Vector3(0.6, 2.1, 7.4), Vector3(0.6, 1.2, 0.6)], [35.2, Vector3(0.4, 2.2, 7.8), Vector3(0.4, 1.25, 0.6)], [38.6, Vector3(0.0, 5.0, 12.4), Vector3(0, 1.1, -0.6)]]
	_look(time)
	for one: Array in [[BOSS, 0.12], [BREAK, 0.10]]:
		var t: float = time - one[0]
		if t > 0.0 and t < 0.5:
			_camera.position.y += one[1] * sin(t * 42.0) * (1.0 - t / 0.5)


