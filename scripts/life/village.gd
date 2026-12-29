class_name Village
extends Town
## ストーリーの街。大会の合間に歩いて、稼いだお金の使い道を選ぶ。
## 助けた住民、優勝の数、お金に合わせて、景色と行ける場所が変わる。EDへの入り口も、街の中の場所として現れる。

const WIDE := 104
const HILL := 13           ## 丘の上の、一番上の岩の行
const DAY := Color(0.97, 0.95, 0.98)

var life: Life


func setup_life(now: Life, effects: Effects, camera: FollowCamera) -> void:
	life = now
	glow = 0.0
	setup(Locker.new(), 0, effects, camera)


func make_map() -> Maze:
	var m := Maze.blank(WIDE, HEIGHT)
	m.rooms.append({ type = "街", x = 2, y = 2, w = WIDE - 4, h = GROUND - 2 })
	m.box(2, 2, WIDE - 3, GROUND - 1, Maze.Tile.EMPTY, 0)
	m.box(84, 15, WIDE - 3, 15, Maze.Tile.ROCK, 0) # 丘
	m.box(86, 14, WIDE - 3, 14, Maze.Tile.ROCK, 0)
	m.box(88, 13, WIDE - 3, 13, Maze.Tile.ROCK, 0)
	return m


func start_at() -> Vector2:
	return Vector2(48.5, 15.5)


func make_back() -> Node2D:
	var back := VillageBack.new()
	back.village = self
	return back


func places() -> Array:
	var open := life.open_endings()
	var out := [
		{ key = &"home", from = 5.0, to = 11.0, at = Vector2(8, 9.4), text = "自分の家" },
		{ key = &"baker", from = 15.0, to = 22.0, at = Vector2(18.5, 9.4), text = "パン屋" },
		{ key = &"shop", from = 26.0, to = 32.0, at = Vector2(29, 9.4), text = "道具屋" },
		{ key = &"gardener", from = 36.0, to = 43.0, at = Vector2(39.5, 9.8), text = "庭師" },
		{ key = &"band", from = 63.0, to = 69.0, at = Vector2(66, 9.4), text = "楽隊" },
		{ key = &"casino", from = 73.0, to = 81.0, at = Vector2(77, 8.6), text = "カジノ" },
		{ key = &"house", from = 91.0, to = 100.0, at = Vector2(95.5, 5.6), text = "丘の屋敷" },
	]
	if &"giving" in open: # 助けた3人が、広場でお祭りを準備している
		out[3] = { key = &"festival", from = 36.0, to = 43.0, at = Vector2(39.5, 9.8), text = "お祭りに行く" }
	if &"growth" in open:
		out.append({ key = &"podium", from = 45.0, to = 47.6, at = Vector2(46.3, 10.4), text = "表彰台に上がる" })
	if not life.is_season_over():
		out.append({ key = &"gate", from = 52.0, to = 59.0, at = Vector2(55.5, 7.6), text = "大会に出る　あと%d回" % (Life.CONTESTS - life.contests) })
	return out


## 空と建物が広く入る高さ
func _camera_spot() -> Vector2:
	return Vector2(me.x, GROUND - 5.4) * Maze.PIXELS


func _draw_board() -> void:
	var font := ThemeDB.fallback_font
	FolkArt.purse(_board, Vector2(40, 38), 40.0)
	_board.draw_string_outline(font, Vector2(68, 49), str(life.money), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 7, Color(0, 0, 0, 0.8))
	_board.draw_string(font, Vector2(68, 49), str(life.money), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.WHITE)
	if life.debt > 0:
		_board.draw_string_outline(font, Vector2(24, 86), "借金 %d" % life.debt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, Color(0, 0, 0, 0.8))
		_board.draw_string(font, Vector2(24, 86), "借金 %d" % life.debt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("ff9a76"))
