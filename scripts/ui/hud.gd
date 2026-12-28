class_name Hud
extends CanvasLayer
## 試合中の画面。時計、みんなの様子、体力、技の枠、小さな地図。
## 文字は「読めないと困るもの」だけにする: 時間、ボタン、拾うか決めるための性能と効果、復活までの秒数、扉の開け方。
## それ以外（見つけた、取った、倒した、名前など）は、絵と動きと音で伝える。

var game: Match

var _told := {}   ## 効果を説明したことのある技。説明は初めて手に入れたときだけ
var _banner_tween: Tween

@onready var _clock: Label = $Clock
@onready var _title: Label = $Title    ## 数字だけ。決戦までと、復活までの秒数
@onready var _hint: Label = $Hint
@onready var _banner: Label = $Banner
@onready var _bar: SkillBar = $SkillBar
@onready var _map: MiniMap = $MiniMap
@onready var _boss: BossBar = $BossBar
@onready var _event: EventMark = $EventMark
var _treasures := TreasureBar.new()
var _people := PeopleBar.new()
var _glory := Glory.new()
var _build := BuildBar.new()
var _blackout := Blackout.new()


func _ready() -> void:
	for part: Control in [_treasures, _people, _build, _glory]:
		part.set_anchors_preset(Control.PRESET_FULL_RECT)
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(part)
		move_child(part, _event.get_index())
	move_child(_build, _map.get_index()) # 大きな地図を開いても、パッシブの説明が読めるように手前に出す
	_blackout.set_anchors_preset(Control.PRESET_FULL_RECT)
	_blackout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_blackout)
	move_child(_blackout, 0) # 時計や技の枠は、暗闇でも見える


func setup(match_game: Match, view: MazeView) -> void:
	game = match_game
	_title.text = ""
	_banner.modulate.a = 0.0
	_bar.game = game
	_boss.game = game
	_event.game = game
	_people.game = game
	_treasures.setup(game)
	_build.setup(game)
	_blackout.game = game
	_glory.clear()
	_map.setup(game, view)


## 初めて手に入れた技の、名前と効果
func teach(skill: StringName, title_text: String, text: String, color: Color) -> void:
	if _told.has(skill):
		return
	_told[skill] = true
	if _banner_tween:
		_banner_tween.kill()
	_banner.text = "%s\n%s" % [title_text, text]
	_banner.add_theme_color_override("font_color", color.lightened(0.35))
	_banner_tween = create_tween()
	_banner_tween.tween_property(_banner, "modulate:a", 1.0, 0.15)
	_banner_tween.tween_interval(2.4)
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.5)


## 大きな手柄をたたえる。icons は、描く先・位置・大きさを受け取って描く関数
func praise(icons: Array, color: Color) -> void:
	_glory.play(icons, color)


func is_praising() -> bool:
	return _glory.is_showing()


## 取った宝が、画面の上の列へ飛んでいく
func treasure_got(at: Vector2) -> void:
	_treasures.fly(get_viewport().get_canvas_transform() * at)


func toggle_map() -> void:
	_map.large = not _map.large


func is_map_open() -> bool:
	return _map.is_large()


func tick() -> void:
	var seconds := ceili(game.left / 60.0)
	var fighting := game.phase == Match.Phase.EXPLORE or game.phase == Match.Phase.BRAWL
	_clock.text = "%d:%02d" % [seconds / 60, seconds % 60] if fighting else ""
	_clock.modulate = Color("ff9a76") if seconds <= 30 else Color.WHITE
	_clock.pivot_offset = _clock.size / 2.0 # 残りが少なくなると、1秒ごとに脈打つ
	_clock.scale = Vector2.ONE * (1.0 + 0.3 * (game.left % 60) / 60.0) if seconds <= 30 and fighting else Vector2.ONE
	_count_down()
	_hint.text = _hint_text() if not _build.detailed else ""
	_map.visible = game.phase == Match.Phase.EXPLORE or game is Hunt and game.maze == game.world
	_build.detailed = _map.visible and _map.is_large()
	_bar.queue_redraw()


## 真ん中の大きな数字
func _count_down() -> void:
	var frames := game.left if game.phase == Match.Phase.READY else game.me.dead if game.me.hp <= 0.0 and (game.phase == Match.Phase.EXPLORE or game is Hunt and game.phase == Match.Phase.BRAWL and (game as Hunt).rule != &"brawl") else 0
	_title.text = str(ceili(frames / 60.0)) if frames > 0 else ""
	_title.modulate.a = 1.0
	_title.pivot_offset = _title.size / 2.0
	_title.scale = Vector2.ONE * (1.2 + 0.5 * fposmod(frames, 60.0) / 60.0)


func _hint_text() -> String:
	var me := game.me
	if me.hp <= 0.0:
		return ""
	if game is Hunt and game.phase == Match.Phase.READY: # ルールは、読まないと動けない
		var rule: Dictionary = Contest.RULES[(game as Hunt).rule]
		return "%s\n%s" % [rule.name, rule.text]
	if game is Hunt and me.on_orb.is_empty():
		return ""
	if not me.on_orb.is_empty() and game is Hunt:
		return _compare_text(me)
	if not me.on_orb.is_empty():
		var kind := Skills.kind(me.on_orb.skill)
		var names := PackedStringArray()
		for i in Skills.HANDS.size():
			if Skills.HANDS[i] == kind:
				names.append(Buttons.label(Buttons.ACTIONS[i]))
		return "%s　%s\n%s" % [Skills.title(me.on_orb.skill, me.on_orb.star), Skills.TABLE[me.on_orb.skill].text, _swap_key("・".join(names))]
	if game.phase == Match.Phase.EXPLORE:
		for g in game.all_gates:
			var gap := me.pos.distance_to(game.world.center(g.passage.middle))
			if g.open or gap > 4.5:
				continue
			if g.round > game.round_now:
				return "第%dラウンドで開けられる" % g.round
			return { Maze.CRACK: "ひびの壁: 近接で壊せる", Maze.SEAL: "封印: 魔法で解ける", Maze.TARGET: "同じ印の的を、投擲で撃つと開く" }[g.kind]
	return ""


## モードBで足元の武器や魔法の、今のものとの違い
func _compare_text(me: Fighter) -> String:
	var o := me.on_orb
	var arm := Skills.kind(o.skill) == Skills.ARM
	var text: String = Arms.compare(me.gear, o.skill, o.star) if arm else game.about(o.skill)
	var keys := Buttons.label(&"melee") if arm else "%s・%s" % [Buttons.label(&"magic1"), Buttons.label(&"magic2")]
	return "%s　%s\n%s" % [game.label(me, o.skill, o.star), text, _swap_key(keys)]


func _swap_key(button: String) -> String:
	return "[ %s ] 持ち替える" % button
