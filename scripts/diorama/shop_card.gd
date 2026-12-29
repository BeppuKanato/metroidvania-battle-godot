class_name ShopCard
extends Control
## 道具屋の紙。出すのは、名前、値段、得意なこと、弱いことだけ。右上に所持金。

const PAPER := Color("fffaf0")
const INK := Color("5a4048")
const PICK := Color("e0604c")
const GREEN := Color("67a88a")
const EDGE := Color("d9c4a6")

var shop: ShopTrial
var _font: Font


func _ready() -> void:
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font


func _paper(at: Rect2, fill: Color, r: int, edge := Color.TRANSPARENT, wide := 0) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(r)
	box.border_color = edge
	box.set_border_width_all(wide)
	draw_style_box(box, at)


func _word(what: String, at: Vector2, big: int, color: Color, middle := false) -> float:
	var wide := _font.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	draw_string(_font, at + Vector2(-wide / 2.0 if middle else 0.0, big * 0.36), what, HORIZONTAL_ALIGNMENT_LEFT, -1, big, color)
	return wide


func _coin(at: Vector2, r: float) -> void:
	draw_circle(at, r, Color("d99a3e"), true, -1, true)
	draw_circle(at, r * 0.8, Color("f6c945"), true, -1, true)


func _draw() -> void:
	if not shop:
		return
	var glad: float = shop.clock - shop.bought_at if shop.bought_at >= 0.0 else 99.0
	var rise := smoothstep(ShopTrial.ARRIVE - 0.2, ShopTrial.ARRIVE + 0.1, shop.clock)
	# 所持金。買うと、数が減っていく
	var beat := exp(-glad * 6.0)
	_paper(Rect2(1086, 22 - 80 * (1.0 - rise), 168, 54), PAPER, 27, EDGE, 3)
	_coin(Vector2(1116, 49 - 80 * (1.0 - rise)), 15)
	_word(str(shop.money + int(ShopTrial.PRICE * (1.0 - smoothstep(0.1, 0.6, glad)))), Vector2(1186, 49 - 80 * (1.0 - rise)), int(27 + 5 * beat), INK, true)
	# 持っている物の印
	for i in Shops.WARES.size():
		if shop.owned.has(Shops.WARES[i]) and glad > 1.4:
			var p := shop._town.camera.unproject_position(shop._set.transform * (Shops.slot(i) + Vector3(0.15, 0.06, 0.35)))
			draw_circle(p, 13, PAPER, true, -1, true)
			draw_circle(p, 11, GREEN, true, -1, true)
			draw_polyline(PackedVector2Array([p + Vector2(-5, 0), p + Vector2(-1, 4), p + Vector2(5, -5)]), Color.WHITE, 3.0, true)
	if shop.cursor < 0:
		return
	var id: String = Shops.WARES[shop.cursor]
	var text: Array = ShopTrial.TEXT[id]
	var top := 720 - 138 * rise
	_paper(Rect2(174, top + 6, 940, 116), Color(0.3, 0.2, 0.2, 0.25), 26)
	_paper(Rect2(170, top, 940, 116), PAPER, 26, EDGE, 3)
	_word(text[0], Vector2(204, top + 58), 34, INK)
	draw_line(Vector2(400, top + 22), Vector2(400, top + 94), Color("eadcc4"), 3)
	for k in 2:
		var y := top + 38 + k * 42
		_paper(Rect2(424, y - 16, 62, 32), GREEN if k == 0 else Color("8a8aa8"), 10)
		_word(["得意", "弱い"][k], Vector2(455, y), 18, Color.WHITE, true)
		_word(text[1 + k], Vector2(502, y), 21, INK)
	var have := shop.owned.has(id)
	var push := 5.0 if glad < 0.12 else 0.0
	_paper(Rect2(896, top + 22 + push, 186, 72), GREEN if have else PICK, 20)
	if have:
		_word("買った", Vector2(989, top + 58 + push), 27, Color.WHITE, true)
	else:
		_word("買う", Vector2(916, top + 58), 27, Color.WHITE)
		_coin(Vector2(1006, top + 58), 13)
		_word(str(ShopTrial.PRICE), Vector2(1026, top + 58), 26, Color.WHITE)
