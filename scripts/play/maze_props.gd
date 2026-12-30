class_name MazeProps
extends Node3D
## ダンジョンの中の細かい物（宝、コイン、弾、火花、土けむりなど）を出す係。
## 毎コマ「これをここに出して」と頼まれた分だけ見せ、頼まれなかった物は隠す。物は使い回すので、数が増えても重くならない。

var _pools := {}
var _used := {}
var _bits: Array[Dictionary] = []   ## 飛び散る粒 { kind, at, go, age, long, big, spin, fall }
var _rings: Array[Dictionary] = []  ## 広がる輪 { kind, at, age, long, big }


func begin() -> void:
	for kind: String in _used:
		_used[kind] = 0


func finish() -> void:
	for kind: String in _pools:
		var list: Array = _pools[kind]
		for i in range(_used[kind], list.size()):
			if not list[i].visible:
				break
			list[i].visible = false


func show_one(kind: String, at: Vector3, big := Vector3.ONE, turn := Vector3.ZERO) -> Node3D:
	if not _pools.has(kind):
		_pools[kind] = []
		_used[kind] = 0
	var list: Array = _pools[kind]
	var i: int = _used[kind]
	if i >= list.size():
		var one := Node3D.new()
		add_child(one)
		_make(one, kind)
		list.append(one)
	_used[kind] = i + 1
	var out: Node3D = list[i]
	out.visible = true
	out.position = at
	out.rotation = turn
	out.scale = big
	return out


func _glow(n: Node3D, mesh: Mesh, color: Color, power := 1.5, at := Vector3.ZERO, turn := Vector3.ZERO, stretch := Vector3.ONE) -> void:
	Kit.put(n, mesh, at, Kit.paint(color, 0, Color.WHITE, 1.0, 0.0, power), turn, stretch).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _veil(n: Node3D, mesh: Mesh, color: Color) -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = color
	Kit.put(n, mesh, Vector3.ZERO, m).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _fan(r: float, thin: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 15:
		out.append(Vector2.from_angle(lerpf(-1.35, 1.35, i / 14.0)) * r)
	for i in range(1, 14):
		var u := 1.0 - i / 14.0
		out.append(Vector2.from_angle(lerpf(-1.35, 1.35, u)) * (r - thin * sin(u * PI)))
	return out


const PUFFS := { "puff": "efe4f4", "red_puff": "e58f86", "smoke": "6b5a78" }
const SPARKS := { "spark": "ffe48a", "hurt": "ff9a7a", "ice_bit": "a8ecff", "fire_bit": "ffa040", "green_bit": "9af0a8", "sky_bit": "9fd8ff", "violet_bit": "d9a0ff" }
const RINGS := { "gold": "ffe07a", "white": "fff6e4", "ice": "a8ecff", "fire": "ff9a4a", "violet": "c79aff", "green": "9af0a8" }
const SHARDS := { "hp": "7fe08a", "attack": "ff8a5c", "speed": "7fd0ff", "jump": "d9a0ff", "quick": "ffe06a" }


func _make(n: Node3D, kind: String) -> void:
	if PUFFS.has(kind):
		_glow(n, Kit.ball(0.2), Color(PUFFS[kind]), 0.3)
		return
	if SPARKS.has(kind):
		_glow(n, Kit.block(Vector3(0.5, 0.075, 0.03), 0.01), Color(SPARKS[kind]), 2.0)
		return
	if kind.begins_with("ring_"):
		var ring := TorusMesh.new()
		ring.inner_radius = 0.92
		ring.outer_radius = 1.0
		ring.rings = 40
		ring.ring_segments = 6
		_glow(n, ring, Color(RINGS[kind.trim_prefix("ring_")]), 2.0, Vector3.ZERO, Vector3(90, 0, 0))
		return
	if kind.begins_with("shard_"):
		var tint := Color(SHARDS[kind.trim_prefix("shard_")])
		_glow(n, Kit.lathe([[0.0, -0.36], [0.22, 0.0], [0.0, 0.4]], 6), tint, 1.0)
		return
	if kind.begins_with("loot_"):
		var inner := ReturnTrial.treasure(n, kind.trim_prefix("loot_"))
		inner.scale = Vector3.ONE * 2.7
		var light := OmniLight3D.new()
		light.position = Vector3(0, 0.8, 1.0)
		light.light_color = Color("ffd977")
		light.light_energy = 2.2
		light.omni_range = 4.5
		n.add_child(light)
		return
	match kind:
		"confetti0", "confetti1", "confetti2", "confetti3":
			_glow(n, Kit.block(Vector3(0.2, 0.13, 0.02), 0.01), [Color("ffd26a"), Color("ff9fae"), Color("fff3d0"), Color("9fd8c0")][int(kind[-1])], 0.7)
		"star":
			var star := PackedVector2Array()
			for k in 8:
				star.append(Vector2.from_angle(TAU * k / 8.0) * (0.42 if k % 2 == 0 else 0.1))
			_glow(n, Kit.extrude(star, 0.01, 0.002), Color("fff3b0"), 2.4)
		"coin": _glow(n, Kit.lathe([[0.0, 0.0], [0.2, 0.0], [0.24, 0.04], [0.2, 0.08], [0.0, 0.08]], 18), Color("f6c945"), 0.45, Vector3(0, 0, -0.04), Vector3(90, 0, 0))
		"chest": MazeStage.chest(n, Vector3.ZERO)
		"chest_open":
			var wood := Kit.paint(Color("9c6d46"), 0, Color.WHITE, 1.0, 0.1)
			Kit.put(n, Kit.block(Vector3(1.15, 0.52, 0.8), 0.07), Vector3(0, 0.26, 0), wood)
			Kit.put(n, Kit.block(Vector3(0.95, 0.06, 0.6), 0.02), Vector3(0, 0.5, 0), Kit.paint(Color("4a3040")))
			Kit.put(n, Kit.extrude(Kit.arch(0.8, 0.02, 0.36), 1.15, 0.05), Vector3(0, 0.62, -0.5), wood, Vector3(-75, 90, 0))
		"orb": _glow(n, Kit.ball(0.42), Color("fff0d0"), 0.7)
		"arc": _glow(n, Kit.extrude(_fan(2.0, 0.85), 0.02, 0.004), Color("fff0b0"), 1.5)
		"arc_big": _glow(n, Kit.extrude(_fan(2.0, 1.05), 0.02, 0.004), Color("ffc46a"), 2.0)
		"arc_foe": _glow(n, Kit.extrude(_fan(2.0, 0.85), 0.02, 0.004), Color("b8dcff"), 1.5)
		"line": _glow(n, Kit.block(Vector3(1.0, 0.05, 0.02), 0.008), Color("e8f6ff"), 1.4)
		"chain": _glow(n, Kit.block(Vector3(1.0, 0.09, 0.09), 0.02), Color("d8dce8"), 0.25)
		"bolt": _glow(n, Kit.block(Vector3(1.0, 0.13, 0.05), 0.02), Color("fff6a0"), 2.6)
		"arrow":
			_glow(n, Kit.block(Vector3(1.1, 0.07, 0.07), 0.02), Color("fff0c8"), 0.6)
			_glow(n, Kit.lathe([[0.16, 0.0], [0.0, 0.36]], 8), Color("ffe48a"), 1.4, Vector3(0.5, 0, 0), Vector3(0, 0, -90))
		"fire":
			_glow(n, Kit.ball(0.42), Color("ffa040"), 2.4, Vector3.ZERO, Vector3.ZERO, Vector3(1.7, 1, 1))
			_glow(n, Kit.ball(0.24), Color("ffe48a"), 2.6, Vector3(0.2, 0, 0.25))
		"ice": _glow(n, Kit.lathe([[0.0, -0.45], [0.36, 0.0], [0.0, 0.45]], 6), Color("a8ecff"), 1.6)
		"gravity": _glow(n, Kit.ball(0.4), Color("8a5ad0"), 1.1)
		"boss_ball":
			_glow(n, Kit.ball(0.36), Color("ff6a7a"), 1.8)
			_glow(n, Kit.ball(0.2), Color("ffe0c0"), 2.2, Vector3(0, 0, 0.24))
		"wave":
			for i in 3:
				_glow(n, Kit.lathe([[0.32 - 0.07 * i, 0.0], [0.2 - 0.05 * i, 0.6 - 0.12 * i], [0.0, 1.4 - 0.35 * i]], 8), Color("ffcf8a"), 1.4, Vector3(-0.42 * i, 0, 0), Vector3(0, 0, -14))
		"gust": _glow(n, Kit.extrude(_fan(0.8, 0.5), 0.02, 0.004), Color("b8ffe0"), 1.8)
		"bomb":
			Kit.put(n, Kit.ball(0.3), Vector3.ZERO, Kit.paint(Color("3f3a50")))
			_glow(n, Kit.ball(0.09), Color("ffb04a"), 2.6, Vector3(0.14, 0.32, 0))
		"flask": Kit.put(n, Kit.ball(0.2), Vector3.ZERO, Kit.paint(Color("b9c3c9")))
		"trap":
			for i in 5:
				Kit.put(n, Kit.lathe([[0.1, 0.0], [0.0, 0.36]], 6), Vector3((i - 2) * 0.24, 0, 0), Kit.paint(Color("c9c2d4"), 0, Color.WHITE, 1.0, 0.0, 0.2))
			Kit.put(n, Kit.block(Vector3(1.25, 0.08, 0.5), 0.03), Vector3(0, 0.03, 0), Kit.paint(Color("6b5f78")))
		"brick": Kit.put(n, Kit.block(Vector3(0.97, 0.97, 1.9), 0.1), Vector3(0.5, -0.5, 0), Kit.paint(Color("b0a8b8"), 0, Color.WHITE, 1.0, 0.1, 0.05))
		"shell": _veil(n, Kit.ball(1.0), Color(1.0, 0.78, 0.25, 0.22))
		"guard": _veil(n, Kit.ball(1.0), Color(0.35, 0.7, 1.0, 0.26))
		"bubble": _veil(n, Kit.ball(1.0), Color(1.0, 0.9, 0.6, 0.30))
		"flag":
			Kit.put(n, Kit.lathe([[0.0, 0.0], [0.42, 0.0], [0.36, 0.16], [0.07, 0.2], [0.07, 3.3], [0.0, 3.3]], 16), Vector3.ZERO, Kit.paint(Color("e9dccb")))
			Kit.put(n, Kit.ball(0.16), Vector3(0, 3.38, 0), Kit.paint(Color("f3c757"), 0, Color.WHITE, 1.0, 0.0, 0.5))
			_glow(n, Kit.extrude(PackedVector2Array([Vector2(0.05, 3.2), Vector2(0.05, 2.0), Vector2(1.9, 2.25), Vector2(1.45, 2.7), Vector2(1.9, 3.15)]), 0.08, 0.02), Color("5fb4f0"), 0.8)
		"pillar", "beam", "beacon":
			var m := ShaderMaterial.new()
			m.shader = preload("res://scripts/diorama/beam.gdshader")
			m.set_shader_parameter("color", { "pillar": Color("ffd970"), "beam": Color("ffe9cf"), "beacon": Color("7fd0ff") }[kind])
			m.set_shader_parameter("power", 0.2 if kind == "beam" else 0.5)
			var shape := CylinderMesh.new()
			shape.top_radius = 1.0
			shape.bottom_radius = 1.15
			shape.height = 1.0
			shape.cap_top = false
			shape.cap_bottom = false
			Kit.put(n, shape, Vector3(0, 0.5, 0), m).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		"lamp":
			var light := OmniLight3D.new()
			light.light_color = Color("ffd070")
			light.omni_range = 9.0
			n.add_child(light)


# ---- 飛び散るもの ----

func burst(kind: String, at: Vector3, count: int, fast: float, long := 0.24, big := 1.0, fall := 0.0) -> void:
	if _bits.size() > 420:
		return
	for i in count:
		var a := TAU * i / count + at.x
		_bits.append({ kind = kind, at = at, go = Vector3(cos(a), sin(a), 0.06) * fast * randf_range(0.6, 1.15), age = 0.0, long = long * randf_range(0.8, 1.2), big = big, spin = a, fall = fall })


## 足もとから横へ広がる土けむり
func dust(at: Vector3, wide := 1.0, count := 9, kind := "puff") -> void:
	for i in count:
		var side := (i - (count - 1) / 2.0) / maxf(1.0, (count - 1) / 2.0)
		_bits.append({ kind = kind, at = at + Vector3(0, 0.12, 0.3), go = Vector3(side * 5.0 * wide, randf_range(0.6, 2.2) * wide, 0), age = 0.0, long = 0.4, big = wide * randf_range(0.8, 1.3), spin = 0.0, fall = 0.0 })


func party(at: Vector3, count := 40, fast := 9.0) -> void:
	for i in count:
		_bits.append({ kind = "confetti%d" % (i % 4), at = at, go = Vector3(randf_range(-1, 1), randf_range(0.2, 1.3), 0.1) * fast, age = 0.0, long = randf_range(0.9, 1.5), big = 1.0, spin = randf() * TAU, fall = 9.0 })


func ring(kind: String, at: Vector3, big: float, long := 0.35) -> void:
	_rings.append({ kind = "ring_" + kind, at = at, age = 0.0, long = long, big = big })


func tick(delta: float) -> void:
	for one in _bits:
		one.age += delta
		one.go = one.go * exp(-delta * 4.0) - Vector3(0, one.fall * delta, 0)
		one.at += one.go * delta
	_bits.assign(_bits.filter(func(b: Dictionary) -> bool: return b.age < b.long))
	for one in _bits:
		var left: float = 1.0 - one.age / one.long
		var thin: bool = one.kind.begins_with("confetti")
		show_one(one.kind, one.at, Vector3.ONE * one.big * maxf(0.02, minf(1.0, left * 4.0) if thin else left), Vector3(one.age * 7.0 + one.spin, one.age * 5.0, one.spin) if thin else Vector3(0, 0, one.spin))
	for one in _rings:
		one.age += delta
	_rings.assign(_rings.filter(func(r: Dictionary) -> bool: return r.age < r.long))
	for one in _rings:
		var u: float = one.age / one.long
		var big: float = one.big * (1.0 - pow(1.0 - u, 2.5)) + 0.05
		show_one(one.kind, one.at, Vector3(big, big, maxf(0.02, 1.0 - u) * minf(1.0, big)))
