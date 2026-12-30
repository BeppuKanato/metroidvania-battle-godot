class_name MazeLoom
extends Node3D
## 迷宮まるごとを、裏で少しずつ立体に組む係。全部で10秒ほどかかるので、街を歩いている間に進めておく。
## 探索の迷宮のあとに、旗取りで走る別の迷宮（色も違う）も組む。
## 自分が降りる所の近くから順に組む。カメラから遠いものは隠して、軽くする。

const TILE := Vector2i(34, 26)

var run: DiveRun             ## 裏で作り終わるまで空
var ready_near := false      ## 降りる所のまわりが組み終わった
var finished := false
var _number := 0
var _skills: Array = []
var _parts: Array[Dictionary] = []   ## 組み終わったもの { stage, box }
var _new: Array[Dictionary] = []     ## まだ画面に足していないもの
var _thread := Thread.new()
var _lock := Mutex.new()
var _stop := false


func start(number: int, skills: Array) -> void:
	_number = number
	_skills = skills
	_thread.start(_weave)


func _weave() -> void:
	var side := Stock.random_map(_number + 1 + _number / 7 % (Stock.files().size() - 1)) # 必ず、探索とは別の地図
	var made := DiveRun.start(Stock.random_map(_number), _number, _skills, side)
	_lock.lock()
	run = made
	_lock.unlock()
	_build(made.world, made.me.pos, 0)
	_build(side, side.room_middle(side.starts[0]), 1)
	finished = not _stop


func _build(maze: Maze, from: Vector2, side: int) -> void:
	var list := []
	for x in range(0, maze.width, TILE.x):
		for y in range(0, maze.height, TILE.y):
			list.append([Rect2i(Vector2i(x, y), TILE).intersection(Rect2i(0, 0, maze.width, maze.height)), MazeStage.Part.GROUND])
	for r in maze.rooms:
		list.append([Rect2i(r.x, r.y, r.w, r.h), MazeStage.Part.ROOM])
	var far := func(box: Rect2i) -> float: return from.distance_to(from.clamp(Vector2(box.position), Vector2(box.end)))
	list.sort_custom(func(a: Array, b: Array) -> bool: return far.call(a[0]) < far.call(b[0]))
	for i in list.size():
		if _stop:
			return
		var stage := MazeStage.new()
		if side == 1:
			stage.palette = MazeStage.TONES[&"mist"]
		stage.build(maze, list[i][0], _number + i, list[i][1])
		_lock.lock()
		_new.append({ stage = stage, box = Rect2(list[i][0]), side = side })
		ready_near = ready_near or side == 1 or i + 1 >= list.size() or far.call(list[i + 1][0]) > 26.0
		_lock.unlock()


## 組み終わったものを画面に足し、at の近くだけを見せる。side は 0=探索 1=旗取り -1=どちらも隠す
func tick(at: Vector2, side := 0) -> void:
	_lock.lock()
	var fresh := _new.duplicate()
	_new.clear()
	_lock.unlock()
	for one in fresh:
		_parts.append(one)
		add_child(one.stage)
		one.shown = true
	var seen := Rect2(at - Vector2(27, 19), Vector2(54, 38))
	for one in _parts:
		var show: bool = one.side == side and seen.intersects(one.box)
		if show != one.shown:
			one.shown = show
			one.stage.visible = show
			one.stage.set_process(show)


## 捨てる前に、裏の仕事を止めて待つ
func close() -> void:
	_stop = true
	if _thread.is_started():
		while _thread.is_alive(): # ただ待つと、裏の仕事が画面の係の返事を待ったまま、お互いに止まってしまう
			RenderingServer.force_sync()
			OS.delay_msec(1)
		_thread.wait_to_finish()
	for one in _new:
		one.stage.free()
	_new.clear()
	if run:
		run.dispose()
		run = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		close()
