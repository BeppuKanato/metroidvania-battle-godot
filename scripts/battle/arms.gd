class_name Arms
extends RefCounted
## モードBの、キャラと武器。値を変えたいときは、ここを直す。
## 武器ごとの違いは数字だけ。特別な効果は付けない。見た目で「あの武器なら、この動き」と読み合えるようにするため。

## 選べるキャラ。4人目は絵がまだないので、仮の体で描く
const LOOKS := [
	{ name = "ルカ", job = "探検家", hp = 100.0, speed = 1.08, leap = 1.0, special = "流星の突進", text = "地図で選んだ宝か人へ、壁を突き抜けて飛び込む" },
	{ name = "ノエル", job = "魔導士", hp = 88.0, speed = 1.0, leap = 1.08, special = "星降り", text = "地図で選んだ場所に、6秒間、星を降らせ続ける" },
	{ name = "ガルド", job = "騎士", hp = 118.0, speed = 0.94, leap = 0.97, special = "光の巨人", text = "8秒間、巨大な光の鎧をまとい、振るたびに衝撃波が部屋の端まで走る" },
	{ name = "ネロ", job = "盗賊", hp = 90.0, speed = 1.06, leap = 1.03, special = "消灯", text = "10秒間、全員の明かりを消す。触れた相手から宝を1つ盗む" },
]

## 武器種。act は動きに使う技、wait は次に振れるまで
const TYPES := {
	&"sword": { name = "剣", text = "攻め続ける。3回目が大振りで強いが、外すと隙ができる", act = &"slash", wait = 14.0 },
	&"mallet": { name = "槌", text = "読んで1発当てる。溜めてから重い一撃。外すと大きな隙", act = &"hammer", wait = 46.0 },
	&"bow": { name = "弓", text = "近づかせない。撃ち切ると2秒撃てない。最後の1本は強い", act = &"bow", wait = 24.0 },
}

## 武器の性能 [名前, 威力, 射程, 手数, 身軽さ, リスク]
## リスク: 剣と槌は、外したときに動けないコマ数。弓は、続けて撃てる矢の数
const VARIANTS: Array[StringName] = [&"arm_std", &"arm_heavy", &"arm_light", &"arm_long"]
const TABLE := {
	&"sword": {
		&"arm_std": ["標準の剣", 1.0, 1.0, 1.0, 1.0, 30],
		&"arm_light": ["短剣", 0.72, 0.8, 1.55, 1.12, 16],
		&"arm_long": ["長剣", 1.0, 1.4, 0.85, 0.97, 30],
		&"arm_heavy": ["大剣", 1.75, 1.2, 0.64, 0.87, 50],
	},
	&"mallet": {
		&"arm_std": ["標準の槌", 1.0, 1.0, 1.0, 0.95, 36],
		&"arm_light": ["小槌", 0.68, 0.85, 1.5, 1.06, 18],
		&"arm_long": ["長柄の槌", 0.92, 1.5, 0.9, 0.92, 36],
		&"arm_heavy": ["巨人の槌", 1.8, 1.15, 0.64, 0.82, 60],
	},
	&"bow": {
		&"arm_std": ["標準の弓", 1.0, 1.0, 1.0, 1.03, 5],
		&"arm_light": ["小弓", 0.62, 0.8, 1.6, 1.12, 8],
		&"arm_long": ["長弓", 1.05, 1.5, 0.85, 0.98, 5],
		&"arm_heavy": ["剛弓", 1.9, 1.1, 0.55, 0.88, 3],
	},
}
const STAR_POWER := 0.12  ## ★1つで増える威力
const RELOAD := 120       ## 矢を撃ち切ってから、全部戻るまで
const LULL := 60          ## 撃つのをやめてから、矢が戻り始めるまで
const REGAIN := 24        ## 1本戻るのにかかるコマ


## 今持っている武器の、計算済みの性能
class Gear:
	var type := &""
	var variant := &""
	var act := &""
	var power := 1.0
	var reach := 1.0
	var quick := 1.0
	var wait := 0.0
	var light := 1.0
	var risk := 0


static func make(type: StringName, variant: StringName, star: int) -> Gear:
	var t: Dictionary = TYPES[type]
	var v: Array = TABLE[type][variant]
	var g := Gear.new()
	g.type = type
	g.variant = variant
	g.act = t.act
	g.power = v[1] * (1.0 + STAR_POWER * star)
	g.reach = v[2]
	g.quick = v[3]
	g.wait = t.wait
	g.light = v[4]
	g.risk = v[5]
	return g


static func title(type: StringName, variant: StringName, star := 0) -> String:
	return "★".repeat(star) + TABLE[type][variant][0]


## 今の武器と見比べた違い。例: 「威力+40%　手数−20%　隙−14」
static func compare(now: Gear, variant: StringName, star: int) -> String:
	return differ(now, make(now.type, variant, star))


static func differ(now: Gear, next: Gear) -> String:
	var out := PackedStringArray()
	for one: Array in [["威力", next.power / now.power], ["射程", next.reach / now.reach], ["手数", next.quick / now.quick], ["身軽さ", next.light / now.light]]:
		var percent := roundi((one[1] - 1.0) * 100.0)
		if percent != 0:
			out.append("%s%s%d%%" % [one[0], "+" if percent > 0 else "−", absi(percent)])
	if next.risk != now.risk:
		if now.type == &"bow":
			out.append("矢%d本" % next.risk)
		else:
			out.append("外した隙%s" % ("短い" if next.risk < now.risk else "長い"))
	return "　".join(out) if out else "性能は同じ"
