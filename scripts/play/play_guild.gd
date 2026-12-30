class_name PlayGuild
extends PlayPlace
## 帰ってきて換金する窓口。持ち帰った宝が台に並び、部屋に飾る物だけを選んで、残りをお金に替える。
## 場面の流れと立ち位置は ReturnTrial（相談して決めた動画）と同じ。

enum { LINE, CHOOSE, SELL, RESULT }

const STEP := 0.58           ## 1つ売れるごとの秒

var room: GuildRoom
var paper := GuildCard.new()
var props := MazeProps.new()
var state := LINE
var since := 0.0
var loot: Array[Dictionary] = []     ## { node, name, worth, kind, keep, age, gone, tag }
var cursor := 0
var ask := 0.0               ## 選ぶ紙の出方
var paid := 0.0
var sum := 0
var beat := 9.0              ## 最後に数が増えてからの秒
var _layer := CanvasLayer.new()
var _coins: Array[MeshInstance3D] = []
var _stacked := 0.0          ## 積んだ枚数
var _crowd: Array[Doll] = []
var _fired := {}
var _leaving := false


func eye() -> Camera3D:
	return room.camera


func _ready() -> void:
	GuildRoom.evening = true
	GuildRoom.counter_free = true
	room = GuildRoom.new()
	add_child(room)
	for one in room.get_children(): # 台の前と、左の手前を空ける
		if one is Doll and one.position.z > -2.0 and one.position.x < 1.0:
			one.queue_free()
	add_child(props)
	_make_hero()
	for i in 60:
		_coins.append(Kit.put(self, Kit.lathe([[0.0, 0.0], [0.13, 0.0], [0.13, 0.05], [0.0, 0.05]], 16), Vector3(0, -50, 0), Kit.paint(Color("f6c945"), 0, Color.WHITE, 1.0, 0.04, 0.2)))
	for i in 5:
		var one := add_doll({ cloth = ["6ea3d6", "c9a08a", "7fc0b4", "e58f86", "b797d6"][i], hat = ["witch", "helm", "hood", "", "cap"][i], tint = ["4a7cba", "f0cf7a", "4f8f8a", "ffffff", "7a5fa8"][i], extra = "", skin = Doll.SKINS[[5, 0, 10, 6, 2][i]], head = ["cat", "horn", "bear", "bunny", "drop"][i], eyes = ["smile", "round", "smile", "shiny", "smile"][i] }, 1.0)
		_crowd.append(one)
	_layer.layer = 0
	add_child(_layer)
	paper.desk = self
	_layer.add_child(paper)


func come_in() -> void:
	for one in loot:
		one.node.queue_free()
	loot.clear()
	_fired.clear()
	paid = 0.0
	sum = 0
	_stacked = 0.0
	beat = 9.0
	ask = 0.0
	_leaving = false
	for one in _coins:
		one.visible = false
	for one in _crowd:
		one.visible = false
	for n: int in PlayState.haul.loot:
		var kind: Array = DiveRun.KINDS[n]
		loot.append({ node = ReturnTrial.treasure(self, kind[0]), name = kind[1], worth = kind[2], kind = n, keep = false, age = 0.0, gone = 0.0, tag = Vector2.ZERO, home = Vector3.ZERO })
	cursor = loot.size()
	me.position = Vector3(-3.55, 0, -1.2)
	me.way = Vector2(-0.7, -0.45)
	me.hold("sack")
	_go(LINE)
	_place(0.0)


func _go(to: int) -> void:
	state = to
	since = 0.0


func worth() -> int:
	var out: int = PlayState.haul.coins
	for one in loot:
		out += 0 if one.keep else one.worth
	return out


func done() -> bool:
	return state == RESULT and since > 2.4


func _once(name: String) -> bool:
	if _fired.has(name):
		return false
	_fired[name] = true
	return true


func shelf(i: int) -> Vector3:
	return Vector3(-6.35 + i * minf(0.44, 1.9 / maxf(1.0, loot.size() - 1.0)), 0.99, -2.12)


func tick(delta: float) -> void:
	if state == SELL and since > 0.3 and Input.is_action_pressed(&"ui_accept"): # 押している間だけ早送り
		delta *= 3.0
	clock += delta
	since += delta
	beat += delta
	card.verb = ""
	card.place = ""
	card.enter = false
	card.bubbles = []
	card.menu_up = 0.0
	card.help = 0.0
	sound.only("town", 0.4)
	props.begin()
	match state:
		LINE:
			if since > 0.9 + 0.26 * loot.size():
				me.hold("")
				me.way = Vector2(0.25, 1) if worth() == 0 else me.way
				_go(CHOOSE if worth() > 0 else RESULT) # 何も持ち帰れなかったら、そのまま結果へ
		CHOOSE: _choose(delta)
		SELL: _sell(delta)
		RESULT: _result()
	_place(delta)
	_people(delta)
	me._process(delta)
	props.tick(delta)
	props.finish()
	paper.size.x = paper.get_viewport_rect().size.x
	paper.queue_redraw()


func _choose(delta: float) -> void:
	ask = move_toward(ask, 1.0, delta * 4.0)
	if busy or ask < 1.0:
		return
	var move := int(Input.is_action_just_pressed(&"right")) - int(Input.is_action_just_pressed(&"left"))
	if Input.is_action_just_pressed(&"down"):
		move = loot.size() - cursor
	elif Input.is_action_just_pressed(&"up") and cursor == loot.size() and not loot.is_empty():
		move = -1
	if move != 0:
		cursor = clampi(cursor + move, 0, loot.size())
		sound.hit("move")
	if not confirm():
		return
	if cursor < loot.size():
		loot[cursor].keep = not loot[cursor].keep
		sound.hit("ok" if loot[cursor].keep else "move")
		return
	sound.hit("ok")
	sum = worth()
	_go(SELL)


## 1つずつ売れて、金貨が積み上がる。最初に、拾ったコインを数える
func _sell(delta: float) -> void:
	ask = move_toward(ask, 0.0, delta * 6.0)
	var line: Array[Dictionary] = [{ worth = PlayState.haul.coins, node = null }]
	line.append_array(loot.filter(func(o: Dictionary) -> bool: return not o.keep))
	var whole := 0.0
	for k in line.size():
		var u := clampf((since - 0.35 - k * STEP) / 0.42, 0.0, 1.0)
		whole += line[k].worth * u
		if line[k].node:
			line[k].gone = clampf((since - 0.2 - k * STEP) / 0.18, 0.0, 1.0)
		if u > 0.0 and line[k].worth > 0 and _once("sold%d" % k):
			beat = 0.0
			me.play(&"hop")
			sound.hit("pile", 1.0 + 0.06 * k)
	paid = whole
	_stacked = paid / 10.0
	if since > 0.9 + line.size() * STEP:
		PlayState.money += sum
		for one in loot:
			if one.keep:
				PlayState.kept.append(one.kind)
		me.way = Vector2(0.25, 1)
		_go(RESULT)


func _result() -> void:
	for k in 2:
		if since > 0.05 + 2.0 * k and _once("win%d" % k):
			me.play(&"cheer")
			if k == 0 and sum > 0:
				sound.hit("fanfare")
				sound.hit("claps")
				props.party(Vector3(-3.6, 1.4, -1.2), 90, 5.0)
	if done() and confirm() and not _leaving:
		_leaving = true
		sound.hit("ok")
		leave.emit(&"guild_out")


## 宝と金貨の場所
func _place(delta: float) -> void:
	for i in loot.size():
		var one := loot[i]
		var node: Node3D = one.node
		one.age = clock_since_in() - 0.45 - i * 0.26
		var go := clampf(one.age / 0.34, 0.0, 1.0)
		node.visible = go > 0.0 and one.gone < 1.0
		node.position = (me.position + Vector3(-0.2, 1.0, 0)).lerp(shelf(i), go) + Vector3(0, sin(go * PI) * 0.8, 0)
		node.scale = Vector3.ONE * lerpf(0.4, 1.0, go) * (1.0 - 0.99 * one.gone)
		node.rotation.y = clock * 0.6 + i
		node.position.y += 0.35 * one.gone
		if one.keep: # 飾る宝は少し浮く。最後は手元へ
			node.position.y += 0.22 + 0.03 * sin(clock * 4.0)
			if state == RESULT:
				node.position = node.position.lerp(me.position + Vector3(0.1 + 0.3 * (i % 3 - 1), 1.95, 0.1), smoothstep(0.0, 0.5, since))
		elif state == CHOOSE and cursor == i:
			node.position.y += 0.06
		if go >= 1.0 and _once("land%d" % i):
			sound.hit("clink", 1.0 + 0.07 * i)
		if go > 0.0 and _once("toss%d" % i) and i % 2 == 0:
			me.play(&"hop")
	for n in _coins.size():
		var u := clampf(_stacked - n, 0.0, 1.0)
		var stack := n / 12
		var to := Vector3(-4.62 + (stack % 2) * 0.31, 0.99 + (n % 12) * 0.056, -2.28 + (stack / 2) * 0.3)
		_coins[n].visible = u > 0.0
		_coins[n].position = to + Vector3(-0.5 * (1.0 - u), sin(u * PI) * 0.6, 0)
	# カメラ。台に寄る → 結果では引いて、みんなを映す
	var near := smoothstep(0.0, 1.6, clock_since_in())
	var wide := smoothstep(0.0, 1.0, since) if state == RESULT else 0.0
	room.camera.position = Vector3(-4.2, 4.2, 5.2).lerp(Vector3(-4.35, 3.35, 3.0), near).lerp(Vector3(-1.75, 4.3, 7.0), wide)
	room.camera.look_at(Vector3(-4.6, 1.2, -2.2).lerp(Vector3(-4.75, 1.02, -2.1), near).lerp(Vector3(-1.75, 1.35, -1.3), wide))
	room.camera.fov = lerpf(34.0, 36.0, wide)
	for i in loot.size():
		loot[i].tag = on_screen(shelf(i) + Vector3(0, -0.12, 0.42))
	for one in room.get_children():
		if one is Doll and one.position.z < -2.4 and one.position.x < -4.0:
			paper.clerk_at = on_screen(one.position + Vector3(0, 1.75, 0)) + Vector2(70, -14)
	paper.stack_at = on_screen(Vector3(-4.45, 1.85, -2.2))


var _in_time := 0.0


func clock_since_in() -> float:
	if state == LINE:
		_in_time = since
		return since
	return _in_time + (since if state == CHOOSE else 99.0)


func _people(delta: float) -> void:
	var t := since if state == SELL else 99.0 if state == RESULT else -1.0
	for i in 5:
		var stand: Vector3 = [Vector3(-2.35, 0, -0.7), Vector3(-2.75, 0, 0.35), Vector3(-5.05, 0, 0.25), Vector3(-6.15, 0, -0.5), Vector3(-3.95, 0, 0.75)][i]
		var from: Vector3 = [Vector3(2.0, 0, 0.5), Vector3(1.4, 0, 1.6), Vector3(-3.0, 0, 5.0), Vector3(-6.3, 0, 4.6), Vector3(-1.0, 0, 4.8)][i]
		var go := clampf((t - 0.3 - 0.16 * i) / 1.2, 0.0, 1.0)
		var one := _crowd[i]
		one.visible = go > 0.0
		one.position = from.lerp(stand, 1.0 - pow(1.0 - go, 1.6))
		one.speed = 1.0 if go > 0.0 and go < 0.96 else 0.0
		one.way = Vector2(stand.x - from.x, stand.z - from.z) if go < 0.96 else Vector2(me.position.x - stand.x, me.position.z - stand.z + (0.55 if stand.z > 0.0 else 0.8))
		if state == RESULT:
			for k in 5:
				if since > 0.05 + k * 0.93 + 0.07 * i and _once("bravo%d_%d" % [i, k]):
					one.play(&"cheer" if (i + k) % 3 == 0 else &"clap")
		one._process(delta)
