extends SceneTree
## 命中時の停止と入力保持を確認する。ダメージや移動を演出が変えないことも確認。
## godot --headless --path . --script tests/test_action_feel.gd

var failed := false


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var battle := Battle.new()
	var attacker := Fighter.new()
	attacker.place(10, 10)
	var target := Fighter.new()
	target.place(11, 10)
	battle.me = attacker
	battle.bodies.assign([attacker, target])
	check(battle.hit(attacker, target, 4.0, 4.0) == Battle.Hit.DONE, "軽い攻撃が当たらない")
	check(target.hp == 96.0 and target.stun == 10, "軽い攻撃のダメージ・硬直が変わった")
	check(battle.stop == Battle.HITSTOP_LIGHT, "軽い攻撃のヒットストップが違う")
	check(battle.events.any(func(e: Dictionary) -> bool: return e.what == &"hurt"), "命中演出の通知がない")
	battle.events.clear()
	battle.stop = 0
	target.invincible = 1
	check(battle.hit(attacker, target, 30.0, 17.0) == Battle.Hit.MISS, "無敵を無視した")
	check(battle.stop == 0 and battle.events.is_empty() and target.hp == 96.0, "空振りで止める・光らせる・傷つける処理が出た")
	target.invincible = 0
	target.hp = 100
	check(battle.hit(attacker, target, 30.0, 17.0) == Battle.Hit.DONE, "重い攻撃が当たらない")
	check(target.hp == 70.0 and target.push == 17.0 and target.stun == 24, "重い攻撃の性能が変わった")
	check(battle.stop == Battle.HITSTOP_HEAVY and battle.stop > Battle.HITSTOP_LIGHT, "重い攻撃の停止が区別されていない")
	battle.stop = 0
	battle.me = Fighter.new()
	battle.me.place(100, 100)
	target.hp = 100
	battle.hit(attacker, target, 4.0, 4.0)
	check(battle.stop == 0, "遠くの戦闘でゲームを止めた")
	battle.bodies.clear()
	battle.me = null

	var game := Match.create(Stock.random_map(0), { people = 2, rounds = 1, minutes = 0.5, seed = 1 })
	game.me.act = &""
	game.me.cooldown.clear()
	game.stop = 2
	var before := game.me.pos
	var time_before := game.left
	var keys := Mover.Keys.new()
	keys.skill = &"slash"
	game.tick(keys)
	keys.clear()
	game.tick(keys)
	check(game.me.pos == before and game.left == time_before and game.me.act == &"", "停止中に移動・試合時間・攻撃が進んだ")
	game.tick(keys)
	check(game.me.act == &"slash", "ヒットストップ中に押した技が消えた")
	game.dispose()
	print("アクションの手応え: ", "失敗あり" if failed else "軽/重の停止・空振り・既存ダメージ/硬直・遠方戦闘・入力保持 すべてOK")
	quit(1 if failed else 0)
