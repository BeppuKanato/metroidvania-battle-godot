class_name PlayState
extends RefCounted
## 街を歩いている間、覚えておくこと。今は、遊び始めるたびに最初に戻る。

static var money := 1240
static var meals := 0            ## 食堂で食べた回数
static var treats := 0           ## みんなにごちそうした回数
static var thanked := {}         ## 街で、ごちそうのお礼を言った人
static var length := 1          ## 選んだ探索の長さ。DiveRun.LENGTHS の番号
static var dives := 0            ## 潜った回数
static var seen := 0             ## 観戦の感想を聞いた回（1回潜るごとに1人だけ言う）
static var kept: Array = []      ## 換金せず、部屋に飾ることにした宝（DiveRun.KINDS の番号）
static var haul := {}            ## 直前に持ち帰ったもの { loot: 宝の番号, coins, place, feat }


static func reset() -> void:
	money = 1240
	meals = 0
	treats = 0
	thanked.clear()
	dives = 0
	seen = 0
	kept.clear()
	haul = {}
