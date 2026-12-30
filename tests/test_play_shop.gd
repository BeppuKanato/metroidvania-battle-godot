extends SceneTree
## 遊べる街の道具屋の検査。店に入る、選ぶ、買う、持ち替える、出る。買った物を持って潜れるか。
## 使い方: godot --headless --fixed-fps 60 --path . --script tests/test_play_shop.gd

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


func press(action: StringName) -> void:
	Input.action_press(action)
	await process_frame
	await process_frame
	Input.action_release(action)
	await process_frame


## 矢印キーだけで、その品物まで動かす
func go(id: String) -> void:
	var shop := play.town.shop
	var want := Shops.WARES.find(id)
	for i in 24:
		if shop.cursor == want:
			return
		if shop.cursor / 8 != want / 8 and not (want < 16 and shop.cursor % 8 > 5 and shop.cursor / 8 == 2 and false):
			await press(&"down" if shop.cursor / 8 < want / 8 else &"up")
		else:
			await press(&"right" if shop.cursor % 8 < want % 8 else &"left")


func _initialize() -> void:
	seed(4)
	play = Play.new()
	root.add_child(play)
	await process_frame
	await until(func() -> bool: return play.card.iris >= 1.0 and not play.now.busy)
	var town := play.town
	var shop := town.shop
	town.stand_at(&"tools")
	await process_frame
	await press(&"ui_accept")
	check(town.state == PlayTown.SHOP, "店の前で決定すると、棚を見る")
	check(await until(func() -> bool: return shop.cursor >= 0), "持っている武器から選び始める（%s）" % Shops.WARES[maxi(0, shop.cursor)])
	var money := PlayState.money
	await press(&"ui_accept")
	check(PlayState.money == money and PlayState.arm == "sword_std", "もう持っている物では、何も起きない")
	await go("mallet_heavy")
	check(Shops.WARES[shop.cursor] == "mallet_heavy", "矢印キーで選べる")
	await press(&"magic1")
	check(PlayState.money == money and PlayState.skills == [&"fire", &"shield"], "買っていない物は、スキルのボタンで持てない")
	await press(&"ui_accept")
	check(PlayState.money == money - 80 and PlayState.arm == "mallet_heavy", "買うと80減って、そのまま持つ")
	await press(&"ui_accept")
	check(PlayState.money == money - 80, "2回は買えない")
	await go("wind")
	await press(&"ui_accept")
	check(PlayState.skills == [&"wind", &"shield"], "スキルは、先に持った方と入れ替わる")
	await go("ice")
	await press(&"ui_accept")
	check(PlayState.skills == [&"wind", &"ice"], "次は、もう片方と入れ替わる")
	await press(&"magic1")
	check(PlayState.skills == [&"ice", &"wind"], "ボタンで、枠を入れ替えられる")
	await go("fire")
	await press(&"magic2")
	check(PlayState.skills == [&"ice", &"fire"] and PlayState.money == money - 240, "前に買った物は、好きな枠に、ただで持てる")
	PlayState.money = 79
	await go("bow_std")
	await press(&"ui_accept")
	check(PlayState.money == 79 and not PlayState.owned.has("bow_std"), "お金が足りないと買えない")
	PlayState.money = 5000
	for id: String in Shops.WARES: # 全部買って、全部を少しずつ試す
		await go(id)
		if not PlayState.owned.has(id):
			await press(&"ui_accept")
		for i in 150:
			await process_frame
	check(PlayState.owned.size() == 22 and PlayState.money == 5000 - 80 * 16, "22個全部を、選んで買って試せる（残り %d）" % PlayState.money)
	await go("bow_heavy")
	await press(&"ui_accept")
	await press(&"pause")
	check(await until(func() -> bool: return town.state == PlayTown.WALK_ABOUT, 80) and town.me.visible and not shop._me.visible, "店を出て、街に戻る")
	check(not town.land.blocked(Vector2(town.me.position.x, town.me.position.z)), "出た所が、物の中ではない")
	var at := town.me.position
	Input.action_press(&"down")
	for i in 20:
		await process_frame
	Input.action_release(&"down")
	check(town.me.position.distance_to(at) > 0.5, "そのまま歩き出せる")
	await all_kits()
	await dive()
	print("道具屋と持ち物の検査 ", "失敗あり" if failed else "すべてOK")
	root.remove_child(play)
	play.free()
	quit(1 if failed else 0)


## 12本の武器と10個のスキルを、全部ダンジョンで使ってみる
func all_kits() -> void:
	var run := DiveRun.start(Stock.random_map(3), 3, [&"fire", &"shield"], Stock.random_map(4))
	var spells := Shops.WARES.filter(func(w: String) -> bool: return not w.contains("_"))
	var bad := []
	var i := 0
	for id: String in Shops.WARES:
		if not id.contains("_"):
			continue
		var two: Array[StringName] = [StringName(spells[i % 10]), StringName(spells[(i + 1) % 10])]
		i += 1
		run.set_kit(id, two)
		var part := id.split("_")
		var right: Arms.Gear = Arms.make(StringName(part[0]), StringName("arm_" + part[1]), 0)
		if run.me.gear.power != right.power or run.me.gear.reach != right.reach or run.me.gear.risk != right.risk:
			bad.append(id)
		for want: StringName in [&"h0", &"h1", &"h2"]:
			run.me.reset(run._feet_at(run.me.safe_cell))
			run.me.hp = run.me.max_hp
			run.me.cooldown.clear()
			run.events.clear()
			var used := false
			for f in 90:
				var k := Mover.Keys.new()
				k.skill = want if not used else &""
				run.tick(k)
				used = used or run.events.any(func(e: Dictionary) -> bool: return e.what == &"use" and e.body == run.me)
				run.events.clear()
			if not used:
				bad.append("%s %s" % [id, want])
	check(bad.is_empty(), "武器12本とスキル10個が、全部ダンジョンで使える %s" % [bad])
	run.dispose()


func dive() -> void:
	var town := play.town
	var maze := play.maze
	while not maze.loom.finished:
		OS.delay_msec(20)
		await process_frame
	town.me.position = Vector3(0, 0, 4.3)
	await process_frame
	await process_frame
	check(town._ready_card.arm_name == "剛弓", "穴のふちの紙に、持っている武器が出る")
	await press(&"ui_accept")
	check(await until(func() -> bool: return maze.state == PlayMaze.ROAM, 400000), "潜れる")
	var me := maze.run.me
	check(me.gear.type == &"bow" and me.gear.variant == &"arm_heavy" and [me.hands[1], me.hands[2]] == Array(PlayState.skills), "選んだ武器とスキルを持っている（%s）" % [me.hands])
	check(maze._armed[0] == "bow_heavy" and maze.hud.arm == &"bow" and maze.hud.arrows == 3, "手にも表示にも出ている")
	var same := true
	for i in 4:
		same = same and maze._armed[i].begins_with(String(maze.run.players[i].gear.type))
	check(same, "ほかの3人も、本当に使っている武器を手に持つ %s" % [maze._armed.values()])
	for i in 3:
		await until(func() -> bool: return me.act == &"" and me.cooldown.get(&"bow", 0) <= 0, 300)
		await press(&"melee")
	await until(func() -> bool: return me.reload > 0, 200)
	check(me.arrows == 0 and me.reload > 0 and maze.hud.reload > 0.0, "3本で撃ち切ると、表示も撃てない間になる")
