class_name MazeStage
extends Node3D
## 迷宮（Maze）を、立体の断面として組み立てる。部屋の形を読んで、床・壁・柱・つた・ランタンを自動で並べる。
## 人が動くのは z=0 の1枚の面だけ。上の面が明るい所が、乗れる床。奥の景色は暗く、青紫にかすませる。

const LANE := 1.25          ## 人が動く床の、手前と奥の幅
const FRONT := 1.2          ## 切り口の位置
const BACK := -7.6          ## 奥の壁
const FLOOR := Color("e0d0bf")
const WALL := Color("a08fa0")
const PILLAR := Color("9b8fb4")
const WOOD := Color("c08d5e")

## 色の組。mist は、旗取りで走る別の迷宮
const TONES := {
	&"dusk": { floor = FLOOR, wall = WALL, pillar = PILLAR, near = Color("9c84a0"), deep = Color("2a2344"), flame = Color("ffd98a"), glow = Color("ffab62"), window = Color("ffc071"), dark = Color("4a4078") },
	&"mist": { floor = Color("d6e4cf"), wall = Color("7d9fae"), pillar = Color("7a9cb4"), near = Color("668fa0"), deep = Color("10283c"), flame = Color("c4f4ff"), glow = Color("86cfee"), window = Color("9af0e0"), dark = Color("245a70") },
}

var palette: Dictionary = TONES[&"dusk"]
var maze: Maze
var area: Rect2i
var random := RandomNumberGenerator.new()
var lanterns: Array[Vector3] = []

var _bits := Node3D.new()   ## 組んだ後に、塗りごとにまとめる部品
var _flames: Array[OmniLight3D] = []
var _clock := 0.0


## 広い迷宮を小分けに組むときの、1つ分。何を組むか
enum Part { ALL, GROUND, ROOM }


## part=GROUND は床と壁だけ、ROOM は region にちょうど重なる部屋の飾りだけを組む
func build(source: Maze, region: Rect2i, number := 1, part := Part.ALL) -> void:
	maze = source
	area = region
	random.seed = number
	if part == Part.ROOM:
		for r in maze.rooms:
			if area == Rect2i(r.x, r.y, r.w, r.h):
				_add_room(r)
		_done()
		return
	_add_rock()
	_add_floors()
	_add_walls()
	_add_planks()
	_add_vines()
	if part == Part.ALL:
		for r in maze.rooms:
			if area.intersects(Rect2i(r.x, r.y, r.w, r.h)):
				_add_room(r)
	_done()


func _done() -> void:
	Kit.bake(_bits, self)
	for at in lanterns:
		_light(at)


func _process(delta: float) -> void:
	_clock += delta
	for i in _flames.size(): # 火のゆらぎ
		_flames[i].light_energy = 6.0 + sin(_clock * 7.0 + i * 1.9) * 0.12 + sin(_clock * 12.7 + i) * 0.08


func _solid(x: int, y: int) -> bool:
	return maze.is_solid(x, y)


func _pick(color: Color, wide := 0.05) -> Color:
	var n: float = [-1.0, -0.4, 0.2, 0.7, 1.0][random.randi() % 5] * wide # 塗りの種類を増やしすぎない
	return color.lightened(n) if n > 0.0 else color.darkened(-n)


# ---- 岩の切り口と、奥へ続く面 ----

func _add_rock() -> void:
	# 空いている所からの遠さ。暗さに使う。小分けにしても、となりとの境で暗さがずれないように、外まで見る
	const OUT := 6
	const DEEP := 5
	var x0 := area.position.x - OUT
	var y0 := area.position.y - OUT
	var w := area.size.x + OUT * 2
	var h := area.size.y + OUT * 2
	var far := PackedByteArray()
	far.resize(w * h)
	far.fill(DEEP)
	var next := PackedInt32Array()
	for y in h:
		for x in w:
			if not _solid(x + x0, y + y0):
				far[y * w + x] = 0
				next.append(y * w + x)
	for step in range(1, DEEP):
		var edge := PackedInt32Array()
		for c in next:
			var x := c % w
			for d: int in [-1, 1, -w, w]:
				var to := c + d
				if to < 0 or to >= w * h or d == -1 and x == 0 or d == 1 and x == w - 1 or far[to] <= step:
					continue
				far[to] = step
				edge.append(to)
		next = edge
	var tone := PackedFloat32Array() # 角の値は、まわり4マスの平均
	tone.resize(w * h)
	for y in range(1, h):
		for x in range(1, w):
			var c := y * w + x
			tone[c] = clampf((far[c] + far[c - 1] + far[c - w] + far[c - w - 1]) / 4.0 / 3.6, 0.0, 1.0)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var tones := PackedColorArray()
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var c := (y - y0) * w + x - x0
			if far[c] > 0:
				points.append_array([Vector3(x, -y, FRONT), Vector3(x + 1, -y, FRONT), Vector3(x + 1, -y - 1, FRONT), Vector3(x, -y - 1, FRONT)])
				normals.append_array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
				tones.append_array([Color(tone[c], 0, 0), Color(tone[c + 1], 0, 0), Color(tone[c + w + 1], 0, 0), Color(tone[c + w], 0, 0)])
				continue
			for one: Array in [[c - w, Vector3.DOWN, Vector2(0, 0), Vector2(1, 0)], [c + w, Vector3.UP, Vector2(0, 1), Vector2(1, 1)], [c - 1, Vector3.RIGHT, Vector2(0, 0), Vector2(0, 1)], [c + 1, Vector3.LEFT, Vector2(1, 0), Vector2(1, 1)]]:
				if far[one[0]] > 0:
					var a: Vector2 = one[2] + Vector2(x, y)
					var b: Vector2 = one[3] + Vector2(x, y)
					var sink: Vector3 = one[1] * -0.09 # 上に敷く石と重ならないように、少し引っこめる
					points.append_array([Vector3(a.x, -a.y, FRONT) + sink, Vector3(b.x, -b.y, FRONT) + sink, Vector3(b.x, -b.y, BACK) + sink, Vector3(a.x, -a.y, BACK) + sink])
					normals.append_array([one[1], one[1], one[1], one[1]])
					tones.append_array([Color(0, 0, 0), Color(0, 0, 0), Color(0.7, 0, 0), Color(0.7, 0, 0)])
			points.append_array([Vector3(x, -y, BACK), Vector3(x + 1, -y, BACK), Vector3(x + 1, -y - 1, BACK), Vector3(x, -y - 1, BACK)])
			normals.append_array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
			tones.append_array([Color(0.45, 0, 0), Color(0.45, 0, 0), Color(0.45, 0, 0), Color(0.45, 0, 0)])
	var index := PackedInt32Array()
	for q in range(0, points.size(), 4):
		index.append_array([q, q + 1, q + 2, q, q + 2, q + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = tones
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/diorama/rock.gdshader")
	m.set_shader_parameter("near", Color(palette.near))
	m.set_shader_parameter("deep", Color(palette.deep))
	var body := MeshInstance3D.new()
	body.mesh = mesh
	body.material_override = m
	add_child(body)


# ---- 乗れる所 ----

## 横に続く床を、長さの違う石に分けて敷く
func _add_floors() -> void:
	for y in range(area.position.y, area.end.y):
		var x := area.position.x
		while x < area.end.x:
			if not (_solid(x, y) and not _solid(x, y - 1)):
				x += 1
				continue
			var end := x
			while end < area.end.x and _solid(end, y) and not _solid(end, y - 1):
				end += 1
			var open_left := not _solid(x - 1, y)
			var open_right := not _solid(end, y)
			var at := float(x) - (0.12 if open_left else 0.0)
			var stop := float(end) + (0.12 if open_right else 0.0)
			while at < stop - 0.01:
				var long := random.randf_range(1.5, 2.9)
				if stop - at - long < 1.0:
					long = stop - at
				var tall := 0.42 + 0.1 * (random.randi() % 3)
				Kit.put(_bits, Kit.block(Vector3(snappedf(long - 0.05, 0.1), tall, LANE * 2.0 + 0.24), 0.09), Vector3(at + long / 2.0, -y - tall / 2.0, 0.04), Kit.paint(_pick(Color(palette.floor), 0.07)))
				at += long
			if end - x >= 3: # 奥との境の低い石。ここから先へは行けない
				var p := x + 0.4
				while p < end - 0.5:
					var wide := random.randf_range(0.5, 1.1)
					if random.randf() < 0.8:
						Kit.put(_bits, Kit.block(Vector3(snappedf(wide, 0.1), snappedf(random.randf_range(0.24, 0.42), 0.06), 0.42), 0.1), Vector3(p + wide / 2.0, -y + 0.12, -LANE - 0.42), Kit.paint(_pick(Color(palette.wall), 0.08)))
					p += wide + 0.12
			for i in (end - x) / 2: # ふちの苔
				if random.randf() < 0.5:
					var mx := random.randf_range(x + 0.2, end - 0.2)
					for k in 3:
						Kit.put(_bits, Kit.ball(0.16), Vector3(mx + k * 0.2 - 0.2, -y - 0.05 - 0.09 * (k % 2), LANE + 0.13), Kit.paint([Color("8cbf8a"), Color("74a981")][k % 2]), Vector3.ZERO, Vector3(1.0, 0.8 + 0.5 * random.randf(), 0.45))
			x = end


## 壁のふちに積んだ石
func _add_walls() -> void:
	for side: int in [-1, 1]:
		for x in range(area.position.x, area.end.x):
			for y in range(area.position.y, area.end.y):
				if not _solid(x, y) and _solid(x + side, y) and _solid(x + side, y - 1):
					var out := random.randf_range(0.0, 0.13)
					Kit.put(_bits, Kit.block(Vector3(0.55, 0.95, LANE * 2.0 + 0.1), 0.1), Vector3(x + (1.0 if side > 0 else 0.0) + side * (0.26 - out * 0.4), -y - 0.5, 0.0), Kit.paint(_pick(Color(palette.wall), 0.07)))
	for y in range(area.position.y, area.end.y): # 天井のふち
		var x := area.position.x
		while x < area.end.x:
			if not _solid(x, y) and _solid(x, y - 1):
				var long := 1
				while long < 3 and x + long < area.end.x and not _solid(x + long, y) and _solid(x + long, y - 1):
					long += 1
				Kit.put(_bits, Kit.block(Vector3(long - 0.06, 0.5, LANE * 2.0 + 0.1), 0.1), Vector3(x + long / 2.0, -y + 0.22, 0.0), Kit.paint(_pick(Color(palette.wall).darkened(0.12), 0.05)))
				x += long
			else:
				x += 1


func _add_planks() -> void:
	for y in range(area.position.y, area.end.y):
		var x := area.position.x
		while x < area.end.x:
			if maze.tile_at(x, y) != Maze.Tile.PLANK:
				x += 1
				continue
			var end := x
			while end < area.end.x and maze.tile_at(end, y) == Maze.Tile.PLANK:
				end += 1
			for i in 4: # 手前から奥へ並ぶ板
				Kit.put(_bits, Kit.block(Vector3(end - x - 0.06, 0.16, 0.5), 0.05), Vector3((x + end) / 2.0, -y - 0.09, -0.85 + i * 0.55), Kit.paint(WOOD.lightened(0.18) if i % 2 else WOOD.lightened(0.08)))
			for px: float in [x + 0.35, end - 0.35]:
				Kit.put(_bits, Kit.block(Vector3(0.16, 0.16, 2.3), 0.05), Vector3(px, -y - 0.24, 0.0), Kit.paint(WOOD.darkened(0.2)))
				Kit.put(_bits, Kit.block(Vector3(0.12, 0.8, 0.12), 0.04), Vector3(px + (0.22 if px < (x + end) / 2.0 else -0.22), -y - 0.55, -0.9), Kit.paint(WOOD.darkened(0.2)), Vector3(0, 0, 35 if px > (x + end) / 2.0 else -35))
			x = end


func _add_vines() -> void:
	for x in range(area.position.x, area.end.x):
		for y in range(area.position.y, area.end.y):
			if maze.tile_at(x, y) != Maze.Tile.VINE:
				continue
			Kit.put(_bits, Kit.lathe([[0.075, -0.52], [0.09, 0.0], [0.075, 0.52]], 10), Vector3(x + 0.5, -y - 0.5, -0.1), Kit.paint(Color("6f9a5e")), Vector3(0, 0, 5 if y % 2 else -5))
			for i in 3:
				var side := 1.0 if (i + y) % 2 else -1.0
				Kit.put(_bits, Kit.ball(0.2), Vector3(x + 0.5 + side * 0.24, -y - 0.2 - i * 0.32, 0.05 + 0.1 * (i % 2)), Kit.paint([Color("a5d98a"), Color("86c07c"), Color("bfe39a")][i]), Vector3(0, 0, side * 28), Vector3(1.2, 0.55, 0.35))


# ---- 部屋の奥の景色 ----

## x の列で、部屋の床と天井の行
func _span(r: Dictionary, x: int) -> Vector2i:
	var middle := int(r.y + r.h / 2)
	var top := middle
	if _solid(x, middle):
		top = r.y
		while top < r.y + r.h and _solid(x, top):
			top += 1
	var low := top
	while top - 1 >= r.y and not _solid(x, top - 1):
		top -= 1
	while low + 1 < r.y + r.h and not _solid(x, low + 1):
		low += 1
	return Vector2i(top, low + 1)


func _add_room(r: Dictionary) -> void:
	for layer: Array in [[-3.4, 5.6, 0.46, Color(palette.pillar)], [-6.2, 4.4, 0.4, Color(palette.pillar).darkened(0.25)]]:
		var z: float = layer[0]
		var count := maxi(1, roundi(r.w / layer[1]))
		var gap: float = float(r.w) / count
		var spots := []
		for i in count + 1:
			var x: float = r.x + clampf(gap * i, 0.6, r.w - 0.6)
			var span := _span(r, clampi(int(x), r.x, r.x + r.w - 1))
			spots.append([x, -span.x, -span.y])
		for one: Array in spots:
			var tall: float = one[1] - one[2]
			if tall < 3.0:
				continue
			var wide: float = layer[2]
			var stone := Kit.paint(layer[3], 0, Color.WHITE, 1.0, 0.12)
			Kit.put(_bits, Kit.lathe([[wide * 1.5, 0.0], [wide * 1.45, 0.35], [wide, 0.55], [wide * 0.88, tall * 0.5], [wide * 0.96, tall - 0.8], [wide * 1.5, tall - 0.4], [wide * 1.55, tall]], 16), Vector3(one[0], one[2], z), stone)
		for i in count: # 柱の間のアーチ
			var a: Array = spots[i]
			var b: Array = spots[i + 1]
			if a[1] != b[1] or a[1] - a[2] < 4.0 or b[1] - b[2] < 4.0:
				continue
			var wide: float = b[0] - a[0]
			var rise := minf(1.7, wide * 0.36)
			var shape := PackedVector2Array([Vector2(-wide / 2.0, 0.05), Vector2(-wide / 2.0, -rise - 0.25)])
			for k in 17:
				var t := PI - PI * k / 16.0
				shape.append(Vector2(cos(t) * (wide / 2.0 - layer[2] * 1.1), -rise - 0.25 + sin(t) * rise))
			shape.append(Vector2(wide / 2.0, -rise - 0.25))
			shape.append(Vector2(wide / 2.0, 0.05))
			Kit.put(_bits, Kit.extrude(shape, 0.5, 0.06), Vector3((a[0] + b[0]) / 2.0, a[1], z), Kit.paint(Color(layer[3]).lightened(0.05), 0, Color.WHITE, 1.0, 0.12))
	_add_windows(r)
	# ランタン。前の列の柱の間に吊るす
	var many := clampi(roundi(r.w / 7.0), 1, 5)
	for i in many:
		var x: float = r.x + r.w * (i + 0.5) / many + random.randf_range(-0.6, 0.6)
		var span := _span(r, int(x))
		if span.y - span.x < 3:
			continue
		var y := -span.x - clampf((span.y - span.x) * 0.42, 1.2, 3.4)
		_lantern(Vector3(x, y, -1.9), -span.x - y)
		while y + span.y > 9.0: # 高い部屋では、下の方にも吊るす
			y -= 6.5
			_lantern(Vector3(x + random.randf_range(-1.5, 1.5), y, -1.9), -span.x - y)
	# 床に転がる石と、光るきのこ
	for i in r.w / 4:
		var x := random.randf_range(r.x + 0.5, r.x + r.w - 0.5)
		var y := -_span(r, int(x)).y
		if random.randf() < 0.45:
			for k in 3:
				var p := Vector3(x + k * 0.28, y, -2.3 - 0.25 * (k % 2))
				var tall: float = 0.28 + 0.16 * ((k + i) % 3)
				Kit.put(_bits, Kit.lathe([[0.07, 0.0], [0.05, tall]], 10), p, Kit.paint(Color("e9e0ee")))
				Kit.put(_bits, Kit.lathe([[0.2, 0.0], [0.15, 0.1], [0.0, 0.16]], 16), p + Vector3(0, tall, 0), Kit.paint(Color("8fd0e8"), 0, Color.WHITE, 1.0, 0.03, 0.9))
		else:
			Kit.put(_bits, Kit.ball(0.4), Vector3(x, y + 0.1, -2.6), Kit.paint(_pick(Color(palette.wall), 0.06)), Vector3(0, 0, 14), Vector3(1.3, 0.8, 0.9))
			Kit.put(_bits, Kit.ball(0.26), Vector3(x + 0.6, y + 0.06, -2.3), Kit.paint(_pick(Color(palette.wall), 0.06)))


## 奥の壁のくぼみ。いくつかは灯りがともっていて、誰かがいた気配を出す。垂れ幕も時々かける
func _add_windows(r: Dictionary) -> void:
	var x: float = r.x + random.randf_range(1.5, 3.0)
	while x < r.x + r.w - 1.5:
		var span := _span(r, int(x))
		var y := float(span.x) + 3.4
		while y < span.y - 0.8:
			var kind := random.randf()
			var at := Vector3(x, -y, BACK + 0.1)
			if kind < 0.42:
				var lit := random.randf() < 0.6
				Kit.put(_bits, Kit.extrude(Kit.arch(1.7, 1.3, 0.85), 0.5, 0.08), at + Vector3(0, -0.2, 0), Kit.paint(Color(palette.pillar).lightened(0.05)))
				Kit.put(_bits, Kit.extrude(Kit.arch(1.15, 1.2, 0.58), 0.5, 0.04), at + Vector3(0, 0.0, 0.05), Kit.paint(Color(palette.window) if lit else Color(palette.dark), 0, Color.WHITE, 1.0, 0.12, 0.75 if lit else 0.0))
				if lit:
					Kit.put(_bits, Kit.lathe([[0.1, 0.0], [0.1, 0.42], [0.0, 0.46]], 10), at + Vector3(-0.2, 0.0, 0.36), Kit.paint(Color("fff3da"), 0, Color.WHITE, 1.0, 0.0, 0.5))
					Kit.put(_bits, Kit.lathe([[0.08, 0.0], [0.13, 0.3], [0.11, 0.55], [0.0, 0.62]], 10), at + Vector3(0.22, 0.0, 0.34), Kit.paint(Color("8a6fb0")))
			elif kind < 0.6 and span.y - y > 3.0:
				var tint: Color = [Color("c4657a"), Color("5f8fb8"), Color("c99a55")][random.randi() % 3]
				Kit.put(_bits, Kit.extrude(PackedVector2Array([Vector2(-0.6, 0), Vector2(-0.6, -2.6), Vector2(0, -2.1), Vector2(0.6, -2.6), Vector2(0.6, 0)]), 0.12, 0.04), at + Vector3(0, 1.4, 0.35), Kit.paint(tint))
				Kit.put(_bits, Kit.block(Vector3(1.6, 0.16, 0.2), 0.05), at + Vector3(0, 1.45, 0.35), Kit.paint(WOOD))
				Kit.put(_bits, Kit.ball(0.22), at + Vector3(0, 0.4, 0.42), Kit.paint(Color("f3d38a")), Vector3.ZERO, Vector3(1, 1, 0.3))
			else:
				for i in 4: # 壁の石積み
					Kit.put(_bits, Kit.block(Vector3(0.95, 0.42, 0.3), 0.07), at + Vector3((i % 2) * 1.05 - 0.4 + (i / 2) * 0.4, 0.2 - (i / 2) * 0.5, 0), Kit.paint(_pick(Color(palette.pillar).darkened(0.12), 0.06)))
			y += random.randf_range(4.0, 6.0)
		x += random.randf_range(2.8, 4.2)


func _lantern(at: Vector3, chain: float) -> void:
	var iron := Kit.paint(Color("6b5a6e"))
	Kit.put(_bits, Kit.lathe([[0.03, 0.3], [0.03, chain]], 6), at, iron)
	Kit.put(_bits, Kit.lathe([[0.0, 0.3], [0.24, 0.2], [0.26, 0.16], [0.0, 0.16]], 12), at, iron)
	Kit.put(_bits, Kit.lathe([[0.0, -0.28], [0.17, -0.28], [0.21, 0.16]], 12), at, Kit.paint(Color(palette.flame), 0, Color.WHITE, 1.0, 0.0, 2.2))
	Kit.put(_bits, Kit.lathe([[0.0, -0.36], [0.22, -0.34], [0.22, -0.27], [0.0, -0.27]], 12), at, iron)
	for i in 4:
		Kit.put(_bits, Kit.block(Vector3(0.035, 0.46, 0.035), 0.01), at + Vector3(cos(i * PI / 2.0 + 0.6) * 0.215, -0.05, sin(i * PI / 2.0 + 0.6) * 0.215), iron)
	lanterns.append(at)


func _light(at: Vector3) -> void:
	var light := OmniLight3D.new()
	light.position = at + Vector3(0, -0.1, 0.6)
	light.light_color = Color(palette.glow)
	light.light_energy = 6.0
	light.omni_range = 10.5
	light.omni_attenuation = 1.25
	add_child(light)
	_flames.append(light)


# ---- 部屋に置く物 ----

static func chest(parent: Node3D, at: Vector3) -> void:
	var wood := Kit.paint(Color("b9804f"), 0, Color.WHITE, 1.0, 0.1, 0.06)
	var gold := Kit.paint(Color("f3c757"), 0, Color.WHITE, 1.0, 0.05, 0.15)
	Kit.put(parent, Kit.block(Vector3(1.15, 0.52, 0.8), 0.07), at + Vector3(0, 0.26, 0), wood)
	Kit.put(parent, Kit.extrude(Kit.arch(0.8, 0.02, 0.36), 1.15, 0.05), at + Vector3(0, 0.52, 0), wood, Vector3(0, 90, 0))
	for x: float in [-0.46, 0.46]:
		Kit.put(parent, Kit.block(Vector3(0.13, 0.56, 0.86), 0.04), at + Vector3(x, 0.27, 0), gold)
		Kit.put(parent, Kit.extrude(Kit.arch(0.86, 0.02, 0.4), 0.13, 0.03), at + Vector3(x, 0.52, 0), gold, Vector3(0, 90, 0))
	Kit.put(parent, Kit.block(Vector3(0.24, 0.28, 0.1), 0.05), at + Vector3(0, 0.5, 0.42), gold)


static func cup(parent: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = at
	parent.add_child(n)
	var gold := Kit.paint(Color("ffd550"), 0, Color.WHITE, 1.0, 0.04, 0.55)
	Kit.put(n, Kit.lathe([[0.0, 0.0], [0.26, 0.0], [0.24, 0.08], [0.07, 0.15], [0.07, 0.32], [0.26, 0.46], [0.35, 0.72], [0.37, 0.88], [0.31, 0.86], [0.0, 0.54]], 28), Vector3.ZERO, gold)
	for x: float in [-1.0, 1.0]:
		var ear := TorusMesh.new()
		ear.inner_radius = 0.1
		ear.outer_radius = 0.17
		Kit.put(n, ear, Vector3(x * 0.4, 0.7, 0), gold, Vector3(90, 0, 0))
	var light := OmniLight3D.new()
	light.position = Vector3(0, 0.7, 0.7)
	light.light_color = Color("ffd977")
	light.light_energy = 2.0
	light.omni_range = 3.6
	n.add_child(light)
	return n


## まんまるの敵
static func blob(parent: Node3D, at: Vector3, face: float) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees.y = face * 58.0
	parent.add_child(n)
	var fur := Kit.paint(Color("9b7bd0"), 0, Color.WHITE, 1.0, 0.1, 0.1)
	Kit.put(n, Kit.ball(0.46), Vector3(0, 0.44, 0), fur, Vector3.ZERO, Vector3(1.0, 0.95, 1.0))
	for x: float in [-1.0, 1.0]:
		Kit.put(n, Kit.lathe([[0.13, 0.0], [0.07, 0.16], [0.0, 0.27]], 14), Vector3(x * 0.26, 0.76, 0), fur, Vector3(0, 0, -x * 26))
		Kit.put(n, Kit.ball(0.115), Vector3(x * 0.16, 0.52, 0.38), Kit.paint(Color("fffaf0"), 0, Color.WHITE, 1.0, 0.0, 0.2))
		Kit.put(n, Kit.ball(0.06), Vector3(x * 0.145, 0.51, 0.475), Kit.paint(Doll.DARK))
		Kit.put(n, Kit.block(Vector3(0.2, 0.05, 0.05), 0.02), Vector3(x * 0.16, 0.65, 0.42), Kit.paint(Color("6f52a6")), Vector3(0, 0, x * 24))
		Kit.put(n, Kit.ball(0.13), Vector3(x * 0.2, 0.06, 0.1), Kit.paint(Color("6f52a6")), Vector3.ZERO, Vector3(1, 0.6, 1.3))
	Kit.put(n, Kit.lathe([[0.05, 0.0], [0.0, 0.1]], 8), Vector3(0.05, 0.36, 0.445), Kit.paint(Color.WHITE), Vector3(180, 0, 0))
	return n
