class_name Skills
extends RefCounted
## 技の一覧。値を変えたいときは、ここを直す。待ち時間の単位はコマ（60コマ=1秒）。

const MELEE := &"melee"
const MAGIC := &"magic"
const THROW := &"throw"
const FREE := &"free"  ## 枠を使わず、全員が最初から使える

const TABLE := {
	&"hammer": { kind = MELEE, name = "大槌", wait = 96, text = "溜めてから叩く。遅いけど重い" },
	&"combo": { kind = MELEE, name = "連続斬り", wait = 84, text = "前に出ながら4回斬る" },
	&"fire": { kind = MAGIC, name = "炎", wait = 66, text = "火の玉を飛ばす。当たると3秒燃え続ける" },
	&"ice": { kind = MAGIC, name = "氷", wait = 100, text = "遅い氷の玉。当たると少しの間凍って動けない" },
	&"counter": { kind = MAGIC, name = "カウンター", wait = 48, text = "当たる瞬間に押すと弾き返す。弾は撃った相手へ返る" },
	&"bow": { kind = THROW, name = "弓", wait = 30, text = "速い矢。向いた側の的や敵を自動で狙う" },
	&"bomb": { kind = THROW, name = "爆弾", wait = 120, text = "投げて1秒で爆発。自分は傷つかず、爆風で浮く" },
	&"hook": { kind = FREE, name = "鎖", wait = 60, text = "上や斜め上に掛けて飛ぶ。近い敵は引き寄せる" },
	&"dash": { kind = FREE, name = "ステップ", wait = 54, text = "横へ素早く動く。その間は攻撃を受けない" },
	&"slash": { kind = FREE, name = "基本攻撃", wait = 18, text = "近接が空か、待ち時間のときに出る弱い攻撃" },
}
const KIND_NAMES := { MELEE: "近接", MAGIC: "魔法", THROW: "投擲" }
const KIND_COLORS := { MELEE: Color("ff9a5c"), MAGIC: Color("b18cff"), THROW: Color("8fdc6a"), FREE: Color("9be0e6") }

const HANDS: Array[StringName] = [MELEE, MAGIC, MAGIC, THROW, THROW]  ## 技の枠
const SLOTS: Array[StringName] = [&"h0", &"h1", &"h2", &"h3", &"h4"]
const MAX_STAR := 3


static func collectable() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in TABLE:
		if TABLE[id].kind != FREE:
			out.append(id)
	return out


static func kind(id: StringName) -> StringName:
	return TABLE[id].kind


static func title(id: StringName, star := 0) -> String:
	return "★".repeat(star) + TABLE[id].name


static func color(id: StringName) -> Color:
	return KIND_COLORS[TABLE[id].kind]
