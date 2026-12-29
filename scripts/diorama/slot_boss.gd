class_name SlotBoss
extends SlotFinish
## 見た目の確認用。スロットの「ボス戦」。3回まわすあいだ、そろった絵がそのまま技になる。
## 剣=主人公の連続斬り、骨=敵の大技、盾=受け止めて反撃。終わりは slot_finish.gd の始まりにつながる。
## 経過秒だけで決まる。場所は表（ME_AT, FOE_AT）、音は tools/make_slot_boss_sound.py が同じ秒で作る。

const TURNS := [2.0, 6.5, 10.8]         ## 押した秒
const HALTS := [0.65, 1.05, 1.5]        ## 左・中・右が止まるまで
const SHOWN := [[1, 2, 0], [0, 0, 0], [3, 3, 3], [4, 4, 4]]
const LANDING := 0.75                   ## 敵が降ってくる
const CHAIN := [4.25, 4.57, 4.87, 5.17] ## 斬る。4つ目で打ち上げる
const SLAM := 5.95                      ## 空中からたたき落とす
const QUAKE := 9.15                     ## 敵の大技。地面からとげが走る
const BLOWN := 9.42                     ## 主人公が吹き飛ぶ
const WALL := 9.78                      ## 柱にぶつかる
const BLOCKS := [12.85, 13.10, 13.35]   ## 受け止める
const PARRY := 13.95                    ## はじき返す。少しの間、時間がゆっくりになる
const STAB := 14.70
const CLASHES := [2.65, 3.05, 7.15, 7.55, 11.45, 11.85] ## 絵を止めるたびに、剣がぶつかる
const FINAL := 15.5                     ## とどめの場面へ

const ME_AT := [
	[0.0, Vector3(-2.75, 0, 0)],
	[2.40, Vector3(-2.75, 0, 0)], [2.63, Vector3(-0.75, 0, 0.1)], [2.80, Vector3(-1.5, 0, 0.1)], [2.92, Vector3(-1.4, 0, 0.1)], [3.03, Vector3(-0.35, 0, 0.1)], [3.12, Vector3(-0.45, 0, 0.1)], [3.28, Vector3(-1.8, 1.0, 0)], [3.44, Vector3(-2.75, 0, 0)], [4.10, Vector3(-2.75, 0, 0)], [4.25, Vector3(4.6, 0, 0.7)], [4.42, Vector3(4.8, 0, 0.6)],
	[4.57, Vector3(0.8, 0, -0.9)], [4.72, Vector3(0.6, 0, -0.8)], [4.87, Vector3(4.5, 0, 1.0)], [5.02, Vector3(4.6, 0, 0.9)],
	[5.17, Vector3(1.55, 0, 0.5)], [5.27, Vector3(1.6, 0.1, 0.5)], [5.60, Vector3(2.0, 3.9, 0.4)], [5.80, Vector3(2.05, 4.1, 0.4)],
	[5.95, Vector3(2.0, 1.4, 0.5)], [6.10, Vector3(1.2, 0, 0.5)], [6.35, Vector3(1.1, 0, 0.4)], [6.60, Vector3(-1.0, 1.1, 0.1)], [6.85, Vector3(-2.75, 0, 0)],
	[6.90, Vector3(-2.75, 0, 0)], [7.13, Vector3(-0.75, 0, 0.1)], [7.30, Vector3(-1.5, 0, 0.1)], [7.42, Vector3(-1.4, 0, 0.1)], [7.53, Vector3(-0.35, 0, 0.1)], [7.62, Vector3(-0.45, 0, 0.1)], [7.78, Vector3(-1.8, 1.0, 0)], [7.94, Vector3(-2.75, 0, 0)],
	[9.42, Vector3(-2.75, 0, 0)], [9.60, Vector3(-4.2, 2.1, -0.4)], [9.78, Vector3(-5.7, 1.9, -1.0)], [9.98, Vector3(-5.6, 1.7, -0.9)], [10.25, Vector3(-5.0, 0, -0.3)],
	[10.70, Vector3(-4.9, 0, -0.3)], [11.10, Vector3(-2.75, 0, 0)],
	[11.18, Vector3(-2.6, 0, 0)], [11.43, Vector3(-0.75, 0, 0.1)], [11.60, Vector3(-1.5, 0, 0.1)], [11.72, Vector3(-1.4, 0, 0.1)], [11.83, Vector3(-0.35, 0, 0.1)], [11.92, Vector3(-0.45, 0, 0.1)], [12.08, Vector3(-1.8, 1.0, 0)], [12.24, Vector3(-2.75, 0, 0)], [12.85, Vector3(-2.75, 0, 0)], [12.97, Vector3(-3.0, 0, 0)], [13.10, Vector3(-3.0, 0, 0)], [13.22, Vector3(-3.25, 0, 0)],
	[13.35, Vector3(-3.25, 0, 0)], [13.47, Vector3(-3.5, 0, 0)], [13.95, Vector3(-3.5, 0, 0)], [14.40, Vector3(-3.3, 0, 0)], [14.55, Vector3(-3.3, 0, 0)],
	[14.70, Vector3(3.6, 0, 0.6)], [14.90, Vector3(3.8, 0, 0.5)], [15.12, Vector3(0.6, 1.5, 0.6)], [15.34, Vector3(-1.7, 0, 0)], [15.5, Vector3(0.55, 0, 0)]]
const FOE_AT := [
	[0.0, Vector3(2.75, 14, 0)], [0.30, Vector3(2.75, 14, 0)], [0.75, Vector3(2.75, 0, 0)],
	[2.40, Vector3(2.75, 0, 0)], [2.63, Vector3(0.75, 0, 0)], [2.80, Vector3(1.2, 0, 0)], [2.92, Vector3(1.2, 0, 0)], [3.03, Vector3(1.05, 0, 0)], [3.12, Vector3(1.1, 0, 0)], [3.44, Vector3(2.75, 0, 0)], [5.17, Vector3(2.75, 0, 0)],
	[5.60, Vector3(2.9, 3.4, 0)], [5.80, Vector3(2.95, 3.5, 0)], [5.95, Vector3(3.0, 0, 0)], [6.12, Vector3(3.15, 0.45, 0)], [6.28, Vector3(3.2, 0, 0)],
	[6.90, Vector3(2.75, 0, 0)], [7.13, Vector3(0.75, 0, 0)], [7.30, Vector3(1.2, 0, 0)], [7.42, Vector3(1.2, 0, 0)], [7.53, Vector3(1.05, 0, 0)], [7.62, Vector3(1.1, 0, 0)], [7.94, Vector3(2.75, 0, 0)],
	[8.20, Vector3(2.9, 0, 0)], [8.55, Vector3(2.9, 0, 0)], [8.92, Vector3(2.0, 3.6, 0)], [9.02, Vector3(1.8, 3.6, 0)], [9.15, Vector3(1.4, 0, 0)],
	[10.2, Vector3(1.4, 0, 0)], [10.9, Vector3(2.75, 0, 0)],
	[11.20, Vector3(2.75, 0, 0)], [11.43, Vector3(0.75, 0, 0)], [11.60, Vector3(1.2, 0, 0)], [11.72, Vector3(1.2, 0, 0)], [11.83, Vector3(1.05, 0, 0)], [11.92, Vector3(1.1, 0, 0)], [12.24, Vector3(2.75, 0, 0)], [12.60, Vector3(2.75, 0, 0)], [12.80, Vector3(-1.0, 0, 0)], [13.35, Vector3(-1.5, 0, 0)],
	[13.50, Vector3(-1.3, 0, 0)], [13.75, Vector3(-1.2, 2.2, 0)], [13.95, Vector3(-1.75, 0.5, 0)], [14.45, Vector3(0.4, 0.9, 0)], [14.60, Vector3(1.0, 0, 0)],
	[14.70, Vector3(1.1, 0, 0)], [14.95, Vector3(2.6, 0, 0)], [15.30, Vector3(2.75, 0, 0)], [15.5, Vector3(1.95, 0, 0)]]
## [秒, カメラの場所, 見る所, 傾き（度）]
const SHOTS := [
	[0.0, Vector3(-0.6, 0.55, 8.6), Vector3(0.7, 2.6, 0), 0.0], [0.70, Vector3(-0.3, 0.6, 8.6), Vector3(0.9, 1.7, 0), 0.0], [1.7, Vector3(0.6, 0.8, 8.2), Vector3(1.0, 1.35, 0), -3.0],
	[2.3, Vector3(0, 1.5, 11.2), Vector3(0, 0.95, 0), 0.0], [2.65, Vector3(-0.5, 1.3, 9.6), Vector3(-0.1, 0.8, 0), 4.0], [3.05, Vector3(0.6, 1.2, 9.2), Vector3(0.3, 0.75, 0), -4.0], [3.5, Vector3(0, 1.6, 11.0), Vector3(0, 1.0, 0), 0.0], [3.95, Vector3(-2.2, 1.0, 6.4), Vector3(-1.9, 0.95, 0), 5.0], [4.10, Vector3(-1.6, 1.0, 6.8), Vector3(-1.2, 1.0, 0), 5.0],
	[4.30, Vector3(3.4, 1.4, 8.0), Vector3(2.7, 1.15, 0), -6.0], [4.62, Vector3(1.6, 1.3, 7.8), Vector3(2.3, 1.1, 0), 7.0], [4.92, Vector3(3.6, 1.2, 7.4), Vector3(2.7, 1.1, 0), -6.0],
	[5.20, Vector3(2.4, 0.5, 7.4), Vector3(2.4, 1.3, 0), 3.0], [5.65, Vector3(2.2, 1.6, 11.0), Vector3(2.4, 3.5, 0), -4.0], [5.80, Vector3(2.2, 1.8, 11.0), Vector3(2.4, 3.8, 0), -4.0], [5.95, Vector3(1.6, 1.3, 9.0), Vector3(2.2, 1.6, 0), 0.0], [6.45, Vector3(1.2, 1.5, 9.4), Vector3(1.6, 1.1, 0), 0.0],
	[6.9, Vector3(0, 1.5, 11.2), Vector3(0, 0.95, 0), 0.0], [7.15, Vector3(0.6, 1.3, 9.6), Vector3(0.2, 0.8, 0), -4.0], [7.55, Vector3(-0.5, 1.2, 9.2), Vector3(0, 0.75, 0), 4.0], [8.1, Vector3(0, 1.6, 11.0), Vector3(0, 1.0, 0), 0.0], [8.50, Vector3(1.8, 0.6, 7.0), Vector3(2.5, 1.7, 0), 6.0], [8.95, Vector3(0.4, 0.9, 11.4), Vector3(0.6, 3.0, 0), 4.0],
	[9.15, Vector3(0, 0.9, 10.2), Vector3(0, 1.3, 0), 0.0], [9.42, Vector3(-1.2, 1.1, 9.8), Vector3(-1.4, 1.3, 0), -3.0], [9.78, Vector3(-3.4, 1.4, 8.2), Vector3(-4.4, 1.5, 0), -7.0], [10.5, Vector3(-3.4, 1.0, 7.4), Vector3(-4.0, 0.9, 0), -2.0],
	[11.2, Vector3(0, 1.5, 11.2), Vector3(0, 0.95, 0), 0.0], [11.45, Vector3(-0.5, 1.3, 9.6), Vector3(0, 0.8, 0), 4.0], [11.85, Vector3(0.5, 1.2, 9.2), Vector3(0.2, 0.75, 0), -4.0], [12.4, Vector3(0, 1.6, 11.0), Vector3(0, 1.0, 0), 0.0], [12.80, Vector3(-1.4, 1.2, 8.0), Vector3(-1.9, 1.15, 0), 5.0], [13.35, Vector3(-1.9, 1.1, 7.2), Vector3(-2.2, 1.15, 0), 6.0],
	[13.75, Vector3(-1.6, 0.6, 7.6), Vector3(-1.9, 1.7, 0), 2.0], [13.95, Vector3(-1.9, 1.0, 6.6), Vector3(-2.4, 1.35, 0), -5.0], [14.45, Vector3(-1.2, 1.0, 6.4), Vector3(-1.6, 1.3, 0), -7.0],
	[14.70, Vector3(1.6, 1.3, 8.4), Vector3(1.4, 1.15, 0), 5.0], [15.1, Vector3(1.4, 1.5, 9.4), Vector3(1.0, 1.2, 0), 0.0], [15.5, Vector3(1.1, 1.9, 8.2), Vector3(1.2, 1.15, 0), 0.0]]

var bar: SlotBossBar
var glare: SlotBossLights
var _set := false
var _spikes: Array[MeshInstance3D] = []
var _rocks: Array[MeshInstance3D] = []
var _waves: Array[MeshInstance3D] = []


func _ready() -> void:
	super._ready()
	for one: CanvasItem in [lights, face, words[0], words[1]]:
		one.visible = false
	for list: Array in [_shards, _coins, _sparks, _motes]:
		for one: MeshInstance3D in list:
			one.visible = false
	for i in 14:
		var stone := Kit.paint(Color("6d5a94"), 1, Color("3a2c5c"), 0.6, 0.15, 0.12)
		_spikes.append(Kit.put(self, Kit.lathe([[0.34, 0.0], [0.24, 0.5], [0.12, 1.1], [0.0, 1.6]], 7), Vector3(0, -50, 0), stone))
	for i in 60:
		_rocks.append(_bit(Kit.block(Vector3(0.2, 0.16, 0.18), 0.04), Color("8d84b0"), 0.12))
	for i in 5:
		_waves.append(_bit(Kit.lathe([[0.80, 0.0], [0.9, 0.05], [1.0, 0.0]], 48), Color("ffd9a0"), 1.8))
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	glare = SlotBossLights.new()
	glare.stage = self
	layer.add_child(glare)
	bar = SlotBossBar.new()
	bar.stage = self
	layer.add_child(bar)
	_set = true
	show_at(0.0, 0.0)


func show_at(time: float, delta: float) -> void:
	if not _set:
		return
	clock = time
	_fight(time, delta)
	_lamps(time)
	_debris(time)
	_film(time)
	glare.time = time
	glare.queue_redraw()
	bar.time = time
	bar.queue_redraw()


## 表の前後2つの間。初めと終わりだけ少しなめらかにする
static func along(keys: Array, time: float) -> Vector3:
	for i in keys.size() - 1:
		if time < keys[i + 1][0]:
			var u: float = clampf((time - keys[i][0]) / (keys[i + 1][0] - keys[i][0]), 0.0, 1.0)
			var from: Vector3 = keys[i][1]
			return from.lerp(keys[i + 1][1], lerpf(u, smoothstep(0.0, 1.0, u), 0.7))
	return keys[-1][1]


static func stop_at(turn: int, reel: int) -> float:
	return TURNS[turn] + HALTS[reel]


## 期待の色。連続斬りで上がり、反撃で赤になる
static func warmth(time: float) -> Color:
	var out := Color("6fb8ff").lerp(Color("6ff0a0"), smoothstep(CHAIN[3], CHAIN[3] + 0.2, time))
	return out.lerp(Color("ff5a48"), smoothstep(PARRY, PARRY + 0.1, time))


func _fight(time: float, delta: float) -> void:
	for one: Array in [
			[2.52, "slash_a"], [2.92, "slash_b"], [3.3, "guard"], [7.02, "slash_b"], [7.42, "slash_a"], [7.85, "guard"], [11.32, "slash_a"], [11.72, "slash_b"], [12.1, "guard"],
			[0.0, "guard"], [3.55, "charge"], [4.10, "cutthrough"], [4.45, "slash_a"], [4.76, "slash_b"], [5.08, "slash_b"], [5.66, "slash_c"], [6.45, "jump"], [7.0, "guard"],
			[BLOWN, "hurt"], [10.2, "kneel"], [10.8, "hop"], [12.5, "guard"], [PARRY - 0.06, "slash_b"], [14.36, "charge"], [14.54, "cutthrough"], [14.95, "jump"], [15.34, "slash_a"]]:
		_cue(one[0], "me%s" % one[0], func() -> void: me.play(StringName(one[1])))
	for one: Array in [
			[2.54, "slash_b"], [2.94, "slash_a"], [3.3, "guard"], [7.04, "slash_a"], [7.44, "slash_b"], [7.85, "guard"], [11.34, "slash_b"], [11.74, "slash_a"], [12.1, "guard"],
			[LANDING, "slash_c"], [1.7, "guard"], [CHAIN[0], "hurt"], [CHAIN[1], "hurt"], [CHAIN[2], "hurt"], [CHAIN[3], "hurt"], [SLAM, "hurt"], [6.9, "guard"], [8.30, "charge"], [QUAKE - 0.24, "slash_c"], [10.3, "guard"],
			[BLOCKS[0] - 0.09, "slash_a"], [BLOCKS[1] - 0.09, "slash_b"], [BLOCKS[2] - 0.09, "slash_a"], [PARRY - 0.27, "slash_c"], [PARRY + 0.02, "hurt"], [STAB, "hurt"], [15.0, "guard"], [15.34, "slash_b"]]:
		_cue(one[0], "foe%s" % one[0], func() -> void: foe.play(StringName(one[1])))
	me.position = along(ME_AT, time)
	foe.position = along(FOE_AT, time)
	me.way = Vector2(1, 0.45)
	if time > CHAIN[0] + 0.05 and time < CHAIN[1] or time > CHAIN[2] + 0.05 and time < CHAIN[3] or time > STAB + 0.08 and time < 14.95:
		me.way = Vector2(-1, 0.45)
	foe.way = Vector2(-1, 0.45)
	# 空中での回転
	me.rotation = Vector3.ZERO
	if time > 5.27 and time < 5.62:
		me.rotation.z = TAU * smoothstep(5.27, 5.62, time)
	if time > BLOWN and time < 10.25:
		me.rotation.z = TAU * 1.5 * smoothstep(BLOWN, WALL, time) * float(time < WALL) + 0.6 * float(time >= WALL) * (1.0 - smoothstep(9.98, 10.25, time))
	foe.rotation = Vector3.ZERO
	if time > CHAIN[3] and time < 6.28:
		foe.rotation.z = -0.9 * smoothstep(CHAIN[3], 5.6, time) * (1.0 - smoothstep(SLAM, 6.28, time))
	for at: float in CHAIN: # 斬られた時の、びくっとした揺れ
		if time > at and time < at + 0.16:
			foe.position.x += 0.12 * sin((time - at) * 90.0)
	if time > 8.2 and time < 8.55: # 力をためて、ふるえる
		foe.position.x += 0.035 * sin(time * 80.0)
	var slow := 1.0
	if time > PARRY and time < PARRY + 0.42:
		slow = 0.22
	me._process(delta * slow)
	foe._process(delta * slow)
	var rush := me.position.distance_to(along(ME_AT, time - 0.04)) / 0.04
	_cape.rotation.x = 0.4 + clampf(rush * 0.07, 0.0, 1.3) + 0.12 * sin(time * 11.0)


func _lamps(time: float) -> void:
	var dark := 0.0 # 技の前は暗くして、光を目立たせる
	for one: Array in [[3.55, 6.1], [8.2, 9.9], [12.4, 15.2]]:
		dark = maxf(dark, smoothstep(one[0], one[0] + 0.3, time) * (1.0 - smoothstep(one[1], one[1] + 0.4, time)))
	_key.light_energy = lerpf(0.72, 0.34, dark)
	_key.light_color = Color("d9d2ff")
	_air.ambient_light_energy = lerpf(0.46, 0.28, dark)
	_air.ambient_light_color = Color("8f88c4").lerp(Color("a0609a"), float(time > 8.2 and time < 10.0) * 0.6)
	_air.glow_intensity = 0.6
	_air.adjustment_saturation = 1.15
	var tint := Color("6fc4ff") if time < 12.0 else Color("ffd76a")
	var p := 0.35 + 1.5 * smoothstep(3.6, 4.1, time) * (1.0 - smoothstep(6.0, 6.6, time)) + 1.9 * smoothstep(PARRY - 0.05, PARRY, time)
	_glow.material_override = _light_paint(tint, snappedf(0.5 + p, 0.1))
	_glow.scale = Vector3(0.6 + p * 0.5, 1.0 + p * 0.16, 0.6 + p * 0.5)
	_blade.light_color = tint
	_blade.light_energy = 2.8 * p
	_blade.position = me.position + Vector3(0.2, 1.0, 0.8)
	var rage := smoothstep(8.1, 8.5, time) * (1.0 - smoothstep(9.4, 10.0, time))
	_red.position = foe.position + Vector3(-0.3, 1.5, 1.1)
	_red.light_energy = 1.4 + 5.5 * rage
	var boom := 0.0 # ぶつかった瞬間の、あかり
	for at: float in [2.65, 3.05, 7.15, 7.55, 11.45, 11.85, LANDING, CHAIN[0], CHAIN[1], CHAIN[2], CHAIN[3], SLAM, QUAKE, WALL, BLOCKS[0], BLOCKS[1], BLOCKS[2], PARRY, STAB]:
		if time >= at:
			boom = maxf(boom, exp(-(time - at) * 9.0))
	_gold.light_energy = 3.2 * boom
	_gold.light_color = Color("ffe0b0")
	_gold.position = (me.position + foe.position) * 0.5 + Vector3(0, 1.8, 2.2)


func _debris(time: float) -> void:
	for i in _spikes.size(): # とげ。敵の足元から、主人公へ走る
		var at := QUAKE + 0.02 * i
		var up := 1.0 - pow(1.0 - clampf((time - at) / 0.09, 0.0, 1.0), 2.0)
		up *= 1.0 - smoothstep(10.0 + i * 0.02, 10.4 + i * 0.02, time)
		_spikes[i].visible = up > 0.01
		_spikes[i].position = Vector3(0.7 - 0.32 * i, 0, 0.35 * sin(i * 2.4))
		_spikes[i].scale = Vector3(1.0, maxf(0.01, up) * (0.7 + 0.06 * i), 1.0) * (0.75 + 0.35 * fposmod(i * 0.618, 1.0))
		_spikes[i].rotation = Vector3(0.25 * sin(i * 1.7), i, 0.35)
	var from := [LANDING, SLAM, QUAKE, WALL] # 石のかけら
	var where := [Vector3(2.75, 0, 0), Vector3(3.0, 0, 0), Vector3(1.2, 0, 0), Vector3(-5.9, 1.9, -1.2)]
	for i in _rocks.size():
		_rocks[i].visible = false
		for k in 4:
			var t: float = time - from[k]
			if t > 0.0 and t < 1.3:
				var a := i * 2.4
				var fast := 1.6 + 3.2 * fposmod(i * 0.618, 1.0)
				var p: Vector3 = where[k] + Vector3(cos(a) * fast * t, (3.0 + 4.0 * fposmod(i * 0.37, 1.0)) * t - 6.5 * t * t, sin(a) * fast * t * 0.7)
				_rocks[i].visible = p.y > 0.0
				_rocks[i].position = p
				_rocks[i].rotation = Vector3(t * 9.0 + i, t * 7.0, i)
				_rocks[i].scale = Vector3.ONE * (0.6 + 1.1 * fposmod(i * 0.77, 1.0)) * (1.0 - t / 1.3)
	var rings := [[LANDING, Vector3(2.75, 0, 0), 5.5], [SLAM, Vector3(3.0, 0, 0), 5.5], [QUAKE, Vector3(1.4, 0, 0), 6.0], [PARRY, Vector3(-2.6, 0, 0), 4.0], [STAB, Vector3(1.2, 0, 0), 4.0]]
	for i in 5: # 床を走る輪
		var t: float = time - rings[i][0]
		_waves[i].visible = t > 0.0 and t < 0.6
		_waves[i].position = rings[i][1] + Vector3(0, 0.04, 0)
		_waves[i].scale = Vector3(1, 3.0 * (1.0 - t / 0.6), 1) * maxf(0.05, 0.4 + rings[i][2] * (1.0 - pow(1.0 - clampf(t / 0.6, 0.0, 1.0), 2.0)))


func _film(time: float) -> void:
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var roll := 0.0
	for i in SHOTS.size() - 1:
		if time <= SHOTS[i + 1][0]:
			var u := smoothstep(SHOTS[i][0], SHOTS[i + 1][0], time)
			from = (SHOTS[i][1] as Vector3).lerp(SHOTS[i + 1][1], u)
			to = (SHOTS[i][2] as Vector3).lerp(SHOTS[i + 1][2], u)
			roll = lerpf(SHOTS[i][3], SHOTS[i + 1][3], u)
			break
		if i == SHOTS.size() - 2:
			from = SHOTS[-1][1]
			to = SHOTS[-1][2]
	var shake := 0.0
	for one: Array in [[2.65, 0.08], [3.05, 0.12], [7.15, 0.08], [7.55, 0.12], [11.45, 0.08], [11.85, 0.12], [LANDING, 0.34], [CHAIN[0], 0.13], [CHAIN[1], 0.13], [CHAIN[2], 0.15], [CHAIN[3], 0.2], [SLAM, 0.36], [QUAKE, 0.36], [BLOWN, 0.2], [WALL, 0.3], [BLOCKS[0], 0.12], [BLOCKS[1], 0.12], [BLOCKS[2], 0.15], [PARRY, 0.3], [STAB, 0.3]]:
		if time >= one[0]:
			shake += one[1] * exp(-(time - one[0]) * 7.0)
	var off := Vector3(sin(time * 71.0), sin(time * 83.0 + 1.0), 0) * shake
	_camera.position = from + off
	_camera.look_at(to + off * 0.5)
	_camera.rotate_object_local(Vector3.FORWARD, deg_to_rad(roll))
	_camera.fov = 31.0


func on_screen(at: Vector3) -> Vector2:
	return _camera.unproject_position(at) * Vector2(1280, 720) / get_viewport().get_visible_rect().size
