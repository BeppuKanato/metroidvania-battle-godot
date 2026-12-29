class_name BrokeRoom
extends MyRoom
## 「破産」のEDで使う自分の部屋。暮らして増えた物を、1つずつ運び出せるように分けて組む。

var parts := {}              ## 名前 → 動かせる物


func _ready() -> void:
	MyRoom.lived = true
	MyRoom.evening = false
	Kit.night = 0.0
	_make_air()
	_part("room", _make_room)
	_part("outside", _make_outside)
	_part("bed", _make_bed)
	_part("desk", _make_desk)
	_part("mirror", _make_mirror)
	_part("shelf", _make_shelf)
	_bits = Node3D.new()
	_make_memories()
	var piles := {}
	for one: Node3D in _bits.get_children():
		var p := one.position
		var kind := "wall"
		if p.y < 0.1 and Vector2(p.x - 0.1, p.z - 0.85).length() < 0.1:
			kind = "rug"
		elif p.x < -2.2 and p.z > 0.8:
			kind = "table"
		elif Vector2(p.x + 1.35, p.z - 2.05).length() < 0.6:
			kind = "plush"
		elif p.x < -3.6 or p.x > 0.9 and p.y < 2.7:
			kind = "loot"
		if not piles.has(kind):
			piles[kind] = Node3D.new()
		_bits.remove_child(one)
		piles[kind].add_child(one)
	for kind: String in piles:
		parts[kind] = _hold(piles[kind])
	_bits.free()


func _part(kind: String, make: Callable) -> void:
	_bits = Node3D.new()
	var before := get_children()
	make.call()
	var holder := _hold(_bits)
	for one in get_children(): # 部屋へじかに置かれた物（瓶のガラス）も、いっしょに動かす
		if one is MeshInstance3D and not before.has(one):
			remove_child(one)
			holder.add_child(one)
	parts[kind] = holder


func _hold(bits: Node3D) -> Node3D:
	var holder := Node3D.new()
	add_child(holder)
	Kit.bake(bits, holder)
	return holder
