extends "res://tests/test_play.gd"
## 音の検査。使っている音が全部あるか、場面ごとに正しい曲が流れるか、知らせの音が鳴るか。
## 使い方: godot --headless --fixed-fps 60 --path . --script tests/test_sound.gd

var _reached_end := false
var heard := {}


func _run() -> void:
	_check_files()
	await _check_songs()
	await _check_cues()
	_check_volume()
	check(_reached_end, "途中のエラーで止まった")
	print("音 ", "失敗あり" if failed else "ファイル・曲の切り替え・知らせ・音量 すべてOK")
	quit(1 if failed else 0)


## play(&"…") などに書いた名前の音が、フォルダーにあるか
func _check_files() -> void:
	var find := RegEx.create_from_string("(?:\\bplay\\(|say\\(|say\\.bind\\(|sounded\\.emit\\()([^\\n]*)")
	var word := RegEx.create_from_string("&\"([a-z_0-9]+)\"")
	var missing := {}
	for folder: String in ["battle", "ui", "view", "town", "life", "."]:
		for file in DirAccess.get_files_at("res://scripts/" + folder):
			if not file.ends_with(".gd") or file == "main.gd" or file == "music.gd":
				continue
			for line in find.search_all(FileAccess.get_file_as_string("res://scripts/%s/%s" % [folder, file])):
				for one in word.search_all(line.get_string(1)):
					var sound := StringName(one.get_string(1))
					if not game.effects._players.has(sound) and not sound in [&"king", &"items"]: # 出来事の種類の名前
						missing[sound] = file
	check(missing.is_empty(), "ない音を鳴らそうとしている: %s" % missing)
	for sound: StringName in Effects.GRAND.keys() + Effects.VARIED + [&"treasure1", &"treasure2", &"treasure3"]:
		check(game.effects._players.has(sound), "音がない: %s" % sound)


func _expect(song: StringName, where: String) -> void:
	await process_frame
	await process_frame
	check(game.music.playing == song, "%sの曲が違う: %s" % [where, game.music.playing])


func _check_songs() -> void:
	game._on_title(&"fresh")
	await frames(3)
	await _expect(&"market", "ストーリーの街")
	check(game.music._soft, "楽隊を助ける前から、曲が大きい")
	game.poker.open_table(game.life)
	await frames(3)
	await _expect(&"den", "カジノ")
	game.poker.close()
	game.life.helped.append(&"band")
	await frames(3)
	check(not game.music._soft, "楽隊を助けても、曲が大きくならない")
	game.open_title()
	game.open_town()
	await frames(3)
	await _expect(&"market", "夜市")
	game.start({ mode = "B", people = 2, minutes = 2, level = 0, look = 0, arm = "sword", rules = [&"brawl", &"crown", &"flags"] })
	await frames(5)
	await _expect(&"explore", "店")
	check(game.music._soft, "店で曲が控えめにならない")
	game.hunt_shop._leave()
	await frames(5)
	await _expect(&"explore", "探索")
	check(not game.music._soft, "探索で曲が控えめのまま")
	var m: Hunt = game.game
	for b in m.players:
		b.is_cpu = false
	m.left = 1805
	await frames(8)
	await _expect(&"rush", "残り30秒")
	check(game.effects.last_played == &"low_time", "残り30秒の知らせが鳴らない: %s" % game.effects.last_played)
	m.left = 2
	await frames(6)
	await _expect(&"battle", "試合の前")
	var stream := game.music._now.stream as AudioStreamOggVorbis
	check(stream.loop and stream.loop_offset == 30.0 and absf(stream.get_length() - 54.0) < 0.1, "試合の曲のくり返しが違う")
	for song: String in ["market", "explore", "rush", "den"]:
		check(ResourceLoader.exists("res://music/%s.ogg" % song), "曲がない: " + song)


## 出来事に合った音が鳴るか
func _check_cues() -> void:
	game.start({ mode = "B", people = 2, minutes = 2, level = 0, look = 0, arm = "sword", rules = [&"brawl", &"crown", &"flags"] })
	await frames(5)
	game.hunt_shop._leave()
	await frames(5)
	var m: Hunt = game.game
	var me := m.me
	var foe := m.players[1]
	foe.is_cpu = false
	foe.reset(me.pos + Vector2(2, 0))
	var at := { x = me.x, y = me.y }
	for one: Array in [
		[{ what = &"treasure", body = me, count = 1 }, &"treasure1"],
		[{ what = &"treasure", body = me, count = 2 }, &"treasure2"],
		[{ what = &"treasure", body = me, count = 5 }, &"treasure3"],
		[{ what = &"treasure", body = foe, count = 1 }, &"treasure_taken"],
		[{ what = &"beat", body = me, from = foe, dropped = true }, &"treasure_lost"],
		[{ what = &"beat", body = foe, from = me, dropped = true }, &"beat"],
		[{ what = &"hurt", body = me, from = foe, damage = 5, heavy = false, dir = 1.0 }, &"hurt"],
		[{ what = &"down", body = me, from = foe }, &"fallen"],
		[{ what = &"boss_ready", body = foe, move = &"" }, &"danger"],
	]:
		var e: Dictionary = one[0]
		e.merge(at)
		game.view._show(e)
		check(game.effects.last_played == one[1], "%s の音が違う: %s" % [e.what, game.effects.last_played])
	for arm: Array in [["sword", &"slash", 0, &"sword"], ["sword", &"slash", 2, &"sword_big"], ["mallet", &"hammer", 0, &"mallet"], ["bow", &"", 0, &"arrow"]]:
		me.gear.type = StringName(arm[0])
		me.act = arm[1]
		me.chain = arm[2]
		check(game.view._hit_sound({ body = foe, from = me, heavy = false }) == arm[3], "%sの当たる音が違う" % arm[0])
	me.act = &""
	# コインは、続けて拾うと高くなり、間が空くと戻る
	game.effects._coin_time = -10000
	var first: float = game.effects._pitch(&"coin")
	var second: float = game.effects._pitch(&"coin")
	check(first == 1.0 and second > first, "続けて拾っても、コインの音が上がらない")
	_reached_end = true


func _check_volume() -> void:
	var before: int = Music.volume[&"Music"]
	Music.volume[&"Music"] = 0
	Music._apply(&"Music")
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")), "曲を消せない")
	Music.volume[&"Music"] = before
	Music._apply(&"Music")
	check(not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")), "曲が戻らない")
