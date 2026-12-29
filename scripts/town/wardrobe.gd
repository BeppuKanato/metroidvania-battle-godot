class_name Wardrobe
extends RefCounted
## 着る物の表。どれも見た目だけで、強さには関わらない。絵は view/costume.gd。

## 着ける場所。同じ場所には1つだけ着けられる
const PLACES := { &"head": "頭", &"face": "顔", &"body": "体", &"back": "背中" }

## price: 仕立て屋の値段（宝石）
const TABLE := {
	&"glasses": { name = "丸めがね", place = &"face", price = 40 },
	&"straw": { name = "麦わら帽子", place = &"head", price = 60 },
	&"flowers": { name = "花かんむり", place = &"head", price = 80 },
	&"balloon": { name = "赤い風船", place = &"back", price = 100 },
	&"bunny": { name = "うさぎの耳", place = &"head", price = 130 },
	&"fish": { name = "背負い魚", place = &"back", price = 180 },
}


static func for_sale() -> Array:
	return TABLE.keys().filter(func(item: StringName) -> bool: return TABLE[item].price > 0)
