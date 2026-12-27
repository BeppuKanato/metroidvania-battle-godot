class_name Windows
extends RefCounted
## 「見えるのに行けない」場所を探して、壁をガラスに変える係（モードBだけで使う）。
## 地図の作り方は変えない。できあがった地図から、壁1枚で隣り合うのに、歩くと遠い部屋を見つける。
## 遠いかどうかは部屋の並びでなく、「行ける場所の表」（Maze.links）を実際にたどって測る。

const FAR := 60.0        ## これより歩く距離が長ければ「遠回り」（マス）
const FROM_START := 90.0 ## 始まりの部屋からも、これくらい離れた宝を優先する。始めてすぐ取られないように
const TALL := 3          ## ガラスの高さ（床のガラスでは幅）
const THICK := 3         ## ガラスにしてよい壁の厚さ
const PEEK := Vector2i(6, 4)  ## 宝のまわりの、ガラス越しに見える広さ

## 見つけた窓 { cells=ガラスにするマス, from=見る部屋, into=宝の部屋, view=見る人の立つマス, cell=宝のマス, walk=歩く距離, area=見える範囲 }

static func find(maze: Maze, avoid: Array) -> Array[Dictionary]:
	var best := {} # 部屋の組 → 窓。同じ組では、一番見やすいものだけ残す
	for y in range(4, maze.height - 5):
		for x in range(4, maze.width - 5):
			if maze.solid[y * maze.width + x] == 1 or maze.room[y * maze.width + x] < 0:
				continue
			for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]:
				var one := _look(maze, Vector2i(x, y), way, avoid)
				if one.is_empty():
					continue
				var key := [one.from, one.into]
				if not best.has(key) or one.score > best[key].score:
					best[key] = one
	var out: Array[Dictionary] = []
	var home := PackedInt32Array()
	for r in maze.starts:
		home.append(maze.spots[r][0])
	var from_start := distances(maze, home)
	for one: Dictionary in best.values():
		one.walk = distances(maze, [one.view], one.cell).get(one.cell, -1.0)
		one.start = from_start.get(one.cell, 0.0)
		if one.walk >= FAR:
			out.append(one)
	return out


## (x, y) から way の向きに薄い壁があり、その先に宝を置けるか。横の窓では y が窓の一番下、上の窓では x が左端
static func _look(maze: Maze, at: Vector2i, way: Vector2i, avoid: Array) -> Dictionary:
	var along := Vector2i.UP if way.y == 0 else Vector2i.RIGHT # 窓が伸びる向き
	var from := maze.room_at(at.x, at.y)
	var thick := 0
	while thick <= THICK and _is_plain_rock(maze, at + way * (thick + 1)):
		thick += 1
	if thick == 0 or thick > THICK:
		return {}
	var past := at + way * (thick + 1)
	var into := maze.room_at(past.x, past.y)
	if into < 0 or into == from or into in avoid:
		return {}
	var cells := PackedInt32Array()
	for i in TALL:
		var a := at + along * i
		var b := past + along * i
		if maze.room_at(a.x, a.y) != from or maze.is_solid(a.x, a.y) or maze.room_at(b.x, b.y) != into or maze.is_solid(b.x, b.y):
			return {}
		for deep in range(1, thick + 1):
			var c := a + way * deep
			if not _is_plain_rock(maze, c):
				return {}
			cells.append(c.y * maze.width + c.x)
	var treasure := -1
	for i: int in ([2, 3, 1] if way.y == 0 else [1]): # 窓から少し離して、宝の全体が見えるように
		var c := past + way * (i - 1) if way.y == 0 else past + along
		var cell := c.y * maze.width + c.x
		if maze.room_at(c.x, c.y) == into and maze.links.has(cell) and maze.can_stand(cell) and _is_clear(maze, past, c):
			treasure = cell
			break
	if treasure < 0:
		return {}
	var view := _stand(maze, at, from, way)
	if view < 0:
		return {}
	var gap := Vector2(maze.center(view) - maze.center(treasure))
	var middle := Vector2i(treasure % maze.width, treasure / maze.width)
	var area := Rect2i(middle - PEEK, PEEK * 2 + Vector2i.ONE)
	if way.x > 0: # 壁より手前は、見ている部屋なので含めない
		area = Rect2i(past.x, area.position.y, area.end.x - past.x, area.size.y)
	elif way.x < 0:
		area.size.x = past.x + 1 - area.position.x
	else:
		area.size.y = past.y + 1 - area.position.y
	return { cells = cells, from = from, into = into, view = view, cell = treasure, area = area, score = -gap.length() - thick * 2.0 }


static func _is_plain_rock(maze: Maze, at: Vector2i) -> bool:
	if not maze.inside(at.x, at.y):
		return false
	var c := at.y * maze.width + at.x
	return maze.tile[c] == Maze.Tile.ROCK and maze.crawl[c] == 0 and maze.shut[c] == 0


static func _is_clear(maze: Maze, from: Vector2i, to: Vector2i) -> bool:
	for x in range(mini(from.x, to.x), maxi(from.x, to.x) + 1):
		if maze.is_solid(x, from.y):
			return false
	return true


## 窓が見える所に、人が立てるマスがあるか
static func _stand(maze: Maze, at: Vector2i, room: int, way: Vector2i) -> int:
	for far in 7:
		for side: int in ([0, -1, 1, 2] if way.y == 0 else [0, 1, 2]):
			var c := at - way * far + (Vector2i(0, side) if way.y == 0 else Vector2i(side, 0))
			var cell := c.y * maze.width + c.x
			if maze.room_at(c.x, c.y) == room and maze.links.has(cell) and maze.can_stand(cell):
				return cell
	return -1


## 歩いて着くまでの距離の表。from のどれか一番近い所から測る。to に着いたら、そこでやめる
static func distances(maze: Maze, from: PackedInt32Array, to := -1) -> Dictionary:
	var far := {}
	for c in from:
		far[c] = 0.0
	var todo := from.duplicate()
	var i := 0
	while i < todo.size():
		var c := todo[i]
		i += 1
		if c == to:
			break
		for n: int in maze.links.get(c, []):
			if not far.has(n):
				far[n] = far[c] + maze.center(c).distance_to(maze.center(n))
				todo.append(n)
	return far


## 互いに離れた窓を選んで、壁をガラスにする
static func choose(maze: Maze, count: int, avoid: Array, random: RandomNumberGenerator) -> Array[Dictionary]:
	var list := find(maze, avoid)
	var out: Array[Dictionary] = []
	while out.size() < count and not list.is_empty():
		var best := {}
		var score := -INF
		for one in list:
			var least := 90.0
			for o in out:
				least = minf(least, maze.center(one.cell).distance_to(maze.center(o.cell)))
			var s := least + minf(one.walk, 200.0) * 0.25 - maxf(0.0, one.walk - 350.0) * 0.2 - maxf(0.0, FROM_START - one.start) * 1.5 + random.randf_range(0.0, 40.0)
			if s > score:
				score = s
				best = one
		out.append(best)
		var rest := list.filter(func(o: Dictionary) -> bool: return o.into != best.into and o.from != best.from and o.into != best.from and o.from != best.into)
		if out.size() + rest.size() < count: # 足りなくなるなら、宝の部屋が違うだけでよしとする
			rest = list.filter(func(o: Dictionary) -> bool: return o.into != best.into)
		list.assign(rest)
	for one in out:
		for c: int in one.cells:
			maze.glass[c] = true
	return out
