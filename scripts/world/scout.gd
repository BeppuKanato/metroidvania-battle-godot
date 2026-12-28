class_name Scout
extends RefCounted
## 「そこから、どう動けば、どこへ行けるか」を、実際に動かして調べる係。
## 作り方を信用せず、ゲームと同じ動きの計算で確かめるので、行けると出た場所には本当に行ける。
## できた表（links と moves）は、CPUが歩くときの道しるべにも使う。

## 試す動き方 [最初の向き, 切り替えるコマ, その後の向き, ジャンプ, 下]
const MOVES := [
	[-1, 0, -1, 0, 0], [1, 0, 1, 0, 0], [0, 0, 0, 0, 1], [-1, 6, 0, 0, 0], [1, 6, 0, 0, 0], [0, 0, 0, 1, 0],
	[-1, 0, -1, 1, 0], [0, 9, -1, 1, 0], [0, 16, -1, 1, 0], [-1, 8, 0, 1, 0], [-1, 16, 0, 1, 0], [-1, 15, 1, 1, 0], [-1, 24, 1, 1, 0],
	[1, 0, 1, 1, 0], [0, 9, 1, 1, 0], [0, 16, 1, 1, 0], [1, 8, 0, 1, 0], [1, 16, 0, 1, 0], [1, 15, -1, 1, 0], [1, 24, -1, 1, 0],
	# ここから細い道の中。切り替えの WHEN_OUT は「道から出た3コマ後」
	[-1, 0, -1, 0, 0], [1, 0, 1, 0, 0], [0, 0, 0, 1, 0], [0, 0, 0, 0, 1], [0, WHEN_OUT, -1, 1, 0], [0, WHEN_OUT, 1, 1, 0],
]
const FIRST_CRAWL := 20
const WHEN_OUT := -2
const LONGEST := 420  ## 1つの動きを追いかけるコマ数の上限

static var give_up := false  ## ゲームを閉じるとき、裏で調べている途中でもやめる合図

var maze: Maze
var links := {}
var moves := {}

var _mover := Mover.new()
var _keys := Mover.Keys.new()


func _init(target: Maze) -> void:
	maze = target
	_mover.maze = target
	_mover.can_double = false # 二段ジャンプなしでも詰まない地図にする


## from から行ける場所を、まだ調べていない分だけ全部調べる
func explore(from: PackedInt32Array) -> void:
	var todo := from.duplicate()
	var i := 0
	while i < todo.size() and not give_up:
		var c := todo[i]
		i += 1
		if links.has(c):
			continue
		links[c] = expand(c)
		for n: int in links[c]:
			if not links.has(n):
				todo.append(n)


## from から行けるマス（見つけた順）
func reach(from: PackedInt32Array) -> Dictionary:
	var seen := {}
	for c in from:
		seen[c] = true
	var todo := from.duplicate()
	var i := 0
	while i < todo.size():
		for n: int in links.get(todo[i], []):
			if not seen.has(n):
				seen[n] = true
				todo.append(n)
		i += 1
	return seen


## root へ戻ってこられるマス
func can_return(root: int) -> Dictionary:
	var into := {}
	for c: int in links:
		for n: int in links[c]:
			if into.has(n):
				into[n].append(c)
			else:
				into[n] = [c]
	var seen := { root: true }
	var todo := [root]
	var i := 0
	while i < todo.size():
		for n: int in into.get(todo[i], []):
			if not seen.has(n):
				seen[n] = true
				todo.append(n)
		i += 1
	return seen


## 地形が変わったマスの近くを、調べ直しにする
func forget_near(cells: PackedInt32Array) -> PackedInt32Array:
	var w := maze.width
	var near := {}
	for q in cells:
		var qx := q % w
		var qy := q / w
		for dy in range(-9, 10):
			for dx in range(-8, 9):
				near[(qy + dy) * w + qx + dx] = true
	var gone := PackedInt32Array()
	for c: int in near:
		if links.erase(c):
			gone.append(c)
	return gone


func expand(c: int) -> PackedInt32Array:
	var found := {} # 行き先 → 動き方。先に試した簡単な動きを優先する
	if maze.crawl[c] == 1:
		for m in range(FIRST_CRAWL, MOVES.size()):
			_try(c, m, true, found)
	else:
		for m in FIRST_CRAWL:
			_try(c, m, false, found)
	found.erase(c)
	moves[c] = found
	return PackedInt32Array(found.keys())


func _try(c: int, number: int, crawl: bool, found: Dictionary) -> void:
	var w := maze.width
	var cx := c % w
	var cy := c / w
	var move: Array = MOVES[number]
	var turn: int = move[1]
	var jumps: bool = move[3] == 1
	var downs: bool = move[4] == 1
	var p := _mover
	var k := _keys
	p.place(cx + 0.5, cy + 0.5 if crawl else cy + 1 - Mover.HALF_H)
	p.on_ground = not crawl
	k.jump = jumps
	var out_at := -1 # 細い道から出たコマ
	var still := 0
	for f in LONGEST:
		if turn == WHEN_OUT:
			k.dir = move[2] if out_at >= 0 and f > out_at + 3 else 0
		else:
			k.dir = move[0] if f < turn else move[2]
		k.pressed = jumps and f == 0 and not crawl
		k.down = downs and (out_at < 0 if crawl else f < 12)
		var last_x := p.x
		var last_y := p.y
		p.step(k)
		var px := floori(p.x)
		var py := floori(p.y)
		var n := py * w + px
		if maze.crawl[n] == 1:
			if n != c:
				if not found.has(n):
					found[n] = number
				return
		else:
			if out_at < 0:
				out_at = f
			if p.on_ground and (n != c or f > 20):
				if maze.can_stand(n):
					if not found.has(n):
						found[n] = number
				else: # 端に引っかかって立っているときは、隣のマスに立っているとみなす
					for side: int in [-1, 1]:
						if maze.can_stand(n + side) and absf(px + side + 0.5 - p.x) < 1.0 and not found.has(n + side):
							found[n + side] = number
				if n != c or jumps:
					return
		# しばらく止まったままなら、続けても結果は変わらない。つたをつかむ瞬間も1コマ止まるので、3コマ見る
		still = still + 1 if absf(p.x - last_x) < 1e-9 and absf(p.y - last_y) < 1e-9 else 0
		if still >= 3 and f > 30 and (out_at < 0 or f > out_at + 6):
			return


## 歩いて着くまでの距離の表。from のどれか一番近い所から測る
func distances(from: PackedInt32Array) -> Dictionary:
	var far := {}
	for c in from:
		far[c] = 0.0
	var todo := from.duplicate()
	var i := 0
	while i < todo.size():
		var c := todo[i]
		i += 1
		for n: int in links.get(c, []):
			if not far.has(n):
				far[n] = far[c] + maze.center(c).distance_to(maze.center(n))
				todo.append(n)
	return far
