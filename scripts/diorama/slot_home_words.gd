class_name SlotHomeWords
extends Control
## 「英雄の帰還」の文字と、何連勝で何枚取ったか。

const H := preload("res://scripts/diorama/slot_home.gd")

var time := 0.0
var _parts: Array[SlotHomeLine] = []


func _ready() -> void:
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 3: # 塗りの範囲が違うので、1行ずつ置く
		var one := SlotHomeLine.new()
		one.kind = i
		add_child(one)
		_parts.append(one)


func show_at(now: float) -> void:
	time = now
	for one in _parts:
		one.show_at(now)
