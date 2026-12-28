class_name Diary
extends RefCounted
## 1試合の自分の行いを数える係。試合の出来事（events）を読むだけで、試合には何もしない。
## 数えたものは、探索報酬（宝石）と壁画のお題の判定に使う。

const SNATCH := 300       ## 倒してから、落とした宝を拾うまでのコマ
const AFTER_SPECIAL := 360

## 報酬の宝石。[数えるもの, 見出し, 1つあたり]
const PAY := [
	[&"rooms", "歩いた部屋", 0.5],
	[&"mobs", "倒した敵", 1.0],
	[&"chests", "開けた宝箱", 3.0],
	[&"bosses", "倒した中ボス", 6.0],
	[&"treasures", "見つけた宝", 4.0],
	[&"beats", "倒した相手", 2.0],
]
const PLACE_PAY := [10, 6, 3, 0]  ## 順位は少しだけ。負けても、よく探索した人は稼げる
const DEED_PAY := 20

var count := { rooms = 0, mobs = 0, chests = 0, bosses = 0, treasures = 0, beats = 0 }
var downs := 0            ## 探索で倒された回数
var snatched := false     ## 倒した相手の宝を、すぐに拾った
var best_flags := 0       ## 1回の旗取りで取った数
var held_brawl := false   ## 宝を3個以上持って、乱闘で最後まで残った
var special_beat := false ## スペシャルの後すぐに倒した
var skull_boss := false   ## 王様の頭をかぶって中ボスを倒した
var was_last := false     ## 1回目の試合が終わったとき、1人だけ最下位だった
var place := -1           ## 最終順位。0が1位
var kept := 0             ## 最後に持っていた宝
var perks := 0
var people := 0
var is_hunt := false
var arm := ""

var _visited := {}
var _drop_frame := -10000
var _drop_at := Vector2.ZERO
var _special_frame := -10000


## 毎コマ、試合を進めた後、画面が出来事を片付ける前に呼ぶ
func watch(game: Match) -> void:
	var me := game.me
	is_hunt = game is Hunt
	people = game.players.size()
	if game.phase == Match.Phase.EXPLORE and me.hp > 0.0 and game.frame % 6 == 0:
		var room := game.world.room[game.world.cell_at(me.x, me.y)]
		if room >= 0:
			_visited[room] = true
			count.rooms = _visited.size()
	for e in game.events:
		_read(game, e)


func _read(game: Match, e: Dictionary) -> void:
	var me := game.me
	match e.what:
		&"down":
			if e.body == me:
				if game.phase == Match.Phase.EXPLORE:
					downs += 1
			elif e.get("from") == me:
				if e.body.is_player():
					count.beats += 1
					if game.frame - _special_frame < AFTER_SPECIAL:
						special_beat = true
				elif not e.body.is_big():
					count.mobs += 1
		&"boss_down":
			if e.from == me:
				count.bosses += 1
				skull_boss = skull_boss or me.worn.get(&"head", &"") == &"skull"
		&"chest":
			if e.body == me:
				count.chests += 1
		&"treasure":
			if e.body == me:
				count.treasures += 1
				if game.frame - _drop_frame < SNATCH and _drop_at.distance_to(Vector2(e.x, e.y)) < 6.0:
					snatched = true
		&"beat":
			if e.get("from") == me and e.dropped:
				_drop_frame = game.frame
				_drop_at = Vector2(e.x, e.y)
		&"special":
			if e.body == me:
				_special_frame = game.frame
		&"over":
			_round_over(game)


func _round_over(game: Match) -> void:
	var me := game.me
	var hunt := game as Hunt
	if hunt:
		if hunt.rule == &"flags":
			best_flags = maxi(best_flags, me.tally)
		if hunt.rule == &"brawl" and hunt.places[0] == me and me.treasures >= 3:
			held_brawl = true
		if game.round_now == 1:
			was_last = game.players.all(func(b: Fighter) -> bool: return b == me or b.points > me.points)
		kept = me.treasures
		perks = me.perks.size()
	if game.phase == Match.Phase.END:
		place = game.ranking.find(me)


## 試合の終わりに1回だけ。宝石とお題を記録し、結果画面に出す中身を返す
func settle(locker: Locker) -> Dictionary:
	var report := { lines = [], gems = 0, deeds = [] }
	for one: Array in PAY:
		var number: int = count[one[0]]
		var gems := floori(number * one[2])
		if gems > 0:
			report.lines.append({ name = one[1], count = number, gems = gems })
	if place >= 0 and place < PLACE_PAY.size() and PLACE_PAY[place] > 0:
		report.lines.append({ name = "%d位" % (place + 1), count = 0, gems = PLACE_PAY[place] })
	if is_hunt:
		for index in Deeds.open_ones(locker.pieces): # 見えているお題だけ。同じ試合で、先に開いたかけらの隣までは数えない
			if Deeds.TABLE[index].done.call(self, locker):
				report.deeds.append(index)
		for index: int in report.deeds:
			locker.pieces.append(index)
			locker.fresh.append(index)
			report.lines.append({ name = Deeds.TABLE[index].text, count = 0, gems = DEED_PAY, deed = true })
		locker.last_arm = arm
	for line: Dictionary in report.lines:
		report.gems += line.gems
	locker.gems += report.gems
	locker.matches += 1
	locker.save()
	return report
