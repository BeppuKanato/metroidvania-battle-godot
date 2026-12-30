class_name Doll
extends Node3D
## 立体の街を歩く人形。丸い頭、三角の服、宙に浮いた丸い手を、街と同じ塗りで立体にしたもの。進む向きへ体ごと振り向く。
## 動きは MOVES の表で決まる。「いつ、体と手がどこにあるか」を並べると、間はなめらかにつながる。

const SKIN := Color("f7f3ea")
const DARK := Color("3a303c")
const LOOKS := {
	"hero": { cloth = "eee0c4", hat = "", extra = "scarf" },
	"baker": { cloth = "eeb06a", hat = "chef", extra = "apron" },
	"blue": { cloth = "6ea3d6", hat = "witch", tint = "4a7cba", extra = "" },
	"green": { cloth = "8cbf7c", hat = "hood", tint = "67a066", extra = "shield" },
	"violet": { cloth = "b797d6", hat = "ears", tint = "8f6fbe", extra = "bow" },
}

## 鏡の前で選べるもの。体の色は、頭と手の色
const SKINS := ["f7f3ea", "f6d9c0", "f4b8a8", "f2a0b4", "e8a45c", "f3d274", "b9d98a", "86c9a0", "8fd0dc", "8fb0e6", "b9a0e0", "8d8794"]
const HEADS := ["round", "cat", "bunny", "bear", "horn", "drop"]
const EYES := ["tall", "round", "sleepy", "smile", "shiny", "sharp"]

## 体の状態。lean=前かがみ roll=横の傾き twist=ひねり squash=のびちぢみ lift=高さ ahead=前へ出る nod=頭の前後
## right・left=手の位置 tool=持ち物の角度（0で真上、90で前）。角度は度
const REST := { lean = 0.0, roll = 0.0, twist = 0.0, squash = 0.0, lift = 0.0, ahead = 0.0, nod = 0.0,
	right = Vector3(-0.35, 0.42, 0.12), left = Vector3(0.35, 0.42, 0.12), tool = 18.0 }

## 動きの表。[秒, 変わるところ]。書いていないところは REST のまま
const MOVES := {
	&"swing": [
		[0.00, {}],
		[0.26, { lean = -15.0, twist = 32.0, squash = 0.07, nod = -8.0, right = Vector3(-0.30, 1.02, -0.22), left = Vector3(0.26, 0.56, 0.32), tool = -58.0 }],
		[0.40, { lean = -19.0, twist = 38.0, squash = 0.09, nod = -10.0, right = Vector3(-0.30, 1.06, -0.27), left = Vector3(0.24, 0.58, 0.34), tool = -68.0 }],
		[0.47, { lean = 27.0, twist = -24.0, squash = -0.13, ahead = 0.24, nod = 14.0, right = Vector3(-0.10, 0.56, 0.44), left = Vector3(0.36, 0.52, -0.26), tool = 72.0 }],
		[0.66, { lean = 21.0, twist = -20.0, squash = -0.05, ahead = 0.22, nod = 10.0, right = Vector3(-0.10, 0.54, 0.44), left = Vector3(0.36, 0.48, -0.20), tool = 77.0 }],
		[0.95, {}]],
	&"jump": [
		[0.00, {}],
		[0.14, { squash = -0.20, lean = 8.0, right = Vector3(-0.38, 0.30, -0.10), left = Vector3(0.38, 0.30, -0.10) }],
		[0.22, { squash = 0.17, lift = 0.35, nod = -8.0, right = Vector3(-0.42, 0.80, 0.05), left = Vector3(0.42, 0.80, 0.05) }],
		[0.42, { squash = 0.03, lift = 0.92, right = Vector3(-0.50, 0.92, 0.05), left = Vector3(0.50, 0.92, 0.05) }],
		[0.62, { squash = 0.11, lift = 0.36, nod = 8.0, right = Vector3(-0.47, 1.05, 0.0), left = Vector3(0.47, 1.05, 0.0) }],
		[0.69, { squash = -0.22, nod = 8.0, right = Vector3(-0.46, 0.34, 0.12), left = Vector3(0.46, 0.34, 0.12) }],
		[0.83, { squash = 0.05 }],
		[0.95, {}]],
	&"dive": [ # 穴へ飛び込む。しゃがんで、両手を上げて跳ぶ
		[0.00, {}],
		[0.16, { squash = -0.20, lean = 10.0, right = Vector3(-0.38, 0.28, -0.12), left = Vector3(0.38, 0.28, -0.12) }],
		[0.28, { squash = 0.16, lean = 6.0, right = Vector3(-0.34, 1.20, 0.1), left = Vector3(0.34, 1.20, 0.1) }],
		[1.60, { squash = 0.10, lean = 4.0, right = Vector3(-0.40, 1.16, 0.05), left = Vector3(0.40, 1.16, 0.05) }]],
	&"slash_a": [ # 剣の1回目。右上から左下へ
		[0.00, { twist = 26.0, right = Vector3(-0.34, 0.86, -0.12), tool = -40.0 }],
		[0.09, { lean = 14.0, twist = -28.0, ahead = 0.14, right = Vector3(0.10, 0.52, 0.42), left = Vector3(0.36, 0.5, -0.2), tool = 95.0 }],
		[0.24, { lean = 10.0, twist = -24.0, ahead = 0.14, right = Vector3(0.12, 0.50, 0.40), left = Vector3(0.36, 0.5, -0.2), tool = 100.0 }]],
	&"slash_b": [ # 2回目。返す刀で、下から上へ
		[0.00, { lean = 10.0, twist = -24.0, ahead = 0.14, right = Vector3(0.12, 0.50, 0.40), tool = 100.0 }],
		[0.10, { lean = -2.0, twist = 22.0, ahead = 0.22, squash = 0.06, right = Vector3(-0.30, 0.98, 0.36), left = Vector3(0.3, 0.42, 0.1), tool = 30.0 }],
		[0.26, { twist = 26.0, ahead = 0.22, right = Vector3(-0.33, 1.02, 0.18), tool = -10.0 }]],
	&"slash_c": [ # 3回目。大きく振りかぶって、強く
		[0.00, { twist = 26.0, ahead = 0.2, right = Vector3(-0.33, 1.02, 0.18), tool = -10.0 }],
		[0.18, { lean = -16.0, twist = 34.0, squash = 0.10, lift = 0.14, right = Vector3(-0.28, 1.18, -0.24), left = Vector3(0.26, 0.7, 0.34), tool = -70.0 }],
		[0.27, { lean = 26.0, twist = -22.0, squash = -0.12, ahead = 0.36, right = Vector3(-0.06, 0.46, 0.48), left = Vector3(0.36, 0.5, -0.26), tool = 98.0 }],
		[0.70, { lean = 22.0, twist = -18.0, squash = -0.05, ahead = 0.34, nod = 8.0, right = Vector3(-0.06, 0.44, 0.48), left = Vector3(0.36, 0.48, -0.2), tool = 102.0 }],
		[0.95, {}]],
	&"shoot": [ # 弓。引きしぼって放す
		[0.00, {}],
		[0.16, { twist = -14.0, right = Vector3(-0.12, 0.72, 0.52), left = Vector3(0.12, 0.72, 0.36), tool = 0.0 }],
		[0.40, { lean = -6.0, twist = -20.0, right = Vector3(-0.12, 0.74, 0.54), left = Vector3(0.20, 0.74, -0.04), tool = 0.0 }],
		[0.45, { lean = -10.0, twist = -14.0, ahead = -0.05, right = Vector3(-0.12, 0.76, 0.50), left = Vector3(0.36, 0.80, -0.20), tool = -8.0 }],
		[0.62, { right = Vector3(-0.14, 0.72, 0.48), left = Vector3(0.32, 0.6, 0.0), tool = 0.0 }],
		[0.75, {}]],
	&"cast": [ # スキル。両手を引いて、前へ押し出す
		[0.00, {}],
		[0.20, { lean = -10.0, squash = -0.06, right = Vector3(-0.22, 0.60, -0.10), left = Vector3(0.22, 0.60, -0.10) }],
		[0.30, { lean = 14.0, squash = 0.07, ahead = 0.10, right = Vector3(-0.12, 0.74, 0.50), left = Vector3(0.12, 0.74, 0.50) }],
		[0.60, { lean = 8.0, ahead = 0.08, right = Vector3(-0.13, 0.72, 0.48), left = Vector3(0.13, 0.72, 0.48) }],
		[0.80, {}]],
	&"charge": [ # 剣を後ろへ引いて、腰を落としてためる
		[0.00, {}],
		[0.35, { lean = 16.0, twist = 30.0, squash = -0.10, nod = -10.0, right = Vector3(-0.40, 0.50, -0.26), left = Vector3(0.24, 0.56, 0.36), tool = -112.0 }],
		[30.0, { lean = 20.0, twist = 34.0, squash = -0.13, nod = -13.0, right = Vector3(-0.42, 0.48, -0.30), left = Vector3(0.24, 0.56, 0.38), tool = -116.0 }]],
	&"guard": [ # 重い剣を前に構えて待つ
		[0.00, {}],
		[0.40, { lean = 6.0, twist = -10.0, right = Vector3(-0.10, 0.62, 0.42), left = Vector3(0.10, 0.52, 0.40), tool = 34.0 }],
		[30.0, { lean = 6.0, twist = -10.0, right = Vector3(-0.10, 0.62, 0.42), left = Vector3(0.10, 0.52, 0.40), tool = 34.0 }]],
	&"weep": [ # 力がぬけてすわりこみ、両手で顔をおさえる
		[0.00, {}],
		[0.70, { lean = 5.0, squash = -0.16, nod = 9.0, right = Vector3(-0.17, 0.78, 0.33), left = Vector3(0.17, 0.78, 0.33) }],
		[30.0, { lean = 6.0, squash = -0.17, nod = 10.0, right = Vector3(-0.17, 0.78, 0.33), left = Vector3(0.17, 0.78, 0.33) }]],
	&"tend": [ # そばにしゃがんで、手をさしのべる
		[0.00, {}],
		[0.50, { lean = 9.0, squash = -0.17, nod = 9.0, right = Vector3(-0.12, 0.50, 0.52), left = Vector3(0.20, 0.52, 0.48) }],
		[30.0, { lean = 9.0, squash = -0.17, nod = 10.0, right = Vector3(-0.12, 0.50, 0.52), left = Vector3(0.20, 0.52, 0.48) }]],
	&"kneel": [ # 打たれて、剣を杖にして膝をつく
		[0.00, { lean = 20.0, twist = 34.0, right = Vector3(-0.42, 0.48, -0.30), tool = -116.0 }],
		[0.12, { lean = -26.0, lift = 0.14, right = Vector3(-0.46, 0.74, 0.30), left = Vector3(0.46, 0.7, 0.3), tool = 20.0 }],
		[0.45, { lean = 22.0, squash = -0.26, nod = 26.0, right = Vector3(-0.12, 0.62, 0.46), left = Vector3(0.10, 0.5, 0.44), tool = 176.0 }],
		[30.0, { lean = 26.0, squash = -0.28, nod = 30.0, right = Vector3(-0.12, 0.60, 0.46), left = Vector3(0.10, 0.48, 0.44), tool = 176.0 }]],
	&"cutthrough": [ # 駆け抜けて斬り、振り切ったまま止まる
		[0.00, { lean = 24.0, twist = 34.0, squash = -0.1, right = Vector3(-0.42, 0.48, -0.30), tool = -116.0 }],
		[0.10, { lean = 34.0, twist = -10.0, squash = 0.06, right = Vector3(-0.10, 0.62, 0.52), left = Vector3(0.36, 0.5, -0.3), tool = 86.0 }],
		[0.20, { lean = 18.0, twist = -40.0, squash = -0.10, right = Vector3(0.22, 0.66, 0.40), left = Vector3(0.40, 0.46, -0.24), tool = 100.0 }],
		[30.0, { lean = 14.0, twist = -42.0, squash = -0.10, right = Vector3(0.24, 0.66, 0.38), left = Vector3(0.40, 0.46, -0.24), tool = 100.0 }]],
	&"raise": [ # 剣を高く掲げる
		[0.00, { lean = 14.0, twist = -42.0, squash = -0.10, right = Vector3(0.24, 0.66, 0.38), tool = 100.0 }],
		[0.45, { nod = -14.0, squash = 0.05, right = Vector3(-0.22, 1.42, 0.10), left = Vector3(0.34, 0.5, 0.1), tool = -4.0 }],
		[30.0, { nod = -12.0, squash = 0.02, right = Vector3(-0.22, 1.40, 0.10), left = Vector3(0.34, 0.48, 0.1), tool = -6.0 }]],
	&"clap": [ # 拍手。4回たたく
		[0.00, {}],
		[0.10, { squash = 0.04, right = Vector3(-0.26, 0.74, 0.30), left = Vector3(0.26, 0.74, 0.30) }],
		[0.18, { right = Vector3(-0.07, 0.72, 0.40), left = Vector3(0.07, 0.72, 0.40) }],
		[0.30, { squash = 0.05, lift = 0.05, right = Vector3(-0.26, 0.76, 0.30), left = Vector3(0.26, 0.76, 0.30) }],
		[0.38, { right = Vector3(-0.07, 0.72, 0.40), left = Vector3(0.07, 0.72, 0.40) }],
		[0.50, { squash = 0.05, lift = 0.05, right = Vector3(-0.26, 0.76, 0.30), left = Vector3(0.26, 0.76, 0.30) }],
		[0.58, { right = Vector3(-0.07, 0.72, 0.40), left = Vector3(0.07, 0.72, 0.40) }],
		[0.70, { squash = 0.04, right = Vector3(-0.26, 0.74, 0.30), left = Vector3(0.26, 0.74, 0.30) }],
		[0.78, { right = Vector3(-0.07, 0.72, 0.40), left = Vector3(0.07, 0.72, 0.40) }],
		[0.92, {}]],
	&"hop": [ # 鏡の前で、見た目が変わったときの小さな弾み
		[0.00, { squash = -0.10 }],
		[0.12, { squash = 0.07, lift = 0.10, right = Vector3(-0.40, 0.56, 0.12), left = Vector3(0.40, 0.56, 0.12) }],
		[0.24, { squash = -0.07 }],
		[0.36, { squash = 0.02 }],
		[0.46, {}]],
	&"hurt": [
		[0.00, {}],
		[0.05, { lean = -30.0, roll = 9.0, ahead = -0.16, lift = 0.10, squash = -0.10, nod = -14.0, right = Vector3(-0.44, 0.74, 0.36), left = Vector3(0.44, 0.70, 0.36) }],
		[0.22, { lean = -24.0, roll = -7.0, ahead = -0.42, lift = 0.12, squash = 0.04, nod = -6.0, right = Vector3(-0.46, 0.66, 0.34), left = Vector3(0.46, 0.76, 0.32) }],
		[0.34, { lean = 13.0, ahead = -0.50, squash = -0.13, nod = 12.0, right = Vector3(-0.30, 0.36, 0.30), left = Vector3(0.30, 0.36, 0.30) }],
		[0.62, { lean = 8.0, ahead = -0.50, squash = -0.04, nod = 9.0 }],
		[0.90, { ahead = -0.50 }]],
	&"cheer": [
		[0.00, {}],
		[0.14, { squash = -0.17, nod = 8.0, right = Vector3(-0.22, 0.40, 0.30), left = Vector3(0.22, 0.40, 0.30), tool = 0.0 }],
		[0.22, { squash = 0.02, lift = 0.10, right = Vector3(-0.15, 0.92, 0.52), left = Vector3(0.15, 0.92, 0.52), tool = 0.0 }],
		[0.32, { squash = 0.11, lift = 0.42, nod = -14.0, roll = 6.0, right = Vector3(-0.13, 1.46, 0.10), left = Vector3(0.13, 1.46, 0.10), tool = 0.0 }],
		[0.50, { squash = -0.12, nod = -10.0, right = Vector3(-0.13, 1.36, 0.10), left = Vector3(0.13, 1.36, 0.10), tool = 0.0 }],
		[0.68, { squash = 0.11, lift = 0.42, nod = -14.0, roll = -6.0, right = Vector3(-0.13, 1.46, 0.10), left = Vector3(0.13, 1.46, 0.10), tool = 0.0 }],
		[0.86, { squash = -0.12, nod = -10.0, right = Vector3(-0.13, 1.36, 0.10), left = Vector3(0.13, 1.36, 0.10), tool = 0.0 }],
		[1.30, { nod = -10.0, right = Vector3(-0.13, 1.42, 0.10), left = Vector3(0.13, 1.42, 0.10), tool = 0.0 }],
		[1.42, { right = Vector3(-0.17, 0.95, 0.50), left = Vector3(0.17, 0.95, 0.50), tool = 4.0 }],
		[1.55, {}]],
}

var way := Vector2(0, 1)      ## 向き。x=右、y=手前
var speed := 0.0
var airborne := false
var rise := 0.0               ## 空中での縦の速さ。上向きがプラス
var shine := 0.0              ## 暗い所でも見えるように、体を少し光らせる
var move := &""               ## 今の動き。空なら、立つか歩く
var move_time := 0.0

var _body := Node3D.new()
var _head := Node3D.new()
var _hat := Node3D.new()      ## 頭の真ん中を中心に傾ける
var _right := Node3D.new()
var _left := Node3D.new()
var _tool: Node3D
var _heavy := false           ## 長い物を持っているか。顔にかぶらないよう、肩にかつぐ
var _tail: Node3D
var _eyes: Array[Node3D] = []
var _skin := SKIN
var _facing := 0.0
var _step := 0.0
var _blink := 2.0
var _landed := 1.0            ## 着地してからの秒


func setup(who: String) -> void:
	dress(LOOKS[who])


## l: { cloth=服の色, hat=帽子の形, tint=帽子の色, extra=持ち物, skin=体の色, head=頭の形, eyes=目 }
func dress(l: Dictionary) -> void:
	var cloth := Color(l.cloth)
	var tint := Color(l.get("tint", l.cloth))
	_skin = Color(l.get("skin", SKIN))
	add_child(_body)
	_head.position.y = 0.98
	for part: Node3D in [_head, _right, _left]:
		_body.add_child(part)
	_head.add_child(_hat)
	for x: float in [-0.11, 0.11]:
		_ball(_body, Vector3(x, 0.05, 0.03), Vector3(0.09, 0.055, 0.12), DARK)
	Kit.put(_body, Kit.lathe([[0.0, 0.07], [0.3, 0.07], [0.35, 0.1], [0.345, 0.15], [0.28, 0.34], [0.2, 0.56], [0.12, 0.74], [0.0, 0.8]], 32), Vector3.ZERO, _paint(cloth))
	_make_head(String(l.get("head", "round")), String(l.hat))
	for hand: Node3D in [_right, _left]:
		_ball(hand, Vector3.ZERO, Vector3(0.085, 0.085, 0.085), _skin)
	for x: float in [-1.0, 1.0]: # 目とほお
		_eyes.append(_make_eye(x, String(l.get("eyes", "tall"))))
		_ball(_head, Vector3(x * 0.158, -0.08, 0.236), Vector3(0.044, 0.026, 0.02), Color("f3bdb0") if _skin == SKIN else _skin.lerp(Color("f0808e"), 0.62))
	match String(l.hat):
		"chef":
			Kit.put(_hat, Kit.lathe([[0.2, 0.16], [0.225, 0.32], [0.0, 0.34]], 28), Vector3.ZERO, Kit.paint(Color("fffaf0")))
			for i in 5:
				var a := TAU * i / 5.0
				_ball(_hat, Vector3(cos(a) * 0.13, 0.39, sin(a) * 0.13), Vector3(0.15, 0.13, 0.15), Color("fffaf0"))
			_ball(_hat, Vector3(0, 0.47, 0), Vector3(0.15, 0.11, 0.15), Color("fffaf0"))
		"witch":
			_hat.rotation_degrees.x = -7
			Kit.put(_hat, Kit.lathe([[0.0, 0.15], [0.41, 0.15], [0.43, 0.175], [0.39, 0.2], [0.24, 0.21], [0.17, 0.4], [0.09, 0.58], [0.0, 0.64]], 36), Vector3.ZERO, _paint(tint))
			Kit.put(_hat, Kit.lathe([[0.248, 0.2], [0.232, 0.26]], 36), Vector3.ZERO, Kit.paint(tint.darkened(0.3)))
			Kit.put(_hat, Kit.lathe([[0.095, 0.0], [0.06, 0.1], [0.0, 0.17]], 18), Vector3(0, 0.55, 0.0), _paint(tint), Vector3(-55, 0, 0))
		"hood":
			_hat.rotation_degrees.x = -24
			Kit.put(_hat, Kit.lathe([[0.3, -0.06], [0.33, -0.04], [0.335, 0.04], [0.305, 0.16], [0.225, 0.26], [0.11, 0.32], [0.0, 0.33]], 36), Vector3.ZERO, _paint(tint))
			Kit.put(_hat, Kit.lathe([[0.11, 0.0], [0.06, 0.13], [0.0, 0.22]], 18), Vector3(0, 0.29, -0.02), _paint(tint), Vector3(-22, 0, 0))
		"ears":
			_hat.rotation_degrees.x = -14
			Kit.put(_hat, Kit.lathe([[0.29, 0.03], [0.322, 0.05], [0.31, 0.14], [0.23, 0.25], [0.11, 0.31], [0.0, 0.32]], 36), Vector3.ZERO, _paint(tint))
			for x: float in ([-1.0, 1.0] if String(l.get("head", "round")) == "round" else []): # 自分の耳や角があれば、帽子の耳は付けない
				Kit.put(_hat, Kit.lathe([[0.1, 0.0], [0.055, 0.13], [0.0, 0.24]], 18), Vector3(x * 0.17, 0.22, 0.0), _paint(tint), Vector3(0, 0, -x * 16))
		"cap":
			_hat.rotation_degrees.x = -8
			Kit.put(_hat, Kit.lathe([[0.315, 0.06], [0.31, 0.14], [0.23, 0.25], [0.11, 0.31], [0.0, 0.32]], 32), Vector3.ZERO, _paint(tint))
			_ball(_hat, Vector3(0, 0.08, 0.27), Vector3(0.2, 0.035, 0.14), tint.darkened(0.15))
		"straw":
			_hat.rotation_degrees.x = -10
			Kit.put(_hat, Kit.lathe([[0.0, 0.13], [0.46, 0.1], [0.48, 0.13], [0.24, 0.18], [0.21, 0.32], [0.0, 0.35]], 32), Vector3.ZERO, _paint(Color("ecc877")))
			Kit.put(_hat, Kit.lathe([[0.245, 0.18], [0.232, 0.24]], 32), Vector3.ZERO, _paint(tint))
		"crown":
			var gold := Kit.paint(Color("f6c945"), 0, Color.WHITE, 1.0, 0.05, 0.12)
			Kit.put(_hat, Kit.lathe([[0.2, 0.2], [0.23, 0.34], [0.21, 0.34], [0.18, 0.2]], 24), Vector3.ZERO, gold)
			for i in 6:
				_ball(_hat, Vector3(cos(i * TAU / 6.0) * 0.22, 0.37, sin(i * TAU / 6.0) * 0.22), Vector3(0.04, 0.06, 0.04), Color("f6c945"))
		"helm":
			Kit.put(_hat, Kit.lathe([[0.325, -0.06], [0.33, 0.1], [0.24, 0.27], [0.1, 0.33], [0.0, 0.34]], 32), Vector3(0, 0, -0.04), _paint(Color("a9b3c4")), Vector3(-16, 0, 0))
			_ball(_hat, Vector3(0, 0.42, -0.06), Vector3(0.06, 0.15, 0.13), tint)
	if String(l.get("head", "")) == "drop" and l.hat in ["witch", "chef"]:
		_hat.scale.y = 0.8 # しずくの先が、高い帽子の上に出るように
	match String(l.get("extra", "")):
		"scarf":
			var red := _paint(Color("e0604c"))
			var ring := TorusMesh.new()
			ring.inner_radius = 0.1
			ring.outer_radius = 0.27
			Kit.put(_body, ring, Vector3(0, 0.735, 0), red, Vector3(6, 0, 0), Vector3(1, 0.85, 1))
			_tail = Node3D.new()
			_tail.position = Vector3(-0.1, 0.72, -0.2)
			_body.add_child(_tail)
			Kit.put(_tail, Kit.block(Vector3(0.17, 0.42, 0.06), 0.05), Vector3(0, -0.2, -0.02), red)
		"spear":
			Kit.put(_right, Kit.lathe([[0.025, -0.45], [0.025, 1.35]], 10), Vector3.ZERO, Kit.paint(Color("a47a56")))
			Kit.put(_right, Kit.lathe([[0.0, 1.3], [0.07, 1.38], [0.0, 1.66]], 10), Vector3.ZERO, Kit.paint(Color("c3cad6")))
		"basket":
			Kit.put(_left, Kit.lathe([[0.0, 0.0], [0.13, 0.0], [0.19, 0.2], [0.0, 0.18]], 18), Vector3(0.02, -0.12, 0.08), Kit.paint(Color("c79a68")))
			for i in 3:
				_ball(_left, Vector3(0.02 + (i - 1) * 0.09, 0.1, 0.08), Vector3(0.07, 0.06, 0.08), Color("e0a35c"))
		"apron": Kit.put(_body, Kit.lathe([[0.362, 0.17], [0.3, 0.34], [0.22, 0.56], [0.17, 0.66]], 14, 0.14, 0.36), Vector3.ZERO, Kit.paint(Color("fff8ea")))
		"shield": Kit.put(_left, Kit.lathe([[0.0, 0.05], [0.07, 0.045], [0.08, 0.02], [0.19, 0.0], [0.21, -0.03], [0.0, -0.04]], 28), Vector3(0.03, 0, 0.1), Kit.paint(Color("c08b5c")), Vector3(90, 30, 0))
		"bow":
			for i in 9:
				var a := -1.15 + i * 0.2875
				_ball(_body, Vector3(-0.02, 0.55 + sin(a) * 0.38, -0.2 - cos(a) * 0.17), Vector3(0.025, 0.07, 0.03), Color("a8744a"))
	_facing = _turn()
	_pose(REST, 0.0)


## 頭の形。輪郭だけで見分けがつくように、上の形を変える
## 帽子をかぶっていても、耳や角はその上から出す。帽子の形に合わせて [外へ, 上へ] ずらす
const EAR_OUT := { "cap": [0.03, 0.10], "witch": [0.09, 0.05], "chef": [0.09, 0.05], "crown": [0.09, 0.02], "straw": [0.09, 0.03], "helm": [0.04, 0.12], "hood": [0.05, 0.11], "ears": [0.04, 0.10] }


func _make_head(kind: String, hat := "") -> void:
	var out: Array = EAR_OUT.get(hat, [0.0, 0.0])
	var skin := _paint(_skin, 0.04)
	var inner := _paint(_skin.lerp(Color("f7a3ac"), 0.72), 0.04)
	if kind == "drop":
		var line := []
		for i in 41: # 下は丸、上は先へ向かって細くなる
			var a := -PI / 2.0 + PI * i / 40.0
			var up := maxf(0.0, sin(a))
			line.append([cos(a) * 0.3 * (1.0 - 0.38 * up * up) + 0.0, sin(a) * 0.285 + 0.25 * pow(up, 3.0)])
		Kit.put(_head, Kit.lathe(line, 40), Vector3.ZERO, skin)
		_ball(_head, Vector3(0, 0.525, 0), Vector3(0.05, 0.05, 0.05), _skin)
		return
	_ball(_head, Vector3.ZERO, Vector3(0.3, 0.285, 0.29), _skin)
	for x: float in [-1.0, 1.0]:
		var ear := Node3D.new()
		ear.position = Vector3(x * out[0], out[1], 0)
		_head.add_child(ear)
		match kind:
			"cat":
				Kit.put(ear, Kit.lathe([[0.115, 0.0], [0.085, 0.12], [0.03, 0.23], [0.0, 0.25]], 20), Vector3(x * 0.175, 0.17, 0), skin, Vector3(0, 0, -x * 20), Vector3(1, 1, 0.7))
				Kit.put(ear, Kit.lathe([[0.07, 0.0], [0.045, 0.09], [0.0, 0.17]], 20), Vector3(x * 0.18, 0.2, 0.05), inner, Vector3(0, 0, -x * 20), Vector3(1, 1, 0.6))
			"bunny":
				Kit.put(ear, Kit.ball(1.0), Vector3(x * 0.125, 0.45, -0.02), skin, Vector3(0, 0, -x * 10), Vector3(0.078, 0.27, 0.055))
				Kit.put(ear, Kit.ball(1.0), Vector3(x * 0.127, 0.45, 0.022), inner, Vector3(0, 0, -x * 10), Vector3(0.042, 0.2, 0.03))
			"bear":
				_ball(ear, Vector3(x * 0.215, 0.215, 0), Vector3(0.115, 0.115, 0.07), _skin)
				Kit.put(ear, Kit.ball(1.0), Vector3(x * 0.218, 0.215, 0.045), inner, Vector3.ZERO, Vector3(0.068, 0.068, 0.04))
			"horn":
				for i in 18: # 外へ張り出して、上へ曲がる角
					var t := i / 17.0
					_ball(ear, Vector3(x * (0.2 + sin(t * 1.6) * 0.13), 0.17 + t * 0.24, 0), Vector3.ONE * lerpf(0.072, 0.026, t), Color("fff0cf").lerp(Color("e8b878"), t))


func _make_eye(x: float, kind: String) -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(x * 0.1, -0.01, 0.268)
	_head.add_child(n)
	match kind:
		"round": _ball(n, Vector3.ZERO, Vector3(0.04, 0.04, 0.022), DARK)
		"sleepy":
			for i in 7: # とろんと下がった、半分の目
				_ball(n, Vector3((i - 3) * 0.014, -0.004 - absf(i - 3) * 0.001, 0.004), Vector3(0.013, 0.011, 0.012), DARK)
			_ball(n, Vector3(0, -0.018, -0.002), Vector3(0.032, 0.026, 0.02), DARK)
		"smile":
			for i in 11:
				var a := PI * i / 10.0
				_ball(n, Vector3(cos(a) * 0.045, sin(a) * 0.04 - 0.015, 0.002), Vector3(0.012, 0.012, 0.012), DARK)
		"shiny":
			_ball(n, Vector3.ZERO, Vector3(0.045, 0.058, 0.022), DARK)
			Kit.put(n, Kit.ball(1.0), Vector3(0.012, 0.022, 0.02), Kit.paint(Color.WHITE, 0, Color.WHITE, 1.0, 0.0, 0.6), Vector3.ZERO, Vector3(0.016, 0.018, 0.008))
			Kit.put(n, Kit.ball(1.0), Vector3(-0.014, -0.022, 0.018), Kit.paint(Color.WHITE, 0, Color.WHITE, 1.0, 0.0, 0.6), Vector3.ZERO, Vector3(0.009, 0.01, 0.007))
		"sharp":
			_ball(n, Vector3(0, -0.006, 0), Vector3(0.03, 0.038, 0.02), DARK)
			Kit.put(n, Kit.ball(1.0), Vector3(x * 0.004, 0.052, 0.0), _paint(DARK, 0.04), Vector3(0, 0, x * 24), Vector3(0.056, 0.014, 0.018))
		_: _ball(n, Vector3.ZERO, Vector3(0.026, 0.044, 0.02), DARK)
	return n


func _ball(parent: Node3D, at: Vector3, half: Vector3, color: Color) -> MeshInstance3D:
	return Kit.put(parent, Kit.ball(1.0), at, _paint(color, 0.04), Vector3.ZERO, half)


func _paint(color: Color, mottle := 0.1) -> ShaderMaterial:
	return Kit.paint(color, 0, Color.WHITE, 1.0, mottle, shine)


## 右手に持つ物を替える。hammer、cup、空なら何も持たない
func hold(what: String, variant := "") -> void:
	if _tool:
		_tool.queue_free()
		_tool = null
	_heavy = what in ["hammer", "sack", "mallet"]
	if what == "":
		return
	_tool = Node3D.new()
	_right.add_child(_tool)
	if what in ["sword", "mallet", "bow"]: # 道具屋に並ぶ武器
		Shops.weapon(_tool, what, variant).scale = Vector3.ONE * (1.35 if what != "bow" else 1.25)
		return
	match what:
		"sack": # 宝でふくらんだ袋
			Kit.put(_tool, Kit.lathe([[0.0, 0.14], [0.2, 0.16], [0.33, 0.32], [0.34, 0.5], [0.22, 0.68], [0.09, 0.78], [0.14, 0.88], [0.0, 0.86]], 26), Vector3(0, -0.14, 0), _paint(Color("c79a68")))
			Kit.put(_tool, Kit.lathe([[0.1, 0.0], [0.125, 0.03], [0.1, 0.06]], 20), Vector3(0, 0.61, 0), _paint(Color("e0604c")))
			_ball(_tool, Vector3(0.16, 0.42, 0.24), Vector3(0.06, 0.06, 0.03), Color("f6c945"))
		"hammer":
			Kit.put(_tool, Kit.lathe([[0.0, -0.16], [0.032, -0.15], [0.032, 0.7], [0.0, 0.7]], 12), Vector3.ZERO, Kit.paint(Color("a47a56")))
			Kit.put(_tool, Kit.block(Vector3(0.24, 0.27, 0.46), 0.07), Vector3(0, 0.7, 0), Kit.paint(Color("a9b0c0")))
			for z: float in [-0.2, 0.2]:
				Kit.put(_tool, Kit.block(Vector3(0.27, 0.3, 0.07), 0.05), Vector3(0, 0.7, z), Kit.paint(Color("e3b35c")))
		"cup":
			var gold := Kit.paint(Color("f6c945"), 0, Color.WHITE, 1.0, 0.05, 0.12)
			Kit.put(_tool, Kit.lathe([[0.0, -0.02], [0.13, 0.0], [0.12, 0.04], [0.035, 0.07], [0.035, 0.16], [0.13, 0.23], [0.18, 0.36], [0.19, 0.44], [0.15, 0.43], [0.0, 0.27]], 28), Vector3(0.13, 0.05, 0), gold)
			for x: float in [-1.0, 1.0]:
				var ear := TorusMesh.new()
				ear.inner_radius = 0.05
				ear.outer_radius = 0.09
				Kit.put(_tool, ear, Vector3(0.13 + x * 0.2, 0.39, 0), gold, Vector3(90, 0, 0))


var _back := 1.0
var _last := REST.duplicate()


func play(what: StringName) -> void:
	move = what
	move_time = 0.0


## 動きを切り上げて、ふだんの姿勢へすばやく戻る。
## 剣を振り切ったまま止まる動きのあと、走り出すときに呼ぶ（呼ばないと、振り切った姿勢ですべっていく）
func rest() -> void:
	if move != &"":
		move = &""
		_back = 0.0


func look() -> void:
	pass


func _turn() -> float:
	return atan2(way.x, way.y)


func _process(delta: float) -> void:
	_facing = lerp_angle(_facing, _turn(), 1.0 - exp(-delta * 14.0))
	_step += delta * (11.0 if speed > 0.1 else 2.4)
	_blink -= delta
	if _blink < -0.1:
		_blink = randf_range(1.5, 4.0)
	var pose := REST.duplicate()
	if move != &"":
		move_time += delta
		var keys: Array = MOVES[move]
		pose = _between(keys, move_time)
		if move_time >= keys[-1][0]:
			move = &""
	elif airborne: # 上がるときは伸び、落ちるときは手が上がる
		var up := clampf(rise / 16.0, -1.0, 1.0)
		pose.squash = absf(up) * 0.12
		pose.nod = -up * 10.0
		pose.lean = 8.0 if speed > 0.1 else 0.0
		pose.right = Vector3(-0.44, 0.78 - up * 0.22, 0.05)
		pose.left = Vector3(0.44, 0.78 - up * 0.22, 0.05)
	elif speed > 0.1: # よちよち歩く。手は互い違いに振る
		var swing := sin(_step)
		pose.lift = absf(swing) * 0.085
		pose.roll = swing * 5.0
		pose.lean = 6.0
		pose.squash = 0.035 * cos(_step * 2.0)
		pose.nod = -3.0
		pose.right += Vector3(0, 0.03, swing * 0.2)
		pose.left += Vector3(0, 0.03, -swing * 0.2)
	else:
		pose.squash = sin(_step) * 0.012
		pose.right += Vector3(0, sin(_step + 0.6) * 0.012, 0)
		pose.left += Vector3(0, sin(_step + 0.6) * 0.012, 0)
	if _heavy and move == &"":
		pose.tool = -52.0
		pose.right = Vector3(-0.34, pose.right.y - 0.02, pose.right.z * 0.5 - 0.02)
	if airborne:
		_landed = 0.0
	elif _landed < 0.2:
		_landed += delta
		if move == &"":
			pose.squash -= 0.24 * (1.0 - _landed / 0.2)
	if _back < 0.1: # 切り上げた姿勢から、なめらかにつなぐ
		_back += delta
		for part: String in REST:
			pose[part] = lerp(_last[part], pose[part], smoothstep(0.0, 0.1, _back))
	else:
		_last = pose
	_pose(pose, delta)


## 表の前後2つの間を、ゆっくり入ってゆっくり出るようにつなぐ
static func _between(keys: Array, time: float) -> Dictionary:
	var out := REST.duplicate()
	for i in keys.size() - 1:
		var a: Array = keys[i]
		var b: Array = keys[i + 1]
		if time <= b[0] or i == keys.size() - 2:
			var t := smoothstep(a[0], b[0], time)
			for part: String in REST:
				out[part] = lerp(a[1].get(part, REST[part]), b[1].get(part, REST[part]), t)
			return out
	return out


func _pose(p: Dictionary, delta: float) -> void:
	_body.basis = Basis(Vector3.UP, _facing + deg_to_rad(p.twist)) * Basis(Vector3.RIGHT, deg_to_rad(p.lean)) * Basis(Vector3.BACK, deg_to_rad(p.roll))
	_body.basis = _body.basis.scaled_local(Vector3(1.0 - p.squash * 0.6, 1.0 + p.squash, 1.0 - p.squash * 0.6))
	_body.position = Vector3(sin(_facing) * p.ahead, p.lift, cos(_facing) * p.ahead)
	_head.rotation_degrees.x = p.nod
	_right.position = p.right
	_left.position = p.left
	if _tool:
		_tool.rotation_degrees.x = p.tool
	var shut := move == &"hurt" or _blink < 0.0
	for eye in _eyes:
		eye.scale.y = 0.22 if shut else 1.0
	if _tail: # マフラーは、動いた分だけ遅れてなびく
		var goal := 1.0 if speed > 0.1 else 0.12
		if airborne and rise < 0.0:
			goal = 2.2
		if move == &"jump":
			goal = clampf((0.45 - move_time) * -3.0, 0.0, 1.7)
		elif move == &"swing" and move_time > 0.42 and move_time < 0.7:
			goal = 1.5
		_tail.rotation.x = lerpf(_tail.rotation.x, goal + sin(_step * 1.3) * 0.1, 1.0 - exp(-delta * 9.0))
