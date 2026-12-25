class_name Mover
extends RefCounted
## 体の動きの計算。JavaScript版の walk.js の step() をそのまま移したもの。単位はマス。
##
## Godotの物理（CharacterBody2D）を使わないのは、JavaScript版と同じ操作感にするため。
## 「そこに本当に届くか」の検査にも同じ計算を使えるように、画面やボタンからは切り離してある。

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

var maze: Maze
var pos: Vector2
var vel: Vector2
var on_ground := true
var crawling := false
var on_vine := false
var jumped_twice := false

var _drop := 0      ## 足場をすり抜けている残りコマ
var _coyote := 0    ## 足場を離れても跳べる残りコマ
var _rising := false ## ジャンプを押し続けて上昇中
var _vine_off := 0  ## つたにつかまれない残りコマ


func _init(world: Maze, at: Vector2) -> void:
	maze = world
	pos = at


func step(k: Keys) -> void:
	var cx := floori(pos.x)
	var cy := floori(pos.y)
	if maze.is_crawl(cx, cy):
		_crawl(k, cx, cy)
		return
	if _vine_off > 0:
		_vine_off -= 1
	var grabs := not on_ground and not k.pressed and vel.y > -12.0 and (k.jump or k.down)
	if maze.tile(cx, cy) == Maze.Tile.VINE and _vine_off == 0 and (on_vine or grabs):
		_climb(k, cx, cy)
		return
	on_vine = false
	crawling = false

	vel.x += (k.dir * RUN - vel.x) * 0.35
	if _drop > 0:
		_drop -= 1
	_jump(k)
	vel.y = minf(MAX_FALL, vel.y + GRAVITY * STEP)
	if _enter_crawl(k, cx, cy):
		return
	_move_x(vel.x * STEP)
	if vel.y < 0.0:
		_move_up()
	else:
		_move_down(k)


## 壁で止まる横移動。動ききれたら true
func slide(dx: float) -> bool:
	var before := vel.x
	vel.x = dx
	_move_x(dx)
	var free := vel.x != 0.0
	vel.x = before
	return free


func _jump(k: Keys) -> void:
	if k.pressed:
		if on_ground or _coyote > 0:
			vel.y = -JUMP
			on_ground = false
			_coyote = 0
			_rising = true
		elif not jumped_twice:
			vel.y = -JUMP * 0.95
			jumped_twice = true
			_rising = true
	if _rising and not k.jump: # 途中で離すと低く跳ぶ
		vel.y = maxf(vel.y, -8.0)
		_rising = false
	if vel.y >= 0.0:
		_rising = false
	if _coyote > 0:
		_coyote -= 1


func _move_x(dx: float) -> void:
	var nx := pos.x + dx
	if dx != 0.0:
		var f := 1 if dx > 0.0 else -1
		var wall := floori(nx + f * HALF_W)
		for y in range(floori(pos.y - HALF_H + 0.02), floori(pos.y + HALF_H - 0.02) + 1):
			if maze.is_solid(wall, y):
				nx = wall - HALF_W - 0.001 if f > 0 else wall + 1 + HALF_W + 0.001
				vel.x = 0.0
				break
	pos.x = nx


func _move_up() -> void:
	pos.y += vel.y * STEP
	on_ground = false
	var top := floori(pos.y - HALF_H)
	for x in _feet():
		if maze.is_solid(x, top):
			pos.y = top + 1 + HALF_H
			vel.y = 0.0
			return


func _move_down(k: Keys) -> void:
	var was := on_ground
	var ny := pos.y + vel.y * STEP
	var row := floori(ny + HALF_H)
	var foot := pos.y + HALF_H
	var rock := false
	var plank := false
	for x in _feet():
		if maze.is_solid(x, row):
			rock = true
		elif maze.tile(x, row) == Maze.Tile.PLANK and foot <= row + 0.01 and _drop == 0:
			plank = true
	if (rock or plank) and k.down and was: # 下で足場をすり抜ける。体の端が岩なら、抜けられる側へ寄せる
		for x: int in [floori(pos.x)] + _feet():
			if maze.tile(x, row) == Maze.Tile.PLANK and not maze.is_solid(x, row):
				if rock:
					pos.x = clampf(pos.x, x + HALF_W, x + 1 - HALF_W)
				_drop = 10
				rock = false
				plank = false
				break
	if rock or plank:
		pos.y = row - HALF_H
		vel.y = 0.0
		on_ground = true
		jumped_twice = false
	else:
		pos.y = ny
		on_ground = false
		if was:
			_coyote = 5


## 体の下（上）にある列
func _feet() -> Array:
	return range(floori(pos.x - HALF_W + 0.02), floori(pos.x + HALF_W - 0.02) + 1)


## 細い道の口の近くで、そちらへ押すと入る
func _enter_crawl(k: Keys, cx: int, cy: int) -> bool:
	if k.dir != 0:
		var near := cx + 1 - pos.x if k.dir > 0 else pos.x - cx
		for o: float in [0.0, -0.35, 0.35]:
			var y := floori(pos.y + o)
			if near < 0.45 and _is_open_crawl(cx + k.dir, y) and not maze.is_solid(cx, y):
				pos = Vector2(cx + 1.02 if k.dir > 0 else cx - 0.02, y + 0.5)
				vel.y = 0.0
				return true
	if vel.y < 0.0 and _is_open_crawl(cx, cy - 1) and pos.y - HALF_H < cy + 0.05:
		pos = Vector2(cx + 0.5, cy - 0.02)
		return true
	if k.down and _is_open_crawl(cx, cy + 1) and pos.y + HALF_H > cy + 0.9:
		pos = Vector2(cx + 0.5, cy + 1.02)
		return true
	return false


func _is_open_crawl(x: int, y: int) -> bool:
	return maze.is_crawl(x, y) and not maze.is_shut(x, y)


## 細い道の中。上下左右に這って進む
func _crawl(k: Keys, cx: int, cy: int) -> void:
	var mid := Vector2(cx + 0.5, cy + 0.5)
	var s := CRAWL * STEP
	on_ground = false
	jumped_twice = false
	crawling = true
	vel = Vector2.ZERO
	if k.dir != 0 and (not maze.is_solid(cx + k.dir, cy) or (pos.x - mid.x) * k.dir < 0.0):
		pos.x += k.dir * s
		if maze.is_solid(cx + k.dir, cy) and (pos.x - mid.x) * k.dir > 0.0:
			pos.x = mid.x
		pos.y = move_toward(pos.y, mid.y, s)
		vel.x = k.dir * RUN
	elif k.jump and (not maze.is_solid(cx, cy - 1) or pos.y > mid.y):
		pos.y -= s
		if maze.is_solid(cx, cy - 1) and pos.y < mid.y:
			pos.y = mid.y
		pos.x = move_toward(pos.x, mid.x, s)
		vel.y = -15.0
	elif k.down and (not maze.is_solid(cx, cy + 1) or pos.y < mid.y):
		pos.y += s
		if maze.is_solid(cx, cy + 1) and pos.y > mid.y:
			pos.y = mid.y
		pos.x = move_toward(pos.x, mid.x, s)
		_drop = 8


## つた。ジャンプを押し続けると登り、離すとつかまったまま。下で降り、横で離れる
func _climb(k: Keys, cx: int, cy: int) -> void:
	on_vine = true
	on_ground = false
	crawling = false
	jumped_twice = false
	_rising = false
	vel = Vector2.ZERO
	if k.dir != 0:
		on_vine = false
		_vine_off = 14
		vel = Vector2(k.dir * RUN * 0.8, -11.0)
		return
	pos.x = move_toward(pos.x, cx + 0.5, 0.1)
	if k.jump:
		pos.y -= CRAWL * STEP
		if maze.tile(cx, floori(pos.y)) != Maze.Tile.VINE:
			on_vine = false
			_vine_off = 10
			vel.y = -15.0
	elif k.down:
		if maze.is_solid(cx, cy + 1) and pos.y + HALF_H >= cy + 0.98:
			on_vine = false
			_vine_off = 10
		else:
			pos.y += CRAWL * STEP
