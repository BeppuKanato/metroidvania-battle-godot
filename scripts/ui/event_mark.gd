class_name EventMark
extends Control
## イベントの案内。画面の外なら矢印で方向を示し、矢印は近いほど大きくなる。
## ルールを読まないと動けないので、予告は文でも書く。

const EDGE := 70.0
const TOP := 120.0      ## 時計やイベントの文字を避ける
const BOTTOM := 170.0   ## 技の枠を避ける

var game: Match


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if game == null:
		return
	if game is Hunt and game.phase in [Match.Phase.READY, Match.Phase.BRAWL]:
		_point_contest(game as Hunt)
	if game.phase != Match.Phase.EXPLORE:
		return
	for g in game.gifts: # 落ちている特別なアイテムも指し続ける
		_point_to(Vector2(g.x, g.y), Color(Happening.GIFTS[g.kind].color), func(on: CanvasItem, at: Vector2, wide: float) -> void: GiftIcon.draw(on, g.kind, at, wide))
	if game is Hunt:
		for t in (game as Hunt).treasures: # 現れた宝と、床に落ちた宝。取られるまで指し続ける
			if t.at == Hunt.At.FLOOR and t.open:
				_point_to(Vector2(t.x, t.y), TreasureIcon.GOLD, TreasureIcon.draw)
	var h := game.happening
	if h.is_empty():
		return
	var info := Happening.look(game, h.kind)
	var color: Color = info.color
	if game is Hunt:
		var icon := _icon_for(h)
		if h.kind != &"bounty" or h.who != game.me:
			_point_to(Vector2(h.x, h.y), color, icon)
		if h.soon:
			_draw_soon(ceili(h.left / 60.0), color, icon, info.soon)
		return
	var text: String = info.name
	if h.soon:
		text = "あと%d秒　%s" % [ceili(h.left / 60.0), info.soon]
	elif h.kind == &"bounty":
		text = "賞金%d　%s" % [Happening.BOUNTY, "自分が狙われている" if h.who == game.me else "%sを倒せ" % h.who.name]
	elif h.kind == &"underdog":
		text = "逆転の光　%s" % ("自分だけが取れる。急げ" if h.who == game.me else "%sだけが取れる" % h.who.name)
	elif h.kind == &"rush":
		text = "ボーナス部屋　あと%d秒" % ceili(h.left / 60.0)
	var font := ThemeDB.fallback_font
	var y := 80.0
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 40.0
	var pulse := 0.75 + 0.25 * sin(game.frame * 0.12)
	draw_rect(Rect2((size.x - width) / 2.0, y - 24, width, 34), Color(0.03, 0.07, 0.08, 0.8))
	draw_rect(Rect2((size.x - width) / 2.0, y - 24, width, 34), Color(color, pulse), false, 2.0)
	draw_string(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, color.lightened(0.3))
	if h.kind != &"bounty" or h.who != game.me:
		_point_to(Vector2(h.x, h.y), color)


## イベントごとの絵。狙われる人と、光を取れる人は、その人の顔で見せる
func _icon_for(h: Dictionary) -> Callable:
	match h.kind:
		&"king": return _draw_crown
		&"bounty", &"underdog":
			var look := FighterView.look_of(h.who) if h.who else 0
			return func(on: CanvasItem, at: Vector2, wide: float) -> void: PeopleBar.draw_face(on, at, wide, look)
		&"gift": return func(on: CanvasItem, at: Vector2, wide: float) -> void: GiftIcon.draw(on, &"giant", at, wide)
		&"refill": return func(on: CanvasItem, at: Vector2, wide: float) -> void:
			on.draw_rect(Rect2(at + Vector2(-0.5, -0.15) * wide, Vector2(1.0, 0.55) * wide), Color("b87b3c"))
			on.draw_rect(Rect2(at + Vector2(-0.5, -0.45) * wide, Vector2(1.0, 0.25) * wide), Color("d9a441"))
	return TreasureIcon.draw


## これから起きることの絵、残りの秒数、何が起きるか。イベントは、知らないと動けないので文でも書く
func _draw_soon(seconds: int, color: Color, icon: Callable, text: String) -> void:
	var font := ThemeDB.fallback_font
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var box := Rect2(size.x / 2.0 - 54 - wide / 2.0, 90, 108 + wide, 40)
	draw_rect(box, Color(0.03, 0.07, 0.08, 0.8))
	draw_rect(box, Color(color, 0.75 + 0.25 * sin(game.frame * 0.12)), false, 2.0)
	icon.call(self, box.position + Vector2(24, 20), 26.0)
	draw_string(ThemeDB.fallback_font, box.position + Vector2(42, 28), str(seconds), HORIZONTAL_ALIGNMENT_CENTER, 46, 24, Color.WHITE)
	draw_string(font, box.position + Vector2(94, 26), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, color.lightened(0.3))


## 番人の王の印。王冠
static func _draw_crown(on: CanvasItem, at: Vector2, wide: float) -> void:
	var s := wide / 2.0
	var shape := PackedVector2Array()
	for p: Vector2 in [Vector2(-0.8, 0.7), Vector2(-0.95, -0.55), Vector2(-0.4, 0.0), Vector2(0, -0.85), Vector2(0.4, 0.0), Vector2(0.95, -0.55), Vector2(0.8, 0.7)]:
		shape.append(at + p * s)
	on.draw_colored_polygon(shape, Color("ff7a4a"))
	on.draw_circle(at + Vector2(0, 0.3) * s, s * 0.18, TreasureIcon.GOLD)


## 旗と、落ちている王冠を指す。持ち主がいる王冠は、頭の上にあるので指さない
func _point_contest(hunt: Hunt) -> void:
	if not hunt.flag.is_empty():
		_point_to(Vector2(hunt.flag.x, hunt.flag.y), Color("7fd0ff"), func(on: CanvasItem, at: Vector2, wide: float) -> void: ContestIcon.flag(on, at, wide, Color("7fd0ff"), hunt.frame * 0.1))
	elif not hunt.crown.is_empty() and hunt.crown.by == null:
		_point_to(Vector2(hunt.crown.x, hunt.crown.y), TreasureIcon.GOLD)


func _point_to(place: Vector2, color: Color, icon := Callable()) -> void:
	var at := get_viewport().get_canvas_transform() * (place * Maze.PIXELS)
	var top := TOP if not game is Hunt else 185.0 # モードBは、宝の列と予告とボスの体力の下
	var inside := Rect2(EDGE, top, size.x - EDGE * 2.0, size.y - top - BOTTOM)
	var bob := sin(game.frame * 0.12) * 5.0
	if inside.has_point(at):
		var tip := at + Vector2(0, -58 + bob)
		draw_colored_polygon(PackedVector2Array([tip + Vector2(-11, -16), tip + Vector2(11, -16), tip]), color)
		return
	var middle := inside.get_center()
	var way := middle.direction_to(at)
	var reach := minf(inside.size.x / 2.0 / maxf(0.001, absf(way.x)), inside.size.y / 2.0 / maxf(0.001, absf(way.y)))
	var tip := middle + way * (reach + bob)
	var near := clampf(1.5 - place.distance_to(game.me.pos) / 110.0, 0.7, 1.4)
	var side := way.orthogonal() * 13.0 * near
	draw_colored_polygon(PackedVector2Array([tip, tip - way * 26.0 * near + side, tip - way * 18.0 * near, tip - way * 26.0 * near - side]), color)
	if icon.is_valid():
		icon.call(self, tip - way * 44.0 * near, 24.0 * near)
