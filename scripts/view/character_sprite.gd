class_name CharacterSprite
extends AnimatedSprite2D
## 歩き・待機・落下の見た目だけを扱う。位置・当たり判定・技には関与しない。
## 再生は既存の60Hz更新に合わせるので、中断画面を開くと絵も止まる。

## 番号順に、ルカ、ノエル、ガルド、ネロ
const LIBRARIES := [
	preload("res://art/characters/flutter/frames.tres"),
	preload("res://art/characters/noel/frames.tres"),
	preload("res://art/characters/gard/frames.tres"),
	preload("res://art/characters/nero/frames.tres"),
]
## 帽子や冠をかぶるとき用の、頭に何もない絵
const BARE := [
	preload("res://art/characters/flutter/frames.tres"),
	preload("res://art/characters/noel_bare/frames.tres"),
	preload("res://art/characters/gard_bare/frames.tres"),
	preload("res://art/characters/nero_bare/frames.tres"),
]
const FRAME_SIZE := Vector2(96, 96)
const FOOT_ORIGIN := Vector2(48, 88)
const ART_HEIGHT := 72.0
const DISPLAY_HEIGHT := 32.0
const FALL_LOOP_START := 3  ## 落下の最初の3コマで持ち上がり、残りで揺れる

const HEAD_AREA := Rect2(26, 3, 46, 54)
const HEAD_MIDDLE := Vector2(22, 33.5)  ## 切り出した絵の中での、頭の中心

static var _heads := {}

var _clock := 0.0
var _costumes: Array[Costume] = []


## 画面の表示に使う、頭と首元だけの絵
static func head(look: int, bare := false) -> AtlasTexture:
	var key := look + (10 if bare else 0)
	if _heads.has(key):
		return _heads[key]
	var cut := AtlasTexture.new()
	var frame: AtlasTexture = (BARE if bare else LIBRARIES)[look].get_frame_texture(&"idle", 0)
	cut.atlas = frame.atlas
	cut.region = HEAD_AREA
	_heads[key] = cut
	return cut


func setup(player_id: int, worn := {}) -> void:
	name = "CharacterSprite"
	sprite_frames = (BARE if worn.has(&"head") else LIBRARIES)[player_id]
	if not worn.is_empty():
		_costumes = Costume.attach(self, worn)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	centered = true
	offset = Vector2(FRAME_SIZE.x * 0.5, FRAME_SIZE.y * 0.5) - FOOT_ORIGIN
	position = Vector2(0, Mover.HALF_H * Maze.PIXELS)
	scale = Vector2.ONE * DISPLAY_HEIGHT / ART_HEIGHT
	# 時計はadvance()だけが進める。AnimatedSprite2D自身の自動再生は使わない。
	process_mode = Node.PROCESS_MODE_DISABLED
	animation = &"idle"
	pause()
	# 親が描く技・HP・被弾状態より奥に置く。
	show_behind_parent = true


func advance(body: Fighter, squash: float, reset := false, frozen := false) -> void:
	var moving := body.on_ground and absf(body.vx) > 1.0
	var next: StringName = &"walk" if moving else &"idle"
	var falling := sprite_frames.has_animation(&"fall") and not body.on_ground and not body.on_vine and not body.crawling and body.vy > 2.0 and body.act not in [&"dash", &"hook"]
	if falling:
		next = &"fall"
	if reset or animation != next:
		_clock = 0.0
		animation = next
	# 落下画像のあるキャラは再生。それ以外の空中・登り・攻撃は仮の静止表示。
	var held := ((not body.on_ground or body.act != &"") and not falling) or body.on_vine or body.crawling or body.frost > 0 or body.stun > 0
	if held:
		_clock = 0.0
	elif not frozen:
		_clock += Mover.STEP
	var fps := sprite_frames.get_animation_speed(next)
	var count := sprite_frames.get_frame_count(next)
	var phase := fposmod(_clock * fps, float(count))
	if falling:
		phase = _clock * fps
		var loop_start := mini(FALL_LOOP_START, count - 1)
		if phase >= loop_start:
			phase = loop_start + fposmod(phase - loop_start, float(count - loop_start))
	set_frame_and_progress(floori(phase), phase - floorf(phase))
	flip_h = body.face < 0
	_apply_pose(body, squash)
	for layer in _costumes:
		layer.follow(self)


## 見た目だけの溜め・振り抜き。攻撃の発生や移動座標は変えない。
func _apply_pose(body: Fighter, squash: float) -> void:
	position = Vector2(0, Mover.HALF_H * Maze.PIXELS)
	var shape := Vector2(1.0 - squash * 0.6, 1.0 + squash)
	var lean := clampf(body.vx * 0.012, -0.12, 0.12)
	var t := float(body.act_time)
	match body.act:
		&"slash", &"combo":
			var beat := fmod(t, 8.0) if body.act == &"combo" else t
			if beat < 4.0:
				lean -= body.face * 0.12
				position.x = -body.face * 1.0
				shape *= Vector2(0.94, 1.03)
			else:
				var release := maxf(0.0, 1.0 - (beat - 4.0) / 7.0)
				lean += body.face * 0.18 * release
				position.x = body.face * 2.5 * release
				shape *= Vector2(1.0 + 0.12 * release, 1.0 - 0.06 * release)
		&"hammer":
			if t < 27.0:
				var windup := t / 27.0
				lean -= body.face * 0.16 * windup
				position.x = -body.face * 2.0 * windup
				shape *= Vector2(1.0 - 0.08 * windup, 1.0 + 0.05 * windup)
			else:
				var release := maxf(0.0, 1.0 - (t - 27.0) / 18.0)
				lean += body.face * 0.20 * release
				position.x = body.face * 3.0 * release
				shape *= Vector2(1.0 + 0.18 * release, 1.0 - 0.18 * release)
		&"spear":
			if body.diving:
				shape *= Vector2(0.86, 1.14)
			elif t < 7.0:
				position.x = -body.face * 3.0 * t / 7.0
				lean -= body.face * 0.08 * t / 7.0
			else:
				var release := maxf(0.0, 1.0 - (t - 7.0) / 10.0)
				position.x = body.face * 4.0 * release
				lean += body.face * 0.16 * release
				shape *= Vector2(1.0 + 0.14 * release, 1.0 - 0.08 * release)
		&"claw":
			var beat := fmod(t + 2.0, 6.0) / 6.0
			position.x = body.face * 2.5 * (1.0 - beat)
			lean += body.face * 0.16 * (1.0 - beat)
		&"iai":
			if t < 15.0: # 腰を落として溜める
				shape *= Vector2(1.0 + 0.10 * t / 15.0, 1.0 - 0.16 * t / 15.0)
				lean -= body.face * 0.10 * t / 15.0
			elif t < 24.0:
				shape *= Vector2(1.4, 0.72)
				lean += body.face * 0.12
			else:
				lean += body.face * 0.14 * maxf(0.0, 1.0 - (t - 24.0) / 16.0)
		&"bow":
			var pull := minf(t / 6.0, 1.0) if t <= 6.0 else maxf(0.0, 1.0 - (t - 6.0) / 8.0)
			position.x = -body.face * pull * 2.0
			lean -= body.face * pull * 0.09
		&"fire", &"ice", &"thunder", &"gravity":
			var release := maxf(0.0, 1.0 - absf(t - 10.0) / 9.0)
			position.x = body.face * release * 1.8
			lean += body.face * release * 0.08
		&"bomb", &"trap", &"poison", &"boomerang":
			var toss := -t / 5.0 if t < 5.0 else maxf(0.0, 1.0 - (t - 5.0) / 8.0)
			lean += body.face * toss * 0.14
			position.x = body.face * toss * 1.5
	if body.act == &"dash":
		shape = Vector2(1.5, 0.65)
	elif body.crawling:
		shape = Vector2(0.95, 0.75)
	scale = shape * DISPLAY_HEIGHT / ART_HEIGHT
	rotation = lean
