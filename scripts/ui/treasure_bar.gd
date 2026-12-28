class_name TreasureBar
extends Control
## 画面の上の、宝の様子（モードB）。金=まだ残っている、輪郭だけ=これから現れる、人の色=その人が持っている。
## 数が変わった人の杯は跳ねる。自分が取った宝は、取った場所からここへ飛んでくる。

const SIZE := 24.0
const GAP := 6.0
const FLY := 0.75   ## 飛んでくる秒数
const POP := 0.5

var game: Match

var _had := {}      ## 人の番号 → 前に見た数
var _pop := {}      ## 人の番号 → 跳ねる残り秒
var _from := Vector2.ZERO
var _flying := INF


func setup(match_game: Match) -> void:
	game = match_game
	_had.clear()
	_pop.clear()
	_flying = INF


func fly(from: Vector2) -> void:
	_from = from
	_flying = 0.0


func _process(delta: float) -> void:
	var step := delta / maxf(0.05, Engine.time_scale)
	_flying += step
	for id: int in _pop:
		_pop[id] = maxf(0.0, _pop[id] - step)
	queue_redraw()


func _draw() -> void:
	var hunt := game as Hunt
	if hunt == null or game.phase != Match.Phase.EXPLORE:
		return
	var list := [] # [色, 跳ねる大きさ, 自分の最後の1個か]
	for b in hunt.players: # 持っている人ごとに並べると、誰が何個か数えやすい
		if _had.get(b.id, 0) != b.treasures:
			_had[b.id] = b.treasures
			_pop[b.id] = POP + (FLY if b == game.me and _flying < FLY else 0.0)
		var left: float = _pop.get(b.id, 0.0)
		var grow := 1.0 + 0.8 * sin(minf(1.0, left / POP) * PI) if left < POP else 1.0
		for i in b.treasures:
			list.append([FighterView.COLORS[b.id][1], grow, b == game.me and i == b.treasures - 1])
	for t in hunt.treasures:
		if t.at in [Hunt.At.FLOOR, Hunt.At.KING]:
			list.append([TreasureIcon.GOLD, 1.0, false])
	var x := (size.x - (SIZE + GAP) * hunt.total() + GAP) / 2.0
	draw_rect(Rect2(x - 12, 48, (SIZE + GAP) * hunt.total() + 18, SIZE + 12), Color(0.03, 0.07, 0.08, 0.7))
	for i in hunt.total():
		var at := Vector2(x + SIZE / 2.0 + i * (SIZE + GAP), 54 + SIZE / 2.0)
		if i >= list.size():
			TreasureIcon.draw(self, at, SIZE, Color("6f8683"), true)
		elif list[i][2] and _flying < FLY:
			TreasureIcon.draw(self, at, SIZE, Color("6f8683"), true)
			var part := ease(_flying / FLY, -2.2)
			TreasureIcon.draw(self, _from.lerp(at, part), lerpf(64.0, SIZE, part))
		else:
			TreasureIcon.draw(self, at, SIZE * list[i][1], list[i][0])
