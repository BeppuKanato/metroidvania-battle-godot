class_name ExploreTrial
extends EndTrial
## 見た目の確認用。ダンジョンに潜っている間の画面表示を、ひと続きの探索で見せる。
## 上の広間を走る → 宝 → 地図 → 穴から下の広間へ → 青い子とぶつかる → 必殺技 → 宝の雨で1位に → 赤い子から奪う。
## 映る広さは、今のゲームに近い横28マス。走りは秒速13.5マス（今のゲームは9）、ダッシュは約30マス。
## 経過秒だけで決まる。音は tools/make_explore_sound.py。

const END_AT := 20.0
const RUSH := 1.6            ## 動きの表を、この倍の速さで進める
const COMBO := 1.2
const FIRE := 2.25
const SHARD := 3.17
const NOTICE := 3.0          ## 宝の雨の予告。10秒前
const CUP := 4.1
const MAP_ON := 5.1
const MAP_OFF := 6.25
const HIT := 10.3
const FULL := 10.85          ## 必殺技がたまる
const BURST := 11.15
const WAVE := 11.6
const GRAB := 12.65
const RAIN := 13.0
const CATCH := 14.4
const LAST := 15.1
const FIRE_2 := 15.75
const COMBO_2 := 16.15
const STEAL := 16.6
const TAKE := 17.2
const START_LEFT := 45.6
## 道のり。[始まり, 終わり, x, y, x, y, 跳ぶ高さ]。y=14 が上の広間、0 が下の広間の床
const WAY := [[0.55, 1.2, 1.5, 14.0, 10.0, 14.0, 0.0], [1.2, 1.7, 10.0, 14.0, 11.6, 14.0, 0.0], [1.75, 2.45, 11.6, 14.0, 20.5, 14.0, 0.0], [2.45, 2.88, 20.5, 14.0, 25.5, 18.0, 1.6], [2.88, 3.4, 25.5, 18.0, 32.0, 18.0, 0.0],
	[3.4, 3.85, 32.0, 18.0, 39.0, 22.0, 1.6], [3.85, CUP, 39.0, 22.0, 42.0, 22.0, 0.0], [6.3, 6.55, 42.0, 22.0, 45.2, 22.0, 0.0], [6.55, 7.05, 45.2, 22.0, 53.0, 14.0, 1.2], [7.05, 7.7, 53.0, 14.0, 62.0, 14.0, 0.0], [7.7, 7.98, 62.0, 14.0, 70.5, 14.0, 0.0],
	[7.98, 8.7, 70.5, 14.0, 80.0, 14.0, 0.0], [8.7, 9.0, 80.0, 14.0, 84.2, 14.0, 1.6], [9.0, 9.5, 84.2, 14.0, 85.0, 0.0, 0.0], [9.6, 10.1, 85.0, 0.0, 78.5, 0.0, 0.0], [HIT + 0.03, HIT + 0.3, 78.5, 0.0, 82.0, 0.0, 1.0],
	[12.1, GRAB, 82.0, 0.0, 75.2, 0.0, 0.0], [12.8, 13.1, 75.2, 0.0, 71.2, 0.0, 0.0], [13.1, 13.55, 71.2, 0.0, 64.0, 0.0, 3.8], [13.55, 13.7, 64.0, 0.0, 62.0, 0.0, 0.0], [13.7, 13.98, 62.0, 0.0, 53.5, 0.0, 0.0], [13.98, 14.2, 53.5, 0.0, 50.5, 0.0, 0.0], [14.2, CATCH, 50.5, 0.0, 48.3, 0.0, 1.2],
	[14.8, LAST, 48.3, 0.0, 41.2, 0.0, 0.0], [COMBO_2, COMBO_2 + 0.45, 41.2, 0.0, 38.4, 0.0, 0.0], [16.8, TAKE, 38.4, 0.0, 33.2, 0.0, 0.0], [17.75, 18.4, 33.2, 0.0, 24.5, 0.0, 0.0], [18.4, 18.68, 24.5, 0.0, 16.0, 0.0, 0.0], [18.68, 20.2, 16.0, 0.0, -4.5, 0.0, 0.0]]
const DASHES := [7.7, 13.7, 14.8, 18.4]
const JUMPS := [2.45, 3.4, 6.55, 8.7, 13.1, 14.2]
## 敵。[x, 床, 倒れる秒]
const SLIMES := [[11.9, 14.0, 1.33], [13.2, 14.0, 1.56], [22.3, 14.0, 2.42], [66.5, 14.0, 7.85], [57.6, 0.0, 13.85], [20.5, 0.0, 18.54]]
## 宝。[取る秒, 取る所]
const LOOT := [[CUP, Vector3(42.4, 23.0, 0)], [GRAB, Vector3(75.0, 1.2, 0)], [CATCH, Vector3(48.0, 1.6, 0)], [LAST, Vector3(41.0, 1.2, 0)], [TAKE, Vector3(32.8, 1.2, 0)]]
const LOOKS4 := [{ cloth = "eee0c4", hat = "", extra = "scarf", skin = "8fd0dc", head = "cat", eyes = "shiny" }, { cloth = "e58f86", hat = "cap", tint = "e0503c", extra = "scarf", skin = "f3d274", head = "bear", eyes = "round" }, { cloth = "6ea3d6", hat = "witch", tint = "3f78c4", extra = "", skin = "f6d9c0", head = "bunny", eyes = "round" }, { cloth = "8cbf7c", hat = "hood", tint = "67a066", extra = "", skin = "f2a0b4", head = "drop", eyes = "smile" }]

var hud := ExploreHud.new()
var rival: Doll              ## 青い子。槌
var racer: Doll              ## 赤い子。最後の宝を取りに来る
var _slimes: Array[Node3D] = []
var _cups: Array[Node3D] = []
var _shard: Node3D
var _fire: MeshInstance3D
var _arcs: Array[MeshInstance3D] = []
var _sparks: Array[MeshInstance3D] = []
var _puffs: Array[MeshInstance3D] = []
var _lines: Array[MeshInstance3D] = []
var _rings: Array[MeshInstance3D] = []
var _used := {}
var _aura: MeshInstance3D
var _follow: Node3D
var _glow: OmniLight3D
var _eye_at := Vector3(6, 17.4, 0)
var _face := 1.0
var _near := 0.0             ## 宝を取った瞬間に、少し寄る


func _ready() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var m := Maze.blank(122, 46)
	m.box(3, 7, 110, 23, Maze.Tile.EMPTY, 0)   # 上の広間
	m.box(3, 27, 110, 37, Maze.Tile.EMPTY, 1)  # 下の広間
	m.box(92, 24, 99, 26, Maze.Tile.EMPTY, 1)  # つなぐ穴
	for x: int in [3, 57]:
		m.rooms.append({ type = "通路", x = x, y = 7, w = 54, h = 17 })
		m.rooms.append({ type = "通路", x = x, y = 27, w = 54, h = 11 })
	for one: Array in [[3, 14, 7, 23], [34, 20, 45, 23], [48, 16, 55, 23], [38, 9, 43, 10], [66, 17, 73, 18], [80, 13, 86, 14], [102, 18, 110, 23], [22, 14, 28, 15], [76, 36, 79, 37], [98, 34, 110, 37], [58, 27, 66, 29], [84, 27, 89, 28], [30, 27, 35, 30], [12, 27, 18, 29]]:
		m.box(one[0], one[1], one[2], one[3], Maze.Tile.ROCK, -1)
	var stage := MazeStage.new()
	add_child(stage)
	stage.position = Vector3(-10, 38, 0)
	stage.build(m, Rect2i(0, 0, m.width, m.height), 5)
	_make_dark()
	me = _doll(LOOKS4[0], 1.5)
	me.hold("sword", "long")
	_wide[me] = _add_smile(me)
	rival = _doll(LOOKS4[2], 1.5)
	rival.hold("hammer")
	racer = _doll(LOOKS4[1], 1.5)
	racer.hold("sword", "long")
	for one: Array in SLIMES:
		var slime := MazeStage.blob(self, Vector3(one[0], one[1], 0.3), -1.0 if one[1] > 1.0 else 1.0)
		slime.scale = Vector3.ONE * 1.2
		_slimes.append(slime)
	for i in 5:
		var cup := MazeStage.cup(self, Vector3.ZERO)
		cup.scale = Vector3.ONE * 1.5
		_cups.append(cup)
	_shard = Node3D.new()
	add_child(_shard)
	Kit.put(_shard, Kit.lathe([[0.0, -0.42], [0.26, 0.0], [0.0, 0.46]], 6), Vector3.ZERO, Kit.paint(Color("7ff0c0"), 0, Color.WHITE, 1.0, 0.0, 1.0))
	_fire = _bit(Kit.ball(0.42), Color("ffa040"), 2.4)
	var outer := PackedVector2Array()
	for i in 15:
		outer.append(Vector2.from_angle(lerpf(-1.35, 1.35, i / 14.0)) * 2.0)
	for i in range(1, 14):
		var u := 1.0 - i / 14.0
		outer.append(Vector2.from_angle(lerpf(-1.35, 1.35, u)) * (2.0 - 0.85 * sin(u * PI)))
	for tint: Color in [Color("fff0b0"), Color("b8dcff")]:
		_arcs.append(_bit(Kit.extrude(outer, 0.02, 0.004), tint, 1.5))
	for i in 60:
		_sparks.append(_bit(Kit.block(Vector3(0.5, 0.075, 0.03), 0.01), Color("ffe48a"), 2.0))
	for i in 90:
		_puffs.append(_bit(Kit.ball(0.2), Color("efe4f4"), 0.3))
	for i in 12:
		_lines.append(_bit(Kit.block(Vector3(1.0, 0.05, 0.02), 0.008), Color("e8f6ff"), 1.4))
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
	_aura = Kit.put(self, Kit.ball(1.5), Vector3.ZERO, shell)
	_glow = OmniLight3D.new()
	_glow.light_color = Color("ffd070")
	_glow.omni_range = 11.0
	add_child(_glow)
	_follow = WatchTrial._bird(self, 0.8)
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
	front.directional_shadow_max_distance = 75.0
	add_child(front)
	_camera = Camera3D.new()
	_camera.fov = 28.0
	add_child(_camera)
	_camera.make_current()


# ---- 動き ----

func show_at(time: float, delta: float) -> void:
	clock = time
	_used = { "p": 0, "s": 0 }
	for one in _arcs + _sparks + _puffs + _rings + _lines:
		one.visible = false
	_hero_moves(time)
	_rival_moves(time)
	_racer_moves(time)
	_things(time)
	me._process(delta * (1.0 if me.move == &"raise" or me.move == &"cheer" else RUSH))
	for one: Doll in [rival, racer]:
		if one.visible:
			one._process(delta * RUSH)
	_look_at_me(time, delta)
	_fill(time, delta)


func _hero_moves(time: float) -> void:
	var at := Vector2(WAY[0][2], WAY[0][3])
	me.speed = 0.0
	me.airborne = false
	for i in WAY.size():
		var leg: Array = WAY[i]
		if time < leg[0]:
			break
		var hit: bool = is_equal_approx(leg[0], HIT + 0.03)
		var fight: bool = is_equal_approx(leg[0], COMBO) or is_equal_approx(leg[0], COMBO_2)
		if not hit and not fight:
			_cue(leg[0], "leg%d" % i, me.rest) # 走り出すときは、前の動きの姿勢を必ず戻す
		var u := clampf((time - leg[0]) / (leg[1] - leg[0]), 0.0, 1.0)
		at = Vector2(lerpf(leg[2], leg[4], u), lerpf(leg[3], leg[5], u) + leg[6] * 3.0 * u * (1.0 - u))
		if u < 1.0:
			if not hit:
				_face = signf(leg[4] - leg[2])
				me.speed = 2.0
			me.airborne = leg[6] > 0.0 or leg[3] - leg[5] > 10.0
			me.rise = (9.0 * (1.0 - 2.0 * u)) if leg[6] > 0.0 else -16.0
			if leg[6] == 0.0 and not me.airborne and not fight: # 足もとの土けむり
				_dust(time, leg)
	me.position = Vector3(at.x, at.y + 0.02, 0.4)
	me.way = Vector2(_face, 0.4)
	for one: Array in [[COMBO, "a"], [COMBO_2, "b"]]:
		var c: float = one[0]
		_cue(c, "a" + one[1], func() -> void: me.play(&"slash_a"))
		_cue(c + 0.13, "b" + one[1], func() -> void: me.play(&"slash_b"))
		_cue(c + 0.27, "c" + one[1], func() -> void: me.play(&"slash_c"))
		for d: float in [0.03, 0.16, 0.40]:
			_sweep(time, c + d, 0, me, _face, 1.0 if d < 0.3 else 1.35)
	for d: float in DASHES:
		_dash(time, d)
	_cue(7.8, "cut", func() -> void: me.play(&"slash_a"))
	_cue(13.8, "cut2", func() -> void: me.play(&"slash_b"))
	_cue(18.5, "cut3", func() -> void: me.play(&"slash_a"))
	for one: Array in [[7.82, 1.0], [13.82, -1.0], [18.52, -1.0]]:
		_sweep(time, one[0], 0, me, one[1], 1.25)
	_cue(FIRE - 0.1, "cast", func() -> void: me.play(&"cast"))
	_cue(FIRE_2 - 0.1, "cast2", func() -> void: me.play(&"cast"))
	_cue(HIT, "ouch", func() -> void: me.play(&"hurt"))
	_cue(BURST, "load", func() -> void: me.play(&"charge"))
	_cue(WAVE - 0.08, "slam", func() -> void: me.play(&"cutthrough"))
	_cue(WAVE + 0.3, "calm", me.rest)
	var glad := false
	for i in LOOT.size():
		var c: float = LOOT[i][0]
		_cue(c, "yay%d" % i, func() -> void: me.play(&"raise"))
		if time > c and time < c + [0.75, 0.15, 0.4, 0.42, 0.5][i]:
			me.way = Vector2(0.15 * _face, 1)
			glad = true
	_cue(CUP + 0.8, "calm2", me.rest)
	_smile(me, glad)


## 走っている間、後ろに小さな土けむりを残す
func _dust(time: float, leg: Array) -> void:
	for k in 5:
		var born := floorf(time / 0.07 - k) * 0.07
		if born < leg[0]:
			break
		var t := time - born
		if t > 0.3 or _used.p >= _puffs.size():
			continue
		var one := _puffs[_used.p]
		_used.p += 1
		one.visible = true
		one.position = Vector3(lerpf(leg[2], leg[4], (born - leg[0]) / (leg[1] - leg[0])) - _face * 0.5, leg[3] + 0.12 + 1.2 * t, 0.6)
		one.scale = Vector3.ONE * 1.1 * (1.0 - t / 0.3)


## ダッシュ。横に流れる光の線と、体ののび
func _dash(time: float, at: float) -> void:
	var t := time - at
	me.scale.x = 1.5 if absf(t) > 0.5 else me.scale.x
	if t < 0.0 or t > 0.42:
		return
	var fade := 1.0 - smoothstep(0.24, 0.42, t)
	me.scale = Vector3(1.5 * (1.0 + 0.22 * sin(clampf(t / 0.28, 0.0, 1.0) * PI)), 1.5, 1.5)
	for i in _lines.size():
		_lines[i].visible = true
		var long := (3.0 + 5.0 * fposmod(i * 0.618, 1.0)) * minf(1.0, t / 0.12)
		_lines[i].position = me.position + Vector3(-_face * (0.6 + long / 2.0), 0.15 + 1.9 * fposmod(i * 0.377, 1.0), 0.2 - 0.4 * (i % 2))
		_lines[i].scale = Vector3(maxf(0.01, long * fade), fade + 0.01, 1)


func _rival_moves(time: float) -> void:
	var u := clampf((time - 9.2) / 0.9, 0.0, 1.0)
	rival.visible = time > 9.1 and time < 13.3
	rival.position = Vector3(lerpf(64.0, 76.2, u), 0.02, 0.5)
	rival.speed = 2.0 if u < 1.0 else 0.0
	rival.way = Vector2(1, 0.45)
	rival.rotation.z = 0.0
	_cue(HIT - 0.28, "swing", func() -> void: rival.play(&"swing"))
	_sweep(time, HIT - 0.02, 1, rival, 1.0, 1.1)
	_spray(time, HIT, Vector3(77.8, 1.3, 1.0))
	if time > WAVE:
		_cue(WAVE, "blown", func() -> void: rival.play(&"hurt"))
		_roll(rival, 76.2, -1.0, time - WAVE)


func _racer_moves(time: float) -> void:
	var u := clampf((time - 14.3) / 1.15, 0.0, 1.0)
	racer.visible = time > 14.2 and time < 18.6
	racer.position = Vector3(lerpf(20.0, 36.0, u), 0.02, 0.5)
	racer.speed = 2.0 if u < 1.0 else 0.0
	racer.way = Vector2(1, 0.45)
	racer.rotation.z = 0.0
	_cue(FIRE_2 + 0.12, "hot", func() -> void: racer.play(&"hurt"))
	for d: float in [0.03, 0.16, 0.40]:
		_spray(time, COMBO_2 + d + 0.02, Vector3(36.4, 1.2, 1.0))
	if time > STEAL:
		_cue(STEAL, "blown2", func() -> void: racer.play(&"hurt"))
		_roll(racer, 36.0, -1.0, time - STEAL)


## 吹き飛ばされて、ころころ転がっていく
func _roll(one: Doll, from: float, face: float, t: float) -> void:
	one.position.x = from + face * 17.0 * (1.0 - exp(-2.2 * t))
	one.position.y = 0.02 + maxf(0.0, 8.5 * t - 19.0 * t * t)
	one.rotation.z = -face * 12.6 * (1.0 - exp(-2.6 * t))


func _things(time: float) -> void:
	for i in _slimes.size():
		var home: Array = SLIMES[i]
		var one := _slimes[i]
		var gone: float = home[2]
		var face := 1.0 if home[1] > 1.0 else -1.0
		one.visible = time < gone + 0.4 and time > gone - 6.0
		one.position = Vector3(home[0], home[1] + 0.35 * absf(sin(time * 8.0 + i)), 0.3)
		one.rotation.z = 0.0
		if time > gone:
			one.position += Vector3(face * 20.0, 13.0, 0) * (time - gone)
			one.rotation.z = -face * 22.0 * (time - gone)
		_smoke(time, gone, Vector3(home[0], home[1] + 0.4, 0.5), 1.2)
		_spray(time, gone, Vector3(home[0], home[1] + 0.7, 0.9))
	_fire.visible = false
	for one: Array in [[FIRE, 2.42, 18.4, 22.0, 14.0], [FIRE_2, FIRE_2 + 0.14, 40.2, 36.4, 0.0]]:
		var fly := clampf((time - one[0]) / (one[1] - one[0]), 0.0, 1.0)
		if fly > 0.0 and fly < 1.0:
			_fire.visible = true
			_fire.position = Vector3(lerpf(one[2], one[3], fly), one[4] + 1.1, 0.8)
			_fire.scale = Vector3(2.2, 1.0, 1.0)
	_smoke(time, FIRE_2 + 0.14, Vector3(36.4, 0.6, 0.4), 1.2)
	_shard.visible = time < SHARD
	_shard.position = Vector3(29.4, 19.0 + 0.1 * sin(time * 3.0), 0.4)
	_shard.rotation.y = time * 2.0
	# 宝。台の上、青い子が落とす、雨の2つ、赤い子が落とす
	_cups[0].position = Vector3(42.5, 22.25, 0.3)
	_drop(1, time, WAVE + 0.05, Vector3(76.0, 0, 0), 75.0)
	_drop(4, time, STEAL, Vector3(36.0, 0, 0), 32.8)
	for i in 2:
		var t := time - RAIN - 0.12 * i
		var f := clampf(t / 0.95, 0.0, 1.0)
		_cups[2 + i].visible = t > 0.0
		_cups[2 + i].position = Vector3([48.0, 41.0][i], lerpf(10.5, 0.15, f * f) + 0.7 * absf(sin(maxf(0.0, t - 0.95) * 9.0)) * exp(-4.0 * maxf(0.0, t - 0.95)), 0.4)
	for i in _cups.size():
		_cups[i].rotation.y = time * 1.6
		if time > LOOT[i][0]:
			_cups[i].visible = false
	# 必殺技
	var armor := go(time, BURST, BURST + 0.15) * (1.0 - go(time, WAVE + 0.4, WAVE + 0.6))
	_aura.visible = armor > 0.01
	_aura.position = me.position + Vector3(0, 1.1, 0)
	_aura.scale = Vector3.ONE * maxf(0.01, armor * (1.0 + 0.06 * sin(time * 20.0)))
	_glow.position = me.position + Vector3(0, 1.7, 2.2)
	_glow.light_energy = 1.2 * armor + 2.4 * exp(-6.0 * absf(time - WAVE - 0.05))
	for one: Array in LOOT:
		if time > one[0]:
			_glow.light_energy += 4.0 * exp(-3.4 * (time - one[0]))
	for i in _rings.size():
		var t := time - WAVE - 0.07 * i
		if t > 0.0 and t < 0.5:
			var big := 0.6 + 26.0 * t
			_rings[i].visible = true
			_rings[i].position = me.position + Vector3(0, 0.5 + 0.35 * i, 0)
			_rings[i].scale = Vector3(big, 1.0 - t / 0.5 + 0.02, big)
	_smoke(time, WAVE, me.position + Vector3(0, 0, -0.6), 1.9)
	for j: float in JUMPS: # 踏み切り
		var foot := _where(j)
		_smoke(time, j, Vector3(foot.x, foot.y, 0.5), 0.6)
	_smoke(time, 9.5, Vector3(85.0, 0.0, 0.5), 1.4)
	for d: float in DASHES:
		var foot := _where(d)
		_smoke(time, d, Vector3(foot.x, foot.y, 0.5), 0.9)
	var near := me.position + Vector3(-3.4 * _face, 3.4 + 0.2 * sin(time * 5.0), -1.0)
	_follow.position = near if time < 0.05 else _follow.position.lerp(near, 0.09)
	_follow.rotation.y = 0.8 * _face
	WatchTrial._flap(_follow, 0.9, time * 1.5)


func _where(time: float) -> Vector2:
	for leg: Array in WAY:
		if is_equal_approx(leg[0], time):
			return Vector2(leg[2], leg[3])
	return Vector2(0, -90)


func _drop(which: int, time: float, at: float, from: Vector3, to: float) -> void:
	var u := clampf((time - at) / 0.5, 0.0, 1.0)
	_cups[which].visible = time > at
	_cups[which].position = Vector3(lerpf(from.x, to, u), 0.15 + 11.0 * u * (1.0 - u), 0.4)


func _sweep(time: float, at: float, which: int, one: Doll, face: float, big: float) -> void:
	var t := time - at
	if t < 0.0 or t > 0.13:
		return
	_arcs[which].visible = true
	_arcs[which].position = one.position + Vector3(face * 0.35, 1.15, 0.4)
	_arcs[which].scale = Vector3(face, 1, 1) * big * (1.12 - 0.4 * t / 0.13)
	_arcs[which].rotation.z = face * (0.6 - t * 9.0)


func _spray(time: float, at: float, where: Vector3) -> void:
	var t := time - at
	if t < 0.0 or t > 0.24:
		return
	for i in 12:
		if _used.s >= _sparks.size():
			return
		var one := _sparks[_used.s]
		_used.s += 1
		var a := i * TAU / 12.0 + at
		one.visible = true
		one.position = where + Vector3(cos(a), sin(a), 0.1) * (0.3 + 10.0 * t)
		one.rotation.z = a
		one.scale = Vector3.ONE * (1.0 - t / 0.24)


func _smoke(time: float, at: float, where: Vector3, wide: float) -> void:
	var t := time - at
	if t < 0.0 or t > 0.42:
		return
	for i in 16:
		if _used.p >= _puffs.size():
			return
		var one := _puffs[_used.p]
		_used.p += 1
		var a := i * 2.4
		one.visible = true
		one.position = where + Vector3(cos(a) * (0.3 + 2.7 * sqrt(t)) * wide, 0.3 + absf(sin(a)) * 1.5 * sqrt(t) * wide, 0.3 * sin(a * 3.0))
		one.scale = Vector3.ONE * wide * (1.0 - t / 0.42) * (0.8 + 0.5 * (i % 3))


## 進む先を広く映す。宝を取った瞬間だけ、少し寄る
func _look_at_me(time: float, delta: float) -> void:
	var floor_y := 3.9 if me.position.y < 9.0 else 3.4 + 14.0
	var want := Vector3(clampf(me.position.x + 4.2 * _face, 7.5, 90.0), floor_y + maxf(0.0, me.position.y - floor_y + 2.0) * 0.8, 0)
	_eye_at = want if time < 0.05 else _eye_at.lerp(want, 1.0 - exp(-(7.0 if time > 9.0 and time < 9.8 else 4.2) * delta))
	var close := 0.0
	for one: Array in LOOT:
		close = maxf(close, go(time, one[0], one[0] + 0.1) * (1.0 - go(time, one[0] + 0.35, one[0] + 0.7)))
	_near = close
	var kick := 0.0
	for one: Array in [[WAVE, 0.40], [HIT, 0.2], [COMBO + 0.41, 0.12], [COMBO_2 + 0.41, 0.2], [CUP, 0.12], [CATCH, 0.16], [TAKE, 0.12], [9.5, 0.2]]:
		if time > one[0]:
			kick += one[1] * exp(-10.0 * (time - one[0]))
	var aim := _eye_at.lerp(me.position + Vector3(0, 1.6, 0), 0.28 * close)
	_camera.position = aim + Vector3(0, 0.6 + kick * sin(time * 60.0), lerpf(31.6, 25.5, close))
	_camera.look_at(aim)


# ---- 表示へ渡す値 ----

## 景色の点が、画面のどこに見えるか。エンジンの計算は、動かした直後のカメラを使わず1コマ遅れるので、自分で計算する
func on_screen(at: Vector3) -> Vector2:
	var p := _camera.transform.affine_inverse() * at
	var far := 360.0 / tan(deg_to_rad(_camera.fov / 2.0)) / maxf(0.1, -p.z)
	return Vector2(640.0 + p.x * far, 360.0 - p.y * far)


static func pop(time: float, at: float) -> float:
	return sin(clampf((time - at) / 0.35, 0.0, 1.0) * PI)


func _fill(time: float, delta: float) -> void:
	hud.clock = time
	hud.rise = 1.0 - pow(1.0 - go(time, 0.1, 0.5), 2.0)
	hud.left = START_LEFT - time
	const FLY := ExploreHud.FLY # 宝の数は、飛んだ宝が着いてから増える
	var mine := 1
	var hot := 0.0
	hud.loot = []
	hud.flying = []
	for i in LOOT.size():
		var t: float = time - LOOT[i][0]
		if t > FLY:
			mine += 1
			hot = maxf(hot, pop(time, LOOT[i][0] + FLY))
		if t > 0.0 and t < FLY + 0.5:
			hud.loot.append({ at = on_screen(me.position + Vector3(0, 3.9, 0)) if t < ExploreHud.HOLD else _loot_from.get(i, Vector2(640, 300)), age = t, first = i == 2 })
			if t < ExploreHud.HOLD:
				_loot_from[i] = hud.loot[-1].at
	hud.loot_pop = hot
	var blue := 2 if time < WAVE + 0.3 else 1
	var red := 3 if time < STEAL + 0.1 else 2
	hud.people = [{ look = LOOKS4[0], loot = mine, me = true, pop = hot }, { look = LOOKS4[1], loot = red, me = false, pop = pop(time, STEAL + 0.1) }, { look = LOOKS4[2], loot = blue, me = false, pop = pop(time, WAVE + 0.3) }, { look = LOOKS4[3], loot = 1 if time < 6.6 else 2, me = false, pop = pop(time, 6.6) }]
	hud.coins = 30
	hud.coin_pop = 0.0
	for one: Array in SLIMES:
		for i in 5:
			var t: float = (time - one[2] - 0.05 - 0.04 * i) / 0.45
			if t >= 1.0:
				hud.coins += 1
				hud.coin_pop = maxf(hud.coin_pop, sin(clampf((t - 1.0) * 3.0, 0.0, 1.0) * PI))
			elif t > 0.0:
				hud.flying.append({ from = on_screen(Vector3(one[0], one[1] + 1.0, 0)) + Vector2((i - 2) * 26, (i % 2) * -24), t = t })
	hud.hp = 1.0 if time < HIT else 0.58
	hud.hp_lag = lerpf(1.0, 0.58, go(time, HIT + 0.3, HIT + 0.6))
	hud.shake = 0.45 * (1.0 - clampf((time - HIT) / 0.35, 0.0, 1.0)) if time > HIT else 0.0
	# 必殺技。時間でたまり、当てると早くたまる
	hud.special = 0.44 + 0.012 * time
	for one: Array in SLIMES:
		hud.special += 0.05 * go(time, one[2], one[2] + 0.12) * float(one[2] < 9.0)
	hud.special += 0.12 * go(time, CUP + FLY, CUP + FLY + 0.3)
	hud.special = lerpf(minf(hud.special, 0.94), 1.0, go(time, HIT + 0.1, FULL))
	if time > BURST:
		hud.special = lerpf(1.0, 0.0, go(time, BURST, WAVE + 0.4)) + 0.02 * maxf(0.0, time - WAVE)
		for at: float in [COMBO_2 + 0.05, COMBO_2 + 0.18, COMBO_2 + 0.42, 13.9]:
			hud.special += 0.05 * go(time, at, at + 0.12)
	var since := time - (FIRE_2 if time > FIRE_2 else FIRE)
	hud.skills = [{ id = &"fire", button = "Y", tint = "ff8a4a", wait = maxf(0.0, 7.0 - since) if since > 0.0 else 0.0, whole = 7.0, ready = since - 7.0 if since > 0.0 else 9.0 }, { id = &"shield", button = "A", tint = "5fb0e8", wait = 0.0, whole = 8.0, ready = 9.0 }]
	hud.note = { stat = "speed", text = "速さアップ", at = on_screen(me.position + Vector3(0, 3.0, 0)), age = time - SHARD } if time > SHARD and time < CUP else {}
	hud.event = {}
	if time > NOTICE and time < CATCH - 0.25:
		hud.event = { wait = maxf(0.0, RAIN - time), at = on_screen(Vector3(44.5, 2.0, 0)), age = time - NOTICE }
	hud.map = go(time, MAP_ON, MAP_ON + 0.14) * (1.0 - go(time, MAP_OFF, MAP_OFF + 0.12))
	hud.map_me = Vector2(14.0, 3.5)
	hud.settle(delta)


var _loot_from := {}
