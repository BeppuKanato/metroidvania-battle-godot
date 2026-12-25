class_name MapMaker
extends Node
## 遊んでいる裏で、次の地図を作っておく係。
## 作り終わっていなければ、作り置き（Stock）から1枚出すので、待たされない。

var _thread: Thread
var _made: Maze


func _ready() -> void:
	_start()


## 新しい地図ができているか
func is_ready() -> bool:
	return _thread != null and not _thread.is_alive()


## 地図を1枚受け取る。渡したら、次の1枚を作り始める
func take() -> Maze:
	var maze: Maze = null
	if is_ready():
		maze = _thread.wait_to_finish()
		_start()
	return maze if maze else Stock.random_map()


func _start() -> void:
	_thread = Thread.new()
	_thread.start(_make.bind(randi() % 1000000), Thread.PRIORITY_LOW)


static func _make(seed_value: int) -> Maze:
	while not Scout.give_up:
		var maze := Finisher.make(Genes.usual(), seed_value)
		if maze:
			return maze
		seed_value += 1
	return null


func _exit_tree() -> void:
	Scout.give_up = true
	if _thread:
		_thread.wait_to_finish()
	Scout.give_up = false
