class_name Gamble
extends RefCounted
## 骸骨の王様とのサイコロ勝負。大きい目が勝ち、同じ目なら自分の勝ち（1回の勝率は約58%）。
## 勝つたびに王様が1つ脱ぐ。やめれば脱がせた物を全部もらえ、負けると全部取り返される。

const COST := 10
const PRIZES: Array[StringName] = [&"cape", &"crown", &"armor", &"arm", &"skull"]

var random := RandomNumberGenerator.new()
var won := 0            ## この回に脱がせた数
var playing := false    ## 勝負の途中か
var mine := 1           ## 自分の目
var his := 1            ## 王様の目


static func can_start(locker: Locker) -> bool:
	return locker.gems >= COST


## 宝石を払って始める
func start(locker: Locker) -> bool:
	if playing or not can_start(locker):
		return false
	locker.gems -= COST
	locker.save()
	won = 0
	playing = true
	return true


## 振る。勝ったら true
func roll() -> bool:
	mine = random.randi_range(1, 6)
	his = random.randi_range(1, 6)
	if mine >= his:
		won += 1
		return true
	won = 0
	playing = false
	return false


func is_bare() -> bool:
	return won >= PRIZES.size()


## やめて、脱がせた物をもらう。もう持っている物は宝石になる。戻り値は { items=新しい物, gems }
func leave(locker: Locker) -> Dictionary:
	var out := { items = [] as Array[StringName], gems = 0 }
	for item: StringName in PRIZES.slice(0, won):
		if locker.has(item):
			out.gems += Wardrobe.TABLE[item].spare
		else:
			locker.owned.append(item)
			out.items.append(item)
	locker.gems += out.gems
	locker.save()
	won = 0
	playing = false
	return out
