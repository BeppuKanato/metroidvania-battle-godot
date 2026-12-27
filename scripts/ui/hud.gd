class_name Hud
extends CanvasLayer
## 試合中の画面の文字。時計、みんなの様子、体力、技の枠、お知らせ、小さな地図。

var game: Match

var _news: Array[Dictionary] = []  ## { text, left }
var _tween: Tween
var _banner_tween: Tween
var _praise_tween: Tween

@onready var _clock: Label = $Clock
@onready var _people: RichTextLabel = $People
@onready var _title: Label = $Title
@onready var _hint: Label = $Hint
@onready var _feed: Label = $Feed
@onready var _banner: Label = $Banner
@onready var _bar: SkillBar = $SkillBar
@onready var _map: MiniMap = $MiniMap
@onready var _boss: BossBar = $BossBar
@onready var _event: EventMark = $EventMark
@onready var _praise: Label = $Praise
var _treasures := TreasureBar.new()


func _ready() -> void:
	_treasures.set_anchors_preset(Control.PRESET_FULL_RECT)
	_treasures.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_treasures)
	move_child(_treasures, _event.get_index())


func setup(match_game: Match, view: MazeView) -> void:
	game = match_game
	_news.clear()
	_title.modulate.a = 0.0
	_banner.modulate.a = 0.0
	_bar.game = game
	_boss.game = game
	_event.game = game
	_treasures.game = game
	_praise.modulate.a = 0.0
	_map.setup(game, view)


func news(text: String) -> void:
	_news.append({ text = text, left = 240 })
	if _news.size() > 4:
		_news.pop_front()


## 画面の真ん中の大きな文字
func title(text: String, seconds: float, lift := 0.0) -> void:
	if _tween:
		_tween.kill()
	_title.offset_top = -40.0 - lift # 上へずらす。見せたいものに重ならないように
	_title.offset_bottom = 40.0 - lift
	_title.text = text
	_title.scale = Vector2.ONE * 1.15
	_title.pivot_offset = _title.size / 2.0
	_tween = create_tween()
	_tween.tween_property(_title, "modulate:a", 1.0, 0.25)
	_tween.parallel().tween_property(_title, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(seconds)
	_tween.tween_property(_title, "modulate:a", 0.0, 0.5)


## 手に入れた技の名前と説明
func banner(title_text: String, text: String, color: Color) -> void:
	if _banner_tween:
		_banner_tween.kill()
	_banner.text = "%s\n%s" % [title_text, text]
	_banner.add_theme_color_override("font_color", color.lightened(0.35))
	_banner_tween = create_tween()
	_banner_tween.tween_property(_banner, "modulate:a", 1.0, 0.15)
	_banner_tween.tween_interval(2.4)
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.5)


## 大きな手柄をたたえる。上の行が何をしたか、下の行が何を得たか
func praise(deed: String, gained: String, color: Color) -> void:
	if _praise_tween:
		_praise_tween.kill()
	_praise.add_theme_font_size_override("font_size", 38 if gained.length() < 18 else 30)
	_praise.text = deed + ("\n" + gained if gained else "")
	_praise.add_theme_color_override("font_color", color)
	_praise.pivot_offset = _praise.size / 2.0
	_praise.scale = Vector2.ONE * 1.6
	_title.modulate.a = 0.0 # 重ならないように、ほかの大きな文字は消す
	if _tween:
		_tween.kill()
	_praise.modulate.a = 1.0
	_praise_tween = create_tween()
	_praise_tween.tween_property(_praise, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_praise_tween.tween_interval(1.9)
	_praise_tween.tween_property(_praise, "modulate:a", 0.0, 0.5)


func toggle_map() -> void:
	_map.large = not _map.large


func tick() -> void:
	var seconds := ceili(game.left / 60.0)
	var fighting := game.phase == Match.Phase.EXPLORE or game.phase == Match.Phase.BRAWL
	_clock.text = "%d:%02d" % [seconds / 60, seconds % 60] if fighting else ""
	_clock.modulate = Color("ff9a76") if seconds <= 30 else Color.WHITE
	_write_people()
	for n in _news:
		n.left -= 1
	_news = _news.filter(func(n: Dictionary) -> bool: return n.left > 0)
	_feed.text = "\n".join(_news.map(func(n: Dictionary) -> String: return n.text))
	_hint.text = _hint_text()
	_map.visible = game.phase == Match.Phase.EXPLORE
	_bar.queue_redraw()


func _write_people() -> void:
	var lines := PackedStringArray()
	if game.rounds > 1:
		lines.append("第%d / %dラウンド" % [game.round_now, game.rounds])
	for b in game.players:
		var state := "体力%d" % ceili(b.hp) if game.phase == Match.Phase.BRAWL else "技%d" % b.skills().size()
		if game is Hunt: # 宝の数。3個以上は居場所が見えている印
			state = "体力%d　宝%d個" % [ceili(b.hp), b.treasures] if game.phase == Match.Phase.BRAWL else "宝%d個%s" % [b.treasures, "　居場所が見える" if b.treasures >= Hunt.SHOWN_FROM and game.phase == Match.Phase.EXPLORE else ""]
		var line := "[color=#%s]■[/color] %s　%s　%d点" % [FighterView.COLORS[b.id][1].to_html(false), b.name, state, b.points]
		if game is Hunt:
			line = "[color=#%s]■[/color] %s　%s" % [FighterView.COLORS[b.id][1].to_html(false), b.name, state]
		lines.append(line if b.hp > 0.0 else "[color=#8a9593]%s[/color]" % line)
	var text := "\n".join(lines)
	if _people.text != text:
		_people.text = text


func _hint_text() -> String:
	var me := game.me
	if me.hp <= 0.0:
		return "あと%d秒で復活" % ceili(me.dead / 60.0) if game.phase == Match.Phase.EXPLORE else "脱落。決着まで見届けよう" if game.phase == Match.Phase.BRAWL else ""
	if not me.on_orb.is_empty() and game is Hunt:
		return _compare_text(me)
	if not me.on_orb.is_empty():
		var kind := Skills.kind(me.on_orb.skill)
		var names := PackedStringArray()
		for i in Skills.HANDS.size():
			if Skills.HANDS[i] == kind:
				names.append(Buttons.label(Buttons.ACTIONS[i]))
		return "「%s」と入れ替える: %s" % [Skills.title(me.on_orb.skill, me.on_orb.star), " か ".join(names)]
	if game.phase == Match.Phase.EXPLORE:
		for g in game.all_gates:
			var gap := me.pos.distance_to(game.world.center(g.passage.middle))
			if g.open or gap > 4.5:
				continue
			if g.round > game.round_now:
				return "第%dラウンドで開けられる" % g.round
			return { Maze.CRACK: "ひびの壁: 近接で壊せる", Maze.SEAL: "封印: 魔法で解ける", Maze.TARGET: "同じ印の的を、投擲で撃つと開く" }[g.kind]
	return ""


## モードBで足元の武器や魔法を、今のものと見比べる
func _compare_text(me: Fighter) -> String:
	var o := me.on_orb
	var arm := Skills.kind(o.skill) == Skills.ARM
	var slot := 0 if arm else 1
	var button := Buttons.label(&"melee" if arm else &"magic1")
	var now := game.label(me, me.hands[slot], me.star(me.hands[slot]))
	var text: String = Arms.compare(me.gear, o.skill, o.star) if arm else Skills.TABLE[o.skill].text
	return "%s → %s（%s）　%s: 持ち替える" % [now, game.label(me, o.skill, o.star), text, button]
