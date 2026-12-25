class_name Hud
extends CanvasLayer
## 画面の文字と小さな地図。

@onready var _coins: Label = $Coins
@onready var _title: Label = $Title
@onready var _hint: Label = $Hint
@onready var _map: MiniMap = $MiniMap

var _tween: Tween


func setup(view: MazeView, treasures: Array[Treasure], player: Player) -> void:
	_map.setup(view, treasures, player)
	_title.modulate.a = 0.0
	coins(0, 0, treasures.size())


func coins(amount: int, found: int, total: int) -> void:
	_coins.text = "通貨 %d　宝 %d / %d" % [amount, found, total]


func title(text: String, seconds: float) -> void:
	if _tween:
		_tween.kill()
	_title.text = text
	_title.scale = Vector2.ONE * 1.15
	_title.pivot_offset = _title.size / 2.0
	_tween = create_tween()
	_tween.tween_property(_title, "modulate:a", 1.0, 0.35)
	_tween.parallel().tween_property(_title, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(seconds)
	_tween.tween_property(_title, "modulate:a", 0.0, 0.6)


func hint(text: String) -> void:
	_hint.text = text


func toggle_map() -> void:
	_map.large = not _map.large
