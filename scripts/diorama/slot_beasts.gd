class_name SlotBeasts
extends RefCounted
## スロットのボスたちの姿。猪の王、石の巨人、翼の竜。足元の真ん中が原点で、左を向く。


static func boar(parent: Node3D) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	var fur := Kit.paint(Color("8a5a3c"), 0, Color.WHITE, 1.0, 0.16)
	Kit.put(n, Kit.ball(1.0), Vector3(0.35, 0.95, 0), fur, Vector3.ZERO, Vector3(1.05, 0.85, 0.75))
	Kit.put(n, Kit.ball(0.62), Vector3(-0.65, 0.95, 0), fur)
	Kit.put(n, Kit.lathe([[0.0, 0.0], [0.3, 0.0], [0.32, 0.3], [0.0, 0.32]], 20), Vector3(-1.38, 0.82, 0), Kit.paint(Color("d99a82")), Vector3(0, 0, -90))
	for z: float in [-1.0, 1.0]:
		Kit.put(n, Kit.lathe([[0.1, 0.0], [0.07, 0.26], [0.0, 0.5]], 12), Vector3(-1.12, 0.74, z * 0.3), Kit.paint(Color("fff3d8")), Vector3(z * 14, 0, 28))
		Kit.put(n, Kit.lathe([[0.17, 0.0], [0.09, 0.2], [0.0, 0.36]], 12), Vector3(-0.5, 1.42, z * 0.3), fur, Vector3(z * 24, 0, 0))
		Kit.put(n, Kit.ball(0.09), Vector3(-1.10, 1.14, z * 0.32), Kit.paint(Color("ff4a3a"), 0, Color.WHITE, 1.0, 0.0, 2.0))
		for x: float in [-0.25, 0.95]:
			Kit.put(n, Kit.lathe([[0.16, 0.0], [0.2, 0.4], [0.0, 0.5]], 14), Vector3(x, 0, z * 0.42), Kit.paint(Color("5f3b28")))
	for i in 7:
		Kit.put(n, Kit.lathe([[0.15, 0.0], [0.0, 0.42]], 8), Vector3(-0.55 + i * 0.27, 1.55 + 0.20 * sin(i * 0.52), 0), Kit.paint(Color("3f2a24")), Vector3(0, 0, -20))
	Kit.put(n, Kit.lathe([[0.26, 0.0], [0.32, 0.24], [0.27, 0.24], [0.22, 0.0]], 18), Vector3(-0.75, 1.5, 0), Kit.paint(Color("f6c945"), 0, Color.WHITE, 1.0, 0.0, 0.3))
	return n


static func golem(parent: Node3D) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	var stone := Kit.paint(Color("9a94ac"), 1, Color("5c5672"), 2.0, 0.18)
	Kit.put(n, Kit.block(Vector3(1.5, 1.15, 0.95), 0.16), Vector3(0, 1.3, 0), stone)
	Kit.put(n, Kit.block(Vector3(0.75, 0.6, 0.7), 0.12), Vector3(-0.12, 2.2, 0.05), stone)
	for s: float in [-1.0, 1.0]:
		Kit.put(n, Kit.block(Vector3(0.55, 0.75, 0.6), 0.12), Vector3(s * 0.42, 0.36, 0), stone)
		Kit.put(n, Kit.block(Vector3(0.5, 0.95, 0.55), 0.14), Vector3(s * 1.08, 1.35, 0.1), stone, Vector3(0, 0, s * 12))
		Kit.put(n, Kit.block(Vector3(0.72, 0.66, 0.72), 0.14), Vector3(s * 1.24, 0.72, 0.18), stone)
		Kit.put(n, Kit.ball(0.09), Vector3(-0.16 + s * 0.17, 2.24, 0.42), Kit.paint(Color("6fe0ff"), 0, Color.WHITE, 1.0, 0.0, 2.4))
	Kit.put(n, Kit.ball(0.24), Vector3(0, 1.4, 0.45), Kit.paint(Color("6fe0ff"), 0, Color.WHITE, 1.0, 0.0, 2.2))
	for i in 6:
		Kit.put(n, Kit.ball(0.16), Vector3(-0.6 + i * 0.25, 1.9, -0.1 + 0.2 * (i % 2)), Kit.paint(Color("6f9a5c")), Vector3.ZERO, Vector3(1, 0.5, 1))
	return n


static func dragon(parent: Node3D) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	var skin := Kit.paint(Color("3f9a84"), 0, Color.WHITE, 1.0, 0.16)
	var belly := Kit.paint(Color("f0dca0"))
	Kit.put(n, Kit.lathe([[0.0, 0.0], [0.55, 0.05], [0.72, 0.5], [0.5, 1.2], [0.28, 1.7], [0.0, 1.8]], 26), Vector3.ZERO, skin)
	Kit.put(n, Kit.lathe([[0.0, 0.0], [0.4, 0.05], [0.55, 0.5], [0.36, 1.15], [0.0, 1.3]], 22), Vector3(-0.2, 0.04, 0.06), belly)
	Kit.put(n, Kit.ball(0.48), Vector3(-0.22, 2.0, 0), skin)
	Kit.put(n, Kit.ball(0.32), Vector3(-0.62, 1.88, 0), skin, Vector3.ZERO, Vector3(1.2, 0.8, 0.95))
	for z: float in [-1.0, 1.0]:
		Kit.put(n, Kit.lathe([[0.11, 0.0], [0.06, 0.32], [0.0, 0.62]], 12), Vector3(0.02, 2.35, z * 0.22), Kit.paint(Color("fff0c8")), Vector3(z * 18, 0, -34))
		Kit.put(n, Kit.ball(0.085), Vector3(-0.56, 2.16, z * 0.27), Kit.paint(Color("ffd23a"), 0, Color.WHITE, 1.0, 0.0, 2.2))
		var wing := Node3D.new()
		wing.name = "Wing%d" % int(z)
		wing.position = Vector3(0.3, 1.35, z * 0.2)
		n.add_child(wing)
		Kit.put(wing, Kit.extrude(PackedVector2Array([Vector2(0, 0), Vector2(0.5, 1.5), Vector2(1.9, 1.7), Vector2(1.65, 1.0), Vector2(1.95, 0.55), Vector2(1.3, 0.35), Vector2(1.35, -0.15), Vector2(0.6, 0.0)]), 0.06, 0.02), Vector3(0, 0, z * 0.1), Kit.paint(Color("e07a4a")), Vector3(0, -z * 28, 0))
	for i in 6:
		Kit.put(n, Kit.ball(0.34 - i * 0.045), Vector3(0.6 + i * 0.34, 0.3 + 0.05 * i * i * 0.5, 0), skin)
	return n
