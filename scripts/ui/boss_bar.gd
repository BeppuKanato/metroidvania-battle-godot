class_name BossBar
extends Control
## 同じ部屋にいる中ボスの、名前と体力。

const WIDTH := 460.0

var game: Match

var _shown := 0.0  ## 減った分を、少し遅れて追いかける体力


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if game == null or game.phase != Match.Phase.EXPLORE or game.me.hp <= 0.0:
		return
	var here := game.world.room[game.world.cell_at(game.me.x, game.me.y)]
	for b in game.mobs:
		if not b.is_big() or b.home != here or b.hp <= 0.0:
			continue
		_shown = b.hp if _shown < b.hp else lerpf(_shown, b.hp, 0.05)
		var at := Vector2((size.x - WIDTH) / 2.0, 166.0 if game is Hunt else 122.0)
		var font := ThemeDB.fallback_font
		draw_string_outline(font, at + Vector2(0, -7), b.name, HORIZONTAL_ALIGNMENT_CENTER, WIDTH, 18, 6, Color(0, 0, 0, 0.85))
		draw_string(font, at + Vector2(0, -7), b.name, HORIZONTAL_ALIGNMENT_CENTER, WIDTH, 18)
		draw_rect(Rect2(at, Vector2(WIDTH, 11)).grow(2), Color(0, 0, 0, 0.75))
		draw_rect(Rect2(at, Vector2(WIDTH * _shown / b.max_hp, 11)), Color("f4e3b8"))
		draw_rect(Rect2(at, Vector2(WIDTH * b.hp / b.max_hp, 11)), Color("ff7a4a") if b.boss.angry else Color("d9563c"))
		if b.boss.tired:
			draw_string(font, at + Vector2(0, 30), "今がチャンス", HORIZONTAL_ALIGNMENT_CENTER, WIDTH, 16, Color(1.5, 1.35, 0.6))
		return
