class_name TreasureBar
extends Control
## 画面の上の、宝10個の様子（モードB）。金=まだ残っている、輪郭だけ=これから現れる、人の色=その人が持っている。

const SIZE := 24.0
const GAP := 6.0

var game: Match


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var hunt := game as Hunt
	if hunt == null or game.phase != Match.Phase.EXPLORE:
		return
	var list := []
	for b in hunt.players: # 持っている人ごとに並べると、誰が何個か数えやすい
		for i in b.treasures:
			list.append(FighterView.COLORS[b.id][1])
	for t in hunt.treasures:
		if t.at in [Hunt.At.FLOOR, Hunt.At.KING]:
			list.append(TreasureIcon.GOLD)
	var there := list.size()
	var x := (size.x - (SIZE + GAP) * Hunt.TOTAL + GAP) / 2.0
	draw_rect(Rect2(x - 12, 48, (SIZE + GAP) * Hunt.TOTAL + 18, SIZE + 12), Color(0.03, 0.07, 0.08, 0.7))
	for i in Hunt.TOTAL:
		var at := Vector2(x + SIZE / 2.0 + i * (SIZE + GAP), 54 + SIZE / 2.0)
		if i < there:
			TreasureIcon.draw(self, at, SIZE, list[i])
		else:
			TreasureIcon.draw(self, at, SIZE, Color("6f8683"), true)
