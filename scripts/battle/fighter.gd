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
var shards := { hp = 0, attack = 0, speed = 0, jump = 0, quick = 0 }  ## 拾ったかけら。拾った瞬間に強くなる（跳躍と技の早さはモードBだけ）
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

# モードB（お宝集め）だけで使うもの
var gear: Arms.Gear      ## 持っている武器。モードAでは空
var look := -1           ## 選んだキャラ。-1なら番号順の見た目
var worn := {}           ## 着ている物 { 場所: 品 }。見た目だけで、強さは変わらない
var spring := 1.0        ## キャラで決まる、跳ぶ勢い
var quick := 1.0         ## 技を出す速さ
var treasures := 0
var kept := 0            ## 一度に持った宝の、一番多い数
var guarded := 0         ## 復活してから、宝を落とさない残りコマ
var visited := {}        ## 入ったことのある部屋
var chain := 0           ## 剣の何振り目か（3振り目が強い）
var chain_left := 0      ## 続きの振りとして数える残りコマ
var shield := 0.0        ## 盾が受け止める残り
var shield_left := 0
var wind := 0            ## 風で速く、高く跳べる残りコマ
var slow := 0            ## 氷で動きが鈍い残りコマ
var perks: Array[StringName] = []   ## 持っているパッシブ
var offers: Array[StringName] = []  ## 店に並んでいる、自分だけの3つ。売れた場所は空
var deck: Array[StringName] = []
var tally := 0           ## 今の試合の成績。旗の本数か、王冠を持っていたコマ
var burden := 1.0        ## 王冠の重さ。足が遅くなる
var won := 0             ## 試合でもらった点の合計
var arrows := 0          ## 残りの矢
var reload := 0          ## 撃ち切って、矢が戻るまで
var lull := 0            ## 最後に撃ってからのコマ
var since_attack := 0    ## 最後に武器を使ってからのコマ
var sneaking := false    ## 今の一振りが不意打ちか
var steady := 0          ## 外しても隙ができない残りコマ
var riposte := 0
var dashed := 0          ## ステップの直後として数える残りコマ
var tail := 0            ## 追い風で速い残りコマ
var caught := 0          ## 引力につかまっている
var embers := 0.0        ## 火種の数
var gauge := 0.0         ## スペシャル。1でたまる
var aims: Array[Dictionary] = []    ## 地図で選んでいる行き先
var aim_at := 0
var aim_left := 0
var flight := {}         ## ルカの突進の途中
var armor := 0           ## ガルドの光の鎧の残りコマ
var quake_wait := 0
var dark := 0            ## ネロが明かりを消している残りコマ
var robbed: Array[Fighter] = []
var haste := 1.0         ## 攻撃全体の早回し（モードBで上げる）
var act_rest := 0.0      ## 技を何コマ分進めるかの、端数
var act_hold := 0        ## 直前のコマの動き方（Battle.Hold）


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


## 出している技を、1コマで何コマ分進めるか
func pace() -> float:
	if act == &"dash" or act == &"hook":
		return 1.0
	return quick * haste * (gear.quick if gear and act == gear.act else 1.0)


## 効果も入れた、今の走る速さと跳ぶ勢い（モードB）
func run_now() -> float:
	return fast * (0.55 if slow > 0 else 1.0) * (1.3 if wind > 0 else 1.0) * (1.25 if tail > 0 else 1.0) * (1.3 if dark > 0 else 1.0) * burden


func leap_now(base: float) -> float:
	return base * (0.88 if slow > 0 else 1.0) * (1.15 if wind > 0 else 1.0)


func reach_of(skill: StringName) -> float:
	return gear.reach if gear and skill == gear.act else 1.0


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


func has_perk(perk: StringName) -> bool:
	return perks.has(perk)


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
	if gear and skill == gear.act:
		return gear.power
	if gear and Skills.HUNT.has(skill):
		return Skills.HUNT[skill].power * (1.0 + 0.2 * star(skill))
	return 1.0 + 0.3 * star(skill)


func wait_of(skill: StringName) -> float:
	if gear and skill == gear.act:
		return gear.wait / (gear.quick * quick * haste)
	if gear and Skills.HUNT.has(skill):
		return Skills.HUNT[skill].wait * (1.0 - 0.1 * star(skill))
	return Skills.TABLE[skill].wait * (1.0 - 0.12 * star(skill)) / quick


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
	shield = 0.0
	shield_left = 0
	wind = 0
	slow = 0
	arrows = gear.risk if gear else 0
	reload = 0
	lull = 0
	since_attack = 0
	sneaking = false
	steady = 0
	riposte = 0
	dashed = 0
	tail = 0
	caught = 0
	embers = 0.0
	aims.clear()
	flight = {}
	armor = 0
	dark = 0
	robbed.clear()
	act_rest = 0.0
	dead = 0
	on_orb = {}
	mind = Cpu.Mind.new()
