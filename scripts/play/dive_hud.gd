class_name DiveHud
extends ExploreHud
## 実際に潜っている間の画面表示。見た目は ExploreHud のまま、地図とイベントの絵を本物の試合（DiveRun）から描く。
## 足したのは、武器やスキルの玉の絵、とりかえる案内、けがをした相手の体力、復活の暗転。

var run: DiveRun
var rule := &""              ## 試合中のルール。探索中は空
var next_rule := &""         ## 探索のあとに来る試合。残り時間の下に、小さく出す
var looks: Array = []
var marks: Array = []        ## 玉の絵 [{ icon, big, tint, at, up: 拾うと強化になる }]
var bars: Array = []         ## 体力 [{ at, part, wide }]
var swap := {}               ## { at, new, rows: [[ボタン, 今の絵]] }
var arrows_most := 0         ## 弓だけ。続けて撃てる矢の数
var arrows := 0
var reload := 0.0            ## 撃ち切ってから戻るまで。1→0
var dark := 0.0
var shout := ""
var shout_age := -1.0


func _draw() -> void:
	draw_set_transform(Vector2.ZERO)
	for one: Dictionary in marks:
		_disc(one.at, 25, Color(one.tint).darkened(0.35))
		_disc(one.at, 21, Color(one.tint))
		SkillIcon.draw(self, one.icon, one.at, 27.0 * one.big, Color.WHITE)
		if one.up:
			var top: Vector2 = one.at + Vector2(0, -38 + sin(clock * 6.0) * 3.0)
			draw_colored_polygon(PackedVector2Array([top + Vector2(-11, 6), top + Vector2(0, -9), top + Vector2(11, 6)]), GOLD)
	for one: Dictionary in bars:
		var w: float = one.wide
		_paper(Rect2(one.at - Vector2(w / 2.0 + 3, 6), Vector2(w + 6, 12)), DARK, 6)
		if one.part > 0.0:
			_paper(Rect2(one.at - Vector2(w / 2.0, 3.5), Vector2(maxf(7.0, w * one.part), 7)), Color("ff8a5c"), 3)
	if not swap.is_empty():
		_draw_swap()
	super()
	draw_set_transform(Vector2.ZERO)
	Shout.draw(self, shout, Vector2(640, 215), 122, shout_age, 1.35, Color("ffd23f") if shout == "はじめ！" else Color("ff8a5c"))
	if dark > 0.0:
		draw_rect(Rect2(-800, -100, 2900, 1000), Color(Color("150f2b"), dark))


## 足もとの玉と、今持っている物。ボタンを押すと入れかわる
func _draw_swap() -> void:
	var rows: Array = swap.rows
	var at: Vector2 = swap.at
	var wide := 116.0 * rows.size() + 16.0
	at = Vector2(clampf(at.x, wide / 2.0 + 20, 1260 - wide / 2.0), clampf(at.y, 130, 560))
	var box := Rect2(at - Vector2(wide / 2.0, 62), Vector2(wide, 62))
	_paper(Rect2(box.position + Vector2(2, 5), box.size), Color(0.2, 0.1, 0.2, 0.25), 24)
	_paper(box, PAPER, 24)
	for i in rows.size():
		var x := box.position.x + 66.0 + 116.0 * i
		_badge(Vector2(x - 38, box.get_center().y), rows[i][0])
		SkillIcon.draw(self, rows[i][1], Vector2(x - 6, box.get_center().y), 28, Color("b8a8a0"))
		draw_colored_polygon(PackedVector2Array([Vector2(x + 11, box.get_center().y - 6), Vector2(x + 20, box.get_center().y), Vector2(x + 11, box.get_center().y + 6)]), RED)
		SkillIcon.draw(self, swap.new, Vector2(x + 36, box.get_center().y), 30, INK)


# ---- 地図 ----

func _draw_map() -> void:
	var u := 1.0 - pow(1.0 - map, 3.0)
	var maze := run.world
	var s := minf(740.0 / maze.width, 530.0 / maze.height)
	var whole := Vector2(maze.width, maze.height) * s
	var box := Rect2(Vector2(640, 372) - (whole / 2.0 + Vector2(18, 18)) * u, (whole + Vector2(36, 36)) * u)
	_paper(Rect2(box.position + Vector2(6, 10), box.size), Color(0.1, 0.05, 0.15, 0.35 * u), 26)
	_paper(box, Color("f7e8c8"), 26, Color("c99a62"), 5)
	if u < 0.9:
		return
	var from := Vector2(640, 372) - whole / 2.0
	for i in maze.rooms.size():
		var r := maze.rooms[i]
		var at := Rect2(from + Vector2(r.x, r.y) * s, Vector2(r.w, r.h) * s).grow(-1.0)
		if run.me.visited.has(i):
			_paper(at, Color("cfa9d8"), 5, Color("8d5fa8"), 2)
		elif not (i in maze.secrets or i in maze.pockets): # まだ行っていない部屋は、うっすら。隠れた部屋は出さない
			_paper(at, Color(0.75, 0.62, 0.45, 0.22), 5, Color(0.6, 0.45, 0.3, 0.32), 1)
	for p in maze.passages: # 行った部屋から出ている道。細い抜け道は、両側に行ってから
		var known := int(run.me.visited.has(p.a)) + int(run.me.visited.has(p.b))
		if known > (1 if maze.crawl[p.cells[0]] == 1 else 0):
			for c: int in p.cells:
				draw_rect(Rect2(from + Vector2(c % maze.width, c / maze.width) * s - Vector2(1, 1), Vector2(s, s) + Vector2(2, 2)), Color("8d5fa8"))
	if rule != &"": # 旗取り。旗と、全員の居場所
		_draw_racers(from, s)
		return
	for t in run.treasures: # 見た宝はその場所、まだの宝は「この辺り」
		if run.knows(run.me, t):
			var at := from + Vector2(t.x, t.y) * s
			_disc(at, 15, Color(1.0, 0.8, 0.2, 0.5))
			_cup(at, 25)
		elif t.at == Hunt.At.FLOOR:
			var at: Vector2 = from + t.hint * s
			_disc(at, Hunt.HINT * s, Color(1.0, 0.8, 0.2, 0.25))
			draw_arc(at, Hunt.HINT * s, 0, TAU, 40, Color("e8a52c"), 3, true)
			TreasureIcon.draw(self, at + Vector2(-8, 0), 26, Color("e8a52c"))
			draw_string(Shout.FONT, at + Vector2(7, 10), "？", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, INK)
	if not event.is_empty():
		var at: Vector2 = from + (event.spot as Vector2) * s
		_disc(at, 20 + 3 * sin(clock * 8.0), GOLD)
		_disc(at, 17, Color("5b3f8c"))
		_cup(at + Vector2(0, -2), 20)
	for i in run.me.perks.size(): # 持っているパッシブは、地図の下の端に
		var at := Vector2(640 + (i - (run.me.perks.size() - 1) / 2.0) * 58, box.end.y - 4)
		_disc(at, 25, Color("c99a62"))
		_disc(at, 22, Color(Perks.TABLE[run.me.perks[i]].color).darkened(0.25))
		PerkIcon.draw(self, run.me.perks[i], at, 32)
	for i in run.players.size(): # 宝を3つ以上持つ人は、居場所が見える
		var b := run.players[i]
		if b.hp <= 0.0 or b != run.me and b.treasures < Hunt.SHOWN_FROM and not Hunter._is_marked(run, b):
			continue
		var at := from + b.pos * s
		if b == run.me:
			_disc(at, 21 + 4 * sin(clock * 6.0), Color(1, 1, 1, 0.55))
		_disc(at, 17, PAPER if b == run.me else DARK)
		face(self, at + Vector2(0, 3), 10.5, looks[i], false)


func _draw_racers(from: Vector2, s: float) -> void:
	if not run.flag.is_empty():
		var at := from + Vector2(run.flag.x, run.flag.y) * s
		_disc(at, 24 + 4 * sin(clock * 8.0), Color(0.3, 0.7, 1.0, 0.4))
		ContestIcon.flag(self, at, 34, Color("3f9ae0"), clock * 6.0)
	for i in run.players.size():
		var b := run.players[i]
		if b.hp > 0.0:
			var at := from + b.pos * s
			_disc(at, 17, PAPER if b == run.me else DARK)
			face(self, at + Vector2(0, 3), 10.5, looks[i], false)


## 弓の残りの矢。撃ち切ると、赤くなって、戻るまで左から満ちていく
func _draw_skills() -> void:
	super()
	if arrows_most <= 0:
		return
	var gap := 13.0
	var wide := gap * arrows_most + 14.0
	var box := Rect2(minf(ARM_AT.x - wide / 2.0, 1054.0 - wide), ARM_AT.y - 66, wide, 28) # 右のスキルの丸に隠れない所
	_paper(box, DARK, 14)
	for i in arrows_most:
		var at := Vector2(box.position.x + 7.0 + gap * (i + 0.5), box.get_center().y)
		var on := i < arrows
		var tint := GOLD if on else Color(1, 1, 1, 0.2)
		if reload > 0.0:
			tint = Color("ff8a5c") if (i + 0.5) / arrows_most < 1.0 - reload else Color(1, 1, 1, 0.2)
		_paper(Rect2(at - Vector2(2, 5), Vector2(4, 14)), tint, 2)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-5, -4), at + Vector2(0, -11), at + Vector2(5, -4)]), tint)


func _draw_time() -> void:
	super()
	if next_rule == &"" or left <= 30.0:
		return
	var at := Vector2(1206, 100)
	_disc(at, 23, DARK)
	_disc(at, 19, Color(Contest.RULES[next_rule].color))
	ContestIcon.draw(self, next_rule, at, 23, Color.WHITE)
