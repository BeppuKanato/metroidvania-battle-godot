extends SceneTree
## 試合の順位に、4人が1回ずつ入るかを確かめる。画面は描かない。
## 使い方: godot --headless --path . --script tests/test_brawl_places.gd -- 通す回数（なければ12）

const SKILLS := [&"fire", &"shield"]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var bad := PackedStringArray()
	var fights := 0
	for n in (int(args[0]) if args.size() > 0 else 12):
		var run := DiveRun.start(Stock.random_map(n), n + 1, SKILLS, Stock.random_map(n + 500))
		run.me.is_cpu = true
		var keys := Mover.Keys.new()
		while run.phase != Match.Phase.END and run.frame < 60 * 60 * 12:
			run.events.clear()
			if run.phase == Match.Phase.EXPLORE and run.left > 60 * 40: # 探索は40秒に縮める
				run.left = 60 * 40
			if run.phase == Match.Phase.SHOP:
				_look(run, n, bad)
				fights += 1
				run.next_round()
			run.tick(keys)
		_look(run, n, bad)
		fights += 1
	# 同じ人が2回倒されても、1回しか数えない
	var one := DiveRun.start(Stock.random_map(1), 1, SKILLS, Stock.random_map(2))
	one.rules.assign([&"brawl", &"flags", &"crown"])
	one.rule = &"brawl"
	one._to_hall()
	one.phase = Match.Phase.BRAWL
	for b: Fighter in [one.players[1], one.players[1], one.players[2], one.players[3], one.players[1]]:
		b.hp = 0.0
		one._on_down(b, one.players[0])
	one._finish_brawl()
	if one.places.size() != 4 or one.places[0] != one.players[0]:
		bad.append("2回倒された人がいると、順位が%d人になる" % one.places.size())
	for line in bad:
		print("失敗 ", line)
	print("試合の順位 %d試合 %s" % [fights, "すべてOK" if bad.is_empty() else "失敗あり"])
	quit(0 if bad.is_empty() else 1)


func _look(run: DiveRun, n: int, bad: PackedStringArray) -> void:
	var ids := {}
	for b in run.places:
		ids[b.id] = true
	if run.places.size() != 4 or ids.size() != 4:
		bad.append("%d番の%d回目（%s）の順位が%d人" % [n, run.round_now, run.rule, run.places.size()])
