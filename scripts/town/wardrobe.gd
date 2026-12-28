class_name Wardrobe
extends RefCounted
## 着る物の表。どれも見た目だけで、強さには関わらない。絵は view/costume.gd。

## 着ける場所。同じ場所には1つだけ着けられる
const PLACES := { &"head": "頭", &"face": "顔", &"body": "体", &"back": "背中" }

## price: 仕立て屋の値段。0は、王様からしか手に入らない物。spare: もう持っている物を王様から取ったときの宝石
const TABLE := {
	&"glasses": { name = "丸めがね", place = &"face", price = 40 },
	&"straw": { name = "麦わら帽子", place = &"head", price = 60 },
	&"flowers": { name = "花かんむり", place = &"head", price = 80 },
	&"balloon": { name = "赤い風船", place = &"back", price = 100 },
	&"bunny": { name = "うさぎの耳", place = &"head", price = 130 },
	&"fish": { name = "背負い魚", place = &"back", price = 180 },
	&"cape": { name = "王様のマント", place = &"back", price = 0, spare = 8 },
	&"crown": { name = "王様の冠", place = &"head", price = 0, spare = 10 },
	&"armor": { name = "王様の鎧", place = &"body", price = 0, spare = 17 },
	&"arm": { name = "王様の腕", place = &"back", price = 0, spare = 30 },
	&"skull": { name = "王様の頭", place = &"head", price = 0, spare = 65 },
}


static func for_sale() -> Array:
	return TABLE.keys().filter(func(item: StringName) -> bool: return TABLE[item].price > 0)
