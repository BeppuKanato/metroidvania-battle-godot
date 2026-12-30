class_name Strider
extends RefCounted
## 歩ける所の判定。丸と、向きのある四角だけで決める。体は半径 BODY の丸。
## Godotの当たり判定を使わないのは、置いた物の表（TownTrial.HOUSES など）からそのまま作れて、
## 「全部の店まで歩いて行けるか」を画面なしで検査できるから。

const BODY := 0.36
var circles: Array = []      ## [中心(Vector2), 半径, 床の高さ]
var boxes: Array = []        ## [中心, 横の半分, 奥の半分, 向き(ラジアン), 床の高さ]。高さ NAN は、どの高さでも通れない壁
var limit := Rect2(-100, -100, 200, 200)
var height := func(_at: Vector2) -> float: return 0.0


func circle(at: Vector3, r: float) -> void:
	circles.append([Vector2(at.x, at.z), r, at.y])


## 前の面の足元の真ん中と、向き、幅、奥行きで置く（家と同じ決め方）
func house(at: Vector3, turn: float, wide: float, deep: float) -> void:
	var middle := at + Vector3(0, 0, -deep / 2.0).rotated(Vector3.UP, deg_to_rad(turn))
	boxes.append([Vector2(middle.x, middle.z), wide / 2.0, deep / 2.0, deg_to_rad(turn), at.y])


func wall(x1: float, z1: float, x2: float, z2: float) -> void:
	boxes.append([Vector2(x1 + x2, z1 + z2) / 2.0, absf(x2 - x1) / 2.0, absf(z2 - z1) / 2.0, 0.0, NAN])


func move(from: Vector2, step: Vector2) -> Vector2:
	var parts := maxi(1, ceili(step.length() / 0.15))
	var at := from
	for i in parts:
		var next := _push(at + step / parts)
		if _push(next).distance_to(next) > 0.015: # せまい角。押し出し合って決まらないなら、進まない
			break
		at = next
	return at


## めりこんだ分だけ外へ押し出す。斜めに当たると、壁にそってすべる
func _push(at: Vector2) -> Vector2:
	var y: float = height.call(at)
	for turn in 3:
		for one: Array in circles:
			if absf(one[2] - y) > 1.4:
				continue
			var away: Vector2 = at - one[0]
			var need: float = one[1] + BODY
			if away.length_squared() < need * need:
				at = one[0] + (away.normalized() if away.length() > 0.001 else Vector2.RIGHT) * need
		for one: Array in boxes:
			if not is_nan(one[4]) and absf(one[4] - y) > 1.4:
				continue
			var p: Vector2 = (at - one[0]).rotated(one[3]) # 四角から見た場所
			var near := Vector2(clampf(p.x, -one[1], one[1]), clampf(p.y, -one[2], one[2]))
			var off := p - near
			if off.length_squared() >= BODY * BODY:
				continue
			if off.length() > 0.001:
				p = near + off.normalized() * BODY
			else: # 中に入ってしまったら、近い方の面から出す
				var dx: float = one[1] - absf(p.x)
				var dy: float = one[2] - absf(p.y)
				if dx < dy:
					p.x = signf(p.x if p.x != 0.0 else 1.0) * (one[1] + BODY)
				else:
					p.y = signf(p.y if p.y != 0.0 else 1.0) * (one[2] + BODY)
			at = one[0] + p.rotated(-one[3])
	return at.clamp(limit.position, limit.end)


func blocked(at: Vector2) -> bool:
	return _push(at).distance_to(at) > 0.02


var tall: Array = []         ## 向こうが見えなくなる丸い物。[中心, 半径, 上の高さ, 床の高さ]


## カメラから見て、建物や木の陰に入っているか
func hidden(at: Vector2, y: float, eye: Vector3) -> bool:
	for one: Array in boxes:
		if is_nan(one[4]):
			continue
		for i in 7:
			var u := 0.08 + 0.1 * i
			var p := Vector3(at.x, y + 0.7, at.y).lerp(eye, u)
			if p.y > one[4] + 3.8:
				break
			var q: Vector2 = (Vector2(p.x, p.z) - one[0]).rotated(one[3])
			if absf(q.x) < one[1] + 0.2 and absf(q.y) < one[2] + 0.2:
				return true
	for one: Array in tall:
		for i in 9:
			var p := Vector3(at.x, y + 0.7, at.y).lerp(eye, 0.05 + 0.08 * i)
			if p.y > one[2]:
				break
			if p.y > one[3] and Vector2(p.x, p.z).distance_to(one[0]) < one[1]:
				return true
	return false
