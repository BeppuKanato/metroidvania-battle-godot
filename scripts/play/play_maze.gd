class_name PlayMaze
extends PlayPlace
## 操作して潜るダンジョン。縦穴を落ちる →（探索 → 試合 → 買い物）を3回 → 光に包まれて上がる。3回目は買い物なし。
## 試合は、乱闘と王冠が客席のある闘技場（ArenaStage）、旗取りが色の違う別の迷宮。
## 中身の計算は DiveRun（1秒に60回）、ここは、それを立体と音にする係。画面が60回より速くても遅くてもなめらかに見えるよう、間をつなぐ。

enum { SHAFT, DROP, ROAM, RISE, FIGHT, RESULT, SHOP }

const LOOKS := [
	{ cloth = "eee0c4", hat = "cap", tint = "e0604c", extra = "scarf", skin = "f7f3ea", head = "round", eyes = "tall" },
	{ cloth = "e58f86", hat = "cap", tint = "e0503c", extra = "scarf", skin = "f3d274", head = "bear", eyes = "round" },
	{ cloth = "6ea3d6", hat = "witch", tint = "3f78c4", extra = "", skin = "f6d9c0", head = "bunny", eyes = "round" },
	{ cloth = "8cbf7c", hat = "hood", tint = "67a066", extra = "", skin = "f2a0b4", head = "drop", eyes = "smile" }]
const BIG := 1.4             ## 人の見た目の大きさ。当たる大きさは変わらない
const SHOP_TIME := 15.0
const FAST := 1.6            ## 動きの表を、この倍の速さで進める
const FAR := 31.6            ## カメラの遠さ。横28マスが映る
const ACTS := { &"melee": &"h0", &"magic1": &"h1", &"magic2": &"h2", &"throw2": &"h4", &"hook": &"hook", &"dash": &"dash" }
const ARM_ICONS := { &"sword": &"combo", &"mallet": &"hammer", &"bow": &"bow" }
const TINTS := { "attack": "ff8a4a", "move": "9a7ae0", "hold": "5fc0d8", "guard": "5fb0e8", "help": "7fce74" }

var loom := MazeLoom.new()
var run: DiveRun
var hud := ArenaHud.new()
var arena := ArenaStage.new()
var props := MazeProps.new()
var state := SHAFT
var paused := false
var _since := 0.0
var _next := &"land"         ## 幕が閉じたら行く所。land=本物の迷宮 match=試合 explore=つぎの探索
var _match := &""            ## 今の試合のルール。探索中は空
var _rise_at: Array = []     ## 上がり始めた場所と、その時立っていたか [Vector2, bool]
var _roar := 0.0             ## 歓声が続けて鳴りすぎないように
var _env: Environment
var _front: DirectionalLight3D
var _camera := Camera3D.new()
var _air := Node3D.new()     ## 明かりと空気。縦穴の間は、縦穴の方の空気と重ならないように外す
var _layer := CanvasLayer.new()
var _shaft: DiveTrial
var _dolls: Array[Doll] = []
var _beasts := {}            ## 敵 → 立体
var _before := {}            ## 1つ前のコマの場所
var _acc := 0.0
var _want := &""
var _jump := false
var _eye_at := Vector3.ZERO
var _kick := 0.0
var _close := 0.0
var _hurt_at := {}
var _pace_left := {}
var _was_air := {}
var _loot: Array[Dictionary] = []    ## 取って、左下へ飛んでいる宝 { age, at, first }
var _coins: Array[Dictionary] = []   ## 飛んでいるコイン { from, t, value }
var _pop := {}
var _ready_at := {}          ## スキル → 使えるようになった時刻
var _event_age := 0.0
var _rays := 0.0
var _saw_help := false
var _armed := {}             ## 人の番号 → 手に持たせた武器


func eye() -> Camera3D:
	return _shaft._camera if _shaft else _camera


## 裏で、次に潜る迷宮を組み始める。number を決めると、いつも同じ迷宮と置き場所になる（検査と撮影用）
func prepare(number := randi() % 100000) -> void:
	loom.close()
	loom.queue_free()
	run = null
	hud.run = null
	loom = MazeLoom.new()
	add_child(loom)
	loom.start(number, [&"fire", &"shield"])


func _ready() -> void:
	add_child(loom)
	add_child(props)
	_make_air()
	for i in 4:
		var one := add_doll(LOOKS[i], BIG)
		_dolls.append(one)
	me = _dolls[0]
	add_child(arena)
	arena.visible = false
	_layer.layer = 0
	add_child(_layer)
	_layer.add_child(hud)
	hud.looks = LOOKS
	hud.rise = 0.0
	land.height = func(_at: Vector2) -> float: return 0.0


func _make_air() -> void:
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
	_env = e
	var world := WorldEnvironment.new()
	world.environment = e
	_air.add_child(world)
	var front := DirectionalLight3D.new()
	front.rotation_degrees = Vector3(-48, -26, 0)
	front.light_color = Color("fff0e4")
	front.light_energy = 0.75
	front.shadow_enabled = true
	front.shadow_blur = 1.5
	front.directional_shadow_max_distance = 75.0
	_front = front
	_air.add_child(front)
	_camera.fov = 28.0
	_air.add_child(_camera)
	add_child(_air)


func _go(to: int) -> void:
	state = to
	_since = 0.0


## 縦穴の始まりから
func come_in() -> void:
	paused = false
	_said.clear()
	for list: Dictionary in [_before, _hurt_at, _pace_left, _was_air, _pop, _ready_at]:
		list.clear()
	for one: Node3D in _beasts.values():
		one.queue_free()
	_beasts.clear()
	_loot.clear()
	_coins.clear()
	_want = &""
	_jump = false
	_acc = 0.0
	hud.rise = 0.0
	hud.shout_age = -1.0
	hud.dark = 0.0
	hud.hp = 1.0
	hud.hp_lag = 1.0
	hud.map = 0.0
	hud.event = {}
	hud.visible = false
	hud.result_age = -1.0
	hud.shop = 0.0
	hud.intro = -1.0
	_next = &"land"
	_set_place(&"")
	remove_child(_air)
	_shaft = DiveTrial.new()
	_shaft.only_deep = true
	_shaft.party = [LOOKS[1], LOOKS[2], LOOKS[0], LOOKS[3]]
	_shaft.tool = Array(PlayState.arm.split("_"))
	_shaft.set_process(false)
	_shaft.set_process_unhandled_input(false)
	add_child(_shaft)
	_shaft.position = Vector3(0, 0, 400) # 迷宮と重ならない所
	for one in _dolls:
		one.visible = false
	_go(SHAFT)
	eye().make_current()


## 今いる所に合わせて、闘技場・明かり・人の大きさ・表示を替える。rule が空なら探索
func _set_place(rule: StringName) -> void:
	_match = rule
	hud.rule = rule
	arena.visible = rule in [&"brawl", &"crown"]
	for one: Node3D in _beasts.values():
		one.visible = false
	_env.background_color = Color("241c40") if arena.visible else Color("0e2236") if rule == &"flags" else Color("1d1836")
	_env.ambient_light_color = Color("b8a8dc") if arena.visible else Color("8fd0d0") if rule == &"flags" else Color("b0a4da")
	_env.fog_enabled = arena.visible
	_env.fog_mode = Environment.FOG_MODE_DEPTH
	_env.fog_light_color = Color("4a3a7a")
	_env.fog_density = 0.16
	_env.fog_depth_begin = 62.0
	_env.fog_depth_end = 100.0
	_front.rotation_degrees = Vector3(-42, -22, 0) if arena.visible else Vector3(-48, -26, 0)
	_front.light_energy = 0.62 if arena.visible else 0.75
	_front.directional_shadow_max_distance = 110.0 if arena.visible else 75.0


## 幕が閉じている間に、つぎの場面へ
func next() -> void:
	if _next == &"match":
		_begin_match()
		return
	if _next == &"explore":
		_begin_explore()
		return
	_shaft.free()
	_shaft = null
	add_child(_air)
	run = loom.run
	run.set_minutes(DiveRun.LENGTHS[PlayState.length])
	run.set_kit(PlayState.arm, PlayState.skills)
	for i in 4:
		_arm_doll(i)
	hud.run = run
	hud.visible = true
	_camera.make_current()
	_begin()
	_go(DROP)


## 場所が変わった直後の、そろえ直し
func _begin() -> void:
	run.events.clear()
	_acc = 0.0
	_want = &""
	_jump = false
	_was_air.clear()
	_sweeps.clear()
	_bolts.clear()
	_loot.clear()
	_coins.clear()
	_before.clear()
	for b in run.bodies:
		_before[b] = b.pos
	for i in 4:
		_dolls[i].rest()
		_dolls[i].rotation = Vector3.ZERO
	hud.result_age = -1.0
	hud.shop = 0.0
	hud.shout_age = -1.0
	hud.next_rule = run.next_rule()
	_eye_at = _goal()
	me.position = _foot(run.me.pos)
	_follow(0.0)


## 手に持つ武器を、計算の方と合わせる。途中で拾って替わることもある
func _arm_doll(i: int) -> void:
	var g := run.players[i].gear
	var id := "%s_%s" % [g.type, str(g.variant).trim_prefix("arm_")]
	if _armed.get(i, "") != id:
		_armed[i] = id
		_dolls[i].hold(g.type, str(g.variant).trim_prefix("arm_"))


func _begin_match() -> void:
	_set_place(run.rule)
	_begin()
	for i in 4:
		_dolls[i].scale = Vector3.ONE * _big()
	hud.rise = 1.0
	hud.intro = 0.0
	arena.cheer = 0.9
	sound.hit("whistle")
	_go(FIGHT)


func _begin_explore() -> void:
	run.next_round()
	_set_place(&"")
	_begin()
	_go(DROP)


func _big() -> float:
	return 1.75 if arena.visible else BIG

func focus() -> Vector3:
	return _shaft._dolls[DiveTrial.MINE].global_position + Vector3(0, 0.8, 0) if _shaft else me.position + Vector3(0, 1.0, 0)


func tick(delta: float) -> void:
	clock += delta
	_since += delta
	card.verb = ""
	card.place = ""
	card.enter = false
	card.menu_up = 0.0
	card.bubbles = []
	if state == SHAFT:
		_fall()
		return
	if Input.is_action_just_pressed(&"pause") and state in [ROAM, FIGHT] and not busy:
		paused = not paused
		sound.hit("ok")
	_help(delta)
	if paused:
		return
	loom.tick(Vector2(_eye_at.x, -_eye_at.y), -1 if arena.visible else 1 if _match == &"flags" else 0)
	if arena.visible:
		arena.tick(delta)
	_roar = maxf(0.0, _roar - delta)
	props.begin()
	match state:
		DROP: _drop()
		ROAM, FIGHT: _run(delta)
		RISE: _rise(delta)
		RESULT: _result(delta)
		SHOP: _shop(delta)
	var part := clampf(_acc / Mover.STEP, 0.0, 1.0)
	for i in 4:
		_move_doll(run.players[i], _dolls[i], part, delta)
	if _match == &"" and state != SHOP:
		_move_beasts(part, delta)
		_things()
	else:
		_match_things()
	_shots(part)
	props.tick(delta)
	props.finish()
	_follow(delta)
	_fill(delta)


func _help(delta: float) -> void:
	var text := ""
	if paused:
		text = "ひとやすみ中　%sで もどる" % Buttons.label(&"pause")
	else:
		var move := "矢印キーで走る" if not Buttons.using_pad else "スティックで走る"
		text = "%s　%s 跳ぶ　%s 攻撃　%s・%s スキル　%s ダッシュ　%s 鎖　%s 地図" % [move, Buttons.label(&"jump"), Buttons.label(&"melee"), Buttons.label(&"magic1"), Buttons.label(&"magic2"), Buttons.label(&"dash"), Buttons.label(&"hook"), Buttons.label(&"map")]
	card.help_text = text
	card.help_y = 548.0 # 宝の数やスキルと重ならない高さ
	var show := paused or state == DROP or state == ROAM and run.round_now == 1 and _since < (14.0 if PlayState.dives <= 1 else 5.0)
	if hud.map > 0.0: # 地図の上には重ねない
		card.help = 0.0
		return
	card.help = move_toward(card.help, 1.0 if show else 0.0, delta * 4.0)


# ---- 縦穴 ----

func _fall() -> void:
	card.help = 0.0
	var t := _since
	if confirm() and t > 0.3 and loom.ready_near:
		t = 99.0
	var gone := DiveTrial.depth(t) > DiveTrial.SPLIT + 4.0
	if gone and not loom.ready_near: # 迷宮がまだ組み終わっていなければ、もう少し落ち続ける
		_since -= 0.25
		t = _since
	_shaft.show_at(DiveTrial.DARK + minf(t, DiveTrial.landing() - 0.1), get_process_delta_time())
	sound.only("dungeon", 0.35)
	if gone and loom.ready_near and not busy:
		leave.emit(&"next")


# ---- 着地 ----

func _drop() -> void:
	const FALL := 0.55
	var b := run.me
	var high := 1
	while high < 12 and not run.world.is_solid(floori(b.x), floori(b.y) - high):
		high += 1
	var foot := _foot(b.pos)
	var t := _since - 0.25
	var u := clampf(t / FALL, 0.0, 1.0)
	me.visible = true
	me.position = foot + Vector3(0, (high - 1.6) * (1.0 - u * u), 0)
	me.airborne = u < 1.0
	me.rise = -16.0
	me.way = Vector2(b.face, 0.6)
	me.speed = 0.0
	props.show_one("beam", foot + Vector3(0, high - 0.4, -0.4), Vector3(1.1, -(high - 0.4), 1.1))
	if u >= 1.0 and not _was_air.has("landed"):
		_was_air["landed"] = true
		props.dust(foot, 1.5, 13)
		sound.hit("land", 0.9)
		_kick = 0.4
	hud.rise = clampf((_since - 0.6) / 0.5, 0.0, 1.0)
	hud.shout = "はじめ！"
	if t > FALL + 0.1 and hud.shout_age < 0.0:
		hud.shout_age = 0.0
		sound.hit("start")
	if t > FALL + 0.55:
		_was_air.clear()
		_go(ROAM)


static func _foot(at: Vector2) -> Vector3:
	return Vector3(at.x, -(at.y + Mover.HALF_H), 0.7)


# ---- 探索 ----

func _run(delta: float) -> void:
	if busy and state == FIGHT: # 幕が開ききるまで、始めない
		return
	if hud.intro >= 0.0:
		hud.intro = hud.intro + delta if hud.intro < 1.8 else -1.0
	if not busy:
		for action: StringName in ACTS:
			if Input.is_action_just_pressed(action):
				_want = ACTS[action]
		if Input.is_action_just_pressed(&"jump"):
			_jump = true
	_acc = minf(_acc + delta, 0.1)
	while _acc >= Mover.STEP and state in [ROAM, FIGHT]:
		_acc -= Mover.STEP
		var held := run.stop > 0
		for b in run.bodies:
			_before[b] = b.pos
		run.tick(_keys())
		_want = &""
		if not held: # 手応えで止まっている間に押したジャンプは、次のコマへ回す
			_jump = false
		for e in run.events:
			_show(e)
		run.events.clear()
		_time_sounds()
	sound.only("match" if _match != &"" else "hurry" if run.left <= 1800 else "dungeon", 0.35 if hud.map > 0.5 else 0.7)


func _keys() -> Mover.Keys:
	var k := Mover.Keys.new()
	var b := run.me
	k.skill = _want
	k.dir = int(signf(Input.get_axis(&"left", &"right"))) if not busy else 0
	k.down = Input.is_action_pressed(&"down")
	var climbs := b.crawling or run.maze.tile[run.maze.cell_at(b.x, b.y)] == Maze.Tile.VINE
	k.jump = Input.is_action_pressed(&"jump") or climbs and Input.is_action_pressed(&"up")
	k.pressed = _jump
	return k


func _time_sounds() -> void:
	if run.phase == Match.Phase.READY:
		return
	if run.left == 1800:
		sound.hit("low_time")
	elif run.left <= 600 and run.left > 0 and run.left % 60 == 0:
		sound.hit("tick")
	if _match == &"" and run.frame % 70 == 0 and run.me.hp > 0.0: # まだ見つけていない宝が近いと、ありそうな方へ金の粒が流れる
		for t in run.treasures:
			var way := Vector2(t.x, t.y) - run.me.pos
			if t.at == Hunt.At.FLOOR and not run.knows(run.me, t) and way.length() < 15.0:
				sound.hit("treasure_near", 1.0, 0.7 - way.length() / 30.0)
				for i in 5:
					props._bits.append({ kind = "star", at = _foot(run.me.pos) + Vector3(way.normalized().x, -way.normalized().y, 0) * (1.5 + 0.5 * i) + Vector3(0, 0.9, 0.5), go = Vector3(way.normalized().x, -way.normalized().y, 0) * 5.0, age = -0.05 * i, long = 0.6, big = 0.7, spin = 0.0, fall = 0.0 })
				return


func _at(b: Fighter, part: float) -> Vector2:
	var from: Vector2 = _before.get(b, b.pos)
	return b.pos if from.distance_to(b.pos) > 3.0 else from.lerp(b.pos, part)


func _near(at: Vector2) -> bool:
	if arena.visible:
		return true
	return absf(at.x - _eye_at.x) < 21.0 and absf(-at.y - _eye_at.y) < 15.0


func _move_doll(b: Fighter, one: Doll, part: float, delta: float) -> void:
	if state == DROP:
		if one == me:
			one._process(delta * FAST)
		return
	if state == RISE or state == SHOP: # _rise が動かす
		return
	one.visible = b.hp > 0.0 and _near(b.pos)
	if not one.visible:
		return
	_arm_doll(b.id)
	one.position = _foot(_at(b, part))
	one.way = Vector2(0, -1) if b.on_vine else Vector2(b.face, 0.45)
	var runs := absf(b.vx) > 1.0
	one.speed = 2.0 if runs and b.on_ground else 0.0
	one.airborne = not b.on_ground and not b.on_vine and not b.crawling
	one.rise = -b.vy
	if b.act == &"" and one.move != &"" and (one.move != &"hurt" and runs or one.move == &"hurt" and b.stun <= 0 and one.move_time > 0.3): # 動きの残りを切り上げて、走る姿勢へ
		one.rest()
	var big := _big() * (0.55 if b.crawling else 1.0) * (1.45 if b.giant > 0 else 1.0)
	var now := lerpf(one.scale.y, big, 1.0 - exp(-delta * 16.0))
	one.scale = Vector3(now * (1.22 if b.act == &"dash" else 1.0), now, now)
	one._process(delta * FAST)
	if b == run.me:
		smile(one, _rays > 0.0)
	# 足もとと、体のまわりの効果
	var foot := one.position
	if one.speed > 0.0:
		_pace_left[b] = _pace_left.get(b, 0.0) - delta
		if _pace_left[b] <= 0.0:
			_pace_left[b] = 0.17
			props._bits.append({ kind = "puff", at = foot + Vector3(-b.face * 0.5, 0.12, 0.3), go = Vector3(0, 1.2, 0), age = 0.0, long = 0.3, big = 1.0, spin = 0.0, fall = 0.0 })
			sound.hit("step", randf_range(0.95, 1.15), 0.35 * (1.0 if b == run.me else 0.4 * _loud(b.pos)))
	if _was_air.get(b, false) and b.on_ground:
		props.dust(foot, 0.6, 7)
		if b == run.me:
			sound.hit("land", 1.0, 0.5)
	if not _was_air.get(b, false) and one.airborne and b.vy < -10.0 and b == run.me:
		sound.hit("jump", 1.0, 0.6)
	_was_air[b] = one.airborne
	var core := foot + Vector3(0, 0.64 * now, 0)
	if b.act == &"dash" or b.wind > 0 and runs:
		for i in 5:
			var long := 2.0 + 3.5 * fposmod(i * 0.618, 1.0)
			props.show_one("line", foot + Vector3(-b.face * (0.6 + long / 2.0), 0.2 + 1.7 * fposmod(i * 0.377, 1.0), 0.2 - 0.4 * (i % 2)), Vector3(long, 1, 1))
	if b.armor > 0:
		props.show_one("shell", core, Vector3.ONE * (1.9 + 0.06 * sin(clock * 20.0)))
		var lamp := props.show_one("lamp", core + Vector3(0, 0.6, 2.2))
		(lamp.get_child(0) as OmniLight3D).light_energy = 1.4
	if b.shield > 0.0:
		props.show_one("guard", core, Vector3.ONE * (1.35 + 0.04 * sin(clock * 9.0)))
	if b.burn > 0 and int(clock * 20.0) % 3 == 0:
		props._bits.append({ kind = "fire_bit", at = core + Vector3(randf_range(-0.5, 0.5), randf_range(-0.6, 0.4), 0.5), go = Vector3(0, 3, 0), age = 0.0, long = 0.3, big = 0.7, spin = PI / 2.0, fall = 0.0 })
	if b.slow > 0 or b.frost > 0:
		for i in 3:
			props.show_one("ice_bit", core + Vector3(cos(clock * 2.0 + i * 2.1) * 0.8, 0.5 * sin(clock * 3.0 + i), 0.5), Vector3.ONE * 0.8, Vector3(0, 0, clock + i))
	if b.stun > 14:
		for i in 3:
			props.show_one("star", core + Vector3(cos(clock * 6.0 + i * 2.1) * 0.6, 1.1, 0.4), Vector3.ONE * 0.6)
	if b.act == &"hook":
		var to := Vector3(b.hook_end.x, -b.hook_end.y, 0.3) if b.hook_body == null else _foot(b.hook_body.pos) + Vector3(0, 0.8, 0)
		var way := to - core
		props.show_one("chain", (to + core) / 2.0, Vector3(maxf(0.1, way.length()), 1, 1), Vector3(0, 0, atan2(way.y, way.x)))


func _move_beasts(part: float, delta: float) -> void:
	for b in run.mobs:
		if b.hp > 0.0 and _near(b.pos) and not _beasts.has(b):
			var one: Node3D
			if b.is_big():
				one = Node3D.new()
				add_child(one)
				var body: Node3D = { &"quake": SlotBeasts.golem, &"horn": SlotBeasts.boar, &"lamp": SlotBeasts.dragon }[b.boss.kind].call(one)
				body.name = "Body"
				body.scale = Vector3.ONE * { &"quake": 1.25, &"horn": 1.6, &"lamp": 1.2 }[b.boss.kind] * (1.3 if b.boss.king else 1.0)
				if b.boss.king:
					var crown := ReturnTrial.treasure(one, "crown")
					crown.position = Vector3(0, 4.2, 0.2)
					crown.scale = Vector3.ONE * 3.0
			else:
				one = MazeStage.blob(self, Vector3.ZERO, 1.0)
			_beasts[b] = one
	for b: Fighter in _beasts.keys():
		var one: Node3D = _beasts[b]
		if b.hp <= 0.0:
			one.queue_free()
			_beasts.erase(b)
			continue
		one.visible = _near(b.pos)
		if not one.visible:
			continue
		var foot := _foot(_at(b, part))
		var goal: float
		if b.is_big():
			var s := b.boss
			goal = deg_to_rad(28.0) if b.face < 0 else PI - deg_to_rad(28.0)
			if s.kind == &"quake":
				goal = b.face * deg_to_rad(40.0)
			var body := one.get_node("Body") as Node3D
			var walk := absf(b.x - (_before.get(b, b.pos) as Vector2).x) > 0.001
			body.position = Vector3(0, 0.16 * absf(sin(clock * 5.0)) if walk else 0.0, 0)
			body.rotation.z = 0.05 * sin(clock * 5.0) if walk else 0.0
			one.scale = Vector3.ONE
			if b.warn > 0: # 予告。ちぢんで、ふるえる
				one.scale = Vector3(1.08, 0.86, 1.08)
				foot.x += 0.09 * sin(clock * 60.0)
				if int(clock * 30.0) % 3 == 0:
					props.burst("hurt", foot + Vector3(0, 2.0, 0.8), 3, 5.0, 0.3, 0.8)
			elif s.tired: # つかれている。今が攻めどき
				one.scale = Vector3(1.05, 0.88 + 0.03 * sin(clock * 6.0), 1.05)
				for i in 4:
					props.show_one("star", foot + Vector3(cos(clock * 4.0 + i * 1.57) * 1.2, 3.4, 0.6 + 0.4 * sin(clock * 4.0 + i * 1.57)))
		else:
			goal = b.face * deg_to_rad(58.0)
			foot.y += 0.28 * absf(sin(clock * 8.0 + b.id % 7))
			one.scale = Vector3.ONE * 1.2
		if b.hurt > 0:
			one.scale *= Vector3(1.15, 0.85, 1.15)
		one.position = foot
		one.rotation.y = lerp_angle(one.rotation.y, goal, 1.0 - exp(-delta * 12.0))


# ---- 置いてある物、飛んでいる物 ----

func _things() -> void:
	for t in run.treasures:
		if t.at == Hunt.At.FLOOR and _near(Vector2(t.x, t.y)):
			var at := _foot(Vector2(t.x, t.y)) + Vector3(0, 0.25 + 0.12 * sin(clock * 2.4 + t.cell) + 0.05 * t.lock, 0)
			props.show_one("loot_" + DiveRun.KINDS[t.kind][0], at, Vector3.ONE, Vector3(0, clock * 1.6, 0))
			for i in 2:
				props.show_one("star", at + Vector3(cos(clock * 1.7 + i * 3.0) * 0.8, 0.8 + 0.5 * sin(clock * 2.3 + i * 2.0), 0.6), Vector3.ONE * (0.4 + 0.3 * absf(sin(clock * 5.0 + i * 2.0))))
	for c in run.coins:
		if _near(Vector2(c.x, c.y)):
			props.show_one("coin", _foot(Vector2(c.x, c.y)) + Vector3(0, 0.45 + 0.06 * sin(clock * 3.0 + c.cell), 0.1), Vector3.ONE, Vector3(0, clock * 3.4 + c.cell, 0))
	for c in run.shards:
		if _near(Vector2(c.x, c.y)):
			props.show_one("shard_" + c.stat, _foot(Vector2(c.x, c.y)) + Vector3(0, 0.7 + 0.1 * sin(clock * 3.0 + c.cell), 0.1), Vector3.ONE, Vector3(0, clock * 2.0, 0))
	for c in run.chests:
		if _near(Vector2(c.x, c.y)):
			props.show_one("chest_open" if c.taken else "chest", Vector3(c.x, -c.y, -0.35), Vector3.ONE * 1.15)
	hud.marks.clear()
	for o in run.orbs:
		if not _near(Vector2(o.x, o.y)):
			continue
		var at := _foot(Vector2(o.x, o.y)) + Vector3(0, 0.85 + 0.08 * sin(clock * 2.4 + o.x) + 0.02 * o.lock, 0)
		props.show_one("orb", at)
		var icon := run.icon_of(run.me, o.skill)
		hud.marks.append({ icon = icon[0], big = icon[1], tint = _tint(o.skill), at = _spot(at), up = run.me.has(o.skill) and run.me.star(o.skill) < Skills.MAX_STAR })
	var h := run.happening
	if not h.is_empty() and h.room >= 0 and _near(Vector2(h.x, h.y)) and (h.soon or h.kind == &"underdog"): # 出来事の場所に、光の柱
		props.show_one("pillar", Vector3(h.x, -h.y - 0.5, 0), Vector3(1.1 + 0.1 * sin(clock * 6.0), 6.5, 1.1))
	for r in run.players: # 狙われている1位
		if Hunter._is_marked(run, r) and r.hp > 0.0 and _near(r.pos):
			props.show_one("loot_crown", _foot(r.pos) + Vector3(0, 2.9 + 0.1 * sin(clock * 5.0), 0), Vector3.ONE * 0.45, Vector3(0, clock * 2.0, 0))


func _tint(skill: StringName) -> Color:
	return Color(TINTS.get(Skills.HUNT[skill].role, "c87fc0")) if Skills.HUNT.has(skill) else Color("e8a04a")


func _shots(part: float) -> void:
	var late := (part - 1.0) * Mover.STEP
	for s in run.shots:
		var at2 := Vector2(s.x + s.vx * late, s.y + s.vy * late)
		if not _near(at2):
			continue
		var at := Vector3(at2.x, -at2.y, 0.5)
		var turn := Vector3(0, 0, atan2(-s.vy, s.vx))
		match s.kind:
			&"wave", &"quake":
				props.show_one("wave", Vector3(at.x, _foot(at2).y, 0.3), Vector3(signf(s.vx), 1.0 if s.kind == &"wave" else 1.5, 1.0))
			&"arrow": props.show_one("arrow", at, Vector3.ONE, turn)
			&"fire":
				props.show_one("fire", at, Vector3.ONE * (1.0 + 0.1 * sin(clock * 40.0)), turn)
				if int(clock * 60.0) % 2 == 0:
					props._bits.append({ kind = "fire_bit", at = at, go = Vector3(-s.vx * 0.15, 1.5, 0), age = 0.0, long = 0.25, big = 0.8, spin = turn.z, fall = 0.0 })
			&"ice": props.show_one("ice", at, Vector3.ONE, Vector3(0, 0, clock * 8.0))
			&"gravity": props.show_one("gravity", at)
			&"gust": props.show_one("gust", at, Vector3(signf(s.vx), 1, 1))
			_: props.show_one("boss_ball", at, Vector3.ONE * (1.0 + 0.12 * sin(clock * 24.0)))
	for q in run.lobs:
		props.show_one("bomb" if q.kind in [&"bomb", &"decoy"] else "flask", Vector3(q.x, -q.y, 0.4), Vector3.ONE * (1.0 + (0.15 * sin(clock * 40.0) if q.time < 25 else 0.0)), Vector3(0, 0, -clock * 6.0))
	for z in run.zones:
		var at := Vector3(z.x, -z.y, 0.4)
		if not _near(Vector2(z.x, z.y)):
			continue
		match z.kind:
			&"wall":
				var rise := minf(1.0, z.age / 8.0)
				for c in z.cells:
					props.show_one("brick", Vector3(c % run.maze.width, -(c / run.maze.width) - (1.0 - rise), 0), Vector3(1, maxf(0.05, rise), 1))
			&"decoy": props.show_one("loot_cup", _foot(Vector2(z.x, z.y)) + Vector3(0, 0.25 + 0.12 * sin(clock * 2.4), 0), Vector3.ONE, Vector3(0, clock * 1.6, 0))
			&"trap": props.show_one("trap", Vector3(z.x, -(z.y + Mover.HALF_H), 0.3), Vector3(1, 1.0 if z.age > Battle.TRAP_READY else 0.4, 1))
			&"gravity":
				props.show_one("gravity", at, Vector3.ONE * (1.4 + 0.15 * sin(clock * 20.0)))
				for i in 10:
					var far := fposmod(1.0 - z.age / 40.0 + i * 0.37, 1.0) * Battle.PULL_REACH
					var a := i * 2.399 + z.age * 0.03
					props.show_one("violet_bit", at + Vector3(cos(a), sin(a), 0) * (0.5 + far), Vector3.ONE * (1.1 - far / Battle.PULL_REACH), Vector3(0, 0, a))


# ---- 起きたことを、絵と音にする ----

func _loud(at: Vector2) -> float:
	return clampf(1.4 - at.distance_to(run.me.pos) / 18.0, 0.0, 1.0)


func _doll_of(b: Fighter) -> Doll:
	return _dolls[b.id] if b.is_player() else null


func _show(e: Dictionary) -> void:
	var mine := run.me
	var at2 := Vector2(e.x, e.y)
	var at := Vector3(e.x, -e.y, 1.0)
	var by: Fighter = e.get("body")
	var loud := _loud(at2)
	match e.what:
		&"shake": _kick = maxf(_kick, e.power * 0.028)
		&"use": _use(e, loud)
		&"arc":
			var kind := "arc_big" if e.big else "arc" if by == mine else "arc_foe"
			_sweeps.append({ kind = kind, by = by, age = 0.0, big = e.reach / 1.75, flip = e.flip })
			sound.hit("sword_big" if e.big else "slash", randf_range(0.96, 1.06), 0.8 * loud)
		&"hurt": _hurt(e, at, loud)
		&"block":
			props.ring("ice", at, 1.7, 0.25)
			sound.hit("glass" if e.broken else "guard", 1.0, loud)
		&"slam":
			props.dust(Vector3(e.x, -e.y, 0.2), 1.3, 11)
			sound.hit("thud", 1.0, loud)
		&"quake":
			props.dust(Vector3(e.x, -e.y, 0.2), 2.0, 15)
			props.ring("gold", at, 4.0, 0.35)
			sound.hit("break", 1.0, loud)
		&"stomp": sound.hit("stomp", 1.0, loud * 0.8)
		&"boss_ready":
			sound.hit("growl", 1.0, loud)
			props.ring("fire", at + Vector3(0, 1.0, 0), 3.0, 0.4)
		&"angry":
			props.ring("fire", at, 5.0, 0.5)
			sound.hit("boss", 1.0, loud)
		&"crash":
			props.burst("puff", at, 16, 8.0, 0.5, 1.5)
			sound.hit("boom", 1.0, loud)
		&"boom":
			props.ring("fire", at, 3.4, 0.35)
			props.burst("fire_bit", at, 20, 13.0, 0.4, 1.2)
			props.burst("puff", at, 14, 6.0, 0.5, 1.6)
			sound.hit("boom", 1.0, loud)
		&"bolt":
			var to := Vector3(e.to.x, -e.to.y, 0.6)
			_bolts.append({ from = at, to = to, age = 0.0 })
			props.burst("spark", to, 12, 10.0)
			sound.hit("thunder", 1.0, loud)
		&"freeze":
			props.burst("ice_bit", at, 14, 6.0, 0.4)
			sound.hit("freeze", 1.0, loud)
		&"settle":
			sound.hit("gravity" if e.kind == &"gravity" else "set", 1.0, loud)
			if e.kind == &"gravity":
				props.ring("violet", at, Battle.PULL_REACH, 0.5)
		&"snap":
			props.burst("spark", at, 12, 8.0)
			sound.hit("snap", 1.0, loud)
		&"spark": props.burst("fire_bit" if e.kind == &"fire" else "ice_bit" if e.kind == &"ice" else "spark", at, 8, 8.0)
		&"crumble":
			props.burst("puff", at, 14, 5.0, 0.5, 1.6)
			sound.hit("break", 1.0, loud * 0.6)
		&"fooled": sound.hit("snap", 1.0, loud)
		&"coin":
			if by == mine:
				for i in mini(5, maxi(1, e.value / 2)):
					_coins.append({ from = _spot(at) + Vector2((i - 2) * 22, (i % 2) * -20), t = -0.07 * i, value = 0 })
				_coins[-1].value = e.value
				sound.hit("coin", randf_range(0.97, 1.05), 0.7)
		&"chest":
			props.party(at + Vector3(0, 0.4, 0), 18, 7.0)
			props.burst("spark", at, 14, 9.0, 0.35)
			sound.hit("chest", 1.0, 1.0 if by == mine else loud * 0.5)
			if by == mine:
				_coins.append({ from = _spot(at), t = 0.0, value = e.value })
		&"orb":
			props.ring("gold" if by == mine else "white", at, 2.0)
			if by == mine:
				sound.hit("equip")
		&"change":
			if by == mine:
				hud.note = { stat = "attack", text = e.text, at = Vector2.ZERO, age = 0.0 }
		&"shard":
			if by == mine:
				hud.note = { stat = e.stat, text = run.shard_names()[e.stat] + "アップ", at = Vector2.ZERO, age = 0.0 }
				props.ring("green", at, 2.2)
				props.burst("green_bit", at, 12, 7.0, 0.4)
				sound.hit("power")
		&"treasure":
			props.ring("gold", at + Vector3(0, 0.6, 0), 4.0 if by == mine else 2.4, 0.45)
			props.burst("spark", at + Vector3(0, 0.6, 0), 18, 11.0, 0.4)
			_pop[by.id] = clock
			if by == mine:
				var most := 0
				for b in run.players:
					most = maxi(most, b.treasures if b != mine else 0)
				var first: bool = mine.treasures > most and mine.treasures - 1 <= most
				_loot.append({ age = 0.0, at = Vector2(640, 300), first = first })
				props.party(at + Vector3(0, 0.8, 0), 34)
				sound.hit("loot%d" % clampi(mine.treasures, 1, 5))
				if first:
					sound.hit("loot_first")
				me.play(&"raise")
				_rays = 0.75
				_close = 1.0
				_kick = maxf(_kick, 0.14)
			else:
				sound.hit("treasure_lost", 1.0, 0.35)
		&"spotted":
			if by == mine:
				sound.hit("treasure_seen", 1.0, 0.7)
		&"beat":
			if e.from == mine:
				sound.hit("beat")
				_pop[by.id] = clock
		&"down":
			if by.is_big():
				return
			props.burst("puff", at, 16, 6.0, 0.45, 1.7)
			props.burst("spark", at, 10, 9.0)
			if by.is_player():
				_cheer(0.9)
			sound.hit("fallen" if by == mine else "down" if by.is_player() else "pop", 1.0, 1.0 if by == mine else loud)
		&"boss_down":
			for i in 3:
				props.ring("gold", at, 3.0 + 2.0 * i, 0.4 + 0.15 * i)
			props.burst("puff", at, 24, 9.0, 0.7, 2.4)
			props.party(at, 60, 12.0)
			sound.hit("boss_down" if e.get("from") == mine else "boom", 1.0, maxf(loud, 0.5))
			_kick = maxf(_kick, 0.5 * loud)
		&"special":
			props.ring("gold", at, 5.0, 0.5)
			props.ring("white", at, 3.0, 0.35)
			props.burst("spark", at, 24, 14.0, 0.45, 1.4)
			sound.hit("special", 1.0, 1.0 if by == mine else maxf(0.35, loud))
			if by == mine:
				_kick = maxf(_kick, 0.35)
		&"happening":
			sound.hit("event" if e.soon else "king_comes" if e.kind == &"king" else "treasure_on")
			if e.soon:
				_event_age = 0.0
			elif loud > 0.0:
				props.ring("gold", at, 5.0, 0.6)
				if e.kind != &"king":
					props.party(at + Vector3(0, 4.0, 0), 40)
		&"underdog", &"bounty":
			props.ring("gold", at, 4.0, 0.6)
			if by == mine or e.get("from") == mine:
				sound.hit("win_round")
		&"hall": # 探索が終わった。みんなの体はもう試合の場所にいるので、直前の場所から上がらせる
			_rise_at = run.players.map(func(b: Fighter) -> Array: return [_before[b], _dolls[b.id].visible or b == mine])
			_next = &"match"
			_acc = 0.0
			_go(RISE)
			hud.shout = "そこまで！"
			hud.shout_age = 0.0
			sound.hit("round_over")
			sound.only("")
		&"fight":
			hud.shout = "はじめ！"
			hud.shout_age = 0.0
			sound.hit("start")
			_cheer(0.8)
		&"flag":
			props.ring("ice", at, 3.6, 0.45)
			props.party(at, 26)
			_pop[by.id] = clock
			sound.hit("flag" if by == mine else "flag_lost", 1.0, 1.0 if by == mine else 0.6)
			if by == mine:
				me.play(&"raise")
				_rays = 0.6
				_kick = maxf(_kick, 0.14)
		&"crown":
			props.ring("gold", at, 3.0, 0.4)
			props.burst("spark", at, 16, 9.0, 0.35)
			_pop[by.id] = clock
			_cheer(0.8)
			sound.hit("flag" if by == mine else "flag_lost", 1.0, 1.0 if by == mine else 0.7)
		&"crown_off":
			props.burst("spark", at, 22, 12.0, 0.4)
			_cheer(1.0)
			sound.hit("glass", 1.0, 0.8)
		&"over":
			_acc = 0.0
			_go(RESULT)
			hud.shout = "そこまで！"
			hud.shout_age = 0.0
			hud.intro = -1.0
			hud.result = run.places.map(func(b: Fighter) -> Dictionary: return { look = LOOKS[b.id], me = b == mine, prize = run.prizes[b.id] })
			sound.hit("round_over")
			sound.only("match", 0.25)


var _sweeps: Array[Dictionary] = []
var _bolts: Array[Dictionary] = []


func _use(e: Dictionary, loud: float) -> void:
	var b: Fighter = e.body
	var one := _doll_of(b)
	var mine := 1.0 if b == run.me else 0.6
	if one:
		match e.skill:
			&"slash": one.play([&"slash_a", &"slash_b", &"slash_c"][(b.chain + 1) % 3 if b.chain_left > 0 else 0])
			&"hammer": one.play(&"swing")
			&"bow": one.play(&"shoot")
			&"dash": one.rest()
			&"hook": one.play(&"cast")
			_: one.play(&"cast")
	var sounds := { &"hammer": "swing", &"fire": "fire", &"ice": "ice", &"orb": "fire", &"bow": "bow", &"bomb": "throw", &"trap": "throw", &"gravity": "ice", &"hook": "hook", &"dash": "dash", &"shield": "guard", &"wind": "dash", &"wall": "thud", &"decoy": "set" }
	if sounds.has(e.skill):
		sound.hit(sounds[e.skill], 1.0, loud * mine)


func _hurt(e: Dictionary, at: Vector3, loud: float) -> void:
	var b: Fighter = e.body
	_hurt_at[b] = clock
	props.burst("hurt" if b == run.me else "spark", at + Vector3(0, 0.3, 0.3), 16 if e.heavy else 9, 11.0 if e.heavy else 8.0, 0.26, 1.2 if e.heavy else 0.9)
	var one := _doll_of(b)
	if one and b.stun > 0:
		one.play(&"hurt")
	var from: Fighter = e.from
	if b == run.me:
		hud.shake = 0.45
		sound.hit("hurt")
	else:
		sound.hit("heavy" if e.heavy else "sword" if from and from.gear and from.act == &"slash" else "hit", randf_range(0.95, 1.06), loud)


# ---- 時間になったら、宝ごと光に包まれて上がる ----

func _rise(delta: float) -> void:
	var t := _since - (0.9 if _next == &"match" else 0.1)
	for i in 4:
		var at: Vector2 = _rise_at[i][0]
		var one := _dolls[i]
		one.visible = _rise_at[i][1] and _near(at)
		if not one.visible:
			continue
		if _since < 0.05:
			one.rest()
		var up := maxf(0.0, t - 0.4)
		one.position = _foot(at) + Vector3(0, 0.25 * smoothstep(0.0, 0.4, t) + 3.0 * up + 16.0 * up * up, 0)
		one.speed = 0.0
		one.airborne = t > 0.05
		one.rise = 6.0 if up > 0.0 else 0.0
		one.way = Vector2(0.3, 1)
		one._process(delta)
		if t > -0.2:
			props.show_one("bubble", one.position + Vector3(0, 0.7 * one.scale.y, 0), Vector3.ONE * maxf(0.01, 1.15 * one.scale.y * smoothstep(-0.2, 0.2, t) * (1.0 + 0.04 * sin(clock * 18.0))))
	if t > -0.1 and not _was_air.has("rise"):
		_was_air["rise"] = true
		sound.hit("rise")
	hud.rise = 1.0 - smoothstep(0.0, 0.5, _since)
	if t > 0.75 and not busy:
		_was_air.erase("rise")
		if _next == &"match":
			leave.emit(&"next")
			return
		PlayState.haul = { loot = run.loot_of(run.me).map(func(h: Dictionary) -> int: return h.kind), coins = run.me.coins, place = run.place_of(run.me), feat = run.best_feat() }
		leave.emit(&"home")


# ---- 合間の試合 ----

## 客席が沸く。続けて鳴りすぎないように、少し間をあける
func _cheer(big: float) -> void:
	arena.cheer = maxf(arena.cheer, big)
	if arena.visible and _roar <= 0.0:
		_roar = 1.4
		sound.hit("roar%d" % (1 + randi() % 2), randf_range(0.95, 1.08), 0.5 * big)


func _match_things() -> void:
	hud.marks.clear()
	if state == SHOP:
		return
	var c := run.crown
	if not c.is_empty() and state != RISE:
		var at := Vector3(c.x, -c.y, 0.8)
		if c.by:
			at = _dolls[c.by.id].position + Vector3(0, 1.45 * _dolls[c.by.id].scale.y, 0)
		props.show_one("loot_crown", at + Vector3(0, 0.08 * sin(clock * 5.0), 0), Vector3.ONE * (0.75 if c.by else 1.1), Vector3(0, clock * 2.0, 0))
		for i in 3:
			props.show_one("star", at + Vector3(cos(clock * 2.0 + i * 2.1) * 1.3, 0.7 + 0.5 * sin(clock * 3.0 + i * 2.0), 0.6), Vector3.ONE * (0.4 + 0.4 * absf(sin(clock * 5.0 + i))))
	var f := run.flag
	if not f.is_empty() and state != RISE and _match == &"flags" and _near(Vector2(f.x, f.y)):
		var at := _foot(Vector2(f.x, f.y))
		props.show_one("flag", at, Vector3(1.0 + 0.06 * sin(clock * 6.0), 1, 1))
		props.show_one("beacon", at + Vector3(0, 0, -0.4), Vector3(1.2 + 0.1 * sin(clock * 6.0), 7.0, 1.2))


## 「そこまで！」→ 順位と賞金 → 買い物か、街へ
func _result(delta: float) -> void:
	if _since > 1.35:
		if hud.result_age < 0.0:
			hud.result_age = 0.0
			sound.hit("win_round" if run.places[0] == run.me else "pile")
			_cheer(1.0)
			if _dolls[run.places[0].id].visible:
				_dolls[run.places[0].id].play(&"cheer")
				props.party(_dolls[run.places[0].id].position + Vector3(0, 1.4, 0), 50, 9.0)
		hud.result_age += delta
	for one in _dolls:
		one.speed = 0.0
	if _since < 4.6 and not (_since > 2.6 and confirm()):
		return
	hud.result_age = -1.0
	if run.phase == Match.Phase.END:
		_rise_at = run.players.map(func(b: Fighter) -> Array: return [b.pos, _dolls[b.id].visible or b == run.me])
		_next = &"home"
		_go(RISE)
		return
	hud.next_rule = run.next_rule()
	hud.cursor = 3
	for i in 3: # 買える物があれば、そこから選び始める
		if Vendor.can_buy(run.me, i):
			hud.cursor = i
			break
	hud.bought = -1
	hud.shop_left = SHOP_TIME
	sound.hit("sit")
	_go(SHOP)


## 買い物。パッシブを1つ買うか、買わずに進む。時間が来たら、買わずに進む
func _shop(delta: float) -> void:
	sound.only("dungeon", 0.35)
	hud.shop = move_toward(hud.shop, 1.0, delta * 3.0)
	if hud.bought >= 0:
		hud.bought_age += delta
		if hud.bought_age > 1.0 and not busy:
			_leave_shop()
		return
	hud.shop_left = maxf(0.0, hud.shop_left - delta)
	if hud.shop < 1.0 or busy:
		return
	var move := int(Input.is_action_just_pressed(&"right")) - int(Input.is_action_just_pressed(&"left"))
	if Input.is_action_just_pressed(&"down"):
		move = 3 - hud.cursor
	elif Input.is_action_just_pressed(&"up") and hud.cursor == 3:
		move = -2
	if move != 0:
		hud.cursor = clampi(hud.cursor + move, 0, 3)
		sound.hit("move")
	if hud.shop_left <= 0.0:
		_leave_shop()
	elif confirm():
		if hud.cursor == 3:
			sound.hit("ok")
			_leave_shop()
		elif Vendor.buy(run, run.me, hud.cursor):
			hud.bought = hud.cursor
			hud.bought_age = 0.0
			sound.hit("power")
			sound.hit("pile", 1.1, 0.7)
		else:
			sound.hit("no")


func _leave_shop() -> void:
	_next = &"explore"
	leave.emit(&"next")


# ---- カメラと、表示へ渡す値 ----

func _goal() -> Vector3:
	var b := run.me
	return Vector3(b.x + 4.2 * b.face, -b.y + 1.9, 0)


func _follow(delta: float) -> void:
	if arena.visible: # 闘技場は、動かないカメラで全体を映す
		_kick *= exp(-10.0 * delta)
		_rays = maxf(0.0, _rays - delta)
		_camera.position = Vector3(25, -12.4 + 1.4 * _kick * sin(clock * 60.0), 58)
		_camera.look_at(Vector3(25, -14.0, 0))
		_draw_sweeps(delta)
		return
	var want := _goal()
	if state == RISE:
		want = Vector3(me.position.x, me.position.y + 1.6, 0) if _since > 0.9 else _eye_at
	if _eye_at.distance_to(want) > 34.0:
		_eye_at = want
	_eye_at.x = lerpf(_eye_at.x, want.x, 1.0 - exp(-4.2 * delta))
	_eye_at.y = lerpf(_eye_at.y, want.y, 1.0 - exp(-7.0 * delta))
	_close = move_toward(_close, 0.0, delta * 1.6)
	_rays = maxf(0.0, _rays - delta)
	_kick *= exp(-10.0 * delta)
	var near := smoothstep(0.0, 0.6, _close)
	var aim := _eye_at.lerp(me.position + Vector3(0, 1.4, 0), 0.28 * near if state in [ROAM, FIGHT] else 0.0)
	_camera.position = aim + Vector3(0, 0.6 + _kick * sin(clock * 60.0), lerpf(FAR, 26.5, near))
	_camera.look_at(aim)
	_draw_sweeps(delta)


## 剣の軌跡と、雷
func _draw_sweeps(delta: float) -> void:
	for one in _sweeps:
		one.age += delta * run.HASTE
		var b: Fighter = one.by
		if b.hp > 0.0:
			var turn: float = b.face * (0.6 - one.age * 9.0) * (-1.0 if one.flip else 1.0)
			props.show_one(one.kind, _foot(b.pos) + Vector3(b.face * 0.3, 0.95, 0.45), Vector3(b.face, 1, 1) * one.big * (1.12 - 3.0 * one.age), Vector3(0, 0, turn))
	_sweeps.assign(_sweeps.filter(func(s: Dictionary) -> bool: return s.age < 0.13))
	for one in _bolts:
		one.age += delta
		var from: Vector3 = one.from
		for i in 6:
			var to: Vector3 = (one.from as Vector3).lerp(one.to, (i + 1) / 6.0) + (Vector3(0, 0.45 * (1 if i % 2 else -1), 0) if i < 5 else Vector3.ZERO)
			props.show_one("bolt", (from + to) / 2.0, Vector3(from.distance_to(to), 2.6 - one.age * 11.0, 1), Vector3(0, 0, atan2(to.y - from.y, to.x - from.x)))
			from = to
	_bolts.assign(_bolts.filter(func(s: Dictionary) -> bool: return s.age < 0.18))


## 立体の点が、表示のどこか。表示は横1280の真ん中に置いてある
func _spot(at: Vector3) -> Vector2:
	return on_screen(at) - Vector2(hud.position.x, 0)


func _fill(delta: float) -> void:
	hud.position.x = (hud.get_viewport_rect().size.x - 1280.0) / 2.0
	hud.clock = clock
	var b := run.me
	hud.left = maxf(0.0, run.left / 60.0) if run.phase != Match.Phase.READY else run.brawl_frames() / 60.0
	if hud.shout_age >= 0.0:
		hud.shout_age += delta
	hud.hp = clampf(b.hp / b.max_hp, 0.0, 1.0)
	hud.hp_lag = maxf(hud.hp, hud.hp_lag - delta * (0.7 if clock - _hurt_at.get(b, -9.0) > 0.35 else 0.0))
	hud.shake = maxf(0.0, hud.shake - delta * 1.3)
	hud.special = b.gauge if b.armor <= 0 else 0.0
	hud.next_rule = run.next_rule() if _match == &"" or state == SHOP else &""
	if state == SHOP: # 買い物の紙の後ろでは、表示をしまう
		hud.rise = move_toward(hud.rise, 0.0, delta * 4.0)
	var flying := 0
	hud.loot = []
	for one in _loot:
		one.age += delta
		if one.age < ExploreHud.HOLD:
			one.at = _spot(me.position + Vector3(0, 3.6, 0))
		flying += int(one.age < ExploreHud.FLY)
		hud.loot.append(one)
		if one.age >= ExploreHud.FLY and one.age - delta < ExploreHud.FLY:
			_pop[0] = clock
	_loot.assign(_loot.filter(func(o: Dictionary) -> bool: return o.age < ExploreHud.FLY + 1.1))
	hud.people = []
	for i in 4:
		var beat := sin(clampf((clock - _pop.get(i, -9.0)) / 0.35, 0.0, 1.0) * PI)
		var p := run.players[i]
		var one := { look = LOOKS[i], loot = maxi(0, p.treasures - (flying if i == 0 else 0)), me = i == 0, pop = beat }
		if _match != &"":
			one.hp = clampf(p.hp / p.max_hp, 0.0, 1.0)
			one.out = _match == &"brawl" and p.hp <= 0.0
			one.count = p.tally / 60 if _match == &"crown" else p.tally
			one.lead = p.tally > 0 and run.players.all(func(o: Fighter) -> bool: return o.tally <= p.tally)
		hud.people.append(one)
	hud.loot_pop = hud.people[0].pop
	var pending := 0
	hud.flying = []
	hud.coin_pop = maxf(0.0, hud.coin_pop - delta * 4.0)
	for one in _coins:
		one.t += delta / 0.45
		if one.t < 1.0:
			pending += one.value
			if one.t > 0.0:
				hud.flying.append(one)
		else:
			hud.coin_pop = 1.0
	_coins.assign(_coins.filter(func(o: Dictionary) -> bool: return o.t < 1.0))
	hud.coins = maxi(0, b.coins - pending)
	hud.arm = ARM_ICONS[b.gear.type]
	hud.arrows_most = b.gear.risk if b.gear.type == &"bow" else 0
	hud.arrows = b.arrows
	hud.reload = float(b.reload) / Arms.RELOAD
	hud.arm_button = Buttons.label(&"melee")
	hud.special_button = Buttons.label(&"throw2")
	hud.skills = []
	for i in range(1, 3):
		var skill := b.hands[i]
		if skill == &"":
			continue
		var wait: int = b.cooldown.get(skill, 0)
		if wait > 0:
			_ready_at[skill] = clock
		hud.skills.append({ id = skill, button = Buttons.label([&"magic1", &"magic2"][i - 1]), tint = _tint(skill).to_html(false), wait = wait / 60.0, whole = b.wait_of(skill) / 60.0, ready = clock - _ready_at.get(skill, -9.0) })
	if not hud.note.is_empty():
		hud.note.age += delta
		hud.note.at = _spot(me.position + Vector3(0, 2.6, 0))
	_event_age += delta
	var h := run.happening
	hud.event = {}
	if _match == &"flags" and state == FIGHT and not run.flag.is_empty():
		hud.event = { at = _spot(Vector3(run.flag.x, -run.flag.y + 0.6, 0)), age = 9.0, wait = 0.0, spot = Vector2(run.flag.x, run.flag.y) }
	if not h.is_empty() and state == ROAM:
		var spot := Vector2(h.x, h.y)
		if h.kind == &"king" and not h.soon:
			spot = h.body.pos
		if not (h.kind == &"bounty" and not h.soon and h.who == b): # 自分が狙われているときは、頭の上の冠だけ
			hud.event = { wait = h.left / 60.0 if h.soon else 0.0, at = _spot(Vector3(spot.x, -spot.y + 0.6, 0)), age = _event_age, spot = spot }
	hud.map = move_toward(hud.map, 1.0 if Input.is_action_pressed(&"map") and (state == ROAM or state == FIGHT and _match == &"flags") else 0.0, delta * 7.0)
	hud.swap = {}
	if not b.on_orb.is_empty() and b.hp > 0.0 and state == ROAM:
		var o := b.on_orb
		var rows := []
		if Skills.kind(o.skill) == Skills.ARM:
			rows = [[Buttons.label(&"melee"), ARM_ICONS[b.gear.type]]]
		else:
			rows = [[Buttons.label(&"magic1"), b.hands[1]], [Buttons.label(&"magic2"), b.hands[2]]]
		hud.swap = { at = _spot(_foot(Vector2(o.x, o.y)) + Vector3(0, 2.9, 0)), new = run.icon_of(b, o.skill)[0], rows = rows }
	hud.bars = []
	for one in run.players + run.mobs:
		var since: float = clock - _hurt_at.get(one, -9.0)
		if one == b or one.hp <= 0.0 or state in [RESULT, SHOP] or one.kind != Fighter.Kind.PLAYER and _match != &"" or not _near(one.pos) or since > 3.5 or one.kind == Fighter.Kind.MOB:
			continue
		hud.bars.append({ at = _spot(_foot(one.pos) + Vector3(0, 4.9 if one.is_big() else 2.75, 0)), part = one.hp / one.max_hp, wide = 150.0 if one.is_big() else 74.0 })
	var gone := 0.0 # 倒れたら、暗くなってから別の場所で起きる
	if b.hp <= 0.0 and (state == ROAM or state == FIGHT and _match == &"flags"):
		gone = 1.0 - smoothstep(4.0, 26.0, b.dead)
	hud.dark = gone if gone > 0.0 else maxf(0.0, hud.dark - delta * 3.0)
	hud.settle(delta)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _air.get_parent() == null:
		_air.free()
