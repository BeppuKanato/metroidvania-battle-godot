extends Node3D
## 見た目の確認用。ダンジョンの1部屋。動きはゲーム本体と同じ計算（Mover）なので、床に乗れて、つたも登れる。
## Tab で、本物の自動生成の迷宮に切り替わる。同じ部品が、どんな形の部屋にも並ぶかを見るため。

static var view_tall := 11.0  ## 画面に映る高さ（マス）。小さいほどキャラが大きい。遊んでいる間は変えない
static var doll_size := 1.15  ## キャラの見た目の大きさ。当たる大きさは変わらない
const FOV := 26.0

var maze: Maze
var body := Mover.new()
var hero: Doll
var camera: Camera3D
var stage: MazeStage
var auto := false           ## 自動生成の迷宮を映しているか

var _things := Node3D.new()
var _cup: Node3D
var _blob: Node3D
var _face := 1
var _pressed := false
var _seen := Vector2.ZERO
var _clock := 0.0


func _ready() -> void:
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	_make_air()
	hero = Doll.new()
	hero.shine = 0.3
	hero.scale = Vector3.ONE * doll_size
	add_child(hero)
	hero.setup("hero")
	hero.hold("hammer")
	show_room()


func _make_air() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("1d1836")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("a89ed2")
	e.ambient_light_energy = 0.46
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	e.ssao_enabled = true
	e.ssao_radius = 1.0
	e.ssao_intensity = 1.6
	e.ssao_light_affect = 0.2
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = Color("4b4590")
	e.fog_density = 0.5
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.08
	e.glow_enabled = true
	e.glow_intensity = 0.55
	e.glow_bloom = 0.05
	e.glow_hdr_threshold = 1.0
	var world := WorldEnvironment.new()
	world.environment = e
	add_child(world)
	var front := DirectionalLight3D.new() # 手前の上からの、弱い月のような光。足場の上の面を見せる
	front.rotation_degrees = Vector3(-58, -24, 0)
	front.light_color = Color("efe2ea")
	front.light_energy = 0.5
	front.shadow_enabled = true
	front.shadow_blur = 1.5
	front.directional_shadow_max_distance = 70.0
	add_child(front)
	camera = Camera3D.new()
	camera.fov = FOV
	add_child(camera)
	camera.make_current()
	var far := view_tall / 2.0 / tan(deg_to_rad(FOV / 2.0))
	e.fog_depth_begin = far + 1.5
	e.fog_depth_end = far + 13.0
	var lens := CameraAttributesPractical.new()
	lens.dof_blur_far_enabled = true
	lens.dof_blur_far_distance = far + 3.0
	lens.dof_blur_far_transition = 6.0
	lens.dof_blur_amount = 0.05
	camera.attributes = lens


static func make_room() -> Maze:
	var m := Maze.blank(46, 30)
	var add := func(x: int, y: int, w: int, h: int) -> void:
		m.box(x, y, x + w - 1, y + h - 1, Maze.Tile.EMPTY, m.rooms.size())
		m.rooms.append({ type = "通路", x = x, y = y, w = w, h = h })
	add.call(11, 7, 24, 12)                                   # 真ん中の部屋
	add.call(2, 11, 9, 4)                                     # 左の出口の先
	add.call(35, 12, 9, 4)                                    # 右の出口の先
	add.call(15, 22, 20, 5)                                   # 下の部屋。壁の中に見える
	m.box(20, 0, 23, 6, Maze.Tile.EMPTY, 0)                   # 街へ続く穴
	m.box(11, 15, 15, 18, Maze.Tile.ROCK, -1)                 # 段差1
	m.box(31, 16, 34, 18, Maze.Tile.ROCK, -1)                 # 段差3
	m.box(24, 12, 28, 12, Maze.Tile.ROCK, -1)                 # 段差2（宝の台）
	m.box(25, 13, 27, 18, Maze.Tile.ROCK, -1)
	m.box(11, 10, 14, 10, Maze.Tile.ROCK, -1)                 # 宝箱の棚
	m.box(15, 8, 15, 13, Maze.Tile.VINE, 0)
	m.box(18, 15, 21, 15, Maze.Tile.PLANK, 0)
	return m


func _clear() -> void:
	if stage:
		stage.free()
	_things.free()
	_things = Node3D.new()
	add_child(_things)
	_cup = null
	_blob = null


## 相談した構成の1部屋
func show_room() -> void:
	auto = false
	_clear()
	maze = make_room()
	stage = MazeStage.new()
	add_child(stage)
	stage.build(maze, Rect2i(0, 0, maze.width, maze.height), 4)
	MazeStage.chest(_things, Vector3(12.6, -10, 0))
	_cup = MazeStage.cup(_things, Vector3(26.5, -12, 0))
	_blob = MazeStage.blob(_things, Vector3(29.6, -19, 0), -1.0)
	var rival := Doll.new()
	rival.shine = 0.3
	rival.scale = hero.scale
	_things.add_child(rival)
	rival.position = Vector3(32.4, -16, 0)
	rival.way = Vector2(-1, 0.8)
	rival.setup("blue")
	rival.hold("hammer")
	_add_beam(Vector3(22, 0, 0), 19.0, 2.0)
	_drop_in(22.0, 1.0)


## 本物の迷宮。扉は全部開けて歩けるようにする
func show_maze(number: int) -> void:
	auto = true
	_clear()
	maze = Stock.random_map(number)
	for p in maze.passages:
		maze.set_shut(p.cells, false)
	var room: Dictionary = maze.rooms[maze.starts[number % maze.starts.size()]]
	var region := Rect2i(room.x - 32, room.y - 20, room.w + 64, room.h + 40).intersection(Rect2i(0, 0, maze.width, maze.height))
	stage = MazeStage.new()
	add_child(stage)
	stage.build(maze, region, number)
	var cell := maze.spots[maze.starts[number % maze.starts.size()]][0]
	_drop_in(cell % maze.width + 0.5, cell / maze.width + 0.5)


func _drop_in(x: float, y: float) -> void:
	body.maze = maze
	body.place(x, y)
	_seen = Vector2(x, y + (8.0 if not auto else 0.0))
	_update(0.0)


## 街の穴から差す光
func _add_beam(top: Vector3, tall: float, wide: float) -> void:
	var sun := SpotLight3D.new()
	sun.position = top + Vector3(0, 6, 0.3)
	sun.rotation_degrees = Vector3(-90, 0, 0)
	sun.light_color = Color("fff0cc")
	sun.light_energy = 9.0
	sun.spot_range = 34.0
	sun.spot_angle = 11.0
	sun.spot_attenuation = 0.4
	sun.shadow_enabled = true
	sun.shadow_blur = 2.0
	_things.add_child(sun)
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/diorama/beam.gdshader")
	m.set_shader_parameter("color", Color("ffe9cf"))
	m.set_shader_parameter("power", 0.13)
	var shape := CylinderMesh.new()
	shape.top_radius = wide * 0.72
	shape.bottom_radius = wide * 1.25
	shape.height = tall
	shape.cap_top = false
	shape.cap_bottom = false
	var one := Kit.put(_things, shape, top + Vector3(0, -tall / 2.0, -0.4), m)
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---- 動く ----

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"jump"):
		_pressed = true
	if event.is_action_pressed(&"melee") and hero.move == &"":
		hero.play(&"swing")
	if event is InputEventKey and event.pressed and event.keycode == KEY_TAB:
		if auto:
			show_room()
		else:
			show_maze(randi() % 10)


func _physics_process(delta: float) -> void:
	var k := Mover.Keys.new()
	k.dir = int(signf(Input.get_axis(&"left", &"right")))
	k.down = Input.is_action_pressed(&"down")
	var climbs := maze.tile[maze.cell_at(body.x, body.y)] == Maze.Tile.VINE
	k.jump = Input.is_action_pressed(&"jump") or climbs and Input.is_action_pressed(&"up")
	k.pressed = _pressed
	_pressed = false
	if k.dir != 0:
		_face = k.dir
	body.step(k)
	_update(delta)


func _update(delta: float) -> void:
	_clock += delta
	hero.position = Vector3(body.x, -(body.y + Mover.HALF_H), 0)
	hero.way = Vector2(0, -1) if body.on_vine else Vector2(_face, 0.8) # 少し手前を向かせて、顔を見せる
	hero.speed = absf(body.vx) / Mover.RUN
	hero.airborne = not body.on_ground and not body.on_vine
	hero.rise = -body.vy
	if _cup:
		_cup.position.y = -12.0 + 0.12 + sin(_clock * 2.2) * 0.08
		_cup.rotation.y = _clock * 0.9
	if _blob:
		_blob.scale = Vector3(1.0 - sin(_clock * 4.0) * 0.04, 1.0 + sin(_clock * 4.0) * 0.05, 1.0)
	_seen = _seen.lerp(body.pos, 1.0 - exp(-delta * 7.0))
	var far := view_tall / 2.0 / tan(deg_to_rad(FOV / 2.0))
	var half := Vector2(view_tall * 0.89, view_tall * 0.5)
	var aim := Vector3(clampf(_seen.x, half.x - 2.0, maze.width - half.x + 2.0), -clampf(_seen.y - 1.5, half.y - 1.0, maze.height - half.y + 2.0), 0)
	camera.position = aim + Vector3(0, far * 0.17, far)
	camera.look_at(aim)
