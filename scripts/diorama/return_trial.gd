class_name ReturnTrial
extends Node3D
## 見た目の確認用。ダンジョンから帰って、換金するまで。いちばん褒める場面。
## 迷宮（光に包まれて上がる）→ 夕方の街（鐘と拍手）→ ギルドの換金 → 今日の結果。
## 経過秒で進む。選ぶ所も、ここでは決まった選び方で進めて見せる。

const TOWN := 2.1            ## 街に飛び出す
const GUILD := 6.3           ## ギルドの窓口
const LINED := 8.1           ## 宝を並べ終わる
const PICKED := 9.5          ## 飾る宝を選ぶ
const SELL := 10.7           ## 「換金する」を押す
const RESULT := 13.9         ## 結果の紙が出る
const END := 18.5
const FAST := 3.0            ## 早送りの速さ

## 持ち帰った宝。[種類, 名前, 値段, 飾るか]
const LOOT := [["cup", "金の杯", 120, false], ["gem", "赤い宝石", 90, false], ["vase", "古いつぼ", 60, false], ["orb", "青い玉", 160, true], ["crown", "王の冠", 200, false]]
const MINE := DiveTrial.MINE
const LAND := [Vector3(-2.7, 0, 4.3), Vector3(3.1, 0, 4.0), Vector3(0.3, 0, 5.4), Vector3(4.6, 0, 1.4)]

var clock := 0.0
var card: ReturnCard
var me: Doll
var room: GuildRoom
var _part := -1
var _stage: Node3D
var _camera: Camera3D
var _done := {}
var _dolls: Array[Doll] = []
var _crowd: Array[Doll] = []
var _bubbles: Array[MeshInstance3D] = []
var _rings: Array[MeshInstance3D] = []
var _bits: Array[MeshInstance3D] = []
var _loot: Array[Node3D] = []
var _coins: Array[MeshInstance3D] = []


func _ready() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	card = ReturnCard.new()
	layer.add_child(card)
	show_at(0.0)


## ボタンを押している間だけ早送り。宝を選んでいる間は、押しまちがえないように等速のまま
func _process(delta: float) -> void:
	var choosing := clock > LINED and clock < SELL
	Engine.time_scale = FAST if Input.is_action_pressed(&"ui_accept") and not choosing else 1.0
	show_at(clock + delta)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


## 決まった秒になったら、1回だけする
func _cue(at: float, name: String, act: Callable) -> void:
	if clock >= at and not _done.has(name):
		_done[name] = true
		act.call()


func show_at(time: float) -> void:
	clock = time
	var part := 0 if time < TOWN else 1 if time < GUILD else 2
	if part != _part:
		_part = part
		if _stage:
			_stage.free()
		for list: Array in [_dolls, _crowd, _bubbles, _rings, _bits, _loot, _coins]:
			list.clear()
		_stage = Node3D.new()
		add_child(_stage)
		[_build_maze, _build_town, _build_guild][part].call()
	[_show_maze, _show_town, _show_guild][part].call(time - [0.0, TOWN, GUILD][part])
	card.time = time
	card.veil = maxf(maxf(smoothstep(TOWN - 0.35, TOWN - 0.02, time) * float(time < TOWN), 1.0 - smoothstep(TOWN, TOWN + 0.3, time) if time >= TOWN else 0.0),
		maxf(smoothstep(GUILD - 0.3, GUILD - 0.02, time) * float(time < GUILD), 1.0 - smoothstep(GUILD, GUILD + 0.3, time) if time >= GUILD else 0.0))
	card.queue_redraw()


func _doll(i: int) -> Doll:
	var one := Doll.new()
	_stage.add_child(one)
	one.dress(DiveTrial.PARTY[i])
	one.hold("sack")
	return one


func _bubble() -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.93, 0.66, 0.30)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = Color("ffe6a0")
	m.emission_energy_multiplier = 0.5
	m.rim_enabled = true
	m.rim = 1.0
	m.roughness = 0.2
	var one := Kit.put(_stage, Kit.ball(1.0), Vector3.ZERO, m)
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bubbles.append(one)
	return one


func _confetti(count: int) -> void:
	for i in count:
		var tint: Color = [Color("ef8f6f"), Color("ffe08a"), Color("8fc0b0"), Color("b0a0d8"), Color("f0a0b4")][i % 5]
		var one := Kit.put(_stage, Kit.block(Vector3(0.13, 0.09, 0.015), 0.01), Vector3(0, -50, 0), Kit.paint(tint, 0, Color.WHITE, 1.0, 0.0, 0.35))
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bits.append(one)


## 紙吹雪。from から噴き上がって、ひらひら落ちる
func _fly(t: float, from: Vector3, wide: float, high: float, size := 1.0) -> void:
	for i in _bits.size():
		var a := i * 2.4
		var late := t - 0.012 * (i % 12)
		_bits[i].visible = late > 0.0
		if late <= 0.0:
			continue
		var out := (0.25 + fposmod(i * 0.618, 1.0)) * wide * (1.0 - exp(-late * 2.6))
		var up := high * (0.6 + 0.4 * fposmod(i * 0.37, 1.0)) * (1.0 - exp(-late * 4.0)) - 0.85 * late * late * 0.5 - 0.35 * late
		_bits[i].position = from + Vector3(cos(a) * out + sin(late * 3.0 + i) * 0.12, up, sin(a) * out * 0.6)
		_bits[i].rotation = Vector3(late * 5.0 + i, late * 3.0, i)
		_bits[i].scale = Vector3.ONE * size


# ---- 迷宮。光に包まれて、上へ ----

func _build_maze() -> void:
	var helper := DiveTrial.new()
	helper._deep = _stage
	var maze := DiveTrial.make_maze()
	var stage := MazeStage.new()
	_stage.add_child(stage)
	stage.build(maze, Rect2i(0, 0, maze.width, maze.height), 7)
	helper._make_air()
	_camera = helper._camera
	helper.free()
	me = _doll(MINE)
	me.shine = 0.3
	me.scale = Vector3.ONE * 1.15
	me.way = Vector2(0.5, 1)
	_bubble()


func _show_maze(t: float) -> void:
	var floor_y := -19.0 - DiveTrial.ROOM.y
	var up := maxf(0.0, t - 0.75)
	var y := floor_y + 0.25 * smoothstep(0.35, 0.75, t) + 3.0 * up + 16.0 * up * up
	me.position = Vector3(24.0, y, 0)
	me.airborne = t > 0.4
	me.rise = 6.0 if up > 0.0 else 0.0
	_cue(0.0, "look", func() -> void: me.play(&"hop"))
	_bubbles[0].position = me.position + Vector3(0, 0.85, 0)
	_bubbles[0].scale = Vector3.ONE * maxf(0.01, 1.28 * smoothstep(0.2, 0.6, t) * (1.0 + 0.04 * sin(t * 18.0)))
	var aim := Vector3(24.0, maxf(floor_y + 3.6, y + 0.8), 0)
	_camera.position = aim + Vector3(0, 4.05, 23.8)
	_camera.look_at(aim)


# ---- 夕方の街。鐘と拍手 ----

func _build_town() -> void:
	TownTrial.evening = true
	var town := TownTrial.new()
	_stage.add_child(town)
	for one in town.get_children():
		if one is Doll and Vector2(one.position.x, one.position.z).length() < 8.6:
			one.queue_free()
	town.view(Vector3(1.2, 4.8, 17.0), Vector3(2.0, 2.75, 0.0), 37.0)
	_camera = town.camera
	for i in 10: # 穴を囲んで、待っていてくれた人たち
		var a := lerpf(-0.12, 1.12, i / 9.0) * PI
		var one := Doll.new()
		_stage.add_child(one)
		one.position = Vector3(cos(a) * (5.2 + 0.5 * (i % 2)), 0, -sin(a) * (4.6 + 0.5 * (i % 2)) + 0.4)
		one.way = Vector2(-one.position.x, 3.0 - one.position.z)
		one.scale = Vector3.ONE * (0.78 if i % 4 == 2 else 1.0)
		one.dress({ cloth = ["f0cf7a", "7fc0b4", "e58f86", "a9b6d8", "c9a08a"][i % 5], hat = ["straw", "", "cap", "chef", "ears", "", "hood"][i % 7], tint = ["e0604c", "4a7cba", "67a066"][i % 3], extra = "apron" if i % 5 == 3 else "", skin = Doll.SKINS[(i * 5) % 12], head = Doll.HEADS[(i * 7 + 1) % 6], eyes = "smile" if i % 2 else "round" })
		_crowd.append(one)
	for i in 4:
		_dolls.append(_doll(i))
		_bubble()
	me = _dolls[MINE]
	for i in 3: # 鐘の音の輪
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1, 0.88, 0.5, 0.7)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var ring := TorusMesh.new()
		ring.inner_radius = 0.93
		ring.outer_radius = 1.0
		var one := Kit.put(_stage, ring, Vector3(8.2, 8.1, -9.8), m, Vector3(78, 0, 0))
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_rings.append(one)
	_confetti(130)


func _show_town(t: float) -> void:
	for i in 4:
		var one := _dolls[i]
		var late: float = t - 0.15 - [0.18, 0.30, 0.0, 0.42][i]
		var go := clampf(late / 1.15, 0.0, 1.0)
		var to: Vector3 = LAND[i]
		one.position = Vector3(to.x * (0.12 + 0.88 * go), 0, to.z * go)
		one.position.y = lerpf(-4.0, 0.0, go) + 7.6 * sin(go * PI * 0.94 + 0.06 * PI * go) * (1.0 - 0.18 * float(i != MINE))
		one.visible = late > 0.0
		one.airborne = go < 1.0
		one.rise = 6.0 if go < 0.45 else -6.0
		one.way = Vector2(0.15 if i == MINE else -to.x * 0.12, 1)
		var pop := clampf((late - 1.0) / 0.22, 0.0, 1.0) # 着地で、光がはじける
		_bubbles[i].position = one.position + Vector3(0, 0.75, 0)
		_bubbles[i].scale = Vector3.ONE * (1.12 + 0.9 * pop)
		_bubbles[i].visible = late > 0.0 and pop < 1.0
		(_bubbles[i].material_override as StandardMaterial3D).albedo_color.a = 0.30 * (1.0 - pop)
		_cue(TOWN + 1.95 + 0.12 * i, "cheer%d" % i, func() -> void: one.play(&"cheer"))
	for i in _crowd.size():
		for k in 3:
			_cue(TOWN + 1.05 + 0.92 * k + 0.05 * (i % 4), "clap%d_%d" % [i, k], func() -> void: _crowd[i].play(&"cheer" if i % 4 == 2 and k < 2 else &"clap"))
	for i in 3:
		var loop := fposmod(t - 0.35 - i * 0.3, 0.9)
		_rings[i].visible = t > 0.35 + i * 0.3
		_rings[i].scale = Vector3.ONE * (0.5 + 3.2 * loop)
		(_rings[i].material_override as StandardMaterial3D).albedo_color.a = 0.75 * (1.0 - loop / 0.9)
	_fly(t - 1.2, Vector3(0.3, 0.6, 2.4), 6.0, 5.4, 1.35)
	var near := smoothstep(1.5, 3.9, t)
	_camera.position = Vector3(1.2, 4.8, 17.0).lerp(Vector3(0.7, 3.5, 13.6), near)
	_camera.look_at(Vector3(2.0, 2.75, 0.0).lerp(Vector3(0.7, 1.75, 1.0), near))


# ---- ギルドの換金 ----

static func treasure(parent: Node3D, kind: String) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	var gold := Kit.paint(Color("f6c945"), 0, Color.WHITE, 1.0, 0.04, 0.22)
	match kind:
		"cup": Kit.put(n, Kit.lathe([[0.0, 0.0], [0.13, 0.0], [0.12, 0.04], [0.035, 0.07], [0.035, 0.16], [0.13, 0.23], [0.18, 0.36], [0.19, 0.44], [0.15, 0.43], [0.0, 0.3]], 26), Vector3.ZERO, gold)
		"gem": Kit.put(n, Kit.lathe([[0.0, 0.0], [0.2, 0.2], [0.14, 0.35], [0.0, 0.35]], 6), Vector3(0, 0.02, 0), Kit.paint(Color("ff6f82"), 0, Color.WHITE, 1.0, 0.02, 0.4))
		"vase":
			Kit.put(n, Kit.lathe([[0.0, 0.0], [0.1, 0.0], [0.19, 0.16], [0.16, 0.28], [0.07, 0.35], [0.11, 0.43], [0.0, 0.41]], 24), Vector3.ZERO, Kit.paint(Color("6fa79a")))
			Kit.put(n, Kit.lathe([[0.192, 0.14], [0.197, 0.17], [0.192, 0.2]], 24), Vector3.ZERO, Kit.paint(Color("f3e4c8")))
		"orb":
			Kit.put(n, Kit.lathe([[0.15, 0.0], [0.11, 0.07], [0.0, 0.07]], 20), Vector3.ZERO, gold)
			Kit.put(n, Kit.ball(0.19), Vector3(0, 0.24, 0), Kit.paint(Color("8fd2ff"), 0, Color.WHITE, 1.0, 0.02, 0.55))
		"crown":
			Kit.put(n, Kit.lathe([[0.19, 0.0], [0.21, 0.2], [0.185, 0.2], [0.165, 0.0]], 24), Vector3(0, 0.02, 0), gold)
			for i in 6:
				var a := TAU * i / 6.0 + 0.26
				Kit.put(n, Kit.lathe([[0.05, 0.0], [0.0, 0.17]], 10), Vector3(cos(a) * 0.195, 0.2, sin(a) * 0.195), gold)
				Kit.put(n, Kit.ball(0.035), Vector3(cos(a) * 0.205, 0.12, sin(a) * 0.205), Kit.paint(Color("ff6f82") if i % 2 else Color("8fd2ff"), 0, Color.WHITE, 1.0, 0.02, 0.4))
	return n


func _build_guild() -> void:
	GuildRoom.evening = true
	GuildRoom.counter_free = true
	room = GuildRoom.new()
	_stage.add_child(room)
	_camera = room.camera
	for one in room.get_children(): # 台の前と、左の手前を空ける
		if one is Doll and one.position.z > -2.0 and one.position.x < 1.0:
			one.queue_free()
	me = _doll(MINE)
	me.position = Vector3(-3.55, 0, -1.2)
	me.way = Vector2(-0.7, -0.45)
	for i in LOOT.size():
		_loot.append(treasure(_stage, LOOT[i][0]))
	for i in 47: # 金貨。1枚で10枚分
		_coins.append(Kit.put(_stage, Kit.lathe([[0.0, 0.0], [0.13, 0.0], [0.13, 0.05], [0.0, 0.05]], 16), Vector3(0, -50, 0), Kit.paint(Color("f6c945"), 0, Color.WHITE, 1.0, 0.04, 0.2)))
	for i in 5: # 集まってくる冒険者
		var one := Doll.new()
		_stage.add_child(one)
		one.dress({ cloth = ["6ea3d6", "c9a08a", "7fc0b4", "e58f86", "b797d6"][i], hat = ["witch", "helm", "hood", "", "cap"][i], tint = ["4a7cba", "f0cf7a", "4f8f8a", "ffffff", "7a5fa8"][i], extra = "", skin = Doll.SKINS[[5, 0, 10, 6, 2][i]], head = ["cat", "horn", "bear", "bunny", "drop"][i], eyes = ["smile", "round", "smile", "shiny", "smile"][i] })
		_crowd.append(one)
	_confetti(150)


## 宝の、台の上の場所
static func shelf(i: int) -> Vector3:
	return Vector3(-6.35 + i * 0.44, 0.99, -2.12)


## 売れた宝だけを数えた、それぞれの番号と合計
static func sold() -> Array[int]:
	var out: Array[int] = []
	for i in LOOT.size():
		if not LOOT[i][3]:
			out.append(i)
	return out


static func total() -> int:
	var sum := 0
	for i in sold():
		sum += LOOT[i][2]
	return sum


## time 秒に、いくら積まれているか
static func paid(time: float) -> int:
	var sum := 0.0
	var line := sold()
	for k in line.size():
		sum += LOOT[line[k]][2] * clampf((time - SELL - 0.35 - k * 0.58) / 0.42, 0.0, 1.0)
	return int(sum)


func _show_guild(t: float) -> void:
	var time := t + GUILD
	var line := sold()
	for i in _loot.size(): # 袋から出て、台に並ぶ
		var one := _loot[i]
		var go := clampf((t - 0.45 - i * 0.26) / 0.34, 0.0, 1.0)
		var from := me.position + Vector3(-0.2, 1.0, 0.0)
		one.visible = go > 0.0
		one.position = from.lerp(shelf(i), go) + Vector3(0, sin(go * PI) * 0.8, 0)
		one.scale = Vector3.ONE * lerpf(0.4, 1.0, go)
		one.rotation.y = t * 0.6 + i
		if go >= 1.0:
			one.scale *= Vector3(1, 1.0 - 0.25 * exp(-(t - 0.79 - i * 0.26) * 9.0) * cos((t - 0.79 - i * 0.26) * 26.0), 1)
		_cue(GUILD + 0.42 + i * 0.26, "toss%d" % i, func() -> void:
			if i % 2 == 0: me.play(&"hop"))
		if LOOT[i][3]: # 飾る宝は、選ぶと少し浮く。換金のあと、手元へ
			var pick := smoothstep(PICKED, PICKED + 0.25, time)
			one.position.y += 0.22 * pick + 0.03 * sin(t * 4.0) * pick
			var back := smoothstep(RESULT - 0.7, RESULT - 0.2, time)
			one.position = one.position.lerp(me.position + Vector3(0.1, 1.95, 0.1), back)
		elif time > SELL:
			var k := line.find(i)
			var gone := clampf((time - SELL - 0.2 - k * 0.58) / 0.18, 0.0, 1.0)
			one.position.y += gone * 0.35
			one.scale *= 1.0 - gone * 0.99
			one.visible = gone < 1.0
	_cue(LINED, "empty", func() -> void: me.hold("")) # 袋は空になったので、しまう
	# 金貨が、山なりに飛んで積み上がる
	var many := 0
	for k in line.size():
		var from := shelf(line[k]) + Vector3(0, 0.45, 0)
		var worth: int = LOOT[line[k]][2] / 10
		for c in worth:
			if many + c >= _coins.size():
				break
			var n := many + c
			var stack := n / 12
			var to := Vector3(-4.62 + (stack % 2) * 0.31 + (stack / 2) * 0.0, 0.99 + (n % 12) * 0.056, -2.28 + (stack / 2) * 0.3)
			var go := clampf((time - SELL - 0.35 - k * 0.58 - 0.3 * c / worth) / 0.26, 0.0, 1.0)
			_coins[n].visible = go > 0.0
			_coins[n].position = from.lerp(to, go) + Vector3(0, sin(go * PI) * 0.75, 0)
			_coins[n].rotation = Vector3(go * TAU if go < 1.0 else 0.0, 0, 0)
		_cue(SELL + 0.3 + k * 0.58, "coin%d" % k, func() -> void: me.play(&"hop"))
		many += worth
	# 冒険者が集まってくる
	for i in 5:
		var stand: Vector3 = [Vector3(-2.35, 0, -0.7), Vector3(-2.75, 0, 0.35), Vector3(-5.05, 0, 0.25), Vector3(-6.15, 0, -0.5), Vector3(-3.95, 0, 0.75)][i]
		var from: Vector3 = [Vector3(2.0, 0, 0.5), Vector3(1.4, 0, 1.6), Vector3(-3.0, 0, 5.0), Vector3(-6.3, 0, 4.6), Vector3(-1.0, 0, 4.8)][i]
		var go := clampf((time - SELL - 0.5 - 0.22 * i) / 1.5, 0.0, 1.0)
		var one := _crowd[i]
		one.position = from.lerp(stand, 1.0 - pow(1.0 - go, 1.6))
		one.speed = 1.0 if go > 0.0 and go < 0.96 else 0.0
		one.way = Vector2(stand.x - from.x, stand.z - from.z) if go < 0.96 else Vector2(me.position.x - stand.x, me.position.z - stand.z + (0.55 if stand.z > 0.0 else 0.8))
		for k in 5:
			_cue(RESULT + 0.05 + k * 0.93 + 0.07 * i, "bravo%d_%d" % [i, k], func() -> void: one.play(&"cheer" if (i + k) % 3 == 0 else &"clap"))
	_cue(RESULT - 0.75, "turn", func() -> void: me.way = Vector2(0.25, 1))
	_cue(RESULT, "win", func() -> void: me.play(&"cheer"))
	_cue(RESULT + 2.0, "win2", func() -> void: me.play(&"cheer"))
	_fly(time - RESULT, Vector3(-3.6, 1.2, -1.2), 3.6, 3.0)
	# カメラ。台の宝に寄る → 結果では引いて、みんなを映す
	var near := smoothstep(0.0, 1.6, t)
	var wide := smoothstep(RESULT - 0.9, RESULT + 0.1, time)
	_camera.position = Vector3(-4.2, 4.2, 5.2).lerp(Vector3(-4.35, 3.35, 3.0), near).lerp(Vector3(-1.75, 4.3, 7.0), wide)
	_camera.look_at(Vector3(-4.6, 1.2, -2.2).lerp(Vector3(-4.75, 1.02, -2.1), near).lerp(Vector3(-1.75, 1.35, -1.3), wide))
	_camera.fov = lerpf(34.0, 36.0, wide)
	card.tags.clear()
	for i in _loot.size():
		card.tags.append(_camera.unproject_position(shelf(i) + Vector3(0, -0.12, 0.42)))
	for one in room.get_children():
		if one is Doll and one.position.z < -2.4 and one.position.x < -4.0:
			card.clerk_at = _camera.unproject_position(one.position + Vector3(0, 1.75, 0)) + Vector2(70, -14)
	card.stack_at = _camera.unproject_position(Vector3(-4.45, 1.85, -2.2))
