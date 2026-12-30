class_name ArenaHud
extends DiveHud
## 合間の試合の画面表示。上の4人の欄だけを、試合のルールに合わせて替える。
## 乱闘=体力（倒れた人は暗くなる） 王冠=持っていた秒 旗取り=取った本数

var rule := &"brawl"
var intro := -1.0            ## ルールの絵と一言が出てからの秒。負なら出さない


func _draw_people() -> void:
	const WIDE := 142.0
	for i in people.size():
		var one: Dictionary = people[i]
		var x: float = 704 + (i - (people.size() - 1) / 2.0) * (WIDE + 10)
		var out: bool = one.get("out", false)
		var box := Rect2(x - WIDE / 2.0, 14, WIDE, 54).grow(4.0 * one.get("pop", 0.0))
		_paper(box, Color(PAPER, 0.55) if out else PAPER if one.me else DARK, 27, RED if one.me else Color.TRANSPARENT, 4 if one.me else 0)
		face(self, Vector2(x - 46, 46), 16, one.look, out)
		if rule == &"brawl":
			var bar := Rect2(x - 20, 34, 80, 16)
			_paper(bar.grow(3), Color(INK, 0.85), 11)
			if one.hp > 0.0:
				_paper(Rect2(bar.position, Vector2(maxf(16.0, 80.0 * one.hp), 16)), LEAF if one.hp > 0.5 else Color("ffb648") if one.hp > 0.25 else Color("ff6a55"), 8)
		else:
			var at := Vector2(x - 2, 41)
			if rule == &"crown":
				ContestIcon.crown(self, at, 30.0, GOLD if one.lead else Color("c9a24a"))
			else:
				ContestIcon.flag(self, at + Vector2(3, 0), 34.0, Color("7fd0ff"), clock * 3.0)
			_num(str(one.count), at + Vector2(40, 1), 32)
		if one.get("lead", false):
			_num("1", Vector2(box.position.x + 4, 18), 24, GOLD)


func _draw_bag() -> void:
	pass


func _draw() -> void:
	super()
	if intro >= 0.0 and intro < 1.7:
		var fade := smoothstep(0.0, 0.15, intro) * (1.0 - smoothstep(1.45, 1.7, intro))
		var grow := 1.0 + 0.5 * exp(-intro * 10.0) * cos(intro * 18.0)
		draw_rect(Rect2(-800, 0, 2900, 720), Color(0.13, 0.08, 0.2, 0.42 * fade))
		var tint: Color = Contest.RULES[rule].color
		_disc(Vector2(640, 268), 112 * grow, Color("fff3d8", fade))
		_disc(Vector2(640, 268), 100 * grow, Color(tint, fade))
		ContestIcon.draw(self, rule, Vector2(640, 268), 118 * grow, Color(1, 1, 1, fade))
		Shout.draw(self, { &"brawl": "最後まで残れ！", &"crown": "王冠を守れ！", &"flags": "旗をとれ！" }[rule], Vector2(640, 452), 92, intro - 0.12, 1.55, Color("ffd23f"))
