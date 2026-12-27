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
	var count := 2 if hunt else Skills.HANDS.size()
	var width := (count + 2) * (BOX + GAP) + 14.0
	var x := (size.x - width) / 2.0
	var y := size.y - BOX - 30.0
	# 体力
	var health := Rect2(x, y - 22, width - GAP, 12)
	draw_rect(health.grow(2), Color(0, 0, 0, 0.6))
	var part := me.hp / me.max_hp
	draw_rect(Rect2(health.position, Vector2(health.size.x * part, health.size.y)), Color("8fdc7a") if part > 0.35 else Color("ff8a5c"))
	draw_string_outline(font, health.position + Vector2(6, 11), "%d / %d" % [ceili(me.hp), roundi(me.max_hp)], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color(0, 0, 0, 0.8))
	draw_string(font, health.position + Vector2(6, 11), "%d / %d" % [ceili(me.hp), roundi(me.max_hp)], HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
	var coins := "通貨 %d" % me.coins if not hunt else ""
	draw_string_outline(font, Vector2(x + width + 6, y + 34), coins, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 5, Color(0, 0, 0, 0.8))
	draw_string(font, Vector2(x + width + 6, y + 34), coins, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("f7cf6a"))
	if me.gift != &"": # 特別なアイテム
		var gift: Dictionary = Happening.GIFTS[me.gift]
		var box := Rect2(x + width + 100, y, BOX, BOX)
		draw_rect(box, Color(0.04, 0.09, 0.1, 0.85))
		draw_rect(box, gift.color, false, 3.0)
		GiftIcon.draw(self, me.gift, box.get_center(), 34.0)
		var note := "自動で復活" if me.gift == &"double" else Buttons.label(&"gift") if game.phase == Match.Phase.BRAWL else "乱闘で使える"
		draw_string_outline(font, box.position + Vector2(-30, BOX + 16), note, HORIZONTAL_ALIGNMENT_CENTER, BOX + 60, 13, 4, Color(0, 0, 0, 0.8))
		draw_string(font, box.position + Vector2(-30, BOX + 16), note, HORIZONTAL_ALIGNMENT_CENTER, BOX + 60, 13, gift.color)
		draw_string_outline(font, box.position + Vector2(-30, -7), gift.name, HORIZONTAL_ALIGNMENT_CENTER, BOX + 60, 14, 4, Color(0, 0, 0, 0.8))
		draw_string(font, box.position + Vector2(-30, -7), gift.name, HORIZONTAL_ALIGNMENT_CENTER, BOX + 60, 14, gift.color)
	var line := 0
	for stat: String in game.shard_names(): # 拾ったかけら
		if me.shards[stat] > 0:
			var text := "%s+%d" % [game.shard_names()[stat], me.shards[stat]]
			var at := Vector2(x - 128, y + (14 if not hunt else -14) + line * 20)
			draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_RIGHT, 120, 15, 5, Color(0, 0, 0, 0.8))
			draw_string(font, at, text, HORIZONTAL_ALIGNMENT_RIGHT, 120, 15, ItemsView.SHARD_COLORS[stat])
			line += 1
	for i in count:
		if hunt:
			_draw_box(Vector2(x, y), me.hands[i], Skills.ARM if i == 0 else Skills.MAGIC, Buttons.ACTIONS[i])
		else:
			_draw_box(Vector2(x, y), me.hands[i], Skills.HANDS[i], Buttons.ACTIONS[i])
		x += BOX + GAP
	if hunt: # 今の武器と魔法の名前
		var names := PackedStringArray([hunt.label(me, me.hands[0], me.star(me.hands[0]))])
		if me.hands[1] != &"":
			names.append(hunt.label(me, me.hands[1], me.star(me.hands[1])))
		var at := Vector2(x + 14.0 + 2.0 * (BOX + GAP) + 6.0, y + 24)
		for i in names.size():
			draw_string_outline(font, at + Vector2(0, i * 22), names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, Color(0, 0, 0, 0.8))
			draw_string(font, at + Vector2(0, i * 22), names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, hunt.color_of(me.hands[i]))
	x += 14.0
	for skill: StringName in [&"hook", &"dash"]:
		_draw_box(Vector2(x, y), skill, Skills.FREE, skill)
		x += BOX + GAP


func _draw_box(at: Vector2, skill: StringName, kind: StringName, action: StringName) -> void:
	var me := game.me
	var font := ThemeDB.fallback_font
	var color: Color = Skills.KIND_COLORS[kind]
	if game is Hunt and skill != &"":
		color = game.color_of(skill)
	var box := Rect2(at, Vector2.ONE * BOX)
	draw_rect(box, Color(0.04, 0.09, 0.1, 0.85))
	if skill == &"":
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
	draw_string(font, at + Vector2(0, BOX + 16), Buttons.label(action), HORIZONTAL_ALIGNMENT_CENTER, BOX, 13, Color(0.85, 0.92, 0.9))
