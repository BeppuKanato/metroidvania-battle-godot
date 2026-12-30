class_name PlayTown
extends PlayPlace
## 歩ける夜の街。店の前で決定を押すと入る。人の前で押すと、ひとこと話す。
## 今入れるのは食堂、道具屋、穴の底のダンジョン。ほかの店は、近づくと名前だけが出る。
## 道具屋（SHOP）は、別の画面にせず、店の前へカメラが寄る（play_shop.gd）。
## 穴へ飛び込む所（LEAP）と、帰ってきて拍手で迎えられる所（BACK）も、同じ街の中で動かす。

enum { WALK_ABOUT, LEAP, BACK, SHOP }


## 名前のある場所。at と turn は TownTrial._make_places と同じ
const DOORS := [
	{ key = &"diner", name = "食堂", at = Vector3(-17.0, 0, 6.4), turn = 62.0, out = 1.3, high = 3.4, open = true },
	{ key = &"bakery", name = "パン屋", at = Vector3(-13.0, 0, -4.6), turn = 34.0, out = 1.8, high = 3.4, open = false },
	{ key = &"tools", name = "道具屋", at = Vector3(13.0, 0, -4.6), turn = -34.0, out = 1.8, high = 3.8, open = true },
	{ key = &"guild", name = "ギルド", at = Vector3(7.9, 0, -8.3), turn = -12.0, out = 1.4, high = 3.4, open = false },
	{ key = &"casino", name = "カジノ", at = Vector3(16.5, 0, 15.4), turn = -52.0, out = 2.0, high = 3.2, open = false },
	{ key = &"home", name = "自分の部屋", at = Vector3(-19.4, 0, 17.6), turn = 40.0, out = 1.2, high = 2.7, open = false },
	{ key = &"hole", name = "ダンジョン", at = Vector3(0, 0, 0), turn = 0.0, out = 3.9, high = 1.6, open = true }]
const PARTY_LINES := [["きょうも いっしょだね！"], ["つぎは 負けないよ"], ["下で会おう！"]]
const LINES := [["きょうの観戦、すごかったね"], ["穴の底って、", "どこまで つづいてるんだろう"], ["焼きたてのパン、もう食べた？"], ["灯台がともってた頃は、", "船も多かったんだよ"], ["カジノの灯り、きれいだよねえ"], ["あっちの道、", "夜は暗くて こわいんだ"],
	["海を見る ベンチが", "あったらなあ"], ["ギルドの鐘、さっき鳴ってたよ"], ["きみも冒険者？", "がんばってね"], ["食堂のシチュー、", "おいしいよ"], ["歌うなら、舞台の上がいいなあ"], ["仕事のあとは、", "お風呂に入りたいよ"], ["いつか、空を飛んでみたいんだ"]]

var town: TownTrial
var _folks: Array[Doll] = []
var _ways := {}
var state := WALK_ABOUT
var shop := PlayShop.new()
var _since := 0.0
var _party: Array[Doll] = []         ## 穴のふちで待っている、一緒に潜る3人
var _crowd: Array[Doll] = []         ## 帰りを待っていてくれた人たち
var _props := MazeProps.new()
var _ready_card := DiveCard.new()    ## 持っていく物と「飛び込む」
var _ready_up := 0.0
var _from := Vector3.ZERO
var _fired := {}
var _steps := 0.0            ## 歩いた長さ。操作の案内を消す目安
var _lift := 0.0
var _shade := 0.0
var _eye_at := Vector3.ZERO
var _look_at := Vector3.ZERO
var _fresh := true


func eye() -> Camera3D:
	return town.camera


func _ready() -> void:
	TownTrial.evening = true
	TownTrial.theater = false
	Shops.shelf_empty = true # 道具屋の品物は、手に取れるように PlayShop が並べる
	town = TownTrial.new()
	add_child(town)
	Shops.shelf_empty = false
	shop.home = town
	shop.look = HERO
	shop.place = self
	add_child(shop)
	town.hero.queue_free()
	for one in town.get_children():
		if one is Doll and one.position.distance_to(shop.keeper_at()) < 0.6: # 店番は、道具屋の人に代わる
			one.queue_free()
		elif one is Doll and one != town.hero:
			_folks.append(one)
			_ways[one] = one.way
			add_smile(one)
	_make_hero()
	for i in 3:
		var one := add_doll(PlayMaze.LOOKS[i + 1], 1.0)
		one.position = RIM[i]
		one.way = Vector2(-RIM[i].x, -RIM[i].z + 1.5).normalized()
		one.hold("sword", "std")
		_party.append(one)
		_folks.append(one)
		_ways[one] = one.way
	_mark_land()
	for i in 10: # 穴を囲む人たち。帰ってきたときだけ出る
		var a := lerpf(-0.12, 1.12, i / 9.0) * PI
		var one := add_doll({ cloth = ["f0cf7a", "7fc0b4", "e58f86", "a9b6d8", "c9a08a"][i % 5], hat = ["straw", "", "cap", "chef", "ears", "", "hood"][i % 7], tint = ["e0604c", "4a7cba", "67a066"][i % 3], extra = "apron" if i % 5 == 3 else "", skin = Doll.SKINS[(i * 5) % 12], head = Doll.HEADS[(i * 7 + 1) % 6], eyes = "smile" if i % 2 else "round" }, 0.78 if i % 4 == 2 else 1.0)
		one.position = Vector3(cos(a) * (5.2 + 0.5 * (i % 2)), 0, -sin(a) * (4.6 + 0.5 * (i % 2)) + 0.4)
		one.way = Vector2(-one.position.x, 3.0 - one.position.z)
		one.visible = false
		_crowd.append(one)
	add_child(_props)
	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	layer.add_child(_ready_card)
	_ready_card.time = 0.0
	_ready_card.lengths = DiveRun.LENGTH_NAMES
	stand_at(&"home")


const RIM := [Vector3(-3.9, 0, 2.2), Vector3(4.1, 0, 2.0), Vector3(-4.5, 0, -0.9)]


func _mark_land() -> void:
	land.height = ground
	land.limit = Rect2(-31, -44.6, 62, 73.4)
	for h: Array in TownTrial.HOUSES:
		land.house(Vector3(h[0], h[1], h[2]), h[3], h[4] + 0.3, 3.4)
	for one: Array in [[0, 5.8, 4.0], [1, 4.5, 3.6], [2, 4.9, 3.6], [3, 7.0, 4.6], [5, 2.9, 2.7]]:
		land.house(DOORS[one[0]].at, DOORS[one[0]].turn, one[1], one[2])
	land.house(Vector3(25.0, 6, -39.5), -16, 7.2, 4.6)
	for one: Array in TownTrial.TREES:
		land.circle(Vector3(one[0], one[1], one[2]), 0.35 * one[3])
		land.tall.append([Vector2(one[0], one[2]), 1.0 * one[3], one[1] + 2.7 * one[3], one[1] + 0.6])
	for one: Array in TownTrial.POTS:
		land.circle(Vector3(one[0], one[1], one[2]), 0.36)
	for one: Array in TownTrial.LAMPS:
		land.circle(Vector3(one[0], one[1], one[2]), 0.2)
	land.circle(Vector3.ZERO, 3.5)
	land.circle(Vector3(-9.6, 0, 14.6), 2.7)
	for one: Array in [[9.4, 20.8, 0.42], [8.6, 21.4, 0.42], [3.5, 20.9, 0.55]]:
		land.circle(Vector3(one[0], 0, one[1]), one[2])
	for one: Array in [[Vector3(-7.4, 0, -7.4), 28], [Vector3(8.4, 0, 10.2), -14], [Vector3(-3.0, 0, 17.6), 8]]: # 露店
		land.house(one[0] + Vector3(0, 0, 0.75).rotated(Vector3.UP, deg_to_rad(one[1])), one[1], 2.8, 1.6)
	for s: float in [-1.0, 1.0]: # 食堂の外の席
		land.circle(_local(0, Vector3(s * 1.9, 0, 2.4)), 0.95)
	land.circle(_local(4, CasinoTent.MIDDLE), 3.5) # カジノのテントと、わきの塔
	for s: float in [-1.0, 1.0]:
		land.circle(_local(4, Vector3(s * 2.35, 0, 0.1)), 0.72)
		land.circle(_local(4, Vector3(s * 4.6, 0, 3.0)), 0.16)
	land.circle(_local(4, Vector3(3.5, 0, 1.4)), 0.4)
	land.circle(Vector3(12.5, 3, -20.5), 2.6)
	for i: int in [0, 1, 3, 4]:
		land.house(Vector3(8.0 + i * 2.3, 3, -16.6), 0, 1.7, 0.6)
	land.wall(-13, -60, 13, -45.4)
	for s: float in [-1.0, 1.0]: # 高台と丘の、がけと垣根。階段の所だけ空く
		land.wall(s * 2.8, -16.2, s * 62.0, -13.9)
		land.wall(s * 3.55, -36.2, s * 62.0, -34.4)
	land.wall(-62, 22.5, 4.45, 40) # 海。桟橋だけ、先まで行ける
	land.wall(6.75, 22.5, 62, 40)
	land.circle(shop.keeper_at(), 0.36)
	land.circle(_local(2, ShopTrial.DUMMY), 0.5)
	for one in _folks:
		land.circle(one.position, 0.36 * one.scale.x)


static func ground(at: Vector2) -> float:
	var up := func(half: float, from: float, to: float, low: float, high: float) -> float:
		return lerpf(low, high, clampf((from - at.y) / (from - to), 0.0, 1.0)) if absf(at.x) < half else low
	if at.y > -16.0:
		return up.call(3.0, -11.6, -16.0, 0.0, 3.0)
	if at.y > -36.0:
		return up.call(3.7, -31.6, -36.0, 3.0, 6.0)
	return 6.0


static func _local(door: int, at: Vector3) -> Vector3:
	return DOORS[door].at + at.rotated(Vector3.UP, deg_to_rad(DOORS[door].turn))


static func front(door: int, more := 0.0) -> Vector3:
	if DOORS[door].key == &"hole":
		return Vector3(0, 0, DOORS[door].out + more)
	return _local(door, Vector3(0, 0, DOORS[door].out + more))


## 店の前に、外を向いて立つ
func stand_at(key: StringName) -> void:
	for i in DOORS.size():
		if DOORS[i].key == key:
			var at := front(i, 0.25)
			me.position = at
			var out := at - (DOORS[i].at as Vector3)
			me.way = Vector2(out.x, out.z).normalized()
	_fresh = true


func _nearest_door() -> int:
	var best := -1
	var least := 1.9
	for i in DOORS.size():
		var d := me.position.distance_to(front(i))
		if DOORS[i].key == &"hole": # 穴は、ふちのどこからでも
			d = maxf(0.0, Vector2(me.position.x, me.position.z).length() - 4.0) + (0.0 if me.position.y < 1.0 else 9.0) + 0.7
		if d < least:
			least = d
			best = i
	return best


func _nearest_folk() -> Doll:
	var best: Doll = null
	var least := 1.55
	for one in _folks:
		var d := one.position.distance_to(me.position)
		if d < least:
			least = d
			best = one
	return best


func tick(delta: float) -> void:
	_props.begin()
	if state == WALK_ABOUT:
		_walk_about(delta)
	else:
		clock += delta
		_since += delta
		card.verb = ""
		card.place = ""
		card.enter = false
		card.bubbles = []
		card.menu_up = 0.0
		card.help = 0.0
		if state == LEAP:
			_leap(delta)
		elif state == SHOP:
			_shopping(delta)
		else:
			_back(delta)
	for one in _party:
		one._process(delta)
	_props.tick(delta)
	_props.finish()
	_ready_card.position.x = (_ready_card.get_viewport_rect().size.x - 1280.0) / 2.0
	_ready_card.arm = StringName(PlayState.arm.get_slice("_", 0))
	_ready_card.arm_name = ShopTrial.TEXT[PlayState.arm][0]
	_ready_card.skills.assign(PlayState.skills)
	_ready_card.time = DiveTrial.WALK - 0.1 + 0.4 * _ready_up
	_ready_card.key = Buttons.label(&"jump")
	_ready_card.length_key = Buttons.label(&"melee")
	_ready_card.length = PlayState.length
	_ready_card.queue_redraw()


func _once(name: String) -> bool:
	if _fired.has(name):
		return false
	_fired[name] = true
	return true


# ---- 道具屋 ----

func _go_shopping() -> void:
	state = SHOP
	_since = 0.0
	_said.clear()
	me.visible = false # 店の前では、試しに武器を振る方の体を使う
	shop.open_up(me.position, _eye_at, _look_at)


func _shopping(delta: float) -> void:
	_ready_up = 0.0
	sound.song("town", 0.5)
	sound.song("casino_far", 0.0)
	sound.song("diner", 0.0)
	if shop.tick(delta):
		return
	state = WALK_ABOUT # 店を出る。立っている所から、そのまま歩き出す
	me.position = shop.stand()
	me.way = shop.way()
	me.speed = 0.0
	me.visible = true
	_eye_at = shop.eye_at
	_look_at = shop.look_at_now


# ---- 穴へ飛び込む ----

func _jump_in() -> void:
	state = LEAP
	_since = 0.0
	_fired.clear()
	_said.clear()
	_from = me.position
	me.speed = 0.0
	me.play(&"dive")
	sound.hit("ok")
	PlayState.dives += 1


func _leap(delta: float) -> void:
	_ready_up = move_toward(_ready_up, 0.0, delta * 6.0)
	var all: Array[Doll] = [me]
	all.append_array(_party)
	for i in 4:
		var one := all[i]
		var stand: Vector3 = _from if i == 0 else RIM[i - 1]
		one.way = Vector2(-stand.x, -stand.z).normalized()
		var t: float = _since - 0.28 - [0.0, 0.10, 0.17, 0.25][i]
		if _since > [0.0, 0.10, 0.17, 0.25][i] and _once("dive%d" % i):
			one.play(&"dive")
		if t > 0.0:
			if _once("go%d" % i):
				sound.hit("jump", 1.0 + 0.06 * i, 0.8 if i == 0 else 0.35)
			one.position = stand.lerp(Vector3(stand.x * 0.32, 0, stand.z * 0.32), minf(t / 0.5, 1.0))
			one.position.y = 6.2 * t - 15.0 * t * t
			one.airborne = true
			one.rise = 6.2 - 30.0 * t
	me._process(delta)
	var a := smoothstep(0.1, 1.15, _since)
	var eye_at := _eye_at.lerp(Vector3(0, 7.4, 3.0), smoothstep(0.0, 0.62, a)).lerp(Vector3(0, 1.2, 0.5), smoothstep(0.5, 1.0, a))
	town.view(eye_at, _look_at.lerp(Vector3(0, -7.0, 0), smoothstep(0.0, 0.7, a)), lerpf(36.0, 46.0, a))
	if _since > 0.82 and _once("leave"):
		sound.hit("fallin")
		leave.emit(&"maze")


# ---- 帰ってきた ----

const LAND := [Vector3(0.3, 0, 5.4), Vector3(-2.7, 0, 4.3), Vector3(3.1, 0, 4.0), Vector3(4.6, 0, 1.4)]


func come_back() -> void:
	state = BACK
	_since = 0.0
	_fired.clear()
	_said.clear()
	for one in _folks:
		one.visible = one in _party or Vector2(one.position.x, one.position.z).length() > 8.6
	for one in _crowd:
		one.visible = true
	for one in _party + ([me] as Array[Doll]):
		one.hold("sack")
	_back(0.0)


func _back(delta: float) -> void:
	var t := _since
	var all: Array[Doll] = [me]
	all.append_array(_party)
	for i in 4:
		var one := all[i]
		var late: float = t - 0.15 - [0.0, 0.18, 0.30, 0.42][i]
		var go := clampf(late / 1.15, 0.0, 1.0)
		var to: Vector3 = LAND[i]
		one.visible = late > 0.0
		one.position = Vector3(to.x * (0.12 + 0.88 * go), lerpf(-4.0, 0.0, go) + 7.6 * sin(go * PI * 0.94 + 0.06 * PI * go) * (1.0 if i == 0 else 0.82), to.z * go)
		one.speed = 0.0
		one.airborne = go < 1.0
		one.rise = 6.0 if go < 0.45 else -6.0
		one.way = Vector2(0.15 if i == 0 else -to.x * 0.12, 1)
		if go > 0.0 and go < 1.0:
			_props.show_one("bubble", one.position + Vector3(0, 0.75, 0), Vector3.ONE * 1.12)
		if go >= 1.0 and _once("land%d" % i):
			_props.ring("gold", one.position + Vector3(0, 0.75, 0), 2.0, 0.25)
			_props.dust(one.position, 0.8, 9)
			sound.hit("land", 1.0 + 0.05 * i, 0.8 if i == 0 else 0.4)
		if t > 1.95 + 0.12 * i and _once("cheer%d" % i):
			one.play(&"cheer")
	me._process(delta)
	for i in _crowd.size():
		for k in 3:
			if t > 1.05 + 0.92 * k + 0.05 * (i % 4) and _once("clap%d_%d" % [i, k]):
				_crowd[i].play(&"cheer" if i % 4 == 2 and k < 2 else &"clap")
		_crowd[i]._process(delta)
	if t > 0.1 and _once("bell"):
		sound.hit("bell")
	if t > 1.0 and _once("claps"):
		sound.hit("claps")
		sound.hit("joy", 1.0, 0.35)
	for k in 3:
		if t > 0.35 + 0.8 * k and _once("ring%d" % k): # 鐘の音の輪
			_props.ring("gold", Vector3(8.2, 8.1, -9.8), 3.6, 0.9)
	if t > 1.25 and _once("party"):
		_props.party(Vector3(0.3, 1.0, 3.0), 70, 8.5)
	var near := smoothstep(1.5, 3.9, t)
	town.view(Vector3(1.2, 4.8, 17.0).lerp(Vector3(0.7, 3.5, 13.6), near), Vector3(2.0, 2.75, 0.0).lerp(Vector3(0.7, 1.75, 1.0), near), 37.0)
	sound.song("town", 0.6)
	if (t > 4.3 or t > 1.6 and confirm()) and _once("leave"):
		leave.emit(&"guild")


## 換金が終わって、ギルドの前から歩き出す
func settle_down() -> void:
	state = WALK_ABOUT
	_ready_up = 0.0
	for one in _folks:
		one.visible = true
	for one in _crowd:
		one.visible = false
	for i in 3:
		_party[i].position = RIM[i]
		_party[i].way = _ways[_party[i]]
		_party[i].airborne = false
		_party[i].hold("sword", "std")
	me.hold("")
	me.airborne = false


# ---- 歩く ----

func _walk_about(delta: float) -> void:
	clock += delta
	var from := me.position
	walk(delta)
	_steps += from.distance_to(me.position)
	var door := _nearest_door()
	var folk := _nearest_folk()
	if folk and door >= 0 and not DOORS[door].open:
		door = -1
	for one in _folks: # 近づくと、こちらを向く
		var near := one.position.distance_to(me.position) < 2.1
		one.way = toward(one.position, me.position) if near else _ways[one]
		smile(one, near and _said.any(func(s: Array) -> bool: return s[0] == one))
	card.verb = ""
	card.place = ""
	card.enter = false
	if door >= 0:
		card.place = DOORS[door].name + ("を見る" if DOORS[door].key == &"tools" else "に入る" if DOORS[door].open else "")
		if DOORS[door].key == &"hole": # 名前の代わりに、持っていく物の紙が出る
			card.place = ""
		card.enter = DOORS[door].open
		card.place_at = on_screen((DOORS[door].at as Vector3) + Vector3(0, DOORS[door].high, 0) if door != 6 else me.position + Vector3(0, 2.1, 0))
	elif folk and not _said.any(func(s: Array) -> bool: return s[0] == folk):
		card.verb = "話す"
		card.enter = true
		card.place_at = on_screen(folk.position + Vector3(0, 1.75 * folk.scale.y, 0))
	if door >= 0 and DOORS[door].key == &"hole" and not busy and Input.is_action_just_pressed(&"melee"): # 探索の長さを替える
		PlayState.length = (PlayState.length + 1) % DiveRun.LENGTHS.size()
		sound.hit("move")
	if confirm():
		if door >= 0 and DOORS[door].open:
			me.way = toward(me.position, DOORS[door].at)
			if DOORS[door].key == &"hole":
				_jump_in()
				return
			if DOORS[door].key == &"tools":
				sound.hit("ok")
				_go_shopping()
				return
			sound.hit("door")
			leave.emit(DOORS[door].key)
		elif folk:
			_talk(folk)
		else:
			hop()
	_ready_up = move_toward(_ready_up, 1.0 if door >= 0 and DOORS[door].key == &"hole" and not busy else 0.0, delta * 5.0)
	_said = _said.filter(func(s: Array) -> bool: return s[0].position.distance_to(me.position) < 5.0) # 離れたら、話は終わり
	card.bubbles = show_said(delta)
	card.menu_up = 0.0
	card.help = move_toward(card.help, 1.0 if _steps < 9.0 and clock > 0.8 and _ready_up == 0.0 else 0.0, delta * 4.0)
	var far := me.position.distance_to(DOORS[4].at)
	sound.song("town", 0.75)
	sound.song("casino_far", clampf(1.0 - (far - 4.0) / 13.0, 0.0, 1.0) * 0.8)
	sound.song("diner", clampf(1.0 - (me.position.distance_to(DOORS[0].at) - 2.0) / 5.0, 0.0, 1.0) * 0.16)
	for other: String in ["feast", "dungeon", "hurry"]:
		sound.song(other, 0.0)
	_follow(delta)


func _talk(one: Doll) -> void:
	var i := _folks.find(one)
	if one in _party:
		say(one, PARTY_LINES[_party.find(one)])
		me.way = toward(me.position, one.position)
		return
	if PlayState.dives > 0 and PlayState.seen != PlayState.dives and i % 3 == 0 and not PlayState.haul.is_empty(): # ダンジョンの観戦は、街じゅうが見ている
		PlayState.seen = PlayState.dives
		say(one, ["さっきの、見てたよ！", "いちばんだったね！" if PlayState.haul.place == 1 else "つぎは きっと勝てるよ"], 3.2)
		one.play(&"hop")
		me.way = toward(me.position, one.position)
		return
	if PlayState.treats > 0 and i % 4 == 1 and not PlayState.thanked.has(i): # うわさは、街にも広がる
		PlayState.thanked[i] = true
		say(one, ["食堂でごちそうしたんだって？", "いいなあ、よんでよ！"], 3.2)
		one.play(&"hop")
	else:
		say(one, LINES[(i * 5 + int(_steps) / 40) % LINES.size()])
	me.way = toward(me.position, one.position)


## 少し上の後ろから、なめらかに追う。建物の陰に入ったら、上から見る
func _follow(delta: float) -> void:
	var at := me.position * Vector3(1, 0, 1) + Vector3(0, float(land.height.call(Vector2(me.position.x, me.position.z))), 0)
	var low := at + Vector3(0, 5.3, 9.2)
	var shade := land.hidden(Vector2(at.x, at.z), at.y, low)
	_shade = clampf(_shade + (delta * 5.0 if shade else -delta * 1.6), 0.0, 1.0) # 通りすぎるだけの木では動かさない
	if _fresh:
		_shade = float(shade)
		_lift = _shade
	_lift = move_toward(_lift, 1.0 if _shade >= 1.0 or _shade > 0.0 and _lift > 0.5 else 0.0, delta * 2.0)
	var u := smoothstep(0.0, 1.0, _lift)
	var want := at + Vector3(0, lerpf(5.3, 9.2, u), lerpf(9.2, 6.2, u))
	var to := at + Vector3(me.way.x * 0.8 * me.speed, lerpf(1.25, 0.6, u), -0.9)
	if _fresh:
		_eye_at = want
		_look_at = to
		_fresh = false
	_eye_at = _eye_at.lerp(want, 1.0 - exp(-7.0 * delta))
	_look_at = _look_at.lerp(to, 1.0 - exp(-7.0 * delta))
	town.view(_eye_at, _look_at, 36.0)
