class_name MatchView
extends Node2D
## 試合を画面に映す係。毎コマ、試合（Match）の状態と、起きたこと（events）を読んで、絵と音にする。
## 試合の中身は変えない。

var game: Match
var maze_view: MazeView
var hall_view: MazeView
var hud: Hud
var effects: Effects
var camera: FollowCamera
var discovery: Discovery

var _items := ItemsView.new()
var _fighters := {}   ## Fighter → FighterView
var _chests := {}     ## 宝箱の部屋 → ChestView
var _room := -1
var _in_hall := false
var _met := {}        ## 名乗りを見た中ボスの部屋


func setup(match_game: Match, h: Hud, e: Effects, c: FollowCamera, d: Discovery) -> void:
	game = match_game
	hud = h
	effects = e
	camera = c
	discovery = d
	maze_view = MazeView.new()
	add_child(maze_view)
	maze_view.setup(game.world)
	hall_view = MazeView.new()
	hall_view.visible = false
	add_child(hall_view)
	hall_view.setup(game.hall)
	hall_view.reveal(0, 0.01)
	add_child(_items)
	_items.game = game
	_items.maze_view = maze_view
	_items.z_index = 2
	hud.setup(game, maze_view)
	_start_round()


func tick(frozen := false) -> void:
	effects.tick()
	for event in game.events:
		_show(event)
	game.events.clear()
	_sync_fighters(frozen)
	_items.tick()
	if not _in_hall and game.me.hp > 0.0:
		_look_around()
	if game is Hunt:
		_hint_near(game as Hunt)
	camera.tick(game.me.pos * Maze.PIXELS, game.me.face, effects.shaking)
	hud.tick()
	if not frozen:
		_tell_time()


## 残り時間。時計を見なくても、木の音で分かる
func _tell_time() -> void:
	match game.phase:
		Match.Phase.EXPLORE, Match.Phase.BRAWL:
			if game.left == 1800:
				effects.play(&"low_time")
			elif game.left <= 300 and game.left > 0 and game.left % 60 == 0:
				effects.play(&"tick")
		Match.Phase.READY:
			if game.left % 60 == 0 and game.left > 0:
				effects.play(&"tick")


## まだ見つけていない宝の近くでは、金の粒と小さな音で、ありそうな方が分かる
func _hint_near(hunt: Hunt) -> void:
	if game.phase != Match.Phase.EXPLORE or game.me.hp <= 0.0 or game.frame % 70 != 0:
		return
	for t in hunt.treasures:
		if t.at != Hunt.At.FLOOR or hunt.knows(game.me, t):
			continue
		var way := Vector2(t.x, t.y) - game.me.pos
		if way.length() < 15.0:
			var near := 1.0 - way.length() / 15.0
			effects.play(&"treasure_near", 0.25 + 0.6 * near)
			effects.dust((game.me.pos + way.normalized() * 2.2) * Maze.PIXELS, Color(2.2, 1.8, 0.8), 6 + int(10 * near), 40.0)
			return


# ---- 場面の切り替え ----

func _start_round() -> void:
	_in_hall = false
	maze_view.visible = true
	hall_view.visible = false
	_room = -1
	for view in maze_view.passage_views:
		view.barred = false
		for g in game.all_gates:
			if is_same(g.passage, view.passage):
				view.gate = g
				view.barred = g.round > game.round_now
		view.refresh()
	if game is Hunt: # ラウンドごとに置き直されるので、作り直す
		for view: ChestView in _chests.values():
			view.queue_free()
		_chests.clear()
	for c in game.chests:
		if not _chests.has(c.room):
			var view := ChestView.new()
			view.setup(c)
			if game is Hunt:
				view.content = _chest_icon(c)
			maze_view.add_child(view)
			_chests[c.room] = view
	camera.follow(game.me.pos * Maze.PIXELS, game.world)
	effects.play(&"start")


## 旗取り競走。迷宮の中で走る
func _enter_race() -> void:
	_in_hall = false
	_room = -1
	maze_view.visible = true
	hall_view.visible = false
	for view: ChestView in _chests.values(): # 競走中は開けられないので、隠す
		view.queue_free()
	_chests.clear()
	camera.follow(game.me.pos * Maze.PIXELS, game.world)


func _enter_hall() -> void:
	_in_hall = true
	maze_view.visible = false
	hall_view.visible = true
	camera.hold(game.hall.room_middle(0) * Maze.PIXELS + Vector2(0, 46)) # 床が技の枠より上に来る高さ


# ---- 人と敵 ----

func _sync_fighters(frozen := false) -> void:
	for b in game.bodies:
		if not _fighters.has(b):
			var view := FighterView.new()
			add_child(view)
			view.setup(b, b == game.me)
			if b == game.me:
				view.add_child(Lights.make(Color("ffe6c4"), 9.0, 0.7))
			_fighters[b] = view
	for b: Fighter in _fighters.keys():
		var view: FighterView = _fighters[b]
		if b.hp <= 0.0 and not b.is_player():
			view.queue_free()
			_fighters.erase(b)
			continue
		var hidden := b.dark > 0 and b != game.me and b.distance_to(game.me) > 4.5 # 明かりを消した人は、近くでしか見えない
		view.visible = b.hp > 0.0 and not hidden and (b.is_player() or game.phase == Match.Phase.EXPLORE) and (_in_hall and b.is_player() or not _in_hall and maze_view.is_lit(game.world.cell_at(b.x, b.y)))
		var sound := view.tick(frozen)
		if sound == &"foot" and view.visible: # 近づいてくる人も、足音で分かる
			effects.play(sound, 0.5 if b == game.me else _loudness(b.pos) * 0.4)
		elif sound != &"" and view.visible:
			effects.play(sound, _loudness(b.pos) * (1.0 if b == game.me else 0.3))
			if b == game.me:
				effects.puff(view.position + Vector2(0, 14))
				if sound == &"land":
					effects.landing(view.position + Vector2(0, 14), view.landing_speed)
		var trail_step := 2 if b.act == &"dash" else 4
		if not frozen and b.act in [&"dash", &"combo", &"iai", &"special"] and game.frame % trail_step == 0 and view.visible:
			effects.trail(view)


## 部屋が変わったら見えるようにする。宝の部屋なら演出を出す
func _look_around() -> void:
	var me := game.me
	var cell := game.world.cell_at(me.x, me.y)
	for view in maze_view.passage_views:
		view.explore(me.pos, me.crawling)
	var room := game.world.room[cell]
	if room == _room or room < 0:
		return
	_room = room
	maze_view.reveal(room)
	for b in game.mobs:
		if game.phase == Match.Phase.EXPLORE and b.is_big() and b.home == room and not _met.has(room): # 名乗り
			_met[room] = true
			camera.focus(b.pos * Maze.PIXELS, 0.6, 1.15, 0.9)
			effects.play(&"boss")
			effects.shake(6.0)
	if _chests.has(room):
		var view: ChestView = _chests[room]
		if not view.shining and not view.chest.taken:
			discovery.found(view)
		elif not view.visible: # ほかの人が先に開けていた
			view.visible = true
			view.open(false)
			effects.puff(view.position)
			effects.play(&"snap")


# ---- 起きたことを、絵と音にする ----

func _loudness(at: Vector2) -> float:
	return clampf(1.4 - at.distance_to(game.me.pos) / 18.0, 0.0, 1.0)


func _show(e: Dictionary) -> void:
	var at := Vector2(e.x, e.y) * Maze.PIXELS
	match e.what: # どこにいても伝えるもの
		&"news": return # 文字のお知らせは画面に出さない（検査と記録用）
		&"round":
			_start_round()
			return
		&"hall":
			_enter_hall()
			return
		&"race":
			_enter_race()
			return
		&"flag": # 誰が取っても、全員に伝わる
			effects.play(&"flag" if e.body == game.me else &"flag_lost")
			hud.praise([_face_icon(e.body, false), _contest_icon(&"flags", Color("7fd0ff"))], Color("7fd0ff") if e.body == game.me else Color("8a9aa0"))
			if e.body == game.me:
				effects.dust(at, Color(0.8, 1.6, 2.4), 60, 260.0)
				effects.ring(at, Color(0.8, 1.6, 2.4), 130.0, 0.5)
			return
		&"crown":
			effects.play(&"flag" if e.body == game.me else &"flag_lost")
			effects.ring(at, Color(2.2, 1.7, 0.6), 110.0, 0.45)
			effects.dust(at, Color(2.2, 1.7, 0.6), 40, 200.0)
			hud.praise([_face_icon(e.body, false), _contest_icon(&"crown", TreasureIcon.GOLD)], TreasureIcon.GOLD)
			return
		&"crown_off":
			effects.play(&"treasure_lost" if e.body == game.me else &"glass")
			effects.shake(5.0)
			effects.sparks(at, 0.0, Color(2.2, 1.7, 0.6), 24)
			return
		&"fight":
			effects.shake(6.0)
			effects.play(&"start")
			return
		&"over":
			var won: bool = not game.places.is_empty() and game.places[0] == game.me
			effects.play(&"win_round" if won else &"round_over")
			return
		&"shake":
			effects.shake(e.power)
			return
		&"stomp": # 姿が見えなくても、隣の部屋から足音と揺れが伝わる
			var near := clampf(1.0 - Vector2(e.x, e.y).distance_to(game.me.pos) / 26.0, 0.0, 1.0)
			if near > 0.0 and not _in_hall:
				effects.play(&"stomp", near)
				effects.shake(1.0 + near * 2.2)
			return
		&"boss_down":
			_praise_boss(e, at)
			return
		&"happening":
			var info := Happening.look(game, e.kind)
			effects.play(&"event" if e.soon else &"king_comes" if e.kind == &"king" else &"treasure_on" if game is Hunt else &"gift")
			if not e.soon and maze_view.is_lit(game.world.cell_at(e.x, e.y)):
				effects.ring(at, info.color * 1.6, 120.0, 0.6)
				effects.flash(at, info.color, 9.0, 2.0, 0.6)
			return
		&"refill":
			_chests[e.chest.room].close()
			if game is Hunt:
				_chests[e.chest.room].content = _chest_icon(e.chest)
				if _chests[e.chest.room].visible:
					_chests[e.chest.room].queue_redraw()
			if maze_view.is_seen(e.chest.room) and e.chest.room == _room:
				discovery.found(_chests[e.chest.room])
			return
		&"gift":
			if e.body == game.me:
				var gift: Dictionary = Happening.GIFTS[e.kind]
				hud.praise([_gift_icon(e.kind)], gift.color)
				hud.teach(e.kind, gift.name, gift.text + "（次の試合で使える）", gift.color)
				effects.ring(at, gift.color * 1.6, 130.0, 0.6)
				effects.dust(at, gift.color * 1.6, 60, 240.0)
				effects.flash(at, gift.color, 11.0, 2.4, 0.9)
				effects.play(&"gift")
				effects.slow(0.3)
			return
		&"treasure":
			_praise_treasure(e, at)
			return
		&"spotted":
			if e.body == game.me:
				discovery.treasure_spotted(at)
			return
		&"beat": # モードBで人を倒した。宝は床に落ちる
			if e.from == game.me:
				hud.praise([_face_icon(e.body)] + ([TreasureIcon.draw] if e.dropped else []), Color(1.0, 0.6, 0.45))
				effects.slow(0.35)
				effects.play(&"beat")
			elif e.body == game.me and e.dropped:
				effects.flash(at, Color("ff6a4a"), 12.0, 2.4, 0.8)
				effects.play(&"treasure_lost")
			if e.dropped:
				effects.dust(at, Color(2.4, 1.9, 0.8), 40, 200.0)
			return
		&"underdog":
			if e.body == game.me:
				hud.praise([_star_icon] if game is Hunt else [_stat_icon("attack"), _stat_icon("hp"), _stat_icon("speed")], Color(0.6, 0.9, 1.0))
				effects.ring(at, Color(1.0, 2.0, 2.4), 150.0, 0.7)
				effects.dust(at, Color(1.0, 2.0, 2.4), 80, 260.0)
				effects.play(&"revive")
			return
		&"special": # 誰が使っても、全員に音と光で伝わる
			_announce_special(e, at)
			return
		&"perk":
			if e.body == game.me:
				var perk: Dictionary = Perks.TABLE[e.perk]
				hud.praise([_perk_icon(e.perk)], perk.color)
				hud.teach(e.perk, perk.name, perk.text, perk.color)
				effects.ring(at, perk.color * 1.6, 110.0, 0.5)
				effects.dust(at, perk.color * 1.6, 50, 200.0)
				effects.play(&"power")
			return
		&"aim":
			if e.body == game.me:
				effects.play(&"unseal")
			return
		&"robbed":
			if e.from == game.me:
				hud.praise([_face_icon(e.body, false), TreasureIcon.draw], Color(0.8, 0.6, 1.0))
				hud.treasure_got(at)
			elif e.body == game.me:
				effects.flash(at, Color("a060ff"), 12.0, 2.4, 0.8)
			if e.from == game.me or e.body == game.me:
				effects.play(&"treasure%d" % clampi(game.me.treasures, 1, 3) if e.from == game.me else &"treasure_lost")
				effects.slow(0.35)
			return
		&"bounty":
			if e.from == game.me:
				hud.praise([_face_icon(e.body), _coin_icon], Color(1.0, 0.8, 0.4))
				effects.play(&"win_round")
			return
		&"storm_soon":
			effects.play(&"danger")
			return
	var loud := _loudness(Vector2(e.x, e.y))
	if loud <= 0.0 or not _in_hall and not maze_view.is_lit(game.world.cell_at(e.x, e.y)):
		if e.what == &"chest" and _chests.has(e.chest.room): # 見えていない所で開けられた
			_chests[e.chest.room].open(false)
		elif e.what == &"open" and e.gate.has("passage"):
			_refresh_gate(e.gate)
		return
	match e.what:
		&"use": _show_use(e, loud)
		&"arc":
			if e.get("big", false): # 剣の3振り目
				effects.arc(at + Vector2(0, -2), e.face, e.reach * 1.12, false, Color(2.6, 1.7, 0.6))
				effects.play(&"swing", loud)
				effects.shake(2.5 if e.body == game.me else 0.0)
			effects.arc(at + Vector2(0, -2), e.face, e.reach, e.get("flip", false), Color(1.6, 1.0, 0.7) if e.body.is_player() == false else Color(1.5, 1.5, 1.4))
			effects.play(&"slash", loud)
		&"slam":
			effects.puff(at)
			effects.ring(at, Color(1.2, 1.1, 0.9, 0.7), 60.0, 0.25)
			effects.play(&"thud", loud)
		&"hurt":
			if _fighters.has(e.body):
				(_fighters[e.body] as FighterView).impact(e.dir, e.heavy)
			effects.impact(at - Vector2(e.dir * 7.0, 3), e.dir, e.heavy)
			effects.words(at + Vector2(randf_range(-8, 8), -24), str(e.damage), Color(1.5, 0.9, 0.7) if e.body == game.me else Color(1.4, 1.3, 1.0), 26 if e.heavy else 17)
			effects.sparks(at, e.dir, Color(2.2, 1.6, 0.9), 16 if e.heavy else 7)
			effects.play(_hit_sound(e), loud)
		&"burn": effects.words(at + Vector2(0, -24), str(e.damage), Color(2.2, 1.0, 0.5), 15)
		&"poison": effects.words(at + Vector2(randf_range(-6, 6), -24), str(e.damage), Color(1.1, 1.8, 0.7), 15)
		&"heal":
			effects.words(at + Vector2(0, -40), "+%d" % e.amount, Color(0.8, 1.9, 0.9), 16)
			effects.dust(at, Color(0.9, 2.0, 1.0), 6, 60.0)
		&"thrust": effects.sparks(at + Vector2(e.face * 105, 0), e.face, Color(1.5, 1.6, 1.8), 5)
		&"cut": effects.cut(at, Vector2(e.to * Maze.PIXELS, at.y))
		&"bolt":
			effects.bolt(at, e.to * Maze.PIXELS)
			effects.flash(e.to * Maze.PIXELS, Color("fff0a0"), 6.0, 1.8, 0.18)
			effects.play(&"thunder", loud)
		&"shatter": # 凍った相手に雷が落ちた
			effects.rubble(at, Color(0.9, 1.5, 1.9))
			effects.ring(at, Color(1.3, 2.0, 2.5), 80.0, 0.35)
			effects.play(&"freeze", loud)
		&"settle":
			if e.kind == &"poison":
				effects.dust(at, Color(1.0, 1.8, 0.6), 24, 90.0)
				effects.play(&"glass", loud)
			elif e.kind == &"gravity":
				effects.ring(at, Color(1.5, 0.8, 2.3), 5.0 * Maze.PIXELS, 0.5)
				effects.play(&"gravity", loud)
			else:
				effects.play(&"set", loud)
		&"snap":
			effects.sparks(at, 0.0, Color(1.8, 1.7, 1.4), 14)
			effects.play(&"snap", loud)
		&"freeze":
			effects.dust(at, Color(1.0, 1.8, 2.4), 16, 90.0)
			effects.play(&"freeze", loud)
		&"bounce":
			effects.ring(at, Color(1.6, 2.2, 2.6), 90.0 if e.rank == 0 else 60.0, 0.4)
			effects.flash(at, Color("bfeaff"), 8.0, 2.0 if e.rank == 0 else 1.0, 0.3)
			for i in 3 - int(e.rank): # うまくいくほど、輪が増える
				effects.ring(at, Color(1.4, 1.9, 2.2), 60.0 + i * 45.0, 0.35 + i * 0.12)
			effects.play(&"perfect" if e.rank == 0 else &"bounce", loud)
		&"spark": effects.sparks(at, 0.0, Color(2.2, 1.1, 0.5) if e.kind == &"fire" else Color(1.1, 1.8, 2.2) if e.kind == &"ice" else Color(1.4, 1.3, 1.0), 8)
		&"windup": effects.play(&"swing", loud)
		&"change": # 武器の何が変わったかは、数字を読めないと困るので文字で出す
			if e.body == game.me:
				effects.words(at + Vector2(0, -62), e.text, Color(1.7, 1.4, 0.8), 17)
		&"loaded":
			if e.body == game.me:
				effects.play(&"equip", 0.5)
		&"perk_on": # パッシブが効いた瞬間。その色の輪と絵
			effects.ring(at, Perks.TABLE[e.perk].color * 1.5, 34.0, 0.25)
			if e.body == game.me:
				effects.icon(at + Vector2(0, -44), _perk_icon(e.perk), 18.0)
		&"crumble":
			effects.rubble(at)
			effects.rubble(at + Vector2(0, -50))
			effects.play(&"break", loud * 0.6)
		&"fooled": effects.play(&"snap", loud)
		&"meteor":
			effects.flash(at, Color("ffb070"), 14.0, 3.2, 0.6)
			for i in 3:
				effects.ring(at, Color(2.6, 1.3, 0.6), 90.0 + i * 55.0, 0.35 + i * 0.12)
			effects.rubble(at)
			effects.dust(at, Color(2.6, 1.4, 0.6), 80, 320.0)
			effects.play(&"boom", loud)
		&"star":
			effects.ring(at, Color(1.3, 1.6, 2.6), Special.STAR_REACH * Maze.PIXELS, 0.25)
			effects.flash(at, Color("a8c8ff"), 6.0, 1.8, 0.25)
			effects.sparks(at, 0.0, Color(1.5, 1.8, 2.6), 12)
			effects.shake(1.5)
			effects.play(&"pop", loud * 0.7)
		&"boom" when e.get("small", false):
			effects.ring(at, Color(2.5, 1.2, 0.5), 2.2 * Maze.PIXELS, 0.25)
			effects.sparks(at, 0.0, Color(2.5, 1.2, 0.5), 18)
			effects.play(&"boom", loud * 0.6)
		&"boom":
			effects.flash(at, Color("ffb066"), 10.0, 2.6, 0.5)
			effects.ring(at, Color(2.4, 1.6, 0.8), 3.0 * Maze.PIXELS, 0.35)
			effects.sparks(at, 0.0, Color(2.4, 1.3, 0.5), 30)
			effects.play(&"boom", loud)
		&"open":
			if e.gate.has("passage"):
				_refresh_gate(e.gate)
				discovery.gate_opened(e.gate, game.world)
		&"coin":
			effects.sparks(at, 0.0, Color(2.0, 1.6, 0.7), 5)
			if e.body == game.me:
				effects.words(at + Vector2(0, -20), "+%d" % e.value, Color(1.7, 1.4, 0.6), 16)
				effects.play(&"coin")
		&"chest":
			if e.body == game.me:
				discovery.chest_opened(_chests[e.chest.room], e.value)
			else:
				_chests[e.chest.room].open(false)
		&"orb":
			if e.body == game.me:
				discovery.skill_got(at, game, e.skill, e.star)
			else:
				effects.ring(at, game.color_of(e.skill), 40.0)
		&"block":
			effects.ring(at, Color(0.9, 1.5, 2.4), 46.0, 0.2)
			effects.play(&"guard" if not e.broken else &"glass", loud)
		&"boss_ready":
			effects.play(&"growl", loud)
			effects.play(&"danger", loud)
		&"angry":
			effects.ring(at, Color(2.6, 0.8, 0.4), 150.0, 0.5)
			effects.dust(at, Color(2.4, 0.8, 0.4), 40, 240.0)
			effects.shake(8.0)
			effects.play(&"boss", loud)
		&"quake":
			effects.ring(at, Color(1.6, 1.4, 0.9, 0.8), 110.0, 0.3)
			for x: float in [-60.0, 0.0, 60.0]:
				effects.rubble(at + Vector2(x, 0))
			effects.play(&"break", loud)
		&"crash":
			effects.rubble(at)
			effects.rubble(at + Vector2(0, -30))
			effects.play(&"boom", loud)
		&"shard":
			effects.ring(at, ItemsView.SHARD_COLORS[e.stat] * 1.4, 55.0, 0.35)
			if e.body == game.me: # 何が上がったかを、文字でも出す
				effects.words(at + Vector2(0, -66), "%sアップ" % game.shard_names()[e.stat], ItemsView.SHARD_COLORS[e.stat] * 1.4, 20)
				effects.icon(at + Vector2(0, -34), _stat_icon(e.stat))
				effects.dust(at, ItemsView.SHARD_COLORS[e.stat] * 1.4, 18, 120.0)
				effects.play(&"power")
		&"storm":
			effects.bolt(at + Vector2(randf_range(-40, 40), -620), at)
			effects.bolt(at + Vector2(randf_range(-60, 60), -620), at)
			effects.flash(at, Color("fff0a0"), 12.0, 3.0, 0.3)
			effects.ring(at, Color(2.4, 2.2, 1.0), 80.0, 0.3)
			effects.play(&"thunder")
		&"giant":
			effects.ring(at, Color(2.3, 1.4, 0.8), 140.0, 0.5)
			effects.dust(at, Color(2.3, 1.4, 0.8), 50, 240.0)
			effects.play(&"grow")
		&"shrink": effects.puff(at + Vector2(0, 14))
		&"revive":
			effects.ring(at, Color(1.0, 2.0, 2.4), 120.0, 0.6)
			effects.dust(at, Color(1.0, 2.0, 2.4), 60, 220.0)
			effects.play(&"revive")
		&"steal":
			if e.from == game.me: # 人を倒したのは大きな手柄
				hud.praise([_face_icon(e.body)] + e.skills.slice(0, 4).map(_skill_icon), Color(1.0, 0.6, 0.45))
				effects.slow(0.35)
			effects.dust((e.from as Fighter).pos * Maze.PIXELS, Color(2.2, 1.0, 1.6), 40, 200.0)
			effects.play(&"beat" if e.from == game.me else &"treasure_lost" if e.body == game.me else &"down")
		&"down":
			if e.body.is_big():
				return
			effects.rubble(at, FighterView.COLORS[FighterView.look_of(e.body)][0] if e.body.is_player() else Color("9fb45a"))
			effects.ring(at, Color(1.8, 1.4, 1.0), 70.0)
			if e.body == game.me:
				effects.play(&"fallen")
			elif not (e.body.is_player() and e.get("from") == game.me): # 自分が倒したときは、別の手柄の音が鳴る
				effects.play(&"down" if e.body.is_player() else &"pop", loud)
			elif game.phase == Match.Phase.BRAWL:
				effects.play(&"beat")


## 当たった音。自分が当てられたときは、こもった痛い音。武器の一撃は、武器の重さが分かる音
func _hit_sound(e: Dictionary) -> StringName:
	if e.body == game.me:
		return &"hurt"
	var from: Fighter = e.get("from")
	if from and from.gear:
		match [from.gear.type, from.act]:
			[&"sword", &"slash"]: return &"sword_big" if from.chain == 2 else &"sword"
			[&"mallet", &"hammer"]: return &"mallet"
			[&"bow", &"bow"], [&"bow", &""], [&"bow", &"dash"], [&"bow", &"hook"]: return &"arrow"
	return &"heavy" if e.heavy else &"hit"


func _show_use(e: Dictionary, loud: float) -> void:
	if e.skill == &"hammer" and e.body != game.me: # 相手の槌は、振り下ろす前に気づけるように
		effects.play(&"danger", loud * 0.7)
	var sounds := { &"hammer": &"swing", &"fire": &"fire", &"ice": &"ice", &"orb": &"fire", &"bow": &"bow", &"bomb": &"throw", &"trap": &"throw", &"poison": &"throw", &"boomerang": &"throw", &"spear": &"throw", &"iai": &"guard", &"gravity": &"ice", &"counter": &"guard", &"hook": &"hook", &"dash": &"dash", &"shield": &"guard", &"wind": &"dash", &"wall": &"thud", &"decoy": &"set" }
	if sounds.has(e.skill):
		effects.play(sounds[e.skill], loud * (1.0 if e.body == game.me else 0.6))


## スペシャル。使った人の顔と技の絵を、全員の画面に出す
func _announce_special(e: Dictionary, at: Vector2) -> void:
	var color: Color = ItemsView.SPECIAL_COLORS[e.look]
	hud.praise([_face_icon(e.body, false), _special_icon(e.look)], color)
	effects.play(&"special")
	effects.shake(9.0)
	if _in_hall or maze_view.is_lit(game.world.cell_at(e.x, e.y)):
		effects.flash(at, color, 14.0, 3.0, 0.8)
		for i in 3:
			effects.ring(at, color * 1.8, 90.0 + i * 70.0, 0.4 + i * 0.15)
	if e.body == game.me:
		effects.slow(0.4, 0.3)


func _refresh_gate(gate: Dictionary) -> void:
	for view in maze_view.passage_views:
		if is_same(view.passage, gate.passage):
			view.refresh()


## 中ボスを倒した瞬間。とどめを刺したのが自分なら、時間をゆっくりにしてたたえる
func _praise_boss(e: Dictionary, at: Vector2) -> void:
	if not maze_view.is_lit(game.world.cell_at(e.x, e.y)):
		return
	var color: Color = Boss.KINDS[e.body.boss.kind].glow
	for i in 3:
		effects.ring(at, color, 90.0 + i * 70.0, 0.5 + i * 0.2)
	for x: float in [-24.0, 0.0, 24.0]:
		effects.rubble(at + Vector2(x, 0), Boss.KINDS[e.body.boss.kind].color)
	effects.dust(at, color, 90, 320.0)
	effects.flash(at, Color("ffe0a0"), 14.0, 3.0, 1.0)
	effects.shake(14.0)
	if e.from != game.me:
		effects.play(&"boom", _loudness(Vector2(e.x, e.y)))
	else:
		effects.play(&"boss_down")
		hud.praise([EventMark._draw_crown], Color(1.0, 0.8, 0.4))
		effects.slow(0.7, 0.22)


## 宝を取った瞬間。自分なら時間をゆっくりにしてたたえる
func _praise_treasure(e: Dictionary, at: Vector2) -> void:
	var gold := Color(2.4, 1.9, 0.7)
	if e.body == game.me:
		hud.treasure_got(at)
		for i in 3:
			effects.ring(at, gold, 80.0 + i * 60.0, 0.45 + i * 0.15)
		effects.dust(at, gold, 90, 300.0)
		effects.flash(at, Color("ffe08a"), 13.0, 2.8, 1.1)
		effects.shake(6.0)
		effects.play(&"treasure%d" % clampi(e.count, 1, 3)) # 集めるほど、メロディーが長くなる
		effects.slow(0.5, 0.25)
		return
	if maze_view.is_lit(game.world.cell_at(e.x, e.y)) and _loudness(Vector2(e.x, e.y)) > 0.0:
		effects.ring(at, gold, 70.0)
		effects.dust(at, gold, 30, 160.0)
	effects.play(&"treasure_taken")


# ---- たたえる絵の部品。Glory と Effects.icon に渡す ----

func _face_icon(b: Fighter, down := true) -> Callable:
	return func(on: CanvasItem, at: Vector2, wide: float) -> void: PeopleBar.draw_face(on, at, wide, FighterView.look_of(b), down, b.worn)


func _skill_icon(skill: StringName) -> Callable:
	return func(on: CanvasItem, at: Vector2, wide: float) -> void: SkillIcon.draw(on, skill, at, wide, Skills.color(skill).lightened(0.3))


func _gift_icon(kind: StringName) -> Callable:
	return func(on: CanvasItem, at: Vector2, wide: float) -> void: GiftIcon.draw(on, kind, at, wide)


func _stat_icon(stat: String) -> Callable:
	return func(on: CanvasItem, at: Vector2, wide: float) -> void: StatIcon.draw(on, stat, at, wide, ItemsView.SHARD_COLORS[stat])


func _contest_icon(rule: StringName, color: Color) -> Callable:
	return func(on: CanvasItem, at: Vector2, wide: float) -> void: ContestIcon.draw(on, rule, at, wide, color)


func _perk_icon(perk: StringName) -> Callable:
	return func(on: CanvasItem, at: Vector2, wide: float) -> void: PerkIcon.draw(on, perk, at, wide)


func _special_icon(look: int) -> Callable:
	return func(on: CanvasItem, at: Vector2, wide: float) -> void: PerkIcon.draw_special(on, look, at, wide, ItemsView.SPECIAL_COLORS[look])


func _star_icon(on: CanvasItem, at: Vector2, wide: float) -> void:
	PerkIcon.draw_special(on, game.me.look, at, wide, ItemsView.SPECIAL_COLORS[game.me.look])


## 宝箱の中身の絵。武器は、自分の武器種の形で見える
func _chest_icon(c: Dictionary) -> Callable:
	return func(on: CanvasItem, at: Vector2, wide: float) -> void:
		var icon := game.icon_of(game.me, c.skill)
		SkillIcon.draw(on, icon[0], at, wide * icon[1], game.color_of(c.skill).lightened(0.25))


func _coin_icon(on: CanvasItem, at: Vector2, wide: float) -> void:
	on.draw_circle(at, wide / 2.0, Color("f7cf6a"))
	on.draw_circle(at, wide * 0.32, Color("b8842a"))
