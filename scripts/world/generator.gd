class_name Generator
extends RefCounted
## 対戦用の地図の設計図を作る。遺伝子40個と種が同じなら、JavaScript版の gen.js と同じ地図になる。
## 流れ: 区切る → 順路を伸ばす → 種類を決める → 対戦用の仕掛け → 扉 → 掘る → 秘境 → 近道 → 足場
## 歩けるかどうかの検査と補修は finisher.gd がする。

const W := 284
const H := 212
const ROOMS := 72
const POCKETS := 12    ## 宝の部屋のために空けておく区画
const NONE := 1 << 40

class Room:
	var id: int
	var leaf: Rect2i       ## 割り当てられた区画
	var shaft: bool
	var type := ""
	var degree := 0        ## つながっている扉の数
	var stage := -1        ## -1 はまだ使っていない区画
	var order := 0
	var depth := 0
	var parent: Room
	var ports: Array = []  ## 扉の [向き, 位置]
	var doors: Array[int] = []
	var cuts: Array[Rect2i] = []  ## 切り欠いた角
	var x := 0
	var y := 0
	var w := 0
	var h := 0
	var rocks: Array[int] = []    ## 中に置いた岩と板のマス
	var planks := {}              ## そのうち、下から抜けられる板
	var index := -1

	func has_cell(cx: int, cy: int) -> bool:
		if cx < x or cx >= x + w or cy < y or cy >= y + h:
			return false
		for c in cuts:
			if cx >= c.position.x and cx < c.end.x and cy >= c.position.y and cy < c.end.y:
				return false
		return true

class Edge:
	var a: Room
	var b: Room
	var kind := Maze.DOOR
	var has_door := false
	var side := false      ## 横向きの扉か（false なら床や天井）
	var x := 0
	var y := 0
	var path := PackedInt32Array()
	var middle := 0
	var clue := PackedInt32Array()
	var target := Vector2.ZERO

	func _init(from: Room, to: Room, what: StringName) -> void:
		a = from
		b = to
		kind = what

var rooms: Array[Room] = []
var placed: Array[Room] = []
var edges: Array[Edge] = []
var starts: Array[Room] = []
var pockets: Array[Room] = []
var secrets: Array[Room] = []
var all: Array[Room] = []

var _genes: PackedFloat64Array
var _state := 0                 ## 乱数の状態
var _strict := true
var _gaps := PackedInt32Array() ## 区画どうしの離れ具合（0なら壁を共有）
var _used := PackedInt32Array() ## マスを使っているもの。0=空き、正=部屋、負=道


## 設計図を1枚作る。うまくいかなければ少し違う種でやり直す。だめなら null
static func generate(genes: PackedFloat64Array, seed_value: int) -> Generator:
	for i in 40:
		var g := Generator.new()
		if g._attempt(genes, seed_value * 1000 + i, i < 30):
			return g
	return null


func _attempt(genes: PackedFloat64Array, seed_value: int, strict: bool) -> bool:
	_genes = genes
	_state = seed_value & 0xffffffff
	_strict = strict
	_used.resize(W * H)
	_split()
	if not _grow_route():
		return false
	_choose_types()
	_choose_starts()
	_add_loops()
	if not _add_pockets():
		return false
	_place_doors()
	for r in placed + pockets:
		_carve(r)
	_open_doors()
	_add_secret()
	_add_shortcuts()
	all = placed + pockets + secrets
	for r in all:
		_furnish(r)
	_leave_clue()
	for i in all.size():
		all[i].index = i
	return _all_connected()


# ---- 乱数と抽選 ----

func _random() -> float:
	_state = (_state + 0x6D2B79F5) & 0xffffffff
	var t := _mul(_state ^ (_state >> 15), 1 | _state)
	t = ((t + _mul(t ^ (t >> 7), 61 | t)) & 0xffffffff) ^ t
	return float(t ^ (t >> 14)) / 4294967296.0


static func _mul(a: int, b: int) -> int:
	return (a * b) & 0xffffffff


func _int(a: int, b: int) -> int:
	return a + floori(_random() * (b - a + 1))


## 遺伝子を番号（1〜40）で読む
func _gene(number: int) -> float:
	return _genes[number - 1]


## 点数が高いほど選ばれやすい抽選。list が空なら null
func _draw(list: Array, score: Callable) -> Variant:
	if list.is_empty():
		return null
	var weights := PackedFloat64Array()
	var total := 0.0
	for item: Variant in list:
		var v := 1.0 + 5.0 * float(score.call(item)) / 4096.0 # e の「5×点数」乗の近似
		for i in 12:
			v *= v
		weights.append(v)
		total += v
	var r := _random() * total
	for i in weights.size():
		r -= weights[i]
		if r <= 0.0:
			return list[i]
	return list[-1]


static func _round(v: float) -> int:
	return floori(v + 0.5)


# ---- 1. 区切る ----

## 縦穴を先に縦長で切り取り、残りをBSPで区切る
func _split() -> void:
	var count := 2 + _round(_gene(5) * 3)
	var leaves: Array[Rect2i] = []
	var shafts: Array[Rect2i] = []
	var x0 := 0
	for i in count:
		var cx := _round(W * (i + 1) / float(count + 1)) + _int(-6, 6) - 6
		var h := _int(70, 112)
		var y := _int(0, H - h)
		if cx > x0:
			leaves.append(Rect2i(x0, 0, cx - x0, H))
		if y >= 13:
			leaves.append(Rect2i(cx, 0, 13, y))
		if H - y - h >= 13:
			leaves.append(Rect2i(cx, y + h, 13, H - y - h))
		shafts.append(Rect2i(cx, y, 13, h))
		x0 = cx + 13
	leaves.append(Rect2i(x0, 0, W - x0, H))
	while leaves.size() + count < ROOMS:
		leaves.assign(_sorted(leaves, func(l: Rect2i) -> float: return -l.get_area()))
		if not _split_one(leaves):
			break
	for l: Rect2i in shafts + leaves:
		var r := Room.new()
		r.id = rooms.size()
		r.leaf = l
		r.shaft = r.id < count
		r.type = "縦穴" if r.shaft else ""
		rooms.append(r)
	_gaps.resize(rooms.size() * rooms.size())
	for a in rooms:
		for b in rooms:
			_gaps[a.id * rooms.size() + b.id] = _measure_gap(a.leaf, b.leaf)


func _split_one(leaves: Array[Rect2i]) -> bool:
	const MIN_W := 17
	const MIN_H := 13
	for i in leaves.size():
		var l := leaves[i]
		var w := l.size.x
		var h := l.size.y
		var can_v := w >= MIN_W * 2
		var can_h := h >= MIN_H * 2
		if not can_v and not can_h:
			continue
		var vertical := can_v
		if can_v and can_h:
			vertical = _random() < (0.9 if w > h * 1.5 else 0.1 if h > w else 0.4)
		leaves.remove_at(i)
		if vertical:
			var k := maxi(MIN_W, mini(w - MIN_W, _round(w * (0.36 + (0.64 - 0.36) * _random()))))
			leaves.insert(i, Rect2i(l.position, Vector2i(k, h)))
			leaves.insert(i + 1, Rect2i(l.position + Vector2i(k, 0), Vector2i(w - k, h)))
		else:
			var k := maxi(MIN_H, mini(h - MIN_H, _round(h * (0.36 + (0.64 - 0.36) * _random()))))
			leaves.insert(i, Rect2i(l.position, Vector2i(w, k)))
			leaves.insert(i + 1, Rect2i(l.position + Vector2i(0, k), Vector2i(w, h - k)))
		return true
	return false


static func _measure_gap(p: Rect2i, q: Rect2i) -> int:
	var ox := mini(p.end.x, q.end.x) - maxi(p.position.x, q.position.x)
	var oy := mini(p.end.y, q.end.y) - maxi(p.position.y, q.position.y)
	return maxi(0, -ox) + maxi(0, -oy) + (8 if maxi(ox, oy) < 5 else 0)


func _gap(a: Room, b: Room) -> int:
	return _gaps[a.id * rooms.size() + b.id]


## 小さい順に並べる。同じ値なら元の順を守る（Godotの sort は守らないので、番号も比べる）
static func _sorted(list: Array, key: Callable) -> Array:
	var tagged := []
	for i in list.size():
		tagged.append([float(key.call(list[i])), i])
	tagged.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0] or p[0] == q[0] and p[1] < q[1])
	return tagged.map(func(t: Array) -> Variant: return list[t[1]])


# ---- 2. 順路を伸ばす ----

## 壁を共有する隣の部屋どうしだけをつないで、部屋を増やしていく
func _grow_route() -> bool:
	var near_shaft := rooms.filter(func(r: Room) -> bool: return not r.shaft and _gap(r, rooms[0]) == 0)
	if near_shaft.is_empty():
		return false
	_put(near_shaft[_int(0, near_shaft.size() - 1)], null)
	placed[0].type = "休憩"
	_put(rooms[0], placed[0])
	_random() # JavaScript版では、ここで能力の順番を決めている。乱数の並びをそろえるために1つ捨てる
	var target := rooms.size() - 1 - POCKETS
	while placed.size() < target:
		var last := placed[-1]
		var pick: Variant = _draw(_free_pairs(), func(pair: Array) -> float:
			var a: Room = pair[0]
			var b: Room = pair[1]
			return 1.2 * (1.0 - _gene(1) if a == last else _gene(1)) + _gene(4) * (0.8 if a.shaft else 0.0) + (0.5 if b.shaft else 0.0) + _crowd(a))
		if pick == null:
			return false
		_put(pick[1], pick[0])
	return true


func _put(r: Room, parent: Room) -> void:
	r.stage = 0
	r.order = placed.size()
	r.parent = parent
	r.depth = parent.depth + 1 if parent else 0
	placed.append(r)
	if parent:
		parent.degree += 1
		r.degree += 1
		edges.append(Edge.new(parent, r, Maze.DOOR))


## 使った部屋と、その隣のまだ使っていない区画の組
func _free_pairs() -> Array:
	var out := []
	for a in placed:
		for b in rooms:
			if b.stage < 0 and _gap(a, b) == 0:
				out.append([a, b])
	return out


## 扉が増えすぎないようにする減点
static func _crowd(a: Room) -> float:
	if a.shaft:
		return 0.0
	return -2.0 if a.degree >= 4 else -0.5 if a.degree >= 3 else 0.0


# ---- 3. 種類を決める ----

func _choose_types() -> void:
	var rests: Array[Room] = [placed[0]]
	for r in placed:
		if r.type != "":
			continue
		var tense := 0 # 前の休憩から、アクションがいくつ続いたか
		var p := r.parent
		while p and p.type != "休憩":
			if p.type == "アクション":
				tense += 1
			p = p.parent
		var rest_ok := rests.size() < 3 and rests.all(func(q: Room) -> bool: return _steps_between(q, r) >= 5)
		var best := -INF
		for type: String in ["通路", "アクション", "休憩"]:
			var score := (-1.4 * _gene(2) if r.parent.type == type else 0.0) + 0.5 * _random()
			match type:
				"通路": score += 0.55 + (0.25 if r.leaf.size.x > r.leaf.size.y * 1.2 else 0.0)
				"アクション": score += 0.7
				"休憩": score += _gene(3) * (0.3 + 0.6 * mini(2, tense)) if rest_ok else -9.0
			if score > best:
				best = score
				r.type = type
		if r.type == "休憩":
			rests.append(r)


static func _steps_between(a: Room, b: Room) -> int:
	var up := {}
	var n := 0
	var p := a
	while p:
		up[p] = n
		n += 1
		p = p.parent
	n = 0
	p = b
	while p:
		if up.has(p):
			return n + up[p]
		n += 1
		p = p.parent
	return 99


# ---- 4. 対戦用の仕掛け ----

static func _away(a: Room, b: Room) -> float:
	var dx := (a.leaf.position.x + a.leaf.size.x / 2.0) - (b.leaf.position.x + b.leaf.size.x / 2.0)
	var dy := (a.leaf.position.y + a.leaf.size.y / 2.0) - (b.leaf.position.y + b.leaf.size.y / 2.0)
	return sqrt(dx * dx + dy * dy)


## 開始地点を、互いに一番遠い4部屋に置く
func _choose_starts() -> void:
	var pool := placed.filter(func(q: Room) -> bool: return not q.shaft)
	var far: Room = _sorted(pool, func(q: Room) -> float: return q.leaf.position.x + q.leaf.position.y)[0]
	while starts.size() < 4:
		starts.append(far)
		var rest := pool.filter(func(q: Room) -> bool: return not starts.has(q))
		far = _sorted(rest, func(q: Room) -> float: return -_nearest_away(starts, q))[0]
	for q in placed:
		if q.type == "休憩" and not starts.has(q):
			q.type = "通路"
	for q in starts:
		q.type = "休憩"


static func _nearest_away(from: Array[Room], q: Room) -> float:
	var best := INF
	for r in from:
		best = minf(best, _away(r, q))
	return best


## 遠回りになっている隣どうしに扉を足して、行き止まりを減らす
func _add_loops() -> void:
	for i in 14:
		var steps := _all_steps()
		var list := []
		for a in placed:
			for b in placed:
				if a.order < b.order and _gap(a, b) == 0 and steps[a.id][b.id] >= 4:
					list.append([a, b, steps[a.id][b.id]])
		var pick: Variant = _draw(list, func(c: Array) -> float: return c[2] / 12.0 + _crowd(c[0]) + _crowd(c[1]))
		if pick == null:
			return
		pick[0].degree += 1
		pick[1].degree += 1
		edges.append(Edge.new(pick[0], pick[1], Maze.DOOR))


## 部屋から部屋へ、扉をいくつ通るか。steps[aの番号][bの番号]
func _all_steps() -> Dictionary:
	var beside := {}
	for r in rooms:
		beside[r.id] = []
	for e in edges:
		beside[e.a.id].append(e.b.id)
		beside[e.b.id].append(e.a.id)
	var out := {}
	for r in placed:
		var steps := { r.id: 0 }
		var todo := [r.id]
		var i := 0
		while i < todo.size():
			for n: int in beside[todo[i]]:
				if not steps.has(n):
					steps[n] = steps[todo[i]] + 1
					todo.append(n)
			i += 1
		out[r.id] = steps
	return out


## 技で開く宝の部屋を付ける。3種類の道がそろわなければ作り直す
func _add_pockets() -> bool:
	var kinds := {}
	for kind: StringName in [Maze.TARGET, Maze.SEAL, Maze.CRACK]:
		for i in 4:
			var list := []
			for b in rooms:
				if b.stage < 0:
					for a in placed:
						# 的は、置けるだけ広い部屋に限る
						var fits := kind != Maze.TARGET or a.leaf.size.y >= 14 and a.leaf.size.x >= 13
						if not starts.has(a) and _gap(a, b) == 0 and fits:
							list.append([a, b])
			var pick: Variant = _draw(list, func(c: Array) -> float: return _crowd(c[0]) + 0.15 * minf(6.0, _nearest_away(pockets, c[1]) / 20.0))
			if pick == null:
				break
			var from: Room = pick[0]
			var to: Room = pick[1]
			to.type = "宝"
			to.stage = 0
			to.parent = from
			to.depth = from.depth + 1
			from.degree += 1
			pockets.append(to)
			edges.append(Edge.new(from, to, kind))
			kinds[kind] = true
	return kinds.size() == 3 or not _strict


# ---- 5. 扉と、部屋の形 ----

## 共有する壁の上に、幅3マスの扉の位置を決める。横の扉は床に近いほうへ寄せる
func _place_doors() -> void:
	for e in edges:
		var p := e.a.leaf
		var q := e.b.leaf
		var right := p.end.x == q.position.x
		var left := q.end.x == p.position.x
		var down := p.end.y == q.position.y
		e.has_door = true
		if right or left:
			var low := maxi(p.position.y, q.position.y) + 1
			var high := mini(p.end.y, q.end.y) - 4
			e.side = true
			e.y = maxi(low, high - _int(0, 2))
			e.x = (q.position.x if right else p.position.x) - 1
			e.a.ports.append(["R" if right else "L", e.y])
			e.b.ports.append(["L" if right else "R", e.y])
		else:
			e.x = _int(maxi(p.position.x, q.position.x) + 1, mini(p.end.x, q.end.x) - 4)
			e.y = (q.position.y if down else p.position.y) - 1
			e.a.ports.append(["D" if down else "U", e.x])
			e.b.ports.append(["U" if down else "D", e.x])


## 部屋の大きさを決めて掘る。扉のある側は壁まで広げ、ない側は岩を残す（近道や細道が通る場所になる）
func _carve(r: Room) -> void:
	var l := r.leaf
	var lw := l.size.x
	var lh := l.size.y
	if r.type == "宝":
		r.x = l.position.x + 1
		r.y = l.position.y + 1
		r.w = lw - 2
		r.h = lh - 2
	elif r.type == "秘境":
		var aw := lw - 4
		var ah := lh - 4
		r.w = maxi(4, _round(4 + (aw - 4) * _gene(32)))
		r.h = maxi(2, _round(2 + (ah - 2) * _gene(32)))
		r.x = l.position.x + 2 + _int(0, aw - r.w)
		r.y = l.position.y + 2 + _int(0, ah - r.h)
	else:
		var first: int = Genes.KNOB_START[r.type]
		var relief := _gene(first + 1)
		var margin := _gene(first + 3)
		var fw := lw - 2
		var fh := lh - 2
		var k := 0.7 + (1.0 - 0.7) * margin
		var w: float = fw if r.shaft or r.type == "通路" else maxf(8, fw * k)
		var h: float = fh if r.shaft else 5 + relief * 4 + margin * 3 if r.type == "通路" else maxf(7, fh * k)
		var xs := _span(l.position.x + 1, l.end.x - 1, _has_port(r, "L"), _has_port(r, "R"), _ports_at(r, "UD"), w)
		var ys := _span(l.position.y + 1, l.end.y - 1, _has_port(r, "U"), _has_port(r, "D"), _ports_at(r, "LR"), h)
		r.x = xs.x
		r.y = ys.x
		r.w = xs.y - xs.x
		r.h = ys.y - ys.x
		_cut_corners(r, relief)
	for y in range(r.y, r.y + r.h):
		for x in range(r.x, r.x + r.w):
			if r.has_cell(x, y):
				_used[y * W + x] = r.id + 1


static func _has_port(r: Room, side: String) -> bool:
	return r.ports.any(func(p: Array) -> bool: return p[0] == side)


static func _ports_at(r: Room, sides: String) -> Array:
	return r.ports.filter(func(p: Array) -> bool: return sides.contains(p[0])).map(func(p: Array) -> int: return p[1])


## lo〜hi の中で、扉の位置を全部含む、長さ want くらいの区間を選ぶ
func _span(lo: int, hi: int, touch_lo: bool, touch_hi: bool, ports: Array, want: float) -> Vector2i:
	var a := lo
	var b := hi
	if not touch_lo:
		a = hi
		for v: int in ports:
			a = mini(a, v)
	if not touch_hi:
		b = lo
		for v: int in ports:
			b = maxi(b, v + 3)
	if a > b or not touch_lo and not touch_hi and ports.is_empty():
		a = _int(lo, hi)
		b = a
	while b - a < minf(want, hi - lo):
		if a > lo and (b >= hi or _random() < 0.5):
			a -= 1
		else:
			b += 1
	return Vector2i(a, b)


## 角を切り欠いて、L字や段のある形にする
func _cut_corners(r: Room, relief: float) -> void:
	if relief < 0.05 or r.w < 6 or r.h < 5:
		return
	var corners := [[false, false], [true, false], [false, true], [true, true]] # [右か, 下か]
	for i in range(3, 0, -1):
		var j := _int(0, i)
		var keep: Array = corners[i]
		corners[i] = corners[j]
		corners[j] = keep
	for corner: Array in corners:
		if _random() > 0.3 + 0.6 * relief:
			continue
		for t in 6:
			var cw := _int(2, maxi(2, _round(r.w * 0.6)))
			var ch := _int(2, maxi(2, _round(r.h * (0.3 if r.shaft else 0.6))))
			var before := r.cuts.duplicate()
			r.cuts.append(_corner_box(r, corner, cw, ch))
			if _random() < relief and ch > 3: # もう1段
				r.cuts.append(_corner_box(r, corner, mini(r.w - 3, cw + _int(2, 4)), ch >> 1))
			if _is_passable(r):
				break
			r.cuts = before


static func _corner_box(r: Room, corner: Array, w: int, h: int) -> Rect2i:
	return Rect2i(r.x + r.w - w if corner[0] else r.x, r.y + r.h - h if corner[1] else r.y, w, h)


## 幅3マスのまま、部屋の全体と全部の扉へ通れる形か
static func _is_passable(r: Room) -> bool:
	var w := r.w
	var h := r.h
	var inside := PackedByteArray()
	inside.resize(w * h)
	for y in h:
		for x in w:
			inside[y * w + x] = 1 if r.has_cell(r.x + x, r.y + y) else 0
	var fits := PackedByteArray() # 3x3の四角の左上を置けるか
	fits.resize(w * h)
	var covered := PackedByteArray()
	covered.resize(w * h)
	var count := 0
	var first := -1
	for y in h - 2:
		for x in w - 2:
			var ok := true
			for i in 9:
				if inside[(y + i / 3) * w + x + i % 3] == 0:
					ok = false
					break
			if not ok:
				continue
			fits[y * w + x] = 1
			count += 1
			if first < 0:
				first = y * w + x
			for i in 9:
				covered[(y + i / 3) * w + x + i % 3] = 1
	if count == 0 or inside != covered: # 細い出っ張りは作らない
		return false
	var todo := PackedInt32Array([first])
	fits[first] = 2
	var i := 0
	while i < todo.size():
		var c := todo[i]
		i += 1
		for n: int in [c + 1 if c % w < w - 1 else -1, c - 1 if c % w > 0 else -1, c + w, c - w]:
			if n >= 0 and n < fits.size() and fits[n] == 1:
				fits[n] = 2
				todo.append(n)
	if todo.size() != count:
		return false
	for port: Array in r.ports:
		var at: int = port[1]
		var x: int = 0 if port[0] == "L" else w - 3 if port[0] == "R" else at - r.x
		var y: int = 0 if port[0] == "U" else h - 3 if port[0] == "D" else at - r.y
		if x < 0 or y < 0 or x >= w or y >= h or fits[y * w + x] != 2:
			return false
	return true


func _open_doors() -> void:
	for i in edges.size():
		var e := edges[i]
		for u in 3:
			for v in 2:
				var c := (e.y + u) * W + e.x + v if e.side else (e.y + v) * W + e.x + u
				e.path.append(c)
				_used[c] = -(i + 1)
		e.middle = (e.y + 1) * W + e.x if e.side else e.y * W + e.x + 1
		e.a.doors.append(e.middle)
		e.b.doors.append(e.middle + (1 if e.side else W))


# ---- 6. 1マスの細い道を掘る ----

const AROUND := [1, -1, W, -W]

## a の部屋（または from のマス）から、b の部屋（または to のマス）まで、ほかの部屋や道に触れずに掘れる一番安い道
func _dig(a: Room, b: Room, from := -1, to := -1, ignore := NONE) -> PackedInt32Array:
	var cost := PackedFloat64Array()
	cost.resize(W * H * 4)
	cost.fill(1e9)
	var before := PackedInt32Array()
	before.resize(W * H * 4)
	var heap_cost := PackedFloat64Array()
	var heap_key := PackedInt32Array() # マス×4 + 向き
	var begin: Array = [] # [マス, 向き, 最初の値段]
	if from >= 0:
		for d in 4:
			begin.append([from, d, 0.0])
	else:
		for x in range(a.x, a.x + a.w):
			for row: Array in [[a.y - 1, 3], [a.y + a.h, 2]]:
				if row[0] > 0 and row[0] < H and _touching(row[0] * W + x, a, b, ignore) >= 8:
					begin.append([row[0] * W + x, row[1], _entry_cost(a, row[0] * W + x)])
		for y in range(a.y, a.y + a.h):
			for column: Array in [[a.x - 1, 1], [a.x + a.w, 0]]:
				if _touching(y * W + column[0], a, b, ignore) >= 8:
					begin.append([y * W + column[0], column[1], _entry_cost(a, y * W + column[0])])
	for s: Array in begin:
		var key: int = s[0] * 4 + s[1]
		if s[2] < cost[key]:
			cost[key] = s[2]
			before[key] = -1
			_push(heap_cost, heap_key, s[2], key)
	while not heap_key.is_empty():
		var now := heap_cost[0]
		var key := heap_key[0]
		_pop(heap_cost, heap_key)
		if now > cost[key]:
			continue
		var c := key >> 2
		var d := key & 3
		var touch := _touching(c, a, b, ignore)
		if c == to if to >= 0 else touch > 0 and touch % 8 > 0:
			return _trace(before, key)
		for e in 4:
			if (e ^ 1) == d: # 引き返さない
				continue
			var n: int = c + AROUND[e]
			var t := _touching(n, a, b, ignore)
			if t < 0 or t >= 8 or to >= 0 and t % 8 > 0:
				continue
			var next := now + 1.0 + (0.0 if e == d else 1.5) + (_entry_cost(b, n) if t % 8 > 0 else 0.0)
			if next < cost[n * 4 + e]:
				cost[n * 4 + e] = next
				before[n * 4 + e] = key
				_push(heap_cost, heap_key, next, n * 4 + e)
	return PackedInt32Array()


## そのマスの隣に a の部屋と b の部屋がいくつあるか（aの数×8 + bの数）。掘れないマスなら -1
func _touching(c: int, a: Room, b: Room, ignore: int) -> int:
	var x := c % W
	var y := c / W
	if x < 1 or y < 1 or x > W - 2 or y > H - 2 or _used[c] != 0:
		return -1
	var out := 0
	for d: int in AROUND:
		var o := _used[c + d]
		if o == 0 or o == ignore:
			continue
		if o == a.id + 1:
			out += 8
		elif o == b.id + 1:
			out += 1
		else:
			return -1
	return out


## 出入り口は、床の高さの横壁を優先。天井や床からは少し損
static func _entry_cost(r: Room, c: int) -> float:
	var x := c % W
	if x < r.x or x >= r.x + r.w:
		return mini(6, r.y + r.h - 1 - c / W) * 0.7
	return 5.0


static func _trace(before: PackedInt32Array, key: int) -> PackedInt32Array:
	var path := PackedInt32Array()
	var seen := {}
	while key != -1:
		path.append(key >> 2)
		if seen.has(key >> 2):
			return PackedInt32Array()
		seen[key >> 2] = true
		key = before[key]
	path.reverse()
	return path


static func _push(costs: PackedFloat64Array, keys: PackedInt32Array, cost: float, key: int) -> void:
	costs.append(cost)
	keys.append(key)
	var i := keys.size() - 1
	while i > 0:
		var p := (i - 1) >> 1
		if costs[p] <= cost:
			break
		costs[i] = costs[p]
		keys[i] = keys[p]
		i = p
	costs[i] = cost
	keys[i] = key


static func _pop(costs: PackedFloat64Array, keys: PackedInt32Array) -> void:
	var last := keys.size() - 1
	var cost := costs[last]
	var key := keys[last]
	costs.resize(last)
	keys.resize(last)
	if last == 0:
		return
	var i := 0
	while true:
		var m := i
		var least := cost
		var q := 2 * i + 1
		if q < last and costs[q] < least:
			m = q
			least = costs[q]
		if q + 1 < last and costs[q + 1] < least:
			m = q + 1
		if m == i:
			break
		costs[i] = costs[m]
		keys[i] = keys[m]
		i = m
	costs[i] = cost
	keys[i] = key


func _lay(e: Edge, path: PackedInt32Array) -> void:
	edges.append(e)
	e.path = path
	e.middle = path[0]
	for c in path:
		_used[c] = -edges.size()
	e.a.doors.append(path[0])
	e.b.doors.append(path[-1])


# ---- 7. 秘境と近道 ----

## 余った区画に細い道を通して、隠し場所を1つ作る
func _add_secret() -> void:
	var want := 8 + _gene(34) * 34
	var list := []
	for b in rooms:
		if b.stage < 0:
			for a in placed:
				if a != placed[0] and _gap(a, b) <= 44:
					list.append([a, b])
	while not list.is_empty() and secrets.is_empty():
		var pick: Array = _draw(list, func(c: Array) -> float: return 1.5 * (1.0 - absf(0.0 - _gene(31))) + 0.6 * _near(c[0], c[1]))
		var a: Room = pick[0]
		var b: Room = pick[1]
		b.type = "秘境"
		if not _is_clear(b.leaf):
			b.type = ""
			list = list.filter(func(q: Array) -> bool: return q[1] != b)
			continue
		_carve(b)
		var path := _dig(a, b)
		var t := 0
		while t < 14 and not path.is_empty() and absf(path.size() - want) > 3: # 長さが好みに近づくように、寄り道させてみる
			t += 1
			var l := b.leaf
			var x := maxi(2, mini(W - 3, _int(l.position.x - 16, l.end.x + 16)))
			var y := maxi(2, mini(H - 3, _int(l.position.y - 16, l.end.y + 16)))
			var via := y * W + x
			if _used[via] != 0 or AROUND.any(func(d: int) -> bool: return _used[via + d] != 0):
				continue
			var first := _dig(a, b, -1, via)
			if first.is_empty():
				continue
			for c in first:
				_used[c] = -999
			_used[via] = 0
			var second := _dig(a, b, via, -1, -999)
			for c in first:
				_used[c] = 0
			if second.is_empty():
				continue
			var joined := first + second.slice(1)
			var cells := {}
			for c in joined:
				cells[c] = true
			if cells.size() == joined.size() and absf(joined.size() - want) < absf(path.size() - want):
				path = joined
		if path.is_empty():
			for y in range(b.y, b.y + b.h):
				for x in range(b.x, b.x + b.w):
					_used[y * W + x] = 0
			b.type = ""
			list = list.filter(func(q: Array) -> bool: return q != pick)
			continue
		_lay(Edge.new(a, b, Maze.SECRET), path)
		b.stage = 0
		b.parent = a
		b.depth = a.depth + 1
		secrets.append(b)


func _near(a: Room, b: Room) -> float:
	return 1.0 - minf(1.0, _gap(a, b) / 24.0)


func _is_clear(l: Rect2i) -> bool:
	for y in range(l.position.y + 1, l.end.y - 1):
		for x in range(l.position.x + 1, l.end.x - 1):
			if _used[y * W + x] != 0:
				return false
	return true


## 遠回りになっている部屋どうしを、1マスの近道でつなぐ
func _add_shortcuts() -> void:
	var left := _round(_gene(39) * 8)
	var list := []
	for a in placed:
		for b in placed:
			if a.order < b.order and _gap(a, b) <= 9 + (1.0 - _gene(37)) * 45:
				list.append([a, b])
	while left > 0 and not list.is_empty():
		var steps := _all_steps()
		list = list.filter(func(q: Array) -> bool: return steps[q[0].id][q[1].id] >= 3)
		if list.is_empty():
			break
		var pick: Array = _draw(list, func(q: Array) -> float:
			var a: Room = q[0]
			var b: Room = q[1]
			return 1.6 * _gene(38) * minf(1.0, steps[a.id][b.id] / 9.0) + 0.4 * _gene(38) * (1.0 if a.shaft else 0.0) + _gene(37) * _near(a, b) + _crowd(a) + _crowd(b))
		list = list.filter(func(q: Array) -> bool: return not is_same(q, pick))
		var path := _dig(pick[0], pick[1])
		if not path.is_empty():
			_lay(Edge.new(pick[0], pick[1], Maze.SHORTCUT), path)
			left -= 1


# ---- 8. 足場 ----

func _furnish(r: Room) -> void:
	if r.type == "秘境" or r.type == "宝":
		return
	var first: int = Genes.KNOB_START[r.type]
	var space := _gene(first)
	var relief := _gene(first + 1)
	var density := _gene(first + 2)
	var margin := _gene(first + 3)
	var taken := {}
	if not r.shaft:
		# 段のある地面
		var ground := 0
		var highest := floori(r.h * 0.35 * relief)
		var x := r.x
		while x < r.x + r.w:
			var length := _int(3, 8)
			ground = maxi(0, mini(highest, ground + _int(-3, 3)))
			for i in length:
				for k in ground:
					_add_rock(r, taken, x, r.y + r.h - 1 - k)
				x += 1
		# 天井から下がる岩
		for n in _round(relief * r.w / 12.0):
			var rx := _int(r.x + 1, r.x + r.w - 4)
			var w := _int(2, 4)
			var h := _int(1, maxi(1, r.h >> 2))
			for i in w:
				for k in h - (1 if i == 0 or i == w - 1 else 0):
					_add_rock(r, taken, rx + i, r.y + k)
	# 浮いた岩と板
	var items: Array[Rect2i] = []
	var apart := 3 + _round(space * 5)
	var left := _round(density * (1.0 - 0.5 * margin) * r.w * r.h / (150.0 if r.shaft else 80.0))
	var t := 0
	while left > 0 and t < 60:
		t += 1
		var rock := _random() < 0.5
		var w := _int(3, 6) if rock else _int(2, 6)
		var h := _int(1, 3) if rock else 1
		var x := _int(r.x, r.x + r.w - w)
		var y := _int(r.y + 3, r.y + r.h - h - 3)
		if y < r.y + 3:
			continue
		var crowded := items.any(func(q: Rect2i) -> bool:
			return x < q.end.x + apart and q.position.x < x + w + apart and y < q.end.y + 3 and q.position.y < y + h + 3)
		if crowded:
			continue
		items.append(Rect2i(x, y, w, h))
		left -= 1
		for i in w:
			for k in h:
				if _add_rock(r, taken, x + i, y + k) and not rock:
					r.planks[r.rocks[-1]] = true


## 扉の近くを避けて、岩を1マス置く
func _add_rock(r: Room, taken: Dictionary, x: int, y: int) -> bool:
	var c := y * W + x
	if not r.has_cell(x, y) or taken.has(c):
		return false
	for d in r.doors:
		if absi(d % W - x) + absi(d / W - y) <= 2:
			return false
	taken[c] = true
	r.rocks.append(c)
	return true


## 秘境の入口に、漏れる光を残す
func _leave_clue() -> void:
	for e in edges:
		if e.kind != Maze.SECRET:
			continue
		var c := e.path[0]
		for d: int in AROUND:
			if e.a.has_cell((c + d) % W, (c + d) / W):
				for i in range(1, _round(_gene(33) * 4) + 1):
					var q := c + d * i
					if not e.a.has_cell(q % W, q / W):
						break
					e.clue.append(q)
				break
		e.a.rocks.assign(e.a.rocks.filter(func(q: int) -> bool: return not e.clue.has(q)))


func _all_connected() -> bool:
	var seen := { starts[0]: true }
	var more := true
	while more:
		more = false
		for e in edges:
			if seen.has(e.a) != seen.has(e.b):
				seen[e.a] = true
				seen[e.b] = true
				more = true
	return seen.size() == all.size()
