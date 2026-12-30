class_name PlayPlace
extends Node3D
## 歩ける場所（街、食堂）の土台。主人公の歩き、カメラの追い方、画面の点の計算。

signal leave(where: StringName)

const WALK := 5.2
const RUN := 9.0
const HERO := { cloth = "eee0c4", hat = "cap", tint = "e0604c", extra = "scarf", head = "round", eyes = "tall" }

var card: PlayCard
var sound: PlaySound
var me: Doll
var land := Strider.new()
var clock := 0.0
var busy := false            ## 幕が閉じている間は、操作を受けない
var _smiles := {}
var _hop := 0.0              ## 小さく跳ぶ、残り秒
var _pace := 0.0
var _said: Array = []        ## 街や店内での、ひとこと。[人, 言葉, 残り秒, 出てからの秒]


func eye() -> Camera3D:
	return null


## 場面が替わる丸い幕の、中心にする所
func focus() -> Vector3:
	return me.position + Vector3(0, 0.7, 0)


func _make_hero(big := 1.0) -> void:
	me = add_doll(HERO, big)


func add_doll(look: Dictionary, big: float) -> Doll:
	var one := Doll.new()
	add_child(one)
	one.dress(look)
	one.scale = Vector3.ONE * big
	one.set_process(false)
	add_smile(one)
	return one


func add_smile(one: Doll) -> void:
	var out := []
	for x: float in [-1.0, 1.0]:
		var e := one._make_eye(x, "smile")
		e.visible = false
		out.append(e)
	_smiles[one] = out


func smile(one: Doll, on: bool) -> void:
	for e: Node3D in _smiles[one]:
		e.visible = on
	for e: Node3D in one._eyes:
		e.visible = not on


static func toward(from: Vector3, to: Vector3) -> Vector2:
	return Vector2(to.x - from.x, to.z - from.z).normalized()


## 景色の点が、画面のどこに見えるか
func on_screen(at: Vector3) -> Vector2:
	var c := eye()
	var full := card.get_viewport_rect().size
	var p := c.global_transform.affine_inverse() * at
	var far := full.y / 2.0 / tan(deg_to_rad(c.fov / 2.0)) / maxf(0.1, -p.z)
	return Vector2(full.x / 2.0 + p.x * far, full.y / 2.0 - p.y * far)


func confirm() -> bool:
	return not busy and Input.is_action_just_pressed(&"ui_accept")


## 歩く。戻り値は、動いたか
func walk(delta: float) -> bool:
	var push := Vector2.ZERO if busy else Input.get_vector(&"left", &"right", &"up", &"down", 0.25)
	var fast := Input.is_action_pressed(&"dash")
	var at := Vector2(me.position.x, me.position.z)
	var went := false
	if push.length() > 0.1:
		me.way = push.normalized()
		var next := land.move(at, push.limit_length(1.0) * (RUN if fast else WALK) * delta)
		went = next.distance_to(at) > 0.004
		at = next
	me.speed = 1.0 if went else 0.0
	_hop = maxf(0.0, _hop - delta)
	var up := 0.0
	me.airborne = _hop > 0.0
	if me.airborne:
		var u := 1.0 - _hop / 0.34
		up = 2.6 * u * (1.0 - u)
		me.rise = 10.0 * (1.0 - 2.0 * u)
	var ground: float = land.height.call(at)
	me.position = Vector3(at.x, ground + up, at.y)
	me._process(delta * (1.5 if fast else 1.12))
	if went and not me.airborne:
		_pace -= delta
		if _pace <= 0.0:
			_pace = 0.21 if fast else 0.29
			sound.hit("step", randf_range(0.9, 1.12), 0.35)
	return went


func hop() -> void:
	if _hop <= 0.0:
		_hop = 0.34
		sound.hit("hop", randf_range(0.95, 1.08), 0.5)


## ひとこと言わせる
func say(one: Doll, words: Array, long := 2.8) -> void:
	_said = _said.filter(func(s: Array) -> bool: return s[0] != one)
	_said.append([one, words, long, 0.0])
	voice(one, words)


func voice(one: Doll, words: Array) -> void:
	var size_now := one.scale.x * one.global_transform.basis.get_scale().x / maxf(one.scale.x, 0.01)
	sound.hit("voice%d" % (1 + ("".join(words)).length() % 4), clampf(1.55 - 0.5 * size_now, 0.85, 1.4), 0.8)


func over(one: Doll) -> Vector2:
	return on_screen(one.global_position + Vector3(0, 1.62 * one.scale.y, 0)) + Vector2(60, 0)


func show_said(delta: float) -> Array:
	var out := []
	for s: Array in _said:
		s[2] -= delta
		s[3] += delta
		out.append([over(s[0]), s[1], smoothstep(0.0, 0.12, s[3]) * smoothstep(0.0, 0.14, s[2])])
	_said = _said.filter(func(s: Array) -> bool: return s[2] > 0.0)
	return out
