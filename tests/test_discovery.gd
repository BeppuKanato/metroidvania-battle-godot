extends SceneTree
## 壁を壊す → 宝の部屋に入る → 宝箱を開ける、を自動操作で通す。
## 使い方: godot --headless --path . --script tests/test_discovery.gd
## 画面のある環境で後ろに「-- 保存先」を付けると、途中の画面を画像で残す。

var game: Node
var shots := ""
var failed := false


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		shots = args[0]
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	_run.call_deferred()


func _run() -> void:
	game.record = { dir = 0 }
	await frames(50)
	await shot("1_start")
	game.record.dir = 1
	game.record.jump = true
	game.record.pressed = true
	await frames(16)
	await shot("2_jump")
	game.record = { dir = 0 }
	await frames(40)
	game._want = &"hook"
	await frames(3)
	await shot("3_hook")
	await frames(60)

	for wall: PassageView in game.view.passage_views.filter(func(v: PassageView) -> bool: return v.passage.kind == "crack" and v.passage.side):
		await visit(wall)
	print("宝の合計 ", game.coins)
	quit(1 if failed else 0)


## 壁の前に立ち、叩いて入り、宝箱まで歩く
func visit(wall: PassageView) -> void:
	var maze: Maze = game.maze
	var player: Player = game.player
	var treasure: Treasure = game.treasures.filter(func(t: Treasure) -> bool: return t.room == wall.passage.b)[0]
	var toward := 1 if treasure.position.x > wall.middle.x else -1
	var name := "部屋%d" % treasure.room
	var column := floori(wall.middle.x / Maze.PIXELS) - toward * 3
	var row: int = wall.passage.cells[-1].y
	while not maze.is_solid(column, row + 1): # 壁の手前の床に立つ
		row += 1
	player.mover.pos = Vector2(column + 0.5, row + 0.55)
	player.mover.vel = Vector2.ZERO
	player.face = toward
	game.camera.setup(player.mover.pos * Maze.PIXELS, Rect2(0, 0, maze.width * 32, maze.height * 32))
	await frames(60)
	await shot(name + "_1_before")
	game._want = &"hammer"
	await frames(24)
	await shot(name + "_2_swing")
	await frames(16)
	check(wall.opened, name + ": 壁が壊れない")
	await shot(name + "_3_break")
	game.record.dir = toward
	for i in 200:
		var step_up := absf(player.mover.vel.x) < 1.0 and player.mover.on_ground # 段差は跳び越える
		game.record.jump = step_up or player.mover.vel.y < 0.0
		game.record.pressed = step_up
		await frames(1)
		if treasure.found:
			break
	check(treasure.found, name + ": 宝の部屋に入れない")
	game.record.dir = 0
	await frames(45)
	await shot(name + "_4_found")
	for i in 900:
		game.record.dir = int(signf(treasure.at.x - player.mover.pos.x))
		var stuck := absf(player.mover.vel.x) < 1.0 and player.mover.on_ground
		game.record.jump = stuck or player.mover.vel.y < 0.0
		game.record.pressed = stuck
		await frames(1)
		if treasure.taken:
			break
	check(treasure.taken, name + ": 宝箱に届かない")
	await frames(9)
	await shot(name + "_5_take")
	game.record = { dir = 0 }
	await frames(150)
	await shot(name + "_6_after")


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		print("失敗 ", message)


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func shot(name: String) -> void:
	if shots == "":
		return
	await process_frame
	await process_frame
	var image := root.get_texture().get_image()
	image.convert(Image.FORMAT_RGBAF)
	for y in image.get_height(): # HDRの画面は明るさがそのままの値なので、見た目どおりに直す
		for x in image.get_width():
			image.set_pixel(x, y, image.get_pixel(x, y).linear_to_srgb())
	image.convert(Image.FORMAT_RGB8)
	image.save_png(shots.path_join(name + ".png"))
