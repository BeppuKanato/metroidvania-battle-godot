class_name Deeds
extends RefCounted
## 壁画のお題。横4枚・縦3枚で、番号は左上から右へ。
## はまったかけらの隣だけ、次のお題が見える。始めは真ん中の2枚が見えている。
## 「100体倒す」のような作業は入れない。普段やらない戦い方を試すきっかけになるものだけにする。

const WIDE := 4
const TALL := 3
const FIRST: Array[int] = [5, 6]

## text: お題。hint: 考え方のヒント。done: 達成したかを、試合の記録（Diary）から決める
static var TABLE: Array[Dictionary] = [
	{ text = "パッシブを1つも買わずに優勝する", hint = "コインに頼らない分、宝と試合の点で稼ぐ",
		done = func(d: Diary, _l: Locker) -> bool: return d.place == 0 and d.perks == 0 },
	{ text = "相手を倒して、落とした宝を5秒以内に拾う", hint = "宝を持つ人は、顔の横の数で分かる",
		done = func(d: Diary, _l: Locker) -> bool: return d.snatched },
	{ text = "前の試合と違う武器種で、2位以内に入る", hint = "剣は攻め続け、槌は1発を当て、弓は近づかせない",
		done = func(d: Diary, l: Locker) -> bool: return d.place in [0, 1] and l.last_arm != "" and l.last_arm != d.arm },
	{ text = "1回目の試合のあと最下位から、優勝する", hint = "最後の試合は点が2倍",
		done = func(d: Diary, _l: Locker) -> bool: return d.place == 0 and d.was_last },
	{ text = "中ボスに、自分でとどめを刺す", hint = "「！」が出たら攻撃が来る。先に武器を育てておく",
		done = func(d: Diary, _l: Locker) -> bool: return d.count.bosses > 0 },
	{ text = "宝を3個持って、試合を終える", hint = "3個持つと居場所がバレる。どこで集めるかを決めておく",
		done = func(d: Diary, _l: Locker) -> bool: return d.kept >= 3 },
	{ text = "旗取り競走で、旗を3本取る", hint = "探索のうちに、道を覚えておく",
		done = func(d: Diary, _l: Locker) -> bool: return d.best_flags >= 3 },
	{ text = "宝を3個以上持ったまま、乱闘で最後まで残る", hint = "乱闘の前に、守りのパッシブを買う手もある",
		done = func(d: Diary, _l: Locker) -> bool: return d.held_brawl },
	{ text = "王様の頭をかぶって、中ボスを倒す", hint = "井戸の底で、王様を丸裸にする",
		done = func(d: Diary, _l: Locker) -> bool: return d.skull_boss },
	{ text = "スペシャルを使って6秒以内に、相手を倒す", hint = "先に少し削ってから使う",
		done = func(d: Diary, _l: Locker) -> bool: return d.special_beat },
	{ text = "3回の探索で、一度も倒されない", hint = "逃げるのも作戦。ステップの間は攻撃が当たらない",
		done = func(d: Diary, _l: Locker) -> bool: return d.place >= 0 and d.downs == 0 },
	{ text = "4人の試合で、宝を6個持って優勝する", hint = "全員から狙われる。取る順番と逃げ道を考える",
		done = func(d: Diary, _l: Locker) -> bool: return d.place == 0 and d.people == 4 and d.kept >= 6 },
]


## 今見えていて、まだはまっていないお題
static func open_ones(pieces: Array[int]) -> Array[int]:
	var out: Array[int] = []
	for i in TABLE.size():
		if i in pieces:
			continue
		if i in FIRST or pieces.any(func(p: int) -> bool: return is_beside(i, p)):
			out.append(i)
	return out


static func is_beside(a: int, b: int) -> bool:
	return absi(a % WIDE - b % WIDE) + absi(a / WIDE - b / WIDE) == 1


static func is_complete(pieces: Array[int]) -> bool:
	return pieces.size() >= TABLE.size()
