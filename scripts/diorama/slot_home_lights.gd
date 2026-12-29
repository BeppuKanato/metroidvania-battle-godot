class_name SlotHomeLights
extends SlotLights
## 「英雄の帰還」の光。城の上の花火と、剣を掲げた瞬間の光。

const H := preload("res://scripts/diorama/slot_home.gd")
const SHOTS := [[0.5, Vector2(330, 190), 0.95, 0.9], [1.2, Vector2(930, 150), 0.55, 1.0], [1.9, Vector2(560, 130), 0.12, 0.9], [2.8, Vector2(240, 160), 0.33, 0.9], [3.6, Vector2(1040, 170), 0.8, 1.0],
	[5.40, Vector2(200, 190), 0.12, 1.3], [5.65, Vector2(1090, 180), 0.92, 1.3], [6.2, Vector2(120, 330), 0.55, 1.0], [6.7, Vector2(1160, 340), 0.33, 1.0], [7.75, Vector2(230, 170), 0.8, 1.35], [7.95, Vector2(1060, 160), 0.12, 1.4], [8.5, Vector2(110, 360), 0.02, 1.1], [8.9, Vector2(1180, 330), 0.58, 1.15], [9.4, Vector2(260, 200), 0.33, 1.2], [9.7, Vector2(1020, 190), 0.95, 1.2]]

var stage: Node3D


func _draw() -> void:
	for one: Array in SHOTS:
		_firework(time - one[0], one[1], one[2], one[3])
	var t := time - H.RAISE - 0.25
	if t > 0.0:
		var tip: Vector2 = stage.on_screen(stage.me.position + Vector3(-0.35, 2.75, 0.2))
		var fade := exp(-t * 1.6)
		_rays(tip, time * 0.35, 16, 0.10 + 0.26 * fade, time * 0.2)
		_impact(t, tip, 1.7, Color("ffe09a"))
		_star(tip, 60.0 + 170.0 * fade + 14.0 * sin(time * 6.0), Color("fff6d0"), 0.2)
	var done := time - H.DONE
	if done > 0.0 and done < 0.9:
		_ring(Vector2(640, 560), 1300.0 * done, 28.0 * (1.0 - done / 0.9), Color(1, 0.85, 0.45, 0.7 * (1.0 - done / 0.9)))
	draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.94, 0.8, 0.95 * (1.0 - smoothstep(0.0, 0.6, time))))
