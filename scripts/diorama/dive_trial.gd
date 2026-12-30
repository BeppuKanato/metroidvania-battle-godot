class_name DiveTrial
extends Node3D
## 見た目の確認用。街の穴のふちから、ダンジョンに着地するまで。
## 街の場面と、縦穴の場面の2つ。縦穴とその下の部屋は、1枚の迷宮として組んであるので、着地まで切れ目がない。
## 時間（秒）だけで全部の場所が決まる。だから途中で飛ばしても、同じ所に着地する。

const WALK := 1.7            ## ふちに着く
const PRESS := 3.0           ## 「飛び込む」を押す
const LEAP := 3.28           ## 足が離れる
const DARK := 4.25           ## 画面が穴の暗さに包まれ、縦穴の場面に替わる
const SPLIT := 46            ## 縦穴の底。ここから4つの入口に分かれる
const GATES := [15, 19, 23, 27]
const MINE := 2              ## 自分の入口
const ROOM := Vector2i(2, 54) ## 着地する部屋の、左上のずれ

const PARTY := [
	{ cloth = "e58f86", hat = "helm", tint = "f0cf7a", extra = "", skin = "f3d274", head = "bear", eyes = "smile" },
	{ cloth = "b797d6", hat = "witch", tint = "6f5fb0", extra = "", skin = "f2a0b4", head = "bunny", eyes = "tall" },
	{ cloth = "eee0c4", hat = "", extra = "scarf", skin = "8fd0dc", head = "cat", eyes = "shiny" },
	{ cloth = "8cbf7c", hat = "hood", tint = "67a066", extra = "", skin = "f7f3ea", head = "horn", eyes = "round" },
]
## ふちの、立つ所と来る所と、歩きだす秒。1人で遊ぶときは、ほかの3人は先に来て待っている（だから負の秒）
const RIM := [[Vector3(-2.75, 0, 2.75), Vector3(-6.5, 0, 6.6), -9.0], [Vector3(3.0, 0, 2.45), Vector3(7.6, 0, 6.4), -9.0], [Vector3(0.0, 0, 3.95), Vector3(0.7, 0, 8.6), 0.0], [Vector3(3.95, 0, -0.4), Vector3(8.6, 0, -1.4), -9.0]]
const LAMPS := ["ff9a7a", "c79aff", "7fe0f0", "a6e07a"]

var party: Array = PARTY
var tool := ["hammer", ""]
var only_deep := false       ## 遊べる街から使うとき。街の場面は飛ばし、縦穴から始める
var clock := 0.0
var _town: TownTrial
var _deep: Node3D
var _cards: DiveCard
var _dolls: Array[Doll] = []
var _streaks: Array[MeshInstance3D] = []
var _camera: Camera3D
var _dust: Array[MeshInstance3D] = []


func _ready() -> void:
	if not only_deep:
		_town = TownTrial.new()
		add_child(_town)
		for one in _town.get_children(): # 穴のまわりの行列は、集まる4人とぶつかるので外す
			if one is Doll and Vector2(one.position.x, one.position.z).length() < 8.0:
				one.queue_free()
		for i in 4:
			_dolls.append(_doll(_town, i))
	var layer := CanvasLayer.new()
	add_child(layer)
	_cards = DiveCard.new()
	layer.add_child(_cards)
	show_at(DARK if only_deep else 0.0, 0.0)


func _doll(to: Node3D, i: int) -> Doll:
	var one := Doll.new()
	to.add_child(one)
	one.dress(party[i])
	if i == MINE:
		one.hold(tool[0], tool[1])
	return one


## 落ちている間にボタンを押すと、着地の所まで飛ばす
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") and clock > DARK:
		clock = maxf(clock, DARK + landing() - 0.05) # 連打しても、時間は戻らない


func _process(delta: float) -> void:
	show_at(clock + delta, delta)


## time 秒の場面にする
func show_at(time: float, delta: float) -> void:
	var before := clock
	clock = time
	if time < DARK:
		_show_town(time, before)
	else:
		if not _deep:
			_go_down()
		_show_fall(time - DARK, delta)
	_cards.time = time
	_cards.queue_redraw()


# ---- 街 ----

func _show_town(time: float, before: float) -> void:
	for i in 4:
		var one := _dolls[i]
		var stand: Vector3 = RIM[i][0]
		var from: Vector3 = RIM[i][1]
		var start: float = RIM[i][2]
		var t := clampf((time - start) / (WALK if i == MINE else 1.35), 0.0, 1.0)
		var ease := 1.0 - pow(1.0 - t, 1.7)
		one.position = from.lerp(stand, ease)
		one.speed = 1.0 if t > 0.0 and t < 0.93 else 0.0
		var to_hole := Vector2(-stand.x, -stand.z)
		one.way = to_hole.normalized() if t < 1.0 else (Vector2(0.45, 0.6) if i == MINE else (to_hole.normalized() + Vector2(0, 0.55)))
		if time > PRESS - 0.35:
			one.way = to_hole.normalized() + (Vector2(0.5, 0.3) if i == MINE else Vector2(0, 0.35))
		var leap: float = time - LEAP - [0.10, 0.17, 0.0, 0.25][i]
		if time >= PRESS and before < PRESS:
			one.play(&"dive")
		if leap > 0.0: # 山なりに跳んで、穴の中へ
			var into := Vector3(stand.x * 0.32, 0, stand.z * 0.32)
			var side := minf(leap / 0.6, 1.0)
			one.position = stand.lerp(into, side)
			one.position.y = 6.2 * leap - 15.0 * leap * leap
			one.airborne = true
			one.rise = 6.2 - 30.0 * leap
	# カメラ。飛び込むと同時に、穴の真上へ回りこんで、いっしょに落ちる
	var a := smoothstep(LEAP - 0.12, DARK, time)
	var near := smoothstep(0.0, 2.8, time)
	var from := Vector3(0.0, 7.4, 16.6).lerp(Vector3(0.0, 6.9, 15.2), near)
	var eye := from.lerp(Vector3(0, 6.6, 2.4), smoothstep(0.0, 0.62, a)).lerp(Vector3(0, 0.6, 0.35), smoothstep(0.5, 1.0, a))
	var look := Vector3(0, 0.1, 2.5).lerp(Vector3(0, -7.0, 0.0), smoothstep(0.0, 0.7, a))
	_town.view(eye, look, lerpf(34.0, 46.0, a), 0.0)
	_cards.black = smoothstep(DARK - 0.28, DARK - 0.02, time)


# ---- 縦穴と、着地する部屋 ----

static func make_maze() -> Maze:
	var m := Maze.blank(46, 84)
	var add := func(x: int, y: int, w: int, h: int) -> void:
		m.box(x, y, x + w - 1, y + h - 1, Maze.Tile.EMPTY, m.rooms.size())
		m.rooms.append({ type = "通路", x = x, y = y, w = w, h = h })
	var dx := ROOM.x
	var dy := ROOM.y
	add.call(14, 0, 16, SPLIT)                               # 縦穴
	add.call(11 + dx, 7 + dy, 24, 12)                        # 着地する部屋
	add.call(2, 11 + dy, 9 + dx, 4)
	add.call(35 + dx, 12 + dy, 9, 4)
	m.box(GATES[2], SPLIT, GATES[2] + 1, 6 + dy, Maze.Tile.EMPTY, 0) # 自分の入口
	for one: Array in [[0, 4, 0, GATES[0]], [1, 9, 0, GATES[1]], [3, 5, GATES[3], 45]]: # ほかの3人の入口。横へ曲がって、別の場所へ
		m.box(GATES[one[0]], SPLIT, GATES[one[0]] + 1, SPLIT + one[1], Maze.Tile.EMPTY, 0)
		m.box(one[2], SPLIT + one[1] - 1, one[3], SPLIT + one[1], Maze.Tile.EMPTY, 0)
	m.box(11 + dx, 15 + dy, 15 + dx, 18 + dy, Maze.Tile.ROCK, -1)
	m.box(31 + dx, 16 + dy, 34 + dx, 18 + dy, Maze.Tile.ROCK, -1)
	m.box(26 + dx, 13 + dy, 29 + dx, 18 + dy, Maze.Tile.ROCK, -1)
	m.box(11 + dx, 10 + dy, 14 + dx, 10 + dy, Maze.Tile.ROCK, -1)
	m.box(15 + dx, 8 + dy, 15 + dx, 13 + dy, Maze.Tile.VINE, 0)
	return m


func _go_down() -> void:
	if _town:
		_town.free()
	_dolls.clear()
	_deep = Node3D.new()
	add_child(_deep)
	var stage := MazeStage.new()
	_deep.add_child(stage)
	var m := make_maze()
	stage.build(m, Rect2i(0, 0, m.width, m.height), 7)
	MazeStage.chest(_deep, Vector3(12.6 + ROOM.x, -10.0 - ROOM.y, 0))
	MazeStage.cup(_deep, Vector3(28.0 + ROOM.x, -13.0 - ROOM.y, 0))
	MazeStage.blob(_deep, Vector3(18.6 + ROOM.x, -19.0 - ROOM.y, 0), 1.0)
	_make_air()
	for i in 4: # 入口のしるし。それぞれの色の灯り
		var tint := Color(LAMPS[i])
		var x: float = GATES[i] + 1.0
		var frame := Kit.paint(tint.lightened(0.1), 0, Color.WHITE, 1.0, 0.02, 0.9)
		for s: float in [-1.12, 1.12]:
			Kit.put(_deep, Kit.block(Vector3(0.2, 0.34, 2.7), 0.06), Vector3(x + s, -SPLIT + 0.12, 0), frame)
		var light := OmniLight3D.new()
		light.position = Vector3(x, -SPLIT + 1.0, 0.8)
		light.light_color = tint
		light.light_energy = 3.0
		light.omni_range = 4.5
		_deep.add_child(light)
		var one := _doll(_deep, i)
		one.shine = 0.3
		one.scale = Vector3.ONE * 1.15
		_dolls.append(one)
	var wind := StandardMaterial3D.new() # 落ちる速さが分かる、風の筋
	wind.albedo_color = Color(1, 0.96, 0.88, 0.2)
	wind.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wind.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 16:
		var one := Kit.put(_deep, Kit.block(Vector3(0.045, 2.2 + i % 3, 0.02), 0.02), Vector3.ZERO, wind)
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_streaks.append(one)
	for i in 9: # 着地の土ぼこり
		_dust.append(Kit.put(_deep, Kit.ball(0.3), Vector3.ZERO, Kit.paint(Color("e8d8c8"), 0, Color.WHITE, 1.0, 0.04, 0.2)))


func _make_air() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("1d1836")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("a89ed2")
	e.ambient_light_energy = 0.46
	e.ssao_enabled = true
	e.ssao_intensity = 1.6
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = Color("4b4590")
	e.fog_density = 0.5
	e.fog_depth_begin = 25.3
	e.fog_depth_end = 36.8
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.08
	e.glow_enabled = true
	e.glow_intensity = 0.55
	e.glow_bloom = 0.05
	var world := WorldEnvironment.new()
	world.environment = e
	_deep.add_child(world)
	var front := DirectionalLight3D.new()
	front.rotation_degrees = Vector3(-58, -24, 0)
	front.light_color = Color("efe2ea")
	front.light_energy = 0.5
	front.shadow_enabled = true
	front.shadow_blur = 1.5
	front.directional_shadow_max_distance = 70.0
	_deep.add_child(front)
	_camera = Camera3D.new()
	_camera.fov = 26.0
	_deep.add_child(_camera)
	_camera.make_current()
	for one: Array in [[22.0, 0.0, 26.0, 4.2, 0.2], [24.0, -SPLIT - 6.0, 21.0, 1.3, 0.1]]: # 街の光と、着地する部屋へ差す光
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/diorama/beam.gdshader")
		m.set_shader_parameter("color", Color("ffe9cf"))
		m.set_shader_parameter("power", one[4] * 1.25)
		var shape := CylinderMesh.new()
		shape.top_radius = one[3]
		shape.bottom_radius = one[3] * 1.5
		shape.height = one[2]
		shape.cap_top = false
		shape.cap_bottom = false
		var beam := Kit.put(_deep, shape, Vector3(one[0], one[1] - one[2] / 2.0, -0.6), m)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var day := OmniLight3D.new()
	day.position = Vector3(22, 1.0, 1.5)
	day.light_color = Color("fff0cc")
	day.light_energy = 9.0
	day.omni_range = 17.0
	_deep.add_child(day)


## 落ちはじめて t 秒の深さ
static func depth(t: float) -> float:
	return 5.6 + 9.0 * t + 2.35 * t * t


func _show_fall(t: float, delta: float) -> void:
	_cards.black = 1.0 - smoothstep(0.0, 0.3, t)
	var floor_y := 19.0 + ROOM.y
	var landed := 0.0
	for i in 4:
		var one := _dolls[i]
		var y: float = depth(t - [0.03, 0.0, 0.0, 0.06][i]) + [1.5, -1.3, 0.4, -0.2][i]
		var gather := smoothstep(SPLIT - 22.0, SPLIT - 2.0, y)
		var x: float = lerpf(22.0 + [-3.6, -1.3, 1.2, 3.7][i] + sin(t * 2.1 + i * 2.0) * 0.45, GATES[i] + 1.0, gather)
		one.airborne = true
		one.rise = -14.0
		one.way = Vector2([0.5, 0.2, 0.35, -0.5][i], 1)
		one.rotation.z = sin(t * 2.6 + i * 1.7) * 0.22 * (1.0 - gather)
		if i == 1: # 1人は、くるっと宙返り
			one.rotation.z += TAU * smoothstep(0.9, 1.9, t)
		if i == 3:
			one.rotation.z -= TAU * smoothstep(1.4, 2.3, t)
		if i == MINE:
			if y >= floor_y:
				if _dolls[i].airborne and landed == 0.0:
					landed = maxf(0.001, t - landing())
				y = floor_y
				one.airborne = false
				one.rise = 0.0
				one.way = Vector2(1, 0.8)
		else: # 自分の入口を通って、横へ抜けていく
			var turn: float = SPLIT + [4, 9, 5][i if i < 2 else 2] + 1.0
			if y > turn:
				x += (y - turn) * (1.0 if i == 3 else -1.0)
				y = turn
				one.airborne = false
				one.speed = 1.0
				one.way = Vector2(1.0 if i == 3 else -1.0, 0.4)
		one.position = Vector3(x, -y, 0)
	# カメラ。落ちるあいだは少し先（下）を映し、着地で部屋の高さに落ち着く
	var me := _dolls[MINE].position
	var goal := Vector2(lerpf(22.0, me.x, smoothstep(SPLIT - 8.0, SPLIT + 4.0, -me.y)), minf(-me.y + lerpf(0.4, 1.7, smoothstep(SPLIT - 6.0, SPLIT + 6.0, -me.y)), floor_y - 3.6))
	var aim := Vector3(goal.x, -goal.y, 0)
	if landed > 0.0:
		aim.y -= sin(landed * 34.0) * 0.16 * exp(-landed * 9.0)
	_camera.position = aim + Vector3(0, 4.05, 23.8)
	_camera.look_at(aim)
	for i in _streaks.size():
		var loop := fposmod(i * 3.7 + depth(t) * 0.75, 17.0)
		_streaks[i].position = Vector3(aim.x + fposmod(i * 5.3, 15.0) - 7.5, aim.y - 8.5 + loop, 1.0 + i % 3)
		_streaks[i].visible = t > 0.35 and -me.y < SPLIT - 3.0
	for i in _dust.size():
		var side := (i - 4) / 4.0
		_dust[i].visible = landed > 0.0 and landed < 0.55
		_dust[i].position = Vector3(me.x + side * (0.5 + 1.7 * sqrt(landed)), -floor_y + 0.12 + 0.5 * landed * (1.2 - absf(side)), 0.5)
		_dust[i].scale = Vector3.ONE * maxf(0.01, (1.0 - landed / 0.55) * (0.9 + 0.3 * (i % 2)))
	_cards.landed = landed


## 縦穴の場面で、床に着く秒
static func landing() -> float:
	var low := 0.0
	var high := 8.0
	for i in 24:
		var mid := (low + high) / 2.0
		if depth(mid) + 0.4 < 19.0 + ROOM.y:
			low = mid
		else:
			high = mid
	return high
