extends Node2D
## 試作の本体。1コマの流れ（操作を読む → 動かす → 触れたものを調べる → 映す）だけを受け持つ。

@export_file("*.json") var map_file := "res://maps/map_1.json"

var maze: Maze
var treasures: Array[Treasure] = []
var coins := 0
var record := {}  ## 検査用。ここに操作を入れると、ボタンの代わりに使う

var _room := -1
var _want := &""  ## 止まっている間に押された技を覚えておく
var _pressed := false

@onready var view: MazeView = $MazeView
@onready var player: Player = $Player
@onready var effects: Effects = $Effects
@onready var camera: FollowCamera = $Camera
@onready var discovery: Discovery = $Discovery
@onready var hud: Hud = $Hud


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("050b0d"))
	maze = Maze.load_file(map_file)
	view.setup(maze)
	for data: Dictionary in maze.treasures:
		var t := Treasure.new()
		t.setup(data)
		$Treasures.add_child(t)
		treasures.append(t)
	player.setup(maze, Vector2(maze.start) + Vector2(0.5, 0.55))
	var lamp := Lights.make(Color("ffe6c4"), 9.0, 0.7)
	player.add_child(lamp)
	camera.setup(player.position, Rect2(Vector2.ZERO, Vector2(maze.width, maze.height) * Maze.PIXELS))
	hud.setup(view, treasures, player)
	discovery.setup(effects, camera, hud, $Darkness)
	player.hammer_hit.connect(_on_hammer_hit)
	player.did.connect(_on_player_did)
	_enter_room()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"jump"):
		_pressed = true
	for skill: StringName in [&"hammer", &"hook", &"dash"]:
		if event.is_action_pressed(skill):
			_want = skill
	if event.is_action_pressed(&"map"):
		hud.toggle_map()


func _physics_process(_delta: float) -> void:
	var frozen := effects.tick()
	camera.tick(player, effects.shaking)
	if frozen:
		return
	player.tick(_read_keys(), _want)
	_want = &""
	_pressed = false
	_enter_room()
	_touch()


func _read_keys() -> Mover.Keys:
	var k := Mover.Keys.new()
	if not record.is_empty():
		k.dir = record.get("dir", 0)
		k.jump = record.get("jump", false)
		k.pressed = record.get("pressed", false)
		k.down = record.get("down", false)
		record.pressed = false
		return k
	k.dir = int(signf(Input.get_axis(&"left", &"right")))
	k.down = Input.is_action_pressed(&"down")
	# つたと細い道では、上でも登れる
	var at := Vector2i(player.mover.pos.floor())
	var climbs := player.mover.crawling or maze.tile(at.x, at.y) == Maze.Tile.VINE
	k.jump = Input.is_action_pressed(&"jump") or climbs and Input.is_action_pressed(&"up")
	k.pressed = _pressed
	return k


## 部屋が変わったら見えるようにする。宝の部屋なら演出を出す
func _enter_room() -> void:
	var at := Vector2i(player.mover.pos.floor())
	var room := maze.room_at(at.x, at.y)
	if room == _room or room < 0:
		return
	_room = room
	view.reveal(room)
	for t in treasures:
		if t.room == room and not t.found:
			discovery.found(t)


## 宝箱、細い道、開かない扉
func _touch() -> void:
	var at := player.mover.pos
	for t in treasures:
		if t.found and not t.taken and t.at.distance_to(at) < 1.3:
			discovery.taken(t)
			coins += t.coins
			hud.coins(coins, treasures.filter(func(q: Treasure) -> bool: return q.taken).size(), treasures.size())
	var hint := ""
	for passage in view.passage_views:
		passage.explore(at)
		if passage.passage.kind == "sealed" and passage.near(at, 4.0):
			hint = "この試作では開かない"
	hud.hint(hint)


func _on_hammer_hit(area: Rect2) -> void:
	var walls := view.cracks_in(area)
	for wall in walls:
		wall.open()
		discovery.wall_broken(wall)
	if walls.is_empty():
		effects.shake(5.0)
		effects.play(&"thud")
	effects.puff(player.position + Vector2(player.face * 58, 12))


func _on_player_did(what: StringName) -> void:
	effects.play(what)
	if what == &"land" or what == &"jump":
		effects.puff(player.position + Vector2(0, 14))
