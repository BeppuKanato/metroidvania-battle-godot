class_name PlayDiner
extends PlayPlace
## 歩ける食堂。あいた席にすわると、ごはんを頼むか、みんなにごちそうするかを選べる。
## 食べている間に、同じ机の人が話す。話は、やってきたこと（PlayState）で変わる。
## 部屋は DinerRoom、席の人は DinerTrial.SEATS をそのまま使う。

enum { WALK_IN, SIT, WAIT, EAT, FEAST }

const STOOLS := [[3, 188.0], [3, 80.0], [1, 80.0]]
const FOOD := 20
const TREAT_COST := 200
# ごちそうの流れ。押してからの秒
const HUSH := 0.95
const COOK := 1.9
const TOAST := 4.3
const DIG_IN := 5.8
const DONE := 9.4

var room: DinerRoom
var chef: Doll
var washer: Doll
var state := WALK_IN
var _since := 0.0            ## 今の状態になってからの秒
var _folks: Array[Doll] = []
var _dishes: Array[Node3D] = []
var _foods: Array[Node3D] = []
var _mugs: Array[Node3D] = []
var _mine: Node3D
var _mine_food: Node3D
var _seat := 0               ## すわっている席の番号
var _talk: Array = []        ## これから話すこと。[人, 言葉]
var _talk_time := 0.0
var _hop_in := 1.0           ## いすに飛び乗る動き 0〜1
var _hop_from := Vector3.ZERO
var _full := 0.0             ## 食べ残り。1=手つかず 0=空
var _petals: Array[MeshInstance3D] = []
var _stars: Array[MeshInstance3D] = []
var _foam: Array[MeshInstance3D] = []
var _eye_at := Vector3.ZERO
var _look_at := Vector3.ZERO
var _fresh := true
var _fired := {}


func eye() -> Camera3D:
	return room.camera


func _ready() -> void:
	room = DinerRoom.new()
	add_child(room)
	var stools := Node3D.new()
	add_child(stools)
	var stool := func(at: Vector3) -> void: Kit.put(stools, Kit.lathe([[0.22, 0.0], [0.2, 0.22], [0.29, 0.24], [0.31, 0.29], [0.28, 0.33], [0.0, 0.33]], 22), at, Kit.paint(Color("8f5f42")))
	for one: Array in DinerTrial.SEATS:
		var d := add_doll(one[2], one[3])
		d.position = DinerRoom.seat(one[0], one[1]) + Vector3(0, 0.30, 0)
		_folks.append(d)
		stool.call(DinerRoom.seat(one[0], one[1]))
		_add_dish(one[4])
		land.circle(d.position * Vector3(1, 0, 1), 0.38)
	for one: Array in STOOLS:
		stool.call(DinerRoom.seat(one[0], one[1]))
		land.circle(DinerRoom.seat(one[0], one[1]), 0.24)
	Kit.bake(stools, self)
	_add_dish(1)
	_mine = Node3D.new()
	add_child(_mine)
	_mine_food = DinerRoom.dish(_mine, 0)
	for i in _folks.size() + 2:
		var cup := Node3D.new()
		add_child(cup)
		DinerRoom.mug(cup)
		_mugs.append(cup)
	chef = add_doll({ cloth = "eeb06a", hat = "chef", extra = "apron", skin = "f6d9c0", head = "round", eyes = "round" }, 1.25)
	washer = add_doll({ cloth = "7fb8e0", hat = "", extra = "apron", skin = "b9a0e0", head = "horn", eyes = "sleepy" }, 1.05)
	_make_hero(1.15)
	for i in 120:
		_petals.append(_bit(Kit.block(Vector3(0.09, 0.06, 0.012), 0.004), [Color("ffd26a"), Color("ff9fae"), Color("fff3d0"), Color("9fd8c0")][i % 4], 0.7))
	for i in 20:
		var star := PackedVector2Array()
		for k in 8:
			star.append(Vector2.from_angle(TAU * k / 8.0) * (0.2 if k % 2 == 0 else 0.05))
		_stars.append(_bit(Kit.extrude(star, 0.01, 0.002), Color("fff3b0"), 2.2))
	for i in 8:
		_foam.append(_bit(Kit.ball(0.09), Color("f2fbff"), 0.3))
	for at: Vector3 in room.TABLES:
		land.circle(at, 0.84)
	land.limit = Rect2(-6.5, -2.05, 13.0, 8.0)
	land.house(Vector3(-5.9, 0, 0.9), 0, 1.6, 3.0)
	for one: Array in [[-6.5, 3.6, 0.42], [-5.75, 4.2, 0.42], [6.4, 3.7, 0.6], [6.5, 2.5, 0.45]]:
		land.circle(Vector3(one[0], 0, one[1]), one[2])
	land.circle(HOME, 0.5)
	land.wall(-9, 4.8, -1.3, 9)
	land.wall(1.3, 4.8, 9, 9)
	come_in()


func _add_dish(kind: int) -> void:
	var n := Node3D.new()
	add_child(n)
	_foods.append(DinerRoom.dish(n, kind))
	_dishes.append(n)


func _bit(mesh: Mesh, color: Color, power: float) -> MeshInstance3D:
	var one := Kit.put(self, mesh, Vector3(0, -90, 0), Kit.paint(color, 0, Color.WHITE, 1.0, 0.0, power))
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return one


const HOME := Vector3(0.4, 0, -1.95) ## 料理人の立ち位置


func come_in() -> void:
	me.position = Vector3(0, 0, 4.0)
	me.way = Vector2(0, -1)
	chef.position = HOME
	chef.way = Vector2(0, 1)
	_said.clear()
	_fired.clear()
	_go(WALK_IN)
	_fresh = true


func _go(to: int) -> void:
	state = to
	_since = 0.0


func _once(name: String) -> bool:
	if _fired.has(name):
		return false
	_fired[name] = true
	return true


func tick(delta: float) -> void:
	clock += delta
	_since += delta
	room.show_at(clock)
	for one in _stars + _petals:
		one.visible = false
	card.verb = ""
	card.place = ""
	card.enter = false
	card.push = maxf(0.0, card.push - delta * 7.0)
	var bubbles := show_said(delta)
	if clock > 0.0 and not busy and _once("hello"):
		say(chef, ["いらっしゃい！"] if PlayState.treats == 0 else ["やあ、いらっしゃい！", "きょうも よろしくね"], 2.2)
		chef.play(&"cheer")
	match state:
		WALK_IN: _walk_in(delta)
		SIT: _choose(delta)
		WAIT: _wait(delta)
		EAT: bubbles += _eat(delta)
		FEAST: _feast_me(delta)
	_folk(delta)
	_chef(delta)
	_plates()
	card.bubbles = bubbles
	card.menu_up = move_toward(card.menu_up, 1.0 if state == SIT and _hop_in >= 1.0 and not busy else 0.0, delta * 7.0)
	card.help = move_toward(card.help, 0.0, delta * 4.0)
	sound.song("town", 0.0)
	sound.song("casino_far", 0.0)
	var merry := state == FEAST and _since > COOK
	sound.song("diner", 0.0 if state == FEAST and _since > 0.1 else 0.75)
	sound.song("feast", 0.6 if merry else 0.0)
	_watch(delta)


# ---- 歩く、すわる ----

func _walk_in(delta: float) -> void:
	walk(delta)
	if me.position.z > 4.75 and not busy:
		sound.hit("door")
		leave.emit(&"town")
		return
	var best := -1
	var least := 1.25
	for i in STOOLS.size():
		var d := me.position.distance_to(DinerRoom.seat(STOOLS[i][0], STOOLS[i][1]))
		if d < least:
			least = d
			best = i
	var folk: Doll = null
	var near := 1.45
	for one in _folks + ([chef] as Array[Doll]):
		var d := (one.position * Vector3(1, 0, 1)).distance_to(me.position)
		if d < near:
			near = d
			folk = one
	if best >= 0:
		card.verb = "すわる"
		card.enter = true
		card.place_at = on_screen(DinerRoom.seat(STOOLS[best][0], STOOLS[best][1]) + Vector3(0, -0.1, 0)) + Vector2(0, 46)
	elif folk and not _said.any(func(s: Array) -> bool: return s[0] == folk):
		card.verb = "話す"
		card.enter = true
		card.place_at = on_screen(folk.position + Vector3(0, 1.75 * folk.scale.y, 0))
	elif me.position.z > 3.7 and _since > 1.5:
		card.place = "外に出る"
		card.place_at = on_screen(me.position + Vector3(0, 0.0, 1.0)) + Vector2(0, 40)
	if not confirm():
		return
	if best >= 0:
		_seat = best
		_hop_in = 0.0
		_hop_from = me.position
		card.menu = _menu()
		card.cursor = 0
		sound.hit("hop")
		_go(SIT)
	elif folk:
		me.way = toward(me.position, folk.position)
		folk.play(&"hop")
		if folk == chef:
			say(chef, ["あいてる席に、どうぞ！"])
		else:
			say(folk, [["ここのパン、ふわふわだよ"], ["きょうは、よく もぐった！"], ["暖炉のそばが、いちばん好き"], ["ケーキは、さいごに食べるんだ"], ["皿洗いって、たいへんそうだね"]][_folks.find(folk) % 5])
	else:
		hop()


func _menu() -> Array:
	return [["ごはん", FOOD, PlayState.money >= FOOD], ["みんなにごちそう", TREAT_COST, PlayState.money >= TREAT_COST], ["席を立つ", -1, true]]


func _table() -> Vector3:
	return room.TABLES[STOOLS[_seat][0]]


func _on_seat() -> Vector3:
	return DinerRoom.seat(STOOLS[_seat][0], STOOLS[_seat][1]) + Vector3(0, 0.30, 0)


func _sit_still(delta: float) -> void:
	if _hop_in < 1.0:
		_hop_in = minf(1.0, _hop_in + delta / 0.3)
		me.position = _hop_from.lerp(_on_seat(), _hop_in) + Vector3(0, 0.45 * sin(_hop_in * PI), 0)
		if _hop_in >= 1.0:
			sound.hit("sit")
	me.speed = 0.0
	me.airborne = false
	me._process(delta)


func _choose(delta: float) -> void:
	_sit_still(delta)
	me.way = toward(me.position, _table()) + Vector2(0, 0.35)
	if _hop_in < 1.0 or busy:
		return
	var step := int(Input.is_action_just_pressed(&"right")) - int(Input.is_action_just_pressed(&"left"))
	if step != 0:
		card.cursor = posmod(card.cursor + step, card.menu.size())
		sound.hit("move")
	if Input.is_action_just_pressed(&"ui_cancel"):
		_stand()
		return
	if not confirm():
		return
	card.push = 1.0
	if not card.menu[card.cursor][2]:
		sound.hit("no")
		return
	match card.cursor:
		0:
			_pay(FOOD)
			_go(WAIT)
		1:
			_pay(TREAT_COST)
			PlayState.treats += 1
			for key: String in ["gasp", "joy", "cook", "toast", "dig"]:
				_fired.erase(key)
			for i in _dishes.size():
				_fired.erase("land%d" % i)
			me.play(&"raise")
			_go(FEAST)
		2: _stand()


func _pay(cost: int) -> void:
	PlayState.money -= cost
	card.money_beat = 1.0
	sound.hit("ok")
	sound.hit("coin")


func _stand() -> void:
	sound.hit("hop")
	var out := (_on_seat() - _table()) * Vector3(1, 0, 1)
	var at := _table() + out * 1.72
	var free := land.move(Vector2(at.x, at.z), Vector2.ZERO)
	me.position = Vector3(free.x, 0, free.y)
	_go(WALK_IN)


# ---- ごはん ----

const WALK_TIME := 0.95


func _side() -> Vector3:
	return _table() + (Vector3(-0.75, 0, -1.25) if STOOLS[_seat][0] == 3 else Vector3(-1.35, 0, 0.5))


func _wait(delta: float) -> void:
	_sit_still(delta)
	me.way = toward(me.position, chef.position) + Vector2(0, 0.2)
	smile(me, true)
	if _since > WALK_TIME + 0.1:
		sound.hit("serve")
		chef.play(&"cast")
		_full = 1.0
		_talk = _what_to_say()
		_talk_time = -0.45
		PlayState.meals += 1
		_go(EAT)


## 机の人が話すこと。3つで1組。やってきたことで変わる
func _what_to_say() -> Array:
	var near: Array[Doll] = []
	for i in _folks.size():
		if DinerTrial.SEATS[i][0] == STOOLS[_seat][0]:
			near.append(_folks[i])
	var words: Array
	if PlayState.treats > 0 and not _fired.has("thanks%d" % PlayState.treats):
		_fired["thanks%d" % PlayState.treats] = true
		words = [["さっきは、ごちそうさま！"], ["ケーキ、おかわり しちゃった"], ["いい人が来てくれて、", "この街は しあわせだねえ"]]
	elif PlayState.money < 150:
		words = [["さいふ、だいじょうぶ？"], ["皿洗いなら、いつでも", "募集中だってさ"], ["…冗談だよ。たぶんね"]]
	else:
		match PlayState.meals % 3:
			0:
				if STOOLS[_seat][0] == 3:
					return [[near[0], ["橋、なおしてくれたんだって？"]], [near[0], ["おかげで、", "毎日むこうへ会いにいけるよ"]], [_folks[2], ["きのう、カジノにもいたよね！"]], [near[1], ["灯台、ずっと まっくらだね…"]]]
				words = [["きのう、カジノにもいたよね！"], ["あの台、つぎこそ", "当たると思うんだよなあ"], ["橋をなおしたのも、きみだろ？", "見なおしたよ"]]
			1: words = [["大きい剣は、3回目を はずすと", "すきだらけに なるよ"], ["矢は ぜんぶ うたずに、", "少し休むのが コツだって"], ["宝の雨がふると、", "みんな 走ってくるよ！"]]
			2: words = [["さいきん、よく会うね"], ["海の前に ベンチがあったら、", "外でも食べられるのになあ"], ["あしたは、なにして過ごすの？"]]
	var out := []
	for i in words.size():
		out.append([near[i % near.size()], words[i]])
	return out


func _eat(delta: float) -> Array:
	_sit_still(delta)
	_full = maxf(0.0, _full - delta / 7.5)
	var bite := 0.5 - 0.5 * cos(clock * 9.0)
	if _full > 0.0 and me.move == &"":
		me._right.position = Vector3(-0.2, 0.52, 0.42).lerp(Vector3(-0.09, 0.80, 0.36), bite)
		me._left.position = Vector3(0.24, 0.52, 0.36)
		if fposmod(clock, 0.7) < delta:
			sound.hit("munch", randf_range(0.9, 1.15), 0.6)
	var out := []
	var speaker: Doll = _talk[0][0] if not _talk.is_empty() else null
	me.way = toward(me.position, speaker.position if speaker and _talk_time > 0.0 else _table()) + Vector2(0, 0.3)
	if speaker:
		var was := _talk_time
		_talk_time += delta
		if was <= 0.0 and _talk_time > 0.0:
			voice(speaker, _talk[0][1])
			speaker.play(&"hop")
		var long := 2.0 + 0.45 * (_talk[0][1] as Array).size()
		if _talk_time > 0.25 and confirm(): # 決定で、先へ進める
			_talk_time = maxf(_talk_time, long - 0.12)
		if _talk_time > 0.0:
			out.append([over(speaker), _talk[0][1], smoothstep(0.0, 0.12, _talk_time) * (1.0 - smoothstep(long - 0.12, long, _talk_time))])
		if _talk_time > long:
			_talk.pop_front()
			_talk_time = -0.15
	elif _full <= 0.0 or confirm():
		_full = 0.0
		smile(me, false)
		card.menu = _menu()
		card.cursor = 0
		_go(SIT)
	return out


# ---- みんなにごちそう ----

func _feast_me(delta: float) -> void:
	var t := _since
	if t > HUSH and _once("joy"):
		me.play(&"cheer")
		chef.play(&"cheer")
		say(chef, ["まかせて！"], 1.8)
		sound.hit("joy", 1.0, 0.6)
	if t > 0.12 and t < HUSH and _once("gasp"):
		sound.hit("gasp")
	if t > COOK and _once("cook"):
		chef.play(&"cast")
	if t > TOAST - 0.35 and _once("toast"):
		say(chef, ["かんぱーい！"], 1.6)
	if t > TOAST and _once("dig"):
		sound.hit("toast", 1.0, 0.6)
	_sit_still(delta)
	me.way = Vector2(0.5, 2.0).normalized() if t < DIG_IN else toward(me.position, _table()) + Vector2(0, 0.35)
	smile(me, t > HUSH)
	if t > DIG_IN:
		_bite(me, 0)
	if t > DONE:
		card.menu = _menu()
		card.cursor = 2
		smile(me, false)
		_go(SIT)


func _bite(one: Doll, i: int) -> void:
	if one.move != &"":
		return
	var u := 0.5 - 0.5 * cos(clock * 9.0 + i)
	one._right.position = Vector3(-0.2, 0.52, 0.42).lerp(Vector3(-0.09, 0.80, 0.36), u)
	one._left.position = Vector3(0.24, 0.52, 0.36)


func _folk(delta: float) -> void:
	var t := _since if state == FEAST else -1.0
	for i in _folks.size():
		var one := _folks[i]
		var info: Array = DinerTrial.SEATS[i]
		var at := DinerRoom.seat(info[0], info[1]) + Vector3(0, 0.30, 0)
		var to: Vector3 = room.TABLES[info[0]] + Vector3(sin(clock * 0.9 + i * 1.7) * 0.7, 0, 0.55)
		var talking: bool = state == EAT and not _talk.is_empty() and _talk[0][0] == one and _talk_time > 0.0 or _said.any(func(s: Array) -> bool: return s[0] == one)
		if talking or state in [SIT, WAIT] and info[0] == STOOLS[_seat][0] or t > 0.1 and t < COOK + 0.4 or state == WALK_IN and at.distance_to(me.position) < 1.7:
			to = me.position
		one.way = toward(at, to) + Vector2(0, 0.15)
		one.position = at
		if t > HUSH:
			one.position.y += 0.42 * absf(sin((t - HUSH) * 6.0 + i * 0.9)) * (1.0 - smoothstep(COOK + 0.2, COOK + 1.2, t))
			if t < HUSH + 0.1 and one.move == &"":
				one.play([&"cheer", &"clap", &"cheer"][i % 3])
		elif t < 0.0 and one.move == &"" and randf() < delta * 0.16:
			one.play([&"hop", &"cast", &"clap"][(i + int(clock)) % 3])
		smile(one, t > HUSH or talking)
		one._process(delta)
		if t > 0.12 and t < HUSH:
			for e: Node3D in one._eyes:
				e.scale = Vector3.ONE * 1.22
		if t > DIG_IN + 0.05 * i:
			_bite(one, i)
	washer.position = Vector3(-4.2 + 0.05 * sin(clock * 16.0), 0.1, room.BACK + 0.75)
	washer.way = Vector2(0, 1)
	washer._process(delta)
	for i in _foam.size():
		var u := fposmod(clock * 0.35 + i / 8.0, 1.0)
		_foam[i].position = Vector3(-4.2 + 0.5 * sin(i * 2.4) + 0.15 * sin(u * 7.0 + i), 1.3 + 1.3 * u, room.BACK + 1.5)
		_foam[i].scale = Vector3.ONE * (0.5 + 0.7 * sin(u * PI))


func _chef(delta: float) -> void:
	var path := [HOME, Vector3(0.6, 0, 0.5), _side()] if STOOLS[_seat][0] == 3 else [HOME, Vector3(1.6, 0, -1.2), _side()]
	chef.speed = 0.0
	var u := -1.0
	if state == WAIT:
		u = clampf(_since / WALK_TIME, 0.0, 1.0)
	elif state == EAT and _since < 2.3:
		u = 1.0 - clampf((_since - 0.8) / 1.4, 0.0, 1.0)
	if u >= 0.0:
		var at := EndTrial.along(path, u)
		var step := at - chef.position
		chef.position = at
		if step.length() > 0.003:
			chef.speed = 1.6
			chef.way = Vector2(step.x, step.z).normalized()
		elif state != SIT:
			chef.way = toward(at, _table())
	else:
		chef.position = HOME
		chef.way = toward(HOME, me.position)
	if state == FEAST and _since > COOK and _since < TOAST - 0.4:
		chef.position.y = 0.2 * absf(sin((_since - COOK) * 9.0))
		if chef.move == &"":
			chef.play(&"cast")
	smile(chef, true)
	chef._process(delta)
	if state == WAIT:
		chef._right.position = Vector3(-0.2, 0.62, 0.42)
		chef._left.position = Vector3(0.2, 0.62, 0.42)


func _plates() -> void:
	var table := _table()
	var face := (_on_seat() - table) * Vector3(1, 0, 1)
	var spot := table + face.normalized() * 0.42 + Vector3(0, room.TOP + 0.012, 0)
	_mine.visible = state == WAIT or state == EAT
	_mine.position = spot
	if state == WAIT:
		_mine.position = chef.position + Vector3(chef.way.x, 0, chef.way.y) * 0.55 + Vector3(0, 0.80, 0)
	var left := 1.0 if state == WAIT else maxf(0.05, _full)
	_mine_food.scale = Vector3(lerpf(0.7, 1.0, left), left, lerpf(0.7, 1.0, left))
	var t := _since if state == FEAST else -1.0
	for i in _dishes.size():
		var mine := i == _dishes.size() - 1
		var info: Array = STOOLS[_seat] if mine else DinerTrial.SEATS[i]
		var a := deg_to_rad(info[1])
		var to: Vector3 = room.TABLES[info[0]] + Vector3(cos(a) * 0.44, room.TOP + 0.012, sin(a) * 0.44)
		var from := Vector3(-3.0 + 6.0 * fposmod(i * 0.618, 1.0), 1.25, room.COUNTER_Z)
		var age := t - COOK - 0.13 * i
		var u := clampf(age / 0.72, 0.0, 1.0)
		_dishes[i].visible = age > 0.0
		_dishes[i].position = from.lerp(to, u) + Vector3(0, 5.7 * u * (1.0 - u), 0)
		if u >= 1.0:
			_dishes[i].position.y += 0.10 * exp(-(age - 0.72) * 9.0) * absf(sin((age - 0.72) * 18.0))
			if _once("land%d" % i):
				sound.hit("clink", 0.9 + 0.03 * i, 0.7)
		_dishes[i].rotation = Vector3(0, u * TAU * 1.5, 0.35 * sin(u * PI))
		var rest := 1.0 - 0.8 * smoothstep(DIG_IN + 0.2, DONE, t)
		_foods[i].scale = Vector3(lerpf(0.75, 1.0, rest), rest, lerpf(0.75, 1.0, rest))
		var s := age - 0.72
		if s > 0.0 and s < 0.4:
			_stars[i].visible = true
			_stars[i].position = to + Vector3(0.12, 0.34, 0.15)
			_stars[i].rotation.z = s * 5.0
			_stars[i].scale = Vector3.ONE * 1.5 * sin(s / 0.4 * PI)
	var up := smoothstep(TOAST - 0.3, TOAST, t) * (1.0 - smoothstep(TOAST + 1.0, TOAST + 1.4, t))
	for i in _mugs.size():
		var chefs := i == _mugs.size() - 1
		var mine := i == _mugs.size() - 2
		var one: Doll = chef if chefs else (me if mine else _folks[i])
		var info: Array = STOOLS[_seat] if mine else ([0, 0.0] if chefs else DinerTrial.SEATS[i])
		var a := deg_to_rad(info[1]) + 0.62
		var rest: Vector3 = room.TABLES[info[0]] + Vector3(cos(a) * 0.62, room.TOP + 0.012, sin(a) * 0.62)
		if chefs:
			rest = Vector3(0.9, 1.12, room.COUNTER_Z + 0.3)
		var high := one.position + Vector3(0.3 if chefs else 0.0, 1.05 * one.scale.y, 0.2)
		if not chefs:
			high = high.lerp(room.TABLES[info[0]] + Vector3(0, 1.74, 0.1), 0.78)
		_mugs[i].visible = t > COOK + 0.6 or (not mine and not chefs)
		_mugs[i].position = rest.lerp(high, up)
		_mugs[i].rotation.z = 0.28 * up * sin(clock * 15.0 + i)
		if up > 0.05:
			one.rest()
			one._right.position = one._body.transform.affine_inverse() * (one.transform.affine_inverse() * _mugs[i].position)
		if t > TOAST and t < TOAST + 0.4 and i < 4:
			var s := _stars[12 + i]
			s.visible = true
			s.position = room.TABLES[i] + Vector3(0, 2.0, 0.4)
			s.rotation.z = clock * 4.0
			s.scale = Vector3.ONE * 2.2 * sin((t - TOAST) / 0.4 * PI)
	if t > HUSH: # 紙ふぶき
		var from_at := HUSH if t < TOAST else TOAST
		for i in _petals.size():
			var age := t - from_at - 0.004 * i
			if age <= 0.0 or age > 2.8:
				continue
			var a := i * 2.4
			var out := (1.1 + 5.6 * fposmod(i * i * 0.271, 1.0)) * (1.0 - exp(-age * 2.4))
			_petals[i].visible = true
			_petals[i].position = Vector3(0.4, 2.7, 2.4) + Vector3(cos(a) * out, 1.4 * (1.0 - exp(-age * 3.5)) * fposmod(i * 0.618, 1.0) - 0.42 * age * age + 0.2, sin(a) * out * 0.35)
			_petals[i].rotation = Vector3(age * 5.0 + i, age * 3.0, i)
			_petals[i].scale = Vector3.ONE * (1.0 - smoothstep(2.0, 2.8, age))


func _watch(delta: float) -> void:
	var table := _table()
	var want := Vector3(me.position.x * 0.5, 4.5, me.position.z * 0.45 + 9.8)
	var to := Vector3(me.position.x * 0.55, 1.15, me.position.z * 0.55 - 0.6)
	var fast := 4.0
	if state in [SIT, WAIT, EAT]:
		want = table + Vector3(-0.15, 1.75, 5.7)
		to = table + Vector3(-0.05, 1.3 if state == EAT else 1.1, -0.8)
	elif state == FEAST:
		var close := _since < 0.3 or _since > TOAST - 0.75 and _since < TOAST + 1.2
		fast = 5.5
		want = table + Vector3(-0.25, 1.75, 5.0) if close else Vector3(0.2, 3.6, 10.5)
		to = table + Vector3(-0.25, 1.38, -1.0) if close else Vector3(0.2, 1.45, 0.0)
	if _fresh:
		_eye_at = want
		_look_at = to
		_fresh = false
	_eye_at = _eye_at.lerp(want, 1.0 - exp(-fast * delta))
	_look_at = _look_at.lerp(to, 1.0 - exp(-fast * delta))
	room.camera.fov = 36.0
	room.camera.position = _eye_at
	room.camera.look_at(_look_at)
