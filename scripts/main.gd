extends Node2D
## ゲーム全体の進行。最初の画面で、ストーリー（暮らし）か対戦を選ぶ。
## ストーリー: 街 → 大会 → 賞金 → 街 → … → ED。　対戦: 夜市 → 門で設定 → 試合 → 店 → … → 結果と報酬 → 夜市。
## 試合のルールは battle フォルダ、見た目は view フォルダ、画面の文字は ui フォルダにある。

const SHOP_DELAY := 1.4  ## 乱闘が終わってから店を出すまでの秒数。連打で間違って買わないための間

var game: Match
var view: MatchView
var options := {}
var record := {}         ## 検査用。ここに操作を入れると、ボタンの代わりに使う

var town: Town
var locker: Locker      ## 試合をまたいで残るもの
var diary: Diary        ## 今の試合の記録

var life: Life          ## 続いている暮らし。対戦をしている間は null

var music := Music.new()

var _want := &""
var _pressed := false
var _waited := 0.0

@onready var _darkness: CanvasModulate = $Darkness
@onready var _maze_dark := _darkness.color
@onready var effects: Effects = $Effects
@onready var camera: FollowCamera = $Camera
@onready var discovery: Discovery = $Discovery
@onready var hud: Hud = $Hud
@onready var maker: MapMaker = $MapMaker
@onready var lobby := Lobby.new()
@onready var shop := ShopScreen.new()
@onready var hunt_shop := HuntShop.new()
@onready var tailor := TailorScreen.new()
@onready var title := TitleScreen.new()
@onready var goods := GoodsScreen.new()
@onready var talk := TalkScreen.new()
@onready var poker := PokerScreen.new()
@onready var prize := PrizeScreen.new()
@onready var ending := EndingScreen.new()
@onready var mural := MuralScreen.new()
@onready var result := ResultScreen.new()
@onready var pause := PauseScreen.new()


func _ready() -> void:
	add_child(music)
	effects.music = music
	Screen.speaker = func(sound: StringName) -> void: effects.play(sound)
	get_viewport().gui_focus_changed.connect(func(_to: Control) -> void:
		if Time.get_ticks_msec() - Screen.opened_at > 150:
			effects.play(&"cursor"))
	RenderingServer.set_default_clear_color(Color("050b0d"))
	discovery.setup(effects, hud)
	for screen: Screen in [title, lobby, shop, hunt_shop, tailor, mural, goods, talk, poker, prize, ending, result, pause]:
		$Screens.add_child(screen)
	locker = Locker.read()
	lobby.started.connect(start)
	lobby.left.connect(_back_to_street)
	for screen: TownScreen in [tailor, mural, goods, talk, poker]:
		screen.closed.connect(_back_to_street)
		screen.sounded.connect(func(sound: StringName) -> void: effects.play(sound))
	title.chosen.connect(_on_title)
	talk.helped.connect(func() -> void: town.refresh())
	talk.ended.connect(_end_life)
	poker.ended.connect(_end_life)
	prize.closed.connect(open_village)
	prize.sounded.connect(func(sound: StringName) -> void: effects.play(sound))
	ending.finished.connect(open_title)
	tailor.dressed.connect(func() -> void: town.dress())
	result.sounded.connect(func(sound: StringName) -> void: effects.play(sound))
	shop.left_shop.connect(func() -> void: game.next_round())
	hunt_shop.left_shop.connect(func() -> void: game.next_round())
	hunt_shop.bought.connect(func() -> void: effects.play(&"buy"))
	shop.bought.connect(func() -> void: effects.play(&"buy"))
	result.again.connect(func() -> void: start(options))
	result.quit.connect(_close_match)
	pause.quit.connect(_on_quit)
	hud.hide()
	open_title()


func start(chosen: Dictionary) -> void:
	options = chosen
	for screen: Screen in $Screens.get_children(): # 開いたままだと、ボタンの入力を取られる
		screen.hide()
	_drop_match()
	_drop_town()
	var maze := maker.take()
	game = Match.create(maze, options.merged({ seed = randi() }))
	if life == null:
		game.me.worn = locker.worn.duplicate()
	diary = Diary.new()
	diary.arm = str(options.get("arm", "sword"))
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
	if life: # 大会を途中でやめても、出ていないことにする
		open_village()
	else:
		open_town()


func _on_quit() -> void:
	if game:
		_close_match()
	else:
		open_title()


# ---- 最初の画面 ----

func open_title() -> void:
	_drop_match()
	_drop_town()
	hud.hide()
	life = null
	title.open_title(Life.read() != null)


func _on_title(what: StringName) -> void:
	match what:
		&"go_on":
			life = Life.read()
			open_village()
		&"fresh":
			life = Life.create()
			life.save()
			open_village()
		&"versus": open_town()


# ---- ストーリーの街 ----

func open_village() -> void:
	_drop_match()
	_drop_town()
	hud.hide()
	title.hide()
	var village := Village.new()
	town = village
	add_child(village)
	move_child(village, effects.get_index())
	village.setup_life(life, effects, camera)
	village.chosen.connect(_visit_village)
	_darkness.color = Village.DAY


func _visit_village(place: StringName) -> void:
	match place:
		&"gate": start(life.contest_options())
		&"shop": goods.open_goods(life)
		&"casino": poker.open_table(life)
		&"house": talk.open_house(life)
		&"home": talk.open_home(life)
		&"festival": _end_life(&"giving")
		&"podium": _end_life(&"growth")
		_: talk.open_neighbor(life, place)


func _end_life(kind: StringName) -> void:
	_drop_town()
	life.end()
	effects.play(&"win" if kind != &"ruin" else &"round_over")
	ending.open_ending(life, kind)


# ---- 夜市（対戦） ----

func open_town() -> void:
	_drop_town()
	title.hide()
	life = null
	town = Town.new()
	add_child(town)
	move_child(town, effects.get_index())
	town.setup(locker, lobby.options.look, effects, camera)
	town.chosen.connect(_visit)
	_darkness.color = Town.DARK


func _drop_town() -> void:
	if town:
		town.queue_free()
		town = null
	_darkness.color = _maze_dark


func _visit(place: StringName) -> void:
	match place:
		&"gate": lobby.open_lobby()
		&"tailor": tailor.open_shop(locker, lobby.options.look)
		&"mural": mural.open_mural(locker)


## 店などを閉じた。キャラや服が変わっていれば、着替えさせる
func _back_to_street() -> void:
	if town is Village:
		town.refresh()
	elif town:
		town.me.look = lobby.options.look
		town.dress()


func _is_strolling() -> bool:
	return town != null and $Screens.get_children().all(func(screen: Screen) -> bool: return not screen.visible)


func _is_playing() -> bool:
	return game != null and not pause.visible and not shop.visible and not hunt_shop.visible and not result.visible and not prize.visible


# ---- 操作 ----

func _unhandled_input(event: InputEvent) -> void:
	if _is_strolling():
		if event.is_action_pressed(&"jump"):
			_pressed = true
		if event.is_action_pressed(&"melee"):
			get_viewport().set_input_as_handled()
			if not town.near().is_empty():
				effects.play(&"ok")
			town.touch()
		if event.is_action_pressed(&"pause"):
			pause.open_pause("最初の画面へ" + ("（暮らしは残る）" if life else ""))
		return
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
		if life:
			pause.open_pause("やめて街へ戻る（この大会には出なかったことになる）")
		else:
			pause.open_pause()


func _input(event: InputEvent) -> void:
	Buttons.notice(event)


func _read_keys(me: Fighter, maze: Maze) -> Mover.Keys:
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
	var climbs := me.crawling or maze.tile[maze.cell_at(me.x, me.y)] == Maze.Tile.VINE
	k.jump = Input.is_action_pressed(&"jump") or climbs and Input.is_action_pressed(&"up")
	k.pressed = _pressed
	return k


# ---- 曲 ----

## 今の場面に合う曲。[曲, 控えめに流すか]
func _choose_music() -> Array:
	if poker.visible:
		return [&"den", false]
	if town is Village: # 楽隊を助けるまでは、小さい音でしか演奏できない
		return [&"market", not &"band" in life.helped]
	if town:
		return [&"market", lobby.visible]
	if game == null:
		return [&"market" if title.visible or ending.visible else &"", title.visible]
	if result.visible or prize.visible:
		return [&"market", false]
	match game.phase:
		Match.Phase.SHOP: return [&"explore", true]
		Match.Phase.EXPLORE: return [&"rush" if game.left <= 1800 else &"explore", pause.visible]
		Match.Phase.READY, Match.Phase.BRAWL: return [&"battle", pause.visible]
	return [&"", false]


func _process(_delta: float) -> void:
	var song := _choose_music()
	music.play(song[0], song[1], 0.35 if song[0] in [&"rush", &"battle"] else 0.9)


# ---- 1コマ ----

func _physics_process(delta: float) -> void:
	if _is_strolling():
		town.tick(_read_keys(town.me, town.maze))
		_pressed = false
		return
	if not _is_playing():
		return
	var stopped := game.stop > 0
	game.tick(_read_keys(game.me, game.maze))
	diary.watch(game)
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
				if life:
					prize.open_prize(life, game, life.finish_contest(game.ranking.find(game.me), game.me.treasures))
				else:
					result.open_result(game, diary.settle(locker))
