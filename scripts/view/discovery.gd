class_name Discovery
extends Node
## 「見つけた！」の演出。まとまりは4つ。
##   1. 道が開く     … 穴から光があふれ、中が気になる
##   2. 部屋に入る   … 周りが暗くなって宝が光り、カメラが寄る（秘境は逆に引いて、広さを見せる）
##   3. 宝箱を開ける … 光がはじけ、中から技の玉が浮かぶ
##   4. 技を手に入れる … 輪が広がり、技の名前と説明が出る
## どの間も操作は止めない。対戦中に自分だけ止まると不公平になるから。
##
## 下の @export の値は、Godotの画面で main.tscn の Discovery を選ぶと、右の「インスペクター」で変えられる。

@export_group("道が開いたとき")
@export var spill_light := 2.4         ## あふれる光の強さ

@export_group("宝を見つけたとき")
@export var focus_seconds := 1.5       ## カメラが宝を見ている長さ
@export_range(0.0, 1.0) var focus_pull := 0.55  ## 0=自分を映す 1=宝を真ん中に映す
@export var treasure_zoom := 1.3       ## 宝の部屋で寄る大きさ
@export var secret_zoom := 0.75        ## 秘境で引く大きさ
@export var dim := Color(0.16, 0.17, 0.26)  ## そのときの周りの暗さ

@export_group("宝箱を開けたとき")
@export var take_shake := 7.0

const CHEST_GOLD := Color(2.4, 1.9, 0.8)

var effects: Effects
var camera: FollowCamera
var hud: Hud
var darkness: CanvasModulate

var _usual: Color


func setup(e: Effects, c: FollowCamera, h: Hud, d: CanvasModulate) -> void:
	effects = e
	camera = c
	hud = h
	darkness = d
	_usual = d.color


func gate_opened(gate: Dictionary, maze: Maze) -> void:
	var at := Vector2(gate.x, gate.y) * Maze.PIXELS
	var middle := Vector2.ZERO
	for c: int in gate.cells:
		middle += maze.center(c) * Maze.PIXELS / gate.cells.size()
	match gate.kind:
		Maze.CRACK:
			effects.play(&"break")
			for c: int in gate.cells:
				effects.rubble(maze.center(c) * Maze.PIXELS)
			effects.dust(middle, Color(2.0, 1.6, 0.8), 40, 150.0)
		Maze.SEAL:
			effects.play(&"unseal")
			effects.ring(middle, Color(1.6, 1.1, 2.5), 110.0, 0.6)
			effects.dust(middle, Color(1.6, 1.1, 2.5), 50, 180.0)
		Maze.TARGET:
			effects.play(&"unlock")
			effects.ring(at, Color(1.1, 2.0, 0.8), 70.0, 0.4)
			effects.sparks(at, 0.0, Color(1.4, 2.0, 0.9), 18)
			for c: int in gate.cells:
				effects.rubble(maze.center(c) * Maze.PIXELS, Color("6b7d70"))
	effects.flash(middle, Color("ffd27a"), 9.0, spill_light, 2.5)


func found(view: ChestView) -> void:
	var secret: bool = view.chest.secret
	view.shine(focus_seconds * 0.6)
	effects.play(&"secret" if secret else &"found")
	effects.dust(view.position + Vector2(0, -20), Color(1.2, 1.7, 2.4) if secret else Color(2.2, 1.7, 0.8), 30, 70.0)
	camera.focus(view.position, focus_pull, secret_zoom if secret else treasure_zoom, focus_seconds)
	hud.title("秘境を見つけた" if secret else "宝箱を見つけた" if view.plain else "隠された宝の間", focus_seconds + 0.8)
	var tween := create_tween()
	tween.tween_property(darkness, "color", dim, 0.35)
	tween.tween_interval(focus_seconds)
	tween.tween_property(darkness, "color", _usual, 0.8)


func chest_opened(view: ChestView, value: int) -> void:
	view.open(true)
	effects.shake(take_shake)
	effects.play(&"take")
	effects.dust(view.position + Vector2(0, -24), CHEST_GOLD, 60, 260.0)
	if value > 0:
		effects.words(view.position + Vector2(0, -60), "+%d" % value, Color(2.0, 1.6, 0.7), 26)


## モードBの宝が見えた。ガラス越しなら、行けない場所にあることも伝える
func treasure_spotted(at: Vector2, glass: bool) -> void:
	effects.play(&"secret" if glass else &"found")
	effects.dust(at, CHEST_GOLD, 30, 80.0)
	camera.focus(at, focus_pull, treasure_zoom, focus_seconds)
	hud.title("ガラスの向こうに宝がある" if glass else "宝を見つけた", focus_seconds + 0.6, 150.0)


func skill_got(at: Vector2, game: Match, skill: StringName, star: int) -> void:
	var base := game.color_of(skill)
	var color := base * 1.5
	effects.play(&"orb")
	effects.ring(at, color, 80.0, 0.5)
	effects.dust(at, color, 26, 150.0)
	effects.flash(at, base, 6.0, 1.6, 0.6)
	hud.banner(game.label(game.me, skill, star), Skills.TABLE[skill].text, base)
