class_name PlayShop
extends ShopTrial
## 遊べる街の道具屋。棚・試し・買ったときの動きは ShopTrial のまま、街の中に置いて、本物のお金で買う。
## 買った物はその場で持つ。持っている武器1つとスキル2つが、そのままダンジョンへ持っていく物になる。

var place: PlayTown
var eye_at := Vector3.ZERO       ## 今のカメラ。店を出たら、ここから街のカメラへ戻る
var look_at_now := Vector3.ZERO
var push := 9.0                  ## 決定を押してからの秒
var changed := [9.0, 9.0, 9.0]   ## 武器・スキル1・スキル2が、替わってからの秒
var poor := 9.0                  ## お金が足りずに買えなかった時からの秒
var up := 0.0                    ## 紙の出方
var _eye_from := Vector3.ZERO
var _look_from := Vector3.ZERO
var _open := false
var _leaving := -1.0             ## 店を出る動き。0→1。入ってきた道を、カメラごと戻る
var _leave_from := Vector3.ZERO


## 店の人の、街の中での場所
func keeper_at() -> Vector3:
	return AT + Vector3(2.78, 0, 0.75).rotated(Vector3.UP, deg_to_rad(TURN))


func _ready() -> void:
	super()
	_hands = true
	_me.visible = false
	_frame.visible = false
	for light in _lights:
		light.set_meta("full", light.light_energy)
		light.light_energy = 0.0


func _make_card() -> ShopCard:
	return PlayShopCard.new()


func _process(_delta: float) -> void: # 進めるのは PlayTown
	pass


func _unhandled_input(_event: InputEvent) -> void:
	pass


## 街の me の場所から、店の前へ歩いて入る
func open_up(at: Vector3, eye: Vector3, to: Vector3) -> void:
	_open = true
	clock = 0.0
	since = 0.0
	bought_at = -1.0
	cursor = -1
	owned = PlayState.owned
	from_at = _set.transform.affine_inverse() * at
	_eye_from = eye
	_look_from = to
	_me.visible = true
	_me.position = from_at
	_me.airborne = false
	_me.hold("")


func stand() -> Vector3:
	var at := _set.transform * _me.position
	return Vector3(at.x, 0, at.z)


func way() -> Vector2:
	return _me.way.normalized().rotated(-deg_to_rad(TURN)) # 店の前の向きから、街の向きへ


## 戻り値は、まだ店の前にいるか
func tick(delta: float) -> bool:
	push += delta
	poor += delta
	for i in 3:
		changed[i] += delta
	if _leaving >= 0.0:
		return _walk_away(delta)
	if clock >= ARRIVE:
		if cursor < 0:
			pick(Shops.WARES.find(PlayState.arm))
		if not place.busy:
			_read_keys()
	if _leaving >= 0.0:
		return true
	_step(delta)
	if clock < ARRIVE: # 店の人の前を、よけて通る
		_me.position.z += 1.1 * sin(PI * (1.0 - pow(1.0 - clock / ARRIVE, 1.5)))
	up = smoothstep(ARRIVE - 0.2, ARRIVE + 0.1, clock)
	for light in _lights:
		light.light_energy = light.get_meta("full") * up
	return true


func _walk_away(delta: float) -> bool:
	clock += delta
	_leaving = minf(1.0, _leaving + delta / 0.9)
	var t := smoothstep(0.0, 1.0, _leaving)
	var before := _me.position
	_me.position = _leave_from.lerp(from_at, t) + Vector3(0, 0, 1.1 * sin(PI * t))
	_me.speed = 1.0
	_me.way = Vector2(_me.position.x - before.x, _me.position.z - before.z)
	_show_shelf(delta)
	_look(1.0 - t)
	up = 1.0 - smoothstep(0.0, 0.4, _leaving)
	for light in _lights:
		light.light_energy = light.get_meta("full") * (1.0 - t)
	for one: MeshInstance3D in _stars + _coins:
		one.visible = false
	card.queue_redraw()
	if _leaving < 1.0:
		return true
	_close_up()
	return false


func _read_keys() -> void:
	if Input.is_action_just_pressed(&"pause") or Input.is_action_just_pressed(&"dash"):
		place.sound.hit("ok", 0.8)
		_leaving = 0.0
		_leave_from = _me.position * Vector3(1, 0, 1)
		_clear()
		cursor = -1
		_shake = 9.0
		_force = 0.0
		_me.move = &""
		_me.airborne = false
		_me.hold("")
		return
	var side := int(Input.is_action_just_pressed(&"right")) - int(Input.is_action_just_pressed(&"left"))
	var down := int(Input.is_action_just_pressed(&"down")) - int(Input.is_action_just_pressed(&"up"))
	if side != 0 or down != 0:
		var next := beside(cursor, side, down)
		if next != cursor:
			place.sound.hit("move")
			pick(next)
	elif Input.is_action_just_pressed(&"magic1"):
		_take(0)
	elif Input.is_action_just_pressed(&"magic2"):
		_take(1)
	elif place.confirm():
		push = 0.0
		if owned.has(Shops.WARES[cursor]):
			_take(-1)
		elif not buy():
			poor = 0.0
			place.sound.hit("no")


## 隣の品物。下の段の右端は2つ分空いているので、そこへは一番近い物を選ぶ
static func beside(from: int, side: int, down: int) -> int:
	var column := clampi(from % 8 + side, 0, 7)
	var row := clampi(from / 8 + down, 0, 2)
	return mini(row * 8 + column, Shops.WARES.size() - 1)


## 持っている品を、ダンジョンへ持っていく物にする。slot は 0・1=スキルの枠 -1=おまかせ
func _take(slot: int) -> void:
	var id: String = Shops.WARES[cursor]
	if not owned.has(id) or slot >= 0 and id.contains("_"):
		return
	if _equip(id, slot):
		place.sound.hit("equip")


func _equip(id: String, slot := -1) -> bool:
	var before := PlayState.skills.duplicate()
	if not PlayState.equip(id, slot):
		return false
	if id.contains("_"):
		changed[0] = 0.0
	for i in 2:
		if before[i] != PlayState.skills[i]:
			changed[i + 1] = 0.0
	return true


func buy() -> bool:
	var id: String = Shops.WARES[cursor]
	money = PlayState.money
	if not super():
		return false
	PlayState.money = money
	place.card.money_beat = 1.0
	_equip(id)
	place.sound.hit("coin")
	place.sound.hit("pile", 1.1, 0.5)
	place.sound.hit("joy", 1.0, 0.35)
	return true


func _close_up() -> void:
	_open = false
	_leaving = -1.0
	_clear()
	_me.visible = false
	_frame.visible = false
	cursor = -1
	up = 0.0
	_shake = 9.0
	_dummy.rotation = Vector3.ZERO
	for one: MeshInstance3D in _stars + _coins:
		one.visible = false
	for light in _lights:
		light.light_energy = 0.0
	for i in _wares.size():
		_wares[i].position = Shops.slot(i)
		_wares[i].scale = Vector3.ONE
		_wares[i].rotation = Vector3.ZERO
	card.queue_redraw()


func _show_camera() -> void:
	if not _open:
		return
	_look(smoothstep(0.0, ARRIVE, clock))


func _look(near: float) -> void:
	eye_at = _eye_from.lerp(_set.transform * Vector3(2.5, 2.8, 11.0), near)
	look_at_now = _look_from.lerp(_set.transform * Vector3(2.5, 1.2, 0.0), near)
	_town.view(eye_at, look_at_now, lerpf(36.0, 32.0, near))


# ---- 試しの音 ----

const SOUNDS := {
	"sword": { "a": "slash", "b": "slash", "c": "sword_big" }, "mallet": { "a": "swing" }, "bow": { "arrow0": "bow", "arrow1": "bow" },
	"fire": { "go": "fire" }, "ice": { "go": "ice", "stay": "freeze" }, "thunder": { "bolt": "thunder" }, "bomb": { "go": "throw", "boom": "boom" },
	"gravity": { "go": "gravity" }, "trap": { "go": "throw", "snap": "snap" }, "wall": { "go": "thud" }, "shield": { "go": "guard" },
	"wind": { "go": "dash" }, "decoy": { "go": "throw", "boom": "boom" } }


## 同じ試しが繰り返されるので、2回目からは小さくする
func _once(at: float, t: float, name: String, act: Callable) -> void:
	var fresh := t >= at and not _said.has(name)
	super(at, t, name, act)
	if fresh and _open:
		var what: String = SOUNDS[Shops.WARES[cursor].get_slice("_", 0)].get(name, "")
		if what != "":
			place.sound.hit(what, randf_range(0.97, 1.04), 0.6 if _round == 0 else 0.22)


func _hit(power: float) -> void:
	super(power)
	if _open:
		place.sound.hit("heavy" if power >= 0.7 else "hit", 1.0, 0.5 if _round == 0 else 0.18)
