class_name Life
extends RefCounted
## ストーリー「暮らし」の1回分。大会で稼いだお金を何に使ったかを覚え、どのEDへの道が開いているかを決める。
## 値を変えたいときは、この先頭を直す。
## お金で強さは買えない。買えるのは戦い方の種類だけにして、先に成長した方が得、という順番を作らない。

static var path := "user://life.cfg"  ## 検査では別のファイルに替える

const CONTESTS := 5                  ## 1回の暮らしで出られる大会の数（試作なので短い）
const START_MONEY := 60
const TREASURE_PAY := 15             ## 持って帰った宝1つ
const PLACE_PAY := [120, 70, 40, 20] ## 順位の賞金
const PRICE := 80                    ## 武器とスキル。高い物を強くしないため、全部同じ値段
const HOUSE := 500                   ## 丘の上の屋敷
const WINS := 3                      ## 表彰台が立つ優勝の数
const LOAN := 100
const LOAN_MOST := 300               ## ここまで借りて、さらに借りると破産
const HANDS := 8                     ## 1日にできるポーカーの回数

const ARMS: Array[StringName] = [&"sword", &"mallet", &"bow"]
## 困っている住民。だんだん大きなお願いになる
const NEIGHBORS := {
	&"baker": { name = "パン屋", cost = 60, ask = "窯が割れちゃってね。冷たいパンしか出せないんだ", thanks = "ほら、焼きたて！ 熱いから気をつけて", did = "パン屋の窯を直した", button = "窯を直す" },
	&"gardener": { name = "庭師", cost = 90, ask = "噴水が止まって、花がしょんぼりしてるの", thanks = "見て見て、つぼみがこんなに！", did = "噴水に水を戻した", button = "噴水を直す" },
	&"band": { name = "楽隊", cost = 120, ask = "楽器がぼろぼろで、小さい音しか出ないんだよ", thanks = "聞こえる？ 今日の曲は、君のために作ったやつ！", did = "楽隊に新しい楽器を贈った", button = "楽器を贈る" },
}

var money := START_MONEY
var debt := 0
var contests := 0                    ## 終わった大会の数
var wins := 0
var goods: Array[StringName] = [&"sword", &"fire", &"shield"]  ## 持っている武器とスキル
var arm := &"sword"
var skills: Array[StringName] = [&"fire", &"shield"]           ## 大会に持って行く2つ
var helped: Array[StringName] = []
var hands := 0                       ## 今日のポーカーの回数
var hands_all := 0
var poker_sum := 0                   ## ポーカーの勝ち負けの合計
var memories: Array[String] = []     ## EDで振り返る出来事
var over := false
var seed_now := 0

const FIELDS := ["money", "debt", "contests", "wins", "arm", "hands", "hands_all", "poker_sum", "over", "seed_now"]
const LISTS := ["goods", "skills", "helped", "memories"]


static func create() -> Life:
	var life := Life.new()
	life.seed_now = randi()
	return life


## 続きがなければ null
static func read() -> Life:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return null
	var life := Life.new()
	for field: String in FIELDS:
		life.set(field, file.get_value("life", field, life.get(field)))
	for field: String in LISTS:
		life.get(field).assign(file.get_value("life", field, life.get(field)))
	return null if life.over else life


func save() -> void:
	var file := ConfigFile.new()
	for field: String in FIELDS + LISTS:
		file.set_value("life", field, get(field))
	file.save(path)


# ---- 大会 ----

func is_season_over() -> bool:
	return contests >= CONTESTS


## 大会の設定。最初の2回だけ、相手が弱い
func contest_options() -> Dictionary:
	var rules := Contest.RULES.keys()
	return { mode = "B", people = 4, rounds = 1, minutes = 1.5, level = 0 if contests < 2 else 1, look = 0,
		arm = String(arm), bring = skills.duplicate(), rules = [rules[(seed_now + contests) % rules.size()]] }


## 賞金をもらう。{ place, treasures, pay=[宝の分, 順位の分] }
func finish_contest(place: int, treasures: int) -> Dictionary:
	var pay := [treasures * TREASURE_PAY, PLACE_PAY[place] as int]
	money += pay[0] + pay[1]
	contests += 1
	hands = 0
	if place == 0:
		wins += 1
		_remember("%d回目の大会で、%sで優勝した" % [contests, Arms.TYPES[arm].name])
	elif contests == 1:
		_remember("初めての大会は%d位だった" % (place + 1))
	save()
	return { place = place, treasures = treasures, pay = pay }


# ---- 使う ----

static func title_of(item: StringName) -> String:
	return Arms.TYPES[item].name if item in ARMS else Skills.title(item)


static func all_goods() -> Array:
	return ARMS + Skills.HUNT.keys()


func buy(item: StringName) -> bool:
	if item in goods or money < PRICE:
		return false
	money -= PRICE
	if goods.size() == 3:
		_remember("初めて買ったのは、%sだった" % title_of(item))
	goods.append(item)
	equip(item)
	return true


## 大会に持って行く。スキルは、古い方と入れ替わる
func equip(item: StringName) -> void:
	if not item in goods or is_equipped(item):
		return
	if item in ARMS:
		arm = item
	else:
		skills.append(item)
		skills.pop_front()
	save()


func is_equipped(item: StringName) -> bool:
	return item == arm or item in skills


func help(who: StringName) -> bool:
	var cost: int = NEIGHBORS[who].cost
	if who in helped or money < cost:
		return false
	money -= cost
	helped.append(who)
	_remember(NEIGHBORS[who].did)
	save()
	return true


# ---- お金を借りる ----

func is_broke() -> bool:
	return money < Poker.STAKES[0]


func can_borrow() -> bool:
	return is_broke() and debt < LOAN_MOST


func borrow() -> void:
	if can_borrow():
		if debt == 0:
			_remember("カジノでお金を借りた")
		debt += LOAN
		money += LOAN
		save()


func repay() -> bool:
	var part := mini(debt, mini(money, LOAN))
	if part <= 0:
		return false
	money -= part
	debt -= part
	if debt == 0:
		_remember("借りたお金を、全部返した")
	save()
	return true


## ポーカー1回の結果。change は増えた分（負けなら減った分）
func note_hand(change: int) -> void:
	hands += 1
	hands_all += 1
	poker_sum += change
	if change >= 90:
		_remember("ポーカーで一度に%dも勝った" % change)
	elif change <= -90:
		_remember("ポーカーで一度に%dもすった" % -change)
	save()


# ---- ED ----

## いま道が開いているED。破産（ruin）だけは、カジノで借りすぎたときに起きる
func open_endings() -> Array[StringName]:
	var out: Array[StringName] = []
	if wins >= WINS:
		out.append(&"growth")
	if helped.size() == NEIGHBORS.size():
		out.append(&"giving")
	if money >= HOUSE and debt == 0:
		out.append(&"wealth")
	if is_season_over():
		out.append(&"calm")
	return out


func end() -> void:
	over = true
	save()


func _remember(text: String) -> void:
	if not text in memories:
		memories.append(text)
