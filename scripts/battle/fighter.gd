class_name Fighter
extends Mover
## 戦う体。自分、CPU、中ボス、弱い敵のどれもこれ。動きは Mover、技の処理は Battle がする。

enum Kind { PLAYER, BOSS, MOB }  ## 人（自分とCPU）、中ボス、弱い敵

var kind := Kind.PLAYER
var id := 0
var name := ""
var is_cpu := false

var hp := 100.0
var max_hp := 100.0
var face := 1
var lean := 0            ## 押している向き
var low := false         ## 下を押している

# 技
var hands: Array[StringName] = [&"", &"", &"", &"", &""]
var stars := {}          ## 技 → 強化の段階
var cooldown := {}       ## 技 → 残りコマ
var act := &""           ## 出している技
var act_time := 0
var cut_from := 0.0      ## 居合で駆け出した位置
var diving := false      ## 槍で突き降りている
var struck: Array[Fighter] = []  ## 居合の1回で、もう斬った相手
var hook_end := Vector2.ZERO
var hook_hold := &""     ## 鎖が掛かったもの。"wall" か "body"、空なら空振り
var hook_body: Fighter

# 受けている効果（残りコマ）
var invincible := 0
var stun := 0
var guard := 0           ## カウンターの構え
var hurt := 0            ## 当たって光っている
var push := 0.0          ## のけぞりの速さ
var burn := 0
var burn_by: Fighter
var frost := 0
var thaw := 0            ## この間は、続けて凍らない

# 試合の成績と持ち物（人だけ）
var coins := 0
var points := 0
var gain := 0            ## 直前の乱闘で得た点
var levels := { hp = 0, attack = 0, speed = 0 }  ## 店で買った回数
var shards := { hp = 0, attack = 0, speed = 0 }  ## 拾ったかけら。拾った瞬間に強くなる
var fast := Mover.RUN
var kills := 0
var roads := 0
var dead := 0            ## 復活までの残りコマ
var calm := 0            ## 最後に傷ついてからのコマ
var safe_cell := 0       ## 最後に立っていたマス
var on_orb: Dictionary = {}  ## 入れ替えられる玉に触れている
var mind := Cpu.Mind.new()

# 敵だけ
var home := -1           ## 持ち場の部屋
var warn := 0            ## 攻撃が出るまでの残りコマ（予告）
var boss: Boss.State     ## 中ボスだけ
var half_w := Mover.HALF_W          ## 当たる大きさ。横は半分の幅
var tall := Mover.HALF_H * 2.0
var gift := &""          ## 持っている特別なアイテム
var giant := 0           ## 巨大化の残りコマ


func is_player() -> bool:
	return kind == Kind.PLAYER


func is_big() -> bool:
	return boss != null


## 攻撃が当たる四角
func box() -> Rect2:
	return Rect2(x - half_w, y + Mover.HALF_H - tall, half_w * 2.0, tall)


## 狙う場所。体の真ん中
func core() -> Vector2:
	return Vector2(x, y + Mover.HALF_H - tall / 2.0)


## その点から reach マス以内にいるか
func is_near(at: Vector2, reach: float) -> bool:
	if is_big():
		return box().grow(reach - Mover.HALF_W).has_point(at)
	return pos.distance_to(at) < reach


## 与えるダメージの倍率（店と、かけら）
func attack_rate() -> float:
	return (1.0 + 0.1 * levels.attack + 0.05 * shards.attack) * (1.3 if giant > 0 else 1.0)


## 巨大化する。当たる範囲も大きくなる
func grow(frames: int) -> void:
	giant = frames
	half_w = Mover.HALF_W * 1.7
	tall = Mover.HALF_H * 2.0 * 1.8


func shrink() -> void:
	giant = 0
	if not is_big():
		half_w = Mover.HALF_W
		tall = Mover.HALF_H * 2.0


## どれだけ育っているか（技の数、強化、かけらの合計）
func strength() -> int:
	var sum: int = skills().size()
	for table: Dictionary in [levels, shards, stars]:
		for key: Variant in table:
			sum += table[key]
	return sum


func skills() -> Array[StringName]:
	return hands.filter(func(h: StringName) -> bool: return h != &"")


func has(skill: StringName) -> bool:
	return hands.has(skill)


func of_kind(what: StringName) -> Array[StringName]:
	return hands.filter(func(h: StringName) -> bool: return h != &"" and Skills.kind(h) == what)


func star(skill: StringName) -> int:
	return stars.get(skill, 0)


func add_star(skill: StringName, count: int) -> void:
	stars[skill] = mini(Skills.MAX_STAR, star(skill) + count)


## 威力の倍率。★1つにつき3割増し
func power(skill: StringName) -> float:
	return 1.0 + 0.3 * star(skill)


func wait_of(skill: StringName) -> float:
	return Skills.TABLE[skill].wait * (1.0 - 0.12 * star(skill))


func ready_to(skill: StringName) -> bool:
	return cooldown.get(skill, 0) <= 0


## その技を入れられる空き枠。なければ -1
func room_for(skill: StringName) -> int:
	for i in hands.size():
		if hands[i] == &"" and Skills.HANDS[i] == Skills.kind(skill):
			return i
	return -1


func distance_to(o: Fighter) -> float:
	return Vector2(o.x - x, o.y - y).length()


## 場所を移して、体の状態を元に戻す（持ち物はそのまま）
func reset(at: Vector2) -> void:
	place(at.x, at.y)
	hp = max_hp
	act = &""
	hook_body = null
	diving = false
	struck.clear()
	invincible = 0
	stun = 0
	guard = 0
	hurt = 0
	push = 0.0
	burn = 0
	burn_by = null
	frost = 0
	thaw = 0
	shrink()
	dead = 0
	on_orb = {}
	mind = Cpu.Mind.new()
