class_name ShopTrial
extends Node3D
## 見た目の確認用。夜の道具屋。棚の品物にカーソルを合わせると、自分がその場で使って見せる。
## 何もしなければ、決まった順に見て回って1つ買う。矢印キーを押すと、そこからは自分で動かせる。

const ARRIVE := 1.5          ## 店の前に着く
const END := 15.0
const PRICE := Life.PRICE    ## 高い物を強くしないため、全部同じ値段
const AT := Vector3(13.0, 0, -4.6)  ## 街の中の、店の場所と向き
const TURN := -34.0
const STAND := Vector3(3.95, 0, 1.5)   ## 自分が立つ所
const DUMMY := Vector3(6.35, 0, 1.5)

## 見て回る順。[秒, 品物]
const PLAN := [[1.7, 0], [4.3, 1], [4.42, 9], [4.54, 8], [7.0, 9], [7.12, 17], [7.24, 18], [9.4, 19], [9.5, 20], [9.6, 12], [9.7, 4], [9.8, 5]]
const BUY := 12.4

## [名前, 得意, 弱い]
const TEXT := {
	"sword_std": ["標準の剣", "続けて攻める", "3回目を外すと隙ができる"],
	"sword_light": ["短剣", "すばやく何度も斬る", "軽くて、遠くに届かない"],
	"sword_long": ["長剣", "少し遠くまで届く", "振るのが少し遅い"],
	"sword_heavy": ["大剣", "一撃が重い", "遅くて、外すと大きな隙"],
	"mallet_std": ["標準の槌", "溜めてから重い一撃", "外すと大きな隙"],
	"mallet_light": ["小槌", "溜めが短い", "一撃が軽め"],
	"mallet_long": ["長柄の槌", "遠くまで届く一撃", "振るのが少し遅い"],
	"mallet_heavy": ["巨人の槌", "いちばん重い一撃", "とても遅い"],
	"bow_std": ["標準の弓", "離れて撃てる", "撃ち切ると2秒撃てない"],
	"bow_light": ["小弓", "たくさん撃てる", "軽くて、遠くに届かない"],
	"bow_long": ["長弓", "いちばん遠くまで届く", "撃つのが少し遅い"],
	"bow_heavy": ["剛弓", "一本がとても重い", "3本で撃ち切る"],
	"thunder": ["雷", "狙った相手にすぐ当たる", "威力は控えめ"],
	"fire": ["炎", "当たると痛くて、燃える", "避けられやすい"],
	"ice": ["氷", "相手の動きを鈍くする", "玉が遅い"],
	"bomb": ["爆弾", "大きく吹き飛ばす", "威力はとても低い"],
	"gravity": ["引力の玉", "相手を1か所に集める", "それだけでは倒せない"],
	"trap": ["罠", "踏んだ相手を止める", "踏まれるまで何も起きない"],
	"wall": ["石の壁", "道を5秒ふさぐ", "攻撃にはならない"],
	"shield": ["盾", "ダメージを防ぐ", "4秒で消える"],
	"wind": ["風", "速く動けて、高く跳べる", "攻撃にはならない"],
	"decoy": ["偽の宝", "触った相手を爆発させる", "触られるまで何も起きない"],
}

var home: TownTrial          ## 先に入れておくと、街を作らず、その街の店を使う（遊べる街）
var look: Dictionary = DiveTrial.PARTY[DiveTrial.MINE]
var clock := 0.0
var from_at := Vector3(1.6, 0, 6.2)   ## 店へ歩いてくる、始まりの場所
var cursor := -1
var since := 0.0             ## 合わせてからの秒
var owned := {}
var money := 470
var bought_at := -1.0
var card: ShopCard
var _hands := false          ## 自分で動かしているか
var _town: TownTrial
var _lights: Array[OmniLight3D] = []
var _set := Node3D.new()     ## 店の前を原点にした場所
var _wares: Array[Node3D] = []
var _frame: Node3D
var _me: Doll
var _keeper: Doll
var _dummy := Node3D.new()
var _shake := 9.0            ## かかしに当たってからの秒と、強さ
var _force := 0.0
var _fx: Array[Node3D] = []
var _stars: Array[MeshInstance3D] = []
var _coins: Array[MeshInstance3D] = []
var _said := {}              ## この繰り返しで、もう起きたこと
var _round := -1


func _ready() -> void:
	add_child(_set)
	_set.position = AT
	_set.rotation_degrees.y = TURN
	_town = home if home else _make_town()
	for i in Shops.WARES.size():
		_wares.append(Shops.ware(_set, Shops.WARES[i]))
	_make_frame()
	_make_dummy()
	_me = Doll.new()
	_set.add_child(_me)
	_me.dress(look)
	_keeper = Doll.new()
	_set.add_child(_keeper)
	_keeper.dress({ cloth = "a9b6d8", hat = "cap", tint = "4f6f9a", extra = "apron", skin = "e8a45c", head = "bear", eyes = "smile" })
	_keeper.position = Vector3(2.78, 0, 0.75)
	_keeper.way = Vector2(0.35, 1)
	for one: Array in [[Vector3(0, 1.5, 2.6), 1.7, 4.6], [Vector3(5.0, 2.8, 2.4), 2.4, 5.5]]:
		var light := OmniLight3D.new()
		light.position = one[0]
		light.light_color = Color("ffcf98")
		light.light_energy = one[1]
		light.omni_range = one[2]
		_set.add_child(light)
		_lights.append(light)
	for i in 10:
		_stars.append(_plain(Kit.extrude(_star(0.13), 0.04, 0.01), Color("ffe28a"), 0.9))
	for i in 8:
		_coins.append(_plain(Kit.lathe([[0.0, 0.0], [0.12, 0.0], [0.12, 0.045], [0.0, 0.045]], 16), Color("f6c945"), 0.3))
	var layer := CanvasLayer.new()
	layer.layer = 0 if home else 1
	add_child(layer)
	card = _make_card()
	card.shop = self
	layer.add_child(card)
	_step(0.0)


## 店のまわりだけの、軽い街
func _make_town() -> TownTrial:
	TownTrial.evening = true
	Shops.shelf_empty = true
	var town := TownTrial.new()
	add_child(town)
	Shops.shelf_empty = false
	for one in town.get_children():
		if one is Doll:
			var p: Vector3 = _set.transform.affine_inverse() * (one as Doll).position
			if p.x > -4.0 and p.x < 9.5 and p.z > -1.0 and p.z < 12.0:
				one.queue_free()
		if one is OmniLight3D: # 遠くの灯りは消す。映らないのに、描く時間が半分近くかかっていた
			(one as OmniLight3D).visible = (_set.transform.affine_inverse() * (one as OmniLight3D).position).length() < 16.0
		if one is DirectionalLight3D: # 近くしか映さないので、影も近くだけ
			(one as DirectionalLight3D).directional_shadow_max_distance = 45.0
	return town


func _make_card() -> ShopCard:
	return ShopCard.new()


func _plain(mesh: Mesh, color: Color, glow: float) -> MeshInstance3D:
	var one := Kit.put(_set, mesh, Vector3(0, -50, 0), Kit.paint(color, 0, Color.WHITE, 1.0, 0.0, glow))
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return one


static func _star(r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 10:
		out.append(Vector2.from_angle(PI / 2.0 + TAU * i / 10.0) * (r if i % 2 == 0 else r * 0.46))
	return out


func _make_frame() -> void:
	_frame = Node3D.new()
	_set.add_child(_frame)
	var gold := Kit.paint(Color("ffd84a"), 0, Color.WHITE, 1.0, 0.0, 0.9)
	for s: float in [-1.0, 1.0]:
		Kit.put(_frame, Kit.block(Vector3(0.045, 0.8, 0.06), 0.02), Vector3(s * 0.262, 0.36, 0), gold)
		Kit.put(_frame, Kit.block(Vector3(0.57, 0.045, 0.06), 0.02), Vector3(0, 0.36 + s * 0.4, 0), gold)


## 練習用のかかし。何が当たっても、揺れて元に戻る
func _make_dummy() -> void:
	_set.add_child(_dummy)
	_dummy.position = DUMMY
	var straw := Kit.paint(Color("e3bf74"), 4, Color("d0a457"), 3.0, 0.1)
	var wood := Kit.paint(Color("9c6b48"))
	Kit.put(_set, Kit.lathe([[0.0, 0.0], [0.42, 0.0], [0.36, 0.1], [0.0, 0.12]], 24), DUMMY, wood)
	Kit.put(_dummy, Kit.lathe([[0.06, 0.0], [0.06, 1.0]], 12), Vector3.ZERO, wood)
	Kit.put(_dummy, Kit.lathe([[0.0, 0.3], [0.2, 0.3], [0.33, 0.5], [0.3, 0.8], [0.12, 0.98], [0.0, 1.0]], 26), Vector3.ZERO, straw)
	Kit.put(_dummy, Kit.lathe([[0.045, -0.62], [0.045, 0.62]], 10), Vector3(0, 0.78, 0), wood, Vector3(0, 0, 90))
	for s: float in [-1.0, 1.0]:
		Kit.put(_dummy, Kit.lathe([[0.11, 0.0], [0.07, 0.13], [0.0, 0.13]], 14), Vector3(s * 0.66, 0.78, 0), straw, Vector3(0, 0, s * 90))
	Kit.put(_dummy, Kit.ball(0.27), Vector3(0, 1.2, 0), Kit.paint(Color("f0dfc0")))
	for s: float in [-1.0, 1.0]: # ばってんの目
		for k: float in [-45.0, 45.0]:
			Kit.put(_dummy, Kit.block(Vector3(0.1, 0.022, 0.02), 0.008), Vector3(-0.09 + s * 0.09, 1.23, sqrt(0.0725 - pow(-0.09 + s * 0.09, 2.0))), Kit.paint(Color("5a4048")), Vector3(0, -20 + s * 18, k))
	Kit.put(_dummy, Kit.lathe([[0.0, 0.0], [0.4, 0.0], [0.42, 0.03], [0.22, 0.07], [0.17, 0.25], [0.0, 0.3]], 26), Vector3(0, 1.38, 0), Kit.paint(Color("c98a4a")), Vector3(-6, 0, 5))
	for i in 3: # 的
		Kit.put(_dummy, Kit.lathe([[0.0, 0.0], [0.17 - i * 0.055, 0.0], [0.17 - i * 0.055, 0.015], [0.0, 0.015]], 24), Vector3(-0.02, 0.66, 0.31 + i * 0.008), Kit.paint(Color("fffaf0") if i % 2 else Color("e0604c")), Vector3(90, 0, 0))


# ---- 進める ----

func _process(delta: float) -> void:
	_step(delta)


func _unhandled_input(event: InputEvent) -> void:
	var side := int(event.is_action_pressed(&"ui_right")) - int(event.is_action_pressed(&"ui_left"))
	var down := int(event.is_action_pressed(&"ui_down")) - int(event.is_action_pressed(&"ui_up"))
	if clock < ARRIVE:
		return
	if side != 0 or down != 0:
		_hands = true
		var next := maxi(cursor, 0) + side + down * 8
		if next >= 0 and next < Shops.WARES.size() and (down != 0 or next / 8 == maxi(cursor, 0) / 8):
			pick(next)
	elif event.is_action_pressed(&"ui_accept") and cursor >= 0:
		_hands = true
		buy()


func pick(i: int) -> void:
	if i == cursor:
		return
	cursor = i
	since = 0.0
	_round = -1
	_clear()
	_me.move = &""
	_me.airborne = false
	_me.hold("")


func buy() -> bool:
	var id: String = Shops.WARES[cursor]
	if owned.has(id) or money < PRICE:
		return false
	owned[id] = true
	money -= PRICE
	bought_at = clock
	_clear()
	_keeper.play(&"cheer")
	_me.airborne = false
	_me.play(&"cheer")
	return true


func _step(delta: float) -> void:
	var before := clock
	clock += delta
	since += delta
	_shake += delta
	if not _hands:
		for one: Array in PLAN:
			if before < one[0] and clock >= one[0]:
				pick(one[1])
		if before < BUY and clock >= BUY:
			buy()
	_show_camera()
	_show_shelf(delta)
	var glad := clock - bought_at if bought_at >= 0.0 else 99.0
	if clock < ARRIVE:
		var t := 1.0 - pow(1.0 - clock / ARRIVE, 1.5)
		_me.position = from_at.lerp(STAND, t)
		_me.way = Vector2(STAND.x - from_at.x, STAND.z - from_at.z) if t < 0.95 else Vector2(1, 0.4)
		_me.speed = 1.0 if t < 0.95 else 0.0
	elif cursor >= 0 and glad > 1.7:
		_try_out(delta)
	_dummy.rotation.z = -_force * 0.5 * exp(-_shake * 3.2) * sin(_shake * 13.0 + 0.5)
	_dummy.rotation.x = -_force * 0.12 * exp(-_shake * 3.2) * sin(_shake * 9.0)
	for i in _stars.size():
		_stars[i].visible = _shake < 0.45 and i < 4 + int(_force * 6.0)
		var a := i * 2.4
		var out := (0.35 + 0.75 * _force) * (1.0 - exp(-_shake * 7.0))
		_stars[i].position = DUMMY + Vector3(-0.2 + cos(a) * out, 0.85 + sin(a) * out, 0.45)
		_stars[i].rotation.z = _shake * 6.0 + i
		_stars[i].scale = Vector3.ONE * maxf(0.01, (1.0 - _shake / 0.45) * (0.7 + 0.8 * _force))
	for i in _coins.size(): # 買うと、金貨が店の人へ飛ぶ
		var t := (glad - i * 0.05) / 0.5
		_coins[i].visible = t > 0.0 and t < 1.0
		_coins[i].position = (_me.position + Vector3(0, 0.8, 0.3)).lerp(_keeper.position + Vector3(0, 0.6, 0.3), clampf(t, 0.0, 1.0)) + Vector3(0, sin(clampf(t, 0.0, 1.0) * PI) * 1.1, 0)
		_coins[i].rotation = Vector3(t * 9.0, 0, i)
	card.queue_redraw()


func _show_camera() -> void:
	var near := smoothstep(0.0, ARRIVE + 0.2, clock)
	var from := Vector3(1.6, 5.0, 16.0).lerp(Vector3(2.5, 2.8, 11.0), near)
	var to := Vector3(1.6, 1.7, 0.0).lerp(Vector3(2.5, 1.2, 0.0), near)
	_town.view(_set.transform * from, _set.transform * to, lerpf(34.0, 32.0, near), 0.0)


func _show_shelf(delta: float) -> void:
	var glad := clock - bought_at if bought_at >= 0.0 else 99.0
	for i in _wares.size():
		var on := i == cursor
		var one := _wares[i]
		var goal := Shops.slot(i) + (Vector3(0, 0.05, 0.3) if on else Vector3.ZERO)
		one.position = one.position.lerp(goal, 1.0 - exp(-delta * 18.0)) if delta > 0.0 else goal
		one.scale = one.scale.lerp(Vector3.ONE * (1.22 if on else 1.0), 1.0 - exp(-delta * 18.0))
		one.rotation.y = sin(since * 2.2) * 0.4 if on else 0.0
		if on and glad < 1.5: # 買った物は、棚から手元へ飛んでくる
			var t := smoothstep(0.05, 0.6, glad)
			one.position = Shops.slot(i).lerp(_me.position + Vector3(0, 1.75, 0.2), t) + Vector3(0, sin(t * PI) * 0.8, 0)
			one.scale = Vector3.ONE * (1.22 + 0.5 * t) * (1.0 - smoothstep(1.25, 1.5, glad) * 0.98)
			one.rotation.y = glad * 5.0
	_frame.visible = cursor >= 0
	if cursor >= 0:
		_frame.position = _frame.position.lerp(Shops.slot(cursor) + Vector3(0, 0, 0.27), 1.0 - exp(-delta * 26.0))
		_frame.scale = Vector3.ONE * (1.0 + 0.02 * sin(since * 6.0))


# ---- 使って見せる。どれも、少し待って繰り返す ----

func _clear() -> void:
	for one in _fx:
		one.queue_free()
	_fx.clear()


func _hit(power: float) -> void:
	_shake = 0.0
	_force = power


func _add(make: Callable) -> Node3D:
	var n := Node3D.new()
	_set.add_child(n)
	make.call(n)
	_fx.append(n)
	return n


## この繰り返しで1回だけ
func _once(at: float, t: float, name: String, act: Callable) -> void:
	if t >= at and not _said.has(name):
		_said[name] = true
		act.call()


func _try_out(delta: float) -> void:
	var id: String = Shops.WARES[cursor]
	var part := id.split("_")
	var ready := since - 0.3
	var close: float = { "sword": 5.12, "mallet": 5.0 }.get(part[0], 3.85)
	if part.size() > 1 and part[1] == "long" and part[0] != "bow":
		close -= 0.3
	if id == "sword_light":
		close += 0.2
	# 立つ所へ、すっと動く
	var gap := close - _me.position.x
	_me.position = Vector3(_me.position.x + gap * (1.0 - exp(-delta * 12.0)), 0, 1.5)
	_me.speed = 1.0 if absf(gap) > 0.12 else 0.0
	_me.way = Vector2(1, 0.42) if gap > -0.12 or absf(gap) < 0.12 else Vector2(-1, 0.42)
	if absf(gap) < 0.12:
		_me.way = Vector2(1, 0.42)
	if ready < 0.0:
		return
	if part.size() > 1 and not _me._tool:
		_me.hold(part[0], part[1])
	var slow: float = { "std": 1.0, "light": 0.72, "long": 1.12, "heavy": 1.4 }.get(part[1], 1.0) if part.size() > 1 else 1.0
	var long: float = { "sword": 2.0, "mallet": 1.75, "bow": 2.1 }.get(part[0], 2.5)
	var turn := int(ready / long)
	var t := fposmod(ready, long)
	if turn != _round:
		_round = turn
		_said.clear()
		_clear()
	match part[0]:
		"sword":
			var gap_s := 0.27 * slow
			_once(0.1, t, "a", func() -> void: _me.play(&"slash_a"))
			_once(0.18, t, "ha", func() -> void: _hit(0.3))
			_once(0.1 + gap_s, t, "b", func() -> void: _me.play(&"slash_b"))
			_once(0.18 + gap_s, t, "hb", func() -> void: _hit(0.35))
			_once(0.12 + gap_s * 2.0, t, "c", func() -> void: _me.play(&"slash_c"))
			_once(0.37 + gap_s * 2.0, t, "hc", func() -> void: _hit(0.75))
		"mallet":
			_once(0.05, t, "a", func() -> void: _me.play(&"swing"))
			_once(0.52, t, "h", func() -> void: _hit(1.0))
		"bow":
			for k in 2:
				var go := 0.05 + k * 0.85 * slow
				_once(go, t, "s%d" % k, func() -> void: _me.play(&"shoot"))
				_once(go + 0.43, t, "arrow%d" % k, func() -> void: _add(_make_arrow))
				if _said.has("arrow%d" % k) and _fx.size() > k:
					_shot(_fx[k], t - go - 0.43, 0.2, 0.0, "hit%d" % k, 0.45)
		_:
			_try_skill(id, t)


func _make_arrow(n: Node3D) -> void:
	Kit.put(n, Kit.lathe([[0.018, 0.0], [0.018, 0.5]], 8), Vector3(-0.5, 0, 0), Kit.paint(Color("a47a56")), Vector3(0, 0, -90))
	Kit.put(n, Kit.lathe([[0.05, 0.0], [0.0, 0.14]], 8), Vector3.ZERO, Kit.paint(Color("dfe4ec")), Vector3(0, 0, -90))
	for a: float in [0.0, 90.0]:
		Kit.put(n, Kit.block(Vector3(0.14, 0.11, 0.01), 0.01), Vector3(-0.46, 0, 0), Kit.paint(Color("e0604c")), Vector3(a, 0, 0))


## 手元からかかしへ飛ぶ。time 秒で届き、high だけ山なり
func _shot(one: Node3D, t: float, time: float, high: float, name: String, power: float) -> bool:
	var go := clampf(t / time, 0.0, 1.0)
	one.position = Vector3(4.5, 0.8, 1.6).lerp(DUMMY + Vector3(-0.25, 0.75, 0.1), go) + Vector3(0, sin(go * PI) * high, 0)
	if go >= 1.0:
		_once(0.0, 1.0, name, func() -> void: _hit(power))
		one.visible = false
	return go >= 1.0


func _boom(n: Node3D) -> void:
	for i in 9:
		var a := TAU * i / 9.0
		Kit.put(n, Kit.ball(0.26), Vector3(cos(a) * 0.34, sin(a) * 0.3, 0.1 * (i % 3)), Kit.paint([Color("ffb04a"), Color("ffe08a"), Color("ff7a45")][i % 3], 0, Color.WHITE, 1.0, 0.0, 0.9))


func _puff(one: Node3D, t: float) -> void:
	one.visible = t < 0.5
	one.scale = Vector3.ONE * maxf(0.01, (0.4 + 2.0 * (1.0 - exp(-t * 9.0))) * (1.0 - smoothstep(0.2, 0.5, t)))


func _try_skill(id: String, t: float) -> void:
	var thing := func(size: float) -> Node3D: return _add(func(n: Node3D) -> void: Shops.charm(n, id).scale = Vector3.ONE * size)
	if id != "wind":
		_once(0.0, t, "cast", func() -> void: _me.play(&"cast"))
	if t < 0.28:
		return
	var s := t - 0.28
	match id:
		"fire", "ice":
			_once(0.28, t, "go", func() -> void: thing.call(1.1))
			var time := 0.42 if id == "fire" else 0.85
			if _shot(_fx[0], s, time, 0.0, "hit", 0.6 if id == "fire" else 0.25):
				_once(0.0, 1.0, "stay", func() -> void: # 燃える火、または体に付いた氷
					for i in 4:
						_add(func(n: Node3D) -> void: Shops.charm(n, id)))
				for i in 4:
					var one := _fx[1 + i]
					one.position = DUMMY + Vector3([-0.3, 0.22, -0.05, 0.12][i], [0.3, 0.42, 0.95, 0.1][i], 0.28)
					one.scale = Vector3.ONE * maxf(0.01, ([0.8, 0.7, 0.6, 0.9][i] * (1.0 + (0.18 * sin(t * 16.0 + i * 2.0) if id == "fire" else 0.0))) * (1.0 - smoothstep(1.8, 2.15, t)))
			else:
				_fx[0].rotation.z = -PI / 2.0 if id == "fire" else s * 8.0
		"thunder":
			_once(0.42, t, "bolt", func() -> void:
				var bolt: Node3D = thing.call(1.0)
				bolt.position = DUMMY + Vector3(0, 0.6, 0.3)
				bolt.scale = Vector3(2.2, 4.0, 1.0)
				_hit(0.5))
			if not _fx.is_empty():
				_fx[0].visible = t < 0.72 and fposmod(t, 0.1) < 0.07
		"bomb":
			_once(0.28, t, "go", func() -> void: thing.call(1.0))
			if _shot(_fx[0], s, 0.5, 0.9, "hit", 1.5):
				_once(0.0, 1.0, "boom", func() -> void: _add(_boom).position = DUMMY + Vector3(-0.1, 0.7, 0.3))
				_puff(_fx[1], s - 0.5)
			_fx[0].rotation.z = -s * 9.0
		"gravity":
			_once(0.28, t, "go", func() -> void: thing.call(1.2))
			_fx[0].position = Vector3(4.5, 0.7, 1.7).lerp(Vector3(5.6, 0.75, 1.7), minf(s / 0.3, 1.0))
			_fx[0].scale = Vector3.ONE * (1.0 + 0.7 * smoothstep(0.3, 0.6, s)) * (1.0 - smoothstep(1.7, 1.9, s) * 0.98)
			_fx[0].rotation.y = s * 7.0
			if s > 0.35 and s < 1.75: # 玉の方へ引っぱられて傾く
				_dummy.rotation.z = 0.0
				_shake = 0.0
				_force = -0.95
		"trap":
			_once(0.28, t, "go", func() -> void: thing.call(1.5))
			_fx[0].position = Vector3(4.5, 0.5, 1.7).lerp(DUMMY + Vector3(-0.1, 0.02, 0.5), minf(s / 0.4, 1.0)) + Vector3(0, sin(minf(s / 0.4, 1.0) * PI) * 0.5, 0)
			_fx[0].scale = Vector3(1, 1.0 + 2.6 * smoothstep(0.75, 0.82, s) * (1.0 - smoothstep(1.7, 1.9, s)), 1)
			_once(1.05, t, "snap", func() -> void: _hit(0.4))
		"wall":
			_once(0.28, t, "go", func() -> void: thing.call(3.0))
			_fx[0].position = Vector3(5.25, -1.3 * (1.0 - (1.0 - exp(-s * 12.0)) * (1.0 - smoothstep(1.7, 1.95, s))), 1.5)
			_fx[0].rotation.y = PI / 2.0 - 0.5
		"shield":
			_once(0.28, t, "go", func() -> void:
				_add(func(n: Node3D) -> void:
					var m := StandardMaterial3D.new()
					m.albedo_color = Color(0.55, 0.76, 1.0, 0.32)
					m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					m.emission_enabled = true
					m.emission = Color("6fb4ff")
					m.emission_energy_multiplier = 0.4
					Kit.put(n, Kit.ball(0.86), Vector3.ZERO, m).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
				thing.call(1.4))
			_fx[0].position = _me.position + Vector3(0, 0.68, 0)
			_fx[1].position = _me.position + Vector3(0.62, 0.42, 0.3)
			for one in _fx:
				one.scale = Vector3.ONE * maxf(0.01, (1.0 - exp(-s * 11.0) * cos(s * 16.0)) * (1.0 - smoothstep(1.75, 1.95, s)))
		"wind": # 高く跳ぶ
			_once(0.28, t, "go", func() -> void: thing.call(2.4))
			var up := clampf((t - 0.4) / 1.1, 0.0, 1.0)
			_me.position.y = 4.0 * up * (1.0 - up) * 1.75
			_me.airborne = up > 0.0 and up < 1.0
			_me.rise = 9.0 * (1.0 - 2.0 * up)
			_fx[0].position = _me.position + Vector3(0, -0.15, 0)
			_fx[0].rotation.y = s * 11.0
			_fx[0].scale = Vector3.ONE * maxf(0.01, minf(s * 5.0, 1.0) * (1.0 - smoothstep(1.4, 1.6, s)))
		"decoy":
			_once(0.28, t, "go", func() -> void: thing.call(1.4))
			_fx[0].position = Vector3(4.5, 0.6, 1.7).lerp(DUMMY + Vector3(-0.72, 0, 0.35), minf(s / 0.35, 1.0)) + Vector3(0, sin(minf(s / 0.35, 1.0) * PI) * 0.5, 0)
			_fx[0].visible = s < 1.05
			_fx[0].scale = Vector3.ONE * (1.0 + 0.12 * sin(s * 26.0) * smoothstep(0.7, 0.9, s))
			if s > 1.05:
				_once(0.0, 1.0, "boom", func() -> void:
					_add(_boom).position = DUMMY + Vector3(-0.6, 0.45, 0.4)
					_hit(1.1))
				_puff(_fx[1], s - 1.05)
