class_name Ending
extends RefCounted
## EDの文。入り口（kind）で場面が決まり、それまでの暮らしで続きが変わる。
## 上下は付けない。何かをしなかった人にも、その人だけの良い場面を用意する。

const KINDS: Array[StringName] = [&"growth", &"giving", &"wealth", &"ruin", &"calm"]


static func _names(life: Life) -> String:
	return "と".join(life.helped.map(func(who: StringName) -> String: return Life.NEIGHBORS[who].name))


static func compose(life: Life, kind: StringName) -> Array[String]:
	var friends := _names(life)
	var has_friends := not life.helped.is_empty()
	var arm: String = Arms.TYPES[life.arm].name
	var out: Array[String] = []
	match kind:
		&"growth":
			out.append("表彰台のてっぺんは、思ったより高かった。")
			out.append("客席の一角で、%sが誰よりも大きな声を出している。" % friends if has_friends else "となりの段のライバルが「今日は朝まで反省会な」と言った。本当に朝までやった。")
			if life.debt > 0:
				out.append("賞金の袋は、カジノの人がにこにこ受け取っていった。帰りに肉まんをおごってくれた。")
			elif life.money >= 200:
				out.append("賞金の袋を枕にして寝たら、首を痛めた。")
			else:
				out.append("賞金は、その日のうちに全部ごはんになった。")
		&"giving":
			out.append("広場へ行くと、みんなが慌てて飾りを隠した。内緒のお祭りだったらしい。")
			out.append("太鼓の人が、君が優勝した日の歓声をまねて叩いている。" if life.wins > 0 else "大会では一度も勝っていないのに、横断幕には「優勝おめでとう」とある。細かいことは気にしない街だ。")
			out.append("カジノの人も店を閉めて来ていた。紙吹雪は、使い古しのトランプだった。" if life.hands_all >= 5 else "最後まで残って、みんなで椅子を片づけた。手には、余ったパンが3つ。")
		&"wealth":
			out.append("丘の上の屋敷は、部屋が多すぎて、初日に迷った。")
			out.append("%sが泊まりに来て、もう3日帰らない。" % friends if has_friends else "静かで、よく眠れる。窓を開けると、大会の旗がよく見える。")
			out.append("玄関には、あの夜のトランプが額に入れて飾ってある。" if life.poker_sum >= 100 else "階段の手すりは、毎朝すべって降りることにした。")
		&"ruin":
			out.append("カジノの台所は、思ったよりあたたかい。今日から皿洗いだ。")
			out.append("%sが毎晩、わざわざ皿を汚しに来る。" % friends if has_friends else "となりの皿洗いは、昔の大会の優勝者だった。泡の立て方がうまい。")
			out.append("お客に「あの優勝者だよね」と言われた。皿にサインした。" if life.wins > 0 else "皿を3枚同時に洗えるようになった。才能かもしれない。")
		_:
			out.append("大会の季節が終わった。明日は、特に何もない。")
			out.append("朝、%sの声で目が覚めた。" % friends if has_friends else "昼まで寝て、屋根の上で風に当たった。")
			if life.debt > 0:
				out.append("借りたお金は、まあ、来年の自分がなんとかする。")
			else:
				out.append("%sは、まだ枕元に置いてある。さて、夕飯は何にしよう。" % arm)
	return out
