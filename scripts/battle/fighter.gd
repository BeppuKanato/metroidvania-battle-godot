class_name Fighter
extends Mover
## 戦う体。自分、CPU、番人、弱い敵のどれもこれ。動きは Mover、技の処理は Battle がする。

enum Kind { PLAYER, GUARD, MOB }  ## 人（自分とCPU）、番人、弱い敵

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
var fast := Mover.RUN
var kills := 0
var roads := 0
var dead := 0            ## 復活までの残りコマ
var calm := 0            ## 最後に傷ついてからのコマ
var safe_cell := 0       ## 最後に立っていたマス
var on_orb: Dictionary = {}  ## 入れ替えられる玉に触れている
var mind := Cpu.Mind.new()

# 敵だけ
var style := &""         ## slash=斬る番人 shoot=撃つ番人 walk=歩くだけ
var holds := &""         ## 倒すと落とす技
var home := -1           ## 持ち場の部屋
var plan := 60           ## 次に攻撃するまで
var warn := 0            ## 攻撃の予告


func is_player() -> bool:
	return kind == Kind.PLAYER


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
	dead = 0
	on_orb = {}
	mind = Cpu.Mind.new()
