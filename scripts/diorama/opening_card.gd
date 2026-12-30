class_name OpeningCard
extends ReturnCard
## 起動してすぐの画面の、題と選ぶボタン。場面が替わるときの、丸い幕も描く。

const MENU := ["つづきから", "はじめから", "みんなで対戦", "設定"]
const RED := Color("e0604c")

var title := ""
var pick := 0.0              ## 「はじめから」に合わせる秒
var press := 0.0             ## 押す秒
var cuts: Array = []         ## [真ん中の秒, 閉じる所, ひらく所, 色]。場所は画面の点


func _draw() -> void:
	if time < press + 0.6:
		var gone := smoothstep(press + 0.1, press + 0.5, time)
		Shout.draw(self, title, Vector2(640, 122 - 280 * gone), 126, time - 0.5, 99.0, Color("ffd84a"), Color("fffaf0"), Color("7a3f8c"))
		var up := smoothstep(1.5, 1.9, time) - gone
		var push := smoothstep(press - 0.12, press - 0.02, time)
		for i in MENU.size():
			var on := i == 1 and time > pick
			var at := Rect2(640 - 4 * 130 + i * 260 + 10, 720 - 116 * up + (6.0 * push if on else 0.0), 240, 74)
			_paper(Rect2(at.position + Vector2(0, 7 - (6.0 * push if on else 0.0)), at.size), Color("a83e2c") if on else Color(0.42, 0.34, 0.4, 0.8), 24)
			_paper(at, RED if on else PAPER, 24, Color("fff3d8"), 5 if on else 0)
			# はじめて遊ぶときは、「つづきから」は選べない
			_word(MENU[i], at.get_center(), 28, Color.WHITE if on else (INK if i > 0 else Color("c4b4a8")))
	for one: Array in cuts:
		var t: float = time - one[0]
		if absf(t) > 0.42:
			continue
		var c: Vector2 = one[1] if t < 0.0 else one[2]
		var r := 1500.0 * pow(clampf((absf(t) - 0.03) / 0.39, 0.0, 1.0), 1.6)
		for i in 48:
			var a := Vector2.from_angle(TAU * i / 48.0)
			var b := Vector2.from_angle(TAU * (i + 1) / 48.0)
			draw_colored_polygon(PackedVector2Array([c + a * r, c + b * r, c + b * 3200.0, c + a * 3200.0]), one[3])
