class_name PlayTown
extends PlayPlace
## 歩ける夜の街。店の前で決定を押すと入る。人の前で押すと、ひとこと話す。
## 今入れるのは食堂だけ。ほかの店は、近づくと名前だけが出る。

## 名前のある場所。at と turn は TownTrial._make_places と同じ
const DOORS := [
	{ key = &"diner", name = "食堂", at = Vector3(-17.0, 0, 6.4), turn = 62.0, out = 1.3, high = 3.4, open = true },
	{ key = &"bakery", name = "パン屋", at = Vector3(-13.0, 0, -4.6), turn = 34.0, out = 1.8, high = 3.4, open = false },
	{ key = &"tools", name = "道具屋", at = Vector3(13.0, 0, -4.6), turn = -34.0, out = 1.8, high = 3.8, open = false },
	{ key = &"guild", name = "ギルド", at = Vector3(7.9, 0, -8.3), turn = -12.0, out = 1.4, high = 3.4, open = false },
	{ key = &"casino", name = "カジノ", at = Vector3(16.5, 0, 15.4), turn = -52.0, out = 2.0, high = 3.2, open = false },
	{ key = &"home", name = "自分の部屋", at = Vector3(-19.4, 0, 17.6), turn = 40.0, out = 1.2, high = 2.7, open = false },
	{ key = &"hole", name = "ダンジョン", at = Vector3(0, 0, 0), turn = 0.0, out = 3.9, high = 1.6, open = false }]
const LINES := [["きょうの観戦、すごかったね"], ["穴の底って、", "どこまで つづいてるんだろう"], ["焼きたてのパン、もう食べた？"], ["灯台がともってた頃は、", "船も多かったんだよ"], ["カジノの灯り、きれいだよねえ"], ["あっちの道、", "夜は暗くて こわいんだ"],
	["海を見る ベンチが", "あったらなあ"], ["ギルドの鐘、さっき鳴ってたよ"], ["きみも冒険者？", "がんばってね"], ["食堂のシチュー、", "おいしいよ"], ["歌うなら、舞台の上がいいなあ"], ["仕事のあとは、", "お風呂に入りたいよ"], ["いつか、空を飛んでみたいんだ"]]

var town: TownTrial
var _folks: Array[Doll] = []
var _ways := {}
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
	town = TownTrial.new()
	add_child(town)
	town.hero.queue_free()
	for one in town.get_children():
		if one is Doll and one != town.hero:
			_folks.append(one)
			_ways[one] = one.way
			add_smile(one)
	_make_hero()
	_mark_land()
	stand_at(&"home")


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
		card.place = DOORS[door].name + ("に入る" if DOORS[door].open else "")
		card.enter = DOORS[door].open
		card.place_at = on_screen((DOORS[door].at as Vector3) + Vector3(0, DOORS[door].high, 0) if door != 6 else me.position + Vector3(0, 2.1, 0))
	elif folk and not _said.any(func(s: Array) -> bool: return s[0] == folk):
		card.verb = "話す"
		card.enter = true
		card.place_at = on_screen(folk.position + Vector3(0, 1.75 * folk.scale.y, 0))
	if confirm():
		if door >= 0 and DOORS[door].open:
			me.way = toward(me.position, DOORS[door].at)
			sound.hit("door")
			leave.emit(DOORS[door].key)
		elif folk:
			_talk(folk)
		else:
			hop()
	_said = _said.filter(func(s: Array) -> bool: return s[0].position.distance_to(me.position) < 5.0) # 離れたら、話は終わり
	card.bubbles = show_said(delta)
	card.menu_up = 0.0
	card.help = move_toward(card.help, 1.0 if _steps < 9.0 and clock > 0.8 else 0.0, delta * 4.0)
	var far := me.position.distance_to(DOORS[4].at)
	sound.song("town", 0.75)
	sound.song("casino_far", clampf(1.0 - (far - 4.0) / 13.0, 0.0, 1.0) * 0.8)
	sound.song("diner", clampf(1.0 - (me.position.distance_to(DOORS[0].at) - 2.0) / 5.0, 0.0, 1.0) * 0.16)
	sound.song("feast", 0.0)
	_follow(delta)


func _talk(one: Doll) -> void:
	var i := _folks.find(one)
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
