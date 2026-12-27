class_name Arms
extends RefCounted
## モードBの、キャラと武器。値を変えたいときは、ここを直す。
## 武器は「武器種 × 性能違い」の掛け算で決まる。性能違いの表を全武器種で共通にしてあるので、
## 種類を1行足すだけで、剣・槌・弓のどれにも新しい武器が増える。

## 選べるキャラ。4つ目は絵がまだないので、CPU専用
const LOOKS := [
	{ name = "旅人", text = "足が速い", hp = 100.0, speed = 1.08, leap = 1.0 },
	{ name = "魔法使い", text = "高く跳べるが、打たれ弱い", hp = 88.0, speed = 1.0, leap = 1.08 },
	{ name = "騎士", text = "打たれ強いが、足が遅い", hp = 128.0, speed = 0.94, leap = 0.97 },
	{ name = "見習い", text = "くせがない", hp = 104.0, speed = 1.0, leap = 1.0 },
]

## 武器種。act は、動きに使う技
const TYPES := {
	&"sword": { name = "剣", text = "素早く3回。3回目が強い", act = &"slash", wait = 14.0, light = 1.0, leap = 1.0 },
	&"mallet": { name = "槌", text = "溜めてから重い一撃。動きが少し重い", act = &"hammer", wait = 58.0, light = 0.94, leap = 0.97 },
	&"bow": { name = "弓", text = "離れて撃つ。身軽だが威力は低い", act = &"bow", wait = 27.0, light = 1.04, leap = 1.02 },
}

## 性能違い。どの武器種でも同じ倍率
const VARIANTS := {
	&"arm_std": { power = 1.0, reach = 1.0, quick = 1.0, light = 1.0, names = { &"sword": "標準の剣", &"mallet": "標準の槌", &"bow": "標準の弓" } },
	&"arm_heavy": { power = 1.4, reach = 1.05, quick = 0.78, light = 0.95, names = { &"sword": "大剣", &"mallet": "巨人の槌", &"bow": "剛弓" } },
	&"arm_light": { power = 0.8, reach = 0.92, quick = 1.35, light = 1.07, names = { &"sword": "短剣", &"mallet": "小槌", &"bow": "小弓" } },
	&"arm_long": { power = 1.0, reach = 1.35, quick = 0.9, light = 1.0, names = { &"sword": "長剣", &"mallet": "長柄の槌", &"bow": "長弓" } },
}
const STAR_POWER := 0.12  ## ★1つで増える威力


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
	var leap := 1.0


static func make(type: StringName, variant: StringName, star: int) -> Gear:
	var t: Dictionary = TYPES[type]
	var v: Dictionary = VARIANTS[variant]
	var g := Gear.new()
	g.type = type
	g.variant = variant
	g.act = t.act
	g.power = v.power * (1.0 + STAR_POWER * star)
	g.reach = v.reach
	g.quick = v.quick
	g.wait = t.wait
	g.light = t.light * v.light
	g.leap = t.leap
	return g


static func title(type: StringName, variant: StringName, star := 0) -> String:
	return "★".repeat(star) + VARIANTS[variant].names[type]


## 今の武器と見比べた違い。例: 「威力↑ 手数↓」
static func compare(now: Gear, variant: StringName, star: int) -> String:
	var next := make(now.type, variant, star)
	var out := PackedStringArray()
	for one: Array in [["威力", next.power / now.power], ["射程", next.reach / now.reach], ["手数", next.quick / now.quick], ["身軽さ", next.light / now.light]]:
		var percent := roundi((one[1] - 1.0) * 100.0)
		if percent != 0:
			out.append("%s%s%d%%" % [one[0], "+" if percent > 0 else "−", absi(percent)])
	return "　".join(out) if out else "性能は同じ"
