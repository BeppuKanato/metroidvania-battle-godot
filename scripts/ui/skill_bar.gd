class_name SkillBar
extends Control
## 画面の下の、体力・通貨・技の枠。

const BOX := 58.0
const GAP := 8.0

var game: Match


func _draw() -> void:
	if game == null:
		return
	var me := game.me
	var font := ThemeDB.fallback_font
	var hunt := game as Hunt
	var count := 1 + Hunt.SKILL_SLOTS if hunt else Skills.HANDS.size()
	var width := (count + 2) * (BOX + GAP) + 14.0
	var x := (size.x - width) / 2.0
	var y := size.y - BOX - 30.0
	# 体力
	var health := Rect2(x, y - 22, width - GAP, 12)
	draw_rect(health.grow(2), Color(0, 0, 0, 0.6))
	var part := me.hp / me.max_hp
	draw_rect(Rect2(health.position, Vector2(health.size.x * part, health.size.y)), Color("8fdc7a") if part > 0.35 else Color("ff8a5c"))
	var coins := "通貨 %d" % me.coins if not hunt else ""
	draw_string_outline(font, Vector2(x + width + 6, y + 34), coins, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 5, Color(0, 0, 0, 0.8))
	draw_string(font, Vector2(x + width + 6, y + 34), coins, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("f7cf6a"))
	if me.gift != &"": # 特別なアイテム
		var gift: Dictionary = Happening.GIFTS[me.gift]
		var box := Rect2(x + width + 100, y, BOX, BOX) if hunt == null else Rect2(x - 96, y, BOX, BOX)
		draw_rect(box, Color(0.04, 0.09, 0.1, 0.85))
		draw_rect(box, gift.color, false, 3.0)
		GiftIcon.draw(self, me.gift, box.get_center(), 34.0)
		var note := "自動で復活" if me.gift == &"double" else Buttons.label(&"gift") if game.phase == Match.Phase.BRAWL else ("試合で使える" if hunt else "乱闘で使える")
		draw_string_outline(font, box.position + Vector2(-30, BOX + 16), note, HORIZONTAL_ALIGNMENT_CENTER, BOX + 60, 13, 4, Color(0, 0, 0, 0.8))
		draw_string(font, box.position + Vector2(-30, BOX + 16), note, HORIZONTAL_ALIGNMENT_CENTER, BOX + 60, 13, gift.color)
	var line := 0
	for stat: String in game.shard_names(): # 拾ったかけら
		if me.shards[stat] > 0:
			var text := str(me.shards[stat])
			var at := Vector2(x - 52, y - 12 + line * 21)
			StatIcon.draw(self, stat, at, 16.0, ItemsView.SHARD_COLORS[stat])
			draw_string_outline(font, at + Vector2(14, 6), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color(0, 0, 0, 0.8))
			draw_string(font, at + Vector2(14, 6), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ItemsView.SHARD_COLORS[stat])
			line += 1
	for i in count:
		if hunt:
			_draw_box(Vector2(x, y), me.hands[i], Skills.ARM if i == 0 else Skills.MAGIC, Buttons.ACTIONS[i])
		else:
			_draw_box(Vector2(x, y), me.hands[i], Skills.HANDS[i], Buttons.ACTIONS[i])
		x += BOX + GAP
	x += 14.0
	for skill: StringName in [&"hook", &"dash"]:
		_draw_box(Vector2(x, y), skill, Skills.FREE, skill)
		x += BOX + GAP
	if hunt:
		_draw_gauge(Vector2(x + 34, y + 24), font)
		if me.gear.type == &"bow":
			_draw_arrows(Vector2(health.position.x, y - 6))


## スペシャルのゲージ。円が満ちると光って、ボタンの名前が出る
func _draw_gauge(at: Vector2, font: Font) -> void:
	var me := game.me
	var full := me.gauge >= 1.0
	var color := ItemsView.SPECIAL_COLORS[me.look]
	var pulse := 0.5 + 0.5 * sin(game.frame * 0.15)
	if full:
		draw_circle(at, 40.0 + 4.0 * pulse, Color(color, 0.25))
	draw_circle(at, 32.0, Color(0.04, 0.08, 0.1, 0.9))
	draw_arc(at, 32.0, 0, TAU, 40, Color(1, 1, 1, 0.15), 6.0)
	draw_arc(at, 32.0, -PI / 2.0, -PI / 2.0 + TAU * me.gauge, 40, color, 6.0)
	PerkIcon.draw_special(self, me.look, at, 34.0, color if full else Color(color, 0.45))
	draw_string(font, at + Vector2(-40, 50), Buttons.label(&"throw2"), HORIZONTAL_ALIGNMENT_CENTER, 80, 13, color.lightened(0.4) if full else Color(0.85, 0.92, 0.9, 0.6))


## 残りの矢。戻っている間は、下から満ちる
func _draw_arrows(at: Vector2) -> void:
	var me := game.me
	for i in me.gear.risk:
		var box := Rect2(at + Vector2(-16.0 - i * 9.0, 0), Vector2(5, 28))
		draw_rect(box.grow(1.5), Color(0, 0, 0, 0.6))
		var part := 1.0 if i < me.arrows else 1.0 - me.reload / float(Arms.RELOAD) if me.reload > 0 else 0.0
		draw_rect(Rect2(box.position + Vector2(0, 28.0 * (1.0 - part)), Vector2(5, 28.0 * part)), (Color(2.0, 1.5, 0.6) if me.arrows == 1 else Color("fff0c8")) if i < me.arrows else Color("8a7a58"))


func _draw_box(at: Vector2, skill: StringName, kind: StringName, action: StringName) -> void:
	var me := game.me
	var font := ThemeDB.fallback_font
	var color: Color = Skills.KIND_COLORS[kind]
	if game is Hunt and skill != &"":
		color = game.color_of(skill)
	var box := Rect2(at, Vector2.ONE * BOX)
	draw_rect(box, Color(0.04, 0.09, 0.1, 0.85))
	if skill == &"":
		if not game is Hunt: # モードAは、枠ごとに入る種類が違うので書いておく
			draw_string(font, at + Vector2(0, BOX / 2 + 5), Skills.KIND_NAMES[kind], HORIZONTAL_ALIGNMENT_CENTER, BOX, 14, Color(color, 0.55))
		draw_rect(box, Color(color, 0.35), false, 2.0)
	else:
		var real := me.gear.act if kind == Skills.ARM else skill # 武器の待ち時間は、動きの技に付いている
		var wait: float = me.cooldown.get(real, 0) / maxf(1.0, me.wait_of(real))
		var icon := game.icon_of(me, skill)
		SkillIcon.draw(self, icon[0], at + Vector2(BOX / 2, BOX / 2 - 3), 32.0 * icon[1], color.lightened(0.4) if wait <= 0.0 else Color(color, 0.45))
		if wait > 0.0: # 待ち時間。上から下がっていく
			draw_rect(Rect2(at + Vector2(0, BOX * (1.0 - wait)), Vector2(BOX, BOX * wait)), Color(0, 0, 0, 0.5))
		if me.star(skill) > 0:
			draw_string(font, at + Vector2(3, BOX - 5), "★".repeat(me.star(skill)), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("ffd76a"))
		draw_rect(box, color if wait <= 0.0 else Color(color, 0.4), false, 2.0)
	var orb := me.on_orb
	if game is Hunt and not orb.is_empty() and (kind == Skills.ARM) == (Skills.kind(orb.skill) == Skills.ARM) and kind != Skills.FREE:
		draw_rect(box.grow(4), Color(1.0, 0.9, 0.5, 0.6 + 0.4 * sin(game.frame * 0.2)), false, 3.0) # 足元のものと替わる枠
	draw_string(font, at + Vector2(0, BOX + 16), Buttons.label(action), HORIZONTAL_ALIGNMENT_CENTER, BOX, 13, Color(0.85, 0.92, 0.9))
