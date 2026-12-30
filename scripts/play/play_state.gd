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
static var owned := {}           ## 買った武器とスキル（Shops.WARES の名前）
static var arm := "sword_std"    ## 持って潜る武器
static var skills: Array[StringName] = [&"fire", &"shield"]  ## 持って潜るスキル。順番はボタンの順
static var older := 0            ## 先に持った方の枠。次に持つスキルは、ここと入れ替わる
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
	owned = { "sword_std": true, "fire": true, "shield": true }
	arm = "sword_std"
	skills.assign([&"fire", &"shield"])
	older = 0


static func has(id: String) -> bool:
	return id == arm or StringName(id) in skills


## 武器かスキルを持つ。slot を決めなければ、先に持った方のスキルと入れ替える。変わったら true
static func equip(id: String, slot := -1) -> bool:
	if id.contains("_"):
		var changed := id != arm
		arm = id
		return changed
	var now := skills.find(StringName(id))
	if now >= 0:
		if slot < 0 or slot == now:
			return false
		skills.reverse() # もう片方の枠を選んだら、2つを入れ替える
		older = 1 - older
		return true
	if slot < 0:
		slot = older
	skills[slot] = StringName(id)
	older = 1 - slot
	return true
