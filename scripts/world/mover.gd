class_name Mover
extends RefCounted
## 体の動きの計算。JavaScript版の walk.js の step() と同じ式。単位はマス。
##
## Godotの物理（CharacterBody2D）を使わないのは、2つの理由から。
##   1. JavaScript版と同じ操作感にするため
##   2. 地図を作るときの「本当に跳んで届くか」の検査に、ゲームと同じ計算を使うため
## 検査では1枚の地図につき何百万回も呼ばれる。そのため、位置を Vector2 でなく数字で持ち、
## 岩かどうかも関数を通さず配列から直接読んでいる。

const STEP := 1.0 / 60.0
const HALF_W := 0.35
const HALF_H := 0.45
const RUN := 9.0
const GRAVITY := 55.0
const JUMP := 22.5   ## 1回のジャンプで約4.6マス
const MAX_FALL := 22.0
const CRAWL := 8.0

## 1コマ分の操作
class Keys:
	var dir := 0          ## -1=左 0=なし 1=右
	var jump := false     ## ジャンプを押している
	var pressed := false  ## ジャンプをこのコマに押した
	var down := false
	var skill := &""      ## 使う技の名前か、枠の番号（"h0"〜"h4"）

	func clear() -> void:
		dir = 0
		jump = false
		pressed = false
		down = false
		skill = &""

var maze: Maze
var x := 0.0
var y := 0.0
var vx := 0.0
var vy := 0.0
var run := RUN              ## 走る速さ。店で上がる
var leap := 1.0              ## 跳ぶ勢いの倍率（モードBのキャラとかけらで変わる）
var can_double := true      ## 二段ジャンプができるか
var on_ground := true
var crawling := false
var on_vine := false
var jumped_twice := false

var _drop := 0       ## 足場をすり抜けている残りコマ
var _coyote := 0     ## 足場を離れても跳べる残りコマ
var _rising := false ## ジャンプを押し続けて上昇中
var _vine_off := 0   ## つたにつかまれない残りコマ

var pos: Vector2:
	get:
		return Vector2(x, y)


func place(at_x: float, at_y: float) -> void:
	x = at_x
	y = at_y
	vx = 0.0
	vy = 0.0
	on_ground = true
	crawling = false
	on_vine = false
	jumped_twice = false
	_drop = 0
	_coyote = 0
	_rising = false
	_vine_off = 0


func step(k: Keys) -> void:
	var w := maze.width
	var cx := floori(x)
	var cy := floori(y)
	var c := cy * w + cx
	if maze.crawl[c] == 1:
		_crawl(k, cx, cy, c)
		return
	if _vine_off > 0:
		_vine_off -= 1
	if maze.tile[c] == Maze.Tile.VINE and _vine_off == 0:
		if on_vine or (not on_ground and not k.pressed and vy > -12.0 and (k.jump or k.down)):
			_climb(k, cx, cy, c)
			return
	on_vine = false
	crawling = false
	vx += (k.dir * run - vx) * 0.35
	if _drop > 0:
		_drop -= 1

	# ジャンプ
	if k.pressed:
		if on_ground or _coyote > 0:
			vy = -JUMP * leap
			on_ground = false
			_coyote = 0
			_rising = true
		elif can_double and not jumped_twice:
			vy = -JUMP * 0.95 * leap
			jumped_twice = true
			_rising = true
	if _rising and not k.jump: # 途中で離すと低く跳ぶ
		if vy < -8.0:
			vy = -8.0
		_rising = false
	if vy >= 0.0:
		_rising = false
	if _coyote > 0:
		_coyote -= 1
	vy = minf(MAX_FALL, vy + GRAVITY * STEP)

	if _enter_crawl(k, cx, cy, c, w):
		return

	# 横
	var solid := maze.solid
	if vx != 0.0:
		var nx := x + vx * STEP
		var f := 1.0 if vx > 0.0 else -1.0
		var wall := floori(nx + f * HALF_W)
		var y1 := floori(y - HALF_H + 0.02)
		var y2 := floori(y + HALF_H - 0.02)
		if solid[y1 * w + wall] == 1 or solid[y2 * w + wall] == 1:
			nx = wall - HALF_W - 0.001 if f > 0.0 else wall + 1 + HALF_W + 0.001
			vx = 0.0
		x = nx

	# 縦。体の幅は1マスより狭いので、足元（頭上）の列は左端と右端の2つを見ればよい
	var xa := floori(x - HALF_W + 0.02)
	var xb := floori(x + HALF_W - 0.02)
	if vy < 0.0:
		y += vy * STEP
		on_ground = false
		var top := floori(y - HALF_H)
		if solid[top * w + xa] == 1 or solid[top * w + xb] == 1:
			y = top + 1 + HALF_H
			vy = 0.0
		return
	var was := on_ground
	var ny := y + vy * STEP
	var row := floori(ny + HALF_H)
	var base := row * w
	var rock := solid[base + xa] == 1 or solid[base + xb] == 1
	var plank := false
	if not rock and _drop == 0 and y + HALF_H <= row + 0.01:
		plank = maze.tile[base + xa] == Maze.Tile.PLANK or maze.tile[base + xb] == Maze.Tile.PLANK
	if (rock or plank) and k.down and was and _drop_through(base, xa, xb, rock):
		rock = false
		plank = false
	if rock or plank:
		y = row - HALF_H
		vy = 0.0
		on_ground = true
		jumped_twice = false
	else:
		y = ny
		on_ground = false
		if was:
			_coyote = 5


## 下で足場をすり抜ける。体の端が岩に乗っていたら、抜けられる側へ寄せる
func _drop_through(base: int, xa: int, xb: int, rock: bool) -> bool:
	for at: int in [floori(x), xa, xb]:
		if maze.tile[base + at] == Maze.Tile.PLANK and maze.solid[base + at] == 0:
			if rock:
				x = clampf(x, at + HALF_W, at + 1 - HALF_W)
			_drop = 10
			return true
	return false


## 細い道の口の近くで、そちらへ押すと入る
func _enter_crawl(k: Keys, cx: int, cy: int, c: int, w: int) -> bool:
	var crawl := maze.crawl
	if k.dir != 0 and (cx + 1 - x if k.dir > 0 else x - cx) < 0.45:
		for o: float in [0.0, -0.35, 0.35]:
			var ry := floori(y + o)
			var n := ry * w + cx + k.dir
			if crawl[n] == 1 and maze.shut[n] == 0 and maze.solid[ry * w + cx] == 0:
				x = cx + 1.02 if k.dir > 0 else cx - 0.02
				y = ry + 0.5
				vy = 0.0
				return true
	if vy < 0.0 and crawl[c - w] == 1 and maze.shut[c - w] == 0 and y - HALF_H < cy + 0.05:
		x = cx + 0.5
		y = cy - 0.02
		return true
	if k.down and crawl[c + w] == 1 and maze.shut[c + w] == 0 and y + HALF_H > cy + 0.9:
		x = cx + 0.5
		y = cy + 1.02
		return true
	return false


## 細い道の中。上下左右に這って進む
func _crawl(k: Keys, cx: int, cy: int, c: int) -> void:
	var solid := maze.solid
	var mx := cx + 0.5
	var my := cy + 0.5
	var s := CRAWL * STEP
	on_ground = false
	jumped_twice = false
	crawling = true
	vx = 0.0
	vy = 0.0
	if k.dir != 0 and (solid[c + k.dir] == 0 or (x - mx) * k.dir < 0.0):
		x += k.dir * s
		if solid[c + k.dir] == 1 and (x - mx) * k.dir > 0.0:
			x = mx
		y = move_toward(y, my, s)
		vx = k.dir * RUN
	elif k.jump and (solid[c - maze.width] == 0 or y > my):
		y -= s
		if solid[c - maze.width] == 1 and y < my:
			y = my
		x = move_toward(x, mx, s)
		vy = -15.0
	elif k.down and (solid[c + maze.width] == 0 or y < my):
		y += s
		if solid[c + maze.width] == 1 and y > my:
			y = my
		x = move_toward(x, mx, s)
		_drop = 8


## つた。ジャンプを押し続けると登り、離すとつかまったまま。下で降り、横で離れる
func _climb(k: Keys, cx: int, cy: int, c: int) -> void:
	on_vine = true
	on_ground = false
	crawling = false
	jumped_twice = false
	_rising = false
	vx = 0.0
	vy = 0.0
	if k.dir != 0:
		on_vine = false
		_vine_off = 14
		vx = k.dir * RUN * 0.8
		vy = -11.0
		return
	x += clampf(cx + 0.5 - x, -0.1, 0.1)
	if k.jump:
		y -= CRAWL * STEP
		if maze.tile[floori(y) * maze.width + cx] != Maze.Tile.VINE:
			on_vine = false
			_vine_off = 10
			vy = -15.0
	elif k.down:
		if maze.solid[c + maze.width] == 1 and y + HALF_H >= cy + 0.98:
			on_vine = false
			_vine_off = 10
		else:
			y += CRAWL * STEP
