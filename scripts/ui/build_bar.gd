class_name BuildBar
extends Control
## 画面の右下の、パッシブ（モードB）。上が持っているもの、下が今の3択と引き直し。予約したものが明るく大きくなる。
## 効果は読まないと選べないので、選び替えた直後と、地図を開いている間だけ文字で出す。

const SIZE := 44.0
const GAP := 8.0
const LIST_TALL := 104.0
const TELL := 200   ## 選び替えてから、説明を出しているコマ

var game: Match
var detailed := false


func setup(match_game: Match) -> void:
	game = match_game


func _process(_delta: float) -> void:
	queue_redraw()


## 下の真ん中に出す説明
func hint() -> String:
	var hunt := game as Hunt
	var me := game.me
	if hunt == null or game.phase != Match.Phase.EXPLORE:
		return ""
	if not me.offers.is_empty() and me.want >= 0 and me.want_age < TELL:
		if me.want == 3:
			return "引き直し　コイン%d\n自販機に触れると、3つとも入れ替わる" % Vendor.REROLL
		var perk: Dictionary = Perks.TABLE[me.offers[me.want]]
		var how := "もらえる" if me.free_picks > 0 else "予約した。コイン%dで、自販機に触れると買える" % Vendor.price(me)
		return "%s　%s\n%s" % [perk.name, perk.text, how]
	if me.free_picks > 0 and me.want < 0:
		return "[ %s ] パッシブを1つ選んでもらう" % Buttons.label(&"throw1")
	for m in hunt.machines:
		if m.closed <= 0 and me.is_near(Vector2(m.x, m.y), 2.5) and not me.offers.is_empty():
			if me.want < 0:
				return "[ %s ] 買うパッシブを選ぶ" % Buttons.label(&"throw1")
			if me.coins < Vendor.price(me) and me.want < 3:
				return "コインが足りない　%d / %d" % [me.coins, Vendor.price(me)]
	return ""


func _draw() -> void:
	if not game is Hunt:
		return
	var me := game.me
	var font := ThemeDB.fallback_font
	var right := size.x - 22.0
	var y := size.y - 74.0
	for i in Vendor.LIMIT: # 持っているもの
		var at := Vector2(right - SIZE / 2.0 - (Vendor.LIMIT - 1 - i) * (SIZE + GAP), y - 58.0)
		var has := i < me.perks.size()
		draw_circle(at, SIZE * 0.46, Color(0.04, 0.08, 0.1, 0.8 if has else 0.45))
		if has:
			PerkIcon.draw(self, me.perks[i], at, 27.0)
			draw_arc(at, SIZE * 0.46, 0, TAU, 28, Perks.TABLE[me.perks[i]].color, 2.0)
		else:
			draw_arc(at, SIZE * 0.46, 0, TAU, 28, Color(1, 1, 1, 0.18), 1.5)
	if detailed:
		_draw_list(font, me)
	if game.phase != Match.Phase.EXPLORE or me.offers.is_empty():
		return
	var free := me.free_picks > 0
	var count := 3 if free else 4
	for i in count:
		var chosen := i == me.want
		var at := Vector2(right - SIZE / 2.0 - (count - 1 - i) * (SIZE + GAP), y)
		var box := Rect2(at - Vector2.ONE * SIZE / 2.0, Vector2.ONE * SIZE)
		if chosen:
			box = box.grow(4.0)
		draw_rect(box, Color(0.04, 0.09, 0.1, 0.88))
		var line := Color("ffd84a") if chosen else Color(1, 1, 1, 0.22)
		if free and me.want < 0:
			line = Color(1.0, 0.85, 0.3, 0.5 + 0.5 * sin(game.frame * 0.15))
		draw_rect(box, line, false, 3.0 if chosen else 1.5)
		if i == 3:
			PerkIcon.draw_reroll(self, at, 26.0, Color(0.8, 0.9, 0.9, 1.0 if chosen else 0.55))
			continue
		PerkIcon.draw(self, me.offers[i], at, 32.0 if chosen else 27.0, 1.0 if chosen or free or me.want < 0 else 0.55)
		for n in mini(3, Perks.fits(me, me.offers[i])): # 今のビルドと噛み合う数だけ、点が灯る
			draw_circle(box.position + Vector2(8 + n * 8, SIZE - 1), 2.6, Color("8fff9a"))
	var price := "FREE" if free else "%d / %d" % [me.coins, Vendor.REROLL if me.want == 3 else Vendor.price(me)]
	var enough := free or me.coins >= (Vendor.REROLL if me.want == 3 else Vendor.price(me))
	var foot := Vector2(right - 4 * (SIZE + GAP) + GAP, y + 43.0)
	draw_circle(foot + Vector2(8, -5), 7.0, Color("f7cf6a"))
	draw_circle(foot + Vector2(8, -5), 4.0, Color("b8842a"))
	_text(font, foot + Vector2(20, 0), price, Color("ffe27a") if enough else Color("b9c4c0"), 17)
	_text(font, Vector2(right - 34, y + 43.0), Buttons.label(&"throw1"), Color(0.85, 0.92, 0.9), 13)


## 地図を開いている間は、3つの効果を全部読める
func _draw_list(font: Font, me: Fighter) -> void:
	var box := Rect2(size.x / 2.0 - 330, size.y - LIST_TALL, 660, 94)
	draw_rect(box, Color(0.03, 0.07, 0.08, 0.94))
	if not me.aims.is_empty(): # スペシャルの行き先を選んでいる
		var text := "← → 行き先を選ぶ　　[ %s ] 発動　　[ %s ] やめる" % [Buttons.label(&"throw2"), Buttons.label(&"jump")]
		_text(font, box.position + Vector2(60, 54), text, Color("ffe27a"), 20)
		return
	for i in me.offers.size():
		var perk: Dictionary = Perks.TABLE[me.offers[i]]
		var at := box.position + Vector2(24, 20 + i * 27)
		PerkIcon.draw(self, me.offers[i], at, 22.0)
		_text(font, at + Vector2(20, 6), "%s　%s" % [perk.name, perk.text], Color("ffe27a") if i == me.want else Color.WHITE, 16)


func _text(font: Font, at: Vector2, text: String, color: Color, font_size: int) -> void:
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, Color(0, 0, 0, 0.8))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
