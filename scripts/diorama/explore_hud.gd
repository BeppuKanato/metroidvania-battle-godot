class_name ExploreHud
extends Control
## ダンジョンに潜っている間の画面表示。景色を隠さないよう、四隅と上だけを使う。
## 左上=自分の顔と体力（顔のまわりの輪が必殺技のゲージ） 上=4人の宝の数、多い順 右上=残り時間と、つぎの出来事
## 左下=宝とコイン 右下=武器とスキル。地図は、ボタンを押している間だけ開く。
## 数字と絵だけで見せ、文字はかけらで上がった能力だけ。値は、使う側が毎コマ入れる。

const PAPER := Color("fffaf0")
const INK := Color("5a4048")
const RED := Color("e0604c")
const GOLD := Color("ffd23f")
const DARK := Color(0.16, 0.10, 0.22, 0.72)
const LEAF := Color("7fce74")
const LOOT_AT := Vector2(66, 640)
const COIN_AT := Vector2(48, 690)
const SKILL_AT := [Vector2(1106, 648), Vector2(1212, 628)]
const ARM_AT := Vector2(1022, 670)
const FACE_AT := Vector2(74, 72)

var rise := 1.0              ## 出てくる具合。0=隠れている
var clock := 0.0             ## 経過秒。脈打つ動きに使う
var left := 120.0            ## 残り秒
var hp := 1.0
var hp_lag := 1.0            ## 少し遅れて減る分
var shake := 0.0
var special := 0.0           ## 0〜1
var people: Array = []       ## [{ look, loot, me }]
var loot_pop := 0.0
var coins := 0
var coin_pop := 0.0
var skills: Array = []       ## [{ id, button, wait, whole, ready }]。ready=使えるようになってからの秒
var arm := &"combo"
var arm_button := "X"
var special_button := "R"
var event := {}              ## { icon, wait, at: 画面の点, near: 着いたか }
var note := {}               ## { stat, text, at, age }
var flying: Array = []       ## 飛んでいるコイン [{ from, t }]
var loot: Array = []         ## 取った宝 [{ at: 画面の点, age, first: 1位になる宝か }]
var map := 0.0               ## 0=閉じている 1=開いている
var map_me := Vector2.ZERO

var _slots := {}             ## 人の番号 → いま並んでいる所（なめらかに入れ替わる）
var _font: Font


func _ready() -> void:
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font


func _paper(at: Rect2, fill: Color, r: float, edge := Color.TRANSPARENT, wide := 0) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(int(r))
	box.anti_aliasing_size = 0.8
	box.border_color = edge
	box.set_border_width_all(wide)
	draw_style_box(box, at)


## 景色の上でも読める、縁どりした数字
func _num(what: String, at: Vector2, big: int, color := Color.WHITE, middle := true) -> void:
	var f := Shout.FONT
	var wide := f.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	var p := at + Vector2(-wide / 2.0 if middle else 0.0, big * 0.36)
	draw_string_outline(f, p + Vector2(0, 2), what, HORIZONTAL_ALIGNMENT_LEFT, -1, big, int(big * 0.36), Color(INK, 0.95 * color.a))
	draw_string(f, p, what, HORIZONTAL_ALIGNMENT_LEFT, -1, big, color)


func _disc(at: Vector2, r: float, color: Color) -> void:
	draw_circle(at, r, color, true, -1, true)


func _pie(at: Vector2, r: float, part: float, color: Color) -> void:
	if part <= 0.002:
		return
	var out := PackedVector2Array([at])
	var steps := maxi(3, int(40 * part))
	for i in steps + 1:
		out.append(at + Vector2.from_angle(-PI / 2.0 - TAU * part * i / steps) * r)
	draw_colored_polygon(out, color)


func _badge(at: Vector2, what: String, on := true) -> void:
	var wide := _font.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	if wide > 14.0: # 「Shift」「R1」のように長い名前は、横に広げる
		_paper(Rect2(at - Vector2(wide / 2.0 + 9, 14), Vector2(wide + 18, 28)), INK if on else Color("5c5464"), 14, Color("fff3d8") if on else Color("8a7f8c"), 3)
	else:
		_disc(at, 14, Color("fff3d8") if on else Color("8a7f8c"))
		_disc(at, 11.5, INK if on else Color("5c5464"))
	draw_string(_font, at + Vector2(-wide / 2.0, 5.5), what, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE if on else Color("b8b0bc"))


func _coin(at: Vector2, r: float) -> void:
	_disc(at, r * 1.16, Color(INK, 0.9))
	_disc(at, r, Color("d99a3e"))
	_disc(at, r * 0.8, Color("f6c945"))


func _cup(at: Vector2, big: float) -> void:
	for a in 8:
		TreasureIcon.draw(self, at + Vector2.from_angle(a * TAU / 8.0) * big * 0.07, big, Color(INK, 0.9))
	TreasureIcon.draw(self, at, big)


func _draw() -> void:
	var hide := 1.0 - rise
	draw_set_transform(Vector2(0, -170 * hide))
	_draw_people()
	draw_set_transform(Vector2(-380 * hide, 0) + Vector2(sin(shake * 60.0), cos(shake * 47.0)) * 9.0 * shake)
	_draw_me()
	draw_set_transform(Vector2(320 * hide, 0))
	_draw_time()
	draw_set_transform(Vector2(0, 190 * hide))
	_draw_bag()
	_draw_skills()
	draw_set_transform(Vector2.ZERO)
	_draw_event()
	if map > 0.0:
		_draw_map()
	_draw_note()
	for one: Dictionary in flying:
		var u: float = one.t * one.t
		_coin((one.from as Vector2).lerp(COIN_AT, u) + Vector2(0, -110.0 * sin(u * PI)), lerpf(15, 11, u))
	for one: Dictionary in loot:
		_draw_loot(one)


# ---- 宝を取った瞬間 ----

const HOLD := 0.42           ## 頭の上で見せる長さ
const FLY := 0.80            ## 左下に収まるまで
const TINTS := ["ff6f7d", "ffd23f", "6fd8ff", "8ff07c", "ff9ae0"]


func _rays(at: Vector2, r: float, count: int, turn: float, color: Color) -> void:
	for i in count:
		var a := turn + TAU * i / count
		var wide := PI / count * 0.62
		var far := r * (1.0 if i % 2 == 0 else 0.72)
		draw_polygon(PackedVector2Array([at, at + Vector2.from_angle(a - wide) * far, at + Vector2.from_angle(a + wide) * far]), PackedColorArray([color, Color(color, 0), Color(color, 0)]))


func _spark(at: Vector2, r: float, color: Color, turn := 0.0) -> void: # 4つのとがりを持つ、きらめき
	if r < 0.5:
		return
	var out := PackedVector2Array()
	for i in 8:
		out.append(at + Vector2.from_angle(turn + TAU * i / 8.0) * (r if i % 2 == 0 else r * 0.3))
	draw_colored_polygon(out, color)


## 頭の上に大きく飛び出す → 光の筋と紙吹雪 → 尾を引いて左下へ → 着いた所でもう一度はじける
func _draw_loot(one: Dictionary) -> void:
	var t: float = one.age
	var from: Vector2 = one.at
	var big := 1.25 if one.first else 1.0
	if t < FLY:
		var out := 1.0 - pow(1.0 - clampf(t / 0.13, 0.0, 1.0), 3.0)
		var fade := 1.0 - smoothstep(HOLD - 0.05, HOLD + 0.16, t)
		_rays(from, 330.0 * big * out, 22, t * 1.6, Color(1.0, 0.85, 0.35, 0.62 * fade))
		_rays(from, 215.0 * big * out, 14, -t * 2.2, Color(1.0, 0.97, 0.75, 0.70 * fade))
		for k in 2: # 広がる輪
			var u := clampf((t - 0.09 * k) / 0.38, 0.0, 1.0)
			if u > 0.0 and u < 1.0:
				draw_arc(from, 40 + 250.0 * big * (1.0 - pow(1.0 - u, 2.5)), 0, TAU, 64, Color(1.0, 0.93, 0.6, 1.0 - u), 20.0 * (1.0 - u) + 1.0, true)
	var many := 60 if one.first else 40
	for i in many: # はじける紙と、きらめき
		if t > 1.0:
			break
		var a := i * 2.399
		var fast := (170.0 + 520.0 * fposmod(i * i * 0.271, 1.0)) * big
		var p := from + Vector2.from_angle(a) * fast * (1.0 - exp(-3.4 * t)) / 1.4 + Vector2(0, 330.0 * t * t)
		var tint := Color(Color(TINTS[i % TINTS.size()]), 1.0 - smoothstep(0.65, 1.0, t))
		if i % 3 == 0:
			_spark(p, 17.0 * (1.0 - t), Color(1, 1, 0.85, tint.a), t * 3.0)
		else:
			var side := Vector2.from_angle(a + t * 9.0) * 8.0
			var up := side.orthogonal() * (0.25 + 0.4 * absf(sin(t * 12.0 + i)))
			draw_colored_polygon(PackedVector2Array([p - side - up, p + side - up, p + side + up, p - side + up]), tint)
	if t < FLY:
		var at := from
		var size_now := 150.0 * big
		if t < HOLD: # 大きくふくらんで、ぷるんと落ち着く
			size_now *= 1.0 + 0.55 * exp(-9.0 * t) * cos(t * 26.0) - exp(-30.0 * t)
			at.y -= 34.0 * smoothstep(0.0, 0.2, t)
		else:
			var u := pow((t - HOLD) / (FLY - HOLD), 1.7)
			for k in 9: # 光の尾
				var v := pow(maxf(0.0, (t - HOLD) / (FLY - HOLD) - 0.045 * k), 1.7)
				_spark(_loot_path(from, v), 40.0 - 4.0 * k, Color(1.0, 0.88, 0.4, 0.75 - 0.08 * k), k * 0.6 + t * 8.0)
			at = _loot_path(from, u)
			size_now = lerpf(size_now, 56.0, u)
		_cup(at, maxf(8.0, size_now))
		_spark(at + Vector2(size_now * 0.24, -size_now * 0.3), size_now * 0.20 * (0.6 + 0.4 * sin(t * 22.0)), Color.WHITE, 0.0)
	else: # 収まった
		var u := clampf((t - FLY) / 0.45, 0.0, 1.0)
		if u < 1.0:
			_rays(LOOT_AT, 190.0 * (1.0 - pow(1.0 - u, 3.0)), 16, u, Color(1.0, 0.85, 0.35, 0.8 * (1.0 - u)))
			draw_arc(LOOT_AT, 30 + 130.0 * u, 0, TAU, 48, Color(1.0, 0.95, 0.65, 1.0 - u), 12.0 * (1.0 - u) + 1.0, true)
			for i in 14:
				var p := LOOT_AT + Vector2.from_angle(i * 2.399) * (40.0 + 130.0 * sqrt(u))
				_spark(p, 17.0 * (1.0 - u), Color(Color(TINTS[i % TINTS.size()]).lightened(0.3), 1.0), u * 3.0)
			_cup(LOOT_AT, 54 + 44 * sin(u * PI) * (1.0 - u))


func _loot_path(from: Vector2, u: float) -> Vector2:
	return (from + Vector2(0, -34)).lerp(LOOT_AT, u) + Vector2(0, -90.0 * sin(u * PI))


# ---- 自分 ----

func _draw_me() -> void:
	var at := FACE_AT
	var full := special >= 1.0
	var beat := 0.5 + 0.5 * sin(clock * 7.0)
	if full: # たまったら、輪が光って脈打つ
		_disc(at, 64 + 7 * beat, Color(1.0, 0.82, 0.3, 0.30))
		for i in 10:
			var a := clock * 0.9 + TAU * i / 10.0
			draw_colored_polygon(PackedVector2Array([at + Vector2.from_angle(a - 0.09) * 58, at + Vector2.from_angle(a) * (74 + 7 * beat), at + Vector2.from_angle(a + 0.09) * 58]), Color(1.0, 0.86, 0.35, 0.75))
	_disc(at, 58, DARK)
	draw_arc(at, 51, 0, TAU, 48, Color(1, 1, 1, 0.16), 9, true)
	if special > 0.0:
		draw_arc(at, 51, -PI / 2.0, -PI / 2.0 + TAU * minf(1.0, special), 48, GOLD if not full else GOLD.lightened(0.35 * beat), 9, true)
	_disc(at, 44, Color("fff3dc"))
	for one: Dictionary in people:
		if one.me:
			face(self, at + Vector2(0, 7), 27, one.look, hp < 0.35 or shake > 0.0)
	_badge(at + Vector2(42, 40), special_button, full)
	# 体力
	var bar := Rect2(142, 52, 236, 28)
	_paper(bar.grow(5), DARK, 19)
	if hp_lag > hp:
		_paper(Rect2(bar.position, Vector2(maxf(28.0, bar.size.x * hp_lag), 28)), Color("fff0d0"), 14)
	var tone := LEAF if hp > 0.5 else (Color("ffb648") if hp > 0.25 else Color("ff6a55"))
	if hp > 0.0:
		_paper(Rect2(bar.position, Vector2(maxf(28.0, bar.size.x * hp), 28)), tone, 14)
		_paper(Rect2(bar.position + Vector2(9, 5), Vector2(maxf(10.0, bar.size.x * hp - 18), 7)), Color(1, 1, 1, 0.38), 3)


# ---- 4人 ----

## 宝の多い順に、並びをすべらせる。毎コマ1回呼ぶ
func settle(delta: float) -> void:
	var order := range(people.size())
	order.sort_custom(func(a: int, b: int) -> bool: return people[a].loot > people[b].loot or people[a].loot == people[b].loot and _slots.get(a, a) < _slots.get(b, b)) # 同じ数なら、先に着いていた人が前
	for k in order.size():
		var i: int = order[k]
		_slots[i] = lerpf(_slots.get(i, float(k)), k, 1.0 - exp(-7.0 * delta))
	queue_redraw()


func _draw_people() -> void:
	for turn in 2: # 自分を最後に描いて、入れ替わるときに上を通す
		for i in people.size():
			if people[i].me != (turn == 1):
				continue
			var one: Dictionary = people[i]
			var x: float = 640 + (_slots[i] - (people.size() - 1) / 2.0) * 116
			var pop: float = one.get("pop", 0.0)
			var box := Rect2(x - 53, 14, 106, 48).grow(5.0 * pop)
			_paper(box, PAPER if one.me else DARK, 25, RED if one.me else Color.TRANSPARENT, 4 if one.me else 0)
			face(self, Vector2(x - 25, 42), 14.5, one.look, false)
			_cup(Vector2(x + 6, 38), 23)
			if _slots[i] < 0.5 and one.loot > 0: # いちばん多い人に、王冠
				var c := Vector2(x - 47, 17)
				var crown := PackedVector2Array()
				for q: Vector2 in [Vector2(-1, 0.7), Vector2(-1.15, -0.6), Vector2(-0.45, 0.0), Vector2(0, -1.0), Vector2(0.45, 0.0), Vector2(1.15, -0.6), Vector2(1, 0.7)]:
					crown.append(c + q.rotated(-0.35) * 13.0)
				draw_colored_polygon(crown, GOLD)
				crown.append(crown[0])
				draw_polyline(crown, INK, 2.5, true)
			_num(str(one.loot), Vector2(x + 31, 38), int(26 + 12 * pop))


## 顔。頭の形と色、帽子だけで見分ける
static func face(on: CanvasItem, at: Vector2, r: float, look: Dictionary, sad: bool) -> void:
	var skin := Color(look.skin)
	var tint := Color(look.get("tint", "e0604c"))
	# 頭の上に出る所
	for s: float in [-1.0, 1.0]:
		match look.head:
			"cat": on.draw_colored_polygon(PackedVector2Array([at + Vector2(s * 0.95, -0.35) * r, at + Vector2(s * 0.92, -1.45) * r, at + Vector2(s * 0.1, -0.85) * r]), skin)
			"bunny":
				for k in 6:
					on.draw_circle(at + Vector2(s * (0.38 + 0.05 * k), -0.9 - 0.17 * k) * r, r * 0.25, skin, true, -1, true)
			"bear": on.draw_circle(at + Vector2(s * 0.74, -0.74) * r, r * 0.42, skin, true, -1, true)
			"horn":
				for k in 5:
					on.draw_circle(at + Vector2(s * (0.7 + 0.42 * sin(k * 0.4)), -0.6 - 0.2 * k) * r, r * lerpf(0.25, 0.09, k / 4.0), Color("fbe3b4"), true, -1, true)
	if look.head == "drop":
		on.draw_colored_polygon(PackedVector2Array([at + Vector2(-0.84, -0.55) * r, at + Vector2(0, -1.8) * r, at + Vector2(0.84, -0.55) * r]), skin)
	var hat: String = look.get("hat", "")
	on.draw_circle(at, r, skin, true, -1, true)
	match hat:
		"cap":
			var top := PackedVector2Array()
			for k in 13:
				top.append(at + Vector2.from_angle(-PI + PI * k / 12.0) * r * 1.08 + Vector2(0, -0.22 * r))
			on.draw_colored_polygon(top, tint)
			on.draw_line(at + Vector2(-0.2, -0.22) * r, at + Vector2(1.35, -0.16) * r, tint.darkened(0.18), r * 0.24, true)
		"witch":
			on.draw_line(at + Vector2(-1.5, -0.42) * r, at + Vector2(1.5, -0.42) * r, tint.darkened(0.15), r * 0.26, true)
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(-0.8, -0.45) * r, at + Vector2(0.15, -1.75) * r, at + Vector2(0.8, -0.45) * r]), tint)
		"hood":
			var top := PackedVector2Array()
			for k in 13:
				top.append(at + Vector2.from_angle(-PI * 1.08 + PI * 1.16 * k / 12.0) * r * 1.12 + Vector2(0, -0.08 * r))
			on.draw_colored_polygon(top, tint)
	for s: float in [-1.0, 1.0]:
		var e := at + Vector2(s * 0.36, 0.14) * r
		if sad:
			on.draw_polyline(PackedVector2Array([e + Vector2(s * 0.16, -0.16) * r, e + Vector2(-s * 0.10, 0.0) * r, e + Vector2(s * 0.16, 0.16) * r]), INK, r * 0.11, true)
		else:
			on.draw_circle(e, r * 0.14, INK, true, -1, true)
			on.draw_circle(e + Vector2(0.05, -0.05) * r, r * 0.05, Color.WHITE, true, -1, true)
		on.draw_circle(at + Vector2(s * 0.62, 0.42) * r, r * 0.12, Color(1.0, 0.5, 0.5, 0.45), true, -1, true)


# ---- 時間と出来事 ----

func _draw_time() -> void:
	var whole := ceili(left)
	var last := 1.0 - smoothstep(29.6, 30.0, left) # 最後の30秒は、大きく、赤く
	var beat := pow(1.0 - fposmod(-left, 1.0), 3.0) if last > 0.5 else 0.0
	var big := int(lerpf(46, 84, last) + 12 * beat)
	var at := Vector2(lerpf(1206, 1146, last), lerpf(44, 62, last))
	if last < 0.5:
		_paper(Rect2(at + Vector2(-62, -30), Vector2(124, 58)), DARK, 29)
	_num("%d:%02d" % [whole / 60, whole % 60], at, big, Color.WHITE.lerp(Color("ff8a5c"), last))


## つぎの出来事。画面の外なら、端で方向をさす
func _draw_event() -> void:
	if event.is_empty() or rise < 1.0:
		return
	var at: Vector2 = event.at
	var inside := Rect2(96, 150, 1088, 400).has_point(at)
	var spot := Vector2(clampf(at.x, 74, 1206), clampf(at.y, 190, 455)) if not inside else at + Vector2(0, -78 - 6 * sin(clock * 5.0))
	var grow: float = 1.0 + 0.10 * sin(clock * 8.0)
	var r := 38.0 * grow * smoothstep(0.0, 0.25, event.age)
	if r < 3.0:
		return
	var way := (at - spot).angle() if not inside else PI / 2.0
	draw_colored_polygon(PackedVector2Array([spot + Vector2.from_angle(way) * (r + 24), spot + Vector2.from_angle(way + 0.62) * (r + 1), spot + Vector2.from_angle(way - 0.62) * (r + 1)]), GOLD)
	_disc(spot, r + 5, GOLD)
	_disc(spot, r, Color("5b3f8c"))
	for i in 3: # 宝が降る絵
		var fall := fposmod(clock * 0.9 + i * 0.37, 1.0)
		TreasureIcon.draw(self, spot + Vector2((i - 1) * 19, -17 + 32 * fall) * (r / 38.0), 23.0 * r / 38.0, Color(GOLD, sin(fall * PI)))
	if event.wait > 0.0: # 始まるまでの秒
		_pie(spot, r, clampf(event.wait / 10.0, 0.0, 1.0), Color(0.08, 0.02, 0.18, 0.5))
		_num(str(ceili(event.wait)), spot + Vector2(0, 2), 36)


# ---- 宝とコイン ----

func _draw_bag() -> void:
	var mine := 0
	for one: Dictionary in people:
		if one.me:
			mine = one.loot
	_paper(Rect2(20, 598, 158, 78), DARK, 38)
	_cup(LOOT_AT, 54 + 22 * loot_pop)
	_num(str(mine), LOOT_AT + Vector2(68, 0), int(56 + 40 * loot_pop), Color.WHITE.lerp(GOLD, loot_pop))
	_coin(COIN_AT, 11 + 4 * coin_pop)
	_num(str(coins), COIN_AT + Vector2(20, 0), int(26 + 7 * coin_pop), Color.WHITE, false)


# ---- 武器とスキル ----

func _draw_skills() -> void:
	_disc(ARM_AT, 35, DARK)
	_disc(ARM_AT, 30, Color("f3e2c6"))
	SkillIcon.draw(self, arm, ARM_AT, 36, INK)
	_badge(ARM_AT + Vector2(-26, 24), arm_button)
	for i in skills.size():
		var one: Dictionary = skills[i]
		var at: Vector2 = SKILL_AT[i]
		var tint := Color(one.tint)
		var ready: float = one.ready
		var can: bool = one.wait <= 0.0
		var r := 46.0
		if can and ready < 0.5: # もどった合図。輪が広がる
			var u := ready / 0.5
			draw_arc(at, r + 34 * u, 0, TAU, 40, Color(1, 1, 1, 1.0 - u), 7 * (1.0 - u) + 1, true)
			r += 9 * sin(u * PI)
		_disc(at, r + 6, DARK if not can else Color("fff3dc"))
		_disc(at, r, tint if can else tint.lerp(Color("3c3348"), 0.62))
		SkillIcon.draw(self, one.id, at, 52, Color.WHITE if can else Color(1, 1, 1, 0.45))
		if not can:
			_pie(at, r, one.wait / one.whole, Color(0.08, 0.04, 0.14, 0.62))
			_num(str(ceili(one.wait)), at + Vector2(0, 2), 40)
		_badge(at + Vector2(-34, 34), one.button, can)


# ---- 拾ったかけら ----

func _draw_note() -> void:
	if note.is_empty() or note.age > 1.7 or map > 0.5:
		return
	var up := smoothstep(0.0, 0.18, note.age)
	var fade := 1.0 - smoothstep(1.35, 1.7, note.age)
	var at: Vector2 = note.at + Vector2(0, -46.0 * up - 8.0 * note.age)
	var wide := Shout.FONT.get_string_size(note.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
	StatIcon.draw(self, note.stat, at + Vector2(-wide / 2.0 - 8, 0), 34, Color(INK, fade))
	StatIcon.draw(self, note.stat, at + Vector2(-wide / 2.0 - 10, -2), 32, Color(Color("8ff0c0"), fade))
	_num(note.text, at + Vector2(16, 0), 32, Color(Color("d8ffe8"), fade))


# ---- 地図 ----

## 部屋の並び。[x, y, 幅, 高さ, 通ったか]。仮の地図
const ROOMS := [[0, 2, 5, 2, true], [5, 2, 4, 3, true], [9, 2, 7, 3, true], [16, 2, 5, 3, false], [5, 0, 4, 2, true], [9, 5, 4, 2, true], [13, 5, 6, 2, false], [2, 5, 7, 2, true], [21, 1, 3, 4, false], [16, 0, 5, 2, false], [19, 5, 5, 2, false]]
const CELL := 34.0


func _draw_map() -> void:
	var u := 1.0 - pow(1.0 - map, 3.0)
	var box := Rect2(640 - 455 * u, 368 - 185 * u, 910 * u, 370 * u)
	_paper(Rect2(box.position + Vector2(6, 10), box.size), Color(0.1, 0.05, 0.15, 0.35 * u), 30)
	_paper(box, Color("f7e8c8"), 30, Color("c99a62"), 5)
	if u < 0.9:
		return
	var from := Vector2(640 - 12 * CELL, 368 - 3.5 * CELL)
	for one: Array in ROOMS:
		var at := Rect2(from + Vector2(one[0], one[1]) * CELL + Vector2(3, 3), Vector2(one[2], one[3]) * CELL - Vector2(6, 6))
		if one[4]:
			_paper(at, Color("cfa9d8"), 9, Color("8d5fa8"), 3)
		else: # まだ行っていない部屋は、うっすら
			_paper(at, Color(0.75, 0.62, 0.45, 0.22), 9, Color(0.6, 0.45, 0.3, 0.35), 2)
	for one: Array in [[Vector2(22.5, 3.0), 44.0]]: # 宝の「この辺り」
		var at: Vector2 = from + one[0] * CELL
		_disc(at, one[1], Color(1.0, 0.8, 0.2, 0.28))
		draw_arc(at, one[1], 0, TAU, 40, Color("e8a52c"), 4, true)
		TreasureIcon.draw(self, at + Vector2(-9, 0), 34, Color("e8a52c"))
		draw_string(Shout.FONT, at + Vector2(10, 13), "？", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, INK)
	if not event.is_empty(): # つぎの出来事の場所
		var at := from + Vector2(18.5, 3.5) * CELL
		_disc(at, 27 + 3 * sin(clock * 8.0), GOLD)
		_disc(at, 23, Color("5b3f8c"))
		_cup(at + Vector2(0, -3), 26)
	var here := from + map_me * CELL
	for one: Dictionary in people: # 自分のいる所。宝を3個以上持つ人は、居場所が見える
		if one.me:
			_disc(here, 25 + 4 * sin(clock * 6.0), Color(1, 1, 1, 0.55))
			_disc(here, 20, PAPER)
			face(self, here + Vector2(0, 3), 12.5, one.look, false)
		elif one.loot >= 3:
			var at := from + Vector2(3.4, 6.1) * CELL
			_disc(at, 20, DARK)
			face(self, at + Vector2(0, 3), 12.0, one.look, false)
