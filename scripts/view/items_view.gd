class_name ItemsView
extends Node2D
## 技の玉、通貨、飛び道具、爆弾の見た目。

var game: Match
var maze_view: MazeView  ## 探索中、見えていない部屋のものは描かない


func tick() -> void:
	queue_redraw()


func _draw() -> void:
	if game == null:
		return
	if game.phase == Match.Phase.EXPLORE:
		for c in game.coins:
			if maze_view.is_lit(game.world.cell_at(c.x, c.y)):
				_draw_coin(c)
		for o in game.orbs:
			if maze_view.is_lit(o.cell):
				_draw_orb(o)
	for s in game.shots:
		_draw_shot(s)
	for q in game.bombs:
		var at := Vector2(q.x, q.y) * Maze.PIXELS
		draw_circle(at, 9.0, Color("39424a"))
		draw_circle(at + Vector2(3, -3), 2.5, Color("7f8b94"))
		draw_circle(at + Vector2(6, -9), 3.0, Color(2.4, 1.4, 0.5) if q.time % 10 < 5 else Color("8a5a2b"))


func _draw_coin(c: Dictionary) -> void:
	var at := Vector2(c.x, c.y) * Maze.PIXELS + Vector2(0, 4)
	var wide := absf(cos(game.frame / 18.0 + c.cell)) # 回って見えるように、横幅だけ変える
	draw_set_transform(at, 0.0, Vector2(0.2 + 0.8 * wide, 1.0))
	draw_circle(Vector2.ZERO, 7.0, Color(1.35, 1.0, 0.35))
	draw_circle(Vector2.ZERO, 4.0, Color("b8842a"))
	draw_set_transform(Vector2.ZERO)


func _draw_orb(o: Dictionary) -> void:
	var rise := ease(o.lock / 45.0, 0.5) * 20.0 if o.lock > 0 else 0.0
	var at := Vector2(o.x, o.y) * Maze.PIXELS + Vector2(0, -6 + 3.0 * sin(game.frame / 25.0 + o.x) - rise)
	var color := Skills.color(o.skill)
	draw_circle(at, 21.0, Color(color, 0.18))
	draw_circle(at, 15.0, color.darkened(0.55))
	draw_arc(at, 15.0, 0, TAU, 28, color * 1.3, 2.5)
	SkillIcon.draw(self, o.skill, at, 18.0, Color(1.3, 1.3, 1.25))
	if o.star > 0: # 強化済みは、まわりを星が回る
		for i in 3:
			draw_circle(at + Vector2.from_angle(game.frame * 0.05 + TAU * i / 3.0) * 21.0, 2.5, Color(2.4, 1.9, 0.8))
	if Vector2(o.x - game.me.x, o.y - game.me.y).length() < 7.0:
		var text := Skills.title(o.skill, o.star)
		if game.me.has(o.skill) and game.me.star(o.skill) < Skills.MAX_STAR:
			text += "（強化）"
		var font := ThemeDB.fallback_font
		draw_string_outline(font, at + Vector2(-80, -26), text, HORIZONTAL_ALIGNMENT_CENTER, 160, 14, 5, Color(0, 0, 0, 0.8))
		draw_string(font, at + Vector2(-80, -26), text, HORIZONTAL_ALIGNMENT_CENTER, 160, 14, Color.WHITE)


func _draw_shot(s: Battle.Shot) -> void:
	var at := Vector2(s.x, s.y) * Maze.PIXELS
	var speed := Vector2(s.vx, s.vy)
	var back := -speed.normalized()
	if s.chase: # 弾き返した弾
		draw_line(at, at + back * 34.0, Color(1.0, 1.8, 2.2, 0.5), 8.0)
		draw_circle(at, 9.0, Color(1.6, 2.4, 2.6))
		return
	match s.kind:
		&"arrow":
			draw_line(at, at + back * 28.0, Color("f4e3b8"), 3.0)
			draw_line(at + back * 28.0, at + back * 60.0, Color(1.2, 1.1, 0.8, 0.25), 2.0)
			draw_colored_polygon(PackedVector2Array([at - back * 8.0, at + back.orthogonal() * 5.0, at - back.orthogonal() * 5.0]), Color(1.5, 1.4, 1.1))
		&"fire":
			for i in 4:
				draw_circle(at + back * i * 9.0 + Vector2(0, sin(game.frame * 0.9 + i) * 2.0), 11.0 - i * 2.4, Color(2.6 - i * 0.3, 1.1 - i * 0.2, 0.35, 0.9 - i * 0.18))
			draw_circle(at, 5.0, Color(2.8, 2.3, 1.2))
		&"ice":
			for i in 3:
				var a := Vector2.from_angle(game.frame / 12.0 + i * PI / 3.0) * 14.0
				draw_line(at - a, at + a, Color(0.9, 1.7, 2.3), 4.0)
			draw_circle(at, 5.0, Color(1.8, 2.2, 2.5))
		_:
			draw_circle(at, 9.0, Color(2.2, 0.9, 0.6))
			draw_circle(at, 4.5, Color(2.6, 2.2, 1.8))
