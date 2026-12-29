class_name MirrorTrial
extends Node3D
## 見た目の確認用。鏡の前で、自分の名前と見た目を決める画面。
## 鏡の中は「映った部屋」。鏡の枠の向こうに自分の部屋と人形を置いて、こちらを向かせている。
## 選ぶと、その場で鏡の中の自分が変わって、ぴょんと跳ねる。

const GLASS := Vector2(2.05, 1.62)  ## 鏡の横幅と、まっすぐな所の高さ
const RISE := 0.72
const FOOT := 0.22                  ## 鏡の下の端
const WALL := 3.15                  ## 鏡のかかる壁の場所
const NAMES := ["ポポ", "ミルク", "トト", "ココア", "リン", "モカ", "ソラ", "ルル"]

var look := { skin = 0, head = 0, eyes = 0, voice = 0, name = "ポポ" }
var panel: MirrorPanel
var _room: MyRoom
var _me: Doll


func _ready() -> void:
	MyRoom.lived = false
	MyRoom.evening = false
	_room = MyRoom.new()
	add_child(_room)
	_room.me.queue_free()
	_room.view(Vector3(1.27, 1.62, 9.0), Vector3(1.27, 1.2, 0), 28.0)
	Kit.put(self, Kit.block(Vector3(9, 7, 0.1), 0.02), Vector3(0, 2, -6.2), Kit.paint(Color("a9d6ea"), 0, Color.WHITE, 1.0, 0.03, 0.55)) # まっすぐ見たときの空
	_make_wall()
	_wear()
	panel = MirrorPanel.new()
	panel.look = look
	panel.changed.connect(_changed)
	panel.done.connect(func() -> void: _me.play(&"cheer"))
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(panel)


func _changed() -> void:
	_wear()
	_me.play(&"hop")


func _wear() -> void:
	if _me:
		_me.queue_free()
	_me = Doll.new()
	add_child(_me)
	_me.position = Vector3(-0.22, 0.04, 1.75)
	_me.scale = Vector3.ONE * 1.22
	_me.way = Vector2(0.12, 1)
	_me.dress({ cloth = "eee0c4", hat = "", extra = "scarf", skin = Doll.SKINS[look.skin], head = Doll.HEADS[look.head], eyes = Doll.EYES[look.eyes] })


func _hole(wide: float, foot: float, rise: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 31:
		var a := PI * i / 30.0
		out.append(Vector2(cos(a) * wide / 2.0, GLASS.y + sin(a) * rise))
	out.append(Vector2(-wide / 2.0, foot))
	return out


func _make_wall() -> void:
	var n := Node3D.new()
	add_child(n)
	# 鏡の所だけ開いた壁
	var shape := PackedVector2Array([Vector2(7, -1.5), Vector2(7, 5), Vector2(-5, 5), Vector2(-5, -1.5), Vector2(-GLASS.x / 2.0, -1.5)])
	var ring := _hole(GLASS.x, FOOT, RISE)
	ring.reverse()
	shape.append_array(ring)
	shape.append(Vector2(GLASS.x / 2.0, -1.5))
	Kit.put(n, Kit.extrude(shape, 0.1, 0.01), Vector3(0, 0, WALL), Kit.paint(Color("ecdcc4"), 0, Color.WHITE, 1.0, 0.1))
	Kit.put(n, Kit.block(Vector3(GLASS.x + 0.1, 1.7, 0.1), 0.02), Vector3(0, FOOT - 0.85, WALL), Kit.paint(Color("ecdcc4"), 0, Color.WHITE, 1.0, 0.1))
	# 木の枠
	var wood := Kit.paint(Color("a8744f"))
	var frame := _hole(GLASS.x + 0.34, FOOT, RISE + 0.17)
	frame.append_array(PackedVector2Array([Vector2(-GLASS.x / 2.0, FOOT)]))
	frame.append_array(ring.slice(1))
	frame.append(Vector2(GLASS.x / 2.0, FOOT))
	frame.append(Vector2(GLASS.x / 2.0 + 0.17, FOOT))
	Kit.put(n, Kit.extrude(frame, 0.2, 0.05), Vector3(0, 0, WALL + 0.06), wood)
	Kit.put(n, Kit.block(Vector3(GLASS.x + 0.5, 0.2, 0.42), 0.06), Vector3(0, FOOT - 0.02, WALL + 0.16), wood)
	for x: float in [-1.0, 1.0]:
		Kit.put(n, Kit.ball(0.1), Vector3(x * 1.11, FOOT + 0.14, WALL + 0.2), Kit.paint(Color("f3c757")))
	# 棚の上の、ろうそくとくし
	Kit.put(n, Kit.lathe([[0.0, 0.0], [0.11, 0.0], [0.13, 0.03], [0.045, 0.03], [0.045, 0.2], [0.0, 0.2]], 18), Vector3(-0.92, FOOT + 0.08, WALL + 0.26), Kit.paint(Color("fff4df")))
	Kit.put(n, Kit.lathe([[0.0, 0.0], [0.035, 0.035], [0.0, 0.13]], 12), Vector3(-0.92, FOOT + 0.29, WALL + 0.26), Kit.paint(Color("ffc36a"), 0, Color.WHITE, 1.0, 0.02, 0.9))
	# ガラスの光の筋
	var shine := StandardMaterial3D.new()
	shine.albedo_color = Color(1, 1, 1, 0.16)
	shine.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for one: Array in [[-0.62, 1.72, 0.15, 0.85], [-0.38, 1.62, 0.06, 0.85]]:
		var bar := Kit.put(n, Kit.block(Vector3(one[2], one[3], 0.01), 0.02), Vector3(one[0], one[1], WALL), shine, Vector3(0, 0, -32))
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for one: MeshInstance3D in n.get_children(): # 鏡の中が暗くならないように、壁の影は落とさない
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
