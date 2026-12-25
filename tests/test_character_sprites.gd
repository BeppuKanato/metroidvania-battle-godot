extends SceneTree
## 画像の接続・歩行/待機・反転・中断・足元・既存表示を確認する。
## godot --headless --path . --script tests/test_character_sprites.gd

var failed := false


func _init() -> void:
	_run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func _run() -> void:
	for id in 4:
		var body := Fighter.new()
		body.id = id
		body.place(5, 5)
		var view := FighterView.new()
		view.setup(body, id == 0)
		root.add_child(view)
		var sprite := view.get_node_or_null("CharacterSprite") as CharacterSprite
		if id == 3:
			check(sprite == null, "4人目の既存描画が変わっている")
			view.tick()
			await process_frame
			view.free()
			continue
		check(sprite != null, "画像が接続されていない: %d" % id)
		if sprite == null:
			view.free()
			continue
		if id == 0:
			check(sprite.sprite_frames.resource_path == "res://art/characters/flutter/frames.tres", "自分がひらひらマフラーの画像になっていない")
		var animations: Array[StringName] = [&"idle", &"walk"]
		if id == 0:
			animations.append(&"fall")
		for anim: StringName in animations:
			check(sprite.sprite_frames.get_frame_count(anim) == 6, "コマ不足: %d %s" % [id, anim])
			check(sprite.sprite_frames.get_animation_loop(anim) == (anim != &"fall"), "ループ設定が違う")
			for frame in 6:
				var texture := sprite.sprite_frames.get_frame_texture(anim, frame)
				check(texture.get_size() == Vector2(96, 96), "コマの寸法が違う")
				var image := texture.get_image()
				var used := image.get_used_rect()
				check(used.has_area(), "空のコマがある")
				check(used.position.x > 0 and used.end.x < 96 and used.position.y > 0, "画像が端で切れている: %d %s %d" % [id, anim, frame])
				check(used.end.y <= 88 and used.end.y >= 86, "足元がそろっていない")
		for i in 30:
			view.tick()
		check(sprite.animation == &"idle" and sprite.frame != 0, "待機が動かない")
		var before := sprite.frame
		var before_progress := sprite.frame_progress
		for i in 12:
			view.tick(true)
		check(sprite.frame == before and is_equal_approx(sprite.frame_progress, before_progress), "ヒットストップ中も絵の時計が進んだ")
		for i in 5:
			await process_frame
		check(sprite.frame == before, "試合更新を止めてもアニメーションが進んだ")
		body.vx = Mover.RUN
		for i in 18:
			view.tick()
		check(sprite.animation == &"walk" and sprite.frame != 0, "歩きが動かない")
		check(body.pos == Vector2(5, 5) and body.vx == Mover.RUN, "表示が移動状態を書き換えた")
		body.face = -1
		view.tick()
		check(sprite.flip_h, "左向きに反転しない")
		body.face = 1
		view.tick()
		check(not sprite.flip_h, "右向きに戻らない")
		body.vx = 0
		view.tick()
		check(sprite.animation == &"idle" and sprite.frame == 0, "停止時に待機へ戻らない")
		body.on_ground = false
		body.vy = -20
		view.tick()
		check(sprite.frame == 0, "空中で歩き続けている")
		body.vy = 15
		for i in 18:
			view.tick()
		if id == 0:
			check(sprite.animation == &"fall" and sprite.frame == 2, "落下時にマフラーが持ち上がらない")
			for i in 80:
				view.tick()
				if i >= 10:
					check(sprite.frame >= 3 and sprite.frame <= 5, "持続落下でマフラーが水平に戻ってしまう")
		else:
			check(sprite.animation == &"idle" and sprite.frame == 0, "落下画像のないキャラの表示が変わった")
		body.on_ground = true
		body.vy = 0
		body.act = &"bow"
		view.tick()
		check(sprite.animation == &"idle" and sprite.frame == 0, "着地・攻撃時に待機へ戻らない")
		body.act = &""
		body.invincible = 60
		view.tick()
		check(not sprite.visible, "無敵点滅が画像に反映されない")
		body.act = &"dash"
		view.tick()
		check(sprite.visible and sprite.scale.x > sprite.scale.y, "ステップの表示を失った")
		check(is_equal_approx(sprite.position.y, Mover.HALF_H * Maze.PIXELS), "足元が当たり判定の底とずれている")
		body.act = &""
		body.invincible = 0
		body.act = &"slash"
		body.act_time = 2
		view.tick()
		var windup := sprite.position.x
		body.act_time = 6
		view.tick()
		check(sprite.position.x > windup, "近接の溜めから振り抜きへつながらない")
		check(body.pos == Vector2(5, 5), "モーションで本体座標が動いた")
		body.act = &""
		body.hurt = 8
		view.tick()
		check(sprite.modulate.r > 1.0, "被弾の点滅が反映されない")
		body.hurt = 0
		body.frost = 10
		view.tick()
		check(sprite.frame == 0 and sprite.modulate.b > sprite.modulate.r, "凍結の表示が反映されない")
		body.frost = 0
		body.place(20, 20)
		view.tick()
		check(view.position == Vector2(20, 20) * Maze.PIXELS and sprite.frame == 0, "復活・転移時に表示が合わない")
		await process_frame
		view.free()
	print("キャラクター画像: ", "失敗あり" if failed else "3体の42コマ・歩き/待機/落下・反転・中断・足元・状態表示・4人目の互換 すべてOK")
	quit(1 if failed else 0)
