class_name Music
extends Node
## 曲を流す係。どの場面でどの曲かは main.gd の _choose_music が決める。
## 5曲とも同じメロディーで、tools/make_music.py が作る。

const FOLDER := "res://music/%s.ogg"
const LOOP_FROM := { &"battle": 30.0 }  ## 前奏のある曲の、くり返しの始まり（秒）
const LEVEL := -10.0  ## 効果音（-8）より小さくして、知らせの音を埋もれさせない
const SOFT := -18.0   ## 店など、考える場面
const SAVE := "user://sound.cfg"
const BUSES: Array[StringName] = [&"Music", &"Sound"]
const STEPS := 5      ## 音量の段階。0は消す

static var volume := { &"Music": 4, &"Sound": 4 }

var playing := &""
var _soft := false
var _now: AudioStreamPlayer
var _fade: Tween
var _duck: Tween


func _init() -> void:
	name = "Music"
	for bus in BUSES:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	var file := ConfigFile.new()
	if file.load(SAVE) == OK:
		for bus in BUSES:
			volume[bus] = clampi(file.get_value("volume", bus, volume[bus]), 0, STEPS)
	for bus in BUSES:
		_apply(bus)


static func _apply(bus: StringName) -> void:
	var index := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(index, volume[bus] == 0)
	AudioServer.set_bus_volume_db(index, linear_to_db(volume[bus] / 4.0) if volume[bus] > 0 else -60.0)


## 音量を1段変える
static func turn(bus: StringName, step: int) -> void:
	volume[bus] = clampi(volume[bus] + step, 0, STEPS)
	_apply(bus)
	var file := ConfigFile.new()
	for one in BUSES:
		file.set_value("volume", one, volume[one])
	file.save(SAVE)


## 曲を替える。同じ曲なら、そのまま流し続ける。空なら静かに消える
func play(song: StringName, soft := false, seconds := 0.7) -> void:
	if song == playing and soft == _soft:
		return
	var level := SOFT if soft else LEVEL
	_soft = soft
	if _fade:
		_fade.kill()
	_fade = create_tween().set_parallel()
	if song == playing:
		if _now:
			_fade.tween_property(_now, "volume_db", level, seconds)
		return
	playing = song
	for old: AudioStreamPlayer in get_children():
		_fade.tween_property(old, "volume_db", -50.0, seconds)
		_fade.tween_callback(old.queue_free).set_delay(seconds)
	_now = null
	if song == &"":
		return
	var stream: AudioStreamOggVorbis = load(FOLDER % song)
	stream.loop = true
	stream.loop_offset = LOOP_FROM.get(song, 0.0)
	_now = AudioStreamPlayer.new()
	_now.stream = stream
	_now.bus = &"Music"
	_now.volume_db = -30.0
	add_child(_now)
	_now.play()
	_fade.tween_property(_now, "volume_db", level, seconds * 0.5)


## 大きな手柄の音が鳴る間だけ、曲を下げる
func duck(seconds: float) -> void:
	var index := AudioServer.get_bus_index(&"Music")
	if volume[&"Music"] == 0:
		return
	var usual := linear_to_db(volume[&"Music"] / 4.0)
	if _duck:
		_duck.kill()
	_duck = create_tween()
	_duck.tween_method(func(db: float) -> void: AudioServer.set_bus_volume_db(index, db), usual, usual - 9.0, 0.08)
	_duck.tween_interval(seconds)
	_duck.tween_callback(func() -> void: AudioServer.set_bus_volume_db(index, linear_to_db(volume[&"Music"] / 4.0)))
