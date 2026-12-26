class_name Shop
extends RefCounted
## ラウンドの合間の店。通貨で、ステータスと技の強化を買う。
## 値段や効き目を変えたいときは、このファイルを直す。

const STATS := {
	"hp": { name = "体力", text = "最大体力 +15", most = 5 },
	"attack": { name = "攻撃", text = "与えるダメージ +10%", most = 5 },
	"speed": { name = "速さ", text = "移動の速さ +6%", most = 4 },
}


static func stat_price(level: int) -> int:
	return 20 + 15 * level  # 20, 35, 50, 65, 80


static func skill_price(level: int) -> int:
	return 30 + 20 * level  # 30, 50, 70


## 買った回数を、実際の強さに反映する（攻撃は fighter.gd の attack_rate が計算する）
static func apply(b: Fighter) -> void:
	b.max_hp = 100.0 + 15.0 * b.levels.hp + 8.0 * b.shards.hp
	b.fast = Mover.RUN * minf(1.5, 1.0 + 0.06 * b.levels.speed + 0.03 * b.shards.speed)


## 店に並ぶもの。{ key, name, text, level, most, price, can }
static func wares(b: Fighter) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for key: String in STATS:
		var s: Dictionary = STATS[key]
		out.append({ key = key, name = s.name, text = s.text, level = b.levels[key], most = s.most, price = stat_price(b.levels[key]) })
	for skill in b.skills():
		var level := b.star(skill)
		out.append({ key = String(skill), name = Skills.title(skill), text = "威力 +30%、待ち時間 -12%", level = level, most = Skills.MAX_STAR, price = skill_price(level) })
	for w in out:
		w.can = w.level < w.most and b.coins >= w.price
	return out


static func buy(b: Fighter, key: String) -> bool:
	for w in wares(b):
		if w.key == key and w.can:
			b.coins -= w.price
			if STATS.has(key):
				b.levels[key] += 1
			else:
				b.add_star(StringName(key), 1)
			apply(b)
			return true
	return false


## CPUの買い物。買えるものから、無作為に買い続ける
static func buy_all(b: Fighter, random: RandomNumberGenerator) -> void:
	while true:
		var can := wares(b).filter(func(w: Dictionary) -> bool: return w.can)
		if can.is_empty():
			return
		buy(b, can[random.randi() % can.size()].key)
