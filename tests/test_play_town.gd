extends SceneTree
## 遊べる街の検査。全部の店の前と、住民のそばまで歩いて行けるか。物の中に入りこまないか。
## 使い方: godot --headless --path . --script tests/test_play_town.gd

var failed := false


func check(ok: bool, text: String) -> void:
	failed = failed or not ok
	print("OK " if ok else "失敗 ", text)


func _initialize() -> void:
	var play := Play.new()
	root.add_child(play)
	await process_frame
	play.set_process(false)
	var town := play.town
	# 格子を1マス0.3で塗り広げて、歩いて行ける所を全部調べる
	const CELL := 0.3
	var from := Vector2(town.me.position.x, town.me.position.z)
	var seen := { Vector2i(0, 0): true }
	var todo: Array[Vector2i] = [Vector2i(0, 0)]
	var k := 0
	while k < todo.size():
		var c := todo[k]
		k += 1
		var at := from + Vector2(c) * CELL
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := c + d
			if seen.has(n):
				continue
			var to := from + Vector2(n) * CELL
			if town.land.move(at, to - at).distance_to(to) < 0.05 and absf(PlayTown.ground(to) - PlayTown.ground(at)) < 0.6:
				seen[n] = true
				todo.append(n)
	print("  歩ける広さ 約%d" % int(seen.size() * CELL * CELL))
	var reach := func(p: Vector3, r: float) -> bool:
		var goal := (Vector2(p.x, p.z) - from) / CELL
		var w := ceili(r / CELL)
		for x in range(-w, w + 1):
			for y in range(-w, w + 1):
				var c := Vector2i(roundi(goal.x) + x, roundi(goal.y) + y)
				if seen.has(c) and (from + Vector2(c) * CELL).distance_to(Vector2(p.x, p.z)) < r and absf(PlayTown.ground(from + Vector2(c) * CELL) - p.y) < 0.8:
					return true
		return false
	for i in PlayTown.DOORS.size():
		check(reach.call(PlayTown.front(i), 1.0), "%sの前まで行ける" % PlayTown.DOORS[i].name)
	var far := []
	for one in town._folks:
		if not reach.call(one.position, 1.5):
			far.append(one.position)
	print("  そばに行けない人 ", far)
	check(far.size() <= 3, "住民のそばまで行ける（%d人中%d人）" % [town._folks.size(), town._folks.size() - far.size()])
	check(reach.call(Vector3(5.6, 0, 27.5), 1.0), "桟橋の先まで行ける")
	check(reach.call(Vector3(0, 6, -42), 1.5), "階段をのぼって、王城の前まで行ける")
	# でたらめに走り回って、物の中や海に入らないか
	var at := from
	var way := Vector2.RIGHT
	var bad := 0
	seed(3)
	for i in 60000:
		if i % 40 == 0:
			way = Vector2.from_angle(randf() * TAU)
		at = town.land.move(at, way * PlayTown.RUN / 60.0)
		if town.land.blocked(at) or at.y > 22.6 and (at.x < 4.4 or at.x > 6.8):
			bad += 1
	check(bad == 0, "60000コマ走り回って、めりこみ %d回" % bad)
	# 食堂
	var room := play.diner
	for i in PlayDiner.STOOLS.size():
		var s := DinerRoom.seat(PlayDiner.STOOLS[i][0], PlayDiner.STOOLS[i][1])
		var p := Vector2(0, 4)
		var near := 99.0
		for turn in 400: # 席へ、障害物にそって歩く
			var d := Vector2(s.x, s.z) - p
			var bend := 0.0 if turn % 60 < 40 else 1.3
			p = room.land.move(p, d.normalized().rotated(bend) * 0.09)
			near = minf(near, p.distance_to(Vector2(s.x, s.z)))
		check(near < 1.2, "席%dまで行ける（%.2f）" % [i + 1, near])
	print("遊べる街の検査 ", "失敗あり" if failed else "すべてOK")
	quit(1 if failed else 0)
