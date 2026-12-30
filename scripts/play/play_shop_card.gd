class_name PlayShopCard
extends ShopCard
## 遊べる街の道具屋の紙。下に、品物の名前・得意・弱いことと、決定ボタン。左上に、ダンジョンへ持っていく3つ。
## 所持金は、街と同じ右上の表示（PlayCard）を使う。

const DIM := Color("b8a8a0")
const ICONS := { "sword": &"combo", "mallet": &"hammer", "bow": &"bow" }
const SIZES := { "std": 1.0, "light": 0.75, "long": 1.12, "heavy": 1.25 }  ## 武器の違いを、絵の大きさで見せる


## ボタンの名前。at は真ん中
func _key(what: String, at: Vector2, color := INK) -> void:
	var wide := maxf(28.0, _font.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 18.0)
	_paper(Rect2(at - Vector2(wide / 2.0, 14), Vector2(wide, 28)), color, 10, PAPER, 2)
	_word(what, at, 17, Color.WHITE, true)


func _draw() -> void:
	var s := shop as PlayShop
	if not s or s.up <= 0.0:
		return
	position.x = (get_viewport_rect().size.x - 1280.0) / 2.0
	var keys := [Buttons.label(&"melee"), Buttons.label(&"magic1"), Buttons.label(&"magic2")]
	var kit: Array[String] = [PlayState.arm, String(PlayState.skills[0]), String(PlayState.skills[1])]
	var glad := s.clock - s.bought_at if s.bought_at >= 0.0 else 99.0
	# 棚の上の印。買った物はチェック、持っていく物はそのボタン
	for i in Shops.WARES.size():
		var id: String = Shops.WARES[i]
		if not s.owned.has(id) or i == s.cursor and glad < 1.4:
			continue
		var p := s.place.on_screen(s._set.transform * (Shops.slot(i) + Vector3(0.15, 0.06, 0.35))) - Vector2(position.x, 0)
		if id in kit:
			_key(keys[kit.find(id)], p, PICK)
			continue
		draw_circle(p, 13, PAPER, true, -1, true)
		draw_circle(p, 11, GREEN, true, -1, true)
		draw_polyline(PackedVector2Array([p + Vector2(-5, 0), p + Vector2(-1, 4), p + Vector2(5, -5)]), Color.WHITE, 3.0, true)
	_draw_kit(s, kit, keys)
	if s.cursor >= 0:
		_draw_ware(s, kit)


func _draw_kit(s: PlayShop, kit: Array[String], keys: Array) -> void:
	var top := 22.0 - 150.0 * (1.0 - s.up)
	_paper(Rect2(26, top + 6, 330, 122), Color(0.3, 0.2, 0.2, 0.25), 26)
	_paper(Rect2(22, top, 330, 122), PAPER, 26, EDGE, 3)
	for i in 3:
		var age: float = s.changed[i]
		var pop := sin(clampf(age / 0.35, 0.0, 1.0) * PI)
		var at := Vector2(78 + i * 108, top + 50 - 8.0 * pop)
		var tint := Color("5b4a63") if i == 0 else Color("6f5f86")
		_paper(Rect2(at - Vector2(36, 36), Vector2(72, 72)).grow(6.0 * pop), tint.lerp(PICK, 1.0 - smoothstep(0.0, 0.8, age)), 16)
		var part := kit[i].split("_")
		SkillIcon.draw(self, ICONS[part[0]] if i == 0 else StringName(kit[i]), at, 42.0 * (SIZES[part[1]] if i == 0 else 1.0), Color("fff4df"))
		_key(keys[i], at + Vector2(-32, -30), PICK)
		_word(ShopTrial.TEXT[kit[i]][0], Vector2(78 + i * 108, top + 104), 18, INK, true)


func _draw_ware(s: PlayShop, kit: Array[String]) -> void:
	var id: String = Shops.WARES[s.cursor]
	var text: Array = ShopTrial.TEXT[id]
	var top := 720 - 138 * s.up
	_paper(Rect2(94, top + 6, 1000, 116), Color(0.3, 0.2, 0.2, 0.25), 26)
	_paper(Rect2(90, top, 1000, 116), PAPER, 26, EDGE, 3)
	_word(text[0], Vector2(122, top + 58), 32, INK)
	draw_line(Vector2(312, top + 22), Vector2(312, top + 94), Color("eadcc4"), 3)
	for k in 2:
		var y := top + 38 + k * 42
		_paper(Rect2(332, y - 16, 62, 32), GREEN if k == 0 else Color("8a8aa8"), 10)
		_word(["得意", "弱い"][k], Vector2(363, y), 18, Color.WHITE, true)
		_word(text[1 + k], Vector2(410, y), 21, INK)
	var have := s.owned.has(id)
	var held := id in kit
	var enough := PlayState.money >= ShopTrial.PRICE
	var sink := 5.0 if s.push < 0.12 else 0.0
	var sway := sin(s.poor * 50.0) * 7.0 * exp(-s.poor * 8.0)
	var box := Rect2(824 + sway, top + 24 + sink, 242, 72)
	_paper(box, GREEN if held else PICK if have or enough else Color("d8c8b4"), 20)
	var mid := box.get_center() + Vector2(0, 3)
	if held:
		_word("持っている", mid, 27, Color.WHITE, true)
	elif have:
		_word("これにする", mid, 27, Color.WHITE, true)
	else:
		_word("買う", Vector2(box.position.x + 46, mid.y), 27, Color.WHITE)
		_coin(Vector2(box.position.x + 142, mid.y), 13)
		_word(str(ShopTrial.PRICE), Vector2(box.position.x + 164, mid.y), 26, Color.WHITE)
	if not held:
		_key(Buttons.label(&"jump"), Vector2(box.get_center().x, box.position.y - 4))
	# もどる
	_paper(Rect2(1112, top + 34, 146, 52), PAPER, 26, EDGE, 3)
	var back := Buttons.label(&"dash") if Buttons.using_pad else Buttons.label(&"pause")
	_key(back, Vector2(1150, top + 60))
	_word("もどる", Vector2(1212, top + 60), 20, INK, true)
