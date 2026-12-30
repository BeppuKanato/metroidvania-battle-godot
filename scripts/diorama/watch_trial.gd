class_name WatchTrial
extends EndTrial
## 見た目の確認用。ダンジョン観戦のシアター。
## 目の光る鳥が、ダンジョンの中を見ていて、別の鳥がその景色を大きな布に映す。
## 宝を先に取った方が勝ち。最後は、潜っている自分にも鳥がついてきて、街のみんなに見られている。
## 布の映像は、本当にダンジョンを組んで撮ったもの。音は tools/make_watch_sound.py。

const RUN_1 := 3.6
const CLASH := 4.2           ## ぶつかる
const JUMP := 6.0            ## 槌をとびこえる
const RACE := 7.4
const GRAB := 8.2            ## 赤い子が先に取る
const FACES := 8.35          ## 客席を見る
const BACK := 11.0
const BIRD := 13.0           ## 鳥が飛び立つ
const DIVE := 14.4
const CAVE := 15.4           ## 自分の番
const WAVE := 17.4
const SLASH := 19.6
const HOME := 21.0           ## 街では、それが映っている
const W_END := 26.0
const CLOTH := Rect2(-4.7, 2.0, 9.4, 5.29)
const CLOTH_Z := -5.3
const PERCH := Vector3(6.8, 5.06, 9.4)   ## 鳥のとまり木。幕が見えるように、客席の横
const PERCH_TURN := 3.57
const MINE := { cloth = "eee0c4", hat = "", extra = "scarf", skin = "8fd0dc", head = "cat", eyes = "shiny" }

var town: TownTrial
var film := SubViewport.new()
var _set := Node3D.new()       ## 布に映る世界の物を置く所
var _eye := Camera3D.new()
var _red: Doll
var _blue: Doll
var _mine: Doll
var _cup: Node3D
var _slime: Node3D
var _spark2: Array[MeshInstance3D] = []
var _arcs: Array[MeshInstance3D] = []
var _follow: Node3D          ## 自分についてくる鳥
var _crowd: Array[Doll] = []
var _flags: Array[Node3D] = []
var _birds: Array[Node3D] = []
var _beam: MeshInstance3D
var _beam_paint: ShaderMaterial
var _full := TextureRect.new()
var _cuts := OpeningCard.new()
var _glow: OmniLight3D


func _ready() -> void:
	TownTrial.evening = false
	TownTrial.theater = true
	town = TownTrial.new()
	add_child(town)
	town.hero.queue_free()
	for one in town.get_children():
		if one is Doll and one != town.hero and Vector2(one.position.x, one.position.z).length() < 9.6 and one.position.y < 1.0:
			one.queue_free()
	_camera = town.camera
	_make_film()
	_make_theater()
	_make_crowd()
	for i in 3:
		_birds.append(_bird(town, 1.0))
	_make_beam()
	_confetti(90)
	var layer := CanvasLayer.new()
	add_child(layer)
	_full.texture = film.get_texture()
	_full.size = Vector2(1280, 720)
	_full.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer.add_child(_full)
	layer.add_child(_cuts)
	_cuts.press = -9.0
	_cuts.cuts = [[CAVE, Vector2(640, 400), Vector2(640, 380), Color("2f2540")]]
	show_at(0.0, 0.0)


# ---- 布に映るダンジョン ----

func _make_film() -> void:
	film.size = Vector2i(1280, 720)
	film.own_world_3d = true
	film.msaa_3d = Viewport.MSAA_4X
	film.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(film)
	film.add_child(_set)
	var m := Maze.blank(48, 20)
	m.box(3, 4, 44, 13, Maze.Tile.EMPTY, 0)
	m.rooms.append({ type = "通路", x = 3, y = 4, w = 42, h = 10 })
	for one: Array in [[3, 11, 7, 13], [40, 11, 44, 13]]:
		m.box(one[0], one[1], one[2], one[3], Maze.Tile.ROCK, -1)
	var stage := MazeStage.new()
	film.add_child(stage)
	stage.position = Vector3(-20, 14, 0)
	stage.build(m, Rect2i(0, 0, 48, 20), 11)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("1d1836")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("b4a8da")
	e.ambient_light_energy = 0.6
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.12
	e.glow_enabled = true
	e.glow_intensity = 0.5
	var world := WorldEnvironment.new()
	world.environment = e
	film.add_child(world)
	var front := DirectionalLight3D.new()
	front.rotation_degrees = Vector3(-46, -26, 0)
	front.light_color = Color("fff0e4")
	front.light_energy = 0.8
	front.shadow_enabled = true
	front.directional_shadow_max_distance = 36.0
	film.add_child(front)
	_eye.fov = 32.0
	film.add_child(_eye)
	_eye.make_current()
	_red = _actor({ cloth = "e58f86", hat = "cap", tint = "e0503c", extra = "scarf", skin = "f3d274", head = "bear", eyes = "round" })
	_red.hold("sword", "long")
	_blue = _actor({ cloth = "6ea3d6", hat = "witch", tint = "3f78c4", extra = "", skin = "f6d9c0", head = "bunny", eyes = "round" })
	_blue.hold("hammer")
	_mine = _actor(MINE)
	_mine.hold("sword", "long")
	_cup = MazeStage.cup(_set, Vector3.ZERO)
	_cup.scale = Vector3.ONE * 1.5
	_slime = MazeStage.blob(_set, Vector3.ZERO, -1.0)
	var bits := Node3D.new() # 宝の台
	Kit.put(bits, Kit.lathe([[0.75, 0.0], [0.7, 0.3], [0.0, 0.3]], 24), Vector3(-6, 0, 0), Kit.paint(Color("e8d2b4"), 1, Color("b98a84"), 1.6))
	Kit.put(bits, Kit.lathe([[0.5, 0.3], [0.46, 0.62], [0.0, 0.62]], 24), Vector3(-6, 0, 0), Kit.paint(Color("f3dfc4")))
	Kit.bake(bits, _set)
	for i in 20:
		_spark2.append(_film_bit(Kit.block(Vector3(0.36, 0.055, 0.03), 0.01), Color("ffe48a"), 2.0))
	var outer := PackedVector2Array()
	for i in 15:
		outer.append(Vector2.from_angle(lerpf(-1.25, 1.25, i / 14.0)) * 1.45)
	for i in range(1, 14):
		var u := 1.0 - i / 14.0
		outer.append(Vector2.from_angle(lerpf(-1.25, 1.25, u)) * (1.45 - 0.6 * sin(u * PI)))
	for tint: Color in [Color("ffd0b0"), Color("b8dcff"), Color("fff0b0")]:
		_arcs.append(_film_bit(Kit.extrude(outer, 0.02, 0.004), tint, 1.5))
	_glow = OmniLight3D.new()
	_glow.light_color = Color("ffdf8a")
	_glow.omni_range = 4.5
	film.add_child(_glow)
	_follow = _bird(film, 0.8)


func _film_bit(mesh: Mesh, tint: Color, power: float) -> MeshInstance3D:
	var one := Kit.put(_set, mesh, Vector3.ZERO, Kit.paint(tint, 0, Color.WHITE, 1.0, 0.0, power))
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return one


func _actor(look: Dictionary) -> Doll:
	var one := Doll.new()
	film.add_child(one)
	one.dress(look)
	one.scale = Vector3.ONE * 1.25
	one.set_process(false)
	_wide[one] = _add_smile(one)
	return one


## 目の光る、ふわふわの鳥。0番の子が右の羽、1番が左の羽
static func _bird(parent: Node, big: float) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.scale = Vector3.ONE * big
	var down := Kit.paint(Color("fdf6ea"))
	var tint := Kit.paint(Color("b9a4de"))
	for s: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.position = Vector3(s * 0.44, 0.52, -0.02)
		n.add_child(wing)
		Kit.put(wing, Kit.ball(1.0), Vector3(s * 0.26, -0.08, 0), tint, Vector3(0, 0, s * -18), Vector3(0.36, 0.17, 0.10))
		Kit.put(wing, Kit.ball(1.0), Vector3(s * 0.42, -0.16, 0), tint, Vector3(0, 0, s * -34), Vector3(0.24, 0.10, 0.08))
	Kit.put(n, Kit.ball(0.5), Vector3(0, 0.5, 0), down, Vector3.ZERO, Vector3(1.0, 1.04, 0.92))
	Kit.put(n, Kit.ball(1.0), Vector3(0, 0.3, 0.16), Kit.paint(Color("fffdf6")), Vector3.ZERO, Vector3(0.36, 0.26, 0.34))
	Kit.put(n, Kit.ball(0.5), Vector3(0, 0.55, -0.07), tint, Vector3.ZERO, Vector3(0.97, 1.02, 0.90)) # 背中と尾
	Kit.put(n, Kit.ball(1.0), Vector3(0, 0.22, -0.5), tint, Vector3(28, 0, 0), Vector3(0.17, 0.07, 0.27))
	for s: float in [-1.0, 1.0]:
		Kit.put(n, Kit.lathe([[0.12, 0.0], [0.08, 0.14], [0.0, 0.26]], 14), Vector3(s * 0.27, 0.9, 0), tint, Vector3(0, 0, s * -24))
		Kit.put(n, Kit.lathe([[0.0, -0.04], [0.21, -0.04], [0.21, 0.04], [0.15, 0.06], [0.0, 0.05]], 24), Vector3(s * 0.19, 0.62, 0.41), Kit.paint(Color("f3c757"), 0, Color.WHITE, 1.0, 0.0, 0.15), Vector3(84, s * 14, 0))
		Kit.put(n, Kit.ball(0.145), Vector3(s * 0.195, 0.625, 0.42), Kit.paint(Color("fff2b8"), 0, Color.WHITE, 1.0, 0.0, 1.9), Vector3.ZERO, Vector3(1, 1, 0.55))
		Kit.put(n, Kit.ball(0.05), Vector3(s * 0.18, 0.63, 0.50), Kit.paint(Color("5a4048")), Vector3.ZERO, Vector3(1, 1, 0.5))
		Kit.put(n, Kit.ball(1.0), Vector3(s * 0.14, 0.0, 0.1), Kit.paint(Color("f0a45c")), Vector3.ZERO, Vector3(0.09, 0.045, 0.13))
	Kit.put(n, Kit.lathe([[0.075, 0.0], [0.0, 0.15]], 12), Vector3(0, 0.51, 0.45), Kit.paint(Color("f0a45c")), Vector3(105, 0, 0))
	return n


static func _flap(one: Node3D, wide: float, time: float, fast := 16.0) -> void:
	for k in 2:
		one.get_child(k).rotation.z = (1.0 if k else -1.0) * wide * (0.35 + 0.75 * sin(time * fast))


# ---- シアター ----

func _make_theater() -> void:
	var bits := Node3D.new()
	var wood := Kit.paint(Color("a8744f"))
	var gold := Kit.paint(Color("f3c757"), 0, Color.WHITE, 1.0, 0.04, 0.12)
	var red := Kit.paint(Color("d8564a"))
	# 柱と舞台
	for s: float in [-1.0, 1.0]:
		Kit.put(bits, Kit.lathe([[0.42, 0.0], [0.42, 0.5], [0.24, 0.7], [0.2, 8.1], [0.32, 8.3], [0.0, 8.4]], 20), Vector3(s * 5.75, 0, CLOTH_Z), wood)
		Kit.put(bits, Kit.ball(0.34), Vector3(s * 5.75, 8.6, CLOTH_Z), gold)
		for i in 6: # 左右に寄せた幕
			var x := s * (5.5 - i * 0.17)
			Kit.put(bits, Kit.lathe([[0.2, 1.75], [0.12, 4.2], [0.2, 7.9], [0.0, 7.95]], 14), Vector3(x, 0, CLOTH_Z + 0.22 + 0.07 * (i % 2)), red if i % 2 else Kit.paint(Color("c4463e")), Vector3(0, 0, s * (i * 0.55)))
		Kit.put(bits, Kit.lathe([[0.0, -0.1], [0.62, -0.1], [0.62, 0.1], [0.0, 0.1]], 20), Vector3(s * 5.15, 4.2, CLOTH_Z + 0.24), gold, Vector3.ZERO, Vector3(1.0, 1.0, 0.5))
	Kit.put(bits, Kit.block(Vector3(12.2, 0.34, 0.5), 0.08), Vector3(0, 8.0, CLOTH_Z), wood)
	for i in 13: # 上の、波がたの幕
		Kit.put(bits, Kit.ball(1.0), Vector3(-5.1 + i * 0.85, 7.62, CLOTH_Z + 0.3), red if i % 2 else Kit.paint(Color("f3c757")), Vector3.ZERO, Vector3(0.45, 0.5, 0.1))
	for i in 15:
		Kit.put(bits, Kit.ball(0.13), Vector3(-5.6 + i * 0.8, 8.26, CLOTH_Z + 0.26), Kit.paint(Color("ffe08a"), 0, Color.WHITE, 1.0, 0.0, 1.4))
	Kit.put(bits, Kit.block(Vector3(11.4, 1.7, 1.0), 0.08), Vector3(0, 0.85, CLOTH_Z), Kit.paint(Color("c08b5c")))
	for i in 14:
		Kit.put(bits, Kit.block(Vector3(0.74, 1.34, 0.08), 0.04), Vector3(-5.26 + i * 0.81, 0.86, CLOTH_Z + 0.52), Kit.paint(Color("f7e6c8") if i % 2 else Color("d8564a")))
	# 段になった客席。左が赤、右が青の応援
	for row in 3:
		var r := 5.5 + row * 1.5
		var tall := 0.32 + row * 0.42
		var count := 15 + row * 4
		for i in count:
			var a := lerpf(0.12, PI - 0.12, i / float(count - 1))
			if absf(a - PI / 2.0) < 0.16:
				continue
			var at := Vector3(cos(a) * r, 0, sin(a) * r)
			var turn := Vector3(0, 90.0 - rad_to_deg(a), 0)
			var wide := r * (PI - 0.24) / (count - 1) + 0.12
			Kit.put(bits, Kit.block(Vector3(wide, tall, 1.5), 0.05), at + Vector3(0, tall / 2.0, 0), Kit.paint(Color("e8d8bf") if (i + row) % 2 else Color("dccab0")), turn)
			Kit.put(bits, Kit.block(Vector3(wide - 0.1, 0.12, 0.5), 0.05), Vector3(cos(a) * (r + 0.42), tall + 0.05, sin(a) * (r + 0.42)), Kit.paint(Color("e88a7c") if a > PI / 2.0 else Color("7fb0e0")), turn)
	# 鳥のとまり木
	Kit.put(bits, Kit.lathe([[0.3, 0.0], [0.16, 0.3], [0.12, 5.0], [0.0, 5.0]], 14), PERCH * Vector3(1, 0, 1), wood)
	Kit.put(bits, Kit.block(Vector3(3.2, 0.14, 0.14), 0.05), PERCH - Vector3(0, 0.06, 0), wood, Vector3(0, rad_to_deg(PERCH_TURN), 0))
	Kit.bake(bits, town)
	# 布
	var sheet := PlaneMesh.new()
	sheet.orientation = PlaneMesh.FACE_Z
	sheet.size = CLOTH.size
	sheet.subdivide_width = 40
	sheet.subdivide_depth = 20
	var paint := ShaderMaterial.new()
	var code := Shader.new()
	code.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled, fog_disabled;\nuniform sampler2D film : source_color, filter_linear_mipmap;\nuniform float clock = 0.0;\nvarying float wave;\nvoid vertex() { wave = sin(VERTEX.x * 1.6 + clock * 1.7) * 0.5 + sin(VERTEX.y * 1.1 - clock * 1.2) * 0.5; VERTEX.z += wave * 0.05; }\nvoid fragment() { vec2 d = abs(UV - 0.5) * 2.0; float edge = smoothstep(1.0, 0.86, max(d.x, d.y)); ALBEDO = mix(vec3(0.93, 0.86, 0.76), texture(film, UV).rgb * 1.2, edge) * (1.0 + 0.05 * wave); }"
	paint.shader = code
	paint.set_shader_parameter("film", film.get_texture())
	_sheet = Kit.put(town, sheet, Vector3(0, CLOTH.get_center().y, CLOTH_Z + 0.05), paint)
	_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 12: # 応援の旗
		var flag := Node3D.new()
		town.add_child(flag)
		var tint := Color("e0503c") if i % 2 == 0 else Color("3f78c4")
		Kit.put(flag, Kit.lathe([[0.03, 0.0], [0.03, 1.5], [0.0, 1.52]], 8), Vector3.ZERO, wood)
		Kit.put(flag, Kit.extrude(PackedVector2Array([Vector2(0, 0.75), Vector2(0.95, 0.85), Vector2(0.75, 1.13), Vector2(0.95, 1.42), Vector2(0, 1.48)]), 0.04, 0.012), Vector3.ZERO, Kit.paint(tint))
		Kit.put(flag, Kit.ball(1.0), Vector3(0.36, 1.12, 0.0), Kit.paint(Color("fff6e0")), Vector3.ZERO, Vector3(0.16, 0.16, 0.035))
		_flags.append(flag)


var _sheet: MeshInstance3D


func _make_crowd() -> void:
	for row in 3:
		var count := 12 + row * 3
		for i in count:
			var a := lerpf(0.24, PI - 0.24, i / float(count - 1))
			if absf(a - PI / 2.0) < 0.17:
				continue
			var r := 5.35 + row * 1.5
			var left := a > PI / 2.0
			var look := { cloth = ["e8968a", "f0b89a", "eeb06a", "e07f94"][i % 4] if left else ["7fb0e0", "8fc4d8", "a9b6d8", "7fc0b4"][i % 4], hat = ["cap", "", "ears", "straw", "", "hood"][(i + row * 2) % 6], tint = "d8564a" if left else "3f78c4", extra = "scarf" if (i + row) % 3 == 0 else "", skin = Doll.SKINS[(i * 5 + row * 3) % 11], head = Doll.HEADS[(i + row) % 6], eyes = Doll.EYES[[0, 1, 4][(i + row) % 3]] }
			var one := _doll(look, 0.78 if (i + row * 2) % 6 == 2 else 1.0)
			one.position = Vector3(cos(a) * r, 0.32 + row * 0.42, sin(a) * r)
			_wide[one] = _add_smile(one)
			_crowd.append(one)


func _make_beam() -> void:
	_beam_paint = ShaderMaterial.new()
	var code := Shader.new()
	code.code = "shader_type spatial;\nrender_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;\nuniform float power = 0.2;\nvarying float far;\nvoid vertex() { far = UV.y; }\nvoid fragment() { ALBEDO = vec3(1.0, 0.93, 0.70); ALPHA = power * (0.25 + 0.75 * pow(max(1.0 - far, 0.001), 1.2)); }"
	_beam_paint.shader = code
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tip := PERCH + Vector3(-0.2, 0.62, -0.45)
	var c := CLOTH
	var ends := [Vector3(c.position.x, c.position.y, CLOTH_Z), Vector3(c.end.x, c.position.y, CLOTH_Z), Vector3(c.end.x, c.end.y, CLOTH_Z), Vector3(c.position.x, c.end.y, CLOTH_Z)]
	for i in 4:
		st.set_uv(Vector2(0, 0))
		st.add_vertex(tip)
		for k in 2:
			st.set_uv(Vector2(0, 1))
			st.add_vertex(ends[(i + k) % 4])
	_beam = Kit.put(town, st.commit(), Vector3.ZERO, _beam_paint)
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---- 動き ----

## 幕の中と客席だけを動かす。ほかの場面に置くときは、これだけを呼ぶ
func run(time: float, delta: float) -> void:
	clock = time
	_play(time)
	for one: Doll in [_red, _blue, _mine]:
		one._process(delta)
	if time > GRAB and time < CAVE: # つかんだ宝を、頭の上へ
		_red._left.position = Vector3(0.12, 1.32, 0.12)
	_film_eye(time)
	_audience(time, delta)
	(_sheet.material_override as ShaderMaterial).set_shader_parameter("clock", time)


func show_at(time: float, delta: float) -> void:
	run(time, delta)
	_view(time)
	_full.visible = time > CAVE and time < HOME
	town.visible = not _full.visible
	_cuts.time = time
	_cuts.queue_redraw()


func _play(time: float) -> void:
	for one in _spark2 + _arcs:
		one.visible = false
	for one: Doll in [_red, _blue, _mine]:
		one.speed = 0.0
		one.rotation = Vector3.ZERO
		_smile(one, false)
	var mid := -6.0
	# 赤い子と青い子。走る → ぶつかる → はじかれる
	var r := Vector3(-11.6, 0.02, 0.5)
	var b := Vector3(-0.4, 0.02, 0.5)
	var u := go(time, RUN_1 - 0.9, CLASH)
	r.x = lerpf(-11.6, mid - 0.75, u * u)
	b.x = lerpf(-0.4, mid + 0.75, u * u)
	_red.way = Vector2(1, 0.45)
	_blue.way = Vector2(-1, 0.45)
	if u > 0.0 and u < 1.0:
		_red.speed = 1.9
		_blue.speed = 1.9
	_cue(CLASH - 0.06, "ra", func() -> void: _red.play(&"slash_a"))
	_cue(CLASH - 0.09, "ba", func() -> void: _blue.play(&"slash_a"))
	_sparkle(time, CLASH, Vector3(mid, 1.35, 1.1), 0)
	_sweep(time, CLASH - 0.02, 0, _red, 1.0)
	_sweep(time, CLASH - 0.02, 1, _blue, -1.0)
	var off := 1.0 - pow(1.0 - clampf((time - CLASH - 0.06) / 0.55, 0.0, 1.0), 2.0)
	r.x -= 1.9 * off
	b.x += 1.9 * off
	r.y += 0.5 * sin(off * PI)
	b.y += 0.5 * sin(off * PI)
	# 青い子が槌を振る。赤い子は、上をとびこえる
	var step := go(time, JUMP - 0.55, JUMP)
	b.x -= 1.7 * step
	_cue(JUMP - 0.32, "bs", func() -> void: _blue.play(&"swing"))
	_sweep(time, JUMP + 0.10, 1, _blue, -1.0)
	_sparkle(time, JUMP + 0.15, Vector3(mid - 0.45, 0.2, 1.1), 10)
	var over := clampf((time - JUMP + 0.12) / 0.75, 0.0, 1.0)
	r.x += 5.3 * over
	r.y += 2.5 * sin(over * PI)
	r.z += 0.3 * sin(over * PI)
	_red.rotation.z = -TAU * over
	_red.airborne = over > 0.0 and over < 1.0
	if over >= 1.0:
		_red.way = Vector2(-1, 0.45)
		_red.rotation.z = 0.0
		_blue.way = Vector2(1, 0.45) if time > JUMP + 1.0 else Vector2(-1, 0.45)
	# 2人とも、宝へ。最後の一歩で赤い子が先
	var dash := clampf((time - RACE) / (GRAB - RACE), 0.0, 1.0)
	r.x = lerpf(r.x, mid + 0.55, dash * dash)
	b.x = lerpf(b.x, mid - 1.15, dash * dash)
	if dash > 0.0 and dash < 1.0:
		_red.speed = 2.0
		_blue.speed = 2.0
	_cue(GRAB - 0.05, "grab", func() -> void: _red.play(&"hop"))
	_cue(GRAB + 0.05, "miss", func() -> void: _blue.play(&"hurt"))
	_cue(GRAB + 0.55, "yay", func() -> void: _red.play(&"cheer"))
	_cue(BACK + 0.5, "yay2", func() -> void: _red.play(&"cheer"))
	_cue(BACK + 0.2, "nice", func() -> void: _blue.play(&"clap"))
	if time > GRAB:
		r.y += 0.55 * absf(sin((time - GRAB) * 6.5)) * float(time < BACK + 1.8)
		_red.way = Vector2(0.1, 1)
		_blue.way = Vector2(0.8, 0.8)
		_smile(_red, true)
		_smile(_blue, time > BACK)
	_red.position = r
	_blue.position = b
	_cup.position = Vector3(mid, 0.95 + 0.08 * sin(time * 3.0), 0)
	_cup.rotation.y = time * 1.4
	if time > GRAB:
		_cup.position = _cup.position.lerp(r + Vector3(0.12, 1.75, 0.15), go(time, GRAB, GRAB + 0.12))
	_glow.position = _cup.position + Vector3(0, 0.3, 0.8)
	_glow.light_energy = 0.7 + 0.5 * go(time, GRAB, GRAB + 0.2)
	# 自分の番。鳥がついてくる
	var walk := (time - CAVE + 0.4) / 2.2
	_mine.position = Vector3(lerpf(2.0, 7.0, clampf(walk, 0.0, 1.0)), 0.02, 0.5)
	_mine.way = Vector2(1, 0.45)
	_mine.speed = 1.5 if walk > 0.0 and walk < 1.0 else 0.0
	if time > WAVE - 0.05 and time < WAVE + 1.15: # ふり返って、鳥に手をふる
		_mine.way = Vector2(-0.6, 1)
		_smile(_mine, true)
	_cue(WAVE + 0.15, "hi", func() -> void: _mine.play(&"cheer"))
	var lunge := go(time, SLASH - 0.45, SLASH)
	_mine.position.x += 1.5 * lunge
	_cue(SLASH, "s1", func() -> void: _mine.play(&"slash_a"))
	_cue(SLASH + 0.24, "s2", func() -> void: _mine.play(&"slash_b"))
	_cue(HOME + 0.35, "s3", func() -> void: _mine.play(&"slash_c"))
	_sweep(time, SLASH + 0.03, 2, _mine, 1.0)
	_sweep(time, SLASH + 0.27, 2, _mine, 1.0)
	_sweep(time, HOME + 0.62, 2, _mine, 1.0)
	_sparkle(time, SLASH + 0.05, Vector3(9.5, 0.8, 0.9), 0)
	_sparkle(time, SLASH + 0.29, Vector3(9.5, 0.9, 0.9), 10)
	var gone := HOME + 0.66
	_sparkle(time, gone, Vector3(9.6, 0.9, 0.9), 0)
	_slime.visible = time < gone + 0.7
	_slime.position = Vector3(9.7 + 1.4 * (1.0 - go(time, WAVE + 0.8, WAVE + 1.4)), 0.26 * absf(sin(time * 6.0)), 0.4)
	_slime.rotation.z = 0.0
	if time > gone:
		_slime.position += Vector3(8.0, 5.0, 0) * (time - gone)
		_slime.rotation.z = -13.0 * (time - gone)
	_cue(HOME + 1.7, "win", func() -> void: _mine.play(&"cheer"))
	if time > HOME + 1.4:
		_mine.way = Vector2(-0.15, 1)
		_smile(_mine, true)
	_follow.visible = time > CAVE - 0.5 and time < HOME
	var near := _mine.position + Vector3(-2.0, 1.75 + 0.16 * sin(time * 4.0), 0.4)
	_follow.position = near.lerp(Vector3(-3.0, 4.0, 1.0), 1.0 - go(time, CAVE - 0.4, CAVE + 1.0))
	_follow.rotation = Vector3(0, 0.9, 0.06 * sin(time * 4.0))
	_flap(_follow, 0.9, time)


func _sparkle(time: float, at: float, where: Vector3, first: int) -> void:
	var t := time - at
	if t < 0.0 or t > 0.3:
		return
	for i in 10:
		var one := _spark2[first + i]
		var a := i * TAU / 10.0 + first
		one.visible = true
		one.position = where + Vector3(cos(a), sin(a), 0.1) * (0.3 + 5.0 * t)
		one.rotation.z = a
		one.scale = Vector3.ONE * (1.0 - t / 0.3)


func _sweep(time: float, at: float, which: int, one: Doll, face: float) -> void:
	var t := time - at
	if t < 0.0 or t > 0.2:
		return
	_arcs[which].visible = true
	_arcs[which].position = one.position + Vector3(face * 0.3, 0.95, 0.4)
	_arcs[which].scale = Vector3(face, 1, 1) * (1.0 - 0.5 * t / 0.2)
	_arcs[which].rotation.z = face * (0.5 - t * 5.0)


## 布に映る景色。鳥の目が、2人や自分を追う
func _film_eye(time: float) -> void:
	var at := Vector3(-6, 2.3, 11.0)
	var to := Vector3(-6, 1.6, 0)
	var close := go(time, JUMP + 0.9, GRAB) 
	at = at.lerp(Vector3(-5.7, 1.9, 8.0), close)
	to = to.lerp(Vector3(-5.7, 1.35, 0), close)
	if time > CAVE - 0.4:
		var x := _mine.position.x
		if time < HOME:
			at = Vector3(x - 0.2, 2.1, 9.6)
			to = Vector3(x + 0.1, 1.45, 0)
			var tight := go(time, WAVE - 0.6, WAVE + 0.2) * (1.0 - go(time, WAVE + 1.0, SLASH - 0.4))
			at = at.lerp(Vector3(x - 0.6, 1.9, 7.6), tight)
			to = to.lerp(Vector3(x - 0.7, 1.4, 0), tight)
		else:
			at = Vector3(x + 0.6, 2.0, 7.4)
			to = Vector3(x + 0.6, 1.25, 0)
	_eye.position = at
	_eye.look_at(to)


func _audience(time: float, delta: float) -> void:
	for i in _crowd.size():
		var one := _crowd[i]
		if not one.has_meta("home"):
			one.set_meta("home", one.position)
		var home: Vector3 = one.get_meta("home")
		var left := home.x < 0.0
		one.position = home
		one.speed = 0.0
		one.way = Vector2(-home.x * 0.55, CLOTH_Z - home.z)
		var beat := absf(sin(time * 5.4 + i * 1.7))
		var up := 0.0
		if time < RUN_1:
			up = 0.10 * beat * float(i % 3 == 0)
		elif time < JUMP - 0.3:
			up = 0.28 * beat * float(time > CLASH)
		elif time < GRAB: # 息をのむ
			up = 0.0
		elif time < BIRD:
			up = 0.62 * beat if left else (0.0 if time < BACK - 0.6 else 0.14 * beat)
		elif time > HOME + 0.7:
			up = 0.55 * beat
		one.position.y += up
		_smile(one, left and time > GRAB or time > BACK - 0.4)
		_cue(CLASH + 0.05 + 0.02 * (i % 6), "a%d" % i, func() -> void: one.play(&"hop"))
		_cue(GRAB + 0.12 + 0.03 * (i % 7), "b%d" % i, func() -> void: one.play(&"cheer" if left else &"hurt"))
		_cue(GRAB + 1.35 + 0.04 * (i % 7), "c%d" % i, func() -> void: one.play(&"cheer" if left else &"clap"))
		_cue(BACK + 0.4 + 0.05 * (i % 7), "d%d" % i, func() -> void: one.play(&"clap"))
		_cue(HOME + 0.75 + 0.03 * (i % 8), "e%d" % i, func() -> void: one.play(&"cheer"))
		_cue(HOME + 2.2 + 0.05 * (i % 8), "f%d" % i, func() -> void: one.play(&"cheer" if i % 2 else &"clap"))
		one._process(delta)
	for i in _flags.size():
		var who := _crowd[(i * 3 + 1) % _crowd.size()]
		var want_left := i % 2 == 0
		var k := (i * 3 + 1) % _crowd.size()
		while ((_crowd[k].get_meta("home") as Vector3).x < 0.0) != want_left:
			k = (k + 1) % _crowd.size()
		who = _crowd[k]
		var lively := 1.0
		if time > GRAB and time < BACK and not want_left:
			lively = 0.12
		_flags[i].position = who.position + Vector3(0.34, 0.75, 0.0)
		_flags[i].rotation = Vector3(0, 0, 0.12 + 0.45 * lively * sin(time * 6.5 + i) + (1.0 if lively < 0.5 else 0.0) * 0.55)
	# とまり木の鳥。真ん中が映している
	var perch := PERCH
	var side := Vector3(cos(PERCH_TURN), 0, -sin(PERCH_TURN))
	for i in 3:
		var one := _birds[i]
		one.position = perch + side * [0.0, -1.12, 1.12][i]
		one.rotation = Vector3(0, PERCH_TURN + 0.12 * sin(time * 1.3 + i * 2.0) * float(i > 0), 0)
		_flap(one, 0.06, time, 3.0 + i)
		one.scale = Vector3(1, 1.0 + 0.02 * sin(time * 3.0 + i), 1) * 0.95
	if time > BIRD: # 1羽が、穴へ飛んでいく
		var one := _birds[2]
		var u := clampf((time - BIRD - 0.35) / (DIVE - BIRD - 0.35), 0.0, 1.0)
		var from := perch + side * 1.12
		one.position = from.lerp(Vector3(0, 3.4, 1.6), u * u * (3.0 - 2.0 * u)) + Vector3(0, 1.4 * sin(u * PI), 0)
		if time < BIRD + 0.35:
			one.position.y += 0.35 * sin((time - BIRD) / 0.35 * PI)
		_flap(one, 1.0, time)
		if time > DIVE:
			var d := time - DIVE
			one.position = Vector3(0, 3.4 + 0.8 * d - 7.5 * d * d, 1.6 - 1.8 * minf(d, 1.0))
			one.rotation.x = 1.1 * go(time, DIVE, DIVE + 0.4)
			_flap(one, 0.15, time)
		one.visible = one.position.y > -3.0
	_beam_paint.set_shader_parameter("power", (0.20 if time < BIRD - 0.1 or time > CAVE else 0.05) + 0.02 * sin(time * 11.0))
	_burst(time, GRAB + 0.2 if time < CAVE else HOME + 0.75, Vector3(0, 6.0, -3.6) if time > FACES + 2.4 or time < FACES else Vector3(-3.0, 4.0, 3.0), 6.0)


func _view(time: float) -> void:
	var keys: Array
	var wide := 38.0
	if time < FACES:
		keys = [[0.0, Vector3(-9.0, 13.5, 26.0), Vector3(0.6, 3.4, 0)], [3.2, Vector3(-2.6, 6.6, 17.6), Vector3(0.2, 4.0, -1.0)], [JUMP, Vector3(-1.6, 4.9, 12.6), Vector3(0, 4.35, -3.0)], [GRAB, Vector3(-0.3, 4.5, 7.6), Vector3(0, 4.6, -4.0)]]
	elif time < BACK: # 客席の顔。頭の上を、光が通る
		wide = 44.0
		keys = [[FACES, Vector3(-0.8, 2.9, -2.6), Vector3(-1.2, 2.4, 6.0)], [BACK, Vector3(0.9, 3.2, -3.2), Vector3(0.7, 2.6, 6.0)]]
	elif time < BIRD - 0.1:
		keys = [[BACK, Vector3(-1.6, 4.0, 13.2), Vector3(-0.4, 4.2, -3.0)], [BIRD, Vector3(-0.8, 4.0, 12.4), Vector3(-0.2, 4.3, -3.0)]]
	elif time < CAVE: # 鳥を追う
		keys = [[BIRD - 0.1, PERCH + Vector3(-3.4, 1.4, -4.4), PERCH + Vector3(-0.2, 0.55, 0)], [BIRD + 0.4, PERCH + Vector3(-3.6, 1.7, -4.4), PERCH + Vector3(-0.3, 0.8, 0)], [DIVE, Vector3(-3.6, 6.2, 9.6), Vector3(0.3, 3.4, 1.6)], [CAVE, Vector3(-2.4, 7.4, 8.4), Vector3(0.0, 0.2, 0.0)]]
	else:
		keys = [[HOME, Vector3(-0.2, 4.6, 6.4), Vector3(0, 4.65, -4.0)], [HOME + 1.2, Vector3(-1.4, 4.9, 12.8), Vector3(0, 4.2, -3.0)], [W_END, Vector3(-6.4, 10.4, 25.0), Vector3(0.4, 4.2, -2.0)]]
	for i in keys.size() - 1:
		if time <= keys[i + 1][0] or i == keys.size() - 2:
			var u := smoothstep(keys[i][0], keys[i + 1][0], time)
			town.view((keys[i][1] as Vector3).lerp(keys[i + 1][1], u), (keys[i][2] as Vector3).lerp(keys[i + 1][2], u), wide)
			town.air.fog_depth_begin = 34.0
			return
