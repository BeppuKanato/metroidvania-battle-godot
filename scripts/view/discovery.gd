class_name Discovery
extends Node
## 「見つけた！」の演出。まとまりは4つ。
##   1. 道が開く     … 穴から光があふれ、中が気になる
##   2. 部屋に入る   … 宝が光って、音が鳴る。カメラは動かさない（見ていた場所を見失うため）
##   3. 宝箱を開ける … 光がはじけ、中から技の玉が浮かぶ
##   4. 技を手に入れる … 輪が広がる。初めての技だけ、名前と説明が出る
## どの間も操作は止めない。対戦中に自分だけ止まると不公平になるから。
##
## 下の @export の値は、Godotの画面で main.tscn の Discovery を選ぶと、右の「インスペクター」で変えられる。

@export_group("道が開いたとき")
@export var spill_light := 2.4         ## あふれる光の強さ

@export_group("宝箱を開けたとき")
@export var take_shake := 7.0

const CHEST_GOLD := Color(2.4, 1.9, 0.8)

var effects: Effects
var hud: Hud


func setup(e: Effects, h: Hud) -> void:
	effects = e
	hud = h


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
	view.shine(0.9)
	effects.play(&"secret" if secret else &"chest_seen")
	effects.dust(view.position + Vector2(0, -20), Color(1.2, 1.7, 2.4) if secret else Color(2.2, 1.7, 0.8), 30, 70.0)


func chest_opened(view: ChestView, value: int) -> void:
	view.open(true)
	effects.shake(take_shake)
	effects.play(&"chest")
	effects.dust(view.position + Vector2(0, -24), CHEST_GOLD, 60, 260.0)
	if value > 0:
		effects.words(view.position + Vector2(0, -60), "+%d" % value, Color(2.0, 1.6, 0.7), 26)


## モードBの宝が見えた。音と光だけで知らせる
func treasure_spotted(at: Vector2) -> void:
	effects.play(&"treasure_seen")
	effects.dust(at, CHEST_GOLD, 30, 80.0)


func skill_got(at: Vector2, game: Match, skill: StringName, star: int) -> void:
	var base := game.color_of(skill)
	var color := base * 1.5
	effects.play(&"equip")
	effects.ring(at, color, 80.0, 0.5)
	effects.dust(at, color, 26, 150.0)
	effects.flash(at, base, 6.0, 1.6, 0.6)
	if Skills.kind(skill) != Skills.ARM: # 武器の違いは、持ち替えたときの数字で出している
		hud.teach(skill, game.label(game.me, skill, star), game.about(skill), base)
