class_name PlaySound
extends Node
## 遊べる街の音。曲は2つを重ねてなめらかに替え、効果音は16の鳴らし役で使い回す。
## 音は tools/make_play_sound.py で作る。音量は、今のゲームの設定（Music.volume）と同じバスを使う。

const SONGS := { "town": "play_town", "diner": "play_diner", "feast": "play_feast", "casino_far": "play_casino_far", "dungeon": "explore", "hurry": "rush", "match": "battle" }

var _songs := {}
var _goal := {}
var _hits: Array[AudioStreamPlayer] = []
var _next := 0
var _sounds := {}


func _ready() -> void:
	for bus: StringName in [&"Music", &"Sound"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	if AudioServer.get_bus_effect_count(0) == 0: # 音が重なった瞬間に、割れないように上を抑える
		var limit := AudioEffectHardLimiter.new()
		limit.ceiling_db = -1.0
		AudioServer.add_bus_effect(0, limit)
	for song: String in SONGS:
		var one := AudioStreamPlayer.new()
		var stream: AudioStreamOggVorbis = load("res://music/%s.ogg" % SONGS[song])
		stream.loop = true
		one.stream = stream
		one.bus = &"Music"
		one.volume_db = -60.0
		add_child(one)
		_songs[song] = one
		_goal[song] = 0.0
	for i in 16:
		var one := AudioStreamPlayer.new()
		one.bus = &"Sound"
		add_child(one)
		_hits.append(one)


## 曲の大きさを決める（0〜1）。0.5秒ほどかけて近づく
func song(which: String, loud: float) -> void:
	_goal[which] = loud


## この曲だけにする。空なら全部止める
func only(which: String, loud := 0.75) -> void:
	for one: String in _goal:
		_goal[one] = loud if one == which else 0.0


func hit(which: String, pitch := 1.0, loud := 1.0) -> void:
	if not _sounds.has(which):
		var path := "res://sounds/play/%s.wav" % which # なければ、対戦の方の音を使う
		_sounds[which] = load(path if ResourceLoader.exists(path) else "res://sounds/%s.wav" % which)
	var one := _hits[_next]
	_next = (_next + 1) % _hits.size()
	one.stream = _sounds[which]
	one.pitch_scale = pitch
	one.volume_db = linear_to_db(loud)
	one.play()


func _process(delta: float) -> void:
	for which: String in _songs:
		var one: AudioStreamPlayer = _songs[which]
		var now := db_to_linear(one.volume_db)
		now = move_toward(now, _goal[which], delta * 2.2)
		one.volume_db = linear_to_db(maxf(now, 0.001))
		if now > 0.002 and not one.playing:
			one.play()
		elif now <= 0.002 and one.playing and _goal[which] == 0.0:
			one.stop()
