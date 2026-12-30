extends SceneTree
## 遊べる街からダンジョンに潜り、帰って換金するまでの検査。2回続けて潜る。
## 使い方: godot --headless --fixed-fps 60 --path . --script tests/test_play_maze.gd

var failed := false
var play: Play


func check(ok: bool, text: String) -> void:
	failed = failed or not ok
	print("OK " if ok else "失敗 ", text)


func until(what: Callable, most := 1200) -> bool:
	for i in most:
		if what.call():
			return true
		await process_frame
	return what.call()


func press(action: StringName, frames := 2) -> void:
	Input.action_press(action)
	for i in frames:
		await process_frame
	Input.action_release(action)
	await process_frame


func _initialize() -> void:
	seed(11)
	play = Play.new()
	root.add_child(play)
	await process_frame
	await process_frame
	await until(func() -> bool: return play.card.iris >= 1.0)
	for turn in 2:
		print("%d回目" % (turn + 1))
		await dive(turn)
	print("ダンジョンの通しの検査 ", "失敗あり" if failed else "すべてOK")
	root.remove_child(play)
	play.free()
	quit()


func dive(turn: int) -> void:
	var town := play.town
	while not play.maze.loom.finished: # 検査は実際の時間よりずっと速く進むので、裏の仕事が終わるのを待つ
		OS.delay_msec(20)
		await process_frame
	var maze := play.maze
	var money := PlayState.money
	town.me.position = Vector3(0, 0, 4.3)
	town.me.way = Vector2(0, -1)
	await process_frame
	var want := posmod(turn * 2, 3) # 1回目は2分、2回目は3分
	for i in 3:
		if PlayState.length != want:
			await press(&"melee")
	check(PlayState.length == want, "穴のふちで、長さを%sに替えられる" % DiveRun.LENGTH_NAMES[want])
	await press(&"ui_accept")
	check(town.state == PlayTown.LEAP, "穴のふちで決定すると、飛び込む")
	check(await until(func() -> bool: return play.now == maze and maze.state == PlayMaze.SHAFT), "縦穴の場面になる")
	check(await until(func() -> bool: return maze.state == PlayMaze.ROAM, 400000), "着地して、動けるようになる")
	var run := maze.run
	var me := run.me
	check(run.treasures.filter(func(t: Dictionary) -> bool: return t.at == Hunt.At.FLOOR).size() == DiveRun.AT_START, "宝が%d個置いてある" % DiveRun.AT_START)
	check(absf(run.left - DiveRun.LENGTHS[want] * 3600.0) < 30.0 and run.treasures.size() == run.total() and run.plan.size() == HuntEvents.per_round(run), "選んだ長さで始まる（残り%d秒、出来事%d回、宝は全部で%d個）" % [run.left / 60, run.plan.size(), run.treasures.size()])
	# 本物のボタンで動くか
	var from := me.x
	await press(&"left", 25)
	await press(&"right", 25)
	check(absf(me.vx) >= 0.0 and me.face == 1, "左右のキーで向きが変わる（%.1f → %.1f）" % [from, me.x])
	await until(func() -> bool: return me.on_ground)
	var y := me.y
	await press(&"jump", 8)
	check(me.y < y - 0.5 or me.vy < 0.0, "ジャンプで上がる")
	await until(func() -> bool: return me.on_ground)
	await press(&"melee")
	check(me.since_attack < 30, "攻撃のキーで剣を振る")
	await until(func() -> bool: return me.act == &"" and me.stun <= 0)
	await press(&"magic1")
	check(me.cooldown.get(me.hands[1], 0) > 0, "スキルのキーでスキルが出る")
	Input.action_press(&"map")
	await until(func() -> bool: return maze.hud.map >= 1.0, 60)
	check(maze.hud.map >= 1.0, "地図は、押している間だけ開く")
	Input.action_release(&"map")
	await press(&"pause")
	var left := run.left
	for i in 30:
		await process_frame
	check(maze.paused and run.left == left, "一時停止の間は、時間が進まない")
	await press(&"pause")
	# 宝を2つ、目の前に置いて取る
	for t in run.treasures.filter(func(o: Dictionary) -> bool: return o.at == Hunt.At.FLOOR).slice(0, 2):
		run.put_treasure(t, me.safe_cell)
		me.reset(run._feet_at(me.safe_cell))
		await until(func() -> bool: return t.at == Hunt.At.HELD, 60)
	check(me.treasures == 2, "宝を2つ取れる")
	me.is_cpu = true # あとはCPUに代わりに動いてもらう
	check(await until(func() -> bool: return maze.loom.finished and maze.loom._parts.size() > 250, 6000), "迷宮が全部組み終わる（%d個）" % maze.loom._parts.size())
	var seen := {}
	for lap in 3: # 探索 → 試合 → 買い物 を3回
		check(await until(func() -> bool: return maze.state == PlayMaze.FIGHT, 16000), "%d回目の探索のあと、試合になる（%s）" % [lap + 1, Contest.RULES[run.rule].name])
		seen[run.rule] = true
		check(maze.arena.visible == (run.rule != &"flags") and (run.maze == run.world) == (run.rule == &"flags"), "  試合の場所が合っている")
		if run.rule == &"flags":
			check(run.world != run._other.world and run.world.rooms != run._other.world.rooms, "  旗取りは、探索とは別の迷宮")
		var before := me.coins
		check(await until(func() -> bool: return maze.state == PlayMaze.RESULT, 8000), "  試合が終わる（成績 %s）" % str(run.players.map(func(o: Fighter) -> int: return o.tally)))
		check(me.coins == before + run.prizes[0], "  賞金 %d がもらえる" % run.prizes[0])
		if lap == 2:
			break
		check(await until(func() -> bool: return maze.state == PlayMaze.SHOP and maze.hud.shop >= 1.0), "  買い物の紙が出る（コイン %d、値段 %d）" % [me.coins, Vendor.price(me)])
		var had := me.perks.size()
		var purse := me.coins
		if maze.hud.cursor < 3:
			await press(&"left")
			var cost := Vendor.price(me)
			await press(&"ui_accept")
			check(me.perks.size() == had + 1 and me.coins == purse - cost, "  パッシブを1つ買える（%s）" % me.perks[-1])
		else:
			await press(&"ui_accept")
			check(me.perks.size() == had and me.coins == purse, "  買わずに進める")
		check(await until(func() -> bool: return maze.state == PlayMaze.ROAM and run.round_now == lap + 2), "  つぎの探索が始まる（床の宝 %d個）" % run.treasures.filter(func(t: Dictionary) -> bool: return t.at == Hunt.At.FLOOR).size())
		check(not maze.arena.visible and run.maze == run.world and run.world == maze.loom.run.world, "  元の迷宮に戻っている")
	check(seen.size() == 3, "3つのルールが1回ずつ来た")
	check(await until(func() -> bool: return maze.state == PlayMaze.RISE, 3000), "最後の試合のあと、街へ上がる")
	var held := run.loot_of(me).size()
	check(await until(func() -> bool: return play.now == town and town.state == PlayTown.BACK), "街の穴から帰ってくる")
	check(PlayState.haul.loot.size() == held, "持っていた宝%d個を、そのまま持ち帰る" % held)
	var guild := play.guild
	check(await until(func() -> bool: return play.now == guild), "ギルドの窓口へ")
	var gain := 0
	await until(func() -> bool: return guild.state != PlayGuild.LINE and guild.ask >= 1.0 or guild.state == PlayGuild.RESULT)
	if guild.state == PlayGuild.CHOOSE:
		if held > 0 and turn == 0: # 1つは部屋に飾る
			await press(&"left")
			await press(&"ui_accept")
			check(guild.loot[-1].keep, "宝を選んで、部屋に飾ることにできる")
			await press(&"right")
		gain = guild.worth()
		await press(&"ui_accept")
	check(await until(func() -> bool: return guild.done(), 2000), "結果の紙が出る")
	check(guild.sum == gain and PlayState.money == money + gain, "お金が %d 増えて %d になる" % [gain, PlayState.money])
	await press(&"ui_accept")
	check(await until(func() -> bool: return play.now == town and not town.busy and town.state == PlayTown.WALK_ABOUT), "街に戻って歩ける")
	var at := town.me.position
	await press(&"down", 20)
	check(town.me.position.distance_to(at) > 0.5, "ギルドの前から歩き出せる")
	check(town._folks.all(func(o: Doll) -> bool: return o.visible) and not town._crowd[0].visible, "街の人が元に戻っている")
