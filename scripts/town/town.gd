class_name Town
extends Node2D
## 宝物庫の門の前の夜市。試合の合間に歩く、小さな街。毎回同じ形で、動きは試合と同じ計算（Mover）を使う。
## 門=次の試合、壁画=お題、仕立て屋=着る物。看板のない井戸の底に、骸骨の王様の賭場がある。

signal chosen(place: StringName)  ## 近くで決定を押した

const WIDTH := 66
const HEIGHT := 40
const GROUND := 16    ## 地面の、一番上の岩の行
const DEN_TOP := 28   ## 地下の賭場の、天井の下の行
const DEN_FLOOR := 35
const START := Vector2(32.5, 15.5)
const DARK := Color(0.66, 0.66, 0.82)

## 近づくと、できることが出る場所。at は印を出す所（マス）
const PLACES := [
	{ key = &"mural", from = 22.5, to = 30.5, under = false, at = Vector2(27, 7.2), text = "壁画" },
	{ key = &"gate", from = 34.5, to = 39.5, under = false, at = Vector2(37, 9.6), text = "次の試合へ" },
	{ key = &"tailor", from = 50.0, to = 57.0, under = false, at = Vector2(53.5, 10.2), text = "仕立て屋" },
	{ key = &"king", from = 16.5, to = 25.0, under = true, at = Vector2(20.5, 29.6), text = "王様と勝負" },
]

var maze: Maze
var me: Fighter
var locker: Locker

var _view: FighterView
var _camera: FollowCamera
var _effects: Effects
var _back: TownBack
var _front: Node2D
var _board: Control
var _clock := 0


static func make_map() -> Maze:
	var m := Maze.blank(WIDTH, HEIGHT)
	m.rooms.append({ type = "街", x = 2, y = 2, w = WIDTH - 4, h = GROUND - 2 })
	m.rooms.append({ type = "賭場", x = 4, y = DEN_TOP, w = 24, h = DEN_FLOOR - DEN_TOP })
	m.box(2, 2, WIDTH - 3, GROUND - 1, Maze.Tile.EMPTY, 0)
	m.box(4, DEN_TOP, 27, DEN_FLOOR - 1, Maze.Tile.EMPTY, 1)
	m.box(9, GROUND, 10, DEN_TOP - 1, Maze.Tile.EMPTY, 1)          # 井戸の中
	m.box(8, GROUND - 1, 8, GROUND - 1, Maze.Tile.ROCK, 0)         # 井戸のふち
	m.box(11, GROUND - 1, 11, GROUND - 1, Maze.Tile.ROCK, 0)
	m.box(10, GROUND - 1, 10, DEN_FLOOR - 3, Maze.Tile.VINE, 1)    # 帰りの縄
	m.box(50, 11, 56, 11, Maze.Tile.PLANK, 0)                      # 仕立て屋の屋根
	m.box(43, 13, 45, 13, Maze.Tile.PLANK, 0)                      # 積んだ木箱
	m.box(15, 12, 18, 12, Maze.Tile.PLANK, 0)                      # 荷車の幌
	return m


func setup(profile: Locker, look: int, effects: Effects, camera: FollowCamera) -> void:
	locker = profile
	_effects = effects
	_camera = camera
	maze = make_map()
	_back = TownBack.new()
	_back.town = self
	add_child(_back)
	me = Fighter.new()
	me.maze = maze
	me.look = look
	me.place(START.x, START.y)
	_front = Node2D.new()
	_front.z_index = 4
	_front.draw.connect(_draw_front)
	add_child(_front)
	var layer := CanvasLayer.new()
	add_child(layer)
	_board = Control.new()
	_board.set_anchors_preset(Control.PRESET_FULL_RECT)
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.draw.connect(_draw_board)
	layer.add_child(_board)
	dress()
	camera.follow(_camera_spot(), maze)


## 着替えたら、体を描き直す
func dress() -> void:
	if _view:
		_view.queue_free()
	me.worn = locker.worn.duplicate()
	_view = FighterView.new()
	_view.plain = true
	add_child(_view)
	move_child(_view, _back.get_index() + 1)
	_view.setup(me, true)
	_view.add_child(Lights.make(Color("ffe6c4"), 6.0, 0.7))
	refresh()


func refresh() -> void:
	_back.refresh()
	_board.queue_redraw()


func is_under() -> bool:
	return me.y > GROUND + 1.0


## 今いる所でできること。なければ空
func near() -> Dictionary:
	for place: Dictionary in PLACES:
		if me.x > place.from and me.x < place.to and place.under == is_under() and (place.under == false or me.y > DEN_TOP):
			return place
	return {}


func touch() -> void:
	var place := near()
	if not place.is_empty():
		chosen.emit(place.key)


func tick(keys: Mover.Keys) -> void:
	_clock += 1
	if keys.dir != 0:
		me.face = keys.dir
	me.step(keys)
	var sound := _view.tick()
	if sound == &"foot":
		_effects.play(sound, 0.5)
	elif sound != &"":
		_effects.play(sound)
		_effects.puff(_view.position + Vector2(0, 14))
		if sound == &"land":
			_effects.landing(_view.position + Vector2(0, 14), _view.landing_speed)
	if _clock % 260 == 40: # 井戸の底から、笑い声が漏れてくる
		var far := absf(me.x - 10.0) if not is_under() else 0.0
		_effects.play([&"laugh", &"rattle"][_clock / 260 % 2], clampf(1.0 - far / 16.0, 0.0, 1.0) * 0.55)
	_effects.tick()
	_camera.tick(_camera_spot(), me.face, _effects.shaking)
	_front.queue_redraw()


## 地上では地面の高さをそろえて映し、井戸を落ちると下へついて行く
func _camera_spot() -> Vector2:
	var deep := smoothstep(GROUND + 0.5, DEN_TOP + 2.0, me.y)
	return Vector2(me.x, lerpf(GROUND - 3.6, DEN_FLOOR - 3.6, deep)) * Maze.PIXELS


# ---- 印と、持っている宝石 ----

func _draw_front() -> void:
	var place := near()
	if place.is_empty():
		return
	var font := ThemeDB.fallback_font
	var key := Buttons.label(&"melee")
	var at: Vector2 = place.at * Maze.PIXELS + Vector2(0, sin(_clock * 0.08) * 3.0)
	var wide := font.get_string_size(place.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 62.0
	_front.draw_rect(Rect2(at.x - wide / 2.0, at.y - 20, wide, 40), Color(0.04, 0.08, 0.1, 0.92))
	_front.draw_rect(Rect2(at.x - wide / 2.0, at.y - 20, wide, 40), Screen.GOLD, false, 2.0)
	_front.draw_circle(at + Vector2(24 - wide / 2.0, 0), 13.0, Screen.GOLD)
	var small := font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	_front.draw_string(font, at + Vector2(24 - wide / 2.0 - small / 2.0, 6), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("1b1408"))
	_front.draw_string(font, at + Vector2(46 - wide / 2.0, 7), place.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.4, 1.4, 1.4))


func _draw_board() -> void:
	var font := ThemeDB.fallback_font
	GemIcon.draw(_board, Vector2(38, 36), 30.0)
	_board.draw_string_outline(font, Vector2(62, 47), str(locker.gems), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 7, Color(0, 0, 0, 0.8))
	_board.draw_string(font, Vector2(62, 47), str(locker.gems), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.WHITE)
