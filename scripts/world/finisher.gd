class_name Finisher
extends RefCounted
## 設計図を、実際に歩ける地図に仕上げる。
## ゲームと同じ動きで歩いてみて（Scout）、届かない所や戻れない所があれば、足場やつたを足す。
## 直しきれなければ、その地図は使わない。

const W := Generator.W
const H := Generator.H

var plan: Generator
var maze: Maze
var scout: Scout

var _root := -1              ## 歩き始めるマス
var _unlocked := false       ## 技で開く扉も開けた状態で調べているか
var _locks: Array[Generator.Edge] = []

## 直す仕事の1つ。from の部屋にいるとき、goal へ行けるようにする
class Job:
	var name: String
	var from: int
	var room := -1  ## 着きたい部屋
	var cell := -1  ## 着きたいマス（近道の口）
	var near: Array[Generator.Room]

	func is_done(cells: Dictionary, rooms: Dictionary) -> bool:
		return cells.has(cell) if cell >= 0 else rooms.has(room)


## 種から、歩ける地図を1枚作る。この種ではできなければ null
static func make(genes: PackedFloat64Array, seed_value: int) -> Maze:
	var design := Generator.generate(genes, seed_value)
	if design == null:
		return null
	var finisher := Finisher.new()
	finisher.plan = design
	var made := finisher._finish()
	if made:
		made.seed_used = seed_value
	finisher._release()
	return made


func _finish() -> Maze:
	_build()
	scout = Scout.new(maze)
	for e in plan.edges:
		if e.kind in [Maze.CRACK, Maze.SEAL, Maze.TARGET]:
			_locks.append(e)
		if e.kind != Maze.DOOR and e.kind != Maze.SECRET:
			_close(e, true)
	_root = _find_root()
	if _root < 0 or not _mend():
		return null
	# 技の扉を開けた状態でも詰まないようにする
	for e in _locks:
		_close(e, false)
		scout.forget_near(e.path)
	_unlocked = true
	if not _mend():
		return null
	_find_spots(scout.reach([_root]))
	for e in _locks:
		if e.kind == Maze.TARGET and not _place_target(e):
			e.kind = Maze.CRACK # 的を置く場所がなければ、ひびの壁に替える
	for r in plan.starts:
		if maze.spots[r.index].is_empty():
			return null
	for e in _locks:
		_close(e, true)
	# 何も覚えていない状態から調べ直して、行き止まりで詰まないことを確かめる
	var last := Scout.new(maze)
	last.explore([_root])
	if Scout.give_up:
		return null
	var back := last.can_return(_root)
	for c: int in last.reach([_root]):
		if not back.has(c):
			return null
	maze.links = last.links
	maze.moves = last.moves
	_describe()
	return maze


func _build() -> void:
	maze = Maze.blank(W, H)
	for r in plan.all:
		for y in range(r.y, r.y + r.h):
			for x in range(r.x, r.x + r.w):
				if r.has_cell(x, y):
					maze.set_tile(y * W + x, Maze.Tile.EMPTY)
					maze.room[y * W + x] = r.index
	for r in plan.all:
		for c in r.rocks:
			maze.set_tile(c, Maze.Tile.PLANK if r.planks.has(c) else Maze.Tile.ROCK)
	for e in plan.edges:
		for c in e.path:
			if e.has_door:
				maze.set_tile(c, Maze.Tile.PLANK if not e.side and c / W == e.y else Maze.Tile.EMPTY)
			else:
				maze.set_tile(c, Maze.Tile.EMPTY)
				maze.crawl[c] = 1
	# 床や天井の扉の前後2マスは、岩をどけて幅いっぱい通れるようにする
	for e in plan.edges:
		if e.has_door and not e.side:
			for i in 3:
				for o: int in [-2, -1, 2, 3]:
					var c := (e.y + o) * W + e.x + i
					if maze.room[c] >= 0 and maze.tile[c] == Maze.Tile.ROCK:
						maze.set_tile(c, Maze.Tile.EMPTY)


func _close(e: Generator.Edge, closed: bool) -> void:
	maze.set_shut(e.path if e.has_door else e.path.slice(0, 1), closed)


func _find_root() -> int:
	var r := plan.placed[0]
	for y in range(r.y + r.h - 1, r.y - 1, -1):
		for i in r.w:
			var c := y * W + r.x + ((r.w >> 1) + i) % r.w
			if maze.can_stand(c):
				return c
	return -1


# ---- 直す ----

func _jobs() -> Array[Job]:
	var out: Array[Job] = []
	for e in plan.edges:
		if _locks.has(e) and not _unlocked:
			continue
		var job := Job.new()
		if e.kind == Maze.SHORTCUT: # 近道は奥の側の口まで行ければよい
			if e.path.size() < 2:
				continue
			job.cell = e.path[-1]
			job.name = "cut%d" % job.cell
			job.from = e.b.index
			job.near = [e.b]
		else:
			job.room = e.b.index
			job.name = "room%d" % job.room
			job.from = e.a.index
			job.near = [e.a, e.b]
		out.append(job)
	return out


## 全部の部屋へ行けて、どこからでも戻れるようになるまで、足場を足す
func _mend() -> bool:
	const GAP := 4 # 登れない高さの目安
	var jobs := _jobs()
	var tries := {}
	for i in 220:
		if Scout.give_up:
			return false
		var cells := _walkable()
		var seen_rooms := {}
		for c: int in cells:
			seen_rooms[maze.room[c]] = true
		var job: Job = null
		var all_done := true
		for j in jobs:
			if not j.is_done(cells, seen_rooms):
				all_done = false
				if seen_rooms.has(j.from):
					job = j
					break
		if job == null:
			if not all_done:
				return false
			job = Job.new()
		var from := {}
		var home := {}
		if job.name == "": # 行けるけれど戻れない場所から、戻れる場所へ
			home = scout.can_return(_root)
			var stuck := cells.keys().filter(func(c: int) -> bool: return not home.has(c))
			if stuck.is_empty():
				return true
			var r := maze.room[stuck[0]]
			job.name = "back%d" % r if r >= 0 else "back-1%d" % stuck[0]
			job.near.assign([plan.all[r]] if r >= 0 else [])
			for c: int in stuck:
				if maze.room[c] == r:
					from[c] = true
		else:
			for c: int in cells:
				if maze.room[c] == job.from:
					from[c] = true
		var n: int = tries.get(job.name, 0) + 1
		tries[job.name] = n
		if n > 9:
			return false
		var added := _ladder(from, job, home, maxi(1, GAP - (n >> 1)), n > 1)
		# 地面の盛り上がりが道をふさいでいたら、平らにする
		if added < 0 or added == 0 and n > 2:
			var dug := PackedInt32Array()
			for r in job.near:
				for c in r.rocks:
					if maze.tile[c] == Maze.Tile.ROCK and not r.planks.has(c):
						dug.append(c)
			if dug.is_empty() and n > 6:
				return false
			for c in dug:
				maze.set_tile(c, Maze.Tile.EMPTY)
			scout.forget_near(dug)
	return false


## 今の地形で行けるマス。調べ直しになっている分は調べる
func _walkable() -> Dictionary:
	scout.explore([_root])
	while not Scout.give_up:
		var cells := scout.reach([_root])
		var missing := PackedInt32Array()
		for c: int in cells:
			if not scout.links.has(c):
				missing.append(c)
		if missing.is_empty():
			return cells
		scout.explore(missing)
	return {}


## from のどこかから目標まで空きマスをたどり、登れない高さごとに足場を置く。
## 戻り値は、置いた数。道そのものがなければ -1
func _ladder(from: Dictionary, job: Job, home: Dictionary, gap: int, strict: bool) -> int:
	var path := _air_path(from, job, home)
	if path.is_empty():
		return -1
	var made := PackedInt32Array()
	if not strict:
		_hang_vines(path, made)
	var sx := path[0] % W # 最後に立てた場所
	var sy := path[0] / W
	var px := sx
	var last := -1
	for c in path:
		var x := c % W
		var y := c / W
		var was := px
		px = x
		if strict and maze.crawl[c] == 1 and last >= 0 and maze.crawl[last] == 0 and x != was and not maze.can_stand(y * W + was) and maze.tile[last + W] == Maze.Tile.EMPTY:
			maze.set_tile(last + W, Maze.Tile.PLANK) # 細い道の口の前に、足がかりを置く
			made.append(last + W)
		last = c
		if maze.crawl[c] == 1 or maze.can_stand(c):
			sx = x
			sy = y
			continue
		if sy - y >= gap or (x != was if strict else absi(x - sx) >= 4 and y <= sy):
			if strict or maze.tile[c] != Maze.Tile.VINE:
				_shelf(x, y + 1, strict, made)
			sx = x
			sy = y
	scout.forget_near(made)
	return made.size()


func _air_path(from: Dictionary, job: Job, home: Dictionary) -> PackedInt32Array:
	var before := {}
	for c: int in from:
		before[c] = -1
	var todo := PackedInt32Array(from.keys())
	var end := -1
	var i := 0
	while i < todo.size():
		var c := todo[i]
		i += 1
		if not from.has(c):
			var arrived := home.has(c) if job.room < 0 and job.cell < 0 else c == job.cell if job.cell >= 0 else maze.room[c] == job.room and maze.can_stand(c)
			if arrived:
				end = c
				break
		for o: int in [1, -1, -W, W]:
			if not before.has(c + o) and maze.solid[c + o] == 0:
				before[c + o] = c
				todo.append(c + o)
	var path := PackedInt32Array()
	while end >= 0:
		path.append(end)
		end = before[end]
	path.reverse()
	return path


## 幅3〜5マスの足場。場所によって左右にずらす
func _shelf(x: int, y: int, strict: bool, made: PackedInt32Array) -> void:
	var v := (x * 7 + y * 11) % 5
	for side: Array in [[-1, 0, [1, 0, 2, 1, 3][v]], [1, 1, [1, 2, 0, 3, 1][v]]]:
		for i in range(side[1], side[2] + 1):
			var n: int = y * W + x + side[0] * i
			var free := maze.tile[n] == Maze.Tile.EMPTY or strict and maze.tile[n] == Maze.Tile.VINE
			if not free or maze.crawl[n] == 1 or maze.shut[n] == 1:
				break
			maze.set_tile(n, Maze.Tile.PLANK)
			made.append(n)


## まっすぐ高く登る所は、足場を並べる代わりに、つたを1本たらす
func _hang_vines(path: PackedInt32Array, made: PackedInt32Array) -> void:
	var i := 1
	while i < path.size():
		var j := i
		while j + 1 < path.size() and path[j + 1] == path[j] - W and maze.crawl[path[j + 1]] == 0:
			j += 1
		var x := path[i] % W
		var low := path[i] / W
		var high := path[j] / W
		if low - high >= 9 and (x + low) % 3 != 0 and maze.tile[path[j] + W] == Maze.Tile.EMPTY:
			var y := low
			while y > high + 1:
				var n := y * W + x
				if maze.tile[n] == Maze.Tile.EMPTY:
					maze.set_tile(n, Maze.Tile.VINE)
					made.append(n)
				elif maze.tile[n] == Maze.Tile.ROCK:
					break
				y -= 1
			_shelf(x, high + 1, false, made)
		i = maxi(i, j) + 1


# ---- 仕上げ ----

func _find_spots(cells: Dictionary) -> void:
	maze.spots.clear()
	for r in plan.all:
		maze.spots.append(PackedInt32Array())
	for c: int in cells:
		if maze.room[c] >= 0 and maze.crawl[c] == 0:
			maze.spots[maze.room[c]].append(c)


## 撃つ的を、部屋の高い所で、床から見えて、扉から離れた壁ぎわに置く
func _place_target(e: Generator.Edge) -> bool:
	var r := e.a
	var best := 0
	for y in range(r.y + 1, r.y + r.h - 6):
		for x in range(r.x + 1, r.x + r.w - 1):
			if not maze.is_solid(x - 2, y) and not maze.is_solid(x + 2, y):
				continue
			if not _is_open_square(x, y, r.index):
				continue
			if r.doors.any(func(q: int) -> bool: return Vector2(q % W - x, q / W - y).length() < 4):
				continue
			var count := 0
			for c in maze.spots[r.index]:
				var a := c % W
				var b := c / W
				if b - y >= 5 and Vector2(a - x, b - y).length() < 15 and maze.sees(Vector2(x, y), Vector2(a, b), 2.0):
					count += 1
			if count > best:
				best = count
				e.target = Vector2(x + 0.5, y + 0.5)
	return best >= 3


func _is_open_square(x: int, y: int, room: int) -> bool:
	for i in 9:
		var c := (y + i / 3 - 1) * W + x + i % 3 - 1
		if maze.tile[c] != Maze.Tile.EMPTY or maze.room[c] != room:
			return false
	return true


func _describe() -> void:
	for r in plan.all:
		maze.rooms.append({ type = r.type, x = r.x, y = r.y, w = r.w, h = r.h })
	for e in plan.edges:
		maze.passages.append({ kind = e.kind, a = e.a.index, b = e.b.index, side = e.side, cells = e.path, middle = e.middle, clue = e.clue, target = e.target })
	for r in plan.starts:
		maze.starts.append(r.index)
	for r in plan.pockets:
		maze.pockets.append(r.index)
	for r in plan.secrets:
		maze.secrets.append(r.index)


## 部屋どうしが互いに指し合っていると、メモリが片付かないので、ほどいておく
func _release() -> void:
	for r in plan.rooms:
		r.parent = null
	plan.edges.clear()
