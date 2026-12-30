class_name CasinoTrial
extends EndTrial
## 見た目の確認用。カジノのテントに入って、台に座るまで。
## 夜の街でテントに灯りがともる → 看板の絵がそろう → 幕をくぐる → 中で大当たりの人 → 窓口でメダル → 景品の棚 → 大きな台に座る → そのままスロットの画面へ。
## 台の画面には、本物のスロットの場面（slot_walk.gd）を映している。寄りきると、切れ目なくその画面になる。
## 経過秒だけで決まる。音は tools/make_casino_sound.py。

const LIGHT := 0.7           ## 灯りがともり始める
const NEAR := 3.3            ## 入口へ寄る
const STOPS := [4.3, 4.65, 5.05]  ## 看板の絵が止まる
const PART := 5.75           ## 幕が開く
const INSIDE := 6.9          ## 中へ
const BIG := 8.5             ## となりの人が大当たり
const MEDAL := 11.6          ## 窓口へ
const GIVE := 12.5
const PRIZE := 13.7          ## 景品の棚へ
const GO := 15.7             ## 大きな台へ
const SIT := 17.0
const DIVE := 17.7           ## 画面へ寄る
const FULL := 19.3           ## 画面いっぱいになる
const SLOT := 18.9           ## スロットの0秒
const END_AT := 23.2
const MINE := { cloth = "eee0c4", hat = "", extra = "scarf", skin = "8fd0dc", head = "cat", eyes = "shiny" }
const WINNER := { cloth = "f0cf7a", hat = "straw", tint = "c4705a", extra = "", skin = "f2a0b4", head = "drop", eyes = "round" }

var town: TownTrial
var room: CasinoRoom
var film := SubViewport.new()
var slot: SlotWalk
var _tent: CasinoTent
var _place := ""
var _folks: Array[Doll] = []       ## 中の人たち
var _homes: Array[Vector3] = []
var _watchers: Array[Doll] = []    ## 看板を見上げる人
var _clerk: Doll
var _keeper: Doll
var _player: Array[Doll] = []
var _cup := Node3D.new()
var _medals: Array[MeshInstance3D] = []
var _twinkle: Array[MeshInstance3D] = []
var _full := TextureRect.new()
var _cuts := OpeningCard.new()


func _ready() -> void:
	film.size = Vector2i(1280, 720)
	film.own_world_3d = true
	film.msaa_3d = Viewport.MSAA_4X
	film.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(film)
	slot = SlotWalk.new()
	film.add_child(slot)
	slot.set_process(false)
	TownTrial.evening = true
	TownTrial.theater = false
	town = TownTrial.new()
	add_child(town)
	_tent = town.casino
	_tent.set_process(false)
	room = CasinoRoom.new()
	add_child(room)
	(room.screen.material_override as StandardMaterial3D).albedo_texture = film.get_texture()
	me = _doll(MINE, 1.15)
	_wide[me] = _add_smile(me)
	me._left.add_child(_cup)
	CasinoRoom.cup(_cup, Vector3(0, -0.02, 0.06), Color("e0604c"))
	for one: Array in [[Vector3(-1.9, 0, 4.7), "7fc0b4", "cap", 0], [Vector3(2.0, 0, 5.4), "e58f86", "hood", 1], [Vector3(-2.9, 0, 6.2), "b797d6", "witch", 2]]:
		var d := _guest(one[3] + 3, 1.0)
		d.position = _tent.transform * (one[0] as Vector3)
		_watchers.append(d)
	_fill_room()
	for i in 90:
		_medals.append(_bit(Kit.lathe([[0.0, -0.02], [0.12, -0.02], [0.12, 0.02], [0.0, 0.02]], 14), Color("ffd040"), 0.55))
	for i in 10:
		var star := PackedVector2Array()
		for k in 8:
			star.append(Vector2.from_angle(TAU * k / 8.0) * (0.2 if k % 2 == 0 else 0.05))
		_twinkle.append(_bit(Kit.extrude(star, 0.01, 0.002), Color("fffbe0"), 2.4))
	_confetti(80)
	var layer := CanvasLayer.new()
	add_child(layer)
	_full.texture = film.get_texture()
	_full.size = Vector2(1280, 720)
	_full.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer.add_child(_full)
	layer.add_child(_cuts)
	_cuts.press = -9.0
	_cuts.cuts = [[INSIDE, Vector2(640, 400), Vector2(640, 360), Color("5a2338")]]
	remove_child(room)
	_place = "town"
	town.camera.make_current()
	show_at(0.0, 0.0)


func _guest(i: int, big: float) -> Doll:
	var hats := ["cap", "straw", "hood", "", "witch", "ears", "", "cap"]
	var cloths := ["6ea3d6", "8cbf7c", "b797d6", "eeb06a", "e58f86", "7fc0b4", "f0cf7a", "a9b6d8"]
	var d := _doll({ cloth = cloths[i * 3 % 8], hat = hats[i % 8], tint = Color(cloths[(i * 3 + 4) % 8]).darkened(0.15).to_html(false), extra = "", skin = Doll.SKINS[(i * 5 + 1) % 11], head = Doll.HEADS[(i * 2 + i / 3) % 6], eyes = "round" }, big)
	_wide[d] = _add_smile(d)
	return d


func _fill_room() -> void:
	# 0番が当てた人。あとは、まわりで喜ぶ人
	var winner := _doll(WINNER, 1.1)
	_wide[winner] = _add_smile(winner)
	_folks.append(winner)
	_homes.append(room.chairs[1] + Vector3(-0.1, 0.38, 0.25))
	for one: Array in [[1.55, -3.4], [4.95, -3.6], [1.2, -2.2], [5.3, -2.3], [4.4, -1.4], [0.35, -2.9]]:
		_folks.append(_guest(_folks.size(), 1.1 if one[0] != 0.35 else 0.82))
		_homes.append(Vector3(one[0], 0, one[1]))
	for i: int in [2, 3, 4]: # ほかの台で遊ぶ人
		var d := _guest(i + 8, 1.1)
		d.position = room.chairs[i] + Vector3(0, 0.38, 0)
		_player.append(d)
	_clerk = _doll({ cloth = "3f7f74", hat = "cap", tint = "e0604c", extra = "apron", skin = "f6d9c0", head = "bear", eyes = "round" }, 1.15)
	_wide[_clerk] = _add_smile(_clerk)
	_clerk.position = room.COUNTER + Vector3(-0.25, 0.16, -0.95).rotated(Vector3.UP, deg_to_rad(62))
	_keeper = _doll({ cloth = "8f6fbe", hat = "witch", tint = "6a4a98", extra = "", skin = "f7f3ea", head = "bunny", eyes = "round" }, 1.1)
	_wide[_keeper] = _add_smile(_keeper)
	_keeper.position = room.SHELF + Vector3(-2.75, 0, 0.5).rotated(Vector3.UP, deg_to_rad(-62))


# ---- 動き ----

func _go(where: String) -> void:
	if where == _place:
		return
	remove_child(town if where == "room" else room)
	add_child(town if where == "town" else room)
	(town.camera if where == "town" else room.camera).make_current()
	_place = where


func show_at(time: float, delta: float) -> void:
	clock = time
	_go("town" if time < INSIDE else "room")
	var inside := _place == "room"
	for one in _folks + _player + ([_clerk, _keeper] as Array[Doll]):
		one.visible = inside
	for one in _watchers:
		one.visible = not inside
	for one in _medals + _twinkle:
		one.visible = false
	me.speed = 0.0
	if inside:
		_in_room(time)
	else:
		_in_town(time)
	for one in _folks + _player + _watchers + ([_clerk, _keeper, me] as Array[Doll]):
		if one.visible:
			one._process(delta * (1.35 if one == me else 1.0))
	if me.visible and _cup.visible:
		me._left.position = Vector3(0.24, 0.5, 0.3)
	# 台の中のスロット
	var play := time - SLOT
	if play >= 0.0:
		film.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		slot.show_at(play, delta)
	elif time < 0.1 or time > INSIDE and time < INSIDE + 0.1:
		film.render_target_update_mode = SubViewport.UPDATE_ONCE
	_full.visible = time > FULL
	_full.modulate.a = smoothstep(FULL, FULL + 0.2, time)
	_cuts.time = time
	_cuts.queue_redraw()


func _in_town(time: float) -> void:
	_tent.lit = clampf((time - LIGHT) / 1.35, 0.0, 1.0)
	_tent.open = go(time, PART, PART + 0.45)
	for r in 3:
		var stop: float = STOPS[r]
		var u := clampf(1.0 - (stop - time) / (stop - 1.0), 0.0, 1.0)
		var turns := 6.0 * (3 + r)
		# 筒の0番の絵（冠）で止まる。止まった瞬間に、少し行き過ぎて戻る
		_tent.reels[r] = turns * (u * 1.0) if time < stop else turns + 0.2 * exp(-(time - stop) * 13.0) * sin((time - stop) * 30.0)
	_tent.win = go(time, STOPS[2], STOPS[2] + 0.15)
	_tent.show_at(time)
	var path := [_tent.transform * Vector3(-2.2, 0, 10.5), _tent.transform * Vector3(-0.3, 0, 5.4), _tent.transform * Vector3(0, 0, 3.0)]
	var on := [_tent.transform * Vector3(0, 0, 3.0), _tent.transform * Vector3(0, 0, -1.2)]
	if time < PART:
		_walk(me, path, (time - NEAR + 0.1) / 1.5, 2.0)
	else:
		_walk(me, on, (time - PART - 0.1) / 1.0, 2.0)
	if me.speed == 0.0:
		var to := _tent.transform.basis * Vector3(0, 0, -1)
		me.way = Vector2(to.x, to.z)
	_cup.visible = false
	_cue(STOPS[2] + 0.1, "hop", func() -> void: me.play(&"hop"))
	_smile(me, time > STOPS[2])
	for i in _watchers.size():
		var to := _tent.transform * Vector3(0, 0, 0) - _watchers[i].position
		_watchers[i].way = Vector2(to.x, to.z).normalized()
		_cue(STOPS[2] + 0.05 + 0.1 * i, "see%d" % i, func() -> void: _watchers[i].play([&"cheer", &"clap", &"cheer"][i]))
		_smile(_watchers[i], time > STOPS[2])
	_burst(time, STOPS[2] + 0.05, _tent.transform * Vector3(0, 4.3, 1.3), 3.4)
	# カメラ。広場の向こうから寄る → 入口の正面
	var t := _tent.transform
	var a := go(time, -1.0, NEAR + 0.4)
	var from := (t * Vector3(-9.0, 7.6, 24.0)).lerp(t * Vector3(-5.6, 5.4, 16.5), a)
	var to := (t * Vector3(-1.5, 3.9, -1.0)).lerp(t * Vector3(0, 3.7, -1.0), a)
	if time > NEAR:
		var b := go(time, NEAR, NEAR + 0.9)
		var c := pow(clampf((time - PART + 0.1) / (INSIDE - PART + 0.1), 0.0, 1.0), 2.2)
		from = (t * Vector3(-1.9, 2.5, 13.6)).lerp(t * Vector3(-0.7, 2.0, 11.2), b).lerp(t * Vector3(0, 1.35, 3.4), c)
		to = (t * Vector3(0, 3.0, 0)).lerp(t * Vector3(0, 2.75, 0), b).lerp(t * Vector3(0, 1.3, 0), c)
	town.view(from, to, 36.0)


func _in_room(time: float) -> void:
	var win := go(time, BIG, BIG + 0.2) * (1.0 - 0.45 * go(time, MEDAL, MEDAL + 0.5))
	room.shine(time, [0.35 * go(time, SIT, SIT + 0.4), win, 0.0, 0.0, 0.0])
	_my_way(time)
	_cheer_on(time)
	_fountain(time)
	for i in _player.size():
		_player[i].way = Vector2(-1, 0).rotated(0.0) if i < 0 else _toward(_player[i].position, room.MACHINES[i + 2][0])
		_smile(_player[i], false)
		for k in 9:
			_cue(INSIDE + 0.3 * i + k * 1.9, "push%d_%d" % [i, k], func() -> void: _player[i].play(&"cast"))
	_clerk.way = _toward(_clerk.position, me.position if time < PRIZE else Vector3.ZERO)
	_cue(GIVE - 0.25, "give", func() -> void: _clerk.play(&"cast"))
	_smile(_clerk, time > GIVE - 0.4)
	_keeper.way = Vector2(-0.8, 0.5)
	_cue(PRIZE + 0.35, "keeper", func() -> void: _keeper.play(&"cheer"))
	_smile(_keeper, time > PRIZE)
	for i in room.prizes.size(): # 景品が、順に小さくはずむ
		var t := time - PRIZE - 0.25 - 0.09 * i
		room.prizes[i].scale = Vector3.ONE * (1.0 + (0.16 * exp(-t * 4.0) * sin(t * 15.0) if t > 0.0 else 0.0))
		if t > 0.0 and t < 0.5:
			_twinkle[i].visible = true
			_twinkle[i].position = room.prizes[i].position + Vector3(-0.35, 0.75, 0.35)
			_twinkle[i].rotation = Vector3(0, -0.9, t * 3.0)
			_twinkle[i].scale = Vector3.ONE * sin(t / 0.5 * PI) * 1.5
	_room_camera(time)


static func _toward(from: Vector3, to: Vector3) -> Vector2:
	return Vector2(to.x - from.x, to.z - from.z).normalized()


func _my_way(time: float) -> void:
	var seat := room.chairs[0]
	var desk := room.COUNTER + Vector3(0.95, 0, 1.25).rotated(Vector3.UP, deg_to_rad(62))
	_cup.visible = time > GIVE and time < DIVE + 0.6
	if time < MEDAL:
		_walk(me, [Vector3(0, 0, 9.4), Vector3(0, 0, 4.4), Vector3(1.9, 0, -0.9)], (time - INSIDE) / 1.7, 2.0)
		if me.speed == 0.0:
			me.way = _toward(me.position, room.MACHINES[1][0])
	elif time < PRIZE:
		_walk(me, [desk + Vector3(2.4, 0, 0.7), desk], (time - MEDAL + 0.1) / 0.6, 2.0)
		if me.speed == 0.0:
			me.way = _toward(me.position, room.COUNTER)
	elif time < GO:
		_walk(me, [Vector3(2.6, 0, 4.6), Vector3(4.7, 0, 3.6)], (time - PRIZE) / 0.6, 2.0)
		if me.speed == 0.0:
			me.way = _toward(me.position, room.SHELF)
	else:
		var foot := seat + Vector3(0, 0, 0.95)
		_walk(me, [Vector3(1.6, 0, 1.6), Vector3(0, 0, -0.9), foot + Vector3(0, -0.02, 0)], (time - GO) / (SIT - GO - 0.1), 2.0)
		var hop := clampf((time - SIT) / 0.35, 0.0, 1.0)
		me.position = me.position.lerp(seat + Vector3(0, 0.38, 0), hop) + Vector3(0, 0.55 * sin(hop * PI), 0)
		if me.speed == 0.0:
			me.way = Vector2(0, -1)
	_cue(BIG + 0.35, "wow", func() -> void: me.play(&"cheer"))
	_cue(BIG + 1.9, "clap", func() -> void: me.play(&"clap"))
	_cue(GIVE + 0.1, "got", func() -> void: me.play(&"hop"))
	_cue(PRIZE + 1.0, "want", func() -> void: me.play(&"hop"))
	_cue(SIT + 0.4, "ready", func() -> void: me.play(&"hop"))
	_smile(me, time > BIG + 0.3 and time < MEDAL or time > GIVE and time < PRIZE or time > PRIZE + 0.9 and time < GO)


## となりの台のお祭り騒ぎ
func _cheer_on(time: float) -> void:
	var at: Vector3 = room.MACHINES[1][0]
	for i in _folks.size():
		var one := _folks[i]
		var glad := time > BIG
		one.position = _homes[i]
		one.way = _toward(one.position, at if i > 0 else at + Vector3(0, 0, 0))
		if i == 0 and glad: # 当てた人は、ふり返って両手を上げる
			one.way = Vector2(-0.25, 1)
		if glad and i > 0:
			var beat := fposmod(time * 2.1 + i * 0.37, 1.0)
			one.position.y += 0.5 * (4.0 * beat * (1.0 - beat)) * [0.0, 1.0, 0.6, 1.0, 0.45, 0.9, 1.2][i]
		elif glad:
			one.position.y += 0.30 * absf(sin(time * 6.5))
		for k in 8:
			_cue(BIG + 0.05 + 0.06 * i + k * 1.25, "joy%d_%d" % [i, k], func() -> void: one.play(&"cheer" if (i + k) % 3 != 1 or i == 0 else &"clap"))
		_smile(one, glad)


## 受け皿から、メダルが噴き出す
func _fountain(time: float) -> void:
	var t := time - BIG
	var turn := deg_to_rad(room.MACHINES[1][1])
	if t < 0.0 or time > PRIZE + 0.2:
		return
	for i in _medals.size():
		var life := 1.5
		var born := fposmod(i * 0.618, 1.0) * life
		var age := t - born
		if age < 0.0:
			continue
		age = fposmod(age, life)
		var a := i * 2.399
		var out := Vector3(sin(a) * 1.5, 5.6 + 1.6 * fposmod(i * 0.37, 1.0), 1.6 + 1.1 * cos(a)).rotated(Vector3.UP, turn)
		var p: Vector3 = room.MACHINES[1][0] + Vector3(0, 0.6, 0.7).rotated(Vector3.UP, turn) + out * age - Vector3(0, 5.6 * age * age, 0)
		if p.y < 0.08:
			p.y = 0.08
		_medals[i].visible = true
		_medals[i].position = p
		_medals[i].rotation = Vector3(age * 11.0 + i, i, age * 7.0) if p.y > 0.09 else Vector3.ZERO
		_medals[i].scale = Vector3.ONE * minf(1.0, (life - age) * 5.0)
	_burst(time, BIG + 0.05, room.MACHINES[1][0] + Vector3(-0.3, 3.2, 1.3), 4.2)


func _room_camera(time: float) -> void:
	# 1つながりの場面ごとに、[秒, カメラ, 見る所, 画角]
	var shots := [
		[[INSIDE - 0.1, Vector3(0, 2.0, 13.4), Vector3(0, 2.6, -4), 44.0], [INSIDE + 1.7, Vector3(0, 4.0, 11.4), Vector3(0, 2.35, -4), 47.0], [BIG + 0.1, Vector3(0.3, 3.9, 10.9), Vector3(0.4, 2.3, -4), 46.0], [BIG + 0.9, Vector3(2.6, 2.6, 2.2), Vector3(3.2, 1.65, -4.8), 44.0], [MEDAL, Vector3(2.2, 2.3, 1.5), Vector3(3.2, 1.7, -4.8), 44.0]],
		[[MEDAL, Vector3(-1.2, 2.5, 6.0), Vector3(-6.4, 1.6, 1.9), 36.0], [PRIZE, Vector3(-2.0, 2.2, 5.2), Vector3(-6.4, 1.55, 1.8), 34.0]],
		[[PRIZE, Vector3(0.2, 2.7, 6.0), Vector3(6.5, 1.85, 1.7), 38.0], [GO, Vector3(0.9, 2.6, 5.4), Vector3(6.5, 1.9, 1.7), 37.0]],
		[[GO, Vector3(-1.9, 2.0, 3.6), Vector3(0, 2.3, -6), 42.0], [SIT + 0.1, Vector3(-0.9, 2.5, 0.9), Vector3(0, 2.6, -6), 42.0], [DIVE, Vector3(-0.7, 2.75, 0.4), Vector3(0, 2.7, -6), 41.0]]]
	var set_now: Array = shots[0] if time < MEDAL else (shots[1] if time < PRIZE else (shots[2] if time < GO else shots[3]))
	var from: Vector3 = set_now[-1][1]
	var to: Vector3 = set_now[-1][2]
	var wide: float = set_now[-1][3]
	for i in set_now.size() - 1:
		if time <= set_now[i + 1][0]:
			var u := smoothstep(set_now[i][0], set_now[i + 1][0], time)
			from = (set_now[i][1] as Vector3).lerp(set_now[i + 1][1], u)
			to = (set_now[i][2] as Vector3).lerp(set_now[i + 1][2], u)
			wide = lerpf(set_now[i][3], set_now[i + 1][3], u)
			break
	if time > DIVE: # 画面にぴったり重なるまで寄る
		var middle := room.screen.position
		var u := go(time, DIVE, FULL + 0.05)
		wide = lerpf(wide, 36.0, u)
		var last := middle + Vector3(0, 0, room.WIDE * 9.0 / 32.0 / tan(deg_to_rad(18.0)))
		from = from.lerp(last, u) + Vector3(0, 0.25 * sin(u * PI), 0)
		to = to.lerp(middle, sqrt(u))
	room.camera.fov = wide
	room.camera.position = from
	room.camera.look_at(to)
