class_name OpeningTrial
extends EndTrial
## 見た目の確認用。起動してから、街を歩き始めるまで。
## 題 → 舟で街に着く → 自分の部屋 → 鏡の前で姿を決める → 扉を開けて街へ → 穴のまわりは、ダンジョンの観戦で大盛り上がり。
## 「はじめから」を押してから、姿を決める間を除いて約20秒。音は tools/make_opening_sound.py。

const PICK_AT := 3.6
const PRESS := 4.8
const LAND := 9.6            ## 舟が着く
const HOP := 10.0
const SHORE_CUT := 11.4      ## 岸を歩く場面へ
const ENTER_CUT := 14.4      ## 部屋へ
const MIRROR_CUT := 17.8     ## 鏡へ
const MAKE_1 := 18.8
const MAKE_2 := 20.0
const MAKE_3 := 21.2
const DECIDE := 22.6
const DOOR_CUT := 23.8       ## 扉を開けて、街へ
const WATCH_CUT := 27.6      ## 観戦の人たち
const HIT_1 := 28.7
const HIT_2 := 30.0
const O_END := 33.0
const COAT := { cloth = "8a7460", hat = "hood", tint = "735f4e", extra = "", skin = "43363f", eyes = "round" }
const MINE := { skin = 8, head = 1, eyes = 4 }
const LENS := Vector3(0, 5.2, -0.4)  ## 観戦の鏡

var town: TownTrial
var room: MyRoom
var mirror: MirrorTrial
var traveler: Doll           ## 旅のマントで、顔が見えない
var title_card := OpeningCard.new()
var _boat := Node3D.new()
var _lens := Node3D.new()
var _fighter: Doll
var _golem: Node3D
var _crowd: Array[Doll] = []
var _arc: MeshInstance3D
var _bag: Node3D
var _sun: DirectionalLight3D
var _place := ""
var _gulls: Array[Node3D] = []
var _bits2: Array[MeshInstance3D] = []


func _ready() -> void:
	TownTrial.evening = false
	MyRoom.lived = false
	MyRoom.evening = false
	mirror = MirrorTrial.new()
	add_child(mirror)
	remove_child(mirror)
	room = MyRoom.new()
	add_child(room)
	room.me.visible = false
	remove_child(room)
	town = TownTrial.new()
	add_child(town)
	_place = "town"
	town.hero.queue_free()
	for one in town.get_children():
		if one is DirectionalLight3D:
			_sun = one
		elif one is Doll and one != town.hero and Vector2(one.position.x, one.position.z).length() < 6.2:
			one.queue_free() # 穴のまわりは、観戦の人たちに替える
		elif one is Doll and one.position.z > 21.0 and one.position.x > 4.0:
			one.queue_free() # 桟橋は、着いた主人公のために空ける
	town.add_child(_boat)
	_make_boat()
	town.add_child(_lens)
	_make_lens()
	_make_crowd()
	traveler = _doll(COAT, 1.0)
	for eye in traveler._eyes:
		eye.visible = false
	_bag = Node3D.new() # 荷物は、これ1つ
	traveler._right.add_child(_bag)
	Kit.put(_bag, Kit.block(Vector3(0.42, 0.32, 0.2), 0.06), Vector3(-0.02, -0.22, 0), Kit.paint(Color("c08b5c")))
	for y: float in [-0.32, -0.14]:
		Kit.put(_bag, Kit.block(Vector3(0.44, 0.045, 0.22), 0.015), Vector3(-0.02, y, 0), Kit.paint(Color("8a5f42")))
	me = _doll({ cloth = "eee0c4", hat = "", extra = "scarf", skin = Doll.SKINS[MINE.skin], head = Doll.HEADS[MINE.head], eyes = Doll.EYES[MINE.eyes] }, 1.0)
	_wide[me] = _add_smile(me)
	for i in 5:
		var bird := Node3D.new()
		town.add_child(bird)
		for s: float in [-1.0, 1.0]:
			var wing := Node3D.new()
			bird.add_child(wing)
			Kit.put(wing, Kit.block(Vector3(0.2, 0.05, 0.8), 0.02), Vector3(0, 0, s * 0.4), Kit.paint(Color("fffaf0"), 0, Color.WHITE, 1.0, 0.0, 0.3))
		Kit.put(bird, Kit.ball(1.0), Vector3.ZERO, Kit.paint(Color("fffaf0"), 0, Color.WHITE, 1.0, 0.0, 0.3), Vector3.ZERO, Vector3(0.36, 0.13, 0.13))
		_gulls.append(bird)
	_confetti(80)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(title_card)
	title_card.title = "君はどう生活する？"
	title_card.pick = PICK_AT
	title_card.press = PRESS
	var night := Color("2f2540")
	var bright := Color("fff6e0")
	title_card.cuts = [[SHORE_CUT, Vector2(640, 380), Vector2(500, 420), night], [ENTER_CUT, Vector2(420, 400), Vector2(640, 400), night], [MIRROR_CUT, Vector2(840, 330), Vector2(350, 330), bright], [DOOR_CUT, Vector2(350, 330), Vector2(560, 420), bright], [WATCH_CUT, Vector2(640, 380), Vector2(640, 300), night]]
	show_at(0.0, 0.0)


func _make_boat() -> void:
	Kit.put(_boat, Kit.extrude(PackedVector2Array([Vector2(-2.0, 0.75), Vector2(-1.5, -0.2), Vector2(1.5, -0.2), Vector2(2.2, 0.85)]), 1.5, 0.35), Vector3(0, 0.2, -0.75), Kit.paint(Color("5f8fc0")))
	Kit.put(_boat, Kit.block(Vector3(3.3, 0.1, 1.1), 0.03), Vector3(0, 0.82, 0), Kit.paint(Color("e0b684")))
	Kit.put(_boat, Kit.lathe([[0.08, 0.0], [0.05, 4.2], [0.0, 4.25]], 10), Vector3(0.5, 0.7, 0), Kit.paint(Color("8a5f42")))
	Kit.put(_boat, Kit.extrude(PackedVector2Array([Vector2(0, 0), Vector2(0, 3.1), Vector2(-2.0, 0.25)]), 0.08, 0.03), Vector3(0.4, 1.4, 0), Kit.paint(Color("fff4df")))


## 観戦の鏡。穴の中の戦いが、街のみんなに見える
func _make_lens() -> void:
	_lens.position = LENS
	var gold := Kit.paint(Color("f3c757"), 0, Color.WHITE, 1.0, 0.04, 0.2)
	Kit.put(_lens, Kit.lathe([[0.0, -0.12], [2.75, -0.12], [2.75, 0.0], [0.0, 0.0]], 48), Vector3(0, 0, -0.75), Kit.paint(Color("54427c"), 1, Color("3f3166"), 0.9, 0.06, 0.35), Vector3(90, 0, 0))
	var ring := TorusMesh.new()
	ring.inner_radius = 2.62
	ring.outer_radius = 3.02
	ring.rings = 64
	Kit.put(_lens, ring, Vector3(0, 0, -0.7), gold, Vector3(90, 0, 0))
	for i in 8:
		var a := TAU * i / 8.0
		Kit.put(_lens, Kit.ball(0.19), Vector3(cos(a) * 2.83, sin(a) * 2.83, -0.5), Kit.paint([Color("ff8f9f"), Color("8fd8ff")][i % 2], 0, Color.WHITE, 1.0, 0.0, 0.9))
	for s: float in [-1.0, 1.0]: # 浮かせる羽
		for k in 3:
			Kit.put(_lens, Kit.ball(1.0), Vector3(s * (3.35 + 0.3 * k), 0.55 - 0.42 * k, -0.75), Kit.paint(Color("fffaf0"), 0, Color.WHITE, 1.0, 0.03, 0.15), Vector3(0, 0, s * (28 - 20 * k)), Vector3(0.85 - 0.16 * k, 0.24, 0.12))
	Kit.put(_lens, Kit.block(Vector3(4.1, 0.28, 0.7), 0.06), Vector3(0, -1.55, -0.38), Kit.paint(Color("e2b8a4"), 1, Color("b98a84"), 1.2, 0.08, 0.15))
	_fighter = Doll.new()
	_lens.add_child(_fighter)
	_fighter.shine = 0.25
	_fighter.dress({ cloth = "e58f86", hat = "helm", tint = "f0cf7a", extra = "", skin = "f3d274", head = "bear", eyes = "sharp" })
	_fighter.scale = Vector3.ONE * 1.25
	_fighter.hold("sword", "long")
	_fighter.set_process(false)
	_golem = SlotBeasts.golem(_lens)
	_golem.scale = Vector3.ONE * 0.95
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 0.2, 2.0)
	glow.light_color = Color("ffe4c4")
	glow.light_energy = 1.1
	glow.omni_range = 4.5
	_lens.add_child(glow)
	var outer := PackedVector2Array()
	for i in 15:
		outer.append(Vector2.from_angle(lerpf(-1.25, 1.25, i / 14.0)) * 1.35)
	for i in range(1, 14):
		var u := 1.0 - i / 14.0
		outer.append(Vector2.from_angle(lerpf(-1.25, 1.25, u)) * (1.35 - 0.55 * sin(u * PI)))
	_arc = Kit.put(_lens, Kit.extrude(outer, 0.02, 0.004), Vector3.ZERO, Kit.paint(Color("fff0b0"), 0, Color.WHITE, 1.0, 0.0, 1.8))


func _make_crowd() -> void:
	for i in 26: # 穴の手前を、3列で囲む
		var line := i % 3
		var a := lerpf(0.22, PI - 0.22, fposmod((i / 3 + 0.5 * line) / 8.7, 1.0))
		var r := 4.7 + line * 1.15
		var one := town._folk(Vector3(cos(a) * r, 0, sin(a) * r), Vector2(-cos(a), -sin(a)), town._anyone(i * 5 + 2), 0.74 if i % 7 == 3 else 1.0)
		one.set_process(false)
		_crowd.append(one)


# ---- 動き ----

func _go(where: String) -> void:
	if where == _place:
		return
	var all := { "town": town, "room": room, "mirror": mirror }
	for kind: String in all:
		if kind == where and not all[kind].get_parent():
			add_child(all[kind])
		elif kind != where and all[kind].get_parent():
			remove_child(all[kind])
	_place = where
	(mirror._room.camera if where == "mirror" else all[where].camera).make_current()


func show_at(time: float, delta: float) -> void:
	clock = time
	if time < ENTER_CUT:
		_go("town")
	elif time < MIRROR_CUT:
		_go("room")
	elif time < DOOR_CUT:
		_go("mirror")
	else:
		_go("town")
	traveler.visible = time < MIRROR_CUT
	me.visible = time > DOOR_CUT
	me.speed = 0.0
	traveler.speed = 0.0
	match _place:
		"town": _in_town(time, delta)
		"room": _in_room(time)
		"mirror": _in_mirror(time)
	for one: Doll in [traveler, me]:
		if one.visible:
			one._process(delta)
	if traveler.visible:
		traveler._right.position = Vector3(-0.40, 0.42, 0.10)
	title_card.time = time
	title_card.queue_redraw()


func _in_town(time: float, delta: float) -> void:
	var dawn := 1.0 - go(time, 6.0, 11.0) if time < DOOR_CUT else 0.0
	_sun.rotation_degrees = Vector3(-46, 40, 0).lerp(Vector3(-20, 58, 0), dawn)
	_sun.light_color = Color("ffedd0").lerp(Color("ffc090"), dawn)
	_sun.light_energy = lerpf(1.34, 1.05, dawn)
	var sky: ProceduralSkyMaterial = town.air.sky.sky_material
	sky.sky_top_color = Color("8fc9e6").lerp(Color("8f9cd8"), dawn)
	sky.sky_horizon_color = Color("e6eff0").lerp(Color("ffcfa8"), dawn)
	sky.ground_horizon_color = sky.sky_horizon_color
	town.air.fog_light_color = Color("dfe9ef").lerp(Color("ffd8c0"), dawn)
	town.air.ambient_light_color = Color("d3d3ee").lerp(Color("d8c4e4"), dawn)
	# 舟
	var u := 1.0 - pow(1.0 - clampf((time - 1.0) / (LAND - 1.0), 0.0, 1.0), 1.7)
	_boat.position = Vector3(22.0, 0, 42.0).lerp(Vector3(3.1, 0, 27.4), u) + Vector3(0, -1.0 + 0.07 * sin(time * 2.0), 0)
	_boat.rotation = Vector3(0.03 * sin(time * 1.7), lerpf(0.62, 0.0, smoothstep(0.6, 1.0, u)) + PI, 0.03 * sin(time * 1.3))
	for i in _gulls.size():
		var g := _gulls[i]
		var a := time * 0.28 + i * 1.3
		g.position = Vector3(-4.0 + 17.0 * cos(a), 9.0 + 1.6 * sin(i * 2.0) + 0.5 * sin(time + i), 24.0 + 7.0 * sin(a))
		g.rotation.y = -a - PI / 2.0
		for k in 2:
			g.get_child(k).rotation.x = (1.0 if k else -1.0) * 0.5 * sin(time * 7.0 + i)
	if time < SHORE_CUT:
		traveler.scale = Vector3.ONE * 1.25
		var seat := _boat.position + Vector3(0.35, 0.92, 0.1)
		if time < HOP:
			traveler.position = seat
			traveler.way = Vector2(-0.6, -1)
		else:
			var h := clampf((time - HOP) / 0.5, 0.0, 1.0)
			traveler.position = seat.lerp(Vector3(5.2, 0.12, 27.0), h) + Vector3(0, 1.1 * sin(h * PI), 0)
			traveler.airborne = h < 1.0
			traveler.rise = 5.0 * cos(h * PI)
			traveler.way = Vector2(1, -0.4) if h < 1.0 else Vector2(0.0, -1)
			if h >= 1.0:
				_walk(traveler, [Vector3(5.2, 0.12, 27.0), Vector3(5.4, 0.1, 22.6)], (time - HOP - 0.62) / 1.6, 1.4)
	elif time < ENTER_CUT: # 噴水の前を通って、自分の部屋へ
		traveler.airborne = false
		_walk(traveler, [Vector3(-14.2, 0, 21.7), Vector3(-17.4, 0, 21.4), Vector3(-19.5, 0, 20.3), Vector3(-19.45, 0, 18.7)], (time - SHORE_CUT + 0.1) / 2.75, 1.4)
	elif time < WATCH_CUT: # 扉の前。ここから、自分で動かせる
		me.scale = Vector3.ONE * 1.2
		if time < DOOR_CUT + 2.5: # 街を見て、足が止まる
			_walk(me, [Vector3(-19.4, 0, 18.6), Vector3(-17.7, 0, 19.3)], (time - DOOR_CUT - 0.5) / 0.9, 1.4)
			if time > DOOR_CUT + 1.4:
				me.way = Vector2(1, -0.8)
		else:
			_walk(me, [Vector3(-17.7, 0, 19.3), Vector3(-16.6, 0, 16.4), Vector3(-13.5, 0, 14.4)], (time - DOOR_CUT - 2.5) / 2.2, 1.4)
		if time < DOOR_CUT + 0.5:
			me.way = Vector2(0.7, 0.9)
		_cue(DOOR_CUT + 1.5, "wow", func() -> void: me.play(&"hop"))
	else:
		me.scale = Vector3.ONE * 1.12
		_walk(me, [Vector3(-7.6, 0, 11.6), Vector3(-1.5, 0, 8.6)], (time - WATCH_CUT) / 2.0, 1.5)
		if time > WATCH_CUT + 2.0:
			me.way = Vector2(0.15, -1)
		_cue(HIT_2 + 0.75, "me", func() -> void: me.play(&"cheer"))
		_cue(HIT_2 + 2.0, "me2", func() -> void: me.play(&"clap"))
	_show(time, delta)
	_view_town(time)


## 鏡の中の戦いと、見ている人たち
func _show(time: float, delta: float) -> void:
	_lens.position = LENS + Vector3(0, 0.12 * sin(time * 1.6), 0)
	var t := fposmod(time - HIT_1, 6.0) if time < WATCH_CUT else time - HIT_1
	var down := time > HIT_2 + 0.7
	_golem.position = Vector3(0.6, -1.4, -0.35)
	_golem.rotation = Vector3(0, -0.4, 0.04 * sin(time * 3.0))
	_golem.visible = true
	if down: # 倒れる
		var f := clampf((time - HIT_2 - 0.7) / 0.4, 0.0, 1.0)
		_golem.rotation.z = -1.35 * f * f
		_golem.position += Vector3(-0.25 * f, 0.1 * f, 0)
	_fighter.position = Vector3(-0.95, -1.41, 0.0)
	_fighter.way = Vector2(1, 0.5)
	var near := minf(absf(time - HIT_1), absf(time - HIT_2 - 0.5))
	_fighter.position.x += 0.35 * (1.0 - smoothstep(0.1, 0.5, near))
	_cue(HIT_1 - 0.05, "h1", func() -> void: _fighter.play(&"slash_a"))
	_cue(HIT_2, "h2", func() -> void: _fighter.play(&"slash_a"))
	_cue(HIT_2 + 0.24, "h3", func() -> void: _fighter.play(&"slash_b"))
	_cue(HIT_2 + 0.42, "h4", func() -> void: _fighter.play(&"slash_c"))
	_cue(HIT_2 + 1.4, "h5", func() -> void: _fighter.play(&"raise"))
	_fighter._process(delta)
	_arc.visible = false
	for at: float in [HIT_1, HIT_2 + 0.03, HIT_2 + 0.65]:
		var a := time - at
		if a > 0.0 and a < 0.18:
			_arc.visible = true
			_arc.position = _fighter.position + Vector3(0.35, 1.0, 0.45)
			_arc.scale = Vector3(1, 1, 1) * (1.0 - 2.0 * a)
			_arc.rotation.z = 0.5 - a * 5.0
	for i in _crowd.size():
		var one := _crowd[i]
		one.position.y = 0.0
		var beat := absf(sin(time * 5.0 + i * 1.7))
		if time > HIT_1 and time < HIT_1 + 0.9 or down: # わっ、と跳ねる
			one.position.y = (0.5 if down else 0.3) * beat
		elif time > HIT_2 - 0.6 and time < HIT_2 + 0.6: # 身を乗り出して、待つ
			one.position.y = 0.0
		else:
			one.position.y = 0.08 * beat * float(i % 3 == 0)
		_cue(HIT_1 + 0.1 + 0.02 * (i % 6), "c%d" % i, func() -> void: one.play(&"hop"))
		_cue(HIT_2 + 0.8 + 0.03 * (i % 7), "d%d" % i, func() -> void: one.play(&"cheer"))
		_cue(HIT_2 + 2.0 + 0.04 * (i % 7), "e%d" % i, func() -> void: one.play(&"clap" if i % 3 else &"cheer"))
		one._process(delta)
	_burst(time, HIT_2 + 0.75, Vector3(0, 5.2, 2.0), 6.0)


func _in_room(time: float) -> void:
	traveler.airborne = false
	traveler.scale = Vector3.ONE * 1.12
	var u := (time - ENTER_CUT - 0.35) / 1.75
	_walk(traveler, [Vector3(0.1, 0.05, 3.6), Vector3(0.3, 0.05, 1.2), Vector3(2.75, 0.05, -0.35)], u, 1.4)
	if u >= 1.0:
		traveler.way = Vector2(1, -0.25)
	elif u <= 0.0:
		traveler.way = Vector2(0, -1)
	_cue(MIRROR_CUT - 0.8, "look", func() -> void: traveler.play(&"hop"))
	room.view(Vector3(0, 5.2, 9.6).lerp(Vector3(0.9, 2.6, 6.2), go(time, ENTER_CUT + 0.6, MIRROR_CUT)), Vector3(0, 1.0, -0.4).lerp(Vector3(2.7, 1.3, -0.7), go(time, ENTER_CUT + 0.6, MIRROR_CUT)))


func _in_mirror(time: float) -> void:
	_cue(MAKE_1, "skin", func() -> void: mirror.panel.pick("skin", MINE.skin))
	_cue(MAKE_2, "head", func() -> void: mirror.panel.pick("head", MINE.head))
	_cue(MAKE_3, "eyes", func() -> void: mirror.panel.pick("eyes", MINE.eyes))
	_cue(DECIDE, "done", func() -> void: mirror.panel.pick("end", 1))


func _view_town(time: float) -> void:
	var keys: Array
	var wide := 34.0
	if time < SHORE_CUT:
		keys = [[0.0, Vector3(1.5, 12.0, 68.0), Vector3(0, 8.2, 0)], [PRESS, Vector3(0.5, 11.4, 65.0), Vector3(0, 8.0, 0)], [LAND - 0.7, Vector3(4.2, 3.9, 39.0), Vector3(4.0, 1.9, 24.0)], [SHORE_CUT, Vector3(4.6, 3.1, 36.4), Vector3(4.6, 1.8, 22.0)]]
	elif time < ENTER_CUT:
		keys = [[SHORE_CUT, Vector3(-14.8, 3.2, 31.6), Vector3(-15.6, 1.7, 17.0)], [ENTER_CUT, Vector3(-19.6, 2.5, 27.6), Vector3(-19.2, 1.35, 17.0)]]
	elif time < WATCH_CUT:
		wide = 40.0
		keys = [[DOOR_CUT, Vector3(-21.6, 1.9, 23.4), Vector3(-18.0, 1.5, 15.0)], [DOOR_CUT + 1.3, Vector3(-21.4, 2.5, 24.6), Vector3(-15.6, 2.1, 10.0)], [WATCH_CUT, Vector3(-20.8, 5.2, 27.4), Vector3(-11.4, 2.0, 5.0)]]
	else:
		wide = 38.0
		keys = [[WATCH_CUT, Vector3(-2.0, 3.2, 18.6), Vector3(-0.8, 2.9, 0)], [HIT_2, Vector3(-0.6, 3.0, 17.0), Vector3(-0.2, 2.95, 0)], [HIT_2 + 1.2, Vector3(-0.4, 3.3, 18.4), Vector3(-0.2, 2.95, 0)], [O_END, Vector3(0.0, 11.0, 34.0), Vector3(0, 5.6, -6.0)]]
	for i in keys.size() - 1:
		if time <= keys[i + 1][0] or i == keys.size() - 2:
			var u := smoothstep(keys[i][0], keys[i + 1][0], time)
			town.view((keys[i][1] as Vector3).lerp(keys[i + 1][1], u), (keys[i][2] as Vector3).lerp(keys[i + 1][2], u), wide)
			return
