class_name RewardBoard
extends Control
## 結果画面の右側。試合でしたことを1つずつ数えながら、宝石が増えていく。最後に、はまったかけらを見せる。

signal sounded(sound: StringName)

const STEP := 0.28

var report := {}
var shown := 0
var _wait := 0.6
var _total := 0.0


func setup(what: Dictionary) -> void:
	report = what
	custom_minimum_size = Vector2(430, 74 + report.lines.size() * 32 + report.deeds.size() * 26)


func skip() -> void:
	shown = report.lines.size()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_wait -= delta
	if shown < report.lines.size() and _wait <= 0.0:
		var line: Dictionary = report.lines[shown]
		shown += 1
		_wait = 0.8 if line.has("deed") else STEP
		sounded.emit(&"shard" if line.has("deed") else &"coin")
	var goal := 0
	for i in shown:
		goal += report.lines[i].gems
	_total = move_toward(_total, goal, delta * 90.0)
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.16, 0.17, 0.9))
	GemIcon.draw(self, Vector2(30, 32), 30.0)
	draw_string(font, Vector2(56, 44), "+%d" % roundi(_total), HORIZONTAL_ALIGNMENT_LEFT, -1, 32, GemIcon.COLOR.lightened(0.4))
	var y := 84.0
	for i in shown:
		var line: Dictionary = report.lines[i]
		if line.has("deed"):
			draw_rect(Rect2(10, y - 22, size.x - 20, 54), Color(Screen.GOLD, 0.18))
			draw_string(font, Vector2(20, y), "壁画のかけらが見つかった", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Screen.GOLD)
			draw_string(font, Vector2(20, y + 23), line.name, HORIZONTAL_ALIGNMENT_LEFT, size.x - 90, 15, Color.WHITE)
		else:
			draw_string(font, Vector2(20, y), line.name + ("　%d" % line.count if line.count > 0 else ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
		draw_string(font, Vector2(size.x - 80, y), "+%d" % line.gems, HORIZONTAL_ALIGNMENT_RIGHT, 60, 18, GemIcon.COLOR.lightened(0.3))
		y += 58.0 if line.has("deed") else 32.0
