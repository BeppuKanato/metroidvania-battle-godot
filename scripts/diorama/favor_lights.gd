class_name FavorLights
extends SlotLights
## 「お願い」の光。スロットと違い、やわらかく1回だけ。

const F2 := preload("res://scripts/diorama/favor_trial.gd")

var stage: Node3D


func _draw() -> void:
	var give := time - F2.SAY - 0.5
	if give > 0.0 and give < 0.5:
		_glow(stage.on_screen(stage.kid.position + Vector3(-0.2, 0.55, 0.3)), 90.0, Color("ffd06a"), 0.7 * (1.0 - give / 0.5))
	for at: float in [F2.JOY, F2.MEET]:
		var t := time - at
		if t > 0.0 and t < 1.3:
			var c: Vector2 = stage.on_screen(stage.kid.position + Vector3(0, 0.7, 0.2))
			var fade := 1.0 - t / 1.3
			_glow(c, 380.0, Color("ffb070"), 0.26 * fade)
			_ring(c, 460.0 * (1.0 - exp(-t * 3.0)), 7.0 * fade, Color(1.0, 0.9, 0.65, 0.6 * fade))
			for i in 14:
				_star(c + Vector2.from_angle(i * 2.4) * (90.0 + 330.0 * (0.4 + 0.6 * fposmod(i * 0.618, 1.0)) * (1.0 - exp(-t * 3.0))), 26.0 * fade, Color(1.0, 0.95, 0.75, fade), i + t)
