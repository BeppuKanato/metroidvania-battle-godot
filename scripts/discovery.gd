class_name Discovery
extends Node
## 「見つけた！」の演出。まとまりは3つ。
##   1. 壁が割れる   … 穴から光があふれ、中が気になる
##   2. 部屋に入る   … 周りが暗くなって宝が光り、カメラが寄る（秘境は逆に引いて、広さを見せる）
##   3. 宝箱を開ける … 光がはじける
## どの間も操作は止めない。対戦中に自分だけ止まると不公平になるから。
##
## 下の @export の値は、Godotの画面で main.tscn の Discovery を選ぶと、右の「インスペクター」で変えられる。

@export_group("壁が割れたとき")
@export var wall_freeze := 7           ## 手応えのために止めるコマ数
@export var wall_shake := 16.0         ## 画面の揺れ
@export var spill_light := 2.4         ## あふれる光の強さ

@export_group("宝を見つけたとき")
@export var focus_seconds := 1.5       ## カメラが宝を見ている長さ
@export_range(0.0, 1.0) var focus_pull := 0.55  ## 0=自分を映す 1=宝を真ん中に映す
@export var treasure_zoom := 1.3       ## 宝の部屋で寄る大きさ
@export var secret_zoom := 0.75        ## 秘境で引く大きさ
@export var dim := Color(0.16, 0.17, 0.26)  ## そのときの周りの暗さ

@export_group("宝箱を開けたとき")
@export var take_freeze := 5
@export var take_shake := 7.0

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


func wall_broken(wall: PassageView) -> void:
	effects.freeze(wall_freeze)
	effects.shake(wall_shake)
	effects.play(&"break")
	for c: Vector2i in wall.passage.cells:
		effects.rubble((Vector2(c) + Vector2(0.5, 0.5)) * Maze.PIXELS)
	effects.dust(wall.middle, Color(2.0, 1.6, 0.8), 40, 150.0)
	effects.flash(wall.middle, Color("ffd27a"), 9.0, spill_light, 2.5)


func found(treasure: Treasure) -> void:
	treasure.shine(focus_seconds * 0.6)
	effects.play(&"secret" if treasure.secret else &"found")
	effects.dust(treasure.position + Vector2(0, -20), Color(1.2, 1.7, 2.4) if treasure.secret else Color(2.2, 1.7, 0.8), 30, 70.0)
	camera.focus(treasure.position, focus_pull, secret_zoom if treasure.secret else treasure_zoom, focus_seconds)
	hud.title("秘境を見つけた" if treasure.secret else "隠された宝の間", focus_seconds + 0.8)
	var tween := create_tween()
	tween.tween_property(darkness, "color", dim, 0.35)
	tween.tween_interval(focus_seconds)
	tween.tween_property(darkness, "color", _usual, 0.8)


func taken(treasure: Treasure) -> void:
	treasure.take()
	effects.freeze(take_freeze)
	effects.shake(take_shake)
	effects.play(&"take")
	effects.dust(treasure.position + Vector2(0, -24), Color(2.4, 1.9, 0.8), 60, 260.0)
	effects.number(treasure.position + Vector2(0, -50), "+%d" % treasure.coins)
