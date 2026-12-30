class_name PlaySound
extends Node
## 遊べる街の音。曲は2つを重ねてなめらかに替え、効果音は8つの鳴らし役で使い回す。
## 音は tools/make_play_sound.py で作る。音量は、今のゲームの設定（Music.volume）と同じバスを使う。

const SONGS := ["town", "diner", "feast", "casino_far"]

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
	for song: String in SONGS:
		var one := AudioStreamPlayer.new()
		var stream: AudioStreamOggVorbis = load("res://music/play_%s.ogg" % song)
		stream.loop = true
		one.stream = stream
		one.bus = &"Music"
		one.volume_db = -60.0
		add_child(one)
		_songs[song] = one
		_goal[song] = 0.0
	for i in 8:
		var one := AudioStreamPlayer.new()
		one.bus = &"Sound"
		add_child(one)
		_hits.append(one)


## 曲の大きさを決める（0〜1）。0.5秒ほどかけて近づく
func song(which: String, loud: float) -> void:
	_goal[which] = loud


func hit(which: String, pitch := 1.0, loud := 1.0) -> void:
	if not _sounds.has(which):
		_sounds[which] = load("res://sounds/play/%s.wav" % which)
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
