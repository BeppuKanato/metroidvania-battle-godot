extends Node2D
## ゲーム全体の進行。始める前の画面 → 試合 → 店 → … → 結果。
## 試合のルールは battle フォルダ、見た目は view フォルダ、画面の文字は ui フォルダにある。

const SHOP_DELAY := 1.4  ## 乱闘が終わってから店を出すまでの秒数。連打で間違って買わないための間

var game: Match
var view: MatchView
var options := {}
var record := {}         ## 検査用。ここに操作を入れると、ボタンの代わりに使う

var _want := &""
var _pressed := false
var _waited := 0.0

@onready var effects: Effects = $Effects
@onready var camera: FollowCamera = $Camera
@onready var discovery: Discovery = $Discovery
@onready var hud: Hud = $Hud
@onready var maker: MapMaker = $MapMaker
@onready var lobby := Lobby.new()
@onready var shop := ShopScreen.new()
@onready var hunt_shop := HuntShop.new()
@onready var result := ResultScreen.new()
@onready var pause := PauseScreen.new()


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("050b0d"))
	discovery.setup(effects, hud)
	for screen: Screen in [lobby, shop, hunt_shop, result, pause]:
		$Screens.add_child(screen)
	lobby.started.connect(start)
	shop.left_shop.connect(func() -> void: game.next_round())
	hunt_shop.left_shop.connect(func() -> void: game.next_round())
	hunt_shop.bought.connect(func() -> void: effects.play(&"buy"))
	shop.bought.connect(func() -> void: effects.play(&"buy"))
	result.again.connect(func() -> void: start(options))
	result.quit.connect(_close_match)
	pause.quit.connect(_close_match)
	hud.hide()
	lobby.open_lobby()


func start(chosen: Dictionary) -> void:
	options = chosen
	for screen: Screen in $Screens.get_children(): # 開いたままだと、ボタンの入力を取られる
		screen.hide()
	_drop_match()
	var maze := maker.take()
	game = Match.create(maze, options.merged({ seed = randi() }))
	view = MatchView.new()
	add_child(view)
	move_child(view, effects.get_index()) # 効果は、人や部屋より手前に描く
	view.setup(game, hud, effects, camera, discovery)
	game.events.clear()
	_waited = 0.0
	hud.show()


func _drop_match() -> void:
	if view:
		view.queue_free()
		view = null
	if game:
		game.dispose()
		game = null


func _close_match() -> void:
	_drop_match()
	hud.hide()
	lobby.open_lobby()


func _is_playing() -> bool:
	return game != null and not pause.visible and not shop.visible and not hunt_shop.visible and not result.visible


# ---- 操作 ----

func _unhandled_input(event: InputEvent) -> void:
	if not _is_playing():
		return
	if event.is_action_pressed(&"jump"):
		_pressed = true
	for i in 7: # 近接、魔法2つ、投擲2つ、鎖、ステップ
		var action := Buttons.ACTIONS[i]
		if event.is_action_pressed(action):
			_want = Skills.SLOTS[i] if i < Skills.SLOTS.size() else action
	if event.is_action_pressed(&"gift") and game.phase == Match.Phase.BRAWL: # 特別なアイテム
		_want = &"gift"
	if event.is_action_pressed(&"map"):
		hud.toggle_map()
	if event.is_action_pressed(&"pause"):
		pause.open_pause()


func _input(event: InputEvent) -> void:
	Buttons.notice(event)


func _read_keys() -> Mover.Keys:
	var k := Mover.Keys.new()
	k.skill = _want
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
	var me := game.me
	var climbs := me.crawling or game.maze.tile[game.maze.cell_at(me.x, me.y)] == Maze.Tile.VINE
	k.jump = Input.is_action_pressed(&"jump") or climbs and Input.is_action_pressed(&"up")
	k.pressed = _pressed
	return k


# ---- 1コマ ----

func _physics_process(delta: float) -> void:
	if not _is_playing():
		return
	var stopped := game.stop > 0
	game.tick(_read_keys())
	_want = &""
	if not stopped: # 手応えで止まっている間に押したジャンプは、次のコマへ回す
		_pressed = false
	view.tick(stopped or game.stop > 0)
	if game.phase == Match.Phase.SHOP or game.phase == Match.Phase.END:
		_waited += delta
		if _waited > SHOP_DELAY or game is Hunt and (game as Hunt)._opening:
			_waited = 0.0
			if game.phase == Match.Phase.SHOP:
				if game is Hunt:
					hunt_shop.open_shop(game)
				else:
					shop.open_shop(game)
			else:
				result.open_result(game)
