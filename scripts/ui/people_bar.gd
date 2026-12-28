class_name PeopleBar
extends Control
## 画面の左上の、みんなの様子。文字の代わりに、色の顔と、宝の数だけ並んだ杯で見せる。
## モードAでは、ラウンドの丸と得点の数字を出す。

const ROW := 37.0

var game: Match


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if game == null:
		return
	var font := ThemeDB.fallback_font
	var y := 28.0
	if game.rounds > 1: # 今が何ラウンド目か
		for i in game.rounds:
			var at := Vector2(24 + i * 20, y - 4)
			if i < game.round_now:
				draw_circle(at, 6.0, Color("f7cf6a"))
			else:
				draw_arc(at, 6.0, 0, TAU, 16, Color("6f8683"), 1.5)
		y += 24.0
	for b in game.players:
		var alive := b.hp > 0.0
		draw_face(self, Vector2(28, y), 26.0, FighterView.look_of(b), not alive, b.worn)
		if b == game.me: # 自分の印
			draw_colored_polygon(PackedVector2Array([Vector2(4, y - 6), Vector2(11, y), Vector2(4, y + 6)]), Color.WHITE)
		var x := 50.0
		if game.phase == Match.Phase.BRAWL:
			draw_rect(Rect2(x, y - 4, 74, 8).grow(1.5), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(x, y - 4, 74.0 * b.hp / b.max_hp, 8), Color("8fdc7a") if b.hp > b.max_hp * 0.35 else Color("ff8a5c"))
			x += 88.0
		if game is Hunt and game.phase in [Match.Phase.READY, Match.Phase.BRAWL]:
			_draw_tally(b, Vector2(x + 9, y))
		elif game is Hunt:
			for i in b.treasures:
				TreasureIcon.draw(self, Vector2(x + 9 + i * 20, y), 20.0, Color(TreasureIcon.GOLD, 1.0 if alive else 0.45))
			if (Hunter._is_marked(game, b) or b.treasures >= Hunt.SHOWN_FROM) and game.phase == Match.Phase.EXPLORE:
				_draw_eye(Vector2(x + 18 + b.treasures * 20, y))
			for i in b.perks.size(): # パッシブは、体のまわりの光と同じ色
				draw_circle(Vector2(20 + i * 8, y + 16), 2.6, Perks.TABLE[b.perks[i]].color)
		else:
			draw_string_outline(font, Vector2(x, y + 6), str(b.points), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 5, Color(0, 0, 0, 0.8))
			draw_string(font, Vector2(x, y + 6), str(b.points), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 1.0 if alive else 0.45))
		y += ROW


## 試合の成績。旗の本数か、王冠を持っていた秒数
func _draw_tally(b: Fighter, at: Vector2) -> void:
	var hunt := game as Hunt
	var font := ThemeDB.fallback_font
	if hunt.rule == &"flags":
		for i in b.tally:
			ContestIcon.flag(self, at + Vector2(i * 19, 0), 19.0, Color("7fd0ff"), 0.0)
	elif hunt.rule == &"crown":
		var has: bool = hunt.crown.get("by") == b
		ContestIcon.crown(self, at, 20.0 if not has else 25.0, TreasureIcon.GOLD if has else Color("6f8683"))
		draw_string_outline(font, at + Vector2(16, 6), "%.1f" % (b.tally / 60.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 5, Color(0, 0, 0, 0.8))
		draw_string(font, at + Vector2(16, 6), "%.1f" % (b.tally / 60.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)


## 目の印。居場所が全員に見られている
func _draw_eye(at: Vector2) -> void:
	var color := Color(1.0, 0.55, 0.4, 0.7 + 0.3 * sin(game.frame * 0.1))
	draw_arc(at + Vector2(0, 7), 13.0, -PI * 0.83, -PI * 0.17, 12, color, 2.5)
	draw_arc(at + Vector2(0, -7), 13.0, PI * 0.17, PI * 0.83, 12, color, 2.5)
	draw_circle(at, 3.8, color)


## キャラの顔。ふちがその人の色。倒れていれば暗くして、バツをつける
static func draw_face(on: CanvasItem, at: Vector2, size: float, look: int, down := false, worn := {}) -> void:
	var color: Color = FighterView.COLORS[look][1]
	var s := size / 2.0
	on.draw_circle(at, s + 2.5, color if not down else color.darkened(0.55))
	on.draw_circle(at, s, Color("22343a"))
	var wide := Vector2(46, 54) * size / 46.0
	var corner := at - wide / 2.0
	on.draw_texture_rect(CharacterSprite.head(look, worn.has(&"head")), Rect2(corner, wide), false, Color.WHITE if not down else Color(0.4, 0.4, 0.45))
	for place: StringName in [&"face", &"head"]: # 着ている物
		if worn.has(place) and not down:
			var rate := wide.x / CharacterSprite.HEAD_AREA.size.x
			on.draw_set_transform(corner + CharacterSprite.HEAD_MIDDLE * rate, 0.0, Vector2.ONE * rate)
			Costume.paint(on, worn[place])
			on.draw_set_transform(Vector2.ZERO)
	if down:
		for way: float in [-1.0, 1.0]:
			on.draw_line(at + Vector2(-0.6, -0.6 * way) * s, at + Vector2(0.6, 0.6 * way) * s, Color("ff8a5c"), maxf(2.0, size * 0.1))
