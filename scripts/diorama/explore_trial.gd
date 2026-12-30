class_name ExploreTrial
extends EndTrial
## 見た目の確認用。ダンジョンに潜っている間の画面表示を、ひと続きの探索で見せる。
## 斬る → スキル → かけら → 宝 → 出来事の予告 → 地図 → 青い子とぶつかる → 必殺技 → 宝の雨で1位に。
## 経過秒だけで決まる。音は tools/make_explore_sound.py。

const X_END := 30.0
const COMBO := 2.7
const POP_1 := 3.45
const FIRE := 5.2
const POP_2 := 5.75
const SHARD := 8.3
const CUP := 10.2
const NOTICE := 12.0         ## 宝の雨の予告。10秒前
const MAP_ON := 12.9
const MAP_OFF := 15.2
const HIT := 17.86
const FULL := 18.7           ## 必殺技がたまる
const BURST := 19.4
const WAVE := 20.0
const GRAB := 21.7
const RAIN := 22.0
const CATCH := 25.0
const LAST := 27.8
const START_LEFT := 56.0
## 道のり。[始まり, 終わり, x, y, x, y, 跳ぶ高さ]
const WAY := [[0.7, 2.6, 2.0, 0.0, 5.0, 0.0, 0.0], [4.1, 4.95, 5.0, 0.0, 7.4, 0.0, 0.0], [6.1, 7.2, 7.4, 0.0, 12.4, 0.0, 0.0], [7.25, 7.85, 12.4, 0.0, 14.9, 3.0, 1.5], [7.9, 8.3, 14.9, 3.0, 16.3, 3.0, 0.0],
	[8.9, 9.5, 16.3, 3.0, 18.9, 6.0, 1.5], [9.55, 10.2, 18.9, 6.0, 20.9, 6.0, 0.0], [13.3, 14.6, 20.9, 6.0, 23.2, 6.0, 0.0], [15.4, 15.95, 23.2, 6.0, 25.4, 3.0, 0.9], [16.1, 16.7, 25.4, 3.0, 29.4, 0.0, 0.9], [HIT + 0.02, HIT + 0.4, 29.4, 0.0, 28.3, 0.0, 0.5],
	[20.9, GRAB, 28.3, 0.0, 31.0, 0.0, 0.0], [22.1, 24.2, 31.0, 0.0, 38.4, 0.0, 0.0], [24.3, CATCH, 38.4, 0.0, 40.2, 0.0, 1.3], [26.6, LAST, 40.2, 0.0, 44.6, 0.0, 0.0]]
const LOOKS4 := [{ cloth = "eee0c4", hat = "", extra = "scarf", skin = "8fd0dc", head = "cat", eyes = "shiny" }, { cloth = "e58f86", hat = "cap", tint = "e0503c", extra = "scarf", skin = "f3d274", head = "bear", eyes = "round" }, { cloth = "6ea3d6", hat = "witch", tint = "3f78c4", extra = "", skin = "f6d9c0", head = "bunny", eyes = "round" }, { cloth = "8cbf7c", hat = "hood", tint = "67a066", extra = "", skin = "f2a0b4", head = "drop", eyes = "smile" }]

var hud := ExploreHud.new()
var rival: Doll
var _slimes: Array[Node3D] = []
var _cups: Array[Node3D] = []     ## 台の宝、青い子が落とす宝、雨の2つ
var _shard: Node3D
var _fire: MeshInstance3D
var _arcs: Array[MeshInstance3D] = []
var _sparks: Array[MeshInstance3D] = []
var _puffs: Array[MeshInstance3D] = []
var _rings: Array[MeshInstance3D] = []
var _aura: MeshInstance3D
var _follow: Node3D
var _glow: OmniLight3D
var _eye_at := Vector3(5, 3, 0)


func _ready() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var m := Maze.blank(76, 24)
	m.box(3, 5, 43, 17, Maze.Tile.EMPTY, 0)
	m.box(44, 13, 46, 17, Maze.Tile.EMPTY, 0)
	m.box(47, 7, 71, 17, Maze.Tile.EMPTY, 1)
	m.rooms.append({ type = "通路", x = 3, y = 5, w = 41, h = 13 })
	m.rooms.append({ type = "通路", x = 47, y = 7, w = 25, h = 11 })
	for one: Array in [[24, 15, 36, 17], [28, 12, 33, 14], [3, 15, 5, 17], [64, 15, 71, 17], [10, 5, 14, 6], [38, 5, 43, 7]]:
		m.box(one[0], one[1], one[2], one[3], Maze.Tile.ROCK, -1)
	var stage := MazeStage.new()
	add_child(stage)
	stage.position = Vector3(-10, 18, 0)
	stage.build(m, Rect2i(0, 0, 76, 24), 5)
	_make_dark()
	me = _doll(LOOKS4[0], 1.25)
	me.hold("sword", "long")
	_wide[me] = _add_smile(me)
	rival = _doll(LOOKS4[2], 1.25)
	rival.hold("hammer")
	for x: float in [6.5, 11.6]:
		_slimes.append(MazeStage.blob(self, Vector3(x, 0, 0.3), -1.0))
	for i in 4:
		var cup := MazeStage.cup(self, Vector3.ZERO)
		cup.scale = Vector3.ONE * 1.15
		_cups.append(cup)
	_shard = Node3D.new()
	add_child(_shard)
	Kit.put(_shard, Kit.lathe([[0.0, -0.32], [0.2, 0.0], [0.0, 0.36]], 6), Vector3.ZERO, Kit.paint(Color("7ff0c0"), 0, Color.WHITE, 1.0, 0.0, 1.0))
	_fire = _bit(Kit.ball(0.3), Color("ffa040"), 2.4)
	var outer := PackedVector2Array()
	for i in 15:
		outer.append(Vector2.from_angle(lerpf(-1.25, 1.25, i / 14.0)) * 1.45)
	for i in range(1, 14):
		var u := 1.0 - i / 14.0
		outer.append(Vector2.from_angle(lerpf(-1.25, 1.25, u)) * (1.45 - 0.6 * sin(u * PI)))
	for tint: Color in [Color("fff0b0"), Color("b8dcff")]:
		_arcs.append(_bit(Kit.extrude(outer, 0.02, 0.004), tint, 1.5))
	for i in 36:
		_sparks.append(_bit(Kit.block(Vector3(0.34, 0.055, 0.03), 0.01), Color("ffe48a"), 2.0))
	for i in 28:
		_puffs.append(_bit(Kit.ball(0.2), Color("efe4f4"), 0.3))
	for i in 3: # 必殺技の衝撃波
		var ring := TorusMesh.new()
		ring.inner_radius = 0.9
		ring.outer_radius = 1.0
		_rings.append(_bit(ring, Color("ffe07a"), 2.2))
	var shell := StandardMaterial3D.new()
	shell.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shell.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shell.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	shell.albedo_color = Color(1.0, 0.78, 0.25, 0.22)
	_aura = Kit.put(self, Kit.ball(1.25), Vector3.ZERO, shell)
	_glow = OmniLight3D.new()
	_glow.light_color = Color("ffd070")
	_glow.omni_range = 8.0
	add_child(_glow)
	_follow = WatchTrial._bird(self, 0.62)
	_confetti(60)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	show_at(0.0, 0.0)


func _make_dark() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("1d1836")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("b0a4da")
	e.ambient_light_energy = 0.55
	e.ssao_enabled = true
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.1
	e.glow_enabled = true
	e.glow_intensity = 0.5
	var world := WorldEnvironment.new()
	world.environment = e
	add_child(world)
	var front := DirectionalLight3D.new()
	front.rotation_degrees = Vector3(-48, -26, 0)
	front.light_color = Color("fff0e4")
	front.light_energy = 0.75
	front.shadow_enabled = true
	front.shadow_blur = 1.5
	front.directional_shadow_max_distance = 48.0
	add_child(front)
	_camera = Camera3D.new()
	_camera.fov = 28.0
	add_child(_camera)
	_camera.make_current()


# ---- 動き ----

func show_at(time: float, delta: float) -> void:
	clock = time
	for one in _arcs + _sparks + _puffs + _rings:
		one.visible = false
	_hero_moves(time)
	_rival_moves(time)
	_things(time)
	me._process(delta)
	if rival.visible:
		rival._process(delta)
	_look_at_me(time)
	_fill(time, delta)


func _hero_moves(time: float) -> void:
	var at := Vector2(WAY[0][2], WAY[0][3])
	me.speed = 0.0
	me.airborne = false
	for leg: Array in WAY:
		if time < leg[0]:
			break
		var u := clampf((time - leg[0]) / (leg[1] - leg[0]), 0.0, 1.0)
		at = Vector2(lerpf(leg[2], leg[4], u), lerpf(leg[3], leg[5], u) + leg[6] * 4.0 * u * (1.0 - u) * 0.75)
		if u < 1.0:
			me.speed = 1.6
			me.airborne = leg[6] > 0.0
			me.rise = 9.0 * (1.0 - 2.0 * u)
	me.position = Vector3(at.x, at.y + 0.02, 0.4)
	me.way = Vector2(1, 0.45)
	if time > HIT and time < HIT + 0.4: # 押されても、相手を見ている
		me.speed = 0.0
	_cue(COMBO, "a", func() -> void: me.play(&"slash_a"))
	_cue(COMBO + 0.24, "b", func() -> void: me.play(&"slash_b"))
	_cue(COMBO + 0.48, "c", func() -> void: me.play(&"slash_c"))
	for d: float in [0.03, 0.27, 0.68]:
		_sweep(time, COMBO + d, 0, me, 1.0)
		_burst_at(time, COMBO + d + 0.03, Vector3(6.2, 0.75, 0.9), 0)
	_cue(FIRE - 0.2, "cast", func() -> void: me.play(&"cast"))
	_cue(CUP + 0.05, "yay", func() -> void: me.play(&"cheer"))
	_cue(HIT, "ouch", func() -> void: me.play(&"hurt"))
	_cue(BURST, "load", func() -> void: me.play(&"charge"))
	_cue(WAVE - 0.12, "slam", func() -> void: me.play(&"cutthrough"))
	_cue(CATCH + 0.1, "win", func() -> void: me.play(&"cheer"))
	_cue(LAST + 0.1, "win2", func() -> void: me.play(&"raise"))
	if time > CUP and time < CUP + 1.3 or time > CATCH + 0.1 and time < 26.5 or time > LAST + 0.1:
		me.way = Vector2(0.15, 1)
	_smile(me, time > CUP and time < CUP + 1.4 or time > CATCH and time < 26.5 or time > LAST)


func _rival_moves(time: float) -> void:
	var u := clampf((time - 16.2) / 1.0, 0.0, 1.0)
	rival.visible = time > 16.1 and time < 21.4
	rival.position = Vector3(lerpf(38.5, 30.9, u), 0.02, 0.5)
	rival.speed = 1.8 if u < 1.0 else 0.0
	rival.way = Vector2(-1, 0.45)
	rival.rotation.z = 0.0
	_cue(HIT - 0.46, "swing", func() -> void: rival.play(&"swing"))
	_sweep(time, HIT - 0.02, 1, rival, -1.0)
	_burst_at(time, HIT, Vector3(29.7, 1.1, 1.0), 12)
	if time > WAVE: # 衝撃波で、右へころころ転がっていく
		_cue(WAVE, "blown", func() -> void: rival.play(&"hurt"))
		var t := time - WAVE
		rival.position.x = 30.9 + 11.0 * (1.0 - exp(-1.5 * t))
		rival.position.y = 0.02 + maxf(0.0, 4.6 * t - 9.0 * t * t)
		rival.rotation.z = -8.0 * (1.0 - exp(-1.5 * t))


func _things(time: float) -> void:
	# 敵。1匹目は斬って、2匹目は火の玉で
	for i in 2:
		var gone: float = [POP_1, POP_2][i]
		var one := _slimes[i]
		one.visible = time < gone + 0.45
		one.position = Vector3([6.5, 11.6][i], 0.24 * absf(sin(time * 6.0 + i)), 0.3)
		one.rotation.z = 0.0
		if time > gone:
			one.position += Vector3(8.0, 5.5, 0) * (time - gone)
			one.rotation.z = -13.0 * (time - gone)
		_smoke(time, gone, Vector3([6.5, 11.6][i], 0.3, 0.5), 1.0)
	var fly := clampf((time - FIRE) / (POP_2 - FIRE), 0.0, 1.0)
	_fire.visible = fly > 0.0 and fly < 1.0
	_fire.position = Vector3(lerpf(8.3, 11.5, fly), 0.95, 0.8)
	_fire.scale = Vector3(1.5, 1.0, 1.0) * (1.0 + 0.15 * sin(time * 40.0))
	_burst_at(time, POP_2, Vector3(11.5, 0.8, 0.9), 0)
	# かけら
	_shard.visible = time < SHARD
	_shard.position = Vector3(16.5, 3.75 + 0.1 * sin(time * 3.0), 0.4)
	_shard.rotation.y = time * 2.0
	# 宝
	_cups[0].position = Vector3(21.3, 6.25 + 0.08 * sin(time * 3.0), 0.3)
	_cups[0].visible = time < CUP
	var drop := clampf((time - WAVE - 0.1) / 0.7, 0.0, 1.0)
	_cups[1].visible = time > WAVE + 0.1 and time < GRAB
	_cups[1].position = Vector3(lerpf(31.0, 31.7, drop), 0.15 + 2.2 * 4.0 * drop * (1.0 - drop) * 0.6, 0.4)
	for i in 2: # 宝の雨
		var f := clampf((time - RAIN - 0.5 * i) / 1.1, 0.0, 1.0)
		_cups[2 + i].visible = f > 0.0 and time < [CATCH, LAST][i]
		_cups[2 + i].position = Vector3([40.6, 45.0][i], lerpf(11.0, 0.15, f * f) + 0.5 * absf(sin(maxf(0.0, time - RAIN - 0.5 * i - 1.1) * 7.0)) * exp(-3.0 * maxf(0.0, time - RAIN - 0.5 * i - 1.1)), 0.4)
	for one in _cups:
		one.rotation.y = time * 1.3
	# 必殺技
	var armor := go(time, BURST, BURST + 0.2) * (1.0 - go(time, WAVE + 0.7, WAVE + 1.0))
	_aura.visible = armor > 0.01
	_aura.position = me.position + Vector3(0, 0.95, 0)
	_aura.scale = Vector3.ONE * maxf(0.01, armor * (1.0 + 0.06 * sin(time * 20.0)))
	_glow.position = me.position + Vector3(0, 1.4, 1.6)
	_glow.light_energy = 1.2 * armor + 2.0 * exp(-6.0 * absf(time - WAVE - 0.05)) + 2.0 * exp(-3.0 * absf(time - CUP))
	for i in _rings.size():
		var t := time - WAVE - 0.09 * i
		if t > 0.0 and t < 0.7:
			_rings[i].visible = true
			_rings[i].position = me.position + Vector3(0.4, 0.5 + 0.35 * i, 0)
			_rings[i].scale = Vector3(1, 1, 1) * (0.6 + 12.0 * t) * Vector3(1, 0.7 * (1.0 - t / 0.7) / (0.6 + 12.0 * t) + 0.02, 1)
	_smoke(time, WAVE, Vector3(29.4, 0.0, -0.6), 1.3)
	# ついてくる鳥
	var near := me.position + Vector3(-2.6, 2.5 + 0.16 * sin(time * 4.0), -0.9)
	if near.x > 13.0 and near.x < 28.5: # 台の上では、埋まらない高さを飛ぶ
		near.y = maxf(near.y, 8.0 if near.x < 23.5 else 5.0)
	_follow.position = near if time < 0.05 else _follow.position.lerp(near, 0.12)
	_follow.rotation.y = 0.8
	WatchTrial._flap(_follow, 0.9, time)
	_burst(time, CATCH + 0.1, Vector3(40.4, 2.6, 0.8), 3.4)


func _sweep(time: float, at: float, which: int, one: Doll, face: float) -> void:
	var t := time - at
	if t < 0.0 or t > 0.2:
		return
	_arcs[which].visible = true
	_arcs[which].position = one.position + Vector3(face * 0.35, 0.95, 0.4)
	_arcs[which].scale = Vector3(face, 1, 1) * (1.1 - 0.5 * t / 0.2)
	_arcs[which].rotation.z = face * (0.5 - t * 5.0)


func _burst_at(time: float, at: float, where: Vector3, first: int) -> void:
	var t := time - at
	if t < 0.0 or t > 0.3:
		return
	for i in 12:
		var one := _sparks[first + i]
		var a := i * TAU / 12.0
		one.visible = true
		one.position = where + Vector3(cos(a), sin(a), 0.1) * (0.3 + 5.0 * t)
		one.rotation.z = a
		one.scale = Vector3.ONE * (1.0 - t / 0.3)


func _smoke(time: float, at: float, where: Vector3, wide: float) -> void:
	var t := time - at
	if t < 0.0 or t > 0.6:
		return
	for i in _puffs.size():
		var a := i * 2.4
		_puffs[i].visible = true
		_puffs[i].position = where + Vector3(cos(a) * (0.3 + 2.2 * sqrt(t)) * wide, 0.3 + absf(sin(a)) * 1.3 * sqrt(t) * wide, 0.3 * sin(a * 3.0))
		_puffs[i].scale = Vector3.ONE * wide * (1.0 - t / 0.6) * (0.7 + 0.5 * (i % 3))


## ふだんの遠めのカメラ。跳ぶたびに揺れないよう、ゆっくり追う
func _look_at_me(time: float) -> void:
	var want := Vector3(clampf(me.position.x + 2.4, 6.4, 46.0), 3.5 + maxf(0.0, me.position.y - 1.6) * 0.72, 0)
	_eye_at = want if time < 0.05 else _eye_at.lerp(want, 0.075)
	var kick := exp(-7.0 * maxf(0.0, time - WAVE)) * float(time > WAVE) * 0.25 + exp(-9.0 * maxf(0.0, time - HIT)) * float(time > HIT) * 0.12
	_camera.position = _eye_at + Vector3(0, 0.4 + kick * sin(time * 55.0), 21.0)
	_camera.look_at(_eye_at)


# ---- 表示へ渡す値 ----

static func pop(time: float, at: float) -> float:
	return sin(clampf((time - at) / 0.35, 0.0, 1.0) * PI)


func _fill(time: float, delta: float) -> void:
	hud.clock = time
	hud.rise = 1.0 - pow(1.0 - go(time, 0.15, 0.75), 2.0)
	hud.left = START_LEFT - time
	# 宝の数。飛んできた宝が着いてから増える
	const FLY := 0.65
	var mine := 1
	var hot := 0.0
	hud.flying = []
	for one: Array in [[CUP, Vector3(21.3, 6.9, 0)], [GRAB, Vector3(31.7, 0.9, 0)], [CATCH, Vector3(40.6, 1.4, 0)], [LAST, Vector3(45.0, 0.9, 0)]]:
		if time > one[0] + FLY:
			mine += 1
			hot = maxf(hot, pop(time, one[0] + FLY))
		elif time > one[0]:
			hud.flying.append({ from = on_screen(one[1]), to = ExploreHud.LOOT_AT, t = (time - one[0]) / FLY })
	hud.loot_pop = hot
	var blue := 2 if time < WAVE + 0.3 else 1
	hud.people = [{ look = LOOKS4[0], loot = mine, me = true, pop = hot }, { look = LOOKS4[1], loot = 3, me = false }, { look = LOOKS4[2], loot = blue, me = false, pop = pop(time, WAVE + 0.3) }, { look = LOOKS4[3], loot = 1 if time < 7.0 else 2, me = false, pop = pop(time, 7.0) }]
	# コイン
	hud.coins = 30
	hud.coin_pop = 0.0
	for one: Array in [[POP_1, Vector3(6.6, 0.8, 0)], [POP_2, Vector3(11.6, 0.8, 0)]]:
		for i in 5:
			var t: float = (time - one[0] - 0.05 - 0.07 * i) / 0.6
			if t >= 1.0:
				hud.coins += 1
				hud.coin_pop = maxf(hud.coin_pop, sin(clampf((t - 1.0) * 4.0, 0.0, 1.0) * PI))
			elif t > 0.0:
				hud.flying.append({ from = on_screen(one[1]) + Vector2((i - 2) * 22, (i % 2) * -20), to = ExploreHud.COIN_AT, t = t, coin = true })
	# 体力
	hud.hp = 1.0 if time < HIT else 0.58
	hud.hp_lag = lerpf(1.0, 0.58, go(time, HIT + 0.45, HIT + 0.85))
	hud.shake = 0.45 * (1.0 - clampf((time - HIT) / 0.45, 0.0, 1.0)) if time > HIT else 0.0
	# 必殺技。時間でたまり、当てると早くたまる
	hud.special = 0.46 + 0.010 * time
	for at: float in [COMBO + 0.05, COMBO + 0.3, COMBO + 0.7, POP_2]:
		hud.special += 0.035 * go(time, at, at + 0.15)
	hud.special += 0.12 * go(time, CUP + FLY, CUP + FLY + 0.4)
	hud.special = lerpf(minf(hud.special, 0.94), 1.0, go(time, HIT + 0.1, FULL))
	if time > BURST:
		hud.special = lerpf(1.0, 0.0, go(time, BURST, WAVE + 0.6)) + 0.012 * maxf(0.0, time - WAVE)
	# スキル
	var burnt := maxf(0.0, 7.0 - (time - FIRE)) if time > FIRE else 0.0
	hud.skills = [{ id = &"fire", button = "Y", tint = "ff8a4a", wait = burnt, whole = 7.0, ready = time - FIRE - 7.0 if time > FIRE else 9.0 }, { id = &"shield", button = "A", tint = "5fb0e8", wait = 0.0, whole = 8.0, ready = 9.0 }]
	# かけら
	hud.note = { stat = "speed", text = "速さアップ", at = on_screen(me.position + Vector3(0, 2.3, 0)), age = time - SHARD } if time > SHARD else {}
	# 宝の雨
	hud.event = {}
	if time > NOTICE and time < CATCH - 0.3:
		hud.event = { wait = maxf(0.0, RAIN - time), at = on_screen(Vector3(40.6, 1.6, 0)), age = time - NOTICE }
	# 地図
	hud.map = go(time, MAP_ON, MAP_ON + 0.22) * (1.0 - go(time, MAP_OFF, MAP_OFF + 0.18))
	hud.map_me = Vector2(remap(me.position.x, -7.0, 34.0, 9.2, 15.8), 4.3 - 0.12 * me.position.y)
	hud.settle(delta)
