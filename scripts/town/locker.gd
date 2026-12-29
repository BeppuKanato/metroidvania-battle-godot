class_name Locker
extends RefCounted
## 試合をまたいで残るもの。宝石、持っている着る物、壁画の進み具合。ファイルに保存する。
## 強さに関わるものは、ここに入れない（対戦を公平に保つため）。

static var path := "user://town.cfg"  ## 検査では別のファイルに替える

var gems := 0
var owned: Array[StringName] = []
var worn := {}                       ## { 場所: 品 }
var pieces: Array[int] = []          ## はまった壁画のかけら。はまった順
var fresh: Array[int] = []           ## はまったが、まだ壁画の前で見ていないかけら
var last_arm := ""                   ## 前の試合で選んだ武器
var matches := 0
var seen := {}                       ## 一度だけ見せる案内を、もう見たか


static func read() -> Locker:
	var locker := Locker.new()
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return locker
	for field: String in ["gems", "worn", "last_arm", "matches", "seen"]:
		locker.set(field, file.get_value("town", field, locker.get(field)))
	locker.owned.assign(file.get_value("town", "owned", []).filter(func(item: StringName) -> bool: return Wardrobe.TABLE.has(item))) # なくした品は忘れる
	for place: StringName in locker.worn.keys():
		if not Wardrobe.TABLE.has(locker.worn[place]):
			locker.worn.erase(place)
	locker.pieces.assign(file.get_value("town", "pieces", []))
	locker.fresh.assign(file.get_value("town", "fresh", []))
	return locker


func save() -> void:
	var file := ConfigFile.new()
	for field: String in ["gems", "owned", "worn", "pieces", "fresh", "last_arm", "matches", "seen"]:
		file.set_value("town", field, get(field))
	file.save(path)


func has(item: StringName) -> bool:
	return item in owned


func is_wearing(item: StringName) -> bool:
	return worn.get(Wardrobe.TABLE[item].place, &"") == item


## 着る。もう着ていれば脱ぐ
func wear(item: StringName) -> void:
	var place: StringName = Wardrobe.TABLE[item].place
	if is_wearing(item):
		worn.erase(place)
	elif has(item):
		worn[place] = item
	save()


func buy(item: StringName) -> bool:
	var price: int = Wardrobe.TABLE[item].price
	if has(item) or price <= 0 or gems < price:
		return false
	gems -= price
	owned.append(item)
	save()
	return true
