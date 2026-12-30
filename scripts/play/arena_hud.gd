class_name ArenaHud
extends DiveHud
## 潜っている間の画面表示の全部。探索中は DiveHud のまま。
## 試合中は、上の4人の欄をルールに合わせて替える。試合の結果と、合間の買い物の紙もここで描く。
## 乱闘=体力（倒れた人は暗くなる） 王冠=持っていた秒 旗取り=取った本数

var intro := -1.0            ## ルールの絵と一言が出てからの秒。負なら出さない
var result: Array = []       ## 結果 [{ look, me, prize }]。1位から
var result_age := -1.0
var shop := 0.0              ## 買い物の紙の出方 0〜1
var shop_left := 0.0
var cursor := 0              ## 0〜2=パッシブ 3=買わない
var bought := -1
var bought_age := 0.0


func _draw_people() -> void:
	if rule == &"":
		super()
		return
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
	if rule == &"":
		super()


## 旗取りでは、旗の方向をさす
func _draw_event() -> void:
	if rule != &"flags":
		super()
		return
	if event.is_empty() or rise < 1.0:
		return
	var at: Vector2 = event.at
	if Rect2(110, 150, 1060, 420).has_point(at):
		return
	var spot := Vector2(clampf(at.x, 74, 1206), clampf(at.y, 190, 455))
	var way := (at - spot).angle()
	var r := 36.0 + 3.0 * sin(clock * 8.0)
	draw_colored_polygon(PackedVector2Array([spot + Vector2.from_angle(way) * (r + 24), spot + Vector2.from_angle(way + 0.62) * (r + 1), spot + Vector2.from_angle(way - 0.62) * (r + 1)]), Color("7fd0ff"))
	_disc(spot, r + 5, Color("7fd0ff"))
	_disc(spot, r, Color("2f5f8c"))
	ContestIcon.flag(self, spot + Vector2(5, 0), 44, Color("bfe9ff"), clock * 6.0)


func _draw() -> void:
	super()
	if result_age >= 0.0:
		_draw_result()
	if shop > 0.0:
		_draw_shop()
	if intro >= 0.0 and intro < 1.7:
		var fade := smoothstep(0.0, 0.15, intro) * (1.0 - smoothstep(1.45, 1.7, intro))
		var grow := 1.0 + 0.5 * exp(-intro * 10.0) * cos(intro * 18.0)
		draw_rect(Rect2(-800, 0, 2900, 720), Color(0.13, 0.08, 0.2, 0.42 * fade))
		var tint: Color = Contest.RULES[rule].color
		_disc(Vector2(640, 268), 112 * grow, Color("fff3d8", fade))
		_disc(Vector2(640, 268), 100 * grow, Color(tint, fade))
		ContestIcon.draw(self, rule, Vector2(640, 268), 118 * grow, Color(1, 1, 1, fade))
		Shout.draw(self, { &"brawl": "最後まで残れ！", &"crown": "王冠を守れ！", &"flags": "旗をとれ！" }[rule], Vector2(640, 452), 92, intro - 0.12, 1.55, Color("ffd23f"))


## 試合の結果。1位から順に、賞金を出す
func _draw_result() -> void:
	for i in result.size():
		var one: Dictionary = result[i]
		var t := result_age - 0.18 * (result.size() - 1 - i) # 下の順位から出てくる
		if t < 0.0:
			continue
		var pop := 1.0 + 0.25 * exp(-t * 9.0) * cos(t * 16.0)
		var wide := (430.0 if i == 0 else 360.0) * pop
		var tall := 84.0 if i == 0 else 62.0
		var at := Vector2(640, [232, 324, 398, 472][i])
		_paper(Rect2(at - Vector2(wide / 2.0 - 3, tall / 2.0 - 6), Vector2(wide, tall)), Color(0.15, 0.08, 0.2, 0.4), tall / 2.0)
		_paper(Rect2(at - Vector2(wide / 2.0, tall / 2.0), Vector2(wide, tall)), PAPER, tall / 2.0, GOLD if i == 0 else RED if one.me else Color("d9c4a6"), 6 if i == 0 else 4 if one.me else 2)
		_num(str(i + 1), at + Vector2(-wide / 2.0 + 44, 2), 46 if i == 0 else 32, GOLD if i == 0 else Color.WHITE)
		face(self, at + Vector2(-wide / 2.0 + 112, 6), 25 if i == 0 else 18, one.look, false)
		_coin(at + Vector2(48, 0), 18 if i == 0 else 13)
		_num("+%d" % int(one.prize * smoothstep(0.2, 0.7, t)), at + Vector2(116, 1), 44 if i == 0 else 30, GOLD)


# ---- 合間の買い物 ----

func _lines(text: String, big: int, wide: float) -> PackedStringArray:
	var out := PackedStringArray([""])
	for c in text:
		if _font.get_string_size(out[-1] + c, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x > wide and not c in "、。":
			out.append("")
		out[-1] += c
	return out


func _text(what: String, at: Vector2, big: int, color: Color, middle := true) -> float:
	var wide := _font.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	draw_string(_font, at + Vector2(-wide / 2.0 if middle else 0.0, big * 0.36), what, HORIZONTAL_ALIGNMENT_LEFT, -1, big, color)
	return wide


func _draw_shop() -> void:
	var u := 1.0 - pow(1.0 - shop, 3.0)
	draw_rect(Rect2(-800, -100, 2900, 1000), Color(0.13, 0.08, 0.2, 0.62 * u))
	draw_set_transform(Vector2(0, 700 * (1.0 - u)))
	var b := run.me
	# つぎの試合。これを見て選ぶ
	var next: Dictionary = Contest.RULES[next_rule]
	_paper(Rect2(362, 44, 556, 84), PAPER, 42)
	_disc(Vector2(408, 86), 34, Color(next.color))
	ContestIcon.draw(self, next_rule, Vector2(408, 86), 42, Color.WHITE)
	_text("つぎの試合は、" + next.name, Vector2(464, 72), 25, INK, false)
	_text(next.tip, Vector2(464, 106), 20, Color("a08a80"), false)
	var clock_at := Vector2(1000, 86)
	_disc(clock_at, 38, DARK)
	_pie(clock_at, 34, clampf(shop_left / PlayMaze.SHOP_TIME, 0.0, 1.0), Color("ff8a5c") if shop_left < 5.0 else LEAF)
	_num(str(ceili(shop_left)), clock_at + Vector2(0, 2), 34)
	var price: int = Vendor.price(b) if bought < 0 else Vendor.PRICES[b.perks.size() - 1]
	for i in 3:
		var perk: StringName = b.offers[i] if bought != i else b.perks[-1]
		var info: Dictionary = Perks.TABLE[perk]
		var on := cursor == i
		var mid := Vector2(640 + (i - 1) * 322, 352)
		var lift := 14.0 if on else 0.0
		if bought >= 0:
			lift = 26.0 * exp(-bought_age * 4.0) + 14.0 if bought == i else 0.0
		var fade := 1.0 if bought < 0 or bought == i else 0.35
		var box := Rect2(mid - Vector2(148, 176 + lift), Vector2(296, 352))
		_paper(Rect2(box.position + Vector2(4, 9 + lift), box.size), Color(0.1, 0.05, 0.15, 0.4 * fade), 30)
		_paper(box, Color(PAPER, fade), 30, Color(RED if on else Color("d9c4a6"), fade), 7 if on else 3)
		var top := box.position + Vector2(148, 0)
		_disc(top + Vector2(0, 88), 62, Color(Color(info.color), fade))
		_disc(top + Vector2(0, 88), 54, Color(Color(info.color).darkened(0.32), fade))
		PerkIcon.draw(self, perk, top + Vector2(0, 88), 76, fade)
		_text(info.name, top + Vector2(0, 178), 29, Color(INK, fade))
		var rows := _lines(info.text, 21, 246)
		for k in rows.size():
			_text(rows[k], top + Vector2(0, 216 + 27 * k), 21, Color(INK, 0.85 * fade))
		if bought != i:
			var can: bool = b.coins >= price or bought >= 0
			_coin(top + Vector2(-28, 316), 14)
			_text(str(price), top + Vector2(14, 316), 28, Color(INK if can else RED, fade))
		if bought < 0 and (perk in Vendor.FOR_RULE[next_rule] or Perks.fits(b, perk) > 0): # つぎの試合か、今の持ち物に合う印
			var at := box.position + Vector2(258, 38)
			_spark(at, 30 + 3 * sin(clock * 5.0), GOLD, PI / 4.0)
			_spark(at, 24, GOLD)
	var skip := Vector2(640, 594)
	var on_skip := cursor == 3
	_paper(Rect2(skip - Vector2(150, 32), Vector2(300, 64)), RED if on_skip else PAPER, 28, Color("fff3d8"), 5 if on_skip else 0)
	_text("買わずに進む", skip, 26, Color.WHITE if on_skip else INK)
	_paper(Rect2(56, 562, 176, 64), PAPER, 32)
	_coin(Vector2(98, 594), 19)
	_text(str(b.coins), Vector2(166, 594), 34, INK)
	_badge(Vector2(640, 654), Buttons.label(&"jump"))
	draw_set_transform(Vector2.ZERO)
