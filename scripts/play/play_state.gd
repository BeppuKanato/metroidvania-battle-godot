class_name PlayState
extends RefCounted
## 街を歩いている間、覚えておくこと。今は、遊び始めるたびに最初に戻る。

static var money := 1240
static var meals := 0            ## 食堂で食べた回数
static var treats := 0           ## みんなにごちそうした回数
static var thanked := {}         ## 街で、ごちそうのお礼を言った人


static func reset() -> void:
	money = 1240
	meals = 0
	treats = 0
	thanked.clear()
