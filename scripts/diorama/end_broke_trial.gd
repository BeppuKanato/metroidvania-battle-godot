class_name EndBrokeTrial
extends EndTrial
## 見た目の確認用。「破産」のED。借金が2,000枚をこえると、部屋の物が調子よく運び出される。ベッドにしがみつくと、ベッドごと運ばれる。
## つぎの朝は、食堂で皿洗い。もらった1枚を、宝物のように掲げる。罰ではなく、笑える再出発。
## 音は tools/make_end_broke_sound.py。

const KNOCK := 1.0
const ENTER := 1.9
const TELL := 2.6
const STARTLE := 4.6
const HAUL := 5.6            ## 運び出しが始まる
const BEAT := 0.84           ## つぎの物までの間
const RUG := HAUL + BEAT * 5
const TUG := 11.1            ## ぬいぐるみの引っぱり合い
const POP := 12.9
const LEAP := 13.6           ## ベッドに飛びこむ
const CARRY := 14.5          ## ベッドごと運ばれる
const BACK := 17.0           ## 本人だけ返される
const SET := 18.2
const AGAIN := 19.6          ## 1人が戻ってくる
const CAP := 20.8            ## 帽子を持っていく
const ALONE := 21.9
const B_WIPE := 23.6
const B_NEXT := 25.0
const MORE := 27.0           ## 皿が、どさっと来る
const RUSH := 28.2
const PAY := 31.6            ## 1枚もらう
const RAISE := 32.7
const WOBBLE := 34.3
const CRASH := 35.1
const PLOP := 35.75          ## 金貨が、おけに落ちる
const LAST := 37.0           ## まだまだ、つぎがある
const B_END := 39.0
const GAP := Vector3(0.0, 0, 2.6)
const OUT := [Vector3(1.0, 0, 3.9), Vector3(7.5, 0, 4.2)]
## 運び出す物。[部屋の物, 真ん中, ふろしきに包むか]
const LOADS := [["wall", Vector3(-0.6, 0, -1.7), true], ["desk", Vector3(2.6, 0, -1.75), false], ["loot", Vector3(-1.2, 0, -1.6), true], ["mirror", Vector3(3.3, 0, 0.6), false], ["table", Vector3(-2.85, 0, 1.35), false]]
const PLUSH := Vector3(-1.35, 0, 2.05)
const BED := Vector3(-2.75, 0, -1.15)
const SPOT := Vector3(0.1, 0.05, 0.7)

var room: BrokeRoom
var clerk: Doll
var crew: Array[Doll] = []
var _packs: Array[Node3D] = []
var _sheet: Node3D
var _cap: Node3D
var _puffs: Array[MeshInstance3D] = []
var kitchen: Node3D
var chef: Doll
var _plates: Array[Node3D] = []
var _dirty: Array[Node3D] = []
var _foam: Array[MeshInstance3D] = []
var _coin: MeshInstance3D
var _rays: Array[MeshInstance3D] = []
var _gleam: OmniLight3D


func _ready() -> void:
	room = BrokeRoom.new()
	add_child(room)
	_camera = room.camera
	_camera.fov = 33.0
	_hero()
	clerk = _doll({ cloth = "6f5fb0", hat = "", extra = "", skin = "f7f3ea", head = "bunny", eyes = "smile" }, 1.05)
	_sheet = Node3D.new() # 借金の紙
	clerk._left.add_child(_sheet)
	Kit.put(_sheet, Kit.block(Vector3(0.3, 0.42, 0.02), 0.008), Vector3(0, 0.1, 0.09), Kit.paint(Color("fffaf0")))
	for i in 5:
		Kit.put(_sheet, Kit.block(Vector3(0.2, 0.022, 0.01), 0.003), Vector3(0, 0.24 - i * 0.055, 0.105), Kit.paint(Color("b7a08e") if i < 4 else Color("e0604c")))
	for i in 4:
		crew.append(_doll({ cloth = "5f8fc0", hat = "cap", tint = "3f6fa0", extra = "", skin = ["e8a45c", "b9d98a", "f3d274", "8fd0dc"][i], head = ["bear", "cat", "bear", "horn"][i], eyes = "round" }, 1.12))
	for tint: String in ["6fae88", "e0a35c"]: # ふろしき
		var n := Node3D.new()
		add_child(n)
		Kit.put(n, Kit.ball(0.72), Vector3(0, 0.6, 0), Kit.paint(Color(tint), 1, Color(tint).lightened(0.3), 1.6), Vector3.ZERO, Vector3(1.15, 0.9, 1.0))
		for s: float in [-1.0, 1.0]:
			Kit.put(n, Kit.lathe([[0.07, 0.0], [0.14, 0.2], [0.03, 0.4], [0.0, 0.42]], 14), Vector3(s * 0.05, 1.18, 0), Kit.paint(Color(tint).lightened(0.12)), Vector3(0, 0, -s * 62))
		Kit.put(n, Kit.ball(0.13), Vector3(0, 1.22, 0), Kit.paint(Color(tint).lightened(0.12)))
		_packs.append(n)
	_cap = Node3D.new() # 持っていかれる帽子
	add_child(_cap)
	Kit.put(_cap, Kit.lathe([[0.315, 0.0], [0.31, 0.08], [0.23, 0.19], [0.11, 0.25], [0.0, 0.26]], 32), Vector3.ZERO, Kit.paint(Color("e0604c")))
	Kit.put(_cap, Kit.ball(1.0), Vector3(0, 0.02, 0.27), Kit.paint(Color("e0604c").darkened(0.15)), Vector3.ZERO, Vector3(0.2, 0.035, 0.14))
	for i in 26:
		_puffs.append(_bit(Kit.ball(0.16), Color("fff3e4"), 0.25))
	_make_kitchen()
	remove_child(kitchen)
	_begin([[TELL, STARTLE + 0.5, over(clerk, 1.75, 40.0), ["借金が2,000枚をこえたので、", "お部屋の物、いただきますね"]],
		[MORE - 0.2, MORE + 1.0, func() -> Vector2: return on_screen(chef.position + Vector3(0, 1.75, 0)) + Vector2(-40, -10), ["はい、つぎ！"]],
		[PAY + 0.1, RAISE + 0.1, func() -> Vector2: return on_screen(chef.position + Vector3(0, 1.75, 0)) + Vector2(-60, -10), ["今日のぶんだよ"]],
		[LAST, B_END, func() -> Vector2: return on_screen(chef.position + Vector3(0, 1.75, 0)) + Vector2(-60, -10), ["はい、つぎ！"]]], B_WIPE, B_NEXT)


# ---- 食堂の台所 ----

func _plate(tint := Color("fffaf0"), big := 1.0) -> Node3D:
	var n := Node3D.new()
	kitchen.add_child(n)
	Kit.put(n, Kit.lathe([[0.0, 0.0], [0.13, 0.0], [0.26, 0.05], [0.25, 0.07], [0.12, 0.025], [0.0, 0.025]], 24), Vector3.ZERO, Kit.paint(tint), Vector3.ZERO, Vector3.ONE * big)
	Kit.put(n, Kit.lathe([[0.225, 0.052], [0.235, 0.06], [0.22, 0.062]], 24), Vector3.ZERO, Kit.paint(Color("6ea3d6")), Vector3.ZERO, Vector3.ONE * big)
	return n


func _make_kitchen() -> void:
	kitchen = Node3D.new()
	add_child(kitchen)
	var bits := Node3D.new()
	Kit.put(bits, Kit.block(Vector3(13, 0.2, 8), 0.02), Vector3(0, -0.1, 0), Kit.paint(Color("d8a884"), 1, Color("b98a68"), 1.2, 0.08))
	Kit.put(bits, Kit.block(Vector3(13, 5, 0.3), 0.02), Vector3(0, 2.5, -1.9), Kit.paint(Color("f7e4c6"), 0, Color.WHITE, 1.0, 0.1))
	for i in 26: # タイルの腰壁
		for k in 3:
			Kit.put(bits, Kit.block(Vector3(0.46, 0.46, 0.05), 0.03), Vector3(-6.2 + i * 0.5, 0.95 + k * 0.5, -1.73), Kit.paint([Color("a8d4cc"), Color("d6ece4")][(i + k) % 2]))
	# 朝日の入る窓
	Kit.put(bits, Kit.extrude(Kit.arch(2.1, 1.1, 0.7), 0.12, 0.03), Vector3(-0.2, 2.3, -1.76), Kit.paint(Color("8a5f42")))
	Kit.put(bits, Kit.extrude(Kit.arch(1.8, 1.0, 0.6), 0.12, 0.02), Vector3(-0.2, 2.4, -1.72), Kit.paint(Color("fff0c8"), 0, Color.WHITE, 1.0, 0.02, 0.9))
	Kit.put(bits, Kit.block(Vector3(0.07, 1.6, 0.06), 0.01), Vector3(-0.2, 3.1, -1.6), Kit.paint(Color("8a5f42")))
	Kit.put(bits, Kit.block(Vector3(1.8, 0.07, 0.06), 0.01), Vector3(-0.2, 3.1, -1.6), Kit.paint(Color("8a5f42")))
	for i in 3:
		Kit.pot(bits, Vector3(-0.8 + i * 0.6, 2.32, -1.5), 0.45, [Color("f0a0a8"), Color("8cbf7c"), Color("ffd98a")][i])
	# なべの掛かった棚
	for s: float in [-1.0, 1.0]:
		Kit.put(bits, Kit.block(Vector3(2.5, 0.1, 0.45), 0.03), Vector3(s * 3.1 - 0.1, 3.0, -1.55), Kit.paint(Color("8a5f42")))
		for i in 4:
			var x := s * 3.1 - 0.95 + i * 0.58
			Kit.put(bits, Kit.lathe([[0.0, 0.0], [0.16, 0.0], [0.2, 0.22], [0.0, 0.24]], 18), Vector3(x, 3.06, -1.5), Kit.paint([Color("c8604c"), Color("5f86b0"), Color("e8b860"), Color("7fae78")][(i + int(s)) % 4]))
			Kit.put(bits, Kit.lathe([[0.0, -0.03], [0.17, -0.03], [0.19, 0.05], [0.0, 0.03]], 20), Vector3(x, 2.55, -1.55), Kit.paint(Color("c98f5a")), Vector3(90, 0, 0))
			Kit.put(bits, Kit.block(Vector3(0.05, 0.3, 0.04), 0.01), Vector3(x, 2.82, -1.55), Kit.paint(Color("6a4a38")))
	# 大きなかまどと、湯気の立つなべ
	Kit.put(bits, Kit.block(Vector3(1.9, 1.1, 1.0), 0.1), Vector3(4.5, 0.55, -1.1), Kit.paint(Color("c98f74"), 1, Color("a8705a"), 2.4))
	Kit.put(bits, Kit.extrude(Kit.arch(0.8, 0.3, 0.3), 0.1, 0.02), Vector3(4.5, 0.15, -0.6), Kit.paint(Color("ff9a4a"), 0, Color.WHITE, 1.0, 0.02, 1.0))
	Kit.put(bits, Kit.lathe([[0.0, 0.0], [0.42, 0.0], [0.5, 0.5], [0.46, 0.5], [0.0, 0.42]], 26), Vector3(4.5, 1.1, -1.1), Kit.paint(Color("5f86b0")))
	# 流し台
	Kit.put(bits, Kit.block(Vector3(7.4, 0.62, 1.1), 0.06), Vector3(0, 0.31, 0.9), Kit.paint(Color("a8744f")))
	for i in 9:
		Kit.put(bits, Kit.block(Vector3(0.66, 0.44, 0.06), 0.04), Vector3(-3.2 + i * 0.8, 0.31, 1.46), Kit.paint(Color("c08b5c")))
	Kit.put(bits, Kit.block(Vector3(7.6, 0.12, 1.25), 0.04), Vector3(0, 0.68, 0.9), Kit.paint(Color("dcae78")))
	Kit.put(bits, Kit.lathe([[0.0, 0.0], [0.5, 0.0], [0.62, 0.2], [0.58, 0.22], [0.5, 0.12], [0.0, 0.12]], 32), Vector3(0, 0.72, 0.95), Kit.paint(Color("c98f5a")))
	Kit.put(bits, Kit.lathe([[0.0, 0.15], [0.55, 0.15]], 32), Vector3(0, 0.72, 0.95), Kit.paint(Color("a8dcf0"), 0, Color.WHITE, 1.0, 0.0, 0.3))
	Kit.bake(bits, kitchen)
	for i in 30:
		_plates.append(_plate())
	for i in 13:
		_dirty.append(_plate(Color("ead2b0")))
	for i in 46:
		var one := _bit(Kit.ball(0.1), [Color("f2fbff"), Color("d8f0ff"), Color("ffe8f4")][i % 3], 0.35)
		remove_child(one)
		kitchen.add_child(one)
		_foam.append(one)
	for i in 10: # 1枚の金貨から広がる光
		var one := _bit(Kit.extrude(PackedVector2Array([Vector2(-0.02, 0.2), Vector2(0.02, 0.2), Vector2(0.11, 1.5), Vector2(-0.11, 1.5)]), 0.004, 0.001), Color("ffe48a"), 1.0)
		remove_child(one)
		kitchen.add_child(one)
		_rays.append(one)
	_coin = Kit.put(kitchen, Kit.lathe([[0.0, -0.02], [0.15, -0.02], [0.15, 0.02], [0.0, 0.02]], 26), Vector3.ZERO, Kit.paint(Color("f6c945"), 0, Color.WHITE, 1.0, 0.0, 0.7))
	chef = _doll({ cloth = "eeb06a", hat = "chef", extra = "apron", skin = "f6d9c0", head = "round", eyes = "smile" }, 1.3)
	remove_child(chef)
	kitchen.add_child(chef)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("f0dcc0")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("f6e6dc")
	e.ambient_light_energy = 0.55
	e.ssao_enabled = true
	e.glow_enabled = true
	e.glow_intensity = 0.4
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.08
	var world := WorldEnvironment.new()
	world.environment = e
	kitchen.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, -32, 0)
	sun.light_color = Color("ffe9c4")
	sun.light_energy = 0.8
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6
	sun.directional_shadow_max_distance = 26.0
	kitchen.add_child(sun)
	_gleam = OmniLight3D.new()
	_gleam.light_color = Color("ffe08a")
	_gleam.omni_range = 4.0
	kitchen.add_child(_gleam)


# ---- 動き ----

func show_at(time: float, delta: float) -> void:
	clock = time
	if time < B_NEXT - 0.35:
		_clear_out(time)
	else:
		if room:
			remove_child(room)
			room.queue_free()
			room = null
			add_child(kitchen)
			for one: Node3D in [clerk, _cap] + crew + _packs + _puffs:
				one.visible = false
			_camera = Camera3D.new()
			add_child(_camera)
			_camera.make_current()
			_camera.fov = 33.0
		_wash(time)
	me._process(delta)
	if room:
		for one: Doll in [clerk] + crew:
			one._process(delta)
	else:
		chef._process(delta)
	_after(time)
	_view(time)
	_end(time)


func _clear_out(time: float) -> void:
	me.rotation = Vector3.ZERO
	me.position = SPOT
	me.speed = 0.0
	me.airborne = false
	me.way = Vector2(0.3 + 0.5 * sin(time * 1.6), 1.0)
	me._hat.visible = time < CAP + 0.1
	if time > KNOCK and time < TELL:
		me.way = Vector2(0.5, 1.0)
	_cue(KNOCK + 0.1, "knock", func() -> void: me.play(&"hop"))
	# 店の人
	var u := go(time, ENTER, ENTER + 0.7)
	clerk.visible = u > 0.0 and time < HAUL + 1.4
	_walk(clerk, [Vector3(3.4, 0.05, 4.4), Vector3(1.0, 0.05, 3.3), Vector3(1.75, 0.05, 1.2)], u)
	if u >= 1.0:
		clerk.way = Vector2(-1, 0.55)
		clerk._left.position = Vector3(0.1, 0.7, 0.42)
	_cue(TELL, "bow", func() -> void: clerk.play(&"hop"))
	if time > HAUL + 0.3:
		_walk(clerk, [Vector3(1.75, 0.05, 1.2), Vector3(1.0, 0.05, 3.3), Vector3(6.4, 0.05, 4.4)], (time - HAUL - 0.3) / 1.0)
	if time > TELL + 0.3 and time < HAUL:
		me.way = Vector2(1, 0.6)
	_cue(STARTLE, "startle", func() -> void: me.play(&"hurt"))
	# 物が、調子よく運び出される
	for one in crew:
		one.visible = false
	for one in _puffs:
		one.visible = false
	for one in _packs:
		one.visible = false
	for k in LOADS.size():
		_haul(k, time)
	if time > HAUL and time < RUG: # 右へ左へ、目で追うしかない
		var k := (time - HAUL) / BEAT
		me.way = Vector2(sin(k * PI) * 1.4, 0.7)
		me.speed = 0.6
		me.position = SPOT + Vector3(0.28 * sin(k * PI), 0.0, 0.0)
	# 敷物。テーブルクロス引きのように、足元から抜かれる
	var pull := clampf((time - RUG - 0.35) / 0.5, 0.0, 1.0)
	var rug: Node3D = room.parts.rug
	rug.visible = pull < 1.0
	rug.position = Vector3(0, 0.02, 7.0 * pull * pull)
	if time > RUG - 0.35 and time < RUG + 0.8:
		for i in 2:
			crew[i].visible = true
			crew[i].position = Vector3(-0.6 + 1.4 * i, 0.05, 2.75 + 6.0 * pull * pull)
			crew[i].way = Vector2(0, -1)
			crew[i].speed = 1.2
	var spin := clampf((time - RUG - 0.4) / 0.62, 0.0, 1.0)
	if spin > 0.0 and time < TUG:
		me.position = SPOT + Vector3(0, 1.25 * sin(spin * PI), 0)
		me.rotation.x = -TAU * spin
		_cue(RUG + 1.02, "thud", func() -> void: me.play(&"hop"))
	# ぬいぐるみの引っぱり合い
	var plush: Node3D = room.parts.plush
	plush.position = Vector3.ZERO
	if time > TUG:
		var near := go(time, TUG, TUG + 0.35)
		me.position = SPOT.lerp(PLUSH + Vector3(0.62, 0.05, 0.0), near)
		me.way = Vector2(-1, 0.35)
		me.speed = 1.6 if near < 1.0 else 0.0
		var sway := sin((time - TUG) * 7.5) * 0.24 * float(time > TUG + 0.4 and time < POP)
		crew[0].visible = time < POP + 1.0
		crew[0].position = Vector3(lerpf(-1.35, -2.0, near) + sway, 0.05, lerpf(4.6, 2.05, near))
		crew[0].way = Vector2(1, 0.35)
		crew[0].speed = 1.4 if near < 1.0 else 0.0
		if near >= 1.0 and time < POP:
			me.position.x += sway
			plush.position = Vector3(sway, 0.24, 0.1)
			for one: Doll in [me, crew[0]]: # 両手でつかむ
				one._right.position = Vector3(-0.14, 0.55, 0.44)
				one._left.position = Vector3(0.14, 0.55, 0.44)
			me.rotation.z = -0.24 - sway * 0.6
			crew[0].rotation.z = 0.24 - sway * 0.6
		elif time >= POP:
			crew[0].rotation.z = 0.0
			var away := (time - POP) / 0.8
			_walk(crew[0], [Vector3(-2.0, 0.05, 2.05), Vector3(-0.4, 0.05, 3.2), Vector3(1.0, 0.05, 3.9), Vector3(7.5, 0.05, 4.2)], away)
			plush.position = crew[0].position - PLUSH + Vector3(0, 1.3, 0)
			plush.visible = away < 1.0
			var fall := clampf((time - POP) / 0.45, 0.0, 1.0)
			me.position = (PLUSH + Vector3(0.62, 0.05, 0.0)).lerp(Vector3(0.6, 0.05, 0.9), fall) + Vector3(0, 0.6 * sin(fall * PI), 0)
			me.rotation.z = -TAU * fall
	# ベッドにしがみつく。ベッドごと運ばれる
	var bed: Node3D = room.parts.bed
	var lie := Vector3(-2.75, 0.60, 0.05)
	if time > LEAP:
		var u2 := go(time, LEAP, LEAP + 0.55)
		me.position = Vector3(0.6, 0.05, 0.9).lerp(lie, u2) + Vector3(0, 1.1 * sin(u2 * PI), 0)
		me.rotation = Vector3(-PI / 2.0 * go(time, LEAP + 0.25, LEAP + 0.6), 0, 0)
		me.way = Vector2(0, 1) if u2 > 0.5 else Vector2(-1, 0)
	if time > CARRY - 0.7:
		var come := go(time, CARRY - 0.7, CARRY - 0.1)
		var up := go(time, CARRY, CARRY + 0.25)
		var gone := clampf((time - CARRY - 0.4) / 1.5, 0.0, 1.0)
		var spot := along([Vector3(BED.x, 0, BED.z), Vector3(-1.0, 0, 0.6), Vector3(0, 0, 2.8), Vector3(1.2, 0, 4.0), Vector3(8.5, 0, 4.2)], gone)
		bed.position = Vector3(spot.x - BED.x, 1.25 * up + 0.05 * sin(time * 20.0) * up, spot.z - BED.z)
		bed.visible = gone < 1.0
		for i in 4:
			var side := Vector3(-0.6 + 1.2 * (i % 2), 0.05, -0.75 + 1.5 * (i / 2))
			crew[i].visible = gone < 1.0
			crew[i].position = (Vector3(0.6 * (i % 2), 0.05, 4.6 + i * 0.3)).lerp(BED + side, come) if up <= 0.0 else spot + side
			crew[i].speed = 1.5 if come < 1.0 or gone > 0.0 else 0.0
			crew[i].way = Vector2(-0.8, -1) if come < 1.0 else Vector2(0.8, 1)
			_lift(crew[i], up)
		if up > 0.0:
			me.position = bed.position + lie
			me.visible = gone < 1.0
	if time > BACK: # 本人は、家具ではなかった
		var u3 := clampf((time - BACK) / (SET - BACK - 0.25), 0.0, 1.0)
		var way := along([Vector3(8.0, 0.05, 4.2), Vector3(1.2, 0.05, 3.9), Vector3(0, 0.05, 2.6), SPOT], u3)
		var down := go(time, SET - 0.2, SET)
		me.visible = true
		me.rotation = Vector3(0, 0, PI / 2.0 * (1.0 - down))
		me.position = way + Vector3(0.75 * (1.0 - down), 1.72 * (1.0 - down), 0)
		me.way = Vector2(0, 1)
		var leave := clampf((time - SET - 0.65) / 0.75, 0.0, 1.0)
		for i in 2:
			crew[i].visible = leave < 1.0
			var here := way + Vector3(-0.65 + 1.3 * i, 0, 0)
			_walk(crew[i], [here, Vector3(0.2, 0.05, 2.9), Vector3(1.2, 0.05, 3.9), Vector3(8.0, 0.05, 4.2)], leave)
			if leave <= 0.0:
				crew[i].speed = 1.5 if u3 < 1.0 else 0.0
				crew[i].way = Vector2(-0.5, -1) if u3 < 1.0 else Vector2(1.0 - 2.0 * i, 0.5)
			_lift(crew[i], 1.0 - down)
			_cue(SET + 0.08, "bow%d" % i, func() -> void: crew[i].play(&"tend"))
			_cue(SET + 0.6, "up%d" % i, func() -> void: crew[i].play(&""))
	if time > AGAIN: # 戻ってきた。返してくれるのかと思ったら
		var near := go(time, AGAIN, AGAIN + 0.6)
		var leave := clampf((time - CAP - 0.35) / 0.8, 0.0, 1.0)
		crew[0].visible = leave < 1.0
		_walk(crew[0], [Vector3(6.0, 0.05, 4.2), Vector3(1.4, 0.05, 3.4), Vector3(0.95, 0.05, 0.8)] if leave <= 0.0 else [Vector3(0.95, 0.05, 0.8), Vector3(1.4, 0.05, 3.4), Vector3(7.5, 0.05, 4.2)], near if leave <= 0.0 else leave)
		if near >= 1.0 and leave <= 0.0:
			crew[0].way = Vector2(-1, 0.4)
			if time > CAP - 0.25:
				crew[0]._right.position = Vector3(-0.1, 1.1, 0.5)
		me.way = Vector2(1, 0.7) if time < ALONE else Vector2(0, 1)
		_cue(AGAIN + 0.45, "hope", func() -> void: me.play(&"cheer"))
	_smile(me, time > AGAIN + 0.4 and time < CAP)
	if time > STARTLE and time < HAUL or time > CARRY and time < BACK or time > CAP + 0.1 and time < ALONE + 1.2:
		for eye: Node3D in me._eyes:
			eye.scale = Vector3.ONE * 1.5
	for kind: String in ["shelf"]:
		room.parts[kind].visible = time < HAUL + BEAT * 2 + 0.1
	_cap.visible = time > CAP + 0.1 and crew[0].visible
	_cap.position = crew[0].position + Vector3(0, 1.62, 0.0)


## 両手を上げて持つ
func _lift(one: Doll, up: float) -> void:
	if up > 0.5:
		one.set_meta("lift", clock)


func _haul(k: int, time: float) -> void:
	var load: Array = LOADS[k]
	var at := HAUL + k * BEAT
	var c: Vector3 = load[1]
	var part: Node3D = room.parts[load[0]]
	var come := go(time, at - 0.55, at)
	var gone := clampf((time - at - 0.2) / 0.92, 0.0, 1.0)
	var thing := part
	if load[2]: # 壁の物は、ふろしきへ
		part.visible = time < at
		thing = _packs[0 if k == 0 else 1]
		thing.visible = time >= at and gone < 1.0
	else:
		part.visible = gone < 1.0
	if time > at and time < at + 0.6:
		for i in 13:
			var t := time - at
			var puff := _puffs[i + 13 * (k % 2)]
			var a := i * TAU / 13.0
			puff.visible = true
			puff.position = c + Vector3(cos(a) * (0.5 + 1.6 * t), 0.5 + 0.6 * t + 0.4 * (i % 3), sin(a) * (0.4 + t))
			puff.scale = Vector3.ONE * (1.3 - 2.1 * t)
	if come <= 0.0 or gone >= 1.0:
		return
	var path := [c, Vector3(c.x * 0.35, 0, 1.3), GAP] + OUT
	var spot := along(path, gone)
	var up := go(time, at, at + 0.16)
	var base := c if load[2] else Vector3.ZERO
	thing.position = base + (spot - c) + Vector3(0, 1.32 * up + 0.05 * sin(time * 24.0) * up, 0)
	thing.rotation.z = 0.0
	var pair := (k % 2) * 2
	for i in 2:
		var one := crew[pair + i]
		var side := Vector3(-0.5 + i, 0.05, 0.05)
		one.visible = true
		one.position = (Vector3(-0.4 + i * 0.8, 0.05, 4.4)).lerp(c + side, come) if gone <= 0.0 else spot + side
		one.speed = 1.6
		one.way = Vector2(c.x, -2.0) if come < 1.0 else Vector2(spot.x * -0.3 + gone * 2.0, 1.0)
		_lift(one, up)


func _after(time: float) -> void:
	for one in crew:
		if one.has_meta("lift") and one.get_meta("lift") == time:
			one._right.position = Vector3(-0.26, 1.34, 0.05)
			one._left.position = Vector3(0.26, 1.34, 0.05)
	if time > CAP - 0.3 and time < CAP + 1.2:
		crew[0]._right.position = Vector3(-0.1, 1.15, 0.45)
	if time > CARRY and time < BACK or time > BACK and time < SET - 0.1: # 気をつけの姿勢で運ばれる
		me._right.position = Vector3(-0.3, 0.5, 0.2)
		me._left.position = Vector3(0.3, 0.5, 0.2)
	if room:
		return
	var busy := time > B_NEXT and time < PAY - 0.2
	if busy: # ごしごし
		var fast := 11.0 if time < RUSH else 24.0
		var r := time * fast
		me._right.position = Vector3(-0.17 + 0.09 * cos(r), 0.72 + 0.05 * sin(r), 0.42)
		me._left.position = Vector3(0.17, 0.72, 0.42)
	elif time > RAISE and time < LAST - 0.1:
		me._right.position = Vector3(-0.12, 1.42, 0.15)
		me._left.position = Vector3(0.12, 1.42, 0.15)
	if time > MORE - 0.6 and time < MORE:
		chef._right.position = Vector3(-0.28, 0.9, 0.35)
		chef._left.position = Vector3(0.28, 0.9, 0.35)


const SINK := Vector3(0, 0.05, 0.05)
const HEAP := Vector3(-1.55, 0.74, 0.85)   ## 汚れた皿
const TOWER2 := Vector3(2.35, 0.74, 0.85)  ## 洗った皿


func _wash(time: float) -> void:
	var t := time - B_NEXT
	me.visible = true
	me.rotation = Vector3.ZERO
	me.scale = Vector3.ONE * 1.25
	me.speed = 0.0
	me.position = SINK + Vector3(0, 0.30, 0)
	me.way = Vector2(0.0, 1.0)
	if time > RUSH and time < PAY - 0.2:
		me.position.x += 0.05 * sin(time * 24.0)
	if time > MORE and time < RUSH - 0.4:
		me.way = Vector2(-1, 0.6)
	if time > PAY - 0.2 and time < RAISE:
		me.way = Vector2(1, 0.8)
	_smile(me, time > RAISE and time < CRASH)
	if time > MORE and time < RUSH - 0.2 or time > CRASH:
		for eye: Node3D in me._eyes:
			eye.scale = Vector3.ONE * 1.6
	_cue(MORE + 0.02, "jolt", func() -> void: me.play(&"hop"))
	_cue(RAISE - 0.05, "raise", func() -> void: me.play(&"hop"))
	_cue(CRASH + 0.05, "crash", func() -> void:
		me.play(&"hop")
		chef.play(&"hop"))
	# 料理人。左から皿を持ってきて、右でお金をわたす
	chef.visible = true
	chef.speed = 0.0
	if time < MORE + 0.8:
		var u := go(time, MORE - 1.1, MORE - 0.1)
		_walk(chef, [Vector3(-5.6, 0.1, -0.1), Vector3(-1.75, 0.1, -0.15)], u)
		if u >= 1.0:
			chef.way = Vector2(0.5, 1)
	elif time < PAY:
		_walk(chef, [Vector3(-1.75, 0.1, -0.15), Vector3(-1.2, 0.1, -1.15), Vector3(1.0, 0.1, -1.15), Vector3(1.25, 0.1, -0.2)], (time - MORE - 0.8) / 2.4)
		if time > MORE + 3.2:
			chef.way = Vector2(-0.8, 1)
	else:
		chef.position = Vector3(1.25, 0.1, -0.2)
		chef.way = Vector2(-1, 0.8)
		_cue(PAY + 0.02, "pay", func() -> void: chef.play(&"cast"))
		if time > CRASH:
			chef.way = Vector2(1, 0.6) if time < CRASH + 1.3 else Vector2(-1, 0.6)
		_cue(LAST, "last", func() -> void: chef.play(&"cast"))
	# 皿の山
	var washed := clampf(3.0 + 1.2 * t, 0.0, 6.0) if time < RUSH else 6.0 + 24.0 * clampf((time - RUSH) / (PAY - RUSH - 0.3), 0.0, 1.0)
	for i in _dirty.size():
		var drop := clampf((time - MORE + 0.12) / 0.12, 0.0, 1.0)
		var left := 13.0 * (1.0 - clampf((time - RUSH) / (PAY - RUSH - 0.5), 0.0, 1.0))
		var held := time < MORE and i >= 2
		_dirty[i].visible = (i < 2 or time > MORE - 1.1) and i < left
		var pile := HEAP + Vector3(0.03 * sin(i * 2.1), i * 0.07, 0)
		if time > MORE and time < MORE + 0.3:
			pile.y += 0.10 * sin((time - MORE) * 20.0) * (1.0 - (time - MORE) / 0.3) * i * 0.1
		_dirty[i].position = pile if not held else (chef.position + Vector3(0.15, 1.08 + (i - 2) * 0.07, 0.5)).lerp(pile, drop)
		_dirty[i].rotation = Vector3(0.05 * sin(i * 3.0), 0, 0.05 * cos(i * 1.7))
	var shake := smoothstep(WOBBLE, CRASH - 0.15, time)
	for i in _plates.size():
		var pop := clampf(washed - i, 0.0, 1.0)
		_plates[i].visible = pop > 0.0
		var bend := i / 30.0
		var tip := 0.05 * sin(time * 2.0) * bend + shake * (0.34 * sin((time - WOBBLE) * 9.0) + 0.55 * go(time, CRASH - 0.3, CRASH)) * bend * bend * 1.6
		var stand := TOWER2 + Vector3(tip + 0.02 * sin(i * 2.6), i * 0.072, 0)
		_plates[i].position = Vector3(0.2, 0.95, 0.8).lerp(stand, pop) + Vector3(0, 0.5 * sin(pop * PI), 0)
		_plates[i].rotation = Vector3(0, 0, -tip * 0.4)
		if time > CRASH and i > 3: # がっしゃーん
			var f := time - CRASH
			var a := i * 2.4
			var v := Vector3(1.3 + 1.6 * fposmod(i * 0.618, 1.0), 1.2 + 2.6 * fposmod(i * 0.37, 1.0), 0.4 + 1.8 * fposmod(i * 0.77, 1.0))
			var y := stand.y + v.y * f - 6.0 * f * f
			_plates[i].position = Vector3(stand.x + v.x * minf(f, 1.0), maxf(y, 0.06 + 0.012 * i), stand.z + 0.4 + v.z * minf(f, 1.0))
			_plates[i].rotation = Vector3(a + f * 7.0, a, a) if y > 0.1 else Vector3(0.1 * sin(a), a, 0.1 * cos(a))
	# あわ
	for i in _foam.size():
		if i < 22: # おけの中
			var a := i * 2.4
			_foam[i].visible = true
			_foam[i].position = Vector3(cos(a) * 0.48 * sqrt(i / 22.0), 0.92 + 0.03 * sin(time * 9.0 + i), 0.95 + sin(a) * 0.45 * sqrt(i / 22.0))
			_foam[i].scale = Vector3.ONE * (0.8 + 0.5 * fposmod(i * 0.618, 1.0))
		else: # ふわふわ飛ぶ
			var speed := 0.55 if time < RUSH else 1.1
			var u := fposmod(time * speed * 0.7 + i * 0.37, 1.0)
			_foam[i].visible = busy_now(time)
			_foam[i].position = Vector3(0.9 * sin(i * 2.4 + u * 2.0) * (0.3 + u), 1.0 + 1.7 * u, 1.0 + 0.3 * cos(i * 1.7))
			_foam[i].scale = Vector3.ONE * (0.5 + 0.7 * fposmod(i * 0.77, 1.0)) * (1.0 - u * u)
	# 1枚の金貨
	var hand := go(time, PAY + 0.25, PAY + 0.75)
	_coin.visible = time > PAY + 0.2
	_coin.position = Vector3(0.95, 1.3, 0.4).lerp(Vector3(0.35, 1.25, 0.5), hand) + Vector3(0, 0.3 * sin(hand * PI), 0)
	_coin.rotation = Vector3(PI / 2.0, 0, 0)
	if time > RAISE:
		_coin.position = Vector3(0.35, 1.25, 0.5).lerp(Vector3(0, 2.36, 0.3), go(time, RAISE, RAISE + 0.25))
		_coin.rotation = Vector3(PI / 2.0, 0, 0)
	if time > PLOP: # おどろいて、手からすべり落ちる
		var f := time - PLOP
		_coin.position = Vector3(0.0, 2.36 - 5.5 * f * f, 0.3 + 1.1 * minf(f, 0.5))
		_coin.rotation = Vector3(PI / 2.0 + f * 14.0, 0, 0)
		_coin.visible = _coin.position.y > 0.95
		if time > PLOP + 0.5 and time < PLOP + 0.95: # あわが、はねる
			for i in range(22, _foam.size()):
				var t2 := time - PLOP - 0.5
				var b := i * 2.4
				_foam[i].visible = true
				_foam[i].position = Vector3(cos(b) * (0.1 + 1.3 * t2), 0.95 + (2.2 + 1.2 * fposmod(i * 0.618, 1.0)) * t2 - 6.0 * t2 * t2, 0.95 + 0.4 * sin(b) * t2)
				_foam[i].scale = Vector3.ONE * 0.7
	var shine := go(time, RAISE + 0.15, RAISE + 0.4) * (1.0 - go(time, WOBBLE + 0.3, CRASH))
	_gleam.position = _coin.position + Vector3(0, 0.1, 0.5)
	_gleam.light_energy = 1.6 * shine
	for i in _rays.size():
		_rays[i].visible = shine > 0.01
		_rays[i].position = _coin.position + Vector3(0, 0, -0.12)
		_rays[i].rotation = Vector3(0, 0, i * TAU / _rays.size() + time * 0.5)
		_rays[i].scale = Vector3.ONE * maxf(0.01, shine * (0.55 + 0.12 * (i % 2)))


static func busy_now(time: float) -> bool:
	return time < PAY


func _view(time: float) -> void:
	if room:
		_keys = [[0.0, Vector3(0.0, 4.6, 9.9), Vector3(0, 1.1, -0.2)], [2.3, Vector3(0.6, 3.1, 8.4), Vector3(0.6, 1.0, 0.2)], [4.5, Vector3(0.8, 2.6, 7.4), Vector3(0.8, 1.0, 0.4)], [5.3, Vector3(0.0, 4.4, 9.9), Vector3(0, 1.1, -0.2)], [10.8, Vector3(0.0, 4.2, 9.6), Vector3(0, 1.1, 0.0)],
			[11.7, Vector3(-1.0, 2.5, 7.8), Vector3(-1.1, 0.95, 1.4)], [12.8, Vector3(-1.0, 2.5, 7.6), Vector3(-1.1, 0.95, 1.4)], [13.8, Vector3(-0.4, 4.4, 9.8), Vector3(-0.4, 1.0, 0.0)], [17.4, Vector3(0.0, 4.4, 9.8), Vector3(0, 1.0, 0.0)], [18.6, Vector3(0.2, 2.8, 8.0), Vector3(0.2, 0.95, 0.4)], [21.7, Vector3(0.2, 2.6, 7.6), Vector3(0.2, 0.95, 0.4)], [22.4, Vector3(0, 4.9, 11.2), Vector3(0, 1.1, -0.4)], [24.8, Vector3(0, 5.2, 12.0), Vector3(0, 1.2, -0.4)]]
	else:
		_keys = [[24.6, Vector3(0, 2.5, 7.6), Vector3(0, 1.4, 0)], [26.6, Vector3(-0.3, 2.3, 6.6), Vector3(-0.4, 1.3, 0)], [28.2, Vector3(-0.3, 2.2, 6.2), Vector3(-0.35, 1.3, 0)], [31.2, Vector3(0.8, 2.5, 7.8), Vector3(0.9, 1.6, 0)], [32.6, Vector3(0.7, 2.1, 5.9), Vector3(0.7, 1.45, 0)], [33.3, Vector3(0.25, 2.0, 5.6), Vector3(0.3, 1.65, 0)], [34.3, Vector3(0.4, 2.1, 6.0), Vector3(0.5, 1.65, 0)], [35.0, Vector3(1.0, 2.4, 8.2), Vector3(1.1, 1.5, 0)], [36.6, Vector3(1.0, 2.4, 8.2), Vector3(1.1, 1.4, 0)], [37.2, Vector3(0.6, 2.0, 5.8), Vector3(0.6, 1.4, 0)], [39.0, Vector3(0.6, 2.0, 5.6), Vector3(0.6, 1.4, 0)]]
	_look(time)
	if time > CRASH and time < CRASH + 0.6 and not room:
		_camera.position.y += 0.07 * sin((time - CRASH) * 40.0) * (1.0 - (time - CRASH) / 0.6)
