class_name DinerTrial
extends EndTrial
## 見た目の確認用。食堂で、住民とごはんを食べながら話を聞き、みんなにごちそうするまで。
## 入る → 住民の卓にすわる → ごはん（20枚）→ 自分がやってきたことを話される → 困りごとを聞く → みんなにごちそう（200枚）→ 店じゅうが大喜び → 乾杯。
## 経過秒だけで決まる。音は tools/make_diner_sound.py。

const SIT := 2.9
const ASK_1 := 3.35
const PICK_1 := 3.4
const ORDER := 4.0
const SERVE := 5.3           ## 料理が机に着く
const TALK_1 := 5.9          ## 橋の話
const TALK_2 := 8.0
const TALK_3 := 10.1         ## カジノの話
const TALK_4 := 12.4         ## 灯台の話
const ASK_2 := 14.7
const PICK_2 := 15.3
const TREAT := 16.0
const GLAD := 16.95           ## 一瞬しんとして、わっと沸く
const COOK := 17.9           ## 料理が飛び始める
const TOAST := 20.3
const EAT := 21.8
const SHUT := 25.2
const END_AT := 26.0
const HAVE_D := 1240
## 席。[机, 角度, 見た目, 大きさ, 料理, 持ち物]
const SEATS := [
	[3, -8.0, { cloth = "b797d6", hat = "straw", tint = "8f6fbe", extra = "", skin = "f6d9c0", head = "bear", eyes = "tall" }, 1.12, 5, ""],
	[3, -88.0, { cloth = "f2b84a", hat = "", extra = "", skin = "f4b8a8", head = "cat", eyes = "shiny" }, 0.9, 4, ""],
	[1, -140.0, { cloth = "e58f86", hat = "helm", tint = "d9554a", extra = "", skin = "f3d274", head = "bear", eyes = "round" }, 1.1, 1, ""],
	[1, -35.0, { cloth = "6ea3d6", hat = "witch", tint = "4a7cba", extra = "", skin = "f6d9c0", head = "bunny", eyes = "round" }, 1.1, 3, ""],
	[0, -145.0, { cloth = "8cbf7c", hat = "hood", tint = "67a066", extra = "", skin = "8fd0dc", head = "drop", eyes = "round" }, 1.05, 0, ""],
	[0, -40.0, { cloth = "7fc0b4", hat = "cap", tint = "4f8f8a", extra = "", skin = "f7f3ea", head = "round", eyes = "round" }, 1.1, 1, ""],
	[0, 62.0, { cloth = "c9a08a", hat = "", extra = "", skin = "e8a45c", head = "horn", eyes = "round" }, 1.05, 2, ""],
	[2, -150.0, { cloth = "a9b6d8", hat = "", extra = "", skin = "f2a0b4", head = "bunny", eyes = "round" }, 0.88, 4, ""],
	[2, -50.0, { cloth = "eeb06a", hat = "straw", tint = "c4705a", extra = "", skin = "b9d98a", head = "round", eyes = "round" }, 1.08, 5, ""],
	[2, 38.0, { cloth = "b797d6", hat = "ears", tint = "8f6fbe", extra = "", skin = "f7f3ea", head = "cat", eyes = "round" }, 1.05, 3, ""]]
const MY_SEAT := 188.0

var room: DinerRoom
var chef: Doll
var washer: Doll
var card2 := DinerCard.new()
var _folks: Array[Doll] = []
var _dishes: Array[Node3D] = []    ## 最後が自分の分
var _foods: Array[Node3D] = []
var _mugs: Array[Node3D] = []
var _mine: Node3D                  ## はじめに頼んだごはん
var _mine_food: Node3D
var _twinkle: Array[MeshInstance3D] = []
var _foam: Array[MeshInstance3D] = []


func _ready() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_4X
	Kit.night = 1.0
	room = DinerRoom.new()
	add_child(room)
	_camera = room.camera
	_camera.make_current()
	_hero()
	var stools := Node3D.new()
	add_child(stools)
	for one: Array in SEATS:
		var d := _doll(one[2], one[3])
		_wide[d] = _add_smile(d)
		_folks.append(d)
		_stool(stools, DinerRoom.seat(one[0], one[1]))
		_add_dish(one[4])
	_stool(stools, DinerRoom.seat(3, MY_SEAT))
	_stool(stools, DinerRoom.seat(3, 80.0))
	_stool(stools, DinerRoom.seat(1, 80.0))
	Kit.bake(stools, self)
	_add_dish(1)
	_mine = Node3D.new()
	add_child(_mine)
	_mine_food = DinerRoom.dish(_mine, 0)
	for i in SEATS.size() + 2: # 自分と、料理人の分も
		var cup := Node3D.new()
		add_child(cup)
		DinerRoom.mug(cup)
		_mugs.append(cup)
	chef = _doll({ cloth = "eeb06a", hat = "chef", extra = "apron", skin = "f6d9c0", head = "round", eyes = "round" }, 1.25)
	_wide[chef] = _add_smile(chef)
	washer = _doll({ cloth = "7fb8e0", hat = "", extra = "apron", skin = "b9a0e0", head = "horn", eyes = "sleepy" }, 1.05)
	for i in 8:
		_foam.append(_bit(Kit.ball(0.09), Color("f2fbff"), 0.3))
	for i in 22:
		var star := PackedVector2Array()
		for k in 8:
			star.append(Vector2.from_angle(TAU * k / 8.0) * (0.2 if k % 2 == 0 else 0.05))
		_twinkle.append(_bit(Kit.extrude(star, 0.01, 0.002), Color("fff3b0"), 2.2))
	_confetti(130)
	var over_head := func(one: Doll) -> Callable: return func() -> Vector2: return on_screen(one.position + Vector3(0, 1.62 * one.scale.y, 0)) + Vector2(70, 0)
	card2.lines = [
		[0.8, 2.2, over_head.call(chef), ["いらっしゃい！"]],
		[TALK_1, TALK_2 - 0.05, over_head.call(_folks[0]), ["橋、なおしてくれたんだって？"]],
		[TALK_2, TALK_3 - 0.1, over_head.call(_folks[0]), ["おかげで、", "毎日むこうへ会いにいけるよ"]],
		[TALK_3 + 0.1, TALK_4 - 0.1, over_head.call(_folks[2]), ["きのう、カジノにもいたよね！"]],
		[TALK_4 + 0.05, ASK_2 - 0.15, over_head.call(_folks[1]), ["灯台、ずっと まっくらだね…"]],
		[GLAD + 0.65, COOK + 1.1, over_head.call(chef), ["まかせて！"]],
		[TOAST - 0.35, TOAST + 1.2, over_head.call(chef), ["かんぱーい！"]]]
	card2.orders = [[ASK_1, PICK_1, ORDER, 0], [ASK_2, PICK_2, TREAT, 1]]
	card2.shut = SHUT
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(card2)
	show_at(0.0, 0.0)


func _stool(parent: Node3D, at: Vector3) -> void:
	Kit.put(parent, Kit.lathe([[0.22, 0.0], [0.2, 0.22], [0.29, 0.24], [0.31, 0.29], [0.28, 0.33], [0.0, 0.33]], 22), at, Kit.paint(Color("8f5f42")))


func _add_dish(kind: int) -> void:
	var n := Node3D.new()
	add_child(n)
	_foods.append(DinerRoom.dish(n, kind))
	_dishes.append(n)


func on_screen(at: Vector3) -> Vector2:
	var p := _camera.transform.affine_inverse() * at
	var far := 360.0 / tan(deg_to_rad(_camera.fov / 2.0)) / maxf(0.1, -p.z)
	return Vector2(640.0 + p.x * far, 360.0 - p.y * far)


# ---- 動き ----

func show_at(time: float, delta: float) -> void:
	clock = time
	room.show_at(time)
	for one in _twinkle:
		one.visible = false
	_my_moves(time)
	_folk_moves(time)
	_chef_moves(time)
	for one: Doll in [me, chef, washer] + _folks:
		one._process(delta)
	_hands(time)
	_plates(time)
	_eye(time)
	card2.purse = HAVE_D - int(20 * clampf((time - ORDER - 0.05) / 0.3, 0.0, 1.0)) - int(200 * clampf((time - TREAT - 0.05) / 0.5, 0.0, 1.0))
	card2.time = time
	card2.queue_redraw()


static func _to(from: Vector3, to: Vector3) -> Vector2:
	return Vector2(to.x - from.x, to.z - from.z).normalized()


func _my_moves(time: float) -> void:
	var seat := DinerRoom.seat(3, MY_SEAT)
	me.speed = 0.0
	_walk(me, [Vector3(0, 0, 6.4), Vector3(0.0, 0, 3.7), seat + Vector3(-0.55, 0, 0.25)], (time - 0.35) / (SIT - 0.45), 1.8)
	var hop := clampf((time - SIT) / 0.32, 0.0, 1.0)
	if time > SIT:
		me.position = (seat + Vector3(-0.55, 0, 0.25)).lerp(seat + Vector3(0, 0.30, 0), hop) + Vector3(0, 0.45 * sin(hop * PI), 0)
	if me.speed == 0.0:
		var to: Vector3 = room.TABLES[3]
		if time > TALK_1 - 0.2 and time < TALK_3:
			to = _folks[0].position
		elif time > TALK_3 and time < TALK_4:
			to = _folks[2].position
		elif time > TALK_4 and time < ASK_2 + 0.1:
			to = _folks[1].position
		elif time > ASK_2 + 0.1 and time < TREAT: # 店の中を見まわす
			to = me.position + Vector3(cos((time - ASK_2) * 3.2) * -2.0, 0, 2.2)
		elif time > TREAT:
			to = me.position + Vector3(0.5, 0, 2.0)
		me.way = _to(me.position, to) + Vector2(0, 0.35 if time < TREAT else 0.0)
	_cue(0.95, "hello", func() -> void: me.play(&"hop"))
	_cue(TALK_3 + 0.35, "blush", func() -> void: me.play(&"hop")) # 見られていた
	_cue(TREAT + 0.02, "treat", func() -> void: me.play(&"raise"))
	_cue(GLAD + 0.5, "ok", me.rest)
	_cue(GLAD + 0.6, "glad", func() -> void: me.play(&"cheer"))
	_smile(me, time > SERVE and time < TALK_1 or time > TALK_2 and time < TALK_3 or time > GLAD + 0.3)


func _folk_moves(time: float) -> void:
	for i in _folks.size():
		var one := _folks[i]
		var info: Array = SEATS[i]
		var at := DinerRoom.seat(info[0], info[1])
		one.position = at + Vector3(0, 0.30, 0)
		one.speed = 0.0
		var talk := sin(time * 0.9 + i * 1.7)
		var to: Vector3 = room.TABLES[info[0]] + Vector3(talk * 0.7, 0, 0.55)
		if i < 2 and time > SIT and time < TREAT or i == 2 and time > TALK_3 - 0.1 and time < TALK_4:
			to = me.position + Vector3(0.0, 0, 0.35)
		if i == 1 and time > TALK_4 + 0.7 and time < ASK_2: # 暗い海のある、窓の方を見る
			to = one.position + Vector3(2.0, 0, 1.3)
		if time > TREAT + 0.1 and time < COOK + 0.4: # いっせいに、こちらを見る
			to = me.position
		if time > TOAST - 0.5 and time < EAT:
			to = room.TABLES[info[0]] + Vector3(0, 0, 0.9)
		one.way = _to(one.position, to) + Vector2(0, 0.3 if i < 2 else 0.0)
		if time > GLAD:
			var calm := 1.0 - go(time, COOK + 0.2, COOK + 1.2)
			one.position.y += 0.42 * absf(sin((time - GLAD) * 6.0 + i * 0.9)) * calm
		_cue(GLAD + 0.03 * i, "joy%d" % i, func() -> void: one.play([&"cheer", &"clap", &"cheer"][i % 3]))
		_cue(TALK_1 + 0.02, "nod", func() -> void: _folks[0].play(&"hop"))
		_cue(TALK_2 + 0.3, "happy", func() -> void: _folks[1].play(&"cheer"))
		_cue(TALK_3 + 0.1, "tease", func() -> void: _folks[2].play(&"hop"))
		for k in 5:
			_cue(1.0 + i * 0.43 + k * 3.1, "chat%d_%d" % [i, k], func() -> void:
				if i > 2 and clock < TREAT:
					one.play([&"hop", &"cast", &"clap"][(i + k) % 3]))
		_smile(one, time > GLAD or i == 0 and time > TALK_1 and time < TALK_4 or i == 1 and time > TALK_2 and time < TALK_4 or i == 2 and time > TALK_3 and time < TALK_4)
		if time > TREAT + 0.12 and time < GLAD: # びっくりして、目が丸くなる
			for eye: Node3D in one._eyes:
				eye.scale = Vector3.ONE * 1.22


func _chef_moves(time: float) -> void:
	chef.speed = 0.0
	var home := Vector3(0.4, 0, -1.95)
	var side: Vector3 = room.TABLES[3] + Vector3(-0.75, 0, -1.25)
	if time < ORDER + 0.25:
		chef.position = home
		chef.way = _to(home, me.position)
	elif time < SERVE + 0.9:
		_walk(chef, [home, Vector3(0.6, 0, 0.5), side], (time - ORDER - 0.25) / 0.95, 2.4)
		if chef.speed == 0.0:
			chef.way = _to(side, room.TABLES[3])
	else:
		_walk(chef, [side, Vector3(0.6, 0, 0.5), home], (time - SERVE - 0.9) / 1.3, 1.6)
		if chef.speed == 0.0:
			chef.way = Vector2(0.1, 1) if time < TREAT or time > COOK else _to(home, me.position)
	_cue(0.85, "wave", func() -> void: chef.play(&"cheer"))
	_cue(SERVE - 0.05, "serve", func() -> void: chef.play(&"cast"))
	_cue(GLAD + 0.6, "go", func() -> void: chef.play(&"cheer"))
	for k in 4:
		_cue(COOK + k * 0.48, "throw%d" % k, func() -> void: chef.play(&"cast"))
	if time > COOK and time < TOAST - 0.4:
		chef.position.y = 0.2 * absf(sin((time - COOK) * 9.0))
	_smile(chef, true)
	# 奥で、だれかが皿洗い
	washer.position = Vector3(-4.2, 0.1, room.BACK + 0.75)
	washer.way = Vector2(0.0, 1)
	washer.position.x += 0.05 * sin(time * 16.0)
	for i in _foam.size():
		var t := fposmod(time * 0.35 + i / 8.0, 1.0)
		_foam[i].visible = true
		_foam[i].position = Vector3(-4.2 + 0.5 * sin(i * 2.4) + 0.15 * sin(t * 7.0 + i), 1.3 + 1.3 * t, room.BACK + 1.5)
		_foam[i].scale = Vector3.ONE * (0.5 + 0.7 * sin(t * PI))


## 手の動き。食べる時は、皿と口を行ったり来たり
func _hands(time: float) -> void:
	for i in _folks.size() + 1:
		var one: Doll = me if i == _folks.size() else _folks[i]
		var eating := time > EAT + 0.05 * i and time < SHUT + 1.0 or one == me and time > SERVE + 0.35 and time < TALK_4 and fposmod(time, 2.1) < 1.35
		if eating and one.move == &"":
			var u := 0.5 - 0.5 * cos(time * 9.0 + i)
			one._right.position = Vector3(-0.2, 0.52, 0.42).lerp(Vector3(-0.09, 0.80, 0.36), u)
			one._left.position = Vector3(0.24, 0.52, 0.36)
			one._head.rotation_degrees.x = 7.0 * (1.0 - u)
	if time > ORDER + 0.25 and time < SERVE: # 料理を運ぶ
		chef._right.position = Vector3(-0.2, 0.62, 0.42)
		chef._left.position = Vector3(0.2, 0.62, 0.42)


func _plates(time: float) -> void:
	# はじめに頼んだごはん
	var spot := room.TABLES[3] + Vector3(-0.42, room.TOP + 0.012, 0.06)
	_mine.visible = time > ORDER + 0.25 and time < COOK + 0.9
	var hold := chef.position + Vector3(chef.way.x, 0, chef.way.y) * 0.55 + Vector3(0, 0.80, 0)
	_mine.position = hold.lerp(spot, go(time, SERVE - 0.12, SERVE + 0.08))
	var left := 1.0 - 0.9 * go(time, SERVE + 0.4, TALK_4)
	_mine_food.scale = Vector3(lerpf(0.7, 1.0, left), left, lerpf(0.7, 1.0, left))
	# ごちそう。台所から、弧をえがいて飛んでくる
	for i in _dishes.size():
		var mine := i == _dishes.size() - 1
		var table: int = 3 if mine else SEATS[i][0]
		var a := deg_to_rad(MY_SEAT if mine else SEATS[i][1])
		var to: Vector3 = room.TABLES[table] + Vector3(cos(a) * 0.44, room.TOP + 0.012, sin(a) * 0.44)
		var from := Vector3(-3.0 + 6.0 * fposmod(i * 0.618, 1.0), 1.25, room.COUNTER_Z)
		var born := COOK + 0.13 * i
		var u := clampf((time - born) / 0.72, 0.0, 1.0)
		_dishes[i].visible = time > born
		var bump := 0.0
		if u >= 1.0:
			bump = 0.10 * exp(-(time - born - 0.72) * 9.0) * absf(sin((time - born - 0.72) * 18.0))
		_dishes[i].position = from.lerp(to, u) + Vector3(0, 2.3 * 4.0 * u * (1.0 - u) * 0.62 + bump, 0)
		_dishes[i].rotation = Vector3(0, u * TAU * 1.5, 0.35 * sin(u * PI))
		var rest := 1.0 - 0.75 * go(time, EAT + 0.3, SHUT + 0.6)
		_foods[i].scale = Vector3(lerpf(0.75, 1.0, rest), rest, lerpf(0.75, 1.0, rest))
		var t := time - born - 0.72 # 着いた所で、きらっと光る
		if t > 0.0 and t < 0.4:
			_twinkle[i].visible = true
			_twinkle[i].position = to + Vector3(0.12, 0.34, 0.15)
			_twinkle[i].rotation.z = t * 5.0
			_twinkle[i].scale = Vector3.ONE * 1.5 * sin(t / 0.4 * PI)
	# 乾杯
	var up := go(time, TOAST - 0.3, TOAST) * (1.0 - go(time, TOAST + 1.0, TOAST + 1.4))
	for i in _mugs.size():
		var chefs := i == _mugs.size() - 1
		var mine := i == _mugs.size() - 2
		var one: Doll = chef if chefs else (me if mine else _folks[i])
		var table: int = 3 if mine else (0 if chefs else SEATS[i][0])
		var a := deg_to_rad(MY_SEAT if mine else (0.0 if chefs else SEATS[i][1])) + 0.62
		var rest: Vector3 = room.TABLES[table] + Vector3(cos(a) * 0.62, room.TOP + 0.012, sin(a) * 0.62)
		if chefs:
			rest = Vector3(0.9, 1.12, room.COUNTER_Z + 0.3)
		var middle: Vector3 = room.TABLES[table] + Vector3(0, 1.74, 0.1)
		var high := one.position + Vector3(0.3 if chefs else 0.0, 1.05 * one.scale.y, 0.2)
		high = high.lerp(middle, 0.0 if chefs else 0.78)
		_mugs[i].visible = time > COOK + 0.6 or (not mine and not chefs)
		_mugs[i].position = rest.lerp(high, up)
		_mugs[i].rotation.z = 0.28 * up * sin(time * 15.0 + i)
		if up > 0.05:
			one.rest()
			var hand := one.global_transform.affine_inverse() * (_mugs[i].position + Vector3(0, 0.02, 0))
			one._right.position = (one._body.transform.affine_inverse() * hand)
		if time > TOAST and time < TOAST + 0.4 and i < 4:
			var s := _twinkle[12 + i]
			s.visible = true
			s.position = room.TABLES[i] + Vector3(0, 2.0, 0.4)
			s.rotation.z = time * 4.0
			s.scale = Vector3.ONE * 2.2 * sin((time - TOAST) / 0.4 * PI)
	if time < TOAST:
		_burst(time, GLAD + 0.02, Vector3(0.4, 2.7, 2.6), 5.5)
	else:
		_burst(time, TOAST + 0.02, Vector3(0.2, 2.9, 2.2), 5.8)


func _eye(time: float) -> void:
	var keys := [[0.0, Vector3(0, 5.6, 14.6), Vector3(0, 1.3, -0.6), 36.0], [1.7, Vector3(0.2, 4.9, 12.8), Vector3(0.3, 1.3, -0.4), 36.0], [SIT + 0.3, Vector3(1.9, 2.75, 9.2), Vector3(2.1, 1.25, 1.6), 35.0],
		[TALK_1 - 0.2, Vector3(2.2, 2.35, 8.5), Vector3(2.35, 1.42, 2.0), 33.0], [TALK_3 - 0.2, Vector3(2.35, 2.3, 8.2), Vector3(2.4, 1.42, 2.0), 33.0], [TALK_3 + 0.4, Vector3(1.9, 2.8, 7.9), Vector3(2.3, 1.5, 0.6), 33.0], [TALK_4 - 0.15, Vector3(1.9, 2.8, 7.8), Vector3(2.3, 1.5, 0.6), 33.0],
		[TALK_4 + 0.4, Vector3(2.0, 2.15, 6.9), Vector3(2.3, 1.42, 1.6), 32.0], [ASK_2 - 0.2, Vector3(2.0, 2.15, 6.7), Vector3(2.3, 1.4, 1.6), 32.0], [ASK_2 + 0.5, Vector3(1.6, 2.8, 9.4), Vector3(1.6, 1.15, 1.2), 34.0], [TREAT + 0.1, Vector3(1.5, 2.8, 9.2), Vector3(1.5, 1.2, 1.2), 34.0],
		[GLAD - 0.05, Vector3(1.2, 2.9, 9.0), Vector3(1.3, 1.25, 1.2), 34.0], [GLAD + 0.3, Vector3(0.4, 3.5, 10.4), Vector3(0.3, 1.5, 0.0), 37.0], [COOK + 1.6, Vector3(0.0, 3.6, 10.6), Vector3(0, 1.5, -0.2), 37.0], [TOAST - 0.75, Vector3(0.1, 3.4, 10.3), Vector3(0.3, 1.45, 0.0), 37.0],
		[TOAST - 0.2, Vector3(2.0, 2.5, 7.9), Vector3(2.0, 1.38, 1.6), 34.0], [TOAST + 0.75, Vector3(2.05, 2.4, 7.5), Vector3(2.05, 1.38, 1.6), 34.0], [EAT + 0.4, Vector3(0.5, 3.6, 10.9), Vector3(0.3, 1.3, 0.2), 35.0], [END_AT, Vector3(0, 5.0, 13.4), Vector3(0, 1.3, -0.4), 36.0]]
	for i in keys.size() - 1:
		if time <= keys[i + 1][0] or i == keys.size() - 2:
			var u := smoothstep(keys[i][0], keys[i + 1][0], time)
			_camera.fov = lerpf(keys[i][3], keys[i + 1][3], u)
			var kick := 0.10 * exp(-9.0 * maxf(0.0, time - TOAST)) * float(time > TOAST) + 0.08 * exp(-9.0 * maxf(0.0, time - GLAD)) * float(time > GLAD)
			_camera.position = (keys[i][1] as Vector3).lerp(keys[i + 1][1], u) + Vector3(0, kick * sin(time * 55.0), 0)
			_camera.look_at((keys[i][2] as Vector3).lerp(keys[i + 1][2], u))
			return
