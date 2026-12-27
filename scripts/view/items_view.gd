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
		_draw_happening()
		for c in game.gifts:
			if maze_view.is_lit(c.cell):
				_draw_gift(c)
		for c in game.shards:
			if maze_view.is_lit(c.cell):
				_draw_shard(c)
		for o in game.orbs:
			if maze_view.is_lit(o.cell):
				_draw_orb(o)
		if game is Hunt:
			for t in (game as Hunt).treasures:
				if t.at == Hunt.At.FLOOR and maze_view.is_lit(t.cell):
					_draw_treasure(t)
	for s in game.shots:
		_draw_shot(s)
	for z in game.zones:
		if game.phase != Match.Phase.EXPLORE or maze_view.is_lit(game.world.cell_at(z.x, z.y)):
			_draw_zone(z)
	for q in game.lobs:
		if q.kind != &"bomb":
			SkillIcon.draw(self, q.kind, Vector2(q.x, q.y) * Maze.PIXELS, 18.0, Color(1.2, 1.7, 0.8) if q.kind == &"poison" else Color("b9c3c9"))
			continue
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


## イベントの場所に立つ光の柱
func _draw_happening() -> void:
	var h := game.happening
	if h.is_empty() or h.room < 0 or not maze_view.is_seen(h.room):
		return
	var color: Color = Happening.look(game, h.kind).color
	if h.kind == &"underdog" and not h.soon and h.who != game.me:
		color = Color(color, 0.35) # 取れない人には、薄く見える
	if h.kind == &"rush" and not h.soon: # 部屋じゅうに光の粒が降る
		var room := game.world.rooms[h.room]
		for i in 26:
			var x: float = room.x + 1.0 + fposmod(i * 7.31, room.w - 2.0)
			var y: float = room.y + 1.0 + fposmod(i * 3.7 + game.frame * 0.05, room.h - 2.0)
			draw_rect(Rect2(Vector2(x, y) * Maze.PIXELS, Vector2(3, 9)), Color(1.9, 1.5, 0.6, 0.55))
		return
	if h.kind in [&"king", &"bounty"] and not h.soon:
		return
	_draw_pillar(Vector2(h.x, h.y + 0.5) * Maze.PIXELS, color, 1.0 if not h.soon else 0.5 + 0.3 * sin(game.frame * 0.15))
	if h.kind == &"gift" and h.soon and h.left < 60: # 空から落ちてくる
		var at := Vector2(h.x, h.y) * Maze.PIXELS + Vector2(h.left * 1.6, -h.left * 9.0)
		draw_line(at, at + Vector2(24, -130), Color(1.8, 1.6, 0.8, 0.5), 9.0)
		draw_circle(at, 11.0, Color(2.6, 2.3, 1.4))


func _draw_pillar(foot: Vector2, color: Color, strength: float) -> void:
	for i in 3:
		var half := 26.0 - i * 9.0
		draw_colored_polygon(PackedVector2Array([foot + Vector2(-half, 0), foot + Vector2(half, 0), foot + Vector2(half * 0.7, -230), foot + Vector2(-half * 0.7, -230)]), Color(color * 1.3, color.a * strength * 0.16))
	draw_set_transform(foot, 0.0, Vector2(1.0, 0.25))
	draw_arc(Vector2.ZERO, 30.0 + 5.0 * sin(game.frame * 0.1), 0, TAU, 32, Color(color * 1.6, color.a * strength), 5.0)
	draw_set_transform(Vector2.ZERO)


func _draw_gift(c: Dictionary) -> void:
	var color: Color = Happening.GIFTS[c.kind].color
	_draw_pillar(Vector2(c.x, c.y + 0.5) * Maze.PIXELS, color, 1.0)
	var at := Vector2(c.x, c.y) * Maze.PIXELS + Vector2(0, -16 + sin(game.frame * 0.07) * 4.0)
	draw_circle(at, 24.0, Color(0.05, 0.07, 0.1, 0.8))
	draw_arc(at, 24.0, 0, TAU, 32, color * 1.6, 3.0)
	for i in 4:
		draw_circle(at + Vector2.from_angle(game.frame * 0.04 + TAU * i / 4.0) * 31.0, 3.0, color * 1.7)
	GiftIcon.draw(self, c.kind, at, 30.0)


const SHARD_COLORS := { "hp": Color("7fe08a"), "attack": Color("ff8a5c"), "speed": Color("7fd0ff"), "jump": Color("d9a0ff"), "quick": Color("ffe06a") }


## かけら。色で、何が上がるか分かる（緑=体力 赤=攻撃 青=速さ）
func _draw_shard(c: Dictionary) -> void:
	var at := Vector2(c.x, c.y) * Maze.PIXELS + Vector2(0, -4 + sin(game.frame * 0.08 + c.cell) * 3.0 - c.lock * 0.8)
	var color: Color = SHARD_COLORS[c.stat]
	var wide := 5.0 + 3.0 * absf(cos(game.frame * 0.05 + c.cell))
	draw_circle(at, 17.0, Color(color, 0.16))
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -13), at + Vector2(wide, 0), at + Vector2(0, 13), at + Vector2(-wide, 0)]), color * 1.5)
	draw_line(at + Vector2(0, -13), at + Vector2(0, 13), Color(1.8, 1.8, 1.8, 0.7), 1.5)


## 宝。床から浮いて、ゆっくり回る光を背負う。遠くからでも宝だと分かる大きさ
func _draw_treasure(t: Dictionary) -> void:
	var at := Vector2(t.x, t.y) * Maze.PIXELS + Vector2(0, -12 + sin(game.frame * 0.05 + t.cell) * 4.0 - t.lock * 0.6)
	for i in 8:
		var way := Vector2.from_angle(game.frame * 0.012 + TAU * i / 8.0)
		var side := way.orthogonal() * 5.0
		draw_colored_polygon(PackedVector2Array([at + way * 14.0, at + way * 44.0 + side, at + way * 44.0 - side]), Color(1.6, 1.3, 0.5, 0.16))
	draw_circle(at, 22.0, Color(1.5, 1.2, 0.4, 0.16))
	TreasureIcon.draw(self, at, 36.0, Color(1.7, 1.35, 0.45))


func _draw_orb(o: Dictionary) -> void:
	var rise := ease(o.lock / 45.0, 0.5) * 20.0 if o.lock > 0 else 0.0
	var at := Vector2(o.x, o.y) * Maze.PIXELS + Vector2(0, -6 + 3.0 * sin(game.frame / 25.0 + o.x) - rise)
	var color := game.color_of(o.skill)
	draw_circle(at, 21.0, Color(color, 0.18))
	draw_circle(at, 15.0, color.darkened(0.55))
	draw_arc(at, 15.0, 0, TAU, 28, color * 1.3, 2.5)
	var icon := game.icon_of(game.me, o.skill)
	SkillIcon.draw(self, icon[0], at, 18.0 * icon[1], Color(1.3, 1.3, 1.25))
	if o.star > 0: # 強化済みは、まわりを星が回る
		for i in 3:
			draw_circle(at + Vector2.from_angle(game.frame * 0.05 + TAU * i / 3.0) * 21.0, 2.5, Color(2.4, 1.9, 0.8))
	if Vector2(o.x - game.me.x, o.y - game.me.y).length() < 7.0:
		var text := game.label(game.me, o.skill, o.star)
		if game.me.has(o.skill) and game.me.star(o.skill) < Skills.MAX_STAR:
			text += "（強化）"
		var font := ThemeDB.fallback_font
		draw_string_outline(font, at + Vector2(-80, -26), text, HORIZONTAL_ALIGNMENT_CENTER, 160, 14, 5, Color(0, 0, 0, 0.8))
		draw_string(font, at + Vector2(-80, -26), text, HORIZONTAL_ALIGNMENT_CENTER, 160, 14, Color.WHITE)


## 床の罠、毒、引力
func _draw_zone(z: Battle.Zone) -> void:
	var at := Vector2(z.x, z.y) * Maze.PIXELS
	var fade := minf(1.0, z.life / 30.0)
	match z.kind:
		&"trap": # 自分の罠ははっきり、相手の罠はよく見れば分かるくらいに
			var mine := z.by == game.me
			var ready := z.age > Battle.TRAP_READY
			var color := Color(0.9, 1.5, 0.7) if mine else Color("8b7f86")
			color.a = (1.0 if mine else 0.5) * fade * (1.0 if ready else 0.5)
			draw_line(at + Vector2(-17, 13), at + Vector2(17, 13), color, 3.0)
			for i in 5:
				var x := -14.0 + i * 7.0
				draw_colored_polygon(PackedVector2Array([at + Vector2(x - 3, 12), at + Vector2(x, 2 if ready else 9), at + Vector2(x + 3, 12)]), color)
		&"poison":
			var wide := Battle.POISON_REACH * Maze.PIXELS
			draw_set_transform(at + Vector2(0, 13), 0.0, Vector2(1.0, 0.16))
			draw_circle(Vector2.ZERO, wide, Color(0.45, 0.8, 0.25, 0.4 * fade))
			draw_set_transform(Vector2.ZERO)
			for i in 9: # 立ちのぼる泡
				var rise := fposmod(z.age * 0.5 + i * 13.0, 44.0)
				var x := sin(i * 2.4 + z.age * 0.02) * wide * 0.85
				draw_circle(at + Vector2(x, 12 - rise), 5.0 - rise * 0.07, Color(0.8, 1.6, 0.45, 0.55 * fade * (1.0 - rise / 44.0)))
		&"gravity":
			draw_circle(at, 11.0 + sin(z.age * 0.4) * 2.0, Color(0.12, 0.05, 0.2, fade))
			draw_arc(at, 13.0, 0, TAU, 24, Color(1.8, 1.0, 2.6, fade), 3.0)
			for i in 10: # 中心へ流れ込む筋
				var near := fposmod(1.0 - z.age / 40.0 + i * 0.37, 1.0)
				var way := Vector2.from_angle(i * 2.399 + z.age * 0.03)
				var far := near * Battle.PULL_REACH * Maze.PIXELS
				draw_line(at + way * (14.0 + far), at + way * (26.0 + far), Color(1.6, 1.0, 2.4, 0.6 * fade * (1.0 - near)), 2.0)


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
		&"boomerang":
			var spin := game.frame * 0.55
			for turn: float in [0.0, 1.9]:
				draw_line(at, at + Vector2.from_angle(spin + turn) * 14.0, Color(1.35, 1.05, 0.6), 6.0)
			draw_arc(at, 14.0, spin, spin + 2.6, 12, Color(1.4, 1.3, 0.9, 0.35), 3.0)
		&"wave":
			var way := signf(s.vx)
			for i in 3:
				var tall := 30.0 - i * 8.0
				var foot := at + Vector2(-way * i * 13.0, 13)
				draw_colored_polygon(PackedVector2Array([foot + Vector2(-9, 0), foot + Vector2(9, 0), foot + Vector2(way * 7, -tall)]), Color(1.7 - i * 0.35, 1.4 - i * 0.3, 0.9 - i * 0.2, 0.95 - i * 0.25))
		&"gravity":
			draw_circle(at, 10.0, Color(0.15, 0.06, 0.24))
			draw_arc(at, 11.0, 0, TAU, 20, Color(1.8, 1.0, 2.6), 3.0)
		_:
			draw_circle(at, 9.0, Color(2.2, 0.9, 0.6))
			draw_circle(at, 4.5, Color(2.6, 2.2, 1.8))
