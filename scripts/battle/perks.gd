class_name Perks
extends RefCounted
## モードBのパッシブ15種。「〇〇したら△△」の形で、武器とスキルをつなぐ。
## 効き目の数字はここ、いつ効くかは hunt.gd にある。
## 「強い一撃」= 剣の3振り目、槌、弓の最後の矢、駆け抜けの衝撃波。

const TABLE := {
	&"chase": { name = "追い打ち", text = "鈍い・止まっている相手に、武器が1.5倍", color = Color("ff8a5c") },
	&"drive": { name = "勢い", text = "強い一撃を当てると、スキルが2.5秒早く戻る", color = Color("ffd15c") },
	&"steady": { name = "立て直し", text = "スキルを当てると、3秒間武器の隙が消え、矢が全部戻る", color = Color("8fd0ff") },
	&"gust": { name = "駆け抜け", text = "ステップ直後の武器から、衝撃波が飛ぶ", color = Color("7fe0c8") },
	&"greed": { name = "欲張り", text = "宝1つごとに攻撃+8%。倒されると宝を2つ落とす", color = Color("ffd84a") },
	&"echo": { name = "重い余韻", text = "強い一撃を当てた相手が、鈍くなる", color = Color("9fb8ff") },
	&"ember": { name = "残り火", text = "スキルを当てると、相手が燃える", color = Color("ff9a4a") },
	&"spark": { name = "火種", text = "武器を5回当てるごとに爆発。燃えている相手なら2回ごと", color = Color("ff6a4a") },
	&"dodge": { name = "身のこなし", text = "ステップで攻撃をかわすと、スキルが1つ戻る", color = Color("b0f07a") },
	&"riposte": { name = "反撃", text = "攻撃を受けると、次の武器が1.4倍", color = Color("ff7a9a") },
	&"sneak": { name = "不意打ち", text = "3秒攻撃しないと、次の武器が1.6倍", color = Color("b18cff") },
	&"tail": { name = "追い風", text = "スキルを使うと、3秒間足が速い", color = Color("8ff0a0") },
	&"ward": { name = "守りの一手", text = "スキルを使うと、小さな盾がつく", color = Color("6fb4ff") },
	&"finish": { name = "とどめの褒美", text = "敵や人を倒すと、スキルがすぐ全部戻る", color = Color("f0a0e0") },
	&"keeper": { name = "宝の護り", text = "宝を持っている間、受けるダメージが25%減る", color = Color("e8e0b0") },
}

const CHASE := 1.5
const DRIVE := 150      ## 早く戻るコマ
const STEADY := 180
const GUST_DAMAGE := 14.0
const GREED := 0.08
const ECHO := 120
const SPARK_COUNT := 5.0
const SPARK_BURNING := 2.5  ## 燃えている相手に当てたときの数え方（5 ÷ 2回）
const SPARK_DAMAGE := 14.0
const RIPOSTE := 1.4
const SNEAK := 1.6
const SNEAK_WAIT := 180
const TAIL := 180
const WARD := 10.0
const KEEPER := 0.75

## 噛み合う組。CPUが選ぶときと、画面で「今のビルドと噛み合う」印を出すときに使う
const LINKS := [
	[&"drive", &"steady"], [&"drive", &"ember"], [&"drive", &"tail"], [&"drive", &"ward"], [&"echo", &"chase"], [&"ember", &"spark"],
	[&"dodge", &"steady"], [&"dodge", &"ember"], [&"dodge", &"gust"], [&"greed", &"keeper"], [&"riposte", &"ward"], [&"sneak", &"tail"],
	[&"sneak", &"echo"], [&"finish", &"ember"], [&"finish", &"ward"], [&"finish", &"chase"], [&"finish", &"greed"], [&"gust", &"drive"],
	[&"gust", &"echo"], [&"riposte", &"keeper"], [&"riposte", &"drive"], [&"greed", &"chase"],
]
const NEEDS_HIT := [&"steady", &"ember"]  ## スキルを当てないと働かない
const FOR_ARMS := {  ## 武器種ごとに、働きやすいもの
	&"sword": [&"spark", &"drive", &"gust", &"chase"],
	&"mallet": [&"chase", &"echo", &"riposte", &"sneak", &"drive"],
	&"bow": [&"spark", &"steady", &"tail", &"sneak"],
}


## 今のビルドと、いくつ噛み合うか
static func fits(b: Fighter, perk: StringName) -> int:
	var skills := b.hands.slice(1).filter(func(s: StringName) -> bool: return s != &"")
	if perk in NEEDS_HIT and not skills.any(func(s: StringName) -> bool: return s in Skills.STRIKERS):
		return 0
	var count := 0
	for pair: Array in LINKS:
		if perk in pair and b.perks.has(pair[1] if pair[0] == perk else pair[0]):
			count += 1
	if perk == &"chase" and skills.any(func(s: StringName) -> bool: return s in Skills.HOLDERS):
		count += 1
	if perk == &"spark" and &"fire" in skills:
		count += 1
	return count


## CPUがどれだけ欲しいか
static func score(b: Fighter, perk: StringName) -> float:
	return fits(b, perk) * 2.0 + (1.0 if perk in FOR_ARMS[b.gear.type] else 0.0)
