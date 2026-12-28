class_name FighterView
extends Node2D
## 人と敵の見た目。体の状態（Fighter）を読んで描くだけで、動きは変えない。

## 人ごとの [服, 首巻き]。自分、CPU1、CPU2、CPU3
const COLORS := [[Color("f4f1e4"), Color("e8573a")], [Color("bfe3ee"), Color("2f7fb0")], [Color("a8e6a0"), Color("4fb06a")], [Color("d9c8ef"), Color("7a55b5")]]
const EYE := Color("20282b")

var body: Fighter
var is_me := false

var _scarf := PackedVector2Array()
var _squash := 0.0  ## 着地で潰れ、跳ぶと伸びる
var _run := 0.0
var _was_ground := true
var _was_fall := 0.0
var _sprite: CharacterSprite
var _recoil := Vector2.ZERO
var landing_speed := 0.0


func setup(b: Fighter, mine: bool) -> void:
	body = b
	is_me = mine
	position = b.pos * Maze.PIXELS
	_scarf.resize(7)
	_scarf.fill(position)
	z_index = 1 if mine else 0
	var look := b.look if b.look >= 0 else b.id
	if b.is_player() and CharacterSprite.supports(look):
		_sprite = CharacterSprite.new()
		_sprite.setup(look)
		add_child(_sprite)
		_sprite.advance(b, 0.0, true)
	reset_physics_interpolation()


## 1コマ進める。戻り値は、出した音の名前（jump, land）
func tick(frozen := false) -> StringName:
	var goal := body.pos * Maze.PIXELS
	var jumped := goal.distance_to(position) > Maze.PIXELS * 3.0
	var size := lerpf(scale.x, 1.8 if body.giant > 0 else 1.0, 0.2) # 巨大化。足元をそろえて大きくなる
	scale = Vector2.ONE * size
	goal.y -= Mover.HALF_H * Maze.PIXELS * (size - 1.0)
	position = goal
	if jumped: # 復活などで遠くへ移った
		_scarf.fill(goal)
		_recoil = Vector2.ZERO
		reset_physics_interpolation()
	landing_speed = 0.0
	if frozen:
		_sync_sprite(jumped, true)
		queue_redraw()
		return &""
	var sound := &""
	if body.on_ground and not _was_ground and _was_fall > 6.0:
		_squash = -0.3
		landing_speed = _was_fall
		sound = &"land"
	elif body.vy < -15.0 and _was_fall >= -15.0 and not body.crawling and body.act != &"hook":
		_squash = 0.25
		sound = &"jump"
	_was_ground = body.on_ground
	_was_fall = body.vy
	_squash = lerpf(_squash, 0.0, 0.18)
	_run = _run + 0.32 if absf(body.vx) > 1.0 and body.on_ground else 0.0
	# 首巻き。首の後ろから、前の点を追いかける
	_scarf[0] = position + Vector2(-body.face * 3, -7)
	for i in range(1, _scarf.size()):
		var rest := _scarf[i] + Vector2(-body.face * 0.6, 0.5 + sin(Engine.get_physics_frames() * 0.13 + i) * 0.5)
		_scarf[i] = _scarf[i - 1] + (rest - _scarf[i - 1]).limit_length(6.0)
	_sync_sprite(jumped, false)
	_recoil = _recoil.lerp(Vector2.ZERO, 0.24)
	queue_redraw()
	return sound


## 表示だけを少し弾く。当たり判定や本体座標は動かさない。
func impact(direction: float, heavy: bool) -> void:
	_recoil = Vector2(direction * (3.5 if heavy else 1.8), -0.7)


func _sync_sprite(reset: bool, frozen: bool) -> void:
	if _sprite:
		_sprite.advance(body, _squash, reset, frozen)
		_sprite.position += _recoil
		_sprite.rotation += _recoil.x * 0.025
		_sprite.modulate = _tint(Color.WHITE)
		_sprite.visible = not _is_blinking()


func _is_blinking() -> bool:
	return body.invincible > 0 and body.invincible % 6 < 2 and body.act != &"dash"


func _draw() -> void:
	if _is_blinking(): # 無敵の間は点滅
		return
	match body.kind:
		Fighter.Kind.PLAYER: _draw_person()
		Fighter.Kind.BOSS: BossArt.draw(self, body, Engine.get_physics_frames(), _tint(Color.WHITE) if body.hurt <= 5 else Color.WHITE, body.hurt > 7)
		Fighter.Kind.MOB: _draw_mob()
	_draw_state()


func _tint(color: Color) -> Color:
	if body.hurt > 5:
		return Color(2.2, 2.0, 1.9)
	if body.frost > 0:
		return color.lerp(Color(0.7, 1.3, 1.8), 0.65)
	if body.slow > 0:
		return color.lerp(Color(0.75, 1.2, 1.6), 0.45)
	if body.burn > 0 and body.burn % 12 < 6:
		return color.lerp(Color(1.8, 0.8, 0.4), 0.45)
	return color


func _draw_person() -> void:
	if _sprite:
		if body.act == &"hook":
			_draw_chain()
		_draw_skill()
		return
	_draw_legacy_person()


## 画像のない4人目は従来の描画を残す。
func _draw_legacy_person() -> void:
	var cloth := _tint(COLORS[body.id][0])
	var scarf := _tint(COLORS[body.id][1])
	if body.act == &"hook":
		_draw_chain()
	var tail := PackedVector2Array()
	for p in _scarf:
		tail.append(p - position)
	draw_polyline(tail, scarf, 5.0)

	var size := Vector2(1.0 - _squash * 0.6, 1.0 + _squash)
	if body.act == &"dash":
		size = Vector2(1.5, 0.65)
	elif body.crawling:
		size = Vector2(0.95, 0.75)
	draw_set_transform(Vector2(0, 14.0 * (1.0 - size.y)), clampf(body.vx * 0.012, -0.12, 0.12), size)
	var step := sin(_run) * 5.0
	for foot: float in [step, -step]:
		draw_line(Vector2(foot * 0.4, 6), Vector2(foot, 14), Color("6d5a4b"), 4.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-5, -7), Vector2(5, -7), Vector2(9, 9), Vector2(-9, 9)]), cloth)
	draw_circle(Vector2(0, -10), 7.5, cloth)
	for eye: float in [1.0, 5.0]:
		draw_line(Vector2(body.face * eye, -12), Vector2(body.face * eye, -8.5), EYE, 2.0)
	draw_line(Vector2(-5, -4), Vector2(5, -4), scarf, 4.0)
	draw_set_transform(Vector2.ZERO)
	_draw_skill()


## 出している技に合わせた、手元の絵。武器の長さは、性能に合わせて変わる
func _draw_skill() -> void:
	var t := body.act_time
	var front := Vector2(body.face, 0)
	match body.act:
		&"hammer": _draw_hammer(t)
		&"combo", &"slash":
			var beat := t % 8 if body.act == &"combo" else t
			var swing := lerpf(-1.25, 0.95, clampf((beat - 1.0) / 5.0, 0.0, 1.0))
			if body.act == &"combo" and t % 16 >= 8:
				swing = -swing
			var blade := Vector2(cos(swing) * body.face, sin(swing))
			draw_line(blade * 4.0, blade * 10.0, Color("9a704b"), 4.0)
			var long := 38.0 * body.reach_of(body.act)
			var wide := 4.5 * (clampf(body.gear.power, 0.7, 2.2) if body.gear else 1.0)
			if body.gear and body.chain == 2: # 3振り目。後ろに引いて光をため、大きく振る
				swing = lerpf(-1.4, -2.5, clampf(t / 9.0, 0.0, 1.0)) if t < 10 else lerpf(-2.5, 1.1, clampf((t - 10.0) / 4.0, 0.0, 1.0))
				blade = Vector2(cos(swing) * body.face, sin(swing))
				draw_line(blade * 4.0, blade * 10.0, Color("9a704b"), 4.0)
				draw_line(blade * 9.0, blade * long * 1.12, Color(2.4, 1.6, 0.6, 0.45), wide * 3.0)
				if t < 12:
					draw_circle(blade * long, 3.0 + t * 0.5, Color(2.6, 1.9, 0.8, 0.8))
			if body.gear and t > (20 if body.chain == 2 else 11): # 外して隙ができている
				blade = Vector2(body.face * 0.75, 0.66)
			draw_line(blade * 9.0, blade * long, Color(1.2, 1.5, 1.7), wide)
			draw_line(blade * 10.0, blade * (long - 1.0), Color(1.8, 1.9, 1.8), 1.5)
		&"bow":
			var pull := clampf(t / 6.0, 0.0, 1.0) * 7.0 if t <= 6 else 0.0
			var arch := 15.0 * (clampf(0.55 + 0.3 * body.gear.power + 0.2 * body.gear.reach, 0.8, 1.5) if body.gear else 1.0)
			if body.gear and body.arrows <= 1 and t <= 6: # 最後の矢は光る
				draw_circle(front * 26.0, 5.0 + t, Color(2.5, 1.9, 0.7, 0.6))
			draw_arc(front * 8.0, arch, -1.2 if body.face > 0 else PI - 1.2, 1.2 if body.face > 0 else PI + 1.2, 12, Color("c69a63"), 3.0)
			draw_line(front * (8.0 - pull), front * 26.0, Color("f4e3b8"), 2.0)
		&"spear":
			var way := Vector2.DOWN if body.diving else front
			var out := 1.0 if body.diving else clampf(t / 7.0, 0.0, 1.0) * -0.35 if t < 7 else maxf(0.0, 1.0 - (t - 7) / 10.0)
			var tip := way * (34.0 + 62.0 * out)
			var side := way.orthogonal() * 5.0
			draw_line(way * (34.0 + 62.0 * out - 78.0), tip, Color("8a6a45"), 3.5)
			draw_colored_polygon(PackedVector2Array([tip + way * 17.0, tip + side, tip - side]), Color(1.5, 1.6, 1.7))
		&"claw":
			for i in 3:
				var root := front * 9.0 + Vector2(0, -6 + i * 5)
				draw_line(root, root + Vector2(body.face * 13, 3 - (t % 6) * 1.5), Color(1.6, 1.5, 1.3), 2.0)
		&"iai":
			if t < 15:
				draw_line(-front * 4.0 + Vector2(0, 4), -front * 30.0 + Vector2(0, 11), Color("4b3a5c"), 4.5)
				draw_circle(-front * 3.0 + Vector2(0, 3), 1.5 + t * 0.22, Color(1.7, 1.9, 2.2, 0.8))
			else:
				draw_line(front * 6.0, front * 44.0 + Vector2(0, -5), Color(1.7, 1.8, 2.0), 3.5)
		&"fire", &"ice", &"thunder", &"gravity":
			var glow: Color = { &"fire": Color(2.4, 1.1, 0.4), &"ice": Color(0.9, 1.8, 2.4), &"thunder": Color(2.3, 2.1, 0.9), &"gravity": Color(1.5, 0.8, 2.3) }[body.act]
			if t <= 10:
				draw_circle(front * 16.0 + Vector2(0, -4), t * 0.9, glow)
		&"counter":
			if body.guard > 0:
				draw_arc(Vector2.ZERO, 24.0, 0, TAU, 32, Color(1.4, 2.0, 2.4, 0.9), 4.0)
			else:
				draw_arc(Vector2.ZERO, 22.0, 0, TAU, 32, Color(0.7, 0.8, 0.9, 0.25), 2.0)


func _draw_hammer(t: int) -> void:
	var angle := lerpf(-0.6, -2.3, ease(t / 21.0, 0.4)) if t <= 21 else lerpf(-2.3, 0.35, minf(1.0, (t - 21) / 5.0)) # 0が正面、マイナスが上と後ろ
	var along := Vector2(cos(angle) * body.face, sin(angle))
	var across := along.orthogonal()
	var head := along * 62.0 * body.reach_of(&"hammer")
	draw_line(Vector2.ZERO, head, Color("7b5a37"), 5.0)
	var big := clampf(body.gear.power, 0.75, 1.7) if body.gear else 1.0
	along *= sqrt(big)
	across *= big
	draw_colored_polygon(PackedVector2Array([
		head - along * 11 - across * 18, head + along * 11 - across * 18,
		head + along * 11 + across * 18, head - along * 11 + across * 18]), Color("9aa6ab"))
	if t > 22 and t < 31: # 振り抜いた跡
		var arc := PackedVector2Array()
		for i in 13:
			var a := lerpf(-2.3, angle, i / 12.0)
			arc.append(Vector2(cos(a) * body.face, sin(a)) * 66.0)
		draw_polyline(arc, Color(1.3, 1.25, 1.1, 0.55), 12.0)


func _draw_chain() -> void:
	var end := body.hook_body.pos if body.hook_hold == &"body" and body.hook_body else body.hook_end
	var tip := (end - body.pos) * Maze.PIXELS * minf(1.0, body.act_time / 7.0)
	if tip.length() > 1.0:
		draw_dashed_line(Vector2.ZERO, tip, Color("d9c27a"), 3.0, 6.0)
	draw_circle(tip, 4.0, Color("ffe9a8"))


## 弱い敵。床をはねる丸い体
func _draw_mob() -> void:
	var hop := absf(sin(Engine.get_physics_frames() * 0.12 + body.id)) * 4.0
	var color := _tint(Color("9fb45a"))
	draw_set_transform(Vector2(0, 14 - hop), 0.0, Vector2(1.0 + (4.0 - hop) * 0.03, 1.0))
	var shape := PackedVector2Array()
	for i in 13:
		var a := PI + PI * i / 12.0
		shape.append(Vector2(cos(a) * 12.0, sin(a) * 15.0))
	draw_colored_polygon(shape, color)
	for eye: float in [1.0, 6.0]:
		draw_circle(Vector2(body.face * eye, -7), 2.0, EYE)
	draw_set_transform(Vector2.ZERO)


## 体力、名前、凍り、敵の予告
func _draw_state() -> void:
	if body.is_big(): # 体力は画面の上に出す
		if body.warn > 0:
			draw_string(ThemeDB.fallback_font, Vector2(-6, 14 - body.tall * Maze.PIXELS - 18), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(2.4, 1.2, 0.5))
		if body.frost > 0:
			draw_rect(Rect2(-38, -80, 76, 95), Color(0.7, 1.3, 1.9, 0.22))
		return
	if body.frost > 0:
		draw_rect(Rect2(-14, -22, 28, 37), Color(0.7, 1.3, 1.9, 0.35))
		draw_rect(Rect2(-14, -22, 28, 37), Color(1.2, 1.7, 2.0, 0.8), false, 2.0)
	if (body.act == &"hammer" and body.act_time < 24 or body.act == &"iai" and body.act_time < 15) and not is_me:
		draw_string(ThemeDB.fallback_font, Vector2(-4, -36), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(2.4, 1.2, 0.5))
	if body.is_player() or body.hp < body.max_hp:
		var part := body.hp / body.max_hp
		draw_rect(Rect2(-18, -31, 36, 5), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-17, -30, 34 * part, 3), Color("8fdc7a") if part > 0.35 else Color("ff8a5c"))
	if body.gift != &"": # 特別なアイテムを持っていることは、全員に見える
		var at := Vector2(0, -58 + sin(Engine.get_physics_frames() * 0.08) * 3.0)
		draw_circle(at, 12.0, Color(0.05, 0.08, 0.1, 0.75))
		draw_arc(at, 12.0, 0, TAU, 20, Happening.GIFTS[body.gift].color, 1.5)
		GiftIcon.draw(self, body.gift, at, 15.0)
	if body.shield > 0.0: # 盾。残りが少ないほど薄い
		var strong := clampf(body.shield / Hunt.SHIELD, 0.25, 1.0)
		draw_circle(Vector2.ZERO, 27.0, Color(0.45, 0.75, 1.3, 0.16 * strong))
		draw_arc(Vector2.ZERO, 27.0, 0, TAU, 32, Color(0.8, 1.4, 2.2, strong), 3.0)
	if body.wind > 0:
		for i in 3:
			var turn := Engine.get_physics_frames() * 0.16 + i * TAU / 3.0
			draw_arc(Vector2(0, 8 - i * 9), 15.0, turn, turn + 1.7, 8, Color(0.8, 1.7, 1.0, 0.7), 2.0)
	if body.gear:
		_draw_build()
	if body.treasures > 0: # 持っている宝の数は、誰からも見える
		var top := Vector2(-(body.treasures - 1) * 5.0, -58)
		for i in body.treasures:
			TreasureIcon.draw(self, top + Vector2(i * 10.0, 0), 15.0, Color(1.5, 1.2, 0.4))
	if body.is_player() and not is_me:
		# 名前の代わりに、その人の色の印。左上の顔や、地図の点と同じ色
		draw_colored_polygon(PackedVector2Array([Vector2(-8, -44), Vector2(8, -44), Vector2(0, -34)]), Color(0, 0, 0, 0.7))
		draw_colored_polygon(PackedVector2Array([Vector2(-6, -43), Vector2(6, -43), Vector2(0, -35.5)]), COLORS[body.id][1])


## モードBの持ち物。背中の矢、パッシブの光、鎧、追い風。誰が見ても分かるように、体のまわりに出す
func _draw_build() -> void:
	var clock := Engine.get_physics_frames()
	if body.gear.type == &"bow": # 背中の矢筒。残りの本数がそのまま見える
		var back := Vector2(-body.face * 9.0, 0)
		draw_line(back + Vector2(0, 7), back + Vector2(-body.face * 3, -7), Color("7a5535"), 7.0)
		for i in body.arrows:
			var top := back + Vector2(-body.face * (3.0 + (i % 4) * 2.4 - 3.6), -9.0 - (i / 4) * 5.0)
			draw_line(top, top + Vector2(-body.face * 1.5, -7), Color("fff0c8"), 1.6)
		if body.reload > 0:
			var part := 1.0 - body.reload / float(Arms.RELOAD)
			draw_arc(back + Vector2(0, -8), 8.0, -PI / 2.0, -PI / 2.0 + TAU * part, 16, Color(1.4, 1.2, 0.8), 2.5)
	for i in body.perks.size(): # パッシブ。色の光が回る
		var way := Vector2.from_angle(clock * 0.05 + TAU * i / body.perks.size())
		var at := Vector2(way.x * 23.0, way.y * 9.0 - 2.0)
		var color: Color = Perks.TABLE[body.perks[i]].color
		draw_circle(at, 5.0, Color(color, 0.25))
		draw_circle(at, 2.6, color * 1.6)
	if body.riposte > 0 or body.since_attack >= Perks.SNEAK_WAIT and body.has_perk(&"sneak"): # 次の一撃が重い
		draw_arc(Vector2(0, -2), 19.0, 0, TAU, 24, Color(2.2, 0.8, 1.0, 0.35 + 0.25 * sin(clock * 0.25)), 2.5)
	if body.tail > 0:
		for i in 3:
			draw_line(Vector2(-body.face * 14, -8 + i * 8), Vector2(-body.face * (26 + 5 * sin(clock * 0.3 + i)), -8 + i * 8), Color(0.8, 1.8, 1.0, 0.6), 2.0)
	if body.armor > 0: # 光の巨人
		var strong := 1.0 if body.armor > 90 else 0.5 + 0.5 * sin(clock * 0.5)
		draw_circle(Vector2(0, -2), 27.0, Color(1.8, 1.5, 0.6, 0.16 * strong))
		for i in 8:
			var way := Vector2.from_angle(clock * 0.03 + TAU * i / 8.0)
			draw_line(way * 22.0, way * 31.0, Color(2.6, 2.1, 0.9, 0.8 * strong), 3.0)
		draw_arc(Vector2(0, -2), 25.0, 0, TAU, 32, Color(2.4, 2.0, 0.9, strong), 3.0)
	if body.dark > 0:
		draw_circle(Vector2(0, -2), 22.0, Color(0.25, 0.1, 0.45, 0.4))
		draw_arc(Vector2(0, -2), 22.0, clock * 0.1, clock * 0.1 + 4.0, 20, Color(1.2, 0.7, 2.2, 0.7), 2.5)
	if not body.flight.is_empty() and body.flight.ready <= 0:
		draw_circle(Vector2.ZERO, 24.0, Color(2.6, 1.2, 0.4, 0.5))
		draw_circle(Vector2.ZERO, 14.0, Color(2.8, 2.2, 1.2, 0.8))
	if body.gauge >= 1.0: # スペシャルがたまっている人は、足元が光る。相手にも見える
		draw_set_transform(Vector2(0, 14), 0.0, Vector2(1.0, 0.28))
		draw_arc(Vector2.ZERO, 20.0 + 3.0 * sin(clock * 0.12), 0, TAU, 24, ItemsView.SPECIAL_COLORS[body.look] * 1.6, 5.0)
		draw_set_transform(Vector2.ZERO)
