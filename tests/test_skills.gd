extends SceneTree
## 15種類の技が、どれも「敵に当たる」「自分の種類の道を開ける」「ほかの種類の道は開けない」かを確かめる。
## 使い方: godot --headless --path . --script tests/test_skills.gd

var failed := false


func _init() -> void:
	for skill in Skills.collectable():
		var hurt := _hurts(skill)
		var opens := PackedStringArray()
		for kind: StringName in [Maze.CRACK, Maze.SEAL, Maze.TARGET]:
			if _opens(skill, kind):
				opens.append(kind)
		var want: String = { Skills.MELEE: "crack", Skills.MAGIC: "seal", Skills.THROW: "target" }[Skills.kind(skill)]
		var ok := ",".join(opens) == want and (hurt > 0.0 or skill in [&"counter", &"gravity"])
		failed = failed or not ok
		print("%s %s: 与えたダメージ %.0f、開けた道 %s" % ["OK" if ok else "失敗", Skills.title(skill), hurt, ",".join(opens)])
	_check_pairs()
	print("技の検査 ", "失敗あり" if failed else "すべてOK")
	quit(1 if failed else 0)


## 広い部屋に、2人だけを置く
func _stage() -> Battle:
	var battle := Battle.new()
	battle.maze = Maze.hall()
	for i in 2:
		var b := Fighter.new()
		b.id = i
		b.maze = battle.maze
		b.reset(Vector2(17.0 + i * 1.6, 22.55))
		battle.bodies.append(b)
	battle.me = battle.bodies[0]
	return battle


func _run(battle: Battle, frames: int) -> void:
	for i in frames:
		battle.stop = 0
		for b in battle.bodies.duplicate():
			battle.move_body(b, battle.idle)
		battle.move_shots()


func _hurts(skill: StringName) -> float:
	var battle := _stage()
	var a := battle.bodies[0]
	var b := battle.bodies[1]
	if skill in [&"bomb", &"poison"]:
		b.place(22, 22.55)
	elif skill == &"trap":
		b.place(30, 22.55)
	a.hands[Skills.HANDS.find(Skills.kind(skill))] = skill
	_run(battle, 5)
	if not battle.use(a, skill):
		return -1.0
	_run(battle, 60)
	if skill == &"trap": # 効くまで待ってから踏む
		b.place(battle.zones[0].x, 22.55)
	_run(battle, 240)
	return b.max_hp - b.hp


func _opens(skill: StringName, kind: StringName) -> bool:
	var battle := _stage()
	battle.bodies.remove_at(1)
	var a := battle.bodies[0]
	var maze := battle.maze
	var cells := PackedInt32Array()
	for y in 3:
		for x in 2:
			cells.append((20 + y) * maze.width + 21 + x)
	var gate := { kind = kind, cells = cells, x = 22.0, y = 21.5, open = false, passage = {}, round = 1 }
	if kind == Maze.TARGET:
		gate.x = 19.5
		gate.y = 17.5
	else:
		maze.set_shut(cells, true)
	battle.gates.append(gate)
	a.hands[Skills.HANDS.find(Skills.kind(skill))] = skill
	if kind == Maze.TARGET: # 的は天井近くなので、少し離れて狙う
		a.place(14.5, 22.55)
	else:
		a.place(19.5, 22.55)
	_run(battle, 5)
	battle.use(a, skill)
	_run(battle, 200)
	return gate.open


func _expect(ok: bool, text: String) -> void:
	failed = failed or not ok
	print("OK " if ok else "失敗 ", text)


## 組み合わせと、技ごとの約束
func _check_pairs() -> void:
	var battle := _stage()
	var a := battle.bodies[0]
	var b := battle.bodies[1]
	a.hands.assign([&"claw", &"thunder", &"gravity", &"trap", &"boomerang"])
	_run(battle, 5)
	battle.use(a, &"thunder")
	_run(battle, 40)
	var plain := b.max_hp - b.hp
	b.reset(Vector2(18.6, 22.55))
	b.frost = 50
	a.cooldown.clear()
	a.act = &""
	battle.use(a, &"thunder")
	_run(battle, 40)
	_expect(b.max_hp - b.hp > plain * 2.0, "凍った相手への雷は強い（%.0f → %.0f）" % [plain, b.max_hp - b.hp])

	battle = _stage()
	a = battle.bodies[0]
	b = battle.bodies[1]
	a.hands[0] = &"claw"
	a.hp = 50
	_run(battle, 5)
	battle.use(a, &"claw")
	_run(battle, 40)
	_expect(a.hp > 55.0, "爪で回復する（50 → %.0f）" % a.hp)

	battle = _stage()
	a = battle.bodies[0]
	b = battle.bodies[1]
	b.place(29.0, 22.55)
	battle._add_zone(&"gravity", 31.5, 22.0, a, 85)
	_run(battle, 90)
	_expect(absf(b.x - 31.5) < 1.0, "引力の玉に吸い寄せられる（29.0 → %.1f、中心31.5）" % b.x)

	battle = _stage()
	a = battle.bodies[0]
	b = battle.bodies[1]
	b.place(21, 22.55)
	a.hands[3] = &"boomerang"
	_run(battle, 5)
	battle.use(a, &"boomerang")
	_run(battle, 90)
	_expect(absf(b.max_hp - b.hp - 16.0) < 0.1 and battle.shots.is_empty(), "ブーメランは2回当たって手元に戻る（%.0f）" % (b.max_hp - b.hp))

	battle = _stage()
	a = battle.bodies[0]
	battle.bodies[1].place(35, 22.55)
	a.hands[3] = &"trap"
	for i in 5:
		a.cooldown.clear()
		battle.use(a, &"trap")
		_run(battle, 40)
	_expect(battle.zones.size() == Battle.TRAP_LIMIT, "罠は%d個まで" % Battle.TRAP_LIMIT)

	battle = _stage()
	a = battle.bodies[0]
	b = battle.bodies[1]
	b.place(17.0, 22.55)
	a.place(17.0, 16.0)
	a.on_ground = false
	a.hands[0] = &"spear"
	a.low = true
	battle.use(a, &"spear")
	_run(battle, 30)
	_expect(b.hp < b.max_hp, "槍で真下へ突き降りる")
