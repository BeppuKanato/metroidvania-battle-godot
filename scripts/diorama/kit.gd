class_name Kit
extends RefCounted
## 立体の街を組む部品。どれも、角の丸い単純な形に平らな色を塗ったもの。

const PAINT := preload("res://scripts/diorama/paint.gdshader")

static var night := 0.0       ## 0=昼 1=夜。窓や電飾の光り方に使う。組む前に決める
static var lamps: Array[Vector3] = []  ## 立てた街灯の場所（夜に明かりを置く）
static var _paints := {}
static var _lock := Mutex.new() ## 迷宮は裏で組むので、塗りの表を同時に書きかえないようにする


static func paint(color: Color, pattern := 0, second := Color.WHITE, size := 1.0, mottle := 0.10, glow := 0.0) -> ShaderMaterial:
	var key := [color, pattern, second, size, mottle, glow]
	_lock.lock()
	if not _paints.has(key):
		var m := ShaderMaterial.new()
		m.shader = PAINT
		for one: Array in [["color", color], ["second", second], ["pattern", pattern], ["size", size], ["mottle", mottle], ["glow", glow]]:
			m.set_shader_parameter(one[0], one[1])
		_paints[key] = m
	var out: ShaderMaterial = _paints[key]
	_lock.unlock()
	return out


static func put(parent: Node3D, mesh: Mesh, at: Vector3, material: Material, turn := Vector3.ZERO, stretch := Vector3.ONE) -> MeshInstance3D:
	var one := MeshInstance3D.new()
	one.mesh = mesh
	one.material_override = material
	one.position = at
	one.rotation_degrees = turn
	one.scale = stretch
	parent.add_child(one)
	return one


# ---- 平たい形（左回り）----

static func rounded(wide: float, tall: float, r: float, steps := 5) -> PackedVector2Array:
	var out := PackedVector2Array()
	r = minf(r, minf(wide, tall) / 2.0 - 0.001)
	for corner in 4:
		var middle := Vector2((wide / 2.0 - r) * [1, -1, -1, 1][corner], (tall / 2.0 - r) * [1, 1, -1, -1][corner])
		for i in steps + 1:
			out.append(middle + Vector2.from_angle(PI / 2.0 * (corner + float(i) / steps)) * r)
	return out


## 下が四角く、上が弓なりの形。足元の真ん中が (0, 0)
static func arch(wide: float, wall: float, rise: float, steps := 26) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(-wide / 2.0, 0), Vector2(wide / 2.0, 0)])
	for i in steps + 1:
		var a := PI * i / steps
		out.append(Vector2(cos(a) * wide / 2.0, wall + sin(a) * rise))
	return out


## 弓なりの屋根の断面
static func shell(wide: float, base: float, rise: float, thick: float, steps := 26) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in steps + 1:
		var a := PI * i / steps
		out.append(Vector2(cos(a) * (wide / 2.0 + thick), base + sin(a) * (rise + thick)))
	for i in steps + 1:
		var a := PI - PI * i / steps
		out.append(Vector2(cos(a) * wide / 2.0, base + sin(a) * rise))
	return out


## 平たい形に厚みを付ける。角は bevel だけ丸める。真ん中が z=0
static func extrude(shape: PackedVector2Array, depth: float, bevel := 0.05) -> ArrayMesh:
	if Geometry2D.is_polygon_clockwise(shape):
		shape = shape.duplicate()
		shape.reverse()
	var count := shape.size()
	var edge := PackedVector2Array()  # 辺の外向き
	for i in count:
		var d := (shape[(i + 1) % count] - shape[i]).normalized()
		edge.append(Vector2(d.y, -d.x))
	var miter := PackedVector2Array()
	for i in count:
		var a := edge[(i + count - 1) % count]
		var m := (a + edge[i]).normalized()
		miter.append(m / maxf(0.35, m.dot(edge[i])))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ROUND := 3
	var rings: Array = []   # [内側への寄せ, z, 前向きの傾き]
	for i in ROUND + 1:
		var a := PI / 2.0 * i / ROUND
		rings.append([bevel * (1.0 - cos(a)), depth / 2.0 - bevel * (1.0 - sin(a)), a])
	rings.reverse()
	var all: Array = rings.duplicate()
	for i in range(rings.size() - 1, -1, -1):
		all.append([rings[i][0], -rings[i][1], -rings[i][2]])
	for i in count: # 側面と、丸めた角
		var j := (i + 1) % count
		var soft_i := edge[(i + count - 1) % count].dot(edge[i]) > 0.75
		var soft_j := edge[i].dot(edge[j]) > 0.75
		var ni := (edge[(i + count - 1) % count] + edge[i]).normalized() if soft_i else edge[i]
		var nj := (edge[i] + edge[j]).normalized() if soft_j else edge[i]
		for k in all.size() - 1:
			var a: Array = all[k]
			var b: Array = all[k + 1]
			var quad := []
			for one: Array in [[i, a, ni], [j, a, nj], [j, b, nj], [i, b, ni]]:
				var p: Vector2 = shape[one[0]] - miter[one[0]] * one[1][0]
				quad.append([Vector3(p.x, p.y, one[1][1]), Vector3(one[2].x * cos(one[1][2]), one[2].y * cos(one[1][2]), sin(one[1][2])).normalized()])
			for q: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(quad[q][1])
				st.add_vertex(quad[q][0])
	var cap := PackedVector2Array()
	for i in count:
		cap.append(shape[i] - miter[i] * bevel)
	var tris := Geometry2D.triangulate_polygon(cap)
	for face: float in [1.0, -1.0]:
		for t in range(0, tris.size(), 3):
			var pts := [cap[tris[t]], cap[tris[t + 1]], cap[tris[t + 2]]]
			var turn: float = (pts[1] - pts[0]).cross(pts[2] - pts[0])
			if (turn > 0.0) == (face > 0.0): # 表が時計回り
				pts.reverse()
			for p: Vector2 in pts:
				st.set_normal(Vector3(0, 0, face))
				st.add_vertex(Vector3(p.x, p.y, face * depth / 2.0))
	st.index() # 丸い部品と混ぜてまとめるとき、番号のない形は消えてしまう
	return SoftMesh.pack(st.commit_to_arrays())


## 同じ形は作り直さずに使い回す。迷宮のように、似た石を何千個も置くとき、組む時間のほとんどが形作りになるため
static var _shapes := {}


static func _known(key: Array, make: Callable) -> Mesh:
	_lock.lock()
	var out: Mesh = _shapes.get(key)
	_lock.unlock()
	if out == null:
		out = make.call()
		_lock.lock()
		_shapes[key] = out
		_lock.unlock()
	return out


static func block(size: Vector3, r := 0.08) -> ArrayMesh:
	return _known([size, r], _make_block.bind(size, r)) as ArrayMesh


static func _make_block(size: Vector3, r: float) -> ArrayMesh:
	return extrude(rounded(size.x, size.y, r), size.z, minf(minf(r, minf(size.x, size.y) * 0.4) * 0.6, size.z * 0.4))


static func ball(r: float) -> SphereMesh:
	return _known([r], _make_ball.bind(r)) as SphereMesh


static func _make_ball(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 24
	m.rings = 12
	return SoftMesh.tag(m, m.get_mesh_arrays()) as SphereMesh


## 回転体。[半径, 高さ] を下から並べる。from と to で、一部の向きだけにできる（0.25周が手前）
static func lathe(line: Array, steps := 36, from := 0.0, to := 1.0) -> ArrayMesh:
	return _known([line.hash(), line.size(), steps, from, to], _make_lathe.bind(line, steps, from, to)) as ArrayMesh


static func _make_lathe(line: Array, steps: int, from: float, to: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in line.size() - 1:
		var a: Vector2 = Vector2(line[k][0], line[k][1])
		var b: Vector2 = Vector2(line[k + 1][0], line[k + 1][1])
		var n := Vector2(b.y - a.y, a.x - b.x).normalized()
		for i in steps:
			var t0 := TAU * lerpf(from, to, float(i) / steps)
			var t1 := TAU * lerpf(from, to, float(i + 1) / steps)
			var quad := []
			for one: Array in [[a, t0], [a, t1], [b, t1], [b, t0]]:
				quad.append([Vector3(cos(one[1]) * one[0].x, one[0].y, sin(one[1]) * one[0].x), Vector3(cos(one[1]) * n.x, n.y, sin(one[1]) * n.x)])
			for q: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(quad[q][1])
				st.add_vertex(quad[q][0])
	st.index() # 丸い部品と混ぜてまとめるとき、番号のない形は消えてしまう
	return SoftMesh.pack(st.commit_to_arrays())


## 扇形の板（らせん階段、穴のふちの石）
static func wedge(inner: float, outer: float, angle: float, tall: float, bevel := 0.04) -> ArrayMesh:
	var shape := PackedVector2Array()
	for i in 7:
		shape.append(Vector2.from_angle(-angle / 2.0 + angle * i / 6.0) * outer)
	for i in 7:
		shape.append(Vector2.from_angle(angle / 2.0 - angle * i / 6.0) * inner)
	return extrude(shape, tall, bevel)


# ---- 街の物 ----

static func window(parent: Node3D, at: Vector3, wide := 0.7, tall := 0.8, flowers := false, turn := 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees.y = turn
	parent.add_child(n)
	var wood := paint(Color("9c6b48"))
	put(n, extrude(arch(wide + 0.22, tall * 0.62, tall * 0.42 + 0.1), 0.14, 0.04), Vector3(0, -0.08, 0), wood)
	put(n, extrude(arch(wide, tall * 0.62, tall * 0.42), 0.14, 0.02), Vector3(0, 0, 0.03), paint(Color("ffdf9a").lerp(Color("ffc36a"), night), 0, Color.WHITE, 1.0, 0.06, 0.25 + night * 0.95))
	put(n, block(Vector3(0.06, tall, 0.08), 0.02), Vector3(0, tall * 0.5, 0.09), wood)
	put(n, block(Vector3(wide, 0.06, 0.08), 0.02), Vector3(0, tall * 0.45, 0.09), wood)
	put(n, block(Vector3(wide + 0.4, 0.12, 0.3), 0.04), Vector3(0, -0.12, 0.1), wood)
	if flowers:
		put(n, block(Vector3(wide + 0.25, 0.22, 0.26), 0.06), Vector3(0, 0.02, 0.24), paint(Color("c98a5e")))
		for i in 7:
			var p := Vector3((i - 3) * (wide + 0.1) / 7.0, 0.2 + 0.05 * (i % 2), 0.26 + 0.05 * (i % 3))
			put(n, ball(0.11), p, paint(Color("7fae6a")))
			put(n, ball(0.075), p + Vector3(0.02, 0.1, 0.05), paint([Color("f6f0e6"), Color("f0a0a8"), Color("ffd98a")][i % 3]))
	return n


static func door(parent: Node3D, at: Vector3, color: Color, wide := 0.95, tall := 1.65) -> void:
	put(parent, extrude(arch(wide + 0.26, tall - 0.45, 0.6), 0.16, 0.05), at, paint(Color("e9d9bd")))
	put(parent, extrude(arch(wide, tall - 0.5, 0.5), 0.16, 0.04), at + Vector3(0, 0, 0.05), paint(color))
	for i in 2:
		put(parent, block(Vector3(0.035, tall - 0.5, 0.03), 0.01), at + Vector3((i - 0.5) * wide * 0.36, tall * 0.42, 0.135), paint(color.darkened(0.2)))
	put(parent, ball(0.055), at + Vector3(wide * 0.32, tall * 0.42, 0.17), paint(Color("f2c868")))


## 弓なりの屋根の家。前の面の足元の真ん中が原点
static func house(parent: Node3D, at: Vector3, turn: float, wide: float, wall: float, deep: float, face: Color, roof: Color, rise := 1.5) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees.y = turn
	parent.add_child(n)
	put(n, extrude(arch(wide, wall, rise), deep, 0.12), Vector3(0, 0, -deep / 2.0), paint(face, 0, Color.WHITE, 1.0, 0.13))
	put(n, extrude(shell(wide + 0.06, wall - 0.1, rise + 0.02, 0.32), deep + 0.7, 0.14), Vector3(0, 0, -deep / 2.0 + 0.1), paint(roof, 3, Color.WHITE, 1.5, 0.12))
	put(n, extrude(shell(wide + 0.02, wall - 0.06, rise - 0.02, 0.13), 0.14, 0.05), Vector3(0, 0, 0.47), paint(roof.lightened(0.28)))
	put(n, block(Vector3(wide + 0.2, 0.3, deep + 0.2), 0.08), Vector3(0, 0.12, -deep / 2.0), paint(Color("cdbfa6")))
	return n


## 縞のひさし
static func awning(parent: Node3D, at: Vector3, wide: float, one: Color, two: Color, reach := 1.1) -> void:
	var count := 8
	var step := wide / count
	for i in count:
		var m := paint(one if i % 2 == 0 else two)
		var x := at.x + (i - (count - 1) / 2.0) * step
		put(parent, block(Vector3(step + 0.005, 0.09, reach), 0.03), Vector3(x, at.y - 0.22, at.z + reach / 2.0 - 0.05), m, Vector3(24, 0, 0))
		var flap := PackedVector2Array([Vector2(step / 2.0, 0.0), Vector2(step / 2.0, -0.12)])
		for k in 7:
			flap.append(Vector2(cos(PI * k / 6.0) * step / 2.0, -0.14 - sin(PI * k / 6.0) * 0.17))
		flap.append(Vector2(-step / 2.0, 0.0))
		put(parent, extrude(flap, 0.07, 0.025), Vector3(x, at.y - 0.41, at.z + reach * 0.915 - 0.03), m)


## 木。kind 0=丸い 1=とがった
static func tree(parent: Node3D, at: Vector3, size: float, kind := 0, color := Color("86b873")) -> void:
	var n := Node3D.new()
	n.position = at
	n.scale = Vector3.ONE * size
	n.rotation.y = at.x * 1.7
	parent.add_child(n)
	put(n, lathe([[0.2, 0.0], [0.13, 0.4], [0.11, 1.0]], 14), Vector3.ZERO, paint(Color("a47a56")))
	var leaf := paint(color, 4, color.lightened(0.16), 1.0, 0.12)
	if kind == 1:
		put(n, lathe([[0.0, 0.5], [0.72, 0.56], [0.8, 0.72], [0.62, 1.2], [0.36, 1.95], [0.1, 2.6], [0.0, 2.68]], 28), Vector3.ZERO, leaf)
	else:
		for one: Array in [[0.0, 1.55, 0.0, 0.88], [0.55, 1.3, 0.2, 0.6], [-0.55, 1.35, 0.1, 0.62], [0.1, 1.3, 0.55, 0.55], [0.15, 2.1, -0.1, 0.6]]:
			put(n, ball(one[3]), Vector3(one[0], one[1], one[2]), leaf)


static func pot(parent: Node3D, at: Vector3, size := 1.0, flower := Color("f0a0a8")) -> void:
	put(parent, lathe([[0.0, 0.0], [0.2, 0.0], [0.28, 0.38], [0.32, 0.4], [0.32, 0.48], [0.24, 0.48], [0.0, 0.44]], 22), at, paint(Color("d1885f")), Vector3.ZERO, Vector3.ONE * size)
	for i in 6:
		var p := at + Vector3(cos(i * 1.05) * 0.17, 0.58 + 0.07 * (i % 3), sin(i * 1.05) * 0.17) * size
		put(parent, ball(0.16 * size), p, paint(Color("83b26c")))
		if i % 2 == 0:
			put(parent, ball(0.085 * size), p + Vector3(0, 0.15, 0.06) * size, paint(flower))


static func barrel(parent: Node3D, at: Vector3) -> void:
	put(parent, lathe([[0.0, 0.0], [0.3, 0.0], [0.38, 0.4], [0.3, 0.82], [0.0, 0.82]], 24), at, paint(Color("b98a5c")))
	for y: float in [0.16, 0.6]:
		put(parent, lathe([[0.36, y], [0.39, y + 0.03], [0.39, y + 0.08], [0.36, y + 0.11]], 24), at, paint(Color("8f97a6")))


static func crate(parent: Node3D, at: Vector3, turn: float, fruit: Color) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees.y = turn
	parent.add_child(n)
	put(n, block(Vector3(0.9, 0.42, 0.66), 0.05), Vector3(0, 0.21, 0), paint(Color("c79a68")))
	for y: float in [0.12, 0.3]:
		put(n, block(Vector3(0.96, 0.1, 0.72), 0.03), Vector3(0, y, 0), paint(Color("b0824f")))
	for i in 8:
		put(n, ball(0.13), Vector3((i % 4 - 1.5) * 0.2, 0.44 + 0.04 * (i % 2), (i / 4 - 0.5) * 0.28), paint(fruit))


static func lamp(parent: Node3D, at: Vector3) -> void:
	lamps.append(at)
	put(parent, lathe([[0.22, 0.0], [0.2, 0.14], [0.07, 0.22], [0.055, 2.5], [0.12, 2.56], [0.0, 2.6]], 16), at, paint(Color("6f6a78")))
	put(parent, lathe([[0.0, 2.6], [0.16, 2.62], [0.22, 2.95], [0.0, 2.95]], 16), at, paint(Color("ffe3a0"), 0, Color.WHITE, 1.0, 0.02, 0.8 + night * 1.6))
	put(parent, lathe([[0.27, 2.94], [0.16, 3.1], [0.0, 3.2]], 16), at, paint(Color("6f6a78")))


## 小さな部品を、同じ塗りごとに1つの形へまとめる。数が多い迷宮でも軽くするため
static func bake(from: Node3D, to: Node3D) -> int:
	var tools := {}
	_gather(from, Transform3D.IDENTITY, tools)
	for material: Material in tools:
		var one := MeshInstance3D.new()
		one.mesh = (tools[material] as SurfaceTool).commit()
		one.material_override = material
		to.add_child(one)
	from.free()
	return tools.size()


static func _gather(node: Node3D, place: Transform3D, tools: Dictionary) -> void:
	for child in node.get_children():
		if not child is Node3D:
			continue
		var at: Transform3D = place * child.transform
		if child is MeshInstance3D:
			if not tools.has(child.material_override):
				tools[child.material_override] = SurfaceTool.new()
				tools[child.material_override].begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[child.material_override].append_from(child.mesh.get_meta(&"soft", child.mesh), 0, at)
		_gather(child, at, tools)
